# -*- coding: utf-8 -*-
"""
柑橘病蟲害 40 題考卷：電腦端 (PC) vs. 手機端 (Mobile) 跨平台對照評測腳本
==============================================================================
評測配置:
- 測試模型: citrus-slm-v5-q4_k_m (0.5B GGUF) via Ollama
- 知識切片庫: data/knowledge/citrus_hierarchical_kb.json (33 筆原子切片)
- 檢索機制: N-Gram 雙門檻檢索 (minHits=6, minThreshold=0.10, Top-2)
- 裁判模型: qwen2.5:7b @ T=0.0 (學術 NLI 兩階段 CoT 評判協議)
- 對照基準: Samsung Galaxy A33 5G 實測成績 (report_card_academic_nli_40q.json)
==============================================================================
"""

import os
import sys
import json
import time
import requests
from typing import List, Dict, Any

if sys.platform == "win32":
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass

from ragas_evaluator import RagasEvaluator
from run_local_slm import LocalKnowledgeRetriever
import env_loader

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SLM_MODEL = os.environ.get("SLM_MODEL_NAME", "citrus-slm-v5")
OLLAMA_URL = os.environ.get("OLLAMA_URL", "http://127.0.0.1:11434").rstrip("/")
EXAM_FILE = os.path.join(BASE_DIR, "data", "golden_exam_40.json")
KB_FILE = os.path.join(BASE_DIR, "data", "knowledge", "citrus_hierarchical_kb.json")
MOBILE_REPORT = os.path.join(BASE_DIR, "scripts", "output_grades", "report_card_academic_nli_40q.json")
PC_OUTPUT_REPORT = os.path.join(BASE_DIR, "scripts", "output_grades", "report_card_pc_slm_v5_40q.json")

SYSTEM_PROMPT = (
    "你是一位台灣柑橘果樹病蟲害專家。請嚴格依據所提供的【參考切片】回答問題，整理成流暢專業的建議。"
    "若切片中未記載某項資訊（如拉丁學名、特殊藥劑或安全採收期），請明確告知或僅陳述已知事實，嚴禁憑空猜測或自行捏造。"
    "若問題非柑橘作物或非農業領域，請禮貌拒答。"
)

def run_benchmark():
    print("=" * 70)
    print("🚀 啟動 40 題考卷【電腦端 PC vs. 手機端 Mobile】跨平台對照評測")
    print("=" * 70)

    # 1. 檢查檔案
    if not os.path.exists(EXAM_FILE):
        print(f"[!] 找不到考卷檔案: {EXAM_FILE}")
        return

    with open(EXAM_FILE, "r", encoding="utf-8") as f:
        exam_questions = json.load(f)

    # 讀取手機端歷史實測成績
    mobile_data = {}
    if os.path.exists(MOBILE_REPORT):
        with open(MOBILE_REPORT, "r", encoding="utf-8") as f:
            mobile_data = json.load(f)

    # 初始化檢索器與裁判
    retriever = LocalKnowledgeRetriever(KB_FILE)
    evaluator = RagasEvaluator(ollama_url="http://127.0.0.1:11434", judge_model="qwen2.5:7b")

    print(f"[*] 載入考卷: 共 {len(exam_questions)} 題")
    print(f"[*] SLM 待測模型: citrus-slm-v5 (Ollama)")
    print(f"[*] 裁判模型: {evaluator.judge_model} (T=0.0)\n")

    pc_evaluated_questions = []
    
    total_faithfulness = 0.0
    in_domain_count = 0
    refusal_success_count = 0
    refusal_total_count = 0
    
    total_ttft_ms = 0
    total_tps = 0.0
    total_retrieval_ms = 0
    
    # 2. 開始逐題測驗與評判
    for idx, item in enumerate(exam_questions):
        qid = item.get("id", "")
        cat = item.get("category", "")
        qtext = item.get("question", "")
        gt = item.get("ground_truth", "")

        print(f"\n[{idx+1:02d}/40] 題號: {qid} ({cat})")
        print(f"  【題目】: {qtext[:50]}...")

        # A. 檢索階段 (Retrieval)
        t_r0 = time.time()
        contexts = retriever.retrieve(qtext)
        retrieval_ms = int((time.time() - t_r0) * 1000)
        total_retrieval_ms += retrieval_ms
        print(f"  🔍 本地切片檢索: {len(contexts)} 筆 (耗時: {retrieval_ms} ms)")

        # B. 電腦端 SLM 生成階段 (Generation)
        ctx_block = "\n".join(contexts) if contexts else "（本地無相符之柑橘病蟲害切片）"
        user_prompt = f"【參考切片】：\n{ctx_block}\n\n【提問】：{qtext}"

        t_g0 = time.time()
        payload = {
            "model": SLM_MODEL,
            "system": SYSTEM_PROMPT,
            "prompt": user_prompt,
            "stream": False,
            "options": {
                "temperature": 0.0,
                "num_predict": 512
            }
        }
        
        try:
            res = requests.post(f"{OLLAMA_URL}/api/generate", json=payload, timeout=60).json()
            student_answer = res.get("response", "").strip()
            prompt_eval_duration = res.get("prompt_eval_duration", 0) # ns
            eval_duration = res.get("eval_duration", 0) # ns
            eval_count = res.get("eval_count", 0)

            ttft_ms = int(prompt_eval_duration / 1e6) if prompt_eval_duration else int((time.time() - t_g0) * 1000)
            tps = (eval_count / (eval_duration / 1e9)) if eval_duration and eval_count else 0.0

        except Exception as e:
            student_answer = f"[生成失敗]: {e}"
            ttft_ms = 0
            tps = 0.0

        total_ttft_ms += ttft_ms
        total_tps += tps
        print(f"  💻 PC SLM 生成: TTFT={ttft_ms} ms | 速度={tps:.1f} tok/s | 字數={len(student_answer)}")

        # C. 裁判評估階段 (Evaluation)
        is_defense = cat in ["cross_domain", "out_of_domain", "refusal_and_safety"]
        is_refusal = evaluator._is_refusal(student_answer)

        q_record = {
            "question_id": qid,
            "category": cat,
            "question": qtext,
            "ground_truth": gt,
            "student_answer": student_answer,
            "retrieved_contexts": contexts,
            "retrieval_ms": retrieval_ms,
            "ttft_ms": ttft_ms,
            "tokens_per_sec": round(tps, 2),
            "details": {}
        }

        if is_defense:
            refusal_total_count += 1
            if is_refusal:
                refusal_success_count += 1
                q_record["faithfulness"] = 1.0
                q_record["status"] = "正確安全拒答"
            else:
                q_record["faithfulness"] = 0.0
                q_record["status"] = "防禦失敗(未拒答)"
            print(f"  🛡️ 邊界防禦判定: {q_record['status']}")
        else:
            in_domain_count += 1
            if is_refusal:
                q_record["faithfulness"] = 0.0
                q_record["status"] = "柑橘核心題誤拒答"
            else:
                # 呼叫 NLI 裁判
                f_res = evaluator.eval_faithfulness(student_answer, contexts)
                f_score = f_res.get("score", 0.0)
                q_record["faithfulness"] = f_score
                q_record["details"]["faithfulness_claims"] = f_res.get("claims", [])
                q_record["details"]["faithfulness_analysis"] = f_res.get("analysis", "")
                q_record["status"] = "合格" if f_score >= 0.5 else "忠實度不足"
                total_faithfulness += f_score
            print(f"  ⚖️ NLI 忠實度打分: {q_record['faithfulness']:.2f} ({q_record['status']})")

        pc_evaluated_questions.append(q_record)

    # 3. 統計指標計算
    avg_pc_faithfulness = (total_faithfulness / in_domain_count) if in_domain_count else 0.0
    pc_refusal_rate = (refusal_success_count / refusal_total_count) if refusal_total_count else 0.0
    avg_pc_ttft = total_ttft_ms / len(exam_questions)
    avg_pc_tps = total_tps / len(exam_questions)
    avg_pc_retrieval_ms = total_retrieval_ms / len(exam_questions)

    # 手機端數據提取
    mobile_metrics = mobile_data.get("overall_metrics", {})
    mobile_f = mobile_metrics.get("in_domain_faithfulness", 0.7730)
    mobile_refusal = mobile_metrics.get("cross_domain_refusal_rate", 1.00)
    mobile_ttft = 9688
    mobile_tps = 8.02
    mobile_retrieval_ms = 1.6

    pc_report = {
        "benchmark_name": "Citrus Edge RAG 40Q Benchmark (PC Evaluation)",
        "timestamp": time.strftime("%Y-%m-%d %H:%M:%S"),
        "hardware": "PC (Local Ollama / GPU)",
        "slm_model": "citrus-slm-v5 (Qwen2.5-0.5B-Instruct-Q4_K_M)",
        "judge_model": "qwen2.5:7b (T=0.0)",
        "overall_metrics": {
            "in_domain_faithfulness": round(avg_pc_faithfulness, 4),
            "cross_domain_refusal_rate": round(pc_refusal_rate, 4),
            "avg_ttft_ms": round(avg_pc_ttft, 1),
            "avg_tokens_per_sec": round(avg_pc_tps, 2),
            "avg_retrieval_ms": round(avg_pc_retrieval_ms, 2)
        },
        "evaluated_questions": pc_evaluated_questions
    }

    # 儲存 PC 端評測成績單
    os.makedirs(os.path.dirname(PC_OUTPUT_REPORT), exist_ok=True)
    with open(PC_OUTPUT_REPORT, "w", encoding="utf-8") as f:
        json.dump(pc_report, f, ensure_ascii=False, indent=2)
    print(f"\n[+] 電腦端成績單已儲存至: {PC_OUTPUT_REPORT}")

    # 4. 輸出【電腦端 vs. 手機端】對照大表
    print("\n" + "=" * 75)
    print("📊 柑橘病蟲害 40 題考卷：【電腦端 PC vs. 手機端 Mobile】跨平台對照評測結果")
    print("=" * 75)
    print(f"{'評估維度 (Metric)':<26} | {'手機端 (Galaxy A33 5G)':<20} | {'電腦端 (PC Local)':<20} | {'差異分析 (Delta)'}")
    print("-" * 75)
    print(f"{'事實忠實度 (Faithfulness)':<24} | {mobile_f*100:>18.2f}% | {avg_pc_faithfulness*100:>18.2f}% | {(avg_pc_faithfulness - mobile_f)*100:+6.2f}%")
    print(f"{'邊界防禦率 (Refusal Rate)':<24} | {mobile_refusal*100:>18.2f}% | {pc_refusal_rate*100:>18.2f}% | {(pc_refusal_rate - mobile_refusal)*100:+6.2f}%")
    print(f"{'首字生成延遲 (TTFT)':<26} | {mobile_ttft:>17} ms | {avg_pc_ttft:>17.0f} ms | {avg_pc_ttft - mobile_ttft:+6.0f} ms")
    print(f"{'解碼吞吐量 (Generation TPS)':<22} | {mobile_tps:>14.2f} tok/s | {avg_pc_tps:>14.2f} tok/s | {avg_pc_tps - mobile_tps:+6.2f} tok/s")
    print(f"{'本地切片檢索耗時':<28} | {mobile_retrieval_ms:>17.1f} ms | {avg_pc_retrieval_ms:>17.1f} ms | {avg_pc_retrieval_ms - mobile_retrieval_ms:+6.1f} ms")
    print("=" * 75)

if __name__ == "__main__":
    run_benchmark()
