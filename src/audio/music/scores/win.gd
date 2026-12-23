extends RefCounted
## Victory: the theme in D major at last, danced by the whole colony; a second time with the choir and a
## counter-tune, and round again. 116 bpm, 16 bars, 33 s.

const CH := "d3,f#3,a3,d4/16 | c#3,a3,c#4,e4 | b2,f#3,a3,d4 | f#3,a3,c#4,e4 | g2,d3,b3,d4 | f#2,d3,a3,d4 | e3,g3,b3,d4 | a2,e3,g3,c#4"
const TUNE := "d5/2 e5 f#5/6! a5/2 g5/4 | e5/12 -/4 | d5/2 e5 f#5/6! b5/2 a5/4 | c#5/4 e5 a5/8 | b5/2 a5 g5/6 d5/2 g5/4 | f#5/6 e5/2 d5/4 a5 | g5/4 b5 d6! b5 | a5/6 g5/2 e5/4 c#5"
const LOW := "d2/6! a1/2 d2/4 a2 | c#2/6! a1/2 c#2/4 e2 | b1/6! f#2/2 b1/4 d2 | f#2/6! c#2/2 f#2/4 e2 | g2/6! d2/2 g1/4 b1 | f#2/6! d2/2 a2/4 f#2 | e2/6! b1/2 e2/4 g2 | a1/6! e2/2 a2/4 c#2"

const SCORE := {
	"bpm": 116.0, "steps": 16, "beat": 4, "swing": 0.1, "gain": -2.9,
	"hall": {"size": 0.9, "decay": 1.7, "damp": 0.4, "wet": -9.0},
	"form": "A B", "bars": {"A": 8, "B": 8},
	"parts": [
		{"name": "tune", "inst": &"ocarina", "vol": -11.2, "pan": 0.08, "send": -7.0, "vel": 0.78, "notes": {"A": TUNE, "B": TUNE}},
		{"name": "celesta", "inst": &"celesta", "vol": -14.3, "pan": 0.35, "send": -5.0, "notes": {
			"A": "-/16 | -/8 e5/2 a5 c#6/4 | -/16 | -/16 | -/16 | -/16 | -/16 | -/8 a5/2 c#6 e6/4",
			"B": "-/8 d6/2 a5 d6/4 | -/4 a5/2 c#6 e6/4 a5 | -/8 d6/2 b5 f#5/4 | -/8 c#6/2 a5 f#5/4 | -/8 d6/2 b5 g5/4 | -/8 d6/2 a5 f#5/4 | -/8 g5/2 b5 d6/4 | -/8 e6/2 c#6 a5/4"}},
		{"name": "marimba", "inst": &"marimba", "vol": -7.4, "pan": -0.28, "send": -9.0,
			"over": {"A": CH, "B": CH}, "arp": {"A": "0..2..3.1..2..3.", "B": "0..2..3.1..23.21"}},
		{"name": "bass", "inst": &"bass", "vol": -3.6, "send": -18.0, "notes": {"A": LOW, "B": LOW}},
		{"name": "strings", "inst": &"strings", "vol": -19.0, "send": -8.0, "long": true, "notes": {"A": CH, "B": CH}},
		{"name": "choir", "inst": &"choir_ah", "vol": -17.7, "send": -5.0, "shift": 12, "long": true, "notes": {
			"B": "a3,d4/16 | e3,a3 | f#3,b3 | e3,a3 | g3,b3 | f#3,a3 | g3,b3 | e3,a3"}},
		{"name": "hand", "inst": &"hand", "vol": -6.8, "pan": 0.12, "send": -12.0, "loose": 0.004, "hits": {
			"A": "B..tT.t.B..tT.tt", "B": "B..tS.ttB.btS.tt"}},
		{"name": "shaker", "inst": &"shaker", "vol": -18.8, "pan": -0.4, "send": -14.0, "loose": 0.004, "hits": {
			"A": "X.o.X.o.X.o.X.o.", "B": "XoxoXoxoXoxoXoxo"}},
		{"name": "steps", "inst": &"tick", "vol": -14.2, "pan": 0.5, "send": -10.0, "hits": {"B": "l.h.l.h.l.h....."}},
	],
}
