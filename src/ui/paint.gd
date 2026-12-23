extends RefCounted
## The hand that draws the interface: type, plates of dark bark, resin, wax and bone. Every screen
## goes through here, so one change of measure or colour changes them all.
##
## Text is placed by its baseline: a layout then survives a change of font. Shapes are cut once
## into small meshes (see carve.gd) and kept.

const Carve := preload("res://src/ui/carve.gd")
const Glyphs := preload("res://src/ui/glyphs.gd")
const Heads := preload("res://src/ui/heads.gd")
const Pal := preload("res://src/kit/pal.gd")
const TYPE_PATH := "res://src/ui/type.gd"

## The four sizes of type.
const S := 18
const M := 24
const L := 34
const XL := 58
## Height of a capital letter, as a share of the size.
const CAP := 0.66
const EDGE := 16.0            # nothing important comes closer to the border of the screen

const FACE := Color("#2a1a1e")          # bark seen from the front
const FACE_LIT := Color("#46292a")      # the same under the cursor
const SIDE := Color("#0e070d")          # the thickness of a plate
const RIM := Color("#b98a5c")           # fresh wood along a cut
const RIM_DIM := Color("#6b4a3c")
const LINE := Color("#140a12")          # outline of letters over the game
const NO := Color("#ff7a5c")            # what cannot be done, over dark bark

## The three families of items: name and colour.
const FAMILY := {"venin": ["Venin", Pal.VENOM], "vol": ["Vol", Pal.COBALT_LIGHT], "colonie": ["Colonie", Pal.AMBER]}

const LIGATURES := {"oeu": "œu", "Oeu": "Œu", "Oei": "Œi", "'": "’", " :": " :", " !": " !", " ?": " ?", " %": " %"}
const CHEWED := 56.0          # smaller plates have four plain corners
const KEPT := 260             # meshes kept before the drawer is emptied

## Tools set this to left, top, right, bottom margins to see a phone's notch on a computer.
static var forced_insets: Variant = null

static var _font: Font
static var _cuts := {}
static var _broken := {}      # paragraphs already cut into lines


# ---- Type ---------------------------------------------------------------------------------
## The game's own font, or Godot's while it is missing.
static func font() -> Font:
	if _font == null:
		_font = ThemeDB.fallback_font
		if ResourceLoader.exists(TYPE_PATH):
			var type: Script = load(TYPE_PATH)
			if type != null and type.can_instantiate():
				_font = type.call("font")
	return _font


## French typography: ligatures, curly apostrophes, and the space kept before a colon or a percent sign.
static func fr(text: String) -> String:
	for plain: String in LIGATURES:
		if plain in text and font().has_char(LIGATURES[plain].unicode_at(0)):
			text = text.replace(plain, LIGATURES[plain])
	if "%" in text:
		for n in 10:
			text = text.replace("%d%%" % n, "%d\u00a0%%" % n)
	return text


static func width(text: String, size: int) -> float:
	return font().get_string_size(fr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Writes one line with its baseline at [param at]. [param align]: 0 starts there, 0.5 is centred
## on it, 1 ends there. [param line] draws a dark outline, for text over the game.
static func text(ci: CanvasItem, words: String, at: Vector2, size: int, col: Color, align := 0.0, line := false) -> void:
	if words == "" or col.a <= 0.0:
		return
	var t := fr(words)
	var p := at
	if align > 0.0:
		p.x -= font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * align
	if line:
		font().draw_string_outline(ci.get_canvas_item(), p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(size * 0.16) + 4, Color(LINE, col.a))
	font().draw_string(ci.get_canvas_item(), p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## Distance from the middle of a line of capitals to its baseline.
static func drop(size: int) -> float:
	return roundf(size * CAP * 0.5)


## Cuts [param words] into lines no wider than [param room], as even as possible: no word is left
## alone on the last line, and a number stays with what it counts.
static func break_lines(words: String, size: int, room: float) -> PackedStringArray:
	var name_ := [words, size, room]
	if not _broken.has(name_):
		if _broken.size() > KEPT:
			_broken.clear()
		var best := _fill_lines(words, size, room)
		var tight := room
		while best.size() > 1 and tight > room * 0.55:
			tight -= room * 0.03
			var other := _fill_lines(words, size, tight)
			if other.size() > best.size() or Array(other).any(func(l: String) -> bool: return width(l, size) > room):
				break
			best = other
		_broken[name_] = best
	return _broken[name_]


static func _fill_lines(words: String, size: int, room: float) -> PackedStringArray:
	var out := PackedStringArray()
	var now := ""
	for word in words.split(" ", false):
		var longer := word if now == "" else now + " " + word
		if now != "" and width(longer, size) > room and not word in [":", "!", "?", "%"]:
			var kept := now.get_slice(" ", now.get_slice_count(" ") - 1)
			if kept.is_valid_int() and kept != now:
				out.append(now.trim_suffix(" " + kept))
				now = kept + " " + word
			else:
				out.append(now)
				now = word
		else:
			now = longer
	if now != "":
		out.append(now)
	return out


## Writes a paragraph; returns the baseline of the line that would follow.
static func para(ci: CanvasItem, words: String, at: Vector2, size: int, col: Color, room: float, align := 0.0, line := false) -> float:
	var y := at.y
	for l in break_lines(words, size, room):
		text(ci, l, Vector2(at.x, y), size, col, align, line)
		y += lead(size)
	return y


## Distance between two baselines.
static func lead(size: int) -> float:
	return roundf(size * 1.3)


## Seconds as a clock shows them.
static func clock(seconds: float) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


# ---- Items --------------------------------------------------------------------------------
## What an item does, without the words that its label already says.
static func effect(it: Dictionary) -> String:
	var words: String = it.desc
	var cut := words.find(" : ") if words.begins_with("Objet actif") or words.begins_with("Compagnon") else -1
	if cut < 0:
		return words
	words = words.substr(cut + 3)
	return words[0].to_upper() + words.substr(1)


## How many items of a family the queen has, the one in her hands included.
static func family_count(run, family: String) -> int:
	var n := 0
	for id: String in run.Content.FAMILY[family]:
		n += 1 if run.owns(id) else 0
	return n


# ---- Screen -------------------------------------------------------------------------------
## The part of the screen free of notches and rounded corners, less the usual margin.
static func safe(view: Control) -> Rect2:
	var full := Rect2(Vector2.ZERO, view.size)
	var m: Variant = forced_insets
	if m == null and OS.has_feature("mobile"):
		var free := DisplayServer.get_display_safe_area()
		var win := Vector2(DisplayServer.window_get_size())
		var k := full.size / win.max(Vector2.ONE)
		m = Vector4(free.position.x * k.x, free.position.y * k.y, (win.x - free.end.x) * k.x, (win.y - free.end.y) * k.y)
	if m == null:
		m = Vector4.ZERO
	return full.grow_individual(-maxf(EDGE, m.x), -maxf(EDGE, m.y), -maxf(EDGE, m.z), -maxf(EDGE, m.w))


## 0 to 1 with a small overshoot, for things that land.
static func land(k: float) -> float:
	var x := clampf(k, 0.0, 1.0) - 1.0
	return 1.0 + 2.4 * x * x * x + 1.4 * x * x


## 0 to 1, fast then slow.
static func ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


# ---- Cut shapes ---------------------------------------------------------------------------
static func _kept(name: Array, make: Callable) -> ArrayMesh:
	if not _cuts.has(name):
		if _cuts.size() > KEPT:
			_cuts.clear()
		var c := Carve.new()
		make.call(c)
		_cuts[name] = c.commit()
	return _cuts[name]


static func _dice(salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(salt * 7919 + 13)
	return r


## The outline of a plate, clockwise. The long sides follow the grain and are nearly straight; the ends
## are sawn a little askew; one corner, and one end of the tall plates, is chewed by mandibles.
static func outline(size: Vector2, salt: int, corner: float, chewed := true) -> PackedVector2Array:
	var r := _dice(salt)
	var small := minf(size.x, size.y)
	var skew := clampf(small * 0.05, 0.6, 5.0)
	var eaten := posmod(salt, 4)          # the corner that is chewed
	var pts := PackedVector2Array()
	for side in 4:
		var long := size.x if side % 2 == 0 else size.y
		var turn := Transform2D(side * PI * 0.5, [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)][side])
		var cut := corner * r.randf_range(0.7, 1.4)
		var half := PackedVector2Array()
		if chewed and side == eaten and small >= CHEWED:
			var wide := clampf(small * 0.22, 13.0, 30.0)
			half.append_array(_bites(Vector2(0.0, wide * r.randf_range(0.9, 1.1)), Vector2(wide * r.randf_range(1.4, 1.8), 0.0), 3 if small > 100.0 else 2, r))
		else:
			half.append(Vector2(0.0, cut * 0.9))
			half.append(Vector2(cut, 0.0))
		if side % 2 == 0:
			var cuts := int(long / r.randf_range(110.0, 170.0))
			for j in cuts:
				half.append(Vector2(long * (j + r.randf_range(0.7, 1.3)) / (cuts + 1.0), r.randf_range(-0.2, 0.4) * skew))
		elif chewed and long >= 200.0 and side == (3 if eaten in [1, 2] else 1):
			var from := long * r.randf_range(0.2, 0.6)
			half.append_array(_bites(Vector2(from, 0.0), Vector2(from + r.randf_range(40.0, 56.0), 0.0), 3, r))
		else:
			half.append(Vector2(long * r.randf_range(0.4, 0.6), r.randf_range(0.3, 1.0) * skew))
		pts.append_array(turn * half)
	return pts


## The scalloped edge that mandibles leave on a leaf: [param n] uneven crescents from one point to
## another, hollowed to the right of the way.
static func _bites(from: Vector2, to: Vector2, n: int, r: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array([from])
	var at := from
	for i in n:
		var end := to if i == n - 1 else from.lerp(to, (i + r.randf_range(0.8, 1.2)) / n)
		var chord := end - at
		var into := -chord.orthogonal() * r.randf_range(0.34, 0.44)
		for j in range(1, 6):
			pts.append(at + chord * (j / 6.0) + into * sin(j / 6.0 * PI))
		pts.append(end)
		at = end
	return pts


## A shape that changes at every frame; for the others, glyphs and plates are kept.
static func shape(ci: CanvasItem, points: PackedVector2Array, col: Color) -> void:
	var c := Carve.new()
	c.poly(points, col)
	c.spill(ci)


## A plate of dark bark. [param rim] is the colour of the fresh cut around it.
static func plate(ci: CanvasItem, rect: Rect2, salt: int, rim := RIM, face := FACE) -> void:
	var size := rect.size.round()
	var mesh := _kept(["plate", size, salt, rim, face], func(c: Carve) -> void: _cut_plate(c, size, salt, rim, face))
	ci.draw_mesh(mesh, null, Transform2D(0.0, rect.position.round()))


static func _cut_plate(c: Carve, size: Vector2, salt: int, rim: Color, face: Color) -> void:
	var r := _dice(salt + 99)
	var small := minf(size.x, size.y)
	var out := outline(size, salt, clampf(small * 0.12, 3.0, 10.0))
	c.poly(Transform2D(0.0, Vector2(0, clampf(small * 0.07, 2.0, 5.0))) * out, SIDE)
	c.poly(out, Pal.shade(rim, 0.6))
	for lit in Geometry2D.intersect_polygons(out, Transform2D(0.0, Vector2(-0.8, -1.3)) * out):
		c.poly(lit, rim)
	var thick := Transform2D(0.0, Vector2(0.72, 1.0), 0.0, Vector2.ZERO)      # wood shows more across the grain
	for inner in Geometry2D.offset_polygon(thick * out, -2.0, Geometry2D.JOIN_MITER):
		c.poly(thick.affine_inverse() * inner, face)
	if small >= 40.0:
		_cut_grain(c, size, r, face)


## Fissures of the bark, each with a lit lower lip. They stay near the border: the middle is for words.
static func _cut_grain(c: Carve, size: Vector2, r: RandomNumberGenerator, face: Color) -> void:
	for y: float in [7.0, size.y - 8.0]:
		for i in maxi(1, int(size.x / 260.0)):
			var long := minf(size.x * r.randf_range(0.2, 0.4), 150.0)
			var x := r.randf_range(size.x * 0.12, size.x * 0.88 - long)
			_fissure(c, Vector2(x, y), long, r, face)
	for right: bool in [false, true]:
		var y := r.randf_range(0.34, 0.5) * minf(size.y, 60.0)
		while y < size.y - 16.0:
			var long := minf(r.randf_range(8.0, 22.0), size.x * 0.12)
			_fissure(c, Vector2(size.x - 6.0 - long if right else 6.0, y), long, r, face)
			y += r.randf_range(34.0, 92.0)


static func _fissure(c: Carve, at: Vector2, long: float, r: RandomNumberGenerator, face: Color) -> void:
	var to := at + Vector2(long, r.randf_range(-1.2, 1.2))
	var bend := r.randf_range(-1.4, 1.4)
	c.nick(at + Vector2(0, 1.6), to + Vector2(0, 1.6), 2.0, face.lightened(0.09), bend)
	c.nick(at, to, 2.4, Pal.shade(face, 0.55), bend)


## A round plate, a slice of a branch with its rings, centred on the origin.
static func disc(ci: CanvasItem, r: float, salt: int, rim := RIM, face := FACE) -> void:
	ci.draw_mesh(_kept(["disc", r, salt, rim, face], func(c: Carve) -> void:
		var dice := _dice(salt)
		var a := dice.randf() * TAU
		var out := _slice(r, a, 0.022)
		c.poly(Transform2D(0.0, Vector2(0, 4.0)) * out, SIDE)
		c.poly(out, Pal.shade(rim, 0.6))
		c.poly(Transform2D(0.0, Vector2.ONE * (1.0 - 1.0 / r), 0.0, Vector2(-0.4, -0.8)) * out, rim)
		c.poly(_slice(r - clampf(r * 0.08, 2.4, 4.0), a, 0.03), face)
		if r > 36.0:
			for k: float in [0.8, 0.62]:
				var circle := _slice(r * k, a + k, 0.035)
				c.line(circle.slice(0, 22), 1.5, face.lightened(0.08))
				c.line(circle.slice(25, 37), 1.5, face.lightened(0.08))
			var way := Vector2.from_angle(a)
			c.nick(way * r * 0.66, way * r * 0.95, 3.0, Pal.shade(face, 0.55))), null, Transform2D.IDENTITY)


## A circle that grew in a tree: never quite round.
static func _slice(r: float, a: float, wobble: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 40:
		var t := i * TAU / 40
		pts.append(Vector2.from_angle(t) * r * (1.0 + wobble * (sin(t * 2.0 + a) + 0.6 * sin(t * 5.0 + a * 2.0))))
	return pts


## A ring in four uneven strokes, centred on the origin.
static func ring(ci: CanvasItem, r: float, thick: float, col: Color) -> void:
	ci.draw_mesh(_kept(["ring", r, thick, col], func(c: Carve) -> void:
		for q in 4:
			var pts := PackedVector2Array()
			var wid := PackedFloat32Array()
			for i in 13:
				pts.append(Vector2.from_angle(q * PI * 0.5 + 0.12 + i / 12.0 * (PI * 0.5 - 0.24)) * r)
				wid.append(thick * (0.5 + 0.5 * sin(i / 12.0 * PI)))
			c.line(pts, wid, col)), null, Transform2D.IDENTITY)


## The dash: a wing [param tall] units high, hollow, that fills with resin from the root as
## [param k] goes to 1 and turns to bone once it can beat.
static func wing_gauge(ci: CanvasItem, at: Vector2, tall: float, k: float) -> void:
	glyph(ci, &"wing", at, tall, FACE_LIT, true)
	if k >= 1.0:
		glyph(ci, &"wing", at, tall, Pal.UI)
		glyph(ci, &"veins", at, tall, Pal.CREAM_DARK)
		return
	var reach := tall * 1.2 * (2.0 * k - 1.0)
	var filled := PackedVector2Array([Vector2(-tall * 2.0, -tall), Vector2(reach, -tall), Vector2(reach, tall), Vector2(-tall * 2.0, tall)])
	for w in Glyphs.wings():
		for part in Geometry2D.intersect_polygons(Transform2D(0.0, Vector2.ONE * tall, 0.0, Vector2.ZERO) * w, filled):
			shape(ci, Transform2D(0.0, at) * part, Pal.AMBER)
	glyph(ci, &"veins", at, tall, LINE)


## A drop of resin. [param r] is its radius.
static func resin(ci: CanvasItem, at: Vector2, r: float, col := Pal.AMBER, grow := 1.0) -> void:
	var mesh := _kept(["resin", r, col], func(c: Carve) -> void:
		var body := PackedVector2Array()
		for i in 22:
			var a := i * TAU / 22
			body.append(Vector2(cos(a) * 0.94, sin(a)) * r * (1.0 + 0.1 * maxf(0.0, -sin(a)) + 0.04 * sin(a * 3.0 + 1.0)))
		c.poly(Transform2D(0.0, Vector2.ONE * (1.0 + 2.0 / r), 0.0, Vector2(0, 0.6)) * body, SIDE)
		c.poly(body, Pal.shade(col, 0.62))
		c.poly(Transform2D(0.0, Vector2.ONE * 0.84, 0.0, Vector2(-r * 0.06, -r * 0.1)) * body, col)
		c.oval(Vector2(-r * 0.3, -r * 0.42), Vector2(r * 0.3, r * 0.19), Color(1, 1, 1, 0.85), -0.5))
	ci.draw_mesh(mesh, null, Transform2D(0.0, Vector2.ONE * grow, 0.0, at))


## The empty hole a drop of resin would fill.
static func socket(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_mesh(_kept(["socket", r], func(c: Carve) -> void:
		c.oval(Vector2(0, 0.9), Vector2.ONE * (r + 0.6), RIM_DIM)
		c.oval(Vector2.ZERO, Vector2.ONE * r, SIDE)), null, Transform2D(0.0, at))


## A chip of bone engraved with the name of a key; its left middle is at [param at]. Returns its width.
static func key(ci: CanvasItem, label: String, at: Vector2, size := S, dim := false) -> float:
	var wide := key_width(label, size)
	var tall := roundf(size * 1.3)
	var bone := Pal.BONE if not dim else Pal.UI_DIM
	ci.draw_mesh(_kept(["key", wide, tall, bone], func(c: Carve) -> void:
		var o := outline(Vector2(wide, tall), int(wide), 4.0, false)
		c.poly(Transform2D(0.0, Vector2(0, 2.5)) * o, SIDE)
		c.poly(o, Pal.shade(bone, 0.66))
		c.poly(Transform2D(0.0, Vector2(1.0 - 2.4 / wide, 1.0 - 4.0 / tall), 0.0, Vector2(1.2, 0.8)) * o, bone)), null, Transform2D(0.0, Vector2(at.x, at.y - tall * 0.5)))
	text(ci, label, Vector2(at.x + wide * 0.5, at.y + drop(size) - 0.5), size, Pal.WASP_DARK, 0.5)
	return wide


static func key_width(label: String, size := S) -> float:
	return roundf(maxf(size * 1.3, width(label, size) + size * 0.75))


## The letter printed on this keyboard for the physical key [param code] (Z, not W, on a French one).
static func key_name(code: Key) -> String:
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code)).to_upper()


## A picture from icons.gd centred on [param at].
static func icon(ci: CanvasItem, tex: Texture2D, at: Vector2, size: float, tint := Color.WHITE) -> void:
	ci.draw_texture_rect(tex, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)


## A small hollow in the earth, for the map; centred on the origin.
static func hollow(size: Vector2, salt: int, col: Color) -> ArrayMesh:
	return _kept(["hollow", size, salt, col], func(c: Carve) -> void:
		var r := _dice(salt)
		var phase := r.randf() * TAU
		var pts := PackedVector2Array()
		for i in 18:
			var a := i * TAU / 18
			var way := Vector2.from_angle(a)
			var k := 1.0 + 0.09 * sin(a * 2.0 + phase) + 0.05 * sin(a * 3.0 + phase * 2.0)
			pts.append(Vector2(signf(way.x) * sqrt(absf(way.x)), signf(way.y) * sqrt(absf(way.y))) * size * 0.5 * k)
		c.poly(pts, col))


## A cut across the page: a thin uneven stroke that parts two groups.
static func scratch(ci: CanvasItem, from: Vector2, to: Vector2, col := RIM_DIM) -> void:
	var span := (to - from).round()
	ci.draw_mesh(_kept(["scratch", span, col], func(c: Carve) -> void: c.nick(Vector2.ZERO, span, 2.6, col, 1.2)), null, Transform2D(0.0, from.round()))


## The carved head of the ant [param id], [param tall] units high.
static func head(ci: CanvasItem, id: String, at: Vector2, tall: float, grow := 1.0, tint := Color.WHITE) -> void:
	ci.draw_mesh(_kept(["head", id, tall], func(c: Carve) -> void: Heads.cut(c, id, tall)), null, Transform2D(0.0, Vector2.ONE * grow, 0.0, at), tint)


## A small carved sign centred on [param at]; [param size] is about its height. See glyphs.gd.
static func glyph(ci: CanvasItem, name: StringName, at: Vector2, size: float, col: Color, line := false) -> void:
	var mesh := _kept(["glyph", name, size, col, line], func(c: Carve) -> void:
		if line:
			Glyphs.cut(c, name, size, LINE, 3.0)
		Glyphs.cut(c, name, size, col, 0.0))
	ci.draw_mesh(mesh, null, Transform2D(0.0, at))
