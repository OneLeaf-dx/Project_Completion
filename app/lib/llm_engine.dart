import 'dart:async';
import 'dart:io';

import 'package:fllama/fllama.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'chat.dart';
import 'dev_mode.dart';
import 'llm_models.dart';

// ==========================================
// 本地 LLM：兩個執行引擎（App 0.8）
// ==========================================
// - fllama 0.0.1：較舊的 llama.cpp（移植自 llama.rn），依 CPU 載入 fp16／dotprod／i8mm 版本的原生函式庫
// - llama.cpp：llama_flutter_android 0.2.6 編出的新版 llama.cpp（只用 ARMv8.0 指令），
//   由 App 自己的 JNI 呼叫（android/app/src/main/cpp/oneleaf_llama.cpp，原因見該檔開頭）
// 兩者都會比對新舊 prompt 的共同前綴、只重算不同的部分，並使用相同的 prompt、context、執行緒數與取樣參數，
// 開發者模式切換後速度與回答可以直接比較。

// fllama 0.0.1 依 /proc/cpuinfo 挑選原生函式庫，但最低階的 libfllama_v8.so 是以 -march=armv8.7-a 編譯：
// 沒有 fp16 的 ARMv8.0 CPU（例如 Snapdragon 662）一載入就 SIGILL，整個 App 當掉且無法 catch。
// 這裡以與 fllama（LlamaContext.kt）相同的規則先判斷，會落到 libfllama_v8.so 的裝置就不載入。
// armeabi-v7a 沒有編出 fllama（CMake 只建 arm64-v8a 與 x86_64），同樣視為不支援。
bool fllamaSupportsCpu(String cpuinfo, String dartPlatformVersion) {
  if (dartPlatformVersion.contains('android_x64')) return true;
  if (!dartPlatformVersion.contains('android_arm64')) return false;
  final features = cpuinfo
      .split('\n')
      .where((line) => line.startsWith('Features'))
      .join(' ');
  bool has(String f) => features.contains(f);
  final hasFp16 = has('fp16') || has('fphp');
  final hasDotProd = has('dotprod') || has('asimddp');
  final isAtLeastArmV82 = has('asimd') && has('crc32') && has('aes');
  final isAtLeastArmV84 = has('dcpop') && has('uscat');
  return hasFp16 && (isAtLeastArmV82 || (isAtLeastArmV84 && hasDotProd));
}

Future<bool>? _fllamaSupported;

/// 這支手機能不能載入 fllama（結果不會變，只讀一次 /proc/cpuinfo）
Future<bool> fllamaSupportedOnThisDevice() => _fllamaSupported ??= () async {
      if (!Platform.isAndroid) return false;
      try {
        return fllamaSupportsCpu(
          await File('/proc/cpuinfo').readAsString(),
          Platform.version,
        );
      } catch (_) {
        return false;
      }
    }();

/// 這支手機或目前的設定用不了本地 LLM（CPU 不支援、還沒匯入模型），結果頁只顯示影像辨識結果
class LlmUnavailable implements Exception {
  const LlmUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

// 兩個引擎共用的取樣設定：fllama 的預設值（沿用 llama.rn），llama.cpp 引擎照用
const int _topK = 40;
const double _topP = 0.95;
const double _minP = 0.05;
// <|im_end|> 是 Qwen 的結束 token，<turn|> 是 Gemma 4 的（原生端遇到模型的結束 token 本來就會停，這裡是保險）；
// 回合開頭的標記避免模型自己開始下一輪對話，空行避免一直輸出空行。各自只會出現在對應模型的輸出裡，兩種格式共用一份
const List<String> _stopWords = ['<|im_end|>', '<|im_start|>', '<turn|>', '<|turn>', '\n\n\n'];

typedef LlmOutput = ({
  String text,
  int totalMs, // 送出 prompt 到原生端生成結束
  int? generatedTokens, // 引擎回報的生成 token 數（不含結束 token）
  int? promptTokens,
  int? reusedTokens, // 沿用 KV cache 的 prompt token 數（fllama 不回報）
  String? stopReason,
});

abstract interface class LlmBackend {
  /// 開發者模式顯示用的補充資訊（llama.cpp 用到的 CPU 指令集）
  String? get detail;

  Future<int> countTokens(String text);

  /// 只把 prompt 算進 KV cache，不產生文字
  Future<void> prefill(String prompt);

  Future<LlmOutput> complete(
    String prompt,
    LlmParams params,
    void Function(String token) onToken,
  );

  Future<void> stop();

  Future<void> close();
}

class FllamaBackend implements LlmBackend {
  FllamaBackend._(this._fllama, this._contextId);

  final Fllama _fllama;
  final double _contextId;

  @override
  String? get detail => null;

  static Future<FllamaBackend> load(String modelPath) async {
    if (!await fllamaSupportedOnThisDevice()) {
      throw const LlmUnavailable('這支手機的 CPU 不支援 fllama（需 ARMv8.2 且支援 fp16），請改用 llama.cpp 引擎');
    }
    final fllama = Fllama.instance();
    if (fllama == null) throw StateError('Fllama 實例無法建立');
    // use_mlock 在 Android 上會因 RLIMIT_MEMLOCK 太小而失敗，只多一條警告
    final initRes = await fllama.initContext(
      modelPath,
      nCtx: ChatPrompt.contextSize,
      nGpuLayers: 0,
      useMlock: false,
    );
    if (initRes == null || !initRes.containsKey('contextId')) {
      throw StateError('Context 初始化失敗: $initRes');
    }
    return FllamaBackend._(fllama, (initRes['contextId'] as num).toDouble());
  }

  // Qwen 的 BPE 對繁體字常切成多個 token，字數不能當作 token 數，直接請模型斷詞
  @override
  Future<int> countTokens(String text) async {
    final tokens = (await _fllama.tokenize(_contextId, text: text))?['tokens'];
    return tokens is List ? tokens.length : text.length;
  }

  // nPredict 為 0：只計算 prompt，不產生文字
  @override
  Future<void> prefill(String prompt) =>
      _fllama.completion(_contextId, prompt: prompt, nPredict: 0);

  @override
  Future<LlmOutput> complete(
    String prompt,
    LlmParams params,
    void Function(String token) onToken,
  ) async {
    final text = StringBuffer();
    final sw = Stopwatch()..start();
    final subscription = _fllama.onTokenStream?.listen((data) {
      final result = data['result'];
      if (result is Map && result.containsKey('token')) {
        final String token = result['token']?.toString() ?? '';
        if (token.contains('<|im_end|>') || token.contains('<|im_start|>')) {
          return;
        }
        text.write(token);
        onToken(token);
      }
    });
    try {
      final res = await _fllama.completion(
        _contextId,
        prompt: prompt,
        temperature: params.temperature,
        penaltyRepeat: params.repeatPenalty,
        penaltyLastN: params.penaltyLastN,
        nPredict: params.maxAnswerTokens,
        topK: _topK,
        topP: _topP,
        minP: _minP,
        stop: _stopWords,
        emitRealtimeCompletion: true,
      );
      final totalMs = sw.elapsedMilliseconds; // 不含下面等串流 token 收尾的 300 ms
      await Future.delayed(const Duration(milliseconds: 300));
      if (text.isEmpty && res != null && res.containsKey('text')) {
        text.write(res['text']?.toString() ?? '');
      }
      final stopReason = LlmRunStats.stopReasonOf(res);
      final predicted = res?['tokens_predicted'] as int?;
      return (
        text: text.toString(),
        totalMs: totalMs,
        // fllama 把結束 token（或含停止詞的 token）也算進 tokens_predicted，與 llama.cpp 引擎對齊扣掉
        generatedTokens: predicted == null
            ? null
            : stopReason == LlmRunStats.stopByLimit || predicted == 0
            ? predicted
            : predicted - 1,
        promptTokens: res?['tokens_evaluated'] as int?,
        reusedTokens: null,
        stopReason: stopReason,
      );
    } finally {
      await subscription?.cancel();
    }
  }

  @override
  Future<void> stop() => _fllama.stopCompletion(contextId: _contextId);

  @override
  Future<void> close() => _fllama.releaseContext(_contextId);
}

class LlamaCppBackend implements LlmBackend {
  LlamaCppBackend._(this.detail) {
    _subscription = _events
        .receiveBroadcastStream()
        .listen((piece) => _onToken?.call(piece as String));
  }

  static const _methods = MethodChannel('oneleaf/llm');
  static const _events = EventChannel('oneleaf/llm/tokens');
  // 與 oneleaf_llama.cpp 的 StopReason 對應
  static const Map<int, String> _stopReasons = {
    0: LlmRunStats.stopByLimit,
    1: '模型結束',
    2: '停止詞',
    3: '中斷',
  };

  @override
  final String detail; // llama_print_system_info()
  late final StreamSubscription<dynamic> _subscription;
  void Function(String)? _onToken;
  // 生成編號在整個 App 裡不重複。切換模型會換一個 LlamaCppBackend，編號若跟著從 1 重來，
  // Kotlin 端記著的舊停止請求（例如回答到一半離開頁面）會讓新模型同編號的生成一開始就被當成已停止：
  // 0.8 第二輪實測，換成官方模型後第一輪 0 ms 就結束、回答空白
  static int _nextId = 0;
  int? _activeId;

  static Future<LlamaCppBackend> load(String modelPath) async {
    try {
      final info = await _methods.invokeMethod<String>('load', {
        'path': modelPath,
        'contextSize': ChatPrompt.contextSize,
        'threads': LlmEngine.threads,
      });
      debugPrint('🦙 llama.cpp：$info');
      return LlamaCppBackend._(info?.trim() ?? '');
    } on PlatformException catch (e) {
      if (e.code == 'unavailable') throw LlmUnavailable(e.message ?? '無法載入 llama.cpp');
      rethrow;
    }
  }

  @override
  Future<int> countTokens(String text) async =>
      await _methods.invokeMethod<int>('countTokens', {'text': text}) ?? text.length;

  @override
  Future<void> prefill(String prompt) =>
      _methods.invokeMethod<int>('prefill', {'prompt': prompt});

  @override
  Future<LlmOutput> complete(
    String prompt,
    LlmParams params,
    void Function(String token) onToken,
  ) async {
    final id = ++_nextId;
    _activeId = id;
    _onToken = onToken;
    final sw = Stopwatch()..start();
    try {
      final r = await _methods.invokeMapMethod<String, Object?>('generate', {
        'id': id,
        'prompt': prompt,
        'maxTokens': params.maxAnswerTokens,
        'temperature': params.temperature,
        'repeatPenalty': params.repeatPenalty,
        'penaltyLastN': params.penaltyLastN,
        'topK': _topK,
        'topP': _topP,
        'minP': _minP,
        'stop': _stopWords,
      });
      int? n(String key) => (r?[key] as num?)?.toInt();
      return (
        // 以原生端累積的完整文字為準，串流只用來即時顯示
        text: r?['text'] as String? ?? '',
        totalMs: sw.elapsedMilliseconds,
        generatedTokens: n('generatedTokens'),
        promptTokens: n('promptTokens'),
        reusedTokens: n('reusedTokens'),
        stopReason: _stopReasons[n('stopReason')],
      );
    } finally {
      _onToken = null;
      _activeId = null;
    }
  }

  @override
  Future<void> stop() async {
    final id = _activeId;
    if (id != null) await _methods.invokeMethod<void>('stop', {'id': id});
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await _methods.invokeMethod<void>('free');
  }
}

// 引擎與模型只建立一次、不再每次提問都釋放；開發者模式切換引擎或模型時先釋放舊的再載入，
// 記憶體不會同時放兩個模型。預熱時先把固定的 system prompt 算進 KV cache，
// 追問時上一輪的問答也還在快取裡（prompt 格式見 chat.dart 的 ChatPrompt）。
class LlmEngine {
  static const int threads = 4; // 兩個引擎相同；fllama 在 8 核心手機的預設也是 4

  LlmEngine._(this.runtime, this.model, this._backend);

  final LlmRuntime runtime; // 實際使用的引擎（不會是 auto）
  final LlmModel model;
  final LlmBackend _backend;
  Future<void> _queue = Future.value(); // 同一個 context 一次只跑一個 completion
  bool _generating = false;
  bool _closed = false;

  static ({LlmRuntime runtime, LlmModel model})? _currentKey;
  static Future<LlmEngine>? _current;

  // 開發者模式顯示用：尚未載入、載入中、就緒，或失敗原因
  static final ValueNotifier<String> status = ValueNotifier('尚未載入');
  // llama.cpp 引擎用到的 CPU 指令集（llama_print_system_info）
  static final ValueNotifier<String?> detail = ValueNotifier(null);
  // 換引擎或模型（釋放舊的、載入、預熱）還沒結束；參數調整頁在這段期間不接受新的選擇。
  // 原本每點一次就排一輪「釋放→載入→預熱」，連點幾次要等好幾輪，看起來像卡住
  static final ValueNotifier<bool> switching = ValueNotifier(false);

  /// 取得指定引擎與模型：與目前相同就沿用，不同就先釋放舊的再載入
  static Future<LlmEngine> forConfig(LlmRuntime runtime, LlmModel model) {
    final resolved = runtime.resolved;
    final key = (runtime: resolved, model: model);
    final current = _current;
    if (current != null && _currentKey == key) return current;
    _currentKey = key;
    switching.value = true;
    late final Future<LlmEngine> next;
    next = _replace(current, resolved, model).then((engine) {
      if (identical(_current, next)) switching.value = false;
      status.value = '就緒（${resolved.label}｜${model.shortLabel}）';
      detail.value = engine._backend.detail;
      return engine;
    }).catchError((Object e, StackTrace st) {
      if (identical(_current, next)) {
        _current = null; // 失敗時下次再試（例如匯入模型之後）
        _currentKey = null;
        switching.value = false;
      }
      status.value = '載入失敗：$e';
      Error.throwWithStackTrace(e, st);
    });
    return _current = next;
  }

  static void warmUp(LlmRuntime runtime, LlmModel model) {
    forConfig(runtime, model).then<void>(
      (_) {},
      onError: (Object e) => debugPrint('❌ LLM 預熱失敗: $e'),
    );
  }

  // 頁面關閉時中止生成，下一張照片不必等上一段回答跑完
  static void stopIfRunning() {
    _current?.then((engine) => engine._stop(), onError: (Object _) {});
  }

  static Future<LlmEngine> _replace(
    Future<LlmEngine>? previous,
    LlmRuntime runtime,
    LlmModel model,
  ) async {
    if (previous != null) {
      try {
        await (await previous)._close();
      } catch (_) {
        // 舊引擎本來就沒載入成功，不用釋放
      }
    }
    status.value = '載入中…（${runtime.label}｜${model.shortLabel}）';
    detail.value = null;
    return _create(runtime, model);
  }

  static Future<LlmEngine> _create(LlmRuntime runtime, LlmModel model) async {
    // 一定要在呼叫原生之前擋下：fllama 載入不支援的模型會讓整個 App 閃退，catch 不到
    if (runtime == LlmRuntime.fllama && !model.fllamaCompatible) {
      throw LlmUnavailable('fllama 不支援 ${model.shortLabel} 的模型架構，請改用 llama.cpp 引擎');
    }
    if (!await model.isInstalled()) {
      if (await BundledModel.model != model) {
        throw LlmUnavailable('尚未匯入語言模型 ${model.fileName}：請把檔案放到手機的 Download，再到「設定 → 語言模型」匯入');
      }
      // 內含模型的 APK 第一次啟動：先把模型複製到文件目錄（531 MB 約 1 分鐘）
      status.value = '複製內建的模型中…（${model.shortLabel}）';
      try {
        await BundledModel.extract(model);
      } on ModelImportException catch (e) {
        throw LlmUnavailable(e.message);
      }
      status.value = '載入中…（${runtime.label}｜${model.shortLabel}）';
    }
    final path = (await model.file()).path;
    final sw = Stopwatch()..start();
    final LlmBackend backend = runtime == LlmRuntime.llamaCpp
        ? await LlamaCppBackend.load(path)
        : await FllamaBackend.load(path);
    perfLog('llm init', sw);
    try {
      sw.reset();
      await backend.prefill(ChatPrompt.prefixFor(model.chatFormat));
      perfLog('llm prefix warm-up', sw);
    } catch (_) {
      await backend.close();
      rethrow;
    }
    return LlmEngine._(runtime, model, backend);
  }

  // 等手上的生成停下來再釋放
  Future<void> _close() async {
    _closed = true;
    await _stop();
    await _queue;
    await _backend.close();
  }

  Future<void> _stop() async {
    if (_generating) await _backend.stop();
  }

  /// 依先前的問答回答新問題，onToken 依序收到串流的文字片段；
  /// 回傳完整文字、這次的速度與實際送出的 prompt。
  Future<({String text, LlmRunStats stats, String prompt})> generate(
    List<ChatExchange> history,
    String question,
    void Function(String) onToken, {
    LlmParams params = const LlmParams(),
  }) {
    final result =
        _queue.then((_) => _complete(history, question, onToken, params));
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<({String text, LlmRunStats stats, String prompt})> _complete(
    List<ChatExchange> history,
    String question,
    void Function(String) onToken,
    LlmParams params,
  ) async {
    if (_closed) throw StateError('語言模型已切換，請重新提問');
    final fitted = await ChatPrompt.fit(
      history,
      question,
      _backend.countTokens,
      budget: ChatPrompt.promptBudget(params.maxAnswerTokens),
      format: model.chatFormat,
    );
    final sw = Stopwatch()..start();
    int? firstTokenMs;
    int? lastTokenMs;
    int pieces = 0;
    final LlmOutput out;
    _generating = true;
    try {
      out = await _backend.complete(fitted.prompt, params, (token) {
        lastTokenMs = sw.elapsedMilliseconds;
        firstTokenMs ??= lastTokenMs;
        pieces++;
        onToken(token);
      });
    } finally {
      _generating = false;
    }
    final stats = LlmRunStats(
      // 串流片段不等於 token：被拆成兩個 token 的中文字要湊齊才送出，以引擎回報的數字為準
      tokens: out.generatedTokens ?? pieces,
      firstTokenMs: firstTokenMs,
      lastTokenMs: lastTokenMs,
      totalMs: out.totalMs,
      promptTokens: out.promptTokens,
      reusedTokens: out.reusedTokens,
      stopReason: out.stopReason,
      historyTurns: fitted.turns,
    );
    debugPrint('[PERF] llm ${runtime.name} ${stats.summary}');
    return (text: out.text, stats: stats, prompt: fitted.prompt);
  }
}
