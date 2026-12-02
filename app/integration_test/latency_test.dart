// 實機量測「開啟結果頁 → 看到偵測結果」的延遲，並在同一台手機上重現舊版流程做對照。
//
// 測試照片由電腦提供，App 以 socket 下載到自己的暫存目錄，不需要任何儲存權限
// （ColorOS 等系統預設不允許 adb pm grant）：
// 1. python -m http.server 8765 --bind 127.0.0.1 --directory <照片資料夾>
// 2. adb reverse tcp:8765 tcp:8765
// 3. flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/latency_test.dart
//
// 結果以 [BENCH] 開頭印出，並寫入 build/integration_response_data.json。
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'package:oneleaf/app_settings.dart';
import 'package:oneleaf/detection/engine.dart';
import 'package:oneleaf/detection/labels.dart';
import 'package:oneleaf/detection/photo.dart';
import 'package:oneleaf/detection/preprocess.dart';
import 'package:oneleaf/views/result_page.dart';

// ---- 舊版流程（2026-09-23 的 lib/main.dart），僅供對照 ----

LetterboxInput? legacyLetterbox(Uint8List imageBytes, int size) {
  img.Image? image = img.decodeImage(imageBytes);
  if (image == null) return null;
  if (image.exif.imageIfd.hasOrientation &&
      image.exif.imageIfd.orientation != 1) {
    image = img.bakeOrientation(image);
  }
  if (image.format != img.Format.uint8 ||
      image.numChannels != 3 ||
      image.hasPalette) {
    image = image.convert(format: img.Format.uint8, numChannels: 3);
  }
  final src = image.getBytes(order: img.ChannelOrder.rgb);
  return letterboxToNchw(src, image.width, image.height, size, channels: 3);
}

Future<LetterboxInput?> legacyLetterboxInBackground(Uint8List bytes, int size) =>
    Isolate.run(() => legacyLetterbox(bytes, size));

// 直接用 socket 送 HTTP/1.0 請求，不經 HttpClient，避開 Android 對明文 HTTP 的限制
Future<Uint8List> fetch(String path) async {
  final socket = await Socket.connect('127.0.0.1', 8765);
  socket.write('GET $path HTTP/1.0\r\nHost: 127.0.0.1\r\n\r\n');
  await socket.flush();
  final builder = BytesBuilder(copy: false);
  await for (final chunk in socket) {
    builder.add(chunk);
  }
  final response = builder.takeBytes();
  for (int i = 0; i + 3 < response.length; i++) {
    if (response[i] == 13 && response[i + 1] == 10 &&
        response[i + 2] == 13 && response[i + 3] == 10) {
      return Uint8List.sublistView(response, i + 4);
    }
  }
  throw StateError('HTTP 回應缺少標頭結尾');
}

class Stats {
  final Map<String, List<double>> ms = {};
  void add(String key, Stopwatch sw) =>
      (ms[key] ??= []).add(sw.elapsedMicroseconds / 1000.0);
  double median(String key) {
    final v = [...ms[key]!]..sort();
    return v[v.length ~/ 2];
  }
}

String top(List<RecognitionResult> r) => r.isEmpty
    ? '-'
    : '${r.first.label}@${(r.first.score * 100).toStringAsFixed(0)}%(${r.length})';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture-to-result latency', (tester) async {
    final photos = <File>[];
    await tester.runAsync(() async {
      final dir = Directory('${(await getTemporaryDirectory()).path}/bench')
        ..createSync(recursive: true);
      final listing = utf8.decode(await fetch('/'));
      final names = RegExp(r'href="([^"]+\.jpg)"')
          .allMatches(listing)
          .map((m) => m.group(1)!)
          .toList()
        ..sort();
      for (final name in names) {
        final file = File('${dir.path}/$name');
        await file.writeAsBytes(await fetch('/$name'));
        photos.add(file);
      }
    });
    expect(photos, isNotEmpty, reason: '無法從電腦下載測試照片（http.server 與 adb reverse 是否已啟動？）');

    final report = <String, Object>{};
    final newStats = Stats(), oldStats = Stats(), e2eStats = Stats();

    await tester.runAsync(() async {
      final sw = Stopwatch()..start();
      final engine = await DetectionEngine.forModel(DetectorModel.fp32i640);
      debugPrint('[BENCH] engine ready (load + warm-up) ${sw.elapsedMilliseconds} ms');

      for (final photo in photos) {
        final name = photo.uri.pathSegments.last;

        // ---- 新版：原生解碼到 1280 → 背景 letterbox → 已暖機的 4 threads 引擎 ----
        List<RecognitionResult> newResult = [];
        for (int r = 0; r < 5; r++) {
          final total = Stopwatch()..start();
          var s = Stopwatch()..start();
          final decoded = await decodePhoto(photo.path);
          newStats.add('$name decode', s);
          s = Stopwatch()..start();
          final lb = await letterboxInBackground(
            decoded.rgba,
            decoded.image.width,
            decoded.image.height,
            engine.inputSize,
          );
          newStats.add('$name letterbox', s);
          s = Stopwatch()..start();
          newResult = await engine.detect(lb);
          newStats.add('$name inference', s);
          newStats.add('$name total', total);
          decoded.image.dispose();
        }

        // ---- 舊版：讀檔 → 純 Dart 解整張 → 每次新建 2 threads interpreter 在主 isolate 推論
        //      → 顯示時 Image.file 再解一次原圖 ----
        List<RecognitionResult> oldResult = [];
        for (int r = 0; r < 2; r++) {
          final total = Stopwatch()..start();
          var s = Stopwatch()..start();
          final interpreter = await Interpreter.fromAsset(
            DetectorModel.fp32i640.asset,
            options: InterpreterOptions()..threads = 2,
          );
          interpreter.allocateTensors();
          oldStats.add('$name load model', s);
          s = Stopwatch()..start();
          final bytes = await photo.readAsBytes();
          final lb = (await legacyLetterboxInBackground(bytes, 640))!;
          oldStats.add('$name read+decode+letterbox', s);
          s = Stopwatch()..start();
          final shape = interpreter.getOutputTensor(0).shape;
          final out = List.filled(shape.reduce((a, b) => a * b), 0.0).reshape(shape);
          interpreter.run(lb.tensor.buffer, out);
          oldStats.add('$name inference', s);
          interpreter.close();
          s = Stopwatch()..start();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          frame.image.dispose();
          codec.dispose();
          oldStats.add('$name display decode', s);
          oldStats.add('$name total', total);
          // 舊版後處理與新版相同，只取結果比對類別
          final flat = Float32List.fromList(
            (out[0] as List).expand((row) => (row as List).cast<double>()).toList(),
          );
          oldResult = [
            for (int i = 0; i + 5 < flat.length; i += 6)
              if (flat[i + 4] > DevParams.defaultScoreThreshold)
                RecognitionResult(
                  label: engine.labels[flat[i + 5].toInt()],
                  score: flat[i + 4],
                  boundingBox: Rect.zero,
                ),
          ]..sort((a, b) => b.score.compareTo(a.score));
        }

        debugPrint('[BENCH] $name new ${newStats.median('$name total').toStringAsFixed(0)} ms '
            '(decode ${newStats.median('$name decode').toStringAsFixed(0)}, '
            'letterbox ${newStats.median('$name letterbox').toStringAsFixed(0)}, '
            'inference ${newStats.median('$name inference').toStringAsFixed(0)}) top=${top(newResult)} | '
            'old ${oldStats.median('$name total').toStringAsFixed(0)} ms '
            '(model ${oldStats.median('$name load model').toStringAsFixed(0)}, '
            'decode+letterbox ${oldStats.median('$name read+decode+letterbox').toStringAsFixed(0)}, '
            'inference ${oldStats.median('$name inference').toStringAsFixed(0)}, '
            'display ${oldStats.median('$name display decode').toStringAsFixed(0)}) top=${top(oldResult)}');
      }
    });

    // ---- 端到端：實際開啟結果頁，計時到結果卡出現 ----
    for (final photo in photos) {
      final name = photo.uri.pathSegments.last;
      for (int r = 0; r < 2; r++) {
        await tester.pumpWidget(const SizedBox());
        final sw = Stopwatch()..start();
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(home: InferenceResultPage(imagePath: photo.path)),
          ),
        );
        while (find.textContaining('最高信心度病徵').evaluate().isEmpty &&
            find.text('無法讀取這張照片').evaluate().isEmpty &&
            find.text('辨識失敗').evaluate().isEmpty &&
            sw.elapsed < const Duration(seconds: 30)) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 5)));
          await tester.pump();
        }
        e2eStats.add(name, sw);
      }
      debugPrint('[BENCH] $name page-to-result ${e2eStats.median(name).toStringAsFixed(0)} ms');
    }
    await tester.pumpWidget(const SizedBox());

    report['new'] = newStats.ms;
    report['old'] = oldStats.ms;
    report['page_to_result'] = e2eStats.ms;
    report['device_cpu_threads'] = Platform.numberOfProcessors;
    binding.reportData = report;
  }, timeout: const Timeout(Duration(minutes: 30)));
}
