import 'package:flutter_test/flutter_test.dart';
import 'package:citrus_rag_mobile/core/utils/text_sanitizer.dart';

void main() {
  group('TextSanitizer 結尾斷句與品質修復測試', () {
    test('完整結尾之文字應保持原樣', () {
      const input = '【結論】這是柑橘潰瘍病。';
      expect(TextSanitizer.sanitizeCompleteEndings(input), equals(input));
    });

    test('簡短語句缺少句號應自動補上句號', () {
      const input = '【結論】這是柑橘潰瘍病，請立即使用波爾多液防治';
      expect(TextSanitizer.sanitizeCompleteEndings(input), equals('$input。'));
    });

    test('多行條列最後一行僅漏句號應自動補齊', () {
      const input = '【結論】這是柑橘潰瘍病：\n1. 噴藥預防。\n2. 剪除病枝病葉';
      expect(
        TextSanitizer.sanitizeCompleteEndings(input),
        equals('【結論】這是柑橘潰瘍病：\n1. 噴藥預防。\n2. 剪除病枝病葉。'),
      );
    });

    test('最後一行因 maxTokens 截斷懸空破折號應安全回退至上一完整段落', () {
      const input =
          '【結論】這是柑橘潰瘍病。\n1. 加強巡園診斷：務必全面巡園。\n2. 藥劑防治：落實夏秋抹芽控梢，去零留整，促使全園新梢抽發—';
      expect(
        TextSanitizer.sanitizeCompleteEndings(input),
        equals('【結論】這是柑橘潰瘍病。\n1. 加強巡園診斷：務必全面巡園。'),
      );
    });

    test('最後一行包含逗號但無終結標點應識別為未完句子並丟棄', () {
      const input =
          '【結論】這是柑橘潰瘍病：\n1. 噴藥預防。\n2. 剪除病枝病葉，並將病殘體移出果園進行集中燒毀或深埋，以減少感染源擴散造成後續新梢再次受害促使抽發';
      expect(
        TextSanitizer.sanitizeCompleteEndings(input),
        equals('【結論】這是柑橘潰瘍病：\n1. 噴藥預防。'),
      );
    });
  });
}
