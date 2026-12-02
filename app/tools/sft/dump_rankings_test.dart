// 檢索指標用：以 App 的檢索程式替 88 題評測（data/eval_prompts.jsonl）排出前 5 筆切片，並輸出 34 筆切片送進模型時的文字。
// 前 2 筆必須和評測時送出的切片相同（App 每題送 2 筆），否則測試失敗。
// 執行（不在 test/ 底下，平常的 flutter test 不會跑）：
//   METRICS_OUT=<輸出資料夾> flutter test tools/sft/dump_rankings_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:oneleaf/rag.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dump rankings', () {
    final out = Platform.environment['METRICS_OUT']!;
    final kb = KnowledgeBase.fromJson(File('assets/knowledge/citrus_hierarchical_kb.json').readAsStringSync());
    final spec = jsonDecode(File('tools/sft/eval_questions.json').readAsStringSync()) as Map<String, dynamic>;
    final classes = (spec['classes'] as Map).cast<String, String>();
    final topics = {for (final t in RagTopic.values) t.label: t};
    const k = 5;
    final rows = <String>[];
    for (final line in File('tools/sft/data/eval_prompts.jsonl').readAsLinesSync().where((l) => l.isNotEmpty)) {
      final p = jsonDecode(line) as Map<String, dynamic>;
      final cls = p['class'] as String?;
      final display = p['display'] as String;
      final RetrievalResult r = switch (p['kind']) {
        '自動' => kb.retrieveForTopic(cls, RagTopic.overview, topK: k),
        '卡片' => kb.retrieveForTopic(cls, topics[display]!, topK: k),
        _ => kb.retrieveFollowUp(display, classLabel: cls, diseaseName: cls == null ? null : classes[cls], topK: k),
      };
      final ids = [for (final s in r.slices) s.id];
      expect(ids.take(2).toList(), (p['slices'] as List).cast<String>(), reason: '${p['id']} 前 2 筆和評測不同');
      rows.add(jsonEncode({'id': p['id'], 'ranked': ids, 'scores': r.scores}));
    }
    File('$out/rankings.jsonl').writeAsStringSync('${rows.join('\n')}\n');
    File('$out/kb_slices.jsonl').writeAsStringSync(
        '${[for (final s in kb.slices) jsonEncode({'id': s.id, 'category': s.category, 'text': s.formattedText})].join('\n')}\n');
    // ignore: avoid_print
    print('rankings ${rows.length}｜slices ${kb.slices.length}');
  });
}
