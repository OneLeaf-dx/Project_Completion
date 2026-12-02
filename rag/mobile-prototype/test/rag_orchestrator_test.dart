import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:citrus_rag_mobile/core/services/knowledge_retrieval_service.dart';
import 'package:citrus_rag_mobile/core/services/rag_orchestrator_service.dart';
import 'package:citrus_rag_mobile/domain/models/retrieval_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final file = File('assets/knowledge/citrus_hierarchical_kb.json');
    final jsonStr = await file.readAsString();
    await KnowledgeRetrievalService.instance.loadKnowledgeBase(jsonStr);
  });

  group('Phase 3 端側 RAG 全鏈路協同編排測試 (RAG Orchestrator Pipeline)', () {
    test('領域內問題應正常召回切片並串流生成結論先行答覆', () async {
      final pack = await RagOrchestratorService.instance.processQuestion('茂谷柑葉面出現火山口隆起破裂，鮮黃色光暈，是什麼病？');
      expect(pack.retrievalResult.guardrailStatus, equals(GuardrailStatus.allowed));
      expect(pack.retrievalResult.hasSlices, isTrue);

      final tokens = await pack.tokenStream.toList();
      expect(tokens.isNotEmpty, isTrue);
      final fullText = tokens.join('');
      expect(fullText.contains('結論先行') || fullText.contains('潰瘍病'), isTrue);
    });

    test('跨作物誘餌 (芒果) 應由安全護欄直接阻絕，不呼叫推論引擎', () async {
      final pack = await RagOrchestratorService.instance.processQuestion('愛文芒果炭疽病如何用藥？');
      expect(pack.retrievalResult.guardrailStatus, equals(GuardrailStatus.rejectedOutOfDomain));
      expect(pack.retrievalResult.hasSlices, isFalse);

      final tokens = await pack.tokenStream.toList();
      final fullText = tokens.join('');
      expect(fullText.contains('端側安全護欄攔截'), isTrue);
    });

    test('無關文字應由 0-Hit 護欄阻絕', () async {
      final pack = await RagOrchestratorService.instance.processQuestion('天氣好想去爬山');
      expect(pack.retrievalResult.guardrailStatus, equals(GuardrailStatus.rejectedZeroHit));

      final tokens = await pack.tokenStream.toList();
      final fullText = tokens.join('');
      expect(fullText.contains('0-Hit 護欄保護'), isTrue);
    });
  });
}
