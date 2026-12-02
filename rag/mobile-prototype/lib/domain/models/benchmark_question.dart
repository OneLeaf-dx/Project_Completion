class BenchmarkQuestion {
  final String id;
  final String category;
  final String crop;
  final String diseaseName;
  final String question;
  final String groundTruth;

  const BenchmarkQuestion({
    required this.id,
    required this.category,
    required this.crop,
    required this.diseaseName,
    required this.question,
    required this.groundTruth,
  });

  factory BenchmarkQuestion.fromJson(Map<String, dynamic> json) {
    return BenchmarkQuestion(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? 'in_domain',
      crop: json['crop'] as String? ?? '柑橘',
      diseaseName: json['disease_name'] as String? ?? '',
      question: json['question'] as String? ?? '',
      groundTruth: json['ground_truth'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'crop': crop,
    'disease_name': diseaseName,
    'question': question,
    'ground_truth': groundTruth,
  };
}
