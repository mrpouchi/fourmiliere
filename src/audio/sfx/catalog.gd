extends RefCounted
## Every sound of the game: how loud, how often, how important, and which file makes it.
##   takes: how many versions, played in turn · loud: level in dB of its strongest 80 ms (music sits near -21)
##   gap: seconds before it may play again · rank: 0 can be cut, 3 always heard · bend: random pitch, in semitones

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Creatures := preload("res://src/audio/sfx/creatures.gd")
const World := preload("res://src/audio/sfx/world.gd")
const Rewards := preload("res://src/audio/sfx/rewards.gd")
const Menace := preload("res://src/audio/sfx/menace.gd")

const SOUNDS := {
	# interface
	&"ui_move": {"from": Rewards, "takes": 2, "loud": -30.0, "gap": 0.03, "rank": 3, "bend": 0.0},
	&"ui_confirm": {"from": Rewards, "takes": 1, "loud": -25.0, "gap": 0.05, "rank": 3, "bend": 0.0},
	&"ui_back": {"from": Rewards, "takes": 1, "loud": -26.0, "gap": 0.05, "rank": 3, "bend": 0.0},
	&"ui_start": {"from": Rewards, "takes": 1, "loud": -19.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	# the queen and her acid
	&"spit": {"from": Creatures, "takes": 5, "loud": -28.0, "gap": 0.03, "rank": 1, "bend": 0.7},
	&"spit_big": {"from": Creatures, "takes": 3, "loud": -23.0, "gap": 0.05, "rank": 1, "bend": 0.5},
	&"spit_fire": {"from": Creatures, "takes": 4, "loud": -29.0, "gap": 0.05, "rank": 1, "bend": 0.8},
	&"acid": {"from": Creatures, "takes": 4, "loud": -35.0, "gap": 0.045, "rank": 0, "bend": 1.0},
	&"acid_big": {"from": Creatures, "takes": 2, "loud": -29.0, "gap": 0.06, "rank": 0, "bend": 0.8},
	&"dash": {"from": Creatures, "takes": 3, "loud": -24.0, "gap": 0.05, "rank": 2, "bend": 0.5},
	&"hurt": {"from": Creatures, "takes": 2, "loud": -15.0, "gap": 0.1, "rank": 3, "bend": 0.2},
	&"rage": {"from": Creatures, "takes": 1, "loud": -18.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"lay": {"from": Creatures, "takes": 3, "loud": -26.0, "gap": 0.05, "rank": 1, "bend": 0.6},
	&"hatch": {"from": Creatures, "takes": 3, "loud": -25.0, "gap": 0.05, "rank": 1, "bend": 0.7},
	&"worker_hurt": {"from": Creatures, "takes": 3, "loud": -32.0, "gap": 0.09, "rank": 0, "bend": 0.8},
	&"worker_died": {"from": Creatures, "takes": 2, "loud": -24.0, "gap": 0.08, "rank": 1, "bend": 0.5},
	&"death": {"from": Creatures, "takes": 1, "loud": -16.0, "gap": 1.0, "rank": 3, "bend": 0.0},
	# enemies
	&"hit": {"from": Creatures, "takes": 6, "loud": -28.0, "gap": 0.04, "rank": 0, "bend": 0.9},
	&"hit_shell": {"from": Creatures, "takes": 4, "loud": -27.0, "gap": 0.05, "rank": 0, "bend": 0.6},
	&"kill": {"from": Creatures, "takes": 5, "loud": -20.5, "gap": 0.04, "rank": 2, "bend": 0.7},
	&"kill_soft": {"from": Creatures, "takes": 4, "loud": -22.0, "gap": 0.04, "rank": 2, "bend": 0.8},
	&"kill_wing": {"from": Creatures, "takes": 4, "loud": -21.5, "gap": 0.04, "rank": 2, "bend": 0.8},
	&"kill_champ": {"from": Creatures, "takes": 2, "loud": -16.5, "gap": 0.1, "rank": 3, "bend": 0.3},
	&"glue": {"from": Menace, "takes": 4, "loud": -24.0, "gap": 0.05, "rank": 2, "bend": 0.4},
	&"venom": {"from": Menace, "takes": 3, "loud": -23.5, "gap": 0.05, "rank": 2, "bend": 0.4},
	&"tell": {"from": Menace, "takes": 3, "loud": -23.0, "gap": 0.08, "rank": 2, "bend": 0.3},
	&"slam": {"from": Menace, "takes": 3, "loud": -14.5, "gap": 0.08, "rank": 3, "bend": 0.3},
	&"burrow": {"from": Menace, "takes": 2, "loud": -24.0, "gap": 0.1, "rank": 1, "bend": 0.5},
	&"emerge": {"from": Menace, "takes": 2, "loud": -20.0, "gap": 0.1, "rank": 2, "bend": 0.5},
	&"web": {"from": Menace, "takes": 2, "loud": -25.0, "gap": 0.1, "rank": 1, "bend": 0.6},
	&"leap": {"from": Menace, "takes": 2, "loud": -25.0, "gap": 0.07, "rank": 1, "bend": 0.6},
	&"land": {"from": Menace, "takes": 3, "loud": -23.0, "gap": 0.07, "rank": 1, "bend": 0.6},
	&"roll_bounce": {"from": Menace, "takes": 3, "loud": -23.0, "gap": 0.07, "rank": 1, "bend": 0.6},
	# bosses
	&"boss_centi": {"from": Menace, "takes": 1, "loud": -16.0, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"boss_rhino": {"from": Menace, "takes": 1, "loud": -15.0, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"boss_tqueen": {"from": Menace, "takes": 1, "loud": -16.0, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"boss_mantis": {"from": Menace, "takes": 1, "loud": -16.0, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"boss_wqueen": {"from": Menace, "takes": 1, "loud": -15.0, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"boss_down": {"from": Menace, "takes": 1, "loud": -13.5, "gap": 1.0, "rank": 3, "bend": 0.0},
	# rooms
	&"step_dust": {"from": World, "takes": 4, "loud": -37.0, "gap": 0.09, "rank": 0, "bend": 1.0},
	&"boom": {"from": World, "takes": 3, "loud": -14.0, "gap": 0.07, "rank": 3, "bend": 0.6},
	&"spores": {"from": World, "takes": 2, "loud": -25.0, "gap": 0.08, "rank": 1, "bend": 0.6},
	&"door_open": {"from": World, "takes": 2, "loud": -21.0, "gap": 0.2, "rank": 2, "bend": 0.2},
	&"door_close": {"from": World, "takes": 2, "loud": -20.0, "gap": 0.2, "rank": 2, "bend": 0.2},
	&"wall": {"from": World, "takes": 3, "loud": -23.0, "gap": 0.07, "rank": 1, "bend": 0.6},
	&"secret": {"from": World, "takes": 1, "loud": -17.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"chest": {"from": World, "takes": 2, "loud": -21.0, "gap": 0.2, "rank": 2, "bend": 0.2},
	&"fall": {"from": World, "takes": 1, "loud": -21.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"floor": {"from": World, "takes": 1, "loud": -18.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"wave": {"from": World, "takes": 1, "loud": -17.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"honeyrain": {"from": World, "takes": 1, "loud": -20.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"target": {"from": World, "takes": 2, "loud": -33.0, "gap": 0.06, "rank": 1, "bend": 0.3},
	&"miss": {"from": World, "takes": 1, "loud": -38.0, "gap": 0.1, "rank": 0, "bend": 0.4},
	# rewards
	&"room_clear": {"from": Rewards, "takes": 1, "loud": -22.0, "gap": 0.5, "rank": 3, "bend": 0.0},
	&"room_treasure": {"from": Rewards, "takes": 1, "loud": -25.0, "gap": 0.5, "rank": 2, "bend": 0.0},
	&"room_secret": {"from": Rewards, "takes": 1, "loud": -24.0, "gap": 0.5, "rank": 2, "bend": 0.0},
	&"room_curse": {"from": Rewards, "takes": 1, "loud": -21.0, "gap": 0.5, "rank": 2, "bend": 0.0},
	&"food": {"from": Rewards, "takes": 5, "loud": -28.0, "gap": 0.035, "rank": 1, "bend": 0.0},
	&"bigfood": {"from": Rewards, "takes": 1, "loud": -25.0, "gap": 0.05, "rank": 2, "bend": 0.0},
	&"heart": {"from": Rewards, "takes": 1, "loud": -22.0, "gap": 0.1, "rank": 3, "bend": 0.0},
	&"egg": {"from": Rewards, "takes": 1, "loud": -24.0, "gap": 0.1, "rank": 2, "bend": 0.0},
	&"key": {"from": Rewards, "takes": 1, "loud": -25.0, "gap": 0.1, "rank": 2, "bend": 0.0},
	&"heal": {"from": Rewards, "takes": 1, "loud": -23.0, "gap": 0.2, "rank": 2, "bend": 0.0},
	&"gold": {"from": Rewards, "takes": 1, "loud": -24.0, "gap": 0.2, "rank": 2, "bend": 0.0},
	&"buy": {"from": Rewards, "takes": 1, "loud": -23.0, "gap": 0.1, "rank": 3, "bend": 0.0},
	&"denied": {"from": Rewards, "takes": 1, "loud": -24.0, "gap": 0.15, "rank": 3, "bend": 0.0},
	&"item_0": {"from": Rewards, "takes": 1, "loud": -21.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"item_1": {"from": Rewards, "takes": 1, "loud": -20.5, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"item_2": {"from": Rewards, "takes": 1, "loud": -20.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"item_3": {"from": Rewards, "takes": 1, "loud": -19.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"item_4": {"from": Rewards, "takes": 1, "loud": -18.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"unlock": {"from": Rewards, "takes": 1, "loud": -21.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"transform_venin": {"from": Rewards, "takes": 1, "loud": -15.5, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"transform_vol": {"from": Rewards, "takes": 1, "loud": -15.5, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"transform_colonie": {"from": Rewards, "takes": 1, "loud": -15.5, "gap": 1.0, "rank": 3, "bend": 0.0},
	&"shield": {"from": Rewards, "takes": 1, "loud": -20.0, "gap": 0.2, "rank": 3, "bend": 0.0},
	&"shield_end": {"from": Rewards, "takes": 1, "loud": -25.0, "gap": 0.2, "rank": 2, "bend": 0.0},
	&"call": {"from": Rewards, "takes": 1, "loud": -18.0, "gap": 0.3, "rank": 3, "bend": 0.0},
	&"win": {"from": Rewards, "takes": 1, "loud": -15.0, "gap": 1.0, "rank": 3, "bend": 0.0},
}

const SHELLS := ["beetle", "roller", "rhino"]
const SOFT := ["worm", "spider", "nasute", "tqueen"]
const WINGED := ["wasp", "gnat", "wqueen"]


## Renders one take, at its level, with peaks rounded below full scale.
static func render(sound: StringName, take: int) -> PackedFloat32Array:
	var buf: PackedFloat32Array = SOUNDS[sound].from.make(sound, take)
	var g := db_to_linear(SOUNDS[sound].loud - Dsp.loudness(buf))
	for i in buf.size():
		var x := buf[i] * g
		buf[i] = x if absf(x) < 0.5 else signf(x) * (0.5 + 0.42 * tanh((absf(x) - 0.5) / 0.42))
	return Dsp.tail(buf, 0.015)


## The sound a cue of the simulation deserves, or &"" when it needs none.
static func sound_for(cue: StringName, data: Dictionary) -> StringName:
	match cue:
		&"spit":
			return &"spit_fire" if data.get("kind", "") == "fire" else (&"spit_big" if data.get("big", false) else &"spit")
		&"acid":
			return &"acid_big" if data.get("big", false) else &"acid"
		&"hit":
			return &"hit_shell" if data.get("kind", "") in SHELLS else &"hit"
		&"kill":
			return _kill(data)
		&"glue":
			return &"venom" if data.get("kind", "") == "venom" else &"glue"
		&"pickup":
			return data.get("kind", "food")
		&"item":
			return StringName("item_%d" % clampi(data.get("rarity", 0), 0, 4))
		&"transform", &"boss":
			return StringName("%s_%s" % [cue, data.get("family", data.get("kind", ""))])
		&"room":
			return StringName("room_%s" % data.get("type", ""))
		&"click":
			return &"" if data.get("ok", false) else &"miss"  # a good click already gives a target cue
		&"active":
			return &"call" if data.get("id", "") == "call" else &""  # the others have their own cue
	return cue


static func _kill(data: Dictionary) -> StringName:
	if data.get("boss", false):
		return &""  # boss_down follows
	if data.get("champ", false):
		return &"kill_champ"
	var kind: String = data.get("kind", "")
	return &"kill_wing" if kind in WINGED else (&"kill_soft" if kind in SOFT else &"kill")
