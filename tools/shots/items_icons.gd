extends RefCounted
## The baked icons on a dark and on a light ground, at 128 px and at 40 px.
## --page=0 shows full size, --page=1 the small sizes used by the interface.
const Icons := preload("res://src/view/icons.gd")
const Items := preload("res://src/view/models/items.gd")
const Pal := preload("res://src/kit/pal.gd")

var icons: Icons
var view: Control
var page := 0


func build(_root: Node3D, st) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--page="):
			page = int(a.substr(7))
	icons = Icons.new()
	st.view.add_child(icons)
	view = Control.new()
	st.view.add_child(view)
	_fill()


func _fill() -> void:
	var t0 := Time.get_ticks_usec()
	await icons.bake()
	print("saved icons in ms: ", (Time.get_ticks_usec() - t0) / 1000.0)
	var ids := Items.ids()
	var size: float = [128.0, 40.0][page]
	var cols: int = [12, 29][page]
	for half in 2:
		var bg := ColorRect.new()
		bg.color = [Pal.UI_BG, Color("#cdb48c")][half]
		@warning_ignore("integer_division")
		var rows := ceili(float(ids.size()) / cols)
		bg.position = Vector2(0, half * rows * size)
		bg.size = Vector2(cols * size, rows * size)
		view.add_child(bg)
		for i in ids.size():
			var r := TextureRect.new()
			r.texture = icons.icon(ids[i])
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			r.size = Vector2(size, size)
			@warning_ignore("integer_division")
			r.position = Vector2(i % cols * size, i / cols * size)
			bg.add_child(r)
