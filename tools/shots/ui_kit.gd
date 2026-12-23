extends "res://tools/shots/ui_base.gd"
## Every material of the interface side by side: plates, resin, wax, bone, signs, type.

const Pal := preload("res://src/kit/pal.gd")


func fill() -> void:
	var c := Control.new()
	c.size = layer.size
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(_draw.bind(c))
	layer.add_child(c)


func _draw(c: Control) -> void:
	Paint.plate(c, Rect2(40, 40, 560, 92), 1)
	Paint.plate(c, Rect2(40, 150, 260, 64), 2, Pal.RARITY[3])
	Paint.plate(c, Rect2(320, 150, 62, 62), 3)
	Paint.plate(c, Rect2(400, 150, 48, 48), 4, Paint.RIM_DIM, Paint.FACE_LIT)
	for i in 5:
		Paint.resin(c, Vector2(660 + i * 40, 150), 6.0 + i * 3.0)
		Paint.socket(c, Vector2(660 + i * 30, 190), 6.0)
	var x := 40.0
	for k in ["E", "F", "Espace", "Entrée", "Clic droit"]:
		x += Paint.key(c, k, Vector2(x, 260)) + 12
	x = 60.0
	for g: StringName in [&"jaws", &"waves", &"crack", &"thorn", &"left", &"right", &"plus", &"minus", &"pause", &"sound", &"mute", &"drop", &"crumbs", &"wing"]:
		Paint.glyph(c, g, Vector2(x, 320), 28, Pal.UI, true)
		Paint.glyph(c, g, Vector2(x, 360), 12, Pal.UI, true)
		x += 68.0
	Paint.text(c, "Les galeries humides", Vector2(40, 460), Paint.XL, Pal.UI, 0.0, true)
	Paint.text(c, "Acide rebondissant, le coeur d'une oeuvre", Vector2(40, 510), Paint.L, Pal.GOLD, 0.0, true)
	Paint.text(c, "Épique, à côté : l'été ? Oeil composé 0123456789", Vector2(40, 545), Paint.M, Pal.UI, 0.0, true)
	Paint.para(c, "Une goutte d'acide tourne autour de toi, blesse et bloque les tirs.", Vector2(60, 72), Paint.S, Pal.UI, 500)
	Paint.scratch(c, Vector2(700, 460), Vector2(1000, 460))
