import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:oneleaf/chat.dart';
import 'package:oneleaf/dev_mode.dart';
import 'package:oneleaf/history.dart';
import 'package:oneleaf/rag.dart';
import 'package:oneleaf/views/widgets/probe_menu.dart';

// 歷史紀錄、續問與平板雙欄的 widget 測試共用（0.11.0、0.12.0）

class MemorySettingsStore extends SettingsStore {
  @override
  Future<Map<String, Object?>> read() async => const {};

  @override
  Future<void> write(String key, Object? value) async {}
}

/// 記憶體裡的歷史紀錄；update 會換掉那一筆，下一次 load 與 list 讀到的就是更新後的
class MemoryHistoryStore extends HistoryStore {
  MemoryHistoryStore(List<HistoryEntry> entries)
      : entries = {for (final e in entries) e.summary.id: e},
        super(Future.value(Directory('unused')));

  final Map<String, HistoryEntry> entries;
  final updates = <Map<String, Object?>>[];
  final deleted = <String>[];

  /// 只有一筆時的捷徑（續問測試）
  HistoryEntry get entry => entries.values.first;
  set entry(HistoryEntry e) => entries[e.summary.id] = e;

  @override
  Future<HistoryEntry?> load(String id) async => entries[id];

  @override
  Future<void> update(String id, Map<String, Object?> record) async {
    updates.add(record);
    final old = entries[id]!;
    entries[id] = HistoryEntry(
      summary: HistorySummary.fromRecord(id, old.summary.time, record),
      record: record,
      photo: old.photo,
      thumb: old.thumb,
    );
  }

  @override
  Future<List<HistorySummary>> list() async =>
      [for (final e in entries.values) e.summary]..sort((a, b) => b.time.compareTo(a.time));

  @override
  Future<void> delete(String id) async {
    entries.remove(id);
    deleted.add(id);
  }

  @override
  Future<int> sizeBytes() async => 0;
}

/// 一筆潰瘍病紀錄：照片 40×30、一個偵測框、兩輪問答（第一輪有模型與 prompt）
Map<String, Object?> sampleRecord() => {
      'schema': 'oneleaf-result/1',
      'appVersion': '0.10.0（25）',
      'photo': {
        'name': '02_Canker_00000.jpg',
        'decoded': [40, 30],
      },
      'timingsMs': {'inference': 119},
      'detections': [
        {'class': 'Canker', 'name': '潰瘍病', 'score': 0.92, 'boxPx': [4, 3, 20, 15]},
      ],
      'conversation': [
        (ChatTurn(question: 'q1', answer: '潰瘍病的葉片先出現水浸狀小點。')
              ..model = 'citrus-slm-v6.1-q8_0.gguf'
              ..prompt = '當時的完整 prompt')
            .toJson(),
        ChatTurn(question: 'q2', displayQuestion: '用藥要注意什麼', answer: '要選登記的銅劑。').toJson(),
      ],
    };

/// 在 dir 寫一張真的 JPEG（photo: false 時不寫，模擬照片檔不見），回傳那筆紀錄
HistoryEntry sampleEntry(Directory dir, {String id = 'x', DateTime? time, bool photo = true}) {
  final file = File('${dir.path}/$id.jpg');
  if (photo) file.writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 30)));
  final record = sampleRecord();
  return HistoryEntry(
    summary: HistorySummary.fromRecord(id, time ?? DateTime(2026, 10, 18, 14, 5), record),
    record: record,
    photo: file,
    thumb: File('${dir.path}/$id-thumb.jpg'),
  );
}

Widget wrapWithStore(HistoryStore store, Widget home, {bool developerMode = false}) => ProviderScope(
      overrides: [
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        initialSettingsProvider.overrideWithValue({'developerMode': developerMode}),
        historyStoreProvider.overrideWithValue(store),
      ],
      child: MaterialApp(home: home),
    );

/// 畫面大小（邏輯像素）；預設 800×2400：比雙欄門檻窄，又高到整頁都建得出來
void setScreen(WidgetTester tester, [Size size = const Size(800, 2400)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// 解碼照片、讀知識庫與出處要讓真的非同步跑完，每一步之間都要 pump（pumpAndSettle 不會等真的非同步，
/// 中途沒有排程中的畫面就停）；解碼照片要好幾十個來回，也涵蓋換頁動畫
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// 問「芒果」這類問題會被領域護欄擋下，不呼叫語言模型，但一樣是新的一輪、一樣會寫回紀錄
Future<void> askBlocked(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byTooltip('送出'));
  await settle(tester);
}

/// 知識庫、出處、手機資訊與測試題目是 static 快取：在某個 widget 測試的假時鐘裡第一次建立的 Future，
/// 到了下一個測試永遠不會完成。在 setUpAll 先用真的非同步讀好
Future<void> warmUpCaches() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await KnowledgeBase.instance;
  await KnowledgeSources.instance;
  await DeviceInfo.instance;
  await ProbeMenu.probe;
}
