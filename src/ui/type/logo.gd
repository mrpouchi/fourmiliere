extends RefCounted
## Solid lettering for the title screen. Any text works; "Fourmilière" is composed by hand:
## a tall F shelters the word, the baseline rolls like a burrow, and the grave accent is an ant
## that walks off with the dot of the i, which is an egg.

const Pal := preload("res://src/kit/pal.gd")
const Glyphs := preload("res://src/ui/type/glyphs.gd")
const Outline := preload("res://src/ui/type/outline.gd")
const Spacing := preload("res://src/ui/type/spacing.gd")
const LetterKit := preload("res://src/ui/type/letter_kit.gd")

const NAME := "Fourmilière"
const WIDTH := 6.6             # the logo spans this many room units, 60 % of the title picture
const TRACK := -40.0           # solid letters stand closer than printed ones
const DEPTH := 230.0
const EDGE := 34.0
const PLATE := 44.0            # how far the dark backing shows around the letters
const FILL := 96.0             # notches of the backing narrower than twice this are filled, so it stays one calm slab
const EGG := Vector3(82, 92, 82)
const EGG_Z := 40.0
const ANT_Z := 64.0            # she stands near the front edge of the letter, clear of the next one
const LEAN := 0.4              # radians the ant climbs: the slope of a grave accent
const ANT := 1.5
const JADE := Color("#4dba88")         # her shell, a little brighter than in play: she is small here
const PRESS := Vector2(0.9, 1.1)   # the word is long: its letters are drawn narrower and taller
const FAT := 10.0              # and get back the weight the narrowing took
## Per letter: glyph, size, height of its foot, turn in degrees, extra space before it.
const COMPOSED := [
	["_logo_F", 1.5, -92, -3.0, 0], ["o", 1.06, 6, 3.0, -272], ["u", 1.0, 40, -2.5, 0], ["r", 1.0, 62, 2.0, 14], ["m", 1.08, 44, -1.5, -18],
	["ı", 1.0, 16, 2.0, 0], ["l", 1.16, -26, -2.5, -8], ["ı", 1.02, -34, 1.5, 8], ["e", 1.14, -22, -2.0, 0], ["r", 1.06, 14, 2.5, 12], ["e", 1.3, 4, 5.0, 8],
]
## The ant, before she is scaled: hips and knees (x, y) of one side, then where the foot lands on the letter.
const LEGS := [[Vector2(-26, 80), Vector2(-52, 118), -62.0], [Vector2(-4, 78), Vector2(66, 126), 170.0]]


## The mesh of [param text], centred on the origin, facing +Z, one surface with vertex colours.
static func mesh(text: String) -> ArrayMesh:
	var k := LetterKit.new()
	var letters := _compose() if text == NAME else _line(text)
	var box := Rect2()
	for i in letters.size():
		var b := Outline.bounds(letters[i])
		box = b if i == 0 else box.merge(b)
	var size := WIDTH / (box.size.x * 0.001) if text == NAME else 1.0
	var mid := box.get_center() * 0.001
	k.push(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(-mid.x, -mid.y, 0) * size))
	var spots := _places(letters) if text == NAME else []
	var extra := []
	if text == NAME:
		for i in 2:
			extra.append(Outline.egg(spots[i], Vector2(EGG.x, EGG.y), 12.0))
		extra.append(Outline.egg(spots[2] + Vector2(40, 105) * ANT, Vector2(190, 84) * ANT, -rad_to_deg(LEAN)))
	_plate(k, letters, extra)
	for i in letters.size():
		var lift := 14.0 * (i % 2)     # neighbours that touch never share a face
		k.letter(letters[i], DEPTH * 0.5 + lift, -DEPTH * 0.5, EDGE, 0.55, Vector2(0.95, 0.4), _amber.bind(Outline.bounds(letters[i])))
	if text == NAME:
		_egg(k, spots[0])
		_egg(k, spots[1])
		_ant(k, spots[2], spots[1])
	k.pop()
	return k.commit()


static func _compose() -> Array:
	var out := []
	var x := 0.0
	for c: Array in COMPOSED:
		var g := Spacing.place(c[0], Outline.draw(c[0], Glyphs.BOOK), "F" if c[0] == "_logo_F" else c[0])
		x += c[4]
		var fat := Outline.grow(Outline.moved(g.shape, Transform2D(0.0, PRESS * float(c[1]), 0.0, Vector2.ZERO)), FAT)
		out.append(Outline.moved(fat, Transform2D(deg_to_rad(c[3]), Vector2(x, c[2]))))
		x += g.advance * c[1] * PRESS.x + TRACK
	return out


## Any other text: the plain drawing, each letter a little out of line.
static func _line(text: String) -> Array:
	var out := []
	var x := 0.0
	for i in text.length():
		if text[i] == " ":
			x += Glyphs.SPACE
			continue
		var g: Dictionary = Spacing.glyph(text[i])
		var turn := deg_to_rad(2.2 * sin(i * 2.4 + 0.7))
		out.append(Outline.moved(g.shape, Transform2D(turn, Vector2(x, 16.0 * sin(i * 1.9)))))
		x += g.advance + TRACK
	return out


## Amber in the light, dark bark down the flanks.
static func _amber(p: Vector3, n: Vector3, k: float, box: Rect2) -> Color:
	var h := clampf((p.y - box.position.y) / box.size.y, 0.0, 1.0)
	if k <= 0.0:
		return Pal.AMBER_DARK.lerp(Pal.BARK_DARK, clampf(-k * 1.8, 0.0, 1.0))
	var face := Pal.FLAME_DARK.lerp(Pal.AMBER, smoothstep(-0.35, 0.42, h)).lerp(Pal.AMBER_LIGHT, smoothstep(0.5, 1.05, h))
	var rim := Pal.AMBER_LIGHT if n.y > 0.0 else Pal.AMBER_DARK
	return face.lerp(rim, (1.0 - k) * absf(n.y) * 0.8)


## One slab of dark bark behind the whole word: it holds the letters together over any background.
static func _plate(k: LetterKit, letters: Array, extra: Array) -> void:
	var s := {"out": [], "in": []}
	for l: Dictionary in letters:
		for o: PackedVector2Array in Outline.grow(l, PLATE + FILL).out:
			Outline.add(s, o)
	for p: PackedVector2Array in extra:
		for o in Geometry2D.offset_polygon(p, PLATE + FILL, Geometry2D.JOIN_ROUND):
			Outline.add(s, o)
	s["in"] = []
	s = Outline.grow(s, -FILL)
	k.letter(s, -DEPTH * 0.36, -DEPTH * 0.95, 26.0, 0.1, Vector2(0.3, 0.0), func(_p: Vector3, n: Vector3, d: float) -> Color:
		return Pal.SHELL_DARK.lerp(Pal.BARK, clampf(1.0 - absf(d) * 1.4, 0.0, 1.0) * (0.35 + 0.65 * maxf(0.0, n.y))))


## Where the pieces that are not letters go: [first egg, stolen egg, feet of the ant], 1/1000 em.
static func _places(letters: Array) -> Array:
	var spots := []
	for i: int in [5, 7]:
		var b := Outline.bounds(letters[i])
		spots.append(Vector2(b.get_center().x, b.end.y + (118.0 if i == 5 else 190.0)))
	var e := Outline.bounds(letters[8])
	spots.append(Vector2(e.get_center().x - 86.0, e.end.y - 4.0))
	return spots


static func _egg(k: LetterKit, at: Vector2) -> void:
	k.push_at(Vector3(at.x, at.y, EGG_Z) * 0.001, Vector3(0, 0, deg_to_rad(12.0)), Vector3.ONE * 0.001)
	k.blob(Vector3.ZERO, EGG, {"seg": 20, "ring": 14, "gloss": 0.6, "glow": 0.85, "uv": Vector2.ZERO,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var s := 1.0 - Outline.EGG * p.y / EGG.y
			return Vector3(p.x * s, p.y, p.z * s),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			return Pal.CREAM_DARK.lerp(Pal.CREAM, smoothstep(-0.9, -0.1, p.y / EGG.y)).lerp(Pal.SILK, smoothstep(0.0, 0.8, p.y / EGG.y))})
	k.pop()


## The grave accent: an ant in profile, reared up on her hind legs with the egg in her jaws and arms.
## Her body is drawn level in 1/1000 em, then leaned like the accent she stands for.
static func _ant(k: LetterKit, feet: Vector2, egg: Vector2) -> void:
	var from := k.mark()
	var lean := Transform2D(-LEAN, Vector2.ONE * ANT, 0.0, feet)
	k.push(Transform3D(Basis(Vector3.BACK, -LEAN).scaled(Vector3.ONE * 0.001 * ANT), Vector3(feet.x, feet.y, ANT_Z) * 0.001))
	k.push_at(Vector3(150, 138, 0), Vector3(0, PI / 2, 0.0))  # turned, so the rings of the belly are true rings
	k.blob(Vector3.ZERO, Vector3(86, 88, 116), _skin(_belly, 30).merged({"glow": 0.5, "ring": 26, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var tail := smoothstep(0.1, 1.0, p.z / 116.0)     # the far end narrows to a point, like a drop
		return Vector3(p.x * (1.0 - 0.42 * tail), p.y * (1.0 - 0.42 * tail) - 12.0 * tail, p.z + 26.0 * tail * tail)}, true))
	k.pop()
	k.blob(Vector3(38, 104, 0), Vector3(20, 32, 22), _skin(Pal.JADE_DARK, 12))
	k.blob(Vector3(2, 100, 0), Vector3(44, 38, 38), _skin(JADE, 16))
	k.blob(Vector3(-46, 112, 0), Vector3(50, 46, 44), _skin(JADE, 16))
	k.push_at(Vector3(-132, 146, 0), Vector3(0, 0, 0.35))
	k.blob(Vector3.ZERO, Vector3(92, 76, 80), _skin(JADE, 24).merged({"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var face := smoothstep(0.1, -1.0, p.x / 92.0)     # the skull is broad, the muzzle narrow
		return Vector3(p.x, p.y * (1.0 - 0.3 * face), p.z * (1.0 - 0.3 * face))}, true))
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(-22, 20, 58.0 * s), Vector3(33, 37, 27), {"col": Pal.EYE, "gloss": 1.0, "seg": 16, "ring": 10, "uv": Vector2.ZERO})
		k.blob(Vector3(-32, 34, 82.0 * s), Vector3(10, 11, 5), {"col": Color.WHITE, "glow": 1.0, "seg": 10, "ring": 6, "uv": Vector2.ZERO})
		_feeler(k, s)
	k.pop()
	k.pop()
	k.push_at(Vector3(0, 0, ANT_Z * 0.001), Vector3.ZERO, Vector3.ONE * 0.001)
	var mouth := lean * Vector2(-204, 112)
	for s: float in [-1.0, 1.0]:
		for leg: Array in LEGS:
			var land := Vector2(feet.x + float(leg[2]), feet.y - pow(float(leg[2]) - 74.0, 2.0) / 640.0 - 4.0)
			_leg(k, lean * (leg[0] as Vector2), lean * (leg[1] as Vector2), land, s, 62.0)
		_leg(k, lean * Vector2(-62, 88), lean * Vector2(-112, 44), egg + Vector2(EGG.x * 0.5, -EGG.y * 0.66), s, 58.0)
		# seen from the side both jaws would hide behind each other: one goes over the egg, one under
		var tip := egg + Vector2(EGG.x * (0.0 if s > 0.0 else 0.2), EGG.y * (0.86 if s > 0.0 else -0.5))
		var bow := mouth.lerp(tip, 0.55) + Vector2(4, 34.0 if s > 0.0 else -30.0)
		k.tube([_deep(mouth + Vector2(30, 10.0 * s), 30.0), _deep(bow, 58.0), _deep(tip, 62.0)], [32.0, 25.0, 5.0],
			{"col": [Pal.BARK, Pal.CREAM_DARK, Pal.BONE], "gloss": 0.7, "glow": 0.2, "seg": 10, "uv": Vector2.ZERO})
	k.pop()
	k.paint(func(_p: Vector3, n: Vector3, c: Color) -> Color:
		return Pal.shade(c, 0.5 + 0.5 * smoothstep(-0.8, 0.3, n.y)).lerp(Color.WHITE, 0.14 * smoothstep(0.5, 1.0, n.y)), from)


## The acid tank: chartreuse with two dark rings and a darker tip, like the heroine's.
static func _belly(_u: float, v: float, _p: Vector3) -> Color:
	var ring := maxf(smoothstep(0.045, 0.02, absf(v - 0.62)), smoothstep(0.045, 0.02, absf(v - 0.38)))
	return Pal.ACID.lerp(Pal.ACID_DEEP, maxf(ring * 0.85, smoothstep(0.24, 0.06, v)))


## An elbowed antenna with a club at its end. Drawn in the space of the head.
static func _feeler(k: LetterKit, s: float) -> void:
	var root := Vector3(-34, 58, 24.0 * s)
	var elbow := Vector3(-22 + 26 * s, 142, 38.0 * s)
	var tip := Vector3(-96 + 34 * s, 172, 52.0 * s)
	k.tube([root, elbow], [13.0, 10.0], _limb([JADE, JADE]))
	k.blob(elbow, Vector3.ONE * 11.5, _skin(JADE, 9))
	k.tube([elbow, tip], [9.0, 13.0], _limb([JADE, Pal.JADE_LIGHT]))
	k.blob(tip, Vector3.ONE * 14.0, _skin(Pal.JADE_LIGHT, 10))


## Two tapered segments and a round knee, as on every creature of the game.
static func _leg(k: LetterKit, hip: Vector2, knee: Vector2, foot: Vector2, s: float, wide: float) -> void:
	var bend := _deep(knee, wide * 1.5 * s)
	k.tube([_deep(hip, 30.0 * s), bend], [27.0, 17.0], _limb([JADE, JADE]))
	k.blob(bend, Vector3.ONE * 19.0, _skin(Pal.JADE_LIGHT, 10))
	k.tube([bend, _deep(foot, wide * s)], [18.0, 8.0], _limb([JADE, Pal.JADE_DARK]))


static func _deep(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


static func _skin(col: Variant, seg: int) -> Dictionary:
	@warning_ignore("integer_division")
	return {"col": col, "gloss": 0.75, "glow": 0.42, "seg": seg, "ring": seg * 2 / 3, "uv": Vector2.ZERO}


static func _limb(col: Array) -> Dictionary:
	return {"col": col, "gloss": 0.5, "glow": 0.42, "seg": 9, "uv": Vector2.ZERO}
