extends Control
## One corner of the HUD. It draws only when what it shows has changed or is moving: subclasses
## fill [method _mark] with what they show and [method _stir] with their movements.

const Paint := preload("res://src/ui/paint.gd")
const Pal := preload("res://src/kit/pal.gd")
const Content := preload("res://src/sim/content.gd")
const Touch := preload("res://src/ui/touch.gd")

var icons
var run
var safe := Rect2()
var t := 0.0

var _last: Array = []
var _fresh := true
var _moved := false           # it was moving at the last frame


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(PRESET_FULL_RECT)


## A new run: forget what the last one left on screen.
func begin(new_run) -> void:
	run = new_run
	t = 0.0
	_last = []
	_fresh = true


## Reads the run and redraws if needed. [param area] is the part of the screen free to use.
func refresh(area: Rect2, dt: float) -> void:
	t += dt
	var moved := _stir(dt)
	var now := _mark()
	now.append(area)
	if moved or _moved or _fresh or now != _last:      # one more drawing when it stops, or a ghost stays
		_moved = moved
		_last = now
		_fresh = false
		safe = area
		queue_redraw()


## What the piece shows; a change asks for a new drawing.
func _mark() -> Array:
	return []


## Advances the movements of the piece; true while something moves.
func _stir(_dt: float) -> bool:
	return false


## Something happened in the run (see "Cues" in design/rebuild64.md).
func cue(_name: StringName, _data: Dictionary) -> void:
	pass
