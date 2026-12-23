extends RefCounted
## A busy fight in the real rules, played by the bot, at the size of the game: can one still read
## it? Arguments: --floor=1..3  --char=cracheuse  --step=first frame of the fight to skip to.
## Use with --size=1152x648 --frames=N, or --every and --count for a strip.
const Stage := preload("res://tools/shots/fx_stage.gd")
const Bot := preload("res://tools/bot.gd")
const FOES := {
	"1": ["termite", "termite", "nasute", "nasute", "beetle", "gnat", "gnat", "roller"],
	"2": ["spider", "nasute", "wasp", "worm", "beetle", "gnat", "gnat", "termite"],
	"3": ["wasp", "wasp", "nasute", "spider", "beetle", "termite", "nasute", "gnat"],
}
const SPOTS := [
	Vector2(60, 30), Vector2(215, 40), Vector2(230, 110), Vector2(50, 115),
	Vector2(180, 90), Vector2(100, 24), Vector2(200, 24), Vector2(40, 70),
]
var s: Stage
var bot := Bot.new()


func build(root: Node3D, st) -> void:
	var o := Stage.options({"floor": "1", "char": "cracheuse", "step": "60"})
	s = Stage.new(root, int(o.floor), o.char)
	s.run.queen.pos = Vector2(136, 80)
	s.run.mods.puddle = true
	for i in SPOTS.size():
		var e := s.spawn(FOES[o.floor][i], SPOTS[i])
		e.hp *= 3.0
	Stage.look(st, Vector2(8.5, 4.72), 648.0)
	for i in int(o.step):
		_play()


func frame(_i: int, _t: float) -> void:
	_play()


func _play() -> void:
	s.run.queen.hp = 6
	bot.drive(s.run, s.run.input)
	s.frame(true)
