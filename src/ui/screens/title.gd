extends "res://src/ui/screens/page.gd"
## The title: the logo and the marching ants belong to the 3D scene; here only the row below them.

const PLAY := Vector2(208, 72)
const GAP := 36.0


func _lay() -> Array[Dictionary]:
	var words := {"help": "Commandes", "mute": "Son"}
	if not OS.has_feature("mobile"):
		words["quit"] = "Quitter"
	var wide := PLAY.x
	for id: String in words:
		wide += GAP + word_size(words[id], id == "mute").x
	var x := roundf(size.x * 0.5 - wide * 0.5)
	var y := safe.end.y - 56.0
	var out: Array[Dictionary] = [{"id": "play", "rect": Rect2(Vector2(x, y - PLAY.y * 0.5), PLAY), "label": "Jouer"}]
	x += PLAY.x
	for id: String in words:
		var s := word_size(words[id], id == "mute")
		x += GAP
		out.append({"id": id, "rect": Rect2(Vector2(x, y - s.y * 0.5), s), "label": words[id]})
		x += s.x
	return out


func _choose(id: String) -> void:
	match id:
		"play":
			sound.emit(&"confirm")
			asked.emit(&"choose", null)
		"help":
			asked.emit(&"help", null)
		"mute":
			asked.emit(&"mute", null)
			sound.emit(&"confirm")
		"quit":
			asked.emit(&"quit_game", null)


func _draw() -> void:
	draw_set_transform(Vector2(0, (1.0 - enter()) * 40.0))
	for s in spots:
		if s.id == "play":
			plate_button("play", s.label, "Entrée" if focus == "play" else "")
		else:
			word_button(s.id, s.label, (&"mute" if save.muted else &"sound") if s.id == "mute" else &"")
	draw_set_transform(Vector2.ZERO)
	var found := "%d/%d" % [save.unlocked.size(), Content.ITEMS.size()]
	var corner := Vector2(safe.end.x, safe.position.y + 20.0)
	Paint.text(self, found, corner, Paint.M, Color(Pal.UI, enter(4)), 1.0, true)
	Paint.text(self, "objets connus", corner - Vector2(Paint.width(found, Paint.M) + 8.0, 0), Paint.S, Color(Pal.UI_DIM, enter(4)), 1.0, true)
