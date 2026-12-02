# -*- coding: utf-8 -*-
import json
import sys
import os
import time
from ragas_evaluator import RagasEvaluator

sys.stdout.reconfigure(encoding='utf-8')

def main():
    import argparse
    parser = argparse.ArgumentParser(description="以學術 NLI 規範批改 40 題考卷")
    parser.add_argument("--input", default=None, help="輸入考卷成績單 JSON 路徑 (預設自動偵測)")
    parser.add_argument("--output", default="scripts/output_grades/report_card_academic_nli_40q.json", help="輸出成績單路徑")
    parser.add_argument("--provider", default=os.environ.get("JUDGE_PROVIDER", "ollama"), choices=["ollama", "claude"], help="裁判提供者 (ollama 或 claude)")
    parser.add_argument("--api-key", default=os.environ.get("ANTHROPIC_API_KEY", ""), help="Anthropic API 金鑰")
    parser.add_argument("--model", default=None, help="裁判模型名稱 (例如 qwen2.5:7b 或 claude-3-5-sonnet-20241022)")
    args = parser.parse_args()

    candidates = [
        args.input,
        "scripts/output_grades/report_card_academic_nli_40q.json",
        "scripts/output_grades/report_card_EXAM-1788802456749_20260908_014205.json"
    ]
    src_file = next((f for f in candidates if f and os.path.exists(f)), None)
    dst_file = args.output
    
    if not src_file:
        print(f"File not found: 無法找到可評測的成績單 JSON 檔案。")
        return
        
    with open(src_file, "r", encoding="utf-8") as f:
        data = json.load(f)

    evaluator = RagasEvaluator(
        provider=args.provider, 
        anthropic_api_key=args.api_key, 
        judge_model=args.model
    )
    questions = data.get("evaluated_questions", [])
    
    print(f"=== 開始以學術 NLI 規範重新批改 40 題考卷 ===")
    print(f"裁判引擎: {evaluator.provider.upper()} (模型: {evaluator.judge_model})")
    print(f"原始在冊忠實度 (Raw Baseline Faithfulness): {data['overall_metrics']['in_domain_faithfulness']:.4f}")
    
    total_new_faithfulness = 0.0
    in_domain_count = 0
    changes = []
    
    for idx, q in enumerate(questions):
        qid = q.get("question_id", "")
        category = q.get("category", "")
        ans = q.get("student_answer", "")
        contexts = q.get("retrieved_contexts", [])
        old_f = q.get("faithfulness", 0.0)
        
        if category in ["cross_domain", "out_of_domain"]:
            continue
            
        in_domain_count += 1
        is_refusal = evaluator._is_refusal(ans)
        
        if is_refusal:
            new_f = 0.0
            print(f"[{idx+1:02d}/40] {qid}: 柑橘核心題誤拒答 -> 0.0")
        else:
            t0 = time.time()
            res = evaluator.eval_faithfulness(ans, contexts)
            new_f = res.get("score", 0.0)
            elapsed = time.time() - t0
            
            # 更新 question 內部評分與分析依據
            q["faithfulness_academic_nli"] = new_f
            q["faithfulness_raw_baseline"] = old_f
            q["faithfulness"] = new_f
            q["details"]["faithfulness_claims"] = res.get("claims", [])
            q["details"]["faithfulness_analysis"] = res.get("analysis", "")
            q["status"] = "合格" if new_f >= 0.5 else "忠實度不足"
            
            diff = new_f - old_f
            diff_str = f"+{diff:.2f}" if diff > 0 else f"{diff:.2f}"
            print(f"[{idx+1:02d}/40] {qid}: 舊={old_f:.2f} -> 新={new_f:.2f} ({diff_str}) [{elapsed:.1f}s]")
            changes.append({
                "qid": qid,
                "old": old_f,
                "new": new_f,
                "diff": diff,
                "ans_preview": ans[:60].replace("\n", " ")
            })
            
        total_new_faithfulness += new_f
        
    avg_new_f = round(total_new_faithfulness / in_domain_count, 4) if in_domain_count > 0 else 0.0
    
    old_overall_f = data["overall_metrics"]["in_domain_faithfulness"]
    data["overall_metrics"]["in_domain_faithfulness_raw_baseline"] = old_overall_f
    data["overall_metrics"]["in_domain_faithfulness"] = avg_new_f
    data["overall_metrics"]["evaluation_standard"] = "Academic NLI Entailment (RAGAs / FActScore with CoT)"
    
    with open(dst_file, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        
    print("\n" + "="*60)
    print(f"【學術 NLI 批改結果出爐】")
    print(f"原始基礎評分 (Raw Baseline Faithfulness): {old_overall_f:.4f} ({old_overall_f*100:.2f}%)")
    print(f"學術 NLI 評分 (Academic NLI Faithfulness): {avg_new_f:.4f} ({avg_new_f*100:.2f}%)")
    print(f"指標校正幅度: +{(avg_new_f - old_overall_f)*100:.2f}%")
    print(f"新成績單已存入: {dst_file}")
    print("="*60)

if __name__ == "__main__":
    main()
