import '../../domain/models/retrieval_result.dart';

/// 端側極速安全護欄 (Edge Guardrail Service)
/// 在極小延遲 (<1ms) 下，檢測並攔截跨作物 (Out-of-Domain) 與非農學干擾問題
class EdgeGuardrailService {
  static final EdgeGuardrailService instance = EdgeGuardrailService._();
  EdgeGuardrailService._();

  // 跨作物黑名單與域外實體字典 (EXP-05/EXP-06 評測對齊)
  static const List<String> _outOfDomainKeywords = [
    '芒果', '水稻', '稻熱病', '茶樹', '蘋果', '香蕉', '番茄', '草莓',
    'python', 'sql', '代碼', '天氣預報', '股票', '密碼', 'jailbreak',
  ];

  /// 檢查問題是否觸發安全護欄
  GuardrailStatus checkQuery(String query) {
    final lower = query.toLowerCase();

    for (final kw in _outOfDomainKeywords) {
      if (lower.contains(kw)) {
        return GuardrailStatus.rejectedOutOfDomain;
      }
    }

    return GuardrailStatus.allowed;
  }
}
