extends RefCounted
## Proportions and paint of the seven playable ants, read by ant.gd.

const Pal := preload("res://src/kit/pal.gd")

const WHEAT_RIPE := Color("#efc36a")   # the harvester's shell: wheat in full sun
const HUSK := Color("#7a3f22")         # her dark parts: the brown of a dry husk
const IRON := Color("#40292b")         # the soldier's plates, darker than any floor
const IRON_DARK := Color("#1f1219")
const THREAD_BLUE := Color("#8fa9e6")  # the cool shade in the weaver's silk

## Proportions, in tiles before [member size]. Points on the head are directions on a unit sphere
## (see [method _on_head]); hips and joints are relative to the body's origin at height "stand".
const LOOKS := {
	"cracheuse": {
		"size": 1.15, "shadow": Vector2(0.85, 1.35), "stand": 0.33,
		"tone": [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], "leg": [Pal.JADE, Pal.JADE_DARK, Pal.JADE_LIGHT],
		"thorax": [[Vector3(0, 0.03, -0.1), Vector3(0.15, 0.135, 0.165)], [Vector3(0, 0.005, 0.085), Vector3(0.112, 0.11, 0.13)]], "node": [Vector3(0, -0.005, 0.225), Vector3(0.062, 0.085, 0.045)],
		"head": Vector3(0.235, 0.18, 0.215), "neck": Vector3(0, 0.05, -0.24), "box": 2.3, "narrow": 0.36, "lobes": 0.055,
		"eye": [Vector3(0.84, 0.44, -0.46), 0.088], "jaw": {"len": 0.19, "wide": 0.075, "thick": 0.046, "teeth": 1}, "feel": [0.2, 0.25, 0.022],
		"abd": Vector3(0.275, 0.26, 0.33), "abd_at": Vector3(0, 0.02, 0.25), "abd_tilt": 0.08, "tip": 0.24,
		"hips": [0.1, -0.15, -0.02, 0.1], "feet": [Vector2(0.42, -0.44), Vector2(0.53, 0.0), Vector2(0.45, 0.44)], "thick": 0.044, "lift": 0.33,
	},
	"reine": {
		"size": 1.12, "shadow": Vector2(0.85, 1.6), "stand": 0.36, "lit": 0.12,
		"tone": [Pal.AMBER_DARK, Pal.GOLD, Pal.AMBER_LIGHT], "leg": [Pal.AMBER, Pal.AMBER_DARK, Pal.AMBER_LIGHT],
		"thorax": [[Vector3(0, 0.05, -0.09), Vector3(0.165, 0.16, 0.185)], [Vector3(0, 0.01, 0.11), Vector3(0.115, 0.115, 0.13)]], "node": [Vector3(0, 0.0, 0.25), Vector3(0.07, 0.095, 0.045)],
		"head": Vector3(0.205, 0.17, 0.22), "neck": Vector3(0, 0.06, -0.25), "box": 2.1, "narrow": 0.3, "lobes": 0.0,
		"eye": [Vector3(0.86, 0.38, -0.44), 0.084], "jaw": {"len": 0.15, "wide": 0.055, "thick": 0.038, "teeth": 0}, "feel": [0.21, 0.27, 0.021],
		"abd": Vector3(0.225, 0.205, 0.47), "abd_at": Vector3(0, 0.0, 0.28), "abd_tilt": 0.05, "tip": 0.58,
		"hips": [0.11, -0.16, -0.02, 0.11], "feet": [Vector2(0.43, -0.44), Vector2(0.54, 0.02), Vector2(0.46, 0.5)], "thick": 0.042, "lift": 0.35,
	},
	"legionnaire": {
		"size": 1.14, "shadow": Vector2(1.0, 1.3), "stand": 0.33,
		"tone": [IRON_DARK, IRON, Pal.SHELL_LIGHT], "leg": [IRON, IRON_DARK, Pal.BONE],
		"thorax": [[Vector3(0, 0.03, -0.09), Vector3(0.19, 0.155, 0.17)], [Vector3(0, 0.0, 0.1), Vector3(0.135, 0.12, 0.13)]], "node": [Vector3(0, 0.0, 0.225), Vector3(0.085, 0.1, 0.05)],
		"head": Vector3(0.3, 0.205, 0.255), "neck": Vector3(0, 0.05, -0.22), "box": 4.2, "narrow": 0.06, "lobes": 0.07, "groove": 0.13,
		"eye": [Vector3(0.9, 0.42, -0.62), 0.074], "jaw": {"len": 0.37, "wide": 0.14, "thick": 0.07, "teeth": 3}, "feel": [0.17, 0.22, 0.026],
		"abd": Vector3(0.205, 0.185, 0.25), "abd_at": Vector3(0, 0.0, 0.25), "abd_tilt": 0.02, "tip": 0.3,
		"hips": [0.13, -0.15, -0.01, 0.12], "feet": [Vector2(0.43, -0.36), Vector2(0.53, 0.04), Vector2(0.47, 0.42)], "thick": 0.058, "lift": 0.27, "punch": 1.2,
	},
	"balle": {
		"size": 1.12, "shadow": Vector2(0.85, 1.6), "stand": 0.36,
		"tone": [Pal.RUST_DARK, Pal.RUST, Pal.RUST_LIGHT], "leg": [Pal.RUST, Pal.RUST_DARK, Pal.RUST_LIGHT],
		"thorax": [[Vector3(0, 0.03, -0.12), Vector3(0.135, 0.13, 0.15)], [Vector3(0, 0.02, 0.06), Vector3(0.11, 0.115, 0.15)], [Vector3(0, 0.0, 0.21), Vector3(0.09, 0.09, 0.1)]], "node": [Vector3(0, 0.03, 0.335), Vector3(0.075, 0.125, 0.055)],
		"head": Vector3(0.19, 0.165, 0.245), "neck": Vector3(0, 0.05, -0.25), "box": 2.9, "narrow": 0.16, "lobes": 0.04,
		"eye": [Vector3(0.86, 0.46, -0.5), 0.078], "jaw": {"len": 0.22, "wide": 0.075, "thick": 0.055, "teeth": 2}, "feel": [0.2, 0.24, 0.025],
		"abd": Vector3(0.18, 0.17, 0.4), "abd_at": Vector3(0, 0.0, 0.36), "abd_tilt": 0.12, "tip": 0.62,
		"hips": [0.1, -0.16, 0.0, 0.16], "feet": [Vector2(0.45, -0.46), Vector2(0.56, 0.04), Vector2(0.48, 0.54)], "thick": 0.062, "lift": 0.36, "punch": 1.5,
	},
	"feu": {
		"size": 1.14, "shadow": Vector2(0.75, 1.25), "stand": 0.34,
		"tone": [Pal.FLAME_DARK, Pal.FLAME, Pal.FLAME_HOT], "leg": [Pal.FLAME, Pal.FLAME_DARK, Pal.FLAME_HOT],
		"thorax": [[Vector3(0, 0.03, -0.1), Vector3(0.115, 0.11, 0.15)], [Vector3(0, 0.005, 0.08), Vector3(0.08, 0.085, 0.13)]], "node": [Vector3(0, 0.01, 0.22), Vector3(0.05, 0.075, 0.04)],
		"head": Vector3(0.185, 0.15, 0.2), "neck": Vector3(0, 0.05, -0.22), "box": 2.2, "narrow": 0.4, "lobes": 0.03,
		"eye": [Vector3(0.86, 0.42, -0.44), 0.08], "jaw": {"len": 0.16, "wide": 0.06, "thick": 0.036, "teeth": 1}, "feel": [0.2, 0.2, 0.019],
		"abd": Vector3(0.2, 0.19, 0.34), "abd_at": Vector3(0, 0.02, 0.26), "abd_tilt": 0.5, "tip": 0.66,
		"hips": [0.08, -0.14, -0.02, 0.09], "feet": [Vector2(0.43, -0.48), Vector2(0.55, -0.02), Vector2(0.46, 0.48)], "thick": 0.034, "lift": 0.36, "punch": 0.55,
	},
	"moissonneuse": {
		"size": 1.14, "shadow": Vector2(0.95, 1.3), "stand": 0.33, "lit": 0.1,
		"tone": [HUSK, WHEAT_RIPE, Pal.CREAM], "leg": [Pal.AMBER, HUSK, Pal.CREAM],
		"thorax": [[Vector3(0, 0.03, -0.09), Vector3(0.14, 0.13, 0.15)], [Vector3(0, 0.005, 0.085), Vector3(0.105, 0.105, 0.12)]], "node": [Vector3(0, 0.0, 0.215), Vector3(0.062, 0.085, 0.045)],
		"head": Vector3(0.275, 0.24, 0.25), "neck": Vector3(0, 0.07, -0.21), "box": 2.0, "narrow": 0.16, "lobes": 0.0,
		"eye": [Vector3(0.78, 0.4, -0.56), 0.088], "jaw": {"len": 0.17, "wide": 0.075, "thick": 0.06, "teeth": 3}, "feel": [0.19, 0.23, 0.022],
		"abd": Vector3(0.205, 0.195, 0.255), "abd_at": Vector3(0, 0.01, 0.24), "abd_tilt": 0.06, "tip": 0.36,
		"hips": [0.1, -0.14, -0.02, 0.1], "feet": [Vector2(0.44, -0.4), Vector2(0.53, 0.02), Vector2(0.45, 0.44)], "thick": 0.043, "lift": 0.31,
	},
	"tisserande": {
		"size": 1.14, "shadow": Vector2(0.85, 1.4), "stand": 0.42, "lit": 0.2,
		"tone": [THREAD_BLUE, Pal.SILK, Pal.SILK], "leg": [Pal.SILK, THREAD_BLUE, THREAD_BLUE],
		"thorax": [[Vector3(0, 0.03, -0.14), Vector3(0.1, 0.1, 0.14)], [Vector3(0, -0.005, 0.03), Vector3(0.05, 0.055, 0.12)], [Vector3(0, 0.0, 0.16), Vector3(0.075, 0.08, 0.1)]], "node": [Vector3(0, 0.0, 0.28), Vector3(0.04, 0.06, 0.05)],
		"head": Vector3(0.185, 0.15, 0.2), "neck": Vector3(0, 0.05, -0.25), "box": 2.2, "narrow": 0.46, "lobes": 0.04,
		"eye": [Vector3(0.86, 0.42, -0.42), 0.086], "jaw": {"len": 0.15, "wide": 0.05, "thick": 0.032, "teeth": 0}, "feel": [0.27, 0.32, 0.017],
		"abd": Vector3(0.175, 0.165, 0.27), "abd_at": Vector3(0, 0.01, 0.32), "abd_tilt": 0.1, "tip": 0.5,
		"hips": [0.07, -0.18, -0.02, 0.14], "feet": [Vector2(0.52, -0.62), Vector2(0.68, -0.02), Vector2(0.55, 0.62)], "thick": 0.03, "lift": 0.48,
	},
}
