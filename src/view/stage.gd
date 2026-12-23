extends Node
## The 3D side of the game: world, camera, light, the picture on screen, and the views that follow
## a run. Two cameras render the same world in turn, so changing room slides one frozen picture out
## while the next room slides in.

const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Tex := preload("res://src/kit/tex.gd")
const Actors := preload("res://src/view/actors.gd")
const RoomView := preload("res://src/view/room_view.gd")
const LootView := preload("res://src/view/loot_view.gd")
const Fx := preload("res://src/view/fx.gd")
const Merchant := preload("res://src/view/models/merchant.gd")
const Diorama := preload("res://src/view/diorama.gd")

const UNIT := 1.0 / 16.0
const CAM_POS := Vector3(8.5, 15.6, 18.0)
const CAM_AT := Vector3(8.5, 0.0, 4.72)
const CAM_FOV := 31.4                 # widest lean included, no corner of the floor leaves the picture
const WIDE := 16.0 / 9.0
const FOLLOW := Vector2(0.03, 0.035)   # how much the camera leans toward the queen
const SHAKE_REACH := 0.34              # tiles at full trauma

var actors: Actors
var room_view: RoomView
var loot: LootView
var fx: Fx
var diorama: Diorama
var merchant: Merchant                 # the shopkeeper, in a shop only

var _world: Node3D
var _views: Array[SubViewport] = []
var _cams: Array[Camera3D] = []
var _cur := 0
var _screen: ColorRect
var _mat: ShaderMaterial
var _env: Environment
var _room = null
var _slide := -1.0                     # 0..1 while a room slides in
var _slide_dir := Vector2.ZERO
var _trauma := 0.0
var _punch := 0.0
var _hurt := 0.0
var _lean := Vector2.ZERO
var _time := 0.0
var _quality := 1.0
var _black := 0.0
var _warmed := {}                      # floors whose props are built or being built


func _ready() -> void:
	Tex.warm()
	_warm(1)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	for i in 2:
		var v := SubViewport.new()
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.audio_listener_enable_3d = false
		v.handle_input_locally = false
		if i == 0:
			v.own_world_3d = true
		add_child(v)
		if i == 1:
			v.world_3d = _views[0].find_world_3d()
		var c := Camera3D.new()
		c.environment = _env
		v.add_child(c)
		c.current = true
		_views.append(v)
		_cams.append(c)
	_world = Node3D.new()
	_views[0].add_child(_world)
	actors = Actors.new()
	room_view = RoomView.new()
	loot = LootView.new()
	fx = Fx.new()
	diorama = Diorama.new()
	for n: Node3D in [room_view, loot, actors, fx, diorama]:
		_world.add_child(n)
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/shaders/screen.gdshader")
	_screen.material = _mat
	add_child(_screen)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_use(0)


func _fit() -> void:
	var px := Vector2(get_viewport().get_visible_rect().size) * get_viewport().get_screen_transform().get_scale()
	var size := Vector2i((px * _quality).max(Vector2(64, 64)))
	for v in _views:
		v.size = size
	_place_camera()


## Renders the world at a fraction of the screen's resolution (1 = full).
func set_quality(q: float) -> void:
	_quality = clampf(q, 0.5, 1.0)
	_fit()


func _use(i: int) -> void:
	_cur = i
	_views[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_views[1 - i].render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mat.set_shader_parameter("picture", _views[i].get_texture())
	_mat.set_shader_parameter("old_picture", _views[1 - i].get_texture())


# ---- A run --------------------------------------------------------------------------------
## Shows [param run] from its current room, replacing whatever was on stage.
func begin(run) -> void:
	diorama.close()
	for n: Node3D in [room_view, loot, actors, fx]:
		n.visible = true
	actors.clear()
	fx.clear()
	_slide = -1.0
	_hurt = 0.0
	_mat.set_shader_parameter("wash", 0.0)
	_enter(run)
	actors.capture(run)
	actors.snap()


func _enter(run) -> void:
	_mood(run.floor_n)
	_furnish(run.room, run)


## Builds everything that belongs to [param room] and forgets the previous one.
func _furnish(room, run) -> void:
	_room = room
	room_view.build(room, run)
	loot.build(room, run)
	fx.clear()
	_seat_merchant(room)
	_warm(room.floor_n)
	_warm(room.floor_n + 1)


## Builds the props of a floor in the background, before the queen gets there.
func _warm(floor_n: int) -> void:
	if Pal.FLOORS.has(floor_n) and not _warmed.has(floor_n):
		_warmed[floor_n] = true
		RoomView.warm(floor_n)


## Puts the shopkeeper behind his counter, or sends him away when [param room] is no shop.
func _seat_merchant(room) -> void:
	if merchant != null:
		merchant.queue_free()
		merchant = null
	if room == null or room.merchant == null:
		return
	merchant = Merchant.new()
	_world.add_child(merchant)
	merchant.position = Vector3(room.merchant.x * UNIT, 0.0, room.merchant.y * UNIT)
	merchant.rotation.y = PI
	merchant.scale = Vector3.ONE * merchant.size
	var shade := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = merchant.shadow * 1.15
	quad.orientation = PlaneMesh.FACE_Y
	shade.mesh = quad
	shade.material_override = Mats.stain()
	shade.position.y = 0.045
	merchant.add_child(shade)
	shade.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.6))


func _mood(floor_n: int) -> void:
	var look: Dictionary = Pal.FLOORS[floor_n]
	Mats.set_mood(floor_n, look)
	Mats.set_fog(24.0, 38.0)
	_env.background_color = look.fog


## Call after every simulation step.
func stepped(run) -> void:
	if run.trans != null and _slide < 0.0:
		_begin_slide(run)
	elif run.trans == null and run.room != _room:
		actors.leave_room()
		actors.leave_behind(run)
		_enter(run)
		actors.capture(run)
		actors.snap()
	else:
		actors.capture(run)
	if run.trans == null and _slide >= 0.0:
		_slide = -1.0
		_mat.set_shader_parameter("slide", Vector3.ZERO)
		actors.leave_behind(run)
		actors.capture(run)
		actors.snap()


## The room being left stays on screen as a still picture and slides out; the next one is built
## behind it and slides in, the queen already standing at its door.
func _begin_slide(run) -> void:
	var step: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "w": Vector2(-1, 0), "e": Vector2(1, 0)}[run.trans.dir]
	_slide = 0.0
	_slide_dir = step
	_use(1 - _cur)
	actors.leave_room()
	_furnish(run.trans.to, run)
	_place_camera()


## Every cue of the run passes here once.
func cue(cue_name: StringName, at: Vector2, data: Dictionary, run) -> void:
	actors.cue(cue_name, at, data, run)
	room_view.cue(cue_name, at, data)
	loot.cue(cue_name, at, data)
	fx.cue(cue_name, at, data)
	match cue_name:
		&"shake":
			_trauma = minf(1.0, _trauma + data.power)
		&"hurt":
			_hurt = 1.0
			_trauma = minf(1.0, _trauma + 0.45)
		&"boss_down":
			_punch = 1.0
		&"buy":
			if merchant != null:
				merchant.nod()
		&"transform":
			_punch = 0.6


## Draws one frame of the run, [param alpha] between the last two steps. [param dt] is 0 when frozen.
func update(run, dt: float, alpha: float) -> void:
	_time += dt
	if _slide >= 0.0 and run.trans != null:
		_slide = clampf(run.trans.t, 0.0, 1.0)
		var k := _slide * _slide * (3.0 - 2.0 * _slide)
		_mat.set_shader_parameter("slide", Vector3(_slide_dir.x, _slide_dir.y, k))
		var door := {"n": Vector2(136, 134), "s": Vector2(136, 10), "w": Vector2(262, 72), "e": Vector2(10, 72)}
		actors.place_party(run, door[run.trans.dir], _slide)
	actors.update(run, dt, alpha)
	room_view.update(run, dt)
	loot.update(run, dt)
	fx.update(run, dt, alpha)
	_trauma = maxf(0.0, _trauma - dt * 1.9)
	_punch = maxf(0.0, _punch - dt * 1.1)
	_hurt = maxf(0.0, _hurt - dt * 2.6)
	var q := actors.queen_position(run)
	if merchant != null:
		var to := q - merchant.position
		merchant.pose({"look": angle_difference(merchant.rotation.y, atan2(-to.x, -to.z))}, dt)
	_lean = _lean.lerp(Vector2(q.x - 8.5, q.z - 4.5) * FOLLOW, 1.0 - exp(-dt * 5.0))
	_place_camera()
	_light(run, q)
	var low: float = 0.16 if run.queen.hp <= 2 and run.queen.hp > 0 else 0.0
	_mat.set_shader_parameter("edge", Color(0.85, 0.06, 0.1, maxf(_hurt * 0.75, low * (0.75 + 0.25 * sin(_time * 5.0)))))
	_mat.set_shader_parameter("wash", clampf((1.4 - run.dying) / 1.1, 0.0, 0.85) if run.dying > 0.0 or run.over and not run.won else 0.0)
	_fade_floor(run)


func _fade_floor(run) -> void:
	var k := 0.0
	if run.fade != null:
		k = clampf(1.0 - absf(run.fade.t - 0.6) / 0.5, 0.0, 1.0)
	if k != _black:
		_black = k
		_mat.set_shader_parameter("black", k)


func _light(run, q: Vector3) -> void:
	var list: Array = [[q + Vector3(0, 1.1, 0.2), 4.2, Color("#ffe2b0"), 0.55]]
	for f in run.familiars:
		if f.kind == "firefly":
			list.append([Vector3(f.pos.x * UNIT, 0.8, f.pos.y * UNIT), 3.4, Pal.GOLD, 1.1])
	list.append_array(fx.lights())
	if merchant != null:
		var l: Array = merchant.light()
		list.append([merchant.position + l[0], l[1], l[2], l[3]])
	list.append_array(loot.lights())
	list.append_array(room_view.lights())
	Mats.set_lights(list)


func _place_camera() -> void:
	if _cams.is_empty():
		return
	var size := Vector2(_views[_cur].size)
	var aspect := size.x / maxf(1.0, size.y)
	var fov := CAM_FOV
	if aspect < WIDE:
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(CAM_FOV) * 0.5) * WIDE / aspect))
	var s := _trauma * _trauma * SHAKE_REACH
	var jolt := Vector3(sin(_time * 71.0) + sin(_time * 43.0), sin(_time * 59.0 + 1.0), 0.0) * 0.6 * s
	var lean := Vector3(_lean.x, 0.0, _lean.y)
	var cam := _cams[_cur]
	cam.fov = fov * (1.0 - 0.06 * _punch * _punch)
	cam.look_at_from_position(CAM_POS + lean + jolt, CAM_AT + lean + jolt * 0.8)


## The room position (simulation units) under a point of the interface.
func room_point(screen: Vector2) -> Vector2:
	var cam := _cams[_cur]
	var p := screen / get_viewport().get_visible_rect().size * Vector2(_views[_cur].size)
	var from := cam.project_ray_origin(p)
	var dir := cam.project_ray_normal(p)
	var hit := from + dir * ((0.3 - from.y) / dir.y)
	return Vector2(hit.x, hit.z) / UNIT


## Where a room position appears, in interface pixels.
func screen_point(at: Vector2, height := 0.0) -> Vector2:
	var p := _cams[_cur].unproject_position(Vector3(at.x * UNIT, height, at.y * UNIT))
	return p / Vector2(_views[_cur].size) * get_viewport().get_visible_rect().size


# ---- Menus --------------------------------------------------------------------------------
## The title picture: the logo over a slice of the colony.
func show_title() -> void:
	_menu()
	diorama.title()


## The stage where the ant [param char_id] stands to be chosen.
func show_choose(char_id: String) -> void:
	_menu()
	diorama.choose(char_id)


func _menu() -> void:
	for n: Node3D in [room_view, loot, actors, fx]:
		n.visible = false
	_seat_merchant(null)
	_slide = -1.0
	_mat.set_shader_parameter("slide", Vector3.ZERO)
	_mat.set_shader_parameter("wash", 0.0)
	_mat.set_shader_parameter("black", 0.0)
	_mat.set_shader_parameter("edge", Color(0, 0, 0, 0))
	_black = 0.0


## Draws one frame of the menu scene.
func update_menu(dt: float) -> void:
	_time += dt
	diorama.update(dt, _cams[_cur], Vector2(_views[_cur].size))
	_env.background_color = diorama.sky
	Mats.set_lights(diorama.lights())
