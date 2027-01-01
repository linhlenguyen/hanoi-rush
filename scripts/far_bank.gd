class_name FarBank
## Across the Red River: villages of low houses in big gardens along crooked lanes,
## and rice fields in between. The roads and bridges are in CityData; this fills in the rest.

const DISTRICT := 8
const NORTH := Rect2(-40, -880, 840, 420) ## the land round the airport that can be ridden, looked over in squares
const BLOCK := 210.0               ## open land is looked for in squares this big, see _fit
const FIELD_SIZE := [900.0, 2600.0] ## square metres
const FIELD_LEAST := 650.0          ## anything smaller, or narrower than this in metres, stays grass
const FIELD_WIDTH := 17.0
const NECK := 6.0                  ## land narrower than twice this is not worth looking at
const CORNERS := 5                  ## no field has more
const TREES := ["areca", "bamboo", "jackfruit", "longan", "kapok", "banyan", "papaya"]
const TRUNK := {"areca": 0.18, "bamboo": 0.8, "jackfruit": 0.3, "longan": 0.35, "kapok": 0.6, "banyan": 1.4, "papaya": 0.18}
const LATERITE := ["a5583a", "93492f", "b0654a", "9c5a40"]
const SOWN := Rect2(-676, -1238, 1494, 780) ## all of it, with the land up to the edge of the map
const GATES := [["Ngõ Vân Trì", "LÀNG VÂN TRÌ"], ["Ngõ Nam Hồng", "LÀNG NAM HỒNG"], ["Ngõ Kim Chung", "LÀNG KIM CHUNG"], ["Ngõ Đại Mạch", "LÀNG ĐẠI MẠCH"], ["Đường Uy Nỗ", "LÀNG UY NỖ"], ["Ngõ Xuân Canh", "LÀNG XUÂN CANH"], ["Đường Đông Hội", "LÀNG ĐÔNG HỘI"], ["Ngõ Đình", "LÀNG NGỌC THỤY"], ["Xóm Lò Gốm", "LÀNG BÁT TRÀNG"], ["Ngõ Gốm Sứ", "LÀNG GIANG CAO"],
	["Ngõ Cự Khối", "LÀNG CỰ KHỐI"]]
const TILE := ["a8513a", "9c4732", "b5603f", "8d4a3a", "7c4a3e"]
const LIME := ["e8d9a8", "d9c48e", "e6dcc4", "cfd8c0", "d8b48a", "c9cfc4"]
const RICE := ["7fbb42", "6fae3a", "5d9c38", "a9b545", "d3b34a", "c9a63e"] ## from young to ripe
const WET := Color("8fb0b4")
const GROWN := [0.55, 0.78, 0.98, 1.2, 1.42, 1.55] ## and how tall each of them stands, times Grove.RICE_TALL
const SEEDLINGS := 0.45            ## the light green shoots in a flooded paddy
const ROW := 0.28                  ## metres between rows of rice; WET_ROW in flooded paddies, where the water shows
const WET_ROW := 0.42
const BUND := 1.1                  ## metres from the middle of the bank between two fields to the rice: it is ridden like a path
const TRODDEN := Color("a48a5c")
const ROW_PIECE := 14.0            ## a row longer than this is made of several planes end to end
const BRICK := Color("a5654a")

static func here(e: RoadGraph.Edge) -> bool:
	return not e.deck and CityData.across(e.pa) and CityData.across(e.pb)

static func lane(e: RoadGraph.Edge) -> bool:
	return e.type == CityData.ALLEY and here(e)

## Where the land begins, going east.
static func shore(z: float) -> float:
	var p := CityData.shoreline(CityData.FAR)
	var best := INF
	for i in p.size() - 1:
		if (p[i].y <= z) != (p[i + 1].y <= z):
			best = minf(best, lerpf(p[i].x, p[i + 1].x, (z - p[i].y) / (p[i + 1].y - p[i].y)))
	return best if best < INF else 497.0

static var _dry := {}
## Whether p is on land across the river, at least so many metres from the water.
static func dry(p: Vector2, margin := 0.0) -> bool:
	if not _dry.has(margin):
		_dry[margin] = []
		for l in CityData.far_lands().slice(0, 2):
			_dry[margin].append_array(Geometry2D.offset_polygon(l, -margin) if margin > 0.0 else [l])
	return _dry[margin].any(func(l): return Geometry2D.is_point_in_polygon(p, l))

static func build(b: CityBuilder) -> void:
	_ground(b)
	_bank(b)
	for spot in SHRINES:
		_shrine(b, Vector2(spot[0], spot[1]))
	_gates(b)
	for e in b.graph.decks:
		if e.lane:
			LongBien.build(b, e)
		elif e.bridge:
			_bridge(b, e)

# ---------------------------------------------------------------- the ground
static func _ground(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var grass := Color("6f8a45")
	for i in 3:
		var land: PackedVector2Array = CityData.far_lands()[i]
		var flat := [land]
		if i == 1 and TamDao.on: # the mountains have ground of their own
			flat = Geometry2D.clip_polygons(land, PackedVector2Array([Vector2(-899, -1801), Vector2(1039, -1801), Vector2(1039, TamDao.FOOT - 1.0), Vector2(-899, TamDao.FOOT - 1.0)]))
		for x: float in [-1300.0, 640.0]: # drier and yellower further inland
			var to := 640.0 if x < 0.0 else 1400.0
			var half := PackedVector2Array([Vector2(x, -1800), Vector2(to, -1800), Vector2(to, 1400), Vector2(x, 1400)])
			for part in flat.map(func(f): return Geometry2D.intersect_polygons(f, half)).reduce(func(m, n): return m + n):
				var t := Geometry2D.triangulate_polygon(part)
				for j in range(0, t.size(), 3):
					k.tri(b.v3(part[t[j]]), b.v3(part[t[j + 1]]), b.v3(part[t[j + 2]]), Vector3.UP, grass if x < 0.0 else grass.lerp(Color("8aa04a"), 0.4))
		var line: PackedVector2Array = CityData.shoreline([CityData.FAR, CityData.FAR_NORTH, CityData.NEAR_SOUTH][i])
		if i == 1 and TamDao.on: # and the banks of the river that comes in there
			line = land.duplicate()
			line.append(land[0])
		for j in line.size() - 1: # a muddy bank down to the water
			if i == 1 and minf(line[j].y, line[j + 1].y) < TamDao.FOOT - 1.0:
				continue
			var out := _out(line[j], line[j + 1], i)
			k.quad(b.v3(line[j]), b.v3(line[j + 1]), b.v3(line[j + 1] + out * 4.0, -1.0), b.v3(line[j] + out * 4.0, -1.0), Vector3(out.x, 1, out.y), Color("7d6a48"))
	_ground_mesh(b, k)
	for i in 40: # hamlets and tree lines far off
		var p := Vector2(b.rng.randf_range(955, 1200), b.rng.randf_range(-700, 700))
		if not dry(p, 32.0):
			continue
		if i % 2:
			b.landmark(p, 2.5, Vector3(b.rng.randf_range(20, 60), 5, 8), Vector2.RIGHT, Color("4f7538"))
		else:
			b.landmark(p, 2.0, Vector3(9, 4, 14), Vector2.RIGHT, Color(LIME[i % LIME.size()]))
			b.landmark(p, 4.6, Vector3(10, 1.4, 15), Vector2.RIGHT, Color(TILE[i % TILE.size()]))

static func _ground_mesh(b: CityBuilder, k: MeshKit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)

## From a stretch of shore towards the water.
static func _out(a: Vector2, z: Vector2, which: int) -> Vector2:
	var n := (z - a).normalized().orthogonal()
	return n if Geometry2D.is_point_in_polygon((a + z) * 0.5 - n * 0.5, CityData.far_lands()[which]) else -n

## A low brick wall along the water, open where the bridges land.
static func _bank(b: CityBuilder) -> void:
	for side in 2:
		var line := CityData.shoreline([CityData.FAR, CityData.FAR_NORTH][side])
		for i in line.size() - 1:
			var a := line[i]
			var z := line[i + 1]
			if a.x > 905.0 or a.y > 800.0 or a.x < (440.0 if side == 0 else -690.0):
				if side == 1 and a.x < 0.0 and a.x > -900.0: # no wall there, but nothing stands in the water either
					var on := (z - a).normalized()
					b._reserved.add((a + z) * 0.5 + _out(a, z, 1) * 8.0, on, Vector2(a.distance_to(z) * 0.5, 8.0))
				continue
			var dir := (z - a).normalized()
			var out := _out(a, z, side)
			var n := ceili(a.distance_to(z) / 6.0)
			var half := a.distance_to(z) / n * 0.5
			b._reserved.add((a + z) * 0.5 + out * 8.0, dir, Vector2(half * n, 8.0)) # nothing stands in the water
			for j in n:
				var mid := a.lerp(z, (j + 0.5) / n) - out
				if b.graph.decks.any(func(e): return e.bridge and Geometry2D.get_closest_point_to_segment(mid, e.pa, e.pb).distance_to(mid) < e.half + 0.4 + half and e.lift(clampf((mid - e.pa).dot(e.dir), 0.0, e.length)) < 4.0): # further out it passes over the wall
					continue
				if side == 1 and TamDao.on and Geometry2D.is_point_in_polygon(mid, TamDao.band(1.0)): # where the river from the hills comes in
					continue
				b.solid.add(mid, dir, Vector2(half + 0.1, 0.3), 0.8)
				if side == 1 and absf(mid.x - Train.LINE[-1].x) < 3.6 + half: # nor in the way of the other line
					continue
				if side == 0 and absf(mid.y - Train.EAST[-1].y) < 2.6 + half: # the railway comes ashore, see Train._rail_gate
					continue
				b.landmark(mid, 0.35, Vector3(half * 2.0 + 0.1, 0.7, 0.4), dir.orthogonal(), Color("9a7a62"))
	for i in 26:
		var at := Vector2(0, b.rng.randf_range(-320, 780))
		at.x = shore(at.y) - b.rng.randf_range(8, 30)
		b._b.sampan.add(Transform3D(Basis(Vector3.UP, b.rng.randf_range(-0.6, 0.6)), b.v3(at, -0.6)), Color.WHITE)

# ---------------------------------------------------------------- the bridges
const STEEL := Color("7a8b96")

## How far from its foot a wall beside a bridge has to begin, to stand on no other road: up to
## `most` metres before the bridge, less where the road bends away or another one comes in.
static func _wall_from(b: CityBuilder, e: RoadGraph.Edge, far: bool, side: float, most: float) -> float:
	var from := -most
	var s := -most
	while s < 8.0:
		var p := e.at(e.length - s if far else s, (e.half + 0.55) * side)
		for r in b.graph.streets:
			if Geometry2D.get_closest_point_to_segment(p, r.pa, r.pb).distance_to(p) < r.half + 0.45:
				from = s + 0.5
				break
		s += 0.25
	return from

static func bridge_key(e: RoadGraph.Edge) -> String:
	return "bridge %s %d %s %s" % [e.name, e.style, e.pa.snappedf(0.1), e.pb.snappedf(0.1)]

## Where its piers stand, in metres from its foot: none on a road.
static func piers(g: RoadGraph, e: RoadGraph.Edge) -> Array:
	var out := []
	if e.lane: # it hangs on the railway's
		return out
	var s := 12.0
	while s < e.length - 8.0:
		for shift: float in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0]:
			var t := s + shift
			if t < e.length - 8.0 and [-2.6, 2.6].all(func(lat): return g.streets.all(func(r): return r.a in [e.a, e.b] or r.b in [e.a, e.b] or Geometry2D.get_closest_point_to_segment(e.at(t, lat), r.pa, r.pb).distance_to(e.at(t, lat)) > r.half + 1.2)):
				out.append(t)
				break
		s += 27.0
	return out

## An item like any building, so that the editor can take it out of sight.
static func _bridge(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var nodes := b.get_child_count()
	CityBuilder.Batch.item = b.items.size()
	raise_bridge(b, e)
	CityBuilder.Batch.item = -1
	b.items.append({"key": bridge_key(e), "tall": 0.0, "houses": [], "sights": [], "nodes": b.get_children().slice(nodes)})

static func raise_bridge(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var shore_at := [0.0, 0.0, 0.0, 0.0] # how far each wall stands on dry land, where it goes down to the ground
	for i in 4:
		var far := i > 1
		var side := 1.0 if i % 2 else -1.0
		# in the city it reaches back to the wall on the dyke; over here it begins with the bridge
		e.gaps[i] = _wall_from(b, e, far, side, 0.0 if CityData.across(e.pb if far else e.pa) else 5.5)
		shore_at[i] = 3.5
		while shore_at[i] < 40.0 and dry(e.at(e.length - shore_at[i] if far else shore_at[i], e.half * side)):
			shore_at[i] += 1.0
	var k := MeshKit.new()
	var truss := e.style == CityData.TRUSS
	var cables := e.style == CityData.CABLES
	var arch := e.style == CityData.ARCH
	var w := e.half
	var n := ceili(e.length / 3.0)
	var step := e.length / n
	for i in n:
		var s0 := i * step
		var s1 := s0 + step
		var y0 := e.lift(s0) + 0.035
		var y1 := e.lift(s1) + 0.035
		Flyover._slab(k, e, s0, s1, -w, w, y0, y1, Color("55575c"))
		if i % 2 == 0:
			Flyover._slab(k, e, s0, s1, -0.09, 0.09, y0 + 0.025, y1 + 0.025, Color("d9d6c8"))
		for side: float in [-1.0, 1.0]:
			var out := Vector3(e.right.x, 0, e.right.y) * side
			var t0 := maxf(s0, e.gaps[int(side > 0.0)])
			var t1 := minf(s1, e.length - e.gaps[2 + int(side > 0.0)])
			if t0 >= t1:
				continue
			var h0 := e.lift(t0) + 0.035
			var h1 := e.lift(t1) + 0.035
			var a := e.at(t0, w * side)
			var c := e.at(t1, w * side)
			var o := e.at(t0, (w + 0.35) * side)
			var q := e.at(t1, (w + 0.35) * side)
			var up := Vector3(0, 0.75, 0)
			if t0 > s0: # its end, where it begins late
				k.quad(Flyover._v(a, h0), Flyover._v(o, h0), Flyover._v(o, h0) + up, Flyover._v(a, h0) + up, Vector3(-e.dir.x, 0, -e.dir.y), Color("c9c4b8"))
			if t1 < s1:
				k.quad(Flyover._v(c, h1), Flyover._v(q, h1), Flyover._v(q, h1) + up, Flyover._v(c, h1) + up, Vector3(e.dir.x, 0, e.dir.y), Color("c9c4b8"))
			k.quad(Flyover._v(a, h0), Flyover._v(c, h1), Flyover._v(c, h1) + up, Flyover._v(a, h0) + up, -out, Color("c9c4b8"))
			k.quad(Flyover._v(a, h0) + up, Flyover._v(c, h1) + up, Flyover._v(q, h1) + up, Flyover._v(o, h0) + up, Vector3.UP, Color("dad5c8"))
			var f0 := h0 - 1.3
			var f1 := h1 - 1.3
			if t0 < shore_at[int(side > 0.0)] or e.length - t1 < shore_at[2 + int(side > 0.0)]:
				f0 = minf(f0, Terrain.h(o) - 0.3)
				f1 = minf(f1, Terrain.h(q) - 0.3)
			k.quad(Flyover._v(o, f0), Flyover._v(q, f1), Flyover._v(q, h1) + up, Flyover._v(o, h0) + up, out, STEEL if truss else Color("b9b4a8"))
		k.quad(Flyover._v(e.at(s0, -w - 0.35), y0 - 1.3), Flyover._v(e.at(s1, -w - 0.35), y1 - 1.3), Flyover._v(e.at(s1, w + 0.35), y1 - 1.3), Flyover._v(e.at(s0, w + 0.35), y0 - 1.3), Vector3.DOWN, STEEL.darkened(0.4))
	var bay := 9.0
	var short := e.length < 120.0 and not arch
	var s := 8.0 if short else 30.0
	var i := 0
	while s < e.length - (17.0 if short else 45.0):
		var y := e.lift(s) + 0.7
		var y2 := e.lift(s + bay) + 0.7
		if truss: # Chương Dương: a cage of steel to ride through
			for side: float in [-1.0, 1.0]:
				var a := Flyover._v(e.at(s, (w + 0.2) * side), y)
				var c := Flyover._v(e.at(s + bay, (w + 0.2) * side), y2)
				var h := Vector3(0, 5.4, 0)
				Models._bar(k, a, a + h, 0.28, STEEL)
				Models._bar(k, a + h, c + h, 0.3, STEEL)
				Models._bar(k, a + (h if i % 2 else Vector3.ZERO), c + (Vector3.ZERO if i % 2 else h), 0.2, STEEL.lightened(0.1))
			Models._bar(k, Flyover._v(e.at(s, -w - 0.2), y + 5.4), Flyover._v(e.at(s, w + 0.2), y + 5.4), 0.24, STEEL)
		elif not cables and i % 2 == 0: # Vĩnh Tuy: lamp posts, and flags between them
			for side: float in [-1.0, 1.0]:
				var a := Flyover._v(e.at(s, (w + 0.2) * side), y)
				var inward := Vector3(e.right.x, 0, e.right.y) * -side
				Models._bar(k, a, a + Vector3(0, 6.4, 0), 0.16, Color("d8d8d4"))
				Models._bar(k, a + Vector3(0, 6.4, 0), a + Vector3(0, 6.7, 0) + inward * 2.0, 0.12, Color("d8d8d4"))
				k.box(a + Vector3(0, 6.6, 0) + inward * 2.0, Vector3(0.5, 0.14, 0.5), Color("ffe2a0"), Vector2(0, 1.6))
				var cloth := Basis(Vector3(e.dir.x, 0, e.dir.y), Vector3.UP, Vector3(e.dir.x, 0, e.dir.y).cross(Vector3.UP))
				var flag := a + Vector3(0, 4.4, 0) + cloth.x * 0.6
				k.box(flag, Vector3(1.0, 0.7, 0.04), Color("da251d"), Vector2(0, 0.2), cloth)
				k.star(flag, 0.25, 0.08, Color("ffdf2b"), Vector2(0, 0.3), cloth)
		s += bay
		i += 1
	if cables: # five towers for the five old gates of Hà Nội
		var towers := maxi(1, roundi(e.length / 50.0))
		for t in towers:
			var c := e.length * (t + 0.75) / (towers + 0.5)
			var y := e.lift(c)
			var top := y + 25.0
			for side: float in [-1.0, 1.0]:
				Models._bar(k, Flyover._v(e.at(c, (w + 1.9) * side), -1.0), Flyover._v(e.at(c, 0.7 * side), top), 1.1, Color("e4e2da"))
				for j in 5:
					for way: float in [-1.0, 1.0]:
						var far := clampf(c + way * (8.0 + j * 5.0), 3.0, e.length - 3.0)
						Models._bar(k, Flyover._v(e.at(c, 0.8 * side), top - 2.0 - j * 1.8), Flyover._v(e.at(far, (w + 0.3) * side), e.lift(far) + 0.8), 0.13, Color("e0b53c"), Vector2(0, 0.25))
			Models._bar(k, Flyover._v(e.at(c, -w - 1.6), y - 1.5), Flyover._v(e.at(c, w + 1.6), y - 1.5), 1.0, Color("e4e2da"))
			k.box(Flyover._v(e.at(c), top + 0.4), Vector3(1.6, 1.8, 1.6), Color("e4e2da"), Vector2(0, 0.3))
	if arch: # two green steel bows
		for side: float in [-1.0, 1.0]:
			var bows := maxi(1, roundi(e.length / 110.0)) # a long one has several, one after another
			var wide := (e.length - 24.0) / bows
			var last := Vector3.INF
			for q in 13 * bows:
				var j := q % 13
				var u := j / 12.0
				if j == 0:
					last = Vector3.INF
				var on := 12.0 + (q / 13 + u) * wide
				var foot := Flyover._v(e.at(on, (w + 0.3) * side), e.lift(on) + 0.6)
				var p := foot + Vector3(0, minf(13.0, wide * 0.19) * 4.0 * u * (1.0 - u), 0)
				if last != Vector3.INF:
					Models._bar(k, last, p, 0.6, Color("4f8a68"))
				if j > 0 and j < 12:
					Models._bar(k, foot, p, 0.12, Color("d8dcd8"))
				last = p
	for at: float in piers(b.graph, e):
		s = at
		var y := e.lift(s) - 1.2
		for side: float in [-1.0, 1.0]:
			k.box(Flyover._v(e.at(s, 2.6 * side), y * 0.5 - 2.0), Vector3(1.5, y + 4.0, 1.5), Color("a9a498"))
		k.box(Flyover._v(e.at(s), y - 0.4), Vector3(1.9, 0.9, w * 2.0 + 0.4), Color("b8b3a6"))
		k.box(Flyover._v(e.at(s), -0.6), Vector3(3.6, 1.6, w * 2.0 + 1.0), Color("8f8a7e"))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	b.sheet(b.begin_deck(e.pa, e.dir, e.length, w + 0.35, e), mi)
	b.end_sight()
	b.add_child(mi)
	for end: float in [1.0, -1.0]: # what keeps riders from under the deck, the wall back to the dyke, and the name
		var at := 0.0 if end > 0.0 else e.length
		for side: float in [-1.0, 1.0]:
			var i_end := int(side > 0.0) + (0 if end > 0.0 else 2)
			var reach: float = shore_at[i_end]
			var from := e.gaps[i_end]
			var mid := e.at(at + end * (reach + from) * 0.5, (w + 0.55) * side)
			b.solid.add(mid, e.dir, Vector2((reach - from) * 0.5, 0.25), 1.2)
			if from < 0.0:
				b.landmark(e.at(at + end * from * 0.5, (w + 0.375) * side), 0.2, Vector3(0.75, 1.17, -from), e.dir, Color("c9c4b8"))
		var p := e.at(at + end * 6.0, (w + 0.15) * end)
		var up := e.lift(at + end * 6.0)
		CityBuilder.Batch.level = 0.0
		b.block(p, up + 1.7, Vector3(0.12, 3.4, 0.12), e.dir, Color("9aa0a6"))
		b._plaque("#" + e.name, p, up + 3.1, 3.2, 0.62, e.dir)
		CityBuilder.Batch.level = NAN

# ---------------------------------------------------------------- the villages
## Big plots along a lane: a hedge, a gate, a yard and a small house at the back.
static func frontage(b: CityBuilder, e: RoadGraph.Edge, side: int) -> void:
	var out := -e.right * side
	var line: float = e.half + RoadGraph.WALK[e.type] + (0.2 if e.type > 0 else 0.0)
	var rng := b.rng
	var s := 1.5
	var fields: bool = e.name in CityData.FIELD_TRACKS
	while s < e.length - 7.0:
		if fields and rng.randf() < 0.86: # out among the paddies houses are few
			s += 16.0
			continue
		var w := minf(rng.randf_range(12.0, 19.0), e.length - 0.5 - s)
		var placed := false
		for depth: float in [rng.randf_range(16.0, 22.0), 13.0, 9.5]:
			var c := e.at(s + w * 0.5, (line + depth * 0.5) * side)
			if not dry(c, ceilf(depth * 0.6) + 2.0) or Sandbank.in_woods(c, ceilf(depth * 0.6)) or b._reserved.overlaps(c, e.dir, Vector2(w * 0.5 - 0.05, depth * 0.5 - 0.05)):
				continue
			var gone := Lands.covers(c) # land was drawn over this garden
			var boxes := b.solid.c.size()
			var doors := b.addresses.size()
			CityBuilder.Batch.mute = gone
			_plot(b, e, side, s + w * 0.5, c, out, w, depth, line)
			CityBuilder.Batch.mute = false
			if gone:
				b.addresses.resize(doors)
				for i in range(boxes, b.solid.c.size()):
					b.solid.off[i] = true
			placed = true
			break
		s += w + rng.randf_range(0.0, 4.0) if placed else 2.5

static func _plot(b: CityBuilder, e: RoadGraph.Edge, side: int, s: float, c: Vector2, out: Vector2, w: float, depth: float, line: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	b._reserved.add(c, along, Vector2(w * 0.5, depth * 0.5))
	var front := c + out * depth * 0.5
	var kind := "old" if rng.randf() < 0.62 else ("flat" if rng.randf() < 0.45 else "new")
	var hw := minf(rng.randf_range(8.5, 11.0) if kind == "old" else rng.randf_range(5.4, 7.0), w - 2.4)
	var hd := rng.randf_range(4.2, 5.0) if kind == "old" else rng.randf_range(5.0, 6.4)
	if depth < 12.0:
		hd = minf(hd, 4.4)
	var shift := (w - hw) * 0.5 * rng.randf_range(-0.8, 0.8)
	var home := c - out * (depth * 0.5 - hd * 0.5 - 0.8) + along * shift
	if kind == "old":
		house(b, home, out, hw, hd)
	else:
		town_house(b, home, out, hw, hd, kind == "new")
	# the brick yard in front of it, where rice is dried
	var yard := depth - hd - 2.6
	var yc := home + out * (hd * 0.5 + yard * 0.5)
	var broad := minf(5.5, hw)
	b.block(yc, 0.02, Vector3(broad, 0.05, yard), out, BRICK)
	if rng.randf() < 0.4: # paddy spread out to dry, raked in rows
		b.block(yc + along * 0.6, 0.06, Vector3(2.8, 0.05, 2.6), out, Color("e0bd58"))
		for i in 4:
			b.block(yc + along * (0.6 + (i - 1.5) * 0.65), 0.09, Vector3(0.12, 0.05, 2.5), out, Color("c9a245"))
	# the side house, at right angles to the main one: kitchen, tools and the pig
	var annex := 0.0
	for f: float in ([1.0, -1.0] if rng.randf() < 0.5 else [-1.0, 1.0]):
		var spare := (w * 0.5 - 0.7) - f * shift - broad * 0.5 - 0.3
		if yard > 6.5 and spare > 2.5 and rng.randf() < 0.8:
			var l := minf(rng.randf_range(3.6, 5.2), yard - 2.6)
			_annex(b, home + out * (hd * 0.5 + 1.5 + l * 0.5) + along * f * (broad * 0.5 + 0.3 + 1.2), -along * f, l, 2.4)
			annex = f
			break
	# hedge or wall along the lane, with a gate opposite the door
	var gate := along * shift
	var key := e.name + str(side)
	b._numbers[key] = b._numbers.get(key, (2 if side == 1 else 1) - 2) + 2
	var gs := s + gate.dot(e.dir)
	b.addresses.append({"edge": e.id, "s": gs, "side": side, "no": b._numbers[key], "label": "%d %s" % [b._numbers[key], e.name],
		"stop": e.at(gs, (e.half - (1.3 if e.type > 0 else 1.0)) * side), "door": e.at(gs, (line + 0.1) * side), "out": out, "district": DISTRICT})
	var fence := rng.randf()
	var walled := fence < 0.6
	var stone := b._pick(LATERITE) if fence < 0.38 else b._pick(LIME)
	for f: float in [-1.0, 1.0]:
		var from := gate.dot(along) + 1.5 * f
		var to := w * 0.5 * f
		var l := absf(to - from)
		if l > 0.6:
			var mid := front - out * 0.35 + along * (from + to) * 0.5
			if walled:
				b.block(mid, 0.6, Vector3(l, 1.2, 0.26), out, stone)
				if fence < 0.38: # courses of laterite blocks
					for i in 3:
						b.block(mid, 0.28 + i * 0.36, Vector3(l + 0.02, 0.04, 0.3), out, stone.darkened(0.25))
				b.block(mid, 1.24, Vector3(l + 0.1, 0.1, 0.38), out, Color("8d4a35"))
			else:
				b.block(mid, 0.55, Vector3(l, 1.1, 0.7), out, b._pick(["4c7a36", "5a8a3c", "436b30"]))
			b.solid.add(mid, along, Vector2(l * 0.5, 0.3), 1.2)
		var post := front - out * 0.35 + along * from
		b.block(post, 0.95, Vector3(0.42, 1.9, 0.42), out, Color("d8c69a"))
		b.solid.add(post, along, Vector2(0.2, 0.2), 1.9)
		b.block(c + along * w * 0.5 * f, 0.45, Vector3(0.45, 0.9, depth - 0.8), out, b._pick(["4c7a36", "5a8a3c", "436b30"])) # and down the sides
		b.solid.add(c + along * w * 0.5 * f, along, Vector2(0.2, depth * 0.5 - 0.4), 1.0)
	var top := front - out * 0.35 + along * shift
	if walled: # a small tiled roof over the gate, and its two wooden leaves standing open
		b.block(top, 2.2, Vector3(3.5, 0.34, 0.42), out, stone.lightened(0.1))
		var tile := b._pick(TILE)
		b._b.gable.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.UP, PI / 2)).scaled_local(Vector3(1.2, 0.55, 3.9)), b.v3(top, 2.34)), Color(tile.r, tile.g, tile.b, 0))
		for f: float in [-1.0, 1.0]:
			b.block(top + along * 1.25 * f - out * 0.65, 0.95, Vector3(0.07, 1.8, 1.1), out, Color("6b4630"))
	garden(b, c, out, w, depth, home, hw, annex)

## Plants one of TREES, or anything else that has a mesh and a trunk.
static func tree(b: CityBuilder, kind: String, p: Vector2, size := 1.0) -> void:
	b._b[kind].add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * size * b.rng.randf_range(0.88, 1.12)), b.v3(p)), Color.WHITE)
	b.solid.add(p, Vector2.RIGHT, Vector2.ONE * TRUNK[kind] * size, 2.0)

## "Chuối sau, cau trước": bananas behind, areca palms in front. Then beds, fruit trees, a pond.
static func garden(b: CityBuilder, c: Vector2, out: Vector2, w: float, depth: float, home: Vector2, hw: float, annex: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var lane := (home - c).dot(along)
	var ponded := false
	for f: float in [-1.0, 1.0]: # the ground left and right of the yard
		var x0 := lane + 3.0 * f
		var x1 := (w * 0.5 - 0.6) * f
		var room := (x1 - x0) * f
		if room < 1.2:
			continue
		var mid := (x0 + x1) * 0.5
		if rng.randf() < 0.6: # palms in a row along the yard
			for i in rng.randi_range(2, 4):
				var p := c + along * (x0 + 0.35 * f) + out * (depth * 0.5 - 1.6 - i * 1.9)
				if annex != f or i < 2:
					tree(b, "areca", p, rng.randf_range(0.75, 1.05))
		var y := depth * 0.5 - 2.4
		while y > -depth * 0.5 + (12.0 if annex == f else 6.5):
			var p := c + along * mid + out * y
			var r := rng.randf()
			if r < 0.34:
				b.block(p, 0.05, Vector3(room, 0.1, 2.4), out, Color("5d4a34"))
				for i in 3:
					b.block(p + out * (i - 1) * 0.8, 0.2, Vector3(room - 0.3, 0.26, 0.42), out, b._pick(["5fa03a", "7dbb45", "3f7d34", "8fbf5a"]))
			elif r < 0.44:
				_banana(b, p)
			elif r < 0.6:
				tree(b, "longan", p, rng.randf_range(0.6, 0.85))
			elif r < 0.7:
				tree(b, "jackfruit", p, rng.randf_range(0.75, 1.0))
			elif r < 0.78:
				tree(b, "papaya", p + along * 0.5)
				tree(b, "papaya", p - along * 0.6 + out * 0.5, 0.8)
			elif r < 0.92 and room > 2.6 and not ponded:
				ponded = true
				pool(b, p, along, Vector2(room * 0.5, 1.7), 3)
				y -= 1.0
			else: # a haystack round its pole
				b.put("cone", p, 1.5, Vector3(2.3, 1.6, 2.3), out, Color(0.85, 0.71, 0.36, 0))
				b.put("tank", p, 0.4, Vector3(1.9, 0.8, 1.9), out, Color(0.8, 0.66, 0.33, 0))
				b.block(p, 1.7, Vector3(0.09, 3.4, 0.09), out, Color("8a6a42"))
				b.solid.add(p, along, Vector2(0.8, 0.8), 2.0)
			y -= rng.randf_range(2.8, 3.8)
	var back := (w - hw) * 0.5
	if back > 1.6: # behind and beside the house
		_banana(b, home + along * (-1.0 if lane > 0.0 else 1.0) * (hw * 0.5 + 0.9))
	var q := home + out * 3.4 + along * hw * 0.36
	b.put("tank", q, 0.5, Vector3(0.9, 1.0, 0.9), out, Color(0.42, 0.27, 0.18, 0)) # water jar
	if rng.randf() < 0.35: # washing on a bamboo pole
		var at := home + out * 4.6
		for f: float in [-1.0, 1.0]:
			b.block(at + along * 1.7 * f, 0.85, Vector3(0.07, 1.7, 0.07), out, Color("a68f58"))
		b.block(at, 1.66, Vector3(3.5, 0.05, 0.05), out, Color("a68f58"))
		for i in 5:
			b.block(at + along * (i - 2) * 0.62, 1.34, Vector3(0.46, 0.6, 0.04), out, b._pick(Riverside.CLOTH))
	elif rng.randf() < 0.5:
		b.put("folk_hat", home + out * 5.0 - along * 1.2, 0.0, Vector3.ONE, out.rotated(rng.randf()), Color(0, 0, 0, rng.randf()))
	for i in rng.randi_range(0, 4): # hens
		b.put("hen", home + out * rng.randf_range(3.4, 6.0) + along * rng.randf_range(-2.0, 2.0), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, 0))

static func _banana(b: CityBuilder, p: Vector2) -> void:
	b._b.banana.add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * b.rng.randf_range(0.85, 1.25)), b.v3(p)), Color.WHITE)
	b.solid.add(p, Vector2.RIGHT, Vector2(0.3, 0.3), 2.0)

## A pond with a brick rim, duckweed (shaders/pond.gdshader) and lotus on it.
static func pool(b: CityBuilder, p: Vector2, along: Vector2, half: Vector2, lotus: int) -> void:
	var out := along.orthogonal()
	b.block(p, 0.05, Vector3(half.x * 2.0, 0.1, half.y * 2.0), out, Color("8a6a52"))
	var x := along * (half.x - 0.25)
	var y := out * (half.y - 0.25)
	var f := CityBuilder.Batch.frame # all ponds share one sheet, so those inside a temple or park are put in place here
	b.pools.quad(f * b.v3(p - x - y, 0.13), f * b.v3(p + x - y, 0.13), f * b.v3(p + x + y, 0.13), f * b.v3(p - x + y, 0.13), Vector3.UP, Color.WHITE)
	b.solid.add(p, along, half, 0.4)
	for i in lotus:
		var at := p + along * b.rng.randf_range(-0.7, 0.7) * half.x + out * b.rng.randf_range(-0.65, 0.65) * half.y
		b.put("tank", at, 0.16, Vector3(0.8, 0.04, 0.8), out, Color(0.34, 0.56, 0.27, 0))
		if i % 2 == 0:
			b.put("cone", at + along * 0.2, 0.5, Vector3(0.34, -0.36, 0.34), out, Color(0.93, 0.5, 0.66, 0))
			b.block(at + along * 0.2, 0.26, Vector3(0.04, 0.3, 0.04), out, Color("4f7a3a"))

## Ba gian hai chái: three open bays between two closed ones under a long, low tiled roof.
static func house(b: CityBuilder, c: Vector2, out: Vector2, w: float, d: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var hh := 2.7
	b.solid.add(c, along, Vector2(w * 0.5, d * 0.5), hh)
	b._claim(c, out, w, d, hh)
	var wall := b._pick(LIME)
	var wood := b._pick(["5a3826", "6b4630", "4c3022"])
	var tile := b._pick(TILE)
	b.block(c + out * 0.7, 0.15, Vector3(w + 0.6, 0.3, d + 1.9), out, Color("a87058")) # brick plinth with a step
	b.block(c + out * (d * 0.5 + 1.85), 0.08, Vector3(2.6, 0.16, 0.5), out, Color("b98a6a"))
	b.block(c, hh * 0.5 + 0.1, Vector3(w, hh, d), out, wall)
	var f := c + out * (d * 0.5 + 0.03)
	var bay := w * 0.2
	for i in 3: # panelled doors that fold away, with a lattice over them
		var at := f + along * bay * (i - 1)
		b.block(at, 1.35, Vector3(bay - 0.16, 2.1, 0.1), out, wood)
		for j in 4:
			b.block(at + along * (bay - 0.3) * ((j + 0.5) / 4.0 - 0.5) + out * 0.04, 1.25, Vector3(0.05, 1.8, 0.08), out, wood.darkened(0.35))
		b.block(at + out * 0.04, 2.24, Vector3(bay - 0.3, 0.2, 0.08), out, Color("e8c98a"), 0.5)
	for x: float in [-0.4, 0.4]: # the closed end bays
		b.block(f + along * w * x, 1.6, Vector3(0.8, 0.9, 0.08), out, wood.lightened(0.05))
		for j in 3:
			b.block(f + along * (w * x + (j - 1) * 0.22) + out * 0.05, 1.6, Vector3(0.05, 0.8, 0.05), out, Color("d8c69a"))
	for i in 4:
		var at := f + out * 1.15 + along * bay * (i - 1.5)
		b.block(at, 1.4, Vector3(0.17, 2.4, 0.17), out, wood.lightened(0.08))
		b.block(at, 0.36, Vector3(0.32, 0.14, 0.32), out, Color("c9c2b2"))
	b.block(f + out * 1.15, 2.5, Vector3(bay * 3.2, 0.18, 0.16), out, wood)
	var r := c + out * 0.55
	var span := Vector3(w + 1.0, 2.1, d + 2.9)
	if rng.randf() < 0.5: # hipped
		b._b.hip.add(Transform3D(CityBuilder.facing(out).scaled_local(span), b.v3(r, hh - 0.22)), Color(tile.r, tile.g, tile.b, 0))
		b.block(r, hh + 1.9, Vector3(w * 0.62, 0.2, 0.26), out, tile.darkened(0.3))
	else: # between gable walls that step up over the tiles
		b._b.gable.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.UP, PI / 2)).scaled_local(Vector3(span.z, span.y, w + 0.1)), b.v3(r, hh - 0.22)), Color(tile.r, tile.g, tile.b, 0))
		b.block(r, hh + 1.9, Vector3(w + 0.2, 0.2, 0.26), out, tile.darkened(0.3))
		for x: float in [-0.5, 0.5]:
			var end := r + along * (w + 0.2) * x
			for st in [[0.0, 0.8, 2.3], [0.95, 0.8, 1.65], [-0.95, 0.8, 1.65], [1.9, 0.8, 1.0], [-1.9, 0.8, 1.0]]:
				b.block(end + out * st[0], hh - 0.3 + st[2] * 0.5, Vector3(0.28, st[2], st[1] + 0.16), out, wall.darkened(0.06))
			b.block(end, hh + 2.1, Vector3(0.36, 0.5, 0.36), out, wall)
	var line := tile.darkened(0.18) # rows of tiles
	var tilt := atan2(span.y, span.z * 0.5)
	for side: float in [-1.0, 1.0]:
		for t: float in [0.25, 0.5, 0.75]:
			var at := r + out * side * span.z * 0.5 * (1.0 - t)
			b._b.cube.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.RIGHT, tilt * side)).scaled_local(Vector3(w * (0.98 - 0.28 * t), 0.05, 0.1)), b.v3(at, hh - 0.2 + span.y * t)), Color(line.r, line.g, line.b, 0))
	CityBuilder.Batch.owner = -1

## Nhà ngang: low and plain, with the kitchen smoke seeping out of the tiles.
static func _annex(b: CityBuilder, c: Vector2, out: Vector2, w: float, d: float) -> void:
	var along := out.orthogonal()
	b.solid.add(c, along, Vector2(w * 0.5, d * 0.5), 2.2)
	b._claim(c, out, w, d, 2.2)
	var wall := b._pick(["b98a6a", "a5654a", "cbb890", "9c8468"])
	var tile := b._pick(TILE).darkened(0.12)
	b.block(c, 1.05, Vector3(w, 2.1, d), out, wall)
	var f := c + out * (d * 0.5 + 0.03)
	b.block(f - along * w * 0.22, 0.95, Vector3(0.9, 1.8, 0.08), out, Color("2f241d"))
	b.block(f + along * w * 0.2, 1.3, Vector3(0.9, 0.6, 0.08), out, Color("4a382b"))
	b._b.gable.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.UP, PI / 2)).scaled_local(Vector3(d + 0.9, 1.2, w + 0.5)), b.v3(c, 2.0)), Color(tile.r, tile.g, tile.b, 0))
	for i in 4: # firewood under the eaves
		b.block(f + along * (w * 0.2 + (i - 1.5) * 0.24) + out * 0.2, 0.25, Vector3(0.2, 0.5, 0.36), out, Color("8a6a42"))
	if b.rng.randf() < 0.5:
		b._b.steam.add(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.6), b.v3(c - along * w * 0.2, 3.0)), Color())
	CityBuilder.Batch.owner = -1

## What people build now: two floors under a steep roof, or one under a flat one with a balustrade.
static func town_house(b: CityBuilder, c: Vector2, out: Vector2, w: float, d: float, tall: bool) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var hh := 6.3 if tall else 3.5
	b.solid.add(c, along, Vector2(w * 0.5, d * 0.5), hh)
	b._claim(c, out, w, d, hh)
	var wall := b._pick(["efe3c2", "f0cf8a", "d5e3d0", "f1d3c4", "d3dfe8"])
	var trim := Color("f7f3e8")
	b.block(c, hh * 0.5, Vector3(w, hh, d), out, wall)
	b.block(c + out * 0.5, 0.15, Vector3(w + 0.3, 0.3, d + 1.5), out, Color("b8a894"))
	b.villas[b._houses.size() - 1] = [tall, wall]
	var f := c + out * (d * 0.5 + 0.03)
	town_front(b, f, out, w, tall)
	for fl in (2 if tall else 1):
		var y := fl * 3.1
		for x: float in [-1.0, 1.0]:
			b.block(c + (along * w * 0.5 + along * 0.02) * x, y + 1.6, Vector3(0.1, 1.1, 1.1), out, Color("47637a"))
	if tall:
		var tile := b._pick(["a03a2c", "8a2f2a", "3f5f86", "6d4038"])
		b._b.gable.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.UP, PI / 2)).scaled_local(Vector3(d + 1.2, 2.6, w + 0.9)), b.v3(c, hh - 0.05)), Color(tile.r, tile.g, tile.b, 0))
		b._b.gable.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(w * 0.5, 2.1, d * 0.6 + 1.0)), b.v3(c - along * w * 0.2 + out * (d * 0.2 + 0.6), hh)), Color(tile.r, tile.g, tile.b, 0))
	else:
		b.block(c, hh + 0.08, Vector3(w + 0.7, 0.2, d + 0.7), out, trim)
		for i in 10:
			b.block(f + along * w * ((i + 0.5) / 10.0 - 0.5), hh + 0.45, Vector3(0.13, 0.6, 0.13), out, trim)
		b.block(f, hh + 0.8, Vector3(w + 0.1, 0.12, 0.2), out, trim)
		b.block(f, hh + 1.1, Vector3(1.8, 0.7, 0.16), out, wall.darkened(0.1)) # the year it was built goes here
		b.put("tank", c - out * d * 0.25 + along * w * 0.25, hh + 1.0, Vector3(1.1, 1.5, 1.1), out, Color(0.8, 0.82, 0.85, 0))
	CityBuilder.Batch.owner = -1

## Door, windows and a porch with a balcony on top of it.
static func town_front(b: CityBuilder, f: Vector2, out: Vector2, w: float, tall: bool) -> void:
	var along := out.orthogonal()
	var trim := Color("f7f3e8")
	for fl in (2 if tall else 1):
		var y := fl * 3.1
		b.block(f - along * w * 0.2, y + 1.35, Vector3(w * 0.36, 2.2, 0.1), out, Color("6b4630") if fl == 0 else Color("47637a"))
		b.block(f + along * w * 0.25, y + 1.6, Vector3(w * 0.26, 1.2, 0.1), out, Color("ffe2a0"), 0.45)
	for x: float in [-0.46, 0.46]:
		b.block(f + out * 1.0 + along * w * x, 1.6, Vector3(0.26, 3.0, 0.26), out, trim)
	b.block(f + out * 0.55, 3.15, Vector3(w + 0.2, 0.2, 1.3), out, trim)
	if tall:
		b.block(f + out * 1.12, 4.05, Vector3(w + 0.1, 0.1, 0.1), out, trim)
		for i in 9:
			b.block(f + out * 1.12 + along * w * ((i + 0.5) / 9.0 - 0.5), 3.65, Vector3(0.1, 0.8, 0.1), out, trim)

## An arch over the lanes that lead from the main road into each village.
static func _gates(b: CityBuilder) -> void:
	for q in GATES:
		var best: RoadGraph.Edge = null
		for e in b.graph.streets:
			if e.name == q[0] and here(e) and (best == null or minf(e.pa.x, e.pb.x) < minf(best.pa.x, best.pb.x)):
				best = e
		if best == null:
			continue
		var from_a := best.pa.x < best.pb.x
		var s: float = b.graph.node_trim[best.a] + 5.0 if from_a else best.length - b.graph.node_trim[best.b] - 5.0
		var out := -best.dir if from_a else best.dir # towards the main road
		var c := best.at(s)
		b.put("cong_lang", c, 0.0, Vector3.ONE, out, Color.WHITE)
		for f: float in [-1.0, 1.0]:
			var p := c + out.orthogonal() * 3.15 * f
			b.solid.add(p, out.orthogonal(), Vector2(0.65, 0.85), 5.0)
			b._reserved.add(p, out.orthogonal(), Vector2(0.9, 1.1))
			b._sign(q[1], c + out * 0.68 * f, 4.75, 4.6, 0.72, out * f)

# ---------------------------------------------------------------- the fields
## Everything the plots left over: paddies, a few ponds, people and buffalo at work.
static func infill(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var rng := b.rng
	for spot in KILNS:
		_kiln(b, Vector2(spot[0], spot[1]))
	var ponds := MeshKit.new()
	for gx in 2:
		for gz in 4:
			var o := Vector2(500.0 + gx * BLOCK, -396.0 + gz * BLOCK)
			var west := Vector2(-55.0 if gx == 0 else 0.0, 0) # out onto the bend of the river
			_sow(b, k, ponds, PackedVector2Array([o + west, o + Vector2(BLOCK, 0), o + Vector2(BLOCK, BLOCK), o + Vector2(0, BLOCK) + west]), 0)
	b._reseed("south villages")
	for gx in 2:
		var o := Vector2(500.0 + gx * BLOCK, 444.0)
		var deep := CityData.WORLD.end.y - 2.0 - o.y
		_sow(b, k, ponds, PackedVector2Array([o, o + Vector2(BLOCK, 0), o + Vector2(BLOCK, deep), o + Vector2(0, deep)]), 0)
	b._reseed("north bank")
	for gx in 4:
		for gz in 2:
			var o := NORTH.position + Vector2(gx, gz) * BLOCK
			_sow(b, k, ponds, PackedVector2Array([o, o + Vector2(BLOCK, 0), o + Vector2(BLOCK, BLOCK), o + Vector2(0, BLOCK)]), 1)
	b._reseed("further north")
	for gx in 7:
		for gz in 3:
			var box := Rect2(SOWN.position + Vector2(gx * SOWN.size.x / 7.0, gz * 179.0), Vector2(SOWN.size.x / 7.0, 179.0))
			if gz == 2: # west of the squares above
				if gx > 2:
					continue
				box = Rect2(SOWN.position.x + gx * 212.0, -880.0, 212.0, 170.0)
			_sow(b, k, ponds, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), 1)
	if TamDao.on:
		b._reseed("foot of the hills")
		for gx in 6:
			var o := Vector2(SOWN.position.x + gx * SOWN.size.x / 6.0, TamDao.FOOT + 2.0)
			var s := Vector2(SOWN.size.x / 6.0, SOWN.position.y - o.y)
			_sow(b, k, ponds, PackedVector2Array([o, o + Vector2(s.x, 0), o + s, o + Vector2(0, s.y)]), 1)
	_ground_mesh(b, k)
	b._water(ponds.build(), Vector3.ZERO, Color("6f7a5c"), 1.0)
	b._water(b.pools.build(), Vector3.ZERO, Color("456655"), 0.0, "pond")

## Fields on whatever is free in one square, on that piece of CityData.far_lands().
static func _sow(b: CityBuilder, k: MeshKit, ponds: MeshKit, square: PackedVector2Array, which: int) -> void:
	for land in _fit(b, square, which):
		for part in _cut(b.rng, land):
			for r in Geometry2D.offset_polygon(part, -BUND): # a bank's width in from the next one
				var f := _plain(r)
				if _is_field(f):
					b.fields.append(f)
					_paddy(b, k, ponds, f)
				else:
					_grass(b, f)

static func area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size():
		sum += p[i].cross(p[(i + 1) % p.size()])
	return absf(sum) * 0.5

## Inherited, divided and divided again: slanting cuts until each piece is one family's field.
static func _cut(rng: RandomNumberGenerator, whole: PackedVector2Array) -> Array:
	var todo := [whole]
	var done := []
	while not todo.is_empty():
		var p: PackedVector2Array = todo.pop_back()
		if area(p) < rng.randf_range(FIELD_SIZE[0], FIELD_SIZE[1]) * 1.5:
			done.append(p)
			continue
		var mid := Vector2.ZERO
		var long := Vector2.ZERO
		for i in p.size():
			mid += p[i] / p.size()
			if (p[(i + 1) % p.size()] - p[i]).length() > long.length():
				long = p[(i + 1) % p.size()] - p[i]
		var n := long.normalized().rotated(rng.randf_range(-0.55, 0.55)) # across the longest side, more or less
		var d := n.dot(mid + long * rng.randf_range(-0.14, 0.14))
		for s: float in [-1.0, 1.0]:
			var half := PackedVector2Array()
			for i in p.size():
				var a := p[i]
				var c := p[(i + 1) % p.size()]
				var da := (n.dot(a) - d) * s
				var dc := (n.dot(c) - d) * s
				if da >= 0.0:
					half.append(a)
				if da * dc < 0.0:
					half.append(a.lerp(c, da / (da - dc)))
			if half.size() > 2:
				todo.append(half)
	return done

## The open land beside lanes, gardens and the river, in pieces without a bend or a notch.
static func _fit(b: CityBuilder, p: PackedVector2Array, which := 0) -> Array:
	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	var parts: Array = Geometry2D.intersect_polygons(p, Geometry2D.offset_polygon(CityData.far_lands()[which], -5.0)[0])
	var things: Array = []
	for l in CityData.LANDS:
		if Lands.bounds(Lands.shape(l)).intersects(box):
			things.append(Lands.shape(l))
	for w in CityData.WOODS:
		things.append(CityBuilder.points(w))
	var seen: CollisionGrid = b._reserved
	for id in seen._near(box.position, box.end):
		var x := seen.ax[id] * (seen.h[id].x + 0.5)
		var y := seen.ax[id].orthogonal() * (seen.h[id].y + 0.5)
		things.append(PackedVector2Array([seen.c[id] - x - y, seen.c[id] + x - y, seen.c[id] + x + y, seen.c[id] - x + y]))
	for n in b.graph.nodes.size(): # the outside of a bend, which the straight boxes of its roads leave open
		var at := b.graph.nodes[n]
		var wide := 0.0
		for ei in b.graph.node_edges[n]:
			wide = maxf(wide, b.graph.edges[ei].half + RoadGraph.WALK[b.graph.edges[ei].type])
		if wide > 0.0 and box.grow(wide * 1.1).has_point(at):
			var round := PackedVector2Array()
			for i in 12:
				round.append(at + Vector2.from_angle(TAU * i / 12.0) * wide * 1.036)
			things.append(round)
	for t in things:
		var next := []
		for q in parts:
			var cut := Geometry2D.clip_polygons(q, t)
			if cut.any(func(r): return Geometry2D.is_polygon_clockwise(r)): # a hole in the middle: a bund runs through it
				cut = []
				var mid: Vector2 = (t[0] + t[t.size() / 2]) * 0.5
				for s: float in [-1.0, 1.0]:
					var side := PackedVector2Array([mid + Vector2(0, -400), mid + Vector2(400 * s, -400), mid + Vector2(400 * s, 400), mid + Vector2(0, 400)])
					for r in Geometry2D.intersect_polygons(q, side):
						cut.append_array(Geometry2D.clip_polygons(r, t).filter(func(w): return not Geometry2D.is_polygon_clockwise(w)))
			next.append_array(cut)
		parts = next
	var out := []
	for q in parts:
		_simplify(b, q, out)
	return out

static func _is_field(f: PackedVector2Array) -> bool:
	return f.size() > 2 and area(f) >= FIELD_LEAST and breadth(f) >= FIELD_WIDTH

## The narrowest way across a shape without notches.
static func breadth(p: PackedVector2Array) -> float:
	var least := INF
	for i in p.size():
		var n := (p[(i + 1) % p.size()] - p[i]).normalized().orthogonal()
		var far := 0.0
		for q in p:
			far = maxf(far, absf(n.dot(q - p[i])))
		least = minf(least, far)
	return least

## Takes the largest shape without a notch out of a piece of land, then looks at what is left, and so on.
static func _simplify(b: CityBuilder, whole: PackedVector2Array, out: Array) -> void:
	var todo := []
	for q in Geometry2D.offset_polygon(whole, -NECK, Geometry2D.JOIN_MITER): # gaps between gardens drop out
		if not Geometry2D.is_polygon_clockwise(q):
			todo.append_array(Geometry2D.offset_polygon(q, NECK, Geometry2D.JOIN_MITER))
	for q in Geometry2D.clip_polygons(whole, todo[0]) if todo.size() == 1 else []:
		_grass(b, q)
	while not todo.is_empty():
		var p: PackedVector2Array = todo.pop_back()
		if area(p) < FIELD_LEAST:
			_grass(b, p)
			continue
		var f := _unnotched(p)
		var rest: Array = []
		if _is_field(f):
			rest.append_array(Geometry2D.clip_polygons(p, f))
		if not _is_field(f) or rest.any(func(r): return Geometry2D.is_polygon_clockwise(r)):
			if area(p) < FIELD_LEAST * 1.5:
				_grass(b, p)
			else: # try again with each half
				todo.append_array(_halves(p))
			continue
		out.append(f)
		todo.append_array(rest)

static func _halves(p: PackedVector2Array) -> Array:
	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	var mid := box.get_center()
	var d := (Vector2.DOWN if box.size.x > box.size.y else Vector2.RIGHT) * 900.0
	var out := []
	for side: Vector2 in [d.orthogonal(), -d.orthogonal()]:
		out.append_array(Geometry2D.intersect_polygons(p, PackedVector2Array([mid - d, mid + d, mid + d + side, mid - d + side])))
	return out

## Cuts at one notch after another, each time so that as much as possible is left.
static func _unnotched(p: PackedVector2Array) -> PackedVector2Array:
	p = p.duplicate()
	while p.size() > 3:
		var notches := []
		var sum := 0.0
		for i in p.size():
			sum += p[i].cross(p[(i + 1) % p.size()])
		for i in p.size():
			var u := p[i] - p[i - 1]
			var v := p[(i + 1) % p.size()] - p[i]
			var bent := u.normalized().cross(v.normalized()) * signf(sum)
			if bent < -0.02:
				notches.append([bent * minf(u.length(), v.length()), p[i], u, v])
		if notches.is_empty():
			break
		notches.sort_custom(func(a, c): return a[0] < c[0])
		var best := PackedVector2Array()
		var most := 0.0
		for i in mini(notches.size(), 8):
			var at: Vector2 = notches[i][1]
			var ways := [notches[i][2], notches[i][3], notches[i][2] + notches[i][3]]
			for j in mini(notches.size(), 4):
				if j != i:
					ways.append(notches[j][1] - at)
			for way: Vector2 in ways:
				var d := way.normalized() * 900.0
				var n := d.orthogonal()
				for side: Vector2 in [n, -n]:
					for r in Geometry2D.intersect_polygons(p, PackedVector2Array([at - d, at + d, at + d + side, at - d + side])):
						var left := area(r)
						if left > most and left < area(p) - 0.6:
							most = left
							best = r
		if best.is_empty(): # too slight to be worth a cut
			p.remove_at(p.find(notches[0][1]))
		elif most < FIELD_LEAST:
			return PackedVector2Array()
		else:
			p = best
	return p

## Rounds off a shape without notches: the corners that matter least go, until few are left.
static func _plain(p: PackedVector2Array) -> PackedVector2Array:
	var f := p.duplicate()
	while f.size() > 3:
		var least := INF
		var at := 0
		for i in f.size():
			var loss := absf((f[i] - f[i - 1]).cross(f[(i + 1) % f.size()] - f[i])) * 0.5
			if loss < least:
				least = loss
				at = i
		if f.size() <= CORNERS and least > 12.0:
			break
		f.remove_at(at)
	return f

## Land that nobody ploughs: a tree or a clump of bamboo here and there.
static func _grass(b: CityBuilder, p: PackedVector2Array) -> void:
	if p.size() < 3 or area(p) < 5.0:
		return
	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	for i in clampi(roundi(area(p) / 110.0), 1, 9):
		var at := box.position + Vector2(b.rng.randf(), b.rng.randf()) * box.size
		if Geometry2D.is_point_in_polygon(at, p):
			_patch(b, at)

## A corner too small to plough.
static func _patch(b: CityBuilder, p: Vector2) -> void:
	var r := b.rng.randf()
	if not b._off_road(p, 1.6):
		return
	if r < 0.3:
		tree(b, "bamboo", p, b.rng.randf_range(0.7, 1.0))
	elif r < 0.45:
		_banana(b, p)
	elif r < 0.6:
		tree(b, "areca", p)
	elif r < 0.72:
		tree(b, "longan", p, 0.7)
	elif r < 0.8:
		tree(b, "jackfruit", p, 0.8)
	elif r < 0.88:
		b.plant(p, b.rng.randf_range(0.5, 0.85))

static func _paddy(b: CityBuilder, k: MeshKit, ponds: MeshKit, f: PackedVector2Array, crop := "") -> void: # a crop from Lands.CROPS, or whatever its neighbours have
	var rng := b.rng
	var c := Vector2.ZERO
	var long := Vector2.ZERO
	var box := Rect2(f[0], Vector2.ZERO)
	for i in f.size():
		c += f[i] / f.size()
		box = box.expand(f[i])
	for i in f.size(): # rows run along the longest way through it
		var q := f[i] - f[(i + f.size() / 2) % f.size()]
		if q.length() > long.length():
			long = q
	# neighbouring fields are sown together, so the colour runs in broad patches
	var phase := sin(c.x * 0.021) + sin(c.y * 0.017 + 1.3) + rng.randf_range(-0.35, 0.35)
	var flooded := phase > 1.25
	var age := clampi(int((phase + 2.0) / 3.3 * RICE.size()), 0, RICE.size() - 1)
	if crop != "":
		age = 4 if crop == "rice_ripe" else 0
	var col := Color(RICE[age])
	if crop != "":
		flooded = crop == "paddy"
		col = Lands.KINDS[crop].color
	for bank in Geometry2D.offset_polygon(f, BUND * 0.7): # bare earth where people walk and ride
		var t := Geometry2D.triangulate_polygon(bank)
		for i in range(0, t.size(), 3):
			k.tri(b.v3(bank[t[i]], 0.04), b.v3(bank[t[i + 1]], 0.04), b.v3(bank[t[i + 2]], 0.04), Vector3.UP, TRODDEN)
	var tris := Geometry2D.triangulate_polygon(f)
	for i in range(0, tris.size(), 3):
		(ponds if flooded else k).tri(b.v3(f[tris[i]], 0.06), b.v3(f[tris[i + 1]], 0.06), b.v3(f[tris[i + 2]], 0.06), Vector3.UP, Color.WHITE if flooded else col.darkened(0.2).lerp(WET, 0.62)) # water between the rows
	var shoots := Color("8cc84e") if flooded else col
	var x := long.normalized()
	var y := x.orthogonal()
	var far := box.size.length()
	var tall: float = SEEDLINGS if flooded else GROWN[age]
	b.sow(f, box, tall)
	var gap := WET_ROW if flooded else ROW
	for i in range(-ceili(far / gap), ceili(far / gap) + 1):
		var at := c + y * i * gap
		for bit in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([at - x * far, at + x * far]), f): # ends where the field does
			var from: Vector2 = bit[0]
			var to: Vector2 = bit[-1]
			var long_way := from.distance_to(to)
			if long_way < 0.3:
				continue
			var n := ceili(long_way / ROW_PIECE)
			for j in n:
				b.put("rice", from.lerp(to, (j + 0.5) / n), 0.0, Vector3(long_way / n, tall, 1), y, Color(shoots.r, shoots.g, shoots.b, posmod(i, 2)))
	for i in ceili(area(f) / 500.0):
		_life(b, f, c)

## Somebody at work, or something grazing.
static func _life(b: CityBuilder, f: PackedVector2Array, c: Vector2) -> void:
	var rng := b.rng
	var r := rng.randf()
	var spot := func() -> Vector2:
		for i in 8:
			var p := c + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
			if Geometry2D.is_point_in_polygon(p, f):
				return p
		return f[0]
	if r < 0.1:
		for i in rng.randi_range(1, 4): # bent over, planting or cutting
			b.put("farmer", spot.call(), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, rng.randf()))
	elif r < 0.15:
		b.put("buffalo", spot.call(), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, 0))
	elif r < 0.19:
		for i in 5: # egrets
			b.put("egret", spot.call(), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, 0))
	elif r < 0.22: # an ancestor's grave on the bund
		b.block(f[0].move_toward(c, 1.6), 0.35, Vector3(1.2, 0.7, 1.8), Vector2.DOWN, Color("d8d4c8"))
		b.block(f[0] - Vector2(0, 0.7), 0.85, Vector3(0.9, 0.7, 0.2), Vector2.DOWN, Color("b8b2a4"))

## Bát Tràng fires pottery: brick kilns with tall chimneys, pots stacked outside.
const KILNS := [[588, 116], [630, 104], [560, 60]]
static func _kiln(b: CityBuilder, near: Vector2) -> void:
	var c := _room(b, near, Vector2(5.0, 4.0))
	if not c.is_finite():
		return
	b._reserved.add(c, Vector2.RIGHT, Vector2(5.0, 4.0))
	b.solid.add(c, Vector2.RIGHT, Vector2(3.2, 2.2), 4.0)
	b.block(c, 1.6, Vector3(6.4, 3.2, 4.4), Vector2.DOWN, Color("a5583c"))
	b.put("drum", c + Vector2(1.8, 0), 6.0, Vector3(1.5, 6.0, 1.5), Vector2.DOWN, Color(0.6, 0.31, 0.22, 0))
	b._b.steam.add(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 2.4), b.v3(c + Vector2(1.8, 0), 9.0)), Color())
	b.block(c + Vector2(-1.2, 2.22), 0.9, Vector3(1.4, 1.8, 0.1), Vector2.DOWN, Color("e8803a"), 0.9)
	for i in 14:
		b.put("tank", c + Vector2(-4.3 + (i % 7) * 0.7, 3.2 + (i / 7) * 0.6), 0.32, Vector3(0.5, 0.64, 0.5), Vector2.DOWN, [Color(0.9, 0.9, 0.88, 0), Color(0.2, 0.35, 0.6, 0), Color(0.55, 0.32, 0.2, 0)][i % 3])

## Cây đa, giếng nước, sân đình: the communal house with its yard, lotus pond, well and banyan.
const SHRINES := [[628, -190], [560, 214], [710, 500]]
static func _shrine(b: CityBuilder, near: Vector2) -> void:
	var half := Vector2(13.0, 13.5)
	var c := _room(b, near, half)
	if not c.is_finite():
		half = Vector2(10.0, 10.5)
		c = _room(b, near, half)
		if not c.is_finite():
			return
	b._reserved.add(c, Vector2.RIGHT, half)
	var hall := c - Vector2(0, half.y - 6.2)
	b.solid.add(hall, Vector2.RIGHT, Vector2(8.2, 4.7), 6.0)
	b._claim(hall, Vector2.DOWN, 16.0, 9.0, 6.0)
	b.put("dinh", hall, 0.0, Vector3.ONE, Vector2.DOWN, Color.WHITE)
	CityBuilder.Batch.owner = -1
	var yard := hall + Vector2(0, 8.6)
	b.block(yard, 0.03, Vector3(15.0, 0.06, 7.4), Vector2.DOWN, BRICK)
	for x: float in [-1.0, 1.0]: # festival flags and stone lions
		b.block(yard + Vector2(6.6 * x, 2.6), 2.6, Vector3(0.1, 5.2, 0.1), Vector2.DOWN, Color("8a6a42"))
		b.block(yard + Vector2(6.6 * x + 0.65, 2.6), 4.5, Vector3(1.2, 1.2, 0.05), Vector2.DOWN, Color("d8342b"))
		b.block(yard + Vector2(6.6 * x + 0.65, 2.6), 4.5, Vector3(0.7, 0.7, 0.07), Vector2.DOWN, Color("f0c040"))
		b.block(yard + Vector2(3.2 * x, -2.8), 0.55, Vector3(0.6, 1.1, 0.9), Vector2.DOWN, Color("a9a294"))
	pool(b, c + Vector2(-1.5, half.y - 3.0), Vector2.RIGHT, Vector2(5.4, 2.6), 14)
	tree(b, "banyan", c + Vector2(half.x - 3.4, half.y - 4.6))
	b.put("well", c + Vector2(-half.x + 2.8, half.y - 7.6), 0.0, Vector3.ONE, Vector2.DOWN, Color.WHITE)
	b.solid.add(c + Vector2(-half.x + 2.8, half.y - 7.6), Vector2.RIGHT, Vector2(1.3, 1.3), 2.0)
	for i in 3: # old people in the shade
		b.put("folk" if i else "folk_hat", c + Vector2(half.x - 6.0 - i * 0.9, half.y - 5.0 + i * 0.6), 0.0, Vector3.ONE, Vector2.from_angle(i * 2.0), Color(0, 0, 0, b.rng.randf()))

static func _room(b: CityBuilder, near: Vector2, half: Vector2) -> Vector2:
	for r in 14:
		for i in 12:
			var p := near + Vector2.from_angle(TAU * i / 12.0) * r * 2.5
			if not b._reserved.overlaps(p, Vector2.RIGHT, half):
				return p
	return Vector2.INF

## Along the lanes: hardly any trade, but trees and a gate where the village begins.
static func furniture(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var rng := b.rng
	var fields: bool = e.name in CityData.FIELD_TRACKS
	for side: int in [-1, 1]:
		var out: Vector2 = -e.right * side
		var s := b.graph.node_trim[e.a] + 4.0
		while s < e.length - b.graph.node_trim[e.b] - 4.0:
			var p := e.at(s, (e.half + 1.3) * side)
			var kind := ""
			if b._gas.all(func(q): return q.distance_to(p) > CityBuilder.GAS_GAP) and not fields:
				kind = "xang_le"
			elif b._fixers.all(func(q): return q.distance_to(p) > CityBuilder.FIXER_GAP) and not fields:
				kind = "sua_xe"
			elif rng.randf() < 0.05:
				kind = ["tra_da", "baskets", "fruit_cart"][rng.randi() % 3]
			if kind != "":
				var size: Array = CityBuilder.STALLS[kind]
				var q := e.at(s + size[0], (e.half + 0.35 + size[1]) * side)
				if b._stall_fits(e, s, side, size[0], e.length - 2.0) and not b.solid.overlaps(q, e.dir, Vector2(size[0], size[1])) and b._off_road(q, size[1] + 0.2) and b.addresses.all(func(a): return a.edge != e.id or a.side != side or absf(a.s - s - size[0]) > size[0] + 1.8):
					if not b.stalls_on.has(e.id): # beside the lane, not in it as in the old streets
						b.stalls_on[e.id] = []
					if GS.MENU.has(kind):
						b.stalls_on[e.id].append([q, e.dir, kind])
					b._put_stall(q, e.dir, out, kind, e.id)
					if kind == "xang_le":
						b._gas.append(p)
					elif kind == "sua_xe":
						b._fixers.append(p)
					s += size[0] * 2.0 + 3.0
					continue
			var clear: bool = b._off_road(p, 1.0) and not b.solid.overlaps(p, e.dir, Vector2(1.0, 1.0))
			if fields and clear and rng.randf() < 0.42: # shade on the way to the fields
				var r := rng.randf()
				if r < 0.12:
					tree(b, "kapok", p + e.right * side * 0.6, rng.randf_range(0.85, 1.1))
				elif r < 0.5:
					tree(b, "bamboo", p + e.right * side * 0.7, rng.randf_range(0.75, 1.1))
				elif r < 0.75:
					tree(b, "areca", p)
				else:
					b.plant(p, rng.randf_range(0.5, 0.9))
			elif not fields and clear and rng.randf() < 0.1:
				tree(b, "areca", p, rng.randf_range(0.8, 1.1))
			s += rng.randf_range(6.0, 12.0)
	b._wires(e)
