import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'format.dart';

// ==========================================
// 匯出本次結果（開發者模式）
// ==========================================
// 每次匯出一個資料夾：result.json（給程式讀）、report.txt（給人看），以及原圖（可關閉）。
// 原圖另存成獨立檔案、不塞進 JSON，文字檔維持十幾 KB。
// 同一個 result.json 格式之後也是歷史紀錄（App 0.9）的儲存格式。
class ResultExporter {
  static const String schema = 'oneleaf-result/1';
  static const _channel = MethodChannel('oneleaf/device');

  /// 資料夾名稱：時間加照片原檔名（不含副檔名），例如 20260930-141200_02_Canker_00000
  static String folderName(DateTime time, String? photoName) {
    final stamp = compactTimestamp(time);
    if (photoName == null) return stamp;
    final dot = photoName.lastIndexOf('.');
    final stem = sanitize(dot > 0 ? photoName.substring(0, dot) : photoName);
    return stem.isEmpty ? stamp : '${stamp}_$stem';
  }

  /// 只留下字母、數字（含中文）、底線、連字號與句點，並限制長度，避免奇怪的檔名寫不進去
  static String sanitize(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^\p{L}\p{N}_\-.]', unicode: true), '_');
    return cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned;
  }

  /// 寫入一筆結果並回傳資料夾。先試公用的 Download/OneLeaf（Android 11 起不需權限，
  /// adb pull 與檔案管理員都拿得到）；寫不進去（Android 10 以前需要儲存權限）就改存 App 專屬資料夾
  static Future<Directory> export({
    required String folderName,
    required Map<String, Object?> record,
    required String report,
    String? photoPath,
  }) async {
    final roots = [?await _publicRoot(), await _privateRoot()];
    Object? lastError;
    for (final root in roots) {
      try {
        return await write(
          root: root,
          folderName: folderName,
          record: record,
          report: report,
          photoPath: photoPath,
        );
      } catch (e) {
        debugPrint('⚠️ 無法匯出到 ${root.path}: $e');
        lastError = e;
      }
    }
    throw StateError('匯出失敗：$lastError');
  }

  static Future<Directory?> _publicRoot() async {
    try {
      final downloads = await _channel.invokeMethod<String>('downloadsDir');
      return downloads == null ? null : Directory('$downloads/OneLeaf');
    } catch (_) {
      return null; // 非 Android 或測試環境
    }
  }

  static Future<Directory> _privateRoot() async {
    final base = (Platform.isAndroid ? await getExternalStorageDirectory() : null) ??
        await getApplicationDocumentsDirectory();
    return Directory('${base.path}/OneLeaf');
  }

  static Future<Directory> write({
    required Directory root,
    required String folderName,
    required Map<String, Object?> record,
    required String report,
    String? photoPath,
  }) async {
    final dir = Directory('${root.path}/$folderName');
    await dir.create(recursive: true);
    await File('${dir.path}/result.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(record));
    await File('${dir.path}/report.txt').writeAsString(report);
    if (photoPath != null) {
      final name = photoPath.split(RegExp(r'[/\\]')).last;
      await File(photoPath).copy('${dir.path}/${sanitize(name)}');
    }
    return dir;
  }
}
