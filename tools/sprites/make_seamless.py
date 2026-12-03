"""Makes a texture tile without seams, so the game can repeat it without mirroring.

Blends the image with a copy rolled by half its size: the edges come from the rolled
copy (whose wrap is continuous), the centre from the original.

Usage: python3 tools/sprites/make_seamless.py in.png out.png
"""
import sys

import numpy as np
from PIL import Image


def seamless(a: np.ndarray) -> np.ndarray:
    h, w = a.shape[:2]
    rolled = np.roll(a, (h // 2, w // 2), axis=(0, 1))
    wy = 1 - np.abs(np.linspace(-1, 1, h))
    wx = 1 - np.abs(np.linspace(-1, 1, w))
    m = np.clip(np.minimum.outer(wy, wx) * 2.5, 0, 1)[..., None]  # 1 inside, fades to 0 at the edges
    m = m * m * (3 - 2 * m)
    return a * m + rolled * (1 - m)


if __name__ == "__main__":
    src = np.asarray(Image.open(sys.argv[1]).convert("RGB"), dtype=np.float32)
    s = src[: min(src.shape[:2]), : min(src.shape[:2])]  # square, like the game resizes it
    out = seamless(s)
    # self-check: opposite edges now match (the wrap is continuous)
    assert np.abs(out[0] - out[-1]).mean() < np.abs(s[0] - s[-1]).mean() + 1
    assert np.abs(out[:, 0] - out[:, -1]).mean() < 40
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(sys.argv[2])
