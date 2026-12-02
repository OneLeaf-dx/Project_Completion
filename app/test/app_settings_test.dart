import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/app_settings.dart';
import 'package:oneleaf/chat.dart';
import 'package:oneleaf/dev_mode.dart';
import 'package:oneleaf/llm_models.dart';

// 記憶體版設定檔，記錄寫入次數
class _MemoryStore extends SettingsStore {
  final Map<String, Object?> data = {};
  int writes = 0;

  @override
  Future<Map<String, Object?>> read() async => {...data};

  @override
  Future<void> write(String key, Object? value) async {
    writes++;
    data[key] = value;
  }
}

ProviderContainer _container(_MemoryStore store, [Map<String, Object?>? initial]) =>
    ProviderContainer.test(
      overrides: [
        settingsStoreProvider.overrideWithValue(store),
        initialSettingsProvider.overrideWithValue(initial ?? const {}),
      ],
    );

void main() {
  group('DevParams', () {
    test('JSON 來回轉換不失真', () {
      const params = DevParams(
        detectorModel: DetectorModel.fp32i320,
        scoreThreshold: 0.4,
        llmRuntime: LlmRuntime.llamaCpp,
        llmModel: LlmModel.qwenBase,
        llm: LlmParams(temperature: 0.1, repeatPenalty: 1.1, penaltyLastN: 32, maxAnswerTokens: 450),
        ragEnabled: false,
        ragTopK: 3,
        exportPhoto: false,
      );
      final restored = DevParams.fromJson(params.toJson());
      expect(restored.toJson(), params.toJson());
    });

    test('缺少或型別不對的欄位用預設值', () {
      final params = DevParams.fromJson({
        'detectorModel': '不存在的模型',
        'scoreThreshold': 'abc',
        'llmRuntime': 'mlc',
        'llmModel': 42,
        'llm': {'temperature': 0.5},
      });
      expect(params.detectorModel, DetectorModel.fp32i640);
      expect(params.llmRuntime, LlmRuntime.auto);
      expect(params.llmModel, LlmModel.citrusSlmV61Q8);
      expect(params.scoreThreshold, DevParams.defaultScoreThreshold);
      expect(params.llm.temperature, 0.5);
      expect(params.llm.repeatPenalty, const LlmParams().repeatPenalty);
      expect(DevParams.fromJson(null).toJson(), const DevParams().toJson());
    });

    test('列出與預設不同、會影響結果的項目（附原圖不算）', () {
      expect(const DevParams().changesFromDefault(), isEmpty);
      expect(const DevParams(exportPhoto: false).changesFromDefault(), isEmpty);
      expect(
        const DevParams(
          detectorModel: DetectorModel.w8a32i640,
          scoreThreshold: 0.4,
          llm: LlmParams(repeatPenalty: 1.18),
        ).changesFromDefault(),
        ['模型 w8a32@640', '門檻 0.40', '重複懲罰 1.18'],
      );
      expect(
        const DevParams(llmRuntime: LlmRuntime.fllama, llmModel: LlmModel.qwenBase).changesFromDefault(),
        ['引擎 fllama', '語言模型 Qwen 官方'],
      );
      // 「自動」就是 llama.cpp，指定 llama.cpp 不算調整
      expect(const DevParams(llmRuntime: LlmRuntime.llamaCpp).changesFromDefault(), isEmpty);
      expect(const DevParams(ragEnabled: false).changesFromDefault(), ['RAG 關閉']);
      expect(const DevParams(ragTopK: 3).changesFromDefault(), ['切片數 3']);
      // 關閉 RAG 時切片數沒有作用，不另外列
      expect(const DevParams(ragEnabled: false, ragTopK: 3).changesFromDefault(), ['RAG 關閉']);
      expect(const DevParams().ragEnabled, isTrue);
      expect(const DevParams().ragTopK, 2);
    });

    test('三個偵測模型都指向 assets 裡的檔案', () {
      expect(
        DetectorModel.values.map((m) => m.fileName),
        [
          'v13__fp32__i640__e2e1.tflite',
          'v13__fp32__i320__e2e1.tflite',
          'v13__w8a32__i640__e2e1.tflite',
        ],
      );
    });
  });

  group('設定的讀取與保存', () {
    test('初始值取自 runApp 前讀好的設定檔快照', () {
      final container = _container(_MemoryStore(), {
        DeveloperModeNotifier.settingsKey: true,
        ThemeModeNotifier.settingsKey: 'dark',
        DevParamsNotifier.settingsKey: const DevParams(scoreThreshold: 0.5).toJson(),
      });
      expect(container.read(developerModeProvider), isTrue);
      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(container.read(devParamsProvider).scoreThreshold, 0.5);
    });

    test('沒有設定檔時用預設值', () {
      final container = _container(_MemoryStore());
      expect(container.read(developerModeProvider), isFalse);
      expect(container.read(themeModeProvider), ThemeMode.system);
      expect(container.read(devParamsProvider).toJson(), const DevParams().toJson());
    });

    test('深色模式寫入設定檔', () async {
      final store = _MemoryStore();
      final container = _container(store);
      await container.read(themeModeProvider.notifier).set(ThemeMode.dark);
      expect(store.data[ThemeModeNotifier.settingsKey], 'dark');
    });

    test('拖動滑桿時只更新狀態，放開才寫入', () async {
      final store = _MemoryStore();
      final container = _container(store);
      final notifier = container.read(devParamsProvider.notifier);
      await notifier.set(const DevParams(scoreThreshold: 0.3), persist: false);
      await notifier.set(const DevParams(scoreThreshold: 0.35), persist: false);
      expect(store.writes, 0);
      await notifier.set(const DevParams(scoreThreshold: 0.35));
      expect(store.writes, 1);
      expect(container.read(devParamsProvider).scoreThreshold, 0.35);
      await notifier.reset();
      expect(store.data[DevParamsNotifier.settingsKey], const DevParams().toJson());
    });

    test('關閉開發者模式時一律用預設參數，重新開啟後恢復調過的值', () async {
      final container = _container(_MemoryStore(), {
        DeveloperModeNotifier.settingsKey: true,
        DevParamsNotifier.settingsKey: const DevParams(scoreThreshold: 0.6).toJson(),
      });
      expect(container.read(effectiveParamsProvider).scoreThreshold, 0.6);
      await container.read(developerModeProvider.notifier).set(false);
      expect(container.read(effectiveParamsProvider).scoreThreshold,
          DevParams.defaultScoreThreshold);
      await container.read(developerModeProvider.notifier).set(true);
      expect(container.read(effectiveParamsProvider).scoreThreshold, 0.6);
    });
  });
}
