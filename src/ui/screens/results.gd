extends "res://src/ui/screens/page.gd"
## The end of a run, won or lost: what happened, in numbers and in items, and what comes next.

const GUARD := 0.35           # a click meant for the fight must not skip this page
const ROLL := 0.45            # seconds the numbers take to count up
const ASIDE := 344.0          # width of the board of discoveries
const LINE := 56.0            # height of one discovery
const KILLER := {
	"centi": "La scolopendre garde les racines, et ta couronne.", "rhino": "Le scarabée rhinocéros n'a même pas ralenti.",
	"tqueen": "La reine des termites a gardé ses galeries.", "mantis": "La mante religieuse a prié pour toi. Un peu.",
	"wqueen": "La reine guêpe ne t'avait pas oubliée.",
}
const LOST := {
	1: "Les racines sont redevenues silencieuses.", 2: "Quelque part, l'eau goutte. C'est tout.", 3: "Si près du nid. Elles t'ont entendue venir.",
}
const WON := "La reine guêpe est tombée. Il y a de nouveau du bruit dans les galeries."

var run
var won := false
var _sentence := ""
var _hints: Array[String] = []


## Shows the end of [param ended_run].
func open_on(ended_run, victory: bool) -> void:
	run = ended_run
	won = victory
	_sentence = WON if won else (KILLER[run.boss.kind] if run.boss != null else LOST[run.floor_n])
	_hints.clear()
	for id: String in Content.LOCKED:
		var told := _hints.any(func(h: String) -> bool: return Content.UNLOCK_HINT[h] == Content.UNLOCK_HINT[id])
		if not save.unlocked.has(id) and not told and _hints.size() < 3:
			_hints.append(id)
	open("other")


func _lay() -> Array[Dictionary]:
	var y := safe.end.y - 84.0
	var x := safe.position.x + 40.0
	return [
		{"id": "again", "rect": Rect2(Vector2(x, y), Vector2(168, 60))},
		{"id": "other", "rect": Rect2(Vector2(x + 188.0, y), Vector2(284, 60))},
		{"id": "menu", "rect": Rect2(Vector2(x + 500.0, y + 6.0), word_size("Menu"))},
	]


func handle(ev: InputEvent) -> bool:
	if age < GUARD and not ev is InputEventMouseMotion:
		return true
	if _is_key(ev, KEY_R):
		press("again")
		return true
	return super(ev)


func _choose(id: String) -> void:
	match id:
		"again":
			sound.emit(&"start")
			asked.emit(&"again", null)
		"other":
			sound.emit(&"confirm")
			asked.emit(&"choose", null)
		"menu":
			_back()


func _back() -> void:
	sound.emit(&"back")
	asked.emit(&"quit_run", null)


# ---- Drawing ------------------------------------------------------------------------------
func _draw() -> void:
	veil(0.76)
	var x := safe.position.x + 40.0
	var wide := safe.end.x - 24.0 - ASIDE - 40.0 - x
	draw_set_transform(Vector2((enter() - 1.0) * 40.0, 0))
	Paint.text(self, "La colonie renaît" if won else "La colonie s'éteint", Vector2(x, safe.position.y + 80.0), Paint.XL, Pal.GOLD if won else Color("#ff6a58"), 0.0, true)
	var y := Paint.para(self, _sentence, Vector2(x + 2.0, safe.position.y + 118.0), Paint.M, Pal.UI, wide, 0.0, true)
	_numbers(Vector2(x, y + 48.0), wide)
	_items(Vector2(x, y + 134.0), wide)
	draw_set_transform(Vector2((1.0 - enter(1)) * 40.0, 0))
	_discoveries(Rect2(Vector2(safe.end.x - 24.0 - ASIDE, safe.position.y + 32.0), Vector2(ASIDE, safe.size.y - 64.0)))
	draw_set_transform(Vector2(0, (1.0 - enter(2)) * 40.0))
	plate_button("again", "Rejouer", "R")
	plate_button("other", "Changer de fourmi", "Entrée" if focus != "again" and focus != "menu" else "")
	word_button("menu", "Menu")
	Paint.text(self, "Graine %d" % run.seed_value, Vector2(safe.end.x - 24.0, rect_of("menu").get_center().y + Paint.drop(Paint.S)), Paint.S, Pal.UI_DIM, 1.0, true)
	draw_set_transform(Vector2.ZERO)


## Big figures over small words, in one line parted by cuts.
func _numbers(at: Vector2, wide: float) -> void:
	var k := Paint.ease_out(age / ROLL)
	var list := [[Paint.clock(run.t), "temps"], [str(int(run.stats.rooms * k)), "salles" if run.stats.rooms > 1 else "salle"], [str(int(run.stats.kills * k)), "ennemis" if run.stats.kills > 1 else "ennemi"]]
	if run.stats.max_workers > 0:
		list.append([str(run.stats.max_workers), "au plus dans l'essaim"])
	list.append([str(int(run.score * k)), "points"])
	var x := at.x
	var gap := 28.0
	for i in list.size():
		var w := maxf(Paint.width(list[i][0], Paint.L), Paint.width(list[i][1], Paint.S))
		if i == list.size() - 1:
			w = maxf(w, Paint.width(str(run.score), Paint.L))
		if x + w > at.x + wide + 4.0:
			break
		Paint.text(self, list[i][0], Vector2(x, at.y), Paint.L, Pal.GOLD if i == list.size() - 1 else Pal.UI, 0.0, true)
		Paint.text(self, list[i][1], Vector2(x, at.y + 24.0), Paint.S, Pal.UI_DIM, 0.0, true)
		x += w + gap
		if i < list.size() - 1:
			Paint.scratch(self, Vector2(x - gap * 0.5, at.y - 24.0), Vector2(x - gap * 0.5, at.y + 26.0), Paint.RIM)


func _items(at: Vector2, wide: float) -> void:
	var list: Array[String] = run.items.duplicate()
	if run.active != null:
		list.append(run.active.id)
	if list.is_empty():
		Paint.text(self, "Pas un seul objet ramassé.", at, Paint.S, Pal.UI_DIM, 0.0, true)
		return
	var room := rect_of("again").position.y - 52.0 - at.y + 24.0
	var step := wide / list.size() if wide / list.size() >= 54.0 else 72.0      # one line if it can be
	step = minf(step, 72.0)
	while step > 24.0 and ceili(list.size() / floorf(wide / step)) * step > room:
		step -= 2.0
	var cols := int(wide / step)
	for i in list.size():
		@warning_ignore("integer_division")
		var p := at + Vector2(i % cols * step + step * 0.5 - 4.0, i / cols * step + step * 0.18)
		Paint.icon(self, icons.icon(list[i]), p, step * Paint.land((age - 0.1 - i * 0.012) / 0.14))


## The board on the right, as tall as what it has to say: what this run opened, then what the next
## ones could.
func _discoveries(b: Rect2) -> void:
	var opened: Array = run.new_unlocks.slice(0, 5)
	var hinted := _hints.slice(0, 7 - opened.size())
	b.size.y = 40.0 + (hinted.size() * LINE + 32.0 if not hinted.is_empty() else 64.0)
	if not opened.is_empty():
		b.size.y += opened.size() * LINE + 54.0
	Paint.plate(self, b, 64)
	var x := b.position.x + 28.0
	var y := b.position.y + 46.0
	if not opened.is_empty():
		Paint.text(self, "Débloqué", Vector2(x, y), Paint.M, Pal.TEAL)
		y += 16.0
		for id: String in opened:
			Paint.icon(self, icons.icon(id), Vector2(x + 24.0, y + LINE * 0.5), 56.0)
			Paint.text(self, Content.ITEMS[id].name, Vector2(x + 60.0, y + LINE * 0.5 + Paint.drop(Paint.S)), Paint.S, Pal.UI)
			y += LINE
		y += 38.0
	if hinted.is_empty():
		Paint.para(self, "Tu connais tous les objets de la colonie.", Vector2(x, y), Paint.S, Pal.UI, b.size.x - 56.0)
	else:
		Paint.text(self, "À débloquer", Vector2(x, y), Paint.M, Pal.UI)
		y += 16.0
		for id: String in hinted:
			_locked(id, Vector2(x, y))
			y += LINE


## An item still unknown: its dark shape in the wood, and how to meet it.
func _locked(id: String, at: Vector2) -> void:
	draw_mesh(Paint.hollow(Vector2(50, 48), id.length(), Paint.RIM_DIM), null, Transform2D(0.0, at + Vector2(24.0, LINE * 0.5)))
	Paint.icon(self, icons.icon(id), at + Vector2(24.0, LINE * 0.5), 40.0, Color(0.05, 0.02, 0.05))
	Paint.text(self, Content.UNLOCK_HINT[id], at + Vector2(60.0, LINE * 0.5 + Paint.drop(Paint.S)), Paint.S, Pal.UI)
