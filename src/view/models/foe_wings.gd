extends Node3D
## A pair of beating wings. Too fast to see, so each side is a blurred fan, denser where the stroke
## turns back, with one clear blade flickering through it. Stopped, only the blades remain.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")

const STROKE := 0.95              # half-angle of the stroke, radians
const BEAT := 23.0                # beats per second; deliberately out of step with the screen

var spread := 0.0                 # turns both wings: above 0 backward (a dart), below 0 forward
var lift := 0.35                  # how high the wing tips are held, radians
var power := 1.0                  # 1 = beating, 0 = stopped
var _sides: Array[Dictionary] = []
var _phase := 0.0


## Builds both wings. [param rig] owns the parts (hit flash), [param key] names the shared meshes,
## [param reach] is the wing length and [param col] the colour of the membrane.
func setup(rig, key: String, reach: float, col: Color, vein: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		add_child(pivot)
		var fan: MeshInstance3D = rig.part(pivot, rig.shared(key + "_fan%d" % s, _fan.bind(s, reach, col)), Vector3.ZERO, Mats.glass())
		var blade: MeshInstance3D = rig.part(pivot, rig.shared(key + "_blade%d" % s, _blade.bind(s, reach, col, vein)), Vector3.ZERO, Mats.glass())
		_sides.append({"s": s, "pivot": pivot, "fan": fan, "blade": blade})


## Where the wing points for a stroke angle [param a]: 0 is straight out to the side, + is back.
static func _ray(s: float, a: float) -> Vector3:
	return Vector3(s * cos(a), 0, sin(a))


static func _fan(k: MeshKit, s: float, reach: float, col: Color) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := (u * 2.0 - 1.0) * STROKE
		var r := reach * lerpf(0.08, 1.0 - 0.07 * absf(u * 2.0 - 1.0), v)
		return _ray(s, a) * r + Vector3(0, 0.05 * reach * cos(u * TAU), 0), 12, 5,
		{"glow": 0.35, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var side := absf(u * 2.0 - 1.0)
			var rim := smoothstep(0.5, 0.8, v) * smoothstep(1.0, 0.86, v)
			return Color(col, (0.12 + 0.12 * side * side + 0.1 * rim) * smoothstep(0.05, 0.4, v) * smoothstep(1.0, 0.8, v) * smoothstep(1.0, 0.62, side))}, false)


## Fore wing and hind wing drawn as one leaf, a dark vein along the front edge.
static func _blade(k: MeshKit, s: float, reach: float, col: Color, vein: Color) -> void:
	for w in 2:
		var long: float = reach * [1.0, 0.7][w]
		var wide: float = reach * [0.17, 0.15][w]
		var turn: float = [-0.1, 0.42][w]
		k.surface(func(u: float, v: float) -> Vector3:
			var chord := wide * pow(sin(PI * clampf(0.04 + 0.96 * pow(v, 1.5), 0.0, 1.0)), 0.6)
			return _ray(s, turn) * long * v + _ray(s, turn + PI / 2.0) * chord * (u * 1.5 - 0.35) + Vector3(0, -0.004 * w, 0), 4, 7,
			{"gloss": 0.35, "glow": 0.2, "col": func(u: float, v: float, _p: Vector3) -> Color:
				var edge := smoothstep(0.24, 0.0, u) + 0.55 * smoothstep(0.1, 0.0, absf(u - 0.6)) * (1.0 - v)
				return Color(col.lerp(vein, clampf(edge, 0.0, 1.0)), 0.42 + 0.45 * clampf(edge, 0.0, 1.0))}, false)


## Moves the wings. Call every frame.
func beat(dt: float) -> void:
	_phase = fmod(_phase + dt * BEAT * TAU, TAU * 64.0)
	var swing := sin(_phase) * STROKE * power
	for w in _sides:
		var s: float = w.s
		w.pivot.rotation = Vector3(0, -s * spread, s * lift)
		w.blade.rotation = Vector3(0.0, -s * swing, 0.06 * s * cos(_phase) * power)
		w.fan.visible = power > 0.05
		w.fan.set_instance_shader_parameter("tint", Color(1, 1, 1, power * (0.85 + 0.15 * sin(_phase * 0.31))))
		w.blade.set_instance_shader_parameter("tint", Color(1, 1, 1, lerpf(0.95, 0.42, power)))
