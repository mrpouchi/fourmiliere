extends "res://tools/shots/ui_base.gd"
## Checks, without a picture to judge, that every item's text fits its places; prints what does not.
const Content := preload("res://src/sim/content.gd")
const ROOM := 632.0 - 134.0 - 164.0     # as in src/ui/hud/offer.gd


func fill() -> void:
	for id: String in Content.ITEMS:
		var it: Dictionary = Content.ITEMS[id]
		var lines := Paint.break_lines(Paint.effect(it), Paint.S - 2, ROOM if Content.family_of(id) != "" else ROOM + 128.0)
		if lines.size() > 2:
			printerr("ERROR: offer too long: ", id, " ", lines)
		if Paint.width(it.name, Paint.M - 4) > ROOM:
			printerr("ERROR: name too long: ", id)
	print("saved fit")
