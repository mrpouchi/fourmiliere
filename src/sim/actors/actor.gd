extends RefCounted
## Anything that stands in a room: a place, a facing and a stride.

var id := 0                   # unique in the run
var pos := Vector2.ZERO
var dir := -PI / 2            # facing angle, 0 = +x, PI/2 = toward the camera
var walk := 0.0               # stride phase, radians
var speed := 0.0              # units per second over the last step
