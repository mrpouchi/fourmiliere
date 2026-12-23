extends RefCounted
## The items of a run laid out as a board, with the words of the one under the cursor.

const Paint := preload("res://src/ui/paint.gd")
const Pal := preload("res://src/kit/pal.gd")
const Content := preload("res://src/sim/content.gd")

const BIG := 84.0             # a cell when the run has few items
const LEAST := 40.0


## Ids shown on the board: the item used by hand first, then the others, newest first.
static func ids(run) -> Array[String]:
	var out: Array[String] = []
	if run.active != null:
		out.append(run.active.id)
	for i in range(run.items.size() - 1, -1, -1):
		out.append(run.items[i])
	return out


## The chambers dug in [param room]: one for each item, and empty ones up to the last full line.
static func chambers(run, room: Rect2) -> Array[Rect2]:
	var n := ids(run).size()
	var side := BIG
	while side > LEAST and floorf(room.size.x / side) * floorf(room.size.y / side) < n:
		side -= 2.0
	var cols := maxi(1, int(room.size.x / side))
	var rows := maxi(1, int(room.size.y / side))
	var step := Vector2(room.size.x / cols, room.size.y / rows)
	var out: Array[Rect2] = []
	for i in cols * rows:
		@warning_ignore("integer_division")
		out.append(Rect2(room.position + Vector2(i % cols, i / cols) * step, step))
	return out


## Name, rarity and effect of [param id] from [param at], in [param room] units of width.
static func words(ci: CanvasItem, id: String, at: Vector2, room: float) -> void:
	var it: Dictionary = Content.ITEMS[id]
	Paint.text(ci, it.name, at, Paint.M, Pal.UI)
	var tag: String = Content.RARITY[it.rarity]
	if it.has("active"):
		tag += ", à la main"
	elif it.has("fam"):
		tag += ", compagnon"
	Paint.text(ci, tag, at + Vector2(Paint.width(it.name, Paint.M) + 14.0, 0), Paint.S, Pal.RARITY[it.rarity])
	Paint.para(ci, Paint.effect(it), at + Vector2(0, 28.0), Paint.S, Pal.UI, room)


## The three families side by side, with what the run has of each. Returns nothing drawn when none.
static func families(ci: CanvasItem, run, at: Vector2) -> void:
	var x := at.x
	for f: String in Paint.FAMILY:
		var done: bool = f in run.transforms
		var have := 3 if done else mini(3, Paint.family_count(run, f))
		var label: String = Content.TRANSFORM[f][0] if done else Paint.FAMILY[f][0]
		Paint.text(ci, label, Vector2(x, at.y), Paint.S, Pal.UI if have > 0 else Pal.UI_DIM)
		x += Paint.width(label, Paint.S) + 16.0
		for i in 3:
			Paint.socket(ci, Vector2(x, at.y - 6.0), 6.0)
			if i < have:
				Paint.resin(ci, Vector2(x, at.y - 6.0), 6.0, Paint.FAMILY[f][1])
			x += 18.0
		x += 22.0
