extends Node3D
## A small pool of four-point sparkles for the loot: they fly out, slow down and shrink away.

const Mats := preload("res://src/kit/mats.gd")
const POOL := 40
## Orientation of a quad that faces the game's camera (pitch about 50 degrees).
const FACING := Basis(Vector3(1, 0, 0), Vector3(0, 0.6482, -0.7615), Vector3(0, 0.7615, 0.6482))

var _live: Array[Dictionary] = []  # {m, pos, vel, t, time, size}
var _free: Array[MeshInstance3D] = []


func _init() -> void:
	var quad := QuadMesh.new()
	for i in POOL:
		var m := MeshInstance3D.new()
		m.mesh = quad
		m.material_override = Mats.glow("star")
		m.visible = false
		add_child(m)
		_free.append(m)


## Puts every sparkle out.
func clear() -> void:
	for s in _live:
		s.m.visible = false
		_free.append(s.m)
	_live.clear()


## One sparkle of [param col] at [param at] with speed [param vel]; ignored when the pool is empty.
func add(at: Vector3, vel: Vector3, col: Color, size: float, time: float) -> void:
	if _free.is_empty():
		return
	var m: MeshInstance3D = _free.pop_back()
	m.set_instance_shader_parameter("tint", Color(col.lerp(Color.WHITE, 0.45), 1.0))
	_live.append({"m": m, "pos": at, "vel": vel, "t": 0.0, "time": time, "size": size})


## [param count] sparkles thrown in a circle that faces the camera, [param power] tiles wide.
func burst(at: Vector3, col: Color, count: int, power: float) -> void:
	for i in count:
		var a := TAU * (i + 0.35 * (i % 2)) / count
		var far := power * (3.2 if i % 2 == 0 else 2.0)
		add(at, FACING * Vector3(cos(a), sin(a), 0.0) * far, col, 0.42 if i % 2 == 0 else 0.28, 0.42 if i % 2 == 0 else 0.32)


## Moves the sparkles on by [param dt] seconds.
func update(dt: float) -> void:
	for i in range(_live.size() - 1, -1, -1):
		var s := _live[i]
		s.t += dt
		var k: float = s.t / s.time
		if k >= 1.0:
			s.m.visible = false
			_free.append(s.m)
			_live.remove_at(i)
			continue
		s.vel *= exp(-dt * 6.0)
		s.pos += s.vel * dt
		var size: float = s.size * minf(1.0, k * 6.0) * (1.0 - k * k)
		s.m.visible = true
		s.m.transform = Transform3D(FACING.scaled(Vector3.ONE * maxf(0.001, size)), s.pos)
