import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/views/history_page.dart';
import 'package:oneleaf/views/result_page.dart';
import 'package:oneleaf/views/widgets/photo_with_boxes.dart';

import 'support/history_fixtures.dart';

// 0.12.0 平板雙欄：寬度 840 dp 以上時結果頁左照片右問答、歷史頁左列表右詳細；窄的維持單欄。
// 結果頁用續問模式測（照片與問答來自紀錄，不用跑偵測與語言模型）

const _tablet = Size(1000, 800);
const _phone = Size(400, 800);

void main() {
  setUpAll(warmUpCaches);

  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('oneleaf_two_pane_test'));
  tearDown(() => dir.delete(recursive: true));

  testWidgets('結果頁：寬 1000 dp 左照片右問答、輸入框固定在右欄底部；寬 400 dp 由上往下一欄', (tester) async {
    setScreen(tester, _tablet);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const InferenceResultPage.resume(historyId: 'x')));
    await settle(tester);

    final photo = tester.getRect(find.byType(PhotoWithBoxes));
    final qa = tester.getRect(find.text('分析與建議'));
    expect(qa.left, greaterThan(photo.right), reason: '問答在照片右邊');
    expect(qa.top, lessThan(photo.bottom), reason: '兩欄並排');
    expect(tester.getRect(find.byType(TextField)).bottom, greaterThan(_tablet.height - 120), reason: '輸入框在右欄底部');

    tester.view.physicalSize = _phone;
    await settle(tester);
    expect(tester.getRect(find.text('分析與建議')).top, greaterThan(tester.getRect(find.byType(PhotoWithBoxes)).bottom),
        reason: '窄的時候問答在照片下面');
  });

  testWidgets('結果頁：寬度跨過 840 dp 重排時，輸入框裡還沒送出的文字還在', (tester) async {
    setScreen(tester, _tablet);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const InferenceResultPage.resume(historyId: 'x')));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '多久要噴一次藥');

    tester.view.physicalSize = _phone;
    await settle(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '多久要噴一次藥');

    tester.view.physicalSize = _tablet;
    await settle(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '多久要噴一次藥');
    expect(store.updates, isEmpty); // 沒有送出
  });

  testWidgets('歷史頁雙欄：未選取時提示、點一筆在右欄顯示、在右欄刪除後回到未選取', (tester) async {
    setScreen(tester, _tablet);
    final store = MemoryHistoryStore([
      sampleEntry(dir, id: 'x', time: DateTime(2026, 10, 18, 14, 5)),
      sampleEntry(dir, id: 'y', time: DateTime(2026, 10, 18, 15, 30)),
    ]);
    await tester.pumpWidget(wrapWithStore(store, const HistoryPage()));
    await settle(tester);

    expect(find.text('選一筆紀錄查看'), findsOneWidget);
    expect(find.text('繼續追問'), findsNothing);

    await tester.tap(find.text('15:30｜問答 2 則'));
    await settle(tester);
    expect(find.text('選一筆紀錄查看'), findsNothing);
    expect(find.text('繼續追問'), findsOneWidget);
    expect(find.byType(Navigator), findsOneWidget); // 沒有開新的一頁
    expect(tester.widget<ListTile>(find.ancestor(of: find.text('15:30｜問答 2 則'), matching: find.byType(ListTile))).selected, isTrue);

    await tester.tap(find.byTooltip('刪除'));
    await settle(tester);
    await tester.tap(find.text('刪除').last); // 確認框
    await settle(tester);
    expect(store.deleted, ['y']);
    expect(find.text('選一筆紀錄查看'), findsOneWidget);
    expect(find.text('15:30｜問答 2 則'), findsNothing);
    expect(find.text('14:05｜問答 2 則'), findsOneWidget);
  });

  testWidgets('歷史頁雙欄：在右欄繼續追問，回來後列表的問答數更新', (tester) async {
    setScreen(tester, _tablet);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const HistoryPage()));
    await settle(tester);

    await tester.tap(find.text('14:05｜問答 2 則'));
    await settle(tester);
    await tester.tap(find.text('繼續追問'));
    await settle(tester);
    await askBlocked(tester, '芒果要怎麼種？');
    await tester.pageBack();
    await settle(tester);

    expect(find.text('14:05｜問答 3 則'), findsOneWidget);
  });

  testWidgets('歷史頁窄的時候維持單欄：點一筆開新的一頁', (tester) async {
    setScreen(tester, _phone);
    final store = MemoryHistoryStore([sampleEntry(dir)]);
    await tester.pumpWidget(wrapWithStore(store, const HistoryPage()));
    await settle(tester);

    expect(find.text('選一筆紀錄查看'), findsNothing);
    await tester.tap(find.text('14:05｜問答 2 則'));
    await settle(tester);
    expect(find.byTooltip('刪除'), findsOneWidget); // 詳細頁的頂列
    expect(find.text('14:05｜問答 2 則'), findsNothing); // 列表在下一層
  });
}
