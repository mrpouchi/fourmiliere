extends "res://tools/shots/ui_base.gd"
## The HUD following real runs played by the bot, several steps a frame, one ant after another.
## Any script error is a bug; prints the cost of the HUD and what was met on the way.

const Run := preload("res://src/sim/run.gd")
const Hud := preload("res://src/ui/hud.gd")
const Bot := preload("res://tools/bot.gd")
const Content := preload("res://src/sim/content.gd")
const STEPS := 6

var run: Run
var hud: Hud
var bot: Bot
var turn := 0
var spent := 0
var frames := 0
var worst := 0
var met := {}


func fill() -> void:
	hud = Hud.new()
	hud.size = layer.size
	layer.add_child(hud)
	hud.setup(icons)
	_next()


func _next() -> void:
	bot = Bot.new()
	run = Run.new(Content.CHAR_IDS[turn % 7], 100 + turn, {}, Callable())
	for id: String in Content.ITEMS:
		if not id in run.pool:
			run.pool.append(id)
	run.food = 30
	run.cue.connect(func(what: StringName, at: Vector2, data: Dictionary) -> void:
		met[what] = met.get(what, 0) + 1
		hud.cue(what, at, data))
	hud.begin(run)
	turn += 1


func frame(i: int, _t: float) -> void:
	if hud == null or run == null:
		return
	run.queen.hp = maxi(run.queen.hp, 1)
	for s in STEPS:
		bot.drive(run, run.input)
		run.step(1.0 / 60.0)
	var t0 := Time.get_ticks_usec()
	hud.update(run, 1.0 / 60.0)
	var cost := Time.get_ticks_usec() - t0
	spent += cost
	worst = maxi(worst, cost)
	frames += 1
	if run.over or frames % 500 == 0:
		_next()
	if i % 1000 == 0:
		print("saved live ", frames, " frames, runs ", turn, ", mean us ", float(spent) / frames, ", worst ", worst, " ", met)
