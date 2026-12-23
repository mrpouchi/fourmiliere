extends Control
## The screens around a run: title, choice of an ant, pause, results. Each is a page of
## src/ui/screens/; this file opens one at a time and passes on what the player asks.

signal choose
signal browse(index: int)
signal start(char_id: String)
signal resume
signal again
signal quit_run
signal quit_game
signal mute
signal sound(name: StringName)

const Title := preload("res://src/ui/screens/title.gd")
const Choose := preload("res://src/ui/screens/choose.gd")
const Pause := preload("res://src/ui/screens/pause.gd")
const Results := preload("res://src/ui/screens/results.gd")
const Help := preload("res://src/ui/screens/help.gd")
const Page := preload("res://src/ui/screens/page.gd")
const Touch := preload("res://src/ui/touch.gd")

const LEAVE := 0.1            # seconds for the old page to go

var _title := Title.new()
var _choose := Choose.new()
var _pause := Pause.new()
var _results := Results.new()
var _help := Help.new()
var _page: Page
var _leaving: Tween


## Builds the pages. [param icons] gives the pictures, [param save] what the player has unlocked
## and whether the game is muted.
func setup(icons, save) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for p: Page in [_title, _choose, _pause, _results, _help]:
		p.icons = icons
		p.save = save
		p.asked.connect(_on_asked)
		p.sound.connect(func(what: StringName) -> void: sound.emit(what))
		add_child(p)


func show_title() -> void:
	_turn_to(_title)
	_title.open("play")


## [param ids] are the ants, [param index] the one shown first.
func show_choose(ids: Array, index: int) -> void:
	_choose.ids = ids
	_choose.index = index
	_turn_to(_choose)
	_choose.open("go")


func show_pause(run) -> void:
	_turn_to(_pause)
	_pause.open_on(run)


func show_results(run, won: bool) -> void:
	_turn_to(_results)
	_results.open_on(run, won)


func hide_all() -> void:
	_turn_to(null)


func _turn_to(next: Page) -> void:
	_help.visible = false
	var old := _page
	_page = next
	if _leaving != null and _leaving.is_running():
		_leaving.custom_step(LEAVE)      # a page asked for again must not be hidden by its own exit
	if old == null or old == next:
		return
	_leaving = create_tween()
	_leaving.tween_property(old, "modulate:a", 0.0, LEAVE)
	_leaving.tween_callback(old.hide)


func _on_asked(what: StringName, arg: Variant) -> void:
	match what:
		&"help":
			sound.emit(&"confirm")
			_help.open("close")
		&"help_done":
			_help.visible = false
		&"browse", &"start":
			emit_signal(what, arg)
		_:
			emit_signal(what)


func _unhandled_input(ev: InputEvent) -> void:
	if _page == null:
		return
	Touch.notice(ev)
	var page: Page = _help if _help.visible else _page
	if page.handle(ev):
		get_viewport().set_input_as_handled()
