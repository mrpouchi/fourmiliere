extends RefCounted
## Floor 3, the wasps' nest: seven quavers a bar (2 + 2 + 3) on an E that never stops buzzing. The theme is
## here with its steps crushed, E F G Bb A F: the wasps' answer to the colony. 120 bpm, 32 bars, 56 s.

const WASP := "e4/2 f4/2 g4/4! bb4/2 a4/4 | f4/14 | e4/2 f4/2 g4/4! bb4/2 a4/4 | b4/8 c5/6"
const CH_A := "e2,b2/14"
const CH_B := "e3,g#3,b3,d4/14 | f3,a3,c4,f4 | e3,g#3,b3,d4 | f3,a3,c4,f4 | g3,bb3,d4,f4 | f3,a3,c4,f4 | e3,b3,e4,g4 | f3,a3,c4,f4/8 e3,b3,e4,g#4/6"
const CH_C := "f3,c4,e4,a4/14 | ~ | e3,b3,d4,g4 | ~ | f3,c4,eb4,a4 | ~ | b2,f3,a3,d#4 | ~"
const CH_D := "e3,b3,e4,g4/14 | f3,a3,c4,f4 | e3,b3,e4,g4 | g3,b3,e4,g4/8 a3,c4,e4,a4/6"
const LOW := "e2/4! e2/4 e2/2 f2/2 e2/2"

const SCORE := {
	"bpm": 120.0, "steps": 14, "beat": 4, "gain": 7.7,
	"hall": {"size": 0.6, "decay": 1.1, "damp": 0.4, "wet": -11.0},
	"form": "A B C D", "bars": {"A": 8, "B": 8, "C": 8, "D": 8},
	"parts": [
		{"name": "ostinato", "inst": &"cimbalom", "vol": -17.9, "pan": -0.3, "send": -9.0, "loose": 0.004, "notes": {
			"A": "e3/2! b3/1? b3? f3/2! c4/1? c4? e3/2! b3/2? g#3/2",
			"B": "e3/2! b3/1? b3? e3/2! d4/1? d4? g#3/2! b3/2? e3/2 | f3/2! c4/1? c4? f3/2! e4/1? e4? a3/2! c4/2? f3/2",
			"D": "e3/2! b3/1? b3? e3/2! b3/1? b3? e4/2! b3/2? g3/2 | f3/2! c4/1? c4? f3/2! c4/1? c4? a3/2! c4/2? f3/2"}},
		{"name": "tune", "inst": &"cimbalom", "vol": -11.5, "pan": 0.25, "send": -7.0, "shift": 0, "notes": {
			"B": "g#4/4! b4/4 d5/2 c5/2 b4/2 | c5/4! a4/4 f4/6 | g#4/4! b4/4 e5/2 d5/2 c5/2 | a4/4! c5/4 f5/6 | d5/4! bb4/4 g4/2 a4/2 bb4/2 | a4/4! f4/4 c5/6 | e5/2 f5/2 g5/4! bb5/2 a5/4 | f5/8 e5/6"}},
		{"name": "bell", "inst": &"bell", "vol": -17.6, "pan": 0.45, "send": -5.0, "notes": {
			"B": "b5/14 | a5 | b5 | c6 | bb5 | a5 | g5 | f5/8 e5/6",
			"C": "e6/14? | -/8 b5/6? | d6/14? | -/14 | eb6/14? | -/8 c6/6? | b5/14? | -/14"}},
		{"name": "wasps", "inst": &"tremolo", "vol": -17.1, "pan": 0.1, "send": -8.0, "shift": 12, "notes": {
			"A": "-/14 | -/14 | -/14 | -/14 | " + WASP,
			"D": WASP + " | e4/2 f4/2 g4/4! bb4/2 a4/4 | f4/8 a4/6 | b4/4 c5/4 d5/6! | b4/14"}},
		{"name": "horns", "inst": &"horn", "vol": -20.4, "pan": -0.12, "send": -8.0, "notes": {
			"D": "e3/8 b2/6 | f3/8 c3/6 | e3/8 b2/6 | g3/8 a3/6"}},
		{"name": "tension", "inst": &"tremolo", "vol": -28.4, "send": -7.0, "long": true, "notes": {"B": CH_B, "C": CH_C, "D": CH_D}},
		{"name": "drone", "inst": &"wings", "vol": -27.2, "send": -12.0, "long": true, "notes": {
			"A": "e2,b2/14 | ~ | ~ | ~", "B": "e2,b2/14 | f2,c3 | e2,b2 | f2,c3 | g2,d3 | f2,c3 | e2,b2 | f2,c3/8 e2,b2/6", "C": "f2,c3/14 | ~ | e2,b2 | ~ | f2,c3 | ~ | b2,f3 | ~", "D": "e2,b2/14 | f2,c3 | e2,b2 | e2"}},
		{"name": "bows", "inst": &"bows", "vol": -15.7, "pan": 0.0, "send": -13.0, "loose": 0.004, "notes": {
			"A": LOW, "B": LOW + " | f2/4! f2/4 f2/2 c2/2 f2/2 | " + LOW + " | f2/4! f2/4 f2/2 c2/2 f2/2 | g2/4! g2/4 g2/2 d2/2 g2/2 | f2/4! f2/4 f2/2 c2/2 f2/2 | " + LOW + " | f2/4! f2/4 e2/2! e2/2 b1/2",
			"D": "e2/2! e2 e2! e2 e2! f2 e2 | f2! f2 f2! f2 f2! c2 f2 | e2! e2 e2! e2 e2! f2 e2 | g2! g2 g2! g2 a2! a2 b2"}},
		{"name": "scatter", "inst": &"pizz", "vol": -10.7, "pan": 0.35, "send": -6.0, "notes": {
			"C": "-/4 e4/2 -/4 a4/2 c5/2 | -/6 f4/2 -/6 | -/4 d4/2 -/4 g4/2 b4/2 | -/6 e4/2 -/2 b3/2 -/2 | -/4 eb4/2 -/4 a4/2 c5/2 | -/6 f4/2 -/6 | -/4 d#4/2 -/4 a4/2 b4/2 | f4/2 a4 b4 d#5 f5 -/4"}},
		{"name": "bass", "inst": &"bass", "vol": -13.7, "send": -20.0, "notes": {
			"C": "f1/8! c2/6 | f1/14 | e1/8! b1/6 | e1/14 | f1/8! c2/6 | f1/14 | b1/8! f2/6 | b1/4 b1/4 b1/6"}},
		{"name": "taiko", "inst": &"taiko", "vol": -16.7, "send": -12.0, "loose": 0.003, "hits": {
			"A": "D...d...D..... D...d...D...d.", "B": "D...d...D...k. D...d...D.k.d.", "C": "D............. ........d.....", "D": "D...D...D..dd. D...D...D.d.d."}},
		{"name": "ticks", "inst": &"tick", "vol": -22.7, "pan": -0.5, "send": -9.0, "loose": 0.003, "hits": {
			"A": "H.lhH.lhH.l.h.", "B": "H.lhH.lhH.l.h.", "C": "....h.....h.h.", "D": "HllhHllhHlhlhl"}},
		{"name": "cricket", "inst": &"cricket", "vol": -18.9, "pan": 0.55, "send": -8.0, "loose": 0.004, "hits": {
			"A": ".............. ........x.....", "B": "........x.....", "C": "X............. ........o.o.o.", "D": "....o...x....."}},
		{"name": "plate", "inst": &"plate", "vol": -29.6, "pan": 0.2, "send": -6.0, "hits": {
			"C": ".............. .............. .............. .............. .............. .............. .............. w.............",
			"D": "C............. .............. .............. .............. .............. .............. .............. .............."}},
	],
}
