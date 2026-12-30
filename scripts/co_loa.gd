class_name CoLoa
## Thành Cổ Loa, the ruined citadel of An Dương Vương: what is left of three earthen walls, one inside
## another like a snail's shell, with a moat outside the middle one, and in the heart of it his temple, the
## jade well and the archer Cao Lỗ. The gaps are open, and you can ride in as far as the temple's yard.
## Its front is local +y.

const D := Vector2.DOWN
const EARTH := Color("8d6a45")
const GRASS := Color("66893f")
const WORN := Color("7f8a45")
const BRICK := Color("9a5238")
const PATH := Color("b99a6c")
const STONE := Color("a9a294")
const BRONZE := Color("6d6248")

## [half width, half depth, foot of the wall, height, where it is open as [angle, half the gap in metres], how worn]
const WALLS := [
	[70.0, 52.0, 9.0, 3.4, [[90.0, 7.0], [205.0, 11.0], [322.0, 9.0]], 1.0],
	[46.0, 33.0, 8.0, 4.4, [[90.0, 6.0], [345.0, 6.0]], 0.6],
]
const COURT := Rect2(-19, -20, 38, 32)  ## the innermost wall, square, of old brick

static func raise(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(78, 60), 0.02, Color("6f9048"))
	var k := MeshKit.new()
	_paths(k)
	for w in WALLS:
		_rampart(b, k, w)
	_moat(b, k)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.transform = CityBuilder.Batch.frame
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	mi.material_override = mat
	b.add_child(mi)
	_court(b)
	_temple(b)
	_well(b, Vector2(-31.5, 13.5))
	_archer(b, Vector2(8.6, 25.0))
	_gate(b)
	_trees(b)

static func _dir(w: Array, a: float) -> Vector2:
	return Vector2(cos(a) * w[0], sin(a) * w[1])

## A spot on the middle of a wall: no two stretches are quite alike.
static func _on(w: Array, a: float) -> Vector2:
	return _dir(w, a) * (1.0 + 0.022 * sin(a * 5.0 + w[0]) + 0.014 * sin(a * 9.0))

static func _open(w: Array, a: float) -> float:
	var p := _on(w, a)
	var least := INF
	for g in w[4]:
		least = minf(least, p.distance_to(_on(w, deg_to_rad(g[0]))) - g[1])
	return least

## Earth heaped up and grown over, lower where it has slid, with old brick showing in places.
static func _rampart(b: CityBuilder, k: MeshKit, w: Array) -> void:
	var n := 120
	var row := func(i: int) -> Array: # [outer foot, outer edge, inner edge, inner foot]
		var a := TAU * i / n
		var p := _on(w, a)
		var out := (_on(w, a - 0.02) - _on(w, a + 0.02)).orthogonal().normalized()
		if out.dot(p) < 0.0:
			out = -out
		var end := clampf(_open(w, a) / 4.0, 0.0, 1.0)
		var h: float = w[3] * end * (1.0 - w[5] * (0.22 + 0.2 * sin(a * 7.0) + 0.13 * sin(a * 17.0 + 1.0)))
		var half: float = w[2] * 0.5
		return [p + out * half, p + out * 1.2, p - out * 1.2, p - out * half, maxf(h, 0.0), end]
	for i in n:
		var q: Array = row.call(i)
		var r: Array = row.call((i + 1) % n)
		if q[5] <= 0.0 and r[5] <= 0.0:
			continue
		var bare := (i * 7 + int(w[0])) % 11 == 0 or (i * 5) % 17 == 0
		var v := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
		var mid := ((q[1] + r[1]) * 0.5 as Vector2).normalized()
		var side := EARTH if bare else GRASS.lerp(WORN, 0.5 + 0.5 * sin(i * 1.7))
		k.quad(v.call(q[0], 0.0), v.call(r[0], 0.0), v.call(r[1], r[4]), v.call(q[1], q[4]), Vector3(mid.x, 0.6, mid.y), side)
		k.quad(v.call(q[1], q[4]), v.call(r[1], r[4]), v.call(r[2], r[4]), v.call(q[2], q[4]), Vector3.UP, WORN.lerp(EARTH, 0.35))
		k.quad(v.call(q[2], q[4]), v.call(r[2], r[4]), v.call(r[3], 0.0), v.call(q[3], 0.0), Vector3(-mid.x, 0.6, -mid.y), side.darkened(0.06))
		var c: Vector2 = (q[1] + r[1] + q[2] + r[2]) * 0.25
		var along: Vector2 = (r[1] - q[1]).normalized()
		var long: float = q[1].distance_to(r[1])
		if minf(q[4], r[4]) > 0.5:
			b.solid.add(c, along, Vector2(long * 0.5 + 0.3, w[2] * 0.36), minf(q[4], r[4]))
		if bare and minf(q[4], r[4]) > 1.2: # courses of brick where the earth has come away
			for j in 3:
				b.landmark((q[0] + r[0]) * 0.25 + (q[1] + r[1]) * 0.25 + mid * (0.5 - j * 0.45), 0.35 + j * 0.55, Vector3(long * (0.9 - j * 0.2), 0.45, 0.7), mid, BRICK.lightened(0.05 * j))

## Water round the foot of the middle wall, with lotus on it, and earth to cross by at the gates.
static func _moat(b: CityBuilder, k: MeshKit) -> void:
	var w: Array = WALLS[1].duplicate()
	var ring := func(a: float, more: float) -> Vector2: return _on(w, a) * (1.0 + more / w[1])
	var n := 96
	for i in n:
		var a := TAU * i / n
		var z := TAU * (i + 1) / n
		if minf(_open(w, a), _open(w, z)) < 3.0:
			continue
		var p := [ring.call(a, 4.0), ring.call(z, 4.0), ring.call(z, 7.6), ring.call(a, 7.6)]
		k.quad(Vector3(p[0].x, 0.05, p[0].y), Vector3(p[1].x, 0.05, p[1].y), Vector3(p[2].x, 0.05, p[2].y), Vector3(p[3].x, 0.05, p[3].y), Vector3.UP, Color("3f6b68").lightened(0.04 * (i % 2)))
		var out: Vector2 = (p[2] - p[1]).normalized()
		k.quad(Vector3(p[3].x, 0.06, p[3].y), Vector3(p[2].x, 0.06, p[2].y), Vector3(p[2].x + out.x * 0.7, 0.06, p[2].y + out.y * 0.7), Vector3(p[3].x + out.x * 0.7, 0.06, p[3].y + out.y * 0.7), Vector3.UP, EARTH)
		b.solid.add((p[0] + p[1] + p[2] + p[3]) * 0.25, (p[2] - p[3] as Vector2).normalized(), Vector2(p[2].distance_to(p[3]) * 0.5 + 0.2, 1.5), 0.4)
		if i % 3 == 0:
			var q: Vector2 = (p[0] + p[2]) * 0.5
			Landmarks._round(b, "drum", q, 0.12, Vector3(1.3, 0.08, 1.3), Color("4f8a4a"))
			if i % 2 == 0:
				Landmarks._round(b, "dome", q, 0.4, Vector3(0.5, 0.6, 0.5), Color("f08ab0"), 0.1)

static func _paths(k: MeshKit) -> void:
	var way := func(pts: Array, wide: float) -> void:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var z: Vector2 = pts[i + 1]
			var on := (z - a).normalized()
			var s := on.orthogonal() * wide * 0.5
			a -= on * wide * 0.3
			z += on * wide * 0.3
			k.quad(Vector3(a.x - s.x, 0.045, a.y - s.y), Vector3(z.x - s.x, 0.045, z.y - s.y), Vector3(z.x + s.x, 0.045, z.y + s.y), Vector3(a.x + s.x, 0.045, a.y + s.y), Vector3.UP, PATH)
	way.call([Vector2(0, 60), Vector2(0, 12)], 5.0)
	way.call([Vector2(0, 21), Vector2(-20, 20), Vector2(-27, 16)], 2.6)
	way.call([Vector2(0, 20), Vector2(22, 17), Vector2(33, 4), Vector2(46, -9), Vector2(56, -6)], 2.6)
	# round between the two walls
	var loop := []
	for i in 29:
		loop.append(Vector2(cos(TAU * i / 28.0) * 58.5, sin(TAU * i / 28.0) * 43.5))
	way.call(loop, 2.4)

# ---------------------------------------------------------------- the heart of it
static func _court(b: CityBuilder) -> void:
	var r := COURT
	b._flat(r.get_center(), r.size * 0.5, 0.05, Color("b98d6e"))
	b._flat(Vector2(0, 5.0), Vector2(2.0, 7.0), 0.07, STONE)
	for q in [[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y)], [r.position, Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y), r.end], [Vector2(r.position.x, r.end.y), Vector2(-4.6, r.end.y)], [Vector2(4.6, r.end.y), r.end]]:
		var c: Vector2 = (q[0] + q[1]) * 0.5
		var long: Vector2 = (q[1] - q[0]).abs()
		var n := maxi(2, roundi((long.x + long.y) / 3.2))
		for i in n: # broken off at different heights
			var p: Vector2 = q[0].lerp(q[1], (i + 0.5) / n)
			var h := 1.5 + 0.9 * absf(sin(i * 2.3 + c.x))
			b.landmark(p, h * 0.5, Vector3(long.x / n + 0.05 if long.x > 0.0 else 0.9, h, long.y / n + 0.05 if long.y > 0.0 else 0.9), D, BRICK.lightened(0.07 * (i % 3)))
			b.landmark(p, h, Vector3(long.x / n * 0.7 if long.x > 0.0 else 1.0, 0.18, long.y / n * 0.7 if long.y > 0.0 else 1.0), D, WORN)
		b.solid.add(c, Vector2.RIGHT, long * 0.5 + Vector2(0.45, 0.45), 2.0)

## The temple gate with its three arches, and behind the yard a hall with swept roofs.
static func _gate(b: CityBuilder) -> void:
	var z := COURT.end.y
	var wall := Color("d9b56c")
	for s: float in [-1.0, 1.0]:
		b.landmark(Vector2(3.6 * s, z), 2.3, Vector3(2.4, 4.6, 1.8), D, wall)
		b.solid.add(Vector2(3.6 * s, z), Vector2.RIGHT, Vector2(1.2, 0.9), 4.6)
		b.landmark(Vector2(3.6 * s, z + 0.95), 1.5, Vector3(1.0, 2.4, 0.08), D, Color("5a2f22"))
		Landmarks._roof(b, Vector2(3.6 * s, z), 4.6, 2.6, 1.0, 3.0, Vector2.RIGHT)
	b.landmark(Vector2(0, z), 4.6, Vector3(5.2, 1.3, 1.6), D, wall)
	Landmarks._curved_roof(b, Vector2(0, z), 5.3, 6.4, 3.2, Vector2.RIGHT)
	b._sign("@CỔ LOA", Vector2(0, z + 0.86), 4.65, 4.0, 0.9, D)
	for s: float in [-1.0, 1.0]: # and stone posts where the lane comes in through the outer wall
		b.landmark(Vector2(5.4 * s, 57.5), 1.9, Vector3(1.0, 3.8, 1.0), D, STONE)
		b.landmark(Vector2(5.4 * s, 57.5), 4.0, Vector3(1.4, 0.3, 1.4), D, BRICK)
		b.solid.add(Vector2(5.4 * s, 57.5), Vector2.RIGHT, Vector2(0.5, 0.5), 3.8)
	b.landmark(Vector2(0, 57.5), 4.7, Vector3(12.0, 1.1, 0.4), D, Color("a83a2a"))
	for s: float in [-1.0, 1.0]:
		b._sign("@THÀNH CỔ LOA", Vector2(0, 57.5 + 0.23 * s), 4.7, 9.0, 0.95, D * s)

static func _temple(b: CityBuilder) -> void:
	var red := Color("8c3426")
	for q in [[-7.0, 17.0, 6.6, 3.0], [-14.6, 13.0, 6.0, 3.6]]: # the hall in front and the sanctuary behind it
		var c := Vector2(0, q[0])
		b.landmark(c, 0.35, Vector3(q[1] + 1.6, 0.7, q[2] + 1.6), D, STONE)
		b.landmark(c, 0.7 + q[3] * 0.5, Vector3(q[1], q[3], q[2]), D, red)
		b.solid.add(c, Vector2.RIGHT, Vector2(q[1] + 1.6, q[2] + 1.6) * 0.5, 0.7 + q[3])
		var n := 6
		for i in n:
			b.landmark(c + Vector2((i - (n - 1) * 0.5) * q[1] / n, q[2] * 0.5 + 0.5), 0.7 + q[3] * 0.5, Vector3(0.36, q[3], 0.36), D, Color("5b2a1e"))
			b.landmark(c + Vector2((i - (n - 1) * 0.5) * q[1] / n, q[2] * 0.5 + 0.06), 0.6 + q[3] * 0.45, Vector3(q[1] / n - 0.6, q[3] * 0.75, 0.1), D, Color("d9a441") if i in [2, 3] else Color("6b3424"), 0.35 if i in [2, 3] else 0.0)
		b._b.swept.add(Transform3D(Basis.from_scale(Vector3(q[1] + 3.4, q[2] * 0.52, q[2] + 3.6) / Gardens.SWEPT), Vector3(c.x, 0.7 + q[3], c.y)), Color.WHITE)
	Landmarks._round(b, "drum", Vector2(0, 0.4), 0.9, Vector3(1.5, 1.6, 1.5), BRONZE) # the incense urn
	b.solid.add(Vector2(0, 0.4), Vector2.RIGHT, Vector2(0.7, 0.7), 1.6)
	for s: float in [-1.0, 1.0]:
		b.landmark(Vector2(9.0 * s, 3.6), 1.4, Vector3(4.6, 2.8, 8.0), D, Color("d9b56c"))
		Landmarks._roof(b, Vector2(11.0 * s - 2.0 * s, 3.6), 2.8, 5.6, 1.5, 9.0, Vector2.DOWN)
		b.solid.add(Vector2(9.0 * s, 3.6), Vector2.RIGHT, Vector2(2.3, 4.0), 2.8)

## Giếng Ngọc, where the story of the magic crossbow ends: a round basin with a well in it.
static func _well(b: CityBuilder, c: Vector2) -> void:
	Landmarks._round(b, "drum", c, 0.2, Vector3(12.6, 0.8, 12.6), STONE)
	Landmarks._round(b, "drum", c, 0.3, Vector3(11.4, 0.7, 11.4), Color("3f7a70"), 0.05)
	Landmarks._round(b, "drum", c, 0.6, Vector3(3.0, 0.9, 3.0), BRICK)
	Landmarks._round(b, "drum", c, 0.7, Vector3(2.2, 0.8, 2.2), Color("2b5a55"))
	b.solid.add(c, Vector2.RIGHT, Vector2(4.6, 4.6), 0.8)
	b.solid.add(c, Vector2(1, 1).normalized(), Vector2(4.6, 4.6), 0.8)

## Cao Lỗ, who made the crossbow, drawing it.
static func _archer(b: CityBuilder, c: Vector2) -> void:
	Landmarks._round(b, "drum", c, 0.5, Vector3(5.0, 1.0, 5.0), STONE)
	b.landmark(c, 1.7, Vector3(2.2, 1.8, 2.2), D, STONE.lightened(0.1))
	b.solid.add(c, Vector2.RIGHT, Vector2(2.2, 2.2), 6.0)
	for s: float in [-0.45, 0.45]:
		b.landmark(c + Vector2(s, 0), 3.4, Vector3(0.5, 1.8, 0.6), D, BRONZE)
	b.landmark(c, 5.0, Vector3(1.3, 1.6, 0.8), D, BRONZE)
	Landmarks._round(b, "dome", c, 6.3, Vector3(0.8, 0.9, 0.8), BRONZE)
	Landmarks._round(b, "cone", c, 6.9, Vector3(0.6, 0.6, 0.6), BRONZE)
	b.landmark(c + Vector2(0, 1.2), 5.2, Vector3(0.25, 0.25, 2.6), D, BRONZE.darkened(0.1))
	b.landmark(c + Vector2(0, 2.1), 5.2, Vector3(3.0, 0.2, 0.25), D, BRONZE.darkened(0.1))

static func _trees(b: CityBuilder) -> void:
	for q in [["banyan", -13.5, 24.5, 1.1], ["banyan", 35.0, -17.0, 0.95], ["kapok", -60.0, 26.0, 1.0], ["kapok", 60.0, 20.0, 1.0], ["bamboo", -56.0, -23.0, 1.0], ["bamboo", -52.0, -29.0, 1.0], ["bamboo", 26.0, -41.0, 1.0], ["bamboo", 31.0, -39.5, 1.0],
		["longan", -28.0, -8.0, 1.0], ["longan", -27.0, -16.0, 0.9], ["jackfruit", 27.0, 9.0, 0.9], ["longan", 26.0, -8.0, 1.0], ["areca", -5.0, 15.5, 1.0], ["areca", 5.0, 15.5, 1.0], ["areca", -5.0, 20.5, 1.0], ["areca", 5.0, 19.0, 1.0]]:
		_grow(b, q[0], Vector2(q[1], q[2]), q[3])
	for i in 26: # on and about the outer wall
		var a := TAU * (i + 0.35) / 26.0
		if _open(WALLS[0], a) < 6.0:
			continue
		var p := _on(WALLS[0], a) * (1.085 if i % 3 else 0.9)
		if absf(p.x) < 76.0 and absf(p.y) < 58.0:
			Landmarks._tree(b, p, 0.75 + 0.35 * absf(sin(i * 1.9)))

static func _grow(b: CityBuilder, kind: String, p: Vector2, size: float) -> void:
	Gardens._grown(b, kind, p, size, 1.2 if kind == "banyan" else 0.35)
