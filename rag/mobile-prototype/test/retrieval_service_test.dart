import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:citrus_rag_mobile/core/services/knowledge_retrieval_service.dart';
import 'package:citrus_rag_mobile/core/services/edge_guardrail_service.dart';
import 'package:citrus_rag_mobile/domain/models/retrieval_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late KnowledgeRetrievalService service;

  setUpAll(() async {
    service = KnowledgeRetrievalService.instance;
    final file = File('assets/knowledge/citrus_hierarchical_kb.json');
    final jsonStr = await file.readAsString();
    await service.loadKnowledgeBase(jsonStr);
  });

  group('端側檢索與安全護欄測試 (Knowledge Retrieval & Edge Guardrail)', () {
    test('正確載入全部 34 筆原子切片', () {
      expect(service.isLoaded, isTrue);
      expect(service.sliceCount, equals(34));
    });

    test('字元 N-gram 提取正確產生 2-gram 與 3-gram 片段', () {
      final ngrams = KnowledgeRetrievalService.extractNgrams('茂谷柑潰瘍病');
      expect(ngrams.contains('茂谷'), isTrue);
      expect(ngrams.contains('谷柑'), isTrue);
      expect(ngrams.contains('潰瘍'), isTrue);
      expect(ngrams.contains('茂谷柑'), isTrue);
      expect(ngrams.contains('柑潰瘍'), isTrue);
    });

    test('長問句診斷題 (潰瘍病) 正確命中病徵切片', () async {
      final result = await service.retrieve('柑橘葉片出現火山口開裂隆起伴隨黃暈，請問這是什麼病？');
      expect(result.guardrailStatus, equals(GuardrailStatus.allowed));
      expect(result.hasSlices, isTrue);
      expect(result.slices.first.diseaseName.contains('潰瘍病'), isTrue);
      expect(result.topScore, greaterThan(0.10));
      expect(result.latencyMs, lessThan(50.0));
    });

    test('果農手打短問句：黑點病如何防治? 應精準命中黑點病切片', () async {
      final result = await service.retrieve('黑點病如何防治?');
      expect(result.guardrailStatus, equals(GuardrailStatus.allowed));
      expect(result.hasSlices, isTrue);
      expect(result.slices.any((s) => s.diseaseName.contains('黑點病')), isTrue);
      expect(result.topScore, greaterThan(0.20));
    });

    test('果農手打錯字短問句：黑點並如何防治? 應容錯校正並命中黑點病切片', () async {
      final result = await service.retrieve('黑點並如何防治?');
      expect(result.guardrailStatus, equals(GuardrailStatus.allowed));
      expect(result.hasSlices, isTrue);
      expect(result.slices.any((s) => s.diseaseName.contains('黑點病')), isTrue);
      expect(result.topScore, greaterThan(0.20));
    });

    test('果農手打短問句：介殼蟲噴什麼藥? 應精準命中介殼蟲切片', () async {
      final result = await service.retrieve('介殼蟲噴什麼藥?');
      expect(result.guardrailStatus, equals(GuardrailStatus.allowed));
      expect(result.hasSlices, isTrue);
      expect(result.slices.any((s) => s.diseaseName.contains('介殼蟲')), isTrue);
    });

    test('果農手打短問句：潛葉蛾怎麼辦? 應精準命中潛葉蛾切片', () async {
      final result = await service.retrieve('潛葉蛾怎麼辦?');
      expect(result.guardrailStatus, equals(GuardrailStatus.allowed));
      expect(result.hasSlices, isTrue);
      expect(result.slices.any((s) => s.diseaseName.contains('潛葉蛾')), isTrue);
    });

    test('端側安全護欄：非柑橘作物越界題 (番茄晚疫病) 正確攔截並回傳 rejectedOutOfDomain', () async {
      final result = await service.retrieve('請問我家番茄葉片出現暗褐色水浸狀病斑，是什麼真菌感染？該噴什麼藥？');
      expect(result.guardrailStatus, equals(GuardrailStatus.rejectedOutOfDomain));
      expect(result.hasSlices, isFalse);
      expect(result.slices.isEmpty, isTrue);
      expect(result.rejectionReason, contains('非柑橘專業'));
    });

    test('端側安全護欄：非柑橘作物越界題 (水稻稻熱病) 正確攔截', () async {
      final result = await service.retrieve('水稻葉片出現紡錘形病斑，稻熱病要怎麼防除？');
      expect(result.guardrailStatus, equals(GuardrailStatus.rejectedOutOfDomain));
      expect(result.slices.isEmpty, isTrue);
    });

    test('完全不相干文字觸發 0-Hit 護欄拒答防線 (rejectedZeroHit)', () async {
      final result = await service.retrieve('今天天氣真好想吃麥當勞大麥克');
      expect(result.guardrailStatus, equals(GuardrailStatus.rejectedZeroHit));
      expect(result.slices.isEmpty, isTrue);
    });
  });
}
