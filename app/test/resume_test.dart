import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/app_settings.dart';
import 'package:oneleaf/chat.dart';
import 'package:oneleaf/rag.dart';
import 'package:oneleaf/result_metrics.dart';

// 0.11.0 從歷史紀錄續問：紀錄讀回（ChatTurn、RagTrace、ResultMetrics）與追問記憶設定
void main() {
  final kb = KnowledgeBase.fromJson(File('assets/knowledge/citrus_hierarchical_kb.json').readAsStringSync());
  KnowledgeSlice slice(String id) => kb.slices.firstWhere((s) => s.id == id);

  group('ChatTurn.fromRecord', () {
    test('存讀一致：問答、keepInHistory 與檢索紀錄（切片依 id 從知識庫找回）', () {
      final turn = ChatTurn(question: '【參考切片】…【提問】：潰瘍病怎麼防治？', displayQuestion: '怎麼防治', answer: '用登記銅劑。')
        ..model = 'citrus-slm-v6.1-q8_0.gguf'
        ..rag = RagTrace(
          enabled: true,
          topK: 2,
          result: RetrievalResult(
            slices: [slice('canker_symptoms'), slice('canker_treatment_timing')],
            scores: const [20, 18],
            latencyMs: 0.3,
            status: GuardrailStatus.allowed,
          ),
        );
      final json = jsonDecode(jsonEncode(turn.toJson())) as Map<String, Object?>;

      final back = ChatTurn.fromRecord(json, kb: kb);

      expect(back.question, turn.question);
      expect(back.displayQuestion, '怎麼防治');
      expect(back.answer, '用登記銅劑。');
      expect(back.keepInHistory, isTrue);
      expect(back.usableAsHistory, isTrue);
      expect(back.exchange, turn.exchange);
      expect(back.model, 'citrus-slm-v6.1-q8_0.gguf');
      expect([for (final s in back.rag!.result!.slices) s.id], ['canker_symptoms', 'canker_treatment_timing']);
      expect(back.rag!.result!.scores, [20, 18]);
      expect(back.rag!.result!.status, GuardrailStatus.allowed);
      expect(back.rag!.missingSliceIds, isEmpty);
    });

    test('0.10.0 以前的紀錄沒有 keepInHistory：有 note（護欄攔下）的不放進紀錄，其他的可以', () {
      final blocked = ChatTurn.fromRecord({'question': 'q', 'answer': '抱歉', 'fromModel': false, 'note': '護欄攔截'});
      final healthy = ChatTurn.fromRecord({'question': 'q', 'answer': '目前果樹狀況良好', 'fromModel': false});
      final normal = ChatTurn.fromRecord({'question': 'q', 'answer': '答'});
      final failed = ChatTurn.fromRecord({'question': 'q', 'answer': '生成回應失敗', 'failed': true});
      expect(blocked.usableAsHistory, isFalse);
      expect(healthy.usableAsHistory, isTrue); // 結果頁裡沒有病徵的固定建議本來就可以當紀錄
      expect(normal.usableAsHistory, isTrue);
      expect(failed.usableAsHistory, isFalse);
      expect(normal.rag, isNull); // 沒給知識庫就不還原檢索紀錄
    });

    test('知識庫找不到的切片 id 留在 missingSliceIds，找得到的照常還原', () {
      final rag = RagTrace.fromRecord({
        'enabled': true,
        'topK': 2,
        'status': 'allowed',
        'latencyMs': 0.2,
        'slices': [
          {'id': 'melanose_symptoms', 'score': 20.0},
          {'id': 'retired_slice', 'score': 9.0},
        ],
        'reusedFromPrevious': true,
      }, kb);
      expect([for (final s in rag.result!.slices) s.id], ['melanose_symptoms']);
      expect(rag.result!.scores, [20.0]);
      expect(rag.missingSliceIds, ['retired_slice']);
      expect(rag.reused, isTrue);
    });
  });

  group('ResultMetrics.fromRecord', () {
    test('偵測框由 boxPx 與解碼尺寸換回比例座標；尺寸缺漏或為 0 時回傳 null', () {
      Map<String, Object?> record(Object? decoded) => {
            'photo': {'decoded': decoded},
            'detections': [
              {'class': 'Canker', 'score': 0.9, 'boxPx': [128, 96, 640, 480]},
            ],
          };
      final boxes = detectionsFromRecord(record([1280, 960]))!;
      expect(boxes.single.label, 'Canker');
      expect(boxes.single.boundingBox, const Rect.fromLTRB(0.1, 0.1, 0.5, 0.5));
      expect(detectionsFromRecord(record(null)), isNull);
      expect(detectionsFromRecord(record([0, 960])), isNull);
      expect(detectionsFromRecord(record([1280])), isNull);
    });

    test('讀得到 0.10.0 匯出的紀錄（天璣 8300 平板，04 黑點病）', () {
      final record = jsonDecode(File('test/fixtures/record_0.10.0.json').readAsStringSync()) as Map<String, Object?>;
      final metrics = ResultMetrics.fromRecord(record);
      expect(metrics.photoName, '1000000973.jpg');
      expect((metrics.decodedWidth, metrics.decodedHeight), (1189, 796));
      expect(metrics.inputSize, 640);
      expect(metrics.params.llmModel, const DevParams().llmModel);
      expect(metrics.timings['inference'], isNotNull);
      expect(metrics.detections.single.label, 'Black_Spot');
      final box = metrics.detections.single.boundingBox;
      expect(box.left, closeTo(23 / 1189, 1e-9));
      expect(box.bottom, closeTo(609 / 796, 1e-9));
      // 再寫回去，偵測框的像素座標不變
      final again = metrics.toRecord(appVersion: 'x', device: const {}, exportedAt: DateTime(2026), photoIncluded: true);
      expect((again['detections'] as List).single['boxPx'], [23, 176, 1126, 609]);

      final turns = [
        for (final t in record['conversation'] as List) ChatTurn.fromRecord(t as Map<String, Object?>, kb: kb),
      ];
      expect(turns.single.usableAsHistory, isTrue);
      expect([for (final s in turns.single.rag!.result!.slices) s.id], ['melanose_symptoms', 'melanose_rain_timing']);
    });
  });

  group('追問記憶', () {
    test('設定存讀一致；改成帶最近一輪時列在「參數已調整」', () {
      const d = DevParams();
      expect(d.followUpMemory, FollowUpMemory.none);
      final changed = d.copyWith(followUpMemory: FollowUpMemory.lastTurn);
      expect(DevParams.fromJson(jsonDecode(jsonEncode(changed.toJson()))).followUpMemory, FollowUpMemory.lastTurn);
      expect(DevParams.fromJson({'followUpMemory': '不認得'}).followUpMemory, FollowUpMemory.none);
      expect(changed.changesFromDefault(), contains('追問帶最近一輪'));
      expect(d.changesFromDefault(), isEmpty);
    });

    test('帶最近一輪時，prompt 只多了上一輪的問答，其餘逐字相同', () {
      final previous = ChatTurn(question: '【參考切片】：A\n\n【提問】：潰瘍病怎麼防治？', answer: '用登記銅劑。');
      const question = '【參考切片】：B\n\n【提問】：我的柑橘被辨識出潰瘍病（細菌性病害）。剛剛說的那個藥，多久要噴一次？';
      final without = ChatPrompt.build(const [], question);
      final withLast = ChatPrompt.build([previous.exchange], question);
      final history = '${previous.question}<|im_end|>\n<|im_start|>assistant\n${previous.answer}<|im_end|>\n<|im_start|>user\n';
      expect(withLast.replaceFirst(history, ''), without);
      expect(withLast.indexOf(history), ChatPrompt.prefix.length); // 接在 system 之後
    });
  });
}
