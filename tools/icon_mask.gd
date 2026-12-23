extends SceneTree
## Cuts a square render into a macOS icon tile: rounded corners, thin lit rim, transparent margin.
## Arguments: input png, output png (1024x1024).
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var src := Image.load_from_file(a[0])
	src.resize(824, 824, Image.INTERPOLATE_LANCZOS)
	src.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(1024, 1024, false, Image.FORMAT_RGBA8)
	var half := 412.0
	for y in 824:
		for x in 824:
			var p := (Vector2(x + 0.5 - half, y + 0.5 - half)).abs() - Vector2.ONE * (half - 186.0)
			var d := p.max(Vector2.ZERO).length() + minf(maxf(p.x, p.y), 0.0) - 186.0  # < 0 inside
			var c := src.get_pixel(x, y)
			var edge := smoothstep(-14.0, 0.0, d)
			c = c.darkened(0.45 * smoothstep(-150.0, 0.0, d))
			c = c.lerp(Color("#d9a55a").darkened(0.6 * y / 824.0), edge * 0.8)
			c.a = clampf(0.5 - d, 0.0, 1.0)
			out.set_pixel(x + 100, y + 100, c)
	out.save_png(a[1])
	quit()
