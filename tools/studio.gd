extends SceneTree
## Renders code-built models and rooms to PNG without a visible window.
## Use tools/shot.sh, which launches it hidden. Arguments after `--`:
##   --scene=res://tools/shots/x.gd   a script with `func build(root: Node3D, studio) -> void` and
##                                    optionally `func frame(i: int, t: float) -> void`
##   --out=/abs/file.png  --size=1152x648  --frames=20 (warm-up)  --every=N --count=M (contact strip)

var spec: Object
var view: SubViewport
var world: Node3D
var cam: Camera3D
var out := ""
var warm := 20
var every := 0
var count := 1
var step := 1.0 / 60.0


func _initialize() -> void:
	await process_frame
	var size := Vector2i(1152, 648)
	var path := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		match kv[0]:
			"scene": path = a.substr(8)
			"out": out = kv[1]
			"size": size = Vector2i(int(kv[1].split("x")[0]), int(kv[1].split("x")[1]))
			"frames": warm = int(kv[1])
			"every": every = int(kv[1])
			"count": count = int(kv[1])
	view = SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#241a2a")
	view.add_child(env)
	world = Node3D.new()
	view.add_child(world)
	cam = Camera3D.new()
	view.add_child(cam)
	cam.fov = 30.0
	look(Vector3(0, 3.0, 4.0), Vector3(0, 0.3, 0))
	spec = load(path).new()
	spec.build(world, self)
	_run()


## Points the camera; usable from a spec's build() or frame().
func look(from: Vector3, at: Vector3, fov := 30.0) -> void:
	cam.look_at_from_position(from, at)
	cam.fov = fov


func _run() -> void:
	var shots: Array[Image] = []
	var total := warm + maxi(0, count - 1) * maxi(1, every)
	for i in total + 1:
		if spec.has_method("frame"):
			spec.frame(i, i * step)
		await process_frame
		RenderingServer.force_draw(false)
		if i >= warm and (count == 1 or (i - warm) % maxi(1, every) == 0):
			shots.append(view.get_texture().get_image())
	var cols := ceili(sqrt(float(shots.size())))
	var rows := ceili(float(shots.size()) / cols)
	var s := shots[0].get_size()
	var sheet := Image.create_empty(s.x * cols, s.y * rows, false, Image.FORMAT_RGB8)
	for i in shots.size():
		shots[i].convert(Image.FORMAT_RGB8)
		@warning_ignore("integer_division")
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, s), Vector2i((i % cols) * s.x, (i / cols) * s.y))
	sheet.save_png(out)
	print("saved ", out, " ", sheet.get_size())
	quit()
