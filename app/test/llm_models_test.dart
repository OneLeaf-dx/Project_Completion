import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/chat.dart';
import 'package:oneleaf/llm_models.dart';

void main() {
  group('LlmModel', () {
    test('以 SHA-256 辨識模型檔，大小寫不拘；不認得的回傳 null', () {
      expect(
        LlmModel.bySha256('2E7304708A4A2D66C9394D8CBEF5A243F90F9DE479B5FEE36BB634F90560E6B7'),
        LlmModel.citrusSlmV6,
      );
      expect(
        LlmModel.bySha256('ef8e0a52ad78eeac496350192c63abaf34979ccc17119819e90b0b452c633869'),
        LlmModel.citrusSlmV61Q8,
      );
      expect(
        LlmModel.bySha256('52f13158983aec9e2eb1d3b5613431172ea210dca5c43e1b9677840577798cec'),
        LlmModel.citrusSlmV61Qwen3,
      );
      expect(
        LlmModel.bySha256('6b5c459ea5be315aaa3de45e269f092b9be39f84e339b495ecd71f022a0c2892'),
        LlmModel.citrusGemma4E2b,
      );
      expect(
        LlmModel.bySha256('3FCCD10CF0BEA1D5FA1321990784C1468091AEB71FC8743D26FC8DF245A577EC'),
        LlmModel.citrusSlmV5,
      );
      expect(
        LlmModel.bySha256('74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db'),
        LlmModel.qwenBase,
      );
      // 檔名像官方模型、內容卻是 Citrus 的那個檔案（雜湊開頭 2b59f42f）
      expect(
        LlmModel.bySha256('2b59f42f00000000000000000000000000000000000000000000000000000000'),
        isNull,
      );
    });

    test('檔名、雜湊不重複，雜湊是 64 位小寫十六進位', () {
      expect(LlmModel.values.map((m) => m.fileName).toSet(), hasLength(LlmModel.values.length));
      expect(LlmModel.values.map((m) => m.sha256).toSet(), hasLength(LlmModel.values.length));
      for (final m in LlmModel.values) {
        expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')), reason: m.name);
        expect(m.fileName, endsWith('.gguf'));
      }
      expect(LlmModel.citrusSlmV6.sizeLabel, '398 MB');
      expect(LlmModel.citrusSlmV61Q8.sizeLabel, '531 MB');
      expect(LlmModel.citrusSlmV61Qwen3.sizeLabel, '397 MB');
      expect(LlmModel.citrusGemma4E2b.sizeLabel, '3416 MB');
      expect(LlmModel.citrusSlmV5.sizeLabel, '398 MB');
      expect(LlmModel.qwenBase.sizeLabel, '491 MB');
    });

    test('只有 Gemma 4 候選用 Gemma 的對話格式', () {
      for (final m in LlmModel.values) {
        expect(m.chatFormat, m == LlmModel.citrusGemma4E2b ? ChatFormat.gemma4 : ChatFormat.chatml, reason: m.name);
      }
    });

    test('非 Android 環境視為沒有匯入', () async {
      expect(await LlmModel.citrusSlmV5.isInstalled(), isFalse);
    });
  });

  // 內含模型的 APK：原生端回報 assets/models 裡的檔名與大小，複製時回傳暫存檔路徑與 SHA-256
  group('BundledModel', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('oneleaf/models');
    const q8 = LlmModel.citrusSlmV61Q8;
    late Directory dir;

    Future<void> nativeProgress(String method, double value) => messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method, value)),
          (_) {},
        );

    setUp(() async {
      BundledModel.reset();
      dir = await Directory.systemTemp.createTemp('oneleaf_bundled_test');
    });

    tearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await dir.delete(recursive: true);
    });

    test('不含模型的 APK（原生端回傳 null）與沒有原生端的環境都是 null', () async {
      expect(await BundledModel.model, isNull);
      BundledModel.reset();
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      expect(await BundledModel.model, isNull);
    });

    test('檔名與大小都對得上才認得', () async {
      messenger.setMockMethodCallHandler(channel, (call) async => {'name': q8.fileName, 'bytes': q8.bytes});
      expect(await BundledModel.model, q8);
      BundledModel.reset();
      messenger.setMockMethodCallHandler(channel, (call) async => {'name': q8.fileName, 'bytes': q8.bytes - 1});
      expect(await BundledModel.model, isNull);
    });

    test('複製後 SHA-256 相符才改成模型檔名；進度結束後回到 null', () async {
      final seen = <double?>[];
      void record() => seen.add(BundledModel.progress.value);
      BundledModel.progress.addListener(record);
      addTearDown(() => BundledModel.progress.removeListener(record));
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'extractBundledModel');
        expect((call.arguments as Map)['destDir'], dir.path);
        final tmp = File('${dir.path}/bundled.gguf.tmp')..writeAsStringSync('gguf');
        await nativeProgress('extractProgress', 0.5);
        return {'path': tmp.path, 'sha256': q8.sha256, 'name': q8.fileName, 'bytes': 4};
      });

      await BundledModel.extractTo(dir.path, q8);

      expect(File('${dir.path}/${q8.fileName}').readAsStringSync(), 'gguf');
      expect(File('${dir.path}/bundled.gguf.tmp').existsSync(), isFalse);
      expect(seen, [0.0, 0.5, null]);
    });

    test('複製後 SHA-256 不符：刪掉暫存檔並回報', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        final tmp = File('${dir.path}/bundled.gguf.tmp')..writeAsStringSync('壞掉');
        return {'path': tmp.path, 'sha256': '0' * 64, 'name': q8.fileName, 'bytes': 6};
      });

      await expectLater(BundledModel.extractTo(dir.path, q8), throwsA(isA<ModelImportException>()));

      expect(dir.listSync(), isEmpty);
      expect(BundledModel.progress.value, isNull);
    });

    test('原生端複製失敗（例如空間不足）轉成 ModelImportException', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(code: 'import', message: '儲存空間不足：需要 506 MB，剩下 100 MB'),
      );

      await expectLater(
        BundledModel.extractTo(dir.path, q8),
        throwsA(isA<ModelImportException>().having((e) => e.message, 'message', contains('儲存空間不足'))),
      );
      expect(BundledModel.progress.value, isNull);
    });

    test('複製期間另外匯入模型（取消）後，複製的進度仍收得到', () async {
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(pathProvider, (call) async => dir.path);
      addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
      final importFinished = Completer<void>();
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'importModel') return null; // 使用者取消
        await importFinished.future;
        await nativeProgress('extractProgress', 0.8);
        final tmp = File('${dir.path}/bundled.gguf.tmp')..writeAsStringSync('gguf');
        return {'path': tmp.path, 'sha256': q8.sha256, 'name': q8.fileName, 'bytes': 4};
      });
      final seen = <double?>[];
      void record() => seen.add(BundledModel.progress.value);
      BundledModel.progress.addListener(record);
      addTearDown(() => BundledModel.progress.removeListener(record));

      final extracting = BundledModel.extractTo(dir.path, q8);
      expect(await ModelImporter.pickAndImport(), isNull);
      importFinished.complete();
      await extracting;

      expect(seen, [0.0, 0.8, null]);
    });

    test('啟動時清掉上次中斷留下的暫存檔，模型檔與其他檔案不動', () async {
      File('${dir.path}/bundled.gguf.tmp').writeAsStringSync('複製到一半');
      File('${dir.path}/import.gguf.tmp').writeAsStringSync('匯入到一半');
      File('${dir.path}/${q8.fileName}').writeAsStringSync('gguf');
      File('${dir.path}/settings.json').writeAsStringSync('{}');

      await BundledModel.cleanStaleTempsIn(dir.path);

      expect(dir.listSync().map((f) => f.uri.pathSegments.last).toSet(), {q8.fileName, 'settings.json'});
    });

    group('經由 extract（文件目錄）', () {
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

      setUp(() => messenger.setMockMethodCallHandler(pathProvider, (call) async => dir.path));
      tearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));

      test('正在複製時不清理，避免刪掉這次正在寫的暫存檔', () async {
        final release = Completer<void>();
        messenger.setMockMethodCallHandler(channel, (call) async {
          File('${dir.path}/bundled.gguf.tmp').writeAsStringSync('gguf');
          await release.future;
          return {'path': '${dir.path}/bundled.gguf.tmp', 'sha256': q8.sha256, 'name': q8.fileName, 'bytes': 4};
        });

        final extracting = BundledModel.extract(q8);
        await Future<void>.delayed(Duration.zero);
        await BundledModel.cleanStaleTempsIn(dir.path);
        release.complete();
        await extracting;

        expect(File('${dir.path}/${q8.fileName}').readAsStringSync(), 'gguf');
      });

      test('複製失敗後再呼叫一次會重新複製', () async {
        var calls = 0;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (++calls == 1) throw PlatformException(code: 'import', message: '寫入失敗');
          final tmp = File('${dir.path}/bundled.gguf.tmp')..writeAsStringSync('gguf');
          return {'path': tmp.path, 'sha256': q8.sha256, 'name': q8.fileName, 'bytes': 4};
        });

        await expectLater(BundledModel.extract(q8), throwsA(isA<ModelImportException>()));
        await BundledModel.extract(q8);

        expect(calls, 2);
        expect(File('${dir.path}/${q8.fileName}').existsSync(), isTrue);
      });
    });
  });

  group('LlmRuntime', () {
    test('自動一律用 llama.cpp（0.8 實測較快）；指定引擎時照用', () {
      expect(LlmRuntime.auto.resolved, LlmRuntime.llamaCpp);
      expect(LlmRuntime.fllama.resolved, LlmRuntime.fllama);
      expect(LlmRuntime.llamaCpp.resolved, LlmRuntime.llamaCpp);
    });
  });
}
