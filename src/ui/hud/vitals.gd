extends "res://src/ui/hud/piece.gd"
## Top left: hearts, then crumbs, keys and workers.

const STEP := 31.0            # distance between two hearts, less when there are many
const LINE := 280.0           # room for one line of hearts
const ROW := 10               # beyond this, two even lines
const DOWN := 23.0            # distance between these lines
const COUNT_GAP := 76.0
const JOLT := 0.5             # seconds the hearts jump after a hit
const BUMP := 0.22
const BEAT := 1.05            # seconds between two beats when life is low

var _jolt := 0.0
var _hp := 0
var _lost := 0                # half hearts the last hit took
var _bump := {}               # counter -> seconds left of its bump
var _seen := {}               # counter -> value on screen


func begin(new_run) -> void:
	super(new_run)
	_jolt = 0.0
	_hp = run.queen.hp
	_seen = _counts()
	_bump = {}


func _counts() -> Dictionary:
	return {"food": run.food, "key": run.keys, "worker": run.workers.size()}


func _shows_workers() -> bool:
	return run.gifted("swarm") or not run.workers.is_empty()


func _mark() -> Array:
	return [run.queen.hp, run.queen.max_hp, run.food, run.keys, run.workers.size(), run.worker_cap()]


func _stir(dt: float) -> bool:
	if run.queen.hp < _hp:
		_lost = _hp - run.queen.hp
		_jolt = JOLT
	_hp = run.queen.hp
	_jolt = maxf(0.0, _jolt - dt)
	var now := _counts()
	for k: String in now:
		if now[k] > _seen[k]:
			_bump[k] = BUMP
	_seen = now
	for k: String in _bump.keys():
		_bump[k] -= dt
		if _bump[k] <= 0.0:
			_bump.erase(k)
	return _jolt > 0.0 or not _bump.is_empty() or _low()


func _low() -> bool:
	return _hp > 0 and _hp <= 2


func _draw() -> void:
	var hearts := ceili(run.queen.max_hp / 2.0)
	var cols := hearts if hearts <= ROW else ceili(hearts / 2.0)
	var step := minf(STEP, LINE / cols) if hearts <= ROW else minf(26.0, LINE / cols)
	for i in hearts:
		@warning_ignore("integer_division")
		_heart(i, safe.position + Vector2(13.0 + i % cols * step, 13.0 + i / cols * DOWN), step + 3.0)
	var y := safe.position.y + 53.0 + (0.0 if hearts <= ROW else DOWN - 4.0)
	var x := safe.position.x + 9.0
	x = _count("food", str(run.food), x, y, run.food > 0)
	x = _count("key", str(run.keys), x, y, run.keys > 0)
	if _shows_workers():
		_count("worker", "%d/%d" % [run.workers.size(), run.worker_cap()], x, y, true)


func _heart(i: int, at: Vector2, wide: float) -> void:
	var halves := clampi(_hp - i * 2, 0, 2)
	var grow := 1.0
	var k := _jolt / JOLT
	if k > 0.0:
		var late := clampf((1.0 - k) * 1.6 - i * 0.07, 0.0, 1.0)
		at.y -= sin(late * PI) * 9.0
	@warning_ignore("integer_division")
	if _low() and i == (_hp - 1) / 2:
		grow = 1.0 + 0.2 * _beat()
	Paint.icon(self, icons.icon(["heart_empty", "heart_half", "heart"][halves]), at, wide * grow)
	var gone := clampi(_hp + _lost - i * 2, 0, 2) - halves
	if k > 0.0 and gone > 0:
		Paint.icon(self, icons.icon("heart" if gone == 2 or halves == 1 else "heart_half"), at, wide * (1.0 + (1.0 - k) * 0.9), Color(1, 1, 1, k * k))


## Two quick knocks, then a rest.
func _beat() -> float:
	var x := fmod(t, BEAT)
	return maxf(sin(clampf(x / 0.16, 0.0, 1.0) * PI), 0.7 * sin(clampf((x - 0.22) / 0.2, 0.0, 1.0) * PI))


func _count(id: String, words: String, x: float, y: float, some: bool) -> float:
	var k: float = _bump.get(id, 0.0) / BUMP
	Paint.icon(self, icons.icon(id), Vector2(x + 4.0, y), (36.0 if id == "worker" else 32.0) * (1.0 + 0.25 * k), Color.WHITE if some else Color(0.62, 0.55, 0.6, 0.9))
	var col := Pal.UI.lerp(Pal.GOLD, k) if some else Pal.UI_DIM
	Paint.text(self, words, Vector2(x + 23.0, y + Paint.drop(Paint.M) - 2.0 * k), Paint.M, col, 0.0, true)
	return x + maxf(COUNT_GAP, Paint.width(words, Paint.M) + 42.0)
