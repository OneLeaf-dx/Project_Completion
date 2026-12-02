"""從 v5.7 test 每類挑一張電腦端判對的圖，輸出預期結果（expected.json），供 App 實機對照。

照 App 的流程在電腦上推論 v13 ONNX（用 OpenCV DNN；這台開發機的應用程式控制原則擋住 torch，
ultralytics 不能用）：依 EXIF 轉正 → 長邊超過 1280 時縮到 1280 → letterbox 640、置中補灰 114
→ RGB/255 NCHW → 門檻 0.25。框座標是解碼後（≤1280）照片上的像素，與 App 開發者模式同一座標系。

挑選規則：每類取檔名排序後第一張「電腦端最高分類別正確且信心度 ≥ 0.5」的圖；
再補一張直拍（轉正後高 > 寬）與一張電腦端沒有任何框的背景圖。輸出的檔名加 01–11 前綴。

用法（需要 numpy、Pillow、opencv-python，detection 庫的 .venv 已有）：
  python pick_test_samples.py <輸出資料夾> [--detection <detection 庫路徑>]
"""
import argparse
import glob
import json
import os
import shutil
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageOps

NAMES = ["Oily_Spot", "Canker", "Sooty_Mold", "Black_Spot", "Scale_Insect",
         "Citrus_Leaf_Miner", "Thrips", "Aphid", "Thrips_Damage"]
ZH = ["油斑病", "潰瘍病", "煤煙病", "黑點病", "介殼蟲", "潛葉蛾", "薊馬", "蚜蟲", "薊馬葉害"]

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument("out", help="輸出資料夾（測試圖與 expected.json）")
parser.add_argument("--detection", default=str(Path(__file__).resolve().parents[3] / "detection"),
                    help="detection 庫路徑（預設為與 APP 同層的 detection）")
args = parser.parse_args()

ROOT = f"{args.detection}/Datasets/2_處理與切分/v5.7/test"
net = cv2.dnn.readNetFromONNX(f"{args.detection}/weight/best/v13/v13__fp32__i640__e2e1.onnx")


def predict(path):
    img = ImageOps.exif_transpose(Image.open(path)).convert("RGB")
    w, h = img.size
    if max(w, h) > 1280:
        s = 1280 / max(w, h)
        img = img.resize((round(w * s), round(h * s)), Image.BILINEAR)
    dw, dh = img.size
    src = np.asarray(img)
    scale = min(640 / dw, 640 / dh)
    nw, nh = round(dw * scale), round(dh * scale)
    px, py = (640 - nw) // 2, (640 - nh) // 2
    canvas = np.full((640, 640, 3), 114, np.uint8)
    canvas[py:py + nh, px:px + nw] = cv2.resize(src, (nw, nh), interpolation=cv2.INTER_LINEAR)
    net.setInput(canvas.transpose(2, 0, 1)[None].astype(np.float32) / 255.0)
    dets = []
    for x1, y1, x2, y2, conf, k in net.forward()[0]:
        if conf <= 0.25:
            continue
        box = [(x1 - px) / scale, (y1 - py) / scale, (x2 - px) / scale, (y2 - py) / scale]
        box = [round(min(max(v, 0), lim)) for v, lim in zip(box, (dw, dh, dw, dh))]
        dets.append({"cls": NAMES[int(k)], "conf": round(float(conf), 3), "box": box})
    dets.sort(key=lambda d: -d["conf"])
    return (w, h), (dw, dh), dets


def gt(path):
    lab = path.replace("images", "labels").rsplit(".", 1)[0] + ".txt"
    if not os.path.exists(lab):
        return []
    lines = [l.split() for l in open(lab, encoding="utf-8").read().splitlines() if l.strip()]
    return [NAMES[int(l[0])] for l in lines]


picked = []
for cls in NAMES:
    # Thrips_* 也會比對到 Thrips_Damage_*，要排除
    files = [f for f in sorted(glob.glob(f"{ROOT}/images/{cls}_*.jpg"))
             if os.path.basename(f)[len(cls) + 1:].split(".")[0].isdigit()]
    for f in files:
        size, dec, dets = predict(f)
        if dets and dets[0]["cls"] == cls and dets[0]["conf"] >= 0.5:
            picked.append((f, cls, size, dec, dets))
            break
    else:
        print(f"⚠️ {cls} 找不到電腦端判對的圖")

# 直拍：已挑的圖都不是縱向時，再找一張轉正後高 > 寬、長邊 ≥ 1280 且判對的圖
if not any(p[2][1] > p[2][0] for p in picked):
    for f in sorted(glob.glob(f"{ROOT}/images/*.jpg")):
        w, h = ImageOps.exif_transpose(Image.open(f)).size
        name = os.path.basename(f)
        cls = next((c for c in sorted(NAMES, key=len, reverse=True) if name.startswith(c + "_")), None)
        if h > w and h >= 1280 and cls:
            size, dec, dets = predict(f)
            if dets and dets[0]["cls"] == cls and dets[0]["conf"] >= 0.5:
                picked.append((f, cls, size, dec, dets))
                break

for f in sorted(glob.glob(f"{ROOT}/images/Background_*.jpg")):
    size, dec, dets = predict(f)
    if not dets:
        picked.append((f, "Background", size, dec, dets))
        break

os.makedirs(args.out, exist_ok=True)
rows = []
for i, (f, cls, size, dec, dets) in enumerate(picked, 1):
    name = f"{i:02d}_{os.path.basename(f)}"
    shutil.copy2(f, f"{args.out}/{name}")
    orientation = Image.open(f).getexif().get(0x0112, 1)
    rows.append({"file": name, "gt": gt(f), "size": size, "decoded": dec,
                 "exifOrientation": orientation, "pc": dets})

json.dump(rows, open(f"{args.out}/expected.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
for r in rows:
    gt_zh = "、".join(sorted({ZH[NAMES.index(c)] for c in r["gt"]})) or "無（背景）"
    top = r["pc"][0] if r["pc"] else None
    exif = f'｜EXIF 方向 {r["exifOrientation"]}' if r["exifOrientation"] != 1 else ''
    print(f'{r["file"]}｜{r["size"][0]}×{r["size"][1]}→{r["decoded"][0]}×{r["decoded"][1]}{exif}'
          f'｜標註 {gt_zh}（{len(r["gt"])} 框）｜電腦 {len(r["pc"])} 框'
          + (f'，最高 {ZH[NAMES.index(top["cls"])]} {top["conf"] * 100:.1f}% {top["box"]}' if top else ''))
