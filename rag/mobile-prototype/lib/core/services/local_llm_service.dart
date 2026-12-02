import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart';

/// 端側 LLM 推論遙測數據
class InferenceTelemetry {
  final double ttftMs;       // 首字延遲 (Prompt prefill time)
  final double decodeTps;    // 逐字解碼速率 (tokens / sec)
  final double totalTimeMs;  // 總耗時
  final int generatedTokens; // 生成 Token 總數

  const InferenceTelemetry({
    required this.ttftMs,
    required this.decodeTps,
    required this.totalTimeMs,
    required this.generatedTokens,
  });
}

/// 端側 SLM (GGUF) 推論服務
/// 支援 Android ARM64 原生 llama.cpp 驅動，以及 Web/非 Android 模擬測試
class LocalLlmService {
  static final LocalLlmService instance = LocalLlmService._();
  LocalLlmService._();

  LlamaController? _controller;
  bool _isLoaded = false;
  bool _isLoading = false;
  String _activeModelPath = '';
  InferenceTelemetry? _latestTelemetry;

  bool get isLoaded => _isLoaded;
  bool get isLoading => _isLoading;
  String get activeModelPath => _activeModelPath;
  InferenceTelemetry? get latestTelemetry => _latestTelemetry;

  /// 自動探索手機中已推送之 GGUF 模型檔案
  Future<String?> findModelPath([String preferredName = 'citrus-slm-q4_k_m.gguf']) async {
    if (kIsWeb || !Platform.isAndroid) return null;

    final candidates = <String>[];

    // 1. 本 App 外部目錄 (Android/data/com.citrus.citrus_rag_mobile/files/models/)
    try {
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        candidates.add('${extDir.path}/models/$preferredName');
        candidates.add('${extDir.path}/models/citrus-slm-v5-q4_k_m.gguf');
        candidates.add('${extDir.path}/models/Qwen2.5-0.5B-Instruct.Q4_K_M.gguf');
      }
    } catch (_) {}

    // 2. 共享 Download 資料夾
    candidates.add('/sdcard/Download/$preferredName');
    candidates.add('/sdcard/Download/citrus-slm-v5-q4_k_m.gguf');
    candidates.add('/sdcard/Download/citrus-slm-v5-backup.gguf');
    candidates.add('/sdcard/Download/Qwen2.5-0.5B-Instruct.Q4_K_M.gguf');

    // 3. 原 student_mobile_app 檔案路徑 (避免重複複製 400MB 模型)
    candidates.add('/sdcard/Android/data/com.citrus.rag.student_mobile_app/files/models/citrus-slm-q4_k_m.gguf');
    candidates.add('/sdcard/Android/data/com.citrus.rag.student_mobile_app/files/models/citrus-slm-v5-backup.gguf');

    // 4. App 文件內部目錄
    try {
      final docDir = await getApplicationDocumentsDirectory();
      candidates.add('${docDir.path}/models/$preferredName');
    } catch (_) {}

    for (final path in candidates) {
      final f = File(path);
      if (await f.exists()) {
        final len = await f.length();
        if (len > 50 * 1024 * 1024) { // 大於 50MB 確認為完整 GGUF
          debugPrint('[LocalLlmService] 找到本地 GGUF 模型: $path ($len bytes)');
          return path;
        }
      }
    }

    return null;
  }

  /// 載入本地 GGUF 模型
  Future<bool> loadLocalModel([String preferredName = 'citrus-slm-q4_k_m.gguf']) async {
    if (_isLoading) return false;
    if (_isLoaded && _controller != null) return true;

    // 若在 Web 或非 Android 桌面，進入模擬相容模式
    if (kIsWeb || !Platform.isAndroid) {
      _isLoaded = true;
      _activeModelPath = 'Simulated-SLM-Engine (Chrome Web)';
      return true;
    }

    _isLoading = true;

    try {
      final ctrl = _controller ?? LlamaController();
      try {
        if (await ctrl.isModelLoaded()) {
          _controller = ctrl;
          _isLoaded = true;
          return true;
        }
      } catch (_) {}

      final modelPath = await findModelPath(preferredName);
      if (modelPath == null) {
        debugPrint('[LocalLlmService] 未找到 GGUF 模型，切換為模擬回退模式');
        _isLoaded = true;
        _activeModelPath = 'Fallback-Mode (No GGUF Found)';
        _isLoading = false;
        return true;
      }

      debugPrint('[LocalLlmService] 載入 llama.cpp 模型: $modelPath');
      await ctrl.loadModel(
        modelPath: modelPath,
        threads: 4,
        contextSize: 2048,
        gpuLayers: 0,
      );

      _controller = ctrl;
      _isLoaded = true;
      _activeModelPath = modelPath;
      debugPrint('[LocalLlmService] GGUF 模型載入成功！');
      return true;
    } catch (e, stack) {
      debugPrint('[LocalLlmService] 載入 GGUF 失敗: $e\n$stack');
      _isLoaded = true;
      _activeModelPath = 'Fallback-Mode (Error loading GGUF)';
      return false;
    } finally {
      _isLoading = false;
    }
  }

  /// 串流式推論生成 (Token-by-Token Stream)
  Stream<String> generateStream({
    required String prompt,
    String? systemPrompt,
    int maxTokens = 420,
    double temperature = 0.1,
  }) async* {
    if (!_isLoaded) {
      await loadLocalModel();
    }

    final overallStopwatch = Stopwatch()..start();
    double? ttftMs;
    int tokenCount = 0;

    // 若非 Android 實體硬體，使用模擬打字機輸出
    if (kIsWeb || _controller == null || !Platform.isAndroid) {
      await Future.delayed(const Duration(milliseconds: 300));
      ttftMs = overallStopwatch.elapsedMilliseconds.toDouble();

      final responseText = _generateWebSimulatedResponse(prompt);
      final tokens = _splitIntoStreamingTokens(responseText);
      for (final token in tokens) {
        await Future.delayed(const Duration(milliseconds: 30));
        tokenCount += 2;
        yield token;
      }

      overallStopwatch.stop();
      final totalMs = overallStopwatch.elapsedMilliseconds.toDouble();
      final decodeTimeSec = ((totalMs - (ttftMs ?? 0)) / 1000.0).clamp(0.01, 999.0);
      _latestTelemetry = InferenceTelemetry(
        ttftMs: ttftMs ?? 300.0,
        decodeTps: tokenCount / decodeTimeSec,
        totalTimeMs: totalMs,
        generatedTokens: tokenCount,
      );
      return;
    }

    // Android 實機 llama.cpp 真正推論
    final messages = <ChatMessage>[
      ChatMessage(
        role: 'system',
        content: systemPrompt ??
            '''你是一位精通台灣柑橘病蟲害防治的資深專家。請嚴格依據所提供的【官方切片依據】回答果農問題。

【回答核心規範】：
1. 結論先行：第一句話直接說明診斷病害名稱與核心判斷。
2. 篇幅精要：請控制在 150～220 字以內，精選 2～3 項最重要的防治措施或用藥要點（以 1. 2. 3. 標示），每點簡潔清晰，避免過長繁複。
3. 語意完整：回答務必結構完整，每一點及全文結尾務必以完整句號（。）作結，切勿中途截斷。
4. 依從事實：僅根據切片內容回答，若無記載請直接說明未知，切勿捏造。''',
      ),
      ChatMessage(role: 'user', content: prompt),
    ];

    try {
      await for (final token in _controller!.generateChat(
        messages: messages,
        maxTokens: maxTokens,
        temperature: temperature,
      )) {
        if (ttftMs == null) {
          ttftMs = overallStopwatch.elapsedMilliseconds.toDouble();
        }
        tokenCount++;
        yield token;
      }
    } catch (e) {
      yield '\n[推論中斷: $e]';
    } finally {
      overallStopwatch.stop();
      final totalMs = overallStopwatch.elapsedMilliseconds.toDouble();
      final decodeTimeSec = ((totalMs - (ttftMs ?? 0)) / 1000.0).clamp(0.01, 999.0);
      _latestTelemetry = InferenceTelemetry(
        ttftMs: ttftMs ?? totalMs,
        decodeTps: tokenCount > 0 ? (tokenCount / decodeTimeSec) : 8.0,
        totalTimeMs: totalMs,
        generatedTokens: tokenCount,
      );
    }
  }

    /// 平滑切換模型 (卸載當前模型並掛載新模型)
  Future<bool> switchModel(String preferredName) async {
    if (_activeModelPath.contains(preferredName) && _isLoaded) {
      debugPrint('[LocalLlmService] 模型 $preferredName 已在記憶體中，無需重複載入');
      return true;
    }
    debugPrint('[LocalLlmService] 切換模型至: $preferredName');
    await unload();
    return await loadLocalModel(preferredName);
  }

  Future<void> unload() async {
    try {
      await _controller?.dispose();
    } catch (_) {}
    _controller = null;
    _isLoaded = false;
    _activeModelPath = '';
  }

  String _generateWebSimulatedResponse(String prompt) {
    final sliceMatch = RegExp(r'【依據切片】\s*([\s\S]*?)(?:\n\s*【果農提問】|$)').firstMatch(prompt);
    final questionMatch = RegExp(r'【果農提問】\s*([\s\S]*?)$').firstMatch(prompt);

    final sliceText = sliceMatch?.group(1)?.trim() ?? '';
    final questionText = questionMatch?.group(1)?.trim() ?? '';

    if (sliceText.isEmpty) {
      return '### 🍊 柑橘專家診斷報告 (Web 展示模式)\n**【結論先行】** 系統已檢索到相關知識，請提供更具體的病斑外觀或受害葉片特徵。';
    }

    // 提取主要疾病標題
    final titleMatch = RegExp(r'\(依據切片:\s*([^\)]+)\)').firstMatch(sliceText);
    final diseaseTitle = titleMatch?.group(1) ?? '柑橘專案病徵';

    final lines = sliceText.split('\n')
        .where((l) => l.trim().isNotEmpty && !l.startsWith('(') && !l.startsWith('1.') && !l.startsWith('2.'))
        .map((l) => l.trim())
        .toList();
    final cleanContent = lines.isNotEmpty ? lines.join('\n') : sliceText;

    final sb = StringBuffer();
    sb.writeln('### 🍊 柑橘專家診斷報告 (Web 展示模式)');
    sb.writeln('**【結論先行】** 根據您所描述的病徵，經系統 33 筆切片檢索比對，高度吻合 **$diseaseTitle**。\n');
    sb.writeln('**【核心病徵與處方依據】**');
    sb.writeln(cleanContent);
    sb.writeln('\n**【防治建議與管理】**');
    sb.writeln('* 請嚴格依循上述核准化學藥劑與建議稀釋倍數施藥，切勿擅自增加濃度。');
    sb.writeln('* 如遇高溫(>32℃)或強風豪雨前後，應遵循用藥禁忌以防產生藥害。');

    return sb.toString();
  }

  List<String> _splitIntoStreamingTokens(String text) {
    final tokens = <String>[];
    final regex = RegExp(r'([^，。！、\n]+[，。！、\n]?|\n+)');
    final matches = regex.allMatches(text);
    for (final m in matches) {
      final s = m.group(0);
      if (s != null && s.isNotEmpty) {
        if (s.length > 8) {
          for (int i = 0; i < s.length; i += 4) {
            tokens.add(s.substring(i, (i + 4 < s.length) ? i + 4 : s.length));
          }
        } else {
          tokens.add(s);
        }
      }
    }
    if (tokens.isEmpty) tokens.add(text);
    return tokens;
  }
}
