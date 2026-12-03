"""Cuts a square 3x3 (or COLSxROWS) Gemini icon sheet into assets/sprites/icon_<id>.png (128 px).

Usage: python3 -I tools/sprites/split_icons.py <sheet> <id1,id2,...> [cols rows]
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from key_sprite import key_image

sheet, ids = sys.argv[1], sys.argv[2].split(",")
cols, rows = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (3, 3)
sh = Image.open(sheet).convert("RGB")
key = "%02x%02x%02x" % sh.getpixel((4, 4))
w, h = sh.size[0] / cols, sh.size[1] / rows
for n, i in enumerate(ids):
    if i == "-":
        continue
    c, r = n % cols, n // cols
    key_image(sh.crop((round(c * w), round(r * h), round((c + 1) * w), round((r + 1) * h))), key, 128).save("assets/sprites/icon_%s.png" % i)
print("ok", len(ids), key)
