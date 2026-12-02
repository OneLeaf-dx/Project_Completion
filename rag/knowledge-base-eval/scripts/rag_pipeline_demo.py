"""
台灣柑橘果樹病蟲害專家問答系統 (RAG Pipeline Demo)
模擬情境:
1. 手機端 YOLO 模型辨識結果傳入 (Crop + Detected Label + Confidence)
2. 階段一: RAG 依據 YOLO Metadata 自動生成「辨識報告與初步處置卡片」
3. 階段二: 使用者進行深入多輪問答 (用藥詢問、混藥、有機資材、安全採收期等)
"""

import os
import sys
import json
import glob
import re

# 確保 Windows 終端編碼正常
if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8")

class CitrusExpertRAG:
    def __init__(self, knowledge_dir: str, metadata_path: str):
        self.knowledge_dir = knowledge_dir
        self.metadata_path = metadata_path
        self.knowledge_docs = self._load_knowledge_docs()
        self.matrix = self._load_metadata_matrix()
        
        # 台灣農業口語同義詞對照表 (Agri-Synonyms Mapping)
        self.synonyms = {
            "大生粉": "鋅錳乃浦 (Mancozeb)",
            "大生": "鋅錳乃浦 (Mancozeb)",
            "水銅": "氫氧化銅 (Copper hydroxide)",
            "潛葉蟲": "柑橘潛葉蛾",
            "地圖蟲": "柑橘潛葉蛾",
            "畫圖蟲": "柑橘潛葉蛾",
            "黑柑": "柑橘銹蟎危害",
            "白粉蟲": "介殼蟲類",
            "棉絮蟲": "吹綿介殼蟲",
            "谷茂乾": "茂谷柑",
        }

    def _load_knowledge_docs(self):
        docs = {}
        for md_path in glob.glob(os.path.join(self.knowledge_dir, "**", "*.md"), recursive=True):
            filename = os.path.basename(md_path)
            with open(md_path, "r", encoding="utf-8") as f:
                content = f.read()
                docs[filename] = content
        return docs

    def _load_metadata_matrix(self):
        if os.path.exists(self.metadata_path):
            with open(self.metadata_path, "r", encoding="utf-8") as f:
                return json.load(f)
        return {}

    def auto_introduction_card(self, yolo_result: dict) -> dict:
        """
        階段一: 根據 YOLO 辨識結果自動產生專家導讀卡片
        """
        crop = yolo_result.get("crop", "柑橘")
        target_id = yolo_result.get("detected_id", "")
        confidence = yolo_result.get("confidence", 0.0)

        # 從 metadata matrix 快速檢索
        target_info = None
        for item in self.matrix.get("diseases", []) + self.matrix.get("pests", []):
            if item["id"] == target_id:
                target_info = item
                break

        if not target_info:
            return {"status": "error", "message": f"未找到對應的病蟲害資料: {target_id}"}

        card = {
            "title": f"【AI 診斷完成】{crop} - {target_info['name_zh']}",
            "confidence": f"{confidence * 100:.1f}%",
            "pathogen_or_scientific": target_info.get("pathogen") or target_info.get("scientific_name"),
            "key_symptoms": target_info.get("key_symptoms", []),
            "immediate_actions": target_info.get("ipm_practices", [])[:2],
            "recommended_chemicals": target_info.get("recommended_chemicals", [])[:2],
            "prompt_for_user": f"您好！系統已辨識出【{target_info['name_zh']}】。您可以進一步詢問用藥細節、安全採收期或有機防治方法。"
        }
        return card

    def query_expert(self, user_question: str, yolo_context: dict) -> str:
        """
        階段二: 使用者深入追問 -> Metadata Filter 檢索 -> 產生專家解答
        """
        crop = yolo_context.get("crop", "柑橘")
        target_id = yolo_context.get("detected_id", "")

        # 1. 查詢詞擴展 (Query Expansion with Synonyms)
        expanded_query = user_question
        for colloquial, formal in self.synonyms.items():
            if colloquial in expanded_query:
                expanded_query += f" ({formal})"

        # 2. Metadata-Filtered 檢索相關知識庫文本
        relevant_context = ""
        for filename, content in self.knowledge_docs.items():
            if target_id.replace("disease_", "").replace("pest_", "") in filename:
                relevant_context += content + "\n\n"

        # 3. 組合 Prompt (供 SLM / LLM 生成)
        expert_prompt = f"""[System Persona]: 你是一位精通台灣柑橘果樹病蟲害的農業試驗所專家，專長於 IPM 整合防治與農藥安全使用。

[背景資訊 (由 YOLO 辨識提供)]:
- 作物: {crop}
- 辨識目標 ID: {target_id}

[官方權威檢索文本 (Retrieved Context)]:
{relevant_context[:1500]}

[果農提問]: {user_question} (同義擴展: {expanded_query})

請依據上述官方檢索知識，針對果農問題給予清晰、結構化且專業的回答：
"""
        return expert_prompt


def main():
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    knowledge_dir = os.path.join(base_dir, "data", "knowledge")
    metadata_path = os.path.join(base_dir, "data", "metadata", "pest_disease_matrix.json")

    rag = CitrusExpertRAG(knowledge_dir, metadata_path)

    # 模擬場景 1: 手機拍照 YOLO 辨識出茂谷柑潰瘍病
    print("="*60)
    print("【場景模擬】: 手機相機拍照 ➔ YOLO 模型辨識完成")
    print("="*60)
    yolo_output = {
        "crop": "茂谷柑",
        "detected_id": "disease_citrus_canker",
        "confidence": 0.925,
        "affected_part": "葉片"
    }

    # 階段一: 自動產生引導卡片
    card = rag.auto_introduction_card(yolo_output)
    print(f"\n📱 [手機端彈出診斷卡片]:")
    print(json.dumps(card, ensure_ascii=False, indent=2))

    # 階段二: 果農追問
    user_queries = [
        "那我可以用家裡剩的大生粉來噴嗎？",
        "茂谷柑噴銅劑會不會日燒或產生藥斑？要注意什麼？"
    ]

    print("\n" + "="*60)
    print("【階段二】: 果農深入追問與 RAG 專家生成")
    print("="*60)

    for q in user_queries:
        print(f"\n👨‍🌾 [果農提問]: {q}")
        prompt = rag.query_expert(q, yolo_output)
        print(f"🤖 [RAG 檢索組裝 Prompt]:\n{prompt[:350]}...\n[檢索內容已成功精確過濾]")

if __name__ == "__main__":
    main()
