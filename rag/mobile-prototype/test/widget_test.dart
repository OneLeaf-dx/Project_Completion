import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:citrus_rag_mobile/main.dart';
import 'package:citrus_rag_mobile/core/mode/app_mode_manager.dart';

void main() {
  testWidgets('柑橘病蟲害智能小幫手 UI 載入與迎賓字樣測試', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppModeManager()),
        ],
        child: const CitrusRagApp(),
      ),
    );

    expect(find.text('柑橘病蟲害智能小幫手'), findsOneWidget);
    expect(find.text('常見病徵快速診斷 (YOLO模擬接口)'), findsOneWidget);
  });
}
