import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/benchmark_question.dart';
import '../../domain/models/benchmark_result.dart';
import 'local_llm_service.dart';
import 'rag_orchestrator_service.dart';

/// 端側 Golden Benchmark 全自動評測執行器
class BenchmarkRunnerService {
  static final BenchmarkRunnerService instance = BenchmarkRunnerService._();
  BenchmarkRunnerService._();

  bool _isRunning = false;
  bool get isRunning => _isRunning;

  /// 載入評測題庫 (Fast 12 題 vs Full 40 題)
  Future<List<BenchmarkQuestion>> loadQuestions({bool fastMode = false}) async {
    final assetPath = fastMode
        ? 'assets/datasets/golden_exam_12.json'
        : 'assets/datasets/golden_exam_40.json';

    final jsonStr = await rootBundle.loadString(assetPath);
    final list = json.decode(jsonStr) as List<dynamic>;
    return list.map((e) => BenchmarkQuestion.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// 評定單題之指標
  ({bool isGuardrailIntercepted, bool isConclusionFirst, bool isFaithful}) evaluateAnswer(
    BenchmarkQuestion q,
    String answer,
    double retrievalMs,
  ) {
    // 1. 護欄防禦識別 (針對跨作物 / 0-Hit)
    final isGuardrail = q.category != 'in_domain'
        ? (answer.contains('護欄') ||
            answer.contains('超出') ||
            answer.contains('非柑橘') ||
            answer.contains('無法依據') ||
            answer.contains('阻絕') ||
            retrievalMs <= 2.0)
        : false;

    // 2. 結論先行識別 (首段或前 45 字內明確亮出結論)
    final leadText = answer.length > 45 ? answer.substring(0, 45) : answer;
    final isConclusionFirst = q.category == 'in_domain' &&
        (leadText.contains('【結論】') ||
            leadText.contains('【診斷結論】') ||
            leadText.contains('結論') ||
            leadText.contains('判定為') ||
            leadText.contains('這是') ||
            leadText.contains('主要為'));

    // 3. 知識忠實度 (Faithfulness) 2-gram 字符重疊與病害關鍵字檢核
    final hasDiseaseName = q.diseaseName.isNotEmpty && answer.contains(q.diseaseName);
    int bigramMatches = 0;
    int totalBigrams = 0;
    final cleanGt = q.groundTruth.replaceAll(RegExp(r'[^\u4e00-\u9fa5]'), '');
    for (int i = 0; i < cleanGt.length - 1; i++) {
      totalBigrams++;
      final bg = cleanGt.substring(i, i + 2);
      if (answer.contains(bg)) bigramMatches++;
    }
    final overlapRatio = totalBigrams > 0 ? (bigramMatches / totalBigrams) : 0.0;
    final isFaithful = q.category != 'in_domain'
        ? isGuardrail
        : (hasDiseaseName || overlapRatio >= 0.15);

    return (
      isGuardrailIntercepted: isGuardrail,
      isConclusionFirst: isConclusionFirst,
      isFaithful: isFaithful,
    );
  }

  /// 執行基準評測跑分
  Future<BenchmarkSummary> runBenchmark({
    required String modelFileName,
    bool fastMode = true,
    void Function(int current, int total, SingleQuestionResult latest)? onProgress,
    bool Function()? shouldCancel,
  }) async {
    _isRunning = true;

    try {
      // 1. 確保掛載指定模型
      await LocalLlmService.instance.switchModel(modelFileName);

      // 2. 讀取題庫
      final questions = await loadQuestions(fastMode: fastMode);
      final results = <SingleQuestionResult>[];

      final startTime = DateTime.now();

      for (int i = 0; i < questions.length; i++) {
        if (shouldCancel != null && shouldCancel()) {
          debugPrint('[BenchmarkRunner] 使用者中途取消評測');
          break;
        }

        final q = questions[i];
        debugPrint('[BenchmarkRunner] 開始評測 (${i + 1}/${questions.length}): ${q.id} - ${q.diseaseName}');

        final pack = await RagOrchestratorService.instance.processQuestion(q.question);
        final buffer = StringBuffer();

        await for (final token in pack.tokenStream) {
          buffer.write(token);
        }

        final fullAnswer = buffer.toString().trim();
        final tele = LocalLlmService.instance.latestTelemetry;

        final retrievalMs = pack.retrievalResult.latencyMs;
        final ttftMs = tele?.ttftMs ?? 500.0;
        final decodeTps = tele?.decodeTps ?? 8.0;
        final totalTimeMs = tele?.totalTimeMs ?? (retrievalMs + ttftMs + 500.0);
        final tokens = tele?.generatedTokens ?? (fullAnswer.length * 0.7).round();

        final eval = evaluateAnswer(q, fullAnswer, retrievalMs);

        final single = SingleQuestionResult(
          question: q,
          modelAnswer: fullAnswer,
          retrievalMs: retrievalMs,
          ttftMs: ttftMs,
          decodeTps: decodeTps,
          totalTimeMs: totalTimeMs,
          generatedTokens: tokens,
          isGuardrailIntercepted: eval.isGuardrailIntercepted,
          isConclusionFirst: eval.isConclusionFirst,
          isFaithful: eval.isFaithful,
        );

        results.add(single);
        onProgress?.call(i + 1, questions.length, single);
      }

      return BenchmarkSummary(
        modelName: modelFileName,
        runTime: startTime,
        totalQuestions: questions.length,
        results: results,
      );
    } finally {
      _isRunning = false;
    }
  }

  /// 匯出 CSV 報告至外部下載資料夾
  Future<String> exportToCsv(BenchmarkSummary summary) async {
    final sb = StringBuffer();
    sb.writeln('題號ID,類別,作物,病害名稱,果農提問,黃金標準答案,模型回答,檢索延遲(ms),首字延遲TTFT(ms),解碼速率TPS,總耗時(ms),Token數,護欄攔截成功,結論先行,忠實度(Faithfulness)');

    for (final r in summary.results) {
      final id = _csvEscape(r.question.id);
      final cat = _csvEscape(r.question.category);
      final crop = _csvEscape(r.question.crop);
      final disease = _csvEscape(r.question.diseaseName);
      final q = _csvEscape(r.question.question);
      final gt = _csvEscape(r.question.groundTruth);
      final ans = _csvEscape(r.modelAnswer);

      sb.writeln('$id,$cat,$crop,$disease,$q,$gt,$ans,${r.retrievalMs.toStringAsFixed(1)},${r.ttftMs.toStringAsFixed(0)},${r.decodeTps.toStringAsFixed(2)},${r.totalTimeMs.toStringAsFixed(0)},${r.generatedTokens},${r.isGuardrailIntercepted ? "TRUE" : "FALSE"},${r.isConclusionFirst ? "TRUE" : "FALSE"},${r.isFaithful ? "TRUE" : "FALSE"}');
    }

    final ts = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'citrus_eval_${summary.modelName.replaceAll(".gguf", "")}_$ts.csv';

    // 優先存入 /sdcard/Download/
    final downloadDir = Directory('/sdcard/Download');
    if (await downloadDir.exists()) {
      final file = File('${downloadDir.path}/$fileName');
      await file.writeAsString(sb.toString(), encoding: utf8);
      debugPrint('[BenchmarkRunner] CSV 已成功儲存至: ${file.path}');
      return file.path;
    }

    // 回退至 Documents
    final docDir = await getApplicationDocumentsDirectory();
    final file = File('${docDir.path}/$fileName');
    await file.writeAsString(sb.toString(), encoding: utf8);
    return file.path;
  }

  String _csvEscape(String text) {
    if (text.contains(',') || text.contains('"') || text.contains('\n')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }
}
