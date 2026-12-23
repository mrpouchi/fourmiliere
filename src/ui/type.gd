extends RefCounted
## The lettering of the game: the typeface "Mandibule", drawn by code, and its solid letters.
## [method font] gives a Font for every kind of text; [method title_mesh] gives 3D letters.

const Jobs := preload("res://src/kit/jobs.gd")
const Glyphs := preload("res://src/ui/type/glyphs.gd")
const Spacing := preload("res://src/ui/type/spacing.gd")
const Logo := preload("res://src/ui/type/logo.gd")
const TrueType := preload("res://src/ui/type/truetype.gd")

const ASCENT := 890.0         # room above the baseline, accents on capitals included, 1/1000 em
const DESCENT := 225.0
const TASKS := 8
const FIELD := 48              # height of an em in the distance field, in texels

static var _font: FontFile
static var _solid := {}         # text -> ArrayMesh


## The typeface. Built once (a fraction of a second), then shared.
static func font() -> Font:
	if _font == null:
		_font = FontFile.new()
		_font.data = _bytes()
		_font.hinting = TextServer.HINTING_NONE
		_font.multichannel_signed_distance_field = true
		_font.msdf_size = FIELD
		_font.msdf_pixel_range = 24
		_font.allow_system_fallback = false
	return _font


## Prepares every character in the background. Without it the engine draws the distance field of a
## character the first time it shows (3 to 5 ms each), which a screen full of new text would feel.
static func warm() -> void:
	font()
	Jobs.run(func() -> void:
		for c: String in _font.get_supported_chars():
			if Jobs.stopping:
				return
			_font.render_glyph(0, Vector2i(FIELD, 0), _font.get_glyph_index(FIELD, c.unicode_at(0), 0))
			OS.delay_msec(2))  # lets the main thread take the font's lock between two characters


## [param text] as thick amber letters: one surface with vertex colours, for Mats.solid(). Centred on the
## origin, facing +Z. 1 em is 1 unit, except "Fourmilière", the logo, which is 6.6 units wide.
static func title_mesh(text: String) -> ArrayMesh:
	if not _solid.has(text):
		_solid[text] = Logo.mesh(text)
	return _solid[text]


static func _bytes() -> PackedByteArray:
	var names := []
	for n: String in Glyphs.BOOK:
		if n.length() == 1:
			names.append(n)
	names.append_array(Glyphs.COMPOSED.keys())
	var glyphs := []
	glyphs.resize(names.size())
	_share(names.size(), func(i: int) -> void: glyphs[i] = Spacing.glyph(names[i]))
	var kerning := _kern(names, glyphs)
	for space: Array in [[0x20, Glyphs.SPACE], [0xA0, Glyphs.SPACE], [0x202F, Glyphs.SPACE * 0.6]]:
		glyphs.append({"code": space[0], "advance": space[1], "shape": {"out": [], "in": []}})
	return TrueType.write("Mandibule", glyphs, kerning, ASCENT, DESCENT)


## Runs [param work](i) for every i below [param n], spread over the worker threads.
static func _share(n: int, work: Callable) -> void:
	var ids := []
	for t in TASKS:
		ids.append(Jobs.run(func() -> void:
			for i in range(t, n, TASKS):
				if Jobs.stopping:
					return
				work.call(i)))
	for id: int in ids:
		Jobs.wait(id)


static func _kern(names: Array, glyphs: Array) -> Dictionary:
	var sides := glyphs.map(Spacing.profile)
	var rows := []
	rows.resize(names.size())
	_share(names.size(), func(i: int) -> void:
		var row := {}
		if not names[i] in Glyphs.FIGURES:
			for j in names.size():
				if names[j] in Glyphs.FIGURES:
					continue
				var k := Spacing.pair(sides[i][1], sides[j][0])
				if k != 0.0:
					row[Vector2i(i, j)] = k
		rows[i] = row)
	var out := {}
	for row: Dictionary in rows:
		out.merge(row)
	return out
