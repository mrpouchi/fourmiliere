extends RefCounted
## The hall around the music: a feedback delay network of eight lines at half rate, behind a few early
## reflections. Linear and time-invariant, so a track can be cut in pieces and their tails added up.

const HALF := 16000
const MASK := 4095
const LINES_A := [1123, 1361, 1553, 1801]
const LINES_B := [1249, 1453, 1693, 1979]


## Adds the hall's answer to [param send] into [param out], both at half rate.
## [param hall]: size 0.4..1.6, decay (seconds), damp 0..1, wet (dB).
static func add(send: PackedFloat32Array, out: PackedVector2Array, hall: Dictionary) -> void:
	var size: float = hall.size
	var a := _lengths(LINES_A, size)
	var b := _lengths(LINES_B, size)
	var ga := _feedback(a, hall.decay)
	var gb := _feedback(b, hall.decay)
	var open: float = 1.0 - 0.75 * hall.damp
	var wet := db_to_linear(hall.wet)
	var ring_a := PackedVector4Array()
	var ring_b := PackedVector4Array()
	ring_a.resize(MASK + 1)
	ring_b.resize(MASK + 1)
	var soft_a := Vector4.ZERO
	var soft_b := Vector4.ZERO
	var pre := int(0.012 * HALF * size)
	var near := [int(0.019 * HALF * size), int(0.031 * HALF * size), int(0.027 * HALF * size), int(0.043 * HALF * size)]
	var e0: int = near[0]
	var e1: int = near[1]
	var e2: int = near[2]
	var e3: int = near[3]
	var a0 := int(a.x)
	var a1 := int(a.y)
	var a2 := int(a.z)
	var a3 := int(a.w)
	var b0 := int(b.x)
	var b1 := int(b.y)
	var b2 := int(b.z)
	var b3 := int(b.w)
	for i in range(e3, out.size()):
		var va := Vector4(ring_a[(i - a0) & MASK].x, ring_a[(i - a1) & MASK].y, ring_a[(i - a2) & MASK].z, ring_a[(i - a3) & MASK].w)
		var vb := Vector4(ring_b[(i - b0) & MASK].x, ring_b[(i - b1) & MASK].y, ring_b[(i - b2) & MASK].z, ring_b[(i - b3) & MASK].w)
		soft_a += (va - soft_a) * open
		soft_b += (vb - soft_b) * open
		va = soft_a * ga
		vb = soft_b * gb
		var x := send[i - pre] * 0.35
		var turn := (va.x + va.y + va.z + va.w + vb.x + vb.y + vb.z + vb.w) * 0.25 - x
		ring_a[i & MASK] = va - Vector4(turn, turn, turn, turn)
		ring_b[i & MASK] = vb - Vector4(turn, turn, turn, turn)
		out[i] += wet * Vector2(
			soft_a.x - soft_a.z + soft_b.y - soft_b.w + 0.5 * send[i - e0] + 0.35 * send[i - e3],
			soft_a.y - soft_a.w + soft_b.x - soft_b.z + 0.5 * send[i - e2] + 0.35 * send[i - e1])


static func _lengths(base: Array, size: float) -> Vector4:
	return Vector4(int(base[0] * size), int(base[1] * size), int(base[2] * size), int(base[3] * size))


# Gain per turn so that every line falls by 60 dB in the same time.
static func _feedback(lengths: Vector4, decay: float) -> Vector4:
	var g := Vector4.ZERO
	for k in 4:
		g[k] = pow(0.001, lengths[k] / HALF / decay)
	return g
