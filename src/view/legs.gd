extends Node3D
## Walking legs with planted feet. Each foot stays where it touched the ground and steps forward
## in a quick arc when the body has moved away from it, in alternating groups. No sliding.
## Add as a child of a rig, call [method add_leg] for each leg, then [method update] every frame.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")

var step_time := 0.11     # seconds one step takes
var step_height := 0.16   # how high a foot lifts
var reach := 0.17         # how far a foot may lag before it steps
var lead := 0.09          # seconds of velocity the foot aims ahead
var ground := Callable()  # height of the ground at a point, f(Vector3) -> float; unset = flat, at 0
var curl := 0.0           # 0 = standing, 1 = folded under the body (death, spawn, jump)

var _legs: Array[Dictionary] = []
var _last := Vector3.ZERO
var _vel := Vector3.ZERO
var _fresh := true


## One leg. [param hip] and [param rest] (foot on the ground) are in body space; [param group] 0 or 1
## alternates; [param femur] and [param tibia] are meshes built by [method segment_mesh].
func add_leg(hip: Vector3, rest: Vector3, group: int, femur: Mesh, tibia: Mesh, lift := 0.34) -> void:
	var a := MeshInstance3D.new()
	var b := MeshInstance3D.new()
	a.mesh = femur
	b.mesh = tibia
	for m in [a, b]:
		m.material_override = Mats.solid()
		add_child(m)
	_legs.append({"hip": hip, "rest": rest, "group": group, "a": a, "b": b, "lift": lift, "foot": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0})


## A leg segment one unit long toward -Z, thicker at the start. [param bulge] swells the middle.
static func segment_mesh(r0: float, r1: float, col, o := {}) -> ArrayMesh:
	var k := MeshKit.new()
	var bulge: float = o.get("bulge", 0.0)
	var oo := {"col": col, "seg": o.get("seg", 6), "gloss": o.get("gloss", 0.35), "smooth": false}
	k.tube([Vector3.ZERO, Vector3(0, 0, -0.12), Vector3(0, 0, -0.45), Vector3(0, 0, -0.9), Vector3(0, 0, -1.0)],
		[r0 * 0.8, r0 * (1.0 + bulge), lerpf(r0, r1, 0.45) * (1.0 + bulge), r1, r1 * 0.55], oo)
	return k.commit()


## Re-plants every foot at rest, for spawns and teleports.
func reset() -> void:
	_fresh = true


## Moves the feet for a body at this node's global transform.
func update(dt: float) -> void:
	var xf := global_transform
	if _fresh or xf.origin.distance_to(_last) > 1.5:
		_fresh = false
		_last = xf.origin
		_vel = Vector3.ZERO
		for l in _legs:
			l.foot = _ground(xf * (l.rest as Vector3))
			l.t = 1.0
	if dt > 0.0:
		_vel = _vel.lerp((xf.origin - _last) / dt, minf(1.0, dt * 18.0))
	_last = xf.origin
	var speed := Vector3(_vel.x, 0, _vel.z).length()
	var quick := clampf(1.0 + speed * 0.22, 1.0, 2.6)
	var busy := [0, 0]
	for l in _legs:
		if l.t < 1.0:
			busy[l.group] += 1
	for l in _legs:
		var home := _ground(xf * (l.rest as Vector3)) + Vector3(_vel.x, 0, _vel.z) * lead
		if l.t < 1.0:
			l.t = minf(1.0, l.t + dt / step_time * quick)
			var e: float = l.t * l.t * (3.0 - 2.0 * l.t)
			l.to = home
			l.foot = (l.from as Vector3).lerp(l.to, e)
			l.foot.y += sin(l.t * PI) * step_height
		elif busy[1 - l.group] == 0 or home.distance_to(l.foot) > reach * 2.6:
			if home.distance_to(l.foot) > reach:
				l.from = l.foot
				l.t = 0.0
				busy[l.group] += 1
		_draw_leg(l, xf)


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, ground.call(p) if ground.is_valid() else 0.0, p.z)


func _draw_leg(l: Dictionary, xf: Transform3D) -> void:
	var inv := xf.affine_inverse()
	var hip: Vector3 = l.hip
	var foot: Vector3 = inv * (l.foot as Vector3)
	if curl > 0.0:
		foot = foot.lerp(hip + Vector3(-hip.x * 0.35, -float(l.lift) * 0.75, (l.rest.z - hip.z) * 0.2), curl)
	var mid := (hip + foot) * 0.5
	var out := Vector3(l.rest.x - hip.x, 0, (l.rest.z - hip.z) * 0.5).normalized()
	var knee := mid + (Vector3.UP * float(l.lift)).lerp(out * float(l.lift) * 0.55, curl) + out * 0.05
	_aim(l.a, hip, knee)
	_aim(l.b, knee, foot)


static func _aim(m: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var len := maxf(d.length(), 0.001)
	var z := -d / len
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length_squared() > 0.0001 else Vector3.RIGHT
	m.transform = Transform3D(Basis(x, z.cross(x), z * len), from)
