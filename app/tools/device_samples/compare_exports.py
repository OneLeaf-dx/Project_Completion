"""比對 App 匯出的結果（開發者模式「匯出本次結果」）與電腦端的預期結果（expected.json）。

用法（只用到 Python 標準函式庫）：
  adb pull /sdcard/Download/OneLeaf <本機資料夾>
  python compare_exports.py <本機資料夾> [--expected expected.json]

以照片原檔名（例如 02_Canker_00000.jpg）對應 expected.json；同一張圖匯出多次時預設只看最新一次，
加 --all 列出每一次。有些手機的相簿會把檔名換成編號（例如 1000006256.png），這時改用匯出資料夾裡
那張照片的內容（SHA-256）對應 testing/images/ 的測試圖。
框的配對：同類別且 IoU ≥ 0.5，依信心度由高到低一對一配對。電腦端的框先用該次匯出的門檻篩過
（expected.json 只存了 0.25 以上的框，門檻調到 0.25 以下時電腦端會少算）。
電腦端是 fp32@640；App 換了模型時差異是預期的，表格會標出「參數已調整」。
不比「最高分的框」：前幾名分數接近時（例如 87.9% 與 87.5%），兩邊排第一的可能是不同病斑。
電腦端用 PIL 解碼再縮到 1280，手機用 Android 解碼器直接解到 1280，像素略有不同；
大框罩住一群小病斑這類模稜兩可的框，分數可能差到 20 個百分點，位置仍相同。
"""
import argparse
import hashlib
import json
import sys
from pathlib import Path

ZH = {"Oily_Spot": "油斑病", "Canker": "潰瘍病", "Sooty_Mold": "煤煙病", "Black_Spot": "黑點病",
      "Scale_Insect": "介殼蟲", "Citrus_Leaf_Miner": "潛葉蛾", "Thrips": "薊馬", "Aphid": "蚜蟲",
      "Thrips_Damage": "薊馬葉害"}


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def iou(a, b):
    ix = max(0, min(a[2], b[2]) - max(a[0], b[0]))
    iy = max(0, min(a[3], b[3]) - max(a[1], b[1]))
    inter = ix * iy
    union = (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - inter
    return inter / union if union > 0 else 0.0


def match(app, pc, threshold=0.5):
    """回傳一對一配對的 (app 框, 電腦框) 清單"""
    used, pairs = set(), []
    for a in sorted(app, key=lambda d: -d["score"]):
        best, best_iou = None, threshold
        for j, p in enumerate(pc):
            if j in used or p["cls"] != a["class"]:
                continue
            v = iou(a["boxPx"], p["box"])
            if v >= best_iou:
                best, best_iou = j, v
        if best is not None:
            used.add(best)
            pairs.append((a, pc[best]))
    return pairs


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("exports", type=Path, help="adb pull 下來的 Download/OneLeaf 資料夾")
    parser.add_argument("--expected", type=Path, default=Path(__file__).with_name("expected.json"))
    parser.add_argument("--all", action="store_true", help="同一張圖匯出多次時全部列出（預設只看最新一次）")
    parser.add_argument("--images", type=Path, default=Path(__file__).resolve().parents[2] / "testing" / "images",
                        help="測試圖資料夾，檔名對不上時用照片內容對應（預設為 testing/images）")
    args = parser.parse_args()

    expected = {e["file"]: e for e in json.loads(args.expected.read_text(encoding="utf-8"))}
    by_content = {sha256(p.read_bytes()): p.name for p in args.images.glob("*.jpg")}
    exports = []  # (資料夾名, record)，資料夾名以時間開頭，排序後較新的在後
    for path in sorted(args.exports.glob("*/result.json")):
        record = json.loads(path.read_text(encoding="utf-8"))
        name = record["photo"]["name"]
        if name not in expected:
            # 相簿換過檔名：用匯出的原圖認回是哪一張測試圖
            for photo in path.parent.iterdir():
                if photo.name not in ("result.json", "report.txt") and sha256(photo.read_bytes()) in by_content:
                    record["photo"]["name"] = by_content[sha256(photo.read_bytes())]
                    break
        exports.append((path.parent.name, record))
    if not args.all:
        latest = {record["photo"]["name"]: (folder, record) for folder, record in exports}
        exports = sorted(latest.values(), key=lambda e: e[1]["photo"]["name"])

    print("| 匯出 | 參數 | App 框數 | 電腦框數 | 配對 | 最高分類別（App／電腦） | 配對框平均 IoU | 分數最大差 | 推論 |")
    print("| --- | --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |")
    unmatched, seen = [], set()
    for folder, record in exports:
        name = record["photo"]["name"]
        exp = expected.get(name)
        if exp is None:
            unmatched.append(name)
            continue
        seen.add(name)
        threshold = record["params"].get("scoreThreshold", 0.25)
        app = record["detections"]
        pc = [p for p in exp["pc"] if p["conf"] > threshold]
        changes = record["params"].get("changesFromDefault") or []
        params = "預設" if not changes else "⚠️ " + "、".join(changes)
        pairs = match(app, pc)
        top_app, top_pc = (app[0] if app else None), (pc[0] if pc else None)
        cls = f'{ZH.get(top_app["class"], "—") if top_app else "—"}／{ZH.get(top_pc["cls"], "—") if top_pc else "—"}'
        if top_app and top_pc and top_app["class"] != top_pc["cls"]:
            cls = "❌ " + cls
        mean_iou = f'{sum(iou(a["boxPx"], p["box"]) for a, p in pairs) / len(pairs):.3f}' if pairs else "—"
        max_diff = f'{max(abs(a["score"] - p["conf"]) for a, p in pairs) * 100:.1f}' if pairs else "—"
        inference = record.get("timingsMs", {}).get("inference")
        print(f'| {folder if args.all else name} | {params} | {len(app)} | {len(pc)} | {len(pairs)} '
              f'| {cls} | {mean_iou} | {max_diff} | {inference if inference is not None else "—"} ms |')

    missing = sorted(set(expected) - seen)
    if missing:
        print(f"\n尚未匯出：{'、'.join(missing)}")
    if unmatched:
        print(f"不在 expected.json 裡（不是測試圖）：{'、'.join(unmatched)}")


if __name__ == "__main__":
    main()
