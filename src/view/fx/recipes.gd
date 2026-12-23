extends RefCounted
## What every one-shot effect is made of, as data. An effect has up to four parts:
##   bursts  pieces thrown, see burst.gd for the fields (pairs are ranges, tiles and seconds)
##   signs   rings on the ground: [kind, from radius, to radius, wait, time, depth, colour, strength]
##   stains  marks left on the ground: [kind, radius, wait, time, colour]
##   lights  [radius, energy, wait, time, colour]
## A colour is a Color, or the number of one of the paints given with the effect.
## Radii and speeds are for an effect of size 1 and grow with it.

const Pal := preload("res://src/kit/pal.gd")
const Shapes := preload("res://src/view/fx/shapes.gd")
const Burst := preload("res://src/view/fx/burst.gd")

const RING := 5                # signs
const WAVE := 6
const SPLASH := 0              # stains
const SCORCH := 1
const CRACKS := 2
const POOL := 3

const WHITE := Color(1.0, 0.97, 0.88)
const SPARK := Color(1.0, 0.9, 0.62, 0.9)

## Fire at birth and as it dies; the alpha is the strength of its pale heart.
const FIRE := Color(1.0, 0.56, 0.12, 1.0)
const SMOULDER := Color(0.42, 0.09, 0.07, 0.0)

const ALL := {
	# ---- Our acid
	"spit": {
		"bursts": [
			{"shape": Shapes.DROP, "n": 5, "arc": 1.1, "v": [2.2, 4.6], "up": [0.4, 1.6], "size": [0.07, 0.13], "life": [0.16, 0.28], "way": Burst.ALONG, "curve": Burst.FADE, "hop": Burst.SPLASH},
			{"shape": Shapes.HALO, "size": 0.75, "life": 0.09, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": 1, "curve": Burst.FADE},
		],
	},
	"spit_fire": {
		"bursts": [
			{"shape": Shapes.BALL, "n": 3, "arc": 0.8, "v": [1.6, 3.6], "up": [0.2, 0.9], "size": [0.16, 0.28], "life": [0.12, 0.22], "spin": 5.0, "fall": 0.0, "col": FIRE, "to": SMOULDER, "curve": Burst.PUFF},
		],
	},
	"acid": {
		"bursts": [
			{"shape": Shapes.DROP, "n": 7, "even": true, "v": [1.3, 2.7], "up": [1.6, 3.2], "size": [0.12, 0.21], "life": [0.35, 0.6], "way": Burst.ALONG, "hop": Burst.SPLASH},
			{"shape": Shapes.HALO, "size": 0.9, "life": 0.12, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": 1, "curve": Burst.FADE},
		],
		"stains": [[SPLASH, 0.42, 0.02, 1.5, 0]],
	},
	"acid_fire": {
		"bursts": [
			{"shape": Shapes.BALL, "n": 3, "v": [0.5, 1.3], "up": [0.8, 1.8], "size": [0.15, 0.25], "life": [0.16, 0.28], "spin": 5.0, "fall": 0.0, "col": FIRE, "to": SMOULDER, "curve": Burst.PUFF},
		],
	},
	# ---- Blows. Paints: shell, dark shell, blood
	"hit": {
		"bursts": [
			{"shape": Shapes.SHARD, "n": 4, "even": true, "r": 0.3, "v": [2.6, 4.2], "up": [2.2, 4.0], "size": [0.2, 0.32], "life": [0.3, 0.5], "spin": 14.0},
			{"shape": Shapes.CRUMB, "n": 2, "v": [1.2, 2.6], "up": [1.4, 2.8], "size": [0.06, 0.1], "life": [0.25, 0.4], "col": 1},
			{"shape": Shapes.STAR, "size": 1.0, "life": 0.1, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": WHITE, "curve": Burst.FADE},
		],
	},
	"kill": {
		"bursts": [
			{"shape": Shapes.STAR, "size": 1.5, "life": 0.13, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": WHITE, "curve": Burst.FADE},
			{"shape": Shapes.SHARD, "n": 7, "even": true, "r": 0.25, "v": [2.2, 3.8], "up": [2.8, 5.0], "size": [0.22, 0.36], "life": [0.55, 0.85], "spin": 12.0},
			{"shape": Shapes.SHARD, "n": 4, "even": true, "r": 0.2, "v": [1.6, 3.0], "up": [3.2, 5.4], "size": [0.17, 0.26], "life": [0.5, 0.8], "spin": 14.0, "col": 1},
			{"shape": Shapes.DROP, "n": 6, "even": true, "r": 0.2, "v": [1.8, 3.2], "up": [1.6, 3.4], "size": [0.12, 0.2], "life": [0.4, 0.65], "way": Burst.ALONG, "hop": Burst.SPLASH, "col": 2},
			{"shape": Shapes.PUFF, "n": 6, "even": true, "r": 0.35, "v": [1.6, 2.4], "up": [0.1, 0.5], "y": -0.2, "size": [0.78, 1.16], "life": [0.32, 0.52], "fall": 0.0, "drag": 4.5, "curve": Burst.CLOUD, "spin": 2.0, "col": 3},
		],
		"stains": [[SPLASH, 0.55, 0.05, 2.2, 2]],
	},
	"hurt": {
		"bursts": [
			{"shape": Shapes.STAR, "size": 1.3, "life": 0.13, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": Color(1.0, 0.45, 0.35, 1.0), "curve": Burst.FADE},
			{"shape": Shapes.SHARD, "n": 5, "v": [1.6, 3.0], "up": [2.0, 3.8], "size": [0.12, 0.18], "life": [0.4, 0.6], "spin": 14.0},
			{"shape": Shapes.DROP, "n": 5, "v": [1.2, 2.6], "up": [1.6, 3.0], "size": [0.08, 0.13], "life": [0.35, 0.5], "way": Burst.ALONG, "hop": Burst.SPLASH, "col": Pal.BLOOD},
		],
		"signs": [[RING, 0.25, 1.05, 0.0, 0.25, 0.35, Pal.BLOOD, 0.9]],
	},
	"worker_hurt": {
		"bursts": [{"shape": Shapes.SHARD, "n": 3, "v": [1.0, 2.0], "up": [1.6, 2.8], "size": [0.08, 0.13], "life": [0.3, 0.45], "spin": 14.0}],
	},
	"worker_died": {
		"bursts": [
			{"shape": Shapes.SHARD, "n": 6, "even": true, "v": [1.0, 2.2], "up": [2.0, 3.6], "size": [0.1, 0.17], "life": [0.45, 0.65], "spin": 13.0},
			{"shape": Shapes.PUFF, "n": 3, "even": true, "v": [0.8, 1.4], "up": [0.4, 0.8], "size": [0.48, 0.67], "life": [0.3, 0.45], "fall": 0.0, "drag": 4.0, "curve": Burst.CLOUD, "spin": 2.0, "col": 1},
		],
	},
	"death": {
		"bursts": [
			{"shape": Shapes.STAR, "size": 2.2, "life": 0.18, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": WHITE, "curve": Burst.FADE},
			{"shape": Shapes.SHARD, "n": 9, "even": true, "v": [1.2, 2.6], "up": [2.4, 4.4], "size": [0.14, 0.24], "life": [0.7, 1.0], "spin": 11.0},
			{"shape": Shapes.STAR, "n": 12, "r": [0.1, 0.6], "v": [0.1, 0.4], "up": [0.7, 1.5], "size": [0.2, 0.36], "life": [0.7, 1.2], "wait": [0.35, 1.0], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Color(0.56, 0.88, 0.66, 0.8)},
		],
		"signs": [[RING, 2.6, 0.3, 0.0, 0.5, 0.7, Pal.BLOOD, 0.6], [RING, 0.3, 2.0, 0.5, 0.6, 0.8, Pal.JADE_LIGHT, 0.6]],
		"lights": [[4.0, 1.4, 0.0, 1.1, Pal.JADE_LIGHT]],
	},
	# ---- Blasts. Size 1 = a radius of one tile
	"boom": {
		"bursts": [
			{"shape": Shapes.HALO, "size": 2.7, "life": 0.13, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": Color(1.0, 0.86, 0.5, 1.0), "curve": Burst.FADE},
			{"shape": Shapes.BALL, "n": 8, "even": true, "v": [3.0, 5.0], "up": [0.3, 1.4], "size": [0.4, 0.66], "life": [0.24, 0.4], "spin": 5.0, "fall": 0.0, "drag": 6.0, "curve": Burst.PUFF, "col": FIRE, "to": SMOULDER, "vary": 0.3},
			{"shape": Shapes.BALL, "n": 5, "v": [0.3, 1.6], "up": [1.2, 2.8], "size": [0.6, 0.86], "life": [0.28, 0.46], "spin": 4.0, "fall": 0.0, "drag": 4.0, "curve": Burst.PUFF, "col": FIRE, "to": SMOULDER, "vary": 0.3},
			{"shape": Shapes.PUFF, "n": 6, "even": true, "v": [1.6, 2.8], "up": [0.8, 1.6], "size": [0.5, 0.75], "life": [0.4, 0.62], "wait": [0.12, 0.2], "fall": -0.6, "drag": 3.2, "curve": Burst.CLOUD, "spin": 2.0, "col": Color(0.42, 0.31, 0.32), "to": Color(0.22, 0.15, 0.19)},
			{"shape": Shapes.LOBE, "n": 9, "v": [1.8, 4.4], "up": [3.0, 5.6], "size": [0.07, 0.12], "life": [0.45, 0.85], "way": Burst.ALONG, "fall": 10.0, "hop": 0.3, "col": Pal.FLAME_HOT, "to": Pal.FLAME_DARK, "fixed": true},
		],
		"signs": [[RING, 0.35, 1.0, 0.0, 0.2, 0.5, Color("#ffb25a"), 1.0]],
		"stains": [[SCORCH, 1.05, 0.03, 3.4, 0]],
		"lights": [[3.4, 2.6, 0.0, 0.34, Pal.FLAME]],
	},
	"spores": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 8, "even": true, "r": 0.15, "v": [1.2, 2.2], "up": [0.3, 0.9], "size": [0.7, 1.05], "life": [0.6, 0.95], "fall": 0.0, "drag": 3.2, "curve": Burst.CLOUD, "spin": 1.5, "col": Color("#b4c653")},
			{"shape": Shapes.SPORE, "n": 14, "even": true, "v": [1.6, 3.6], "up": [0.6, 1.8], "size": [0.22, 0.38], "life": [0.6, 1.0], "fall": -0.25, "drag": 3.0, "curve": Burst.PUFF, "spin": 2.0, "col": Color("#d6e070"), "to": Color("#7c9a3c")},
		],
		"signs": [[RING, 0.3, 1.12, 0.0, 0.3, 0.6, Color("#c8dc60"), 0.7]],
	},
	# ---- Earth. Paints: pale, middle, stone
	"slam": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 9, "even": true, "r": 0.4, "v": [2.4, 3.4], "up": [0.4, 1.1], "size": [0.71, 1.10], "life": [0.36, 0.55], "fall": 0.0, "drag": 5.0, "curve": Burst.CLOUD, "spin": 2.0},
			{"shape": Shapes.CRUMB, "n": 12, "even": true, "r": 0.3, "v": [1.2, 2.8], "up": [3.0, 5.4], "size": [0.1, 0.2], "life": [0.5, 0.75], "col": 1},
		],
		"stains": [[CRACKS, 1.25, 0.0, 2.4, 1]],
	},
	"dash": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 7, "arc": 2.6, "even": true, "r": 0.25, "v": [1.1, 2.9], "up": [0.3, 1.0], "y": 0.12, "size": [0.56, 1.02], "life": [0.3, 0.5], "fall": 0.0, "drag": 4.5, "curve": Burst.CLOUD, "spin": 2.5},
			{"shape": Shapes.CRUMB, "n": 6, "arc": 1.7, "v": [2.0, 4.2], "up": [1.4, 3.0], "y": 0.1, "size": [0.09, 0.16], "life": [0.35, 0.55]},
		],
	},
	"dust": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 3, "v": [0.7, 1.4], "up": [0.4, 0.9], "y": 0.12, "size": [0.43, 0.67], "life": [0.28, 0.42], "fall": 0.0, "drag": 4.0, "curve": Burst.CLOUD, "spin": 2.0},
			{"shape": Shapes.CRUMB, "n": 3, "v": [0.8, 1.8], "up": [1.2, 2.4], "y": 0.1, "size": [0.05, 0.09], "life": [0.25, 0.4], "col": 1},
		],
	},
	"land": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 7, "even": true, "r": 0.2, "v": [1.6, 2.3], "up": [0.2, 0.6], "y": 0.1, "size": [0.48, 0.71], "life": [0.28, 0.42], "fall": 0.0, "drag": 5.0, "curve": Burst.CLOUD, "spin": 2.0},
			{"shape": Shapes.CRUMB, "n": 4, "v": [0.8, 2.0], "up": [1.6, 3.0], "y": 0.1, "size": [0.06, 0.1], "life": [0.3, 0.5], "col": 1},
		],
	},
	"bounce": {
		"bursts": [
			{"shape": Shapes.CRUMB, "n": 6, "v": [1.0, 2.4], "up": [1.6, 3.2], "size": [0.07, 0.13], "life": [0.35, 0.55], "col": 2},
			{"shape": Shapes.STAR, "size": 0.7, "life": 0.09, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "y": 0.35, "col": SPARK, "curve": Burst.FADE},
		],
	},
	"burrow": {
		"bursts": [
			{"shape": Shapes.CRUMB, "n": 11, "even": true, "r": [0.25, 0.45], "v": [0.5, 1.5], "up": [2.0, 3.8], "y": 0.1, "size": [0.1, 0.19], "life": [0.45, 0.65], "col": 1},
			{"shape": Shapes.PUFF, "n": 4, "even": true, "r": 0.3, "v": [0.8, 1.4], "up": [0.4, 0.9], "y": 0.12, "size": [0.53, 0.78], "life": [0.35, 0.5], "fall": 0.0, "drag": 3.5, "curve": Burst.CLOUD, "spin": 2.0},
		],
	},
	"emerge": {
		"bursts": [
			{"shape": Shapes.CRUMB, "n": 16, "even": true, "r": [0.2, 0.45], "v": [1.0, 2.6], "up": [3.4, 6.2], "y": 0.1, "size": [0.12, 0.24], "life": [0.6, 0.9], "col": 1},
			{"shape": Shapes.PUFF, "n": 6, "even": true, "r": 0.35, "v": [1.6, 2.2], "up": [0.4, 1.0], "y": 0.12, "size": [0.62, 0.91], "life": [0.36, 0.55], "fall": 0.0, "drag": 4.0, "curve": Burst.CLOUD, "spin": 2.0},
		],
		"stains": [[CRACKS, 0.95, 0.0, 1.8, 1]],
	},
	"wall": {
		"bursts": [
			{"shape": Shapes.CRUMB, "n": 6, "v": [0.8, 2.2], "up": [1.4, 3.2], "y": [0.3, 0.8], "size": [0.1, 0.18], "life": [0.4, 0.6], "col": 2},
			{"shape": Shapes.PUFF, "n": 2, "v": [0.5, 1.0], "up": [0.3, 0.8], "y": [0.3, 0.6], "size": [0.48, 0.67], "life": [0.3, 0.45], "fall": 0.0, "drag": 3.0, "curve": Burst.CLOUD, "spin": 2.0},
		],
	},
	"secret": {
		"bursts": [
			{"shape": Shapes.CRUMB, "n": 20, "v": [1.4, 4.0], "up": [2.0, 5.4], "y": [0.2, 1.0], "size": [0.18, 0.36], "life": [0.7, 1.1], "col": 2},
			{"shape": Shapes.PUFF, "n": 9, "even": true, "v": [1.4, 2.7], "up": [0.6, 1.4], "y": [0.2, 0.8], "size": [0.91, 1.40], "life": [0.55, 0.85], "fall": 0.0, "drag": 3.2, "curve": Burst.CLOUD, "spin": 1.6},
			{"shape": Shapes.STAR, "n": 6, "r": [0.2, 0.8], "v": [0.1, 0.5], "up": [0.5, 1.2], "y": 0.5, "size": [0.24, 0.4], "life": [0.6, 0.9], "wait": [0.4, 0.9], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Pal.TEAL},
		],
		"signs": [[RING, 0.4, 2.6, 0.1, 0.5, 0.9, Pal.TEAL, 0.6]],
		"lights": [[4.0, 1.6, 0.2, 1.0, Pal.TEAL]],
	},
	"door": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 5, "r": [0.1, 0.8], "v": [0.6, 1.2], "up": [0.3, 0.9], "y": [0.1, 0.4], "size": [0.57, 0.87], "life": [0.4, 0.6], "fall": 0.0, "drag": 3.0, "curve": Burst.CLOUD, "spin": 1.8},
			{"shape": Shapes.CRUMB, "n": 6, "r": [0.1, 0.8], "v": [0.3, 1.1], "up": [0.4, 1.8], "y": [0.4, 1.0], "size": [0.07, 0.14], "life": [0.45, 0.65], "col": 1},
		],
	},
	# ---- Good things. Paints: colour, pale
	"heal": {
		"bursts": [
			{"shape": Shapes.PETAL, "n": 11, "even": true, "r": [0.55, 1.0], "y": [0.1, 0.4], "v": [0.0, 0.2], "up": [1.2, 2.0], "size": [0.34, 0.5], "life": [0.75, 1.15], "wait": [0.0, 0.4], "fall": 0.4, "drag": 0.6, "way": Burst.SWAY, "spin": 3.0, "col": Color("#b4f59a"), "to": Pal.JADE_LIGHT, "curve": Burst.SWELL},
			{"shape": Shapes.STAR, "n": 5, "even": true, "r": [0.4, 0.9], "v": 0.0, "up": [0.8, 1.4], "size": [0.3, 0.46], "life": [0.4, 0.6], "wait": [0.1, 0.6], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Color(0.7, 1.0, 0.75, 0.9)},
		],
		"signs": [[RING, 1.5, 0.75, 0.0, 0.45, 0.5, Pal.FERN_LIGHT, 0.65]],
		"lights": [[3.0, 1.1, 0.0, 0.8, Pal.FERN_LIGHT]],
	},
	"gold": {
		"bursts": [
			{"shape": Shapes.NUGGET, "n": 10, "even": true, "r": 0.3, "y": 0.5, "v": [1.2, 2.4], "up": [3.0, 5.0], "size": [0.17, 0.27], "life": [0.65, 0.95], "fall": 12.0, "hop": 0.4, "col": Pal.GOLD, "spin": 9.0},
			{"shape": Shapes.STAR, "n": 6, "even": true, "r": [0.4, 0.9], "v": [0.0, 0.3], "up": [0.6, 1.8], "size": [0.36, 0.6], "life": [0.35, 0.6], "wait": [0.0, 0.45], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Pal.AMBER_LIGHT},
		],
		"lights": [[2.8, 1.1, 0.0, 0.5, Pal.GOLD]],
	},
	"spark": {
		"bursts": [
			{"shape": Shapes.STAR, "n": 4, "even": true, "r": 0.2, "v": [0.5, 0.9], "up": [0.6, 1.5], "size": [0.22, 0.34], "life": [0.28, 0.42], "wait": [0.0, 0.1], "fall": 0.0, "drag": 3.0, "way": Burst.FACE, "curve": Burst.SWELL},
		],
	},
	"item": {
		"bursts": [
			{"shape": Shapes.HALO, "size": 2.0, "life": 0.18, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "curve": Burst.FADE},
			{"shape": Shapes.NUGGET, "n": 12, "even": true, "r": 0.3, "y": 0.5, "v": [1.0, 2.1], "up": [4.0, 6.2], "size": [0.17, 0.28], "life": [0.75, 1.05], "wait": [0.0, 0.12], "fall": 12.5, "hop": 0.4, "spin": 12.0},
			{"shape": Shapes.STAR, "n": 8, "even": true, "r": [0.4, 0.95], "v": [0.0, 0.2], "up": [1.0, 2.6], "size": [0.36, 0.62], "life": [0.4, 0.7], "wait": [0.05, 0.6], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": 1},
		],
		"signs": [[RING, 0.25, 1.5, 0.0, 0.42, 0.5, 0, 0.85], [RING, 0.25, 1.05, 0.14, 0.4, 0.3, 1, 0.5]],
		"lights": [[3.2, 1.5, 0.0, 0.8, 0]],
	},
	"buy": {
		"bursts": [
			{"shape": Shapes.NUGGET, "n": 7, "even": true, "v": [0.5, 1.2], "up": [2.6, 4.0], "y": 0.6, "size": [0.16, 0.24], "life": [0.5, 0.75], "fall": 12.0, "hop": 0.4, "col": Pal.AMBER, "spin": 12.0},
			{"shape": Shapes.STAR, "n": 3, "r": [0.2, 0.4], "v": 0.0, "up": [0.5, 1.2], "y": 0.7, "size": [0.3, 0.42], "life": [0.3, 0.5], "wait": [0.0, 0.25], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Pal.AMBER_LIGHT},
		],
	},
	"chest": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 4, "even": true, "r": 0.3, "v": [1.1, 1.8], "up": [0.2, 0.6], "y": 0.1, "size": [0.48, 0.71], "life": [0.3, 0.45], "fall": 0.0, "drag": 4.0, "curve": Burst.CLOUD, "spin": 2.0, "col": 1},
			{"shape": Shapes.NUGGET, "n": 12, "even": true, "v": [0.7, 1.9], "up": [3.6, 5.8], "y": 0.4, "size": [0.17, 0.28], "life": [0.7, 1.0], "wait": [0.05, 0.2], "fall": 12.5, "hop": 0.4, "col": Pal.GOLD, "spin": 12.0},
			{"shape": Shapes.STAR, "n": 6, "r": [0.1, 0.5], "v": 0.0, "up": [0.8, 2.0], "y": 0.5, "size": [0.28, 0.46], "life": [0.4, 0.65], "wait": [0.1, 0.6], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Pal.AMBER_LIGHT},
		],
		"lights": [[3.2, 1.5, 0.05, 0.8, Pal.GOLD]],
	},
	"hatch": {
		"bursts": [
			{"shape": Shapes.SHARD, "n": 7, "even": true, "r": 0.1, "v": [0.9, 1.9], "up": [2.0, 3.6], "size": [0.14, 0.22], "life": [0.5, 0.75], "spin": 11.0, "col": Pal.SILK},
			{"shape": Shapes.DROP, "n": 4, "v": [0.6, 1.4], "up": [1.2, 2.4], "size": [0.07, 0.11], "life": [0.35, 0.5], "way": Burst.ALONG, "hop": Burst.SPLASH, "col": Pal.CREAM},
			{"shape": Shapes.STAR, "size": 0.9, "life": 0.12, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": WHITE, "curve": Burst.FADE},
		],
	},
	"lay": {
		"bursts": [
			{"shape": Shapes.PUFF, "n": 3, "even": true, "r": 0.1, "v": [0.6, 1.0], "up": [0.1, 0.4], "y": 0.08, "size": [0.36, 0.53], "life": [0.25, 0.36], "fall": 0.0, "drag": 4.0, "curve": Burst.CLOUD, "spin": 2.0},
		],
	},
	"rage": {
		"bursts": [
			{"shape": Shapes.BALL, "n": 11, "even": true, "r": 0.5, "v": [3.4, 4.6], "up": [0.6, 1.6], "size": [0.36, 0.52], "life": [0.28, 0.42], "spin": 4.0, "fall": 0.0, "drag": 5.0, "curve": Burst.PUFF, "col": Color(1.0, 0.3, 0.12, 0.9), "to": Color(0.5, 0.04, 0.1, 0.0)},
		],
		"signs": [[RING, 0.5, 2.0, 0.0, 0.34, 0.7, Pal.BLOOD, 0.9]],
		"lights": [[3.4, 1.8, 0.0, 0.5, Pal.BLOOD]],
	},
	"shield": {
		"bursts": [
			{"shape": Shapes.STAR, "n": 6, "even": true, "r": 0.7, "v": [0.2, 0.5], "up": [0.4, 1.4], "size": [0.24, 0.4], "life": [0.35, 0.55], "wait": [0.0, 0.2], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Color("#bff6ff")},
		],
		"signs": [[RING, 1.7, 0.8, 0.0, 0.22, 0.5, Pal.COBALT_LIGHT, 0.9]],
	},
	"shield_end": {
		"bursts": [
			{"shape": Shapes.SHARD, "n": 13, "even": true, "r": [0.55, 0.8], "v": [1.6, 2.8], "up": [1.0, 3.6], "y": [0.2, 1.1], "size": [0.14, 0.24], "life": [0.45, 0.7], "spin": 12.0, "col": Color("#cdf4ff")},
			{"shape": Shapes.STAR, "size": 1.8, "life": 0.12, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "y": 0.5, "col": Color("#bff6ff"), "curve": Burst.FADE},
		],
		"signs": [[RING, 0.8, 1.5, 0.0, 0.25, 0.3, Pal.COBALT_LIGHT, 0.8]],
	},
	"active": {
		"bursts": [
			{"shape": Shapes.STAR, "n": 5, "even": true, "r": 0.4, "v": [0.4, 0.8], "up": [0.8, 1.6], "size": [0.24, 0.38], "life": [0.3, 0.5], "wait": [0.0, 0.1], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": Pal.AMBER_LIGHT},
		],
		"signs": [[RING, 0.3, 1.1, 0.0, 0.3, 0.4, Pal.AMBER_LIGHT, 0.7]],
	},
	"honey": {
		"bursts": [
			{"shape": Shapes.DROP, "size": [0.24, 0.36], "y": 9.0, "v": 0.0, "up": -7.0, "fall": 9.0, "drag": 0.0, "life": 1.5, "way": Burst.ALONG, "hop": Burst.SPLASH, "col": Color("#ffcf4a")},
			{"shape": Shapes.DROP, "n": 3, "even": true, "v": [0.7, 1.4], "up": [1.2, 2.2], "y": 0.1, "size": [0.08, 0.12], "life": [0.3, 0.4], "wait": 0.8, "way": Burst.ALONG, "hop": Burst.SPLASH, "col": Color("#ffb52c")},
		],
		"stains": [[POOL, 0.32, 0.78, 1.4, Color("#ffa51f")]],
	},
	# ---- The room. Paints: light of the floor, dust
	"room_clear": {
		"bursts": [
			{"shape": Shapes.STAR, "n": 12, "even": true, "r": [1.5, 6.5], "v": 0.0, "up": [0.2, 0.6], "y": [0.2, 0.6], "size": [0.24, 0.42], "life": [0.5, 0.8], "wait": [0.15, 0.7], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL},
		],
		"signs": [[WAVE, 0.6, 11.5, 0.0, 1.0, 2.6, 0, 0.24]],
	},
	"challenge": {
		"signs": [[WAVE, 9.0, 1.0, 0.0, 0.6, 1.8, Pal.CURSE, 0.42]],
	},
	"click": {"signs": [[RING, 0.12, 0.36, 0.0, 0.2, 0.12, 0, 0.8]]},
	# ---- The big moments
	"boss": {
		"bursts": [
			{"shape": Shapes.CRUMB, "n": 26, "r": [0.0, 4.4], "v": 0.0, "up": 0.0, "y": [7.0, 9.0], "size": [0.09, 0.2], "life": [1.2, 1.6], "wait": [0.0, 0.7], "fall": 16.0, "drag": 0.0, "col": 1, "fixed": true},
			{"shape": Shapes.PUFF, "n": 14, "even": true, "r": 0.7, "v": [3.2, 4.5], "up": [0.4, 1.2], "y": 0.15, "size": [0.87, 1.30], "life": [0.55, 0.85], "wait": 0.55, "fall": 0.0, "drag": 3.6, "curve": Burst.CLOUD, "spin": 1.8},
			{"shape": Shapes.CRUMB, "n": 16, "even": true, "r": 0.5, "v": [1.8, 4.0], "up": [3.6, 6.6], "y": 0.1, "size": [0.14, 0.28], "life": [0.8, 1.1], "wait": 0.55, "col": 2},
		],
		"signs": [[RING, 2.4, 0.6, 0.0, 0.55, 0.9, Pal.CURSE, 0.55], [RING, 0.6, 3.4, 0.55, 0.45, 0.7, Pal.BLOOD, 0.75], [WAVE, 0.6, 11.0, 0.6, 0.9, 2.0, Pal.CURSE, 0.3]],
		"stains": [[CRACKS, 1.9, 0.5, 4.0, 1]],
		"lights": [[5.5, 2.0, 0.5, 1.0, Pal.BLOOD]],
	},
	"boss_pop": {
		"bursts": [
			{"shape": Shapes.HALO, "size": 1.5, "life": 0.12, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": WHITE, "curve": Burst.FADE},
			{"shape": Shapes.BALL, "n": 4, "even": true, "v": [1.8, 2.8], "up": [0.8, 2.0], "size": [0.38, 0.58], "life": [0.26, 0.4], "spin": 5.0, "fall": 0.0, "drag": 5.0, "curve": Burst.PUFF, "col": FIRE, "to": SMOULDER},
			{"shape": Shapes.SHARD, "n": 4, "even": true, "v": [1.6, 3.2], "up": [2.6, 4.6], "size": [0.18, 0.3], "life": [0.6, 0.9], "spin": 12.0},
		],
	},
	"boss_down": {
		"bursts": [
			{"shape": Shapes.STAR, "size": 5.0, "life": 0.2, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "y": 0.6, "col": WHITE, "curve": Burst.FADE},
			{"shape": Shapes.BALL, "n": 14, "even": true, "r": 0.4, "v": [3.0, 8.5], "up": [0.6, 2.4], "size": [0.7, 1.15], "life": [0.36, 0.55], "spin": 5.0, "fall": 0.0, "drag": 5.0, "curve": Burst.PUFF, "col": FIRE, "to": SMOULDER, "vary": 0.4},
			{"shape": Shapes.SHARD, "n": 20, "even": true, "r": 0.4, "v": [2.4, 5.4], "up": [4.0, 7.6], "y": 0.6, "size": [0.24, 0.42], "life": [0.9, 1.3], "spin": 10.0},
			{"shape": Shapes.SHARD, "n": 10, "even": true, "r": 0.3, "v": [1.4, 3.6], "up": [5.0, 8.0], "y": 0.6, "size": [0.18, 0.32], "life": [0.9, 1.3], "spin": 12.0, "col": 1},
			{"shape": Shapes.DROP, "n": 14, "even": true, "v": [2.0, 5.0], "up": [2.4, 5.4], "y": 0.5, "size": [0.14, 0.26], "life": [0.8, 1.1], "way": Burst.ALONG, "hop": Burst.SPLASH, "col": 2},
			{"shape": Shapes.NUGGET, "n": 22, "even": true, "r": [0.3, 1.4], "v": [0.4, 2.2], "up": [4.0, 7.5], "y": 0.4, "size": [0.17, 0.3], "life": [1.0, 1.5], "wait": [0.1, 0.5], "fall": 11.0, "hop": 0.4, "col": Pal.GOLD, "spin": 12.0},
		],
		"signs": [[RING, 0.5, 4.2, 0.0, 0.5, 0.9, Pal.AMBER_LIGHT, 0.8], [RING, 0.4, 3.0, 0.14, 0.5, 0.6, 0, 0.8], [WAVE, 0.8, 13.0, 0.1, 1.2, 2.8, Pal.AMBER, 0.32]],
		"stains": [[SCORCH, 1.9, 0.05, 5.0, 0], [CRACKS, 2.1, 0.0, 5.0, 1]],
		"lights": [[7.0, 3.0, 0.0, 0.9, Pal.AMBER_LIGHT]],
	},
	# paints: colour of the family, pale, deep
	"transform_in": {
		"bursts": [
			{"shape": Shapes.DROP, "n": 14, "even": true, "r": [1.9, 2.2], "v": [-4.8, -4.4], "up": [0.4, 1.0], "y": [0.1, 0.3], "size": [0.13, 0.2], "life": [0.4, 0.44], "wait": [0.0, 0.05], "fall": 0.0, "drag": 0.0, "way": Burst.ALONG, "hop": Burst.FREE},
			{"shape": Shapes.STAR, "n": 8, "even": true, "r": [1.2, 1.5], "v": [-3.4, -3.0], "up": [0.6, 1.4], "size": [0.24, 0.36], "life": 0.38, "wait": [0.02, 0.08], "fall": 0.0, "drag": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": 1},
		],
		"signs": [[RING, 2.4, 0.35, 0.0, 0.42, 0.9, 0, 0.9]],
		"lights": [[3.0, 1.2, 0.0, 0.45, 0]],
	},
	"transform_out": {
		"bursts": [
			{"shape": Shapes.HALO, "size": 4.4, "life": 0.22, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "y": 0.4, "col": 1, "curve": Burst.FADE},
			{"shape": Shapes.STAR, "size": 3.6, "life": 0.18, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "y": 0.4, "col": WHITE, "curve": Burst.FADE},
			{"shape": Shapes.SHARD, "n": 11, "even": true, "r": 0.4, "v": [2.4, 4.2], "up": [3.0, 5.4], "size": [0.2, 0.32], "life": [0.6, 0.9], "spin": 12.0, "col": Pal.JADE},
			{"shape": Shapes.STAR, "n": 10, "even": true, "r": [0.3, 1.1], "v": [0.0, 0.3], "up": [0.6, 2.0], "size": [0.28, 0.5], "life": [0.4, 0.6], "wait": [0.1, 0.55], "fall": 0.0, "way": Burst.FACE, "curve": Burst.SWELL, "col": 1},
		],
		"signs": [[RING, 0.3, 3.2, 0.0, 0.5, 1.1, 0, 1.0], [RING, 0.3, 2.0, 0.12, 0.5, 0.5, 1, 0.7], [WAVE, 0.6, 7.0, 0.05, 0.8, 1.8, 0, 0.42]],
		"lights": [[5.5, 2.6, 0.0, 0.8, 0]],
	},
	"family_venin": {
		"bursts": [{"shape": Shapes.DROP, "n": 18, "even": true, "r": 0.4, "v": [1.8, 3.4], "up": [4.4, 7.0], "size": [0.2, 0.36], "life": [0.8, 1.1], "wait": [0.0, 0.2], "fall": 13.0, "way": Burst.ALONG, "hop": Burst.SPLASH}],
		"stains": [[SPLASH, 1.5, 0.05, 2.6, 0]],
	},
	"family_vol": {
		"bursts": [{"shape": Shapes.PETAL, "n": 18, "even": true, "r": 0.4, "v": [2.6, 5.0], "up": [3.6, 5.6], "size": [0.36, 0.56], "life": [0.9, 1.3], "wait": [0.0, 0.15], "fall": 5.0, "drag": 1.8, "way": Burst.SWAY, "spin": 5.0, "hop": Burst.FREE}],
	},
	"family_colonie": {
		"bursts": [
			{"shape": Shapes.NUGGET, "n": 14, "even": true, "r": 0.4, "v": [1.8, 3.4], "up": [4.4, 6.8], "size": [0.22, 0.36], "life": [0.9, 1.2], "wait": [0.0, 0.2], "fall": 12.5, "hop": 0.42, "spin": 11.0},
			{"shape": Shapes.SHARD, "n": 8, "even": true, "r": 0.4, "v": [2.0, 3.2], "up": [3.0, 5.0], "size": [0.22, 0.34], "life": [0.8, 1.1], "wait": 0.05, "spin": 10.0, "col": Pal.SILK},
		],
	},
	# ---- Enemy fire. Paint: its colour
	"glue": {
		"bursts": [
			{"shape": Shapes.DROP, "n": 5, "arc": 1.3, "v": [1.8, 3.6], "up": [0.6, 1.8], "size": [0.08, 0.14], "life": [0.2, 0.34], "way": Burst.ALONG, "curve": Burst.FADE, "hop": Burst.SPLASH},
			{"shape": Shapes.HALO, "size": 0.9, "life": 0.11, "way": Burst.FACE, "fall": 0.0, "v": 0.0, "col": Color(1.0, 0.36, 0.2, 0.8), "curve": Burst.FADE},
		],
	},
	"glue_end": {
		"bursts": [
			{"shape": Shapes.DROP, "n": 5, "even": true, "v": [0.9, 1.8], "up": [1.2, 2.4], "size": [0.09, 0.15], "life": [0.3, 0.45], "way": Burst.ALONG, "hop": Burst.SPLASH},
		],
		"stains": [[SPLASH, 0.3, 0.02, 0.9, 0]],
	},
	"web": {
		"signs": [[RING, 0.2, 0.75, 0.0, 0.25, 0.3, Pal.SILK, 0.6]],
	},
}

## Shell, dark shell and blood of every creature.
const BODY := {
	"termite": [Pal.TERMITE_HEAD, Pal.TERMITE, Color("#e8d27a")], "nasute": [Pal.INK_LIGHT, Pal.CREAM, Pal.AMBER], "beetle": [Pal.COBALT, Pal.COBALT_LIGHT, Color("#7fd0c0")],
	"spider": [Pal.INK_LIGHT, Pal.VENOM, Pal.VENOM], "wasp": [Pal.WASP, Pal.WASP_DARK, Pal.AMBER_LIGHT], "gnat": [Pal.SLATE, Pal.SLATE_DARK, Pal.RUST_LIGHT],
	"worm": [Pal.WORM, Pal.WORM_DARK, Color("#c8586a")], "roller": [Pal.SLATE, Pal.SLATE_DARK, Pal.CREAM_DARK], "centi": [Pal.RUST, Pal.SHELL_DARK, Pal.AMBER],
	"rhino": [Pal.SHELL, Pal.AMBER_DARK, Pal.AMBER], "tqueen": [Pal.TERMITE, Pal.TERMITE_HEAD, Color("#e8d27a")], "mantis": [Pal.VENOM, Pal.VENOM_DARK, Pal.ACID],
	"wqueen": [Pal.WASP, Pal.HEART_DARK, Pal.AMBER_LIGHT],
}

## Colour of a transformation: main, pale, deep.
const FAMILY := {
	"venin": [Pal.VENOM, Color("#ecc4ff"), Pal.VENOM_DARK], "vol": [Color("#8fdcf0"), Color("#eafcff"), Pal.COBALT], "colonie": [Pal.AMBER, Pal.AMBER_LIGHT, Pal.AMBER_DARK],
}

static var _bursts := {}


## The bursts of the effect [param name], ready to throw.
static func bursts(name: String) -> Array:
	if not _bursts.has(name):
		_bursts[name] = ALL[name].get("bursts", []).map(func(spec: Dictionary) -> Burst: return Burst.new(spec))
	return _bursts[name]
