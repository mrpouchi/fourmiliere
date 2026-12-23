extends Node3D
## Effects of the game: projectiles, marks on the ground, one-shot effects and their lights. Reads the
## state of a run every frame and answers its cues. Contract: design/rebuild64.md. What effects are
## made of is data, in fx/recipes.gd; the parts that draw are in fx/.

const Pal := preload("res://src/kit/pal.gd")
const Recipes := preload("res://src/view/fx/recipes.gd")
const Shapes := preload("res://src/view/fx/shapes.gd")
const Burst := preload("res://src/view/fx/burst.gd")
const Particles := preload("res://src/view/fx/particles.gd")
const Ground := preload("res://src/view/fx/ground.gd")
const Warnings := preload("res://src/view/fx/warnings.gd")
const Shots := preload("res://src/view/fx/shots.gd")
const Aura := preload("res://src/view/fx/aura.gd")

const UNIT := 1.0 / 16.0
const MOST_LIGHTS := 14
const SHOT_LIGHTS := 7
const FLYERS := {"wasp": 0.85, "gnat": 0.8, "wqueen": 1.1}
## Height at which a creature is hit.
const CHEST := 0.38
const DOORS := {"n": Vector2(136, 2), "s": Vector2(136, 142), "w": Vector2(2, 72), "e": Vector2(270, 72)}


## An effect that starts later.
class Later:
	var name := ""
	var at := Vector3.ZERO
	var dir := 0.0
	var paint: Array = []
	var size := 1.0
	var share := 1.0
	var wait := 0.0


## A light that flashes and goes.
class Flash:
	var at := Vector3.ZERO
	var radius := 1.0
	var energy := 1.0
	var t := 0.0
	var time := 1.0
	var col := Color.WHITE


var pieces: Particles
var ground: Ground
var warnings := Warnings.new()
var shots: Shots
var aura: Aura

var _run = null
var _room = null
var _later: Array[Later] = []
var _flashes: Array[Flash] = []
var _earth: Array = [Pal.BARK_LIGHT, Pal.BARK, Pal.SLATE]
var _lamp := Pal.TEAL
var _queen := Vector3.ZERO     # as drawn, between two steps
var _before := Vector2.ZERO
var _now := Vector2.ZERO
var _seen_t := -1.0
var _dash_dust := 0.0


func _init() -> void:
	ground = Ground.new()
	aura = Aura.new()
	shots = Shots.new()
	pieces = Particles.new()
	for n: Node3D in [ground, aura, shots, pieces]:
		add_child(n)
	shots.gone.connect(_shot_gone)


## Removes everything at once: new room, new run.
func clear() -> void:
	_later.clear()
	_flashes.clear()
	pieces.clear()
	ground.clear()
	warnings.clear()
	shots.clear()
	aura.clear()
	_seen_t = -1.0


## Draws one frame of [param run], [param alpha] of the way between its last two steps.
func update(run, dt: float, alpha: float) -> void:
	_run = run
	if run.room != _room:
		_enter(run)
	_track_queen(run, alpha)
	for i in range(_later.size() - 1, -1, -1):
		var l := _later[i]
		l.wait -= dt
		if l.wait <= 0.0:
			_later.remove_at(i)
			play(l.name, l.at, l.dir, l.paint, l.size, l.share)
	for i in range(_flashes.size() - 1, -1, -1):
		_flashes[i].t += dt
		if _flashes[i].t >= _flashes[i].time:
			_flashes.remove_at(i)
	_trail_dash(run, dt)
	ground.begin(run, dt)
	warnings.update(run, dt, ground)
	aura.update(run, dt, _queen, _earth, ground, pieces)
	shots.update(run, dt, alpha, pieces)
	ground.finish()
	pieces.update(dt)


func _enter(run) -> void:
	_room = run.room
	var look: Dictionary = Pal.FLOORS[run.room.floor_n]
	_earth = [(look.floor[2] as Color).lightened(0.22), look.floor[2], look.rock[2]]
	_lamp = (look.lamp as Color).lerp(Pal.UI, 0.35)


func _track_queen(run, alpha: float) -> void:
	if run.t != _seen_t:
		_before = _now if _seen_t >= 0.0 else run.queen.pos
		_now = run.queen.pos
		_seen_t = run.t
		if _before.distance_squared_to(_now) > 900.0:
			_before = _now
	var p := _before.lerp(_now, alpha)
	_queen = Vector3(p.x * UNIT, 0.0, p.y * UNIT)


func _trail_dash(run, dt: float) -> void:
	if run.queen.dash_t <= 0.0:
		return
	_dash_dust += dt
	if _dash_dust > 0.035:
		_dash_dust = 0.0
		pieces.shed(Shapes.PUFF, _queen + Vector3(0, 0.12, 0), Vector3(0, 0.5, 0), _earth[0], Color(_earth[0], 0.0), 0.62, 0.36, 0.0, Burst.TUMBLE, Burst.CLOUD)


# ---- Effects ------------------------------------------------------------------------------
## Plays the effect [param name] of recipes.gd at [param at]. [param dir] is a simulation angle,
## [param paint] the colours it asks for, [param size] its scale, [param share] how much of it (0..1).
func play(name: String, at: Vector3, dir := 0.0, paint: Array = [], size := 1.0, share := 1.0) -> void:
	for b: Burst in Recipes.bursts(name):
		pieces.burst(b, at, dir, paint, size, share if b.n > 2 else 1.0)
	var spec: Dictionary = Recipes.ALL[name]
	for s: Array in spec.get("signs", []):
		ground.ring(s[0], at, s[1] * size, s[2] * size, s[3], s[4], s[5] * size, Color(_ink(s[6], paint), s[7]))
	for s: Array in spec.get("stains", []):
		ground.stain(s[0], at, s[1] * size, s[2], s[3], _ink(s[4], paint))
	for s: Array in spec.get("lights", []):
		_flash(at, s[0] * maxf(1.0, sqrt(size)), s[1], s[2], s[3], _ink(s[4], paint))


## The same, [param wait] seconds from now.
func play_later(wait: float, name: String, at: Vector3, dir := 0.0, paint: Array = [], size := 1.0, share := 1.0) -> void:
	var l := Later.new()
	l.name = name
	l.at = at
	l.dir = dir
	l.paint = paint
	l.size = size
	l.share = share
	l.wait = wait
	_later.append(l)


static func _ink(c: Variant, paint: Array) -> Color:
	if c is Color:
		return c
	return paint[mini(c, paint.size() - 1)] if not paint.is_empty() else Color.WHITE


func _flash(at: Vector3, radius: float, energy: float, wait: float, time: float, col: Color) -> void:
	var f := Flash.new()
	f.at = Vector3(at.x, 0.8, at.z)
	f.radius = radius
	f.energy = energy
	f.t = -wait
	f.time = time
	f.col = col
	_flashes.append(f)


# ---- Cues ---------------------------------------------------------------------------------
## Answers a moment of the run. The contract lists the names and their data.
func cue(cue_name: StringName, at: Vector2, data: Dictionary) -> void:
	var low := Vector3(at.x * UNIT, 0.0, at.y * UNIT)
	var mid := low + Vector3(0, CHEST, 0)
	match cue_name:
		&"spit":
			_spit(mid, data)
		&"acid":
			var fire: bool = data.kind == "fire"
			play("acid_fire" if fire else "acid", mid, 0.0, _acid(), 1.5 if data.big else 1.0)
		&"hit":
			var shell := _body(data.kind)
			# paler than the creature, or the chips would vanish in front of it
			play("hit", mid + Vector3(0, _lift(data.kind), 0), 0.0, [(shell[0] as Color).lerp(Pal.CREAM, 0.45), shell[1]])
		&"kill":
			_kill(low, data)
		&"hurt":
			play("hurt", mid, 0.0, [Pal.JADE])
		&"worker_hurt":
			play("worker_hurt", mid, 0.0, [Pal.WHEAT])
		&"worker_died":
			play("worker_died", mid, 0.0, [Pal.WHEAT, _earth[0]])
		&"death":
			play("death", mid, 0.0, [Pal.JADE])
		&"boom":
			var r: float = data.radius * UNIT
			play("boom", low + Vector3(0, 0.25, 0), 0.0, [Color.BLACK], r, clampf(0.35 + r * 0.45, 0.4, 1.6))
		&"slam":
			play("slam", low, 0.0, _earth)
		&"dash":
			play("dash", low, data.dir + PI, _earth)
		&"step_dust":
			play("dust", low, 0.0, _earth)
		&"leap":
			play("dust", low, 0.0, _earth, 1.2)
		&"land":
			play("land", low, 0.0, _earth, 1.6 if data.get("kind", "") == "mantis" else 1.0)
		&"roll_bounce":
			play("bounce", low, 0.0, _earth)
		&"burrow", &"emerge":
			play(cue_name, low, 0.0, _earth)
		&"wall":
			play("wall", low, (Vector2(136, 72) - at).angle(), _earth)
		&"secret":
			play("secret", low, (Vector2(136, 72) - at).angle(), _earth)
		&"door_close":
			play("door", low, 0.0, _earth)
		&"door_open":
			_open_doors(low)
		&"fall", &"floor":
			play("land", low, 0.0, _earth, 1.7)
		&"lay":
			play("lay", low, 0.0, _earth)
		&"hatch", &"heal", &"gold", &"active", &"shield", &"shield_end", &"rage", &"web":
			play(cue_name, _on_queen(cue_name, low))
		&"chest":
			play("chest", low, 0.0, [_earth[0], _earth[1]])
		&"buy":
			play("buy", low)
		&"item":
			var tone: Color = Pal.RARITY[data.rarity]
			play("item", _queen_now(low), 0.0, [tone, tone.lerp(Color.WHITE, 0.55)], 1.0 + 0.08 * data.rarity)
		&"unlock":
			play("spark", mid + Vector3(0, 0.3, 0), 0.0, [Pal.TEAL])
		&"spores":
			play("spores", low + Vector3(0, 0.25, 0))
		&"honeyrain":
			_rain()
		&"glue":
			play("glue", mid, data.dir, [Pal.VENOM if data.get("kind", "glue") == "venom" else Pal.AMBER])
		&"click":
			play("click", low, 0.0, [Warnings.LOCK if data.ok else Pal.UI_DIM])
		&"room_clear":
			play("room_clear", low, 0.0, [_lamp])
		&"wave":
			play("challenge", low)
		&"transform":
			_transform(low, data.family)
		&"boss":
			play("boss", low, 0.0, _earth)
		&"boss_down":
			_boss_down(low, data.kind)


func _spit(at: Vector3, data: Dictionary) -> void:
	if data.kind == "fire":
		play("spit_fire", at, data.dir)
	else:
		play("spit", at, data.dir, _acid(), 1.35 if data.big else 1.0)


## Colours of our acid: violet once the queen is venomous or her acid gnaws.
func _acid() -> Array:
	if _run != null and (_run.mods.get("venom", false) or _run.mods.get("corrode", false)):
		return [Shots.VIOLET, Color(0.82, 0.52, 1.0, 0.7)]
	return [Pal.ACID, Color(0.72, 0.96, 0.23, 0.7)]


static func _body(kind: String) -> Array:
	return Recipes.BODY.get(kind, [Pal.SLATE, Pal.SLATE_DARK, Pal.AMBER])


static func _lift(kind: String) -> float:
	return FLYERS.get(kind, CHEST) - CHEST


func _kill(low: Vector3, data: Dictionary) -> void:
	if data.boss:
		return  # boss_down stages it
	var paint := _body(data.kind).duplicate()
	paint.append(_earth[0])
	play("kill", low + Vector3(0, FLYERS.get(data.kind, CHEST), 0), 0.0, paint, 1.35 if data.champ else 0.75 if data.kind == "gnat" else 1.0)
	if data.champ:
		play("gold", low)


func _queen_now(or_at: Vector3) -> Vector3:
	return _queen if _run != null else or_at


func _on_queen(cue_name: StringName, low: Vector3) -> Vector3:
	return low if cue_name == &"hatch" or cue_name == &"web" else _queen_now(low) + Vector3(0, 0.1, 0)


## The rules name one door; dust falls from all those of the room.
func _open_doors(low: Vector3) -> void:
	if _run == null:
		play("door", low, 0.0, _earth)
		return
	for side: String in _run.room.doors:
		var at: Vector2 = DOORS[side] * UNIT
		play("door", Vector3(at.x, 0, at.y), 0.0, _earth)


## Golden drops over the whole room, never all at once.
func _rain() -> void:
	for i in 44:
		var column := i % 11
		@warning_ignore("integer_division")
		var row := i / 11
		var at := Vector3(1.0 + column * 1.5 + 0.5 * (row % 2) + pieces.rng.randf_range(-0.75, 0.75), 0.0, 1.2 + row * 2.1 + pieces.rng.randf_range(-1.0, 1.0))
		play_later(fposmod(i * 0.618, 1.0) * 0.9, "honey", at)
	_flash(Vector3(5.0, 0, 4.5), 8.0, 0.8, 0.3, 1.8, Pal.AMBER)
	_flash(Vector3(12.0, 0, 4.5), 8.0, 0.8, 0.3, 1.8, Pal.AMBER)


## The ant changes: light rushes in, bursts, and leaves the mark of her new family.
func _transform(low: Vector3, family: String) -> void:
	var paint: Array = Recipes.FAMILY[family]
	play("transform_in", low + Vector3(0, 0.3, 0), 0.0, paint)
	play_later(0.4, "transform_out", low + Vector3(0, 0.3, 0), 0.0, paint)
	play_later(0.42, "family_" + family, low + Vector3(0, 0.3, 0), 0.0, paint)


## A boss comes apart in five blows, then all at once.
func _boss_down(low: Vector3, kind: String) -> void:
	var paint := _body(kind)
	var high: float = 0.5 + _lift(kind)
	for i in 5:
		var a := i * 2.4
		var off := Vector3(cos(a), 0, sin(a)) * (0.5 + 0.12 * i)
		play_later(i * 0.13, "boss_pop", low + off + Vector3(0, high, 0), a, paint)
	play_later(0.72, "boss_down", low + Vector3(0, high * 0.5, 0), 0.0, paint)


func _shot_gone(at: Vector2, venom: bool) -> void:
	play("glue_end", Vector3(at.x * UNIT, CHEST, at.y * UNIT), 0.0, [Pal.VENOM if venom else Pal.AMBER])


# ---- Lights -------------------------------------------------------------------------------
## Moving lights of the frame, brightest first: [position, radius, colour, energy], 14 at most.
func lights() -> Array:
	var out: Array = []
	for f in _flashes:
		if f.t >= 0.0:
			var k := f.t / f.time
			out.append([f.at, f.radius, f.col, f.energy * minf(1.0, 0.4 + k * 8.0) * (1.0 - k) * (1.0 - k * 0.5)])
	if _run != null:
		aura.light(_run, _queen, out)
		shots.light(_run, out, clampi(MOST_LIGHTS - out.size(), 0, SHOT_LIGHTS))
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] * a[3] > b[1] * b[3])
	if out.size() > MOST_LIGHTS:
		out.resize(MOST_LIGHTS)
	return out
