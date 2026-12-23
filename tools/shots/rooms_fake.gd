extends RefCounted
## Stand-ins for the simulation's rooms and runs, with the fields the room view reads.
const GRIDS := [
	[".................", ".M.............M.", "...RR.......RR...", ".................", ".................", ".................", "...RR.......RR...", ".M.............M.", "................."],
	[".................", ".................", ".....M.....M.....", ".......RRR.......", "......RRRRR......", ".......RRR.......", ".....M.....M.....", ".................", "................."],
	[".................", "..RRRRR...RRRRR..", ".................", "M...............M", ".................", "M...............M", ".................", "..RRRRR...RRRRR..", "................."],
	[".................", "....R.......R....", ".M......R......M.", "..R...........R..", "......R...R......", "..R...........R..", ".M......R......M.", "....R.......R....", "................."],
	["RRR...........RRR", "RR.............RR", "R.......M.......R", ".................", ".....R.....R.....", ".................", "R.......M.......R", "RR.............RR", "RRR...........RRR"],
	["..M.....M.....M..", ".................", "M....R.....R....M", ".................", "........M........", ".................", "M....R.....R....M", ".................", "..M.....M.....M.."],
	[".................", ".....RRR.RRR.....", "....R.......R....", "...R....M....R...", ".................", "...R.........R...", "....R.......R....", ".....RRR.RRR.....", "................."],
	[".................", ".RRRRRR...RRRRRR.", ".................", ".................", ".M.............M.", ".................", ".................", ".RRRRRR...RRRRRR.", "................."],
]
const SPECIAL := {
	"start": [".................", ".M.............M.", ".................", ".................", ".................", ".................", ".................", ".M.............M.", "................."],
	"treasure": [".................", ".................", "......M...M......", ".................", ".................", ".................", "......M...M......", ".................", "................."],
	"shop": [".................", ".................", ".................", ".M.............M.", ".................", ".M.............M.", ".................", ".................", "................."],
	"boss": ["M...............M", ".................", ".................", ".................", ".................", ".................", ".................", ".................", "M...............M"],
	"challenge": [".................", ".M.............M.", "...R.........R...", ".................", ".................", ".................", "...R.........R...", ".M.............M.", "................."],
	"curse": [".................", ".................", ".......M.M.......", ".................", ".................", ".................", ".......M.M.......", ".................", "................."],
	"secret": [".................", ".................", ".....M.....M.....", ".................", ".................", ".................", ".....M.....M.....", ".................", "................."],
}
class Fields:
	var pos := Vector2.ZERO
	var kind := ""
	var hp := 10.0
	var max_hp := 10.0
	var hit_t := 0.0
	var done := false
class FakeRoom:
	var id := 140
	var floor_n := 1
	var type := "normal"
	var doors := {}
	var cleared := true
	var grid: Array = []
	var pedestals: Array = []
	var chests: Array = []
	var traps: Array = []
	var merchant = null
	var trapdoor := false
	var secret_dir := ""
	var secret_open := false
	var boss_kind := ""
	func door_open(d: String) -> bool: return doors.has(d) and cleared
class Run:
	var room: FakeRoom
	var trans = null
	var wall: Fields = null
	var queen := Fields.new()
	var enemies: Array = []
static func make(floor_n: int, type: String, grid: int, sides: String, next: PackedStringArray) -> Run:
	var run := Run.new()
	var r := FakeRoom.new()
	run.room = r
	run.queen.pos = Vector2(115, 86)
	r.floor_n = floor_n
	r.type = type
	if type == "boss":
		r.boss_kind = ["rhino", "tqueen", "wqueen"][floor_n - 1]
	r.id = floor_n * 100 + grid * 9 + type.length()
	r.grid = SPECIAL.get(type, GRIDS[grid])
	for i in sides.length():
		var o := FakeRoom.new()
		o.type = next[i] if i < next.size() else "normal"
		r.doors[sides[i]] = o
	if type in ["treasure", "curse", "secret"]:
		_offer(r, Vector2(136, 72))
	if type == "shop":
		r.merchant = Vector2(56, 24)
		for x in [88, 136, 184]:
			_offer(r, Vector2(x, 72))
	return run
static func _offer(r: FakeRoom, at: Vector2) -> void:
	var f := Fields.new()
	f.pos = at
	r.pedestals.append(f)
static func add_traps(r: FakeRoom) -> void:
	for q in [[6, 4, "spike"], [10, 3, "honey"], [9, 6, "spike"], [5, 6, "honey"], [13, 4, "spike"]]:
		var f := Fields.new()
		f.pos = Vector2(q[0] * 16 + 8, q[1] * 16 + 8)
		f.kind = q[2]
		r.traps.append(f)
static func add_secret(run: Run, side: String, harm: float) -> void:
	run.room.secret_dir = side
	run.wall = Fields.new()
	run.wall.hp = 10.0 * (1.0 - harm)
static func burst(run: Run) -> void:
	var o := FakeRoom.new()
	o.type = "secret"
	run.wall.done = true
	run.room.secret_open = true
	run.room.doors[run.room.secret_dir] = o
