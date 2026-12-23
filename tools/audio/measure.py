#!/usr/bin/env python3
"""Measures the WAV files written by the audio tools (needs numpy).

  measure.py a.wav b.wav ...      loudness, peak, crest, DC, loop seam, spectral balance, stereo width
  measure.py --mix dir track      loudness of each stem of a track, relative to the whole
  measure.py --tune dir           error in cents of the single notes written by render_notes.gd
  measure.py --pic out.png a.wav  spectrogram (log frequency), needs Pillow
"""
import glob
import sys
import wave

import numpy as np

BANDS = [(20, 80), (80, 250), (250, 800), (800, 2500), (2500, 6000), (6000, 16000)]


def load(path):
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()) / 32768.0
        return x, w.getframerate()


def k_weight(x, sr):
    """BS.1770 weighting applied in the frequency domain."""
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / sr)
    s = 2j * np.pi * f
    w0, q0 = 2 * np.pi * 1681.97, 0.7071752
    vh, vb = 10 ** (3.99984 / 20), 10 ** (3.99984 / 20 * 0.4996667)
    shelf = (vh * s**2 + vb * w0 / q0 * s + w0**2) / (s**2 + w0 / q0 * s + w0**2)
    w1, q1 = 2 * np.pi * 38.135, 0.5003270
    high = s**2 / (s**2 + w1 / q1 * s + w1**2)
    return np.fft.irfft(np.fft.rfft(x, axis=0) * (shelf * high)[:, None], n, axis=0)


def lufs(x, sr, gated=True):
    y = k_weight(x, sr)
    if x.shape[1] == 1:
        y = np.repeat(y, 2, axis=1) / np.sqrt(2)
    size, hop = int(0.4 * sr), int(0.1 * sr)
    if len(y) <= size:
        return -0.691 + 10 * np.log10((y**2).sum() / len(y) + 1e-12)
    e = np.array([(y[i:i + size] ** 2).mean(0).sum() for i in range(0, len(y) - size, hop)])
    if gated:
        e = e[e > 10 ** (-6.93)]
        if not len(e):
            return -99.0
        e = e[e > e.mean() / 10]
    return -0.691 + 10 * np.log10(e.mean() + 1e-12)


def balance(x, sr):
    p = np.abs(np.fft.rfft(x.mean(1))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / sr)
    whole = p.sum() + 1e-12
    return [10 * np.log10(p[(f >= a) & (f < b)].sum() / whole + 1e-9) for a, b in BANDS]


def report(path):
    x, sr = load(path)
    db = lambda v: 20 * np.log10(v + 1e-9)
    step = np.abs(np.diff(x[:, 0]))
    seam = abs(x[0, 0] - x[-1, 0]) / (np.percentile(step, 99) + 1e-9)
    side = db(np.sqrt(((x[:, 0] - x[:, -1]) ** 2).mean())) - db(np.sqrt(((x[:, 0] + x[:, -1]) ** 2).mean()))
    name = path.split("/")[-1]
    print(f"{name:26s} {len(x) / sr:6.2f}s LUFS {lufs(x, sr):6.1f} peak {db(np.abs(x).max()):5.1f} rms {db(np.sqrt((x**2).mean())):6.1f} "
          f"dc {x.mean():+.4f} seam {seam:4.1f} side {side:5.1f} | " + " ".join(f"{b:5.1f}" for b in balance(x, sr)))


def mix(folder, track):
    x, sr = load(f"{folder}/{track}.wav")
    whole = lufs(x, sr)
    print(f"{track} {whole:.1f} LUFS; stems relative to it, then their spectral balance {BANDS}")
    for p in sorted(glob.glob(f"{folder}/{track}.*.wav")):
        s, _ = load(p)
        print(f"  {p.split('.')[-2]:14s} {lufs(s, sr) - whole:6.1f}  | " + " ".join(f"{b:5.1f}" for b in balance(s, sr)))


def tune(folder):
    for path in sorted(glob.glob(f"{folder}/*.wav")):
        inst, midi = path.split("/")[-1][:-4].rsplit("_", 1)
        want = 440 * 2 ** ((int(midi) - 69) / 12)
        x, sr = load(path)
        x = x[int(0.06 * sr):, 0]
        x = x[:int(1.0 * sr)]
        spec = np.abs(np.fft.rfft(x * np.hanning(len(x)), 1 << 21))
        f = np.fft.rfftfreq(1 << 21, 1 / sr)
        near = (f > want * 0.94) & (f < want * 1.06)
        got = f[near][spec[near].argmax()]
        print(f"{inst:10s} {midi:>3s} {want:7.1f} Hz  {1200 * np.log2(got / want):+6.1f} cents, fundamental {20 * np.log10(spec[near].max() / spec.max()):5.1f} dB")


def picture(out, path):
    from PIL import Image
    x, sr = load(path)
    mono, n = x.mean(1), 4096
    cols = 1400
    at = np.linspace(0, max(1, len(mono) - n), cols).astype(int)
    pad = np.pad(mono, (0, n))
    spec = np.array([np.abs(np.fft.rfft(pad[i:i + n] * np.hanning(n))) for i in at])
    f = np.geomspace(40, sr / 2 - 100, 500)
    grid = np.array([np.interp(f, np.fft.rfftfreq(n, 1 / sr), row) for row in spec]).T[::-1]
    db = np.clip((20 * np.log10(grid + 1e-6) + 40) / 80, 0, 1)
    rgb = np.stack([db**0.8, db**1.6, 0.35 * db + 0.3 * db**4], -1)
    Image.fromarray((rgb * 255).astype("uint8")).save(out)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "--mix":
        mix(a[1], a[2])
    elif a[0] == "--tune":
        tune(a[1])
    elif a[0] == "--pic":
        picture(a[1], a[2])
    else:
        for path in a:
            report(path)
