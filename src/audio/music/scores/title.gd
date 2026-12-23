extends RefCounted
## Title: the colony's theme. Six notes for six legs, D E F A G E: first alone and sorry for itself over a
## falling bass (A), then the same steps in F major with the choir (B), and a turn back to the start.
## 76 bpm, 20 bars, 63 s.

const CH_I := "d3,a3,c4,f4/16 | bb2,f3,a3,d4 | g2,d3,bb3,f4 | a2,e3,a3,d4/8 a2,e3,g3,c#4"
const CH_A := "d3,a3,c4,f4/16 | c3,g3,a3,e4 | bb2,f3,a3,d4 | g2,d3,bb3,f4 | bb2,f3,a3,d4 | a2,f3,a3,c4 | e3,g3,bb3,d4/8 a2,e3,g3,c#4 | d3,a3,d4,f4/16"
const CH_B := "f3,a3,c4,g4/16 | e3,g3,c4,g4 | d3,a3,c4,f4 | a2,e3,g3,c4 | bb2,f3,bb3,d4 | c3,g3,bb3,e4 | a2,f3,a3,c4 | g2,d3,bb3,f4/8 a2,e3,g3,c#4"

const SCORE := {
	"bpm": 76.0, "steps": 16, "beat": 4, "gain": 2.3,
	"hall": {"size": 1.15, "decay": 2.6, "damp": 0.45, "wet": -7.0},
	"form": "I A B", "bars": {"I": 4, "A": 8, "B": 8},
	"parts": [
		{"name": "theme", "inst": &"ocarina", "vol": -13.3, "pan": 0.06, "send": -5.0, "long": true, "lag": 0.012, "notes": {
			"A": "d5/2 e5 f5/6 a5/2 g5/4 | e5/12 -/4 | c5/2 d5 e5/6 g5/2 f5/4 | d5/12 -/4 | d5/2 e5 f5/4 a5 d6! | c6/6 a5/2 g5/4 f5 | g5/8 e5/4 c#5 | d5/14 -/2",
			"B": "f5/2 g5 a5/6! c6/2 bb5/4 | g5/12 -/4 | d5/2 e5 f5/6 a5/2 g5/4 | e5/12 -/4 | d5/2 f5 bb5/6! c6/2 d6/4 | c6/6 bb5/2 g5/4 e5 | f5/6 g5/2 a5/4 c6 | bb5/4 a5 g5 e5"}},
		{"name": "celesta", "inst": &"celesta", "vol": -16.4, "pan": 0.35, "send": -3.0, "notes": {
			"I": "-/16 | -/16 | -/8 d5/2 e5 f5/4 | -/2 a5 g5/4 e5/8",
			"A": "-/16 | -/8 e5/2? g5? c6/4 | -/16 | -/8 d5/2? f5? bb5/4 | -/16 | -/16 | -/16 | -/8 a5/2? f5? d5/4",
			"B": "-/16 | -/8 g5/2 c6 e6/4 | -/16 | -/8 e5/2 g5 c6/4 | -/16 | -/8 c6/2 e6 g6/4? | -/16 | -/16"}},
		{"name": "kalimba", "inst": &"kalimba", "vol": -10.9, "pan": -0.3, "send": -6.0, "shift": 12,
			"over": {"I": CH_I, "A": CH_A, "B": CH_B},
			"arp": {"I": "0.2.1.3.2.1.3.2.", "A": "0...2.1.3...2.1.", "B": "0.2.1.3.2.3.1.2."}},
		{"name": "harp", "inst": &"harp", "vol": -15.1, "pan": 0.25, "send": -5.0,
			"over": {"B": CH_B}, "arp": {"B": "0.1.2.3.4.5.4.3."}},
		{"name": "bass", "inst": &"bass", "vol": -5.1, "pan": 0.0, "send": -16.0, "notes": {
			"I": "-/16 | -/16 | g1/16 | a1/8 a1",
			"A": "d2/12 a2/4 | c2/12 g2/4 | bb1/12 f2/4 | g1/12 d2/4 | bb1/12 f2/4 | a1/12 c2/4 | e2/8 a1 | d2/16",
			"B": "f2/12 c2/4 | e2/12 g2/4 | d2/12 a2/4 | a1/12 e2/4 | bb1/12 f2/4 | c2/12 g2/4 | a1/8 f2 | g2 a1"}},
		{"name": "strings", "inst": &"strings", "vol": -22.2, "send": -8.0, "long": true, "notes": {"I": CH_I, "A": CH_A, "B": CH_B}},
		{"name": "choir", "inst": &"choir", "vol": -21.1, "send": -5.0, "shift": 12, "long": true, "notes": {
			"B": "f3,c4/16 | g3,c4 | f3,a3 | e3,g3 | f3,bb3 | g3,c4 | a3,c4 | g3,bb3/8 e3,a3"}},
		{"name": "steps", "inst": &"tick", "vol": -18.9, "pan": 0.45, "send": -8.0, "hits": {
			"I": "................ ................ l.h.l.h.l.h..... ................",
			"B": "l.h.l.h.l.h....."}},
		{"name": "feet", "inst": &"hand", "vol": -14.4, "pan": -0.1, "send": -8.0, "hits": {
			"B": "B.......b..t...."}},
	],
}
