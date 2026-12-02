import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/app.dart';
import 'package:oneleaf/app_settings.dart';

// 0.12.0 主題改成 App 圖示的深綠＋柑橘黃：畫面上用到的「文字／底色」配對都要達到 WCAG AA（一般文字 4.5:1）
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    test('${brightness.name}：文字與底色的對比 ≥ 4.5:1', () {
      final c = CitrusGuardApp.theme(brightness).colorScheme;
      final pairs = <String, (Color, Color)>{
        'onPrimary／primary（按鈕）': (c.onPrimary, c.primary),
        'onPrimaryContainer／primaryContainer（問題泡泡）': (c.onPrimaryContainer, c.primaryContainer),
        'onSecondaryContainer／secondaryContainer（選中的晶片）': (c.onSecondaryContainer, c.secondaryContainer),
        'onTertiary／tertiary': (c.onTertiary, c.tertiary),
        'onTertiaryContainer／tertiaryContainer（續問提示）': (c.onTertiaryContainer, c.tertiaryContainer),
        'onSurface／surface（內文）': (c.onSurface, c.surface),
        'onSurfaceVariant／surface（說明文字）': (c.onSurfaceVariant, c.surface),
        'onSurface／surfaceContainerLow（問答區）': (c.onSurface, c.surfaceContainerLow),
        'onSurfaceVariant／surfaceContainerLow（免責聲明）': (c.onSurfaceVariant, c.surfaceContainerLow),
        'primary／surfaceContainerLow（「分析與建議」標題）': (c.primary, c.surfaceContainerLow),
        'onSurface／surfaceContainerHighest（測試數據卡）': (c.onSurface, c.surfaceContainerHighest),
        'error／surface（不能續問的原因）': (c.error, c.surface),
        'onError／error': (c.onError, c.error),
      };
      for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
      }
    });
  }

  test('首頁標誌：柑橘黃在深綠底上的對比 ≥ 3:1（圖形）', () {
    expect(contrast(citrusYellow, brandGreen), greaterThanOrEqualTo(3));
  });

  test('淺色時柑橘黃是 tertiaryContainer、深色時是 tertiary', () {
    expect(CitrusGuardApp.theme(Brightness.light).colorScheme.tertiaryContainer, citrusYellow);
    expect(CitrusGuardApp.theme(Brightness.dark).colorScheme.tertiary, citrusYellow);
  });
}
