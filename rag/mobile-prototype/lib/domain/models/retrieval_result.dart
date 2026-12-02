import 'knowledge_slice.dart';

enum GuardrailStatus {
  /// 正常通過安全護欄 (屬於柑橘病蟲害與生理管理範疇)
  allowed,

  /// 遭到端側安全護欄攔截 (跨作物干擾題，如芒果、水稻、茶樹等)
  rejectedOutOfDomain,

  /// 遭到端側安全護欄攔截 (檢索相關度低於門檻 0-Hit 阻絕)
  rejectedZeroHit,
}

class RetrievalResult {
  final String query;
  final List<KnowledgeSlice> slices;
  final List<double> scores;
  final double latencyMs;
  final GuardrailStatus guardrailStatus;
  final String? rejectionReason;

  const RetrievalResult({
    required this.query,
    required this.slices,
    required this.scores,
    required this.latencyMs,
    required this.guardrailStatus,
    this.rejectionReason,
  });

  bool get isAllowed => guardrailStatus == GuardrailStatus.allowed;
  bool get hasSlices => slices.isNotEmpty;
  int get hitCount => slices.length;
  double get topScore => scores.isNotEmpty ? scores.first : 0.0;
}
