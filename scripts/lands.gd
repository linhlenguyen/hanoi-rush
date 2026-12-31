class_name Lands
## Pieces of land drawn in the map editor: CityData.LANDS holds [kind, [x, y, x, y, ...]].
## A piece ends at roads and lakes, later ones lie over earlier ones, and ordinary
## houses on it make way. Buildings put down by hand stay.

const KINDS := {
	"rice_young": {"name": "Young rice", "color": Color("7fbb42")},
	"rice_ripe": {"name": "Ripe rice", "color": Color("d3b34a")},
	"paddy": {"name": "Flooded paddy", "color": Color("6f7a5c")},
	"garden": {"name": "Vegetables", "color": Color("7c6040")},
	"grass": {"name": "Grass", "color": Color("7f9f4c")},
	"wood": {"name": "Woodland", "color": Color("55783c")},
	"paved": {"name": "Paving", "color": Color("c3bbad")},
	"sand": {"name": "Sand", "color": Color("dcc78f")},
	"dirt": {"name": "Bare earth", "color": Color("9a7f58")},
	"rice": {"name": "Rice, many fields", "color": Color("8f9a45")}, # painted in older maps: cut into fields by itself
}
const CROPS := ["rice_young", "rice_ripe", "paddy"] ## one field each, in the shape it was given
const POINTS := 8                      ## corners of a field put down in the editor
const SIZE := Vector2(48, 32)          ## and how big it starts out
const RIM := 3.4                       ## promenade kept round a lake

static func shape(land: Array) -> PackedVector2Array:
	var p := CityBuilder.points(land[1])
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	return p

## A new field: a rectangle with a corner more in the middle of every side.
static func plot(at: Vector2, turn := 0.0) -> Array:
	var line := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0)]:
		var p := at + (q * SIZE * 0.5).rotated(deg_to_rad(turn))
		line.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
	return line

static func key(land: Array) -> String:
	var s: String = "land " + land[0]
	for v in land[1]:
		s += " %.1f" % float(v)
	return s

## A shape whose sides cross has no inside to speak of.
static func sound(p: PackedVector2Array) -> bool:
	if p.size() < 3 or FarBank.area(p) < 20.0:
		return false
	for i in p.size():
		for j in range(i + 2, p.size()):
			if (j + 1) % p.size() != i and Geometry2D.segment_intersects_segment(p[i], p[i + 1], p[j], p[(j + 1) % p.size()]) != null:
				return false
	return not Geometry2D.triangulate_polygon(p).is_empty()

## Water stands only on flat ground.
static func level(p: PackedVector2Array) -> bool:
	var box := bounds(p)
	return Terrain.h(box.get_center()) < 0.05 and Array(p).all(func(q): return Terrain.h(q) < 0.05)

static func covers(p: Vector2) -> bool:
	return CityData.LANDS.any(func(l): return Geometry2D.is_point_in_polygon(p, CityBuilder.points(l[1])))

## Whether a house, as kept in CityBuilder._houses, stands on it.
static func under(h: Array, p: PackedVector2Array, box: Rect2) -> bool:
	if not box.grow(h[2] + h[3]).has_point(h[0]):
		return false
	var u: Vector2 = h[1] * (h[3] - 0.4)
	var v: Vector2 = h[1].orthogonal() * (h[2] - 0.4)
	return not Geometry2D.intersect_polygons(p, PackedVector2Array([h[0] - u - v, h[0] + u - v, h[0] + u + v, h[0] - u + v])).is_empty()

static func bounds(p: PackedVector2Array) -> Rect2:
	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	return box

## Takes a shape out of some others. Where that would leave a hole they are parted there instead.
static func _carve(parts: Array, t: PackedVector2Array) -> Array:
	var out := []
	var hole := bounds(t)
	for q in parts:
		if not bounds(q).intersects(hole):
			out.append(q)
			continue
		var cut := Geometry2D.clip_polygons(q, t)
		if cut.any(func(r): return Geometry2D.is_polygon_clockwise(r)):
			cut = []
			var mid := hole.get_center()
			for s: float in [-1.0, 1.0]:
				var side := PackedVector2Array([mid + Vector2(0, -3000), mid + Vector2(3000 * s, -3000), mid + Vector2(3000 * s, 3000), mid + Vector2(0, 3000)])
				for r in Geometry2D.intersect_polygons(q, side):
					cut.append_array(Geometry2D.clip_polygons(r, t).filter(func(w): return not Geometry2D.is_polygon_clockwise(w)))
		out.append_array(cut)
	return out

## What is left of a piece between the roads, lakes and later pieces.
static func pieces(graph: RoadGraph, land: Array, later: Array) -> Array:
	var parts: Array = [shape(land)]
	var box := bounds(parts[0])
	var wide := {}
	for e in graph.streets:
		var half: float = e.half + RoadGraph.WALK[e.type]
		for n in [e.a, e.b]:
			wide[n] = maxf(wide.get(n, 0.0), half)
		if box.grow(half).intersects(Rect2(e.pa, Vector2.ZERO).expand(e.pb).grow(0.1)):
			var r := e.right * half
			parts = _carve(parts, PackedVector2Array([e.pa - r, e.pb - r, e.pb + r, e.pa + r]))
	for n in graph.rings:
		wide[n] = RoadGraph.RING + RoadGraph.WALK[1]
	for n in wide:
		if box.grow(wide[n]).has_point(graph.nodes[n]):
			var c := PackedVector2Array()
			for i in 12:
				c.append(graph.nodes[n] + Vector2.from_angle(TAU * i / 12.0) * wide[n] * 1.03)
			parts = _carve(parts, c)
	for l in CityData.LAKES:
		parts = _carve(parts, CityData.lake_shape(l, RIM))
	for l in later:
		parts = _carve(parts, shape(l))
	return parts.filter(func(p): return p.size() > 2 and FarBank.area(p) > 1.0)

## Lays one piece. `city` is the one it goes into, `b` collects what stands on it.
static func lay(b: CityBuilder, city: CityBuilder, at: int) -> void:
	var land: Array = CityData.LANDS[at]
	if not KINDS.has(land[0]) or not sound(shape(land)):
		return
	b.rng.seed = hash(key(land))
	var keep := CollisionGrid.new() # what stays standing on it
	for it in CityData.BUILDINGS:
		if Landmarks.KINDS.has(it.kind):
			var q := Landmarks.plot(it, true)
			keep.add(q[0], q[1], q[2])
	for h in city.lot_houses:
		var x: Array = city._houses[h]
		keep.add(x[0], x[1].orthogonal(), Vector2(x[2], x[3]))
	var k := MeshKit.new()
	var wet := MeshKit.new()
	for p in pieces(b.graph, land, CityData.LANDS.slice(at + 1)):
		if land[0] in CROPS:
			_cover(k, p, Color("7f9f4c"), 0.02)
			if level(p) and FarBank.area(p) > 60.0:
				for r in Geometry2D.offset_polygon(p, -FarBank.BUND): # a bank all round
					FarBank._paddy(b, k, wet, r, land[0])
			else:
				FarBank._grass(b, p)
			continue
		if land[0] == "rice":
			_cover(k, p, Color("7f9f4c"), 0.02)
			var fields := []
			FarBank._simplify(b, p, fields) # large plain fields only; the rest is grass and trees
			for f in fields:
				for part in FarBank._cut(b.rng, f):
					for r in Geometry2D.offset_polygon(part, -FarBank.BUND):
						var plain := FarBank._plain(r)
						if FarBank._is_field(plain) and level(plain):
							b.fields.append(plain)
							FarBank._paddy(b, k, wet, plain)
						else:
							FarBank._grass(b, plain)
			continue
		_cover(k, p, KINDS[land[0]].color, 0.03, MeshKit.PAINT if land[0] == "paved" else MeshKit.PLAIN)
		match land[0]:
			"grass": _scatter(b, p, keep, 16.0, 0.35)
			"wood": _scatter(b, p, keep, 5.2, 0.92)
			"garden": _beds(b, p, keep)
	FarBank._ground_mesh(b, k)
	if land[0] == "rice" or land[0] == "paddy":
		b._water(wet.build(), Vector3.ZERO, Color("6f7a5c"), 1.0)

static func _cover(k: MeshKit, p: PackedVector2Array, col: Color, y: float, tag := MeshKit.PLAIN) -> void:
	var bits: Array = [p]
	var box := bounds(p)
	if Terrain.near(box.position, maxf(box.size.x, box.size.y)): # small pieces follow the slope of the dyke
		bits = []
		for x in range(floori(box.position.x / 6.0), ceili(box.end.x / 6.0)):
			for z in range(floori(box.position.y / 6.0), ceili(box.end.y / 6.0)):
				var o := Vector2(x, z) * 6.0
				var hs := [Vector2.ZERO, Vector2(6, 0), Vector2(0, 6), Vector2(6, 6), Vector2(3, 3)].map(func(c): return Terrain.h(o + c))
				var t := 2.0 if hs.max() - hs.min() > 0.01 else 6.0 # as fine as the slope below it
				for i in roundi(6.0 / t):
					for j in roundi(6.0 / t):
						var c := o + Vector2(i, j) * t
						bits.append_array(Geometry2D.intersect_polygons(p, PackedVector2Array([c, c + Vector2(t, 0), c + Vector2(t, t), c + Vector2(0, t)])))
		y += 0.08
	for f in bits:
		var tris := Geometry2D.triangulate_polygon(f)
		for i in range(0, tris.size(), 3):
			var v := [f[tris[i]], f[tris[i + 1]], f[tris[i + 2]]].map(func(q): return CityBuilder.v3(q, y + Terrain.h(q)))
			k.tri(v[0], v[1], v[2], Vector3.UP, col, tag)

## Trees on a loose grid.
static func _scatter(b: CityBuilder, p: PackedVector2Array, keep: CollisionGrid, gap: float, share: float) -> void:
	var box := bounds(p)
	for x in range(0, ceili(box.size.x / gap) + 1):
		for z in range(0, ceili(box.size.y / gap) + 1):
			var at := box.position + (Vector2(x, z) + Vector2(b.rng.randf(), b.rng.randf()) * 0.8) * gap
			var r := b.rng.randf()
			if r > share or not Geometry2D.is_point_in_polygon(at, p) or keep.overlaps(at, Vector2.RIGHT, Vector2(1.6, 1.6)) or not b._off_road(at, 1.8):
				continue
			r /= share
			if r < 0.55 or gap > 10.0:
				b.plant(at, b.rng.randf_range(0.75, 1.2))
			elif r < 0.7:
				FarBank.tree(b, "longan", at, b.rng.randf_range(0.7, 1.0))
			elif r < 0.85:
				FarBank.tree(b, "jackfruit", at, b.rng.randf_range(0.8, 1.0))
			else:
				FarBank.tree(b, "bamboo", at, b.rng.randf_range(0.7, 1.0))

## Rows of greens along the longest side.
static func _beds(b: CityBuilder, p: PackedVector2Array, keep: CollisionGrid) -> void:
	var long := Vector2.ZERO
	for i in p.size():
		var d := p[(i + 1) % p.size()] - p[i]
		if d.length() > long.length():
			long = d
	var x := long.normalized()
	var y := x.orthogonal()
	var box := bounds(p)
	var far := box.size.length()
	var greens := ["7cb342", "5f8f42", "9ccc52", "4f7d3a", "b5c44f"]
	for i in range(-ceili(far / 1.5), ceili(far / 1.5) + 1):
		var at := box.get_center() + y * i * 1.5
		var col := Color(greens[posmod(i / 4, greens.size())])
		for bit in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([at - x * far, at + x * far]), p):
			var from: Vector2 = bit[0] + x * 0.6
			var l: float = bit[-1].distance_to(bit[0]) - 1.2
			var s := 0.0
			while s < l - 0.8:
				var n := minf(6.0, l - s)
				var c := from + x * (s + n * 0.5)
				if not keep.overlaps(c, x, Vector2(n * 0.5, 0.5)):
					b.block(c, 0.18, Vector3(n - 0.25, 0.32, 0.75), y, col)
				s += n
