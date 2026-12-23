extends MultiMeshInstance3D
## Many copies of one mesh, refilled every frame: call [method begin], [method put] each copy, then
## [method flush]. Nothing is allocated between the three.

var count := 0
var cap := 0
var _mm: MultiMesh


## [param mesh] drawn up to [param most] times with [param mat]. [param extra] adds four free numbers
## per copy, read by the shader as INSTANCE_CUSTOM.
func _init(mesh: Mesh, mat: Material, most: int, extra := false) -> void:
	cap = most
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = extra
	_mm.mesh = mesh
	_mm.instance_count = most
	_mm.visible_instance_count = 0
	# the whole room, so that the engine never has to measure the copies
	_mm.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(25, 9, 17))
	multimesh = _mm
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Forgets the copies of the last frame.
func begin() -> void:
	count = 0


## One copy at [param xf], painted [param col]; ignored when the batch is full.
func put(xf: Transform3D, col: Color) -> void:
	if count < cap:
		_mm.set_instance_transform(count, xf)
		_mm.set_instance_color(count, col)
		count += 1


## The same with the shader's four free numbers.
func put_with(xf: Transform3D, col: Color, data: Color) -> void:
	if count < cap:
		_mm.set_instance_custom_data(count, data)
		put(xf, col)


## Shows what was put since [method begin].
func flush() -> void:
	_mm.visible_instance_count = count
	visible = count > 0
