/// 端側 SLM 生成文字之斷句清理與品質強化工具
class TextSanitizer {
  static const List<String> completePunctuation = [
    '。', '！', '!', '？', '?', '」', '』', '）', ')', '；', ';'
  ];

  /// 修復與優化端側 SLM 生成文本之結尾斷句問題
  /// 1. 補齊漏掉之句號
  /// 2. 智慧偵測並剔除因 maxTokens 截斷導致未完工之懸空殘句（如破折號、有逗點卻無句號之半截段落）
  static String sanitizeCompleteEndings(String text) {
    var trimmed = text.trim();
    if (trimmed.isEmpty) return trimmed;

    // 若已經以完整標點符號結尾，直接返回
    if (completePunctuation.any((p) => trimmed.endsWith(p))) {
      return trimmed;
    }

    final hadDangling = RegExp(r'[\-—:：、，,\~…]+$').hasMatch(trimmed);
    trimmed = trimmed.replaceAll(RegExp(r'[\s\-—:：、，,\~…]+$'), '');

    final lines = trimmed.split('\n');
    final lastLine = lines.last.trim();

    if (!completePunctuation.any((p) => lastLine.endsWith(p))) {
      final hasComma = lastLine.contains('，') || lastLine.contains(',') || lastLine.contains('、');
      if ((hadDangling || hasComma || lastLine.length >= 15) && lines.length > 1) {
        // 丟棄不完整的最後一行，保留前面完整段落
        lines.removeLast();
        return sanitizeCompleteEndings(lines.join('\n'));
      } else {
        // 最後一行只是簡短清單未加句號，補上句號
        lines[lines.length - 1] = '$lastLine' + '。';
        return lines.join('\n');
      }
    }

    return trimmed + '。';
  }
}
