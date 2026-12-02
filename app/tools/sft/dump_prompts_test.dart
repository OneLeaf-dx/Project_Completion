// 產生 citrus-slm v6 微調題目：問句、檢索與 prompt 全部用 App 的程式，訓練時的輸入和 App 實際送出的一字不差。
// 執行（不在 test/ 底下，平常的 flutter test 不會跑）：
//   SFT_QUESTIONS=tools/sft/questions.json SFT_OUT=<輸出.jsonl> flutter test tools/sft/dump_prompts_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:oneleaf/chat.dart';
import 'package:oneleaf/rag.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dump', () {
    final spec = jsonDecode(File(Platform.environment['SFT_QUESTIONS']!).readAsStringSync()) as Map<String, dynamic>;
    final kb = KnowledgeBase.fromJson(File('assets/knowledge/citrus_hierarchical_kb.json').readAsStringSync());
    final classes = (spec['classes'] as Map).cast<String, String>();
    final rows = <Map<String, Object?>>[];
    final skipped = <String>[];

    void add(String kind, String? cls, String display, String question, RetrievalResult r) {
      rows.add({
        'id': 'v6-${(rows.length + 1).toString().padLeft(3, '0')}',
        'kind': kind,
        'class': cls,
        'disease': cls == null ? null : classes[cls],
        'display': display,
        'question': question,
        'slices': [for (final s in r.slices) s.id],
        'system': ChatPrompt.system,
        'user': RagPrompt.compose(question, r.slices),
      });
    }

    void typed(String kind, String? cls, String query) {
      if (EdgeGuardrail.check(query) != GuardrailStatus.allowed) {
        skipped.add('$cls｜$query｜護欄');
        return;
      }
      final disease = cls == null ? null : classes[cls];
      final r = kb.retrieveFollowUp(query, classLabel: cls, diseaseName: disease, topK: 2);
      // App：沒有病徵又查不到就拒答，不呼叫模型
      if (r.status != GuardrailStatus.allowed) {
        skipped.add('$cls｜$query｜${r.status.name}');
        return;
      }
      add(kind, cls, query, RagQuestion.followUp(query, disease: disease, classLabel: cls), r);
    }

    for (final MapEntry(key: cls, value: disease) in classes.entries) {
      final subject = RagQuestion.subject(disease, cls);
      add('自動', cls, '（自動）', RagTopic.overview.question(subject), kb.retrieveForTopic(cls, RagTopic.overview, topK: 2));
      for (final topic in RagTopic.diseaseChips) {
        add('卡片', cls, topic.label, topic.question(subject), kb.retrieveForTopic(cls, topic, topK: 2));
      }
      for (final q in (spec['generic_followups'] as List).cast<String>()) {
        typed('打字', cls, q);
      }
      for (final q in ((spec['specific_followups'] as Map)[cls] as List? ?? const []).cast<String>()) {
        typed('打字', cls, q);
      }
      for (final q in ((spec['other_target_followups'] as Map)[cls] as List? ?? const []).cast<String>()) {
        typed('問別種', cls, q);
      }
      for (final q in ((spec['identity_followups'] as Map)[cls] as List? ?? const []).cast<String>()) {
        typed('身分', cls, q);
      }
    }
    for (final topic in RagTopic.healthyChips) {
      add('卡片', null, topic.label, topic.question(null), kb.retrieveForTopic(null, topic, topK: 2));
    }
    for (final q in (spec['healthy_followups'] as List).cast<String>()) {
      typed('打字', null, q);
    }

    File(Platform.environment['SFT_OUT']!)
        .writeAsStringSync('${rows.map(jsonEncode).join('\n')}\n');
    // ignore: avoid_print
    print('prompts ${rows.length}｜skipped ${skipped.length}\n${skipped.join('\n')}');
  });
}
