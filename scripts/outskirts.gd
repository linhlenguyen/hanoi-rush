class_name Outskirts
## What lies round the playable map, so that it never ends in nothing: roads out of town that
## are closed, suburbs to the west and south, and countryside across the river.
## All scenery: nothing is delivered there, and only the part inside CityData.WORLD can be
## ridden, up to the bamboo fence along its edge.

## Ways out: [x, y of a junction, x, y of the direction, road type, where it leads].
## A road that goes on from there has none: three of these are for maps where somebody has changed them.
const EXITS := [
	[-626, -60, -1, 0, 2, "SƠN TÂY"], [-600, 318, -1, 0, 2, "HÒA LẠC"], [-622, 130, -1, 0.1, 1, "HÀ ĐÔNG"],
	[-622, -250, -1, 0.05, 2, "THĂNG LONG"], [-612, 440, -1, 0, 1, "MỸ ĐÌNH"],
	[-330, 556, -0.05, 1, 2, "HÀ ĐÔNG"], [-125, 560, 0.1, 1, 2, "NINH BÌNH"], [-460, 558, 0, 1, 1, "KHƯƠNG ĐÌNH"],
	[75, 561, 0, 1, 1, "TRƯƠNG ĐỊNH"], [170, 560, 0, 1, 1, "TAM TRINH"],
	[-2, -862, 0.1, -1, 1, "THÁI NGUYÊN"], [139, -862, 0.2, -1, 0, "SÓC SƠN"], [332, -862, -0.05, -1, 0, "CỔ LOA"],
	[-4, -1182, 0, -1, 1, "THÁI NGUYÊN"], [148, -1182, 0.05, -1, 0, "SÓC SƠN"], [336, -1182, 0.05, -1, 0, "PHÙ LỖ"], [785, -962, 1, 0.1, 1, "YÊN VIÊN"], [-650, -1050, -1, 0, 1, "MÊ LINH"],
	[785, -16, 1, 0, 1, "HẢI PHÒNG"], [740, -474, 1, 0, 1, "BẮC NINH"], [569, 590, 0.27, 1, 1, "HƯNG YÊN"], [785, -290, 1, 0, 2, "SÀI ĐỒNG"], [772, 560, 1, 0, 1, "HẢI DƯƠNG"],
]
const REACH := 130.0
const BLOCK := Vector2(58, 41)
const GREENS := ["6fae3a", "7fbb42", "5d9c38", "a9b545", "d3b34a", "c9a63e"]

## The far side of the river north of the city. Everything beyond is countryside.
static func north(x: float) -> float:
	var p := CityData.shoreline(CityData.FAR_NORTH)
	for i in range(p.size() - 2, -1, -1):
		if x <= p[i].x and x >= p[i + 1].x:
			return lerpf(p[i].y, p[i + 1].y, (x - p[i].x) / (p[i + 1].x - p[i].x))
	return -960.0

## The city's bank of the river.
static func south(x: float) -> float:
	var r := CityData.RIVER
	for i in range(0, r.size() - 2, 2):
		if x <= r[i] and x >= r[i + 2]:
			return lerpf(r[i + 1], r[i + 3], (x - r[i]) / (r[i + 2] - r[i]))
	return -650.0 - (-760.0 - x) * 0.1

# ---------------------------------------------------------------- closed roads
class Exit:
	var at: Vector2                    ## the barrier
	var dir: Vector2
	var half: float
	var walk: float
	var start: float                   ## metres from the junction to the edge of the road it leaves
	var from: Vector2
	var to: String

## Finds which ways out this map has room for, and keeps their ground free.
static func reserve(b: CityBuilder) -> void:
	for x in EXITS:
		var n := -1
		for i in b.graph.nodes.size():
			if b.graph.nodes[i].distance_to(Vector2(x[0], x[1])) < 12.0:
				n = i
		if n < 0 or b.graph.feet.has(n):
			continue
		var e := Exit.new()
		e.from = b.graph.nodes[n]
		e.dir = Vector2(x[2], x[3]).normalized()
		e.half = RoadGraph.HALF[x[4]]
		e.walk = RoadGraph.WALK[x[4]]
		e.to = x[5]
		var clash := false
		var edge := 0.0
		for ei in b.graph.node_edges[n]:
			var r := b.graph.edges[ei]
			clash = clash or (r.dir if r.a == n else -r.dir).dot(e.dir) > 0.72
			edge = maxf(edge, r.half + RoadGraph.WALK[r.type])
			e.start = maxf(e.start, r.half - 0.2) if b.graph.node_edges[n].size() > 1 else -0.5
		e.at = e.from + e.dir * (edge + 1.0)
		var mid := e.from + e.dir * (edge + REACH) * 0.5
		var lot := CityData.BUILDINGS.any(func(it):
			if not Landmarks.KINDS.has(it.kind):
				return false
			var q := Landmarks.plot(it, true)
			var d: Vector2 = q[0] - e.from
			return d.dot(e.dir) > 0.0 and d.dot(e.dir) < REACH and absf(d.dot(e.dir.orthogonal())) < e.half + maxf(q[2].x, q[2].y))
		for i in 14:
			lot = lot or Airport.holds(e.from + e.dir * i * 10.0, e.half + e.walk)
		if clash or lot:
			continue
		b.exits.append(e)
		b._reserved.add(mid + e.dir * edge * 0.5, e.dir, Vector2((REACH) * 0.5, e.half + e.walk))

## Whether p lies in the mouth of a closed road, where the pavement stays bare.
static func mouth(b: CityBuilder, p: Vector2, margin: float) -> bool:
	for e: Exit in b.exits:
		var d := p - e.from
		if d.dot(e.dir) > 0.0 and d.dot(e.dir) < 40.0 and absf(d.dot(e.dir.orthogonal())) < e.half + margin:
			return true
	return false

static func roads(b: CityBuilder, k: MeshKit) -> void:
	for e: Exit in b.exits:
		var far := (e.at - e.from).length() + REACH
		var y := e.dir.orthogonal()
		var slab := func(w0: float, w1: float, s0: float, s1: float, h: float, col: Color, tag := MeshKit.PLAIN) -> void:
			k.quad(b.v3(e.from + e.dir * s0 + y * w0, h), b.v3(e.from + e.dir * s1 + y * w0, h), b.v3(e.from + e.dir * s1 + y * w1, h), b.v3(e.from + e.dir * s0 + y * w1, h), Vector3.UP, col, tag)
		var gate := (e.at - e.from).length()
		if e.from.x < -580.0: # over the Tô Lịch creek
			for s: float in [-1.0, 1.0]:
				b.block(e.from + e.dir * 19.0 + y * s * (e.half + 0.5), 0.4, Vector3(0.4, 0.8, 15.0), e.dir, Color("c9c4b8"))
			slab.call(-e.half - 0.3, e.half + 0.3, gate - 1.0, 27.0, 0.05, Color("c9c2b2"))
			slab.call(-e.half, e.half, gate - 1.0, 27.0, 0.06, Color("55575c") if e.half < 6.0 else Color("4c4e54"))
		if CityData.across(e.from):
			slab.call(-e.half - e.walk, e.half + e.walk, gate - 2.0, far, 0.01, Color("a39a8c"), MeshKit.PAINT)
		slab.call(-e.half - 0.3, e.half + 0.3, e.start, far, 0.0125, Color("c9c2b2"))
		slab.call(-e.half, e.half, e.start, far, 0.0215, Color("55575c") if e.half < 6.0 else Color("4c4e54"))
		var s := gate + 6.0
		while s < far - 3.0:
			slab.call(-0.1, 0.1, s, s + 2.2, 0.05, Color("d9d6c8"))
			s += 6.0

## Concrete, striped boards, a sign, and the works behind it.
static func barriers(b: CityBuilder) -> void:
	for i in b.exits.size():
		var e: Exit = b.exits[i]
		var y := e.dir.orthogonal()
		var wide: float = e.half + e.walk
		b.solid.add(e.at, y, Vector2(wide, 0.6), 1.3)
		var n := ceili(wide * 2.0 / 2.1)
		for j in n: # a row of concrete blocks, wall to wall
			var p := e.at + y * ((j + 0.5) / n * 2.0 - 1.0) * wide
			b.block(p, 0.28, Vector3(1.95, 0.56, 0.75), e.dir, Color("bdb8ac"))
			b.block(p, 0.7, Vector3(1.95, 0.4, 0.34), e.dir, Color("d8432e") if j % 2 else Color("f2efe4"), 0.25)
		for s: float in [-1.0, 1.0]:
			b.block(e.at + y * s * e.half * 0.5 + e.dir * 0.7, 1.35, Vector3(0.12, 2.7, 0.12), e.dir, Color("9aa0a6"))
		b._sign("!ĐƯỜNG CẤM", e.at + e.dir * 0.6, 2.35, minf(5.2, e.half * 1.0), 0.95, -e.dir)
		b._sign("#" + e.to, e.at + y * (wide - 1.6) + e.dir * 0.6, 3.6, 3.0, 0.6, -e.dir)
		b.block(e.at + y * (wide - 1.6) + e.dir * 0.7, 1.8, Vector3(0.12, 3.6, 0.12), e.dir, Color("9aa0a6"))
		var mud := Color("7d6446")
		for j in 5: # dug up: heaps, pipes and a digger
			var p := e.at + e.dir * (6.0 + j * 3.4) + y * (e.half - 1.6) * (1.0 if j % 2 else -1.0)
			b.put("cone", p, 0.7, Vector3(2.2, 1.4, 2.2), e.dir, Color(mud.r, mud.g, mud.b, 0))
		for j in 3:
			b.block(e.at + e.dir * 9.0 + y * (j * 0.75 - 0.7), 0.35, Vector3(0.62, 0.62, 5.0), e.dir, Color("9a9a94"))
		var d := e.at + e.dir * 18.0
		var yellow := Color("e8a72c")
		b.block(d, 0.45, Vector3(2.6, 0.8, 3.4), e.dir, Color("33353a"))
		b.block(d, 1.6, Vector3(2.3, 1.5, 2.8), e.dir.rotated(0.4), yellow)
		b.block(d + y * 0.6, 2.7, Vector3(1.0, 1.0, 1.2), e.dir.rotated(0.4), Color("5f7f8f"))
		b._b.cube.add(Transform3D(Basis.looking_at(Vector3(-e.dir.x, 0.75, -e.dir.y)).scaled_local(Vector3(0.4, 0.5, 4.4)), b.v3(d - e.dir * 2.4, 3.3)), Color(yellow.r, yellow.g, yellow.b, 0))
		b._b.cube.add(Transform3D(Basis.looking_at(Vector3(-e.dir.x, -1.3, -e.dir.y)).scaled_local(Vector3(0.35, 0.4, 3.2)), b.v3(d - e.dir * 5.0, 3.6)), Color(yellow.r, yellow.g, yellow.b, 0))

# ---------------------------------------------------------------- suburbs
static func suburbs(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var limits := CityBuilder.points(CityData.LIMITS)
	for gx in range(-21, 5):
		for gz in range(-19, 24):
			var o := Vector2(gx, gz) * BLOCK
			var c := o + BLOCK * 0.5
			if c.x > 262.0 or c.y < south(c.x) + 30.0 or c.y > 938.0:
				continue
			var out := INF # how far from the city proper
			for i in limits.size():
				out = minf(out, Geometry2D.get_closest_point_to_segment(c, limits[i], limits[(i + 1) % limits.size()]).distance_to(c))
			if Geometry2D.is_point_in_polygon(c, limits) and out > 45.0:
				continue
			b._reseed("suburb", c)
			_suburb(b, k, o, out)
	FarBank._ground_mesh(b, k)

static func _free(b: CityBuilder, c: Vector2, half: Vector2) -> bool:
	var r := half.length()
	return c.x + half.x < 274.0 and c.y - r > south(c.x) + 9.0 and not b._inside(c) and Train.near_any(c) > r + 4.0 and not b._reserved.overlaps(c, Vector2.RIGHT, half + Vector2(0.4, 0.4))

static func _suburb(b: CityBuilder, k: MeshKit, o: Vector2, out: float) -> void:
	var rng := b.rng
	var inner := Rect2(o + Vector2(3.5, 3.5), BLOCK - Vector2(7, 7))
	var far := clampf((out - 90.0) / 250.0, 0.0, 1.0)
	var r := rng.randf()
	var open := inner.get_center()
	if r < 0.05 + far * 0.35 and _free(b, open, inner.size * 0.5): # a park, or a field not built over yet
		var col := Color("6f9348") if rng.randf() < 0.6 else Color(GREENS[rng.randi() % GREENS.size()])
		k.quad(b.v3(inner.position, 0.02), b.v3(Vector2(inner.end.x, inner.position.y), 0.02), b.v3(inner.end, 0.02), b.v3(Vector2(inner.position.x, inner.end.y), 0.02), Vector3.UP, col)
		for i in 7:
			b.put("tree", inner.position + Vector2(rng.randf(), rng.randf()) * inner.size, 0.0, Vector3.ONE * rng.randf_range(0.8, 1.3), Vector2.DOWN, b._pick(CityBuilder.LEAF))
		return
	if r > 0.93 - far * 0.1: # tower blocks
		for s: float in [-1.0, 1.0]:
			var c := open + Vector2(14.0 * s, rng.randf_range(-6, 6))
			_house(b, c, Vector2(8.5, 7.0), rng.randi_range(9, 16), Color(CityBuilder.TOWER_COLORS[rng.randi() % 4]), out, 0.0)
		return
	if r > 0.8 - far * 0.25 and far > 0.15: # workshops under tin
		for s: float in [-1.0, 1.0]:
			_house(b, open + Vector2(12.6 * s, 0), Vector2(11.6, 15.0), 2, Color("b9b4a6"), out, 2.6)
		return
	var step := lerpf(5.2, 10.0, far)
	for row in 2:
		var x := inner.position.x
		while x < inner.end.x - 3.5:
			var w := minf(rng.randf_range(0.8, 1.35) * step, inner.end.x - x)
			var d := rng.randf_range(12.0, 16.5)
			var y := inner.position.y + d * 0.5 if row == 0 else inner.end.y - d * 0.5
			if rng.randf() < 0.95:
				var floors := rng.randi_range(2, 6) if far < 0.4 else rng.randi_range(1, 4)
				_house(b, Vector2(x + w * 0.5, y), Vector2(w * 0.5 - 0.05, d * 0.5), floors, b._pick(CityBuilder.TUBE_COLORS), out, 1.7 if rng.randf() < 0.45 else 0.0)
			x += w

static func _house(b: CityBuilder, c: Vector2, half: Vector2, floors: int, col: Color, out: float, roof: float) -> void:
	if not _free(b, c, half):
		return
	var tall := floors * 3.3
	if out < 70.0: # close enough to stand in the way of the camera
		b._claim(c, Vector2.DOWN, half.x * 2, half.y * 2, tall)
		b.solid.add(c, Vector2.RIGHT, half, tall)
	b.put("house", c, tall * 0.5, Vector3(half.x * 2, tall, half.y * 2), Vector2.DOWN, Color(col.r, col.g, col.b, b.rng.randf_range(0.05, 0.95)))
	if roof > 0.0:
		var t := b._pick(CityBuilder.TIN if b.rng.randf() < 0.5 else FarBank.TILE)
		b._b.gable.add(Transform3D(Basis.IDENTITY.scaled(Vector3(half.x * 2.08, roof, half.y * 2.08)), b.v3(c, tall)), Color(t.r, t.g, t.b, 0))
	else:
		b.put("far", c - Vector2(0, half.y * 0.3), tall + 1.1, Vector3(half.x * 1.1, 2.2, half.y * 0.8), Vector2.DOWN, Color(col.r * 0.9, col.g * 0.9, col.b * 0.9, 0))
	CityBuilder.Batch.owner = -1

# ---------------------------------------------------------------- countryside
static func _corner(i: int, j: int) -> Vector2:
	var h := hash(Vector2i(i, j))
	return Vector2(i, j) * 74.0 + Vector2(h % 1000, (h / 1000) % 1000) * 0.030 - Vector2(15, 15)

static func _country_at(p: Vector2) -> bool:
	if p.x < 262.0 and p.y > 0.0:
		return p.y > 968.0 or p.x < -1258.0
	if p.y < -1660.0 or p.x > 1400.0 or p.y > 1050.0 or Airport.holds(p, 8.0) or FarBank.SOWN.has_point(p) or TamDao.on and p.x > -905.0 and p.x < 1045.0 and p.y < (FarBank.SOWN.position.y if p.x > -676.0 and p.x < 818.0 else TamDao.FOOT + 2.0) or not FarBank.dry(p, 10.0):
		return false
	return p.y < -480.0 or Geometry2D.is_point_in_polygon(p, CityData.far_lands()[1]) or p.x > 928.0 or p.y > CityData.WORLD.end.y - 4.0

static func country(b: CityBuilder) -> void:
	var k := MeshKit.new()
	for i in 60: # along the city's own bank, further down
		var z := b.rng.randf_range(590, 1040)
		var p := Vector2(b.rng.randf_range(281, 336), z)
		if Geometry2D.is_point_in_polygon(p + Vector2(5, 0), CityData.far_lands()[2]):
			b.put("tree", p, 0.0, Vector3.ONE * b.rng.randf_range(0.8, 1.4), Vector2.DOWN, b._pick(CityBuilder.LEAF))
	for i in range(-25, 20):
		for j in range(-23, 21):
			var p := [_corner(i, j), _corner(i + 1, j), _corner(i + 1, j + 1), _corner(i, j + 1)]
			var c: Vector2 = (p[0] + p[2]) * 0.5
			if not p.all(_country_at) or CityData.WOODS.any(func(w): return not Geometry2D.intersect_polygons(PackedVector2Array(p), CityBuilder.points(w)).is_empty()) or absf(c.x + 82.0) < 50.0 and c.y < -700.0 or absf(c.y - Train.EAST[-1].y) < 50.0:
				continue
			if b.exits.any(func(e): return Geometry2D.get_closest_point_to_segment(c, e.from, e.from + e.dir * REACH).distance_to(c) < 50.0):
				continue
			b._reseed("country", c)
			if b.rng.randf() < 0.2:
				_hamlet(b, c)
				continue
			for f in Geometry2D.offset_polygon(PackedVector2Array(p), -1.3, Geometry2D.JOIN_MITER):
				var col := Color(GREENS[(absi(hash(Vector2i(i / 2, j / 2))) + b.rng.randi() % 2) % GREENS.size()])
				var t := Geometry2D.triangulate_polygon(f)
				for m in range(0, t.size(), 3):
					k.tri(b.v3(f[t[m]], 0.03), b.v3(f[t[m + 1]], 0.03), b.v3(f[t[m + 2]], 0.03), Vector3.UP, col.darkened(0.12))
			if b.rng.randf() < 0.3:
				for m in 5:
					_tree(b, p[0].lerp(p[1], (m + 0.5) / 5.0), b.rng.randf_range(0.8, 1.3))
	FarBank._ground_mesh(b, k)

static func _tree(b: CityBuilder, p: Vector2, size: float) -> void:
	b.put("tree", p, 0.0, Vector3.ONE * size, Vector2.DOWN, b._pick(CityBuilder.LEAF))
	if CityData.WORLD.has_point(p):
		b.solid.add(p, Vector2.RIGHT, Vector2(0.25, 0.25), 2.0)

const RAIL := 6.0                  ## metres between the posts of the border fence
## A bamboo fence where the open country ends, so that you see what stops you.
static func border(b: CityBuilder) -> void:
	var bank := CityBuilder.points(CityData.RIVER)
	for i in bank.size() - 1: # and a kerb along the river north of the city
		var on := (bank[i + 1] - bank[i]).normalized()
		var n := ceili(bank[i].distance_to(bank[i + 1]) / 5.0)
		var long := bank[i].distance_to(bank[i + 1]) / n
		for j in n:
			var p := bank[i] + on * (j + 0.5) * long + Vector2(0, 1.2)
			if b.graph.decks.any(func(e): return e.bridge and Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < e.half + 0.6 + long * 0.5) or Train.near_any(p) < 5.0:
				continue
			b.solid.add(p, on, Vector2(long * 0.5 + 0.1, 0.3), 0.6)
			b.block(p, 0.25, Vector3(long + 0.1, 0.5, 0.5), on.orthogonal(), Color("b5ad9d"))
	var w := CityData.CITY
	if TamDao.on: # as far as the foot of the mountains
		w = Rect2(w.position.x, TamDao.FOOT, w.size.x, w.end.y - TamDao.FOOT)
	var c := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
	for i in 4:
		var a: Vector2 = c[i]
		var z: Vector2 = c[(i + 1) % 4]
		var dir := (z - a).normalized()
		for j in int(a.distance_to(z) / RAIL):
			var p := a + dir * (j + 0.5) * RAIL
			if not CityData.across(p) or not FarBank.dry(p, 1.0) or Airport.holds(p, 3.0) or Train.near_any(p) < 6.0:
				continue
			if not b._off_road(p, 4.0) or b.exits.any(func(e): return Geometry2D.get_closest_point_to_segment(p, e.from, e.from + e.dir * REACH).distance_to(p) < e.half + 3.5):
				continue
			b.solid.add(p, dir, Vector2(RAIL * 0.5, 0.15), 1.1)
			b.block(p, 0.55, Vector3(0.14, 1.1, 0.14), dir.orthogonal(), Color("a68f58"))
			for y: float in [0.45, 0.9]:
				b.block(p, y, Vector3(RAIL, 0.08, 0.08), dir.orthogonal(), Color("b89f63"))

static func _hamlet(b: CityBuilder, c: Vector2) -> void:
	for i in 9:
		var p := c + Vector2(i % 3 - 1, i / 3 - 1) * 17.0 + Vector2(b.rng.randf_range(-3, 3), b.rng.randf_range(-3, 3))
		if i % 2 or b.rng.randf() < 0.5:
			_tree(b, p, b.rng.randf_range(0.9, 1.5))
			continue
		var out := Vector2.DOWN.rotated(b.rng.randf_range(-0.3, 0.3))
		var lime := b._pick(FarBank.LIME)
		var t := b._pick(FarBank.TILE)
		if CityData.WORLD.grow(8.0).has_point(p):
			b.solid.add(p, out.orthogonal(), Vector2(3.0, 5.0), 4.5)
		b.landmark(p, 1.7, Vector3(6.0, 3.4, 10.0), out, lime)
		b._b.gable.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(6.8, 2.2, 10.8)), b.v3(p, 3.4)), Color(t.r, t.g, t.b, 0))
