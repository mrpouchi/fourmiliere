extends "res://src/sim/actors/enemy.gd"
## The cracked wall that hides a secret room. It can be aimed at and bitten like an enemy.

var done := false             # already broken open
var hit_t := 0.0              # above 0 just after a hit


func _init() -> void:
	kind = "wall"
	state = &"wall"
