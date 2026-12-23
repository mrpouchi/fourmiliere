extends Node3D
## Keeps one animated model in step with every living thing of the simulation: creates it when it
## appears, moves it smoothly between simulation steps, turns simulation state into poses, and plays
## its death before letting it go. Contract: design/rebuild64.md.

const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const MODELS := "res://src/view/models/%s.gd"
const UNIT := 1.0 / 16.0
const CHAMP_SCALE := 1.28
const BOSS_FLASH := 0.3            # a boss covers a quarter of the room: full white would strobe
const BOSS_FLASH_TIME := 0.18
const TURN_SPEED := {"queen": 16.0, "worker": 14.0, "familiar": 8.0, "enemy": 12.0}


## One model on stage.
class Live:
	var rig: Node3D
	var shadow: MeshInstance3D
	var group := ""
	var kind := ""
	var champ := false
	var prev := Vector2.ZERO
	var cur := Vector2.ZERO
	var yaw := 0.0
	var turn := 0.0
	var act := 0.0
	var hurt := 0.0
	var glint := 0.0           # 1..0 after a hit, bosses only
	var reload := 0.0          # cooldown of a companion at the last picture
	var rings_prev: Array = [] # [position, direction] of each ring of a long body
	var rings: Array = []
	var dead := 0.0
	var spawn_left := 0.0
	var spawn_time := 0.3
	var seen := true
	var last := {}  # last pose sent, reused while dying


var _live := {}        # actor id -> Live
var _dying: Array[Live] = []
var _shadow_mesh: QuadMesh


func _init() -> void:
	_shadow_mesh = QuadMesh.new()
	_shadow_mesh.size = Vector2.ONE
	_shadow_mesh.orientation = PlaneMesh.FACE_Y


## Removes every model at once (new run, new room before the first picture).
func clear() -> void:
	for l: Live in _live.values():
		l.rig.queue_free()
	for l in _dying:
		l.rig.queue_free()
	_live.clear()
	_dying.clear()


## Forgets the creatures of the room being left; the queen and her swarm stay.
func leave_room() -> void:
	for id in _live.keys():
		if _live[id].group == "enemy":
			_live[id].rig.queue_free()
			_live.erase(id)
	for l in _dying:
		l.rig.queue_free()
	_dying.clear()


## Records positions after one simulation step, so [method update] can draw in between.
func capture(run) -> void:
	_mark(run.queen, "queen", run.char_id)
	for w in run.workers:
		_mark(w, "worker", w.kind)
	for f in run.familiars:
		_mark(f, "familiar", f.kind)
	for e in run.enemies:
		_mark(e, "enemy", e.kind)


## Snaps every model to its current position: after a room change nothing may glide in.
func snap() -> void:
	for l: Live in _live.values():
		l.prev = l.cur
		l.rings_prev = l.rings
		if l.rig.legs != null:
			l.rig.legs.reset()


func _mark(a, group: String, kind: String) -> void:
	var l: Live = _live.get(a.id)
	if l == null:
		l = _create(a, group, kind)
		_live[a.id] = l
	l.prev = l.cur
	l.cur = a.pos
	if l.prev.distance_squared_to(l.cur) > 48.0 * 48.0:
		l.prev = l.cur
	if "segs" in a:
		l.rings_prev = l.rings
		l.rings = a.segs.map(func(g) -> Array: return [g.pos, g.dir])


func _create(a, group: String, kind: String) -> Live:
	var l := Live.new()
	l.group = group
	l.kind = kind
	l.cur = a.pos
	l.prev = a.pos
	l.yaw = -a.dir - PI / 2.0
	match group:
		"queen":
			l.rig = load(MODELS % "ant").new(kind)
		"worker":
			l.rig = load(MODELS % "worker").new(kind)
		"familiar":
			l.rig = load(MODELS % "familiar").new(kind)
		_:
			l.rig = load(MODELS % kind).new()
			l.champ = a.champ
			l.spawn_left = a.spawn_t
			l.spawn_time = maxf(0.05, a.spawn_d)
	if group == "worker":
		l.spawn_time = 0.35
		l.spawn_left = 0.35
	add_child(l.rig)
	l.rig.position = _world(l.cur)
	l.rig.rotation.y = l.yaw
	l.rig.scale = Vector3.ONE * l.rig.size * (CHAMP_SCALE if l.champ else 1.0)
	if l.rig.shadow != Vector2.ZERO:
		l.shadow = MeshInstance3D.new()
		l.shadow.mesh = _shadow_mesh
		l.shadow.material_override = Mats.stain()
		add_child(l.shadow)
		l.rig.tree_exiting.connect(l.shadow.queue_free)
	return l


static func _world(p: Vector2) -> Vector3:
	return Vector3(p.x * UNIT, 0.0, p.y * UNIT)


## While a room slides in: stands the queen and her swarm at [param at], ahead of the simulation.
## Allies who only came for one room shrink away as it leaves; [param k] is the progress, 0..1.
func place_party(run, at: Vector2, k: float) -> void:
	for group: Array in [[run.queen], run.workers, run.familiars]:
		for a in group:
			var l: Live = _live.get(a.id)
			if l == null:
				continue
			var to: Vector2 = at + (a.pos - run.queen.pos).limit_length(10.0)
			l.prev = to
			l.cur = to
			if l.group == "worker" and a.temp:
				l.rig.scale = Vector3.ONE * l.rig.size * maxf(0.01, 1.0 - k)


## Lets go of the followers that did not come into the new room; nothing killed them.
func leave_behind(run) -> void:
	for id in _live.keys():
		var l: Live = _live[id]
		if l.group == "worker" and not run.workers.any(func(w) -> bool: return w.id == id):
			l.rig.queue_free()
			_live.erase(id)


## Room position of the queen as drawn (between two steps), for the camera and the lights.
func queen_position(run) -> Vector3:
	var l: Live = _live.get(run.queen.id)
	return l.rig.position if l != null else _world(run.queen.pos)


## Reacts to a moment of the run: pulses the actor that caused it, starts death animations.
func cue(cue_name: StringName, at: Vector2, data: Dictionary, run) -> void:
	match cue_name:
		&"spit", &"lay":
			_pulse(run.queen.id)
		&"hurt":
			var q: Live = _live.get(run.queen.id)
			if q != null:
				q.hurt = 1.0
		&"glue", &"slam", &"land", &"web":
			var best: Live = null
			var near := 40.0
			for l: Live in _live.values():
				if l.group == "enemy" and l.cur.distance_to(at) < near:
					near = l.cur.distance_to(at)
					best = l
			if best != null:
				best.act = 1.0
		&"kill":
			_die(data.enemy.id)
		&"death":
			_die(run.queen.id, true)


func _pulse(id: int) -> void:
	if _live.has(id):
		_live[id].act = 1.0


func _die(id: int, keep := false) -> void:
	var l: Live = _live.get(id)
	if l == null:
		return
	l.dead = 0.0001
	if not keep:
		_live.erase(id)
		_dying.append(l)


## Draws everything [param alpha] of the way between the last two steps.
func update(run, dt: float, alpha: float) -> void:
	for l: Live in _live.values():
		l.seen = false
	_show(run.queen, run, dt, alpha)
	for w in run.workers:
		_show(w, run, dt, alpha)
	for f in run.familiars:
		_show(f, run, dt, alpha)
	for e in run.enemies:
		_show(e, run, dt, alpha)
	for id in _live.keys():
		var l: Live = _live[id]
		if not l.seen:  # gone without a kill cue: workers that fell, minions of a dead boss
			_live.erase(id)
			l.dead = 0.0001
			_dying.append(l)
	for i in range(_dying.size() - 1, -1, -1):
		if not _fade(_dying[i], dt):
			_dying[i].rig.queue_free()
			_dying.remove_at(i)


func _show(a, run, dt: float, alpha: float) -> void:
	var l: Live = _live.get(a.id)
	if l == null:
		l = _create(a, "queen" if a == run.queen else "worker" if a in run.workers else "familiar" if a in run.familiars else "enemy", run.char_id if a == run.queen else a.kind)
		_live[a.id] = l
	l.seen = true
	var rig := l.rig
	rig.position = _world(l.prev.lerp(l.cur, alpha))
	var want: float = -a.dir - PI / 2.0
	var before := l.yaw
	l.yaw = lerp_angle(l.yaw, want, 1.0 - exp(-dt * TURN_SPEED[l.group]))
	l.turn = lerpf(l.turn, angle_difference(before, l.yaw) / maxf(dt, 0.001), 0.3)
	rig.rotation = Vector3(0, l.yaw, 0)
	l.act = maxf(0.0, l.act - dt * 5.0)
	l.hurt = maxf(0.0, l.hurt - dt * 3.0)
	l.spawn_left = a.spawn_t if l.group == "enemy" else maxf(0.0, l.spawn_left - dt)
	var s := {
		"speed": a.speed * UNIT if "speed" in a else 0.0, "walk": a.walk, "turn": l.turn, "state": &"walk", "k": 0.0, "tell": 0.0, "phase": 1, "hp": 1.0,
		"look": 0.0, "spawn": clampf(l.spawn_left / l.spawn_time, 0.0, 1.0), "dead": 0.0, "act": l.act, "slow": false, "champ": l.champ,
	}
	match l.group:
		"queen":
			_queen_pose(s, l, a, run, dt)
		"worker":
			s.atk = a.atk
			s.regrow = a.regrow > 0.0
			s.act = clampf(a.bite / 0.12, 0.0, 1.0)
			s.look = _look(l, run.target.pos) if a.atk and run.target != null else 0.0
			rig.flash(1.0 if a.inv > 0.0 and fmod(a.inv, 0.2) > 0.1 else 0.0)
		"familiar":
			if a.cd > l.reload + 0.05:   # just reloaded: it has fired
				l.act = 1.0
				s.act = 1.0
			l.reload = a.cd
		"enemy":
			_enemy_pose(s, l, a, run, dt, alpha)
	rig.pose(s, dt)
	l.last = s
	_place_shadow(l, 1.0 - s.spawn)


func _queen_pose(s: Dictionary, l: Live, q, run, dt: float) -> void:
	if l.dead > 0.0:
		l.dead = minf(1.0, l.dead + dt / l.rig.death_time)
		s.dead = l.dead
	s.dash = q.dash_t > 0.0
	s.hurt = l.hurt
	s.win = run.won
	s.crumb = run.char_id == "moissonneuse"
	s.hp = float(q.hp) / maxf(1.0, q.max_hp)
	s.look = _look(l, run.target.pos) if run.target != null else 0.0
	l.rig.flash(0.85 if q.inv > 0.0 and l.dead == 0.0 and q.dash_t <= 0.0 and fmod(q.inv, 0.16) > 0.08 else 0.0, Pal.BLOOD if l.hurt > 0.6 else Color.WHITE)
	l.rig.tint(Color(0.86, 0.62, 1.12) if "venin" in run.transforms else Color.WHITE)


func _enemy_pose(s: Dictionary, l: Live, e, run, dt: float, alpha: float) -> void:
	s.state = e.state
	s.k = clampf(e.state_t / e.state_d, 0.0, 1.0) if e.state_d > 0.0 else 0.0
	s.tell = e.tell
	s.phase = e.phase
	s.hp = e.hp / maxf(0.001, e.max_hp)
	s.slow = e.slow_t > 0.0
	s.look = _look(l, run.queen.pos)
	if e.kind == "centi":
		var segs: Array = []
		for i in l.rings.size():
			var was: Array = l.rings_prev[i] if i < l.rings_prev.size() else l.rings[i]
			segs.append([_world((was[0] as Vector2).lerp(l.rings[i][0], alpha)), -lerp_angle(was[1], l.rings[i][1], alpha) - PI / 2.0])
		s.segs = segs
	if e.boss:
		l.glint = maxf(0.0, l.glint - dt / BOSS_FLASH_TIME)
		if e.flash > 0.0 and l.glint == 0.0:
			l.glint = 1.0
		l.rig.flash(l.glint * BOSS_FLASH, Pal.CREAM)
	else:
		l.rig.flash(clampf(e.flash / 0.08, 0.0, 1.0) * 0.9)
	var tone := Color.WHITE
	if e.corrode_t > 0.0:
		tone = Color(0.75, 1.2, 0.6)
	elif e.slow_t > 0.0:
		tone = Color(0.72, 0.86, 1.15)
	elif l.champ:
		tone = Color(1.35, 1.02, 0.55)
	l.rig.tint(tone)


func _look(l: Live, at: Vector2) -> float:
	var d := at - l.cur
	if d.length_squared() < 1.0:
		return 0.0
	return angle_difference(l.yaw, -d.angle() - PI / 2.0)


func _place_shadow(l: Live, strength: float) -> void:
	if l.shadow == null:
		return
	var size: Vector2 = l.rig.shadow * l.rig.scale.x
	l.shadow.position = Vector3(l.rig.position.x, 0.045, l.rig.position.z)
	l.shadow.rotation.y = l.rig.rotation.y
	l.shadow.scale = Vector3(size.x, 1.0, size.y)
	l.shadow.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.6 * strength))


func _fade(l: Live, dt: float) -> bool:
	l.dead += dt / l.rig.death_time
	var s := l.last
	if s.is_empty():
		return false
	s.dead = minf(1.0, l.dead)
	s.speed = 0.0
	s.act = 0.0
	s.tell = 0.0
	l.rig.flash(maxf(0.0, 0.9 - l.dead * 5.0))
	l.rig.pose(s, dt)
	var gone := smoothstep(0.66, 1.0, l.dead)
	l.rig.dissolve(gone)
	_place_shadow(l, 1.0 - gone)
	return l.dead < 1.0
