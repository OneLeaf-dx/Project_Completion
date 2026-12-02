import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'app_settings.dart';
import 'detection/engine.dart';
import 'dev_mode.dart';
import 'llm_engine.dart';
import 'llm_models.dart';
import 'rag.dart';

// App 進入點：畫面在 app.dart 與 views/，偵測在 detection/，問答在 chat.dart、rag.dart、llm_engine.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SettingsStore();
  final container = ProviderContainer(
    overrides: [
      settingsStoreProvider.overrideWithValue(store),
      initialSettingsProvider.overrideWithValue(await store.read()),
    ],
  );
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CitrusGuardApp(),
    ),
  );
  // 第一個畫面出來後才預熱模型，不拖慢啟動
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => _warmUpEngines(container.read(effectiveParamsProvider)),
  );
}

// 偵測先（數百毫秒），LLM 後（載入模型、預算 system prompt 會占用 CPU 數秒）；
// 知識庫只有 34 筆，順便先讀進來
Future<void> _warmUpEngines(DevParams params) async {
  try {
    await DetectionEngine.forModel(params.detectorModel);
  } catch (e) {
    debugPrint('❌ YOLO 預熱失敗: $e');
  }
  KnowledgeBase.instance.then<void>(
    (_) {},
    onError: (Object e) => debugPrint('❌ 知識庫載入失敗: $e'),
  );
  // 要在開始複製內含的模型之前，才不會刪到這次正在寫的暫存檔
  await BundledModel.cleanStaleTemps();
  LlmEngine.warmUp(params.llmRuntime, params.llmModel);
}
