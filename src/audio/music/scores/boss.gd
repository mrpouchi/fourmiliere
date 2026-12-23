extends RefCounted
## Boss: low bows that never let go and big skins, in D minor; the horns throw the theme's six notes (A),
## the strings plead over a Neapolitan turn (B), the drums take over and climb back (C). 140 bpm, 24 bars, 41 s.

const LOW_A := "d2,a2,f2/16 | d2,a2,f2 | bb1,f2,d2 | c2,g2,e2 | d2,a2,f2 | c2,g2,e2 | g2,d3,bb2 | a1,e2,c#2"
const LOW_B := "g2,d3,bb2/16 | g2,d3,bb2 | d2,a2,f2 | d2,a2,f2 | eb2,bb2,g2 | eb2,bb2,g2 | a1,e2,c#2 | a1,e2,c#2"
const LOW_C := "d2,a2,f2/16 | d2,a2,f2 | d2,a2,f2 | d2,a2,f2 | d2,a2,f2 | eb2,bb2,g2 | f2,c3,a2 | g#2,d3,b2/8 a2,e3,c#3"
const CH_B := "g3,bb3,d4/16 | g3,bb3,d4 | f3,a3,d4 | f3,a3,d4 | g3,bb3,eb4 | g3,bb3,eb4 | g3,a3,c#4 | g3,a3,c#4,e4"

const SCORE := {
	"bpm": 140.0, "steps": 16, "beat": 4, "gain": 0.9,
	"hall": {"size": 0.9, "decay": 1.5, "damp": 0.5, "wet": -11.0},
	"form": "A B C", "bars": {"A": 8, "B": 8, "C": 8},
	"parts": [
		{"name": "bows", "inst": &"bows", "vol": -8.7, "pan": -0.08, "send": -14.0, "loose": 0.004,
			"over": {"A": LOW_A, "B": LOW_B, "C": LOW_C},
			"arp": {"A": "0.0.110.2.0.1.0.", "B": "0.0.110.2.0.1.2.", "C": "0.0.0.0.110.2.1."}},
		{"name": "octave", "inst": &"bows", "vol": -15.4, "pan": 0.25, "send": -10.0, "shift": 12, "loose": 0.005,
			"over": {"A": LOW_A, "B": LOW_B, "C": LOW_C}, "arp": {"A": "0...1...2...1...", "B": "0.1.2.1.0.1.2.1.", "C": "0...1...2...1..."}},
		{"name": "horns", "inst": &"horn", "vol": -12.2, "pan": 0.05, "send": -7.0, "vel": 0.8, "notes": {
			"A": "-/16 | -/16 | -/8 bb2/8 | c3/12 -/4 | d3/2 e3 f3/6! a3/2 g3/4 | e3/14 -/2 | g3/4 bb3! a3 g3 | a3/8 c#4!",
			"C": "-/16 | -/16 | -/16 | -/16 | d3/12 -/4 | eb3/12 -/4 | f3/12 -/4 | g#3/8! a3!"}},
		{"name": "horns below", "inst": &"horn", "vol": -15.6, "pan": -0.2, "send": -7.0, "notes": {
			"A": "-/16 | -/16 | -/8 f2/8 | g2/12 -/4 | d2/16 | c2/14 -/2 | g2/16 | a2/16",
			"B": "g2/16 | g2 | d2 | d2 | eb2 | eb2 | a2 | a2"}},
		{"name": "plea", "inst": &"tremolo", "vol": -11.9, "pan": 0.12, "send": -6.0, "vel": 0.8, "notes": {
			"B": "bb4/6! a4/2 g4/8 | d5/8! c5/4 bb4 | a4/6! g4/2 f4/8 | a4/8 f4/4 d4 | g4/6! f4/2 eb4/8 | bb4/8! g4/4 eb4 | c#4/4 e4 g4 a4 | bb4/8! a4"}},
		{"name": "chords", "inst": &"strings", "vol": -22.7, "send": -8.0, "long": true, "notes": {"B": CH_B}},
		{"name": "cimbalom", "inst": &"cimbalom", "vol": -12.3, "pan": -0.4, "send": -8.0, "loose": 0.004, "shift": 24,
			"over": {"B": LOW_B, "C": LOW_C}, "arp": {"B": "0.12..0.12..2.1.", "C": "0...........2.1."}},
		{"name": "taiko", "inst": &"taiko", "vol": -12.0, "send": -13.0, "loose": 0.003, "hits": {
			"A": "D..dD.d.D..dD.dd D..dD.d.D.d.DkDk", "B": "D.....d.D..d..d. D.....d.D..dD.dd", "C": "D..D..D.D..D.DD. D..D..D.dkdkDDDD D..D..D.D..D.DD. D..D..D.dkdkDDDD D...D...D...D... D...D...D...D... D.d.D.d.D.d.D.d. DdddDdddDDDDDDDD"}},
		{"name": "hand", "inst": &"hand", "vol": -8.8, "pan": 0.3, "send": -12.0, "loose": 0.004, "hits": {
			"A": "..ttS.tt..ttS.tb", "B": "..t.S.t...ttS.t.", "C": "t.ttS.ttt.ttS.tt"}},
		{"name": "shaker", "inst": &"shaker", "vol": -22.7, "pan": -0.4, "send": -14.0, "loose": 0.003, "hits": {
			"A": "X.xoX.xoX.xoX.xo", "B": "XoxoXoxoXoxoXoxo"}},
		{"name": "ticks", "inst": &"tick", "vol": -16.4, "pan": -0.55, "send": -9.0, "loose": 0.003, "hits": {
			"C": "H.lh.lh.H.lh.lhl"}},
		{"name": "plate", "inst": &"plate", "vol": -18.4, "pan": 0.25, "send": -6.0, "hits": {
			"A": "C............... ................ ................ ................ C............... ................ ................ ................",
			"B": "C............... ................ ................ ................ C............... ................ ................ ................",
			"C": "C............... ................ ................ ................ ................ ................ ................ w..............."}},
	],
}
