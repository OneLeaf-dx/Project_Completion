import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_settings.dart';
import 'views/home_page.dart';

class CitrusGuardApp extends ConsumerWidget {
  const CitrusGuardApp({super.key});

  /// Material 3 以品牌深綠（brandGreen，定義在 app_settings.dart）產生整組配色；柑橘黃只放在 tertiary：淺色時當容器底色（配深色字），
  /// 深色時當強調色（配深色字），文字與底色的對比由 test/theme_test.dart 檢查（WCAG AA 4.5:1）
  static ThemeData theme(Brightness brightness) {
    final light = brightness == Brightness.light;
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: brandGreen,
        brightness: brightness,
        tertiary: light ? null : citrusYellow,
        onTertiary: light ? null : const Color(0xFF3A2E00),
        tertiaryContainer: light ? citrusYellow : null,
        onTertiaryContainer: light ? const Color(0xFF2A2000) : null,
      ),
      useMaterial3: true,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'OneLeaf 一葉知病',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      home: const HomePage(),
    );
  }
}
