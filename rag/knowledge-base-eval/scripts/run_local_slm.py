# -*- coding: utf-8 -*-
"""
柑橘病蟲害專用微調小模型 (Citrus SLM) 電腦端本地運行服務與測試工具
==============================================================================
支援功能:
1. 終端互動式問答 (CLI Chat): 自動執行知識切片本地檢索 + 呼叫微調後的 SLM 生成回答
2. 本地 HTTP 服務模式 (--serve): 提供 /api/chat 端點供組員串接或測試
==============================================================================
"""

import os
import sys
import json
import re
import requests
import argparse
from typing import List, Dict, Tuple

if sys.platform == "win32":
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass

import env_loader

# 1. 知識切片檢索器 (與手機端 RetrieverService 完全相同的 N-Gram 雙門檻演算法)
class LocalKnowledgeRetriever:
    def __init__(self, kb_path: str):
        self.chunks = []
        if os.path.exists(kb_path):
            with open(kb_path, "r", encoding="utf-8") as f:
                raw = json.load(f)
                for item in raw:
                    crop = item.get("crop", "")
                    disease = item.get("disease_name", "")
                    content = f"【{crop} {disease}】病徵:{item.get('symptoms','')} 防治:{item.get('prevention_and_treatment','')}"
                    self.chunks.append({
                        "id": item.get("id", ""),
                        "content": content
                    })
        print(f"[*] 成功載入本地知識庫: {len(self.chunks)} 筆原子切片")

    @staticmethod
    def _extract_ngrams(text: str) -> set:
        clean = re.sub(r"[^\u4e00-\u9fa5a-zA-Z0-9]", "", text).lower()
        res = set()
        for i in range(len(clean) - 1):
            res.add(clean[i:i+2])
        for i in range(len(clean) - 2):
            res.add(clean[i:i+3])
        return res

    def retrieve(self, query: str, top_k: int = 2, min_hits: int = 6, min_threshold: float = 0.10) -> List[str]:
        q_ngrams = self._extract_ngrams(query)
        if not q_ngrams:
            return []
        
        scored = []
        for c in self.chunks:
            c_text = c["content"].lower()
            hits = sum(1 for ng in q_ngrams if ng in c_text)
            coverage = hits / len(q_ngrams)
            if hits >= min_hits and coverage >= min_threshold:
                scored.append((c["content"], coverage))
        
        scored.sort(key=lambda x: x[1], reverse=True)
        return [item[0] for item in scored[:top_k]]

# 2. 呼叫本地微調 SLM 引擎
class LocalSLMEngine:
    def __init__(self, ollama_url: str = "http://127.0.0.1:11434", model_name: str = "citrus-slm"):
        self.ollama_url = ollama_url.rstrip("/")
        self.model_name = model_name
        self.system_prompt = (
            "你是一位台灣柑橘果樹病蟲害專家。請嚴格依據所提供的【參考切片】回答問題，整理成流暢專業的建議。"
            "若切片中未記載某項資訊（如拉丁學名、特殊藥劑或安全採收期），請明確告知或僅陳述已知事實，嚴禁憑空猜測或自行捏造。"
            "若問題非柑橘作物或非農業領域，請禮貌拒答。"
        )

    def check_health(self) -> bool:
        try:
            res = requests.get(f"{self.ollama_url}/api/tags", timeout=3)
            if res.status_code == 200:
                models = [m.get("name", "") for m in res.json().get("models", [])]
                found = any(self.model_name in m for m in models)
                if not found:
                    print(f"[!] 警告：Ollama 正在運行，但未找到名為 '{self.model_name}' 的模型。")
                    print(f"    現有模型清單: {models}")
                    print(f"    請先建立模型：ollama create {self.model_name} -f models/Modelfile")
                return found
            return False
        except Exception:
            return False

    def generate(self, user_question: str, contexts: List[str]) -> str:
        ctx_block = "\n".join(contexts) if contexts else "（本地無相關病蟲害切片）"
        user_content = f"【參考切片】：\n{ctx_block}\n\n【提問】：{user_question}"

        payload = {
            "model": self.model_name,
            "messages": [
                {"role": "system", "content": self.system_prompt},
                {"role": "user", "content": user_content}
            ],
            "stream": False,
            "options": {
                "temperature": 0.2,
                "top_p": 0.9,
                "num_predict": 512
            }
        }
        
        try:
            res = requests.post(f"{self.ollama_url}/api/chat", json=payload, timeout=60)
            if res.status_code == 200:
                return res.json().get("message", {}).get("content", "").strip()
            else:
                return f"[Error] HTTP {res.status_code}: {res.text}"
        except Exception as e:
            return f"[Error] 無法連線至 Ollama ({self.ollama_url})，請確認是否已啟動 ollama serve。\n詳細錯誤: {e}"

def run_cli_chat(retriever: LocalKnowledgeRetriever, engine: LocalSLMEngine):
    print("=" * 65)
    print("🍊 柑橘病蟲害端側微調大腦 (Citrus SLM) - 電腦端測試終端")
    print("=" * 65)
    print("💡 測試說明：輸入任何柑橘病徵、用藥問題（或輸入非柑橘作物測試邊界防禦）")
    print("   輸入 'exit' 或 'quit' 退出對話\n")

    while True:
        try:
            query = input("\n🌿 請輸入您的提問: ").strip()
            if not query:
                continue
            if query.lower() in ["exit", "quit", "q"]:
                print("👋 結束對話，再見！")
                break

            print("\n🔍 正在檢索本地切片庫...")
            contexts = retriever.retrieve(query)
            if contexts:
                print(f"   ➔ 成功命中 {len(contexts)} 筆專業切片：")
                for i, c in enumerate(contexts):
                    # 顯示前 60 字預覽
                    preview = c[:75].replace("\n", " ") + "..."
                    print(f"      [{i+1}] {preview}")
            else:
                print("   ➔ 觸發邊界防禦：未命中任何柑橘切片 (Context 為空)")

            print("\n🤖 【Citrus SLM 微調大腦回答】：")
            ans = engine.generate(query, contexts)
            print("-" * 60)
            print(ans)
            print("-" * 60)

        except KeyboardInterrupt:
            print("\n👋 結束對話，再見！")
            break

def run_http_server(retriever: LocalKnowledgeRetriever, engine: LocalSLMEngine, port: int = 8080):
    from http.server import HTTPServer, BaseHTTPRequestHandler
    
    class SLMHandler(BaseHTTPRequestHandler):
        def do_POST(self):
            if self.path == "/api/chat":
                content_len = int(self.headers.get("Content-Length", 0))
                body = self.rfile.read(content_len).decode("utf-8")
                try:
                    req_data = json.loads(body)
                    q = req_data.get("question", "")
                    contexts = retriever.retrieve(q)
                    ans = engine.generate(q, contexts)
                    
                    resp = {
                        "question": q,
                        "retrieved_contexts": contexts,
                        "answer": ans
                    }
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json; charset=utf-8")
                    self.send_header("Access-Control-Allow-Origin", "*")
                    self.end_headers()
                    self.wfile.write(json.dumps(resp, ensure_ascii=False).encode("utf-8"))
                except Exception as e:
                    self.send_response(500)
                    self.end_headers()
                    self.wfile.write(json.dumps({"error": str(e)}).encode("utf-8"))
            else:
                self.send_response(404)
                self.end_headers()

    server = HTTPServer(("0.0.0.0", port), SLMHandler)
    print(f"[*] Citrus SLM HTTP API 服務已啟動: http://0.0.0.0:{port}/api/chat")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n服務停止。")

def main():
    parser = argparse.ArgumentParser(description="柑橘病蟲害微調小模型 (Citrus SLM) 電腦端本地測試服務")
    default_model = os.environ.get("SLM_MODEL_NAME", "citrus-slm-v5")
    default_url = os.environ.get("OLLAMA_URL", "http://127.0.0.1:11434")
    default_port = int(os.environ.get("SLM_SERVER_PORT", 8080))

    parser.add_argument("--model", default=default_model, help=f"Ollama 模型名稱 (預設: {default_model})")
    parser.add_argument("--url", default=default_url, help="Ollama API 網址")
    parser.add_argument("--serve", action="store_true", help="以 HTTP API 服務模式啟動 (Port 8080)")
    parser.add_argument("--port", type=int, default=default_port, help="HTTP 服務連接埠")
    args = parser.parse_args()

    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    kb_path = os.path.join(base_dir, "data", "knowledge", "citrus_hierarchical_kb.json")

    retriever = LocalKnowledgeRetriever(kb_path)
    engine = LocalSLMEngine(ollama_url=args.url, model_name=args.model)

    engine.check_health()

    if args.serve:
        run_http_server(retriever, engine, port=args.port)
    else:
        run_cli_chat(retriever, engine)

if __name__ == "__main__":
    main()
