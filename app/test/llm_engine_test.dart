import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/chat.dart';
import 'package:oneleaf/llm_engine.dart';
import 'package:oneleaf/llm_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LlamaCppBackend', () {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const methods = MethodChannel('oneleaf/llm');
    const tokens = EventChannel('oneleaf/llm/tokens');
    final generateIds = <int>[];

    setUp(() {
      generateIds.clear();
      messenger.setMockMethodCallHandler(methods, (call) async {
        switch (call.method) {
          case 'load':
            return 'CPU : NEON = 1 |';
          case 'generate':
            generateIds.add((call.arguments as Map)['id'] as int);
            return {
              'text': '答案',
              'promptTokens': 10,
              'reusedTokens': 4,
              'generatedTokens': 2,
              'stopReason': 1,
            };
          default:
            return null;
        }
      });
      messenger.setMockStreamHandler(tokens, MockStreamHandler.inline(onListen: (_, _) {}));
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(tokens, null);
    });

    test('換模型後生成編號接著遞增，不從 1 重來（舊的停止請求才不會中斷新模型的第一輪）', () async {
      final citrus = await LlamaCppBackend.load('citrus.gguf');
      await citrus.complete('p', const LlmParams(), (_) {});
      await citrus.close();
      final qwen = await LlamaCppBackend.load('qwen.gguf');
      await qwen.complete('p', const LlmParams(), (_) {});
      await qwen.close();

      expect(generateIds, hasLength(2));
      expect(generateIds.last, greaterThan(generateIds.first));
    });

    test('原生端回報的統計與停止原因', () async {
      final backend = await LlamaCppBackend.load('citrus.gguf');
      final out = await backend.complete('p', const LlmParams(), (_) {});
      await backend.close();

      expect(backend.detail, 'CPU : NEON = 1 |');
      expect(out.text, '答案');
      expect(out.promptTokens, 10);
      expect(out.reusedTokens, 4);
      expect(out.generatedTokens, 2);
      expect(out.stopReason, '模型結束');
    });
  });

  // 2026-10-06、10-07 平板當機紀錄：fllama 0.0.1 載入 Qwen3 失敗後讀空指標，整個 App SIGSEGV，
  // 設定存檔後一開 App 就閃退。一定要在呼叫原生之前擋下（原生的 fllama 在單元測試裡不存在，
  // 若沒有擋下，這裡會變成 MissingPluginException 而不是 LlmUnavailable）
  group('fllama 相容性', () {
    test('Qwen3 與 Gemma 4 候選不能用 fllama', () {
      expect(
        [for (final m in LlmModel.values) if (!m.fllamaCompatible) m],
        [LlmModel.citrusSlmV61Qwen3, LlmModel.citrusGemma4E2b],
      );
    });

    test('fllama × Qwen3 在呼叫原生之前擋下，切換狀態隨之結束', () async {
      final future = LlmEngine.forConfig(LlmRuntime.fllama, LlmModel.citrusSlmV61Qwen3);
      expect(LlmEngine.switching.value, isTrue);
      await expectLater(
        future,
        throwsA(isA<LlmUnavailable>().having((e) => e.message, 'message', contains('fllama 不支援'))),
      );
      expect(LlmEngine.switching.value, isFalse);
      expect(LlmEngine.status.value, contains('fllama 不支援'));
    });
  });
}
