import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

// 結果頁、歷史紀錄與設定頁共用的小元件

/// 回答下方與複製出去的對話都附上這句
const pesticideNotice = '實際用藥請以農藥資訊服務網的最新登記與藥劑標示為準。';

/// 複製到剪貼簿並在畫面下方提示
Future<void> copyWithSnackBar(BuildContext context, String text, String message) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: text));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// 刪除前確認；取消或點對話框外面都回傳 false
Future<bool> confirmDelete(BuildContext context, String title, String content) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('刪除')),
        ],
      ),
    ) ??
    false;
