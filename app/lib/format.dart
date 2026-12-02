// 時間與大小的寫法：匯出資料夾、歷史紀錄 id、測試數據的開頭與歷史紀錄的畫面共用

String pad2(int v) => v.toString().padLeft(2, '0');

/// 20260930-141200：匯出資料夾與歷史紀錄的 id
String compactTimestamp(DateTime t) =>
    '${t.year}${pad2(t.month)}${pad2(t.day)}-${pad2(t.hour)}${pad2(t.minute)}${pad2(t.second)}';

// 歷史紀錄的列表、詳細頁與續問頁顯示用
String formatHistoryDate(DateTime t) =>
    '${t.year}/${pad2(t.month)}/${pad2(t.day)}（週${const ['一', '二', '三', '四', '五', '六', '日'][t.weekday - 1]}）';

String formatHistoryClock(DateTime t) => '${pad2(t.hour)}:${pad2(t.minute)}';

String formatHistoryTime(DateTime t) => '${formatHistoryDate(t)} ${formatHistoryClock(t)}';

String formatHistorySize(int bytes) =>
    bytes < 1e6 ? '${(bytes / 1e3).toStringAsFixed(0)} KB' : '${(bytes / 1e6).toStringAsFixed(1)} MB';
