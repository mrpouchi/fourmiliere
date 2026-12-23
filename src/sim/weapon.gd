extends RefCounted
## How the queen fights: spitting, laying silk, the acid storm and the orbiting drop.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Grid := preload("res://src/sim/grid.gd")
const Projectiles := preload("res://src/sim/projectiles.gd")
const Config := World.Config
const Content := World.Content


## Fires whatever is ready. [param still] is true when the queen is not moving: she then turns to
## face her target.
static func tick(w: World, still: bool, dt: float) -> void:
	var q := w.queen
	q.fire_cd = maxf(0.0, q.fire_cd - dt)
	var tgt := w.aimed()
	if tgt != null:
		var angle := (tgt.pos - q.pos).angle()
		if still:
			q.dir = angle
		if q.fire_cd <= 0.0 and w.gifted("acid"):
			_spit(w, angle)
		elif q.fire_cd <= 0.0 and w.gifted("weaver"):
			_lay_silk(w)
	if w.mods.tempest and w.gifted("acid") and not w.enemies.is_empty():
		_tempest(w, dt)
	if w.mods.orbit:
		_orbit(w)


## The entry of Content.GUNS that says how the ant [param char_id] spits.
static func gun_of(char_id: String) -> Dictionary:
	return Content.GUNS.get(char_id, Content.GUNS[""])


## Damage of one jet, [param amber] for the every-fourth one of the amber tear.
static func jet_damage(w: World, gun: Dictionary, amber: bool) -> float:
	var amount: float = (Config.v(gun.damage) + w.mods.flat) * w.mods.dmg_mul
	if w.rage_t > 0.0:
		amount *= Config.v(&"rage_damage")
	if amber:
		amount *= Config.v(&"item_ambre_damage")
	return amount


## Directions of the jets of one spit, relative to the target.
static func jet_angles(w: World, gun: Dictionary) -> Array[float]:
	var spread := Config.v(gun.spread) if gun.has("spread") else 0.0
	var out := fan(Config.n(gun.pellets) if gun.has("pellets") else 1, spread)
	if w.mods.split:
		var side := spread + Config.v(&"item_split_beyond") if gun.get("wide", false) else Config.v(&"item_split_angle")
		out.append(-side)
		out.append(side)
	if w.mods.back:
		out.append(PI)
	return out


## [param count] angles evenly spread from -[param spread] to +[param spread].
static func fan(count: int, spread: float) -> Array[float]:
	if count <= 1:
		return [0.0]
	var out: Array[float] = []
	for i in count:
		out.append(-spread + 2.0 * spread * i / (count - 1))
	return out


static func _spit(w: World, angle: float) -> void:
	var q := w.queen
	var gun := gun_of(w.char_id)
	q.fire_cd = Config.v(gun.interval) * w.mods.rate_mul * (Config.v(&"rage_interval") if w.rage_t > 0.0 else 1.0)
	w.volley += 1
	var amber: bool = w.mods.amber and w.volley % Config.n(&"item_ambre_every") == 0
	var jet := {
		"dmg": jet_damage(w, gun, amber), "life": Config.v(gun.life) * w.mods.range_mul,
		"speed": Config.v(&"acid_speed") * w.mods.range_speed * (Config.v(gun.speed) if gun.has("speed") else 1.0),
		"bounce": w.mods.bounce, "pierce": w.mods.pierce + (Config.n(gun.pierce) if gun.has("pierce") else 0),
		"kind": gun.get("kind", ""), "big": gun.get("big", false) or amber or w.mods.dmg_mul > 1.0, "amber": amber,
	}
	var gap := Config.v(&"item_double_gap")
	for off in jet_angles(w, gun):
		var way := Vector2.from_angle(angle + off)
		var mouth := q.pos + way * Config.v(&"acid_muzzle")
		if w.mods.double:
			Projectiles.spit(w, mouth - way.orthogonal() * gap, angle + off, jet)
			Projectiles.spit(w, mouth + way.orthogonal() * gap, angle + off, jet)
		else:
			Projectiles.spit(w, mouth, angle + off, jet)
	w.say(&"spit", q.pos + Vector2.from_angle(angle) * Config.v(&"acid_muzzle"), {"dir": angle, "kind": jet.kind, "big": jet.big})


static func _lay_silk(w: World) -> void:
	w.queen.fire_cd = Config.v(&"silk_interval") * w.mods.rate_mul
	var at := Grid.inside(w.input.cursor, Config.v(&"silk_edge"))
	var life := Config.v(&"silk_life")
	w.silk.append({"id": w.new_id(), "pos": at, "r": Config.v(&"silk_radius"), "life": life, "dur": life})
	if w.silk.size() > Config.n(&"silk_max"):
		w.silk.pop_front()
	w.say(&"lay", at)


static func _tempest(w: World, dt: float) -> void:
	w.tempest_t += dt
	if w.tempest_t <= Config.v(&"item_tempete_every"):
		return
	w.tempest_t = 0.0
	var count := Config.n(&"item_tempete_drops")
	var drop := {"dmg": Config.v(&"acid_damage") * w.mods.dmg_mul, "life": Config.v(&"item_tempete_life"), "speed": Config.v(&"item_tempete_speed")}
	for i in count:
		Projectiles.spit(w, w.queen.pos, i * TAU / count, drop)
	w.say(&"spit", w.queen.pos, {"dir": w.queen.dir, "kind": "", "big": false})


## Where the orbiting drop is now.
static func orbit_at(w: World) -> Vector2:
	return w.queen.pos + Vector2.from_angle(w.t * Config.v(&"item_orbit_speed")) * Config.v(&"item_orbit_distance")


static func _orbit(w: World) -> void:
	var at := orbit_at(w)
	for e in w.enemies:
		if e.exposed() and e.orbit_ready <= w.t and e.parts_in(at, Config.v(&"item_orbit_reach")) > 0:
			e.orbit_ready = w.t + Config.v(&"item_orbit_every")
			Damage.hurt_enemy(w, e, Config.v(&"orbit_damage"), &"orbit")
			w.say(&"acid", at, {"kind": "", "big": false})
	for i in range(w.eshots.size() - 1, -1, -1):
		if w.eshots[i].pos.distance_to(at) < Config.v(&"item_orbit_block"):
			w.eshots.remove_at(i)
			w.say(&"acid", at, {"kind": "", "big": false})
