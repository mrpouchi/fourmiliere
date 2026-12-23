extends "res://src/view/legs.gd"
## The heavy legs of the bosses. Feet are planted like every foot of the game, but the bones keep
## their length (two-bone solve), a foot segment lies along the ground, the hips follow a body that
## rears or falls, and any leg can be taken off the ground for a gesture.

var hold := Transform3D.IDENTITY   # where the standing body has moved to, in the rig's space
var twitch := 0.0                  # 0..1 dying kicks of folded legs
var _free := {}                    # leg index -> [amount, foot position in the rig's space]
var _clock := 0.0


## One leg. [param bones] holds the femur, tibia and foot meshes (unit length toward -Z, +Y outside);
## [param lengths] their lengths in tiles. [param rest] is where the claw stands.
func add_limb(hip: Vector3, rest: Vector3, group: int, bones: Array, lengths: Vector3) -> void:
	add_leg(hip, rest, group, bones[0], bones[1], lengths.x)
	var foot := MeshInstance3D.new()
	foot.mesh = bones[2]
	foot.material_override = Mats.solid()
	add_child(foot)
	_legs[-1].merge({"c": foot, "len": lengths, "i": _legs.size() - 1})


## Takes leg [param i] toward [param foot] (rig space) by [param k]; 0 gives it back to the ground.
func gesture(i: int, k: float, foot := Vector3.ZERO) -> void:
	if k <= 0.001:
		_free.erase(i)
	else:
		_free[i] = [minf(k, 1.0), foot]


func update(dt: float) -> void:
	_clock += dt
	for i in _free:
		if _free[i][0] > 0.5:  # it comes down where it stands at rest, not where it took off
			_legs[i].foot = _ground(global_transform * (_legs[i].rest as Vector3))
			_legs[i].t = 1.0
	super(dt)


func _draw_leg(l: Dictionary, xf: Transform3D) -> void:
	var i: int = l.i
	var len3: Vector3 = l.len
	var hip: Vector3 = hold * (l.hip as Vector3)
	var tip: Vector3 = xf.affine_inverse() * (l.foot as Vector3)
	if _free.has(i):
		tip = tip.lerp(_free[i][1], _free[i][0])
	var flat := Vector3(l.rest.x - l.hip.x, 0, (l.rest.z - l.hip.z) * 0.8).normalized()
	var out := (hold.basis * flat).normalized()
	var up := hold.basis.y.normalized()
	if curl > 0.0:
		var c := clampf(curl - twitch * 0.4 * maxf(0.0, sin(_clock * 27.0 + i * 2.4)), 0.0, 1.0)
		var tucked := hip + out * len3.x * 0.3 - up * len3.y * 0.95
		tip = tip.lerp(tucked, c)
	var ankle := tip - out * len3.z * 0.8 + up * len3.z * 0.5
	var knee := _knee(hip, ankle, len3.x, len3.y, up.lerp(out, 0.25 + 0.5 * curl))
	var side := out.cross(up).normalized()
	_lay(l.a, hip, knee, side)
	_lay(l.b, knee, ankle, side)
	_lay(l.c, ankle, tip, side)


## The joint of two bones of lengths [param a] and [param b] between two points, bent toward [param pole].
static func _knee(from: Vector3, to: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var d := to - from
	var len := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.005)
	var dir := d.normalized()
	var along := (a * a - b * b + len * len) / (2.0 * len)
	var bend := pole - dir * pole.dot(dir)
	return from + dir * along + bend.normalized() * sqrt(maxf(0.0, a * a - along * along))


## Lays a unit bone between two points, its +Y on the outer side of the leg.
static func _lay(m: MeshInstance3D, from: Vector3, to: Vector3, side: Vector3) -> void:
	var d := to - from
	var len := maxf(d.length(), 0.001)
	var z := -d / len
	var y := side.cross(-z).normalized()
	m.transform = Transform3D(Basis(y.cross(z), y, z * len), from)
