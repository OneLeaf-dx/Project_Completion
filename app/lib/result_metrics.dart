import 'dart:ui' show Rect;

import 'app_settings.dart';
import 'chat.dart';
import 'detection/engine.dart';
import 'detection/labels.dart';
import 'dev_mode.dart';
import 'export.dart';
import 'llm_engine.dart';
import 'llm_models.dart';

// ==========================================
// 開發者模式：結果頁的測試數據
// ==========================================
// 畫面上顯示的內容與「複製測試數據」相同，實機測試時可以直接貼回來對照
class ResultMetrics {
  final Map<String, int> timings = {};
  String? photoName; // 相簿選圖時是原檔名（例如 02_Canker_00000.jpg），方便對照測試集
  int? sourceWidth, sourceHeight, decodedWidth, decodedHeight, inputSize;
  DevParams params = const DevParams(); // 最近一次辨識或提問時生效的參數
  List<RecognitionResult> detections = const [];
  String? detectionError;
  List<ChatTurn> turns = const [];
  String llmNote = '等待偵測結果'; // 還沒有任何一輪問答時顯示

  ResultMetrics();

  /// 歷史紀錄讀回（toRecord 的反向，0.11.0 續問用）：照片、偵測框、參數與耗時；問答另外還原
  factory ResultMetrics.fromRecord(Map<String, Object?> record) {
    final photo = (record['photo'] as Map?) ?? const {};
    final params = (record['params'] as Map?) ?? const {};
    int? at(Object? list, int i) =>
        list is List && list.length > i ? (list[i] as num?)?.toInt() : null;
    return ResultMetrics()
      ..photoName = photo['name'] as String?
      ..sourceWidth = at(photo['source'], 0)
      ..sourceHeight = at(photo['source'], 1)
      ..decodedWidth = at(photo['decoded'], 0)
      ..decodedHeight = at(photo['decoded'], 1)
      ..inputSize = (params['inputSize'] as num?)?.toInt()
      ..params = DevParams.fromJson(params)
      ..timings.addAll({
        for (final MapEntry(:key, :value) in ((record['timingsMs'] as Map?) ?? const {}).entries)
          if (key is String && value is num) key: value.toInt(),
      })
      ..detections = detectionsFromRecord(record) ?? const []
      ..detectionError = record['detectionError'] as String?
      ..llmNote = '接續歷史紀錄';
  }

  // 偵測框座標換成解碼後照片上的像素，方便和照片對照
  List<int> _boxPx(Rect b) {
    final w = decodedWidth ?? 1, h = decodedHeight ?? 1;
    return [
      (b.left * w).round(),
      (b.top * h).round(),
      (b.right * w).round(),
      (b.bottom * h).round(),
    ];
  }

  // 實際用到的引擎與模型；開發者模式中途切換時會有兩組
  Set<String> get _engines => {
        for (final turn in turns)
          if (turn.runtime != null)
            '${LlmRuntime.values.asNameMap()[turn.runtime]?.label ?? turn.runtime}｜${turn.model}',
      };

  static String _turnSummary(ChatTurn turn) {
    final stats = turn.stats;
    if (!turn.fromModel) return turn.note ?? '未呼叫（沒有偵測到病徵，直接顯示固定建議）';
    if (stats != null) {
      return [
        if (turn.rag case final rag?) rag.summary,
        '等待引擎 ${turn.engineWaitMs ?? '—'} ms',
        stats.summary,
        if (turn.trimmed) '已截到完整句子',
        if (turn.corrections.isNotEmpty) '藥名更正 ${turn.corrections.join('、')}',
      ].join(' · ');
    }
    if (turn.failed) return turn.answer;
    return '生成中…';
  }

  List<String> lines() {
    String size(int? w, int? h) => w == null || h == null ? '—' : '$w×$h';
    final changes = params.changesFromDefault();

    return [
      // 參數被調過時放在最前面，避免拿錯的參數比數據
      if (changes.isNotEmpty) '⚠️ 參數已調整：${changes.join('、')}',
      '【偵測】${params.detectorModel.fileName}｜輸入 ${inputSize ?? '—'}'
          '｜${DetectionEngine.threads} threads｜XNNPACK｜門檻 ${params.scoreThreshold}',
      '照片 ${photoName ?? '—'}｜${size(sourceWidth, sourceHeight)} → 解碼 ${size(decodedWidth, decodedHeight)}',
      [
        for (final stage in const ['engine wait', 'decode', 'letterbox', 'inference'])
          formatStage(timings, stage),
      ].join('｜'),
      formatStage(timings, 'capture-to-result'),
      if (detectionError != null)
        '辨識失敗：$detectionError'
      else
        '偵測框 ${detections.length} 個',
      for (final (i, d) in detections.indexed)
        '  ${i + 1}. ${labelTranslations[d.label] ?? d.label} ${d.label} '
            '${(d.score * 100).toStringAsFixed(1)}% ${_boxPx(d.boundingBox)}',
      if (turns.isEmpty)
        '【LLM】$llmNote'
      else ...[
        if (_engines case final engines when engines.isNotEmpty)
          '【LLM】${engines.join('、')}｜${LlmEngine.threads} threads｜ctx ${ChatPrompt.contextSize}',
        for (final (i, turn) in turns.indexed) ...[
          '【LLM】第 ${i + 1} 輪｜${_turnSummary(turn)}',
          if (turn.rag?.sliceLine case final slices?) '  切片：$slices',
        ],
      ],
    ];
  }

  /// 匯出用的 result.json（格式見 export.dart，App 0.9 的歷史紀錄也沿用）
  Map<String, Object?> toRecord({
    required String appVersion,
    required Map<String, Object?> device,
    required DateTime exportedAt,
    required bool photoIncluded,
  }) =>
      {
        'schema': ResultExporter.schema,
        'appVersion': appVersion,
        'exportedAt': exportedAt.toIso8601String(),
        'device': device,
        'params': {
          ...params.toJson(),
          'detectorAsset': params.detectorModel.fileName,
          'inputSize': inputSize,
          'threads': DetectionEngine.threads,
          'llmThreads': LlmEngine.threads,
          'contextSize': ChatPrompt.contextSize,
          'changesFromDefault': params.changesFromDefault(),
        },
        'photo': {
          'name': photoName,
          'included': photoIncluded,
          'source': [sourceWidth, sourceHeight],
          'decoded': [decodedWidth, decodedHeight],
        },
        'timingsMs': timings,
        'detectionError': detectionError,
        'detections': [
          for (final d in detections)
            {
              'class': d.label,
              'name': labelTranslations[d.label] ?? d.label,
              'score': double.parse(d.score.toStringAsFixed(4)),
              'boxPx': _boxPx(d.boundingBox),
            },
        ],
        'conversation': [for (final turn in turns) turn.toJson()],
      };
}

/// 紀錄裡解碼後照片的尺寸；缺漏或不是正數時回傳 null（偵測框無法換回比例座標）
({int width, int height})? decodedSizeOf(Map<String, Object?> record) {
  final decoded = (record['photo'] as Map?)?['decoded'];
  if (decoded is! List || decoded.length < 2) return null;
  final w = (decoded[0] as num?)?.toInt(), h = (decoded[1] as num?)?.toInt();
  if (w == null || h == null || w <= 0 || h <= 0) return null;
  return (width: w, height: h);
}

/// 偵測框存的是解碼後照片上的像素（boxPx），換回 0～1 的比例座標給繪框與續問；照片尺寸無效時回傳 null。
/// 歷史詳細頁與續問共用
List<RecognitionResult>? detectionsFromRecord(Map<String, Object?> record) {
  final size = decodedSizeOf(record);
  if (size == null) return null;
  final (:width, :height) = size;
  return [
    for (final d in (record['detections'] as List?) ?? const [])
      if (d is Map)
        if (d['boxPx'] case [final num x0, final num y0, final num x1, final num y1])
          RecognitionResult(
            label: d['class'] as String,
            score: (d['score'] as num).toDouble(),
            boundingBox: Rect.fromLTRB(x0 / width, y0 / height, x1 / width, y1 / height),
          ),
  ];
}
