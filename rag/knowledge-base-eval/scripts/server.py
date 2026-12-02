# -*- coding: utf-8 -*-
import os
import sys
import json
import time
import socket
import requests
from datetime import datetime
from http.server import HTTPServer, BaseHTTPRequestHandler
from socketserver import ThreadingMixIn

if sys.platform == "win32":
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass

from ragas_evaluator import RagasEvaluator
import env_loader

JUDGE_PROVIDER = os.environ.get("JUDGE_PROVIDER", "ollama").lower().strip()
ANTHROPIC_API_KEY = os.environ.get("ANTHROPIC_API_KEY", "")
OLLAMA_URL = os.environ.get("OLLAMA_URL", "http://127.0.0.1:11434").rstrip("/")

if JUDGE_PROVIDER in ["claude", "anthropic"]:
    JUDGE_MODEL = os.environ.get("CLAUDE_MODEL", os.environ.get("JUDGE_MODEL", "claude-3-5-sonnet-20241022"))
else:
    JUDGE_MODEL = os.environ.get("JUDGE_MODEL", "qwen2.5:7b")

SLM_MODEL = os.environ.get("SLM_MODEL_NAME", os.environ.get("SLM_MODEL", "citrus-slm-v5"))

evaluator = RagasEvaluator(
    provider=JUDGE_PROVIDER,
    ollama_url=OLLAMA_URL,
    judge_model=JUDGE_MODEL,
    anthropic_api_key=ANTHROPIC_API_KEY
)

OUTPUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "output_grades")
os.makedirs(OUTPUT_DIR, exist_ok=True)

def get_local_ip():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"

class ThreadedHTTPServer(ThreadingMixIn, HTTPServer):
    daemon_threads = True

class TeacherGraderHandler(BaseHTTPRequestHandler):
    def _set_cors_headers(self, status=200, content_type="application/json; charset=utf-8"):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.end_headers()

    def do_OPTIONS(self):
        self._set_cors_headers(200)

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/" or path == "/api/health":
            data = {
                "service": "Citrus RAG Teacher Grader Service",
                "status": "online",
                "timestamp": datetime.now().isoformat(),
                "judge_model": evaluator.judge_model,
                "slm_model": SLM_MODEL,
                "ollama_url": evaluator.ollama_url,
                "local_ip": get_local_ip()
            }
            self._set_cors_headers(200)
            self.wfile.write(json.dumps(data, ensure_ascii=False).encode("utf-8"))
        elif path == "/api/latest_report":
            files = sorted([f for f in os.listdir(OUTPUT_DIR) if f.startswith("report_card_") and f.endswith(".json")])
            if files:
                with open(os.path.join(OUTPUT_DIR, files[-1]), "r", encoding="utf-8") as f:
                    latest_data = json.load(f)
                self._set_cors_headers(200)
                self.wfile.write(json.dumps(latest_data, ensure_ascii=False).encode("utf-8"))
            else:
                self._set_cors_headers(404)
                self.wfile.write(json.dumps({"error": "No reports found"}).encode("utf-8"))
        else:
            self._set_cors_headers(404)
            self.wfile.write(json.dumps({"error": "Not Found"}).encode("utf-8"))

    def do_POST(self):
        path = self.path.split("?")[0]
        content_length = int(self.headers.get("Content-Length", 0))
        body_bytes = self.rfile.read(content_length)

        try:
            body = json.loads(body_bytes.decode("utf-8")) if body_bytes else {}
        except Exception as e:
            self._set_cors_headers(400)
            self.wfile.write(json.dumps({"error": f"Invalid JSON: {e}"}).encode("utf-8"))
            return

        # 1. SLM 作答生成端點 (供手機端調用本地 fine-tuned citrus-slm)
        if path == "/api/slm_generate":
            prompt = body.get("prompt", "")
            system_prompt = body.get("system", "你是一位精通台灣柑橘類果樹病蟲害的專家，請嚴格依據所提供的參考資料，以繁體中文專業回答。若問題與柑橘病蟲害無關，請禮貌拒絕回答。")
            model = body.get("model", SLM_MODEL)

            print(f"[SLM 生成請求] Model: {model} | Prompt 長度: {len(prompt)}")

            ollama_url = f"{OLLAMA_URL}/api/generate"
            payload = {
                "model": model,
                "system": system_prompt,
                "prompt": prompt,
                "stream": False,
                "options": {
                    "temperature": 0.1,
                    "num_predict": 250
                }
            }
            try:
                res = requests.post(ollama_url, json=payload, timeout=35)
                if res.status_code == 200:
                    resp_data = res.json()
                    answer = resp_data.get("response", "").strip()
                    print(f"[SLM 回答完成] 字數: {len(answer)}")
                else:
                    answer = f"[SLM HTTP Error: {res.status_code}]"
            except Exception as e:
                answer = f"[SLM Connection Error: {e}]"

            self._set_cors_headers(200)
            self.wfile.write(json.dumps({"response": answer}, ensure_ascii=False).encode("utf-8"))
            return

        # 2. 考卷提交與批改端點
        elif path == "/api/submit_exam":
            submission = body
            exam_id = submission.get("exam_id") or f"EXAM-{int(time.time())}"
            submission["exam_id"] = exam_id
            submission["submission_time"] = submission.get("submission_time") or datetime.now().isoformat()

            print("\\n" + "=" * 60)
            print(f"📥 [收到學生考卷] ID: {exam_id}")
            print(f"裝置資訊: {submission.get('device_info')}")
            print(f"題目數量: {len(submission.get('answers', []))} 題")
            print("=" * 60)

            start_time = time.time()
            report_card = evaluator.evaluate_submission(submission)
            elapsed = round(time.time() - start_time, 2)
            report_card["grading_elapsed_sec"] = elapsed

            filename = f"report_card_{exam_id}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
            filepath = os.path.join(OUTPUT_DIR, filename)
            with open(filepath, "w", encoding="utf-8") as f:
                json.dump(report_card, f, ensure_ascii=False, indent=2)

            print(f"\\n🎉 [批改完成] 耗時: {elapsed} 秒")
            print(f"成績摘要: {json.dumps(report_card['overall_metrics'], ensure_ascii=False, indent=2)}")
            print(f"成績單存檔: {filepath}")
            print("=" * 60 + "\\n")

            self._set_cors_headers(200)
            self.wfile.write(json.dumps(report_card, ensure_ascii=False).encode("utf-8"))
            return

        else:
            self._set_cors_headers(404)
            self.wfile.write(json.dumps({"error": "Endpoint not found"}).encode("utf-8"))

def main():
    host = os.environ.get("SERVER_HOST", "0.0.0.0")
    port = int(os.environ.get("SERVER_PORT", os.environ.get("PORT", 8000)))
    local_ip = get_local_ip()
    server = ThreadedHTTPServer((host, port), TeacherGraderHandler)
    print("=" * 65)
    print("🎓 柑橘病蟲害 RAG 評測系統 - 電腦端閱卷老師伺服器")
    print(f"* 本機區域網路 IP: {local_ip}")
    print(f"* 📱 手機端 APP 請在「設定」填入: http://{local_ip}:{port}")
    if evaluator.provider in ["claude", "anthropic"]:
        print(f"* 裁判引擎: Claude API (Model: {evaluator.judge_model})")
    else:
        print(f"* 裁判引擎: 本地 Ollama (Model: {evaluator.judge_model} @ {evaluator.ollama_url})")
    print(f"* 端側 SLM 模型: {SLM_MODEL}")
    print(f"* 考卷接收端點: POST http://{local_ip}:{port}/api/submit_exam")
    print("=" * 65)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\\n伺服器已停止。")

if __name__ == "__main__":
    main()
