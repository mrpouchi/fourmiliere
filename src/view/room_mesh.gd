extends RefCounted
## The shell of a room, dug out of the earth: a rolling floor, one continuous wall that follows the
## room's outline and turns into the tunnels, and the dark mass of earth above it. Also the solid
## things standing in a room: rocks and mushrooms. Room space: x 0..17, z 0..9, y up.
##
## The three large surfaces are built with flat loops instead of MeshKit callables: a room must be
## ready in a few milliseconds while another one slides out.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const W := 17.0
const D := 9.0
const CORNER := 0.9
## Door centre on each side, and the way out.
const DOOR := {"n": [Vector2(8.5, 0), Vector2(0, -1)], "s": [Vector2(8.5, 9), Vector2(0, 1)], "w": [Vector2(0, 4.5), Vector2(-1, 0)], "e": [Vector2(17, 4.5), Vector2(1, 0)]}
const MOUTH := 0.56        # half width of a tunnel
const SOUTH_LIP := 0.27    # height of the near wall: whoever leans on it keeps her head above it
const DEPTH := 2.6         # how far a tunnel runs before the dark swallows it
const PORCH := 0.36        # open-air part of a tunnel; the earth closes over the rest
const TEX_TILES := 4.25    # room tiles covered by one repeat of the ground and wall textures
const HOLE := Vector2(8.5, 6.0)   # where the way down opens, once the boss is dead
const HOLE_R := 0.62

## Wall section from the floor to the top: [distance into the earth, height 0..1, brightness].
const SECTION := [[-0.3, -0.05, 0.62], [-0.13, 0.05, 0.6], [-0.03, 0.16, 0.6], [0.02, 0.36, 0.74], [0.0, 0.6, 0.86], [-0.02, 0.82, 1.0], [0.03, 0.97, 1.18], [0.14, 1.06, 1.3], [0.29, 1.07, 1.02], [0.42, 1.0, 0.8], [0.5, 0.72, 0.6]]


static func hash2(x: int, y: int, s := 0) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967296.0


static func noise(x: float, y: float, s := 0) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var tx := x - ix
	var ty := y - iy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	return lerpf(lerpf(hash2(ix, iy, s), hash2(ix + 1, iy, s), tx), lerpf(hash2(ix, iy + 1, s), hash2(ix + 1, iy + 1, s), tx), ty)


## The engine's noise, seeded for one room: -1..1, about seven times faster than [method noise].
static func field(seed_n: int) -> FastNoiseLite:
	var f := FastNoiseLite.new()
	f.seed = seed_n
	f.frequency = 1.0
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.fractal_type = FastNoiseLite.FRACTAL_NONE
	return f


# ---- Floor --------------------------------------------------------------------------------
## Grid lines along one axis: every quarter tile inside the room, wider apart in the tunnels.
static func _lines(length: float) -> PackedFloat32Array:
	var a := PackedFloat32Array([-DEPTH - 0.4, -1.9, -1.3, -0.9, -0.6, -0.3])
	for i in int(length * 4.0) + 1:
		a.append(i * 0.25)
	for q in [0.3, 0.6, 0.9, 1.3, 1.9, DEPTH + 0.4]:
		a.append(length + q)
	return a


## The floor. [param blockers] lists Vector3(x, z, radius) of things that darken the ground around
## them. [param doors] are the sides with a tunnel: the ground leading there is trodden and lighter.
## With [param hole] the cells over the way down are left out; [method lid_mesh] returns them.
static func floor_mesh(look: Dictionary, seed_n: int, blockers: Array, doors: Array = ["n", "s", "w", "e"], hole := false) -> ArrayMesh:
	var skip := PackedByteArray()
	var g := _floor_grid(look, seed_n, blockers, doors)
	if hole:
		skip = _hole_cells(g[3], g[4], true)
	return weave(g[0], g[1], g[2], g[3].size(), false, skip)


## The piece of floor that closes the way down until the boss is dead.
static func lid_mesh(look: Dictionary, seed_n: int, blockers: Array, doors: Array) -> ArrayMesh:
	var g := _floor_grid(look, seed_n, blockers, doors)
	return weave(g[0], g[1], g[2], g[3].size(), false, _hole_cells(g[3], g[4], false))


static func _hole_cells(xs: PackedFloat32Array, zs: PackedFloat32Array, cut: bool) -> PackedByteArray:
	var skip := PackedByteArray()
	skip.resize(xs.size() * zs.size())
	for r in zs.size() - 1:
		for s in xs.size() - 1:
			var mid := Vector2(xs[s] + xs[s + 1], zs[r] + zs[r + 1]) * 0.5
			skip[r * xs.size() + s] = 1 if (mid.distance_to(HOLE) < HOLE_R) == cut else 0
	return skip


static func _floor_grid(look: Dictionary, seed_n: int, blockers: Array, doors: Array) -> Array:
	var xs := _lines(W)
	var zs := _lines(D)
	var w := xs.size()
	var n := w * zs.size()
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	pts.resize(n)
	cols.resize(n)
	uvs.resize(n)
	var ao := _blocker_shade(xs, zs, blockers)
	var f := field(seed_n)
	var dark: Color = look.floor[1]
	var mid: Color = look.floor[0]
	var pale: Color = look.floor[2]
	var paths: Array[Array] = []
	for d in doors:
		paths.append([DOOR[d][0], (DOOR[d][1] as Vector2).orthogonal(), DOOR[d][1]])
	for r in zs.size():
		var z := zs[r]
		for s in w:
			var x := xs[s]
			var i := r * w + s
			var inside := clampf(minf(minf(x, W - x), minf(z, D - z)), 0.0, 1.0)
			pts[i] = Vector3(x, f.get_noise_2d(x * 0.6, z * 0.6) * 0.018 * inside, z)
			uvs[i] = Vector2(x, z) / TEX_TILES
			var tone := 0.5 + f.get_noise_2d(x * 0.32 + 40.0, z * 0.32) * 0.34 + f.get_noise_2d(x * 0.9, z * 0.9 + 60.0) * 0.2
			# a broad pool of light where the fights happen
			tone += 0.2 - 0.34 * smoothstep(0.2, 1.15, Vector2((x - 8.5) / 8.5, (z - 4.5) / 4.5).length())
			var edge := minf(minf(x, W - x), minf(z * 0.8, D - z))
			var beyond := maxf(maxf(-x, x - W), maxf(-z, z - D))
			for p in paths:
				var q := Vector2(x, z) - (p[0] as Vector2)
				var side := absf(q.dot(p[1]))
				edge = maxf(edge, 1.0 - side * 1.1)
				var along: float = -q.dot(p[2])
				tone += 0.26 * smoothstep(1.0, 0.2, side + f.get_noise_2d(x * 1.3, z * 1.3) * 0.3) * smoothstep(5.0, 0.5, along)
			var c := dark.lerp(mid, clampf(tone * 2.0, 0.0, 1.0)).lerp(pale, clampf(tone * 2.0 - 1.0, 0.0, 1.0))
			var k := lerpf(0.42, 1.0, smoothstep(-0.3, 1.25, edge)) * (1.0 - 0.96 * smoothstep(0.0, 1.0, beyond)) * ao[i]
			cols[i] = Pal.shade(c, k)
	return [pts, cols, uvs, xs, zs]


## How dark each floor point is under the things that stand on it, 1 = clear.
static func _blocker_shade(xs: PackedFloat32Array, zs: PackedFloat32Array, blockers: Array) -> PackedFloat32Array:
	var w := xs.size()
	var ao := PackedFloat32Array()
	ao.resize(w * zs.size())
	ao.fill(1.0)
	for b: Vector3 in blockers:
		var far := b.z * 1.9
		for r in range(zs.bsearch(b.y - far), mini(zs.size(), zs.bsearch(b.y + far))):
			for s in range(xs.bsearch(b.x - far), mini(w, xs.bsearch(b.x + far))):
				ao[r * w + s] *= lerpf(0.5, 1.0, smoothstep(b.z * 0.7, far, Vector2(xs[s] - b.x, zs[r] - b.y).length()))
	return ao


## Turns rows of [param w] points into a mesh with smooth normals. [param closed]: first and last
## columns are the same line. [param skip] marks the cells to leave out.
static func weave(pts: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, w: int, closed: bool, skip := PackedByteArray()) -> ArrayMesh:
	@warning_ignore("integer_division")
	var rows := pts.size() / w
	var nrm := PackedVector3Array()
	nrm.resize(pts.size())
	for r in rows:
		var up := maxi(r - 1, 0) * w
		var dn := mini(r + 1, rows - 1) * w
		for s in w:
			var a := s - 1 if s > 0 else (w - 2 if closed else 0)
			var b := s + 1 if s < w - 1 else (1 if closed else w - 1)
			nrm[r * w + s] = (pts[dn + s] - pts[up + s]).cross(pts[r * w + b] - pts[r * w + a]).normalized()
	var idx := PackedInt32Array()
	idx.resize((rows - 1) * (w - 1) * 6)
	var n := 0
	for r in rows - 1:
		for s in w - 1:
			var a := r * w + s
			if not skip.is_empty() and skip[a] == 1:
				continue
			idx[n] = a
			idx[n + 1] = a + 1
			idx[n + 2] = a + w
			idx[n + 3] = a + 1
			idx[n + 4] = a + w + 1
			idx[n + 5] = a + w
			n += 6
	idx.resize(n)
	var uv2 := PackedVector2Array()
	uv2.resize(pts.size())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	if n > 0:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


# ---- Walls --------------------------------------------------------------------------------
## Height of the wall at a point: tall in the north, low in the south so it never hides the fight.
static func wall_height(z: float) -> float:
	return lerpf(lerpf(1.5, 1.12, clampf(z / D, 0.0, 1.0)), SOUTH_LIP, smoothstep(D - 1.1, D + 0.15, z))


## The room's outline, tunnels included, clockwise seen from above: [point, direction into the earth].
static func outline(doors: Array) -> Array:
	var turns: Array[Vector3] = []   # x, z, corner radius
	var sides := [["n", Vector2(0, 0), Vector2(1, 0)], ["e", Vector2(W, 0), Vector2(0, 1)], ["s", Vector2(W, D), Vector2(-1, 0)], ["w", Vector2(0, D), Vector2(0, -1)]]
	for e in sides:
		turns.append(Vector3(e[1].x, e[1].y, CORNER))
		if e[0] in doors:
			var c: Vector2 = DOOR[e[0]][0]
			var out: Vector2 = DOOR[e[0]][1]
			for q in [[-MOUTH, 0.0, 0.34], [-MOUTH, DEPTH, 0.45], [MOUTH, DEPTH, 0.45], [MOUTH, 0.0, 0.34]]:
				var p: Vector2 = c + (e[2] as Vector2) * q[0] + out * q[1]
				turns.append(Vector3(p.x, p.y, q[2]))
	var line := []
	for i in turns.size():
		var a := turns[i - 1]
		var b := turns[i]
		var c := turns[(i + 1) % turns.size()]
		var p := Vector2(b.x, b.y)
		var d0 := (p - Vector2(a.x, a.y)).normalized()
		var d1 := (Vector2(c.x, c.y) - p).normalized()
		_straight(line, Vector2(a.x, a.y) + d0 * a.z, p - d0 * b.z, d0)
		var bend := d0.angle_to(d1)
		var center := p - d0 * b.z + d0.rotated(signf(bend) * PI / 2) * b.z
		var steps := 7 if b.z > 0.6 else 4
		for k in range(0, steps + 1):
			var out := d0.rotated(bend * k / steps - PI / 2)
			line.append([center + out * b.z * signf(bend), out])
	line.append(line[0])
	return line


static func _straight(line: Array, from: Vector2, to: Vector2, dir: Vector2) -> void:
	var n := maxi(1, roundi(from.distance_to(to) / 0.26))
	for k in range(1, n):
		line.append([from.lerp(to, float(k) / n), dir.rotated(-PI / 2)])


## The wall from the floor to its rounded top. [param doors] holds the sides that open into a tunnel.
static func ring_mesh(look: Dictionary, seed_n: int, doors: Array) -> ArrayMesh:
	var line := outline(doors)
	line.reverse()   # the wall faces the room
	var w := line.size()
	var rows := SECTION.size()
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	pts.resize(w * rows)
	cols.resize(w * rows)
	uvs.resize(w * rows)
	var f := field(seed_n + 31)
	var dark: Color = look.wall[1]
	var mid: Color = look.wall[0]
	var pale := (look.wall[0] as Color).lerp(look.accent, 0.22)
	var fog: Color = look.fog
	var run := 0.0
	for s in w:
		var p: Vector2 = line[s][0]
		var out: Vector2 = line[s][1]
		if s > 0:
			run += p.distance_to(line[s - 1][0])
		var deep := maxf(maxf(-p.x, p.x - W), maxf(-p.y, p.y - D))
		var tall := wall_height(p.y)
		if deep > 0.1 and p.y < D:   # under the roof of a tunnel the wall stays below it
			tall *= lerpf(1.0, 0.8, smoothstep(PORCH - 0.1, PORCH + 0.2, deep))
		var rough := 1.0 - 0.75 * smoothstep(-0.1, 0.35, deep)
		var night := 1.0 - 0.94 * smoothstep(0.2, 1.0, deep)
		var up := 0.0
		for r in rows:
			var q: Array = SECTION[r]
			var far: float = q[0]
			var h: float = q[1] * tall
			var lump := f.get_noise_3d(p.x * 0.62, h * 0.75, p.y * 0.62)
			var chip := f.get_noise_3d(p.x * 1.9, h * 2.2 + 9.0, p.y * 1.9)
			if r > 0:
				far += (lump * 0.15 + chip * 0.06) * rough
				h += (lump * 0.13 + chip * 0.05) * minf(1.0, h * 2.0) * lerpf(0.4, 1.0, rough)
				up += Vector2(far, h).distance_to(Vector2(SECTION[r - 1][0], SECTION[r - 1][1] * tall))
			var i := r * w + s
			pts[i] = Vector3(p.x + out.x * far, h, p.y + out.y * far)
			uvs[i] = Vector2(run, -up) / TEX_TILES
			var tone := 0.52 + lump * 0.42 + chip * 0.3
			var c := dark.lerp(mid, clampf(tone * 2.0, 0.0, 1.0)).lerp(pale, clampf(tone * 2.0 - 1.0, 0.0, 1.0))
			var dim := night if p.y < D or r < 6 else lerpf(1.0, 0.45, smoothstep(0.1, 1.6, deep))   # the south tunnel is open to the sky
			var k: float = q[2] * dim * (1.0 + chip * 0.16)
			cols[i] = Pal.shade(c, k).lerp(fog, 1.0 - clampf(dim * 1.8, 0.0, 1.0))
	return weave(pts, cols, uvs, w, true)


## One point of a plain wall without tunnels, matching [method ring_mesh]: [position, colour].
## [param p] is on the room's edge, [param r] runs along [constant SECTION] (fractions allowed), and
## past its last line back over the top. [param f] is field(seed + 31).
static func wall_spot(look: Dictionary, f: FastNoiseLite, p: Vector2, out: Vector2, r: float) -> Array:
	var last := 9
	var i := clampi(int(r), 0, last)
	var a: Array = SECTION[i]
	var b: Array = SECTION[i + 1] if i < last else [DEPTH + 0.5 if out.y > 0.5 else 1.05, 0.98, 0.25 if out.y > 0.5 else 0.6]   # the south has no roof: cover it all
	var t := clampf(r - i, 0.0, 1.0)
	var far := lerpf(a[0], b[0], t)
	var h := lerpf(a[1], b[1], t) * wall_height(p.y)
	var lump := f.get_noise_3d(p.x * 0.62, h * 0.75, p.y * 0.62)
	var chip := f.get_noise_3d(p.x * 1.9, h * 2.2 + 9.0, p.y * 1.9)
	far += lump * 0.15 + chip * 0.06
	h += (lump * 0.13 + chip * 0.05) * minf(1.0, h * 2.0)
	var tone := 0.52 + lump * 0.42 + chip * 0.3
	var pale := (look.wall[0] as Color).lerp(look.accent, 0.22)
	var c := (look.wall[1] as Color).lerp(look.wall[0], clampf(tone * 2.0, 0.0, 1.0)).lerp(pale, clampf(tone * 2.0 - 1.0, 0.0, 1.0))
	return [Vector3(p.x + out.x * far, h, p.y + out.y * far), Pal.shade(c, lerpf(a[2], b[2], t) * (1.0 + chip * 0.16))]


## Distance from the room and the open part of its tunnels, 0 inside.
static func _outside(x: float, z: float, doors: Array) -> float:
	var q := Vector2(absf(x - W * 0.5) - W * 0.5 + CORNER, absf(z - D * 0.5) - D * 0.5 + CORNER)
	var d := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - CORNER
	for side in doors:
		var c: Vector2 = DOOR[side][0]
		var out: Vector2 = DOOR[side][1]
		var p := Vector2(x, z) - c
		var length := DEPTH if side == "s" else PORCH
		var b := Vector2(absf(p.dot(out.orthogonal())) - MOUTH, absf(p.dot(out)) - length)
		d = minf(d, b.max(Vector2.ZERO).length() + minf(maxf(b.x, b.y), 0.0))
	return d


## Grid lines for the earth above the walls: close together where the camera sees them.
static func _top_lines(length: float) -> PackedFloat32Array:
	var a := PackedFloat32Array([-7.0, -4.6, -3.2, -2.4])
	var n := roundi((length + 3.8) / 0.38)
	for i in n + 1:
		a.append(-1.9 + (length + 3.8) * i / n)
	for q in [2.4, 3.2, 4.6, 7.0]:
		a.append(length + q)
	return a


## The earth above the walls, sinking out of sight behind the wall's edge and into the dark outside.
static func top_mesh(look: Dictionary, seed_n: int, doors: Array) -> ArrayMesh:
	var xs := _top_lines(W)
	var zs := _top_lines(D)
	var w := xs.size()
	var n := w * zs.size()
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var skip := PackedByteArray()
	pts.resize(n)
	cols.resize(n)
	uvs.resize(n)
	skip.resize(n)
	var f := field(seed_n + 57)
	var fog: Color = look.fog
	for r in zs.size():
		var z := zs[r]
		var tall := wall_height(z)
		for s in w:
			var x := xs[s]
			var i := r * w + s
			var d := _outside(x, z, doors)
			uvs[i] = Vector2(x, z) / TEX_TILES
			if d <= 0.0:
				pts[i] = Vector3(x, -0.6, z)
				skip[i] = 1
				continue
			var a := f.get_noise_2d(x * 0.45, z * 0.45)
			var b := f.get_noise_2d(x * 1.2, z * 1.2 + 30.0)
			pts[i] = Vector3(x, lerpf(-0.6, tall * (1.03 + a * 0.13) + b * 0.06, smoothstep(0.06, 0.34, d)), z)
			var k := lerpf(0.86, 0.34, smoothstep(0.3, 1.5, d)) * (1.0 - smoothstep(1.2, 4.4, d)) * smoothstep(0.24, 0.42, d) * (1.0 + b * 0.35 + a * 0.2)
			cols[i] = Pal.shade((look.wall[1] as Color).lerp(look.wall[0], clampf(0.45 + a * 0.6, 0.0, 1.0)), k).lerp(fog, maxf(smoothstep(0.8, 3.4, d), smoothstep(0.42, 0.24, d)))
	for r in zs.size() - 1:   # a cell disappears only when it lies wholly inside the room
		for s in w - 1:
			var i := r * w + s
			skip[i] = skip[i] & skip[i + 1] & skip[i + w] & skip[i + w + 1]
	return weave(pts, cols, uvs, w, false, skip)


## Wall and earth above it in one mesh, for scenes that need a plain room.
static func wall_mesh(look: Dictionary, seed_n: int, doors: Array) -> ArrayMesh:
	var mesh := ring_mesh(look, seed_n, doors)
	var top := top_mesh(look, seed_n, doors)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, top.surface_get_arrays(0))
	return mesh


# ---- Things that stand in a room ---------------------------------------------------------------
## A boulder about one tile wide, cut by flat planes like split stone. [param soft] rounds the edges
## (0 = freshly broken, 1 = worn by water).
static func rock(k: MeshKit, look: Dictionary, at: Vector3, size: float, seed_n: int, soft := 0.2) -> void:
	var tones: Array = look.rock
	var h := size * lerpf(0.72, 0.95, hash2(seed_n, 5))
	var planes: Array[Vector4] = [Vector4(0, 1, 0, h * 0.5)]
	var turn := hash2(seed_n, 6) * TAU
	for i in 6:   # sides
		var a := turn + TAU * (i + (hash2(seed_n, 10 + i) - 0.5) * 0.5) / 6.0
		var n := Vector3(cos(a), lerpf(0.02, 0.42, hash2(seed_n, 20 + i)), sin(a)).normalized()
		planes.append(Vector4(n.x, n.y, n.z, size * lerpf(0.42, 0.54, hash2(seed_n, 30 + i))))
	for i in 3:   # broken upper corners
		var a := turn + TAU * (i + hash2(seed_n, 40 + i) * 0.7) / 3.0
		var n := Vector3(cos(a), lerpf(0.9, 1.5, hash2(seed_n, 50 + i)), sin(a)).normalized()
		planes.append(Vector4(n.x, n.y, n.z, size * lerpf(0.4, 0.5, hash2(seed_n, 60 + i))))
	var power := lerpf(22.0, 6.0, soft)
	var f := field(seed_n)
	k.push_at(at + Vector3(0, h * 0.5 - 0.06, 0))
	k.surface(func(u: float, v: float) -> Vector3:
		var b := v * PI
		var d := Vector3(-sin(u * TAU) * sin(b), -cos(b), cos(u * TAU) * sin(b))
		var sum := 0.0
		for p in planes:
			var c := d.x * p.x + d.y * p.y + d.z * p.z
			if c > 0.0:
				sum += pow(c / p.w, power)
		var r := minf(pow(maxf(sum, 1e-9), -1.0 / power), size * 0.75) * (1.0 + f.get_noise_3dv(d * 2.6) * 0.03)
		return Vector3(d.x * r, maxf(d.y * r, -h * 0.5), d.z * r), 20, 13,
		{"planar": true, "uv": Vector2(0.8, 0.8), "gloss": soft * 0.35, "col": func(_u: float, _v: float, p: Vector3) -> Color:
			var y := clampf(p.y / h + 0.5, 0.0, 1.0)
			var c := (tones[1] as Color).lerp(tones[0], smoothstep(0.05, 0.6, y)).lerp(tones[2], smoothstep(0.72, 1.0, y) * 0.75)
			return Pal.shade(c, (0.4 + 0.6 * smoothstep(-0.05, 0.5, y)) * (1.0 + f.get_noise_3dv(p * 3.0 / size) * 0.14))})
	k.pop()


## A cluster of glowing mushrooms: one tall, two leaning away from it, two buds.
static func mushrooms(k: MeshKit, look: Dictionary, at: Vector3, seed_n: int) -> void:
	var lamp: Color = look.lamp
	var turn := hash2(seed_n, 1) * TAU
	var plan := [[0.0, 0.06, 1.0], [0.36, 0.27, 0.7], [-0.31, 0.25, 0.56], [0.72, 0.21, 0.34], [-0.62, 0.3, 0.28]]
	for i in plan.size():
		var a: float = turn + (plan[i][0] as float) * TAU
		var out := Vector3(cos(a), 0, sin(a))
		_mushroom(k, lamp, at + out * plan[i][1], out * (0.16 if i > 0 else 0.05), (plan[i][2] as float) * lerpf(0.92, 1.1, hash2(seed_n, 7 + i)), seed_n * 5 + i)


static func _mushroom(k: MeshKit, lamp: Color, at: Vector3, lean: Vector3, s: float, seed_n: int) -> void:
	var tall := lerpf(0.5, 0.6, hash2(seed_n, 3)) * s
	var stem_dark := Pal.shade(Pal.BONE.lerp(lamp, 0.25), 0.55)
	var stem := Pal.BONE.lerp(lamp, 0.3)
	k.tube([at, at + Vector3(0, tall * 0.5, 0) + lean * 0.3 * s, at + Vector3(0, tall, 0) + lean * s], [0.085 * s, 0.05 * s, 0.045 * s], {"col": [stem_dark, stem, stem.lerp(Color.WHITE, 0.3)], "glow": 0.3, "seg": 7})
	k.push_at(at + Vector3(0, tall - 0.05 * s, 0) + lean * s, Vector3(lean.z, 0, -lean.x) * 2.2, Vector3.ONE * s)
	# the cap is a lampshade: deeper than the light, never brown, so warm hues stay bright
	var warm := maxf(smoothstep(0.24, 0.12, lamp.h), smoothstep(0.88, 0.94, lamp.h))
	var deep := Color.from_hsv(fposmod(lamp.h - 0.02 * warm, 1.0), minf(1.0, lamp.s * 1.12), lamp.v * lerpf(0.6, 0.8, warm))
	var crown := lamp.lerp(Color.WHITE, 0.22)
	# gills, a thin bright rim, then the dark cap paling again toward its crown
	k.lathe([Vector2(0.0, 0.05), Vector2(0.14, 0.03), Vector2(0.27, -0.03), Vector2(0.3, -0.015), Vector2(0.29, 0.03), Vector2(0.23, 0.1), Vector2(0.13, 0.16), Vector2(0.0, 0.18)],
		{"seg": 16, "ring": 14, "gloss": 0.35, "glow": 0.6, "col": [lamp.lerp(Color.WHITE, 0.6), lamp.lerp(Color.WHITE, 0.45), lamp.lerp(Color.WHITE, 0.5), deep.lerp(lamp, 0.35), deep, deep.lerp(crown, 0.5), crown]})
	for j in 6:
		var b := TAU * (j + hash2(seed_n, 20 + j) * 0.6) / 6.0
		var r := 0.2 if j % 2 == 0 else 0.11
		var y := 0.128 if j % 2 == 0 else 0.172
		var dot := lerpf(0.026, 0.042, hash2(seed_n, 30 + j))
		k.blob(Vector3(cos(b) * r, y, sin(b) * r), Vector3(dot, 0.016, dot), {"col": lamp.lerp(Color.WHITE, 0.8).lerp(lamp.lerp(Pal.AMBER_LIGHT, 0.45), warm * 0.8), "glow": 0.85, "seg": 7, "ring": 4})
	k.pop()
