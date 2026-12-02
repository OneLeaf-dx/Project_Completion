import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:ffi/ffi.dart' show calloc;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';
// Delegate.base 的型別只定義在這裡，LiteRtXnnpackDelegate 必須引用
// ignore: implementation_imports
import 'package:tflite_flutter/src/bindings/tensorflow_lite_bindings_generated.dart'
    show TfLiteDelegate;

import '../app_settings.dart';
import '../dev_mode.dart';
import 'labels.dart';
import 'preprocess.dart';

// ==========================================
// XNNPACK delegate
// ==========================================
// tflite_flutter 0.12.1 的 XNNPackDelegateOptions 是舊版結構（24 bytes），但它打包的 LiteRT 1.4.0
// 在結構後面多了 weight_cache_file_path 等欄位：LiteRT 把結構後方的垃圾值當指標讀取，實機 SIGSEGV。
// 這裡改由 LiteRT 自己的 TfLiteXNNPackDelegateOptionsDefault() 填入預設值（與 benchmark_model 相同），
// 只改 num_threads，結構大小永遠跟實際載入的 LiteRT 一致。
final class _XnnpackOptions extends ffi.Struct {
  // 大於任何版本的 TfLiteXNNPackDelegateOptions；超過 16 bytes 的回傳值由呼叫端配置空間，多出的部分不會被寫入
  @ffi.Array(256)
  external ffi.Array<ffi.Uint8> bytes;
}

class LiteRtXnnpackDelegate implements Delegate {
  static final _lib = ffi.DynamicLibrary.open('libtensorflowlite_jni.so');
  static final _optionsDefault = _lib.lookupFunction<_XnnpackOptions Function(),
      _XnnpackOptions Function()>('TfLiteXNNPackDelegateOptionsDefault');
  static final _createDelegate = _lib.lookupFunction<
      ffi.Pointer<TfLiteDelegate> Function(ffi.Pointer<_XnnpackOptions>),
      ffi.Pointer<TfLiteDelegate> Function(
          ffi.Pointer<_XnnpackOptions>)>('TfLiteXNNPackDelegateCreate');
  static final _deleteDelegate = _lib.lookupFunction<
      ffi.Void Function(ffi.Pointer<TfLiteDelegate>),
      void Function(ffi.Pointer<TfLiteDelegate>)>('TfLiteXNNPackDelegateDelete');

  LiteRtXnnpackDelegate({required int numThreads}) {
    final options = calloc<_XnnpackOptions>();
    try {
      options.ref = _optionsDefault();
      options.cast<ffi.Int32>().value = numThreads; // 第一個欄位 int32_t num_threads
      _delegate = _createDelegate(options); // LiteRT 會複製選項，建完即可釋放
    } finally {
      calloc.free(options);
    }
  }

  late final ffi.Pointer<TfLiteDelegate> _delegate;

  @override
  ffi.Pointer<TfLiteDelegate> get base => _delegate;

  @override
  void delete() => _deleteDelegate(_delegate);
}

// ==========================================
// YOLO 偵測引擎
// ==========================================
// App 啟動後建立並暖機（首次推論要做 XNNPACK 權重重排，實機比穩定值慢 15–35%），
// 之後每張照片共用；推論在背景 isolate 執行，不卡 UI。
// 同時只保留一個模型：開發者模式切換模型時先釋放舊的再載入新的，記憶體不會同時放兩份。
class DetectionEngine {
  static const int threads = 4; // 三台實機基準測試皆以 4 threads 量測

  DetectionEngine._(
    this.model,
    this._interpreter,
    this._options,
    this._delegate,
    this._isolate,
    this.labels,
    this.inputSize,
    this._outputLength,
  );

  static DetectorModel? _currentModel;
  static Future<DetectionEngine>? _current;

  // 開發者模式顯示用：載入中、就緒，或失敗原因
  static final ValueNotifier<String> status = ValueNotifier('尚未載入');

  /// 取得指定模型的引擎：與目前相同就沿用，不同就先釋放舊的再載入
  static Future<DetectionEngine> forModel(DetectorModel model) {
    final current = _current;
    if (current != null && _currentModel == model) return current;
    _currentModel = model;
    late final Future<DetectionEngine> next;
    next = _replace(current, model).then((engine) {
      status.value = '就緒（${model.label}）';
      return engine;
    }).catchError((Object e, StackTrace st) {
      if (identical(_current, next)) _current = null; // 失敗時下次再試
      status.value = '載入失敗：$e';
      Error.throwWithStackTrace(e, st);
    });
    return _current = next;
  }

  static Future<DetectionEngine> _replace(
    Future<DetectionEngine>? previous,
    DetectorModel model,
  ) async {
    if (previous != null) {
      try {
        await (await previous)._close();
      } catch (_) {
        // 舊引擎本來就沒載入成功，不用釋放
      }
    }
    status.value = '載入中…（${model.label}）';
    return _create(model);
  }

  final DetectorModel model;
  final Interpreter _interpreter;
  final InterpreterOptions _options;
  final Delegate _delegate;
  final IsolateInterpreter _isolate;
  final List<String> labels;
  final int inputSize;
  final int _outputLength;
  bool _closed = false;
  // IsolateInterpreter 忙碌時會直接略過新的請求，必須排隊
  Future<void> _queue = Future.value();

  static Future<DetectionEngine> _create(DetectorModel model) async {
    final sw = Stopwatch()..start();
    final labelData = await rootBundle.loadString('assets/models/labels.txt');
    final labels = labelData
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    // tflite_flutter 不會自動套用 XNNPACK（logcat 沒有 "Created TensorFlow Lite XNNPACK delegate"）：
    // Snapdragon 662 實測不加時推論 0.75–0.87 秒，約為預設啟用 XNNPACK 的 benchmark_model 的 3 倍
    final Delegate delegate = Platform.isAndroid
        ? LiteRtXnnpackDelegate(numThreads: threads)
        : XNNPackDelegate(options: XNNPackDelegateOptions(numThreads: threads));
    final options = InterpreterOptions()
      ..threads = threads
      ..addDelegate(delegate);
    final interpreter = await Interpreter.fromAsset(model.asset, options: options);
    interpreter.allocateTensors();
    // v13 由 PyTorch 直轉，輸入是 NCHW [1, 3, S, S]，不是 TFLite 常見的 NHWC；S 是 640 或 320
    final inputShape = interpreter.getInputTensor(0).shape;
    if (inputShape.length != 4 || inputShape[1] != 3) {
      throw StateError('YOLO 模型輸入應為 NCHW [1, 3, S, S]，實際為 $inputShape');
    }
    final engine = DetectionEngine._(
      model,
      interpreter,
      options,
      delegate,
      await IsolateInterpreter.create(address: interpreter.address),
      labels,
      inputShape[2],
      interpreter.getOutputTensor(0).shape.reduce((a, b) => a * b),
    );
    perfLog('detector load', sw);

    sw.reset();
    await engine._run(Float32List(3 * engine.inputSize * engine.inputSize));
    perfLog('detector warm-up', sw);
    return engine;
  }

  // 等手上的推論跑完再釋放；tflite_flutter 不會一併刪除 delegate，要在 interpreter 之後自己刪
  Future<void> _close() async {
    _closed = true;
    await _queue;
    await _isolate.close();
    _interpreter.close();
    _delegate.delete();
    _options.delete();
  }

  Future<Float32List> _run(Float32List input) {
    if (_closed) throw StateError('偵測模型已切換，請重新辨識');
    final result = _queue.then((_) async {
      final output = Float32List(_outputLength);
      // 輸入輸出都傳 ByteBuffer：tflite_flutter 整塊複製輸入，並把輸出逐位元組寫回這個緩衝區
      await _isolate.run(input.buffer, output.buffer);
      return output;
    });
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<List<RecognitionResult>> detect(
    LetterboxInput letterbox, {
    double scoreThreshold = DevParams.defaultScoreThreshold,
  }) async {
    return postProcess(
      await _run(letterbox.tensor),
      letterbox,
      labels,
      scoreThreshold,
    );
  }

  // 輸出 [1, 300, 6]：x1, y1, x2, y2, score, class_id（NMS-free，已依 score 排序）
  // 座標是 letterbox 後輸入影像上的像素，扣掉補邊、除以縮放比例後換回原圖，再正規化為 0~1
  static List<RecognitionResult> postProcess(
    Float32List out,
    LetterboxInput lb,
    List<String> labels,
    double scoreThreshold,
  ) {
    double toX(double v) =>
        ((v - lb.padX) / lb.scale / lb.srcWidth).clamp(0.0, 1.0);
    double toY(double v) =>
        ((v - lb.padY) / lb.scale / lb.srcHeight).clamp(0.0, 1.0);

    final candidates = <RecognitionResult>[];
    for (int i = 0; i + 5 < out.length; i += 6) {
      final score = out[i + 4];
      if (score <= scoreThreshold) continue;
      final classId = out[i + 5].toInt();
      candidates.add(
        RecognitionResult(
          label: (classId >= 0 && classId < labels.length)
              ? labels[classId]
              : 'Class $classId',
          score: score,
          boundingBox: Rect.fromLTRB(
            toX(out[i]),
            toY(out[i + 1]),
            toX(out[i + 2]),
            toY(out[i + 3]),
          ),
        ),
      );
    }
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates;
  }
}
