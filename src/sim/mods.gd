extends RefCounted
## What a set of items and transformations adds up to. A pure function: same items, same result.

const Config := preload("res://src/sim/config.gd")


## The modifiers given by [param items] and [param transforms]. Keys ending in _mul are factors
## (1 = unchanged); the others are counts, lengths of time or switches.
static func compute(items: Array[String], transforms: Array[String]) -> Dictionary:
	var m := {
		"dmg_mul": _factor({"concentrated": &"item_concentrated_damage", "heavy": &"item_heavy_damage", "pollen": &"item_pollen_damage"}, items) \
				* _factor({"venin": &"item_venin_damage"}, transforms),
		"rate_mul": _factor({"gland": &"item_gland_interval", "pollen": &"item_pollen_interval"}, items),
		"range_mul": _factor({"range": &"item_range_life", "oeil": &"item_oeil_life"}, items),
		"range_speed": _factor({"range": &"item_range_speed", "oeil": &"item_oeil_speed"}, items),
		"speed_mul": _factor({"wings": &"item_wings_speed", "sucre": &"item_sucre_speed"}, items) * _factor({"vol": &"item_vol_speed"}, transforms),
		"dash_cd_mul": _factor({"wings": &"item_wings_dash"}, items) * _factor({"vol": &"item_vol_dash"}, transforms),
		"worker_dmg_mul": _factor({"war": &"item_war_damage"}, items),
		"worker_speed_mul": _factor({"speedph": &"item_speedph_speed"}, items),
		"worker_rate_mul": _factor({"speedph": &"item_speedph_interval"}, items),
		"bounce": Config.n(&"item_bounce_times") if "bounce" in items else 0,
		"pierce": Config.n(&"item_pierce_hits") if "pierce" in items else 1,
		"flat": Config.v(&"item_aiguillon_damage") if "aiguillon" in items else 0.0,
		"invul_bonus": Config.v(&"item_ecorce_invuln") if "ecorce" in items else 0.0,
		"wings": "wings" in items or "vol" in transforms,
		"venom": "venin" in transforms,
	}
	for key: String in SWITCHES:
		m[key] = SWITCHES[key] in items
	return m


## Modifiers that are simply on when the item is owned.
const SWITCHES := {
	"split": "split", "homing": "homing", "corrode": "corrode", "puddle": "puddle", "heavy": "heavy", "double": "double", "back": "back",
	"sticky": "sticky", "explosive": "explosive", "orbit": "orbit", "rage": "rage", "amber": "ambre", "tempest": "tempete",
	"dash_hurt": "mandibles", "map": "antennae", "plate": "carapace", "encircle": "encircle", "guard": "guard", "jelly": "jelly",
	"fire_eggs": "fireeggs", "spores": "spores", "cocoon": "cocon", "mue": "mue", "magnet": "aimant", "luck": "trefle",
}


static func _factor(keys: Dictionary, owned: Array[String]) -> float:
	var x := 1.0
	for id: String in keys:
		if id in owned:
			x *= Config.v(keys[id])
	return x
