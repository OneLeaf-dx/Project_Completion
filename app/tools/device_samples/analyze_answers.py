"""分析 App 匯出的 LLM 回答：速度、簡體字比例、與知識庫用詞的重疊率、亂碼，以及微調模型的幾種失誤。

用法：python analyze_answers.py <adb pull 下來的 Download/OneLeaf 資料夾> [知識庫 json，預設為 assets/knowledge 那份]
App 0.8 起每一輪記下實際使用的引擎（fllama／llama.cpp）與模型，最後依「App 版本 × prompt 格式 × 引擎 × 模型 × RAG」彙整。
prompt 格式由匯出的 prompt 判斷：0.8 第一輪測試是 citrus-rag-mobile 的「【依據切片】…【果農諮詢問題】」（0.7 格式），
之後改成 citrus-slm v5 微調時的「【參考切片】：…【提問】：」（訓練格式）。
失誤指標：反問（回答裡有「請問您」等，沒有直接回答）、照抄標頭（把 prompt 的區塊標題寫進回答）、
同上一輪（與同一次匯出前一個模型回答的 3-gram 重疊率，超過一半多半是照抄）。
簡繁判斷只用常見字對照，數字用來比較不同設定的相對差異，不是精確的繁簡轉換。
"""
import json
import re
import statistics
import sys
from collections import defaultdict
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

# 常見的簡體 → 繁體；簡繁寫法相同的字（例如「除」「效」）會同時被算成兩邊，排除掉
PAIRS = {s: t for s, t in zip(
    "药剂虫树叶喷洒护预处这说为发么个们来时会对还没过进种与应关实经给现样点见问题疡溃蚀细伤缩类该后里从让将当数长开间质减轻严适浓铜钙锌氢盐湿气风灾损坏蓟马壳烟潜园农业专议检测诊断状征虽带况选择确认际导致传级效运输营养环频繁销毁铲除杀剪净丛减闭节约压标准备观察绿黄红蓝",
    "藥劑蟲樹葉噴灑護預處這說為發麼個們來時會對還沒過進種與應關實經給現樣點見問題瘍潰蝕細傷縮類該後裡從讓將當數長開間質減輕嚴適濃銅鈣鋅氫鹽濕氣風災損壞薊馬殼煙潛園農業專議檢測診斷狀徵雖帶況選擇確認際導致傳級效運輸營養環頻繁銷毀剷除殺剪淨叢減閉節約壓標準備觀察綠黃紅藍",
) if s != t}
TRAD = set(PAIRS.values())
GROUP = {"Oily_Spot": "greasy_spot_", "Canker": "canker_", "Sooty_Mold": "sooty_mold_", "Black_Spot": "melanose_",
         "Scale_Insect": "scale_", "Citrus_Leaf_Miner": "leafminer_", "Thrips": "thrips_", "Aphid": "aphids_",
         "Thrips_Damage": "thrips_"}
RUNTIME = {"fllama": "fllama", "llamaCpp": "llama.cpp"}
MODEL = {"citrus-slm-v5-q4_k_m.gguf": "citrus v5", "qwen2.5-0.5b-instruct-q4_k_m.gguf": "Qwen 官方"}


def simplified_ratio(text):
    s = sum(1 for c in text if c in PAIRS)
    t = sum(1 for c in text if c in TRAD)
    return s / (s + t) if s + t else 0.0


def to_trad(text):
    return "".join(PAIRS.get(c, c) for c in text)


def trigrams(text):
    clean = re.sub(r"[^一-龥]", "", text)
    return {clean[i:i + 3] for i in range(len(clean) - 2)}


ASK_BACK = re.compile(r"請問您|請問你|您是想|你是想")
HEADERS = ("【依據切片】", "【參考切片】", "【果農諮詢問題】", "【提問】")


def prompt_format(prompt):
    if not prompt:
        return "—"
    if "【參考切片】" in prompt or "【提問】" in prompt:
        return "訓練格式"
    if "【依據切片】" in prompt or "【果農諮詢問題】" in prompt:
        return "0.7 格式"
    return "其他"


def median(values):
    values = [v for v in values if v is not None]
    return statistics.median(values) if values else None


def fmt(value, digits=0):
    if value is None:
        return "—"
    return f"{value:.{digits}f}" if digits else f"{round(value)}"


DEFAULT_KB = Path(__file__).resolve().parents[2] / "assets" / "knowledge" / "citrus_hierarchical_kb.json"


def main():
    root = Path(sys.argv[1])
    kb_path = Path(sys.argv[2]) if len(sys.argv) > 2 else DEFAULT_KB
    kb = json.loads(kb_path.read_text(encoding="utf-8"))
    kb_text = {s["id"]: f'{s["disease_name"]}{s["symptoms"]}{s["prevention_and_treatment"]}' for s in kb}
    summary = defaultdict(lambda: defaultdict(list))

    print("| 匯出 | 輪 | 問題 | 格式 | 引擎 | 模型 | RAG | 切片 | prompt | 沿用 | 首字 ms | tok/s | tokens | 停止 "
          "| 簡體 | 知識庫重疊 | 反問 | 照抄標頭 | 同上一輪 | � |")
    print("| --- | ---: | --- | --- | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | --- "
          "| ---: | ---: | :---: | :---: | ---: | ---: |")
    for d in sorted(root.iterdir()):
        path = d / "result.json"
        if not path.exists():
            continue
        r = json.loads(path.read_text(encoding="utf-8"))
        cls = r["detections"][0]["class"] if r["detections"] else None
        version = str(r.get("appVersion", "—")).split("（")[0].split(" (")[0]
        # 參照：偵測到的病害的全部切片（RAG 開關對照時兩邊相同），再加上這一輪實際送出的切片
        # （沒有病徵時只有後者；「用藥要注意」會用到其他類的通用切片）
        group = {i for i in kb_text if cls and i.startswith(GROUP[cls])}
        previous = None  # 同一次匯出裡前一個模型回答的 3-gram
        for i, turn in enumerate(r["conversation"], 1):
            s = turn.get("stats") or {}
            rag = turn.get("rag") or {}
            answer = turn["answer"]
            q = (turn.get("displayQuestion") or "（自動）")[:12]
            state = "—" if not rag else ("沿用" if rag.get("reusedFromPrevious") else "開" if rag.get("enabled") else "關")
            if not turn.get("fromModel", True) or turn.get("failed"):
                note = turn.get("note") or ("失敗：" + answer[:30] if turn.get("failed") else "固定建議")
                print(f'| {d.name[16:]} | {i} | {q} | — | — | — | {state} | — | — | — | — | — | — | — | — | — | — | — | — | — | {note} |')
                continue
            fmt_name = prompt_format(turn.get("prompt"))
            # 0.7 以前沒有記錄引擎與模型：當時只有 fllama＋Qwen 官方
            runtime = RUNTIME.get(turn.get("runtime"), turn.get("runtime") or "fllama")
            model = MODEL.get(turn.get("model"), turn.get("model") or "Qwen 官方")
            ids = group | {x["id"] for x in rag.get("slices", [])}
            ref = set().union(*(trigrams(kb_text[x]) for x in ids)) if ids else set()
            grams = trigrams(to_trad(answer))
            overlap = len(grams & ref) / len(grams) if grams and ref else None
            copied = len(grams & previous) / len(grams) if grams and previous else None
            previous = grams
            asks_back = bool(ASK_BACK.search(answer))
            echoes = any(h in answer for h in HEADERS)
            slices = ",".join(x["id"] for x in rag.get("slices", [])) or "—"
            tps = s.get("decodeTokensPerSecond")
            garbled = answer.count("\ufffd")
            simplified = simplified_ratio(answer)
            print(f'| {d.name[16:]} | {i} | {q} | {fmt_name} | {runtime} | {model} | {state} | {slices} | {s.get("promptTokens", "—")} '
                  f'| {s.get("reusedTokens") if s.get("reusedTokens") is not None else "—"} | {s.get("firstTokenMs", "—")} '
                  f'| {fmt(tps, 1)} | {s.get("tokens", "—")} | {s.get("stopReason") or "—"} | {simplified:.0%} '
                  f'| {"—" if overlap is None else f"{overlap:.0%}"} | {"✗" if asks_back else ""} | {"✗" if echoes else ""} '
                  f'| {"—" if copied is None else f"{copied:.0%}"} | {garbled} |')

            g = summary[(version, fmt_name, runtime, model, "開" if rag.get("enabled") else "關")]
            g["turns"].append(1)
            # 第 1 輪是辨識後的自動提問（prompt 只有 system 前綴在快取裡），追問通常沿用上一輪的快取
            g["first_auto" if turn.get("displayQuestion") is None else "first_follow"].append(s.get("firstTokenMs"))
            g["tps"].append(tps)
            g["prompt_tps"].append(
                (s["promptTokens"] - (s.get("reusedTokens") or 0)) * 1000 / s["firstTokenMs"]
                if s.get("promptTokens") and s.get("firstTokenMs") and s.get("reusedTokens") is not None else None)
            g["simplified"].append(simplified)
            g["overlap"].append(overlap)
            g["garbled"].append(garbled)
            g["limit"].append(1 if s.get("stopReason") == "長度上限" else 0)
            g["asks_back"].append(asks_back)
            g["echoes"].append(echoes)
            if copied is not None:
                g["copied"].append(copied)

    if not summary:
        return
    print()
    print("依 App 版本 × prompt 格式 × 引擎 × 模型 × RAG 彙整（中位數；prompt tok/s 只算重新計算的部分，fllama 不回報沿用數所以留空；"
          "同上一輪 > 50% 的輪數／有前一個回答的輪數）")
    print()
    print("| 版本 | 格式 | 引擎 | 模型 | RAG | 輪數 | 自動提問首字 ms | 追問首字 ms | prompt tok/s | 解碼 tok/s | 簡體 | 知識庫重疊 "
          "| 反問 | 照抄標頭 | 同上一輪 > 50% | � 合計 | 碰到長度上限 |")
    print("| --- | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for (version, fmt_name, runtime, model, rag_state), g in sorted(summary.items()):
        overlap = median(g["overlap"])
        copied = f'{sum(1 for c in g["copied"] if c > 0.5)}/{len(g["copied"])}'
        print(f'| {version} | {fmt_name} | {runtime} | {model} | {rag_state} | {len(g["turns"])} | {fmt(median(g["first_auto"]))} '
              f'| {fmt(median(g["first_follow"]))} | {fmt(median(g["prompt_tps"]), 1)} | {fmt(median(g["tps"]), 1)} '
              f'| {median(g["simplified"]):.0%} | {"—" if overlap is None else f"{overlap:.0%}"} '
              f'| {sum(g["asks_back"])} | {sum(g["echoes"])} | {copied} | {sum(g["garbled"])} | {sum(g["limit"])} |')


if __name__ == "__main__":
    main()
