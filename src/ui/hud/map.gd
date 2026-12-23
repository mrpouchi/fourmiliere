extends "res://src/ui/hud/piece.gd"
## Top right: the floor as a cut through an ant nest, chambers joined by tunnels. It grows with
## what the queen has seen and shrinks when it would come down into the room.

const PITCH := Vector2(38, 26)
const CELL := Vector2(27, 17)
const MOST := Vector2(236, 104)
const SHUT := Color("#5d4038")                 # seen from the door
const KNOWN := Color("#a87c56")                # visited
const DIRT := Color("#1a0e14")
const SIGNS := {
	"treasure": [&"drop", Pal.GOLD], "shop": [&"crumbs", Pal.CREAM], "boss": [&"jaws", Color("#ff5a48")],
	"challenge": [&"waves", Color("#d08aff")], "curse": [&"thorn", Color("#ff5a7a")], "secret": [&"crack", Pal.TEAL],
}
const POP := 0.25

var _known := {}              # room id -> seconds since it appeared


func begin(new_run) -> void:
	super(new_run)
	_known = {}


func _shown(r) -> bool:
	if r.hidden and not r.revealed:
		return false
	return r.visited or r.seen or r == run.room


func _mark() -> Array:
	return [run.room.id, _known.size(), Touch.in_use()]


func _stir(dt: float) -> bool:
	var moving := false
	for r in run.rooms:
		if _shown(r):
			_known[r.id] = _known.get(r.id, 0.0) + dt
			moving = moving or _known[r.id] < POP
	return moving


func _draw() -> void:
	var rooms: Array = run.rooms.filter(_shown)
	if rooms.is_empty():
		return
	var low := Vector2(99, 99)
	var high := Vector2(-99, -99)
	for r in rooms:
		low = low.min(Vector2(r.gx, r.gy))
		high = high.max(Vector2(r.gx, r.gy))
	var span := (high - low) * PITCH + CELL
	var k := minf(1.0, minf(MOST.x / span.x, MOST.y / span.y))
	var corner := Vector2(safe.end.x - (Touch.CORNER if Touch.in_use() else 0.0), safe.position.y)
	var at := func(r) -> Vector2: return corner + (Vector2(r.gx - high.x, r.gy - low.y) * PITCH + Vector2(-CELL.x, CELL.y) * 0.5) * k
	for pass_n in 2:
		for r in rooms:
			for dir: String in ["e", "s"]:
				var next = r.doors.get(dir)
				if next != null and _shown(next):
					_tunnel(at.call(r), at.call(next), k, pass_n == 0)
		for r in rooms:
			_chamber(r, at.call(r), k, pass_n == 0)
	for r in rooms:
		_sign(r, at.call(r), k)


func _tunnel(a: Vector2, b: Vector2, k: float, under: bool) -> void:
	draw_line(a, b, DIRT if under else SHUT, (11.0 if under else 5.0) * k)


## A chamber: a flattened hollow, never twice the same.
func _chamber(r, at: Vector2, k: float, under: bool) -> void:
	var here: bool = r == run.room
	var col := Pal.UI if here else (KNOWN if r.visited else SHUT)
	var grow := Paint.land(_known.get(r.id, 1.0) / POP) * k
	var wide := CELL + (Vector2(5, 5) if here else Vector2.ZERO)
	var shape := Paint.hollow(wide + (Vector2(6, 6) if under else Vector2.ZERO), r.id, DIRT if under else col)
	draw_mesh(shape, null, Transform2D(0.0, Vector2.ONE * grow, 0.0, at))


func _sign(r, at: Vector2, k: float) -> void:
	if r == run.room:
		Paint.head(self, run.char_id, at + Vector2(0, 1.0) * k, 26.0, k)
	elif SIGNS.has(r.type):
		var s: Array = SIGNS[r.type]
		Paint.glyph(self, s[0], at, roundf(16.0 * k), Pal.UI_DIM if r.visited and r.cleared and r.type != "shop" else s[1], true)
