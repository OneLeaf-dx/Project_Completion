import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../chat.dart';
import '../llm_models.dart';
import '../rag.dart';

// 一輪問答：使用者的問題（自動建議沒有）、Markdown 回答、截斷提示與資料來源。
// 結果頁與歷史紀錄共用（0.9.0 從結果頁原樣抽出）
class ChatTurnView extends StatelessWidget {
  const ChatTurnView({super.key, required this.turn, required this.sources, required this.onCopyUrl});

  final ChatTurn turn;
  final List<KnowledgeSource> sources; // 這一輪回答用到的切片出處；生成中、失敗或沒有呼叫模型時為空
  final void Function(String url) onCopyUrl;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final waitingForEngine = turn.answer.isEmpty && turn.engineWaitMs == null;
    final answer = turn.answer.isNotEmpty
        ? turn.answer
        : waitingForEngine
        ? '正在準備離線 AI 模型…'
        : '思考中…';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (turn.displayQuestion != null)
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.only(left: 48, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                turn.displayQuestion!,
                style: TextStyle(fontSize: 15, color: colors.onPrimaryContainer),
              ),
            ),
          ),
        // 內含模型的 APK 第一次啟動時，等的是模型複製到文件目錄（約 1 分鐘），顯示進度
        ValueListenableBuilder(
          valueListenable: BundledModel.progress,
          builder: (context, progress, _) => MarkdownBody(
            data: waitingForEngine && progress != null
                ? '第一次使用，正在準備內建的 AI 模型（${(progress * 100).round()}%），約需 1 分鐘…'
                : answer,
            selectable: true, // 保留文字可選取的特性
            // 沒指定的樣式（粗體、標題等）由 flutter_markdown 依主題補上，深色模式也正確
            styleSheet: MarkdownStyleSheet(
              p: TextStyle(
                fontSize: 15.0,
                height: 1.6,
                color: turn.failed ? colors.error : colors.onSurface,
              ),
              listBullet: TextStyle(fontSize: 15.0, color: colors.onSurface),
            ),
          ),
        ),
        if (turn.trimmed)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '（回答較長，已截到最後一個完整句子）',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
        if (sources.isNotEmpty) _buildSources(context),
        // 歷史紀錄讀回時，當時用的切片在目前的知識庫找不到（知識庫 0.8.7 起凍結，正常不會出現）
        if (turn.rag?.missingSliceIds case final missing? when missing.isNotEmpty && turn.fromModel)
          Text(
            '另有 ${missing.length} 筆資料來源：知識庫已更新，找不到這筆（${missing.join('、')}）',
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  // 預設收合，避免來源清單比回答還長；點一下複製網址
  Widget _buildSources(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = TextStyle(fontSize: 12, height: 1.5, color: colors.onSurfaceVariant);
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        dense: true,
        visualDensity: VisualDensity.compact,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text('資料來源（${sources.length} 筆，點一下複製網址）', style: style),
        children: [
          for (final source in sources)
            InkWell(
              onTap: () => onCopyUrl(source.url),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text('• ${source.label}', style: style),
              ),
            ),
        ],
      ),
    );
  }
}
