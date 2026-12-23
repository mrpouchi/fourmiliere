extends "res://tools/shots/ui_base.gd"
## Presses keys, clicks and touches on the screens and on the thumb controls, and checks what they
## ask for. Prints one line per failure and "saved drive" at the end.

const Run := preload("res://src/sim/run.gd")
const RunInput := preload("res://src/sim/run_input.gd")
const Screens := preload("res://src/ui/screens.gd")
const Touch := preload("res://src/ui/touch.gd")
const Content := preload("res://src/sim/content.gd")


class FakeSave:
	var muted := false
	var unlocked := {"split": true}


var screens: Screens
var heard: Array = []


func fill() -> void:
	screens = Screens.new()
	screens.size = layer.size
	layer.add_child(screens)
	screens.setup(icons, FakeSave.new())
	for s: String in ["choose", "resume", "again", "quit_run", "quit_game", "mute"]:
		screens.connect(s, func() -> void: heard.append(s))
	screens.browse.connect(func(i: int) -> void: heard.append("browse%d" % i))
	screens.start.connect(func(id: String) -> void: heard.append("start " + id))
	_drive.call_deferred()


func _drive() -> void:
	screens.show_title()
	_key(KEY_ENTER)
	_expect("title enter", ["choose"])
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	_expect("title help opens", [])
	_check("help visible", screens._help.visible)
	_key(KEY_ESCAPE)
	_check("help closed", not screens._help.visible)
	_click("mute")
	_click("quit")
	_expect("title clicks", ["mute", "quit_game"])
	screens.show_choose(Content.CHAR_IDS, 0)
	_key(KEY_RIGHT)
	_key(KEY_A)
	_key(KEY_LEFT)
	_click("ant2")
	_key(KEY_ENTER)
	_expect("choose", ["browse1", "browse0", "browse6", "browse2", "start legionnaire"])
	_key(KEY_ESCAPE)
	_expect("choose back", ["quit_run"])
	var run := Run.new("reine", 3, {}, Callable())
	run.items.assign(["wings", "sucre", "mue"])
	screens.show_pause(run)
	_key(KEY_RIGHT)
	_check("pause reaches the items", screens._page.focus.begins_with("item"))
	_key(KEY_LEFT)
	_click("leave")
	_expect("leave asks first", [])
	_click("leave")
	_key(KEY_P)
	_expect("pause", ["quit_run", "resume"])
	screens.show_results(run, false)
	_key(KEY_ENTER)
	_expect("results are guarded", [])
	screens._page.age = 1.0
	_key(KEY_R)
	_key(KEY_ENTER)
	_expect("results", ["again", "choose"])
	screens.hide_all()
	_key(KEY_ENTER)
	_expect("hidden", [])
	_thumbs(run)
	print("saved drive")


func _thumbs(run: Run) -> void:
	var touch := Touch.new()
	touch.size = layer.size
	layer.add_child(touch)
	touch.setup(icons)
	touch.watch(run)
	var input := RunInput.new()
	_finger(touch, 0, Vector2(200, 400), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(300, 400)
	touch._unhandled_input(drag)
	_finger(touch, 1, Vector2(800, 300), true)
	_finger(touch, 2, touch._buttons()[0][1], true)
	touch.read(input)
	_check("thumbs", touch.active and input.move.is_equal_approx(Vector2.RIGHT) and input.aim and input.clicked and input.dash and not input.lay and touch.aim_point() == Vector2(800, 300))
	input.clear_presses()
	input.aim = false
	input.move = Vector2.ZERO
	_finger(touch, 0, Vector2(300, 400), false)
	_finger(touch, 1, Vector2(800, 300), false)
	touch.read(input)
	_check("released", input.move == Vector2.ZERO and not input.aim and not input.clicked and not input.dash)
	Touch._used = false


func _finger(touch: Touch, index: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = at
	ev.pressed = down
	touch._unhandled_input(ev)


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	screens._unhandled_input(ev)


func _click(id: String) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = screens._page.rect_of(id).get_center()
	ev.pressed = true
	screens._unhandled_input(ev)


func _expect(name: String, wanted: Array) -> void:
	_check("%s: %s" % [name, heard], heard == wanted)
	heard = []


func _check(name: String, ok: bool) -> void:
	if not ok:
		printerr("ERROR: failed: ", name)
