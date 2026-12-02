/// 全域編譯期設定與旗標配置
/// 支援 Scheme A: Compile-time Tree-shaking 條件編譯
class AppConfig {
  /// 是否啟用 Benchmark 與 專家模式 HUD 模組
  /// 發布果農專用正式包 (Release) 時，可傳入:
  /// --dart-define=ENABLE_BENCHMARK_MODULE=false
  /// 編譯器將自動 tree-shake 將 presentation/benchmark 相關代碼完全排除
  static const bool isBenchmarkModuleEnabled = bool.fromEnvironment(
    'ENABLE_BENCHMARK_MODULE',
    defaultValue: true,
  );

  /// 是否強制僅果農純淨模式 (無論如何連點皆無法解鎖專家 HUD)
  /// --dart-define=IS_FARMER_PRODUCTION=true
  static const bool isFarmerProductionOnly = bool.fromEnvironment(
    'IS_FARMER_PRODUCTION',
    defaultValue: false,
  );

  static const String appTitle = '柑橘病蟲害智能小幫手';
  static const String appVersion = 'v1.0.0-phase1';

  /// Chrome 模擬器預設尺寸 (比照三星 Galaxy A 系列與現代 Android 手機)
  static const double simulatedPhoneWidth = 412.0;
  static const double simulatedPhoneHeight = 860.0;
}
