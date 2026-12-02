import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/rag.dart';

// 知識庫必須和上游 OneLeaf-dx/citrus-ragas-eval 的 data/knowledge/citrus_hierarchical_kb.json 逐位元相同，
// 不在 App 端修改。同步新版本時一併更新這個值（上游 docs/kb_changelog.md 有列；以 LF 換行計算）
const upstreamKbSha256 = '44d8b3b65f46eee989aa593b797a5d01c48d8881e57bda565885610c6815d009';

void main() {
  late KnowledgeBase kb;
  late KnowledgeSources sources;
  setUpAll(() {
    kb = KnowledgeBase.fromJson(
      File('assets/knowledge/citrus_hierarchical_kb.json').readAsStringSync(),
    );
    sources = KnowledgeSources.fromJson(File('assets/knowledge/sources.json').readAsStringSync());
  });

  group('知識庫與出處', () {
    test('與上游 citrus-ragas-eval 的版本相同', () {
      final text = File('assets/knowledge/citrus_hierarchical_kb.json').readAsStringSync().replaceAll('\r\n', '\n');
      expect(sha256.convert(utf8.encode(text)).toString(), upstreamKbSha256);
    });

    test('每筆切片都有出處，出處都查得到', () {
      for (final slice in kb.slices) {
        expect(slice.sourceIds, isNotEmpty, reason: slice.id);
        for (final id in slice.sourceIds) {
          expect(sources.byId, contains(id), reason: '${slice.id} → $id');
        }
      }
    });

    test('出處不送進 prompt，只在畫面上列出', () {
      final slice = kb.slices.firstWhere((s) => s.id == 'canker_taboo');
      expect(slice.formattedText, isNot(contains('來源')));
      final listed = sources.forSlices([slice, slice]);
      // 依切片順序去重，農藥登記（A 級）排在最後
      expect(listed.map((s) => s.id).toSet(), hasLength(listed.length));
      expect(listed.last.tier, 'A');
      expect(listed.last.label, contains('農藥資訊服務網'));
      expect(listed.first.url, startsWith('https://'));
    });

    test('沒有 sources 欄位的舊格式切片也能讀', () {
      final slice = KnowledgeSlice.fromJson({'id': 'x', 'symptoms': 's'});
      expect(slice.sourceIds, isEmpty);
    });
  });

  // 以下沿用 citrus-rag-mobile 的 retrieval_service_test，確認移植後行為相同
  group('檢索與護欄（與 citrus-rag-mobile 相同）', () {
    test('載入全部 34 筆切片', () => expect(kb.slices, hasLength(34)));

    test('n-gram 產生 2-gram 與 3-gram', () {
      final ngrams = KnowledgeBase.extractNgrams('茂谷柑潰瘍病');
      expect(ngrams, containsAll(['茂谷', '谷柑', '潰瘍', '茂谷柑', '柑潰瘍']));
    });

    test('長問句（潰瘍病病徵）命中病徵切片', () {
      final r = kb.retrieve('柑橘葉片出現火山口開裂隆起伴隨黃暈，請問這是什麼病？');
      expect(r.status, GuardrailStatus.allowed);
      expect(r.slices.first.diseaseName, contains('潰瘍病'));
      expect(r.scores.first, greaterThan(0.10));
      expect(r.latencyMs, lessThan(50));
    });

    test('短問句與同音錯字', () {
      for (final (q, name) in [
        ('黑點病如何防治?', '黑點病'),
        ('黑點並如何防治?', '黑點病'),
        ('介殼蟲噴什麼藥?', '介殼蟲'),
        ('潛葉蛾怎麼辦?', '潛葉蛾'),
      ]) {
        final r = kb.retrieve(q);
        expect(r.status, GuardrailStatus.allowed, reason: q);
        expect(r.slices.any((s) => s.diseaseName.contains(name)), isTrue, reason: q);
      }
    });

    test('其他作物被護欄攔下', () {
      for (final q in [
        '請問我家番茄葉片出現暗褐色水浸狀病斑，是什麼真菌感染？該噴什麼藥？',
        '水稻葉片出現紡錘形病斑，稻熱病要怎麼防除？',
      ]) {
        final r = kb.retrieve(q);
        expect(r.status, GuardrailStatus.rejectedOutOfDomain, reason: q);
        expect(r.hasSlices, isFalse);
      }
    });

    test('完全無關的文字觸發 0-Hit', () {
      expect(kb.retrieve('今天天氣真好想吃麥當勞大麥克').status, GuardrailStatus.rejectedZeroHit);
    });
  });

  test('App 自己的護欄：完全沒有中文的問題不送給模型（0.7 的「1+1=?」）', () {
    expect(EdgeGuardrail.check('1+1=?'), GuardrailStatus.rejectedNonChinese);
    expect(EdgeGuardrail.check('How do I treat citrus canker?'), GuardrailStatus.rejectedNonChinese);
    // 禁用關鍵字先擋
    expect(EdgeGuardrail.check('python'), GuardrailStatus.rejectedOutOfDomain);
    expect(EdgeGuardrail.check('潰瘍病要噴什麼藥？'), GuardrailStatus.allowed);
    // 接續前文、沒有農業用詞的追問照常放行
    expect(EdgeGuardrail.check('剛剛說的第一點要怎麼做？'), GuardrailStatus.allowed);
  });

  test('問句的病害類別與知識庫分類一致（潰瘍病是細菌性，不是真菌）', () {
    expect(
      KnowledgeBase.classCategoryLabel.keys,
      unorderedEquals(KnowledgeBase.classSlicePrefix.keys),
    );
    for (final MapEntry(key: classLabel, value: label) in KnowledgeBase.classCategoryLabel.entries) {
      final group = kb.groupFor(classLabel);
      expect(group, isNotEmpty, reason: classLabel);
      for (final slice in group) {
        // 知識庫的分類是「細菌」「真菌」「害蟲」
        expect(label, startsWith(slice.category), reason: '$classLabel ${slice.id}');
      }
    }
    expect(KnowledgeBase.classCategoryLabel['Canker'], '細菌性病害');
  });

  group('依偵測類別與主題挑切片', () {
    const labels = [
      'Oily_Spot', 'Canker', 'Sooty_Mold', 'Black_Spot', 'Scale_Insect',
      'Citrus_Leaf_Miner', 'Thrips', 'Aphid', 'Thrips_Damage',
    ];

    test('偵測模型的 9 類都對應得到至少 2 筆切片', () {
      expect(KnowledgeBase.classSlicePrefix.keys, unorderedEquals(labels));
      for (final label in labels) {
        expect(kb.groupFor(label).length, greaterThanOrEqualTo(2), reason: label);
      }
    });

    test('自動提問：每一類都取該病害的病徵一筆、防治一筆', () {
      for (final label in labels) {
        final r = kb.retrieveForTopic(label, RagTopic.overview);
        expect(r.slices, hasLength(2), reason: label);
        expect(r.slices.first.id, endsWith('symptoms'), reason: label);
        final prefix = KnowledgeBase.classSlicePrefix[label]!;
        expect(r.slices.every((s) => s.id.startsWith(prefix)), isTrue, reason: label);
      }
    });

    test('各主題挑到對應的切片', () {
      String ids(RetrievalResult r) => r.slices.map((s) => s.id).join(',');
      expect(ids(kb.retrieveForTopic('Canker', RagTopic.symptoms)), startsWith('canker_symptoms'));
      // 潰瘍病的兩筆用藥切片（發病條件與登記用藥、用藥禁忌與銅劑選用）都會撈到
      expect(
        kb.retrieveForTopic('Canker', RagTopic.treatment).slices.map((s) => s.id),
        unorderedEquals(['canker_taboo', 'canker_treatment_timing']),
      );
      expect(ids(kb.retrieveForTopic('Canker', RagTopic.prevention)), startsWith('canker_typhoon_wind'));
      expect(ids(kb.retrieveForTopic('Scale_Insect', RagTopic.treatment)), startsWith('scale_crawler_timing'));
      expect(ids(kb.retrieveForTopic('Thrips', RagTopic.prevention)), startsWith('thrips_sticky_trap'));
    });

    test('用藥注意：病害自己的一筆，再補通用的用藥禁忌', () {
      // 潰瘍病自己的用藥禁忌已含銅劑高溫藥害，通用的補安全採收期
      expect(
        kb.retrieveForTopic('Canker', RagTopic.caution).slices.map((s) => s.id),
        ['canker_taboo', 'harvest_phi_safety'],
      );
      // 知識庫 v2 每一類都有自己的用藥切片；0.8 害蟲只撈得到通用切片，會把銅劑藥害給蚜蟲、薊馬
      for (final label in labels) {
        final ids = kb.retrieveForTopic(label, RagTopic.caution).slices.map((s) => s.id).toList();
        expect(ids.first, startsWith(KnowledgeBase.classSlicePrefix[label]!), reason: label);
        expect(ids.last, 'harvest_phi_safety', reason: label);
      }
    });

    test('沒有病徵時的卡片', () {
      expect(
        kb.retrieveForTopic(null, RagTopic.care).slices.every((s) => s.category == '栽培生理'),
        isTrue,
      );
      expect(kb.retrieveForTopic(null, RagTopic.prevention).hasSlices, isTrue);
    });

    test('切片數可調', () {
      expect(kb.retrieveForTopic('Canker', RagTopic.overview, topK: 3).slices, hasLength(3));
      expect(kb.retrieveForTopic('Aphid', RagTopic.overview, topK: 4).slices, hasLength(3));
    });
  });

  group('自己打字的追問', () {
    test('查不到時退回偵測到的病害切片', () {
      final r = kb.retrieveFollowUp('會傳染給旁邊的樹嗎？', classLabel: 'Canker', diseaseName: '潰瘍病');
      expect(r.status, GuardrailStatus.allowed);
      expect(r.slices.every((s) => s.id.startsWith('canker_')), isTrue);
    });

    test('查得到時用原本的檢索（可以跨病害，例如樹勢復壯）', () {
      final r = kb.retrieveFollowUp('樹勢衰弱要怎麼恢復？', classLabel: 'Canker', diseaseName: '潰瘍病');
      expect(r.slices.first.id, 'murcott_weak_recovery');
    });

    test('沒有病徵又查不到時回報 0-Hit（App 會拒答）', () {
      expect(kb.retrieveFollowUp('今天天氣真好').status, GuardrailStatus.rejectedZeroHit);
      expect(kb.retrieveFollowUp('樹勢衰弱要怎麼恢復？').hasSlices, isTrue);
    });

    test('其他作物一律攔下，不退回病害切片', () {
      final r = kb.retrieveFollowUp('芒果炭疽病怎麼辦', classLabel: 'Canker', diseaseName: '潰瘍病');
      expect(r.status, GuardrailStatus.rejectedOutOfDomain);
      expect(EdgeGuardrail.check('芒果炭疽病怎麼辦'), GuardrailStatus.rejectedOutOfDomain);
      expect(EdgeGuardrail.check('柑橘潰瘍病怎麼辦'), GuardrailStatus.allowed);
      // 在問用藥也一樣攔下
      expect(
        kb.retrieveFollowUp('芒果要噴什麼藥', classLabel: 'Canker', diseaseName: '潰瘍病').status,
        GuardrailStatus.rejectedOutOfDomain,
      );
    });

    test('分辨在問用藥注意還是在問用藥', () {
      expect(KnowledgeBase.followUpIntent('採收前可以噴藥嗎？'), RagTopic.caution);
      expect(KnowledgeBase.followUpIntent('要用什麼藥？'), RagTopic.treatment);
      expect(KnowledgeBase.followUpIntent('會傳染給旁邊的樹嗎？'), isNull);
    });

    test('問用藥時從偵測到的病害切片挑有登記藥劑的', () {
      // 「要用什麼藥？」和切片幾乎沒有共同的字，0.8.3 只能照順序退回病徵切片
      final r = kb.retrieveFollowUp('要用什麼藥？', classLabel: 'Thrips', diseaseName: '薊馬');
      expect(r.slices.first.id, 'thrips_phi_safety');
      expect(r.slices.first.preventionAndTreatment, contains('賜諾特'));
      final canker = kb.retrieveFollowUp('可以噴大生粉嗎？', classLabel: 'Canker', diseaseName: '潰瘍病');
      expect(canker.slices.first.id, 'canker_taboo');
    });

    test('問採收前用藥時，和用藥注意卡片一樣補上安全採收期', () {
      final r = kb.retrieveFollowUp('採收前可以噴藥嗎？', classLabel: 'Aphid', diseaseName: '蚜蟲');
      expect(r.slices.map((s) => s.id), ['aphids_pesticides_phi', 'harvest_phi_safety']);
    });

    test('潰瘍病問停藥天數時用潰瘍病自己的切片，不撈薊馬的（0.8.4 實測兩台手機都撈到 thrips_phi_safety）', () {
      // 照原本的檢索，第一筆是標題含「採收前」的 thrips_phi_safety；0.8.4 看第一筆判斷「在問別種病害」而沒有重排
      for (final question in ['採收前多久要停藥?', '採收前多久要停藥']) {
        final r = kb.retrieveFollowUp(question, classLabel: 'Canker', diseaseName: '潰瘍病');
        expect(r.slices.map((s) => s.id), ['canker_taboo', 'harvest_phi_safety'], reason: question);
      }
    });

    test('問的是別種病害時照原本的檢索，不換成偵測到的病害', () {
      final r = kb.retrieveFollowUp('潰瘍病要噴什麼藥？', classLabel: 'Thrips', diseaseName: '薊馬');
      expect(r.slices.first.id, startsWith('canker_'));
    });

    test('判斷問題有沒有提到別種病蟲害；薊馬葉害與薊馬共用切片，不算別種', () {
      expect(KnowledgeBase.mentionsOtherTarget('採收前多久要停藥?', 'canker_'), isFalse);
      expect(KnowledgeBase.mentionsOtherTarget('潰瘍病要噴什麼藥？', 'canker_'), isFalse);
      expect(KnowledgeBase.mentionsOtherTarget('潰瘍病要噴什麼藥？', 'thrips_'), isTrue);
      expect(KnowledgeBase.mentionsOtherTarget('薊馬會不會再來？', 'thrips_'), isFalse);
      expect(KnowledgeBase.mentionsOtherTarget('葉子上有煤病怎麼辦', 'aphids_'), isTrue);
    });
  });

  group('prompt 格式', () {
    test('有切片時與 citrus-slm v5 的微調資料相同：【參考切片】：、每行一筆不編號、【提問】：', () {
      final slices = kb.retrieveForTopic('Canker', RagTopic.overview).slices;
      expect(
        RagPrompt.compose('潰瘍病該怎麼防治？', slices),
        '【參考切片】：\n'
        '${slices[0].formattedText}\n'
        '${slices[1].formattedText}\n'
        '\n'
        '【提問】：潰瘍病該怎麼防治？',
      );
      // 切片欄位是「病徵」，與訓練資料相同
      expect(slices[0].formattedText, startsWith('【茂谷柑/椪柑 柑橘潰瘍病 (診斷病徵與黃色暈環)】病徵:'));
      expect(slices[0].formattedText, contains(' 防治:'));
    });

    test('關閉 RAG 時只少了切片', () {
      expect(RagPrompt.compose('問題', const []), '【提問】：問題');
    });
  });

  group('送給模型的問句', () {
    test('病名後面加上病害類別；沒有對應類別時只有病名', () {
      expect(RagQuestion.subject('潰瘍病', 'Canker'), '潰瘍病（細菌性病害）');
      expect(RagQuestion.subject('薊馬葉害', 'Thrips_Damage'), '薊馬葉害（害蟲危害）');
      expect(RagQuestion.subject('某病', null), '某病');
    });

    test('自動提問與卡片是完整的果農問句，不再用「果樹患有…我想進一步了解」樣板', () {
      const s = '潰瘍病（細菌性病害）';
      // 自動提問只問切片裡有的病徵與防治，不問原因（切片沒有，模型會自己編）
      expect(RagTopic.overview.question(s), '我的柑橘被辨識出潰瘍病（細菌性病害），有哪些病徵？該怎麼防治？');
      expect(RagTopic.caution.question(s), '防治潰瘍病（細菌性病害）用藥時要注意什麼？');
      for (final topic in RagTopic.values) {
        final q = topic.question(s);
        expect(q, endsWith('？'), reason: topic.name);
        expect(q, isNot(contains('我想進一步了解')), reason: topic.name);
      }
      // 卡片都會提到病名（日常栽培管理只在沒有病徵時出現）
      for (final topic in RagTopic.diseaseChips) {
        expect(topic.question(s), contains(s), reason: topic.name);
      }
    });

    test('沒有病徵時的卡片', () {
      expect(RagTopic.care.question(null), '柑橘平時要怎麼做好栽培管理？');
      expect(RagTopic.prevention.question(null), '平時要怎麼預防柑橘的病蟲害？');
    });

    test('自己打的追問：有病徵時先交代辨識結果，問題照原本的寫法', () {
      expect(
        RagQuestion.followUp('多久要噴一次藥？', disease: '潰瘍病', classLabel: 'Canker'),
        '我的柑橘被辨識出潰瘍病（細菌性病害）。多久要噴一次藥？',
      );
      expect(RagQuestion.followUp('樹勢衰弱要怎麼恢復？'), '樹勢衰弱要怎麼恢復？');
    });
  });

  test('RagTrace：開發者模式的摘要與匯出內容', () {
    final r = kb.retrieveForTopic('Canker', RagTopic.caution);
    final trace = RagTrace(enabled: true, topK: 2, result: r);
    expect(trace.summary, startsWith('RAG 2 筆 '));
    expect(trace.sliceLine, matches(RegExp(r'^canker_taboo \d+\.\d\d、harvest_phi_safety \d+\.\d\d$')));
    final json = trace.toJson();
    expect(json['status'], 'allowed');
    expect((json['slices'] as List).map((s) => (s as Map)['id']), ['canker_taboo', 'harvest_phi_safety']);

    // 撈到的切片上一輪都送過：這一輪不重送，摘要與匯出標明沿用
    final reused = trace.markReused();
    expect(reused.reused, isTrue);
    expect(reused.summary, startsWith('RAG 沿用上一輪 2 筆 '));
    expect(reused.sliceLine, trace.sliceLine);
    expect(reused.toJson()['reusedFromPrevious'], isTrue);
    expect(json.containsKey('reusedFromPrevious'), isFalse);

    const off = RagTrace(enabled: false, topK: 2);
    expect(off.summary, 'RAG 關閉');
    expect(off.sliceLine, isNull);
    expect(off.toJson(), {'enabled': false, 'topK': 2});
  });
}
