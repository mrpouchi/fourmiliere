extends Node
## Fourmilière. Boots the game, owns the current screen, turns devices into simulation input, runs
## the fixed 60 Hz step and hands every cue to picture, interface and sound.
## Design: design/game-brief.md; structure: design/rebuild64.md.

const Cfg := preload("res://src/sim/config.gd")
const Content := preload("res://src/sim/content.gd")
const Run := preload("res://src/sim/run.gd")
const Stage := preload("res://src/view/stage.gd")
const Icons := preload("res://src/view/icons.gd")
const Hud := preload("res://src/ui/hud.gd")
const Screens := preload("res://src/ui/screens.gd")
const Touch := preload("res://src/ui/touch.gd")
const GameAudio := preload("res://src/audio/audio.gd")
const Save := preload("res://src/save.gd")

const STEP := 1.0 / 60.0
const MAX_FRAME := 0.1
const RESULTS_DELAY := 0.35

enum Mode { BOOT, TITLE, CHOOSE, PLAY, PAUSE, RESULTS }

var mode := Mode.BOOT
var run: Run
var save: Save
var stage: Stage
var icons: Icons
var hud: Hud
var screens: Screens
var touch: Touch
var audio: GameAudio
var save_path := ""                # tools play on another file than the player's
var char_index := 0
var autopilot: Callable            # set by tools to play by itself: f(run, input)

var _acc := 0.0
var _freeze := 0.0                 # real seconds during which the simulation holds its breath
var _slow := 0.0                   # real seconds of slow motion left
var _pressed := {}                 # one-shot presses since the last step
var _mouse_aim := false
var _end := -1.0


func _ready() -> void:
	Cfg.load_config()
	save = Save.new()
	if save_path != "":
		save.path = save_path
	save.load_file()
	char_index = maxi(0, Content.CHAR_IDS.find(save.last_char))
	stage = Stage.new()
	add_child(stage)
	icons = Icons.new()
	add_child(icons)
	audio = GameAudio.new()
	add_child(audio)
	audio.setup()
	audio.set_muted(save.muted)
	await icons.bake()
	_build_interface()
	_title()


func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	screens = Screens.new()
	touch = Touch.new()
	for c: Control in [hud, touch, screens]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(c)
	hud.setup(icons)
	screens.setup(icons, save)
	touch.setup(icons)
	screens.start.connect(_start)
	screens.browse.connect(_browse)
	screens.choose.connect(_choose)
	screens.resume.connect(_resume)
	screens.again.connect(func() -> void: _start(Content.CHAR_IDS[char_index]))
	screens.quit_run.connect(_title)
	screens.mute.connect(_toggle_mute)
	screens.quit_game.connect(func() -> void: get_tree().quit())
	screens.sound.connect(audio.ui)


# ---- Screens ------------------------------------------------------------------------------
func _title() -> void:
	mode = Mode.TITLE
	run = null
	hud.visible = false
	touch.visible = false
	stage.show_title()
	screens.show_title()
	audio.set_paused(false)
	audio.music(&"title")


func _choose() -> void:
	mode = Mode.CHOOSE
	run = null
	hud.visible = false
	touch.visible = false
	stage.show_choose(Content.CHAR_IDS[char_index])
	screens.show_choose(Content.CHAR_IDS, char_index)
	audio.music(&"title")


func _browse(index: int) -> void:
	char_index = index
	stage.show_choose(Content.CHAR_IDS[index])


func _start(char_id: String) -> void:
	start_run(char_id, randi() & 0xFFFFFF)


## Starts a run with a given ant and seed.
func start_run(char_id: String, run_seed: int) -> void:
	char_index = Content.CHAR_IDS.find(char_id)
	save.last_char = char_id
	save.store()
	run = Run.new(char_id, run_seed, save.unlocked, save.store)
	run.cue.connect(_on_cue)
	mode = Mode.PLAY
	_acc = 0.0
	_freeze = 0.0
	_slow = 0.0
	_end = -1.0
	_pressed.clear()
	_mouse_aim = false
	audio.set_paused(false)
	screens.hide_all()
	hud.visible = true
	hud.begin(run)
	touch.visible = true
	stage.begin(run)
	_music()


func _pause() -> void:
	mode = Mode.PAUSE
	screens.show_pause(run)
	audio.set_paused(true)


func _resume() -> void:
	mode = Mode.PLAY
	_pressed.clear()
	_mouse_aim = _mouse_aim and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	screens.hide_all()
	audio.set_paused(false)


func _finish() -> void:
	mode = Mode.RESULTS
	hud.visible = false
	touch.visible = false
	screens.show_results(run, run.won)


func _toggle_mute() -> void:
	save.muted = not save.muted
	save.store()
	audio.set_muted(save.muted)


func _music() -> void:
	if run == null:
		return
	if run.over:
		audio.music(&"win" if run.won else &"over")
	elif run.boss != null and run.boss.hp > 0:
		audio.music(&"final" if run.boss.kind == "wqueen" else &"boss")
	elif run.room.type == "shop":
		audio.music(&"shop")
	else:
		audio.music(StringName("floor%d" % run.floor_n))


# ---- Cues ---------------------------------------------------------------------------------
func _on_cue(cue_name: StringName, at: Vector2, data: Dictionary) -> void:
	stage.cue(cue_name, at, data, run)
	hud.cue(cue_name, at, data)
	audio.cue(cue_name, at, data)
	match cue_name:
		&"kill":
			_hold(Cfg.v("hitstop_kill"))
		&"hurt":
			_hold(Cfg.v("hitstop_hurt"))
			if touch.active:
				Input.vibrate_handheld(40)
		&"boss_down":
			_slow = Cfg.v("slowmo_boss")
		&"room", &"boss", &"floor", &"over", &"win", &"room_clear":
			_music.call_deferred()


func _hold(seconds: float) -> void:
	_freeze = maxf(_freeze, seconds)


# ---- Input --------------------------------------------------------------------------------
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_M:   # the key printed M, wherever the keyboard puts it
			_toggle_mute()
			return
		if mode == Mode.PLAY and ev.physical_keycode in [KEY_P, KEY_ESCAPE]:
			_pause()
			get_viewport().set_input_as_handled()
			return
		_pressed[ev.physical_keycode] = true
	elif ev is InputEventMouseButton and mode == Mode.PLAY:
		if ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_mouse_aim = true
			_pressed["click"] = true
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			_pressed["active"] = true


## Releases are heard before the interface can swallow them, on every screen.
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		_mouse_aim = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_mouse_aim = false
		if mode == Mode.PLAY and not autopilot.is_valid():
			_pause()


static func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


func _fill_input() -> void:
	var i = run.input
	i.move = Vector2(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
	i.aim = _mouse_aim
	i.cursor = stage.room_point(get_viewport().get_mouse_position())
	i.clicked = _pressed.has("click")
	i.dash = _pressed.has(KEY_SPACE)
	i.lay = _pressed.has(KEY_E)
	i.active = _pressed.has(KEY_F) or _pressed.has("active")
	if touch.active:
		touch.read(i)
		if i.aim:
			i.cursor = stage.room_point(touch.aim_point())
	if autopilot.is_valid():
		autopilot.call(run, i)
	_pressed.clear()


# ---- Loop ---------------------------------------------------------------------------------
func _process(delta: float) -> void:
	var dt := minf(delta, MAX_FRAME)
	match mode:
		Mode.TITLE, Mode.CHOOSE:
			stage.update_menu(dt)
		Mode.PLAY:
			_play(dt)
		Mode.PAUSE:
			stage.update(run, 0.0, _acc / STEP)
		Mode.RESULTS:
			stage.update(run, dt, 1.0)


func _play(dt: float) -> void:
	var speed := 1.0
	if _freeze > 0.0:
		_freeze -= dt
		speed = 0.0
	elif _slow > 0.0:
		_slow -= dt
		speed = Cfg.v("slowmo_speed")
	_acc += dt * speed
	while _acc >= STEP:
		_acc -= STEP
		_fill_input()
		run.step(STEP)
		stage.stepped(run)
		if run.over:
			break
	stage.update(run, dt * speed, clampf(_acc / STEP, 0.0, 1.0))
	hud.update(run, dt)
	if run.over:
		_end = RESULTS_DELAY if _end < 0.0 else _end - dt
		if _end <= 0.0:
			_finish()
