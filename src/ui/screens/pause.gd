extends "res://src/ui/screens/page.gd"
## The pause: what to do on the left, what the run has become on the right.

const Build := preload("res://src/ui/screens/build.gd")
const MENU := {"resume": "Reprendre", "help": "Commandes", "mute": "Son", "leave": "Abandonner"}
const SURE := "Vraiment ?"
const BOARD_X := 332.0
const HOLLOW := Color("#190d13")

var run
var _sure := false


## Shows the pause of [param paused_run].
func open_on(paused_run) -> void:
	run = paused_run
	_sure = false
	open("resume")


func _board() -> Rect2:
	var x := safe.position.x + BOARD_X
	return Rect2(Vector2(x, safe.position.y + 32.0), Vector2(safe.end.x - 24.0 - x, safe.size.y - 64.0))


func _lay() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var y := safe.position.y + 176.0
	for id: String in MENU:
		out.append({"id": id, "rect": Rect2(Vector2(safe.position.x + 40.0, y), Vector2(240.0, 48.0))})
		y += 56.0
	var rooms := Build.chambers(run, _shelf())
	for i in mini(rooms.size(), Build.ids(run).size()):
		out.append({"id": "item%d" % i, "rect": rooms[i]})
	return out


## The part of the board given to the items.
func _shelf() -> Rect2:
	var b := _board()
	return Rect2(b.position + Vector2(28, 104), Vector2(b.size.x - 56.0, b.size.y - 104.0 - 180.0))


## Leaving asks twice, and forgets it as soon as the cursor goes elsewhere.
func _look(id: String) -> void:
	super(id)
	_sure = _sure and id == "leave"


func _choose(id: String) -> void:
	match id:
		"resume":
			_back()
		"help":
			asked.emit(&"help", null)
		"mute":
			asked.emit(&"mute", null)
			sound.emit(&"confirm")
		"leave":
			sound.emit(&"back" if _sure else &"move")
			if _sure:
				asked.emit(&"quit_run", null)
			_sure = true


func _back() -> void:
	sound.emit(&"back")
	asked.emit(&"resume", null)


func handle(ev: InputEvent) -> bool:
	if _is_key(ev, KEY_P):
		_back()
		return true
	return super(ev)


# ---- Drawing ------------------------------------------------------------------------------
func _draw() -> void:
	veil(0.86)
	draw_set_transform(Vector2((enter() - 1.0) * 40.0, 0))
	Paint.text(self, "Pause", safe.position + Vector2(40, 112), Paint.XL, Pal.UI, 0.0, true)
	for id: String in MENU:
		var label: String = SURE if id == "leave" and _sure else MENU[id]
		word_button(id, label, (&"mute" if save.muted else &"sound") if id == "mute" else &"")
	if _sure:
		Paint.text(self, "Cette partie sera perdue.", rect_of("leave").position + Vector2(24, 68), Paint.S, Paint.NO, 0.0, true)
	draw_set_transform(Vector2((1.0 - enter(1)) * 40.0, 0))
	_draw_board()
	draw_set_transform(Vector2.ZERO)


func _draw_board() -> void:
	var b := _board()
	Paint.plate(self, b, 91)
	var x := b.position.x + 32.0
	_header(b, x)
	var list := Build.ids(run)
	_chambers(list)
	var foot := b.end.y - 168.0
	Paint.scratch(self, Vector2(x, foot), Vector2(b.end.x - 32.0, foot))
	if list.is_empty():
		Paint.text(self, "Rien pour l'instant.", Vector2(x, foot + 48.0), Paint.M, Pal.UI)
		Paint.text(self, "Les objets attendent sur des socles, dans les salles au trésor.", Vector2(x, foot + 76.0), Paint.S, Pal.UI_DIM)
	else:
		var i := int(focus.substr(4)) if focus.begins_with("item") else 0
		var id := list[clampi(i, 0, list.size() - 1)]
		Paint.icon(self, icons.icon(id), Vector2(x + 40.0, foot + 58.0), 92.0)
		Build.words(self, id, Vector2(x + 100.0, foot + 48.0), b.size.x - 164.0)
	Build.families(self, run, Vector2(x, b.end.y - 26.0))


## Who, where, and three figures.
func _header(b: Rect2, x: float) -> void:
	var y := b.position.y
	var place: PackedStringArray = Content.FLOOR_NAME[run.floor_n].split(" - ")
	draw_mesh(Paint.hollow(Vector2(66, 62), 4, Paint.RIM_DIM), null, Transform2D(0.0, Vector2(x + 31.0, y + 50.0)))
	Paint.head(self, run.char_id, Vector2(x + 31.0, y + 51.0), 54.0)
	Paint.text(self, Content.CHARS[run.char_id].name, Vector2(x + 78.0, y + 48.0), Paint.L, Pal.UI)
	Paint.text(self, place[-1], Vector2(x + 79.0, y + 72.0), Paint.S, Pal.UI_DIM)
	var right := b.end.x - 32.0
	for pair: Array in [[str(run.stats.kills), "ennemis"], [str(run.stats.rooms), "salles"], [Paint.clock(run.t), "temps"]]:
		Paint.text(self, pair[0], Vector2(right, y + 48.0), Paint.M, Pal.UI, 1.0)
		Paint.text(self, pair[1], Vector2(right, y + 72.0), Paint.S, Pal.UI_DIM, 1.0)
		right -= maxf(Paint.width(pair[0], Paint.M), Paint.width(pair[1], Paint.S)) + 28.0
	Paint.scratch(self, Vector2(x, y + 90.0), Vector2(b.end.x - 32.0, y + 90.0))


## The items live in the chambers of a nest; the empty ones wait for theirs.
func _chambers(list: Array[String]) -> void:
	var rooms := Build.chambers(run, _shelf())
	for i in rooms.size() - 1:
		var from := rooms[i].get_center()
		var to := rooms[i + 1].get_center()
		if absf(from.y - to.y) < 1.0:
			draw_line(from, to, HOLLOW, from.distance_to(to) * 0.13)
	for i in rooms.size():
		var r := rooms[i]
		var id := "item%d" % i
		var h := heat(id) if i < list.size() else 0.0
		var at := Transform2D(0.0, r.get_center())
		if h > 0.0:
			draw_mesh(Paint.hollow(r.size * 0.94, i, Pal.RARITY[Content.ITEMS[list[i]].rarity]), null, at)
		draw_mesh(Paint.hollow(r.size * 0.86, i, Paint.FACE_LIT if h > 0.5 else HOLLOW), null, at)
		if i < list.size():
			Paint.icon(self, icons.icon(list[i]), r.get_center(), r.size.y * (0.8 + 0.12 * h))
	if run.active != null and not rooms.is_empty() and not Touch.in_use():
		Paint.key(self, "F", rooms[0].position + Vector2(0.0, 12.0))
