import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat.dart';
import 'dev_mode.dart';
import 'llm_models.dart';

// ==========================================
// 外觀：品牌色、淺色／深色
// ==========================================
// 品牌色（0.12.0）：取自 App 圖示（assets/icon/source/New_icon01.jpeg）的深綠底與柑橘黃。
// 深綠也是 adaptive icon 與啟動畫面的背景（pubspec.yaml、android/app/src/main/res/values/colors.xml）；
// 配色見 lib/app.dart 的 CitrusGuardApp.theme
const Color brandGreen = Color(0xFF104030);
const Color citrusYellow = Color(0xFFF4CF4D);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String settingsKey = 'themeMode';

  @override
  ThemeMode build() =>
      ThemeMode.values.asNameMap()[ref.read(initialSettingsProvider)[settingsKey]] ??
      ThemeMode.system;

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(settingsStoreProvider).write(settingsKey, mode.name);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

// ==========================================
// 偵測模型
// ==========================================
// detection 庫 weight/v13 的三個匯出檔，mAP50 為 v5.7 test 401 張（正方形 letterbox 輸入）
enum DetectorModel {
  fp32i640(
    'assets/models/v13__fp32__i640__e2e1.tflite',
    'fp32@640',
    0.857,
    '10.3 MB',
    '交付模型',
  ),
  fp32i320(
    'assets/models/v13__fp32__i320__e2e1.tflite',
    'fp32@320',
    0.790,
    '10.0 MB',
    '輸入縮小一半，較快但精度明顯下降',
  ),
  w8a32i640(
    'assets/models/v13__w8a32__i640__e2e1.tflite',
    'w8a32@640',
    0.854,
    '3.2 MB',
    '權重 INT8、運算仍是浮點，體積小但不會比較快',
  );

  const DetectorModel(this.asset, this.label, this.mAP50, this.size, this.note);

  final String asset;
  final String label;
  final double mAP50;
  final String size;
  final String note;

  String get fileName => asset.split('/').last;
}

// ==========================================
// 開發者參數
// ==========================================
// 自己打字追問時要不要把最近一輪問答送給模型（0.11.0 起，續問與結果頁共用）。
// 0.8.4 實測帶紀錄會照抄上一輪，0.8.5 起都不帶；從歷史紀錄續問時「剛剛說的藥」這類問題需要上一輪，
// 所以在開發者模式比較兩種做法，預設維持不帶
enum FollowUpMemory {
  none('不帶', '每個問題單獨送給模型，只靠辨識結果與這一輪的切片（0.8.5 起的做法）'),
  lastTurn('帶最近一輪', '打字追問時連同最近一輪問答送給模型；卡片仍不帶');

  const FollowUpMemory(this.label, this.note);

  final String label;
  final String note;
}

class DevParams {
  const DevParams({
    this.detectorModel = DetectorModel.fp32i640,
    this.scoreThreshold = defaultScoreThreshold,
    this.llmRuntime = LlmRuntime.auto,
    this.llmModel = LlmModel.citrusSlmV61Q8,
    this.llm = const LlmParams(),
    this.ragEnabled = true,
    this.ragTopK = 2, // 與 citrus-rag-mobile 評測時相同
    this.exportPhoto = true,
    this.followUpMemory = FollowUpMemory.none,
  });

  static const double defaultScoreThreshold = 0.25; // ultralytics 推論預設值

  final DetectorModel detectorModel;
  final double scoreThreshold;
  final LlmRuntime llmRuntime;
  final LlmModel llmModel;
  final LlmParams llm;
  final bool ragEnabled; // 關閉時只少了切片，用來對照 RAG 的效果
  final int ragTopK; // 每題送進 prompt 的切片數
  final bool exportPhoto; // 匯出時是否附上原圖
  final FollowUpMemory followUpMemory;

  DevParams copyWith({
    DetectorModel? detectorModel,
    double? scoreThreshold,
    LlmRuntime? llmRuntime,
    LlmModel? llmModel,
    LlmParams? llm,
    bool? ragEnabled,
    int? ragTopK,
    bool? exportPhoto,
    FollowUpMemory? followUpMemory,
  }) =>
      DevParams(
        detectorModel: detectorModel ?? this.detectorModel,
        scoreThreshold: scoreThreshold ?? this.scoreThreshold,
        llmRuntime: llmRuntime ?? this.llmRuntime,
        llmModel: llmModel ?? this.llmModel,
        llm: llm ?? this.llm,
        ragEnabled: ragEnabled ?? this.ragEnabled,
        ragTopK: ragTopK ?? this.ragTopK,
        exportPhoto: exportPhoto ?? this.exportPhoto,
        followUpMemory: followUpMemory ?? this.followUpMemory,
      );

  Map<String, Object?> toJson() => {
        'detectorModel': detectorModel.name,
        'scoreThreshold': scoreThreshold,
        'llmRuntime': llmRuntime.name,
        'llmModel': llmModel.name,
        'llm': llm.toJson(),
        'ragEnabled': ragEnabled,
        'ragTopK': ragTopK,
        'exportPhoto': exportPhoto,
        'followUpMemory': followUpMemory.name,
      };

  // 缺少或型別不對的欄位用預設值，舊版或被改壞的設定檔也能讀
  factory DevParams.fromJson(Object? json) {
    const d = DevParams();
    if (json is! Map) return d;
    final threshold = json['scoreThreshold'];
    final ragEnabled = json['ragEnabled'];
    final ragTopK = json['ragTopK'];
    final exportPhoto = json['exportPhoto'];
    return DevParams(
      detectorModel:
          DetectorModel.values.asNameMap()[json['detectorModel']] ?? d.detectorModel,
      scoreThreshold: threshold is num ? threshold.toDouble() : d.scoreThreshold,
      llmRuntime: LlmRuntime.values.asNameMap()[json['llmRuntime']] ?? d.llmRuntime,
      llmModel: LlmModel.values.asNameMap()[json['llmModel']] ?? d.llmModel,
      llm: LlmParams.fromJson(json['llm']),
      ragEnabled: ragEnabled is bool ? ragEnabled : d.ragEnabled,
      ragTopK: ragTopK is num ? ragTopK.toInt() : d.ragTopK,
      exportPhoto: exportPhoto is bool ? exportPhoto : d.exportPhoto,
      followUpMemory:
          FollowUpMemory.values.asNameMap()[json['followUpMemory']] ?? d.followUpMemory,
    );
  }

  /// 會影響辨識或回答結果、且與預設不同的項目（附原圖與否不影響結果，不列入）
  List<String> changesFromDefault() {
    const d = DevParams();
    return [
      if (detectorModel != d.detectorModel) '模型 ${detectorModel.label}',
      if (scoreThreshold != d.scoreThreshold) '門檻 ${scoreThreshold.toStringAsFixed(2)}',
      // 指定 llama.cpp 與「自動」實際相同，不算調整；語言模型與上面的偵測模型分開寫，避免都叫「模型」
      if (llmRuntime.resolved != d.llmRuntime.resolved) '引擎 ${llmRuntime.resolved.label}',
      if (llmModel != d.llmModel) '語言模型 ${llmModel.shortLabel}',
      if (!ragEnabled) 'RAG 關閉',
      if (ragEnabled && ragTopK != d.ragTopK) '切片數 $ragTopK',
      if (followUpMemory != d.followUpMemory) '追問${followUpMemory.label}',
      ...llm.changesFromDefault(),
    ];
  }
}

class DevParamsNotifier extends Notifier<DevParams> {
  static const String settingsKey = 'devParams';

  @override
  DevParams build() =>
      DevParams.fromJson(ref.read(initialSettingsProvider)[settingsKey]);

  /// persist 為 false 時只更新畫面（拖動滑桿時），放開時再寫入設定檔
  Future<void> set(DevParams params, {bool persist = true}) async {
    state = params;
    if (persist) {
      await ref.read(settingsStoreProvider).write(settingsKey, params.toJson());
    }
  }

  Future<void> reset() => set(const DevParams());
}

final devParamsProvider =
    NotifierProvider<DevParamsNotifier, DevParams>(DevParamsNotifier.new);

// 實際生效的參數：關閉開發者模式時一律用預設值，
// 避免測試時調過的門檻在一般使用下悄悄生效；調過的值仍保留，重新開啟開發者模式時恢復
final effectiveParamsProvider = Provider<DevParams>(
  (ref) => ref.watch(developerModeProvider)
      ? ref.watch(devParamsProvider)
      : const DevParams(),
);

// ==========================================
// 版面：平板限寬
// ==========================================
// 平板橫放約 1385 dp、直放約 866 dp；內容限制在這個寬度內置中，
// 避免照片撐滿整個畫面、文字一行過長。手機（約 360–410 dp）不受影響
const double maxContentWidth = 720;

// 平板雙欄（0.12.0）：寬度 840 dp 以上（Material 3 的 expanded 視窗）時結果頁左照片右問答、歷史頁左列表右詳細。
// 這台天璣 8300 平板直放約 866 dp、橫放約 1385 dp，兩個方向都是雙欄；手機維持單欄
const double twoPaneBreakpoint = 840;
const double twoPaneMaxWidth = 1280;

class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
