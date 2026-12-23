extends RefCounted
## Stand-in for the simulation in enemy studio scenes: plays a list of states on one rig with the
## real speeds and timings of the game, and draws the contact shadow the stage would draw.

const Mats := preload("res://src/kit/mats.gd")
const Sample := preload("res://tools/shots/sample.gd")
const STEP := 1.0 / 60.0

## Tiles per second in each state, and the seconds after the start of a state when its action fires.
const SPEED := {
	"termite": {"walk": 1.75, "wind": 0.0, "charge": 9.4}, "nasute": {"walk": 1.9, "aim": 1.9}, "beetle": {"walk": 1.1, "rear": 0.0},
	"spider": {"pause": 0.0, "hop": 6.9}, "wasp": {"fly": 3.6, "wind": 0.0, "charge": 11.5}, "gnat": {"fly": 3.4},
	"worm": {"under": 2.5, "up": 0.0}, "roller": {"roll": 7.2, "rest": 0.0},
}
## A typical loop of every creature: [state, seconds].
const LOOP := {
	"termite": [["walk", 0.9], ["wind", 0.45], ["charge", 0.55]], "nasute": [["walk", 1.2], ["aim", 0.4]], "beetle": [["walk", 1.3], ["rear", 0.55]],
	"spider": [["pause", 0.6], ["hop", 0.45]], "wasp": [["fly", 1.2], ["wind", 0.4], ["charge", 0.45]], "gnat": [["fly", 5.0]],
	"worm": [["under", 1.1], ["up", 1.6]], "roller": [["roll", 2.0], ["rest", 1.2]],
}

var kind := ""
var rig: Node3D
var shadow: MeshInstance3D
var pos := Vector3.ZERO
var dir := 0.0                 # simulation angle: 0 = +x, PI/2 = toward the camera
var plan: Array = []
var still := false             # true = plays in place
var turn_rate := 0.0
var act := 0.0
var walk := 0.0
var _at := 0
var _t := 0.0


func _init(k: String, root: Node3D, at: Vector3, d: float, p: Array = []) -> void:
	kind = k
	pos = at
	dir = d
	plan = p if not p.is_empty() else LOOP[k]
	rig = load("res://src/view/models/%s.gd" % k).new()
	root.add_child(rig)
	rig.scale = Vector3.ONE * rig.size
	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	shadow.mesh = q
	shadow.material_override = Mats.stain()
	root.add_child(shadow)


## Advances one frame and poses the rig.
func step() -> void:
	var state: String = plan[_at][0]
	var length: float = plan[_at][1]
	_t += STEP
	var old := state
	if _t >= length and _at < plan.size() - 1 or _t >= length and plan == LOOP[kind]:
		_t = 0.0
		_at = (_at + 1) % plan.size()
		state = plan[_at][0]
		length = plan[_at][1]
		if old == "aim" or old == "rear" or old == "hop":
			act = 1.0
	if state == "up" and _t >= 0.5 and _t < 0.5 + STEP:
		act = 1.0
	var speed: float = SPEED[kind].get(state, 0.0)
	dir += turn_rate * STEP
	var heading := dir + (PI / 2.0 if kind == "nasute" else 0.0)
	if not still:
		pos += Vector3(cos(heading), 0, sin(heading)) * speed * STEP
	walk += speed * 16.0 / 5.0 * STEP
	act = maxf(0.0, act - STEP * 5.0)
	var k := clampf(_t / length, 0.0, 1.0)
	var s := Sample.pose({"speed": speed, "walk": walk, "turn": -turn_rate, "state": StringName(state), "k": k, "act": act})
	if state == "dead":
		s.state = StringName(LOOP[kind][0][0])
		s.dead = k
	elif state == "spawn":
		s.state = StringName(LOOP[kind][0][0])
		s.spawn = 1.0 - k
	if state in ["wind", "aim", "rear"]:
		s.tell = k
	elif state == "pause" or state == "rest":
		s.tell = clampf(1.0 - (length - _t) / 0.3, 0.0, 1.0)
	elif state == "under":
		s.tell = clampf(1.0 - (length - _t) / 0.4, 0.0, 1.0)
	elif state == "hit":
		s.state = StringName(LOOP[kind][0][0])
		s.k = 0.0
		s.hp = 0.6
		rig.flash(maxf(0.0, 0.9 - _t / 0.08))
	rig.position = pos
	rig.rotation.y = -dir - PI / 2.0
	rig.flash(maxf(0.0, 0.9 - k * 5.0) if state == "dead" else 0.0)
	rig.pose(s, STEP)
	rig.dissolve(smoothstep(0.66, 1.0, s.dead))
	var size: Vector2 = rig.shadow * rig.size
	shadow.position = Vector3(pos.x, 0.045, pos.z)
	shadow.rotation.y = rig.rotation.y
	shadow.scale = Vector3(size.x, 1.0, size.y)
	shadow.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.6 * (1.0 - s.spawn) * (1.0 - smoothstep(0.66, 1.0, s.dead))))
