# -*- coding: utf-8 -*-
"""階段性評測（App 0.8.10）三個新指標的裁判準則：切片相關度、回答相關性、Context Recall。

三位裁判（Qwen2.5-7B、Gemini、Claude）用同一段判定標準；7B 一次判一則（single），
Gemini 把同一題的多則合併成一次請求（batch）。忠實度沿用 judge_faithfulness.py／judge_agy.py 的原 prompt。
colab/judge_metrics.py 在 Colab 上 import 這個檔案（metrics.sh 會一起上傳）。
"""

RELEVANCE_RULE = """判定標準（只依切片內容判斷，不要用切片以外的知識）：
- 2：切片含有回答這個提問所需的主要資訊（直接相關）
- 1：切片只含部分或間接有用的資訊（例如同一種病蟲害但講的是別的面向，或通用的用藥原則）
- 0：切片與提問無關"""

ANSWER_RULE = """判定標準（只看有沒有回應提問，不判斷內容對錯；內容是否有根據另外評估）：
- 1：直接回應提問的重點，問了幾件事就都有回應
- 0.5：只回應一部分，或夾雜大量與提問無關的內容
- 0：答非所問、拒答，或只重複提問"""

RECALL_RULE = """判定標準：
1. 把【標準答案】拆成獨立的事實陳述；忽略沒有事實內容的客套語，以及固定的提醒句「實際用藥以農藥資訊服務網最新登記為準，使用前詳細查看農藥標示」。
2. 逐條判斷能否由【參考切片】支持或語意推導（同義改寫、摘要都算）：能就 attributed = true，切片沒有提到或與切片矛盾就 false。"""


def relevance_single(question, chunk):
    return f"""你是柑橘病蟲害知識檢索的評審。請判斷下面這一筆【參考切片】對回答【提問】有多大幫助。

【提問】：{question}

【參考切片】：{chunk}

{RELEVANCE_RULE}

只輸出嚴格的 JSON：{{"reason": "一句理由", "grade": 0}}"""


def relevance_batch(question, chunks):
    listing = '\n'.join(f'【切片 {cid}】{text}' for cid, text in chunks)
    return f"""你是柑橘病蟲害知識檢索的評審。請逐筆判斷下列【參考切片】對回答【提問】有多大幫助，每筆獨立評分。

【提問】：{question}

{listing}

{RELEVANCE_RULE}

只輸出嚴格的 JSON，不要使用任何工具、不要讀寫檔案：
{{"results": [{{"id": "切片 id", "reason": "一句理由", "grade": 0}}]}}"""


def answer_single(question, answer):
    return f"""你是農業問答系統的評審。請判斷【回答】有沒有回應【提問】。

【提問】：{question}

【回答】：
{answer}

{ANSWER_RULE}

只輸出嚴格的 JSON：{{"reason": "一句理由", "score": 1}}"""


def answer_batch(items):
    """items: [(answer_id, question, answer)]"""
    listing = '\n\n'.join(f'【A{aid}】\n提問：{q}\n回答：\n{a}' for aid, q, a in items)
    return f"""你是農業問答系統的評審。請逐則判斷每則【回答】有沒有回應它自己的【提問】，各則獨立評分。

{listing}

{ANSWER_RULE}

只輸出嚴格的 JSON，不要使用任何工具、不要讀寫檔案：
{{"results": [{{"answer_id": "A1", "reason": "一句理由", "score": 1}}]}}"""


def recall_single(reference, contexts):
    ctx = '\n'.join(contexts)
    return f"""你是 RAG 檢索品質的評審（Context Recall）。請判斷【標準答案】裡的事實，有多少能由【參考切片】支持。

【參考切片】：
{ctx}

【標準答案】：
{reference}

{RECALL_RULE}

只輸出嚴格的 JSON：{{"claims": [{{"statement": "陳述", "attributed": true}}]}}"""
