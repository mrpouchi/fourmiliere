extends RefCounted
## Signs of danger: where a charge will pass, where a blow will land. They come from the state of the
## enemies, fill up as the attack nears and melt once it is gone. Also the marker under the target.
## One colour for every threat, never used for anything else on the ground.

const Pal := preload("res://src/kit/pal.gd")
const Config := preload("res://src/sim/config.gd")
const Ground := preload("res://src/view/fx/ground.gd")

const UNIT := 1.0 / 16.0
const CELL := 16.0
const ROOM := Vector2(272, 144)
const DANGER := Color("#ff4326")
const LOCK := Color("#eaffb0")
# signs of marks.gdshader
const TARGET := 0
const LANE := 1
const CIRCLE := 2
const ARROW := 3
const DIVE := 4
const IN := 11.0               # speeds at which a sign comes and goes
const OUT := 4.5


## The sign of one enemy.
class Warning:
	var kind := LANE
	var at := Vector2.ZERO     # start of a lane, middle of a circle
	var dir := 0.0
	var wide := 1.0            # tiles
	var long := 1.0
	var k := 0.0
	var show := 0.0
	var power := 1.0
	var asked := false


var _by_id := {}
var _target_id := -1
var _lock := 0.0               # 1 when the marker jumps to a new target, 0 once it holds it
var _spot := Vector2.ZERO
var _reach := 10.0
var _shown := 0.0
var _spin := 0.0


func clear() -> void:
	_by_id.clear()
	_target_id = -1
	_shown = 0.0


## Draws everything on [param ground].
func update(run, dt: float, ground: Ground) -> void:
	for w: Warning in _by_id.values():
		w.asked = false
	for e in run.enemies:
		if not e.dead and e.spawn_t <= 0.0:
			_read(run, e)
	for id: int in _by_id.keys():
		var w: Warning = _by_id[id]
		w.show = minf(1.0, w.show + dt * IN) if w.asked else w.show - dt * OUT
		if w.show <= 0.0:
			_by_id.erase(id)
		else:
			_draw(w, ground)
	_mark_target(run, dt, ground)


func _read(run, e) -> void:
	var k: float = clampf(e.state_t / e.state_d, 0.0, 1.0) if e.state_d > 0.0 else 0.0
	match e.kind:
		"termite", "wasp":
			if e.state == &"wind":
				var far: float = Config.v(StringName(e.kind + "_charge")) * Config.v(StringName(e.kind + "_charge_time")) * e.pace(run) + e.r
				_ask(e, LANE, e.pos, e.dir, e.r * 2.2, _clear_way(run, e.pos, e.dir, far, e.fly), k)
		"rhino":
			if e.state == &"aim":
				var w := _ask(e, LANE, e.pos, e.dir, e.r * 2.0, _clear_way(run, e.pos, e.dir, 320.0, false), e.tell)
				w.power = 0.3 + 0.7 * smoothstep(0.0, 0.25, e.tell)
		"beetle":
			if e.state == &"rear":
				_ask(e, CIRCLE, e.pos, 0.0, Config.v(&"beetle_wave") * 2.0, 0.0, k)
		"mantis":
			if e.state == &"leap":
				_ask(e, CIRCLE, e.get("_goal"), 0.0, Config.v(&"mantis_wave") * 2.0, 0.0, k)
		"centi":
			if e.state == &"wind":
				_ask(e, ARROW, e.pos, e.dir, e.r * 3.4, _clear_way(run, e.pos, e.dir, Config.v(&"centi_lunge_speed") * Config.v(&"centi_lunge_time"), true), k)
		"wqueen":
			var left: float = e.get("_dive_cd")
			var warn := Config.v(&"wqueen_tell")
			if e.state == &"hover" and left < warn:
				var far := _clear_way(run, e.pos, e.dir, Config.v(&"wqueen_dive_speed") * Config.v(&"wqueen_dive_time"), true)
				_ask(e, DIVE, e.pos, e.dir, e.r * 2.2, far, 1.0 - left / warn)


func _ask(e, kind: int, at: Vector2, dir: float, wide: float, long: float, k: float) -> Warning:
	var w: Warning = _by_id.get(e.id)
	if w == null:
		w = Warning.new()
		_by_id[e.id] = w
	w.asked = true
	w.kind = kind
	w.at = at
	w.dir = dir
	w.wide = wide * UNIT
	w.long = long * UNIT
	w.k = k
	return w


## How far something can go from [param from] before it meets a rock or the edge of the room.
static func _clear_way(run, from: Vector2, dir: float, far: float, over_rocks: bool) -> float:
	var step := Vector2.from_angle(dir) * 6.0
	var at := from
	var gone := 0.0
	while gone < far:
		at += step
		if at.x < 2.0 or at.y < 2.0 or at.x > ROOM.x - 2.0 or at.y > ROOM.y - 2.0:
			break
		if not over_rocks and run.room.grid[int(at.y / CELL)][int(at.x / CELL)] == "R":
			break
		gone += 6.0
	return clampf(gone, 12.0, far)


func _draw(w: Warning, ground: Ground) -> void:
	var col := Color(DANGER, w.show * w.power)
	if w.kind == CIRCLE:
		ground.draw(CIRCLE, Vector3(w.at.x * UNIT, 0, w.at.y * UNIT), 0.0, w.wide, w.wide, col, w.k, ground.clock)
		return
	var mid := w.at * UNIT + Vector2.from_angle(w.dir) * w.long * 0.5
	ground.draw(w.kind, Vector3(mid.x, 0, mid.y), -w.dir - PI / 2.0, w.wide, w.long, col, w.k, ground.clock)


## Four corners that close on the target, turn slowly and beat.
func _mark_target(run, dt: float, ground: Ground) -> void:
	var tgt = run.target
	if tgt != null and tgt.id != _target_id:
		_target_id = tgt.id
		_lock = 1.0
	if tgt == null:
		_target_id = -1
	else:
		_spot = tgt.pos
		_reach = tgt.r
	_shown = clampf(_shown + dt * (9.0 if tgt != null else -7.0), 0.0, 1.0)
	_lock *= exp(-dt * 13.0)
	_spin += dt * 0.7
	if _shown <= 0.0:
		return
	var r := _reach * UNIT + 0.36 + _lock * 0.7 + (1.0 - _shown) * 0.25
	ground.draw(TARGET, Vector3(_spot.x * UNIT, 0, _spot.y * UNIT), 0.0, r * 2.0 + 0.3, r * 2.0 + 0.3, Color(LOCK, _shown * (1.0 - 0.5 * _lock)), ground.clock, _spin + _lock * 1.6)
