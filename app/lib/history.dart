import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'format.dart';

// ==========================================
// 巡檢歷史紀錄（App 0.9）
// ==========================================
// 每次辨識存一個資料夾：record.json（和開發者模式的匯出相同，格式 oneleaf-result/1）、
// photo.jpg（已轉正、長邊不超過 1280）、thumb.jpg（列表縮圖）、summary.json（列表用的摘要）。
// 存在 App 專屬的支援目錄，只留在這支手機，解除安裝時一起刪除。
// 不另建索引檔：列表直接讀各資料夾的 summary.json，壞掉的資料夾略過，不會因為索引不同步而遺失紀錄。

const int historyThumbSide = 256;

class HistorySummary {
  const HistorySummary({
    required this.id,
    required this.time,
    required this.name,
    required this.turns,
    this.classLabel,
    this.score,
    this.dir,
  });

  /// 從 record.json 取出列表要顯示的欄位：最高信心度的偵測框（detect 已依分數排序）與問答輪數
  factory HistorySummary.fromRecord(String id, DateTime time, Map<String, Object?> record) {
    final detections = (record['detections'] as List?) ?? const [];
    final top = detections.isEmpty ? null : detections.first as Map;
    return HistorySummary(
      id: id,
      time: time,
      classLabel: top?['class'] as String?,
      name: top?['name'] as String? ?? '無明顯病徵',
      score: (top?['score'] as num?)?.toDouble(),
      turns: ((record['conversation'] as List?) ?? const []).length,
    );
  }

  factory HistorySummary.fromJson(Map<String, Object?> json, {String? dir}) => HistorySummary(
        id: json['id'] as String,
        time: DateTime.parse(json['time'] as String),
        classLabel: json['class'] as String?,
        name: json['name'] as String,
        score: (json['score'] as num?)?.toDouble(),
        turns: json['turns'] as int? ?? 0,
        dir: dir,
      );

  final String id; // 資料夾名稱
  final DateTime time; // 辨識完成的時間
  final String? classLabel; // 最高信心度的類別代碼；沒有病徵時為 null
  final String name; // 中文病名，或「無明顯病徵」
  final double? score;
  final int turns; // 問答輪數（含沒有病徵時的固定建議）
  final String? dir; // 紀錄所在的資料夾（讀出時填入，不寫進 summary.json）

  String? get thumbPath => dir == null ? null : '$dir/thumb.jpg';

  Map<String, Object?> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'class': classLabel,
        'name': name,
        'score': score,
        'turns': turns,
      };
}

class HistoryEntry {
  const HistoryEntry({required this.summary, required this.record, required this.photo, required this.thumb});

  final HistorySummary summary;
  final Map<String, Object?> record;
  final File photo;
  final File thumb;
}

class HistoryStore {
  HistoryStore([Future<Directory>? root]) : _root = root ?? _defaultRoot();

  static Future<Directory> _defaultRoot() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/history');

  final Future<Directory> _root;

  /// 資料夾名稱：辨識完成的時間（到毫秒，連續兩張也不會撞名）
  static String idFor(DateTime time) =>
      '${compactTimestamp(time)}-${time.millisecond.toString().padLeft(3, '0')}';

  Future<Directory> _dir(String id) async => Directory('${(await _root).path}/$id');

  /// 建立一筆紀錄並回傳 id。rgba 是結果頁已轉正、解碼好的照片像素
  Future<String> create({
    required DateTime time,
    required Uint8List rgba,
    required int width,
    required int height,
    required Map<String, Object?> record,
  }) async {
    final id = idFor(time);
    final dir = await _dir(id);
    await dir.create(recursive: true);
    final jpegs = await Isolate.run(() => encodeJpegs(rgba, width, height));
    await File('${dir.path}/photo.jpg').writeAsBytes(jpegs.photo);
    await File('${dir.path}/thumb.jpg').writeAsBytes(jpegs.thumb);
    await _writeRecord(dir, HistorySummary.fromRecord(id, time, record), record);
    return id;
  }

  /// 每一輪問答結束時重寫 record.json 與 summary.json；時間沿用建立時的
  Future<void> update(String id, Map<String, Object?> record) async {
    final dir = await _dir(id);
    final old = await _readSummary(dir);
    if (old == null) return; // 已經被刪掉
    await _writeRecord(dir, HistorySummary.fromRecord(id, old.time, record), record);
  }

  /// 新到舊；summary.json 讀不出來的資料夾略過
  Future<List<HistorySummary>> list() async {
    final root = await _root;
    if (!await root.exists()) return const [];
    final items = <HistorySummary>[];
    await for (final entity in root.list()) {
      if (entity is! Directory) continue;
      final summary = await _readSummary(entity);
      if (summary != null) items.add(summary);
    }
    items.sort((a, b) => b.time.compareTo(a.time));
    return items;
  }

  Future<HistoryEntry?> load(String id) async {
    final dir = await _dir(id);
    final summary = await _readSummary(dir);
    if (summary == null) return null;
    try {
      final record = jsonDecode(await File('${dir.path}/record.json').readAsString()) as Map<String, Object?>;
      return HistoryEntry(
        summary: summary,
        record: record,
        photo: File('${dir.path}/photo.jpg'),
        thumb: File('${dir.path}/thumb.jpg'),
      );
    } catch (e) {
      debugPrint('⚠️ 歷史紀錄 $id 讀取失敗: $e');
      return null;
    }
  }

  Future<void> delete(String id) async {
    final dir = await _dir(id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> clear() async {
    final root = await _root;
    if (await root.exists()) await root.delete(recursive: true);
  }

  /// 全部紀錄占用的空間（bytes）
  Future<int> sizeBytes() async {
    final root = await _root;
    if (!await root.exists()) return 0;
    var total = 0;
    await for (final entity in root.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  Future<HistorySummary?> _readSummary(Directory dir) async {
    try {
      final json = jsonDecode(await File('${dir.path}/summary.json').readAsString());
      return HistorySummary.fromJson(json as Map<String, Object?>, dir: dir.path);
    } catch (_) {
      return null;
    }
  }

  // 先寫暫存檔再改名：寫到一半被中斷（例如 App 被系統關掉）也不會留下半個 JSON
  Future<void> _writeRecord(Directory dir, HistorySummary summary, Map<String, Object?> record) async {
    Future<void> write(String name, Object json) async {
      final tmp = File('${dir.path}/$name.tmp');
      await tmp.writeAsString(const JsonEncoder.withIndent('  ').convert(json));
      await tmp.rename('${dir.path}/$name');
    }

    await write('record.json', record);
    await write('summary.json', summary.toJson());
  }
}

/// 照片與縮圖的 JPEG（在 isolate 執行）。照片已經是解碼時縮好的尺寸（長邊不超過 1280），不再縮放
({Uint8List photo, Uint8List thumb}) encodeJpegs(Uint8List rgba, int width, int height) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  final thumb = width >= height
      ? img.copyResize(image, width: historyThumbSide, interpolation: img.Interpolation.average)
      : img.copyResize(image, height: historyThumbSide, interpolation: img.Interpolation.average);
  return (photo: img.encodeJpg(image, quality: 85), thumb: img.encodeJpg(thumb, quality: 80));
}

/// 正式環境存在 App 的支援目錄；測試時換成暫存資料夾
final historyStoreProvider = Provider<HistoryStore>((ref) => HistoryStore());

/// 歷史頁每次打開都重新列出（autoDispose），結果頁存檔後不必通知
final historyListProvider = FutureProvider.autoDispose<List<HistorySummary>>(
  (ref) => ref.watch(historyStoreProvider).list(),
);

final historySizeProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(historyStoreProvider).sizeBytes(),
);
