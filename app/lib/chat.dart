// ==========================================
// 對話：prompt 組裝、上下文預算、回答整理與速度統計
// ==========================================
// 與執行引擎無關的純邏輯，放在這裡方便單元測試

import 'rag.dart';

typedef ChatExchange = ({String question, String answer});

// 生成參數；開發者模式可調整，每一輪問答都記下當時用的值
class LlmParams {
  const LlmParams({
    this.temperature = 0.3,
    // Qwen2.5 官方建議 1.05。fllama 會把 prompt 的 token 也算進懲罰範圍，
    // 1.18 會讓模型避開問題裡的「潰瘍」，寫成「潰蕩」「溃疡」甚至亂碼（App 0.4 實測）
    this.repeatPenalty = 1.05,
    this.penaltyLastN = 64,
    // llama.cpp 在天璣 8300 約 25–30 tok/s，400 token 約 14–16 秒（首字時間不受影響）。
    // 0.8.2 實測 300 時，自動回答 3 次都被截斷，後半段的防治只剩一兩點
    this.maxAnswerTokens = 400,
  });

  final double temperature;
  final double repeatPenalty;
  final int penaltyLastN; // 重複懲罰只看最近幾個 token
  final int maxAnswerTokens;

  LlmParams copyWith({
    double? temperature,
    double? repeatPenalty,
    int? penaltyLastN,
    int? maxAnswerTokens,
  }) =>
      LlmParams(
        temperature: temperature ?? this.temperature,
        repeatPenalty: repeatPenalty ?? this.repeatPenalty,
        penaltyLastN: penaltyLastN ?? this.penaltyLastN,
        maxAnswerTokens: maxAnswerTokens ?? this.maxAnswerTokens,
      );

  Map<String, Object?> toJson() => {
        'temperature': temperature,
        'repeatPenalty': repeatPenalty,
        'penaltyLastN': penaltyLastN,
        'maxAnswerTokens': maxAnswerTokens,
      };

  // 缺少或型別不對的欄位用預設值，舊版或被改壞的設定檔也能讀
  factory LlmParams.fromJson(Object? json) {
    const d = LlmParams();
    if (json is! Map) return d;
    num? n(String key) => json[key] is num ? json[key] as num : null;
    return LlmParams(
      temperature: n('temperature')?.toDouble() ?? d.temperature,
      repeatPenalty: n('repeatPenalty')?.toDouble() ?? d.repeatPenalty,
      penaltyLastN: n('penaltyLastN')?.toInt() ?? d.penaltyLastN,
      maxAnswerTokens: n('maxAnswerTokens')?.toInt() ?? d.maxAnswerTokens,
    );
  }

  /// 與預設值不同的項目，例如「重複懲罰 1.18」；結果頁會顯示警告，避免拿錯的參數比數據
  List<String> changesFromDefault() {
    const d = LlmParams();
    return [
      if (temperature != d.temperature) '溫度 ${temperature.toStringAsFixed(2)}',
      if (repeatPenalty != d.repeatPenalty) '重複懲罰 ${repeatPenalty.toStringAsFixed(2)}',
      if (penaltyLastN != d.penaltyLastN) '懲罰範圍 $penaltyLastN',
      if (maxAnswerTokens != d.maxAnswerTokens) '回答上限 $maxAnswerTokens',
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is LlmParams &&
      other.temperature == temperature &&
      other.repeatPenalty == repeatPenalty &&
      other.penaltyLastN == penaltyLastN &&
      other.maxAnswerTokens == maxAnswerTokens;

  @override
  int get hashCode =>
      Object.hash(temperature, repeatPenalty, penaltyLastN, maxAnswerTokens);
}

/// 對話格式。Qwen 系列（citrus-slm v5～v6.1）用 ChatML；Gemma 4 候選用它自己的回合標記
/// （tools/sft 以 SFT_TEMPLATE=hf 訓練，system 與 user 的內容和 ChatML 版一字不差，見 tools/sft/runs/gemma）。
/// Gemma 開頭的 `<bos>` 不寫在字串裡，由原生端斷詞時依模型設定自動加上
enum ChatFormat {
  chatml('<|im_start|>system\n', '<|im_end|>\n', '<|im_start|>user\n', '<|im_start|>assistant\n'),
  gemma4('<|turn>system\n', '<turn|>\n', '<|turn>user\n', '<|turn>model\n');

  const ChatFormat(this.systemOpen, this.end, this.userOpen, this.modelOpen);

  final String systemOpen;
  final String end; // 每一段內容後面接的結束標記
  final String userOpen;
  final String modelOpen;
}

class ChatPrompt {
  // 與 citrus-slm v5 微調時的 system prompt 一字不差（citrus-ragas-eval 的 build_sft_v5_dataset.py，
  // 41 筆訓練資料都用這一段）。0.7 沿用 citrus-rag-mobile 的版本並另加回答規範，
  // 0.8 第一輪實測時微調模型常反問、照抄切片標題
  static const String system =
      '你是一位台灣柑橘果樹病蟲害專家。請嚴格依據所提供的【參考切片】回答問題，整理成流暢專業的建議。'
      '若切片中未記載某項資訊（如拉丁學名、特殊藥劑或安全採收期），請明確告知或僅陳述已知事實，嚴禁憑空猜測或自行捏造。'
      '若問題非柑橘作物或非農業領域，請禮貌拒答。';

  // 「<|im_start|>角色\n內容<|im_end|>\n」，內容與結束標記之間沒有換行（與訓練時相同）。
  // 在特殊 token 後的換行處切開，確保前綴單獨斷詞的結果與完整 prompt 的開頭一致；
  // App 啟動時先把這段算進 KV cache
  static String prefixFor(ChatFormat format) =>
      '${format.systemOpen}$system${format.end}${format.userOpen}';

  static final String prefix = prefixFor(ChatFormat.chatml);

  static const int contextSize = 2048;

  /// context 扣掉回答上限與餘裕，剩下的才能給 prompt
  static int promptBudget(int maxAnswerTokens) =>
      contextSize - maxAnswerTokens - 48;

  /// 多輪 prompt：先前的問答依序接在 system 之後。
  /// 兩個引擎都會重用與上次 prompt 相同的前綴（上一輪生成的回答也還在 KV cache 裡），
  /// 追問時只需計算新的那一句。
  static String build(
    List<ChatExchange> history,
    String question, {
    ChatFormat format = ChatFormat.chatml,
  }) {
    final sb = StringBuffer(prefixFor(format));
    for (final turn in history) {
      sb.write('${turn.question}${format.end}${format.modelOpen}'
          '${turn.answer}${format.end}${format.userOpen}');
    }
    sb.write('$question${format.end}${format.modelOpen}');
    return sb.toString();
  }

  /// 超過預算時保留第一輪（帶有辨識結果）與最近的問答，從第二輪開始捨棄。
  /// turns 是實際帶進 prompt 的先前問答數。
  static Future<({String prompt, int turns})> fit(
    List<ChatExchange> history,
    String question,
    Future<int> Function(String prompt) countTokens, {
    required int budget,
    ChatFormat format = ChatFormat.chatml,
  }) async {
    final kept = List.of(history);
    while (true) {
      final prompt = build(kept, question, format: format);
      if (kept.isEmpty || await countTokens(prompt) <= budget) {
        return (prompt: prompt, turns: kept.length);
      }
      kept.removeAt(kept.length > 1 ? 1 : 0);
    }
  }
}

/// 去掉殘留的特殊 token；模型陷入重複時截在重複開始前
String cleanAnswer(String raw) {
  var cleaned = raw
      .replaceAll('<|im_end|>', '')
      .replaceAll('<|im_start|>', '')
      .replaceAll('<turn|>', '')
      .replaceAll('<|turn>', '')
      .trim();
  final match = RegExp(r'(.{2,15})\1{3,}').firstMatch(cleaned);
  if (match != null) {
    cleaned = '${cleaned.substring(0, match.start)}...\n（內容包含重複資訊，已自動優化顯示）';
  }
  return cleaned;
}

/// 碰到長度上限的回答截在最後一個完整句子（或換行）；
/// 斷點落在前半段時寧可保留原文，避免砍掉大半內容
String trimToLastSentence(String text) {
  final end = text.lastIndexOf(RegExp(r'[。！？!?\n]'));
  if (end < text.length ~/ 2) return text;
  final lines = text.substring(0, end + 1).trimRight().split('\n');
  // 截斷處剛好是清單的小標題（例如「2. 遮擋：」「**防治：**」）時，底下的內容已經被截掉，小標題一併拿掉
  while (lines.length > 1 && _isDanglingHeader(lines.last)) {
    lines.removeLast();
  }
  return lines.join('\n').trimRight();
}

bool _isDanglingHeader(String line) {
  final t = line.trim().replaceAll(RegExp(r'[*\s]+$'), '');
  return t.isEmpty ||
      t.startsWith('#') || // Markdown 標題
      t.endsWith('：') ||
      t.endsWith(':') ||
      RegExp(r'^(\d+[.、)）]|[-*•])$').hasMatch(t); // 只有清單符號
}

/// 小模型把切片裡的藥名寫錯一個字的已知情形（寫錯的 → 切片裡的正確名稱）。
/// 2026-09-30 的實驗中，citrus-slm v5 會把「鋅錳乃浦」寫成「銅錳乃浦」；後者是另一種真實存在的藥，
/// 所以只在切片寫的是正確名稱、而且沒有提到寫錯的那個名稱時才更正
const Map<String, String> pesticideConfusions = {'銅錳乃浦': '鋅錳乃浦'};

/// 依這一輪送進 prompt 的切片更正回答裡寫錯的藥名；corrections 記錄改了什麼（匯出與開發者模式用）
({String text, List<String> corrections}) fixPesticideNames(String answer, String evidence) {
  var text = answer;
  final corrections = <String>[];
  for (final MapEntry(key: wrong, value: right) in pesticideConfusions.entries) {
    if (text.contains(wrong) && evidence.contains(right) && !evidence.contains(wrong)) {
      text = text.replaceAll(wrong, right);
      corrections.add('$wrong→$right');
    }
  }
  return (text: text, corrections: corrections);
}

// 一次生成的速度與停止原因，開發者模式顯示用
class LlmRunStats {
  const LlmRunStats({
    required this.tokens,
    required this.firstTokenMs,
    required this.lastTokenMs,
    required this.totalMs,
    this.promptTokens,
    this.reusedTokens,
    this.stopReason,
    this.historyTurns = 0,
  });

  final int tokens;
  final int? firstTokenMs; // 送出 prompt 到第一個 token（含 prompt 處理）
  final int? lastTokenMs;
  final int totalMs; // 送出 prompt 到 completion 回傳
  final int? promptTokens; // 整段 prompt 的 token 數（含重用快取的部分）
  final int? reusedTokens; // 沿用 KV cache、不必重算的部分（llama.cpp 引擎才有）
  final String? stopReason;
  final int historyTurns; // prompt 帶了幾輪先前的問答

  static const String stopByLimit = '長度上限';

  bool get hitLimit => stopReason == stopByLimit;

  /// 由 fllama completion 的回傳判斷停止原因（Android 回傳 0/1）；llama.cpp 引擎用同樣的文字
  static String? stopReasonOf(Map<Object?, dynamic>? result) {
    if (result == null) return null;
    bool flag(String key) => result[key] == 1 || result[key] == true;
    if (flag('stopped_limit')) return stopByLimit;
    if (flag('stopped_eos')) return '模型結束';
    if (flag('stopped_word')) return '停止詞';
    return '中斷';
  }

  // 解碼速度只算第一個 token 之後：串流 token 可能比 completion 回傳晚到，用最後一個 token 的時間計算
  double? get decodeTokensPerSecond {
    final first = firstTokenMs, last = lastTokenMs;
    if (first == null || last == null || tokens < 2 || last <= first) return null;
    return (tokens - 1) * 1000 / (last - first);
  }

  Map<String, Object?> toJson() => {
        'promptTokens': promptTokens,
        'reusedTokens': reusedTokens,
        'historyTurns': historyTurns,
        'firstTokenMs': firstTokenMs,
        'lastTokenMs': lastTokenMs,
        'totalMs': totalMs,
        'tokens': tokens,
        'decodeTokensPerSecond': decodeTokensPerSecond,
        'stopReason': stopReason,
      };

  String get summary {
    final tps = decodeTokensPerSecond;
    final notes = [
      if (historyTurns > 0) '含前 $historyTurns 輪',
      if (reusedTokens != null) '沿用快取 $reusedTokens',
    ];
    return [
      if (promptTokens != null)
        'prompt $promptTokens tokens${notes.isEmpty ? '' : '（${notes.join('，')}）'}',
      '首字 ${firstTokenMs ?? '—'} ms',
      '$tokens tokens',
      '總計 $totalMs ms',
      '${tps == null ? '—' : tps.toStringAsFixed(1)} tok/s',
      if (stopReason != null) '停止：$stopReason',
    ].join(' · ');
  }
}

// 一輪問答：自動產生的建議（不顯示問題）或使用者的追問
class ChatTurn {
  ChatTurn({
    required this.question,
    this.displayQuestion,
    this.answer = '',
    this.fromModel = true,
    this.note,
    this.keepInHistory = true,
  });

  /// 歷史紀錄讀回（toJson 的反向）：還原畫面與續問需要的欄位；速度與 prompt 留在 record.json。
  /// 給了 kb 時一併還原檢索紀錄（續問帶入上一輪、列出資料來源用）。
  /// 0.10.0 以前的紀錄沒有 keepInHistory：結果頁只有護欄攔下的問答不放進紀錄，它們一定有 note
  factory ChatTurn.fromRecord(Map<String, Object?> json, {KnowledgeBase? kb}) => ChatTurn(
        question: json['question'] as String? ?? '',
        displayQuestion: json['displayQuestion'] as String?,
        answer: json['answer'] as String? ?? '',
        fromModel: json['fromModel'] as bool? ?? true,
        note: json['note'] as String?,
        keepInHistory: json['keepInHistory'] as bool? ?? json['note'] == null,
      )
        ..rag = kb != null && json['rag'] is Map<String, Object?>
            ? RagTrace.fromRecord(json['rag'] as Map<String, Object?>, kb)
            : null
        ..failed = json['failed'] as bool? ?? false
        ..trimmed = json['trimmed'] as bool? ?? false
        ..corrections = [...?(json['corrections'] as List?)?.cast<String>()]
        ..engineWaitMs = json['engineWaitMs'] as int?
        ..runtime = json['runtime'] as String?
        ..model = json['model'] as String?;

  final String question; // 送給模型的 user 訊息（開啟 RAG 時含切片）
  final String? displayQuestion; // 畫面上顯示的問題；自動建議為 null
  String answer;
  final bool fromModel; // false：沒有病徵時的固定建議，或被護欄攔下的固定回覆
  final String? note; // 沒有呼叫 LLM 的原因，開發者模式顯示
  final bool keepInHistory; // 護欄攔下的問答不放進之後的對話紀錄
  bool generating = false;
  bool failed = false; // 載入或生成失敗，answer 是錯誤訊息
  bool trimmed = false; // 碰到長度上限，已截到最後一個完整句子
  List<String> corrections = const []; // 依切片更正的藥名，例如「銅錳乃浦→鋅錳乃浦」
  int? engineWaitMs;
  String? runtime; // 實際使用的引擎（LlmRuntime.name，例如 llamaCpp）
  String? model; // 模型檔名
  LlmRunStats? stats;
  LlmParams? params; // 這一輪用的生成參數
  RagTrace? rag; // 這一輪的檢索紀錄
  String? prompt; // 實際送出的完整 prompt

  /// 能不能放進下一輪 prompt 當作對話紀錄
  bool get usableAsHistory =>
      keepInHistory && !generating && !failed && answer.isNotEmpty;

  ChatExchange get exchange => (question: question, answer: answer);

  Map<String, Object?> toJson() => {
        'question': question,
        'displayQuestion': displayQuestion,
        'answer': answer,
        'fromModel': fromModel,
        'note': note,
        'keepInHistory': keepInHistory,
        'failed': failed,
        'trimmed': trimmed,
        'corrections': corrections,
        'engineWaitMs': engineWaitMs,
        'runtime': runtime,
        'model': model,
        'stats': stats?.toJson(),
        'params': params?.toJson(),
        'rag': rag?.toJson(),
        'prompt': prompt,
      };
}
