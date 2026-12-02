import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'format.dart';

// ==========================================
// 設定檔
// ==========================================
// 只有幾個小設定，不值得為它多裝 shared_preferences 外掛，
// 存成應用程式支援目錄下的 settings.json。讀寫失敗只記錄，不影響 App 使用。
class SettingsStore {
  SettingsStore([this._fileOverride]);

  final File? _fileOverride;
  // 依序寫入：拖動滑桿等連續寫入時，後一次不會和前一次交錯而蓋掉彼此
  Future<void> _writes = Future.value();

  Future<File> _file() async =>
      _fileOverride ??
      File('${(await getApplicationSupportDirectory()).path}/settings.json');

  Future<Map<String, Object?>> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return {};
      return (jsonDecode(await file.readAsString()) as Map)
          .cast<String, Object?>();
    } catch (e) {
      debugPrint('⚠️ 讀取設定失敗: $e');
      return {};
    }
  }

  Future<void> write(String key, Object? value) =>
      _writes = _writes.then((_) => _write(key, value));

  Future<void> _write(String key, Object? value) async {
    try {
      final settings = await read()
        ..[key] = value;
      final file = await _file();
      // 先寫暫存檔再改名：寫到一半被關掉時，不會留下壞掉的設定檔
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(settings), flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      debugPrint('⚠️ 寫入設定失敗: $e');
    }
  }
}

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore());

// runApp 前讀一次設定檔（只有幾 ms），各設定的初始值都從這份快照同步取得：
// 深色模式等設定若等畫面出來後才讀，第一個畫面會先閃一下預設值
final initialSettingsProvider = Provider<Map<String, Object?>>((ref) => const {});

// ==========================================
// 開發者模式
// ==========================================
// 開啟後在辨識結果頁顯示各階段耗時、全部偵測框與 LLM 速度，設定頁顯示手機與引擎資訊。
// 測試版與交付版是同一個 APK，只是入口藏在「設定 → 版本」連點 7 次。
class DeveloperModeNotifier extends Notifier<bool> {
  static const String settingsKey = 'developerMode';

  @override
  bool build() => ref.read(initialSettingsProvider)[settingsKey] == true;

  Future<void> set(bool enabled) async {
    state = enabled;
    await ref.read(settingsStoreProvider).write(settingsKey, enabled);
  }
}

final developerModeProvider =
    NotifierProvider<DeveloperModeNotifier, bool>(DeveloperModeNotifier.new);

// 連點版本號開啟開發者模式（同 Android「連點版本號 7 次」的慣例）
class UnlockTapCounter {
  UnlockTapCounter({
    this.requiredTaps = 7,
    this.maxGap = const Duration(seconds: 1),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final int requiredTaps;
  final Duration maxGap; // 兩下之間超過這個間隔就重新計數
  final DateTime Function() _now;
  int _count = 0;
  DateTime? _last;

  /// 回傳還差幾下；回傳 0 表示這一下剛好解鎖，計數歸零
  int tap() {
    final now = _now();
    if (_last == null || now.difference(_last!) > maxGap) _count = 0;
    _last = now;
    if (++_count < requiredTaps) return requiredTaps - _count;
    _count = 0;
    _last = null;
    return 0;
  }
}

// ==========================================
// 效能量測
// ==========================================
// 各階段最近一次的耗時（App 啟動時的引擎載入、暖機等），開發者模式在設定頁顯示
final perfRecords = ValueNotifier<Map<String, int>>(const {});

const Map<String, String> perfStageLabels = {
  'detector load': '偵測模型載入',
  'detector warm-up': '偵測模型暖機',
  'llm init': 'LLM 初始化',
  'llm prefix warm-up': 'LLM system prompt 預算',
  'engine wait': '等待偵測引擎',
  'decode': '解碼',
  'letterbox': '前處理',
  'inference': '推論',
  'capture-to-result': '拍照到結果',
  'llm wait': '等待 LLM 引擎',
};

// 效能量測點：印到 logcat（adb logcat | grep PERF），同時記下最近一次的值
int perfLog(String stage, Stopwatch sw) {
  final ms = sw.elapsedMilliseconds;
  debugPrint('[PERF] $stage $ms ms');
  perfRecords.value = {...perfRecords.value, stage: ms};
  return ms;
}

String formatStage(Map<String, int> records, String stage) {
  final ms = records[stage];
  return '${perfStageLabels[stage] ?? stage} ${ms == null ? '—' : '$ms ms'}';
}

// ==========================================
// 手機資訊
// ==========================================
// 型號、SoC、記憶體與 App 版本由 MainActivity 的 MethodChannel 提供，不另裝外掛；
// 非 Android 或測試環境沒有這個 channel，欄位顯示「未知」
class DeviceInfo {
  const DeviceInfo({
    required this.model,
    required this.soc,
    required this.android,
    required this.totalMemBytes,
    required this.appVersion,
  });

  static const _channel = MethodChannel('oneleaf/device');
  static Future<DeviceInfo>? _cached;

  static Future<DeviceInfo> get instance => _cached ??= _load();

  final String model;
  final String soc;
  final String android;
  final int? totalMemBytes;
  final String appVersion;

  static Future<DeviceInfo> _load() async {
    Map<Object?, Object?> info = const {};
    try {
      info = await _channel.invokeMapMethod<Object?, Object?>('info') ?? const {};
    } catch (e) {
      debugPrint('⚠️ 無法取得手機資訊: $e');
    }
    String text(String key) => info[key]?.toString() ?? '未知';
    final versionCode = info['versionCode'];
    return DeviceInfo(
      model: info.containsKey('model')
          ? '${text('manufacturer')} ${text('model')}'
          : '未知',
      soc: text('soc'),
      android: info.containsKey('sdk')
          ? '${text('release')}（API ${text('sdk')}）'
          : '未知',
      totalMemBytes: info['totalMemBytes'] as int?,
      appVersion: versionCode == null
          ? text('versionName')
          : '${text('versionName')}（$versionCode）',
    );
  }

  String get ram {
    final mem = totalMemBytes;
    return mem == null ? '未知' : '${(mem / (1 << 30)).toStringAsFixed(1)} GB';
  }

  List<String> get lines => [
        '手機 $model｜SoC $soc｜Android $android',
        'RAM $ram｜CPU ${Platform.numberOfProcessors} 核',
      ];

  Map<String, Object?> toJson() => {
        'model': model,
        'soc': soc,
        'android': android,
        'ram': ram,
        'cpuCores': Platform.numberOfProcessors,
      };
}

// 「複製測試數據」的開頭：版本、時間與手機，方便對照是哪一版、哪一支手機量到的
Future<List<String>> reportHeader() async {
  final info = await DeviceInfo.instance;
  final now = DateTime.now();
  return [
    'OneLeaf App ${info.appVersion}｜${now.year}-${pad2(now.month)}-${pad2(now.day)} '
        '${pad2(now.hour)}:${pad2(now.minute)}',
    ...info.lines,
  ];
}
