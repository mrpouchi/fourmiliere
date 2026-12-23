extends RefCounted
## Floor 2, the wet galleries: slow 6/8 in C minor with a Neapolitan shadow. Vibraphone drops that answer
## themselves (A), the theme stretched out on celesta and ocarina (B), then only the choir, a marimba
## and falling water (C). 50 dotted beats a minute, 24 bars, 58 s.

const CH_A := "c3,g3,bb3,eb4/12 | c3,g3,bb3,eb4 | ab2,eb3,g3,c4 | ab2,eb3,bb3,c4 | f2,c3,ab3,eb4 | f2,c3,ab3,c4 | db3,f3,ab3,c4 | g2,d3,ab3,c4"
const CH_B := "c3,g3,bb3,eb4/12 | bb2,f3,g3,d4 | ab2,eb3,g3,c4 | f2,c3,ab3,eb4 | f2,c3,ab3,c4 | eb3,g3,c4,eb4 | db3,f3,ab3,eb4 | g2,d3,ab3,b3"
const CH_C := "ab2,eb3,g3,c4/12 | bb2,f3,bb3,d4 | c3,g3,eb4,g4 | c3,g3,bb3,eb4 | ab2,eb3,g3,c4 | bb2,f3,ab3,d4 | g2,d3,g3,c4 | g2,d3,f3,b3"

const SCORE := {
	"bpm": 50.0, "steps": 12, "beat": 6, "gain": 7.2,
	"hall": {"size": 1.5, "decay": 3.6, "damp": 0.35, "wet": -5.0},
	"form": "A B C", "bars": {"A": 8, "B": 8, "C": 8},
	"parts": [
		{"name": "drops", "inst": &"vibes", "vol": -17.9, "pan": -0.4, "send": -4.0, "echo": [4, 0.5, 3], "loose": 0.01, "notes": {
			"A": "g4/3 eb5/3 d5/6 | -/6 bb4/3 c5/3 | g4/3 eb5/3 c5/6 | -/12 | ab4/3 eb5/3 c5/6 | -/6 g4/3 ab4/3 | f4/3 ab4/3 c5/6 | -/3 f4/3 g4/6",
			"C": "-/6 c5/3 g5/3 | -/12 | -/6 eb5/3 g5/3 | -/12 | -/6 c5/3 g5/3 | -/12 | -/6 d5/3 g5/3 | b4/6 -/6"}},
		{"name": "theme", "inst": &"ocarina", "vol": -18.2, "pan": 0.12, "send": -3.0, "long": true, "lag": 0.02, "vel": 0.6, "notes": {
			"B": "c5/2 d5/1 eb5/3 g5/3 f5/3 | d5/9 -/3 | bb4/2 c5/1 d5/3 f5/3 eb5/3 | c5/9 -/3 | c5/2 eb5/1 ab5/3 g5/3 f5/3 | g5/6 eb5/6 | f5/3 eb5/3 db5/3 c5/3 | b4/9 -/3"}},
		{"name": "celesta", "inst": &"celesta", "vol": -21.4, "pan": 0.45, "send": -3.0, "echo": [3, 0.45, 2], "notes": {
			"B": "-/12 | -/3 g5/3 bb5/3 d6/3 | -/12 | -/3 eb5/3 ab5/3 c6/3 | -/12 | -/6 c6/3 g5/3 | -/12 | -/3 d5/3 f5/3 ab5/3"}},
		{"name": "marimba", "inst": &"marimba", "vol": -16.7, "pan": -0.15, "send": -7.0, "loose": 0.008,
			"over": {"A": CH_A, "B": CH_B, "C": CH_C},
			"arp": {"A": "0.....2.3...", "B": "0...2...3...", "C": "0.2.3.2.4.3."}},
		{"name": "bass", "inst": &"bass", "vol": -9.8, "send": -14.0, "notes": {
			"A": "c2/12 | -/6 g1/6 | ab1/12 | -/12 | f1/12 | -/6 c2/6 | db2/12 | g1/12",
			"B": "c2/9 g1/3 | bb1/12 | ab1/9 eb2/3 | f1/12 | f1/9 c2/3 | eb2/12 | db2/9 ab1/3 | g1/12",
			"C": "ab1/12 | bb1 | c2 | c2 | ab1 | bb1 | g1 | g1"}},
		{"name": "choir", "inst": &"choir", "vol": -26.7, "send": -4.0, "long": true, "notes": {"A": CH_A, "B": CH_B, "C": CH_C}},
		{"name": "high choir", "inst": &"choir", "vol": -27.7, "send": -2.0, "long": true, "notes": {
			"C": "eb5/12 | d5 | g5 | eb5/6 d5 | c5/12 | d5 | c5 | b4"}},
		{"name": "water", "inst": &"drip", "vol": -17.8, "pan": 0.5, "send": -1.0, "loose": 0.03, "hits": {
			"A": "......p..... ............ ..q......p.. ............", "B": "............ ....q.....p.", "C": "..p......... .......q.... ....p..p.... ............"}},
		{"name": "log", "inst": &"log", "vol": -19.1, "pan": -0.5, "send": -2.0, "loose": 0.01, "hits": {
			"A": "............ ...h..l.....", "B": "......h..l..", "C": "............ ............ ............ ...h..l..h.."}},
		{"name": "hand", "inst": &"hand", "vol": -15.9, "send": -6.0, "loose": 0.008, "hits": {
			"A": "B...........", "B": "B.....t..b..", "C": "B........b.."}},
	],
}
