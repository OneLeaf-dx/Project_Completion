import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

// 開發者模式的「測試問題」選單（0.11.0）：追問記憶實測時用 adb 點選固定題目，因為 adb 無法輸入中文。
// 題目在 assets/dev/followup_probe.json：指代題要靠上一輪才答得出來，獨立題與別種題不用；選了直接送出
class ProbeMenu extends StatelessWidget {
  const ProbeMenu({super.key, required this.classLabel, required this.onSelected});

  final String? classLabel; // 目前照片的類別代碼；沒有病徵時為 null
  final void Function(String question) onSelected;

  static const String asset = 'assets/dev/followup_probe.json';
  static Future<Map<String, Object?>>? _probe;

  static Future<Map<String, Object?>> get probe => _probe ??= rootBundle
      .loadString(asset)
      .then((s) => jsonDecode(s) as Map<String, Object?>)
      .catchError((Object e, StackTrace st) {
    _probe = null;
    Error.throwWithStackTrace(e, st);
  });

  /// 選單項目：（標籤, 題目），標籤例如「指代 1」「獨立 2」「別種」
  static List<(String, String)> questionsFor(Map<String, Object?> probe, String? classLabel) {
    final classes = (probe['classes'] as Map?) ?? const {};
    final own = (classes[classLabel ?? 'none'] ?? classes['none']) as Map? ?? const {};
    return [
      for (final (i, q) in ((probe['pronoun'] as List?) ?? const []).indexed) ('指代 ${i + 1}', q as String),
      for (final (i, q) in ((own['independent'] as List?) ?? const []).indexed) ('獨立 ${i + 1}', q as String),
      if (own['other'] case final String q) ('別種', q),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: probe,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const SizedBox.shrink();
        return PopupMenuButton<String>(
          icon: const Icon(Icons.quiz_outlined),
          tooltip: '測試問題',
          onSelected: onSelected,
          itemBuilder: (context) => [
            for (final (tag, question) in questionsFor(data, classLabel))
              PopupMenuItem(value: question, child: Text('$tag｜$question')),
          ],
        );
      },
    );
  }
}
