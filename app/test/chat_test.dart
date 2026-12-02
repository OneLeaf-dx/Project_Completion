import 'package:flutter_test/flutter_test.dart';

import 'package:oneleaf/chat.dart';

void main() {
  group('ChatPrompt', () {
    test('單輪：system 前綴後接問題，與 App 啟動時預算的前綴一致', () {
      final prompt = ChatPrompt.build(const [], '【提問】：潰瘍病該怎麼防治？');
      expect(prompt, startsWith(ChatPrompt.prefix));
      // 與 Qwen 的 chat template（也就是微調時）相同：內容後面直接接 <|im_end|>，沒有換行
      expect(
        prompt.substring(ChatPrompt.prefix.length),
        '【提問】：潰瘍病該怎麼防治？<|im_end|>\n<|im_start|>assistant\n',
      );
    });

    test('多輪：先前的問答依序接在 system 之後，追問的 prompt 以上一輪的 prompt 開頭', () {
      const first = (question: 'Q1', answer: 'A1');
      final round1 = ChatPrompt.build(const [], 'Q1');
      final round2 = ChatPrompt.build(const [first], 'Q2');
      expect(
        round2,
        '${ChatPrompt.prefix}Q1<|im_end|>\n<|im_start|>assistant\nA1<|im_end|>\n'
        '<|im_start|>user\nQ2<|im_end|>\n<|im_start|>assistant\n',
      );
      // 引擎以共同前綴重用 KV cache：上一輪的 prompt 加上生成的回答就是這一輪的開頭
      expect(round2, startsWith('${round1}A1'));
    });

    test('Gemma 4：與官方 chat template 相同（開頭 <bos> 由原生端斷詞時加上），多輪同樣以上一輪的 prompt 開頭', () {
      const first = (question: 'Q1', answer: 'A1');
      final round1 = ChatPrompt.build(const [], 'Q1', format: ChatFormat.gemma4);
      final round2 = ChatPrompt.build(const [first], 'Q2', format: ChatFormat.gemma4);
      // google/gemma-4-E2B-it 的 apply_chat_template（system／user／assistant／user，add_generation_prompt）去掉 <bos>
      expect(
        round2,
        '<|turn>system\n${ChatPrompt.system}<turn|>\n<|turn>user\nQ1<turn|>\n<|turn>model\n'
        'A1<turn|>\n<|turn>user\nQ2<turn|>\n<|turn>model\n',
      );
      expect(round1, startsWith(ChatPrompt.prefixFor(ChatFormat.gemma4)));
      expect(round2, startsWith('${round1}A1'));
      expect(cleanAnswer('建議如下<turn|>'), '建議如下');
    });

    test('超過預算時保留第一輪與最近的問答，從第二輪開始捨棄', () async {
      final history = [
        for (int i = 1; i <= 4; i++) (question: 'Q$i', answer: 'A$i' * 50),
      ];
      // 以字數當 token 數；預算只夠放兩輪
      final budget = ChatPrompt.build(history.sublist(0, 2), 'Q5').length;
      final fitted = await ChatPrompt.fit(
        history,
        'Q5',
        (prompt) async => prompt.length,
        budget: budget,
      );
      expect(fitted.turns, 2);
      expect(fitted.prompt, contains('Q1<|im_end|>'));
      expect(fitted.prompt, isNot(contains('Q2<|im_end|>')));
      expect(fitted.prompt, isNot(contains('Q3<|im_end|>')));
      expect(fitted.prompt, contains('Q4<|im_end|>'));
    });

    test('預算內時全部保留', () async {
      final fitted = await ChatPrompt.fit(
        const [(question: 'Q1', answer: 'A1')],
        'Q2',
        (prompt) async => 10,
        budget: ChatPrompt.promptBudget(const LlmParams().maxAnswerTokens),
      );
      expect(const LlmParams().maxAnswerTokens, 400);
      expect(fitted.turns, 1);
      expect(ChatPrompt.promptBudget(300), 2048 - 300 - 48);
    });
  });

  group('回答整理', () {
    test('去掉特殊 token，重複時截在重複開始前', () {
      expect(cleanAnswer(' 建議如下<|im_end|>'), '建議如下');
      expect(
        cleanAnswer('病因說明。噴藥噴藥噴藥噴藥噴藥'),
        '病因說明。...\n（內容包含重複資訊，已自動優化顯示）',
      );
    });

    test('碰到長度上限時截到最後一個完整句子', () {
      expect(trimToLastSentence('第一句。第二句。第三句寫到一半'), '第一句。第二句。');
      expect(trimToLastSentence('1. 清園\n2. 噴藥\n3. 高溫多雨期，則可'), '1. 清園\n2. 噴藥');
      // 截斷處是沒寫完的小標題時一併拿掉（0.8.2 實測薊馬的回答結尾留下「2. 遮擋：」）
      expect(
        trimToLastSentence('1. 病徵：嫩葉出現條斑。\n   - 防治：懸掛黏蟲紙監測。\n\n2. 遮擋：\n   - 在春'),
        '1. 病徵：嫩葉出現條斑。\n   - 防治：懸掛黏蟲紙監測。',
      );
      expect(
        trimToLastSentence('潰瘍病由細菌引起，病斑呈火山口狀。\n\n### 防治\n1. **加強巡園：**\n2.\n   - 春'),
        '潰瘍病由細菌引起，病斑呈火山口狀。',
      );
      // 斷點在前半段時保留原文，避免砍掉大半內容
      expect(trimToLastSentence('短。後面是一大段沒有句號的長句子一直寫下去'), '短。後面是一大段沒有句號的長句子一直寫下去');
    });
  });

  group('LlmRunStats', () {
    test('解碼速度不含首字延遲', () {
      const stats = LlmRunStats(
        tokens: 51,
        firstTokenMs: 1000,
        lastTokenMs: 6000,
        totalMs: 6100,
      );
      expect(stats.decodeTokensPerSecond, 10.0);
      expect(stats.summary, '首字 1000 ms · 51 tokens · 總計 6100 ms · 10.0 tok/s');
    });

    test('沒有 token 時速度為空', () {
      const stats = LlmRunStats(
        tokens: 0,
        firstTokenMs: null,
        lastTokenMs: null,
        totalMs: 300,
      );
      expect(stats.decodeTokensPerSecond, isNull);
      expect(stats.summary, '首字 — ms · 0 tokens · 總計 300 ms · — tok/s');
    });

    test('prompt 長度、帶入的輪數與停止原因', () {
      const stats = LlmRunStats(
        tokens: 51,
        firstTokenMs: 1000,
        lastTokenMs: 6000,
        totalMs: 6100,
        promptTokens: 420,
        historyTurns: 2,
        stopReason: '模型結束',
      );
      expect(
        stats.summary,
        'prompt 420 tokens（含前 2 輪） · 首字 1000 ms · 51 tokens · 總計 6100 ms · '
        '10.0 tok/s · 停止：模型結束',
      );
    });

    test('llama.cpp 引擎另外回報沿用快取的 token 數', () {
      const stats = LlmRunStats(
        tokens: 51,
        firstTokenMs: 1000,
        lastTokenMs: 6000,
        totalMs: 6100,
        promptTokens: 620,
        reusedTokens: 430,
        historyTurns: 1,
        stopReason: '模型結束',
      );
      expect(
        stats.summary,
        'prompt 620 tokens（含前 1 輪，沿用快取 430） · 首字 1000 ms · 51 tokens · 總計 6100 ms · '
        '10.0 tok/s · 停止：模型結束',
      );
      expect(stats.toJson()['reusedTokens'], 430);
      expect(
        const LlmRunStats(tokens: 1, firstTokenMs: 5, lastTokenMs: 5, totalMs: 9, promptTokens: 300, reusedTokens: 0)
            .summary,
        startsWith('prompt 300 tokens（沿用快取 0） · '),
      );
    });

    test('由 fllama 回傳判斷停止原因', () {
      expect(LlmRunStats.stopReasonOf(null), isNull);
      expect(LlmRunStats.stopReasonOf({'stopped_limit': 1, 'stopped_eos': 0}), '長度上限');
      expect(LlmRunStats.stopReasonOf({'stopped_limit': 0, 'stopped_eos': 1}), '模型結束');
      expect(LlmRunStats.stopReasonOf({'stopped_word': true}), '停止詞');
      expect(LlmRunStats.stopReasonOf({'stopped_limit': 0}), '中斷');
    });
  });

  test('ChatTurn：生成中、失敗與護欄擋下的不放進對話紀錄', () {
    expect(ChatTurn(question: 'q', answer: 'a').usableAsHistory, isTrue);
    expect((ChatTurn(question: 'q', answer: 'a')..generating = true).usableAsHistory, isFalse);
    expect((ChatTurn(question: 'q', answer: '錯誤')..failed = true).usableAsHistory, isFalse);
    expect(ChatTurn(question: 'q').usableAsHistory, isFalse);
    expect(
      ChatTurn(question: 'q', answer: '抱歉', fromModel: false, keepInHistory: false).usableAsHistory,
      isFalse,
    );
    // 沒有病徵時的固定建議要留在紀錄裡，追問時模型才知道前面說了什麼
    expect(ChatTurn(question: 'q', answer: '固定建議', fromModel: false).usableAsHistory, isTrue);
  });

  test('ChatTurn 匯出時記下實際使用的引擎與模型', () {
    final turn = ChatTurn(question: 'q', answer: 'a')
      ..runtime = 'llamaCpp'
      ..model = 'citrus-slm-v5-q4_k_m.gguf';
    final json = turn.toJson();
    expect(json['runtime'], 'llamaCpp');
    expect(json['model'], 'citrus-slm-v5-q4_k_m.gguf');
    // 沒有呼叫 LLM 的輪次（固定建議、護欄）沒有引擎
    expect(ChatTurn(question: 'q', answer: '固定建議', fromModel: false).toJson()['runtime'], isNull);
  });

  test('system prompt 與 citrus-slm v5 微調時一字不差（build_sft_v5_dataset.py 的 SYSTEM_PROMPT）', () {
    expect(
      ChatPrompt.system,
      '你是一位台灣柑橘果樹病蟲害專家。請嚴格依據所提供的【參考切片】回答問題，整理成流暢專業的建議。'
      '若切片中未記載某項資訊（如拉丁學名、特殊藥劑或安全採收期），請明確告知或僅陳述已知事實，嚴禁憑空猜測或自行捏造。'
      '若問題非柑橘作物或非農業領域，請禮貌拒答。',
    );
    expect(ChatPrompt.prefix, '<|im_start|>system\n${ChatPrompt.system}<|im_end|>\n<|im_start|>user\n');
  });

  group('藥名更正', () {
    const slice = '【椪柑/茂谷柑 柑橘黑點病 (診斷病徵與淚斑)】病徵:… 防治:80%鋅錳乃浦可濕性粉劑500倍（安全採收期40天）';

    test('切片寫的是鋅錳乃浦、回答寫成銅錳乃浦時改回來，並記錄改了什麼', () {
      final fixed = fixPesticideNames('建議噴 80% 銅錳乃浦可濕性粉劑 500 倍。', slice);
      expect(fixed.text, '建議噴 80% 鋅錳乃浦可濕性粉劑 500 倍。');
      expect(fixed.corrections, ['銅錳乃浦→鋅錳乃浦']);
    });

    test('切片沒有鋅錳乃浦，或切片本來就提到銅錳乃浦時不改（銅錳乃浦是另一種真實的藥）', () {
      expect(fixPesticideNames('銅錳乃浦', '沒有藥名的切片').corrections, isEmpty);
      expect(fixPesticideNames('銅錳乃浦', '$slice；另有銅錳乃浦').text, '銅錳乃浦');
      expect(fixPesticideNames('照切片寫的鋅錳乃浦', slice).corrections, isEmpty);
    });

    test('匯出時記下更正', () {
      final turn = ChatTurn(question: 'q', answer: 'a')..corrections = ['銅錳乃浦→鋅錳乃浦'];
      expect(turn.toJson()['corrections'], ['銅錳乃浦→鋅錳乃浦']);
    });
  });
}
