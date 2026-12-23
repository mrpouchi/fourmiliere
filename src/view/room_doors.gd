extends Node3D
## One way out of a room: the mouth of a tunnel, its frame, what bars it while there is a fight, and
## the light that says what waits behind. Barriers are alive: roots pull back into the earth, stone
## teeth part, cells of comb unseal.
##
## Local frame: origin on the wall line at the middle of the opening, +Z into the room.

const Jobs := preload("res://src/kit/jobs.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Props := preload("res://src/view/props.gd")
const Special := preload("res://src/view/props_special.gd")
const Room := preload("res://src/view/room_mesh.gd")

const MOVE_TIME := 0.35
const HALF := 0.68             # half width of the frame
const BACK := -0.24            # depth of the frame inside the wall
const YAW := {"n": 0.0, "s": PI, "w": PI / 2, "e": -PI / 2}
## Light behind the door for each kind of room: [colour, energy, radius].
const GLOW := {
	"normal": [Color("#ffd9a8"), 0.35, 2.2], "start": [Color("#ffd9a8"), 0.35, 2.2], "treasure": [Pal.GOLD, 1.5, 3.2], "shop": [Pal.AMBER_LIGHT, 1.2, 3.0],
	"boss": [Pal.BLOOD, 1.7, 3.4], "challenge": [Pal.VENOM, 1.5, 3.2], "curse": [Pal.CURSE, 1.5, 3.2], "secret": [Pal.TEAL, 1.2, 3.0],
}
## Light behind a door that leads nowhere special, per floor.
const PLAIN := [Color("#ffb070"), Color("#8cc4ff"), Color("#ffa850")]
## When two rooms meet, the door shows the first of these it finds.
const RANK := ["secret", "boss", "curse", "challenge", "treasure", "shop"]

var style := "normal"
var side := "n"
var open := 1.0                # 0 shut, 1 open
var _want := 1.0
var _bars: Array = []          # [node, stagger 0..1, rest transform, which way it leaves]
var _swing: Node3D             # the shop's lantern
var _halo: MeshInstance3D
var _floor_n := 1
var _hue := Color.WHITE        # of the light behind the door
var _t := 0.0


## The kind of door between two rooms.
static func style_of(a: String, b: String) -> String:
	for k in RANK:
		if a == k or b == k:
			return k
	return "normal"


## Builds the door on [param at_side] ("n", "s", "w", "e"), standing open or shut.
func setup(floor_n: int, at_side: String, kind: String, is_open: bool) -> void:
	_floor_n = floor_n
	side = at_side
	style = kind
	_hue = PLAIN[floor_n - 1] if kind in ["normal", "start"] else GLOW[kind][0]
	var c: Vector2 = Room.DOOR[side][0]
	position = Vector3(c.x, 0, c.y)
	rotation.y = YAW[side]
	var low := side == "s"
	var tall := 1.32 if side == "n" else 1.16
	_add(self, _frame(floor_n, low, tall))
	if style != "normal":
		_add(self, _sign(style, low, tall))
	if style == "shop":
		_hang_lantern(low, tall)
	_add_bars(low, tall)
	_halo = _add(self, Props.cached("spill", _fill_spill), Vector3(0, 0.06, 0))
	_halo.material_override = Mats.glow("")
	open = 1.0 if is_open else 0.0
	_want = open
	_place()


## The light that falls through the opening: narrow at the sill, wider and fainter into the room.
static func _fill_spill(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		return Vector3((u * 2.0 - 1.0) * lerpf(0.5, 1.25, v), 0.0, lerpf(-0.45, 2.0, v)), 12, 10,
		{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, pow(sin(u * PI), 1.4) * smoothstep(0.0, 0.18, v) * pow(1.0 - v, 1.5))}, false)


func _add(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Mats.solid()
	m.position = at
	parent.add_child(m)
	return m


static func _frame(floor_n: int, low: bool, tall: float) -> ArrayMesh:
	return Props.cached("frame%d%s%.2f" % [floor_n, low, tall], _fill_frame.bind(floor_n, low, tall))


static func _sign(kind: String, low: bool, tall: float) -> ArrayMesh:
	return Props.cached("sign%s%s%.2f" % [kind, low, tall], _fill_sign.bind(kind, low, tall))


## Builds the frames, signs and barriers a floor can need, away from the main thread.
static func warm(floor_n: int) -> void:
	for shape: Array in [[false, 1.32], [false, 1.16], [true, 1.16]]:
		_frame(floor_n, shape[0], shape[1])
		for kind: String in RANK:
			if Jobs.stopping:
				return
			_sign(kind, shape[0], shape[1])
	Props.cached("spill", _fill_spill)
	for i in 4:
		match floor_n:
			1: Props.cached("bar_root%d" % i, _fill_root.bind(i))
			2: Props.cached("tooth%d" % (i % 3), _fill_tooth.bind(i % 3))
			_: Props.cached("seal%d" % (i % 3), _fill_seal.bind(i % 3))


## Opens or shuts the door; it moves over [constant MOVE_TIME].
func set_open(yes: bool) -> void:
	_want = 1.0 if yes else 0.0


func update(dt: float) -> void:
	_t += dt
	if _swing != null:
		_swing.rotation = Vector3(sin(_t * 1.3) * 0.07, 0, sin(_t * 1.7 + 1.0) * 0.1)
	if open != _want:
		open = move_toward(open, _want, dt / MOVE_TIME)
		_place()
	_halo.set_instance_shader_parameter("tint", Color(_hue, (0.16 if style == "normal" else 0.5) * _shine()))


## How brightly the light behind the door gets through.
func _shine() -> float:
	return lerpf(0.4, 1.0, open) * (1.0 + 0.07 * sin(_t * 2.1 + position.x))


## [position, radius, colour, energy] in room space, or an empty array when it is too weak to matter.
func light() -> Array:
	if style == "normal" and open < 0.5:
		return []
	var g: Array = GLOW[style]
	return [position + basis * Vector3(0, 0.75, 0.25), g[2], _hue, (g[1] as float) * _shine()]


# ---- Frames ---------------------------------------------------------------------------------------
## Point of the arch at [param t] 0..1, from the left foot over the top to the right foot.
static func _arch(t: float, tall: float, wider := 0.0) -> Vector3:
	var a := t * PI
	return Vector3(-cos(a) * (HALF + wider), (tall + wider) * pow(maxf(sin(a), 0.0), 0.62), BACK)


## The parts of the arch that exist: all of it, or two stubs where a full arch would hide the room.
static func _spans(low: bool) -> Array:
	return [[0.0, 0.13], [1.0, 0.87]] if low else [[0.0, 1.0]]


static func _fill_frame(k: MeshKit, floor_n: int, low: bool, tall: float) -> void:
	for span in _spans(low):
		match floor_n:
			1: _root_arch(k, span, tall, low)
			2: _stone_arch(k, span, tall)
			_: _paper_arch(k, span, tall)
	k.paint(func(p: Vector3, n: Vector3, c: Color) -> Color: return Pal.shade(c, (0.5 + 0.5 * smoothstep(-0.6, 0.5, n.y)) * (0.6 + 0.4 * smoothstep(0.0, 0.5, p.y))))


static func _root_arch(k: MeshKit, span: Array, tall: float, low: bool) -> void:
	for strand in 3:
		var line := []
		var n := 4 if low else 11
		for i in n + 1:
			var t := lerpf(span[0], span[1], float(i) / n)
			var twist := t * 9.0 + strand * TAU / 3.0
			line.append(_arch(t, tall) + Vector3(cos(twist) * 0.07, sin(twist) * 0.07, sin(twist) * 0.1))
		line[0] = line[0] + Vector3(signf(line[0].x) * 0.05 * strand, -0.08, 0.1 * (strand - 0.6))
		Props.strand(k, line, 0.125 if low else 0.1, 0.05 if low else 0.085, strand * 5 + int(span[0]), Props.BARK, 8)
	for s in ([signf(span[0] - 0.5)] if low else [-1.0, 1.0]):   # toes gripping the ground
		Props.strand(k, [Vector3(s * HALF, 0.28, BACK), Vector3(s * 0.8, 0.1, 0.05), Vector3(s * 0.95, 0.02, 0.28), Vector3(s * 1.2, -0.02, 0.36)], 0.09, 0.02, 7, Props.BARK, 7)


static func _stone_arch(k: MeshKit, span: Array, tall: float) -> void:
	var tones: Array = Pal.FLOORS[2].rock
	var whole: bool = absf(span[1] - span[0]) > 0.5
	var n := 9 if whole else 2
	for i in n:
		var t := lerpf(span[0], span[1], (i + 0.5) / n) if whole else lerpf(span[0], span[1], i * 0.75)
		var at := _arch(t, tall, 0.04)
		var big := 0.2 + 0.03 * sin(i * 2.7)
		k.push_at(at, Vector3(0.1 * sin(i * 1.9), 0, PI / 2 - t * PI))
		k.blob(Vector3.ZERO, Vector3(big, big * 0.92, 0.27), {"seg": 12, "ring": 8, "gloss": 0.45, "planar": true, "uv": Vector2(0.9, 0.9),
			"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return Vector3(signf(p.x) * pow(absf(p.x) / big, 0.7) * big, signf(p.y) * pow(absf(p.y) / big, 0.7) * big, p.z),
			"col": func(_u: float, _v: float, p: Vector3) -> Color: return (tones[1] as Color).lerp(tones[0], smoothstep(-0.2, 0.1, p.y)).lerp(tones[2], smoothstep(0.08, 0.2, p.y) * 0.8)})
		k.pop()


static func _paper_arch(k: MeshKit, span: Array, tall: float) -> void:
	var whole: bool = absf(span[1] - span[0]) > 0.5
	for ring in 3:
		var line := []
		var n := 10 if whole else 3
		for i in n + 1:
			line.append(_arch(lerpf(span[0], span[1], float(i) / n), tall, 0.13 - ring * 0.075) + Vector3(0, 0, ring * 0.1 - 0.06))
		var tone := [Pal.PAPER_DARK, Pal.WAX, Pal.WAX_LIGHT][ring] as Color
		k.tube(line, 0.095 - ring * 0.012, {"seg": 8, "gloss": 0.2, "uv": Vector2(1, 5), "col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.shade(tone, 0.88 + 0.12 * sin(v * 60.0))})


# ---- What the frame says ------------------------------------------------------------------------
static func _fill_sign(k: MeshKit, kind: String, low: bool, tall: float) -> void:
	match kind:
		"treasure": _beads(k, low, tall)
		"boss": _jaws(k, low)
		"challenge": _spikes(k, low, tall, Pal.VENOM, 9)
		"curse":
			_vines(k, low, tall)
			_spikes(k, low, tall, Pal.CURSE, 7)
		"secret":
			for s in [-1.0, 1.0]:
				k.push_at(Vector3(s * 0.86, 0.0, 0.12), Vector3(0, s, 0), Vector3.ONE * 0.62)
				Special.crystals(k, 3 if s < 0 else 4)
				k.pop()


static func _beads(k: MeshKit, low: bool, tall: float) -> void:
	for i in 9:
		var t := (i + 0.5) / 9.0
		if low and t > 0.14 and t < 0.86:
			continue
		var r := lerpf(0.085, 0.15, pow(sin(t * PI), 2.0)) if not low else 0.13
		var at := _arch(t, tall, 0.03) + Vector3(0, 0, 0.16)
		k.push_at(at - Vector3(0, r * 0.7, 0))
		Special.nugget(k, Vector3.ZERO, r, i)
		k.pop()


static func _jaws(k: MeshKit, low: bool) -> void:
	var h := 0.42 if low else 0.6
	for s in [-1.0, 1.0]:
		var line := [Vector3(s * 0.86, h * 0.55, -0.12), Vector3(s * 1.02, h, 0.2), Vector3(s * 0.8, h * 0.95, 0.55), Vector3(s * 0.3, h * 0.72, 0.68)]
		k.tube(line, [0.2, 0.19, 0.13, 0.01], {"seg": 10, "ring": 14, "gloss": 0.9, "col": [Pal.RUST_DARK, Pal.SHELL_DARK, Pal.SHELL_DARK, Pal.RUST_LIGHT]})
		for i in 3:
			var at := (line[1] as Vector3).lerp(line[3], 0.25 + i * 0.22)
			Special.thorn(k, at + Vector3(-s * 0.02, 0, 0.02), Vector3(-s * 0.2, -0.04, -0.12), 0.055, [Pal.SHELL_DARK, Pal.RUST, Pal.BONE], 0.8)


static func _spikes(k: MeshKit, low: bool, tall: float, hue: Color, count: int) -> void:
	for i in count:
		var t := (i + 0.5) / count
		if low and t > 0.17 and t < 0.83:
			continue
		var at := _arch(t, tall)
		var out := Vector3(at.x, at.y - tall * 0.35, 0).normalized()
		Special.thorn(k, at, out * 0.36 + Vector3(0, 0.04, 0.16 if i % 2 == 0 else -0.02), 0.075, [Pal.SHELL_DARK, Pal.SHELL_DARK.lerp(hue, 0.6), hue, hue.lerp(Color.WHITE, 0.6)], 0.6)


static func _vines(k: MeshKit, low: bool, tall: float) -> void:
	var tones := [Pal.CURSE_DARK, Pal.CURSE_DARK.lerp(Pal.CURSE, 0.4), Pal.CURSE]
	for span in _spans(low):
		var line := []
		var n := 4 if low else 14
		for i in n + 1:
			var t := lerpf(span[0], span[1], float(i) / n)
			line.append(_arch(t, tall) + Vector3(cos(t * 26.0) * 0.14, sin(t * 26.0) * 0.12, 0.05 + 0.16 * cos(t * 19.0)))
		Props.strand(k, line, 0.06, 0.05, 3, tones, 7)


func _hang_lantern(low: bool, tall: float) -> void:
	for s in ([-1.0, 1.0] if low else [0.0]):
		_swing = Node3D.new()
		_swing.position = Vector3(s * 0.62, 1.25, -0.1) if low else Vector3(0, tall + 0.04, BACK + 0.3)
		add_child(_swing)
		var m := _add(_swing, Props.mesh(&"lantern", 0))
		m.scale = Vector3.ONE * (0.8 if low else 0.95)
	if low:
		for s in [-1.0, 1.0]:
			_add(self, Props.cached("lantern_post", func(k: MeshKit) -> void:
				Props.strand(k, [Vector3(0.2, 0.2, BACK), Vector3(0.22, 0.8, BACK), Vector3(0.14, 1.22, -0.18), Vector3(0, 1.26, -0.1)], 0.055, 0.025, 2)), Vector3(s * 0.62, 0, 0)).scale.x = s


# ---- Barriers -------------------------------------------------------------------------------------
func _add_bars(low: bool, tall: float) -> void:
	match _floor_n:
		1: _add_roots(0.42 if low else 1.0)
		2: _add_teeth(low, tall)
		_: _add_cells(low)


## Roots crossing the mouth from both sides; each shrinks back toward the side it grows from.
func _add_roots(h: float) -> void:
	for i in 7:
		var s := -1.0 if i % 2 == 0 else 1.0
		var m := _add(self, Props.cached("bar_root%d" % (i % 4), _fill_root.bind(i % 4)))
		m.position = Vector3(s * 0.66, (0.1 + i * 0.145) * h, BACK + [0.2, 0.06, 0.16, 0.02][i % 4])
		m.basis = Basis(Vector3.FORWARD, [0.3, 0.34, -0.12, -0.24, 0.26, 0.1, -0.3][i] * h) * Basis(Vector3(-s, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
		_bars.append([m, [0.0, 0.5, 0.2, 0.8, 0.35, 0.65, 0.1][i], m.transform, Vector3(1, 0, 0)])


static func _fill_root(k: MeshKit, n: int) -> void:
	var up := [0.16, -0.12, 0.24, 0.05][n] as float
	Props.strand(k, [Vector3(-0.08, -up * 0.4, 0), Vector3(0.3, up * 0.7, 0.09), Vector3(0.66, -up * 0.5, -0.05), Vector3(1.0, up * 0.8, 0.07), Vector3(1.28, up * 0.2, 0.0)], 0.105, 0.05, n * 3 + 1)
	Props.strand(k, [Vector3(0.45, 0.0, 0.05), Vector3(0.62, up + 0.1, 0.13), Vector3(0.88, up * 0.4 + 0.14, 0.05)], 0.045, 0.014, n + 9, Props.BARK, 6)
	k.paint(func(_p: Vector3, nr: Vector3, c: Color) -> Color: return Pal.shade(c, 0.5 + 0.5 * smoothstep(-0.7, 0.4, nr.y)))


## Two rows of wet stone teeth, from the ground and from the arch.
func _add_teeth(low: bool, tall: float) -> void:
	for i in 5:
		var x := (i - 2) * 0.235
		var m := _add(self, Props.cached("tooth%d" % (i % 3), _fill_tooth.bind(i % 3)), Vector3(x, 0, BACK + 0.12 + 0.05 * (i % 2)))
		m.scale.y = (0.5 if low else 0.95) * [0.85, 1.05, 0.9, 1.1, 0.8][i]
		_bars.append([m, [0.3, 0.0, 0.5, 0.15, 0.4][i], m.transform, Vector3(0, -1, 0)])
	if low:
		return
	for i in 4:
		var m := _add(self, Props.cached("tooth%d" % (i % 3), _fill_tooth.bind(i % 3)), Vector3((i - 1.5) * 0.235, tall * [0.9, 1.02, 1.02, 0.9][i], BACK + 0.05))
		m.rotation.x = PI
		m.scale = Vector3(0.9, 0.72, 0.9)
		_bars.append([m, [0.2, 0.45, 0.1, 0.35][i], m.transform, Vector3(0, 1, 0)])


static func _fill_tooth(k: MeshKit, n: int) -> void:
	Props.spire(k, Vector3(0, -0.05, 0), 0.165, 0.95, Pal.FLOORS[2].rock, n * 4)
	k.paint(func(p: Vector3, _nr: Vector3, c: Color) -> Color: return Pal.shade(c, 0.65 + 0.35 * smoothstep(0.0, 0.5, p.y)))


## Capped cells of comb that fill the mouth; they shrink away one after the other.
func _add_cells(low: bool) -> void:
	for i in 3 if low else 8:
		var row := [0, 0, 0, 1, 1, 2, 2, 2][i] as int
		var x := [-0.43, 0.0, 0.43, -0.215, 0.215, -0.4, 0.0, 0.4][i] as float
		var m := _add(self, Props.cached("seal%d" % (i % 3), _fill_seal.bind(i % 3)), Vector3(x, 0.17 + row * 0.37, BACK - 0.05 + 0.03 * (i % 2)))
		m.rotation.x = PI / 2 - (0.9 if low else 0.4)   # turned up a little, toward the camera
		_bars.append([m, [0.1, 0.45, 0.0, 0.3, 0.7, 0.55, 0.2, 0.9][i], m.transform, Vector3(0, 0, 1)])


static func _fill_seal(k: MeshKit, n: int) -> void:
	Props.cell(k, Vector3.ZERO, 0.255, 0.3, 1 if n == 1 else 2, [1.0, 0.94, 0.88][n])


## Puts every bar where the door's opening asks: gone when open, slammed shut with a small bounce.
func _place() -> void:
	for b in _bars:
		var node: Node3D = b[0]
		var rest: Transform3D = b[2]
		var away: Vector3 = b[3]
		var k := clampf(open * 1.5 - (b[1] as float) * 0.5, 0.0, 1.0)
		var shut := 1.0 - k * k * (3.0 - 2.0 * k)
		var over := sin(clampf(shut, 0.0, 1.0) * PI) * 0.12 * (1.0 if _want < 0.5 else -0.3)
		node.visible = shut > 0.01
		if away.x != 0.0:      # roots pull back along themselves
			node.transform = rest * Transform3D(Basis.from_scale(Vector3(maxf(0.02, shut + over), 0.4 + 0.6 * shut, 0.4 + 0.6 * shut)).rotated(Vector3.FORWARD, (1.0 - shut) * 0.5), Vector3.ZERO)
		elif away.y != 0.0:    # teeth sink into the rock; the upper ones shorten too, or they would stick out of the roof
			var left := shut if away.y > 0.0 else 1.0
			node.transform = rest.translated(Vector3(0, away.y * (1.0 - shut) * (0.25 if away.y > 0.0 else 1.15) - away.y * over * 0.5, 0)) * Transform3D(Basis.from_scale(Vector3(0.5 + 0.5 * left, maxf(0.02, left), 0.5 + 0.5 * left)), Vector3.ZERO)
		else:                  # cells swell shut
			node.transform = rest * Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.02, shut + over)), Vector3.ZERO)
