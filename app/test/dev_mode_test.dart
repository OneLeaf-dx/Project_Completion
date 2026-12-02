import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/app_settings.dart';
import 'package:oneleaf/chat.dart';
import 'package:oneleaf/dev_mode.dart';
import 'package:oneleaf/detection/labels.dart';
import 'package:oneleaf/result_metrics.dart';
import 'package:oneleaf/rag.dart';

void main() {
  group('UnlockTapCounter', () {
    test('1 秒內連點 7 下解鎖，之後重新計數', () {
      var now = DateTime(2026, 9, 28);
      final counter = UnlockTapCounter(now: () => now);
      final remaining = <int>[];
      for (int i = 0; i < 7; i++) {
        remaining.add(counter.tap());
        now = now.add(const Duration(milliseconds: 300));
      }
      expect(remaining, [6, 5, 4, 3, 2, 1, 0]);
      expect(counter.tap(), 6);
    });

    test('兩下間隔超過 1 秒就從頭算', () {
      var now = DateTime(2026, 9, 28);
      final counter = UnlockTapCounter(now: () => now);
      for (int i = 0; i < 5; i++) {
        counter.tap();
      }
      now = now.add(const Duration(milliseconds: 1500));
      expect(counter.tap(), 6);
    });
  });

  group('SettingsStore', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('oneleaf_settings'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('寫入後讀回，其他欄位保留', () async {
      final store = SettingsStore(File('${dir.path}/settings.json'));
      expect(await store.read(), isEmpty);
      await store.write('a', 1);
      await store.write(DeveloperModeNotifier.settingsKey, true);
      expect(await store.read(), {'a': 1, 'developerMode': true});
    });

    test('檔案損壞時當作沒有設定', () async {
      final file = File('${dir.path}/settings.json')..writeAsStringSync('{壞掉');
      expect(await SettingsStore(file).read(), isEmpty);
    });

    test('開發者模式重開 App 後保留', () async {
      final store = SettingsStore(File('${dir.path}/settings.json'));
      final first = ProviderContainer.test(
        overrides: [settingsStoreProvider.overrideWithValue(store)],
      );
      expect(first.read(developerModeProvider), isFalse);
      await first.read(developerModeProvider.notifier).set(true);

      // 模擬重開 App：和 main() 一樣先讀設定檔，再建立 container
      final second = ProviderContainer.test(
        overrides: [
          settingsStoreProvider.overrideWithValue(store),
          initialSettingsProvider.overrideWithValue(await store.read()),
        ],
      );
      expect(second.read(developerModeProvider), isTrue);
    });

    test('連續寫入依序完成，不會互相蓋掉', () async {
      final store = SettingsStore(File('${dir.path}/settings.json'));
      await Future.wait([
        for (int i = 0; i < 20; i++) store.write('k$i', i),
      ]);
      final settings = await store.read();
      expect(settings.length, 20);
      expect(settings['k19'], 19);
    });
  });

  test('ResultMetrics 測試數據格式', () {
    final metrics = ResultMetrics()
      ..photoName = '02_Canker_00000.jpg'
      ..sourceWidth = 4000
      ..sourceHeight = 3000
      ..decodedWidth = 1280
      ..decodedHeight = 960
      ..inputSize = 640
      ..detections = [
        RecognitionResult(
          label: 'Canker',
          score: 0.873,
          boundingBox: const Rect.fromLTRB(0.1, 0.2, 0.5, 0.6),
        ),
      ]
      ..llmNote = '生成中…';
    metrics.timings.addAll({
      'engine wait': 0,
      'decode': 52,
      'letterbox': 38,
      'inference': 410,
      'capture-to-result': 505,
    });

    expect(metrics.lines(), [
      '【偵測】v13__fp32__i640__e2e1.tflite｜輸入 640｜4 threads｜XNNPACK｜門檻 0.25',
      '照片 02_Canker_00000.jpg｜4000×3000 → 解碼 1280×960',
      '等待偵測引擎 0 ms｜解碼 52 ms｜前處理 38 ms｜推論 410 ms',
      '拍照到結果 505 ms',
      '偵測框 1 個',
      '  1. 潰瘍病 Canker 87.3% [128, 192, 640, 576]',
      '【LLM】生成中…',
    ]);

    // 有問答之後逐輪列出：完成、生成中、失敗
    metrics.turns = [
      ChatTurn(question: 'q1')
        ..engineWaitMs = 0
        ..trimmed = true
        ..stats = const LlmRunStats(
          tokens: 300,
          firstTokenMs: 578,
          lastTokenMs: 27000,
          totalMs: 27100,
          promptTokens: 150,
          stopReason: LlmRunStats.stopByLimit,
        ),
      ChatTurn(question: 'q2', answer: '生成回應失敗：x')..failed = true,
      ChatTurn(question: 'q3')..generating = true,
    ];
    expect(metrics.lines().skip(6), [
      '【LLM】第 1 輪｜等待引擎 0 ms · prompt 150 tokens · 首字 578 ms · 300 tokens · '
          '總計 27100 ms · 11.3 tok/s · 停止：長度上限 · 已截到完整句子',
      '【LLM】第 2 輪｜生成回應失敗：x',
      '【LLM】第 3 輪｜生成中…',
    ]);

    metrics.turns = [ChatTurn(question: 'q', answer: '固定建議', fromModel: false)];
    expect(metrics.lines().last, '【LLM】第 1 輪｜未呼叫（沒有偵測到病徵，直接顯示固定建議）');

    // RAG：摘要放在每一輪最前面，命中的切片另起一行；護欄擋下的顯示原因
    const slice = KnowledgeSlice(
      id: 'canker_symptoms',
      crop: '茂谷柑',
      diseaseName: '柑橘潰瘍病',
      category: '細菌',
      symptoms: 's',
      preventionAndTreatment: 'p',
    );
    metrics.turns = [
      ChatTurn(question: 'q1')
        ..engineWaitMs = 0
        ..rag = const RagTrace(
          enabled: true,
          topK: 2,
          result: RetrievalResult(
            slices: [slice],
            scores: [0.5],
            latencyMs: 1.23,
            status: GuardrailStatus.allowed,
          ),
        )
        ..stats = const LlmRunStats(tokens: 2, firstTokenMs: 100, lastTokenMs: 200, totalMs: 250),
      ChatTurn(
        question: 'q2',
        displayQuestion: '芒果要噴什麼藥',
        answer: '抱歉',
        fromModel: false,
        note: '護欄攔截：問題提到其他作物或與柑橘無關的內容（未呼叫 LLM）',
        keepInHistory: false,
      ),
    ];
    expect(metrics.lines().skip(6), [
      '【LLM】第 1 輪｜RAG 1 筆 1.2 ms · 等待引擎 0 ms · 首字 100 ms · 2 tokens · 總計 250 ms · 10.0 tok/s',
      '  切片：canker_symptoms 0.50',
      '【LLM】第 2 輪｜護欄攔截：問題提到其他作物或與柑橘無關的內容（未呼叫 LLM）',
    ]);

    // 參數被調過時，第一行警告，模型與門檻也反映實際用的值
    metrics.params = const DevParams(
      detectorModel: DetectorModel.fp32i320,
      scoreThreshold: 0.4,
      llm: LlmParams(repeatPenalty: 1.18),
    );
    expect(metrics.lines().take(2), [
      '⚠️ 參數已調整：模型 fp32@320、門檻 0.40、重複懲罰 1.18',
      '【偵測】v13__fp32__i320__e2e1.tflite｜輸入 640｜4 threads｜XNNPACK｜門檻 0.4',
    ]);
  });

  test('ResultMetrics 匯出的 result.json 內容', () {
    final metrics = ResultMetrics()
      ..photoName = '02_Canker_00000.jpg'
      ..sourceWidth = 2048
      ..sourceHeight = 1536
      ..decodedWidth = 1280
      ..decodedHeight = 960
      ..inputSize = 640
      ..detections = [
        RecognitionResult(
          label: 'Canker',
          score: 0.87549,
          boundingBox: const Rect.fromLTRB(0.1, 0.2, 0.5, 0.6),
        ),
      ]
      ..turns = [
        ChatTurn(question: 'q1', answer: 'a1')
          ..params = const LlmParams()
          ..prompt = 'p1',
      ];
    metrics.timings['inference'] = 125;

    final record = metrics.toRecord(
      appVersion: '0.6.0（6）',
      device: const {'model': 'LENOVO TB373FU'},
      exportedAt: DateTime(2026, 9, 30, 14, 2, 5),
      photoIncluded: true,
    );
    expect(record['schema'], 'oneleaf-result/1');
    expect(record['photo'], {
      'name': '02_Canker_00000.jpg',
      'included': true,
      'source': [2048, 1536],
      'decoded': [1280, 960],
    });
    expect(record['detections'], [
      {'class': 'Canker', 'name': '潰瘍病', 'score': 0.8755, 'boxPx': [128, 192, 640, 576]},
    ]);
    expect((record['params'] as Map)['detectorAsset'], 'v13__fp32__i640__e2e1.tflite');
    expect((record['params'] as Map)['changesFromDefault'], isEmpty);
    expect(record['timingsMs'], {'inference': 125});
    final turn = (record['conversation'] as List).single as Map;
    expect(turn['answer'], 'a1');
    expect(turn['prompt'], 'p1');
    expect((turn['params'] as Map)['repeatPenalty'], 1.05);
    // 整份要能轉成 JSON
    expect(() => jsonEncode(record), returnsNormally);
  });
}
