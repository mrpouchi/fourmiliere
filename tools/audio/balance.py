#!/usr/bin/env python3
"""Sets the vol of every part and the gain of every track from the wanted loudness (needs numpy).

  godot --headless --path . -s res://tools/audio/render.gd -- DIR all stems
  tools/audio/balance.py DIR [track ...]           part volumes and track gains
  tools/audio/balance.py --gain DIR [track ...]    track gains only (no stems needed)

TARGET is loudness in LU relative to the whole track, measured while the part plays. A track ends at LEVEL LUFS.
"""
import re
import sys

from measure import load, lufs

LEVEL = -20.0
TARGET = {
    "title": {"theme": -3.5, "celesta": -11, "kalimba": -9.5, "harp": -13, "bass": -8, "strings": -10, "choir": -11, "steps": -30, "feet": -16},
    "floor1": {"riff": -6.5, "tune": -4.5, "digger": -6, "kalimba": -10, "plucks": -12.5, "bass": -6.5, "strings": -14, "hand": -8.5,
               "shaker": -21, "log": -17, "cricket": -24},
    "floor2": {"drops": -5, "theme": -5, "celesta": -12, "marimba": -10.5, "bass": -8.5, "choir": -7.5, "high choir": -12, "water": -21,
               "log": -22, "hand": -13},
    "floor3": {"ostinato": -8, "tune": -5.5, "bell": -14, "wasps": -6, "horns": -9, "tension": -12, "drone": -14, "bows": -7,
               "scatter": -9, "bass": -9, "taiko": -8, "ticks": -22, "cricket": -21, "plate": -20},
    "boss": {"bows": -6.5, "octave": -12, "horns": -5, "horns below": -11, "plea": -5.5, "chords": -13, "cimbalom": -12, "taiko": -6.5,
             "hand": -11, "shaker": -19, "ticks": -22, "plate": -17},
    "final": {"theme": -4.5, "theme high": -10, "wasps": -6, "bows": -8, "run": -11.5, "horns below": -12, "chords": -13, "choir": -10,
              "drone": -15, "taiko": -7.5, "hand": -12, "shaker": -19, "plate": -17},
    "shop": {"bassoon": -5, "celesta": -7, "oom": -7, "pah": -11, "ticks": -22, "shaker": -23, "cricket": -23},
    "over": {"music box": -4, "harp": -8, "choir": -8, "bass": -10},
    "win": {"tune": -4.5, "celesta": -11, "marimba": -8, "bass": -7.5, "strings": -12, "choir": -12, "hand": -9.5, "shaker": -20, "steps": -28},
}


def main(folder, tracks, gain_only):
    for track in tracks or TARGET:
        path = f"src/audio/music/scores/{track}.gd"
        text = open(path).read()
        level = lufs(*load(f"{folder}/{track}.wav"))
        for part, want in ({} if gain_only else TARGET[track]).items():
            now = lufs(*load(f"{folder}/{track}.{part.replace(' ', '_')}.wav")) - level
            hit = re.search(r'(\{"name": "%s", .*?"vol": )(-?[\d.]+)' % re.escape(part), text)
            text = text[:hit.start(2)] + f"{float(hit[2]) + want - now:.1f}" + text[hit.end(2):]
        gain = re.search(r'"gain": (-?[\d.]+)', text)
        text = text[:gain.start(1)] + f"{float(gain[1]) + LEVEL - level:.1f}" + text[gain.end(1):]
        open(path, "w").write(text)
        print(f"{track}: was {level:.1f} LUFS")


args = sys.argv[1:]
only = args[0] == "--gain"
main(args[only], args[only + 1:], only)
