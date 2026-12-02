# -*- coding: utf-8 -*-
"""
🍊 Citrus Edge RAG - Environment Variables Loader
自動載入專案根目錄之 .env 設定檔，並注入至 os.environ 中。
零額外相依套件（無須強制安裝 python-dotenv 亦可運作）。
"""

import os
from pathlib import Path


def load_env(env_file_path=None):
    """
    載入 .env 檔案中的常數與金鑰。
    若系統環境已存在同名變數，則不覆寫（優先採用外部系統環境變數）。
    """
    if env_file_path is None:
        cur_dir = Path(__file__).resolve().parent
        candidates = [
            cur_dir / ".env",
            cur_dir.parent / ".env",
            Path.cwd() / ".env",
        ]
        for candidate in candidates:
            if candidate.is_file():
                env_file_path = candidate
                break

    if not env_file_path or not Path(env_file_path).is_file():
        return False

    try:
        with open(env_file_path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                k = k.strip()
                v = v.strip().strip('"').strip("'")
                if k and k not in os.environ:
                    os.environ[k] = v
        return True
    except Exception:
        return False


# 模組載入時自動執行
load_env()
