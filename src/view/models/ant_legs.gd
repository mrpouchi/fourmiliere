extends "res://src/view/legs.gd"
## Legs with fixed bone lengths whose hips follow the body, so leaning, rearing or falling never
## tears them off. A leg can also leave the ground and follow a point of the body ([method hold]).

var frame := Transform3D.IDENTITY     # the body, in this node's space
var _inv := Transform3D.IDENTITY
var _air: Array[Vector3] = []
var _free: Array[float] = []
var _bend: Array[float] = []          # -1 knee hangs below the line hip-foot .. 1 knee above it


## As the base; [param hip] is relative to the body and [param stand] is the body's height.
func add_bones(hip: Vector3, foot: Vector3, stand: float, group: int, femur: Mesh, tibia: Mesh, lift: float) -> void:
	add_leg(hip, foot, group, femur, tibia, lift)
	var l := _legs[-1]
	var bones := measure(hip + Vector3(0, stand, 0), foot, lift)
	l["i"] = _legs.size() - 1
	l["femur"] = bones.x
	l["tibia"] = bones.y
	l["out"] = Vector3(foot.x - hip.x, 0, (foot.z - hip.z) * 0.5).normalized()
	_air.append(Vector3.ZERO)
	_free.append(0.0)
	_bend.append(1.0)


## Lengths of the two bones of a leg standing at rest with its knee [param lift] above the middle.
static func measure(hip: Vector3, foot: Vector3, lift: float) -> Vector2:
	var knee := (hip + foot) * 0.5 + Vector3(0, lift, 0) + Vector3(foot.x - hip.x, 0, 0).normalized() * 0.05
	return Vector2(hip.distance_to(knee), knee.distance_to(foot))


## Lifts foot [param i] toward [param at] (body space): [param k] 0 = planted, 1 = there.
## [param bend] 1 keeps the knee above the leg, negative lets it hang below a raised foot.
func hold(i: int, at: Vector3, k: float, bend := 1.0) -> void:
	_air[i] = at
	_free[i] = k
	_bend[i] = lerpf(1.0, bend, k)


func update(dt: float) -> void:
	_inv = global_transform.affine_inverse()
	# land each foot half a stride ahead of its rest, so the stride is centred at any speed
	var v := Vector2(_vel.x, _vel.z).length()
	lead = 0.5 * (step_time / clampf(1.0 + v * 0.22, 1.0, 2.6) + reach / maxf(v, 1.0))
	super(dt)


func _draw_leg(l: Dictionary, _xf: Transform3D) -> void:
	var hip: Vector3 = frame * (l.hip as Vector3)
	var foot: Vector3 = _inv * (l.foot as Vector3)
	var k: float = _free[l.i]
	if k > 0.0:
		foot = foot.lerp(frame * _air[l.i], k)
	var a: float = l.femur
	var b: float = l.tibia
	var to := foot - hip
	var d := maxf(to.length(), absf(a - b) + 0.02)
	if d > (a + b) * 0.99:  # out of reach for an instant: the leg stretches, the foot stays put
		var more := d / ((a + b) * 0.99)
		a *= more
		b *= more
	var along := to / maxf(to.length(), 0.001)
	var up := Vector3.UP.lerp(frame.basis.y, k)
	var pole: Vector3 = up * _bend[l.i] + (frame.basis * (l.out as Vector3)) * (0.35 + 0.5 * k)
	pole = (pole - along * pole.dot(along)).normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var knee := hip + along * x + pole * sqrt(maxf(0.0, a * a - x * x))
	_aim(l.a, hip, knee)
	_aim(l.b, knee, hip + along * d)
