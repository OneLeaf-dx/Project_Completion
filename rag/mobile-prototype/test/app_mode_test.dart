import 'package:flutter_test/flutter_test.dart';
import 'package:citrus_rag_mobile/core/mode/app_mode_manager.dart';

void main() {
  group('AppModeManager 雙模式切換與 5-Tap 邏輯測試', () {
    late AppModeManager modeManager;

    setUp(() {
      modeManager = AppModeManager();
    });

    test('預設應為果農純淨模式 (Farmer Mode)', () {
      expect(modeManager.currentMode, equals(AppUIMode.farmer));
      expect(modeManager.isFarmerMode, isTrue);
      expect(modeManager.isResearcherMode, isFalse);
      expect(modeManager.currentTapCount, equals(0));
    });

    test('點擊少於 5 次時不應切換至研發專家模式', () {
      final res1 = modeManager.registerSecretTap();
      final res2 = modeManager.registerSecretTap();
      final res3 = modeManager.registerSecretTap();
      final res4 = modeManager.registerSecretTap();

      expect(res1, isFalse);
      expect(res2, isFalse);
      expect(res3, isFalse);
      expect(res4, isFalse);
      expect(modeManager.isFarmerMode, isTrue);
      expect(modeManager.currentTapCount, equals(4));
    });

    test('連續點擊第 5 次時應成功解鎖並切換至專家模式', () {
      modeManager.registerSecretTap(); // 1
      modeManager.registerSecretTap(); // 2
      modeManager.registerSecretTap(); // 3
      modeManager.registerSecretTap(); // 4
      final switched = modeManager.registerSecretTap(); // 5

      expect(switched, isTrue);
      expect(modeManager.currentMode, equals(AppUIMode.researcher));
      expect(modeManager.isResearcherMode, isTrue);
      expect(modeManager.currentTapCount, equals(0)); // 切換後重設計數
    });

    test('再次連續點擊 5 次應切回果農純淨模式', () {
      // 第一次 5-tap 進入專家
      for (int i = 0; i < 5; i++) {
        modeManager.registerSecretTap();
      }
      expect(modeManager.isResearcherMode, isTrue);

      // 第二次 5-tap 回復果農
      for (int i = 0; i < 4; i++) {
        modeManager.registerSecretTap();
      }
      final switchedBack = modeManager.registerSecretTap();
      expect(switchedBack, isTrue);
      expect(modeManager.isFarmerMode, isTrue);
    });

    test('呼叫 switchToFarmerMode() 應立即返回果農模式', () {
      for (int i = 0; i < 5; i++) {
        modeManager.registerSecretTap();
      }
      expect(modeManager.isResearcherMode, isTrue);

      modeManager.switchToFarmerMode();
      expect(modeManager.isFarmerMode, isTrue);
    });

    test('若點擊間隔超過 650ms，計數器應重設為 1', () async {
      modeManager.registerSecretTap();
      modeManager.registerSecretTap();
      expect(modeManager.currentTapCount, equals(2));

      // 等待超過重設門檻
      await Future.delayed(const Duration(milliseconds: 700));

      modeManager.registerSecretTap();
      expect(modeManager.currentTapCount, equals(1));
      expect(modeManager.isFarmerMode, isTrue);
    });
  });
}
