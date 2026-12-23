extends "res://src/ui/hud/piece.gd"
## Bottom centre: what lies on the pedestal or the stand the queen is looking at. Name, rarity and
## effect are always read before taking. Below it, or alone, the line of advice.

const TALL := 90.0
const WIDE := 632.0
const LEFT := 134.0           # column of the picture and the rarity
const RIGHT := 146.0          # column of the price and of the family
const FINE := Paint.S - 2      # for the rarity, and for the few long descriptions
const COME := 0.16
const LEAVE := 0.1
const GOODS := {
	"heart": ["Coeur", "Rend un coeur tout de suite."],
	"egg": ["Oeuf", "Éclot en une nouvelle ouvrière."],
	"key": ["Clé", "Ouvre un coffre."],
}
## Advice worth showing in place of the description: it answers a refused purchase.
const REFUSALS := [Content.HINTS.poor, Content.HINTS.heart]
const ON_TOUCH := {
	Content.HINTS.aim: "Pouce droit appuyé : tu vises l'ennemi le plus proche",
	Content.HINTS.aim_swarm: "Pouce droit appuyé : l'essaim attaque près de ton doigt",
	Content.HINTS.dash: "L'aile : dash pour esquiver",
	Content.HINTS.lay: "L'oeuf : pondre (%d nourriture)",
}

var _offer = null
var _open := 0.0
var _hop := 0.0
var _no := 0.0
var _advice := ""
var _advice_a := 0.0


func begin(new_run) -> void:
	super(new_run)
	_offer = null
	_open = 0.0
	_advice = ""
	_advice_a = 0.0


func cue(what: StringName, _data: Dictionary) -> void:
	if what == &"denied" and _offer != null:
		_no = 0.35


func _mark() -> Array:
	return [run.food, run.items.size(), run.hint_text(), Touch.in_use()]


func _stir(dt: float) -> bool:
	var near = run.near_offer() if run.trans == null and run.fade == null and run.dying <= 0.0 else null
	if near != null:
		if _offer != near:
			_hop = COME
		_offer = near
		_open = minf(1.0, _open + dt / COME)
	else:
		_open = maxf(0.0, _open - dt / LEAVE)
	_hop = maxf(0.0, _hop - dt)
	_no = maxf(0.0, _no - dt)
	var words: String = run.hint_text()
	if words != "" and (words == _advice or _advice_a <= 0.0):
		_advice = words
		_advice_a = minf(1.0, _advice_a + dt / COME)
	elif _advice_a > 0.0:
		_advice_a = maxf(0.0, _advice_a - dt / LEAVE)
	else:
		_advice = ""
	return (_open > 0.0 and _open < 1.0) or _hop > 0.0 or _no > 0.0 or (_advice_a > 0.0 and _advice_a < 1.0)


func _draw() -> void:
	modulate.a = 1.0
	if _open > 0.0 and _offer != null:
		_panel()
	elif _advice != "":
		_hint()


# ---- The offer ----------------------------------------------------------------------------
func _panel() -> void:
	var it: Dictionary = Content.ITEMS.get(_offer.item, {}) if _offer.item != "" else {}
	var tone: Color = Pal.RARITY[it.rarity] if not it.is_empty() else Paint.RIM
	var wide := minf(WIDE, safe.size.x - 24.0)
	var x := roundf(size.x * 0.5 - wide * 0.5 + sin(_no * 55.0) * 14.0 * _no)
	var y := roundf(safe.end.y + 6.0 - TALL + (1.0 - Paint.land(_open)) * 70.0 - 5.0 * sin(_hop / COME * PI))
	Paint.plate(self, Rect2(x, y, wide, TALL), 7, tone)
	var shop: bool = _offer.kind == "shop"
	var family := Content.family_of(_offer.item) if not it.is_empty() else ""
	var aside := shop or family != ""
	Paint.icon(self, icons.icon(_offer.item if not it.is_empty() else _offer.what), Vector2(x + LEFT * 0.5 + 5.0, y + (36.0 if not it.is_empty() else TALL * 0.5)), 64.0)
	var left := x + LEFT
	var room := wide - LEFT - (RIGHT + 18.0 if aside else 20.0)
	var name_: String = it.name if not it.is_empty() else GOODS[_offer.what][0]
	var size_ := Paint.M if Paint.width(name_, Paint.M) <= room else Paint.M - 4
	var words: String = GOODS[_offer.what][1] if it.is_empty() else Paint.effect(it)
	var top := y + (30.0 if run.hint_text() not in REFUSALS and Paint.break_lines(words, Paint.S, room).size() > 1 else 40.0)
	Paint.text(self, name_, Vector2(left, top), size_, Pal.UI)
	if not it.is_empty():
		Paint.text(self, Content.RARITY[it.rarity], Vector2(x + LEFT * 0.5 + 5.0, y + TALL - 12.0), FINE, tone, 0.5)
		var kind := "à la main" if it.has("active") else ("compagnon" if it.has("fam") else "")
		Paint.text(self, kind, Vector2(left + Paint.width(name_, size_) + 12.0, top), Paint.S, Pal.UI_DIM)
	_effect(words, Vector2(left, top + 24.0), room)
	if aside:
		Paint.scratch(self, Vector2(x + wide - RIGHT - 12.0, y + 14.0), Vector2(x + wide - RIGHT - 12.0, y + TALL - 14.0))
	if shop:
		_price(Vector2(x + wide - RIGHT, y + (36.0 if family != "" else 44.0)))
	if family != "":
		_family(family, Vector2(x + wide - RIGHT, y + (66.0 if shop else 33.0)))


func _effect(words: String, at: Vector2, room: float) -> void:
	var advice: String = run.hint_text()
	if advice in REFUSALS:
		Paint.text(self, advice, at, Paint.S, Paint.NO)
		return
	var fits := Paint.break_lines(words, Paint.S, room).size() <= 2
	Paint.para(self, words, at, Paint.S if fits else FINE, Pal.UI, room)


func _price(at: Vector2) -> void:
	var enough: bool = run.food >= _offer.price
	Paint.icon(self, icons.icon("food"), at + Vector2(14.0, -9.0), 34.0)
	Paint.text(self, str(_offer.price), at + Vector2(38.0, 3.0), Paint.L, Pal.GOLD if enough else Paint.NO)


## Three drops: those the queen has, then the one this item would add.
func _family(f: String, at: Vector2) -> void:
	var have := Paint.family_count(run, f)
	var done: bool = f in run.transforms
	for i in 3:
		var p := at + Vector2(8.0 + i * 19.0, 0.0)
		Paint.socket(self, p, 7.0)
		if i < have or done:
			Paint.resin(self, p, 7.0, Paint.FAMILY[f][1])
		elif i == have:
			Paint.resin(self, p, 3.0, Paint.FAMILY[f][1])
	var name_: String = Paint.FAMILY[f][0]
	if _offer.kind == "shop":
		Paint.text(self, name_, at + Vector2(58.0, Paint.drop(Paint.S)), Paint.S, Pal.UI)
	else:
		Paint.text(self, "%s %d/3" % [name_, 3 if done else have], at + Vector2(0.0, 30.0), Paint.S, Pal.UI)


# ---- Advice -------------------------------------------------------------------------------
## The line of advice; "Touche : quoi faire" is drawn as an engraved key and its effect.
func _hint() -> void:
	var words := _advice
	if Touch.in_use():
		for plain: String in ON_TOUCH:
			if words == plain or (plain == Content.HINTS.lay and words == plain % run.lay_cost()):
				words = ON_TOUCH[plain] if not "%d" in ON_TOUCH[plain] else ON_TOUCH[plain] % run.lay_cost()
	var parts := words.split(" : ", true, 1)
	var key := parts[0] if parts.size() == 2 and not Touch.in_use() else ""
	var rest := parts[1][0].to_upper() + parts[1].substr(1) if key != "" else words
	var base := safe.end.y - 14.0 + (1.0 - _advice_a) * 10.0
	var gap := Paint.key_width(key) + 10.0 if key != "" else 0.0
	var x := size.x * 0.5 - (gap + Paint.width(rest, Paint.S)) * 0.5
	modulate.a = _advice_a
	if key != "":
		Paint.key(self, key, Vector2(x, base - Paint.drop(Paint.S)))
	Paint.text(self, rest, Vector2(x + gap, base), Paint.S, Pal.UI, 0.0, true)
