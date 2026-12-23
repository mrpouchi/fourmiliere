extends "res://src/sim/actors/actor.gd"
## What every enemy, boss and cracked wall has in common: a body, a state and marks left by acid.
## Behaviour is added by src/sim/foes/foe.gd.

var kind := ""
var name := ""
var r := 5.0
var hp := 1.0
var max_hp := 1.0
var state: StringName = &"walk"
var state_t := 0.0            # seconds spent in the state
var state_d := 0.0            # seconds planned for it, 0 when it has no set end
var tell := 0.0               # how close the next attack is, 0 = none in sight, 1 = now
var phase := 1
var flash := 0.0
var slow_t := 0.0
var corrode_t := 0.0
var spawn_t := 0.0            # seconds before it wakes up
var spawn_d := 0.0
var champ := false
var boss := false
var armor := false            # acid does less
var fly := false              # ignores rocks and honey
var under := false            # below ground: cannot touch or be touched
var dead := false
var orbit_ready := 0.0        # run time from which the orbiting drop may hurt it again
var firefly_ready := 0.0      # the same for the firefly


## True when it can be hit and aimed at.
func exposed() -> bool:
	return not dead and not under


## How many parts of the body a circle of radius [param reach] at [param at] touches. One at most
## for most creatures; a body made of several parts is hurt once for each part caught in a blast.
func parts_in(at: Vector2, reach: float) -> int:
	return 1 if pos.distance_to(at) < reach + r else 0


## Distance from [param at] to the centre of the nearest part of the body.
func gap(at: Vector2) -> float:
	return pos.distance_to(at)
