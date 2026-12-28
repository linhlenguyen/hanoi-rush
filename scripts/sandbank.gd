class_name Sandbank
## Bãi Giữa: the alluvial land in the middle of the Red River, under Cầu Chương Dương. Nobody
## has built on it but one farmer; the rest is banana groves, bamboo, fruit trees and reeds.
## The same grows on the north bank under Cầu Nhật Tân, see CityData.WOODS.

const SAND := Color("b3946a")
const MUD := Color("8d6c4c")
const GRASS := Color("6d9348")
const SILT := Color("8a6b48")
const WATER := -0.6
const MIX := {                       ## what grows together: [kind, share, ...]
	"banana": ["banana", 0.86, "papaya", 0.14],
	"grove": ["longan", 0.22, "jackfruit", 0.24, "papaya", 0.12, "tree", 0.42],
	"wild": ["tree", 0.4, "kapok", 0.2, "bamboo", 0.3, "banana", 0.1],
	"bamboo": ["bamboo", 0.75, "banana", 0.15, "tree", 0.1],
}

static var _shape := PackedVector2Array()
static var plants := []              ## [kind, spot] of everything planted on it

## Its shore, rounded, `grow` metres further out.
static func shape(grow := 0.0) -> PackedVector2Array:
	if _shape.is_empty():
		var p := CityBuilder.points(CityData.SANDBANK)
		var k := p.size()
		for i in k:
			for j in 5:
				_shape.append(p[i].cubic_interpolate(p[(i + 1) % k], p[(i + k - 1) % k], p[(i + 2) % k], j / 5.0))
	if grow == 0.0:
		return _shape
	var best := PackedVector2Array()
	for q in Geometry2D.offset_polygon(_shape, grow, Geometry2D.JOIN_ROUND):
		if best.is_empty() or FarBank.area(q) > FarBank.area(best):
			best = q
	return best

static func build(b: CityBuilder) -> void:
	b._reseed("sandbank")
	plants.clear()
	var rng := b.rng
	var k := MeshKit.new()
	_ground(k)
	var inner := shape(-3.5)
	var beds := _beds(b, k, inner)
	_grow(b, inner, 26, func(p): return not beds.any(func(r): return r.grow(1.6).has_point(p)))
	_rim(b, shape(-1.4), true)
	for q in CityData.SANDBANK_BOATS:
		b._b.sampan.add(Transform3D(Basis(Vector3.UP, q[2]), b.v3(Vector2(q[0], q[1]), WATER)), Color.WHITE)
	FarBank._ground_mesh(b, k)
	grown.clear()
	var first := plants.size()
	for i in CityData.WOODS.size():
		var p := CityBuilder.points(CityData.WOODS[i])
		_grow(b, p, 14, func(q): return _wild(b, q))
	var bank := CityData.shoreline(CityData.FAR_NORTH)
	var edge := PackedVector2Array()
	for q in bank:
		if q.x < 146.0 and q.x > -184.0:
			edge.append(q - Vector2(0, 2.4))
	_rim(b, edge, false)
	grown = plants.slice(first)
	plants.resize(first)

static var grown := []               ## those of them on the north bank

static func in_woods(p: Vector2, margin := 0.0) -> bool:
	if not _woods.has(margin):
		_woods[margin] = []
		for w in CityData.WOODS:
			_woods[margin].append_array(Geometry2D.offset_polygon(CityBuilder.points(w), margin) if margin != 0.0 else [CityBuilder.points(w)])
	return _woods[margin].any(func(w): return Geometry2D.is_point_in_polygon(p, w))

static var _woods := {}

## Free ground on the north bank: off the roads, the gardens and the railway.
static func _wild(b: CityBuilder, p: Vector2) -> bool:
	return FarBank.dry(p, 3.0) and Train.near_any(p) > 6.5 and not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(1.7, 1.7)) and not b.solid.overlaps(p, Vector2.RIGHT, Vector2(1.0, 1.0))

## Fills a piece of land with clumps of one sort or another.
static func _grow(b: CityBuilder, inner: PackedVector2Array, count: int, free: Callable) -> void:
	var rng := b.rng
	var box := Lands.bounds(inner)
	var clumps := []
	for i in count:
		clumps.append([Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y)), ["banana", "wild", "grove", "banana", "bamboo"][i % 5]])
	var step := 3.3
	var y := box.position.y
	while y < box.end.y:
		var x := box.position.x
		while x < box.end.x:
			var p := Vector2(x, y) + Vector2(rng.randf_range(-1.3, 1.3), rng.randf_range(-1.3, 1.3))
			x += step
			if not Geometry2D.is_point_in_polygon(p, inner) or not free.call(p):
				continue
			if _under_bridge(b, p, 9.5): # nothing tall there
				if rng.randf() < 0.4:
					_reed(b, p)
				continue
			var near: Array = clumps[0]
			for c in clumps:
				if c[0].distance_squared_to(p) < near[0].distance_squared_to(p):
					near = c
			var kind := b._draw_from(MIX[near[1]])
			if kind == "banana":
				plants.append([kind, p])
				b._b.banana.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.35)), b.v3(p)), Color.WHITE)
			elif rng.randf() < 0.62: # these spread wider
				plants.append([kind, p])
				if kind == "tree":
					b.plant(p, rng.randf_range(0.8, 1.3))
				else:
					FarBank.tree(b, kind, p, rng.randf_range(0.75, 1.1))
		y += step
## Reeds along the water.
static func _rim(b: CityBuilder, rim: PackedVector2Array, closed: bool) -> void:
	var rng := b.rng
	for i in rim.size() - int(not closed):
		var a := rim[i]
		var z := rim[(i + 1) % rim.size()]
		for j in maxi(1, int(a.distance_to(z) / 2.2)):
			var p := a.lerp(z, rng.randf()) + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
			if rng.randf() < 0.6 and (closed or Train.near_any(p) > 6.0):
				_reed(b, p)

static func _under_bridge(b: CityBuilder, p: Vector2, room: float) -> bool:
	return b.graph.decks.any(func(e): return e.bridge and Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < room)

static func _reed(b: CityBuilder, p: Vector2) -> void:
	plants.append(["reeds", p])
	b._b.reeds.add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * b.rng.randf_range(0.8, 1.3)), b.v3(p, -0.05)), Color.WHITE)

## Grass on top, a beach of pale sand round it, and wet mud down into the river.
static func _ground(k: MeshKit) -> void:
	var p := shape()
	var tri := Geometry2D.triangulate_polygon(p)
	for i in range(0, tri.size(), 3):
		k.tri(CityBuilder.v3(p[tri[i]]), CityBuilder.v3(p[tri[i + 1]]), CityBuilder.v3(p[tri[i + 2]]), Vector3.UP, GRASS)
	var n := p.size()
	var outs := PackedVector2Array()
	var side := 1.0 if Geometry2D.is_point_in_polygon(p[0] - (p[1] - p[n - 1]).normalized().orthogonal() * 0.5, p) else -1.0
	for i in n:
		outs.append((p[(i + 1) % n] - p[(i + n - 1) % n]).normalized().orthogonal() * side)
	for i in n:
		var j := (i + 1) % n
		var w0 := 3.2 + 1.6 * sin(i * 0.7) # wider in places
		var w1 := 3.2 + 1.6 * sin((j if j > 0 else n) * 0.7) if j > 0 else 3.2
		if i == 0:
			w0 = 3.2
		k.quad(CityBuilder.v3(p[i]), CityBuilder.v3(p[j]), CityBuilder.v3(p[j] + outs[j] * w1, -0.45), CityBuilder.v3(p[i] + outs[i] * w0, -0.45), Vector3.UP, SAND)
		k.quad(CityBuilder.v3(p[i] + outs[i] * w0, -0.45), CityBuilder.v3(p[j] + outs[j] * w1, -0.45), CityBuilder.v3(p[j] + outs[j] * (w1 + 2.0), -1.0), CityBuilder.v3(p[i] + outs[i] * (w0 + 2.0), -1.0), Vector3.UP, MUD)

## Two vegetable gardens on the silt, with the farmer's hut beside one.
static func _beds(b: CityBuilder, k: MeshKit, inner: PackedVector2Array) -> Array:
	var out := []
	for q in CityData.SANDBANK_BEDS:
		var r := Rect2(q[0], q[1], q[2], q[3])
		out.append(r)
		k.quad(b.v3(r.position, 0.03), b.v3(Vector2(r.end.x, r.position.y), 0.03), b.v3(r.end, 0.03), b.v3(Vector2(r.position.x, r.end.y), 0.03), Vector3.UP, SILT)
		var rows := int(r.size.y / 1.5)
		for i in rows:
			var z := r.position.y + (i + 0.5) * r.size.y / rows
			b.block(Vector2(r.get_center().x, z), 0.22, Vector3(r.size.x - 0.8, 0.44, 0.7), Vector2.DOWN, [Color("5f8f3a"), Color("7fa845"), Color("4d7a38")][i % 3])
	if out.size() > 0:
		var hut: Vector2 = out[0].position + Vector2(-3.4, out[0].size.y * 0.5)
		out.append(Rect2(hut - Vector2(2.6, 2.2), Vector2(5.2, 4.4)))
		b.block(hut, 1.1, Vector3(4.0, 2.2, 3.2), Vector2.RIGHT, Color("a88a5a"))
		b.block(hut + Vector2(1.62, 0), 0.95, Vector3(1.0, 1.9, 0.08), Vector2.RIGHT, Color("4a3a28"))
		b._b.gable.add(Transform3D(b.facing(Vector2.RIGHT).scaled_local(Vector3(4.8, 1.5, 4.2)), b.v3(hut, 2.2)), Color("8a7048"))
	return out
