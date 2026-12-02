import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_settings.dart';
import '../chat.dart';
import '../detection/engine.dart';
import '../detection/labels.dart';
import '../detection/photo.dart';
import '../detection/preprocess.dart';
import '../dev_mode.dart';
import '../export.dart';
import '../format.dart';
import '../history.dart';
import '../llm_engine.dart';
import '../llm_models.dart';
import '../rag.dart';
import '../result_metrics.dart';
import 'chat_turn_view.dart';
import 'widgets/common.dart';
import 'widgets/photo_with_boxes.dart';
import 'widgets/probe_menu.dart';

// ==========================================
// 辨識結果頁：偵測、自動建議與追問（離線）
// ==========================================
class InferenceResultPage extends ConsumerStatefulWidget {
  const InferenceResultPage({super.key, required String this.imagePath}) : historyId = null;

  /// 從歷史紀錄繼續追問（0.11.0）：照片、偵測結果與先前的問答沿用紀錄，不重新辨識
  const InferenceResultPage.resume({super.key, required String this.historyId}) : imagePath = null;

  final String? imagePath; // 相機或相簿的照片
  final String? historyId;

  @override
  ConsumerState<InferenceResultPage> createState() =>
      _InferenceResultPageState();
}

class _InferenceResultPageState extends ConsumerState<InferenceResultPage> {
  static const String _healthyAdvice =
      "目前果樹狀況良好，未檢測出顯著病害。\n\n**日常管理建議：**\n1. 保持良好通風與充足日照。\n2. 適度灌溉，避免根部積水。\n3. 定期清理落葉與雜草，預防病蟲害滋生。";

  final TextEditingController _followUpController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Vision / YOLO 相關變數
  ui.Image? _photo; // 已依 EXIF 轉正，畫框座標以它為準
  List<RecognitionResult> _realResults = [];
  bool _isDetecting = true;
  String? _detectionError; // 失敗時不能顯示成「無明顯病徵」
  String? _disease; // 信心度最高的病徵中文名；沒有病徵時為 null
  String? _diseaseClass; // 同上的類別代碼（例如 Canker），用來對應知識庫切片

  ResultMetrics _metrics = ResultMetrics(); // 續問時換成從紀錄讀回的

  // 問答串：第一輪是辨識後自動產生的建議，之後是追問；先前的問答會一起送給模型
  final List<ChatTurn> _turns = [];
  final StringBuffer _pendingTokens = StringBuffer();
  Timer? _tokenFlush;

  bool _preparingTurn = false; // 檢索中、還沒加入問答串；避免連點卡片送出兩個問題

  // 知識切片的出處（sources.json），列在回答下方；不送進模型（實驗顯示模型很少引用，引用時常歸屬錯誤）
  KnowledgeSources? _sources;

  // 巡檢歷史紀錄：辨識完成時建立，之後每一輪問答結束時更新；寫入依序進行，失敗只記 log、不影響畫面
  String? _historyId;
  Future<void> _historyWrites = Future.value();
  ({Uint8List rgba, int width, int height})? _historyPhoto; // 建立紀錄後就釋放

  // 續問（0.11.0）：寫回同一筆紀錄時，其他欄位與先前的輪次保留紀錄裡的原文（含當時的速度與 prompt），只附加這次的問答
  Map<String, Object?>? _resumedRecord;
  List<Map<String, Object?>> _resumedConversation = const [];
  int _resumedTurns = 0; // _turns 前幾輪是紀錄讀回的
  DateTime? _resumedTime;
  String? _resumedModel; // 紀錄裡最後一輪用的語言模型檔名
  String? _photoPath; // 匯出時附上的照片：相機或相簿的原圖，續問時是紀錄裡的 photo.jpg

  bool get _isGeneratingLlm =>
      _preparingTurn || (_turns.isNotEmpty && _turns.last.generating);

  @override
  void initState() {
    super.initState();
    _photoPath = widget.imagePath;
    _metrics
      ..turns = _turns
      ..photoName = widget.imagePath?.split('/').last;
    KnowledgeSources.instance.then<void>(
      (sources) {
        if (mounted) setState(() => _sources = sources);
      },
      onError: (Object e) => debugPrint('⚠️ 出處清單載入失敗，回答下方不列來源: $e'),
    );
    if (widget.historyId case final id?) {
      _resume(id);
    } else {
      _runDetection();
    }
  }

  @override
  void dispose() {
    _tokenFlush?.cancel();
    LlmEngine.stopIfRunning();
    _photo?.dispose();
    _followUpController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _runDetection() async {
    final total = Stopwatch()..start(); // 從相機／相簿返回、開啟結果頁起算
    final timings = _metrics.timings;
    final params = ref.read(effectiveParamsProvider);
    _metrics.params = params;
    try {
      var sw = Stopwatch()..start();
      final photo = await decodePhoto(widget.imagePath!);
      timings['decode'] = perfLog('decode', sw);
      if (!mounted) {
        photo.image.dispose();
        return;
      }
      setState(() {
        _photo = photo.image; // 先顯示照片，偵測框稍後疊上
        _metrics
          ..sourceWidth = photo.sourceWidth
          ..sourceHeight = photo.sourceHeight
          ..decodedWidth = photo.image.width
          ..decodedHeight = photo.image.height;
      });

      // 通常已在 App 啟動時預熱完成；App 剛開就拍照、或剛切換模型時，這段會包含模型載入
      sw = Stopwatch()..start();
      final engine = await DetectionEngine.forModel(params.detectorModel);
      timings['engine wait'] = perfLog('engine wait', sw);
      _metrics.inputSize = engine.inputSize;

      sw = Stopwatch()..start();
      final letterbox = await letterboxInBackground(
        photo.rgba,
        photo.image.width,
        photo.image.height,
        engine.inputSize,
      );
      timings['letterbox'] = perfLog('letterbox', sw);

      sw = Stopwatch()..start();
      final detections = await engine.detect(
        letterbox,
        scoreThreshold: params.scoreThreshold,
      );
      timings['inference'] = perfLog('inference', sw);
      timings['capture-to-result'] = perfLog('capture-to-result', total);
      if (!mounted) return;

      final classLabel = detections.isEmpty ? null : detections.first.label;
      final disease =
          classLabel == null ? null : labelTranslations[classLabel] ?? classLabel;
      _historyPhoto = (rgba: photo.rgba, width: photo.image.width, height: photo.image.height);
      setState(() {
        _realResults = detections;
        _isDetecting = false;
        _disease = disease;
        _diseaseClass = classLabel;
        _metrics.detections = detections;
        // 沒有病徵時不呼叫 LLM，直接給固定建議
        if (disease == null) {
          _turns.add(ChatTurn(
            question: '影像辨識沒有發現明顯病徵，請提供日常管理建議。',
            answer: _healthyAdvice,
            fromModel: false,
          ));
        }
      });
      _saveHistory();
      if (disease != null) {
        debugPrint("🔍 YOLO 辨識完成，準備自動呼叫 LLM，目標名稱: $disease");
        _ask(
          RagTopic.overview.question(RagQuestion.subject(disease, classLabel)),
          retrieve: (kb, topK) =>
              kb.retrieveForTopic(classLabel, RagTopic.overview, topK: topK),
        );
      }
    } catch (e) {
      debugPrint('❌ 初始化或推論失敗: $e');
      // 模型或影像載入失敗時也要結束轉圈
      if (mounted) {
        setState(() {
          _isDetecting = false;
          _detectionError = '$e';
          _metrics
            ..detectionError = '$e'
            ..llmNote = '未呼叫（辨識失敗）';
        });
      }
    }
  }

  // 從歷史紀錄繼續追問：照片用紀錄裡的 photo.jpg（已轉正、長邊 1280），偵測框由 boxPx 換回比例座標，
  // 先前的問答與檢索紀錄照原樣讀回；之後的追問和結果頁相同（同樣的問句、檢索與追問記憶設定）
  Future<void> _resume(String id) async {
    try {
      final entry = await ref.read(historyStoreProvider).load(id);
      if (entry == null) throw StateError('這筆紀錄已刪除或無法讀取');
      final record = entry.record;
      final detections = detectionsFromRecord(record);
      if (detections == null) throw StateError('紀錄缺少照片尺寸，無法還原偵測框');
      final photo = await decodePhoto(entry.photo.path);
      KnowledgeBase? kb;
      try {
        kb = await KnowledgeBase.instance;
      } catch (e) {
        debugPrint('⚠️ 知識庫載入失敗，先前的問答不列來源: $e');
      }
      final conversation = [
        for (final t in (record['conversation'] as List?) ?? const [])
          if (t is Map<String, Object?>) t,
      ];
      if (!mounted) {
        photo.image.dispose();
        return;
      }
      final classLabel = detections.isEmpty ? null : detections.first.label;
      setState(() {
        _photo = photo.image;
        _photoPath = entry.photo.path;
        _realResults = detections;
        _isDetecting = false;
        _disease = classLabel == null ? null : labelTranslations[classLabel] ?? classLabel;
        _diseaseClass = classLabel;
        _historyId = id;
        _resumedRecord = record;
        _resumedConversation = conversation;
        _resumedTime = entry.summary.time;
        _resumedModel = conversation.reversed.map((t) => t['model']).whereType<String>().firstOrNull;
        _metrics = ResultMetrics.fromRecord(record)..turns = _turns;
        _turns.addAll([for (final t in conversation) ChatTurn.fromRecord(t, kb: kb)]);
        _resumedTurns = _turns.length;
      });
      _scrollToEnd();
    } catch (e) {
      debugPrint('❌ 歷史紀錄讀取失敗: $e');
      if (mounted) {
        setState(() {
          _isDetecting = false;
          _detectionError = '$e'; // 讀不回來就不寫回，避免蓋掉原本的紀錄
          _metrics
            ..detectionError = '$e'
            ..llmNote = '未呼叫（歷史紀錄讀取失敗）';
        });
      }
    }
  }

  // 存進歷史紀錄與匯出共用的 result.json。續問時紀錄的其他欄位與先前的輪次原樣保留，只附加這次的問答；
  // 還在生成的那一輪不存：App 中途被關掉時，紀錄裡不會留下寫到一半的回答
  Future<Map<String, Object?>> _record({required DateTime exportedAt, required bool photoIncluded}) async {
    final device = await DeviceInfo.instance;
    final newTurns = [
      for (final turn in _turns.skip(_resumedTurns))
        if (!turn.generating) turn.toJson(),
    ];
    if (_resumedRecord case final base?) {
      return {
        ...base,
        'exportedAt': exportedAt.toIso8601String(),
        'photo': {...?(base['photo'] as Map?)?.cast<String, Object?>(), 'included': photoIncluded},
        'resumedWith': device.appVersion, // 續問那幾輪是哪一版 App 產生的
        'conversation': [..._resumedConversation, ...newTurns],
      };
    }
    return _metrics.toRecord(
      appVersion: device.appVersion,
      device: device.toJson(),
      exportedAt: exportedAt,
      photoIncluded: photoIncluded,
    )..['conversation'] = newTurns;
  }

  // 護欄擋下的問題：不呼叫 LLM，回固定說明，也不放進之後的對話紀錄
  void _addBlockedTurn(
    String question,
    String displayQuestion,
    GuardrailStatus status,
    RagTrace rag,
  ) {
    final (answer, note) = switch (status) {
      GuardrailStatus.rejectedOutOfDomain => (
          '抱歉，本助手只回答柑橘（茂谷柑、椪柑、桶柑等）的病蟲害與田間管理問題。您的問題提到了其他作物或不相關的內容，請換個方式詢問。',
          '護欄攔截：問題提到其他作物或與柑橘無關的內容（未呼叫 LLM）',
        ),
      GuardrailStatus.rejectedNonChinese => (
          '請用中文描述和柑橘栽培有關的問題，例如病徵、防治方法或用藥注意事項。',
          '護欄攔截：問題沒有中文（未呼叫 LLM）',
        ),
      _ => (
          '知識庫中查不到與這個問題相符的柑橘資料。為了避免 AI 憑空猜測，建議拍攝葉片讓 App 辨識，或描述更具體的病徵；也可以諮詢在地的農業改良場。',
          '護欄攔截：知識庫查不到相關切片（未呼叫 LLM）',
        ),
    };
    setState(() {
      _turns.add(
        ChatTurn(
          question: question,
          displayQuestion: displayQuestion,
          answer: answer,
          fromModel: false,
          note: note,
          keepInHistory: false,
        )..rag = rag,
      );
    });
    _scrollToEnd();
    _saveHistory();
  }

  void _saveHistory() {
    if (_detectionError != null) return; // 辨識失敗不存
    final store = ref.read(historyStoreProvider);
    _historyWrites = _historyWrites.then((_) async {
      try {
        final record = await _record(exportedAt: DateTime.now(), photoIncluded: true);
        final id = _historyId;
        if (id != null) {
          await store.update(id, record);
          return;
        }
        final photo = _historyPhoto;
        if (photo == null) return;
        _historyPhoto = null;
        _historyId = await store.create(
          time: DateTime.now(),
          rgba: photo.rgba,
          width: photo.width,
          height: photo.height,
          record: record,
        );
      } catch (e) {
        debugPrint('⚠️ 歷史紀錄寫入失敗: $e');
      }
    });
  }

  // 新增一輪問答並串流產生回答。
  // retrieve 挑這一輪送進 prompt 的知識切片（開發者模式關閉 RAG 時不檢索）；
  // withHistory 為 true 時連同最近一輪問答一起送給模型。0.8.4 實測打字追問 8 次中 6 次照抄上一輪的回答
  // （與上一輪重複超過一半），帶紀錄的 prompt 首字也要 24～38 秒，所以 0.8.5 起所有問題都不帶紀錄
  // （問句本身已標明病名與病害類別）；要對照帶紀錄的效果時再傳 true；
  // blockZeroHit 為 true 時查不到切片就拒答（沒有病徵時自己打的問題）
  Future<void> _ask(
    String question, {
    String? displayQuestion,
    required RetrievalResult Function(KnowledgeBase kb, int topK) retrieve,
    bool withHistory = false,
    bool blockZeroHit = false,
  }) async {
    if (_isGeneratingLlm) return;
    final params = ref.read(effectiveParamsProvider);
    var rag = RagTrace(enabled: false, topK: params.ragTopK);
    if (params.ragEnabled) {
      _preparingTurn = true;
      try {
        final result = retrieve(await KnowledgeBase.instance, params.ragTopK);
        rag = RagTrace(enabled: true, topK: params.ragTopK, result: result);
      } catch (e) {
        debugPrint('⚠️ 知識庫載入失敗，這一輪不帶切片: $e');
      } finally {
        _preparingTurn = false;
      }
      if (!mounted) return;
    }
    final retrieved = rag.result;
    if (blockZeroHit &&
        retrieved != null &&
        retrieved.status == GuardrailStatus.rejectedZeroHit) {
      _addBlockedTurn(question, displayQuestion ?? question, retrieved.status, rag);
      return;
    }

    // 只帶最近一輪：卡片不帶紀錄，追問若帶第一輪起的全部紀錄，開頭和模型快取裡的上一輪對不上，
    // 約 1000 token 要全部重算（0.7 實測最慢 37.7 秒）；只帶最近一輪時，上一輪的 prompt 與回答都還在快取裡
    final previous =
        withHistory ? _turns.where((t) => t.usableAsHistory).lastOrNull : null;
    var slices = retrieved?.slices ?? const <KnowledgeSlice>[];
    // 撈到的切片上一輪都送過（仍在帶入的紀錄裡）就不重送；上一輪自己也是沿用的話，切片其實不在紀錄裡
    final previousRag = previous?.rag;
    final previousSlices = previousRag?.result?.slices;
    if (previousRag != null &&
        !previousRag.reused &&
        previousSlices != null &&
        slices.isNotEmpty &&
        slices.every((s) => previousSlices.any((p) => p.id == s.id))) {
      slices = const [];
      rag = rag.markReused();
    }
    final message = RagPrompt.compose(question, slices);
    final history = [if (previous != null) previous.exchange];
    final turn = ChatTurn(question: message, displayQuestion: displayQuestion)
      ..generating = true
      ..params = params.llm
      ..rag = rag;
    setState(() {
      _turns.add(turn);
      _metrics.params = params;
    });
    _scrollToEnd();

    final LlmEngine llm;
    try {
      // 預熱通常已完成；剛切換引擎或模型時要等載入與 system prompt 預算，最多等 60 秒。
      // 內含模型的 APK 第一次啟動還要先複製模型（約 1 分鐘），複製期間不算逾時
      final sw = Stopwatch()..start();
      final loading = LlmEngine.forConfig(params.llmRuntime, params.llmModel);
      LlmEngine? ready;
      while (ready == null) {
        try {
          ready = await loading.timeout(const Duration(seconds: 60));
        } on TimeoutException {
          if (BundledModel.progress.value == null) rethrow;
        }
      }
      llm = ready;
      turn
        ..engineWaitMs = perfLog('llm wait', sw)
        ..runtime = llm.runtime.name
        ..model = llm.model.fileName;
    } catch (e) {
      debugPrint("❌ LLM 準備失敗: $e");
      if (mounted) {
        setState(() {
          turn
            ..generating = false
            ..failed = true
            ..answer = e is LlmUnavailable
                ? "${e.message}，目前只提供影像辨識結果。"
                : e is TimeoutException
                ? "等待 AI 模型載入超過 60 秒（${LlmEngine.status.value}）"
                : "AI 模型載入失敗（${LlmEngine.status.value}）";
        });
        _saveHistory();
      }
      return;
    }
    if (!mounted) return;
    setState(() {}); // 從「準備模型」換成「思考中」

    try {
      final result = await llm.generate(
        history,
        message,
        _onToken,
        params: params.llm,
      );
      if (!mounted) return;
      _flushTokens();
      var answer = cleanAnswer(result.text);
      final trimmed = result.stats.hitLimit;
      if (trimmed) answer = trimToLastSentence(answer);
      // 依這一輪撈到的切片更正寫錯的藥名（沿用上一輪切片時，切片也在 rag 裡）
      final fixed = fixPesticideNames(
        answer,
        [for (final s in rag.result?.slices ?? const <KnowledgeSlice>[]) s.formattedText].join('\n'),
      );
      answer = fixed.text;
      // 沒有產生任何文字（被中斷，或模型一開始就結束）時要明講，不然畫面會一直停在「思考中…」
      final empty = answer.isEmpty;
      setState(() {
        turn
          ..generating = false
          ..failed = empty
          ..answer = empty
              ? '模型沒有產生回答（停止原因：${result.stats.stopReason ?? '不明'}），請再問一次。'
              : answer
          ..corrections = fixed.corrections
          ..trimmed = trimmed && !empty
          ..stats = result.stats
          ..prompt = result.prompt;
      });
      _saveHistory();
    } catch (e) {
      debugPrint("❌ LLM 生成發生錯誤: $e");
      if (mounted) {
        setState(() {
          turn
            ..generating = false
            ..failed = true
            ..answer = "生成回應失敗：$e";
        });
        _saveHistory();
      }
    }
  }

  // topic 不為 null 時是快捷卡片：切片依主題挑。卡片不帶對話紀錄（0.5 實測會照抄前幾輪的回答）；
  // 自己打的問題預設也不帶（0.8.4 實測會照抄上一輪），開發者模式可改成帶最近一輪（DevParams.followUpMemory，0.11.0）。
  // 畫面上顯示卡片名稱或使用者打的字，送給模型的是完整問句（見 RagTopic.question、RagQuestion.followUp）
  void _followUp(String text, {RagTopic? topic}) {
    final query = text.trim();
    if (query.isEmpty || _isGeneratingLlm) return;
    _followUpController.clear();
    final disease = _disease, classLabel = _diseaseClass;
    if (topic != null) {
      _ask(
        topic.question(disease == null ? null : RagQuestion.subject(disease, classLabel)),
        displayQuestion: query,
        retrieve: (kb, topK) => kb.retrieveForTopic(classLabel, topic, topK: topK),
      );
      return;
    }
    final question = RagQuestion.followUp(query, disease: disease, classLabel: classLabel);
    // 自己打的問題先過領域護欄：提到其他作物、與柑橘無關或完全沒有中文時，不檢索也不呼叫 LLM
    final guardrail = EdgeGuardrail.check(query);
    if (guardrail != GuardrailStatus.allowed) {
      final params = ref.read(effectiveParamsProvider);
      _addBlockedTurn(
        question,
        query,
        guardrail,
        RagTrace(enabled: params.ragEnabled, topK: params.ragTopK),
      );
      return;
    }
    _ask(
      question,
      displayQuestion: query,
      retrieve: (kb, topK) => kb.retrieveFollowUp(
        query,
        classLabel: classLabel,
        diseaseName: disease,
        topK: topK,
      ),
      // 有病徵時查不到會退回該病害的切片；沒有病徵又查不到就拒答，避免 AI 猜測
      blockZeroHit: classLabel == null,
      withHistory: ref.read(effectiveParamsProvider).followUpMemory == FollowUpMemory.lastTurn,
    );
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _conversationText() => [
        '辨識結果：${_disease ?? '無明顯病徵'}',
        for (final turn in _turns) ...[
          if (turn.displayQuestion != null) '問：${turn.displayQuestion}',
          turn.answer,
          if (_sourcesFor(turn) case final sources when sources.isNotEmpty)
            '資料來源：\n${[for (final s in sources) '${s.label} ${s.url}'].join('\n')}',
        ],
        pesticideNotice,
      ].join('\n\n');

  Future<void> _copy(String text, String message) => copyWithSnackBar(context, text, message);

  // 除了畫面上的數據，再附上完整對話與最後一輪實際送出的 prompt，方便檢查模型看到什麼；
  // 複製與匯出的 report.txt 都是這段文字
  Future<String> _reportText() async {
    final lastPrompt = _turns.reversed
        .map((turn) => turn.prompt)
        .firstWhere((prompt) => prompt != null, orElse: () => null);
    return [
      ...await reportHeader(),
      ..._metrics.lines(),
      if (_turns.isNotEmpty) ...['', '【對話】', _conversationText()],
      if (lastPrompt != null) ...['', '【最後一輪 prompt】', lastPrompt],
    ].join('\n');
  }

  Future<void> _copyMetrics() async =>
      _copy(await _reportText(), '已複製測試數據');

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    final includePhoto = ref.read(effectiveParamsProvider).exportPhoto;
    String message;
    try {
      final now = DateTime.now();
      final dir = await ResultExporter.export(
        folderName: ResultExporter.folderName(now, _metrics.photoName),
        record: await _record(exportedAt: now, photoIncluded: includePhoto),
        report: await _reportText(),
        photoPath: includePhoto ? _photoPath : null,
      );
      // 公用目錄只顯示 Download/ 之後的部分，比較好找
      final path = dir.path;
      final i = path.indexOf('/Download/');
      message = '已匯出到 ${i >= 0 ? path.substring(i + 1) : path}';
    } catch (e) {
      message = '匯出失敗：$e';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // 續問的提示：偵測結果沿用當時；這次的語言模型和紀錄裡的不同時一併標出，回答的差異才知道從哪來
  Widget _buildResumeNote(DateTime time) {
    final colors = Theme.of(context).colorScheme;
    final model = ref.watch(effectiveParamsProvider).llmModel;
    final changed = _resumedModel != null && _resumedModel != model.fileName;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        [
          '接續 ${formatHistoryTime(time)} 的紀錄，偵測結果與下方的問答都是當時的。',
          if (changed) '當時的回答用 $_resumedModel，這次用 ${model.fileName}。',
        ].join(''),
        style: TextStyle(fontSize: 12, color: colors.onTertiaryContainer),
      ),
    );
  }

  Widget _buildDevCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.developer_mode, size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '測試數據（開發者模式）',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                // 辨識完才有東西可以匯出；生成中匯出會少掉最後一輪
                IconButton(
                  icon: const Icon(Icons.save_alt, size: 20),
                  tooltip: '匯出本次結果',
                  onPressed: _isDetecting || _isGeneratingLlm ? null : _export,
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 20),
                  tooltip: '複製測試數據',
                  onPressed: _copyMetrics,
                ),
              ],
            ),
            SelectableText(
              _metrics.lines().join('\n'),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 每個 token 都 setState 會讓 MarkdownBody 反覆重新排版，改成最多每 80 ms 更新一次畫面
  void _onToken(String token) {
    _pendingTokens.write(token);
    _tokenFlush ??= Timer(const Duration(milliseconds: 80), _flushTokens);
  }

  void _flushTokens() {
    _tokenFlush?.cancel();
    _tokenFlush = null;
    if (_pendingTokens.isEmpty) return;
    // 先清空：生成失敗後才到的 token 不能混進下一輪的回答
    final pending = _pendingTokens.toString();
    _pendingTokens.clear();
    if (!mounted || _turns.isEmpty || !_turns.last.generating) return;
    setState(() => _turns.last.answer += pending);
  }

  /// 這一輪回答用到的切片出處；生成中、失敗或沒有呼叫模型時不列
  List<KnowledgeSource> _sourcesFor(ChatTurn turn) {
    final slices = turn.rag?.result?.slices;
    if (_sources == null || slices == null || !turn.fromModel || turn.generating || turn.failed) {
      return const [];
    }
    return _sources!.forSlices(slices);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('本地推論')),
      body: _photo == null
          ? Center(
              child: _isDetecting
                  ? const CircularProgressIndicator()
                  : Text(widget.historyId != null ? _detectionError ?? '無法讀取這筆紀錄' : '無法讀取這張照片'),
            )
          : LayoutBuilder(
              builder: (context, box) =>
                  box.maxWidth >= twoPaneBreakpoint ? _buildTwoPane() : _buildSingleColumn(),
            ),
    );
  }

  // 手機與窄視窗：照片、辨識結果、問答由上往下一欄捲動（0.11 以前的版面）
  Widget _buildSingleColumn() => ContentWidth(
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              ..._buildDetectionSection(),
              // 沒有病徵時不呼叫 LLM，第一輪是固定建議，也要顯示
              if (_turns.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: _buildQaPanel(withInput: true),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      );

  // 平板（寬度 840 dp 以上，0.12.0）：左欄照片、辨識結果與測試數據，右欄問答；
  // 右欄自己捲動，輸入區固定在右欄底部。輸入框的內容與生成狀態都在這個 State，寬度跨過門檻重排時不會不見
  Widget _buildTwoPane() {
    final colors = Theme.of(context).colorScheme;
    return ContentWidth(
      maxWidth: twoPaneMaxWidth,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: SingleChildScrollView(
              child: Column(children: [..._buildDetectionSection(), const SizedBox(height: 20)]),
            ),
          ),
          Expanded(
            flex: 6,
            child: _turns.isEmpty
                ? const SizedBox.shrink()
                : Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(0, 16, 16, 12),
                          child: _buildQaPanel(withInput: false),
                        ),
                      ),
                      if (!_isGeneratingLlm)
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          margin: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            border: Border(top: BorderSide(color: colors.outlineVariant)),
                          ),
                          child: _buildInputArea(),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // 照片與偵測框、辨識結果、開發者模式的測試數據
  List<Widget> _buildDetectionSection() {
    final diseaseName = _disease ?? '無明顯病徵';
    return [
      PhotoWithBoxes(
        // 直接畫解碼好的 ui.Image，不再用 Image.file 把原圖再解一次
        image: RawImage(image: _photo, fit: BoxFit.fill),
        aspectRatio: _photo!.width / _photo!.height,
        detections: _realResults,
        busy: _isDetecting,
      ),
      // --- YOLO 檢測結果 ---
      Card(
        margin: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        child: _isDetecting
            ? const ListTile(
                title: Text(
                  '辨識中…',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              )
            : _detectionError != null
            ? ListTile(
                title: const Text(
                  '辨識失敗',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(_detectionError!),
              )
            : ListTile(
                title: Text(
                  '最高信心度病徵：$diseaseName',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '信心度：${_realResults.isNotEmpty ? (_realResults.first.score * 100).toStringAsFixed(1) : 0}%',
                ),
              ),
      ),
      if (ref.watch(developerModeProvider)) _buildDevCard(),
    ];
  }

  // 「分析與建議」：標題、免責聲明、續問提示與問答串；withInput 時把卡片與輸入框接在最後（單欄版面）
  Widget _buildQaPanel({required bool withInput}) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Row(
            children: [
              Icon(
                Icons.smart_toy_outlined,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                "分析與建議",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              if (_isGeneratingLlm) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
              ],
              const Spacer(),
              if (!_isGeneratingLlm)
                IconButton(
                  icon: Icon(
                    Icons.copy,
                    size: 20,
                    color: colors.primary,
                  ),
                  tooltip: '複製對話',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      _copy(_conversationText(), '已複製對話'),
                ),
            ],
          ),
          const Divider(height: 20),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '防治建議由離線 AI 依知識切片整理，可能有誤；$pesticideNotice',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),

          if (_resumedTime case final time?) _buildResumeNote(time),

          // 問答串：自動建議在前，追問依序接在後面；續問時紀錄裡的問答在前，分隔線之後是這次的
          for (final (i, turn) in _turns.indexed) ...[
            if (i == _resumedTurns && i > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('以下是這次的追問', style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
              ),
            ChatTurnView(
              turn: turn,
              sources: _sourcesFor(turn),
              onCopyUrl: (url) => _copy(url, '已複製網址'),
            ),
          ],
            // 選項互動區塊
            if (withInput && !_isGeneratingLlm) ...[
              const Divider(),
              _buildInputArea(),
            ],
          ],
        ),
      ),
    );
  }

  // 快捷卡片與輸入框
  Widget _buildInputArea() {
    final colors = Theme.of(context).colorScheme;
    final developerMode = ref.watch(developerModeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
      const Text(
        "💡 點選下方主題，或直接輸入問題繼續諮詢：",
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      const SizedBox(height: 10),

      // 快捷卡片的主題對齊知識庫切片（病徵、防治與用藥時機、用藥禁忌、預防）；
      // 知識庫只有少數病蟲害有非化學的做法，所以不再提供「有機處置」
      Wrap(
        spacing: 8.0,
        runSpacing: 8.0,
        children: (_disease == null
                ? RagTopic.healthyChips
                : RagTopic.diseaseChips)
            .map((topic) {
          return ActionChip(
            avatar: Icon(Icons.auto_awesome, size: 16, color: colors.primary),
            label: Text(topic.label),
            side: BorderSide(color: colors.outline),
            onPressed: () => _followUp(topic.label, topic: topic),
          );
        }).toList(),
      ),
      const SizedBox(height: 12),

      // 2. 下方訊息輸入框 + 送出按鈕
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _followUpController,
              decoration: InputDecoration(
                // 範例要選知識庫查得到的：沒有病徵時查不到切片會被拒答
                hintText: _disease == null
                    ? "請輸入您的問題（例如：樹勢衰弱要怎麼恢復？）"
                    : "請輸入您的問題（例如：多久要噴一次藥？）",
                hintStyle: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                filled: true,
                fillColor: colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: colors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: colors.primary, width: 1.5),
                ),
              ),
              onSubmitted: _followUp,
            ),
          ),
          const SizedBox(width: 8),
          if (developerMode)
            ProbeMenu(classLabel: _diseaseClass, onSelected: _followUp),
          IconButton.filled(
            icon: const Icon(Icons.send_rounded, size: 20),
            tooltip: '送出',
            onPressed: () =>
                _followUp(_followUpController.text),
          ),
        ],
      ),
      ],
    );
  }
}
