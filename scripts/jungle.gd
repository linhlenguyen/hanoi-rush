class_name Jungle
## Fills the mountainsides with trees: flat pictures of clumps that turn to face the camera, drawn by
## shaders/jungle.gdshader, one batch for each piece of ground.

const SIDE := 40                   ## pixels to a side of each of the four pictures
const APART := 6.4                 ## metres between clumps
const GREENS := [Color("3f6b34"), Color("4d7c3b"), Color("35602f"), Color("5d8a42"), Color("47733f"), Color("6c9248")]

## Four clumps side by side: broad crowns, a tall tree over its neighbours, pines, and palms.
static func _pictures() -> ImageTexture:
	var img := Image.create(SIDE * 4, SIDE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	for c in [[10, 25, 9], [29, 26, 9], [20, 18, 11], [12, 33, 8], [27, 34, 9], [20, 32, 8], [5, 35, 5], [35, 35, 5]]:
		_crown(img, 0, c, rng)
	for y in range(14, SIDE):
		for x in range(19, 22):
			img.set_pixel(SIDE + x, y, Color(0.42, 0.42, 0.42))
	for c in [[14, 12, 7], [26, 11, 7], [20, 7, 7], [20, 14, 7], [8, 33, 8], [31, 32, 8], [19, 35, 7]]:
		_crown(img, 1, c, rng)
	for q in [[11, 9, 8], [28, 5, 9], [20, 16, 9], [4, 24, 5], [36, 23, 5]]: # [middle, top, half the width at the foot]
		for y in range(q[1], SIDE):
			var down: float = float(y - q[1]) / (SIDE - q[1])
			var wide: float = q[2] * down * (0.72 + 0.28 * fposmod(down * 5.0, 1.0))
			for x in range(floori(q[0] - wide), ceili(q[0] + wide) + 1):
				_dot(img, 2, x, y, 0.5 + 0.3 * (1.0 - fposmod(down * 5.0, 1.0)) + (0.12 if x < q[0] else -0.08) + rng.randf() * 0.08)
	for q in [[13, 12], [28, 8], [21, 22]]:
		for y in range(q[1], SIDE):
			_dot(img, 3, q[0], y, 0.45)
			_dot(img, 3, q[0] + 1, y, 0.38)
		for i in 9:
			var a := PI * (i / 8.0)
			for r in 11:
				var p := Vector2(q[0], q[1]) + Vector2(cos(a) * r, -sin(a) * r * 0.75 + r * r * 0.07)
				for t in 2:
					_dot(img, 3, int(p.x), int(p.y) + t, 0.92 - 0.25 * t - r * 0.02)
	for c in [[7, 34, 7], [20, 35, 7], [33, 34, 7]]:
		_crown(img, 3, c, rng)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _dot(img: Image, tile: int, x: int, y: int, v: float) -> void:
	if x >= 1 and x < SIDE - 1 and y >= 1 and y < SIDE:
		img.set_pixel(tile * SIDE + x, y, Color(v, v, v))

## A round crown of leaves, lit from the upper left.
static func _crown(img: Image, tile: int, c: Array, rng: RandomNumberGenerator) -> void:
	var r: int = c[2]
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var d := Vector2(x, y * 1.15).length() / r
			if d > 0.86 + rng.randf() * 0.16:
				continue
			var v := 0.68 - 0.3 * (x * 0.35 + y * 0.8) / r + (0.1 if rng.randf() < 0.25 else 0.0) - (0.16 if d > 0.8 and y > 0 else 0.0)
			_dot(img, tile, c[0] + x, c[1] + y, clampf(snappedf(v, 0.09), 0.28, 1.0))

static func build(b: CityBuilder) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "jungle")
	mat.set_shader_parameter("clumps", _pictures())
	var rng := RandomNumberGenerator.new()
	rng.seed = 1902
	var plain := Models.plain_colours()
	var size := TamDao.CHUNK * TamDao._cell
	var n := int(size / APART)
	var gap := size / n
	for cy in ceili((TamDao._ny - 1.0) / TamDao.CHUNK):
		for cx in ceili((TamDao._nx - 1.0) / TamDao.CHUNK):
			var o := TamDao._o + Vector2(cx, cy) * size
			if o.y > TamDao.FOOT:
				continue
			var fine := TamDao._fine(cx, cy)
			var buf := PackedFloat32Array()
			var low := INF
			var high := -INF
			for i in n * n:
				var p := o + (Vector2(i % n, i / n) + Vector2(rng.randf(), rng.randf())) * gap
				if p.y > TamDao.FOOT - 6.0 or p.x > TamDao._o.x + (TamDao._nx - 2) * TamDao._cell or fine and (TamDao.kind(p) in [1, 2, 4] or TamDao._blocked(b, p, 7.0) or p.distance_to(TamDao.fall) < 24.0):
					continue
				var y := TamDao.h(p)
				var s := Vector3(y - TamDao.h(p + Vector2(4, 0)), 4.0, y - TamDao.h(p + Vector2(0, 4))).normalized()
				if s.y < 0.62 and rng.randf() < 0.3: # bare rock shows on the cliffs
					continue
				var r := rng.randf()
				var pines := smoothstep(110.0, 300.0, y) * 0.6
				var what := 2 if r < pines else 1 if r < pines + 0.2 else 3 if r > 0.9 and y < 150.0 else 0
				var wide := rng.randf_range(8.0, 12.5)
				var tall := wide * (rng.randf_range(0.95, 1.25) if what in [1, 2] else rng.randf_range(0.65, 0.85))
				var c: Color = GREENS[rng.randi() % GREENS.size()]
				if what == 2:
					c = c.lerp(Color("2f5a3c"), 0.6)
				c = c.lerp(Color("7c9a3e"), rng.randf() * 0.25)
				buf.append_array([wide, 0.0, s.x, p.x - o.x, 0.0, tall, s.y, y - 1.2, 0.0, 0.0, s.z, p.y - o.y])
				if plain:
					buf.append_array([1.0, 1.0, 1.0, 1.0])
				buf.append_array([c.r, c.g, c.b, (what * 2 + rng.randi() % 2 + 0.5) / 8.0])
				low = minf(low, y)
				high = maxf(high, y)
			if buf.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = plain
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = buf.size() / (20 if plain else 16)
			mm.buffer = buf
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			mi.position = Vector3(o.x, 0, o.y)
			mi.custom_aabb = AABB(Vector3(-7, low - 2.0, -7), Vector3(size + 14, high - low + 18.0, size + 14))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.add_child(mi)
