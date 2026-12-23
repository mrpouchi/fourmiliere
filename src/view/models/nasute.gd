extends "res://src/view/models/foe.gd"
## Nasute termite: a violet pear of a head drawn out into a long nozzle, a cream body behind it.
## Aims by filling the head with glue: it swells and lights up, a drop beads at the nozzle, then the
## head snaps back and the drop is gone.

const REST := 0.25
const GLUE := Color("#ffd98a")
const GLUE_HOT := Color("#fff3cf")

var neck: Node3D
var bulb: Node3D                  # the swelling part of the head
var drop: MeshInstance3D
var light: MeshInstance3D         # additive skin over the bulb, brighter as it fills
var halo: MeshInstance3D          # soft light around the drop
var gaster: Node3D
var horns: Array[Array] = []
var _sway := [0.0, 0.0]
var _nod := [0.0, 0.0]
var _fill := 0.0


func build() -> void:
	size = 1.22
	shadow = Vector2(0.7, 1.05)
	body.position.y = REST
	part(body, shared("nasute_body", _thorax))
	neck = joint(body, Vector3(0, 0.045, -0.12))
	bulb = joint(neck, Vector3(0, 0.05, -0.1))
	part(bulb, shared("nasute_head", _skull))
	light = MeshInstance3D.new()   # not a part: hit flash and tints must not touch the light
	light.mesh = shared("nasute_light", _skin)
	light.material_override = Mats.glow("")
	bulb.add_child(light)
	drop = part(bulb, shared("nasute_drop", func(k: MeshKit) -> void:
		k.blob(Vector3(0, 0, -0.03), Vector3(0.06, 0.06, 0.07), {"col": [GLUE, GLUE, GLUE_HOT], "gloss": 0.9, "glow": 0.75, "seg": 9, "ring": 6})), Vector3(0, -0.028, -0.52))
	halo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.orientation = PlaneMesh.FACE_Y
	halo.mesh = q
	halo.material_override = Mats.glow()
	bulb.add_child(halo)
	halo.position = Vector3(0, 0.03, -0.5)
	for s: float in [-1.0, 1.0]:
		var a0 := joint(neck, Vector3(s * 0.12, 0.05, -0.2))
		part(a0, shared("nasute_ant0", func(k: MeshKit) -> void:
			k.tube([Vector3(0, 0, 0.02), Vector3(0, 0, -0.14)], [0.017, 0.014], {"col": [Pal.INK, Pal.INK_LIGHT], "gloss": 0.4, "seg": 6})))
		var a1 := joint(a0, Vector3(0, 0, -0.14))
		part(a1, shared("nasute_ant1", _beads))
		horns.append([a0, a1, s])
	gaster = joint(body, Vector3(0, 0.0, 0.13))
	part(gaster, shared("nasute_gaster", _abdomen))
	_build_legs()


static func _thorax(k: MeshKit) -> void:
	k.blob(Vector3(0, -0.01, 0.0), Vector3(0.115, 0.1, 0.18), {"col": [Pal.CREAM_DARK, Pal.CREAM, Pal.CREAM_DARK], "gloss": 0.35, "seg": 8, "ring": 5})
	for i in 3:
		k.push_at(Vector3(0, [0.045, 0.042, 0.032][i], [-0.075, 0.02, 0.1][i]), Vector3(0.18, 0, 0))
		k.blob(Vector3.ZERO, Vector3([0.12, 0.128, 0.118][i], 0.066, 0.07), {"col": [Pal.INK, Pal.INK_LIGHT, Pal.INK_LIGHT], "gloss": 0.6, "seg": 10, "ring": 5})
		k.pop()
	under(k, 0.55)


## Half-width of the head along its axis, z from the nape (0.12) to the tip of the nozzle (-0.52).
static func _pear(z: float) -> float:
	var f := clampf((0.12 - z) / 0.64, 0.0, 1.0)
	var ball := 0.185 * sqrt(maxf(0.0, 1.0 - pow((f - 0.29) / 0.29, 2.0))) if f < 0.29 else 0.185 * pow(1.0 - smoothstep(0.24, 0.72, f), 1.15)
	return maxf(ball, 0.028 + 0.02 * smoothstep(0.6, 0.98, f) if f > 0.29 else 0.0)


static func _head_at(u: float, v: float, grow: float) -> Vector3:
	var z := lerpf(0.12, -0.52, v)
	var r := _pear(z) * grow if v < 1.0 else 0.0
	var a := u * TAU
	return Vector3(-sin(a) * r, cos(a) * r * 0.92 - 0.03 * smoothstep(-0.1, -0.5, z), z)


static func _skull(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3: return _head_at(u, v, 1.0), 13, 13, {"gloss": 0.85,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var c := Pal.INK.lerp(Pal.INK_LIGHT, smoothstep(0.02, 0.22, v))
			c = c.lerp(Pal.VENOM_DARK, 0.45 * smoothstep(0.25, 0.5, v)).lightened(0.06)
			c = c.lerp(Pal.INK, smoothstep(0.62, 0.86, v))
			return c.lerp(Pal.CREAM_DARK, smoothstep(0.9, 0.95, v)).lerp(Pal.INK, 0.6 * smoothstep(0.018, 0.0, absf(p.x)) * smoothstep(0.1, 0.15, p.y))})
	under(k, 0.5)
	for s: float in [-1.0, 1.0]:
		eye(k, Vector3(s * 0.142, 0.06, -0.1), 0.045, s, Pal.INK)


static func _skin(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3: return _head_at(u, v, 1.03), 13, 13,
		{"col": func(_u: float, v: float, p: Vector3) -> Color:
			# strongest where the glue gathers, in front and below; the crown keeps its shading
			var a := (0.06 + 0.7 * smoothstep(0.15, 0.65, v)) * (0.4 + 0.6 * smoothstep(0.15, -0.05, p.y))
			return Color(Color("#ff9e30").lerp(GLUE_HOT, 0.6 * smoothstep(0.35, 1.0, v)), a)})


static func _beads(k: MeshKit) -> void:
	for i in 5:
		var r := 0.0155 - 0.001 * i
		k.blob(Vector3(0, -0.0016 * i * i, -0.022 - i * 0.037), Vector3(r, r, 0.022), {"col": [Pal.CREAM_DARK, Pal.CREAM], "gloss": 0.3, "seg": 4, "ring": 3})


## Pear-shaped too, the wide end behind: cream skin, ink plates with a pale edge on the back.
static func _abdomen(k: MeshKit) -> void:
	var mid := Vector3(0, 0.03, 0.2)
	k.blob(mid, Vector3(0.19, 0.17, 0.26), {"seg": 12, "ring": 22, "gloss": 0.5,
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var e := ring_of(1.0 - v, 5.2, 0.5)
			var f := (p.z - mid.z) / 0.26
			var q := (p - mid) * (0.95 + 0.07 * e - 0.06 * smoothstep(0.84, 1.0, e))
			var w := 1.0 - 0.34 * smoothstep(0.1, -1.0, f) - 0.12 * smoothstep(0.4, 1.0, f)
			return Vector3(q.x * w, q.y * w - 0.02 * smoothstep(0.2, 1.0, f), q.z) + mid,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var e := ring_of(1.0 - v, 5.2, 0.5)
			var top := smoothstep(0.0, 0.07, p.y - mid.y - 0.02) * smoothstep(0.155, 0.11, absf(p.x))
			var c := Pal.CREAM.lerp(Pal.INK_LIGHT, top * smoothstep(0.2, 0.3, e) * smoothstep(0.92, 0.82, e))
			return Pal.shade(c, 1.0 - 0.5 * smoothstep(0.16, 0.0, e))})
	under(k, 0.58)


func _build_legs() -> void:
	var lg := FoeLegs.new()
	legs = lg
	add_child(lg)
	lg.step_time = 0.1
	lg.reach = 0.14
	if not _meshes.has("nasute_thigh"):
		_meshes["nasute_thigh"] = FoeLegs.thigh(0.027, [Pal.CREAM_DARK, Pal.CREAM, Pal.CREAM_DARK])
		_meshes["nasute_shin"] = FoeLegs.shin(0.021, 0.035, [Pal.CREAM_DARK, Pal.INK_LIGHT, Pal.INK])
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var rest := Vector3(s * [0.34, 0.43, 0.36][i], 0, [-0.3, 0.02, 0.34][i])
			lg.add_leg(Vector3(s * 0.085, 0.22, [-0.09, 0.0, 0.09][i]), rest, (i + (0 if s < 0 else 1)) % 2, _meshes.nasute_thigh, _meshes.nasute_shin, 0.27)


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var alive := 1.0 - _ease(s.dead * 5.0)
	var k := clampf(s.speed / 2.5, 0.0, 1.0)
	var want: float = _ease(s.k * 1.15) * alive if s.state == &"aim" else 0.0
	_fill = want if want > _fill else move_toward(_fill, want, dt * 7.0)
	if s.act > 0.95:
		_nod[1] = 9.0
		kick(-1.6)
	_nod = spring(_nod[0], _nod[1], 0.0, 260.0, 15.0, dt)
	var stride: float = s.walk * 2.0
	body.position = Vector3(sin(stride) * 0.018 * k, REST + absf(sin(stride)) * 0.02 * k - 0.04 * _fill, 0.09 * _fill + 0.1 * _nod[0] + 0.1 * flinch)
	body.rotation = Vector3(0.05 * _fill + 0.12 * _nod[0], 0, sin(stride) * 0.05 * k)
	body.scale = give()
	var idle := (1.0 - k * 0.5) * (1.0 - _fill)
	neck.rotation = Vector3(-0.1 + sin(time * 1.9) * 0.05 * idle + 0.1 * _fill + 0.55 * _nod[0] + 0.3 * flinch, sin(time * 1.1) * 0.16 * idle, sin(time * 21.0) * 0.14 * flinch)
	var throb := sin(time * 34.0) * 0.025 * _fill
	var puff := 1.0 + 0.36 * _fill + throb - 0.12 * maxf(0.0, _nod[0])
	bulb.scale = Vector3(puff, puff, 1.0 + 0.06 * _fill - 0.12 * maxf(0.0, _nod[0]))
	light.visible = _fill > 0.01
	light.set_instance_shader_parameter("tint", Color(1, 1, 1, _fill))
	var bead := _ease((_fill - 0.25) * 1.5)
	halo.visible = bead > 0.01
	halo.set_instance_shader_parameter("tint", Color(1.0, 0.72, 0.36, 0.42 * bead))
	drop.visible = bead > 0.01
	drop.scale = Vector3.ONE * bead * (1.25 + throb * 3.0)
	for i in 2:
		var side: float = horns[i][2]
		var w := time * 4.1 + i * 2.1
		horns[i][0].rotation = Vector3(0.75 + sin(w) * 0.12 + 0.25 * _fill, -side * (0.95 + 0.14 * sin(w * 0.7) + 0.35 * _fill), 0)
		horns[i][1].rotation = Vector3(-0.75 + sin(w + 0.9) * 0.2, -side * 0.25, 0)
	_sway = spring(_sway[0], _sway[1], -s.turn * 0.1 - sin(stride) * 0.12 * k, 110.0, 9.0, dt)
	gaster.rotation = Vector3(0.04 + sin(time * 2.4) * 0.03 - 0.12 * _fill, _sway[0], 0)
	gaster.scale = Vector3.ONE * (1.0 + 0.02 * sin(time * 2.4) - 0.08 * _fill)
	legs.curl = 0.0
	climb_out(s.spawn)
	_die(s.dead)
	(legs as FoeLegs).hold = body.transform.translated_local(Vector3(0, -REST, 0)) if s.dead <= 0.0 else Transform3D.IDENTITY
	legs.update(dt)


## The head fills one last time, bursts and hangs empty; the body tips onto its side.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	var swell := _ease(k * 6.0) * (1.0 - _ease((k - 0.2) * 14.0))
	var empty := _ease((k - 0.22) * 9.0)
	var fall := _ease((k - 0.16) * 2.8)
	light.visible = swell > 0.01
	light.set_instance_shader_parameter("tint", Color(1, 1, 1, swell))
	drop.visible = false
	halo.visible = false
	bulb.scale = Vector3(1.0 + 0.6 * swell + 0.12 * empty, 1.0 + 0.6 * swell - 0.42 * empty, 1.0 - 0.1 * empty)
	neck.rotation = Vector3(0.45 * swell - 0.55 * empty, 0.35 * empty, 0)
	body.rotation = body.rotation.lerp(Vector3(-0.12, 0.35, 1.75), fall)
	body.position = body.position.lerp(Vector3(0.06, 0.13, 0.04), fall) + Vector3(0, 0.16 * sin(fall * PI), 0)
	legs.curl = fall * 0.92
	(legs as FoeLegs).twitch = 1.0 - _ease((k - 0.4) * 4.0)
	legs.transform = body.transform * Transform3D(Basis.IDENTITY, Vector3(0, -REST, 0))
