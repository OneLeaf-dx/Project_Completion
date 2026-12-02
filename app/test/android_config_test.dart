import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// llama.cpp 引擎的 JNI 靠名稱找 LlamaBridge：原生端以類別路徑 FindClass、以方法名稱回呼 onPiece，
// release 建置時 R8 若改掉名稱，App 會在第一次產生回答時直接閃退（0.9.0 改套件名稱時漏改保留規則，
// 平板實測 JNI DETECTED ERROR: mid == null）。單元測試跑不到 release，所以直接比對三處設定
void main() {
  test('LlamaBridge 的套件、R8 保留規則與 JNI 類別路徑一致', () {
    final bridge = Directory('android/app/src/main/kotlin')
        .listSync(recursive: true)
        .whereType<File>()
        .singleWhere((f) => f.path.endsWith('LlamaBridge.kt'));
    final package = RegExp(r'^package ([\w.]+)', multiLine: true).firstMatch(bridge.readAsStringSync())!.group(1)!;

    final rules = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(rules, contains('-keep class $package.LlamaBridge { *; }'));

    final cpp = File('android/app/src/main/cpp/oneleaf_llama.cpp').readAsStringSync();
    expect(cpp, contains('FindClass("${package.replaceAll('.', '/')}/LlamaBridge")'));

    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('namespace = "$package"'));
  });

  // 0.12.0 圖示：adaptive icon 的背景與首頁、主題用的深綠要一致；flutter_launcher_icons 依 pubspec 產生
  test('App 圖示：adaptive icon 存在、背景色與品牌深綠一致、最低版本與 build.gradle 相同', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('min_sdk_android: 26'));
    expect(File('android/app/build.gradle.kts').readAsStringSync(), contains('minSdk = 26'));
    expect(pubspec, contains('adaptive_icon_background: "#104030"'));

    final adaptive = File('android/app/src/main/res/mipmap-anydpi-v26/launcher_icon.xml').readAsStringSync();
    expect(adaptive, contains('@drawable/ic_launcher_foreground'));
    expect(File('android/app/src/main/res/values/colors.xml').readAsStringSync(),
        contains('<color name="ic_launcher_background">#104030</color>'));
    expect(File('lib/app_settings.dart').readAsStringSync(), contains('brandGreen = Color(0xFF104030)'));
    expect(File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        contains('android:icon="@mipmap/launcher_icon"'));
    for (final splash in ['values-v31', 'values-night-v31']) {
      expect(File('android/app/src/main/res/$splash/styles.xml').readAsStringSync(),
          contains('windowSplashScreenBackground">@color/ic_launcher_background'));
    }
  });
}
