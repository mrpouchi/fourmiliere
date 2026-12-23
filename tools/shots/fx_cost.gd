extends SceneTree
## Prints what the effects cost per frame, with 60 projectiles and 300 pieces in the air:
##   godot --headless --path . -s res://tools/shots/fx_cost.gd
## Without --headless it also counts the copies sent to the graphics card.
const Stage := preload("res://tools/shots/fx_stage.gd")
const ROUNDS := 400


func _initialize() -> void:
	await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var s := Stage.new(world, 1)
	s.run.mods.orbit = true
	s.run.shield_t = 9.0
	s.run.rage_t = 9.0
	for i in 8:
		s.spawn("termite", Vector2(40 + i * 25, 30)).state = &"wind"
	for i in 6:
		s.run.puddles.append({"id": 900 + i, "pos": Vector2(40 + i * 30, 100), "r": 8.0, "life": 9.0, "dur": 9.0})
	for i in 60:
		var f := {"id": 100 + i, "pos": Vector2(20 + i * 4, 20 + (i * 37) % 110), "vel": Vector2(200, 0).rotated(i), "life": 9.0, "big": i % 5 == 0, "amber": false, "venom": false}
		f.kind = ("" if i < 40 else "glue" if i < 50 else "venom")
		(s.run.shots if i < 40 else s.run.eshots).append(f)
	var spent := PackedFloat32Array()
	var lit := 0.0
	var pieces := 0.0
	for i in ROUNDS:
		while s.fx.pieces.alive < 300:
			s.fx.cue(&"kill", Vector2(60 + (i * 31) % 150, 70), {"kind": "termite", "boss": false, "champ": false, "enemy": null})
		s.run.t += Stage.STEP
		pieces += s.fx.pieces.alive
		var t0 := Time.get_ticks_usec()
		s.fx.update(s.run, Stage.STEP, 0.5)
		var t1 := Time.get_ticks_usec()
		var n := s.fx.lights().size()
		lit += Time.get_ticks_usec() - t1
		spent.append(t1 - t0)
		await process_frame  # one real frame per round, as in the game
		if n > 14:
			push_error("too many lights: %d" % n)
	spent.sort()
	@warning_ignore("integer_division")
	print("update: median %.0f us, 95%% %.0f us; lights %.0f us; %.0f pieces on average" % [spent[ROUNDS / 2], spent[ROUNDS * 95 / 100], lit / ROUNDS, pieces / ROUNDS])
	s.fx.clear()
	s.fx.update(s.run, 0.0, 1.0)
	print("after clear: %d pieces, frozen frame fine" % s.fx.pieces.alive)
	quit()
