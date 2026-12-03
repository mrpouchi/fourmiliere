"""Cuts a Gemini sprite sheet (a grid of sprites on one flat background) into transparent PNGs.

Usage: python3 -I tools/sprites/split_sheet.py <sheet> <cols> <rows> <id1,id2,...> [--size 256] [--out assets/sprites]
The key colour is measured from the sheet's top-left corner. Ids fill the grid row by row; "-" skips a cell.
"""
import os
import sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from key_sprite import key_image


def main():
    a = sys.argv[1:]
    sheet, cols, rows, ids = Image.open(a[0]).convert("RGB"), int(a[1]), int(a[2]), a[3].split(",")
    size = int(a[a.index("--size") + 1]) if "--size" in a else 256
    out = a[a.index("--out") + 1] if "--out" in a else "assets/sprites"
    key = "%02x%02x%02x" % sheet.getpixel((4, 4))
    w, h = sheet.size[0] / cols, sheet.size[1] / rows
    assert len(ids) <= cols * rows, "more ids than cells"
    for n, sid in enumerate(ids):
        if sid == "-":
            continue
        c, r = n % cols, n // cols
        cell = sheet.crop((round(c * w), round(r * h), round((c + 1) * w), round((r + 1) * h)))
        im = key_image(cell, key, size)
        im.save(os.path.join(out, sid + ".png"))
        print("ok", sid, im.size)


if __name__ == "__main__":
    main()
