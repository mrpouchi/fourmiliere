extends RefCounted
## After a defeat: the theme told once more, slowly, by a music box in an empty nest, over a quiet choir.
## It never quite closes. 62 bpm, 8 bars, 31 s.

const CH := "d3,a3,d4,f4/16 | c3,g3,a3,e4 | bb2,f3,a3,d4 | g2,d3,bb3,f4 | bb2,f3,a3,d4 | a2,f3,a3,c4 | g2,d3,f3,bb3 | a2,e3,a3,d4/8 a2,e3,a3,c#4"

const SCORE := {
	"bpm": 62.0, "steps": 16, "beat": 4, "gain": 10.2,
	"hall": {"size": 1.3, "decay": 3.2, "damp": 0.45, "wet": -5.0},
	"form": "A", "bars": {"A": 8},
	"parts": [
		{"name": "music box", "inst": &"celesta", "vol": -13.6, "pan": 0.1, "send": -5.0, "loose": 0.014, "vel": 0.62, "notes": {
			"A": "d5/2 e5 f5/6 a5/2 g5/4 | e5/16 | c5/2 d5 e5/6 g5/2 f5/4 | d5/16 | -/4 d5/4 f5 a5 | g5/8 f5/4 c5 | d5/16 | -/4 a4/4 c#5 e5"}},
		{"name": "harp", "inst": &"harp", "vol": -13.3, "pan": -0.25, "send": -6.0, "loose": 0.012, "vel": 0.6,
			"over": {"A": CH}, "arp": {"A": "0...1...2...3..."}},
		{"name": "choir", "inst": &"choir", "vol": -30.5, "send": -4.0, "long": true, "notes": {"A": CH}},
		{"name": "bass", "inst": &"bass", "vol": -11.1, "send": -12.0, "vel": 0.6, "notes": {
			"A": "d2/16 | c2 | bb1 | g1 | bb1 | a1 | g1 | a1"}},
	],
}
