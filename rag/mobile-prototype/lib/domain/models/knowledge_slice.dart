class KnowledgeSlice {
  final String id;
  final String crop;
  final String diseaseName;
  final String category;
  final String symptoms;
  final String preventionAndTreatment;

  const KnowledgeSlice({
    required this.id,
    required this.crop,
    required this.diseaseName,
    required this.category,
    required this.symptoms,
    required this.preventionAndTreatment,
  });

  factory KnowledgeSlice.fromJson(Map<String, dynamic> json) {
    return KnowledgeSlice(
      id: json['id'] as String? ?? '',
      crop: json['crop'] as String? ?? '',
      diseaseName: json['disease_name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      symptoms: json['symptoms'] as String? ?? '',
      preventionAndTreatment: json['prevention_and_treatment'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'crop': crop,
    'disease_name': diseaseName,
    'category': category,
    'symptoms': symptoms,
    'prevention_and_treatment': preventionAndTreatment,
  };

  /// 產生標準 RAG 開卷切片文本 (格式與微調 SFT v5 完全對齊)
  String get formattedText {
    return '【$crop $diseaseName】症狀:$symptoms 防治:$preventionAndTreatment';
  }

  /// 簡要摘要標籤
  String get summary {
    return '[$category] $crop $diseaseName';
  }
}
