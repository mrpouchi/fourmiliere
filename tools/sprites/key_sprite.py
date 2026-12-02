"""Turns a Gemini sprite on a flat green (or magenta) background into a clean transparent PNG.

Usage: python3 -I tools/sprites/key_sprite.py <in> <out.png> [--size 128] [--key 00ff00]
Removes the key colour (soft edge), cleans the colour fringe, crops to the sprite and
resizes so the longest side is --size pixels.
"""
import sys
from PIL import Image

def main():
    args = sys.argv[1:]
    src, dst = args[0], args[1]
    size = int(args[args.index("--size") + 1]) if "--size" in args else 128
    key = args[args.index("--key") + 1] if "--key" in args else "00ff00"
    kr, kg, kb = (int(key[i:i + 2], 16) for i in (0, 2, 4))
    im = Image.open(src).convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            d = ((r - kr) ** 2 + (g - kg) ** 2 + (b - kb) ** 2) ** 0.5
            if d < 90:
                px[x, y] = (0, 0, 0, 0)
            elif d < 150:  # soft edge, and pull the key colour out of the fringe
                k = (d - 90) / 60
                if kg > kr and kg > kb:
                    g = min(g, max(r, b) + 20)
                else:
                    r, b = min(r, g + 20), min(b, g + 20)
                px[x, y] = (r, g, b, int(255 * k))
            elif kr > kg and r > g + 15 and b > g + 15 and r + g + b < 330:
                px[x, y] = (r, g, min(b, g), a)  # magenta bleeding into the dark outline
    box = im.getbbox()
    if box:
        im = im.crop(box)
    s = size / max(im.size)
    im = im.resize((max(1, round(im.size[0] * s)), max(1, round(im.size[1] * s))), Image.LANCZOS)
    im.save(dst)
    print("ok", dst, im.size)

main()
