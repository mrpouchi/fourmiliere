extends RefCounted
## Shared by the interface scenes: the reference room behind, the game's stretch, baked icons.
## --size=2532x1170 gives a phone with its notch and home bar; --floor=1..3 picks the picture.

const Icons := preload("res://src/view/icons.gd")
const Paint := preload("res://src/ui/paint.gd")
const Config := preload("res://src/sim/config.gd")

var icons: Icons
var layer: Control
var studio
var phone := false


## An argument given after `--`, or [param other].
static func arg(name: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return other


func build(_root: Node3D, st) -> void:
	studio = st
	Config.load_config()
	var px := Vector2(st.view.size)
	var k := minf(px.x / 1152.0, px.y / 648.0)
	phone = px.x / px.y > 2.0
	st.view.size_2d_override = Vector2i((px / k).round())
	st.view.size_2d_override_stretch = true
	if phone:
		Paint.forced_insets = Vector4(76, 0, 76, 34)
	layer = Control.new()
	layer.size = (px / k).round()
	st.view.add_child(layer)
	_backdrop()
	icons = Icons.new()
	st.view.add_child(icons)
	_ready_then_fill()


func _backdrop() -> void:
	var back := TextureRect.new()
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://production/qa/evidence/rebuild64/look-etage%s.png" % arg("floor", "1")))
	back.texture = ImageTexture.create_from_image(im)
	back.size = layer.size
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	layer.add_child(back)


func _ready_then_fill() -> void:
	await icons.bake()
	fill()


## Overridden: adds what the picture is about to [member layer].
func fill() -> void:
	pass
