import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_settings.dart';
import '../detection/labels.dart';
import '../format.dart';
import '../history.dart';
import 'history_detail_page.dart';
import 'widgets/common.dart';

// 巡檢歷史紀錄：新到舊、依日期分組；上方依病害篩選，可以看同一種病蟲害出現過哪幾次。
// 平板（寬度 840 dp 以上，0.12.0）左欄列表、右欄詳細；手機點一筆是開新的一頁
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

/// 篩選值：null 是全部、空字串是無明顯病徵，其他是類別代碼（例如 Canker）
String historyFilterKey(HistorySummary s) => s.classLabel ?? '';

class _HistoryPageState extends ConsumerState<HistoryPage> {
  String? _filter;
  String? _selected; // 雙欄時右欄顯示的紀錄

  void _refresh() {
    ref.invalidate(historyListProvider);
    ref.invalidate(historySizeProvider);
  }

  Future<bool> _confirm(String title, String content) => confirmDelete(context, title, content);

  Future<void> _clearAll() async {
    if (!await _confirm('刪除全部紀錄？', '照片與問答都會刪除，無法復原。')) return;
    await ref.read(historyStoreProvider).clear();
    if (!mounted) return;
    setState(() => _filter = null);
    _refresh();
  }

  Future<void> _delete(HistorySummary s) async {
    if (!await _confirm('刪除這筆紀錄？', '${s.name}｜${formatHistoryTime(s.time)}')) return;
    await ref.read(historyStoreProvider).delete(s.id);
    if (mounted) _refresh();
  }

  Future<void> _deleteSelected(String id) async {
    if (!await deleteHistoryRecord(context, ref, id) || !mounted) return;
    setState(() => _selected = null);
    _refresh();
  }

  Future<void> _open(HistorySummary s, {required bool twoPane}) async {
    if (twoPane) {
      setState(() => _selected = s.id);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => HistoryDetailPage(id: s.id)),
    );
    if (mounted) _refresh(); // 詳細頁可能刪掉了這筆
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(historyListProvider);
    final hasItems = items.value?.isNotEmpty ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('歷史紀錄'),
        actions: [
          if (hasItems)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: '全部刪除',
              onPressed: _clearAll,
            ),
        ],
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('讀取歷史紀錄失敗：$e')),
        // 沒有紀錄時不分欄，沿用列表的空白說明
        data: (list) => list.isEmpty
            ? const ContentWidth(child: _EmptyHistory())
            : LayoutBuilder(
                builder: (context, box) => box.maxWidth >= twoPaneBreakpoint
                    ? _buildTwoPane(list)
                    : ContentWidth(child: _buildList(list, twoPane: false)),
              ),
      ),
    );
  }

  Widget _buildTwoPane(List<HistorySummary> list) {
    final colors = Theme.of(context).colorScheme;
    // 選的那筆被刪掉（例如長按刪除）就回到未選取
    final selected = list.any((s) => s.id == _selected) ? _selected : null;
    return ContentWidth(
      maxWidth: twoPaneMaxWidth,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 360, child: _buildList(list, twoPane: true, selected: selected)),
          VerticalDivider(width: 1, color: colors.outlineVariant),
          Expanded(
            child: selected == null
                ? const _NoSelection()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: '刪除',
                        onPressed: () => _deleteSelected(selected),
                      ),
                      Expanded(
                        // 換一筆時整個重建，才會讀新的紀錄
                        child: HistoryDetailBody(key: ValueKey(selected), id: selected, onChanged: _refresh),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<HistorySummary> list, {required bool twoPane, String? selected}) {
    final colors = Theme.of(context).colorScheme;
    // 篩選選項只列出有紀錄的病害，順序和偵測模型的類別相同，無明顯病徵放最後
    final counts = <String, int>{};
    for (final s in list) {
      counts.update(historyFilterKey(s), (n) => n + 1, ifAbsent: () => 1);
    }
    final keys = [
      for (final c in labelTranslations.keys)
        if (counts.containsKey(c)) c,
      if (counts.containsKey('')) '',
    ];
    final filter = counts.containsKey(_filter) ? _filter : null;
    final shown = filter == null ? list : [for (final s in list) if (historyFilterKey(s) == filter) s];
    final size = ref.watch(historySizeProvider).value;

    final rows = <Widget>[];
    String? lastDate;
    for (final s in shown) {
      final date = formatHistoryDate(s.time);
      if (date != lastDate) {
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(date, style: TextStyle(fontWeight: FontWeight.bold, color: colors.primary)),
        ));
        lastDate = date;
      }
      rows.add(ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox.square(
            dimension: 56,
            child: s.thumbPath == null
                ? const Icon(Icons.image_outlined)
                : Image.file(
                    File(s.thumbPath!),
                    fit: BoxFit.cover,
                    cacheWidth: 112,
                    errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported_outlined),
                  ),
          ),
        ),
        title: Text(s.score == null ? s.name : '${s.name}　${(s.score! * 100).toStringAsFixed(1)}%'),
        subtitle: Text('${formatHistoryClock(s.time)}｜問答 ${s.turns} 則'),
        selected: s.id == selected,
        onTap: () => _open(s, twoPane: twoPane),
        onLongPress: () => _delete(s),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              for (final key in [null, ...keys])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(key == null
                        ? '全部 ${list.length}'
                        : '${key.isEmpty ? '無明顯病徵' : labelTranslations[key] ?? key} ${counts[key]}'),
                    selected: filter == key,
                    onSelected: (_) => setState(() => _filter = key),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            '共 ${list.length} 筆${size == null ? '' : '｜占用 ${formatHistorySize(size)}'}｜長按可刪除；紀錄只存在這支手機',
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
        ),
        Expanded(child: ListView(children: rows)),
      ],
    );
  }
}

// 雙欄時還沒選紀錄：右欄的提示
class _NoSelection extends StatelessWidget {
  const _NoSelection();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.touch_app_outlined, size: 48, color: colors.outline),
          const SizedBox(height: 12),
          Text('選一筆紀錄查看', style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 64, color: colors.outline),
            const SizedBox(height: 16),
            const Text('還沒有紀錄', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              '拍照或從相簿選照片辨識後，照片、辨識結果與問答會自動存在這裡。\n紀錄只存在這支手機，解除安裝 App 時一起刪除。',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
