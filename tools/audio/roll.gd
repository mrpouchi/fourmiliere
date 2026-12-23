extends SceneTree
## Draws the piano roll of a track, one colour per part, bars and beats ruled, drums at the bottom:
##   godot --headless --path . -s res://tools/audio/roll.gd -- /abs/out.png title [first bar] [bars]

const Lib := preload("res://tools/audio/lib.gd")
const Score := preload("res://src/audio/music/score.gd")
const ROW := 9
const LOW := 26
const HIGH := 100


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var s := Lib.score(args[1])
	var tick := Score.step_time(s)
	var first := (int(args[2]) if args.size() > 2 else 0) * int(s.steps)
	var steps := (int(args[3]) if args.size() > 3 else 8) * int(s.steps)
	var w := 1500.0 / steps
	var img := Image.create_empty(1500, (HIGH - LOW) * ROW + 20 * s.parts.size(), false, Image.FORMAT_RGB8)
	img.fill(Color("14121a"))
	for m in range(LOW, HIGH):
		if m % 12 in [1, 3, 6, 8, 10]:
			img.fill_rect(Rect2i(0, (HIGH - 1 - m) * ROW, 1500, ROW), Color("1c1a24"))
	for step in range(0, steps, int(s.beat)):
		img.fill_rect(Rect2i(int(step * w), 0, 1, img.get_height()), Color("5a5470") if step % int(s.steps) == 0 else Color("2c2a38"))
	for n in Score.notes(s):
		var x := (n.at / tick - first) * w
		if x < -20.0 or x > 1500.0:
			continue
		var c := Color.from_hsv(fmod(n.part * 0.381, 1.0), 0.65, 0.35 + 0.65 * n.vel)
		if n.letter == "":
			img.fill_rect(Rect2i(int(x), (HIGH - 1 - n.midi) * ROW + 1, maxi(3, int(n.held / tick * w) - 1), ROW - 2), c)
		else:
			img.fill_rect(Rect2i(int(x), (HIGH - LOW) * ROW + 20 * n.part + 4, 5, 12), c)
	img.save_png(args[0])
	quit()
