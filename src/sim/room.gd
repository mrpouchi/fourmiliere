extends RefCounted
## One room of a floor: its place on the map, its layout and what lies in it.

const COLS := 17
const ROWS := 9
## Centre of each doorway.
const DOOR_AT := {"n": Vector2(136, -8), "s": Vector2(136, 152), "w": Vector2(-8, 72), "e": Vector2(280, 72)}
## Tile of each doorway in the bordered grid (the room itself starts at 1, 1).
const DOOR_TILE := {"n": Vector2i(9, 0), "s": Vector2i(9, 10), "w": Vector2i(0, 5), "e": Vector2i(18, 5)}
## Step on the map to the next room.
const STEP := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "w": Vector2i(-1, 0), "e": Vector2i(1, 0)}
const OPPOSITE := {"n": "s", "s": "n", "w": "e", "e": "w"}
## Where the queen stands after coming in by each side.
const ENTRY := {"n": Vector2(136, 10), "s": Vector2(136, 134), "w": Vector2(10, 72), "e": Vector2(262, 72)}
const CENTRE := Vector2(136, 72)
const TRAPDOOR_AT := Vector2(136, 96)

var id := 0
var gx := 0
var gy := 0
var floor_n := 1
var type := "normal"          # start normal treasure shop boss challenge secret curse
var doors := {}               # side -> Room; a secret passage joins it once open
var cleared := false
var visited := false
var seen := false             # known on the map
var revealed := false         # a secret room shown by an item
var hidden := false           # a secret room nobody has opened
var depth := 0                # rooms between it and the start
var intro := false            # a first, gentle fight
var paid := false             # the curse has taken its toll
var grid: Array[String] = []  # R rock, M mushroom, . floor
var pickups: Array[Dictionary] = []
var pedestals: Array[Dictionary] = []
var chests: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var merchant: Variant = null  # Vector2 or null
var trapdoor := false
var secret_dir := ""
var secret_open := false
var secret_room: RefCounted = null
var boss_kind := ""

var _rock := PackedByteArray()


## Sets the layout, one string per row.
func lay_out(rows: Array) -> void:
	grid.assign(rows)
	_rock.resize(COLS * ROWS)
	for y in ROWS:
		for x in COLS:
			_rock[y * COLS + x] = 1 if grid[y][x] == "R" else 0


## True when the way out by [param dir] exists and is open.
func door_open(dir: String) -> bool:
	return cleared and doors.has(dir)


## True when the bordered tile ([param tx], [param ty]) stops bodies and shots. Tiles 1..17 by 1..9
## are the room, the ring around them is the wall with its doorways.
func solid_tile(tx: int, ty: int) -> bool:
	if tx > 0 and ty > 0 and tx <= COLS and ty <= ROWS:
		return _rock[(ty - 1) * COLS + tx - 1] == 1
	for dir: String in doors:
		if DOOR_TILE[dir] == Vector2i(tx, ty):
			return not cleared
	return true


## Drops the links to other rooms, which would otherwise keep each other alive for ever.
func release() -> void:
	doors.clear()
	secret_room = null
