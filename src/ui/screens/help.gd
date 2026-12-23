extends "res://src/ui/screens/page.gd"
## The controls, over the title or the pause.

const WIDE := 744.0
const ROW := 46.0


func _lay() -> Array[Dictionary]:
	var r := _sheet()
	return [{"id": "close", "rect": Rect2(Vector2(r.get_center().x - 80.0, r.end.y - 34.0), Vector2(160, 56))}]


func _sheet() -> Rect2:
	var sheet := Vector2(WIDE, 124.0 + ROW * _lines().size())
	return Rect2(((size - sheet) * 0.5 - Vector2(0, 12)).round(), sheet)


static func _lines() -> Array:
	return _thumbs() if Touch.in_use() else _keys()


func _choose(_id: String) -> void:
	sound.emit(&"back")
	asked.emit(&"help_done", null)


func _back() -> void:
	_choose("close")


## What to press, and for what.
static func _keys() -> Array:
	var around := "%s %s %s %s" % [Paint.key_name(KEY_W), Paint.key_name(KEY_A), Paint.key_name(KEY_S), Paint.key_name(KEY_D)]
	return [
		[around.split(" "), "Bouger"],
		[["Clic maintenu"], "Viser l'ennemi le plus proche de ta souris"],
		[["Espace"], "Dash : tu ne prends aucun coup pendant l'élan"],
		[["F", "Clic droit"], "Utiliser l'objet actif"],
		[["E"], "Pondre un oeuf (la Reine)"],
		[["P", "M"], "Pause, son"],
	]


static func _thumbs() -> Array:
	return [
		[["Pouce gauche"], "Bouger : le manche naît sous ton doigt"],
		[["Pouce droit"], "Garde-le posé pour viser l'ennemi le plus proche"],
		[["Aile"], "Dash : tu ne prends aucun coup pendant l'élan"],
		[["Objet"], "Utiliser l'objet actif"],
		[["Oeuf"], "Pondre (la Reine)"],
	]


func _draw() -> void:
	veil(0.72)
	var r := _sheet()
	draw_set_transform(Vector2(0, (1.0 - enter()) * 30.0))
	Paint.plate(self, r, 77)
	Paint.text(self, "Commandes", r.position + Vector2(40, 56), Paint.L, Pal.GOLD)
	var y := r.position.y + 104.0
	for line: Array in _lines():
		var x := r.position.x + 40.0
		for k: String in line[0]:
			x += Paint.key(self, k, Vector2(x, y)) + 6.0
		Paint.text(self, line[1], Vector2(r.position.x + 236.0, y + Paint.drop(Paint.S)), Paint.S, Pal.UI)
		y += ROW
	plate_button("close", "Compris")
	draw_set_transform(Vector2.ZERO)
