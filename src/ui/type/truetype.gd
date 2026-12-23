extends RefCounted
## Writes outlines as a TrueType font in memory, so the engine's own text machinery (hinting,
## distance fields, outlines, kerning, wrapping) works on letters that exist only as code.
##
## Input glyph: {"code": int, "advance": float, "shape": Dictionary from outline.gd} in 1/1000 em.

const EM := 4000               # finer than the drawings, so rounding never shows
const HALF := 2000
const SCALE := EM / 1000.0 * 1.0667   # the drawings fill the em a little better at this size
## The engine's distance-field glyphs come out 64/60 too large and almost a texel too high (measured
## on 4.7.2 against its ordinary glyphs), so the outlines are written that much smaller and lower.
const INK := SCALE * 60.0 / 64.0
const SINK := Vector2(0, -12)
const CORNER := 0.75           # cosine of the turn above which a point stays a real corner
const APART := 24.0             # square of the least distance between two points


## The bytes of the font. [param kerning] maps Vector2i(left index, right index) to 1/1000 em, where
## an index is the position in [param glyphs]; glyph 0 of the file is the empty "missing" glyph.
static func write(family: String, glyphs: Array, kerning: Dictionary, ascent: float, descent: float) -> PackedByteArray:
	var glyf := _buffer()
	var loca := _buffer()
	var hmtx := _buffer()
	var box := Rect2()
	var most_points := 0
	var most_contours := 0
	loca.put_u32(0)
	hmtx.put_u16(HALF)
	hmtx.put_16(0)
	for g: Dictionary in glyphs:
		loca.put_u32(glyf.get_position())
		var info := _glyph(glyf, g.shape)
		most_points = maxi(most_points, info.points)
		most_contours = maxi(most_contours, info.contours)
		box = box.merge(info.box)
		hmtx.put_u16(roundi(g.advance * SCALE))
		hmtx.put_16(roundi((info.box as Rect2).position.x))
	loca.put_u32(glyf.get_position())
	var count := glyphs.size() + 1
	var tables := {
		"OS/2": _os2(ascent, descent), "cmap": _cmap(glyphs), "glyf": glyf.data_array, "head": _head(box),
		"hhea": _hhea(count, ascent, descent), "hmtx": hmtx.data_array, "kern": _kern(kerning), "loca": loca.data_array,
		"maxp": _maxp(count, most_points, most_contours), "name": _name(family), "post": _post(),
	}
	return _assemble(tables)


static func _buffer() -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.big_endian = true
	return b


## One simple glyph. Polygon points become curve handles (the curve passes through the middle of every
## side), which turns the dense polygon into a truly smooth outline; only sharp corners are kept.
static func _glyph(b: StreamPeerBuffer, shape: Dictionary) -> Dictionary:
	var contours: Array = shape.out + shape["in"]
	if contours.is_empty():
		return {"points": 0, "contours": 0, "box": Rect2()}
	var pts := PackedVector2Array()
	var flags := PackedByteArray()
	var ends := PackedInt32Array()
	for c: PackedVector2Array in contours:
		var q := thin(c)
		var n := q.size()
		for i in n:
			var p := q[n - 1 - i]  # TrueType winds outer contours clockwise
			var before := (p - q[(n - i) % n]).normalized()
			var after := (q[(2 * n - 2 - i) % n] - p).normalized()
			pts.append(((p + SINK) * INK).round())
			flags.append(1 if before.dot(after) < CORNER else 0)
		ends.append(pts.size() - 1)
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	b.put_16(ends.size())
	for v: float in [lo.x, lo.y, hi.x, hi.y]:
		b.put_16(int(v))
	for e in ends:
		b.put_u16(e)
	b.put_u16(0)
	b.put_data(flags)
	var last := 0
	for p in pts:
		b.put_16(int(p.x) - last)
		last = int(p.x)
	last = 0
	for p in pts:
		b.put_16(int(p.y) - last)
		last = int(p.y)
	while b.get_position() % 4 != 0:
		b.put_u8(0)
	return {"points": pts.size(), "contours": ends.size(), "box": Rect2(lo, hi - lo)}


## Drops points that say nothing: too close to the last one, or on a straight line.
static func thin(p: PackedVector2Array) -> PackedVector2Array:
	var near := PackedVector2Array()
	for v in p:
		if near.is_empty() or v.distance_squared_to(near[-1]) > APART:
			near.append(v)
	if near.size() > 3 and near[0].distance_squared_to(near[-1]) <= APART:
		near.remove_at(near.size() - 1)
	var out := PackedVector2Array([near[0]])
	var n := near.size()
	for i in range(1, n):
		var a := out[-1]
		var b := near[(i + 1) % n]
		var side := (b - a).normalized()
		if absf(side.cross(near[i] - a)) > 0.8:
			out.append(near[i])
	return out


static func _head(box: Rect2) -> PackedByteArray:
	var b := _buffer()
	b.put_u32(0x00010000)
	b.put_u32(0x00010000)
	b.put_u32(0)
	b.put_u32(0x5F0F3CF5)
	b.put_u16(0x000B)
	b.put_u16(EM)
	b.put_64(0)
	b.put_64(0)
	for v: float in [box.position.x, box.position.y, box.end.x, box.end.y]:
		b.put_16(int(v))
	b.put_u16(1)
	b.put_u16(8)
	b.put_16(2)
	b.put_16(1)  # long offsets in "loca"
	b.put_16(0)
	return b.data_array


static func _hhea(count: int, ascent: float, descent: float) -> PackedByteArray:
	var b := _buffer()
	b.put_u32(0x00010000)
	b.put_16(roundi(ascent * SCALE))
	b.put_16(roundi(-descent * SCALE))
	b.put_16(0)
	b.put_u16(EM)
	for i in 3:
		b.put_16(0)
	b.put_16(1)
	for i in 7:
		b.put_16(0)
	b.put_u16(count)
	return b.data_array


static func _maxp(count: int, points: int, contours: int) -> PackedByteArray:
	var b := _buffer()
	b.put_u32(0x00010000)
	b.put_u16(count)
	b.put_u16(points)
	b.put_u16(contours)
	for v: int in [0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0]:
		b.put_u16(v)
	return b.data_array


static func _os2(ascent: float, descent: float) -> PackedByteArray:
	var b := _buffer()
	b.put_u16(4)
	b.put_16(HALF)
	b.put_u16(700)
	b.put_u16(5)
	b.put_u16(0)
	for v: float in [600, 600, 0, 75, 600, 600, 0, 350, 100, 300]:
		b.put_16(roundi(v * SCALE))
	b.put_16(0)
	for i in 10:
		b.put_u8(0)
	for i in 4:
		b.put_u32(0x00000003 if i == 0 else 0)
	b.put_data("CODE".to_ascii_buffer())
	b.put_u16(0x0020)
	b.put_u16(0x0020)
	b.put_u16(0x2193)
	b.put_16(roundi(ascent * SCALE))
	b.put_16(roundi(-descent * SCALE))
	b.put_16(0)
	b.put_u16(roundi(ascent * SCALE))
	b.put_u16(roundi(descent * SCALE))
	b.put_u32(1)
	b.put_u32(0)
	b.put_16(roundi(510 * SCALE))
	b.put_16(roundi(700 * SCALE))
	b.put_u16(0)
	b.put_u16(0x0020)
	b.put_u16(2)
	return b.data_array


## Character map, format 4: one segment per character, which is simple and small enough here.
static func _cmap(glyphs: Array) -> PackedByteArray:
	var pairs := []
	for i in glyphs.size():
		pairs.append([int(glyphs[i].code), i + 1])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	pairs.append([0xFFFF, 0])
	var n := pairs.size()
	var b := _buffer()
	b.put_u16(0)
	b.put_u16(1)
	b.put_u16(3)
	b.put_u16(1)
	b.put_u32(12)
	b.put_u16(4)
	b.put_u16(16 + n * 8)
	b.put_u16(0)
	_search_header(b, n, 2)
	for p: Array in pairs:
		b.put_u16(p[0])
	b.put_u16(0)
	for p: Array in pairs:
		b.put_u16(p[0])
	for p: Array in pairs:
		b.put_u16((p[1] - p[0]) & 0xFFFF)
	for p: Array in pairs:
		b.put_u16(0)
	return b.data_array


## The count (doubled for cmap) and binary-search hints several tables start with.
static func _search_header(b: StreamPeerBuffer, n: int, unit: int) -> void:
	var power := 1
	var log2 := 0
	while power * 2 <= n:
		power *= 2
		log2 += 1
	b.put_u16(n * 2 if unit == 2 else n)
	b.put_u16(power * unit)
	b.put_u16(log2)
	b.put_u16((n - power) * unit)


static func _kern(kerning: Dictionary) -> PackedByteArray:
	var rows := PackedInt64Array()
	for pair: Vector2i in kerning:
		rows.append(((pair.x + 1) << 32) | ((pair.y + 1) << 16) | (roundi(kerning[pair] * SCALE) & 0xFFFF))
	rows.sort()
	var b := _buffer()
	b.put_u16(0)
	b.put_u16(1)
	b.put_u16(0)
	b.put_u16((14 + rows.size() * 6) & 0xFFFF)
	b.put_u16(1)
	_search_header(b, rows.size(), 6)
	for r in rows:
		b.put_u16(r >> 32)
		b.put_u32(r & 0xFFFFFFFF)
	return b.data_array


static func _name(family: String) -> PackedByteArray:
	var texts := {1: family, 2: "Regular", 3: family, 4: family, 6: family}
	var b := _buffer()
	var text := PackedByteArray()
	b.put_u16(0)
	b.put_u16(texts.size())
	b.put_u16(6 + texts.size() * 12)
	for id: int in texts:
		var raw := PackedByteArray()
		for c: String in texts[id]:
			raw.append(0)
			raw.append(c.unicode_at(0))
		for v: int in [3, 1, 0x409, id, raw.size(), text.size()]:
			b.put_u16(v)
		text.append_array(raw)
	b.put_data(text)
	return b.data_array


static func _post() -> PackedByteArray:
	var b := _buffer()
	b.put_u32(0x00030000)
	b.put_u32(0)
	b.put_16(roundi(-130 * SCALE))
	b.put_16(roundi(70 * SCALE))
	for i in 5:
		b.put_u32(0)
	return b.data_array


static func _assemble(tables: Dictionary) -> PackedByteArray:
	var names := tables.keys()
	names.sort()
	var b := _buffer()
	b.put_u32(0x00010000)
	b.put_u16(names.size())
	var power := 8  # eight to fifteen tables
	b.put_u16(power * 16)
	b.put_u16(3)
	b.put_u16((names.size() - power) * 16)
	var at := 12 + names.size() * 16
	for t: String in names:
		var data: PackedByteArray = tables[t]
		b.put_data(t.to_ascii_buffer())
		b.put_u32(0)  # checksums are not verified by any reader we use
		b.put_u32(at)
		b.put_u32(data.size())
		at += (data.size() + 3) & ~3
	for t: String in names:
		b.put_data(tables[t])
		while b.get_position() % 4 != 0:
			b.put_u8(0)
	return b.data_array
