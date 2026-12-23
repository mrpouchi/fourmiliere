extends Node3D
## Everything that flies. Our jets glow and leave droplets behind; whatever is hostile wears a hot
## rim and a pulsing halo, so that one look tells them apart on any floor.

const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Batch := preload("res://src/view/fx/batch.gd")
const Shapes := preload("res://src/view/fx/shapes.gd")
const Burst := preload("res://src/view/fx/burst.gd")
const Particles := preload("res://src/view/fx/particles.gd")

const UNIT := 1.0 / 16.0
const STEP := 1.0 / 60.0
const HIGH := 0.4              # height of a shot above the ground
const MOST := 90
const RIM := Color("#ff3a1c")
const HALO_Y := 0.075
const VIOLET := Color("#d284ff")


## A projectile seen on screen, by id.
class Track:
	var at := Vector2.ZERO
	var born := 0.0
	var seen := 0
	var hostile := false
	var venom := false
	var phase := 0.0


signal gone(at: Vector2, venom: bool)   # an enemy shot has ended; the rules do not say it

var _tracks := {}
var _frame := 0
var _clock := 0.0
var _globs: Batch
var _fires: Batch
var _glue: Batch
var _barbs: Batch
var _glue_rims: Batch
var _barb_rims: Batch
var _halos: Batch
var _shades: Batch
var _all: Array[Batch] = []


func _init() -> void:
	_globs = Batch.new(Shapes.thing("glob"), Mats.solid(), MOST)
	_fires = Batch.new(Shapes.mesh(Shapes.BALL), Shapes.shader("fire", 2), MOST * 2)
	_glue = Batch.new(Shapes.thing("glue"), Mats.solid(), MOST)
	_barbs = Batch.new(Shapes.thing("barb"), Mats.solid(), MOST)
	_glue_rims = Batch.new(Shapes.thing("glue"), Shapes.shader("rim"), MOST)
	_barb_rims = Batch.new(Shapes.thing("barb"), Shapes.shader("rim"), MOST)
	_halos = Batch.new(Shapes.flat(), Mats.glow(), MOST * 2)
	_shades = Batch.new(Shapes.flat(), Mats.stain(), MOST)
	_all = [_globs, _fires, _glue, _barbs, _glue_rims, _barb_rims, _halos, _shades]
	for b in _all:
		add_child(b)


func clear() -> void:
	_tracks.clear()
	for b in _all:
		b.begin()
		b.flush()


## Draws the shots of [param run], [param alpha] of the way to their next step.
func update(run, dt: float, alpha: float, pieces: Particles) -> void:
	_clock += dt
	_frame += 1
	for b in _all:
		b.count = 0
	var late := STEP * (1.0 - alpha)
	var every := 0.045 * maxf(1.0, run.shots.size() / 12.0)
	for s in run.shots:
		var track := _follow(s.id, s.pos)
		var at: Vector2 = (s.pos - s.vel * late) * UNIT
		if s.kind == "fire":
			_fire(s, track, at)
		else:
			_jet(s, track, at, _due(track, every, dt), pieces)
	every = 0.13 * maxf(1.0, run.eshots.size() / 20.0)
	for s in run.eshots:
		var track := _follow(s.id, s.pos)
		track.hostile = true
		track.venom = s.kind == "venom"
		_threat(s, track, (s.pos - s.vel * late) * UNIT, _due(track, every, dt), pieces)
	for b in _all:
		b.flush()
	_forget()


func _follow(id: int, at: Vector2) -> Track:
	var track: Track = _tracks.get(id)
	if track == null:
		track = Track.new()
		track.born = _clock
		track.phase = fposmod(id * 0.618, 1.0)
		_tracks[id] = track
	track.at = at
	track.seen = _frame
	return track


func _forget() -> void:
	if _tracks.is_empty():
		return
	for id: int in _tracks.keys():
		var track: Track = _tracks[id]
		if track.seen != _frame:
			_tracks.erase(id)
			if track.hostile:
				gone.emit(track.at, track.venom)


## True once every [param every] seconds of flight.
func _due(track: Track, every: float, dt: float) -> bool:
	var beat := _clock + track.phase * every
	return floori(beat / every) != floori((beat - dt) / every)


## Orientation of something flying along [param way], [param w] wide, [param h] high, [param l] long.
static func _aim(way: Vector2, w: float, h: float, l: float) -> Basis:
	return Basis(Vector3(-way.y * w, 0, way.x * w), Vector3(0, h, 0), Vector3(-way.x * l, 0, -way.y * l))


func _jet(s: Dictionary, track: Track, at: Vector2, sheds: bool, pieces: Particles) -> void:
	var age := _clock - track.born
	var open := minf(1.0, 0.45 + age * 9.0)
	var size := (0.66 if s.big else 0.4) * open
	var wob := sin(_clock * 26.0 + track.phase * TAU) * 0.11
	var way: Vector2 = s.vel.normalized()
	var quick := 1.0 + 0.5 * exp(-age * 9.0)  # longest as it leaves the mouth
	var col := Pal.ACID
	if s.amber:
		col = Color("#ffb42e")
	elif s.venom:
		col = VIOLET
	var p := Vector3(at.x, HIGH + 0.03 * sin(age * 11.0), at.y)
	_globs.put(Transform3D(_aim(way, size * (1.0 + wob), size * (1.0 - wob), size * quick * (1.0 - wob * 0.6)), p), col)
	var wide := size * 2.7
	_halos.put(Transform3D(Basis.from_scale(Vector3(wide, 1.0, wide)), Vector3(at.x, HALO_Y, at.y)), Color(col, 0.36))
	if sheds:
		var side := sin(_clock * 57.0 + track.phase * 9.0) * 0.07
		pieces.shed(Shapes.DROP, p + Vector3(-way.x * 0.22 - way.y * side, -0.02, -way.y * 0.22 + way.x * side), Vector3(way.x * 2.2, 0.5, way.y * 2.2), col, col.lerp(Pal.ACID_DEEP, 0.5) if not s.venom and not s.amber else col, size * 0.34, 0.26, 7.0, Burst.ALONG)


## Breath of fire: two rolling balls that swell and darken as they go.
func _fire(s: Dictionary, track: Track, at: Vector2) -> void:
	var age := _clock - track.born
	var burnt := clampf(age / maxf(0.05, age + s.life), 0.0, 1.0)
	var way: Vector2 = s.vel.normalized()
	var grow := (0.28 + 0.5 * burnt) * (1.0 - smoothstep(0.7, 1.0, burnt) * 0.75) * (1.5 if s.big else 1.0)
	var young := Color(1.0, 0.56, 0.12, 1.0).lerp(Color(0.6, 0.1, 0.06, 0.15), smoothstep(0.15, 1.0, burnt))
	if s.venom:
		young = Color(VIOLET.lerp(Pal.VENOM_DARK, burnt), 1.0 - burnt)
	for i in 2:
		var lag := i * 0.24
		var roll := sin(_clock * 31.0 + track.phase * 20.0 + i * 2.1)
		var p := Vector3(at.x - way.x * lag - way.y * roll * 0.07, HIGH + roll * 0.05 + burnt * 0.2, at.y - way.y * lag + way.x * roll * 0.07)
		var size := grow * (1.0 - 0.32 * i) * (1.0 + 0.12 * roll)
		_fires.put(Transform3D(_aim(way, size, size, size * 1.25), p), young)
	_halos.put(Transform3D(Basis.from_scale(Vector3(1.2, 1.0, 1.2)), Vector3(at.x, HALO_Y, at.y)), Color(VIOLET if s.venom else Pal.FLAME, 0.24 * (1.0 - burnt)))


func _threat(s: Dictionary, track: Track, at: Vector2, sheds: bool, pieces: Particles) -> void:
	var age := _clock - track.born
	var open := minf(1.0, 0.3 + age * 6.0)
	var beat := 0.5 + 0.5 * sin(_clock * 11.0 + track.phase * TAU)
	var way: Vector2 = s.vel.normalized()
	var p := Vector3(at.x, HIGH, at.y)
	var rim := RIM.lerp(Color("#ffb03a"), beat * 0.55)
	if track.venom:
		var turn := _aim(way, 0.42 * open, 0.42 * open, 0.5 * open) * Basis(Vector3(0, 0, 1), _clock * 7.0 + track.phase * TAU)
		_barbs.put(Transform3D(turn, p), Color.WHITE)
		_barb_rims.put(Transform3D(turn, p), rim)
	else:
		var wob := sin(_clock * 15.0 + track.phase * TAU) * 0.13
		var turn := _aim(way, 0.42 * open * (1.0 + wob), 0.42 * open * (1.0 - wob), 0.44 * open)
		_glue.put(Transform3D(turn, p), Color(1.0, 0.8, 0.5))
		_glue_rims.put(Transform3D(turn, p), rim)
	_shades.put(Transform3D(Basis.from_scale(Vector3(0.62, 1.0, 0.62) * open), Vector3(at.x, 0.055, at.y)), Color(0.05, 0.0, 0.03, 0.6))
	var wide := (0.95 + 0.4 * beat) * open
	_halos.put(Transform3D(Basis.from_scale(Vector3(wide, 1.0, wide)), Vector3(at.x, HALO_Y, at.y)), Color(RIM, 0.5 - 0.14 * beat))
	if sheds:
		var col := Pal.VENOM if track.venom else Pal.AMBER
		pieces.shed(Shapes.DROP, p - Vector3(way.x, 0.2, way.y) * 0.2, Vector3(way.x * 0.6, 0.2, way.y * 0.6), col, col, 0.1, 0.34, 9.0, Burst.ALONG)


## Adds up to [param most] lights to [param out], ours first, spread over the volley.
func light(run, out: Array, most: int) -> void:
	var n: int = run.shots.size()
	var ours := mini(n, most)
	for i in ours:
		var s: Dictionary = run.shots[i * n / ours]
		var col := Pal.FLAME if s.kind == "fire" else VIOLET if s.venom else Pal.AMBER if s.amber else Pal.ACID
		out.append([Vector3(s.pos.x * UNIT, 0.45, s.pos.y * UNIT), 2.8 if s.big else 2.2, col, 0.95 if s.big else 0.75])
	n = run.eshots.size()
	var theirs := mini(n, most - ours)
	for i in theirs:
		var s: Dictionary = run.eshots[i * n / theirs]
		out.append([Vector3(s.pos.x * UNIT, 0.45, s.pos.y * UNIT), 1.6, RIM, 0.55])
