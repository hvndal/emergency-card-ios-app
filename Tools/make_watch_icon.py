#!/usr/bin/env python3
"""The Watch masks its icon to a circle, so this re-frames the iOS icon art inside that circle.
Run: python3 -I Tools/make_watch_icon.py"""
import json, math, pathlib
from PIL import Image, ImageChops

ROOT = pathlib.Path(__file__).resolve().parent.parent
src = Image.open(ROOT / "Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png").convert("RGB")
white = Image.new("RGB", src.size, "white")
mask = ImageChops.difference(src, white).convert("L").point(lambda v: 255 if v > 24 else 0)
box = mask.getbbox()
art = src.crop(box)
w, h = art.size
farthest = 0.0
m = mask.crop(box).load()
for y in range(0, h, 2):
    for x in range(0, w, 2):
        if m[x, y]:
            farthest = max(farthest, math.hypot(x - w / 2, y - h / 2))
scale = 468 / farthest                      # circle radius is 512; keep a margin
art = art.resize((round(w * scale), round(h * scale)), Image.LANCZOS)
out = Image.new("RGB", (1024, 1024), "white")
out.paste(art, ((1024 - art.width) // 2, (1024 - art.height) // 2))

folder = ROOT / "WatchApp/Assets.xcassets/AppIcon.appiconset"
folder.mkdir(parents=True, exist_ok=True)
out.save(folder / "watch-1024.png")
(folder / "Contents.json").write_text(json.dumps({
    "images": [{"filename": "watch-1024.png", "idiom": "universal", "platform": "watchos", "size": "1024x1024"}],
    "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
(folder.parent / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
print(f"watch icon written, art scaled {scale:.2f}")
