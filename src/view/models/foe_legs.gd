extends "res://src/view/legs.gd"
## Planted legs that also know how to leave the ground: hips follow a body that rears or crouches,
## and any leg can be lifted toward a pose of its own (rearing, jumping), then planted again.

var hold := Transform3D.IDENTITY   # where the standing body has moved to, in the rig's space
var twitch := 0.0                  # 0..1 nervous kicks of curled legs (dying)
var _free: Dictionary = {}         # leg index -> [amount 0..1, foot in rig space]
var _clock := 0.0


func add_leg(hip: Vector3, rest: Vector3, group: int, femur: Mesh, tibia: Mesh, lift := 0.34) -> void:
	super(hip, rest, group, femur, tibia, lift)
	_legs[-1]["i"] = _legs.size() - 1


## Lifts leg [param i] toward [param foot] (rig space) by [param k]; 0 gives it back to the ground.
func lift_leg(i: int, k: float, foot := Vector3.ZERO) -> void:
	if k <= 0.001:
		_free.erase(i)
	else:
		_free[i] = [minf(k, 1.0), foot]


## Number of legs added so far.
func leg_count() -> int:
	return _legs.size()


## The standing foot of leg [param i], in rig space.
func rest_of(i: int) -> Vector3:
	return _legs[i].rest


func update(dt: float) -> void:
	_clock += dt
	for i in _free:
		if _free[i][0] > 0.5:  # a lifted foot lands under the body, not where it took off
			_legs[i].foot = _ground(global_transform * (_legs[i].rest as Vector3))
			_legs[i].t = 1.0
	super(dt)


func _draw_leg(l: Dictionary, xf: Transform3D) -> void:
	var i: int = l.i
	var hip: Vector3 = hold * (l.hip as Vector3)
	var foot: Vector3 = xf.affine_inverse() * (l.foot as Vector3)
	var out := (hold.basis * Vector3(l.rest.x - l.hip.x, 0, (l.rest.z - l.hip.z) * 0.5)).normalized()
	var fold := curl
	if _free.has(i):
		foot = foot.lerp(_free[i][1], _free[i][0])
	if fold > 0.0:
		fold = clampf(fold - twitch * 0.35 * maxf(0.0, sin(_clock * 31.0 + i * 2.4)), 0.0, 1.0)
		foot = foot.lerp(hip + Vector3(-hip.x * 0.35, -float(l.lift) * 0.75, (l.rest.z - l.hip.z) * 0.2), fold)
	var knee := (hip + foot) * 0.5 + (hold.basis.y * float(l.lift)).lerp(out * float(l.lift) * 0.55, fold) + out * 0.05
	_aim(l.a, hip, knee)
	_aim(l.b, knee, foot)


## A thigh, one unit long toward -Z: thick near the body, a rounded cap over the knee.
static func thigh(r: float, cols: Array, gloss := 0.45) -> ArrayMesh:
	var k := MeshKit.new()
	k.tube([Vector3(0, 0, 0.03), Vector3(0, r * 0.35, -0.3), Vector3(0, r * 0.2, -0.7), Vector3(0, 0, -1.0)],
		[r * 0.75, r * 1.15, r * 1.2, r * 0.95, r * 0.72], {"col": cols, "gloss": gloss, "seg": 5, "ring": 4, "flat": 1.15})
	k.blob(Vector3(0, r * 0.1, -0.99), Vector3(r * 0.95, r * 0.95, 0.07), {"col": cols[-1], "gloss": gloss, "seg": 5, "ring": 3})
	return k.commit()


## A shin, one unit long toward -Z, bowed outward by [param bow], ending in a dark claw.
## [param spurs] small thorns line its outer side.
static func shin(r: float, bow: float, cols: Array, spurs := 0, gloss := 0.45) -> ArrayMesh:
	var k := MeshKit.new()
	k.tube([Vector3.ZERO, Vector3(0, bow, -0.3), Vector3(0, bow * 0.8, -0.68), Vector3(0, 0, -1.0)],
		[r * 0.9, r, r * 0.78, r * 0.52, r * 0.14], {"col": cols, "gloss": gloss, "seg": 5, "ring": 5})
	for i in spurs:
		var z := -0.26 - 0.42 * i / maxf(1.0, spurs - 1.0)
		k.tube([Vector3(0, bow * 0.9 + r * 0.5, z), Vector3(0, bow + r * 2.1, z - 0.12)], [r * 0.42, r * 0.06], {"col": cols[-1], "gloss": gloss, "seg": 3})
	return k.commit()
