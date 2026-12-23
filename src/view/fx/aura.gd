extends Node3D
## What the queen wears and what waits around her: glass shell, rage, orbiting drop, eggs that hatch,
## and the ridges of earth that shock waves push through the floor.

const Mats := preload("res://src/kit/mats.gd")
const Tex := preload("res://src/kit/tex.gd")
const Pal := preload("res://src/kit/pal.gd")
const Config := preload("res://src/sim/config.gd")
const Batch := preload("res://src/view/fx/batch.gd")
const Shapes := preload("res://src/view/fx/shapes.gd")
const Burst := preload("res://src/view/fx/burst.gd")
const Ground := preload("res://src/view/fx/ground.gd")
const Warnings := preload("res://src/view/fx/warnings.gd")
const Particles := preload("res://src/view/fx/particles.gd")

const UNIT := 1.0 / 16.0
const GLASS := Color("#a8ecff")
const HOT := Color(1.0, 0.36, 0.1, 0.9)
const EMBER := Color(0.62, 0.05, 0.1, 0.25)
const TONGUES := 13
const RING := 5

var _bubble: Batch
var _tongues: Batch
var _drops: Batch
var _eggs: Batch
var _shades: Batch
var _ridges: Batch
var _all: Array[Batch] = []
var _clock := 0.0
var _shell := 0.0              # 0..1 how far the glass shell is up
var _shell_v := 0.0
var _rage := 0.0


func _init() -> void:
	var glass := Shapes.shader("bubble", 2)
	glass.set_shader_parameter("sheen", Tex.sheen())
	_bubble = Batch.new(Shapes.thing("bubble"), glass, 1, true)
	_tongues = Batch.new(Shapes.mesh(Shapes.LOBE), Shapes.shader("fire", 2), TONGUES)
	_drops = Batch.new(Shapes.thing("glob"), Mats.solid(), 2)
	_eggs = Batch.new(Shapes.thing("egg"), Mats.solid(), 24)
	_shades = Batch.new(Shapes.flat(), Mats.stain(), 26)
	_ridges = Batch.new(Shapes.thing("ridge"), Mats.solid(), 360)
	_all = [_bubble, _tongues, _drops, _eggs, _shades, _ridges]
	for b in _all:
		add_child(b)


func clear() -> void:
	for b in _all:
		b.begin()
		b.flush()
	_shell = 0.0
	_shell_v = 0.0
	_rage = 0.0


## Draws them around [param queen], her position as shown. [param earth] is the paint of the ridges.
func update(run, dt: float, queen: Vector3, earth: Array, ground: Ground, pieces: Particles) -> void:
	_clock += dt
	for b in _all:
		b.count = 0
	_wear_shell(run, dt, queen)
	_wear_rage(run, dt, queen)
	if run.mods.get("orbit", false):
		_orbit(run, dt, queen, pieces)
	for egg in run.hatching:
		_egg(egg)
	for w in run.waves:
		_ridge(w, earth, ground)
	for b in _all:
		b.flush()


## The shell springs up around her, shivers in its last second, and breaks with the cue shield_end.
func _wear_shell(run, dt: float, queen: Vector3) -> void:
	if run.shield_t <= 0.0:
		_shell = 0.0
		_shell_v = 0.0
		return
	var h := minf(dt, 0.033)
	_shell_v += ((1.0 - _shell) * 260.0 - _shell_v * 17.0) * h
	_shell = maxf(0.05, _shell + _shell_v * h)
	var dying := clampf(1.0 - run.shield_t, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(_clock * (14.0 + 18.0 * dying))
	var r := 1.02 * _shell * (1.0 + 0.012 * sin(_clock * 5.0))
	var strength := 1.0 - dying * 0.55 * blink
	_bubble.put_with(Transform3D(Basis.from_scale(Vector3(r, r * 0.86, r)), queen + Vector3(0, 0.36, 0)), Color(GLASS, strength), Color(_clock, dying * blink * 0.8, 0, 0))


## A crown of low flames at her feet; it leaves her body in the clear.
func _wear_rage(run, dt: float, queen: Vector3) -> void:
	_rage = move_toward(_rage, 1.0 if run.rage_t > 0.35 else 0.0, dt * 4.5)
	if _rage <= 0.0:
		return
	for i in TONGUES:
		var life := fposmod(_clock * 1.7 + i * 0.382, 1.0)
		var a := i * TAU / TONGUES + _clock * 0.7 + 0.25 * sin(_clock * 6.0 + i)
		var size := sin(PI * pow(life, 0.55)) * (0.42 + 0.1 * sin(i * 2.3)) * _rage
		var r := 0.98 - 0.12 * life
		# the point of the tongue is at the top
		var up := Basis(Vector3(size, 0, 0), Vector3(0, 0, -size), Vector3(0.12 * size * sin(_clock * 9.0 + i), size * (1.0 + 0.8 * life), 0))
		_tongues.put(Transform3D(up, queen + Vector3(cos(a) * r, 0.12 + life * 0.3, sin(a) * r)), HOT.lerp(EMBER, life))


## The drop that circles her, always at the place where it burns.
func _orbit(run, dt: float, queen: Vector3, pieces: Particles) -> void:
	var a: float = run.t * Config.v(&"item_orbit_speed")
	var out := Vector3(cos(a), 0, sin(a)) * Config.v(&"item_orbit_distance") * UNIT
	var way := Vector3(-sin(a), 0, cos(a))
	var p := queen + out + Vector3(0, 0.42 + 0.05 * sin(_clock * 4.0), 0)
	var size := 0.5
	var wob := 0.09 * sin(_clock * 13.0)
	_drops.put(Transform3D(Basis(Vector3(-way.z, 0, way.x) * size * (1.0 + wob), Vector3(0, size * (1.0 - wob), 0), -way * size * 1.15), p), Pal.ACID)
	_shades.put(Transform3D(Basis.from_scale(Vector3(0.5, 1, 0.5)), Vector3(p.x, 0.05, p.z)), Color(0.02, 0.05, 0.0, 0.5))
	if floori(_clock / 0.06) != floori((_clock - dt) / 0.06):
		pieces.shed(Shapes.DROP, p - way * 0.24, way * 0.5 + Vector3(0, 0.2, 0), Pal.ACID, Pal.ACID_DEEP, 0.15, 0.34, 5.0, Burst.ALONG)


## An egg drops into place, breathes, then shakes harder and harder until it opens.
func _egg(egg: Dictionary) -> void:
	var k := clampf(egg.t / egg.dur, 0.0, 1.0)
	var fall := clampf(egg.t / 0.22, 0.0, 1.0)
	var squash: float = exp(-egg.t * 9.0) * cos(egg.t * 30.0) * 0.35
	var fever := smoothstep(0.35, 1.0, k)
	var shake := sin(_clock * 38.0) * 0.17 * fever * maxf(0.0, sin(_clock * 9.0 + 1.0))
	var push := 1.0 + 0.09 * fever * (0.5 + 0.5 * sin(_clock * 19.0))
	var pair := 2 if egg.get("twins", false) else 1
	for i in pair:
		var off := 0.0 if pair == 1 else (i - 0.5) * 0.4
		var size := (0.95 if pair == 1 else 0.82) * (0.35 + 0.65 * fall)
		var b := Basis.from_euler(Vector3(shake * 0.5, egg.id * 1.9 + i * 2.2, shake * (1.0 - 2.0 * i))) * Basis.from_scale(Vector3(size * push * (1.0 - squash), size * push * (1.0 + squash), size * push * (1.0 - squash)))
		var at := Vector3(egg.pos.x * UNIT + off, 0.02, egg.pos.y * UNIT)
		_eggs.put(Transform3D(b, at), Color.WHITE.lerp(Color(1.35, 1.22, 0.9), fever * (0.5 + 0.5 * sin(_clock * 19.0))))
		_shades.put(Transform3D(Basis.from_scale(Vector3(0.72 * size, 1, 0.72 * size)), at + Vector3(0, 0.03, 0.03)), Color(0.02, 0.0, 0.03, 0.6 * fall))


## A wave: wedges of earth side by side on a circle, each at its own height, and the hot line that
## says where it hurts.
func _ridge(w: Dictionary, earth: Array, ground: Ground) -> void:
	var r: float = w.r * UNIT
	var gone := clampf(w.r / w.max, 0.0, 1.0)
	var life := smoothstep(0.0, 0.12, gone) * (1.0 - smoothstep(0.8, 1.0, gone))
	var n := clampi(roundi(r * TAU / 0.46), 8, 60)
	var each := r * TAU / n
	for i in n:
		var a := (i + 0.5) * TAU / n
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var bump := 0.62 + 0.3 * sin(i * 2.4 + w.id) + 0.24 * sin(i * 5.1 - r * 5.0)
		var tall := maxf(0.08, bump) * life
		var at := Vector3(w.pos.x * UNIT, 0.0, w.pos.y * UNIT) + out * (r + 0.05 * sin(i * 4.3))
		if at.x < 0.1 or at.z < 0.1 or at.x > 16.9 or at.z > 8.9:
			continue
		var lean := 0.2 * sin(i * 3.1 + w.id)
		_ridges.put(Transform3D(Basis((side + out * lean) * each * 1.1, Vector3(0, tall, 0), (side * lean - out) * 0.75), at), earth[1].lerp(earth[0], 0.35 + 0.35 * sin(i * 3.7)))
	ground.draw(RING, Vector3(w.pos.x * UNIT, 0, w.pos.y * UNIT), 0.0, r * 2.0 + 0.62, r * 2.0 + 0.62, Color(Warnings.DANGER, 0.95 * (1.0 - smoothstep(0.85, 1.0, gone))), 0.0, 0.0, 0.42)


## Adds the lights they give to [param out].
func light(run, queen: Vector3, out: Array) -> void:
	if run.shield_t > 0.0:
		out.append([queen + Vector3(0, 0.8, 0), 3.0, GLASS, 0.8 * minf(1.0, _shell)])
	if _rage > 0.0:
		out.append([queen + Vector3(0, 0.6, 0), 3.0, Pal.BLOOD, 1.1 * _rage * (0.85 + 0.15 * sin(_clock * 23.0))])
	if run.mods.get("orbit", false) and _drops.count > 0:
		var a: float = run.t * Config.v(&"item_orbit_speed")
		out.append([queen + Vector3(cos(a), 0.4, sin(a)) * Vector3(1.06, 1.0, 1.06), 2.0, Pal.ACID, 0.7])
