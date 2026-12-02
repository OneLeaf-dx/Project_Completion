import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'chat.dart';

// ==========================================
// 語言模型檔（GGUF）
// ==========================================
// App 0.8 起不打包進 APK（491 MB 讓 APK 超過 500 MB），改由使用者從手機的 Download 匯入一次，
// 存在應用程式文件目錄。匯入時以 SHA-256 確認是已知的模型檔：D:\Downloads 的
// Qwen2.5-0.5B-Instruct.Q4_K_M.gguf 檔名像官方基礎模型，中繼資料卻寫著 Citrus，只看檔名會認錯。
// 0.9.4 起每版另附一個內含預設模型的 APK，第一次啟動時自動複製到同一個位置（見下方的 BundledModel）
enum LlmModel {
  // 0.8.8～0.8.9 的預設：Qwen2.5-0.5B-Instruct 重新微調，訓練 prompt 由 App 的程式產生（tools/sft），
  // 與 App 送出的一字不差（知識庫 v2.2 切片、卡片與自己打的問句）；88 題評測可直接用 v5 4 題 → v6 63 題
  citrusSlmV6(
    'citrus-slm-v6-q4_k_m.gguf',
    'citrus-slm v6（柑橘微調）',
    'citrus v6',
    '2e7304708a4a2d66c9394d8cbef5a243f90f9de479b5fee36bb634f90560e6b7',
    397807488,
  ),
  // 0.8.10 起的預設：針對 0.8.8 實測的系統性錯誤補訓練資料（tools/sft/data/train_v61.jsonl，386 題）；
  // 88 題評測 Claude 判定可直接用 v6 66 題 → Q8_0 74 題；0.8.9 兩位組員實測人工判讀可用 34/52 → 45/52
  citrusSlmV61Q8(
    'citrus-slm-v6.1-q8_0.gguf',
    'citrus-slm v6.1 Q8_0（柑橘微調）',
    'citrus v6.1 Q8',
    'ef8e0a52ad78eeac496350192c63abaf34979ccc17119819e90b0b452c633869',
    531067872,
  ),
  // 0.8.9 的候選（只在開發者模式切換）：底模型換成 Qwen3-0.6B（28 層、8 組 KV head），KV cache 約為 Qwen2.5-0.5B 的 9 倍
  citrusSlmV61Qwen3(
    'citrus-slm-v6.1-qwen3-q4_k_m.gguf',
    'citrus-slm v6.1 Qwen3-0.6B（候選）',
    'citrus v6.1 Qwen3',
    '52f13158983aec9e2eb1d3b5613431172ea210dca5c43e1b9677840577798cec',
    396704544,
  ),
  // 0.9.3 平板測試用的候選（只在開發者模式切換）：競賽禁用 Qwen 底模型，改用 Gemma 4 E2B 以同一份
  // train_v61.jsonl 微調；88 題評測平均正確率 v6.1 Q8_0 75.0% → 85.2%，但檔案 3.4 GB、Colab CPU 上慢 3 倍
  // （tools/sft/runs/gemma/results.md）。對話格式是 Gemma 4 的回合標記，不是 ChatML
  citrusGemma4E2b(
    'citrus-slm-gemma4-e2b-q4_k_m.gguf',
    'citrus-slm Gemma 4 E2B（候選）',
    'citrus Gemma4 E2B',
    '6b5c459ea5be315aaa3de45e269f092b9be39f84e339b495ecd71f022a0c2892',
    3416119872,
  ),
  citrusSlmV5(
    'citrus-slm-v5-q4_k_m.gguf',
    'citrus-slm v5（柑橘微調）',
    'citrus v5',
    '3fccd10cf0bea1d5fa1321990784c1468091aeb71fc8743d26fc8df245a577ec',
    397807648,
  ),
  // 0.3–0.7 打包在 APK 裡的官方模型；裝過舊版的手機文件目錄裡已經有這個檔案，不用重新匯入
  qwenBase(
    'qwen2.5-0.5b-instruct-q4_k_m.gguf',
    'Qwen2.5-0.5B-Instruct（官方，未微調）',
    'Qwen 官方',
    '74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db',
    491400032,
  );

  const LlmModel(this.fileName, this.label, this.shortLabel, this.sha256, this.bytes);

  final String fileName;
  final String label;
  final String shortLabel; // 「參數已調整」等一行摘要用
  final String sha256;
  final int bytes;

  String get sizeLabel => '${(bytes / 1e6).round()} MB';

  /// fllama 0.0.1 內附的舊 llama.cpp 只認得 qwen2（gemma 也只到 gemma2）：載入 Qwen3 失敗後沒有檢查就讀模型資訊，
  /// 整個 App 直接 SIGSEGV（2026-10-06、10-07 平板當機紀錄），而且設定會存檔，之後一開 App 就閃退
  bool get fllamaCompatible => this != citrusSlmV61Qwen3 && this != citrusGemma4E2b;

  ChatFormat get chatFormat => this == citrusGemma4E2b ? ChatFormat.gemma4 : ChatFormat.chatml;

  static LlmModel? bySha256(String sha256) {
    final hash = sha256.toLowerCase();
    for (final m in values) {
      if (m.sha256 == hash) return m;
    }
    return null;
  }

  Future<File> file() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/$fileName');

  /// 只比對大小：開 App 時不值得把 400 MB 重新算一次雜湊（匯入時已經驗過）
  Future<bool> isInstalled() async {
    try {
      final f = await file();
      return await f.exists() && await f.length() == bytes;
    } catch (_) {
      return false; // 非 Android 或測試環境
    }
  }
}

// 已匯入的模型；匯入後 invalidate 重新檢查，內含的模型複製完（進度回到 null）也重新檢查
final installedModelsProvider = FutureProvider<Set<LlmModel>>((ref) async {
  void recheck() {
    if (BundledModel.progress.value == null) ref.invalidateSelf();
  }

  BundledModel.progress.addListener(recheck);
  ref.onDispose(() => BundledModel.progress.removeListener(recheck));
  return {
    for (final model in LlmModel.values)
      if (await model.isInstalled()) model,
  };
});

// ==========================================
// LLM 執行引擎
// ==========================================
// 兩者用相同的 prompt、context、執行緒數與取樣參數，速度與回答可以直接比較（實作見 llm_engine.dart）
enum LlmRuntime {
  auto('自動', '一律用 llama.cpp：0.8 在天璣 8300 實測，prompt 處理與解碼都比 fllama 快約 3 倍'),
  fllama(
    'fllama',
    'fllama 0.0.1：較舊的 llama.cpp，依 CPU 載入 fp16／dotprod／i8mm 版本；ARMv8.0 的手機不能用',
  ),
  llamaCpp(
    'llama.cpp',
    'llama_flutter_android 0.2.6 編出的新版 llama.cpp：只用 ARMv8.0 指令，所有 arm64 手機都能跑，但用不到 dotprod／i8mm',
  );

  const LlmRuntime(this.label, this.note);

  final String label;
  final String note;

  /// 實際使用的引擎。「自動」一律用 llama.cpp：天璣 8300 上首字約 4.4 秒、解碼 29 tok/s，
  /// fllama 是 13 秒、10 tok/s；它也是 ARMv8.0 手機（例如 Snapdragon 662）唯一能用的引擎
  LlmRuntime get resolved => this == auto ? llamaCpp : this;
}

class ModelImportException implements Exception {
  ModelImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

const _modelsChannel = MethodChannel('oneleaf/models');

// 原生端複製時回報的進度：匯入（importProgress）與複製內含的模型（extractProgress）共用一個 channel，
// 可能同時進行，各自登記自己的方法名稱
final _progressListeners = <String, void Function(double progress)>{};

void _listenProgress(String method, void Function(double progress)? listener) {
  if (listener == null) {
    _progressListeners.remove(method);
  } else {
    _progressListeners[method] = listener;
  }
  _modelsChannel.setMethodCallHandler(
    _progressListeners.isEmpty
        ? null
        : (call) async => _progressListeners[call.method]?.call((call.arguments as num).toDouble()),
  );
}

// 以系統的檔案選擇器（Storage Access Framework）挑 GGUF：Android 11 起 App 不能直接讀
// 別的 App 放在 Download 的非媒體檔，由使用者挑選則不需要任何儲存權限。
// 複製與計算 SHA-256 在 MainActivity 一次完成，進度透過 importProgress 回報
class ModelImporter {
  /// 回傳匯入的模型；使用者取消時回傳 null
  static Future<LlmModel?> pickAndImport({void Function(double progress)? onProgress}) async {
    final dir = (await getApplicationDocumentsDirectory()).path;
    _listenProgress('importProgress', onProgress);
    try {
      final result = await _modelsChannel.invokeMapMethod<String, Object?>(
        'importModel',
        {'destDir': dir},
      );
      if (result == null) return null;
      final tmp = File(result['path'] as String);
      final model = LlmModel.bySha256(result['sha256'] as String);
      if (model == null) {
        await tmp.delete();
        throw ModelImportException(
          '「${result['name']}」不是已知的模型檔（SHA-256 不符）。'
          '請匯入 ${LlmModel.values.map((m) => m.fileName).join(' 或 ')}',
        );
      }
      await tmp.rename('$dir/${model.fileName}');
      debugPrint('📦 已匯入 ${model.fileName}（${result['bytes']} bytes）');
      return model;
    } on PlatformException catch (e) {
      throw ModelImportException('匯入失敗：${e.message}');
    } finally {
      _listenProgress('importProgress', null);
    }
  }
}

// ==========================================
// 內含語言模型的 APK
// ==========================================
// 0.9.4 起每版發兩個 APK：不含模型的（由使用者匯入，同 0.8）與內含預設模型的（免另外下載模型檔）。
// 後者把 GGUF 放在 Android 的 assets/models（android/app/build.gradle.kts 的 bundledModel）；llama.cpp 以檔案路徑
// mmap 模型，讀不到 APK 裡的檔案，所以第一次要用到時複製到文件目錄，之後和匯入的完全相同。
// 0.3–0.7 是用 rootBundle.load 把整個檔案讀進記憶體再寫出，531 MB 對 RAM 3.6 GB 的手機太吃緊，改由原生端串流複製
class BundledModel {
  static Future<LlmModel?>? _model;
  static Future<void>? _extracting;

  /// 這個 APK 內含的模型；不含模型的 APK、非 Android 或測試環境回傳 null
  static Future<LlmModel?> get model => _model ??= _find();

  /// 複製進度 0–1，沒有在複製時為 null；結果頁與設定頁顯示用
  static final ValueNotifier<double?> progress = ValueNotifier(null);

  @visibleForTesting
  static void reset() => _model = null;

  /// 原生端複製（bundled）與匯入（import）用的暫存檔
  static const staleTempNames = ['bundled.gguf.tmp', 'import.gguf.tmp'];

  /// 複製或匯入到一半 App 被關掉時，暫存檔會留在文件目錄；改裝不含模型的 APK 後不會再複製，
  /// 最多 500 多 MB 的檔案就一直留著（0.9.5 平板實測）。啟動時、還沒開始複製與匯入前清掉
  static Future<void> cleanStaleTemps() async {
    try {
      await cleanStaleTempsIn((await getApplicationDocumentsDirectory()).path);
    } catch (e) {
      debugPrint('⚠️ 清理暫存檔失敗: $e');
    }
  }

  @visibleForTesting
  static Future<void> cleanStaleTempsIn(String dir) async {
    if (_extracting != null) return; // 正在複製的暫存檔不能刪
    for (final name in staleTempNames) {
      final file = File('$dir/$name');
      if (!await file.exists()) continue;
      final bytes = await file.length();
      await file.delete();
      debugPrint('🧹 清掉上次中斷時留下的 $name（$bytes bytes）');
    }
  }

  static Future<LlmModel?> _find() async {
    try {
      final info = await _modelsChannel.invokeMapMethod<String, Object?>('bundledModel');
      if (info == null) return null;
      for (final m in LlmModel.values) {
        if (m.fileName == info['name'] && m.bytes == info['bytes']) return m;
      }
      debugPrint('⚠️ APK 內含的 ${info['name']}（${info['bytes']} bytes）不是已知的模型檔');
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 把內含的 [model] 複製到文件目錄並以 SHA-256 確認內容；同時只會有一份複製在進行
  static Future<void> extract(LlmModel model) => _extracting ??= getApplicationDocumentsDirectory()
      .then((dir) => extractTo(dir.path, model))
      .whenComplete(() => _extracting = null);

  @visibleForTesting
  static Future<void> extractTo(String dir, LlmModel model) async {
    progress.value = 0;
    _listenProgress('extractProgress', (p) => progress.value = p);
    try {
      final result = await _modelsChannel.invokeMapMethod<String, Object?>(
        'extractBundledModel',
        {'destDir': dir},
      );
      final tmp = File(result!['path'] as String);
      if (result['sha256'] != model.sha256) {
        await tmp.delete();
        throw ModelImportException('內建的語言模型 ${model.fileName} 複製後內容不符，請重新安裝 App');
      }
      await tmp.rename('$dir/${model.fileName}');
      debugPrint('📦 已複製內建的 ${model.fileName}（${result['bytes']} bytes）');
    } on PlatformException catch (e) {
      throw ModelImportException('內建的語言模型複製失敗：${e.message}');
    } finally {
      _listenProgress('extractProgress', null);
      progress.value = null;
    }
  }
}
