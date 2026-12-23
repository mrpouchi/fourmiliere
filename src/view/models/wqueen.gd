extends "res://src/view/models/boss.gd"
## Reine guêpe, the last boss: black and gold, crimson eyes, a crown of thorns that grew there, a
## ruff of comb cells behind the head and gold cells set along a long banded belly. She hovers above
## the room, curls the belly forward to show a burning sting, and falls on her prey wings folded.
## In phase 2 fire runs through the veins of her wings and her eyes blaze.

const HOVER := 1.15
const FIRE := Color("#ff5a1e")
## The belly, link by link: length, half width at its fullest.
const LINKS := [[0.15, 0.085], [0.27, 0.25], [0.29, 0.31], [0.27, 0.29], [0.25, 0.225], [0.2, 0.15]]

var head: Node3D
var links: Array[Node3D] = []
var wings: Array = []              # [joint, film, ghost film, veins of fire, side, hind]
var limbs: Array[Node3D] = []
var feelers: Array[Node3D] = []
var jaws: Array[Node3D] = []
var blaze: Array[MeshInstance3D] = []
var needle: MeshInstance3D
var needle_halo: MeshInstance3D
var _curl := 0.08
var _curl_v := 0.0
var _dive := 0.0
var _stab := 0.0
var _lag := [0.0, 0.0]


# ---- Building ------------------------------------------------------------------------------
func build() -> void:
	size = 1.36
	shadow = Vector2(1.5, 1.9)
	death_time = 1.8
	body.position.y = HOVER
	part(body, shared("wqueen_thorax", _thorax))
	part(body, shared("wqueen_ruff", _ruff))
	_build_belly()
	_build_head()
	for i in 4:
		_build_wing(-1.0 if i % 2 == 0 else 1.0, i >= 2)
	for i in 6:
		var s := -1.0 if i % 2 == 0 else 1.0
		@warning_ignore("integer_division")
		var row := i / 2
		var j := joint(body, Vector3(s * 0.17, -0.16, [-0.2, -0.02, 0.15][row]))
		part(j, shared("wqueen_leg%d_%d" % [row, s], _leg_mesh.bind(s, row)))
		limbs.append(j)


static func _black() -> Color:
	return Pal.WASP_DARK.lerp(Pal.EYE, 0.35)


static func _crimson() -> Color:
	return Pal.HEART_DARK.lerp(Pal.HEART, 0.35)


## One comb cell: a low six-sided dome of dark wax with a thin gold lip and a heart of [param heart].
static func _cell(k: MeshKit, r: float, high: float, heart: Color) -> void:
	k.lathe([Vector2(r, -high * 0.6), Vector2(r * 0.95, high * 0.7), Vector2(r * 0.8, high), Vector2(r * 0.7, high * 0.45), Vector2(0, high * 0.3)],
		{"seg": 6, "gloss": 0.3, "glow": 0.2, "col": [_black(), Pal.AMBER_DARK, Pal.AMBER, Pal.shade(heart, 0.7), heart]})


static func _thorax(k: MeshKit) -> void:
	loft(k, [[0.36, 0.0, 0.0, 0.0, -0.04, 1.0], [0.32, 0.13, 0.1, 0.1, -0.04, 1.0], [0.16, 0.26, 0.21, 0.22, -0.01, 0.95], [-0.1, 0.3, 0.27, 0.25, 0.0, 0.9], [-0.3, 0.23, 0.2, 0.2, 0.0, 1.0], [-0.42, 0.1, 0.1, 0.1, 0.0, 1.0], [-0.44, 0.0, 0.0, 0.0, 0.0, 1.0]],
		{"seg": 16, "ring": 14, "gloss": 0.45, "col": func(_u: float, v: float, p: Vector3) -> Color:
			var saddle := float(int(round(v * 14)) in [4, 5]) * smoothstep(0.02, 0.1, p.y)  # one clean gold band, on the mesh's own rows
			return _black().lerp(Pal.WASP, saddle).lerp(_crimson(), 0.8 * smoothstep(0.0, -0.1, p.y) * smoothstep(-0.25, -0.1, p.y))})
	under(k, 0.5)


## The royal ruff: comb cells fanned around the neck, open in front.
static func _ruff(k: MeshKit) -> void:
	for row in 2:
		var n := 9 - row
		for i in n:
			var a := lerpf(-2.0, 2.0, i / (n - 1.0))
			var r := 0.36 - row * 0.115
			k.push(Transform3D(Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, -1.0), Vector3(sin(a) * r, cos(a) * r * 0.95 + 0.02, -0.24 - row * 0.075)))
			_cell(k, 0.086 - 0.006 * row, 0.026, Pal.AMBER_DARK.lerp(_crimson(), 0.5))
			k.pop()


func _build_belly() -> void:
	var up: Node3D = body
	var at := Vector3(0, -0.05, 0.31)
	for i in LINKS.size():
		var j := joint(up, at)
		part(j, shared("wqueen_link%d" % i, _link_mesh.bind(i)))
		links.append(j)
		up = j
		at = Vector3(0, 0, float(LINKS[i][0]) * 0.92)
	var sting := joint(up, at)
	part(sting, shared("wqueen_sting", func(k: MeshKit) -> void:
		k.tube([Vector3(0, 0, -0.05), Vector3(0, 0.0, 0.12), Vector3(0, -0.02, 0.34), Vector3(0, -0.06, 0.56)], [0.085, 0.06, 0.036, 0.003], {"gloss": 0.9, "seg": 7, "ring": 8, "col": [_black(), _crimson(), Pal.WASP_DARK, Pal.AMBER_LIGHT]})))
	needle = lamp(sting, shared("wqueen_needle", func(k: MeshKit) -> void:
		k.tube([Vector3(0, 0, -0.02), Vector3(0, 0.0, 0.12), Vector3(0, -0.02, 0.34), Vector3(0, -0.065, 0.59)], [0.1, 0.075, 0.05, 0.008], {"seg": 7, "ring": 8, "col": func(_u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, smoothstep(0.0, 0.5, v))})))
	needle_halo = halo(sting, Vector3(0, -0.04, 0.46))


## One ring of the belly: black in front, gold behind, a toothed border, and cells set on its back.
static func _link_mesh(k: MeshKit, i: int) -> void:
	var long: float = LINKS[i][0]
	var w: float = LINKS[i][1]
	var before: float = LINKS[maxi(i - 1, 0)][1]
	var a0 := lerpf(before, w, 0.6) * 0.93 if i > 1 else 0.06
	loft(k, [[long * 1.1, w * 0.55, w * 0.5, w * 0.5, 0.0, 1.0], [long, w * 0.97, w * 0.92, w * 0.9, 0.0, 1.0], [long * 0.6, w, w * 0.96, w * 0.93, 0.0, 1.0], [0.0, a0, a0 * 0.95, a0 * 0.92, 0.0, 1.0], [-long * 0.12, a0 * 0.6, a0 * 0.6, a0 * 0.6, 0.0, 1.0]],
		{"seg": 18 if i > 0 else 8, "ring": 8 if i > 0 else 4, "gloss": 0.35, "glow": 0.2, "col": func(u: float, v: float, _p: Vector3) -> Color:
			if i == 0:
				return _black()
			var tooth := 0.05 * absf(sin(u * PI * 9.0))
			var gold := smoothstep(0.52 + tooth, 0.44 + tooth, v) * smoothstep(0.0, 0.1, v)
			var c := _black().lerp(Pal.WASP, gold)
			return c.lerp(_crimson(), (0.75 if i >= 4 else 0.0) * (1.0 - gold))})
	if i > 1 and i < 5:  # one sealed royal cell on each link, down the middle of her back
		k.push_at(Vector3(0, lerpf(a0, w, 0.6) * 0.96, long * 0.3), Vector3(-0.12, 0, 0))
		_cell(k, 0.1 * (w / 0.3), 0.03, _crimson())
		k.pop()
	under(k, 0.5)


func _build_head() -> void:
	head = joint(body, Vector3(0, 0.04, -0.42))
	part(head, shared("wqueen_head", func(k: MeshKit) -> void:
		loft(k, [[0.03, 0.0, 0.0, 0.0, 0.0, 1.0], [0.0, 0.2, 0.17, 0.15, 0.0, 1.0], [-0.12, 0.27, 0.2, 0.19, 0.0, 0.9], [-0.25, 0.2, 0.14, 0.22, -0.02, 0.95], [-0.34, 0.1, 0.05, 0.16, -0.06, 1.0], [-0.36, 0.0, 0.0, 0.0, -0.1, 1.0]],
			{"seg": 16, "ring": 11, "gloss": 0.5, "col": func(_u: float, _v: float, p: Vector3) -> Color:
				var mask := smoothstep(0.02, -0.05, p.y + absf(p.x) * 0.5) * smoothstep(-0.18, -0.26, p.z)
				return _black().lerp(Pal.WASP, mask)})
		under(k, 0.55)
		for s: float in [-1.0, 1.0]:
			eye(k, Vector3(s * 0.22, 0.035, -0.17), Vector3(0.095, 0.155, 0.125), s, _crimson().lerp(Pal.HEART, 0.3), _black(), Vector3(0, s * -0.25, s * 0.22))
		_crown(k)))
	for s: float in [-1.0, 1.0]:
		blaze.append(halo(head, Vector3(s * 0.25, 0.05, -0.2)))
		var j := joint(head, Vector3(s * 0.08, -0.17, -0.3))
		part(j, shared("wqueen_jaw%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3(0, 0.02, 0.03), Vector3(s * 0.06, -0.05, -0.05), Vector3(s * 0.03, -0.1, -0.12), Vector3(-s * 0.06, -0.12, -0.15)], [0.05, 0.05, 0.034, 0.004], {"col": [Pal.WASP, Pal.AMBER, _black()], "gloss": 0.7, "seg": 6, "ring": 6})))
		jaws.append(j)
		var f := joint(head, Vector3(s * 0.07, 0.09, -0.29))
		part(f, shared("wqueen_feeler%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.09, 0.13, -0.13), Vector3(s * 0.2, 0.12, -0.33), Vector3(s * 0.3, -0.02, -0.5)], [0.026, 0.022, 0.03, 0.03, 0.008], {"col": [Pal.WASP, _black(), _black(), _crimson()], "gloss": 0.4, "seg": 6, "ring": 9})))
		feelers.append(f)


## The crown grew out of her skull: a gold brow ridge and five thorns spread like rays, so that it
## reads from above as well as from the front.
static func _crown(k: MeshKit) -> void:
	var ridge: Array = []
	for i in 7:
		var a := lerpf(-1.15, 1.15, i / 6.0)
		ridge.append(Vector3(sin(a) * 0.19, 0.1 + cos(a) * 0.09, -0.1 - 0.05 * cos(a)))
	k.tube(ridge, [0.025, 0.035, 0.04, 0.035, 0.025], {"col": Pal.GOLD, "glow": 0.3, "gloss": 0.6, "seg": 6, "ring": 10})
	for i in 5:
		var a := lerpf(-1.05, 1.05, i / 4.0)
		var tall: float = [0.27, 0.37, 0.52, 0.37, 0.27][i]
		var foot := Vector3(sin(a) * 0.17, 0.1 + cos(a) * 0.085, -0.12)
		var out := Vector3(sin(a) * 1.15, 1.0, -0.12).normalized()
		k.tube([foot, foot + out * tall * 0.5 + Vector3(0, 0, -0.03), foot + out * tall + Vector3(0, 0.02, 0.05)], [0.05, 0.036, 0.003], {"col": [Pal.AMBER_DARK, Pal.WASP, Pal.GOLD, Pal.AMBER_LIGHT], "gloss": 0.6, "glow": 0.35, "seg": 6, "ring": 5})


## Where the wing's threads run. Columns and rows crowd around each vein, so the veins stay as thin as
## ink lines and the panes between them stay clear.
const WARP := [0.0, 0.035, 0.07, 0.34, 0.365, 0.39, 0.68, 0.7, 0.72, 1.0]
const WEFT := [0.0, 0.08, 0.2, 0.34, 0.4, 0.415, 0.43, 0.55, 0.68, 0.7, 0.715, 0.73, 0.84, 0.93, 1.0]


## Wing outline: [param u] across (0 leading edge), [param v] from root to tip.
static func _wing_point(u: float, v: float, s: float, hind: bool) -> Vector3:
	var long := 0.95 if hind else 1.5
	var wide := (0.42 if hind else 0.5) * pow(sin(clampf(v * 0.9 + 0.07, 0.0, 1.0) * PI), 0.62)
	var lead := -0.12 * sin(v * PI * 0.9) + (0.12 * v if hind else 0.0)
	return Vector3(s * v * long, 0.03 * sin(u * PI * 3.0) * v, lead + (u - 0.18) * wide)


static func _vein(u: float, v: float) -> float:
	var c := int(round(u * 9))
	var r := int(round(v * 14))
	return maxf(float(c <= 1 or c == 4), maxf(float(c == 7) * 0.9, float(r == 5 or r == 10) * 0.8))


## A point of the woven wing: [param u] and [param v] count threads evenly.
static func _woven(u: float, v: float, s: float, hind: bool) -> Vector3:
	return _wing_point(WARP[int(round(u * 9))], WEFT[int(round(v * 14))], s, hind)


static func _wing_mesh(k: MeshKit, s: float, hind: bool) -> void:
	k.surface(func(u: float, v: float) -> Vector3: return _woven(u, v, s, hind), 9, 14,
		{"gloss": 0.3, "glow": 0.45, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var vein := _vein(u, v)
			var out: float = WEFT[int(round(v * 14))]
			var pane := Pal.AMBER_LIGHT.lerp(Pal.AMBER, 0.6 * out).lerp(_crimson(), smoothstep(0.62, 0.95, out))
			return Color(pane.lerp(_black(), vein), lerpf(lerpf(0.2, 0.62, smoothstep(0.55, 1.0, out)), 0.95, vein))}, false)


static func _fire_mesh(k: MeshKit, s: float, hind: bool) -> void:
	k.surface(func(u: float, v: float) -> Vector3: return _woven(u, v, s, hind) + Vector3(0, 0.006, 0), 9, 14,
		{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, _vein(u, v) * 0.9 + 0.08)}, false)


func _build_wing(s: float, hind: bool) -> void:
	var j := joint(body, _wing_root(s, hind))
	var tag := "%d%s" % [s, "h" if hind else "f"]
	var mesh := shared("wqueen_wing" + tag, _wing_mesh.bind(s, hind))
	var ghost: MeshInstance3D = film(j, mesh) if not hind else null
	wings.append([j, film(j, mesh), ghost, lamp(j, shared("wqueen_fire" + tag, _fire_mesh.bind(s, hind))), s, hind])


## A leg hanging in flight: gold knee, black shin, crimson claws.
static func _leg_mesh(k: MeshKit, s: float, row: int) -> void:
	var back: float = [-0.28, 0.06, 0.4][row]
	var long: float = [0.85, 0.9, 1.1][row]
	k.tube([Vector3.ZERO, Vector3(s * 0.2, 0.04, back * 0.4) * long, Vector3(s * 0.34, -0.08, back * 0.75) * long, Vector3(s * 0.33, -0.38, back) * long, Vector3(s * 0.24, -0.6, back * 1.25) * long, Vector3(s * 0.2, -0.68, back * 1.6) * long],
		[0.05, 0.062, 0.056, 0.046, 0.05, 0.038, 0.034, 0.026, 0.02, 0.016, 0.003], {"gloss": 0.5, "seg": 6, "ring": 13, "col": [_black(), _black(), _black(), Pal.WASP, _black(), _black(), _black(), _black(), _crimson(), _crimson()]})
	under(k, 0.55)


# ---- Moving --------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var diving: bool = s.state == &"dive" and s.dead <= 0.0
	_dive = move_toward(_dive, 1.0 if diving else 0.0, dt * (9.0 if diving else 4.0))
	_stab = maxf(maxf(0.0, _stab - dt * 4.5), s.act)
	var tell := _ease(s.tell)
	var d := _ease(_dive)
	var plunge := sin(clampf(s.k, 0.0, 1.0) * PI) if diving else 0.0
	body.position = Vector3(0.04 * sin(time * 1.3), HOVER + 0.09 * sin(time * 2.6) + 0.6 * tell - 0.42 * plunge - 0.08 * jolt, 0.08 * tell)
	body.rotation = Vector3(-0.06 + 0.04 * sin(time * 2.6 + 0.8) + 0.85 * tell - 0.15 * _stab + 0.4 * d + 0.18 * jolt, 0.0, clampf(s.turn * 0.07, -0.3, 0.3) + 0.03 * sin(time * 1.3))
	_pose_head(s, tell, d)
	_pose_belly(s, dt, tell, d)
	_skim()
	_pose_limbs(tell, d)
	var beat := sin(time * 83.0)
	for w: Array in wings:
		_flap(w, 0.32 + 0.5 * beat, 1.05 * d, 0.42, 0.75 * rage * (0.75 + 0.25 * sin(time * 9.0)))
	var burn := maxf(maxf(tell, 0.9 * d), maxf(_stab, 0.35 * rage + 0.12))
	_burn_sting(burn)
	_spawn_pose(s.spawn)
	_death_pose(s.dead)


func _pose_head(s: Dictionary, tell: float, d: float) -> void:
	head.rotation = Vector3(-0.12 - 0.7 * tell - 0.2 * d + 0.04 * sin(time * 1.9) - 0.2 * jolt, clampf(s.look, -0.9, 0.9) * 0.7 + 0.07 * sin(time * 0.8), 0.08 * sin(time * 1.1))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		jaws[i].rotation.y = -side * (0.08 + 0.06 * sin(time * 3.3) + 0.4 * maxf(tell, _stab))
		feelers[i].rotation = Vector3(0.15 * sin(time * 3.7 + i * 1.8) + 0.5 * d, -side * (0.1 + 0.1 * sin(time * 2.9 + i)), 0)
		aim_halo(blaze[i], 0.5 + 0.12 * sin(time * 8.0))
		shine(blaze[i], Pal.BLOOD, 0.75 * rage + 0.35 * tell)


## The belly hangs, swings behind every turn, and curls under her to aim the sting forward.
func _pose_belly(s: Dictionary, dt: float, tell: float, d: float) -> void:
	var q := spring(_curl, _curl_v, 0.08 + 0.36 * tell + 0.41 * d + 0.12 * _stab, 160.0, 12.0, dt)
	_curl = q[0]
	_curl_v = q[1]
	_lag = spring(_lag[0], _lag[1], clampf(-s.turn * 0.05, -0.2, 0.2), 60.0, 6.5, dt)
	for i in links.size():
		var wave := sin(time * 2.6 - i * 0.7)
		links[i].rotation = Vector3(_curl * [0.5, 0.7, 1.0, 1.15, 1.25, 1.2][i] + 0.035 * wave, _lag[0] * 0.6 + 0.02 * sin(time * 1.7 - i * 0.6), 0)
		var pump := 1.0 + 0.02 * sin(time * 5.2 - i) + 0.05 * _stab
		links[i].scale = Vector3.ONE * (pump if i == 1 else 1.0)


## Holds her up just enough that the curled belly and the sting skim the floor instead of sinking in it.
func _skim() -> void:
	var at := body.transform
	var low := INF
	for i in links.size():
		at *= links[i].transform
		low = minf(low, at.origin.y - LINKS[i][1] * 0.9)
	at *= (needle.get_parent() as Node3D).transform
	low = minf(low, (at * Vector3(0, -0.065, 0.59)).y)
	body.position.y += maxf(0.0, 0.05 - low)


func _pose_limbs(tell: float, d: float) -> void:
	for i in 6:
		var s := -1.0 if i % 2 == 0 else 1.0
		@warning_ignore("integer_division")
		var row := i / 2
		var w := sin(time * 2.6 + row * 0.9 + s * 0.4)
		limbs[i].rotation = Vector3(0.09 * w + 0.35 * d * (row - 0.4) + (0.35 * tell if row == 0 else 0.0), 0.0, s * (0.05 * w + 0.18 * tell - 0.15 * d))


## Sets one wing: [param up] its height, [param sweep] how far it folds back, the opacity of its pane
## and the [param fire] in its veins. A ghost half a beat away makes the blur.
func _flap(w: Array, up: float, sweep: float, pane: float, fire: float) -> void:
	var side: float = w[4]
	var hind: bool = w[5]
	var lift := lerpf(up, 0.12, clampf(sweep, 0.0, 1.0)) * (0.8 if hind else 1.0)
	w[0].rotation = Vector3(0.1, -side * (sweep + (0.42 if hind else 0.02)), side * lift)
	veil(w[1], pane + 0.4)
	if w[2] != null:
		w[2].rotation = Vector3(0, 0, side * (0.64 - 2.0 * lift) * (1.0 - clampf(sweep, 0.0, 1.0)))
		veil(w[2], pane * 0.8 * (1.0 - clampf(sweep, 0.0, 1.0)))
	shine(w[3], FIRE, fire)


func _burn_sting(k: float) -> void:
	shine(needle, FIRE.lerp(Pal.AMBER_LIGHT, 0.4 * k), 1.25 * k)
	if is_inside_tree():
		var tip := needle.global_transform * Vector3(0, -0.04, 0.46)
		flare(needle_halo, Vector3(tip.x, maxf(tip.y, 0.25), tip.z), 0.7 + 1.1 * k + 0.08 * sin(time * 21.0))
	shine(needle_halo, FIRE, 0.5 * k)


## Entrance: she comes down out of the dark in a slow spiral, then spreads everything she has.
func _spawn_pose(k: float) -> void:
	if k <= 0.0:
		return
	var p := 1.0 - k
	var down := 1.0 - pow(1.0 - clampf(p / 0.66, 0.0, 1.0), 2.2)
	var flare_up := bump(p, 0.6, 1.0)
	body.position += Vector3(sin(p * 7.0) * 1.1 * (1.0 - down), 9.0 * (1.0 - down) + 0.18 * flare_up, 0)
	body.rotation.y = 5.5 * (1.0 - down)
	body.rotation.x += 0.42 * flare_up
	head.rotation.x += 0.2 * flare_up
	for i in links.size():
		links[i].rotation.x += 0.2 * flare_up
	for i in 6:
		limbs[i].rotation.z += (-1.0 if i % 2 == 0 else 1.0) * 0.45 * flare_up
	for w: Array in wings:
		shine(w[3], FIRE, maxf(1.0 - p, flare_up))
	_burn_sting(maxf(flare_up, 0.4))


## Death: the wings fail and drop one after the other, she spins down, strikes the ground, and the
## fire of the sting goes out last.
func _death_pose(k: float) -> void:
	if k <= 0.0:
		return
	var sink := pow(clampf(k / 0.44, 0.0, 1.0), 2.0)
	var laid := span(k, 0.4, 0.5)
	var panic := 1.0 - span(k, 0.3, 0.44)
	body.position = Vector3(0.12 * sin(k * 46.0) * panic, lerpf(HOVER + 0.25 * bump(k, 0.0, 0.2), 0.27, sink) + 0.16 * bump(k, 0.44, 0.56), 0)
	body.rotation = Vector3(0.35 * panic - 0.05 * laid, 6.6 * sink, 0.35 * sin(k * 40.0) * panic + 0.32 * laid)
	head.rotation = Vector3(0.45 * panic - 0.4 * laid, 0.3 * sin(k * 52.0) * panic, 0.3 * laid)
	for i in links.size():
		links[i].rotation.x = lerpf(0.42 + 0.1 * sin(k * 60.0 + i), [0.0, -0.1, 0.02, 0.1, 0.3, 0.4][i], laid) + 0.16 * bump(k, 0.56, 0.72)
	for i in 6:
		var s := -1.0 if i % 2 == 0 else 1.0
		limbs[i].rotation = Vector3(0.3 * sin(k * 70.0 + i * 2.0) * (1.0 - span(k, 0.5, 0.75)), 0, s * (0.75 * laid + 0.3 * panic) - s * 0.9 * span(k, 0.56, 0.78))
	for i in wings.size():
		_drop_wing(wings[i], i, k)
	_burn_sting((1.0 - span(k, 0.55, 0.85)) * (0.8 + 0.3 * sin(k * 90.0)))


func _drop_wing(w: Array, i: int, k: float) -> void:
	var side: float = w[4]
	var t := (k - 0.1 - i * 0.055) / 0.5
	var fade := maxf(0.0, 1.0 - k * 1.7)
	_flap(w, 0.32 + 0.6 * sin(k * 150.0 + i) * (1.0 - span(k, 0.1, 0.4)), 0.0, 0.35 - 0.75 * span(k, 0.66, 0.95), fade)
	if t <= 0.0:
		w[0].position = _wing_root(side, w[5])
		return
	if w[2] != null:
		veil(w[2], 0.0)
	var swing := sin(t * 8.0 + i * 1.7)
	var to := Vector3(side * (0.35 + 0.55 * t) + 0.2 * swing, maxf(0.06, (HOVER + 0.4) * (1.0 - t * t)), (0.5 if w[5] else -0.3) + 0.2 * swing)
	var loose := Transform3D(Basis.from_euler(Vector3(0.4 * swing * maxf(0.0, 1.0 - t), side * 2.2 * minf(t, 1.0), 0.6 * cos(t * 8.0) * maxf(0.0, 1.0 - t))), to)
	var home := Transform3D(w[0].basis, _wing_root(side, w[5]))
	w[0].transform = home.interpolate_with(body.transform.affine_inverse() * loose, smoothstep(0.0, 0.3, t))


static func _wing_root(side: float, hind: bool) -> Vector3:
	return Vector3(side * 0.14, 0.19 if hind else 0.23, 0.1 if hind else -0.08)
