extends Node
## Pictures of the items for the interface, taken once at start-up from the same models the player
## sees in the rooms. Usage: add to the tree, `await icons.bake()`, then [method icon].
## Every picture is 128 px, transparent, with a thin dark outline and mipmaps, so it reads on any
## background and at any size (set the drawing control to a filter with mipmaps).

const Items := preload("res://src/view/models/items.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")

const SIZE := 128
const COLUMNS := 8
const OVERSAMPLE := 2

## Draws the outline and a soft drop around the picture, and turns linear light into screen colour.
const INK_SHADER := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D shot : filter_linear, repeat_disable;
uniform vec4 ink : source_color;
uniform float px;
vec4 at(vec2 uv, vec2 cell) {
	vec2 inside = step(cell, uv) * step(uv, cell + vec2(1.0 / 8.0));
	return texture(shot, uv) * inside.x * inside.y;
}
void fragment() {
	vec2 cell = floor(UV * 8.0) / 8.0;
	vec4 c = at(UV, cell);
	float line = 0.0;
	float drop = 0.0;
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 0.3926991;
		vec2 d = vec2(cos(a), sin(a)) * px;
		line = max(line, max(at(UV + d * 2.4, cell).a, at(UV + d * 1.3, cell).a));
		drop += at(UV + d * 3.6 - vec2(0.0, 2.6) * px, cell).a / 16.0;
	}
	float under = max(line, drop * 0.6);
	vec3 rgb = c.rgb / max(c.a, 0.001);
	rgb = mix(12.92 * rgb, 1.055 * pow(max(rgb, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, rgb));
	float a = c.a + under * (1.0 - c.a);
	COLOR = vec4(mix(ink.rgb, rgb, c.a / max(a, 0.001)), a);
}"

var _icons := {}
var _blank: ImageTexture


## The picture of an item, a pickup, `heart_half`, `heart_empty` or `worker`. Unknown ids and
## pictures not baked yet give a plain round placeholder.
func icon(id: String) -> Texture2D:
	return _icons.get(id, _placeholder())


## Takes every picture. Await it once; needs three frames. Does nothing without a screen.
func bake() -> void:
	if not _icons.is_empty() or DisplayServer.get_name() == "headless":
		return
	var ids := Items.ids()
	Items.prepare(ids)
	var side := SIZE * COLUMNS
	var stage := _stage(ids, side * OVERSAMPLE)
	add_child(stage)
	await RenderingServer.frame_post_draw
	var press := _press(stage.get_texture(), side)
	add_child(press)
	await RenderingServer.frame_post_draw
	var sheet := press.get_texture().get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	for i in ids.size():
		@warning_ignore("integer_division")
		var cut := sheet.get_region(Rect2i(i % COLUMNS * SIZE, i / COLUMNS * SIZE, SIZE, SIZE))
		cut.fix_alpha_edges()
		cut.generate_mipmaps()
		_icons[ids[i]] = ImageTexture.create_from_image(cut)
	stage.queue_free()
	press.queue_free()


## All the models side by side in a world of their own, one per square unit.
func _stage(ids: Array[String], pixels: int) -> SubViewport:
	var v := _viewport(pixels)
	v.own_world_3d = true
	v.use_hdr_2d = true  # full alpha: the mobile renderer keeps two bits of it otherwise
	v.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = COLUMNS
	cam.position.z = 10.0
	v.add_child(cam)
	var lit := _studio_light()
	for i in ids.size():
		var n := Items.upright(ids[i])
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.material_override = lit.get(m.material_override, m.material_override)
		@warning_ignore("integer_division")
		n.position = Vector3(i % COLUMNS + 0.5 - COLUMNS * 0.5, COLUMNS * 0.5 - 0.5 - i / COLUMNS, 0)
		n.rotation.y = Items.best_turn(ids[i])
		n.scale = Vector3.ONE * 1.08
		v.add_child(n)
	return v


## Copies of the shared materials under a fixed, flattering light: the rooms never notice.
func _studio_light() -> Dictionary:
	var out := {}
	for m: ShaderMaterial in [Mats.solid(), Mats.glass()]:
		var c: ShaderMaterial = m.duplicate()
		c.set_shader_parameter("key_dir", Vector3(-0.35, 0.7, 0.8))
		c.set_shader_parameter("key_col", Vector3(1.05, 0.98, 0.86))
		c.set_shader_parameter("sky_col", Vector3(0.46, 0.47, 0.56))
		c.set_shader_parameter("ground_col", Vector3(0.3, 0.2, 0.27))
		c.set_shader_parameter("fog_range", Vector2(100.0, 200.0))
		c.set_shader_parameter("l_count", 0)
		c.set_shader_parameter("detail_strength", 0.35)
		out[m] = c
	return out


func _press(shot: Texture2D, pixels: int) -> SubViewport:
	var v := _viewport(pixels)
	v.disable_3d = true
	var sheet := ColorRect.new()
	sheet.size = Vector2(pixels, pixels)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = INK_SHADER
	m.set_shader_parameter("shot", shot)
	m.set_shader_parameter("ink", Color("#1a0f1c"))
	m.set_shader_parameter("px", 1.0 / pixels)
	sheet.material = m
	v.add_child(sheet)
	return v


func _viewport(pixels: int) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(pixels, pixels)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	return v


func _placeholder() -> ImageTexture:
	if _blank == null:
		var im := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y in SIZE:
			for x in SIZE:
				if Vector2(x - SIZE * 0.5, y - SIZE * 0.5).length() < SIZE * 0.3:
					im.set_pixel(x, y, Pal.UI_OFF)
		_blank = ImageTexture.create_from_image(im)
	return _blank
