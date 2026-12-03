extends Node2D
## Fourmilière's screens: title, ant select, play, pause, game over, victory, figures.
## Runs the fixed-step loop, turns keyboard, mouse and touch into Game.input, and draws
## everything in 384 x 216 pixel art. Design: design/game-brief.md.

const STEP := 1.0 / 60.0
const W := 384.0
const H := 216.0
const OX := 56.0  ## inside of the room on screen (walls start at 40, 40)
const OY := 56.0
const SAVE_PATH := "user://fourmiliere_save.json"
const CONTROLS := ["ZQSD / WASD : bouger", "Maintiens le clic : viser", "Espace : dash", "F ou clic droit : objet actif", "E : pondre (la Reine)", "P : pause    M : muet"]
const PUFFCOL := {
	"acid": ["#eaffb0", "#b8ff3c", "#5fb82a"], "kill": ["#f2e6cc", "#c0a880", "#7a6448"], "boom": ["#fff0a0", "#ff9a2a", "#c0401a"],
	"hurt": ["#ffc0b0", "#ff5a4a", "#a02020"], "heal": ["#eaffe0", "#9be08a", "#4a8a4a"], "hatch": ["#ffffff", "#efe8d4", "#b8ad92"],
	"dust": ["#d8c8b0", "#a89480", "#7a6a5a"], "rubble": ["#6a5d72", "#463c4e", "#2a2230"], "gold": ["#fff4c0", "#ffd66b", "#c08a2a"],
}
const CRACK := [[0, 0], [1, 1], [1, 2], [2, 3], [3, 3], [-1, 1], [-2, 1], [-3, 2], [-4, 2], [0, -1], [1, -2], [2, -2], [3, -3], [-1, -2], [-1, -3], [-2, -4], [2, 0], [3, 1], [4, 1], [-2, 4], [-1, 3]]

var game: Game
var scene := "title"
var t := 0.0
var acc := 0.0
var sel := 0
var last_char := "cracheuse"
var run_index := 0
var unlocked := {}
var pressed := {}
var muted := false
var sound: Sound
var world: Node2D
var _sprite_layer: Node2D
var light_rect: ColorRect
var light_mat: ShaderMaterial
var fx_world: Node2D
var hud_smooth: Node2D  # linear-filtered layer over the HUD: menu sprites and vector hearts
var hud: Node2D
var frame_tex: ImageTexture
var floor_base := {}
var title_room: Game.Room
var _hitstop := 0.0
var _hurt_flash := 0.0  # red screen-edge flash after a hit, fades to 0
var _recoil := 0.0  # queen kicks back a little on each spit, fades to 0
var _corpses := []  # dying enemies: flipped on their back, legs twitching, fading out
var shx := 0.0
var shy := 0.0
var touch := {"on": false, "move_id": -1, "move_origin": Vector2.ZERO, "move_pos": Vector2.ZERO, "aim_id": -1, "aim_pos": Vector2.ZERO}
var _lights := PackedColorArray()
var _teal := PackedFloat32Array()
## Dev flags (command line, after --): --scene=, --char=, --demo, --shot=<png> and --frames=<n>.
var _shot_path := ""
var _shot_frames := 0
var _frames := 0
var _demo := false
var _boss := ""


func _ready() -> void:
	Cfg.load_config()
	_load_unlocks()
	RenderingServer.set_default_clear_color(Color("#07050a"))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sound = Sound.new()
	add_child(sound)
	var clip = _clip(self)
	world = Node2D.new()
	world.position = Vector2(-40, -40)
	clip.add_child(world)
	world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	world.draw.connect(func(): _draw_world_layer(world))
	var sprites = Node2D.new()
	sprites.position = Vector2(-40, -40)
	sprites.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip.add_child(sprites)
	sprites.draw.connect(func(): _draw_entities(sprites))
	_sprite_layer = sprites
	var light_layer = CanvasLayer.new()
	light_layer.layer = 1
	add_child(light_layer)
	light_rect = ColorRect.new()
	light_rect.position = Vector2(40, 40)
	light_rect.size = Vector2(304, 176)
	light_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light_mat = ShaderMaterial.new()
	light_mat.shader = load("res://src/shaders/canvas_fx_room_light.gdshader")
	light_rect.material = light_mat
	light_layer.add_child(light_rect)
	var fx_layer = CanvasLayer.new()
	fx_layer.layer = 2
	add_child(fx_layer)
	var fx_clip = _clip(fx_layer)
	fx_world = Node2D.new()
	fx_world.position = Vector2(-40, -40)
	fx_world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fx_clip.add_child(fx_world)
	fx_world.draw.connect(func(): _draw_fx_world(fx_world))
	hud = Node2D.new()
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fx_layer.add_child(hud)
	hud.draw.connect(func(): _draw_hud_layer(hud))
	hud_smooth = Node2D.new()
	hud_smooth.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fx_layer.add_child(hud_smooth)
	hud_smooth.draw.connect(func(): _draw_hud_smooth(hud_smooth))

	_lights.resize(32)
	_teal.resize(32)
	frame_tex = _frame_texture()
	title_room = Game.Room.new()
	title_room.id = 777
	title_room.type = "start"
	title_room.grid = Content.SPECIAL.start
	title_room.doors = {"w": _fake_room(), "e": _fake_room()}
	for ty in 9:
		for tx in 17:
			if title_room.grid[ty][tx] == "M":
				title_room.mush.append(Vector2(tx * 16 + 8, ty * 16 + 8))
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--scene="):
			scene = a.substr(8)
		elif a.begins_with("--char="):
			last_char = a.substr(7)
		elif a.begins_with("--shot="):
			_shot_path = a.substr(7)
		elif a.begins_with("--frames="):
			_shot_frames = int(a.substr(9))
		elif a.begins_with("--gallery"):
			_gallery = true
			_gallery_only = a.substr(10).split(",", false)
		elif a == "--dev-over":
			_dev_over = true
		elif a == "--demo":
			_demo = true
		elif a.begins_with("--room="):
			_demo = true
			_room_type = a.substr(7)
		elif a.begins_with("--boss="):
			_demo = true
			_boss = a.substr(7)
	if scene == "play" or _demo:
		_new_run(last_char)
	if _dev_over:
		scene = "over"
	if _demo and _boss != "":
		for id in ["split", "orbit", "firefly", "spitter", "bomb", "wings", "carapace", "homing"]:
			game.grant_item(id)
		game.banners.clear()
		for r in game.rooms:
			if r.type == "boss":
				r.boss_kind = _boss
				game.floor_n = 3 if _boss == "wqueen" else (2 if _boss in ["tqueen", "mantis"] else 1)
				r.floor_n = game.floor_n  # dev shortcut: dress the room like its floor
				r.tex = null
				game.enter_room(r, "s")
				game.banners.clear()
				game.queen.hp = 99
	elif _demo and _room_type != "":
		for r in game.rooms:
			if r.type == _room_type:
				game.enter_room(r, r.doors.keys()[0])
				game.banners.clear()
				break
	elif _demo:
		for r in game.rooms:
			if r.type == "normal" and r.depth >= 2:
				game.enter_room(r, r.doors.keys()[0])
				break


func _clip(parent: Node) -> Control:
	var c = Control.new()
	c.position = Vector2(40, 40)
	c.size = Vector2(304, 176)
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(c)
	return c


func _fake_room() -> Game.Room:
	var r = Game.Room.new()
	r.type = "normal"
	return r


# ---- Save: unlocks kept between runs -----------------------------------------------------
func _load_unlocks() -> void:
	for id in Content.ITEMS:
		if not id in Content.LOCKED:
			unlocked[id] = true
	if FileAccess.file_exists(SAVE_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if typeof(data) == TYPE_DICTIONARY:
			for id in data.get("unlocked", []):
				if Content.ITEMS.has(id):
					unlocked[id] = true


func _save_unlocks() -> void:
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	var extra = []
	for id in unlocked:
		if id in Content.LOCKED:
			extra.append(id)
	f.store_string(JSON.stringify({"unlocked": extra}))


func _new_run(char_name: String) -> void:
	last_char = char_name
	run_index += 1
	game = Game.new(char_name, int(Cfg.v("seed")) + run_index * 7919, unlocked, _save_unlocks)
	game.sfx.connect(sound.play)
	game.event.connect(_on_event)
	game.enemy_died.connect(_on_enemy_died)
	game.sfx.connect(func(n): if n == "spit": _recoil = 1.0)
	scene = "play"


func _on_enemy_died(e) -> void:
	var name = "centiHead" if e.kind == "centi" else e.kind
	if SPRITES.has(name):
		_corpses.append({"kind": name, "x": e.x, "y": e.y, "dir": e.dir, "t": 0.0, "room": game.room, "flip": randf() < 0.5})


func _on_event(name: String) -> void:
	if name.begins_with("kill:"):
		_hitstop = maxf(_hitstop, Cfg.v("hitstop_kill"))
	elif name == "hurt":
		_hitstop = maxf(_hitstop, Cfg.v("hitstop_hurt"))
		_hurt_flash = 1.0
	if name == "over":
		scene = "over"
	elif name == "win":
		scene = "results"


# ---- Input ------------------------------------------------------------------------------
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		pressed[ev.physical_keycode] = true
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			pressed["mouse2"] = true
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			pressed["click"] = true
	elif ev is InputEventScreenTouch:
		_touch_event(ev)
	elif ev is InputEventScreenDrag:
		var p = _to_view(ev.position)
		if ev.index == touch.move_id:
			touch.move_pos = p
		elif ev.index == touch.aim_id:
			touch.aim_pos = p


func _to_view(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * p


func _touch_event(ev: InputEventScreenTouch) -> void:
	touch.on = true
	var p = _to_view(ev.position)
	if ev.pressed:
		pressed["click"] = true
		if scene != "play":
			return
		for b in _touch_buttons():
			if p.distance_to(b[1]) < 14:
				pressed[b[0]] = true
				return
		if p.x < W * 0.4 and touch.move_id < 0:
			touch.move_id = ev.index
			touch.move_origin = p
			touch.move_pos = p
		elif touch.aim_id < 0:
			touch.aim_id = ev.index
			touch.aim_pos = p
	else:
		if ev.index == touch.move_id:
			touch.move_id = -1
		if ev.index == touch.aim_id:
			touch.aim_id = -1


func _touch_buttons() -> Array:
	var out = [["tdash", Vector2(362, 196)], ["tactive", Vector2(362, 168)]]
	if game != null and game.C().get("swarm", false):
		out.append(["tlay", Vector2(334, 196)])
	return out


func _hit(code) -> bool:
	return pressed.has(code)


func _fill_input() -> void:
	var mx = 0.0
	var my = 0.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		mx += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		mx -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		my += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		my -= 1
	if touch.move_id >= 0:
		var v: Vector2 = (touch.move_pos - touch.move_origin) / 18.0
		if v.length() > 1.0:
			v = v.normalized()
		if v.length() > 0.15:
			mx = v.x
			my = v.y
	var aiming: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or touch.aim_id >= 0
	var mp: Vector2 = touch.aim_pos if touch.aim_id >= 0 else get_global_mouse_position()
	game.input.mx = mx
	game.input.my = my
	game.input.aim = aiming
	game.input.ax = mp.x - OX
	game.input.ay = mp.y - OY
	game.input.clicked = _hit("click")
	game.input.dash = _hit(KEY_SPACE) or _hit("tdash")
	game.input.lay = _hit(KEY_E) or _hit("tlay")
	game.input.active = _hit(KEY_F) or _hit("mouse2") or _hit("tactive")
	if _demo and not game.enemies.is_empty():
		var e = game.enemies[0]
		game.input.aim = true
		game.input.ax = e.x
		game.input.ay = e.y
		game.input.mx = sin(t)
		game.input.my = cos(t * 0.7)


# ---- Loop --------------------------------------------------------------------------------
func _process(delta: float) -> void:
	acc += minf(delta, 0.25)
	while acc >= STEP:
		_step()
		acc -= STEP
	_music()
	_update_lights()
	_frames += 1
	if _shot_path != "" and _frames == _shot_frames:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
		get_tree().quit()
	queue_redraw()
	world.queue_redraw()
	_sprite_layer.queue_redraw()
	fx_world.queue_redraw()
	hud_smooth.queue_redraw()
	hud.queue_redraw()


func _step() -> void:
	t += STEP
	if _hit(KEY_M):
		muted = not muted
		AudioServer.set_bus_mute(0, muted)
	match scene:
		"title":
			if _hit(KEY_ENTER) or _hit(KEY_SPACE) or _hit("click"):
				scene = "select"
		"select":
			var n = Content.CHAR_IDS.size()
			if _hit(KEY_A) or _hit(KEY_LEFT):
				sel = (sel + n - 1) % n
			if _hit(KEY_D) or _hit(KEY_RIGHT):
				sel = (sel + 1) % n
			var mp = _pointer()
			if _hit("click") and mp.y > 48 and mp.y < 194:
				var i = floori((mp.x - 12) / 124.0)
				if i == 1:
					_new_run(Content.CHAR_IDS[sel])
				elif i == 0 or i == 2:
					sel = (sel + i - 1 + n) % n
			if _hit(KEY_ENTER) or _hit(KEY_SPACE):
				_new_run(Content.CHAR_IDS[sel])
		"play":
			if _hit(KEY_P) or _hit(KEY_ESCAPE):
				scene = "pause"
			else:
				_fill_input()
				if _hitstop > 0.0:
					_hitstop -= STEP  # freeze the simulation for a beat on big hits
				else:
					game.step(STEP)
					for c in _corpses:
						c.t += STEP
					_corpses = _corpses.filter(func(c): return c.t < Cfg.v("corpse_time") and c.room == game.room)
		"pause":
			if _hit(KEY_P) or _hit(KEY_ESCAPE) or _hit("click"):
				scene = "play"
		"over", "results":
			if _hit(KEY_R) or _hit("click"):
				_new_run(last_char)
			elif _hit(KEY_ENTER):
				scene = "select"
	pressed.clear()


func _pointer() -> Vector2:
	return touch.aim_pos if touch.on else get_global_mouse_position()


func _music() -> void:
	if scene in ["play", "pause"] and game != null and not game.won:
		sound.music("boss" if game.boss != null else ("shop" if game.room.type == "shop" else "explore"))
	else:
		sound.music("win" if scene == "results" else "menu")


var _nl := 0


func _add_light(x: float, y: float, r: float, i: float, teal: bool) -> void:
	if _nl < 32:
		_lights[_nl] = Color(x + OX, y + OY, r, i)
		_teal[_nl] = 1.0 if teal else 0.0
		_nl += 1


func _update_lights() -> void:
	_nl = 0
	var on = scene in ["title", "play", "pause", "over", "results"]
	light_rect.visible = on
	if not on:
		return
	if scene == "title":
		for m in title_room.mush:
			_add_light(m.x, m.y, 50, 0.6, true)
		_add_light(_procession_lead(), 72, 70, 0.65, false)
	elif game.trans == null:
		var g = game
		for l in g.room_lights:
			_add_light(l.x + shx, l.y + shy, 50, 0.6 * (0.9 + 0.1 * sin(g.t * 2.7 + l.x)), true)
		_add_light(g.queen.x + shx, g.queen.y + shy, Cfg.v("queen_light"), 0.62, false)
		for p in g.room.pedestals:
			_add_light(p.x + shx, p.y + shy, 30, 0.4, true)
		for f in g.familiars:
			if f.kind == "firefly":
				_add_light(f.x + shx, f.y + shy, 50, 0.5, false)
		for f in g.flashes:
			_add_light(f.x + shx, f.y + shy, f.r, 0.9 * (1.0 - f.t / f.max), false)
	light_mat.set_shader_parameter("lights", _lights)
	light_mat.set_shader_parameter("teal", _teal)
	light_mat.set_shader_parameter("count", _nl)
	light_mat.set_shader_parameter("ambient", Cfg.v("ambient_light"))


# ---- Room pictures ------------------------------------------------------------------------
func _rock_color(x: int, y: int, salt: int, pal: Array) -> String:
	var cs = 9.0
	var cx = floori(x / cs)
	var cy = floori(y / cs)
	var d1 = 1e9
	var d2 = 1e9
	var fx = 0.0
	var fy = 0.0
	var fid = 0.0
	for j in range(-1, 2):
		for i in range(-1, 2):
			var gx = cx + i
			var gy = cy + j
			var px = (gx + 0.15 + Art.hash01(gx, gy, salt) * 0.7) * cs
			var py = (gy + 0.15 + Art.hash01(gx, gy, salt + 1) * 0.7) * cs
			var d = (x - px) * (x - px) + (y - py) * (y - py)
			if d < d1:
				d2 = d1
				d1 = d
				fx = px
				fy = py
				fid = Art.hash01(gx, gy, salt + 2)
			elif d < d2:
				d2 = d
	if sqrt(d2) - sqrt(d1) < 1.1:
		return pal[0]
	var s = (x - fx) + (y - fy)
	var base = 2 if fid < 0.5 else 3
	return pal[base + 2] if s < -3.5 else (pal[1] if s > 3.5 else pal[base])


func _soil_color(x: int, y: int, salt: int, pal: Array) -> String:
	var n = Art.hash01(x >> 2, y >> 2, salt) * 0.55 + Art.hash01(x >> 3, y >> 3, salt + 9) * 0.25 + Art.hash01(x, y, salt + 3) * 0.2
	return pal[0] if n < 0.28 else (pal[1] if n < 0.48 else (pal[2] if n < 0.7 else (pal[3] if n < 0.88 else pal[4])))


const RS := 3  # room textures are built at 3x the game resolution and drawn scaled down


## Tiles [param tile] mirrored 2x2 (always seamless) into [param img] over [param rect].
func _tile_into(img: Image, tile: Image, rect: Rect2i, mirror := true) -> void:
	var w = tile.get_width()
	var h = tile.get_height()
	if not mirror:  # the texture is already seamless (tools/sprites/make_seamless.py)
		for y in range(rect.position.y, rect.end.y, h):
			for x in range(rect.position.x, rect.end.x, w):
				img.blit_rect(tile, Rect2i(0, 0, mini(w, rect.end.x - x), mini(h, rect.end.y - y)), Vector2i(x, y))
		return
	var block = Image.create_empty(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	var fx = tile.duplicate()
	fx.flip_x()
	var fy = tile.duplicate()
	fy.flip_y()
	var fxy = fx.duplicate()
	fxy.flip_y()
	block.blit_rect(tile, Rect2i(0, 0, w, h), Vector2i(0, 0))
	block.blit_rect(fx, Rect2i(0, 0, w, h), Vector2i(w, 0))
	block.blit_rect(fy, Rect2i(0, 0, w, h), Vector2i(0, h))
	block.blit_rect(fxy, Rect2i(0, 0, w, h), Vector2i(w, h))
	var y = rect.position.y
	while y < rect.end.y:
		var x = rect.position.x
		while x < rect.end.x:
			img.blit_rect(block, Rect2i(0, 0, mini(w * 2, rect.end.x - x), mini(h * 2, rect.end.y - y)), Vector2i(x, y))
			x += w * 2
		y += h * 2


## A hand-drawn texture from assets/sprites, resized to [param px] and tuned (brightness, contrast, saturation).
func _tex_img(name: String, px: int, bcs: Vector3) -> Image:
	var tex = _sprite(name)
	if tex == null:
		return null
	var im: Image = tex.get_image()
	im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(px, px, Image.INTERPOLATE_LANCZOS)
	im.adjust_bcs(bcs.x, bcs.y, bcs.z)
	return im


func _floor_base(f: int) -> Image:
	if floor_base.has(f):
		return floor_base[f]
	var tune = {1: [80, Vector3(0.92, 0.7, 0.8)], 2: [96, Vector3(0.95, 0.65, 0.8)], 3: [136, Vector3(0.88, 0.42, 0.55)]}[f]
	var fl = _tex_img("tex_floor%d" % f, tune[0] * RS, tune[1])
	var wl = _tex_img("tex_wall%d" % f, 56 * RS, Vector3(0.75, 1.0, 0.9))
	if fl == null or wl == null:
		return _floor_base_pixel(f)
	var img = Image.create_empty(304 * RS, 176 * RS, false, Image.FORMAT_RGBA8)
	_tile_into(img, wl, Rect2i(0, 0, 304 * RS, 176 * RS))
	_tile_into(img, fl, Rect2i(16 * RS, 16 * RS, 272 * RS, 144 * RS), f != 3)
	var edge = Color(Art.WALL[f][0])
	img.fill_rect(Rect2i(16 * RS - 3, 16 * RS - 3, 272 * RS + 6, 3), edge)
	img.fill_rect(Rect2i(16 * RS - 3, 160 * RS, 272 * RS + 6, 3), edge)
	img.fill_rect(Rect2i(16 * RS - 3, 16 * RS - 3, 3, 144 * RS + 6), edge)
	img.fill_rect(Rect2i(288 * RS, 16 * RS - 3, 3, 144 * RS + 6), edge)
	floor_base[f] = img
	return img


func _floor_base_pixel(f: int) -> Image:
	if floor_base.has(f):
		return floor_base[f]
	var img = Image.create_empty(304, 176, false, Image.FORMAT_RGBA8)
	var soil: Array = Art.SOIL[f]
	var wall: Array = Art.WALL[f]
	var salt = f * 131 + 7
	var cache = {}
	for y in 176:
		for x in 304:
			var ix = x - 16
			var iy = y - 16
			var col: String
			if ix >= 0 and iy >= 0 and ix < 272 and iy < 144:
				col = _soil_color(ix, iy, salt, soil)
				var lx = ix & 7
				var ly = iy & 7
				if Art.hash01(ix >> 3, iy >> 3, salt + 5) < 0.05 and lx > 2 and lx < 5 and ly > 2 and ly < 5:
					col = soil[0] if ly == 4 else "#8a7460"
				if f == 2 and Art.hash01(ix >> 4, iy >> 4, salt + 11) < 0.12:
					var pr = 3 + Art.hash01(ix >> 4, iy >> 4, salt + 12) * 4
					var pdx = (ix & 15) - 8.0
					var pdy = ((iy & 15) - 8.0) * 1.6
					var pd = sqrt(pdx * pdx + pdy * pdy)
					if pd < pr - 1 or (pd < pr + 0.5 and (ix + iy) % 2 == 1):
						col = ("#8aa8c8" if Art.hash01(ix, iy, salt + 1) < 0.12 else "#3a5068") if pd < pr - 2 else ("#3a5068" if pd < pr - 1 else "#2c3c50")
				if iy < 4 and (iy < 2 or (ix + iy) % 2 == 1):
					col = soil[0]
				if ix < 3 and (ix < 1 or (ix + iy) % 2 == 1):
					col = soil[0]
			else:
				col = _rock_color(x, y, salt, wall)
				var edge = ((iy == -1 or iy == 144) and ix >= -1 and ix <= 272) or ((ix == -1 or ix == 272) and iy >= -1 and iy <= 144)
				var rim = (iy == -2 and ix >= -2 and ix <= 273) or (ix == -2 and iy >= -2 and iy <= 145)
				if edge:
					col = wall[0]
				elif rim:
					col = wall[4]
				if f == 2 and Art.hash01(x, y >> 2, salt + 7) < 0.012:
					col = "#7aa0c8"
			if not cache.has(col):
				cache[col] = Color(col)
			img.set_pixel(x, y, cache[col])
	floor_base[f] = img
	return img


func _door_style(r: Game.Room, d: String) -> String:
	var n: Game.Room = r.doors[d]
	var tt = r.type if (r.type != "normal" and r.type != "start") else n.type
	if tt == "secret":
		return "secret"
	return tt if Content.FRAMECOL.has(tt) else "normal"


func room_tex(r: Game.Room) -> ImageTexture:
	if r.tex != null:
		return r.tex
	var f = maxi(1, r.floor_n)
	var img: Image = _floor_base(f).duplicate()
	if img.get_width() > 304:
		r.tex = ImageTexture.create_from_image(_room_hires(r, f, img))
		return r.tex
	var soil: Array = Art.SOIL[f]
	var wall: Array = Art.WALL[f]
	for dn in r.doors:
		var p: Array = Game.DOORS[dn]
		var st = _door_style(r, dn)
		var horiz = dn == "n" or dn == "s"
		var x0 = int(p[0]) + 16 - 8
		var y0 = int(p[1]) + 16 - 8
		for yy in 16:
			for xx in 16:
				var depth: int = yy if dn == "n" else (15 - yy if dn == "s" else (xx if dn == "w" else 15 - xx))
				var col = Color(soil[0]) if (depth > 12 and (xx + yy) % 2 == 1) else (Color("#140c0e") if depth > 9 else Color("#080506"))
				img.set_pixel(x0 + xx, y0 + yy, col)
		if st == "secret":
			for k in 16:
				for side in [-1, 16]:
					if Art.hash01(k, side, r.id + 21) < 0.6:
						var xx = x0 + side if horiz else x0 + k
						var yy = y0 + k if horiz else y0 + side
						if xx >= 0 and yy >= 0 and xx < 304 and yy < 176:
							img.set_pixel(xx, yy, Color(wall[1]))
			continue
		var fc: Array = Content.FRAMECOL[st]
		for k in range(-1, 17):
			for tt in 3:
				var col = Color(fc[tt])
				var kk = clampi(k, 0, 15)
				if horiz:
					img.set_pixel(x0 - 3 + tt, y0 + kk, col)
					img.set_pixel(x0 + 18 - tt, y0 + kk, col)
				else:
					img.set_pixel(x0 + kk, y0 - 3 + tt, col)
					img.set_pixel(x0 + kk, y0 + 18 - tt, col)
		if st == "boss" or st == "curse":
			for k in range(2, 15, 4):
				if horiz:
					img.set_pixel(x0, y0 + k, Color("#f4ecd8"))
					img.set_pixel(x0 + 15, y0 + k, Color("#f4ecd8"))
				else:
					img.set_pixel(x0 + k, y0, Color("#f4ecd8"))
					img.set_pixel(x0 + k, y0 + 15, Color("#f4ecd8"))
	for ty in 9:
		for tx in 17:
			var ch: String = r.grid[ty][tx]
			var x = 16 + tx * 16 + 8
			var y = 16 + ty * 16 + 8
			if ch == "R":
				var v = Art.hash01(tx, ty, r.id) < 0.5
				var name = ("rock3a" if v else "rock3b") if f == 3 else (("rock2a" if v else "rock2b") if f == 2 else ("rock0" if v else "rock1"))
				img.blend_rect(Art.fig_img(name), Rect2i(0, 0, 18, 18), Vector2i(x - 9, y - 9))
			elif ch == "M":
				img.blend_rect(Art.fig_img("mush"), Rect2i(0, 0, 16, 16), Vector2i(x - 8, y - 9))
	r.tex = ImageTexture.create_from_image(img)
	return r.tex


## Soft shadow the walls cast on the floor edges (floor rect starts at x, y; 272 x 144).
func _inner_shadow(ci: CanvasItem, x: float, y: float) -> void:
	for k in 7:
		var c = Color(0, 0, 0, 0.32 * pow(1.0 - k / 7.0, 1.6))
		ci.draw_rect(Rect2(x, y + k, 272, 1), c)
		ci.draw_rect(Rect2(x + k, y, 1, 144), c)
		ci.draw_rect(Rect2(x, y + 143 - k, 272, 1), Color(c, c.a * 0.6))
		ci.draw_rect(Rect2(x + 271 - k, y, 1, 144), Color(c, c.a * 0.6))


## Soft oval shadow under a creature of radius [param r].
func _shadow(ci: CanvasItem, x: float, y: float, r: float) -> void:
	_ellipse(ci, Vector2(x, y), r * 1.25, r * 0.55, Color(0, 0, 0, 0.18))
	_ellipse(ci, Vector2(x, y), r * 0.9, r * 0.38, Color(0, 0, 0, 0.2))


## The room at RS x resolution: door openings with their frames, rocks and mushrooms.
func _room_hires(r: Game.Room, f: int, img: Image) -> Image:
	for dn in r.doors:
		var p: Array = Game.DOORS[dn]
		var st = _door_style(r, dn)
		var horiz = dn == "n" or dn == "s"
		var x0 = (int(p[0]) + 8) * RS
		var y0 = (int(p[1]) + 8) * RS
		var S = 16 * RS
		if st == "secret":
			continue
		for k in 8:  # opening: dark, deepening toward the outside
			var c = Color("#140c0e").lerp(Color("#030203"), k / 7.0)
			var d = k * S / 16
			match dn:
				"n": img.fill_rect(Rect2i(x0, y0, S, S - d), c)
				"s": img.fill_rect(Rect2i(x0, y0 + d, S, S - d), c)
				"w": img.fill_rect(Rect2i(x0, y0, S - d, S), c)
				"e": img.fill_rect(Rect2i(x0 + d, y0, S - d, S), c)
		var fc: Array = Content.FRAMECOL[st]
		for tt in 3:
			var col = Color(fc[tt])
			if horiz:
				img.fill_rect(Rect2i(x0 - (3 - tt) * RS, y0 - RS, RS, S + 2 * RS), col)
				img.fill_rect(Rect2i(x0 + S + (2 - tt) * RS, y0 - RS, RS, S + 2 * RS), col)
			else:
				img.fill_rect(Rect2i(x0 - RS, y0 - (3 - tt) * RS, S + 2 * RS, RS), col)
				img.fill_rect(Rect2i(x0 - RS, y0 + S + (2 - tt) * RS, S + 2 * RS, RS), col)
		if st == "boss" or st == "curse":
			for k in range(2, 15, 4):
				var dot = Rect2i(0, 0, RS, RS)
				for o in ([Vector2i(x0, y0 + k * RS), Vector2i(x0 + S - RS, y0 + k * RS)] if horiz else [Vector2i(x0 + k * RS, y0), Vector2i(x0 + k * RS, y0 + S - RS)]):
					img.fill_rect(Rect2i(o, dot.size), Color("#f4ecd8"))
	var rock = _tex_img("env_rock", 20 * RS, Vector3(1.0 - 0.08 * (f - 1), 1.0, 1.0 - 0.15 * (f - 1)))
	var mush = _tex_img("env_mushrooms", 18 * RS, Vector3(1, 1, 1))
	var rock_f = rock.duplicate() if rock != null else null
	if rock_f != null:
		rock_f.flip_x()
	for ty in 9:
		for tx in 17:
			var ch: String = r.grid[ty][tx]
			var x = (16 + tx * 16 + 8) * RS
			var y = (16 + ty * 16 + 8) * RS
			if ch == "R" and rock != null:
				var rk = rock if Art.hash01(tx, ty, r.id) < 0.5 else rock_f
				img.blend_rect(rk, Rect2i(Vector2i.ZERO, rk.get_size()), Vector2i(x - rk.get_width() / 2, y - rk.get_height() / 2 - RS))
			elif ch == "M" and mush != null:
				img.blend_rect(mush, Rect2i(Vector2i.ZERO, mush.get_size()), Vector2i(x - mush.get_width() / 2, y - mush.get_height() / 2 - RS))
	return img


func _frame_texture() -> ImageTexture:
	var wl = _tex_img("tex_wall1", 72 * RS, Vector3(0.42, 1.0, 0.6))
	if wl != null:
		var big = Image.create_empty(384 * RS, 216 * RS, false, Image.FORMAT_RGBA8)
		_tile_into(big, wl, Rect2i(0, 40 * RS, 384 * RS, 176 * RS))
		big.fill_rect(Rect2i(0, 0, 384 * RS, 40 * RS), Color("#0e090c"))
		big.fill_rect(Rect2i(0, 38 * RS, 384 * RS, RS), Color("#060407"))
		big.fill_rect(Rect2i(0, 39 * RS, 384 * RS, RS), Color("#2c2028"))
		big.fill_rect(Rect2i(40 * RS, 40 * RS, 304 * RS, 176 * RS), Color.BLACK)
		return ImageTexture.create_from_image(big)
	var img = Image.create_empty(384, 216, false, Image.FORMAT_RGBA8)
	var cache = {}
	for y in 216:
		for x in 384:
			var col: String
			if y < 40:
				col = "#2c2028" if y == 39 else ("#060407" if y == 38 else ("#100a0e" if ((x + y) % 2 == 1 and y > 35) else "#0e090c"))
			elif x >= 40 and x < 344 and y >= 40:
				col = "#000000"
			else:
				col = _rock_color(x, y, 4242, Art.FRAMEP)
			if not cache.has(col):
				cache[col] = Color(col)
			img.set_pixel(x, y, cache[col])
	return ImageTexture.create_from_image(img)


# ---- Drawing -----------------------------------------------------------------------------
func _draw() -> void:
	draw_texture_rect(frame_tex, Rect2(0, 0, 384, 216), false)


func _draw_clipped(ci: CanvasItem, tex: Texture2D, pos: Vector2) -> void:
	ci.draw_texture(tex, pos.round())


func _draw_world_layer(ci: CanvasItem) -> void:
	match scene:
		"title":
			ci.draw_texture_rect(room_tex(title_room), Rect2(40, 40, 304, 176), false)
		"play", "pause", "over", "results":
			var g = game
			var trauma = clampf(g.shake / Cfg.v("shake_full"), 0.0, 1.0)
			var amp = Cfg.v("shake_px") * trauma * trauma  # trauma squared: small hits barely move, big ones punch
			shx = amp * (sin(t * 71.0) + sin(t * 113.0) * 0.5) / 1.5
			shy = amp * (sin(t * 89.0 + 1.3) + sin(t * 127.0) * 0.5) / 1.5
			if g.trans != null:
				var tr = g.trans
				var p: float = 2 * tr.t * tr.t if tr.t < 0.5 else 1 - 2 * (1 - tr.t) * (1 - tr.t)
				var v: Vector2i = Game.DIRV[tr.d]
				var dx = -v.x * 304 * p
				var dy = -v.y * 176 * p
				ci.draw_texture_rect(room_tex(tr.from), Rect2(Vector2(40 + dx, 40 + dy), Vector2(304, 176)), false)
				ci.draw_texture_rect(room_tex(tr.to), Rect2(Vector2(40 + dx + v.x * 304, 40 + dy + v.y * 176), Vector2(304, 176)), false)
			else:
				_draw_world(ci, g)


func _draw_world(ci: CanvasItem, g: Game) -> void:
	var r: Game.Room = g.room
	var X = OX + shx
	var Y = OY + shy
	var q: Game.Queen = g.queen
	ci.draw_texture_rect(room_tex(r), Rect2(40 + shx, 40 + shy, 304, 176), false)
	_inner_shadow(ci, 56 + shx, 56 + shy)
	for d in r.doors:
		if not g.door_open(r, d):
			var plug = _sprite("env_plug%d" % maxi(1, r.floor_n))
			if plug != null:
				_draw_sprite(ci, plug, X + Game.DOORS[d][0], Y + Game.DOORS[d][1], 0.0, 19, 0.0, false, false)
			else:
				Art.blit(ci, Art.fig("plug"), X + Game.DOORS[d][0], Y + Game.DOORS[d][1])
	var w = g.wall
	if w != null and not w.done:
		var cx = roundi(X + w.x + (1 if w.hit_t > 0 else 0))
		var cy = roundi(Y + w.y)
		var broken = 1.0 - w.hp / Cfg.v("secret_wall_hp")
		var crack = _sprite("env_crack")
		if crack != null:
			_draw_sprite(ci, crack, cx, cy, 0.0, 12 + broken * 12, 0.0, false, false)
		else:
			for c in CRACK:
				ci.draw_rect(Rect2(cx + c[0], cy + c[1], 1, 1), Color("#07050a"))
	if r.trapdoor:
		_draw_sprite(ci, _sprite("env_trapdoor"), X + 136, Y + 96, 0.0, 28, 0.0, false, false)
	for tr in r.traps:
		var c = Vector2(X + tr.x, Y + tr.y)
		if tr.kind == "spike":
			_ellipse(ci, c, 8, 5, Color(0, 0, 0, 0.25))
			for o in [Vector2(-4, -3), Vector2(4, -3), Vector2(-4, 3), Vector2(4, 3), Vector2(0, 0)]:
				var pts = PackedVector2Array([c + o + Vector2(-2.2, 1.5), c + o + Vector2(2.2, 1.5), c + o + Vector2(0, -3.2)])
				ci.draw_colored_polygon(pts, Color("#8a8090"))
				ci.draw_polyline(PackedVector2Array([pts[0], pts[2], pts[1]]), Art.OUT, 0.8, true)
				ci.draw_line(c + o + Vector2(0, -3.0), c + o + Vector2(0.6, 0.5), Color("#e8e0f0"), 0.6, true)
		else:
			_ellipse(ci, c, 7.5, 4.5, Color(0.55, 0.32, 0.08, 0.85))
			_ellipse(ci, c + Vector2(-0.5, -0.4), 6.3, 3.4, Color("#c8842a"))
			_ellipse(ci, c + Vector2(-2, -1.4), 2.6, 1.1, Color(1, 0.92, 0.6, 0.8))
	for c in r.chests:
		_shadow(ci, X + c.x, Y + c.y + 5, 8)
		_draw_sprite(ci, _sprite("env_chest"), X + c.x, Y + c.y, 0.0, 17, 0.0, false, false)
		if c.open:
			_ellipse(ci, Vector2(X + c.x, Y + c.y - 1), 6, 2.5, Color("#140a08"))
	for wb in g.webs:
		_draw_sprite(ci, _sprite("env_web"), X + wb.x, Y + wb.y, 0.0, 18, 0.0, false, false)
	for k in g.silk:
		_draw_sprite(ci, _sprite("env_silk"), X + k.x, Y + k.y, 0.0, 16, 0.0, false, false)
	for p in r.pedestals:
		_shadow(ci, X + p.x, Y + p.y + 7, 8)
		_draw_sprite(ci, _sprite("env_pedestal"), X + p.x, Y + p.y + 2, 0.0, 17, 0.0, false, false)
	for p in r.pickups:
		var z = sin(p.t / 0.45 * PI) * 5 if p.t < 0.45 else 0.0
		_shadow(ci, X + p.x, Y + p.y + 3, 3.5)
		var pk = {"key": ["pickup_key", 10], "food": ["pickup_food", 7], "bigfood": ["pickup_bigfood", 10]}.get(p.kind)
		if p.kind == "heart":
			_heart(ci, Vector2(X + p.x, Y + p.y - z), 8, 2)
		elif pk != null and _sprite(pk[0]) != null:
			_draw_sprite(ci, _sprite(pk[0]), X + p.x, Y + p.y - z + sin(g.t * 3 + p.x) * 0.6, 0.0, pk[1], 0.0, false, false)
		else:
			Art.blit(ci, Art.fig(p.kind), X + p.x, Y + p.y - z)
	for h in g.hatching:
		var ripe = h.t > Cfg.v("hatch_time") * 0.6
		var wob = sin(h.t * 40) * 0.12 if ripe else 0.0
		_draw_sprite(ci, _sprite("egg"), X + h.x, Y + h.y, wob - PI / 2, 9, 0.0, h.t > Cfg.v("hatch_time") - 0.15, true)
	_ex = X
	_ey = Y


const SPRITES := {
	"soldier": ["worker_soldier", 18], "kamikaze": ["worker_kamikaze", 18], "nurse": ["worker_nurse", 17], "carrier": ["worker_carrier", 18],
	"honeypot": ["worker_honeypot", 18], "larva": ["larva", 10], "termite": ["enemy_termite", 20], "nasute": ["enemy_nasute", 20],
	"beetle": ["enemy_beetle", 22], "spider": ["enemy_spider", 25], "wasp": ["enemy_wasp", 23], "gnat": ["enemy_gnat", 10],
	"worm": ["enemy_worm", 18], "mound": ["enemy_mound", 16], "roller": ["enemy_roller", 14], "centiHead": ["boss_centipede_head", 24],
	"centiSeg": ["boss_centipede_segment", 18], "tqueen": ["boss_termite_queen", 54], "rhino": ["boss_rhino", 44], "mantis": ["boss_mantis", 42],
	"wqueen": ["boss_wasp_queen", 54], "merchant": ["npc_merchant", 22],
}
var _ex := 0.0
var _ey := 0.0
var _tex_cache := {}
var _legs_extra := {}  # LEGS variants built at run time, e.g. a hero wearing the wings item
var _dev_over := false  # dev: --dev-over shows the game-over screen of a demo run
var _room_type := ""  # dev: --room=<type> starts the demo in a room of that type
var _gallery := false  # dev: --gallery[=prefix,...] shows legged sprites walking in place
var _gallery_only: PackedStringArray = []


## Item icon: the hand-drawn one pre-shrunk to 3x its 14 px slot (crisp on any layer), else the pixel one.
func _icon_tex(id: String) -> Texture2D:
	var k = "icon42:" + id
	if not _tex_cache.has(k):
		var src = _sprite("icon_" + id)
		if src == null:
			_tex_cache[k] = Art.icon(id)
		else:
			var im: Image = src.get_image()
			im.decompress()
			var sc = 42.0 / maxf(im.get_width(), im.get_height())
			im.resize(maxi(1, roundi(im.get_width() * sc)), maxi(1, roundi(im.get_height() * sc)), Image.INTERPOLATE_LANCZOS)
			var sq = Image.create_empty(42, 42, false, Image.FORMAT_RGBA8)
			sq.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), (Vector2i(42, 42) - im.get_size()) / 2)
			_tex_cache[k] = ImageTexture.create_from_image(sq)
	return _tex_cache[k]


## The hand-drawn sprite file (res://assets/sprites/<file>.png), or null when missing.
func _sprite(file: String) -> Texture2D:
	if not _tex_cache.has(file):
		var path = "res://assets/sprites/%s.png" % file
		_tex_cache[file] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[file]


## Legs drawn by code under a legless body sprite, in units of the sprite size (facing up = -y).
## hips: y of the three hip pairs; reach: leg length; ant: antenna base y (or null); col: leg colour.
const LEGS := {
	"hero_cracheuse": {"hips": [-0.2, -0.13, -0.07], "half": 0.07, "reach": 0.34, "ant": -0.42, "col": Color("#4d9a66")},
	"hero_reine": {"hips": [-0.18, -0.106, -0.031], "half": 0.07, "reach": 0.34, "ant": -0.43, "col": Color("#b8862a")},
	"hero_legionnaire": {"hips": [-0.028, 0.033, 0.094], "half": 0.06, "reach": 0.32, "ant": -0.251, "col": Color("#7d573a")},
	"hero_balle": {"hips": [-0.151, -0.084, -0.017], "half": 0.06, "reach": 0.34, "ant": -0.396, "col": Color("#a8441c")},
	"hero_feu": {"hips": [-0.22, -0.148, -0.077], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#c2481a")},
	"hero_moissonneuse": {"hips": [-0.217, -0.147, -0.077], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#7a4a22")},
	"hero_tisserande": {"hips": [-0.22, -0.148, -0.077], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#cdb48a")},
	"worker_soldier": {"hips": [-0.025, 0.033, 0.091], "half": 0.06, "reach": 0.32, "ant": -0.251, "col": Color("#9a4428")},
	"worker_kamikaze": {"hips": [-0.217, -0.147, -0.076], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#9a3a20")},
	"worker_nurse": {"hips": [-0.18, -0.106, -0.031], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#6f9a6a")},
	"worker_carrier": {"hips": [-0.213, -0.145, -0.077], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#7a4a22")},
	"worker_honeypot": {"hips": [-0.217, -0.147, -0.076], "half": 0.07, "reach": 0.34, "ant": -0.44, "col": Color("#7a4a22")},
	"enemy_termite": {"hips": [-0.155, -0.102, -0.048], "half": 0.06, "reach": 0.34, "ant": -0.41, "col": Color("#c99a5a")},
	"enemy_nasute": {"hips": [-0.21, -0.16, -0.11], "half": 0.07, "reach": 0.34, "ant": null, "col": Color("#c99a5a")},
	"enemy_beetle": {"hips": [-0.08, 0.04, 0.16], "half": 0.16, "reach": 0.4, "ant": null, "col": Color("#26345e"), "spread": [-0.6, 0.6]},
	"enemy_spider": {"hips": [-0.33, -0.27, -0.21, -0.15], "half": 0.12, "reach": 0.62, "ant": null, "col": Color("#34343c"), "spread": [-1.1, 1.0], "w": 0.6},
	"boss_rhino": {"hips": [0.0, 0.12, 0.24], "half": 0.16, "reach": 0.38, "ant": null, "col": Color("#7a4e30"), "spread": [-0.6, 0.6]},
	"boss_mantis": {"hips": [-0.09, -0.02], "half": 0.05, "reach": 0.42, "ant": -0.47, "col": Color("#3f8a5a"), "spread": [0.1, 0.7]},
	"npc_merchant": {"hips": [-0.28, -0.187, -0.093, 0.0, 0.093, 0.187, 0.28], "half": 0.2, "reach": 0.22, "ant": -0.42, "col": Color("#6e6e78"), "spread": [-0.4, 0.4], "w": 0.6},
	"enemy_wasp": {"hips": [-0.2, -0.14, -0.08], "half": 0.06, "reach": 0.2, "ant": -0.46, "col": Color("#2e2e2e"), "spread": [0.2, 0.9], "wings": [-0.2, 0.42, 0.2]},
	"enemy_gnat": {"hips": [-0.12, -0.06, 0.0], "half": 0.05, "reach": 0.22, "ant": -0.45, "col": Color("#3a3a3a"), "spread": [0.2, 0.9], "w": 0.6, "wings": [-0.12, 0.45, 0.22]},
	"boss_wasp_queen": {"hips": [-0.17, -0.11, -0.05], "half": 0.07, "reach": 0.24, "ant": -0.44, "col": Color("#3a2a10"), "spread": [0.2, 0.9], "wings": [-0.17, 0.5, 0.24]},
	"boss_centipede_segment": {"hips": [0.0], "half": 0.3, "reach": 0.35, "ant": null, "col": Color("#8a3418"), "spread": [0.1, 0.1], "w": 0.8},
	"boss_termite_queen": {"hips": [-0.36, -0.32, -0.28], "half": 0.05, "reach": 0.12, "ant": -0.45, "col": Color("#b8662a"), "w": 0.5},
}
const OUTLINE := Color("#2a1608")


## Draws a hand-drawn sprite centred on (x, y), turned to face [param ang] (drawn facing up),
## [param size] px on its longest side, flashing when hit. Sprites listed in LEGS get
## code-drawn legs (tripod gait driven by [param walk]) and antennae.
func _draw_sprite(ci: CanvasItem, tex: Texture2D, x: float, y: float, ang: float, size: float, walk := 0.0, flash := false, turn := true, file := "", tint := Color.WHITE) -> void:
	var s = size / maxf(tex.get_width(), tex.get_height())
	var mod = (Color(2.2, 2.2, 2.2) if flash else Color.WHITE) * tint
	var lg = LEGS.get(file, _legs_extra.get(file))
	var sway = 0.0 if lg == null else 0.04 * sin(walk * PI)
	ci.draw_set_transform(Vector2(x, y), (ang + PI / 2 if turn else 0.0) + sway, Vector2.ONE)
	if lg != null:
		_draw_legs(ci, lg, walk, size, mod)
	ci.draw_set_transform(Vector2(x, y), (ang + PI / 2 if turn else 0.0) + sway, Vector2(s, s))
	ci.draw_texture(tex, -tex.get_size() / 2, mod)
	if lg != null and lg.has("wings"):
		ci.draw_set_transform(Vector2(x, y), (ang + PI / 2 if turn else 0.0) + sway, Vector2.ONE)
		_draw_wings(ci, lg.wings, size, mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Translucent wings beating fast. [param w] = [shoulder y, length, width] in sprite-size units.
func _draw_wings(ci: CanvasItem, w: Array, size: float, mod: Color) -> void:
	var t = Time.get_ticks_msec() / 1000.0
	var beat = sin(t * 38.0)
	for side in [-1, 1]:
		var a = side * (0.55 + 0.35 * beat)  # angle away from the body axis, pointing back
		var dir = Vector2(sin(a), cos(a))
		var nrm = Vector2(dir.y, -dir.x)
		var base = Vector2(side * 0.04, w[0]) * size
		var pts = PackedVector2Array()
		for k in 16:
			var u = TAU * k / 16.0
			pts.append(base + dir * (0.5 + 0.5 * cos(u)) * w[1] * size + nrm * sin(u) * w[2] * size * 0.5)
		ci.draw_colored_polygon(pts, Color(0.85, 0.92, 1.0, 0.3) * mod)
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(OUTLINE, 0.55), maxf(1.0, size * 0.025), true)


## Two-segment legs, one pair per hip, alternating gait (front-left, mid-right, back-left move together).
## Optional LEGS keys: "spread" [front, back] leg angles in radians; "w" leg thickness scale.
func _draw_legs(ci: CanvasItem, lg: Dictionary, walk: float, size: float, mod: Color) -> void:
	var w_out = size * 0.13 * lg.get("w", 1.0)
	var w_in = size * 0.06 * lg.get("w", 1.0)
	var col = lg.col * mod
	var segs = []
	var n = lg.hips.size()
	var sp = lg.get("spread", [-0.55, 0.6])
	for i in n:
		for side in [-1, 1]:
			var tripod = (i + (0 if side < 0 else 1)) % 2
			var ph = walk * PI + tripod * PI
			var swing = sin(ph) * 0.09
			var lift = maxf(0.0, cos(ph)) * 0.03
			var hip = Vector2(side * lg.half, lg.hips[i])
			var spread = lerpf(sp[0], sp[1], float(i) / maxf(1.0, n - 1.0))
			var r = lg.reach - lift
			var foot = hip + Vector2(side * r * cos(spread) * 0.9, r * sin(spread) + swing)
			var knee = hip + Vector2(side * r * 0.5, (foot.y - hip.y) * 0.3 - 0.07)
			segs.append([hip, knee, foot])
	if lg.ant != null:
		var t = Time.get_ticks_msec() / 1000.0
		for side in [-1, 1]:
			var base = Vector2(side * 0.04, lg.ant)
			var elbow = base + Vector2(side * 0.05, -0.12)
			var tip = elbow + Vector2(side * (0.1 + 0.02 * sin(t * 3 + side)), -0.06 + 0.02 * sin(t * 4))
			segs.append([base, elbow, tip])
	for w in [w_out, w_in]:
		for sg in segs:
			ci.draw_polyline(PackedVector2Array([sg[0] * size, sg[1] * size, sg[2] * size]), OUTLINE * mod if w == w_out else col, w, true)


func _fig(ci: CanvasItem, name: String, x: float, y: float, ang: float, walk: float, flash: bool, turn := true) -> void:
	var sp = SPRITES.get(name)
	var tex = _sprite(sp[0]) if sp != null else null
	if tex != null:
		_draw_sprite(ci, tex, x, y, ang, sp[1], walk, flash, turn, sp[0])
	else:
		Art.blit(ci, Art.fig(name, Art.dir8(ang) if turn else 2, int(walk) % 2, flash), x, y)


func _draw_entities(ci: CanvasItem) -> void:
	if _gallery:
		_draw_gallery(ci)
		return
	if scene == "title":
		_draw_procession(ci, t)
		return
	if not scene in ["play", "pause", "over", "results"] or game == null or game.trans != null:
		return
	var g = game
	var q: Game.Queen = g.queen
	var X = _ex
	var Y = _ey
	_draw_corpses(ci, g, X, Y)
	_draw_telegraphs(ci, g, X, Y)
	var list = []
	for e in g.enemies:
		list.append([e.y - (30 if e.kind == "tqueen" else 0), "e", e])
	for wk in g.workers:
		list.append([wk.y, "w", wk])
	for f in g.familiars:
		list.append([f.y, "f", f])
	list.append([q.y, "q", q])
	if g.room.merchant != null:
		list.append([g.room.merchant.y, "m", g.room.merchant])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for it in list:
		match it[1]:
			"e":
				_draw_enemy(ci, g, it[2], X, Y)
			"w":
				var wk: Game.Worker = it[2]
				if wk.regrow > 0:
					_fig(ci, "larva", X + wk.x, Y + wk.y, q.dir, 0, false)
				else:
					_shadow(ci, X + wk.x, Y + wk.y + 4, 5)
					_fig(ci, wk.kind, X + wk.x, Y + wk.y, wk.dir, wk.walk, wk.bite > 0 or (wk.inv > 0 and int(g.t * 14) % 2 == 0))
			"m":
				_shadow(ci, X + it[2].x, Y + it[2].y + 6, 7)
				_fig(ci, "merchant", X + it[2].x, Y + it[2].y, PI / 2, sin(g.t * 1.3) * 0.25, false)
			"f":
				var f: Dictionary = it[2]
				var fam = {"spitter": ["larva", 11, true], "aphid": ["icon_aphid", 11, false], "firefly": ["icon_firefly", 10, false]}.get(f.kind)
				if fam != null and _sprite(fam[0]) != null:
					var bob = sin(g.t * 6 + f.x) * (1.5 if f.kind == "firefly" else 0.6)
					if f.kind == "firefly":
						ci.draw_circle(Vector2(X + f.x, Y + f.y + bob), 6, Color(1, 0.9, 0.4, 0.18 + 0.08 * sin(g.t * 9)), true, -1.0, true)
					else:
						_shadow(ci, X + f.x, Y + f.y + 4, 4)
					_draw_sprite(ci, _sprite(fam[0]), X + f.x, Y + f.y + bob, q.dir if fam[2] else 0.0, fam[1], 0.0, false, fam[2])
				else:
					Art.blit(ci, Art.fig(f.kind, Art.dir8(q.dir), int(g.t * 10) % 2), X + f.x, Y + f.y)
			"q":
				if q.inv > 0 and int(g.t * 12) % 2 == 1 and g.dying <= 0:
					continue
				_shadow(ci, X + q.x, Y + q.y + 5, 8)
				var flash = g.dying > 0 and int(g.t * 16) % 2 == 0
				var d = q.dir + g.t * 8 if g.dying > 0 else q.dir
				var ht = _sprite("hero_" + g.char_id)
				if ht != null:
					var kick = Vector2.from_angle(q.dir) * -Cfg.v("recoil_px") * _recoil
					_draw_sprite(ci, ht, X + q.x + kick.x, Y + q.y + kick.y, d, 27 * (1.0 + 0.05 * _recoil), q.walk, flash, true, _hero_legs(g), _hero_tint(g))
				else:
					Art.blit(ci, Art.hero(g.char_id, Art.dir8(d), int(q.walk) % 2, flash, g.mods), X + q.x, Y + q.y)


## Dev view: every sprite that has code-drawn legs, walking in place (row 1 game size, row 2 x2).
func _draw_gallery(ci: CanvasItem) -> void:
	var t = Time.get_ticks_msec() / 1000.0
	var keys = LEGS.keys().filter(func(k): return _gallery_only.is_empty() or Array(_gallery_only).any(func(p): return k.begins_with(p)))
	var step = 304.0 / (keys.size() + 1)
	ci.draw_rect(Rect2(40, 40, 304, 176), Color("#3a2a1c"))
	for i in keys.size():
		var tex = _sprite(keys[i])
		if tex == null:
			continue
		var big = keys.size() <= 8
		_draw_sprite(ci, tex, 40 + step * (i + 1), 72, -PI / 2, 27, t * 5 + i, false, true, keys[i])
		_draw_sprite(ci, tex, 40 + step * (i + 1), 158, -PI / 2, 54 if big else 40, t * 5 + i, false, true, keys[i])


## Red ground arrow under an enemy winding up a charge, so the dodge reads before it comes.
func _draw_telegraphs(ci: CanvasItem, g: Game, X: float, Y: float) -> void:
	for e in g.enemies:
		if not (e.st == "wind" or (e.kind == "rhino" and e.st == "aim")):
			continue
		var d = Vector2(cos(e.dir), sin(e.dir))
		var n = Vector2(-d.y, d.x)
		var c = Vector2(X + e.x, Y + e.y)
		var r0 = e.r + 2
		var len = 110.0 if e.boss else 40.0
		var a = (0.16 + 0.1 * sin(g.t * 18)) if (e.shake or e.st == "wind") else 0.1
		ci.draw_colored_polygon(PackedVector2Array([c + d * r0 + n * e.r * 0.8, c + d * len + n * e.r * 1.1, c + d * (len + e.r) , c + d * len - n * e.r * 1.1, c + d * r0 - n * e.r * 0.8]), Color(1, 0.2, 0.15, a))
		for k in 3:
			var p = c + d * (r0 + (len - r0) * fmod(g.t * 1.6 + k / 3.0, 1.0))
			ci.draw_polyline(PackedVector2Array([p - d * 3 + n * 3, p, p - d * 3 - n * 3]), Color(1, 0.35, 0.25, a * 2.2), 1.2, true)


## The hero's LEGS key; with the wings item a variant that also beats translucent wings.
func _hero_legs(g: Game) -> String:
	var base = "hero_" + g.char_id
	if not g.mods.get("wings", false) or g.char_id == "reine" or not LEGS.has(base):
		return base
	var k = base + "#wings"
	if not _legs_extra.has(k):
		var lg: Dictionary = LEGS[base].duplicate()
		lg["wings"] = [lg.hips[0], 0.42, 0.2]
		_legs_extra[k] = lg
	return k


## Item looks on the hero: venom tints her violet, the carapace plate a cool steel.
func _hero_tint(g: Game) -> Color:
	var c = Color.WHITE
	if g.mods.get("venom", false):
		c *= Color(0.95, 0.78, 1.1)
	if g.mods.get("plate", false):
		c *= Color(0.86, 0.92, 1.05)
	return c


## Dead enemies roll onto their back, kick their legs, darken and fade (corpse_time in config).
func _draw_corpses(ci: CanvasItem, g: Game, X: float, Y: float) -> void:
	var life = Cfg.v("corpse_time")
	for c in _corpses:
		if c.room != g.room:
			continue
		var k = clampf(c.t / life, 0.0, 1.0)
		var sp = SPRITES[c.kind]
		var tex = _sprite(sp[0])
		if tex == null:
			continue
		var roll = minf(1.0, k * 6.0)
		var tint = Color(0.75 - 0.3 * k, 0.7 - 0.3 * k, 0.7 - 0.3 * k, 1.0 - k * k)
		var kick = c.t * 30.0 * (1.0 - k)
		_draw_sprite(ci, tex, X + c.x, Y + c.y - sin(roll * PI) * 3, c.dir + (PI if c.flip else -PI) * roll * 0.5, sp[1] * (1.0 - 0.15 * k), kick, false, c.kind != "tqueen", sp[0], tint)


func _draw_enemy(ci: CanvasItem, g: Game, e: Game.Enemy, X: float, Y: float) -> void:
	var blink = (e.shake or e.aim) and int(g.t * 14) % 2 == 0
	if e.spawn_t > 0 and int(g.t * 20) % 2 == 1:
		return
	var jx = (1 if int(g.t * 30) % 2 == 1 else -1) if e.shake else 0
	var fl = e.flash > 0 or blink
	if e.kind == "worm" and e.under:
		_fig(ci, "mound", X + e.x, Y + e.y, 0, 0, false, false)
		return
	if e.kind == "centi":
		for i in range(e.segs.size() - 1, -1, -1):
			var s: Dictionary = e.segs[i]
			_shadow(ci, X + s.x, Y + s.y + 4, 5)
			_fig(ci, "centiSeg", X + s.x, Y + s.y, s.dir, e.walk + i, fl)
		_shadow(ci, X + e.x, Y + e.y + 4, 6)
		_fig(ci, "centiHead", X + e.x, Y + e.y, e.dir, e.walk, fl or (e.st == "wind" and int(g.t * 14) % 2 == 0))
		return
	if e.kind == "tqueen":
		_shadow(ci, X + e.x, Y + e.y + 14, 20)
		_fig(ci, "tqueen", X + e.x, Y + e.y, 0, e.walk, fl, false)
		return
	_shadow(ci, X + e.x, Y + e.y + e.r - 1, e.r + 1)
	if e.champ:
		for k in 6:
			var a = g.t * 2 + k * PI / 3
			ci.draw_rect(Rect2(roundi(X + e.x + cos(a) * (e.r + 5)), roundi(Y + e.y + sin(a) * (e.r + 5)), 2, 2), Color("#ff4a3a"))
	var ang = e.dir
	if e.kind == "roller":
		ang = e.walk * 1.6  # rolls
	elif e.kind == "worm":
		ang = e.dir + sin(g.t * 9 + e.x) * 0.3  # writhes
	_fig(ci, e.kind, X + e.x + jx, Y + e.y, ang, e.walk, fl)


func _draw_fx_world(ci: CanvasItem) -> void:
	if scene in ["play", "pause", "over", "results"] and game != null and game.trans == null:
		_draw_emissive(ci, game)


## A glowing projectile: soft halo, short trail behind it along [param vel], dark rim, bright core.
func _draw_blob(ci: CanvasItem, c: Vector2, vel: Vector2, r: float, core: Color, glow: Color) -> void:
	var back = -vel.normalized() if vel.length() > 1.0 else Vector2.ZERO
	for i in 4:
		ci.draw_circle(c + back * (i + 1) * r * 0.7, r * (0.85 - i * 0.18), Color(glow, 0.22 - i * 0.05), true, -1.0, true)
	ci.draw_circle(c, r * 2.0, Color(glow, 0.16), true, -1.0, true)
	ci.draw_circle(c, r + 0.7, Color(Art.OUT, 0.9), true, -1.0, true)
	ci.draw_circle(c, r, core, true, -1.0, true)
	ci.draw_circle(c - Vector2(r, r) * 0.25, r * 0.55, glow, true, -1.0, true)
	ci.draw_circle(c - Vector2(r, r) * 0.38, r * 0.22, Color(1, 1, 0.9), true, -1.0, true)


func _ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 0.3:
		return
	var pts = PackedVector2Array()
	for i in 20:
		pts.append(c + Vector2(cos(TAU * i / 20.0) * rx, sin(TAU * i / 20.0) * ry))
	ci.draw_colored_polygon(pts, col)


func _draw_emissive(ci: CanvasItem, g: Game) -> void:
	var X = OX + shx
	var Y = OY + shy
	var m: Dictionary = g.mods
	var r: Game.Room = g.room
	for p in g.puddles:
		var k = minf(1.0, p.life * 2)
		var c = Vector2(X + p.x, Y + p.y)
		_ellipse(ci, c, p.r * k, p.r * k * 0.55, Color(0.35, 0.75, 0.15, 0.55))
		_ellipse(ci, c + Vector2(-p.r * 0.15, -p.r * 0.08) * k, p.r * k * 0.6, p.r * k * 0.3, Color(0.75, 1.0, 0.45, 0.45))
		for bi in 3:
			var ph = fmod(g.t * 0.9 + bi * 0.37 + p.x * 0.01, 1.0)
			ci.draw_circle(c + Vector2(cos(bi * 2.1 + p.y) * p.r * 0.5, sin(bi * 1.7) * p.r * 0.25) * k, 0.6 + ph * 0.9, Color(0.9, 1.0, 0.7, 0.7 * (1.0 - ph)), true, -1.0, true)
	for l in g.room_lights:
		if sin(g.t * 3 + l.x * 0.7) > 0.6:
			ci.draw_rect(Rect2(roundi(X + l.x - 1 + sin(g.t + l.y) * 2), roundi(Y + l.y - 6), 1, 1), Color("#e8fff8"))
	for s in g.shots:
		var fire: bool = s.kind == "fire"
		var big: bool = m.dmg_mul > 1 or s.big
		var purple: bool = m.corrode or m.venom
		var core = Color("#e0602a") if fire else (Color("#a65ae0") if purple else Color("#7fd83a"))
		var glow = Color("#ffb040") if fire else (Color("#e0a8ff") if purple else Color("#c8ff5a"))
		_draw_blob(ci, Vector2(X + s.x, Y + s.y), Vector2(s.vx, s.vy), 3.4 if big else 2.5, core, glow)
	if m.orbit and g.dying <= 0:
		var q: Game.Queen = g.queen
		var op = Vector2(X + q.x + cos(g.t * 3.2) * 17, Y + q.y + sin(g.t * 3.2) * 17)
		_draw_blob(ci, op, Vector2(-sin(g.t * 3.2), cos(g.t * 3.2)) * 60, 3.4, Color("#7fd83a"), Color("#c8ff5a"))
	for s in g.eshots:
		var venom: bool = s.kind == "venom"
		_draw_blob(ci, Vector2(X + s.x, Y + s.y), Vector2(s.vx, s.vy), 2.8, Color("#9a46d0") if venom else Color("#d8c078"), Color("#e8b0ff") if venom else Color("#fff0c0"))
	for w in g.waves:
		var a = 0.0
		while a < TAU:
			ci.draw_rect(Rect2(roundi(X + w.x + cos(a) * w.r), roundi(Y + w.y + sin(a) * w.r * 0.8), 1, 1), Color("#a8c8ff"))
			a += 0.8 / w.r
	for p in g.puffs:
		var k: float = p.t / p.max
		var cols: Array = PUFFCOL.get(p.kind, PUFFCOL.dust)
		var col = Color(cols[0]).lerp(Color(cols[1]), minf(1.0, k * 2)).lerp(Color(cols[2]), maxf(0.0, k * 2 - 1))
		col.a = 1.0 - k * k
		var c = Vector2(X + p.x, Y + p.y)
		for pt in p.parts:
			var rr: float = pt[1] * (1.0 - pow(1.0 - k, 2.2)) * p.max * (1.6 if p.kind == "boom" else 1.0)
			if p.kind == "dust":  # soft billowing cloud rather than sparks
				ci.draw_circle(c + Vector2(cos(pt[0]), sin(pt[0])) * rr, 2.5 + 3.0 * k, Color(col, col.a * 0.45), true, -1.0, true)
			else:
				ci.draw_circle(c + Vector2(cos(pt[0]), sin(pt[0])) * rr, maxf(0.4, (2.2 if p.kind == "boom" else 1.6) * (1.0 - k)), col, true, -1.0, true)
		if p.kind == "boom":
			ci.draw_arc(c, 26 * p.scale * k, 0, TAU, 40, Color(col, col.a * 0.8), 2.5 * (1.0 - k) + 0.5, true)
			if k < 0.25:
				ci.draw_circle(c, 14 * p.scale * (1.0 - k * 4), Color(1, 0.95, 0.75, 0.6 * (1.0 - k * 4)), true, -1.0, true)
	if g.shield_t > 0 and int(g.t * 10) % 3 != 0:
		var a = 0.0
		while a < TAU:
			ci.draw_rect(Rect2(roundi(X + g.queen.x + cos(a) * 12), roundi(Y + g.queen.y + sin(a) * 12), 1, 1), Color("#a8d8ff"))
			a += 0.35
	for p in r.pedestals:
		if p.sold:
			continue
		var bob = roundi(sin(g.t * 3 + p.x) * 1.5)
		var is_item: bool = p.kind == "item" or p.what == "item"
		var cy = Y + p.y - 9 + sin(g.t * 3 + p.x) * 1.5
		if is_item:
			var rcol = Color(Content.RARITY[Content.ITEMS[p.item].rarity][1])
			ci.draw_circle(Vector2(X + p.x, cy), 9, Color(rcol, 0.16 + 0.06 * sin(g.t * 4)), true, -1.0, true)
			ci.draw_texture_rect(_icon_tex(p.item), Rect2(X + p.x - 8, cy - 8, 16, 16), false)
		elif p.what == "egg":
			_draw_sprite(ci, _sprite("egg"), X + p.x, cy, -PI / 2, 10, 0.0, false)
		elif p.what == "key":
			_draw_sprite(ci, _sprite("pickup_key"), X + p.x, cy, 0.0, 11, 0.0, false, false)
		else:
			_heart(ci, Vector2(X + p.x, cy), 9, 2)
		if p.kind == "shop":
			var txt = str(p.price)
			_draw_sprite(ci, _sprite("pickup_food"), X + p.x - Art.tw(txt) / 2.0 - 4, Y + p.y + 11, 0.0, 6, 0.0, false, false)
			Art.text(ci, txt, X + p.x + 2, Y + p.y + 8, 1, Art.COL.ui if g.food >= p.price else Art.COL.dim, "center")
		if is_item:
			var ix = roundi(X + p.x)
			var iy = roundi(Y + p.y - 9 + bob)
			var rc = Color(Content.RARITY[Content.ITEMS[p.item].rarity][1])
			for c in [[-9, -9], [9, -9], [-9, 9], [9, 9]]:
				ci.draw_rect(Rect2(ix + c[0] if c[0] < 0 else ix + c[0] - 2, iy + c[1], 3, 1), rc)
				ci.draw_rect(Rect2(ix + c[0], iy + c[1] if c[1] < 0 else iy + c[1] - 2, 1, 3), rc)
			# Rarer items twinkle more: one star per rarity step above common.
			var rar: int = Content.ITEMS[p.item].rarity
			for s in rar:
				var ph = g.t * 1.3 + s * 1.7 + p.x
				var k = fmod(ph, 1.0)
				var cyc = int(ph)
				var sx = X + p.x + sin(cyc * 12.9898 + s) * 10
				var sy = cy + cos(cyc * 78.233 + s) * 9 - k * 4
				var sz = sin(k * PI) * 2.2
				var scol = Color(rc.lerp(Color.WHITE, 0.6), sin(k * PI))
				ci.draw_line(Vector2(sx - sz, sy), Vector2(sx + sz, sy), scol, 0.8, true)
				ci.draw_line(Vector2(sx, sy - sz * 1.4), Vector2(sx, sy + sz * 1.4), scol, 0.8, true)
	var tgt = g.valid_target()
	if tgt != null:
		var col: Color = Art.COL.teal if tgt.is_wall else (Art.COL.red if int(g.t * 4) % 2 == 1 else Art.COL.gold)
		_reticle(ci, X + tgt.x, Y + tgt.y, tgt.r + 4 + (int(g.t * 6) % 2), col)
	if g.click_fx != null:
		var c = g.click_fx
		_reticle(ci, X + c.x, Y + c.y, 2 + c.t * 14, Art.COL.gold if c.ok else Art.COL.dim)


func _reticle(ci: CanvasItem, x: float, y: float, r: float, col: Color) -> void:
	var ri = roundi(r)
	var xi = roundi(x)
	var yi = roundi(y)
	for pass_i in 2:
		var c: Color = Art.OUT if pass_i == 0 else col
		var off = 1 if pass_i == 0 else 0
		for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			var cx: int = xi + s[0] * ri + off
			var cy: int = yi + s[1] * ri + off
			ci.draw_rect(Rect2(cx if s[0] < 0 else cx - 2, cy, 3, 1), c)
			ci.draw_rect(Rect2(cx, cy if s[1] < 0 else cy - 2, 1, 3), c)


func _nearest_pedestal(g: Game):
	var best = null
	var bd = 48.0
	for p in g.room.pedestals:
		if p.sold or not (p.kind == "item" or p.what == "item"):
			continue
		var d = Game.hyp(g.queen.x - p.x, g.queen.y - p.y)
		if d < bd:
			bd = d
			best = p
	return best


func _item_panel(ci: CanvasItem, g: Game, p: Dictionary) -> void:
	var it: Dictionary = Content.ITEMS[p.item]
	var rc = Color(Content.RARITY[it.rarity][1])
	var lines = Art.wrap(it.desc, 26)
	var fam = Content.family_of(p.item)
	if fam != "":
		var owned: Array = g.items.duplicate()
		if g.active != null:
			owned.append(g.active.id)
		var n = owned.filter(func(id): return id in Content.FAMILY[fam]).size()
		lines.append("Famille %s : %d/3" % [Content.TRANSFORM[fam][0], n])
	if it.has("active"):
		lines.append("Touche F ou clic droit · recharge %d salles" % it.active)
	var shop: bool = p.kind == "shop"
	var w = 170.0
	var h = 30.0 + lines.size() * 9 + (10 if shop else 0)
	var x: float = 44.0 if p.x > 136 else 340.0 - w
	var y = 44.0
	Art.panel(ci, x, y, w, h, rc)
	ci.draw_texture_rect(_icon_tex(p.item), Rect2(x + 4, y + 4, 14, 14), false)
	Art.text(ci, it.name, x + 21, y + 5, 1, rc)
	Art.text(ci, Content.RARITY[it.rarity][0] + (" · actif" if it.has("active") else (" · compagnon" if it.has("fam") else "")), x + 21, y + 15, 1, Art.COL.dim)
	for i in lines.size():
		Art.text(ci, lines[i], x + 5, y + 27 + i * 9, 1, Art.COL.ui)
	if shop:
		Art.text(ci, "Prix : %d nourriture" % p.price, x + 5, y + 28 + lines.size() * 9, 1, Art.COL.gold if g.food >= p.price else Art.COL.dim)


func _draw_hud_layer(ci: CanvasItem) -> void:
	match scene:
		"title":
			_draw_title(ci)
		"select":
			_draw_select(ci)
		"figures":
			_draw_figures(ci)
		"play", "pause", "over", "results":
			var g = game
			if g.trans == null:
				var near = _nearest_pedestal(g)
				if near != null and g.banners.is_empty():
					_item_panel(ci, g, near)
			_draw_hud(ci, g)
			_draw_overlays(ci, g)
			if touch.on and scene == "play":
				_draw_touch(ci, g)
			if scene == "pause":
				Art.shade(ci, 0, 0, W, H, 2)
				Art.panel(ci, 102, 60, 180, 110)
				Art.text(ci, "Pause", W / 2, 68, 2, Art.COL.gold, "center")
				for i in CONTROLS.size():
					Art.text(ci, CONTROLS[i], W / 2, 92 + i * 10, 1, Art.COL.ui, "center")
				Art.text(ci, "P : reprendre", W / 2, 158, 1, Art.COL.green, "center")
			elif scene == "over":
				_over_panel(ci, g, g.gained, Art.COL.red, _run_lines(g))
			elif scene == "results":
				_over_panel(ci, g, "Victoire !", Art.COL.gold, [["La colonie renaît. Score : %d" % g.score, Art.COL.gold]] + _run_lines(g))
	_draw_cursor(ci)


func _draw_hud(ci: CanvasItem, g: Game) -> void:
	var q: Game.Queen = g.queen
	var m: Dictionary = g.mods
	var hearts = ceili(q.max_hp / 2.0)
	for i in hearts:
		@warning_ignore("integer_division")
		pass  # hearts are vector-drawn in _draw_hud_smooth
	Art.text(ci, str(g.food), 17, 19)
	var C: Dictionary = g.C()
	if C.get("swarm", false) or not g.workers.is_empty():
		Art.text(ci, "%d/%d" % [g.workers.size(), g.worker_cap()], 52, 19)
	var ready = q.dash_cd <= 0
	var k = 1.0 if ready else 1.0 - q.dash_cd / (Cfg.v("dash_cooldown") * m.dash_cd_mul)
	ci.draw_rect(Rect2(88, 20, 24, 5), Art.OUT)
	ci.draw_rect(Rect2(89, 21, 22, 3), Color("#2a1e26"))
	ci.draw_rect(Rect2(89, 21, roundi(22 * clampf(k, 0, 1)), 3), Art.COL.gold if ready else Color("#9c7a3a"))
	if g.active != null:
		var a = g.active
		var mx: int = Content.ITEMS[a.id].active
		var full: bool = a.charge >= mx
		ci.draw_rect(Rect2(94, 1, 16, 16), Art.OUT)
		ci.draw_rect(Rect2(95, 2, 14, 14), Color("#3a3010") if full else Color("#1a1216"))
		ci.draw_texture_rect(_icon_tex(a.id), Rect2(95, 2, 14, 14), false)
		@warning_ignore("integer_division")
		var seg = 14 / mx
		for j in mx:
			ci.draw_rect(Rect2(95 + j * seg, 18, seg - 1, 2), Art.COL.gold if j < a.charge else Color("#3a2e34"))
		if full:
			Art.text(ci, "F", 112, 4, 1, Art.COL.gold)
	Art.text(ci, str(g.keys), 102, 30, 1, Art.COL.ui if g.keys > 0 else Art.COL.off)
	if C.get("swarm", false):
		var cost = g.lay_cost()
		var can = g.food >= cost and g.workers.size() + g.hatching.size() < g.worker_cap()
		Art.text(ci, "E : pondre (%d)" % cost, 5, 30, 1, Art.COL.green if can else Art.COL.off)
	if g.rage_t > 0:
		Art.text(ci, "Rage", 8 + mini(8, hearts) * 9, 5, 1, Art.COL.red)
	for i in g.items.size():
		var x = 118 + (i % 16) * 13
		@warning_ignore("integer_division")
		var y = 2 + (i / 16) * 13
		ci.draw_texture_rect(_icon_tex(g.items[i]), Rect2(x, y, 14, 14), false)
		ci.draw_rect(Rect2(x + 2, y + 13, 10, 1), Color(Content.RARITY[Content.ITEMS[g.items[i]].rarity][1]))
	if g.items.is_empty():
		Art.text(ci, "Objets : aucun", 118, 8, 1, Art.COL.off)
	Art.text(ci, Content.FLOOR_NAME[g.floor_n], 118, 31, 1, Art.COL.dim)
	var x0 = 334.0
	var y0 = 3.0
	ci.draw_rect(Rect2(x0 - 1, y0 - 1, 49, 36), Art.OUT)
	ci.draw_rect(Rect2(x0, y0, 47, 34), Color("#0a0709"))
	var cur: Game.Room = g.room
	for r in g.rooms:
		if r.hidden and not r.revealed:
			continue
		if not r.visited and not r.seen and not m.map:
			continue
		var rx = x0 + 21 + (r.gx - cur.gx) * 6
		var ry = y0 + 15 + (r.gy - cur.gy) * 5
		if rx < x0 + 1 or ry < y0 + 1 or rx > x0 + 41 or ry > y0 + 29:
			continue
		ci.draw_rect(Rect2(rx, ry, 5, 4), Art.COL.ui if r == cur else (Color("#7a6a5a") if r.visited else Color("#3a2e34")))
		if Content.MAPICON.has(r.type) and r != cur:
			ci.draw_rect(Rect2(rx + 1, ry + 1, 3, 2), Color(Content.MAPICON[r.type]))


func _draw_overlays(ci: CanvasItem, g: Game) -> void:
	var b = g.boss
	if b != null and not b.dead:
		var k = clampf(b.hp / b.max_hp, 0, 1)
		Art.text(ci, b.name, W / 2, 201, 1, Art.COL.red, "center")
		ci.draw_rect(Rect2(91, 209, 202, 6), Art.OUT)
		ci.draw_rect(Rect2(92, 210, 200, 4), Color("#3a1418"))
		ci.draw_rect(Rect2(92, 210, roundi(200 * k), 4), Color("#e03a3a"))
		ci.draw_rect(Rect2(92, 210, roundi(200 * k), 1), Color("#ff9a9a"))
	if not g.banners.is_empty() and g.trans == null:
		var bn: Dictionary = g.banners[0]
		var lines = Art.wrap(bn.sub, 52) if bn.sub != "" else []
		var ww = float(Art.tw(bn.title, 2))
		for l in lines:
			ww = maxf(ww, Art.tw(l))
		ww += 16
		var hh = 22.0 + lines.size() * 9
		var x = roundf(W / 2 - ww / 2)
		var y = 48.0 + (roundf((0.15 - bn.t) * -60) if bn.t < 0.15 else 0.0)
		Art.panel(ci, x, y, ww, hh, bn.col)
		Art.text(ci, bn.title, W / 2, y + 5, 2, bn.col, "center")
		for i in lines.size():
			Art.text(ci, lines[i], W / 2, y + 22 + i * 9, 1, Art.COL.ui, "center")
	var hint = g.hint_text() if b == null else ""
	if hint != "" and g.trans == null:
		var ww = Art.tw(hint) + 10
		Art.shade(ci, roundf(W / 2 - ww / 2.0), 197, ww, 13, 3)
		Art.text(ci, hint, W / 2, 200, 1, Art.COL.ui, "center")
	if g.fade != null:
		var k: float = g.fade.t / 0.6 if g.fade.t < 0.6 else (1.2 - g.fade.t) / 0.6
		var lv = roundi(clampf(k, 0, 1) * 4)
		if lv > 0:
			Art.shade(ci, 40, 40, 304, 176, lv)


func _draw_touch(ci: CanvasItem, g: Game) -> void:
	for b in _touch_buttons():
		var p: Vector2 = b[1]
		Art.panel(ci, p.x - 11, p.y - 11, 22, 22, Art.COL.edge)
		var label = "DASH" if b[0] == "tdash" else ("OBJ" if b[0] == "tactive" else "OEUF")
		Art.text(ci, label, p.x, p.y - 3, 1, Art.COL.ui, "center")
	if touch.move_id >= 0:
		var o: Vector2 = touch.move_origin
		var a = 0.0
		while a < TAU:
			ci.draw_rect(Rect2(roundi(o.x + cos(a) * 18), roundi(o.y + sin(a) * 18), 1, 1), Art.COL.dim)
			a += 0.2
		ci.draw_rect(Rect2(roundi(touch.move_pos.x) - 2, roundi(touch.move_pos.y) - 2, 5, 5), Art.COL.gold)


func _over_panel(ci: CanvasItem, g: Game, title: String, col: Color, lines: Array) -> void:
	Art.shade(ci, 0, 0, W, H, 2)
	var w = 280.0
	var h = 40.0 + lines.size() * 10 + 14
	var x = roundf(W / 2 - w / 2)
	var y = roundf(H / 2 - h / 2) + 10
	Art.panel(ci, x, y, w, h, col)
	Art.text(ci, title, W / 2, y + 8, 2, col, "center")
	for i in lines.size():
		Art.text(ci, lines[i][0], W / 2, y + 30 + i * 10, 1, lines[i][1] if lines[i].size() > 1 else Art.COL.ui, "center")
	Art.text(ci, "R : rejouer · Entrée : changer de fourmi", W / 2, y + h - 12, 1, Art.COL.gold, "center")


func _run_lines(g: Game) -> Array:
	var s: Dictionary = g.stats
	var out = [
		["Étage %d · %d %s · %d %s" % [g.floor_n, s.rooms, "salles" if s.rooms > 1 else "salle", s.kills, "ennemis" if s.kills > 1 else "ennemi"]],
		["Essaim max : %d ouvrières · %d objets" % [s.max_workers, g.items.size()]],
		["Graine de la partie : %d" % g.seed_value, Art.COL.dim],
	]
	for id in g.new_unlocks:
		out.append(["Débloqué : " + Content.ITEMS[id].name, Art.COL.teal])
	var shown = 0
	for id in Content.LOCKED:
		if not unlocked.has(id) and shown < 2:
			out.append(["À débloquer : " + Content.UNLOCK_HINT[id].to_lower(), Art.COL.dim])
			shown += 1
	return out


func _draw_cursor(ci: CanvasItem) -> void:
	if touch.on:
		return
	var mp = get_global_mouse_position()
	if mp.x < 0 or mp.y < 0 or mp.x > W or mp.y > H:
		return
	var x = roundi(mp.x)
	var y = roundi(mp.y)
	var hov: bool = scene == "play" and game != null and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and game.target != null
	var c: Color = Art.COL.red if hov else Art.COL.ui
	for pass_i in 2:
		var col: Color = Art.OUT if pass_i == 0 else c
		var o = 1 if pass_i == 0 else 0
		ci.draw_rect(Rect2(x - 4 + o, y + o, 3, 1), col)
		ci.draw_rect(Rect2(x + 2 + o, y + o, 3, 1), col)
		ci.draw_rect(Rect2(x + o, y - 4 + o, 1, 3), col)
		ci.draw_rect(Rect2(x + o, y + 2 + o, 1, 3), col)


func _procession_lead() -> float:
	return fmod(t * 34, 420) - 60


func _draw_procession(ci: CanvasItem, tt: float) -> void:
	var lead = _procession_lead()
	var kinds = ["worker_soldier", "worker_soldier", "worker_nurse", "worker_kamikaze", "worker_carrier"]
	for i in kinds.size():
		var tex = _sprite(kinds[i])
		if tex != null:
			_draw_sprite(ci, tex, OX + lead - 20 - i * 15, OY + 72 + sin(tt * 3 + i) * 3, 0.0, 17, tt * 9 + i, false, true, kinds[i])
	_draw_sprite(ci, _sprite("hero_reine"), OX + lead, OY + 72, 0.0, 27, tt * 7, false, true, "hero_reine")


## A smooth heart: [param fill] 2 full, 1 half, 0 empty; [param s] is its width in pixels.
func _heart(ci: CanvasItem, c: Vector2, s: float, fill: int) -> void:
	var pts = PackedVector2Array()
	var left = PackedVector2Array()
	for i in 32:
		var a = TAU * i / 32.0
		var p = Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * s / 34.0
		pts.append(c + p)
		if p.x <= 0.01:
			left.append(c + p)
	var rim = PackedVector2Array()
	for p in pts:
		rim.append(c + (p - c) * 1.22 + Vector2(0, 0.2))
	ci.draw_colored_polygon(rim, Art.OUT)
	ci.draw_colored_polygon(pts, Color("#3a1e24"))
	if fill == 2:
		ci.draw_colored_polygon(pts, Color("#e0303a"))
	elif fill == 1:
		ci.draw_colored_polygon(left, Color("#e0303a"))
	if fill > 0:
		ci.draw_circle(c + Vector2(-s * 0.2, -s * 0.12), s * 0.13, Color(1, 0.85, 0.85, 0.85), true, -1.0, true)


func _draw_hud_smooth(ci: CanvasItem) -> void:
	match scene:
		"title":
			var logo = _sprite("ui_logo")
			if logo != null:
				var lw = 214.0
				var lh = lw * logo.get_height() / logo.get_width()
				ci.draw_texture_rect(logo, Rect2(W / 2.0 - lw / 2, 50 - lh / 2 + sin(t * 1.6) * 1.2, lw, lh), false)
		"select":
			var n = Content.CHAR_IDS.size()
			for i in 3:
				var o = i - 1
				var id: String = Content.CHAR_IDS[(sel + o + n) % n]
				var cx = 12.0 + i * 124 + 57
				var on = o == 0
				var tex = _sprite("hero_" + id)
				if tex != null:
					ci.draw_circle(Vector2(cx, 86), 22, Color(0, 0, 0, 0.25), true, -1.0, true)
					_draw_sprite(ci, tex, cx, 84 + (sin(t * 4) if on else 0.0), -PI / 2, 52 if on else 44, t * 6 if on else 0.0, false, true, "hero_" + id)
				var C: Dictionary = Content.CHARS[id]
				for k in C.hearts:
					_heart(ci, Vector2(cx - C.hearts * 5 + k * 10 + 4, 134), 8, 2)
		"figures":
			_draw_figures_smooth(ci)
		"play", "pause", "over", "results":
			var q: Game.Queen = game.queen
			var beat = 1.0 + (0.18 * maxf(0.0, sin(t * 7.0)) if q.hp <= 2 and q.hp > 0 else 0.0)  # last heart throbs
			for i in ceili(q.max_hp / 2.0):
				@warning_ignore("integer_division")
				_heart(ci, Vector2(9 + (i % 8) * 10, 8 + (i / 8) * 10), 8 * (beat if i == 0 else 1.0), clampi(q.hp - i * 2, 0, 2))
			if not game.banners.is_empty() and game.trans == null and game.room.type == "boss" and game.banners[0].sub in Content.BOSS_SUB.values():
				var bn: Dictionary = game.banners[0]
				var bk = "centiHead" if game.room.boss_kind == "centi" else game.room.boss_kind
				var sp = SPRITES.get(bk)
				if sp != null and _sprite(sp[0]) != null:
					var k_in = minf(1.0, bn.t / 0.35)
					var fade = clampf((bn.dur - bn.t) / 0.4, 0.0, 1.0)
					var c = Vector2(W / 2.0, 126)
					ci.draw_circle(c, 34, Color(0, 0, 0, 0.45 * fade), true, -1.0, true)
					ci.draw_arc(c, 34, 0, TAU, 48, Color(0.9, 0.2, 0.15, 0.7 * fade), 1.5, true)
					_draw_sprite(ci, _sprite(sp[0]), c.x, c.y, -PI / 2 if bk != "tqueen" else 0.0, 56 * (1.35 - 0.35 * k_in), t * 6, false, bk != "tqueen", sp[0], Color(1, 1, 1, fade))
			if scene == "over" or scene == "results":
				var n_lines = _run_lines(game).size() + (1 if scene == "results" else 0)
				var top = roundf(H / 2.0 - (40.0 + n_lines * 10 + 14) / 2.0) + 10
				var hero = "hero_" + game.char_id
				if scene == "over":
					_draw_sprite(ci, _sprite(hero), W / 2.0, top - 14, PI / 2 + sin(t * 1.5) * 0.08, 30, t * 3.0, false, true, hero, Color(0.75, 0.72, 0.72))
				else:
					_draw_sprite(ci, _sprite(hero), W / 2.0, top - 16 - absf(sin(t * 5)) * 4, -PI / 2, 30, t * 8, false, true, hero)
					for k in 6:
						var a = t * 1.2 + k * TAU / 6
						ci.draw_circle(Vector2(W / 2.0 + cos(a) * 24, top - 16 + sin(a) * 9), 1.2 + 0.6 * sin(t * 6 + k), Color(1, 0.85, 0.3, 0.8), true, -1.0, true)
			if _hurt_flash > 0.0:
				_hurt_flash = maxf(0.0, _hurt_flash - get_process_delta_time() * 2.5)
				_recoil = maxf(0.0, _recoil - get_process_delta_time() * 9.0)
				for k in 10:
					var c = Color(0.8, 0.05, 0.05, 0.4 * _hurt_flash * (1.0 - k / 10.0))
					ci.draw_rect(Rect2(40 + k * 2, 40, 2, 176), c)
					ci.draw_rect(Rect2(342 - k * 2, 40, 2, 176), c)
					ci.draw_rect(Rect2(40, 40 + k * 2, 304, 2), c)
					ci.draw_rect(Rect2(40, 214 - k * 2, 304, 2), c)
			_draw_sprite(ci, _sprite("pickup_bigfood"), 10, 22, 0.0, 9, 0.0, false, false)
			_draw_sprite(ci, _sprite("pickup_key"), 96, 33, 0.0, 10, 0.0, false, false)
			if game.C().get("swarm", false) or not game.workers.is_empty():
				_draw_sprite(ci, _sprite("worker_soldier"), 44, 22, -PI / 2, 12, t * 4, false, true, "worker_soldier")


func _draw_figures_smooth(ci: CanvasItem) -> void:
	for i in Content.CHAR_IDS.size():
		var id = "hero_" + Content.CHAR_IDS[i]
		_draw_sprite(ci, _sprite(id), 30 + i * 54, 40, -PI / 2, 26, t * 5 + i, false, true, id)
	var row2 = ["soldier", "nurse", "kamikaze", "carrier", "honeypot", "termite", "nasute", "beetle", "spider", "wasp", "gnat", "worm", "roller", "merchant"]
	for i in row2.size():
		_fig(ci, row2[i], 16 + i * 26, 92, -PI / 2, t * 5 + i, false)
	for i in range(4, 0, -1):
		_fig(ci, "centiSeg", 60 - i * 13, 150, 0.0, t * 5 + i, false)
	_fig(ci, "centiHead", 62, 150, 0.0, t * 5, false)
	_fig(ci, "tqueen", 140, 158, 0.0, t * 2, false, false)
	_fig(ci, "rhino", 210, 158, -PI / 2, t * 4, false)
	_fig(ci, "mantis", 270, 158, -PI / 2, t * 4, false)
	_fig(ci, "wqueen", 335, 158, -PI / 2, t * 4, false)


func _draw_title(ci: CanvasItem) -> void:
	if _sprite("ui_logo") == null:
		Art.text(ci, "Fourmilière", W / 2, 6, 3, Art.COL.gold, "center")
	Art.text(ci, "La dernière reine", W / 2, 100, 1, Art.COL.ui, "center")
	Art.panel(ci, 92, 111, 200, 66)
	for i in CONTROLS.size():
		Art.text(ci, CONTROLS[i], W / 2, 115 + i * 10, 1, Art.COL.gold if i == 1 else Art.COL.ui, "center")
	if int(t * 2) % 2 == 0:
		Art.text(ci, "Entrée ou clic : commencer", W / 2, 184, 1, Art.COL.green, "center")
	Art.text(ci, "Objets débloqués : %d / %d" % [unlocked.size(), Content.ITEMS.size()], W / 2, 200, 1, Art.COL.dim, "center")


func _draw_select(ci: CanvasItem) -> void:
	Art.shade(ci, 40, 40, 304, 176, 4)
	Art.text(ci, "Choisis ta fourmi", W / 2, 13, 2, Art.COL.gold, "center")
	var n = Content.CHAR_IDS.size()
	Art.text(ci, "%d / %d" % [sel + 1, n], W / 2, 31, 1, Art.COL.dim, "center")
	for i in 3:
		var o = i - 1
		var id: String = Content.CHAR_IDS[(sel + o + n) % n]
		var C: Dictionary = Content.CHARS[id]
		var x = 12.0 + i * 124
		var y = 48.0
		var on = o == 0
		var cx = x + 57
		Art.panel(ci, x, y, 114, 146, Art.COL.gold if on else Art.COL.edge)
		Art.text(ci, C.name, cx, y + 70, 1, Art.COL.gold if on else Art.COL.ui, "center")
		for j in C.lines.size():
			Art.text(ci, C.lines[j], cx, y + 98 + j * 10, 1, Art.COL.ui, "center")
	if int(t * 2) % 2 == 0:
		Art.text(ci, "Gauche / droite puis Entrée, ou clic", W / 2, 203, 1, Art.COL.green, "center")


func _draw_figures(ci: CanvasItem) -> void:
	Art.shade(ci, 0, 0, W, H, 3)
	Art.text(ci, "Les figures de la fourmilière", W / 2, 10, 1, Art.COL.gold, "center")
	var row1 = ["Cracheuse", "Reine", "Légion-|naire", "Balle", "Feu", "Moisson-|neuse", "Tisse-|rande"]
	for i in row1.size():
		var x = 30 + i * 54
		var parts: PackedStringArray = row1[i].split("|")
		for j in parts.size():
			Art.text(ci, parts[j], x, 56 + j * 9, 1, Art.COL.ui, "center")
	var row2 = ["soldier", "nurse", "kamikaze", "carrier", "honeypot", "termite", "nasute", "beetle", "spider", "wasp", "gnat", "worm", "roller", "merchant"]
