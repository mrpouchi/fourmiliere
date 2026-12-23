extends RefCounted
## Floor 1, the roots: an earthy groove in A dorian. The theme's six notes, bent into a syncopated marimba
## riff (A), carry a curious ocarina tune (B); a bassoon then goes digging underneath (C). 96 bpm, 24 bars, 60 s.

const RIFF := "a3/2 b3/1 c4/3! e4/2 d4/2 -/2 b3/4 | c4/2 b3/1 a3/3 f#4/2! e4/2 -/2 d4/4"
const LOW := "a1/4! -/2 a2/2' -/2 g2/2 e2/2 c2/2 | d2/4! -/2 d2/2' -/2 c3/2 a2/2 g2/2"
const CH_AB := "e4,g4,c5/16 | f#4,a4,c5"
const CH_B := "a2,e3,g3,e4/16 | d3,f#3,c4,e4 | a2,e3,g3,e4 | d3,f#3,c4,e4 | f2,c3,a3,e4 | g2,d3,b3,g4 | a2,e3,g3,e4 | e3,g#3,d4,b4"
const CH_C := "f3,a3,c4,e4/16 | e3,g3,b3,d4 | d3,f3,a3,c4 | e3,g#3,b3,d4 | f3,a3,c4,e4 | g3,b3,d4,e4 | a2,e3,g3,e4 | a2,e3,g3,c4"

const SCORE := {
	"bpm": 96.0, "steps": 16, "beat": 4, "swing": 0.2, "gain": 5.5,
	"hall": {"size": 0.75, "decay": 1.3, "damp": 0.55, "wet": -11.0},
	"form": "A B C", "bars": {"A": 8, "B": 8, "C": 8},
	"parts": [
		{"name": "riff", "inst": &"marimba", "vol": -13.8, "pan": -0.22, "send": -8.0, "notes": {
			"A": RIFF,
			"B": RIFF + " | " + RIFF + " | a3/2 c4/1 e4/3! c4/2 a3/2 -/2 e4/4 | b3/2 d4/1 g4/3! d4/2 b3/2 -/2 d4/4 | a3/2 b3/1 c4/3! e4/2 d4/2 -/2 b3/4 | g#3/2 b3/1 d4/3! b3/2 g#3/2 -/6"}},
		{"name": "tune", "inst": &"ocarina", "vol": -17.3, "pan": 0.15, "send": -6.0, "notes": {
			"B": "-/2 e5 g5/1 a5/3! g5/2 e5/2' -/4 | -/2 d5 e5/1 f#5/3! e5/2 d5/2' b4/4 | c5/2 d5/1 e5/3 g5/2 a5/4! -/4 | b5/2 a5/1 f#5/3 e5/2 d5/4 -/4 | c5/3 e5/3 a5/2 g5/4 e5/4 | d5/3 g5/3 b5/2 a5/4 g5/4 | a5/2 b5/1 c6/3! e6/2 d6/2 -/2 b5/4 | g#5/6 b5/2 e5/4 -/4"}},
		{"name": "digger", "inst": &"bassoon", "vol": -17.5, "pan": 0.18, "send": -9.0, "notes": {
			"C": "a3/3 c4/3 e4/2! d4/2' c4/2' -/4 | g3/3 b3/3 d4/2! b3/4 -/4 | f3/3 a3/3 c4/2! b3/2' a3/2' -/4 | g#3/6 b3/2 e4/4 -/4 | a3/3 c4/3 e4/2! d4/2' c4/2' -/4 | b3/3 d4/3 g4/2! e4/4 d4/4 | a3/2 b3/1 c4/3! e4/2 d4/2 -/2 b3/4 | a3/8 -/8"}},
		{"name": "kalimba", "inst": &"kalimba", "vol": -15.5, "pan": 0.4, "send": -6.0, "notes": {
			"A": "-/16 | -/16 | -/16 | -/16 | -/8 e5/1? g5? a5/2 e5/4 | -/8 f#5/1? a5? c6/2 a5/4 | -/8 e5/1? g5? c6/2 b5/4 | -/6 a5/2 f#5 e5 d5/4"}},
		{"name": "plucks", "inst": &"kalimba", "vol": -15.3, "pan": 0.38, "send": -6.0, "shift": 12,
			"over": {"B": CH_B, "C": CH_C}, "arp": {"B": "..1..3..2..3..1.", "C": "0..2..3.1..3..2."}},
		{"name": "bass", "inst": &"bass", "vol": -10.0, "send": -20.0, "lag": 0.006, "notes": {
			"A": LOW,
			"B": LOW + " | " + LOW + " | f1/4! -/2 f2/2' -/2 e2/2 c2/2 f1/2 | g1/4! -/2 g2/2' -/2 d2/2 b1/2 g1/2 | a1/4! -/2 a2/2' -/2 g2/2 e2/2 a1/2 | e2/4! -/2 e2/2' -/2 d2/2 b1/2 g#1/2",
			"C": "f1/6! c2/2 f2/4 -/4 | e1/6! b1/2 e2/4 -/4 | d2/6! a1/2 d2/4 -/4 | e1/6! b1/2 e2/4 g#1/4 | f1/6! c2/2 f2/4 -/4 | g1/6! d2/2 g2/4 -/4 | a1/6! e2/2 a2/4 g2/4 | a1/6 -/2 e2/4 g1/4"}},
		{"name": "strings", "inst": &"strings", "vol": -28.1, "send": -8.0, "long": true, "notes": {"B": CH_B, "C": CH_C}},
		{"name": "hand", "inst": &"hand", "vol": -12.4, "pan": 0.1, "send": -12.0, "loose": 0.004, "hits": {
			"A": "B..tT..tB.b.S.t. B..tT..tB.btS.tt", "B": "B..tT..tB.b.S.t. B..tT..tB.btS.tt", "C": "B.....t.b...T... B.....t.b..tT.t."}},
		{"name": "shaker", "inst": &"shaker", "vol": -25.4, "pan": -0.45, "send": -12.0, "loose": 0.004, "hits": {
			"A": "X.o.x.oxX.o.x.ox", "B": "XoxoXoxoXoxoXoxo", "C": "X...x...X...x.o."}},
		{"name": "log", "inst": &"log", "vol": -15.5, "pan": -0.35, "send": -8.0, "loose": 0.005, "hits": {
			"A": "......h...l..... ......h...l.h.l.", "C": "H..l..h...l.h... H..l..h..hl...l."}},
		{"name": "cricket", "inst": &"cricket", "vol": -18.4, "pan": 0.55, "send": -6.0, "hits": {
			"A": "................ ............x.o.", "B": "............x...", "C": "....x........... ....x.......o.o."}},
	],
}
