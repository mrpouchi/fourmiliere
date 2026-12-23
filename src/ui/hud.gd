extends Control
## Everything shown over the game while it is played. It reads the run and never changes it.
## Each corner is a piece of src/ui/hud/; this file places them and hands them the news.

const Paint := preload("res://src/ui/paint.gd")
const PIECES := [
	preload("res://src/ui/hud/vitals.gd"), preload("res://src/ui/hud/map.gd"), preload("res://src/ui/hud/belt.gd"),
	preload("res://src/ui/hud/trove.gd"), preload("res://src/ui/hud/foe_bar.gd"), preload("res://src/ui/hud/offer.gd"),
	preload("res://src/ui/hud/banner.gd"),
]

var _pieces: Array = []


## Builds the pieces. [param icons] gives the pictures (src/view/icons.gd).
func setup(icons) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for script: Script in PIECES:
		var piece: Control = script.new()
		piece.icons = icons
		_pieces.append(piece)
		add_child(piece)


## Starts showing [param run], a new run.
func begin(run) -> void:
	for p in _pieces:
		p.begin(run)


## Follows the run; [param dt] is real time, so the interface moves on during a freeze.
func update(_run, dt: float) -> void:
	var area := Paint.safe(self)
	for p in _pieces:
		p.refresh(area, dt)


## Something happened in the run (see "Cues" in design/rebuild64.md).
func cue(what: StringName, _at: Vector2, data: Dictionary) -> void:
	for p in _pieces:
		p.cue(what, data)
