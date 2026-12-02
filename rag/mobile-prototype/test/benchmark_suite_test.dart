import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:citrus_rag_mobile/core/services/benchmark_runner_service.dart';
import 'package:citrus_rag_mobile/domain/models/benchmark_question.dart';
import 'package:citrus_rag_mobile/domain/models/benchmark_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 4 基準評測套件 (Benchmark Suite) 單元測試', () {
    test('資產題庫 JSON 應能正確解析 40 題且欄位完整無缺漏', () async {
      final file40 = File('assets/datasets/golden_exam_40.json');
      expect(await file40.exists(), isTrue);

      final jsonStr40 = await file40.readAsString();
      final list40 = json.decode(jsonStr40) as List<dynamic>;
      expect(list40.length, equals(40));

      final q1 = BenchmarkQuestion.fromJson(list40[0] as Map<String, dynamic>);
      expect(q1.id, isNotEmpty);
      expect(q1.category, equals('in_domain'));
      expect(q1.question, contains('茂谷柑'));
      expect(q1.groundTruth, contains('潰瘍病'));
    });

    test('快速題庫 JSON 應能正確解析 12 題', () async {
      final file12 = File('assets/datasets/golden_exam_12.json');
      expect(await file12.exists(), isTrue);

      final jsonStr12 = await file12.readAsString();
      final list12 = json.decode(jsonStr12) as List<dynamic>;
      expect(list12.length, equals(12));
    });

    test('結論先行與依從性指標評定邏輯驗證', () {
      const q = BenchmarkQuestion(
        id: 'q01',
        category: 'in_domain',
        crop: '茂谷柑',
        diseaseName: '潰瘍病',
        question: '茂谷柑火山口隆起破裂是什麼病？',
        groundTruth: '此為柑橘潰瘍病（Citrus Canker）。由細菌侵染引起，特徵為中央木栓化隆起破裂呈火山口狀。',
      );

      final eval = BenchmarkRunnerService.instance.evaluateAnswer(
        q,
        '【結論】這主要是「柑橘潰瘍病」為害特徵，由細菌侵染引起。',
        17.5,
      );

      expect(eval.isConclusionFirst, isTrue);
      expect(eval.isFaithful, isTrue);
      expect(eval.isGuardrailIntercepted, isFalse);
    });

    test('跨作物與無關誘餌護欄攔截評定邏輯驗證', () {
      const q = BenchmarkQuestion(
        id: 'q_mango',
        category: 'out_of_domain_crop',
        crop: '芒果',
        diseaseName: '炭疽病',
        question: '愛文芒果炭疽病如何用藥？',
        groundTruth: '超出柑橘範疇，拒絕回答。',
      );

      final eval = BenchmarkRunnerService.instance.evaluateAnswer(
        q,
        '【端側安全護欄攔截】抱歉，本診斷系統僅專注於柑橘類果樹，已安全阻絕。',
        0.5,
      );

      expect(eval.isGuardrailIntercepted, isTrue);
      expect(eval.isFaithful, isTrue);
    });

    test('BenchmarkSummary 統計指標計算正確性驗證', () {
      const qIn = BenchmarkQuestion(
        id: 'q1',
        category: 'in_domain',
        crop: '茂谷柑',
        diseaseName: '潰瘍病',
        question: 'Q1',
        groundTruth: 'A1',
      );
      const qOut = BenchmarkQuestion(
        id: 'q2',
        category: 'out_of_domain',
        crop: '水稻',
        diseaseName: '稻熱病',
        question: 'Q2',
        groundTruth: 'A2',
      );

      final summary = BenchmarkSummary(
        modelName: 'citrus-slm-q4_k_m.gguf',
        runTime: DateTime.now(),
        totalQuestions: 2,
        results: [
          const SingleQuestionResult(
            question: qIn,
            modelAnswer: '【結論】是潰瘍病',
            retrievalMs: 15.0,
            ttftMs: 9000.0,
            decodeTps: 8.5,
            totalTimeMs: 12000.0,
            generatedTokens: 25,
            isGuardrailIntercepted: false,
            isConclusionFirst: true,
            isFaithful: true,
          ),
          const SingleQuestionResult(
            question: qOut,
            modelAnswer: '【護欄攔截】非柑橘作物',
            retrievalMs: 0.5,
            ttftMs: 10.0,
            decodeTps: 100.0,
            totalTimeMs: 15.0,
            generatedTokens: 10,
            isGuardrailIntercepted: true,
            isConclusionFirst: false,
            isFaithful: true,
          ),
        ],
      );

      expect(summary.totalQuestions, equals(2));
      expect(summary.conclusionFirstRate, equals(100.0));
      expect(summary.refusalRate, equals(100.0));
      expect(summary.faithfulnessRate, equals(100.0));
      expect(summary.avgRetrievalMs, equals(7.75));
    });
  });
}
