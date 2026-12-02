import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../../domain/models/retrieval_result.dart';
import '../services/local_llm_service.dart';

/// 應用程式 UI 運行模式
enum AppUIMode {
  /// 果農純淨模式：極簡、大字體、零干擾、無任何遙測數據
  farmer,

  /// 研發專家模式：即時顯示 TTFT、TPS、檢索耗時、考卷基準測試與模型詳細狀態
  researcher,
}

/// 雙模式狀態管理器 (ChangeNotifier)
class AppModeManager extends ChangeNotifier {
  AppUIMode _currentMode = AppUIMode.farmer;
  RetrievalResult? _latestRetrievalResult;
  InferenceTelemetry? _latestInferenceTelemetry;
  String _modelStatus = '準備載入...';

  RetrievalResult? get latestRetrievalResult => _latestRetrievalResult;
  InferenceTelemetry? get latestInferenceTelemetry => _latestInferenceTelemetry;
  String get modelStatus => _modelStatus;

  void updateRetrievalResult(RetrievalResult result) {
    _latestRetrievalResult = result;
    notifyListeners();
  }

  void updateInferenceTelemetry(InferenceTelemetry telemetry) {
    _latestInferenceTelemetry = telemetry;
    notifyListeners();
  }

  void updateModelStatus(String status) {
    _modelStatus = status;
    notifyListeners();
  }

  // 連點計數器邏輯
  int _tapCount = 0;
  DateTime? _lastTapTime;
  static const int requiredTapsToUnlock = 5;
  static const Duration tapResetDuration = Duration(milliseconds: 650);

  AppUIMode get currentMode => _currentMode;
  bool get isFarmerMode => _currentMode == AppUIMode.farmer;
  bool get isResearcherMode => _currentMode == AppUIMode.researcher;
  int get currentTapCount => _tapCount;
  int get remainingTapsToUnlock => (requiredTapsToUnlock - _tapCount).clamp(0, requiredTapsToUnlock);

  /// 檢查系統是否具備切換至專家模式之功能權限 (Scheme A & B 結合)
  bool get canSwitchToResearcher {
    if (!AppConfig.isBenchmarkModuleEnabled) return false;
    if (AppConfig.isFarmerProductionOnly) return false;
    return true;
  }

  /// 隱藏點擊觸發（點擊 AppBar 標題特定區域）
  /// 若在 650ms 內連續點擊 5 次，且具備權限，則切換模式
  /// 回傳 true 代表成功切換模式
  bool registerSecretTap() {
    if (!canSwitchToResearcher) {
      _tapCount = 0;
      return false;
    }

    final now = DateTime.now();
    if (_lastTapTime == null || now.difference(_lastTapTime!) > tapResetDuration) {
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    _lastTapTime = now;

    if (_tapCount >= requiredTapsToUnlock) {
      _tapCount = 0;
      _lastTapTime = null;
      toggleMode();
      return true;
    }

    notifyListeners();
    return false;
  }

  /// 明確切換模式
  void toggleMode() {
    if (!canSwitchToResearcher) {
      _currentMode = AppUIMode.farmer;
      notifyListeners();
      return;
    }

    if (_currentMode == AppUIMode.farmer) {
      _currentMode = AppUIMode.researcher;
    } else {
      _currentMode = AppUIMode.farmer;
    }
    notifyListeners();
  }

  /// 強制切換回果農模式
  void switchToFarmerMode() {
    if (_currentMode != AppUIMode.farmer) {
      _currentMode = AppUIMode.farmer;
      _tapCount = 0;
      _lastTapTime = null;
      notifyListeners();
    }
  }

  /// 重設點擊計數
  void resetTapCounter() {
    _tapCount = 0;
    _lastTapTime = null;
    notifyListeners();
  }
}
