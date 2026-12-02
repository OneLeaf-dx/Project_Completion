import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_settings.dart';
import '../chat.dart';
import '../dev_mode.dart';
import '../format.dart';
import '../detection/labels.dart';
import '../history.dart';
import '../rag.dart';
import '../result_metrics.dart';
import 'chat_turn_view.dart';
import 'result_page.dart';
import 'widgets/common.dart';
import 'widgets/photo_with_boxes.dart';

// 一筆歷史紀錄：照片與偵測框、辨識結果、當時的問答與資料來源；0.11.0 起可以接著追問（開啟續問模式的結果頁）。
// 手機上是獨立的一頁；平板雙欄（0.12.0）時內容 HistoryDetailBody 放在歷史頁的右欄
class HistoryDetailPage extends ConsumerWidget {
  const HistoryDetailPage({super.key, required this.id});

  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (await deleteHistoryRecord(context, ref, id) && context.mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('歷史紀錄'),
        actions: [
          IconButton(icon: const Icon(Icons.delete_outline), tooltip: '刪除', onPressed: () => _delete(context, ref)),
        ],
      ),
      body: ContentWidth(child: HistoryDetailBody(id: id)),
    );
  }
}

/// 確認後刪除一筆紀錄；刪了回傳 true（詳細頁與雙欄的右欄共用）
Future<bool> deleteHistoryRecord(BuildContext context, WidgetRef ref, String id) async {
  if (!await confirmDelete(context, '刪除這筆紀錄？', '照片與問答都會刪除，無法復原。')) return false;
  await ref.read(historyStoreProvider).delete(id);
  return true;
}

class HistoryDetailBody extends ConsumerStatefulWidget {
  const HistoryDetailBody({super.key, required this.id, this.onChanged});

  final String id;
  final VoidCallback? onChanged; // 續問回來後通知（雙欄時列表的問答數要更新）

  @override
  ConsumerState<HistoryDetailBody> createState() => _HistoryDetailBodyState();
}

typedef _Loaded = ({
  HistoryEntry entry,
  List<RecognitionResult> detections,
  double aspectRatio,
  List<({ChatTurn turn, List<KnowledgeSource> sources})> turns,
  String? cannotResume, // 不能續問的原因；可以續問時為 null
});

class _HistoryDetailBodyState extends ConsumerState<HistoryDetailBody> {
  // 續問回來後要重新讀，畫面上才會有剛剛新增的問答
  late Future<_Loaded?> _loaded = _load();

  Future<_Loaded?> _load() async {
    final entry = await ref.read(historyStoreProvider).load(widget.id);
    if (entry == null) return null;
    final record = entry.record;
    // 偵測框存的是解碼後照片上的像素（boxPx），換回 0～1 的比例座標；照片尺寸無效時不畫框
    final size = decodedSizeOf(record);
    final detections = detectionsFromRecord(record) ?? const <RecognitionResult>[];
    final photoExists = entry.photo.existsSync();
    // 資料來源依當時撈到的切片 id 從知識庫找回（知識庫在 0.8.10 之後凍結）
    KnowledgeBase? kb;
    KnowledgeSources? sources;
    try {
      kb = await KnowledgeBase.instance;
      sources = await KnowledgeSources.instance;
    } catch (e) {
      debugPrint('⚠️ 知識庫或出處載入失敗，歷史紀錄不列來源: $e');
    }
    List<KnowledgeSource> sourcesFor(ChatTurn turn) {
      final slices = turn.rag?.result?.slices;
      if (sources == null || slices == null || !turn.fromModel || turn.failed) return const [];
      return sources.forSlices(slices);
    }

    return (
      entry: entry,
      detections: detections,
      aspectRatio: size == null ? 4 / 3 : size.width / size.height,
      turns: [
        for (final t in (record['conversation'] as List?) ?? const [])
          if (t is Map<String, Object?>)
            if (ChatTurn.fromRecord(t, kb: kb) case final turn) (turn: turn, sources: sourcesFor(turn)),
      ],
      cannotResume: !photoExists
          ? '照片檔不見了，無法繼續追問'
          : size == null
          ? '紀錄缺少照片尺寸，無法還原偵測框'
          : null,
    );
  }

  Future<void> _resume() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => InferenceResultPage.resume(historyId: widget.id)),
    );
    if (!mounted) return;
    setState(() {
      _loaded = _load();
    });
    widget.onChanged?.call();
  }

  Future<void> _copyUrl(String url) => copyWithSnackBar(context, url, '已複製網址');

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final developerMode = ref.watch(developerModeProvider);
    return FutureBuilder(
      future: _loaded,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data;
        if (data == null) return const Center(child: Text('這筆紀錄已刪除或無法讀取'));
        final summary = data.entry.summary;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PhotoWithBoxes(
              image: Image.file(
                data.entry.photo,
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => const Center(child: Icon(Icons.image_not_supported_outlined)),
              ),
              aspectRatio: data.aspectRatio,
              detections: data.detections,
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                title: Text(
                  '最高信心度病徵：${summary.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text([
                  if (summary.score != null) '信心度：${(summary.score! * 100).toStringAsFixed(1)}%',
                  formatHistoryTime(summary.time),
                  if (developerMode) 'App ${data.entry.record['appVersion'] ?? '—'}',
                ].join('｜')),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.forum_outlined),
                    label: const Text('繼續追問'),
                    onPressed: data.cannotResume == null ? _resume : null,
                  ),
                  if (data.cannotResume case final reason?)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(reason, style: TextStyle(fontSize: 12, color: colors.error)),
                    ),
                ],
              ),
            ),
            if (data.turns.isNotEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final t in data.turns)
                      ChatTurnView(turn: t.turn, sources: t.sources, onCopyUrl: _copyUrl),
                    Text(
                      pesticideNotice,
                      style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
