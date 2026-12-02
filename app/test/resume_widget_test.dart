import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/history.dart';
import 'package:oneleaf/views/chat_turn_view.dart';
import 'package:oneleaf/views/history_detail_page.dart';
import 'package:oneleaf/views/result_page.dart';

import 'support/history_fixtures.dart';

// 0.11.0 從歷史紀錄續問：詳細頁的入口、續問頁的畫面，以及寫回時只附加新的輪次

void main() {
  setUpAll(warmUpCaches);

  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('oneleaf_resume_test'));
  tearDown(() => dir.delete(recursive: true));

  testWidgets('照片檔不見時「繼續追問」停用並說明原因', (tester) async {
    setScreen(tester);
    final store = MemoryHistoryStore([sampleEntry(dir, photo: false)]);
    await tester.pumpWidget(wrapWithStore(store, const HistoryDetailPage(id: 'x')));
    await settle(tester);

    final button = tester.widget<ButtonStyleButton>(find.ancestor(of: find.text('繼續追問'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
    expect(button.onPressed, isNull);
    expect(find.text('照片檔不見了，無法繼續追問'), findsOneWidget);
  });

  testWidgets('續問：沿用當時的照片、偵測框與問答，不重新辨識，也不自動提問', (tester) async {
    setScreen(tester);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const InferenceResultPage.resume(historyId: 'x')));
    await settle(tester);

    expect(find.text('最高信心度病徵：潰瘍病'), findsOneWidget);
    expect(find.textContaining('接續 2026/10/18（週日） 14:05 的紀錄'), findsOneWidget);
    expect(find.textContaining('潰瘍病的葉片先出現水浸狀小點'), findsOneWidget);
    // 卡片也叫「用藥要注意什麼」，只看問答串裡的
    expect(find.descendant(of: find.byType(ChatTurnView), matching: find.text('用藥要注意什麼')), findsOneWidget);
    expect(find.text('以下是這次的追問'), findsNothing);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.byTooltip('測試問題'), findsNothing); // 一般模式看不到
    expect(store.updates, isEmpty); // 只是打開，不寫回
  });

  testWidgets('續問的新一輪寫回同一筆紀錄：舊輪次與偵測框原樣保留，只多出新的一輪', (tester) async {
    setScreen(tester);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const InferenceResultPage.resume(historyId: 'x'), developerMode: true));
    await settle(tester);
    expect(find.byTooltip('測試問題'), findsOneWidget);

    await askBlocked(tester, '芒果要怎麼種？');

    expect(find.text('以下是這次的追問'), findsOneWidget);
    expect(find.textContaining('本助手只回答柑橘'), findsOneWidget);
    final saved = store.updates.last;
    final conversation = saved['conversation'] as List;
    expect(conversation, hasLength(3));
    expect(conversation.take(2), sampleRecord()['conversation']); // 舊輪次是紀錄裡的原文（含當時的 prompt）
    expect((conversation.last as Map)['displayQuestion'], '芒果要怎麼種？');
    expect((conversation.last as Map)['keepInHistory'], isFalse);
    expect(saved['detections'], sampleRecord()['detections']);
    expect(saved['timingsMs'], sampleRecord()['timingsMs']);
    expect(saved['appVersion'], '0.10.0（25）');
    expect(saved, contains('resumedWith'));
  });

  testWidgets('紀錄的語言模型和現在不同時標出來；切片在目前的知識庫找不到時註明', (tester) async {
    setScreen(tester);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    final record = store.entry.record;
    final turns = [...(record['conversation'] as List)];
    turns[0] = {
      ...(turns[0] as Map<String, Object?>),
      'model': 'citrus-slm-v6-q4_k_m.gguf',
      'rag': {
        'enabled': true,
        'topK': 2,
        'status': 'allowed',
        'latencyMs': 0.2,
        'slices': [
          {'id': 'canker_symptoms', 'score': 20.0},
          {'id': 'retired_slice', 'score': 9.0},
        ],
      },
    };
    store.entry = HistoryEntry(
      summary: store.entry.summary,
      record: {...record, 'conversation': turns},
      photo: store.entry.photo,
      thumb: store.entry.thumb,
    );
    await tester.pumpWidget(wrapWithStore(store, const InferenceResultPage.resume(historyId: 'x')));
    await settle(tester);

    expect(find.textContaining('當時的回答用 citrus-slm-v6-q4_k_m.gguf，這次用 citrus-slm-v6.1-q8_0.gguf'), findsOneWidget);
    expect(find.textContaining('知識庫已更新，找不到這筆（retired_slice）'), findsOneWidget);
    expect(find.textContaining('資料來源（'), findsWidgets); // 找得到的那筆照常列出
  });

  testWidgets('從續問回到詳細頁會重新讀取；再續問一次不會蓋掉剛新增的輪次', (tester) async {
    setScreen(tester);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const HistoryDetailPage(id: 'x')));
    await settle(tester);

    await tester.tap(find.text('繼續追問'));
    await settle(tester);
    await askBlocked(tester, '芒果要怎麼種？');
    await tester.pageBack();
    await settle(tester);
    // 詳細頁已經有新的一輪（照片占畫面六成，問答在下方，要捲過去才會建出來）
    final list = find.byType(Scrollable).first; // 詳細頁的 ListView；回答裡可選取的文字也是 Scrollable
    await tester.scrollUntilVisible(find.text('芒果要怎麼種？'), 300, scrollable: list);
    expect(find.text('芒果要怎麼種？'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('繼續追問'), -300, scrollable: list);

    await tester.tap(find.text('繼續追問'));
    await settle(tester);
    await askBlocked(tester, '香蕉要怎麼種？');

    final conversation = store.updates.last['conversation'] as List;
    expect([for (final t in conversation) (t as Map)['displayQuestion']], [null, '用藥要注意什麼', '芒果要怎麼種？', '香蕉要怎麼種？']);
  });
}
