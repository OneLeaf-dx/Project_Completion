# -*- coding: utf-8 -*-
"""從 assets/icon/source/New_icon01.jpeg 產生 App 圖示與首頁標誌（App 0.12.0）。

  python tools/brand/make_icons.py        → assets/icon/ 下的 PNG，接著執行 dart run flutter_launcher_icons

原圖是 1024×1024 的 JPEG：深綠底（約 #104030）上一顆黃色柑橘（約 #F4CF4D），沒有透明度。
以底色與柑橘黃為兩端，把每個像素投影到兩色之間當作不透明度（邊緣保留反鋸齒），去背後重新置中：
  app_icon.png              1024，底色滿版＋柑橘約占 70%（iOS 與舊版 Android；iOS 不能有透明度）
  adaptive_foreground.png   1024 透明底：Android 8 起的 adaptive icon 前景。系統會裁成圓形或其他形狀，
                            只有中間 66/108 的圓保證看得到；原圖的葉尖會被切掉，所以把主體縮到這個圓內
  home_mark.png             512 透明底、緊貼主體：首頁放在深綠圓角底上
背景色寫在 pubspec.yaml 的 adaptive_icon_background 與 lib/app.dart 的 brandGreen。
"""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.abspath(os.path.join(HERE, '..', '..'))
SOURCE = os.path.join(APP, 'assets', 'icon', 'source', 'New_icon01.jpeg')
OUT = os.path.join(APP, 'assets', 'icon')

GREEN = (0x10, 0x40, 0x30)  # 底色，與 pubspec.yaml、lib/app.dart 相同
YELLOW = (0xF4, 0xCF, 0x4D)
SAFE_RADIUS = 33 / 108  # adaptive icon 一定看得到的圓（半徑相對於邊長）
MARGIN = 0.96  # 前景離安全圓邊緣再留一點


def alpha_mask(img):
    """每個像素在「底色 → 柑橘黃」之間的位置當作不透明度"""
    bg, fg = GREEN, YELLOW
    d = [f - b for f, b in zip(fg, bg)]
    dd = sum(x * x for x in d)
    px = img.load()
    w, h = img.size
    mask = Image.new('L', (w, h))
    mp = mask.load()
    for y in range(h):
        for x in range(w):
            p = px[x, y]
            t = sum((p[i] - bg[i]) * d[i] for i in range(3)) / dd
            mp[x, y] = max(0, min(255, round(t * 255)))
    return mask


def solid(mask, color):
    layer = Image.new('RGBA', mask.size, color + (255,))
    layer.putalpha(mask)
    return layer


def place(sprite, size, scale_to_radius=None, scale_to_width=None):
    """把去背後的主體縮放並置中到 size×size 的透明畫布"""
    if scale_to_radius is not None:
        # 以主體中心算最遠的不透明像素，縮到這個半徑內
        w, h = sprite.size
        cx, cy = w / 2, h / 2
        a = sprite.getchannel('A').load()
        far = max(((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                  for y in range(0, h, 2) for x in range(0, w, 2) if a[x, y] > 32)
        scale = scale_to_radius * size / far
    else:
        scale = scale_to_width * size / max(sprite.size)
    resized = sprite.resize((round(sprite.width * scale), round(sprite.height * scale)), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(resized, ((size - resized.width) // 2, (size - resized.height) // 2))
    return canvas


def main():
    src = Image.open(SOURCE).convert('RGB')
    mask = alpha_mask(src)
    box = mask.point(lambda v: 255 if v > 128 else 0).getbbox()
    pad = 8
    box = (max(box[0] - pad, 0), max(box[1] - pad, 0), min(box[2] + pad, src.width), min(box[3] + pad, src.height))
    print(f'主體範圍 {box}（原圖 {src.size}）')
    fruit = solid(mask, YELLOW).crop(box)

    foreground = place(fruit, 1024, scale_to_radius=SAFE_RADIUS * MARGIN)
    foreground.save(os.path.join(OUT, 'adaptive_foreground.png'))

    legacy = Image.new('RGBA', (1024, 1024), GREEN + (255,))
    legacy.alpha_composite(place(fruit, 1024, scale_to_width=0.70))
    legacy.convert('RGB').save(os.path.join(OUT, 'app_icon.png'))

    place(fruit, 512, scale_to_width=1.0).save(os.path.join(OUT, 'home_mark.png'))
    for name in ('app_icon.png', 'adaptive_foreground.png', 'home_mark.png'):
        path = os.path.join(OUT, name)
        print(f'{name}: {Image.open(path).size}，{os.path.getsize(path) // 1024} KB')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
