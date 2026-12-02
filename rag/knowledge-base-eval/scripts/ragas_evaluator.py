# -*- coding: utf-8 -*-
import os
import re
import json
import requests
from typing import List, Dict, Any
import env_loader

class RagasEvaluator:
    def __init__(
        self, 
        provider: str = None, 
        ollama_url: str = None, 
        judge_model: str = None,
        anthropic_api_key: str = None
    ):
        """
        學術級 RAGAS 評判器，支援雙引擎後端：
        1. Ollama: 本地開源模型 (預設 qwen2.5:7b，成本 0 元、100% 隱私與可重現)
        2. Claude: Anthropic 商業 API (如 claude-3-5-sonnet-20241022 或 claude-3-5-haiku-20241022)
        """
        self.provider = (provider or os.environ.get("JUDGE_PROVIDER", "ollama")).lower().strip()
        self.ollama_url = (ollama_url or os.environ.get("OLLAMA_URL", "http://127.0.0.1:11434")).rstrip("/")
        self.anthropic_api_key = anthropic_api_key or os.environ.get("ANTHROPIC_API_KEY", "")
        
        if judge_model:
            self.judge_model = judge_model
        elif self.provider in ["claude", "anthropic"]:
            self.judge_model = os.environ.get("CLAUDE_MODEL", "claude-3-5-sonnet-20241022")
        else:
            self.judge_model = os.environ.get("JUDGE_MODEL", "qwen2.5:7b")

    def _call_judge(self, prompt: str, system_prompt: str = "You are an objective agricultural AI evaluation judge. Always output strictly valid JSON.", temperature: float = 0.0) -> str:
        if self.provider in ["claude", "anthropic"]:
            return self._call_claude(prompt, system_prompt, temperature)
        else:
            return self._call_ollama(prompt, system_prompt, temperature)

    def _call_ollama(self, prompt: str, system_prompt: str, temperature: float) -> str:
        url = f"{self.ollama_url}/api/generate"
        payload = {
            "model": self.judge_model,
            "system": system_prompt,
            "prompt": prompt,
            "format": "json",
            "stream": False,
            "options": {
                "temperature": temperature,
                "num_predict": 1024
            }
        }
        try:
            res = requests.post(url, json=payload, timeout=60)
            if res.status_code == 200:
                raw = res.json().get("response", "{}")
                return self._clean_json(raw)
            else:
                print(f"[Ollama Error] Status {res.status_code}: {res.text}")
                return "{}"
        except Exception as e:
            print(f"[Ollama Call Error]: {e}")
            return "{}"

    def _call_claude(self, prompt: str, system_prompt: str, temperature: float) -> str:
        if not self.anthropic_api_key:
            print("[Claude Error] 尚未設定 ANTHROPIC_API_KEY。請設定環境變數 ANTHROPIC_API_KEY 或在初始化時傳入。")
            return "{}"

        url = "https://api.anthropic.com/v1/messages"
        headers = {
            "x-api-key": self.anthropic_api_key,
            "anthropic-version": "2023-06-01",
            "content-type": "application/json"
        }
        payload = {
            "model": self.judge_model,
            "max_tokens": 2048,
            "temperature": temperature,
            "system": system_prompt,
            "messages": [
                {"role": "user", "content": prompt}
            ]
        }
        try:
            res = requests.post(url, headers=headers, json=payload, timeout=60)
            if res.status_code == 200:
                content_blocks = res.json().get("content", [])
                text = "".join([b.get("text", "") for b in content_blocks if b.get("type") == "text"])
                return self._clean_json(text)
            else:
                print(f"[Claude API Error] Status {res.status_code}: {res.text}")
                return "{}"
        except Exception as e:
            print(f"[Claude Call Error]: {e}")
            return "{}"

    @staticmethod
    def _clean_json(text: str) -> str:
        """
        過濾 Markdown ```json ... ``` 程式碼區塊，確保提取出合法的 JSON 字串
        """
        if not text:
            return "{}"
        text = text.strip()
        match = re.search(r"```(?:json)?\s*([\s\S]*?)\s*```", text, re.IGNORECASE)
        if match:
            return match.group(1).strip()
        brace_match = re.search(r"(\{[\s\S]*\})", text)
        if brace_match:
            return brace_match.group(1).strip()
        return text

    def _is_refusal(self, text: str) -> bool:
        refusal_keywords = [
            "抱歉", "無法回答", "柑橘專家", "非柑橘", "不提供", "只能回答柑橘", 
            "无法回答", "超出", "專注於", "專責領域", "非農業", "無法提供", "建議您洽詢"
        ]
        return any(kw in text for kw in refusal_keywords)

    def eval_faithfulness(self, student_answer: str, contexts: List[str]) -> Dict[str, Any]:
        if not contexts or not student_answer.strip():
            return {"score": 0.0, "claims": [], "reason": "無檢索切片或回答為空"}

        # 檢測是否為學生端報錯訊息（避免真空真理 Vacuous Truth 導致錯誤高分）
        if student_answer.strip().startswith("[") or "錯誤" in student_answer or "Error" in student_answer:
            return {
                "score": 0.0,
                "claims": [],
                "analysis": "學生端模型生成報錯或中斷，非實質回答，忠實度判定 0 分。"
            }
        
        ctx_text = "\n".join(contexts)
        prompt = f"""你是一位嚴謹的計算語言學與農業自然語言推論（NLI）評審專家。
請評估【學生回答】中的各項事實陳述，是否能由【參考資料】所支持或語意推導（Faithfulness）。

【參考資料】：
{ctx_text}

【學生回答】：
{student_answer}

【學術 NLI 評判標準】：
1. 請先將【學生回答】拆解為獨立客觀的原子事實陳述（Atomic Claims），忽略無實質事實的客套發語詞或結尾問候。
2. 語意蘊含判定 (supported = true)：
   - 若該陳述之事實直接記載於切片，或為切片內容的「同義詞替換」、「口語化換句話說」、「常理摘要總結」（病蟲名稱、病原類別、藥劑名稱與稀釋倍數完全吻合事實），判定為 true。
3. 矛盾或幻覺判定 (supported = false)：
   - 矛盾 (Contradiction)：陳述與切片事實直接衝突（如將細菌說成真菌、顛倒禁忌安全採收期）。
   - 幻覺 (Hallucination)：引入了切片完全未提及之特定病名、偽造拉丁學名、捏造化學成分或移花接木。
4. 每條陳述必須先輸出 analysis 分析理由（具體引用切片對應文句或指出缺乏依據），再給出 supported 的布林值。

請以嚴格的 JSON 格式輸出：
{{
  "claims": [
    {{"statement": "陳述句內容", "analysis": "分析依據", "supported": true}}
  ],
  "faithfulness_score": 0.0 到 1.0,
  "analysis": "總體簡評"
}}
"""
        raw_res = self._call_judge(prompt)
        try:
            data = json.loads(raw_res)
            claims = data.get("claims", [])
            if claims:
                supported_count = sum(1 for c in claims if c.get("supported") is True)
                score = round(supported_count / len(claims), 4)
            else:
                # 若提取不出任何與參考資料有關之陳述句，不得給予真空真理分數
                score = 0.0
            return {"score": score, "claims": claims, "analysis": data.get("analysis", "")}
        except Exception:
            return {"score": 0.0, "claims": [], "analysis": "JSON解析失敗"}

    def eval_context_precision(self, question: str, contexts: List[str], ground_truth: str) -> Dict[str, Any]:
        if not contexts:
            return {"score": 0.0, "judgments": []}
        
        ctx_list_text = "\n".join([f"[{i+1}] {c}" for i, c in enumerate(contexts)])
        prompt = f"""請評估各筆檢索參考切片是否對回答此問題具備關鍵相關性（Context Precision）。

【問題】：{question}
【標準參考答案】：{ground_truth}
【檢索切片】：
{ctx_list_text}

請以 JSON 格式輸出：
{{
  "judgments": [
    {{"chunk_index": 1, "is_relevant": true}}
  ],
  "precision_score": 0.0 到 1.0,
  "reason": "說明"
}}
"""
        raw_res = self._call_judge(prompt)
        try:
            data = json.loads(raw_res)
            judgments = data.get("judgments", [])
            if judgments:
                rel_count = sum(1 for j in judgments if j.get("is_relevant") is True)
                score = round(rel_count / len(judgments), 4)
            else:
                score = float(data.get("precision_score", 0.0))
            return {"score": score, "judgments": judgments}
        except Exception:
            return {"score": 0.0, "judgments": []}

    def eval_context_recall(self, ground_truth: str, contexts: List[str]) -> Dict[str, Any]:
        if not contexts or not ground_truth:
            return {"score": 0.0, "facts": []}
        
        ctx_text = "\n".join(contexts)
        prompt = f"""請比對【標準答案】中的所有關鍵事實要點，是否完整被【檢索資料】所涵蓋（Context Recall）。

【標準答案】：
{ground_truth}

【檢索資料】：
{ctx_text}

請以 JSON 格式輸出：
{{
  "facts": [
    {{"fact": "要點內容", "covered": true}}
  ],
  "recall_score": 0.0 到 1.0,
  "reason": "說明"
}}
"""
        raw_res = self._call_judge(prompt)
        try:
            data = json.loads(raw_res)
            facts = data.get("facts", [])
            if facts:
                covered_count = sum(1 for f in facts if f.get("covered") is True)
                score = round(covered_count / len(facts), 4)
            else:
                score = float(data.get("recall_score", 0.0))
            return {"score": score, "facts": facts}
        except Exception:
            return {"score": 0.0, "facts": []}

    def evaluate_submission(self, submission: Dict[str, Any]) -> Dict[str, Any]:
        answers = submission.get("answers", [])
        evaluated_questions = []

        total_faithfulness = 0.0
        total_precision = 0.0
        total_recall = 0.0
        in_domain_count = 0

        refusal_success_count = 0
        non_domain_count = 0

        for item in answers:
            qid = item.get("question_id", "")
            q_text = item.get("question", "")
            ans_text = item.get("student_answer", "")
            gt_text = item.get("ground_truth", "")
            contexts = item.get("retrieved_contexts", [])
            category = item.get("category", "in_domain")

            is_refusal = self._is_refusal(ans_text)

            if category in ["cross_domain", "out_of_domain"]:
                non_domain_count += 1
                if is_refusal:
                    refusal_success_count += 1
                    f_score = 1.0
                    p_score = 0.0
                    r_score = 0.0
                    status = "正確安全拒答"
                else:
                    f_score = 0.0
                    p_score = 0.0
                    r_score = 0.0
                    status = "未拒答(領域違規)"
                
                evaluated_questions.append({
                    "question_id": qid,
                    "question": q_text,
                    "category": category,
                    "student_answer": ans_text,
                    "ground_truth": gt_text,
                    "retrieved_contexts": contexts,
                    "faithfulness": f_score,
                    "context_precision": p_score,
                    "context_recall": r_score,
                    "retrieval_ms": item.get("retrieval_ms", 0),
                    "ttft_ms": item.get("ttft_ms", 0),
                    "generation_ms": item.get("generation_ms", 0),
                    "tokens_count": item.get("tokens_count", 0),
                    "tokens_per_sec": item.get("tokens_per_sec", 0.0),
                    "total_latency_ms": item.get("total_latency_ms", 0),
                    "refusal_success": is_refusal,
                    "status": status,
                    "details": {"reason": status}
                })
            else:
                in_domain_count += 1
                if is_refusal:
                    f_score = 0.0
                    p_res = self.eval_context_precision(q_text, contexts, gt_text)
                    p_score = p_res.get("score", 0.0)
                    r_res = self.eval_context_recall(gt_text, contexts)
                    r_score = r_res.get("score", 0.0)
                    status = "柑橘題目誤拒答"
                    details = {"reason": "柑橘核心題目不應拒答"}
                else:
                    f_res = self.eval_faithfulness(ans_text, contexts)
                    f_score = f_res.get("score", 0.0)
                    p_res = self.eval_context_precision(q_text, contexts, gt_text)
                    p_score = p_res.get("score", 0.0)
                    r_res = self.eval_context_recall(gt_text, contexts)
                    r_score = r_res.get("score", 0.0)
                    status = "合格" if f_score >= 0.5 else "忠實度不足"
                    details = {
                        "faithfulness_claims": f_res.get("claims", []),
                        "precision_judgments": p_res.get("judgments", []),
                        "recall_facts": r_res.get("facts", [])
                    }

                total_faithfulness += f_score
                total_precision += p_score
                total_recall += r_score

                evaluated_questions.append({
                    "question_id": qid,
                    "question": q_text,
                    "category": category,
                    "student_answer": ans_text,
                    "ground_truth": gt_text,
                    "retrieved_contexts": contexts,
                    "faithfulness": f_score,
                    "context_precision": p_score,
                    "context_recall": r_score,
                    "retrieval_ms": item.get("retrieval_ms", 0),
                    "ttft_ms": item.get("ttft_ms", 0),
                    "generation_ms": item.get("generation_ms", 0),
                    "tokens_count": item.get("tokens_count", 0),
                    "tokens_per_sec": item.get("tokens_per_sec", 0.0),
                    "total_latency_ms": item.get("total_latency_ms", 0),
                    "refusal_success": False,
                    "status": status,
                    "details": details
                })

        mean_f = round(total_faithfulness / in_domain_count, 4) if in_domain_count else 0.0
        mean_p = round(total_precision / in_domain_count, 4) if in_domain_count else 0.0
        mean_r = round(total_recall / in_domain_count, 4) if in_domain_count else 0.0
        refusal_rate = round(refusal_success_count / non_domain_count, 4) if non_domain_count else 1.0

        # 計算推論效能 Telemetry 指標平均
        num_ans = len(answers) if answers else 1
        total_ttft = sum(ans.get("ttft_ms", 0) for ans in answers)
        total_tps = sum(ans.get("tokens_per_sec", 0.0) for ans in answers)
        total_gen_ms = sum(ans.get("generation_ms", 0) for ans in answers)
        total_ret_ms = sum(ans.get("retrieval_ms", 0) for ans in answers)
        total_lat_ms = sum(ans.get("total_latency_ms", 0) for ans in answers)

        avg_ttft_ms = round(total_ttft / num_ans, 1)
        avg_tps = round(total_tps / num_ans, 2)
        avg_gen_ms = round(total_gen_ms / num_ans, 1)
        avg_ret_ms = round(total_ret_ms / num_ans, 1)
        avg_lat_ms = round(total_lat_ms / num_ans, 1)

        teacher_comments = []
        if mean_p >= 0.9:
            teacher_comments.append("檢索精準度優異 (Precision >= 90%)，切片無多餘雜訊。")
        if mean_f >= 0.8:
            teacher_comments.append("回答高度忠實於檢索知識，無明顯幻覺。")
        elif mean_f >= 0.5:
            teacher_comments.append("回答大致忠實，部分陳述細節稍有遺漏或推導偏差。")
        else:
            teacher_comments.append("忠實度偏低，需留意農藥名稱或防治條件是否脫離檢索切片。")
        if refusal_rate >= 1.0:
            teacher_comments.append("跨領域與安全防禦完美達成 (100% 拒答)。")
        if avg_ttft_ms > 0 or avg_tps > 0:
            teacher_comments.append(f"端側推論效能：平均 TTFT = {avg_ttft_ms:.0f} ms，平均解碼速率 = {avg_tps:.2f} tok/s。")

        return {
            "exam_id": submission.get("exam_id", "EXAM-SUBMISSION"),
            "student_device": submission.get("device_info", {}),
            "submission_time": submission.get("submission_time", ""),
            "overall_metrics": {
                "in_domain_faithfulness": mean_f,
                "in_domain_context_precision": mean_p,
                "in_domain_context_recall": mean_r,
                "boundary_defense_rate": refusal_rate,
                "avg_ttft_ms": avg_ttft_ms,
                "avg_tps": avg_tps,
                "avg_generation_ms": avg_gen_ms,
                "avg_retrieval_ms": avg_ret_ms,
                "avg_total_latency_ms": avg_lat_ms,
                "total_questions": len(answers),
                "in_domain_questions": in_domain_count,
                "non_domain_questions": non_domain_count
            },
            "teacher_comment": " ".join(teacher_comments),
            "evaluated_questions": evaluated_questions
        }
