extends RefCounted
## What the player asks for during one step. The caller fills it before every step; the four
## presses are used up by the step, the rest stays until it is written again.

var move := Vector2.ZERO      # direction, length 0..1 (longer counts as 1)
var aim := false              # held: the ant or her swarm attacks what is nearest the cursor
var cursor := Vector2.ZERO    # in room units
var clicked := false          # the aim button went down since the last step
var dash := false
var lay := false
var active := false


## Forgets the one-shot presses.
func clear_presses() -> void:
	clicked = false
	dash = false
	lay = false
	active = false
