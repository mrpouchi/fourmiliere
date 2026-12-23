extends RefCounted
## The wasp queen: the colony's theme goes to war. 152 bpm is twice the title's pulse, so the horns sing the
## theme at the speed the player remembers while everything under it runs (A, 16 bars). The wasps answer with
## their crushed copy (B), and the hopeful half comes back in F with the choir (C). 36 bars, 57 s.

const LOW_I := "d2,a2,d3/16 | d2,a2,d3 | d2,a2,eb3 | d2,a2,eb3"
const LOW_A := "d2,a2,f2/32 | c2,g2,e2 | bb1,f2,d2 | g2,d3,bb2 | bb1,f2,d2 | a1,f2,c2 | e2,bb2,g2/16 a1,e2,c#2 | d2,a2,f2/32"
const LOW_B := "d2,a2,eb2/16 | d2,a2,eb2 | eb2,bb2,g2 | eb2,bb2,g2 | d2,ab2,f2 | d2,ab2,f2 | a1,e2,c#2 | a1,e2,c#2"
const LOW_C := "f2,c3,a2/32 | c2,g2,e2 | bb1,f2,d2 | g2,d3,bb2/16 a1,e2,c#2"
const CH_A := "f3,a3,d4/32 | e3,g3,c4 | f3,a3,d4 | g3,bb3,d4 | f3,bb3,d4 | f3,a3,c4 | g3,bb3,d4/16 g3,a3,c#4 | f3,a3,d4/32"
const CH_C := "f3,c4,f4/32 | g3,c4,e4 | f3,bb3,d4 | g3,bb3,d4/16 g3,a3,c#4"

const SCORE := {
	"bpm": 152.0, "steps": 16, "beat": 4, "gain": -1.8,
	"hall": {"size": 1.0, "decay": 1.8, "damp": 0.5, "wet": -10.5},
	"form": "I A B C", "bars": {"I": 4, "A": 16, "B": 8, "C": 8},
	"parts": [
		{"name": "theme", "inst": &"horn", "vol": -9.9, "pan": 0.08, "send": -6.0, "vel": 0.8, "long": true, "notes": {
			"A": "d4/4 e4 f4/12! a4/4 g4/8 | e4/28 -/4 | c4/4 d4 e4/12! g4/4 f4/8 | d4/28 -/4 | d4/4 e4 f4/8 a4 d5! | c5/12! a4/4 g4/8 f4 | g4/16 e4/8 c#4 | d4/28! -/4",
			"C": "f4/4 g4 a4/12! c5/4 bb4/8 | g4/28 -/4 | d4/4 f4 bb4/12! c5/4 d5/8! | bb4/8 a4 g4 e4"}},
		{"name": "theme high", "inst": &"tremolo", "vol": -14.4, "pan": -0.15, "send": -6.0, "shift": 12, "vel": 0.8, "long": true, "notes": {
			"A": "-/32 | -/32 | -/32 | -/32 | d4/4 e4 f4/8 a4 d5! | c5/12! a4/4 g4/8 f4 | g4/16 e4/8 c#4 | d4/28! -/4",
			"C": "f4/4 g4 a4/12! c5/4 bb4/8 | g4/28 -/4 | d4/4 f4 bb4/12! c5/4 d5/8! | bb4/8 a4 g4 e4"}},
		{"name": "wasps", "inst": &"tremolo", "vol": -10.2, "pan": 0.2, "send": -7.0, "vel": 0.85, "notes": {
			"B": "d5/2 eb5 f5/6! ab5/2 g5/4 | eb5/14 -/2 | d5/2 eb5 g5/6! bb5/2 a5/4 | g5/14 -/2 | d5/2 eb5 f5/6! ab5/2 g5/4 | f5/14 -/2 | e5/4! g5 a5 bb5 | c#6/8! a5"}},
		{"name": "bows", "inst": &"bows", "vol": -7.9, "pan": -0.08, "send": -14.0, "loose": 0.004,
			"over": {"I": LOW_I, "A": LOW_A, "B": LOW_B, "C": LOW_C},
			"arp": {"I": "0.0.1.0.0.0.2.1.", "A": "0.0.1.0.2.0.1.0.", "B": "0.0.110.2.0.110.", "C": "0.0.1.0.2.0.1.0."}},
		{"name": "run", "inst": &"cimbalom", "vol": -9.9, "pan": -0.38, "send": -9.0, "shift": 24, "loose": 0.004,
			"over": {"A": LOW_A, "B": LOW_B, "C": LOW_C}, "arp": {"A": "0.2.1.2.0.2.1.2.", "B": "0..1..2..1..0.2.", "C": "0.2.1.2.3.2.1.2."}},
		{"name": "horns below", "inst": &"horn", "vol": -14.3, "pan": -0.22, "send": -8.0, "notes": {
			"I": "-/16 | -/16 | d3/8! eb3! | d3/14! -/2", "A": "d3/30 -/2 | c3/30 -/2 | bb2/30 -/2 | g2/30 -/2 | bb2/30 -/2 | a2/30 -/2 | e3/16 a2 | d3/30 -/2",
			"B": "d2/16 | d2 | eb2 | eb2 | d2 | d2 | a2 | a2", "C": "f2/30 -/2 | c3/30 -/2 | bb2/30 -/2 | g2/16 a2"}},
		{"name": "chords", "inst": &"strings", "vol": -20.3, "send": -8.0, "long": true, "notes": {"A": CH_A, "C": CH_C}},
		{"name": "choir", "inst": &"choir_ah", "vol": -17.7, "send": -5.0, "long": true, "shift": 12, "notes": {
			"B": "-/16 | -/16 | -/16 | -/16 | d3,f3,ab3 | ~ | c#3,e3,a3 | ~", "C": "f3,c4/32 | g3,c4 | f3,d4 | g3,d4/16 g3,c#4"}},
		{"name": "drone", "inst": &"wings", "vol": -19.3, "send": -10.0, "long": true, "notes": {
			"I": "d2,a2/16 | ~ | ~ | ~", "B": "d2,a2/16 | ~ | eb2,bb2 | ~ | d2,ab2 | ~ | a2,e3 | ~"}},
		{"name": "taiko", "inst": &"taiko", "vol": -10.7, "send": -13.0, "loose": 0.003, "hits": {
			"I": "D...D...D..D..dd D...D...D..D.DDD", "A": "D..dD...D..dD.d. D..dD...D.d.D.dd", "B": "D..D..D.d..D..D. D..D..D.dkdkD.D.", "C": "D...d.d.D...d.dd D...d.d.D..dD.dd"}},
		{"name": "hand", "inst": &"hand", "vol": -7.8, "pan": 0.32, "send": -12.0, "loose": 0.004, "hits": {
			"A": "..ttS.t...ttS.tt", "B": "t.ttS.ttt.ttS.tt", "C": "..ttS.t...ttS.tt"}},
		{"name": "shaker", "inst": &"shaker", "vol": -20.3, "pan": -0.42, "send": -14.0, "loose": 0.003, "hits": {
			"A": "X.xoX.xoX.xoX.xo", "C": "XoxoXoxoXoxoXoxo"}},
		{"name": "plate", "inst": &"plate", "vol": -17.6, "pan": 0.25, "send": -6.0, "hits": {
			"I": "................ ................ ................ w...............",
			"A": "C............... ................ ................ ................ ................ ................ ................ ................",
			"B": "C............... ................ ................ ................ ................ ................ ................ w...............",
			"C": "C............... ................ ................ ................ C............... ................ ................ ................"}},
	],
}
