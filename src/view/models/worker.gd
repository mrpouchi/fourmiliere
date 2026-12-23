extends "res://src/view/models/ant.gd"
## The five kinds of workers of the swarm: the skeleton and gait of ant.gd at a third of the size, with
## bigger heads, thicker legs and one bold feature each, so a kind reads at thirty pixels.
## A kamikaze that has blown up is a small cocoon until it grows back.

const NURSE_GREEN := Color("#a6f08c")
const NURSE_DARK := Color("#4d9a5e")
const OCHRE := Color("#d08c34")
const EMBER_DARK := Color("#54201c")

const KINDS := {
	"soldier": {
		"size": 0.44, "shadow": Vector2(0.95, 1.3), "stand": 0.33, "fine": 0.58,
		"tone": [Pal.RUST_DARK, Pal.BLOOD, Pal.RUST_LIGHT], "leg": [Pal.RUST, Pal.RUST_DARK, Pal.RUST_LIGHT],
		"thorax": [[Vector3(0, 0.03, -0.08), Vector3(0.15, 0.135, 0.15)], [Vector3(0, 0.0, 0.08), Vector3(0.11, 0.11, 0.12)]], "node": [Vector3(0, 0.0, 0.2), Vector3(0.07, 0.09, 0.05)],
		"head": Vector3(0.265, 0.2, 0.24), "neck": Vector3(0, 0.05, -0.18), "box": 2.9, "narrow": 0.12, "lobes": 0.05,
		"eye": [Vector3(0.88, 0.42, -0.5), 0.095], "jaw": {"len": 0.36, "wide": 0.14, "thick": 0.075, "teeth": 1}, "feel": [0.17, 0.22, 0.03],
		"abd": Vector3(0.18, 0.17, 0.24), "abd_at": Vector3(0, 0.0, 0.2), "abd_tilt": 0.12, "tip": 0.42,
		"hips": [0.11, -0.14, -0.01, 0.11], "feet": [Vector2(0.45, -0.4), Vector2(0.56, 0.02), Vector2(0.47, 0.44)], "thick": 0.062, "lift": 0.3,
	},
	"kamikaze": {
		"size": 0.44, "shadow": Vector2(0.95, 1.35), "stand": 0.33, "fine": 0.5,
		"tone": [EMBER_DARK, Pal.FLAME_DARK, Pal.FLAME], "leg": [Pal.FLAME_DARK, EMBER_DARK, Pal.FLAME],
		"thorax": [[Vector3(0, 0.02, -0.07), Vector3(0.12, 0.115, 0.13)], [Vector3(0, 0.0, 0.07), Vector3(0.09, 0.09, 0.1)]], "node": [Vector3(0, 0.0, 0.17), Vector3(0.06, 0.075, 0.045)],
		"head": Vector3(0.2, 0.17, 0.19), "neck": Vector3(0, 0.05, -0.16), "box": 2.2, "narrow": 0.3, "lobes": 0.03,
		"eye": [Vector3(0.86, 0.42, -0.48), 0.09], "jaw": {"len": 0.15, "wide": 0.06, "thick": 0.045, "teeth": 0}, "feel": [0.17, 0.2, 0.027],
		"abd": Vector3(0.32, 0.31, 0.33), "abd_at": Vector3(0, 0.05, 0.17), "abd_tilt": 0.2, "tip": 0.12,
		"hips": [0.09, -0.13, -0.01, 0.09], "feet": [Vector2(0.45, -0.44), Vector2(0.56, -0.02), Vector2(0.5, 0.42)], "thick": 0.052, "lift": 0.3,
	},
	"nurse": {
		"size": 0.42, "shadow": Vector2(0.9, 1.3), "stand": 0.33, "fine": 0.58, "lit": 0.24,
		"tone": [NURSE_DARK, NURSE_GREEN, Pal.SILK], "leg": [NURSE_GREEN, NURSE_DARK, Pal.CREAM],
		"thorax": [[Vector3(0, 0.03, -0.07), Vector3(0.13, 0.125, 0.14)], [Vector3(0, 0.0, 0.08), Vector3(0.1, 0.1, 0.11)]], "node": [Vector3(0, 0.0, 0.19), Vector3(0.06, 0.08, 0.045)],
		"head": Vector3(0.23, 0.2, 0.22), "neck": Vector3(0, 0.06, -0.17), "box": 2.0, "narrow": 0.26, "lobes": 0.03,
		"eye": [Vector3(0.82, 0.42, -0.52), 0.105], "jaw": {"len": 0.15, "wide": 0.065, "thick": 0.045, "teeth": 0}, "feel": [0.19, 0.24, 0.027],
		"abd": Vector3(0.215, 0.205, 0.26), "abd_at": Vector3(0, 0.01, 0.19), "abd_tilt": 0.06, "tip": 0.36,
		"hips": [0.1, -0.13, -0.01, 0.1], "feet": [Vector2(0.44, -0.4), Vector2(0.54, 0.02), Vector2(0.46, 0.43)], "thick": 0.05, "lift": 0.3,
	},
	"carrier": {
		"size": 0.45, "shadow": Vector2(0.95, 1.3), "stand": 0.33, "fine": 0.5,
		"tone": [Pal.AMBER_DARK, OCHRE, Pal.CREAM], "leg": [OCHRE, Pal.AMBER_DARK, Pal.CREAM],
		"thorax": [[Vector3(0, 0.03, -0.08), Vector3(0.155, 0.13, 0.15)], [Vector3(0, 0.0, 0.08), Vector3(0.125, 0.11, 0.13)]], "node": [Vector3(0, 0.0, 0.2), Vector3(0.07, 0.085, 0.05)],
		"head": Vector3(0.215, 0.18, 0.21), "neck": Vector3(0, 0.03, -0.2), "box": 2.3, "narrow": 0.26, "lobes": 0.04,
		"eye": [Vector3(0.86, 0.42, -0.5), 0.092], "jaw": {"len": 0.17, "wide": 0.075, "thick": 0.052, "teeth": 1}, "feel": [0.18, 0.22, 0.028],
		"abd": Vector3(0.18, 0.165, 0.25), "abd_at": Vector3(0, -0.02, 0.2), "abd_tilt": -0.02, "tip": 0.4,
		"hips": [0.12, -0.14, -0.01, 0.12], "feet": [Vector2(0.47, -0.4), Vector2(0.58, 0.02), Vector2(0.49, 0.44)], "thick": 0.064, "lift": 0.27,
	},
	"honeypot": {
		"size": 0.45, "shadow": Vector2(1.15, 1.5), "stand": 0.33, "fine": 0.5,
		"tone": [Pal.SHELL_DARK, Pal.SHELL, Pal.AMBER_LIGHT], "leg": [Pal.SHELL_LIGHT, Pal.SHELL_DARK, Pal.AMBER_LIGHT],
		"thorax": [[Vector3(0, 0.02, -0.07), Vector3(0.115, 0.11, 0.13)], [Vector3(0, 0.0, 0.07), Vector3(0.09, 0.09, 0.1)]], "node": [Vector3(0, 0.0, 0.17), Vector3(0.055, 0.07, 0.045)],
		"head": Vector3(0.19, 0.165, 0.19), "neck": Vector3(0, 0.05, -0.16), "box": 2.1, "narrow": 0.3, "lobes": 0.03,
		"eye": [Vector3(0.84, 0.42, -0.5), 0.09], "jaw": {"len": 0.13, "wide": 0.055, "thick": 0.04, "teeth": 0}, "feel": [0.17, 0.2, 0.026],
		"abd": Vector3(0.39, 0.37, 0.41), "abd_at": Vector3(0, 0.12, 0.16), "abd_tilt": 0.1, "tip": 0.08,
		"hips": [0.09, -0.14, -0.02, 0.08], "feet": [Vector2(0.48, -0.44), Vector2(0.62, -0.06), Vector2(0.6, 0.36)], "thick": 0.05, "lift": 0.3,
	},
}
const REGROW_SIZE := 0.74   # size of the cocoon when it starts growing back

var load_pack: Node3D
var egg: Node3D
var skin: MeshInstance3D       # the honeypot's clear outer skin
var _bounce := [0.0, 0.0]
var _alert := 0.0
var _whole := 1.0           # 0 = cocoon, 1 = ant
var _egg_age := 0.0


func _init(k := "soldier") -> void:
	super(k)


func _looks() -> Dictionary:
	return KINDS


func build() -> void:
	super()
	death_time = 0.75
	legs.step_time = 0.1


func _build_extras(key: String) -> void:
	match kind:
		"kamikaze":
			core = part(gaster, shared(key + "core", _draw_volatile))
			egg = joint(self)
			part(egg, shared(key + "egg", _draw_egg))
			egg.visible = false
		"nurse":
			drop = joint(head, _on_head(Vector3(0, -0.3, -1.0)) + Vector3(0, 0.0, -0.125))
			part(drop, shared(key + "drop", func(k: MeshKit) -> void:
				k.blob(Vector3.ZERO, Vector3(0.125, 0.12, 0.125), {"col": [Pal.CREAM, Color.WHITE], "gloss": 0.6, "glow": 0.65, "seg": 9, "ring": 6,
					"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return p * Vector3(1, 1.0 + 0.35 * maxf(0.0, p.y) / 0.12, 1)})))
		"carrier":
			load_pack = joint(thorax, Vector3(0, 0.13, 0.05))
			part(load_pack, shared(key + "load", _draw_load))
		"honeypot":
			core = part(gaster, shared(key + "core", _draw_honey))
			skin = part(gaster, shared(key + "skin", _draw_honey_skin), Vector3.ZERO, Mats.glass())


# ---- Shapes -----------------------------------------------------------------------------------
func _draw_gaster(k: MeshKit) -> void:
	var r: Vector3 = look.abd
	var t: Array = look.tone
	match kind:
		"soldier":
			_rings(k, r, 3.3, func(_i: int, e: float, _a: float) -> Color: return Pal.RUST_DARK.lerp(Pal.BLOOD, smoothstep(0.35, 0.6, e)), {"bulge": 0.08})
			_tone(k, Pal.RUST_LIGHT, 0, 0.35)
		"nurse":
			_rings(k, r, 3.2, func(_i: int, e: float, _a: float) -> Color: return NURSE_DARK.lerp(NURSE_GREEN, smoothstep(0.1, 0.4, e)).lerp(Pal.SILK, 0.8 * smoothstep(0.6, 0.8, e)))
			_tone(k, t[2], 0, 0.3)
		"carrier":
			_rings(k, r, 3.3, func(_i: int, e: float, _a: float) -> Color: return Pal.AMBER_DARK.lerp(OCHRE, smoothstep(0.3, 0.55, e)), {"bulge": 0.07})
			_tone(k, t[2], 0, 0.3)
		"kamikaze":  # the plates have burst apart: only a collar and two scraps still hold on the bag
			_plate(k, r, 0.02, 0.2, 2.6, 0.04, {"col": [EMBER_DARK, Pal.FLAME_DARK], "gloss": 0.6, "seg": 11})
			_plate(k, r, 0.3, 0.42, 0.8, 0.05, {"col": [EMBER_DARK, Pal.FLAME_DARK], "gloss": 0.6, "seg": 7})
			_plate(k, r, 0.52, 0.62, 0.62, 0.05, {"col": [EMBER_DARK, Pal.FLAME_DARK], "gloss": 0.6, "seg": 6})
		"honeypot":  # the old plates float on the stretched skin like small dark saddles
			_plate(k, r, 0.0, 0.13, 3.1, 0.03, {"col": [Pal.SHELL_DARK, Pal.SHELL], "gloss": 0.6, "seg": 11})
			for i in 3:
				_plate(k, r, [0.27, 0.46, 0.64][i], [0.33, 0.515, 0.69][i], [1.05, 0.9, 0.7][i], 0.03, {"col": [Pal.SHELL_DARK, Pal.AMBER_DARK], "gloss": 0.7, "seg": 8})


## The kamikaze's bag: hot liquid under a thin skin, darker in the creases.
func _draw_volatile(k: MeshKit) -> void:
	_rings(k, look.abd * 0.985, 4.2, func(_i: int, e: float, a: float) -> Color:
		var c := Pal.FLAME.lerp(Pal.FLAME_HOT, smoothstep(0.35, 0.75, e) * smoothstep(2.0, 0.6, a))
		return c.lerp(Pal.FLAME_DARK, 0.65 * smoothstep(0.2, 0.0, e)), {"glow": 0.6, "gloss": 0.9, "bulge": 0.035, "seg": 13, "ring": 13})


## The honey inside: a warm heart, darker at the bottom, that the skin lets through.
func _draw_honey(k: MeshKit) -> void:
	var r: Vector3 = look.abd
	k.blob(Vector3(0, -r.y * 0.05, r.z * 0.96), r * 0.86, {"seg": 11, "ring": 7, "glow": 0.55, "gloss": 0.2, "col": Pal.AMBER})
	k.paint(func(p: Vector3, _n: Vector3, _c: Color) -> Color:
		return Color("#b8620e").lerp(Pal.GOLD, smoothstep(-r.y * 0.7, r.y * 0.55, p.y)))


func _draw_honey_skin(k: MeshKit) -> void:
	_rings(k, look.abd, 1.0, func(_i: int, _e: float, a: float) -> Color: return Color(Pal.AMBER_LIGHT.lerp(Pal.AMBER, smoothstep(0.5, 2.0, a)), 0.42), {"gloss": 1.0, "glow": 0.35, "bulge": 0.0, "ring": 9, "seg": 14})


## The carrier's load: provisions wrapped in a pale petal, a plump square parcel tied crosswise with a
## knot on top.
func _draw_load(k: MeshKit) -> void:
	var r := Vector3(0.23, 0.19, 0.26)
	var parcel := func(q: Vector3) -> Vector3:   # a direction pushed out to a cushion shape
		return q / pow(pow(absf(q.x), 3.4) + pow(absf(q.y), 3.4) + pow(absf(q.z), 3.4), 1.0 / 3.4) * r
	k.push_at(Vector3(0, 0.15, 0.04), Vector3(0.12, 0.0, 0.05))
	k.blob(Vector3.ZERO, Vector3.ONE, {"seg": 14, "ring": 8, "gloss": 0.15, "glow": 0.25,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return parcel.call(p.normalized()),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.CREAM_DARK.lerp(Pal.SILK, smoothstep(-0.16, 0.1, p.y))})
	for lengthwise: bool in [true, false]:
		var tie: Array = []
		for i in 9:
			var a := i / 8.0 * TAU
			tie.append((parcel.call(Vector3(0, cos(a), sin(a)) if lengthwise else Vector3(sin(a), cos(a), 0)) as Vector3) * 1.02)
		k.tube(tie, 0.034, {"col": Pal.RUST, "seg": 4, "ring": 12, "gloss": 0.2, "glow": 0.1})
	for s: float in [-1.0, 1.0]:   # the two ends of the knot
		k.tube([Vector3(0, r.y, 0), Vector3(s * 0.06, r.y + 0.08, 0.02), Vector3(s * 0.13, r.y + 0.05, 0.05)], [0.036, 0.03, 0.006], {"col": [Pal.RUST, Pal.RUST_LIGHT], "seg": 5, "ring": 4, "glow": 0.1})
	k.pop()


## The cocoon a kamikaze grows back in: spun silk with something warm inside.
func _draw_egg(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.24, 0), Vector3(0.21, 0.23, 0.3), {"seg": 11, "ring": 11, "glow": 0.35, "gloss": 0.5,
		"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.SILK.lerp(Pal.FLAME, 0.25 + 0.4 * smoothstep(0.7, 0.2, absf(v - 0.5) * 2.0) + 0.15 * sin(v * 34.0)),
		"deform": func(p: Vector3, u: float, v: float) -> Vector3: return p + Vector3(0, 0.008 * sin(v * 34.0 + u * TAU), 0)})
	_tone(k, Pal.SILK, 0, 0.5)


# ---- Moving -----------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	_alert = move_toward(_alert, 1.0 if s.get("atk", false) else 0.0, dt * 6.0)
	super(s, dt)
	if egg != null:
		_pose_egg(s.get("regrow", false), s, dt)


## Fighting: body low in front, jaws high and open; a bite throws the whole ant forward.
func _pose_body(s: Dictionary, go: float, hurt: float) -> void:
	super(s, go, hurt)
	var kick: float = _kick[0]
	body.position += Vector3(0, 0.03 * _alert * absf(sin(time * 8.0)) * (1.0 - go), -0.3 * kick)
	body.rotation.x += 0.1 * _alert - 0.16 * kick


func _pose_head(s: Dictionary, go: float, hurt: float) -> void:
	super(s, go, hurt)
	var kick: float = maxf(0.0, _kick[0])
	head.rotation.x += 0.16 * _alert + 0.25 * kick
	var open := 0.1 + sin(time * 3.1) * 0.05 + 0.5 * hurt + (0.42 + 0.16 * sin(time * 12.0)) * _alert
	open = lerpf(open, -0.14, minf(1.0, kick * 1.6))
	for i in 2:
		mand[i].rotation.y = -float(feel[i][2]) * open
		feel[i][0].rotation = (feel[i][0].rotation as Vector3).lerp(Vector3(1.5, -float(feel[i][2]) * 0.75, 0), 0.6 * _alert)


## While an ant unfolds from its cocoon the legs stretch out from under the body.
func _pose_legs(hurt: float) -> void:
	super(hurt)
	if _whole < 1.0:
		for i in 6:
			var side := -1.0 if i % 2 == 0 else 1.0
			@warning_ignore("integer_division")
			var z: float = look.hips[i / 2 + 1]
			(legs as AntLegs).hold(i, Vector3(side * 0.16, -0.2, z), 1.0 - _ease(_whole))


func _pose_gaster(s: Dictionary, go: float, hurt: float, dt: float) -> void:
	super(s, go, hurt, dt)
	match kind:
		"kamikaze":  # breathes like a kettle, faster and wider when it has found its target
			var rate := lerpf(4.0, 17.0, _alert)
			var swell := pow(0.5 + 0.5 * sin(time * rate), 2.0)
			gaster.scale *= 1.0 + (0.05 + 0.09 * _alert) * swell
			gaster.rotation.x += 0.28 * _alert
			var heat := 0.9 + (0.3 + 0.7 * _alert) * swell
			core.set_instance_shader_parameter("tint", Color(_tint.r * heat, _tint.g * heat, _tint.b * heat))
		"honeypot":  # full of liquid: it wobbles on after every step
			var wobble: float = _nod[0] * 0.9
			gaster.scale = Vector3(1.0 - wobble * 0.7, 1.0 + wobble, 1.0 - wobble * 0.7) * (1.0 + 0.012 * sin(time * 2.0))
			gaster.rotation.y *= 0.5


func _pose_extras(s: Dictionary, go: float, dt: float) -> void:
	if drop != null:
		var wob := sin(time * 5.0) * 0.06 + sin(s.walk * 2.0) * 0.1 * go
		drop.scale = Vector3(1.0 - wob, 1.0 + wob, 1.0 - wob)
		drop.scale *= 1.0 - _ease((s.dead - 0.55) / 0.35)
	if skin != null:   # glass cannot dissolve: it thins out while the rest is eaten away
		var left := 1.0 - _ease((s.dead - 0.55) / 0.27)
		skin.scale = Vector3.ONE * (0.8 + 0.2 * left)
		skin.set_instance_shader_parameter("tint", Color(_tint, left))
		skin.visible = left > 0.02
	if load_pack != null:
		_bounce = spring(_bounce[0], _bounce[1], absf(sin(s.walk * 2.0)) * 0.05 * go, 210.0, 9.0, dt)
		load_pack.position.y = 0.13 + _bounce[0]
		load_pack.rotation = Vector3(-_bounce[0] * 1.2, 0, _sway[0] * 0.35 + sin(s.walk * 2.0) * 0.06 * go)


## Swaps the ant for its cocoon and back; the cocoon swells slowly and rocks while it is carried.
func _pose_egg(on: bool, s: Dictionary, dt: float) -> void:
	_whole = move_toward(_whole, 0.0 if on else 1.0, dt * 5.0)
	_egg_age = _egg_age + dt if on else 0.0
	body.visible = _whole > 0.02 and not on
	legs.visible = body.visible
	egg.visible = _whole < 0.98
	if not egg.visible:
		return
	var grown := lerpf(REGROW_SIZE, 1.0, _ease(_egg_age / 6.0))
	var burst := _ease(_whole)
	var throb := 1.0 + 0.05 * sin(time * 5.0)
	if on:
		egg.scale = Vector3(2.0 - throb, throb, 2.0 - throb) * grown * (1.0 - burst)
	else:  # hatching: the cocoon flattens and slips off while the ant unfolds from it
		egg.scale = Vector3(1.0 + 0.5 * burst, maxf(0.05, 1.0 - burst), 1.0 + 0.5 * burst) * (1.0 - burst * burst)
		body.scale *= 0.3 + 0.7 * burst
	egg.position.y = 0.03 * absf(sin(time * 7.0)) * clampf(s.speed, 0.0, 1.0)
	egg.rotation = Vector3(sin(time * 5.0) * 0.08, 0, sin(time * 3.7) * 0.1)
