extends RefCounted
## The merchant's burrow: a short-legged bassoon walks the theme in F major over plucked strings and clicking
## mandibles (A), a celesta answers politely (B). Swung quavers, 108 bpm, 16 bars, 36 s.

const PAH_A := "-/4 a3,c4,f4/4' -/4 a3,c4,f4/4' | -/4 f#3,c4,d4/4' -/4 f#3,c4,d4/4' | -/4 g3,bb3,f4/4' -/4 g3,bb3,f4/4' | -/4 g3,bb3,e4/4' -/4 g3,bb3,e4/4' | -/4 a3,c4,f4/4' -/4 a3,c4,f4/4' | -/4 f#3,c4,d4/4' -/4 f#3,c4,d4/4' | -/4 g3,bb3,f4/4' -/4 g3,bb3,e4/4' | -/4 a3,c4,f4/4' a3,c4,f4/4' -/4"
const PAH_B := "-/4 f3,bb3,d4/4' -/4 f3,bb3,d4/4' | -/4 g3,bb3,db4/4' -/4 g3,bb3,db4/4' | -/4 f3,a3,c4/4' -/4 f3,a3,c4/4' | -/4 f#3,a3,c4/4' -/4 f#3,a3,c4/4' | -/4 f3,g3,b3/4' -/4 f3,g3,b3/4' | -/4 e3,g3,bb3/4' -/4 e3,g3,bb3/4' | -/4 f3,a3,c4/4' -/4 f3,a3,c4/4' | -/4 e3,g3,bb3/4' e3,g3,bb3/4' -/4"

const SCORE := {
	"bpm": 108.0, "steps": 16, "beat": 4, "swing": 0.28, "swing_unit": 2, "gain": 12.7,
	"hall": {"size": 0.5, "decay": 0.8, "damp": 0.6, "wet": -12.0},
	"form": "A B", "bars": {"A": 8, "B": 8},
	"parts": [
		{"name": "bassoon", "inst": &"bassoon", "vol": -20.7, "pan": -0.12, "send": -10.0, "notes": {
			"A": "f3/2' g3/2' a3/4! c4/2' bb3/2' g3/4 | f#3/2' a3/2' c4/4! a3/2' f#3/2' d3/4 | g3/2' a3/2' bb3/4! d4/2' c4/2' bb3/4 | g3/4' e3/4' c3/4' -/4 | f3/2' g3/2' a3/4! c4/2' bb3/2' g3/4 | f#3/2' a3/2' d4/4! c4/2' a3/2' f#3/4 | g3/2' bb3/2' d4/4! c4/2' bb3/2' e3/4 | f3/4' c3/4' f3/4' -/4",
			"B": "-/16 | -/16 | -/16 | -/8 d3/2' e3/2' f#3/2' a3/2' | g3/4' -/12 | -/8 c3/2' d3/2' e3/2' g3/2' | f3/4' -/12 | -/12 c3/2!' c3/2!'"}},
		{"name": "celesta", "inst": &"celesta", "vol": -22.4, "pan": 0.3, "send": -6.0, "notes": {
			"A": "-/16 | -/16 | -/16 | -/8 c6/2? bb5/2? g5/2? e5/2? | -/16 | -/16 | -/16 | -/12 f5/2? c6/2?",
			"B": "d5/4 f5/2 g5/2 f5/4! d5/4 | db5/4 f5/2 g5/2 f5/4! db5/4 | c5/4 f5/2 a5/2 g5/4! f5/4 | f#5/4 a5/2 c6/2 a5/8! | b5/4! a5/2 g5/2 f5/4 d5/4 | e5/4 g5/2 bb5/2 g5/8! | a5/2 g5/2 f5/4 c5/4 a4/4 | bb4/2 c5/2 e5/4 g5/4! -/4"}},
		{"name": "oom", "inst": &"pizz", "vol": -13.3, "pan": 0.0, "send": -14.0, "notes": {
			"A": "f2/4 -/4 c2/4 -/4 | d2/4 -/4 a2/4 -/4 | g2/4 -/4 d2/4 -/4 | c2/4 -/4 g2/4 -/4 | f2/4 -/4 c2/4 -/4 | d2/4 -/4 f#2/4 -/4 | g2/4 -/4 c2/4 -/4 | f2/4 c2/4 f2/4 -/4",
			"B": "bb2/4 -/4 f2/4 -/4 | bb2/4 -/4 g2/4 -/4 | a2/4 -/4 f2/4 -/4 | d2/4 -/4 a2/4 -/4 | g2/4 -/4 d2/4 -/4 | c2/4 -/4 g2/4 -/4 | f2/4 -/4 a2/4 -/4 | c2/4 g2/4 c2/4 -/4"}},
		{"name": "pah", "inst": &"pizz", "vol": -20.0, "pan": 0.28, "send": -12.0, "strum": 0.008, "notes": {"A": PAH_A, "B": PAH_B}},
		{"name": "ticks", "inst": &"tick", "vol": -19.2, "pan": -0.4, "send": -12.0, "hits": {
			"A": "....h...l...h.h. ....h...l.l.h...", "B": "....h.......h..."}},
		{"name": "shaker", "inst": &"shaker", "vol": -27.3, "pan": 0.45, "send": -14.0, "hits": {"B": "x...x.o.x...x.o."}},
		{"name": "cricket", "inst": &"cricket", "vol": -21.1, "pan": -0.5, "send": -9.0, "hits": {
			"A": "................ ................ ................ ............x... ................ ................ ................ ............o.o."}},
	],
}
