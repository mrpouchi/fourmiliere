extends Node3D
## The one particle system of the game: a fixed pool of small solid pieces (earth, shell, drops,
## flames, sparks) moved here and drawn with one MultiMesh per shape. What each effect throws is
## data, in recipes.gd; [method burst] turns one line of it into live pieces.

const Mats := preload("res://src/kit/mats.gd")
const Batch := preload("res://src/view/fx/batch.gd")
const Shapes := preload("res://src/view/fx/shapes.gd")
const Burst := preload("res://src/view/fx/burst.gd")

const POOL := 520
## Orientation of a flat piece that faces the game's camera (pitch about 50 degrees).
const FACING := Basis(Vector3(1, 0, 0), Vector3(0, 0.6482, -0.7615), Vector3(0, 0.7615, 0.6482))
## A flash is brought this much closer to the camera, so that no body hides it.
const NEARER := Vector3(0, 0.46, 0.39)
const FLAT := 4                # way of a drop that has splashed
const STEPS := 32

var alive := 0
var rng := RandomNumberGenerator.new()

# one entry per live piece in each of these
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _axis := PackedVector3Array()
var _spin := PackedFloat32Array()
var _t := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _fall := PackedFloat32Array()
var _drag := PackedFloat32Array()
var _hop := PackedFloat32Array()
var _c0 := PackedColorArray()
var _c1 := PackedColorArray()
var _curve := PackedInt32Array()
var _shape := PackedInt32Array()
var _way := PackedInt32Array()

var _batches: Array[Batch] = []
var _curves := PackedFloat32Array()


func _init() -> void:
	rng.seed = 64
	for a in [_pos, _vel, _axis, _spin, _t, _life, _size, _fall, _drag, _hop, _c0, _c1, _curve, _shape, _way]:
		a.resize(POOL)
	for s in Shapes.COUNT:
		var b := Batch.new(Shapes.mesh(s), Shapes.material(s), Shapes.LIMIT[s])
		_batches.append(b)
		add_child(b)
	_bake_curves()


## Size over life, sampled once: see the constants of burst.gd.
func _bake_curves() -> void:
	_curves.resize(Burst.CURVES * (STEPS + 1))
	for i in STEPS + 1:
		var k := float(i) / STEPS
		var rest := 1.0 - k
		_curves[Burst.POP * (STEPS + 1) + i] = minf(1.0, k * 9.0) * (1.0 - k * k * k)
		_curves[Burst.PUFF * (STEPS + 1) + i] = (0.35 + 0.65 * (1.0 - pow(rest, 3.0))) * minf(1.0, k * 14.0) * (1.0 - smoothstep(0.45, 1.0, k))
		_curves[Burst.FADE * (STEPS + 1) + i] = rest
		_curves[Burst.CLOUD * (STEPS + 1) + i] = (0.4 + 0.6 * (1.0 - pow(rest, 3.0))) * minf(1.0, k * 12.0)
		_curves[Burst.SWELL * (STEPS + 1) + i] = sin(PI * pow(k, 0.7))


## Removes every piece at once.
func clear() -> void:
	alive = 0
	for b in _batches:
		b.begin()
		b.flush()


## Throws the pieces of [param b] from [param at]. [param dir] is the simulation angle the effect
## points to, [param paint] the colours its numbered paints stand for, [param scl] its size and
## [param share] the part of the pieces to throw (0..1).
func burst(b: Burst, at: Vector3, dir: float, paint: Array, scl := 1.0, share := 1.0) -> void:
	var n := maxi(1, roundi(b.n * share))
	var from := b.ink(b.col, paint)
	var to := b.ink(b.to, paint)
	if b.fades:
		to.a = 0.0
	var turn := rng.randf() * TAU
	var big := 1.0 if b.fixed else sqrt(scl)  # a larger effect throws farther more than it throws bigger
	for i in n:
		if alive >= POOL:
			return
		var a := dir + (float(i) / n - 0.5 + 0.5 / n) * b.arc if b.even else dir + (rng.randf() - 0.5) * b.arc
		if b.even and b.arc > 6.0:
			a += turn
		var out := Vector3(cos(a), 0.0, sin(a))
		var k := alive
		alive += 1
		_pos[k] = at + out * _in(b.r) * scl + Vector3(0, _in(b.y) * scl, 0) + (NEARER if b.way == Burst.FACE else Vector3.ZERO)
		_vel[k] = (out * _in(b.v) + Vector3(0, _in(b.up), 0)) * scl
		_axis[k] = Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized()
		_spin[k] = b.spin * (0.5 + rng.randf()) * (-1.0 if i % 2 == 1 else 1.0)
		_t[k] = -_in(b.wait)
		_life[k] = _in(b.life)
		_size[k] = _in(b.size) * big
		_fall[k] = b.fall
		_drag[k] = b.drag
		_hop[k] = b.hop
		var lum := 1.0 + (rng.randf() - 0.5) * b.vary
		_c0[k] = Color(from.r * lum, from.g * lum, from.b * lum, from.a)
		_c1[k] = Color(to.r * lum, to.g * lum, to.b * lum, to.a)
		_curve[k] = b.curve * (STEPS + 1)
		_shape[k] = b.shape
		_way[k] = b.way


func _in(span: Vector2) -> float:
	return span.x + (span.y - span.x) * rng.randf()


## One piece of a trail: cheaper than a burst, for things that shed while they move.
func shed(shape: int, at: Vector3, vel: Vector3, col: Color, to: Color, size: float, life: float, fall := 0.0, way := Burst.TUMBLE, curve := Burst.FADE) -> void:
	if alive >= POOL - 60:  # trails leave room for bursts
		return
	var k := alive
	alive += 1
	_pos[k] = at
	_vel[k] = vel
	_axis[k] = Vector3(0.6, 0.64, 0.48)
	_spin[k] = 7.0
	_t[k] = 0.0
	_life[k] = life
	_size[k] = size
	_fall[k] = fall
	_drag[k] = 1.5
	_hop[k] = Burst.SPLASH if fall > 0.0 else Burst.FREE
	_c0[k] = col
	_c1[k] = to
	_curve[k] = curve * (STEPS + 1)
	_shape[k] = shape
	_way[k] = way


## Moves and draws everything, [param dt] seconds later.
func update(dt: float) -> void:
	for b in _batches:
		b.count = 0
	var i := 0
	while i < alive:
		var t := _t[i] + dt
		var life := _life[i]
		if t >= life:
			alive -= 1
			if i < alive:
				_copy(alive, i)
			continue
		_t[i] = t
		if t < 0.0:
			i += 1
			continue
		var v := _vel[i]
		if dt > 0.0:
			v.y -= _fall[i] * dt
			v *= maxf(0.0, 1.0 - _drag[i] * dt)
			var p := _pos[i] + v * dt
			if p.y < 0.07 and v.y < 0.0:
				p.y = 0.07
				v = _land(i, v, t)
			_pos[i] = p
			_vel[i] = v
		var k := t / life
		var s := _size[i] * _curves[_curve[i] + int(k * STEPS)]
		var turn: Basis
		match _way[i]:
			Burst.TUMBLE:
				turn = Basis(_axis[i], _spin[i] * t) * s
			Burst.FACE:
				turn = FACING * s
			Burst.ALONG:
				turn = _along(v, s)
			Burst.SWAY:
				turn = Basis.from_euler(Vector3(0.5 * sin(t * 7.0 + i), _spin[i] * t, 0.7 * sin(t * 5.0 + i * 1.7))) * s
			_:
				turn = Basis(Vector3(s * 1.5, 0, 0), Vector3(0, s * 0.3, 0), Vector3(0, 0, s * 1.5))
		_batches[_shape[i]].put(Transform3D(turn, _pos[i]), _c0[i].lerp(_c1[i], k))
		i += 1
	for b in _batches:
		b.flush()


## A piece touches the ground: it bounces, splashes flat, or ignores it. Returns its new speed.
func _land(i: int, v: Vector3, t: float) -> Vector3:
	var hop := _hop[i]
	if hop == Burst.FREE:
		return v
	if hop == Burst.SPLASH:
		_way[i] = FLAT
		_fall[i] = 0.0
		_hop[i] = Burst.FREE
		_life[i] = minf(_life[i], t + 0.3)
		return Vector3.ZERO
	_spin[i] *= 0.5
	if v.y > -1.2:
		_fall[i] = 0.0
		_drag[i] = 9.0
		return Vector3(v.x, 0.0, v.z)
	return Vector3(v.x * 0.6, -v.y * hop, v.z * 0.6)


## A drop points where it goes and stretches with its speed.
static func _along(v: Vector3, s: float) -> Basis:
	var fast := v.length()
	if fast < 0.05:
		return Basis.IDENTITY * s
	var back := v / -fast
	var side := Vector3(back.z, 0.0, -back.x)
	side = side.normalized() if side.length_squared() > 0.0001 else Vector3.RIGHT
	return Basis(side * s, back.cross(side) * s, back * s * (1.0 + minf(1.4, fast * 0.13)))


func _copy(from: int, to: int) -> void:
	_pos[to] = _pos[from]
	_vel[to] = _vel[from]
	_axis[to] = _axis[from]
	_spin[to] = _spin[from]
	_t[to] = _t[from]
	_life[to] = _life[from]
	_size[to] = _size[from]
	_fall[to] = _fall[from]
	_drag[to] = _drag[from]
	_hop[to] = _hop[from]
	_c0[to] = _c0[from]
	_c1[to] = _c1[from]
	_curve[to] = _curve[from]
	_shape[to] = _shape[from]
	_way[to] = _way[from]
