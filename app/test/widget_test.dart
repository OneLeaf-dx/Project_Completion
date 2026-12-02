import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/app_settings.dart';
import 'package:oneleaf/chat.dart';
import 'package:oneleaf/dev_mode.dart';
import 'package:oneleaf/history.dart';
import 'package:oneleaf/llm_engine.dart';
import 'package:oneleaf/llm_models.dart';
import 'package:oneleaf/app.dart';
import 'package:oneleaf/views/chat_turn_view.dart';
import 'package:oneleaf/views/history_detail_page.dart';

// widget 測試跑在 FakeAsync 裡，真的讀寫檔案不會完成，改存在記憶體
class _MemorySettingsStore extends SettingsStore {
  final Map<String, Object?> data = {};

  @override
  Future<Map<String, Object?>> read() async => {...data};

  @override
  Future<void> write(String key, Object? value) async => data[key] = value;
}

Widget _app(
  _MemorySettingsStore store, [
  Map<String, Object?> initial = const {},
  List<HistorySummary> history = const [],
  int historySize = 0,
]) =>
    ProviderScope(
      overrides: [
        settingsStoreProvider.overrideWithValue(store),
        initialSettingsProvider.overrideWithValue(initial),
        // 檢查模型檔要真的讀檔，在 widget 測試的 FakeAsync 裡不會完成；電腦上本來就沒有匯入模型
        installedModelsProvider.overrideWith((ref) async => const <LlmModel>{}),
        // 歷史紀錄同理：列表與占用空間直接給定，不讀檔
        historyListProvider.overrideWith((ref) async => history),
        historySizeProvider.overrideWith((ref) async => historySize),
      ],
      child: const CitrusGuardApp(),
    );

// 詳細頁讀的是記憶體裡的一筆紀錄；照片檔不存在，畫面顯示替代圖示
class _MemoryHistoryStore extends HistoryStore {
  _MemoryHistoryStore(this.entry) : super(Future.value(Directory('unused')));

  final HistoryEntry? entry;
  final deleted = <String>[];

  @override
  Future<HistoryEntry?> load(String id) async => entry;

  @override
  Future<void> delete(String id) async => deleted.add(id);
}

HistorySummary _summary(String id, DateTime time, String? cls, String name, double? score, int turns) =>
    HistorySummary(id: id, time: time, classLabel: cls, name: name, score: score, turns: turns);

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

// 設定頁多了語言模型區塊後，開發者選項落在 800×600 的測試畫面外；ListView 不會建出畫面外的項目，
// 「選項消失」的檢查就沒有意義。畫面加高讓整頁都建出來
void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _unlockDeveloperMode(WidgetTester tester) async {
  for (int i = 0; i < 7; i++) {
    await tester.tap(find.text('版本'));
    await tester.pump(const Duration(milliseconds: 100));
  }
  // 等「已開啟開發者模式」的 SnackBar 自己消失，不然會蓋住畫面底部的選項
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('首頁顯示拍照與相簿兩個入口', (WidgetTester tester) async {
    await tester.pumpWidget(_app(_MemorySettingsStore()));

    expect(find.text('拍攝葉片照片'), findsOneWidget);
    expect(find.text('從相簿選擇圖片'), findsOneWidget);
    // 標題只留畫面中央的 App 名稱與標誌（0.12.0 起與桌面圖示相同），頂列只有設定按鈕
    expect(find.text('OneLeaf 一葉知病'), findsOneWidget);
    expect(find.bySemanticsLabel('OneLeaf 標誌'), findsOneWidget);
    expect(tester.widget<AppBar>(find.byType(AppBar)).title, isNull);
    expect(find.byTooltip('設定'), findsOneWidget);
  });

  testWidgets('設定頁連點版本 7 下開啟開發者模式，關閉後選項消失', (WidgetTester tester) async {
    _tallScreen(tester);
    final store = _MemorySettingsStore();
    await tester.pumpWidget(_app(store));

    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    expect(find.text('開發者選項'), findsNothing);

    for (int i = 0; i < 6; i++) {
      await tester.tap(find.text('版本'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('再點 1 次即可開啟開發者模式'), findsOneWidget);
    expect(find.text('開發者選項'), findsNothing);

    await tester.tap(find.text('版本'));
    await tester.pumpAndSettle();
    expect(find.text('開發者選項'), findsOneWidget);
    expect(store.data['developerMode'], isTrue);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('開發者選項'), findsNothing);
    expect(store.data['developerMode'], isFalse);
  });

  testWidgets('深色模式：啟動時套用已存的設定，切換後寫回設定檔', (WidgetTester tester) async {
    final store = _MemorySettingsStore();
    await tester.pumpWidget(_app(store, {ThemeModeNotifier.settingsKey: 'dark'}));
    expect(_brightness(tester), Brightness.dark);

    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('淺色'));
    await tester.pumpAndSettle();
    expect(_brightness(tester), Brightness.light);
    expect(store.data[ThemeModeNotifier.settingsKey], 'light');
  });

  testWidgets('窄手機：外觀選項一行放得下，字體放大時首頁與設定頁不會超出畫面', (WidgetTester tester) async {
    // 360 dp 寬的手機；版面溢出會被測試框架當成錯誤
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_app(_MemorySettingsStore()));
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 一般字體：最長的「跟隨系統」和「淺色」一樣高，代表沒有被擠成兩行
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.text('跟隨系統')).height,
      tester.getSize(find.text('淺色')).height,
    );
  });

  testWidgets('開發者選項可進入參數調整頁，預設值時「恢復預設」不可按', (WidgetTester tester) async {
    _tallScreen(tester);
    await tester.pumpWidget(_app(_MemorySettingsStore()));
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    await _unlockDeveloperMode(tester);

    await tester.ensureVisible(find.text('參數調整'));
    await tester.pumpAndSettle();
    expect(find.text('全部為預設值'), findsOneWidget);
    await tester.tap(find.text('參數調整'));
    await tester.pumpAndSettle();

    expect(find.text('fp32@640（預設）'), findsOneWidget);
    expect(find.text('信心門檻'), findsOneWidget);
    // 語言模型的引擎與模型選項：「自動」一律用 llama.cpp
    expect(find.text('自動（預設）：llama.cpp'), findsOneWidget);
    expect(find.text('citrus-slm v6.1 Q8_0（柑橘微調）（預設）'), findsOneWidget);
    final reset = tester.widget<TextButton>(find.widgetWithText(TextButton, '恢復預設'));
    expect(reset.onPressed, isNull);
  });

  testWidgets('設定頁的語言模型：一般模式只列使用中的模型，開發者模式列出全部', (WidgetTester tester) async {
    _tallScreen(tester);
    await tester.pumpWidget(_app(_MemorySettingsStore()));
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();

    expect(find.text('citrus-slm v6.1 Q8_0（柑橘微調）（使用中）'), findsOneWidget);
    expect(find.textContaining('尚未匯入'), findsOneWidget); // 電腦上沒有模型檔
    expect(find.text('匯入模型檔'), findsOneWidget);
    expect(find.textContaining('citrus-slm v5'), findsNothing);
    expect(find.textContaining('Qwen2.5-0.5B-Instruct'), findsNothing);

    await _unlockDeveloperMode(tester);
    expect(find.text('citrus-slm v5（柑橘微調）'), findsOneWidget);
    expect(find.text('Qwen2.5-0.5B-Instruct（官方，未微調）'), findsOneWidget);
  });

  testWidgets('內含模型的 APK 第一次啟動：設定頁與等待中的回答顯示複製進度', (WidgetTester tester) async {
    _tallScreen(tester);
    BundledModel.progress.value = 0.37;
    addTearDown(() => BundledModel.progress.value = null);
    await tester.pumpWidget(_app(_MemorySettingsStore()));
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();

    expect(find.textContaining('內建模型複製中 37%'), findsOneWidget);
    expect(find.textContaining('尚未匯入'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatTurnView(turn: ChatTurn(question: '問題'), sources: const [], onCopyUrl: (_) {}),
        ),
      ),
    );
    expect(find.textContaining('正在準備內建的 AI 模型（37%）', findRichText: true), findsOneWidget);

    BundledModel.progress.value = null;
    await tester.pump();
    expect(find.textContaining('正在準備離線 AI 模型', findRichText: true), findsOneWidget);
  });

  testWidgets('開發者模式時首頁多一個參數調整捷徑', (WidgetTester tester) async {
    _tallScreen(tester);
    await tester.pumpWidget(_app(_MemorySettingsStore()));
    expect(find.byTooltip('參數調整'), findsNothing);

    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    await _unlockDeveloperMode(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byTooltip('參數調整'), findsOneWidget);
    await tester.tap(find.byTooltip('參數調整'));
    await tester.pumpAndSettle();
    expect(find.text('fp32@640（預設）'), findsOneWidget);
  });

  testWidgets('參數調整頁：切換模型中不接受新的選擇，fllama 不能選 Qwen3', (WidgetTester tester) async {
    _tallScreen(tester);
    await tester.pumpWidget(_app(_MemorySettingsStore(), {
      DeveloperModeNotifier.settingsKey: true,
      // 存檔裡留著會閃退的組合：畫面要能改回來
      DevParamsNotifier.settingsKey: const DevParams(llmRuntime: LlmRuntime.fllama, llmModel: LlmModel.citrusSlmV61Qwen3).toJson(),
    }));
    await tester.tap(find.byTooltip('參數調整'));
    await tester.pumpAndSettle();

    ListTile tile(String text) => tester.widget<ListTile>(find.ancestor(of: find.text(text), matching: find.byType(ListTile)));
    expect(tile('自動（預設）：llama.cpp').enabled, isTrue);
    expect(tile('fllama').enabled, isFalse);
    expect(tile('citrus-slm v6.1 Qwen3-0.6B（候選）').enabled, isFalse);
    expect(tile('citrus-slm Gemma 4 E2B（候選）').enabled, isFalse);
    expect(find.textContaining('fllama 不支援'), findsNWidgets(2));

    LlmEngine.switching.value = true;
    addTearDown(() => LlmEngine.switching.value = false);
    await tester.pump();
    expect(tile('自動（預設）：llama.cpp').enabled, isFalse);
    expect(tile('citrus-slm v5（柑橘微調）').enabled, isFalse);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('歷史紀錄：還沒有紀錄時顯示說明', (WidgetTester tester) async {
    await tester.pumpWidget(_app(_MemorySettingsStore()));
    await tester.tap(find.text('歷史紀錄'));
    await tester.pumpAndSettle();
    expect(find.text('還沒有紀錄'), findsOneWidget);
    expect(find.byTooltip('全部刪除'), findsNothing);
  });

  testWidgets('歷史紀錄：新到舊、依日期分組，可以依病害篩選', (WidgetTester tester) async {
    _tallScreen(tester);
    final items = [
      _summary('c', DateTime(2026, 10, 8, 14, 5), 'Canker', '潰瘍病', 0.92, 4),
      _summary('b', DateTime(2026, 10, 8, 9, 0), null, '無明顯病徵', null, 3),
      _summary('a', DateTime(2026, 10, 7, 16, 30), 'Canker', '潰瘍病', 0.81, 2),
    ];
    await tester.pumpWidget(_app(_MemorySettingsStore(), const {}, items, 1200000));
    await tester.tap(find.text('歷史紀錄'));
    await tester.pumpAndSettle();

    expect(find.text('2026/10/08（週四）'), findsOneWidget);
    expect(find.text('2026/10/07（週三）'), findsOneWidget);
    expect(find.text('潰瘍病　92.0%'), findsOneWidget);
    expect(find.text('14:05｜問答 4 則'), findsOneWidget);
    expect(find.textContaining('共 3 筆｜占用 1.2 MB'), findsOneWidget);

    await tester.tap(find.text('無明顯病徵 1'));
    await tester.pumpAndSettle();
    expect(find.text('無明顯病徵'), findsOneWidget);
    expect(find.text('潰瘍病　92.0%'), findsNothing);

    await tester.tap(find.text('潰瘍病 2'));
    await tester.pumpAndSettle();
    expect(find.text('潰瘍病　92.0%'), findsOneWidget);
    expect(find.text('潰瘍病　81.0%'), findsOneWidget);
    expect(find.text('無明顯病徵'), findsNothing);
  });

  testWidgets('歷史紀錄詳細頁：顯示辨識結果與當時的問答，可以刪除', (WidgetTester tester) async {
    _tallScreen(tester);
    final store = _MemoryHistoryStore(HistoryEntry(
      summary: _summary('x', DateTime(2026, 10, 8, 14, 5), 'Canker', '潰瘍病', 0.92, 2),
      record: {
        'appVersion': '0.9.0（19）',
        'photo': {
          'decoded': [1280, 960],
        },
        'detections': [
          {
            'class': 'Canker',
            'name': '潰瘍病',
            'score': 0.92,
            'boxPx': [100, 100, 400, 300],
          },
        ],
        'conversation': [
          ChatTurn(question: 'q1', answer: '潰瘍病的葉片先出現水浸狀小點。').toJson(),
          ChatTurn(question: 'q2', displayQuestion: '用藥要注意什麼', answer: '要選登記的銅劑。').toJson(),
        ],
      },
      photo: File('missing/photo.jpg'),
      thumb: File('missing/thumb.jpg'),
    ));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsStoreProvider.overrideWithValue(_MemorySettingsStore()),
        initialSettingsProvider.overrideWithValue(const {}),
        historyStoreProvider.overrideWithValue(store),
      ],
      child: const MaterialApp(home: HistoryDetailPage(id: 'x')),
    ));
    // 讀知識庫與出處走 rootBundle，要讓真的非同步跑完
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();

    expect(find.text('最高信心度病徵：潰瘍病'), findsOneWidget);
    expect(find.textContaining('信心度：92.0%'), findsOneWidget);
    expect(find.text('用藥要注意什麼'), findsOneWidget);
    expect(find.textContaining('要選登記的銅劑'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    await tester.tap(find.byTooltip('刪除'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('刪除').last);
    await tester.pumpAndSettle();
    expect(store.deleted, ['x']);
  });
}

