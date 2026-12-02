import 'dart:async';
import '../../domain/models/retrieval_result.dart';
import 'edge_guardrail_service.dart';
import 'knowledge_retrieval_service.dart';
import 'local_llm_service.dart';

/// 端側 RAG 全鏈路協同編排服務 (RAG Orchestrator Service)
/// 貫穿：問題輸入 ➔ 安全護欄 ➔ 切片檢索 ➔ Prompt 模板 ➔ SLM 串流推論 ➔ 遙測更新
class RagOrchestratorService {
  static final RagOrchestratorService instance = RagOrchestratorService._();
  RagOrchestratorService._();

  /// 執行完整 RAG 生成流程，並回傳 (RetrievalResult, Stream<String> tokenStream)
  Future<({RetrievalResult retrievalResult, Stream<String> tokenStream})> processQuestion(
    String question,
  ) async {
    // 1. 執行端側安全護欄與知識庫切片檢索
    final retrievalResult = await KnowledgeRetrievalService.instance.retrieve(question);

    // 2. 若觸發安全護欄 (跨作物拒答)
    if (retrievalResult.guardrailStatus == GuardrailStatus.rejectedOutOfDomain) {
      return (
        retrievalResult: retrievalResult,
        tokenStream: Stream.value(
          '【端側安全護欄攔截】抱歉，本助手專注於柑橘類（茂谷柑、桶柑、椪柑）之病蟲害與田間管理。檢測到非柑橘作物關鍵字，已自動阻絕檢索以維護專業精準度。',
        ),
      );
    }

    // 3. 若為 0-Hit 無相關切片
    if (retrievalResult.guardrailStatus == GuardrailStatus.rejectedZeroHit || !retrievalResult.hasSlices) {
      return (
        retrievalResult: retrievalResult,
        tokenStream: Stream.value(
          '【端側 0-Hit 護欄保護】資料庫中查無與此病徵高信心吻合之柑橘權威知識切片。為防止 AI 猜測產生幻覺，建議諮詢在地農改場專家或提供更詳細葉片病徵。',
        ),
      );
    }

    // 4. 封裝開卷接地 Prompt (對齊 SFT v5 微調格式)
    final promptBuffer = StringBuffer();
    promptBuffer.writeln('【依據切片】');
    for (int i = 0; i < retrievalResult.slices.length; i++) {
      promptBuffer.writeln('${i + 1}. ${retrievalResult.slices[i].formattedText}');
    }
    promptBuffer.writeln('\n【果農諮詢問題】\n$question');

    // 5. 調用本地 SLM 推論引擎
    final tokenStream = LocalLlmService.instance.generateStream(
      prompt: promptBuffer.toString(),
      maxTokens: 420,
      temperature: 0.1,
    );

    return (
      retrievalResult: retrievalResult,
      tokenStream: tokenStream,
    );
  }
}
