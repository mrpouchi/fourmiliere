class_name ItemIcons
extends RefCounted
## The shapes of each item's 14 px icon. Visual only.


## Returns the shapes for item [param id]'s icon.
static func icon(id: String) -> Array:
	match id:
		"split": return [Art.E(0, -2, 2.2, 2.6, "acid"), Art.E(-3.6, 2.2, 1.6, 2.2, "acid", 0.6), Art.E(3.6, 2.2, 1.6, 2.2, "acid", -0.6)]
		"concentrated": return [Art.E(0, -3.4, 1.4, 1.8, "acid"), Art.E(0, 1, 3.8, 4.2, "acid"), Art.E(-0.9, 0.2, 1.2, 1.4, "#f4ffd0")]
		"gland": return [Art.L(-5.5, -2.5, -2, -2.5, "#eaffb0", 0.5), Art.L(-6, 0.5, -2.5, 0.5, "#eaffb0", 0.5), Art.L(-5.5, 3.5, -2, 3.5, "#eaffb0", 0.5), Art.E(2, 0.5, 3, 3.4, "acid"), Art.E(3.2, -2.6, 1.2, 1.4, "acid")]
		"bounce": return [Art.L(-4, 4.5, -1.5, -3, "#b8ff3c", 0.55, 1), Art.L(-1.5, -3, 1.5, 3.5, "#b8ff3c", 0.55, 1), Art.L(1.5, 3.5, 4, -2, "#b8ff3c", 0.55, 1), Art.E(4.2, -3, 1.8, 1.8, "acid"), Art.E(-4.5, 4.5, 1.2, 1.0, "rock")]
		"pierce": return [Art.E(0, 0, 6, 1.6, "acid", -0.7), Art.E(3.6, -3.2, 1.0, 1.0, "#f4ffd0"), Art.L(-5, 2, -2, 5, "#5fb82a", 0.5)]
		"homing": return [Art.E(-4.4, 3.2, 0.7, 0.7, "acid"), Art.E(-3, 0.6, 0.9, 0.9, "acid"), Art.E(-0.8, -1.2, 1.1, 1.1, "acid"), Art.E(2.6, -1.4, 2.3, 2.3, "acid"), Art.L(4.5, 2.5, 5.5, 2.5, "#ff5a4a", 0.5), Art.L(5.5, 2.5, 5.5, 1.5, "#ff5a4a", 0.5)]
		"corrode": return [Art.E(-2.6, -2.6, 3, 2.2, "beetle", 0.5), Art.L(-4, -1, -1.5, -3.5, "#101838", 0.5), Art.E(0, -2.6, 1.3, 1.6, "purple"), Art.E(1.2, 1.6, 3, 3.4, "purple")]
		"puddle": return [Art.E(0, 2.6, 5.8, 2.6, "acid"), Art.E(-2.2, 2, 0.9, 0.8, "#f4ffd0"), Art.E(2.4, 3, 0.7, 0.6, "#f4ffd0"), Art.E(1, -3, 1.4, 1.8, "acid")]
		"heavy": return [Art.L(-5, 5, 5, 5, "#5fb82a", 0.6), Art.E(0, 0.6, 4.6, 4.4, "acid"), Art.E(0, -3.8, 1.6, 1.8, "acid")]
		"double": return [Art.E(-2.6, 0.5, 2.2, 3, "acid"), Art.E(2.6, 0.5, 2.2, 3, "acid"), Art.E(-2.6, -3, 1, 1.2, "acid"), Art.E(2.6, -3, 1, 1.2, "acid")]
		"back": return [Art.L(-5, 0, 5, 0, "#5fb82a", 0.6), Art.E(4.6, 0, 1.8, 1.8, "acid"), Art.E(-4.6, 0, 1.8, 1.8, "acid"), Art.E(0, 0, 1.6, 1.6, "gold")]
		"sticky": return [Art.L(-3, 3.5, -3.5, 6, "#b8ff3c", 0.55), Art.L(2, 4, 2.5, 6.2, "#b8ff3c", 0.55), Art.E(0, 1, 4, 3.4, "acid"), Art.E(-1.2, 0, 1, 0.8, "#f4ffd0")]
		"explosive": return [Art.L(-5.5, -5.5, -3.5, -3.5, "#ffd06a", 0.5), Art.L(5.5, -5.5, 3.5, -3.5, "#ffd06a", 0.5), Art.L(-5.5, 5.5, -3.5, 3.5, "#ffd06a", 0.5), Art.L(5.5, 5.5, 3.5, 3.5, "#ffd06a", 0.5), Art.E(0, 0, 3.4, 3.4, "flame"), Art.E(0, 0, 1.6, 1.6, "acid")]
		"orbit": return [Art.L(-4.5, -3, 4.5, 3, "#4a3a44", 0.4), Art.E(0, 0, 2.2, 2.2, "gold"), Art.E(4.4, -2.8, 1.9, 1.9, "acid")]
		"range": return [Art.L(-0.5, 0, 5.5, 0, "#b8ff3c", 0.5), Art.L(3.5, -2, 5.5, 0, "#b8ff3c", 0.5), Art.L(3.5, 2, 5.5, 0, "#b8ff3c", 0.5), Art.E(-3, 0, 2.2, 2.4, "acid")]
		"rage": return [Art.E(0, 0, 4.6, 4.6, "heart"), Art.L(-2.5, -1.6, -0.6, -0.6, "#3a0a0a", 0.55), Art.L(2.5, -1.6, 0.6, -0.6, "#3a0a0a", 0.55), Art.L(-2, 2.4, 2, 2.4, "#3a0a0a", 0.5)]
		"wings": return [Art.E(-2.6, 0, 1.9, 5.6, "wing", 0.35), Art.E(2.6, 0, 1.9, 5.6, "wing", -0.35), Art.L(-2.6, -4, -2.2, 4, "#7890a8", 0.4), Art.L(2.6, -4, 2.2, 4, "#7890a8", 0.4)]
		"carapace": return [Art.E(0, 0, 4.6, 5.8, "shell"), Art.L(0, -5, 0, 5, "#2a1810", 0.5), Art.L(-3.6, -1, 3.6, -1, "#2a1810", 0.45), Art.L(-3.4, 2.4, 3.4, 2.4, "#2a1810", 0.45)]
		"mandibles": return [Art.E(-2.8, 0, 1.6, 5, "termhead", -0.35), Art.E(2.8, 0, 1.6, 5, "termhead", 0.35), Art.L(-1.6, -3, -0.6, -2.4, "#fff6da", 0.5), Art.L(1.6, -3, 0.6, -2.4, "#fff6da", 0.5)]
		"antennae": return [Art.L(-1, 5, -2.5, 0, "#2a1410", 0.6), Art.L(-2.5, 0, -4.5, -4.2, "#2a1410", 0.6), Art.L(1, 5, 2.5, 0, "#2a1410", 0.6), Art.L(2.5, 0, 4.5, -4.2, "#2a1410", 0.6), Art.E(-4.6, -4.6, 1.4, 1.4, "gold"), Art.E(4.6, -4.6, 1.4, 1.4, "gold")]
		"war": return [Art.E(-2.4, 1.4, 3, 2.4, "heart"), Art.E(2.4, 0.8, 3, 2.6, "heart"), Art.E(0, -2.4, 2.8, 2.4, "heart"), Art.L(-1.5, 0, 1.5, 0, "#ffe0e0", 0.5)]
		"speedph": return [Art.L(-6, -1, -3.5, -1, "#fff0a0", 0.5), Art.L(-6, 2, -3.5, 2, "#fff0a0", 0.5), Art.E(0, 1.4, 3, 2.4, "honey"), Art.E(3, 0, 2.6, 2.4, "honey"), Art.E(1.4, -2.4, 2.4, 2.0, "honey")]
		"encircle":
			var P := [Art.E(0, 0, 1.8, 1.8, "pale")]
			for k in 6:
				P.append(Art.E(cos(k * PI / 3) * 4.3, sin(k * PI / 3) * 4.3, 1.3, 1.3, "blue"))
			return P
		"guard": return [Art.E(0, 0, 4.6, 5.6, "teal"), Art.E(0, 0.4, 2.6, 3.6, "#1f8a7a"), Art.E(0, -0.6, 1.0, 1.4, "#c8fff4")]
		"jelly": return [Art.E(0, 1.8, 5.2, 3.6, "honey"), Art.E(0, -1.6, 3.2, 2.6, "honey"), Art.E(-1.6, -2.2, 1.0, 0.7, "#ffffff")]
		"nest": return [Art.E(0, 2.6, 5.8, 3.2, "carrier"), Art.E(0, 2.4, 1.6, 1.1, "#120b0c"), Art.E(-3.2, -2, 1.3, 1.0, "red"), Art.E(0, -3.8, 1.3, 1.0, "red"), Art.E(3.2, -1.6, 1.3, 1.0, "red")]
		"fireeggs": return [Art.E(0, 1.6, 3.2, 3.9, "egg"), Art.E(0, -3.4, 1.9, 2.6, "flame"), Art.E(0, -3, 0.8, 1.3, "#fff0a0")]
		"honeypot": return [Art.E(0, -4.4, 1.7, 1.5, "carrier"), Art.E(0, -2, 1.2, 1.0, "carrier"), Art.E(0, 2.4, 4, 3.7, "honey"), Art.E(-1.4, 1.2, 1.0, 0.8, "#ffffff")]
		"bomb": return [Art.E(0, 1, 4.4, 4.4, "acid"), Art.L(2, -3, 4, -5.5, "#ffd06a", 0.6), Art.E(4.4, -5.6, 1.1, 1.1, "flame")]
		"call": return [Art.L(-5, 4, 5, 4, "#ffd66b", 0.5), Art.E(-3, 1, 1.7, 1.3, "red"), Art.E(0, -2, 1.7, 1.3, "red"), Art.E(3, 1, 1.7, 1.3, "red")]
		"shield": return [Art.E(0, 0, 5, 5.6, "blue"), Art.E(0, 0.4, 3, 3.8, "#1e4a90"), Art.E(-1.4, -1.8, 1, 1.4, "#e0f0ff")]
		"honeyrain": return [Art.E(0, 4, 4.6, 1.6, "honey"), Art.E(-3, -2, 1.4, 1.8, "honey"), Art.E(1, -4, 1.4, 1.8, "honey"), Art.E(3.5, 0, 1.4, 1.8, "honey")]
		"spitter": return [Art.E(-0.6, 0, 3.8, 2.8, "acid"), Art.L(-1.4, -2.4, -1.4, 2.4, "acid", 0.4, 2), Art.L(1, -2.4, 1, 2.4, "acid", 0.4, 2), Art.E(4.4, -1, 1.1, 1.1, "acid")]
		"aphid": return [Art.E(-0.6, 1, 4, 3.4, "nurse"), Art.E(3.4, -1.4, 1.7, 1.5, "nurse"), Art.L(-3, 4.2, -4.6, 5.6, "#3f7048", 0.45)]
		"firefly": return [Art.E(-2.6, -0.6, 2.4, 1, "wing", 0.5), Art.E(2.6, -0.6, 2.4, 1, "wing", -0.5), Art.E(0, 2, 2.8, 3, "honey"), Art.E(0, -2.2, 1.6, 1.4, "spider")]
		"sucre": return [Art.E(-2, 1, 2.4, 2.4, "#f4ecd8"), Art.E(2, -1, 2.4, 2.4, "#ffffff"), Art.E(1, 3.2, 1.6, 1.6, "#e8e0d0")]
		"graine": return [Art.L(0, -3, 0, -6, "#62b04e", 0.6), Art.E(0, 1, 3, 4, "carrier"), Art.E(2.2, -5.2, 1.7, 0.9, "jade", 0.5)]
		"oeil": return [Art.E(0, 0, 5, 3.6, "beetle"), Art.E(0, 0, 2.4, 2.4, "#f4ffd0"), Art.E(0, 0, 1.1, 1.1, "#120b0c")]
		"trefle": return [Art.L(0, 0, 1, 5.5, "#2c5e2c", 0.5), Art.E(-2.4, -1, 2.2, 2.2, "jade"), Art.E(2.4, -1, 2.2, 2.2, "jade"), Art.E(0, -3.4, 2.2, 2.2, "jade")]
		"aiguillon": return [Art.L(-4.5, 4.5, 3.5, -3.5, "#2a1a08", 0.9), Art.E(4, -4, 1.2, 1.2, "honey"), Art.E(-3.5, 3.5, 2, 1.6, "honey")]
		"ecorce": return [Art.E(0, 0, 4.6, 5.6, "carrier"), Art.L(-2, -4, -2, 4, "#55291a", 0.45), Art.L(1, -4.5, 1.5, 4.5, "#55291a", 0.45)]
		"ambre": return [Art.E(0, 0.6, 3.8, 4.6, "honey"), Art.E(-1, -0.6, 1.6, 1.4, "#fff4c0"), Art.E(0.8, 1.6, 1, 0.8, "#2a1410")]
		"spores": return [Art.E(0, 0, 2, 2, "#c8b4e0"), Art.E(-3.5, -2, 1.3, 1.3, "#c8b4e0"), Art.E(3.5, -1.5, 1.4, 1.4, "#c8b4e0"), Art.E(-1.5, 3.5, 1.2, 1.2, "#c8b4e0"), Art.E(2.5, 3, 1, 1, "#c8b4e0")]
		"pollen": return [Art.E(0, 0, 2.4, 2.4, "flame"), Art.E(-3.4, 0, 1.6, 1.6, "honey"), Art.E(3.4, 0, 1.6, 1.6, "honey"), Art.E(0, -3.4, 1.6, 1.6, "honey"), Art.E(0, 3.4, 1.6, 1.6, "honey")]
		"cocon": return [Art.E(0, 0, 3.6, 5.4, "pale"), Art.L(-3, -2, 3, -1, "#a08a5e", 0.4), Art.L(-3, 1, 3, 2, "#a08a5e", 0.4)]
		"mue": return [Art.E(-1.4, 0, 3.4, 5, "#d8d0e0"), Art.E(2, 0.5, 3, 4.6, "gold")]
		"aimant": return [Art.L(-4, -4, -4, 2, "#e03a3a", 0.9), Art.L(4, -4, 4, 2, "#e03a3a", 0.9), Art.L(-4, 2.6, 4, 2.6, "#e03a3a", 0.9), Art.E(0, -2, 1.4, 1.4, "honey")]
		"scarabee_or": return [Art.L(0, -3, 0, 5, "#9c5a1e", 0.5), Art.E(0, 1, 4.6, 4, "gold"), Art.E(0, -3.6, 1.6, 1.4, "gold")]
		"tempete":
			var P := [Art.E(0, 0, 2, 2, "acid")]
			for k in 6:
				P.append(Art.E(cos(k * 1.05) * 4.6, sin(k * 1.05) * 4.6, 1, 1, "acid"))
			return P
		"cle_or": return [Art.E(-2.5, -2.5, 2.4, 2.4, "gold"), Art.E(-2.5, -2.5, 1, 1, "#120b0c"), Art.L(-1, -1, 4.5, 4.5, "#e3a33a", 0.7), Art.L(3, 3, 4.5, 1.5, "#e3a33a", 0.6)]
	return [Art.E(0, 0, 4, 4, "rock")]
