extends Node3D
## What lies on the floor: signs (rings of light, target, telegraphs), stains that fade, pools of
## acid, spider webs and silk traps.

const Tex := preload("res://src/kit/tex.gd")
const Pal := preload("res://src/kit/pal.gd")
const Batch := preload("res://src/view/fx/batch.gd")
const Shapes := preload("res://src/view/fx/shapes.gd")

const UNIT := 1.0 / 16.0
const MOST_SIGNS := 40
const MOST_STAINS := 72
const POOL_KIND := 3           # the living pool of stains.gdshader
const ACID := Color("#9be52c")
const VENOM := Color("#b55cf0")
const WEB := Color("#d9d2ea")
const FLOOR_Y := 0.03          # the floor itself moves by 0.018


## A sign or a stain with a life of its own.
class Trace:
	var kind := 0
	var at := Vector3.ZERO
	var from := 0.0
	var to := 0.0
	var t := 0.0               # negative while it waits
	var time := 1.0
	var depth := 0.0
	var seed := 0.0
	var col := Color.WHITE


var clock := 0.0
var _signs: Batch
var _stains: Batch
var _webs: Batch
var _funnels: Batch
var _rings: Array[Trace] = []
var _marks: Array[Trace] = []
var _born := {}                # id of a patch -> clock when it was first seen
var _flat := Basis.IDENTITY


func _init() -> void:
	var stain := Shapes.shader("stains", -4)
	stain.set_shader_parameter("detail", Tex.grain())
	_stains = Batch.new(Shapes.flat(), stain, MOST_STAINS + 40, true)
	_webs = Batch.new(Shapes.flat(), Shapes.shader("web", -3), 24, true)
	_funnels = Batch.new(Shapes.thing("funnel"), Shapes.shader("web", -3), 12, true)
	_signs = Batch.new(Shapes.flat(), Shapes.shader("marks", -2), MOST_SIGNS + 40, true)
	for b: Batch in [_stains, _webs, _funnels, _signs]:
		add_child(b)


## Wipes the floor.
func clear() -> void:
	_rings.clear()
	_marks.clear()
	_born.clear()
	for b: Batch in [_stains, _webs, _funnels, _signs]:
		b.begin()
		b.flush()


## Starts a ring on the ground that goes from radius [param from] to [param to] in [param time] seconds.
func ring(kind: int, at: Vector3, from: float, to: float, wait: float, time: float, depth: float, col: Color) -> void:
	if _rings.size() < MOST_SIGNS:
		_rings.append(_trace(kind, at, from, to, wait, time, depth, col))


## Leaves a stain of radius [param r]; the oldest one goes when there are too many.
func stain(kind: int, at: Vector3, r: float, wait: float, time: float, col: Color) -> void:
	if _marks.size() >= MOST_STAINS:
		_marks.pop_front()
	_marks.append(_trace(kind, at, r, r, wait, time, 0.0, col))


func _trace(kind: int, at: Vector3, from: float, to: float, wait: float, time: float, depth: float, col: Color) -> Trace:
	var s := Trace.new()
	s.kind = kind
	s.at = at
	s.from = from
	s.to = to
	s.t = -wait
	s.time = time
	s.depth = depth
	s.col = col
	s.seed = fposmod(at.x * 3.7 + at.z * 5.3 + clock, 1.0) * 9.0
	return s


## One sign for this frame, centred on [param at], [param wide] by [param long] tiles, pointing to -Z
## turned by [param yaw]. [param free] is the fourth number of marks.gdshader.
func draw(kind: int, at: Vector3, yaw: float, wide: float, long: float, col: Color, k: float, time: float, free := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(wide, 1.0, long))
	_signs.put_with(Transform3D(b, Vector3(at.x, FLOOR_Y + 0.02, at.z)), col, Color(float(kind), k, time, free))


## Starts a frame. Every sign of the frame is drawn between this and [method finish].
func begin(run, dt: float) -> void:
	clock += dt
	for b: Batch in [_stains, _webs, _funnels, _signs]:
		b.begin()
	_draw_stains(dt)
	_draw_rings(dt)
	var tone := VENOM if "venin" in run.transforms else ACID
	for p in run.puddles:
		var k: float = 1.0 - p.life / p.dur
		_stains.put_with(_patch(p.pos, p.r * 1.18, FLOOR_Y), tone, Color(POOL_KIND, k, fposmod(p.id * 0.37, 9.0), clock))
	for w in run.webs:
		var age := clock - _first_seen(w.id)
		var woven := 1.0 - pow(1.0 - clampf(age / 0.35, 0.0, 1.0), 3.0)
		_webs.put_with(_patch(w.pos, w.r * 1.1, FLOOR_Y + 0.01), Color(WEB, clampf(w.life / 0.7, 0.0, 1.0)), Color(0.0, woven, fposmod(w.id * 0.29, 1.0), clock))
	for s in run.silk:
		_funnel(s)


## Ends the frame.
func finish() -> void:
	for b: Batch in [_stains, _webs, _funnels, _signs]:
		b.flush()
	if _born.size() > 60:
		_born.clear()


func _funnel(s: Dictionary) -> void:
	var age := clock - _first_seen(s.id)
	var k := clampf(age / 0.3, 0.0, 1.0)
	var woven := 1.0 - pow(1.0 - k, 3.0)
	var left := clampf(s.life / 0.6, 0.0, 1.0)
	var r: float = s.r * UNIT * (0.7 + 0.3 * woven)
	var tall := (0.2 + 0.8 * woven + 0.25 * sin(PI * k)) * (0.35 + 0.65 * left) * 0.9
	var b := Basis(Vector3.UP, s.id * 1.3) * Basis.from_scale(Vector3(r, tall, r))
	_funnels.put_with(Transform3D(b, Vector3(s.pos.x * UNIT, FLOOR_Y, s.pos.y * UNIT)), Color(Pal.SILK, left), Color(1.0, woven, 0.0, clock))


func _first_seen(id: int) -> float:
	if not _born.has(id):
		_born[id] = clock
	return _born[id]


func _patch(at: Vector2, r: float, y: float) -> Transform3D:
	return Transform3D(_flat.scaled(Vector3(r * 2.0 * UNIT, 1.0, r * 2.0 * UNIT)), Vector3(at.x * UNIT, y, at.y * UNIT))


func _draw_stains(dt: float) -> void:
	for i in range(_marks.size() - 1, -1, -1):
		var s := _marks[i]
		s.t += dt
		if s.t >= s.time:
			_marks.remove_at(i)
	for s in _marks:
		if s.t < 0.0:
			continue
		var open := minf(1.0, 0.55 + s.t * 7.0) * 2.0 * s.from
		_stains.put_with(Transform3D(Basis.from_scale(Vector3(open, 1.0, open)), Vector3(s.at.x, FLOOR_Y, s.at.z)), s.col, Color(s.kind, s.t / s.time, s.seed, clock))


func _draw_rings(dt: float) -> void:
	for i in range(_rings.size() - 1, -1, -1):
		var s := _rings[i]
		s.t += dt
		if s.t >= s.time:
			_rings.remove_at(i)
		elif s.t >= 0.0:
			var k := s.t / s.time
			var far := lerpf(s.from, s.to, 1.0 - pow(1.0 - k, 2.4))
			var fade := minf(1.0, k * 10.0) * (1.0 - k * k)
			draw(s.kind, s.at, 0.0, far * 2.0, far * 2.0, Color(s.col, s.col.a * fade), k, 0.0, s.depth)
