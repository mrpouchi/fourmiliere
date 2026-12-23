extends RefCounted
## The game's colours. Every model, room, effect and screen picks from here, so the whole game
## reads as one world: warm umber earth, violet shadows, teal fungus light, chartreuse acid, amber gold.

# creatures
const JADE := Color("#3fa67a")
const JADE_DARK := Color("#1d5a4d")
const JADE_LIGHT := Color("#8fe0a8")
const ACID := Color("#b9f53a")
const ACID_DEEP := Color("#4fae22")
const ACID_HOT := Color("#f3ffc2")
const AMBER := Color("#e8a02e")
const AMBER_DARK := Color("#8a4a16")
const AMBER_LIGHT := Color("#ffdf7a")
const SHELL := Color("#5a4038")
const SHELL_DARK := Color("#2a1b1e")
const SHELL_LIGHT := Color("#93705a")
const RUST := Color("#c8492a")
const RUST_DARK := Color("#6d1d1c")
const RUST_LIGHT := Color("#f28a52")
const FLAME := Color("#ff7a1e")
const FLAME_HOT := Color("#ffd84a")
const FLAME_DARK := Color("#a32412")
const WHEAT := Color("#c79a5a")
const WHEAT_DARK := Color("#70482a")
const CREAM := Color("#f0dcb8")
const CREAM_DARK := Color("#b08c68")
const SILK := Color("#fbf4e6")
const TERMITE := Color("#e9cfa0")
const TERMITE_DARK := Color("#a8764c")
const TERMITE_HEAD := Color("#b8602a")
const COBALT := Color("#2f5fc4")
const COBALT_DARK := Color("#152a66")
const COBALT_LIGHT := Color("#7ab6ff")
const INK := Color("#241c30")
const INK_LIGHT := Color("#5b4a72")
const WASP := Color("#ffc22e")
const WASP_DARK := Color("#2b1a1c")
const WORM := Color("#e88a94")
const WORM_DARK := Color("#9c4460")
const SLATE := Color("#8a8a9c")
const SLATE_DARK := Color("#4a4a60")
const VENOM := Color("#c25cff")
const VENOM_DARK := Color("#5e1f96")
const EYE := Color("#150f18")
const BLOOD := Color("#ff4a3c")
const HEART := Color("#f0384a")
const HEART_DARK := Color("#8c1230")
const TEAL := Color("#3fe0c8")
const TEAL_DARK := Color("#136a72")
const BONE := Color("#e6dcc4")
const GOLD := Color("#ffc53a")

# rooms
const BARK := Color("#8a6444")
const BARK_DARK := Color("#43292a")
const BARK_LIGHT := Color("#c79a68")
const MOSS := Color("#6c7c3a")
const MOSS_DARK := Color("#2f4a2c")
const MOSS_LIGHT := Color("#a4ae5c")
const FERN := Color("#3f9a72")
const FERN_DARK := Color("#17484a")
const FERN_LIGHT := Color("#9fe0a0")
const DEAD_LEAF := [Color("#a8562a"), Color("#c98a3a"), Color("#7e4a34")]
const WAX := Color("#f0b84a")
const WAX_DARK := Color("#a4602a")
const WAX_LIGHT := Color("#ffe6a0")
const PAPER := Color("#d8bd92")
const PAPER_DARK := Color("#8a6648")
const CURSE := Color("#d02a4c")
const CURSE_DARK := Color("#4c0e26")

# screen
const UI := Color("#f7ead0")
const UI_DIM := Color("#a8957f")
const UI_OFF := Color("#6a5a58")
const UI_BG := Color("#1c1220")
const UI_BG_LIGHT := Color("#35233a")
const UI_EDGE := Color("#7a5a52")

## Rarity 0-4: grey, green, blue, violet, gold.
const RARITY := [Color("#c4bcb4"), Color("#74e04e"), Color("#4fa6ff"), Color("#c06aff"), Color("#ffc93c")]

## One look per floor. Everything a room needs to feel like its place.
const FLOORS := {
	1: {
		"floor": [Color("#7a5236"), Color("#5d3b2b"), Color("#94683f")], "wall": [Color("#6b4330"), Color("#3d2529"), Color("#2a1a24")],
		"rock": [Color("#7d6a72"), Color("#463848"), Color("#a08c86")], "accent": Color("#c79a6a"),
		"key": Color("#ffd9a0"), "key_energy": 0.62, "sky": Color("#6a5570"), "ground": Color("#3a2030"), "fog": Color("#150b16"), "lamp": Color("#3fe0c8"),
	},
	2: {
		"floor": [Color("#3f6460"), Color("#2c4650"), Color("#5a8270")], "wall": [Color("#35545c"), Color("#1f3044"), Color("#141c32")],
		"rock": [Color("#5c7090"), Color("#2e3a5c"), Color("#8aa4b4")], "accent": Color("#7fd0c0"),
		"key": Color("#c4e6ff"), "key_energy": 0.55, "sky": Color("#4a6a88"), "ground": Color("#1c2244"), "fog": Color("#080e1c"), "lamp": Color("#6aa8ff"),
	},
	3: {
		"floor": [Color("#6b4742"), Color("#472d36"), Color("#8c6350")], "wall": [Color("#b0823a"), Color("#6a3f2a"), Color("#3a1e28")],
		"rock": [Color("#c09a58"), Color("#74502e"), Color("#e4c684")], "accent": Color("#ffb02e"),
		"key": Color("#ffe2a4"), "key_energy": 0.62, "sky": Color("#7a5a58"), "ground": Color("#4a2230"), "fog": Color("#1a0a12"), "lamp": Color("#ffa22e"),
	},
}


## [param c] scaled in brightness by [param k], hue shifted a little toward violet when darkened.
static func shade(c: Color, k: float) -> Color:
	var d := Color(c.r * k, c.g * k, c.b * k, c.a)
	return d.lerp(Color(d.r * 0.92, d.g * 0.84, d.b * 1.12, c.a), clampf(1.0 - k, 0.0, 1.0))
