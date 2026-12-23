extends "res://src/sim/actors/actor.gd"
## One ant of the swarm: soldier, kamikaze, nurse, carrier or honeypot.

var kind := "soldier"
var hp := 2.0
var inv := 0.0
var cd := 0.0                 # seconds before the next bite
var bite := 0.0               # above 0 just after a bite
var atk := false              # going for the target
var regrow := 0.0             # a kamikaze that blew up is away for this long
var heal := 0.0               # a nurse's care so far
var dead := false
var temp := false             # called by an active item, leaves with the room


## True while this ant can be seen, hit and hunted.
func present() -> bool:
	return not dead and regrow <= 0.0
