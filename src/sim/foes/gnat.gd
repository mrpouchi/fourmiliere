extends "res://src/sim/foes/foe.gd"
## Gnat: comes in threes, weaves toward the nearest ant and only hurts by touch.


func _init() -> void:
	state = &"fly"
	fly = true


func act(w: World, dt: float) -> void:
	var angle := (w.nearest_ant(pos).pos - pos).angle() + sin(w.t * Config.v(&"gnat_sway_speed") + quirk * 3.0) * Config.v(&"gnat_sway")
	run(w, Vector2.from_angle(angle) * Config.v(&"gnat_speed") * pace(w), dt)
