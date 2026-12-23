extends "res://src/sim/foes/boss.gd"
## Rhinoceros beetle: turns to face the queen, charges until it meets a wall, and stays stunned.
## The crash shakes the ground; below half its life it also throws glue all around.


func moves() -> Dictionary:
	return {&"aim": [&"charge"], &"charge": [&"stun"], &"stun": [&"aim"]}


func born(w: World) -> void:
	super(w)
	state = &"aim"
	state_d = Config.v(&"rhino_first_charge")


func act(w: World, dt: float) -> void:
	match state:
		&"aim":
			turn_to(aim_at_queen(w), Config.v(&"rhino_turn") * dt)
			if done():
				go(&"charge")
		&"charge":
			var fast := by_phase(&"rhino_speed", &"rhino_speed2") * pace(w)
			walk += fast * dt / Config.v(&"foe_stride")
			if Grid.slide(w.room, self, Vector2.from_angle(dir) * fast * dt, r):
				_crash(w)
		&"stun":
			if done():
				go(&"aim", by_phase(&"rhino_aim_time", &"rhino_aim_time2"))


func _crash(w: World) -> void:
	go(&"stun", Config.v(&"rhino_stun_time"))
	Projectiles.slam(w, pos, Config.v(&"rhino_wave"), &"shake_rhino")
	if phase > 1:
		Projectiles.throw_ring(w, pos, 0.0, Config.n(&"rhino_jets"), Config.v(&"rhino_jet_speed"), "glue")


func warn() -> float:
	return near(state_d - state_t, Config.v(&"rhino_tell")) if state == &"aim" else 0.0
