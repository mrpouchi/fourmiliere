extends "res://src/view/models/foe.gd"
## Earth worm: under the ground only a travelling mound of broken earth shows. It bursts out as a
## ringed pink column, opens a round mouth lined with teeth, spits in four directions, then sinks.

const LINKS := 6                  # joints of the column
const LINK := 0.155               # length of one of them
const PETALS := 6                 # lobes of the mouth
const THICK := 0.185
## Middles of the slabs of broken floor on the mound; each owns the ground nearest to it.
const CRUST := [Vector2(0.04, -0.03), Vector2(-0.21, -0.1), Vector2(-0.1, 0.2), Vector2(0.2, 0.17), Vector2(0.27, -0.12), Vector2(0.05, -0.29), Vector2(-0.33, 0.1), Vector2(0.08, 0.38)]
const BLOOM := Color("#7a1c3c")   # inside of the mouth

var mound: MeshInstance3D         # what moves over it while it is under
var crust: Array[Node3D] = []     # slabs of floor riding on the mound
var hole: MeshInstance3D
var links: Array[Node3D] = []
var lobes: Array[Node3D] = []
var throat: MeshInstance3D
var _up := 0.0                    # 0 buried, 1 fully out
var _gape := 0.0
var _curl := [0.0, 0.0]
var _dig := 0.0


func build() -> void:
	size = 1.25
	shadow = Vector2(0.95, 0.95)
	death_time = 0.85
	_floor_parts()
	var at: Node3D = body
	for i in LINKS:
		var j := joint(at, Vector3(0, LINK if i > 0 else 0.0, 0))
		part(j, shared("worm_link%d" % i, _segment.bind(i)))
		links.append(j)
		at = j
	var top := joint(at, Vector3(0, LINK, 0))
	links.append(top)
	throat = part(top, shared("worm_throat", _gullet))
	for i in PETALS:
		var turn := joint(top)
		turn.rotation.y = TAU * i / PETALS
		var lobe := joint(turn, Vector3(0, 0.02, -THICK * 0.82))
		part(lobe, shared("worm_lobe", _lobe))
		lobes.append(lobe)


## The mound, its crust and the crater. They are built with the colours of the floor it lives on.
func _floor_parts() -> void:
	var n := floor_number()
	mound = earth(self, shared("worm_mound%d" % n, _mound.bind(n)))
	for i in CRUST.size():
		var at: Vector2 = CRUST[i]
		var c := earth(mound, shared("worm_crust%d_%d" % [i, n], _slab.bind(i, n)), Vector3(at.x, _crown(at.length()), at.y))
		crust.append(c)
	hole = earth(self, heap_mesh(n))


## Height of the mound at [param r] from its middle.
static func _crown(r: float) -> float:
	return 0.2 * pow(maxf(0.0, 1.0 - pow(r / 0.5, 2.0)), 1.3)


## What shows between the slabs: a low dome of dark wet soil that fades into the floor.
static func _mound(k: MeshKit, n: int) -> void:
	var tones: Array = Pal.FLOORS[n].floor
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := v * 0.58 * (1.0 + 0.06 * sin(a * 3.0 + 1.0) + 0.04 * sin(a * 5.0))
		return Vector3(sin(a) * r, _crown(r) + 0.012 - 0.03 * v * v, cos(a) * r), 18, 5, {"uv": SOIL_UV * 3.0,
		"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.shade(tones[0], lerpf(0.2, 1.0, smoothstep(0.62, 0.98, v)))})


## The outline of slab [param i] around its middle: the ground nearer to it than to any other,
## less a crack all round.
static func _outline(i: int) -> PackedVector2Array:
	var at: Vector2 = CRUST[i]
	var cell := PackedVector2Array()
	for j in 9:
		cell.append(Vector2.from_angle(TAU * j / 9.0) * (0.45 + 0.03 * sin(j * 2.3)) - at)
	for j in CRUST.size():
		if j == i:
			continue
		var away: Vector2 = CRUST[j] - at
		var n := away.normalized()
		var side := n.orthogonal()
		var edge := n * (away.length() * 0.5 - 0.016)
		var half := PackedVector2Array([edge + side * 2.0, edge - side * 2.0, edge - side * 2.0 - n * 3.0, edge + side * 2.0 - n * 3.0])
		var left := Geometry2D.intersect_polygons(cell, half)
		if not left.is_empty():
			cell = left[0]
	if Geometry2D.is_polygon_clockwise(cell):
		cell.reverse()
	return cell


## A piece of the floor's crust carried on the mound: thick, broken all round, lighter on top.
static func _slab(k: MeshKit, i: int, n: int) -> void:
	var tones: Array = Pal.FLOORS[n].floor
	var at: Vector2 = CRUST[i]
	var cell := _outline(i)
	var points := PackedVector2Array()   # corners and the slightly worn middles of the edges
	for j in cell.size():
		points.append(cell[j])
		points.append(cell[j].lerp(cell[(j + 1) % cell.size()], 0.5) * 0.97)
	var base := _crown(at.length())
	var pale := 0.35 + 0.3 * sin(i * 2.3)
	k.surface(func(u: float, v: float) -> Vector3:
		var row := int(round(v * 4.0))
		var q: Vector2 = points[(points.size() - int(round(u * points.size()))) % points.size()] * [0.0, 0.6, 0.93, 1.0, 0.94][row]
		return Vector3(q.x, _crown((q + at).length()) - base + [0.045, 0.045, 0.04, 0.02, -0.05][row], q.y), points.size(), 4, {"uv": SOIL_UV,
		"col": func(_u: float, v: float, _p: Vector3) -> Color:
			return [(tones[0] as Color).lerp(tones[2], pale), (tones[0] as Color).lerp(tones[2], pale), (tones[0] as Color).lerp(tones[2], pale + 0.3), Pal.shade(tones[0], 0.62), Pal.shade(tones[1], 0.35)][int(round(v * 4.0))]})


## One link of the column: two swollen rings, paler in front (the belly), a darker saddle low down.
static func _segment(k: MeshKit, i: int) -> void:
	var saddle := i == 2
	var r := THICK * (1.2 - 0.055 * i)   # broad at the ground, narrow under the wide open mouth
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var e := ring_of(v, 2.0)
		var w := r * (0.9 + 0.13 * sin(minf(e * 1.02, 1.0) * PI)) * (1.04 if saddle else 1.0)
		return Vector3(-sin(a) * w, lerpf(-0.03, LINK + 0.02, v), cos(a) * w), 11, 8, {"gloss": 0.5,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var e := ring_of(v, 2.0)
			var c := Pal.WORM.lerp(BLOOM, 0.95 * (1.0 - smoothstep(0.0, 0.42, e) * smoothstep(1.0, 0.58, e)))
			c = c.lerp(Pal.CREAM, 0.38 * smoothstep(0.02, -0.16, p.z))
			return c.lerp(Pal.RUST_LIGHT, 0.4 if saddle else 0.0)})
	k.paint(func(p: Vector3, _n: Vector3, c: Color) -> Color: return Pal.shade(c, 0.72 + 0.28 * smoothstep(0.2, -0.1, p.z)))
	if i % 2 == 1:
		return
	for j in 4:   # stiff bristles, pointing up: they grip the burrow
		var a := TAU * (j + 0.25 * i) / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		k.tube([out * r * 0.95 + Vector3(0, LINK * 0.25, 0), out * (r + 0.06) + Vector3(0, LINK * 0.6, 0)], [0.02, 0.003], {"col": [BLOOM, Pal.WORM_DARK], "gloss": 0.4, "seg": 3})


## The inside of the mouth: a dark funnel, a ring of small inner teeth, a glowing bead of glue.
static func _gullet(k: MeshKit) -> void:
	k.lathe([Vector2(THICK * 0.9, -0.02), Vector2(THICK * 0.94, 0.03), Vector2(THICK * 0.84, 0.055), Vector2(THICK * 0.55, 0.0), Vector2(THICK * 0.3, -0.07), Vector2(0.0, -0.09)],
		{"seg": 14, "ring": 7, "gloss": 0.12, "col": [Pal.WORM_DARK, Pal.WORM_DARK, BLOOM, BLOOM, Pal.shade(BLOOM, 0.4), Pal.shade(BLOOM, 0.25)]})
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		k.tube([out * THICK * 0.72 + Vector3(0, 0.015, 0), out * THICK * 0.42 + Vector3(0, 0.05, 0)], [0.018, 0.002], {"col": [Pal.CREAM_DARK, Pal.BONE], "gloss": 0.7, "seg": 4})


## A lobe of the mouth, hinged at its base: pink outside, dark inside, one strong fang at the tip.
static func _lobe(k: MeshKit) -> void:
	var half := PI / PETALS * 1.12
	var shape := func(u: float, v: float, inset: float) -> Vector3:
		var a := (u * 2.0 - 1.0) * half * (1.0 - 0.9 * pow(v, 2.6))
		var r := (THICK * 0.98 - inset) * cos(v * 1.32)   # closes into a dome
		return Vector3(sin(a) * r, sin(v * 1.32) * 0.2 - inset * 0.4, -cos(a) * r + THICK * 0.82)
	k.surface(func(u: float, v: float) -> Vector3: return shape.call(u, v, 0.0), 5, 5, {"gloss": 0.5,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var edge := smoothstep(0.55, 1.0, absf(u * 2.0 - 1.0))
			return Pal.WORM.lerp(Pal.WORM_DARK, 0.55 * edge + 0.45 * smoothstep(0.75, 1.0, v)).lerp(Pal.CREAM, 0.2 * (1.0 - v))}, false)
	k.surface(func(u: float, v: float) -> Vector3: return shape.call(1.0 - u, v, 0.018), 4, 5, {"gloss": 0.15,
		"col": func(_u: float, v: float, _p: Vector3) -> Color: return BLOOM.lerp(Pal.HEART, 0.55 * smoothstep(0.3, 1.0, v))}, false)
	var root: Vector3 = shape.call(0.5, 0.86, 0.012)
	var inward := (Vector3(0, -0.03, THICK * 0.82) - root).normalized()
	k.tube([root - inward * 0.02, root + inward * 0.06, root + inward * 0.12 + Vector3(0, -0.02, 0)], [0.036, 0.026, 0.002], {"col": [Pal.CREAM_DARK, Pal.BONE, Color.WHITE], "gloss": 0.7, "glow": 0.15, "seg": 6, "ring": 3})


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var out: bool = s.state == &"up"
	var want := 0.0
	if out:
		want = 1.0 - _ease((s.k - 0.8) * 5.0)
	_up = move_toward(_up, want, dt * (9.0 if want > _up else 6.0)) if s.dead <= 0.0 else maxf(_up, 0.85)
	var rise := _ease(_up)
	var kick_back: float = s.act
	# the mouth opens just before it spits, gapes on the shot, then relaxes; it never
	# closes while it stands out, so the ring of teeth always shows
	var open := _ease((s.k - 0.12) * 6.5) * (1.0 - 0.75 * _ease((s.k - 0.42) * 5.0)) if out else 0.0
	_gape = lerpf(_gape, maxf(0.55 * smoothstep(0.1, 0.5, rise), maxf(open * rise, kick_back)), 1.0 - exp(-dt * 22.0))
	_earth(s, rise, dt)
	body.visible = rise > 0.01
	body.position = Vector3(0, -(LINKS + 1.4) * LINK * (1.0 - rise) - 0.06 + 0.07 * sin(clampf(_up, 0.0, 1.0) * PI), 0.0)
	body.scale = give() * Vector3(1.0 + 0.1 * (1.0 - rise), 1.0, 1.0 + 0.1 * (1.0 - rise))
	# it spits all around, so the mouth may turn to the camera: the teeth are the warning
	var toward := PI + clampf(angle_difference(PI, rotation.y + s.look), -0.6, 0.6)
	body.rotation.y = toward - rotation.y
	_curl = spring(_curl[0], _curl[1], 0.17 * rise - 0.4 * kick_back, 130.0, 9.0, dt)
	for i in links.size():
		var f := float(i) / LINKS
		var wave := sin(time * 3.4 - i * 0.75)
		links[i].rotation = Vector3((-_curl[0] * (0.35 + 0.75 * f) + 0.05 * wave) * rise - 0.2 * flinch * sin(f * PI) + 0.04 * sin(time * 40.0) * flinch, 0.0, 0.11 * sin(time * 2.6 - i * 0.6) * rise * rise)
		var swell := 1.0 + 0.045 * sin(time * 5.0 - i * 1.1) + 0.16 * kick_back * exp(-pow(f * 6.0 - 5.0 * (1.0 - kick_back) - 1.0, 2.0) * 0.4)
		links[i].scale = Vector3(swell, 1.0, swell) if i == 0 else Vector3.ONE
	for i in PETALS:
		var tremble := sin(time * 17.0 + i * 1.9) * 0.05 * _gape
		lobes[i].rotation.x = -1.2 * _gape - tremble + 0.03 * sin(time * 3.0 + i)
	_die(s.dead)


## The ground above it: the mound rides along and crumbles; the crater opens when it comes out.
func _earth(s: Dictionary, rise: float, dt: float) -> void:
	_dig += dt * s.speed * 5.0
	var gone: float = s.dead
	var hump: float = (1.0 - _ease(_up * 3.4)) * (1.0 - s.spawn) * (1.0 - gone)
	mound.visible = hump > 0.01
	# about to burst out: the mound swells and its clods jump
	var push: float = _ease(s.tell) if s.state == &"under" else 0.0
	var quake := sin(time * 55.0) * 0.05 * push
	mound.position = Vector3(quake * 0.4, 0, 0)
	mound.scale = Vector3(0.6 + 0.4 * hump + 0.14 * push, maxf(0.01, hump * (1.0 + 0.09 * sin(_dig * 1.7) + 0.75 * push + quake)), 0.6 + 0.4 * hump + 0.14 * push)
	for i in crust.size():   # the slabs tip up one after the other as it passes below them
		var at: Vector2 = CRUST[i]
		var w := _dig + i * 2.4 + time * 26.0 * push
		var heave := maxf(0.0, sin(w))
		crust[i].position.y = _crown(at.length()) + (0.02 + 0.07 * push) * heave + 0.04 * push
		var open := 0.12 + 0.18 * heave + 0.2 * push   # outer edge up, away from what pushes below
		crust[i].quaternion = Quaternion(Vector3(at.y, 0.0, -at.x).normalized(), -open * minf(1.0, at.length() * 5.0))
	var ring := _ease(_up * 2.5) * (1.0 - _ease((gone - 0.6) * 2.5))
	hole.visible = ring > 0.01
	hole.scale = Vector3(0.6 + 0.3 * ring, maxf(0.01, ring), 0.6 + 0.3 * ring)
	shadow = Vector2(0.72, 0.72) * (1.0 + 0.2 * rise)


## Stiffens to its full height, then falls over link by link and flattens like an empty sleeve.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	var stiff := _ease(k * 8.0) * (1.0 - _ease((k - 0.14) * 9.0))
	var fall := _ease((k - 0.12) * 2.6)
	body.visible = true
	body.position.y = 0.04 * stiff - 0.05
	for i in links.size():
		var limp := _ease((k - 0.1 - 0.02 * i) * 3.4)
		links[i].rotation = Vector3(-0.1 * stiff, 0, 0).lerp(Vector3([-0.55, -0.34, -0.32, -0.24, -0.06, 0.1, 0.22][i], 0.18 * sin(i * 2.0), 0.16 * sin(i * 1.7)), limp)
	links[0].scale = Vector3(1.0 + 0.1 * fall, 1.0 + 0.12 * stiff, 1.0 - 0.22 * fall)
	for i in PETALS:
		lobes[i].rotation.x = -lerpf(1.2, 1.0 + 0.3 * sin(i * 2.0), fall)   # hanging open: a closed mouth would read as a foot
