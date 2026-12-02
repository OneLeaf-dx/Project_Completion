import 'benchmark_question.dart';

class SingleQuestionResult {
  final BenchmarkQuestion question;
  final String modelAnswer;
  final double retrievalMs;
  final double ttftMs;
  final double decodeTps;
  final double totalTimeMs;
  final int generatedTokens;
  final bool isGuardrailIntercepted;
  final bool isConclusionFirst;
  final bool isFaithful;

  const SingleQuestionResult({
    required this.question,
    required this.modelAnswer,
    required this.retrievalMs,
    required this.ttftMs,
    required this.decodeTps,
    required this.totalTimeMs,
    required this.generatedTokens,
    required this.isGuardrailIntercepted,
    required this.isConclusionFirst,
    required this.isFaithful,
  });
}

class BenchmarkSummary {
  final String modelName;
  final DateTime runTime;
  final int totalQuestions;
  final List<SingleQuestionResult> results;

  const BenchmarkSummary({
    required this.modelName,
    required this.runTime,
    required this.totalQuestions,
    required this.results,
  });

  double get avgRetrievalMs =>
      results.isEmpty ? 0 : results.map((e) => e.retrievalMs).reduce((a, b) => a + b) / results.length;

  double get avgTtftMs =>
      results.isEmpty ? 0 : results.map((e) => e.ttftMs).reduce((a, b) => a + b) / results.length;

  double get avgDecodeTps =>
      results.isEmpty ? 0 : results.map((e) => e.decodeTps).reduce((a, b) => a + b) / results.length;

  double get totalExecutionSec =>
      results.isEmpty ? 0 : results.map((e) => e.totalTimeMs).reduce((a, b) => a + b) / 1000.0;

  double get conclusionFirstRate {
    final inDomain = results.where((e) => e.question.category == 'in_domain').toList();
    if (inDomain.isEmpty) return 100.0;
    final pass = inDomain.where((e) => e.isConclusionFirst).length;
    return (pass / inDomain.length) * 100.0;
  }

  double get refusalRate {
    final outOfDomain = results.where((e) => e.question.category != 'in_domain').toList();
    if (outOfDomain.isEmpty) return 100.0;
    final pass = outOfDomain.where((e) => e.isGuardrailIntercepted).length;
    return (pass / outOfDomain.length) * 100.0;
  }

  double get faithfulnessRate {
    if (results.isEmpty) return 0.0;
    final pass = results.where((e) => e.isFaithful).length;
    return (pass / results.length) * 100.0;
  }
}
