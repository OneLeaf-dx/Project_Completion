import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:oneleaf/chat.dart';
import 'package:oneleaf/history.dart';

// 歷史紀錄的格式和開發者匯出的 result.json 相同（ResultMetrics.toRecord），這裡只放用得到的欄位
Map<String, Object?> _record({String? cls = 'Canker', String name = '潰瘍病', double score = 0.9213, int turns = 1}) => {
      'schema': 'oneleaf-result/1',
      'appVersion': '0.9.0（19）',
      'photo': {
        'decoded': [4, 2],
      },
      'detections': [
        if (cls != null)
          {
            'class': cls,
            'name': name,
            'score': score,
            'boxPx': [0, 0, 2, 1],
          },
      ],
      'conversation': [
        for (var i = 0; i < turns; i++) ChatTurn(question: 'q$i', displayQuestion: i == 0 ? null : '追問$i', answer: '答$i').toJson(),
      ],
    };

final _rgba = Uint8List.fromList(List.filled(4 * 2 * 4, 200));

void main() {
  late Directory tmp;
  late HistoryStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('oneleaf_history_test');
    store = HistoryStore(Future.value(Directory('${tmp.path}/history')));
  });
  tearDown(() => tmp.delete(recursive: true));

  Future<String> create(DateTime time, [Map<String, Object?>? record]) =>
      store.create(time: time, rgba: _rgba, width: 4, height: 2, record: record ?? _record());

  test('建立後列出摘要，照片與縮圖都是 JPEG', () async {
    final id = await create(DateTime(2026, 10, 8, 9, 30, 5, 7));
    expect(id, '20261008-093005-007');
    final list = await store.list();
    expect(list, hasLength(1));
    expect(list.single.name, '潰瘍病');
    expect(list.single.classLabel, 'Canker');
    expect(list.single.score, closeTo(0.9213, 1e-9));
    expect(list.single.turns, 1);
    expect(list.single.thumbPath, endsWith('$id/thumb.jpg'));
    final entry = await store.load(id);
    expect(entry, isNotNull);
    expect(entry!.record['appVersion'], '0.9.0（19）');
    for (final file in [entry.photo, entry.thumb]) {
      expect(img.decodeJpg(await file.readAsBytes()), isNotNull);
    }
    expect(await store.sizeBytes(), greaterThan(0));
    // 暫存檔改名後不會留下
    expect(Directory('${tmp.path}/history/$id').listSync().where((f) => f.path.endsWith('.tmp')), isEmpty);
  });

  test('每一輪問答結束後更新，時間沿用建立時的', () async {
    final time = DateTime(2026, 10, 8, 10);
    final id = await create(time);
    await store.update(id, _record(turns: 3));
    final summary = (await store.list()).single;
    expect(summary.turns, 3);
    expect(summary.time, time);
    final turns = (await store.load(id))!.record['conversation'] as List;
    expect(turns, hasLength(3));
  });

  test('新到舊排序；刪除單筆與全部', () async {
    final a = await create(DateTime(2026, 10, 7, 8));
    final b = await create(DateTime(2026, 10, 8, 8));
    final c = await create(DateTime(2026, 10, 7, 20));
    expect([for (final s in await store.list()) s.id], [b, c, a]);
    await store.delete(c);
    expect([for (final s in await store.list()) s.id], [b, a]);
    expect(await store.load(c), isNull);
    await store.update(c, _record()); // 已刪除的紀錄不會被更新回來
    expect(await store.list(), hasLength(2));
    await store.clear();
    expect(await store.list(), isEmpty);
    expect(await store.sizeBytes(), 0);
  });

  test('summary.json 壞掉或缺少的資料夾略過，不影響其他紀錄', () async {
    final good = await create(DateTime(2026, 10, 8, 8));
    final broken = Directory('${tmp.path}/history/broken')..createSync(recursive: true);
    File('${broken.path}/summary.json').writeAsStringSync('{壞掉');
    Directory('${tmp.path}/history/empty').createSync();
    expect([for (final s in await store.list()) s.id], [good]);
  });

  test('還沒有任何紀錄時列表是空的', () async {
    expect(await store.list(), isEmpty);
    expect(await store.sizeBytes(), 0);
  });

  test('沒有病徵時摘要寫「無明顯病徵」', () {
    final s = HistorySummary.fromRecord('x', DateTime(2026), _record(cls: null));
    expect(s.name, '無明顯病徵');
    expect(s.classLabel, isNull);
    expect(s.score, isNull);
    final back = HistorySummary.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>);
    expect(back.name, '無明顯病徵');
    expect(back.time, DateTime(2026));
  });

  test('ChatTurn 存進紀錄再讀回，畫面需要的欄位都在', () {
    final turn = ChatTurn(question: 'q', displayQuestion: '要用什麼藥？', answer: '答', fromModel: true)
      ..trimmed = true
      ..failed = false
      ..corrections = ['銅錳乃浦→鋅錳乃浦']
      ..engineWaitMs = 12
      ..runtime = 'llamaCpp'
      ..model = 'citrus-slm-v6.1-q8_0.gguf';
    final back = ChatTurn.fromRecord(jsonDecode(jsonEncode(turn.toJson())) as Map<String, Object?>);
    expect(back.question, 'q');
    expect(back.displayQuestion, '要用什麼藥？');
    expect(back.answer, '答');
    expect(back.fromModel, isTrue);
    expect(back.trimmed, isTrue);
    expect(back.failed, isFalse);
    expect(back.corrections, ['銅錳乃浦→鋅錳乃浦']);
    expect(back.engineWaitMs, 12);
    expect(back.model, 'citrus-slm-v6.1-q8_0.gguf');
    expect(back.generating, isFalse);
  });

  test('縮圖長邊 256，照片維持解碼後的尺寸', () {
    final rgba = Uint8List(512 * 256 * 4);
    final jpegs = encodeJpegs(rgba, 512, 256);
    final photo = img.decodeJpg(jpegs.photo)!;
    final thumb = img.decodeJpg(jpegs.thumb)!;
    expect([photo.width, photo.height], [512, 256]);
    expect([thumb.width, thumb.height], [256, 128]);
    final portrait = img.decodeJpg(encodeJpegs(Uint8List(200 * 400 * 4), 200, 400).thumb)!;
    expect([portrait.width, portrait.height], [128, 256]);
  });
}
