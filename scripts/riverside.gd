class_name Riverside
## Phúc Tân: the shanty quarter outside the dyke, on the bank of the Red River.
## Tin and plank houses along dirt lanes, stilt houses on the shore, rafts and
## sampans on the water. The roads are in CityData, like any others.

const DISTRICT := 7
const DYKE_ROADS := ["Trần Quang Khải", "Trần Khánh Dư"]
const EARTH := ["a08a68", "8d7a5e", "b59b74", "7f8a78", "9aa39a", "a7785c", "6f8792"]
const ROOF := ["8a4f35", "a0603c", "7c7f80", "94989a", "6d4a3a", "b07a4e", "5f7480"]
const CLOTH := ["d8574a", "f0ead8", "3f78c2", "e0b04a", "7fae8a", "d98ac0", "4a4e5c"]

static func here(e: RoadGraph.Edge) -> bool:
	return e.type == CityData.ALLEY and (CityData.district_of(e.pa) == DISTRICT or CityData.district_of(e.pb) == DISTRICT)

## How far east the land reaches at a given z.
static func shore(z: float) -> float:
	var b := CityData.BANK
	for i in range(0, b.size() - 2, 2):
		if z >= b[i + 1] and z <= b[i + 3]:
			return lerpf(b[i], b[i + 2], (z - b[i + 1]) / (b[i + 3] - b[i + 1]))
	return 278.0

static func build(b: CityBuilder) -> void:
	_ground(b)
	_under_bridges(b)
	_gates(b)
	_waterfront(b)

## Piers stand on dry land here.
static func _under_bridges(b: CityBuilder) -> void:
	for e in b.graph.decks:
		if not e.bridge:
			continue
		for s: float in FarBank.piers(b.graph, e):
			var p := e.at(s)
			if not CityData.across(p) and p.x < shore(p.y) + 3.0 and not CityData.in_river(p) or FarBank.dry(p) and minf(s, e.length - s) > 40.0:
				for side: float in [-1.0, 1.0]:
					b.solid.add(e.at(s, 2.6 * side), e.dir, Vector2(0.8, 0.8), 4.0)
					b._reserved.add(e.at(s, 2.6 * side), e.dir, Vector2(1.1, 1.1))
		for q in shade(b, e):
			b._reserved.add(q[0], q[1], q[2])

## The ground under a bridge where nothing can be built: all of it, but on the river bank only
## what is too low to live beneath. As [middle, axis, half size].
static func shade(b: CityBuilder, e: RoadGraph.Edge) -> Array:
	var out := []
	for i in int(e.length / 2.0):
		var s := i * 2.0 + 1.0
		var p := e.at(s)
		var bank := CityData.district_of(p) == DISTRICT
		if CityData.in_river(p) or bank and (p.x > shore(p.y) or room(b, p) >= 2.9):
			continue
		out.append([p, e.dir, Vector2(1.0, e.half + (0.5 if bank else 1.0))])
	return out

const LONG_BIEN := -232.0
## How high something at p may be before it touches a bridge.
static func room(b: CityBuilder, p: Vector2, margin := 0.0) -> float:
	var under := 99.0
	if absf(p.y - LONG_BIEN) < 3.8 + margin and p.x > 266.0:
		under = Train.TOP - Rails.THICK - Terrain.h(p)
	for e in b.graph.decks:
		var s := (p - e.pa).dot(e.dir)
		if e.bridge and absf((p - e.pa).dot(e.right)) < e.half + 0.5 + margin and s > -2.0 and s < e.length + 2.0:
			under = minf(under, minf(e.lift(maxf(0.0, s - margin)), e.lift(minf(e.length, s + margin))) - 1.3 - Terrain.h(p))
	return under

## How wide the strip of grass by the water is.
static func _green(z: float) -> float:
	return 15.0 + sin(z * 0.045) * 3.0 + sin(z * 0.17) * 1.6

static func _ground(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var pts := CityBuilder.points(CityData.BANK)
	for i in pts.size() - 1:
		var p := pts[i]
		var q := pts[i + 1]
		var n := maxi(1, ceili((q.y - p.y) / 5.0))
		for j in n:
			for m in 17: # small steps down the foot of the dyke, a stretch of earth, then grass to the water
				var c := []
				for u in [Vector2(j, m), Vector2(j, m + 1), Vector2(j + 1, m + 1), Vector2(j + 1, m)]:
					var on := p.lerp(q, u.x / n)
					var from := CityData.dyke(on.y) + 12.4
					var inland: float = minf(from + minf(u.y, 13.0) * 2.0, on.x)
					var at := Vector2(inland if u.y < 14 else maxf(inland, on.x - [_green(on.y) + 2.5, _green(on.y), _green(on.y) * 0.5, 0.0][int(u.y) - 14]), on.y)
					c.append(b.v3(at, 0.008 + Terrain.h(at)))
				var left: float = p.lerp(q, (j + 0.5) / n).x - (c[0].x + c[1].x) * 0.5
				var col := Color("8d7a5c")
				if left < _green(p.lerp(q, (j + 0.5) / n).y) + 2.6:
					col = Color("80814f") if left > _green(p.lerp(q, (j + 0.5) / n).y) else Color("6f9143") if left > 5.0 else Color("64883f")
				k.quad(c[0], c[1], c[2], c[3], Vector3.UP, col)
		var out := (q - p).orthogonal().normalized()
		if out.x < 0.0:
			out = -out
		k.quad(b.v3(p), b.v3(p + out * 5.0, -0.8), b.v3(q + out * 5.0, -0.8), b.v3(q), Vector3.UP, Color("5f7440"))
		# a revetment of bamboo and sandbags, which also keeps bikes out of the river
		var mid := (p + q) * 0.5
		var dir := (q - p).normalized()
		var l := p.distance_to(q)
		b.solid.add(mid, dir, Vector2(l * 0.5 + 0.3, 0.4), 0.7)
		b.landmark(mid, 0.2, Vector3(l, 0.4, 0.7), out, Color("9a8a68"))
		var s := 1.0
		while s < l:
			b.block(p + dir * s, 0.5, Vector3(0.12, 1.0, 0.12), out, Color("a68f58"))
			s += 2.2
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)

## Cửa khẩu: openings in the dyke wall, with steel posts and a name over the top.
static func _gates(b: CityBuilder) -> void:
	for e in b.graph.streets:
		if not here(e):
			continue
		for n in [e.a, e.b]:
			var road := gate_road(b.graph, n)
			if road == null:
				continue
			var out := e.dir if n == e.a else -e.dir
			var side := out.orthogonal()
			var at: Vector2 = b.graph.nodes[n] + out * (road.half + RoadGraph.WALK[road.type] + 0.5)
			for f: float in [-1.0, 1.0]:
				var p := at + side * f * 2.9
				b.block(p, 2.2, Vector3(0.6, 4.4, 1.2), out, Color("8f8a80"))
				b.solid.add(p, side, Vector2(0.3, 0.6), 4.4)
			b.block(at, 4.5, Vector3(6.4, 0.5, 0.5), out, Color("6e6a61"))
			for f: float in [-1.0, 1.0]:
				b._sign(e.name.to_upper(), at + out * 0.3 * f, 4.5, 3.4, 0.8, out * f)

## The dyke road a junction belongs to if a lane of the quarter leaves it, else null.
static func gate_road(g: RoadGraph, n: int) -> RoadGraph.Edge:
	var lane := false
	var road: RoadGraph.Edge = null
	for ei in g.node_edges[n]:
		if g.edges[ei].name in DYKE_ROADS:
			road = g.edges[ei]
		elif here(g.edges[ei]):
			lane = true
	return road if lane else null

## Shacks shoulder to shoulder along a lane.
static func frontage(b: CityBuilder, e: RoadGraph.Edge, side: int) -> void:
	var out := -e.right * side
	var line: float = e.half + RoadGraph.WALK[e.type]
	var s := 1.0
	while s < e.length - 2.6:
		var w := minf(b.rng.randf_range(2.8, 5.2), e.length + 0.5 - s)
		var placed := false
		for depth: float in [b.rng.randf_range(5.0, 7.5), 4.0, 2.8]:
			var set_back := b.rng.randf_range(0.0, 0.35)
			var c := e.at(s + w * 0.5, (line + set_back + depth * 0.5) * side)
			if c.x + 2.0 > shore(c.y) or room(b, c, 3.0) < 2.9 or b._reserved.overlaps(c, e.dir, Vector2(w * 0.5 - 0.03, depth * 0.5 - 0.03)):
				continue
			shack(b, c, out, w, depth)
			var key := e.name + str(side)
			b._numbers[key] = b._numbers.get(key, (2 if side == 1 else 1) - 2) + 2
			if s + w * 0.5 > 4.0 and s + w * 0.5 < e.length - 4.0:
				b.addresses.append({"edge": e.id, "s": s + w * 0.5, "side": side, "no": b._numbers[key],
					"label": "%d %s" % [b._numbers[key], e.name], "stop": e.at(s + w * 0.5, (e.half - 1.0) * side),
					"door": e.at(s + w * 0.5, 1.5 * side), "out": out, "district": DISTRICT})
			placed = true
			break
		s += w + (b.rng.randf_range(0.0, 0.5) if placed else -1.4)
		if placed and b.rng.randf() < 0.12:
			_washing(b, e, s)

## One dwelling: patched walls, a rusty lean-to roof and whatever holds it down.
static func shack(b: CityBuilder, c: Vector2, out: Vector2, w: float, depth: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var head := room(b, c, maxf(w, depth) * 0.5)
	var storeys := 2 if rng.randf() < 0.3 and head > 7.0 else 1
	var hh := minf(rng.randf_range(2.4, 2.9) + (2.4 if storeys == 2 else 0.0), head - 0.8)
	b._reserved.add(c, along, Vector2(w * 0.5, depth * 0.5))
	b.solid.add(c, along, Vector2(w * 0.5, depth * 0.5), hh)
	CityBuilder.Batch.level = b._level(c + out * depth * 0.5, c, out, w, depth)
	b._claim(c, out, w, depth, hh)
	var col := b._pick(EARTH)
	b.put("house", c, hh * 0.5, Vector3(w, hh, depth), out, Color(col.r, col.g, col.b, 10.0 + rng.randf_range(0.05, 0.95)))
	_roof(b, c, out, w, depth, hh)
	var front := c + out * depth * 0.5
	if rng.randf() < 0.6: # a tarpaulin or tin flap over the door
		var bs := CityBuilder.facing(out) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.4))
		var flap := b._pick(["2c6bb0", "2c6bb0", "8a4f35", "7c7f80", "c98a3a"])
		b._b.cube.add(Transform3D(bs.scaled_local(Vector3(w * 0.8, 0.05, 0.9)), b.v3(front + out * 0.4, 2.2)), Color(flap.r, flap.g, flap.b, 0))
	if storeys == 2 and rng.randf() < 0.7: # a plank gallery upstairs
		b.block(front + out * 0.35, 2.55, Vector3(w * 0.9, 0.1, 0.75), out, Color("6b5236"))
		b.block(front + out * 0.68, 3.05, Vector3(w * 0.9, 0.08, 0.06), out, Color("7d6242"))
		for i in 4:
			b.block(front + out * 0.68 + along * w * (i - 1.5) * 0.28, 2.8, Vector3(0.06, 0.5, 0.06), out, Color("7d6242"))
			if rng.randf() < 0.5:
				b.block(front + out * 0.72 + along * w * (i - 1.5) * 0.26, 2.72, Vector3(0.42, 0.55, 0.04), out, b._pick(CLOTH))
	if rng.randf() < 0.25 and head > 9.0: # aerial on a bamboo pole
		b.block(c + along * w * 0.3, hh + 1.3, Vector3(0.07, 2.6, 0.07), out, Color("a68f58"))
		b.block(c + along * w * 0.3, hh + 2.4, Vector3(1.0, 0.05, 0.05), out, Color("b9bcc2"))
		b.block(c + along * w * 0.3, hh + 2.15, Vector3(0.7, 0.05, 0.05), out, Color("b9bcc2"))
	CityBuilder.Batch.owner = -1
	CityBuilder.Batch.level = NAN

static func _roof(b: CityBuilder, c: Vector2, out: Vector2, w: float, depth: float, hh: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var n := rng.randi_range(2, 3)
	var lean := rng.randf_range(0.06, 0.16) * (1.0 if rng.randf() < 0.7 else -1.0)
	for i in n: # odd sheets of corrugated iron, no two alike
		var bs := CityBuilder.facing(out) * Basis(Vector3.RIGHT, lean + rng.randf_range(-0.02, 0.02))
		var at := c + along * w * ((i + 0.5) / n - 0.5)
		var col := b._pick(ROOF).lightened(rng.randf_range(-0.08, 0.08))
		b._b.cube.add(Transform3D(bs.scaled_local(Vector3(w / n + 0.16, 0.06, depth + 0.7)), b.v3(at, hh + absf(lean) * depth * 0.5 + 0.03 * i)), Color(col.r, col.g, col.b, 0))
	var top := hh + absf(lean) * depth * 0.5 + 0.12
	if rng.randf() < 0.35: # a blue sheet where it leaks
		var bs := CityBuilder.facing(out) * Basis(Vector3.RIGHT, lean)
		b._b.cube.add(Transform3D(bs.scaled_local(Vector3(w * 0.45, 0.05, depth * 0.5)), b.v3(c + along * w * 0.15, top)), Color(0.17, 0.42, 0.69, 0))
	for i in rng.randi_range(1, 3): # tyres and bricks against the wind
		var p := c + along * w * rng.randf_range(-0.35, 0.35) + out * depth * rng.randf_range(-0.12, 0.12)
		if rng.randf() < 0.5:
			b.put("tank", p, top + 0.08, Vector3(0.62, 0.16, 0.62), out, Color(0.13, 0.13, 0.14, 0))
		else:
			b.block(p, top + 0.08, Vector3(0.3, 0.14, 0.18), out, Color("9c5236"))

## Washing strung across the lane.
static func _washing(b: CityBuilder, e: RoadGraph.Edge, s: float) -> void:
	if s > e.length - 1.0:
		return
	b._cable(e.at(s, -2.5), 2.9, e.at(s, 2.5), 2.9, 0.2)
	for i in 6:
		var lat := -1.8 + i * 0.72
		b.block(e.at(s, lat), 2.42 - sin((i + 0.5) / 6.0 * PI) * 0.15, Vector3(0.5, b.rng.randf_range(0.5, 0.8), 0.04), e.dir, b._pick(CLOTH))

## Shacks, plots and heaps in the ground between the lanes.
static func infill(b: CityBuilder) -> void:
	var rng := b.rng
	for gz in range(-360, 556, 7):
		for gx in range(258, 356, 7):
			var p := Vector2(gx + rng.randf_range(-1.2, 1.2), gz + rng.randf_range(-1.2, 1.2))
			var edge := shore(p.y)
			if CityData.district_of(p) != DISTRICT or p.x > edge - 4.5:
				continue
			var e := b.graph.edges[b.graph.locate(p).edge]
			if room(b, p, 3.0) < 2.9:
				continue
			var half := Vector2(rng.randf_range(1.8, 2.8), rng.randf_range(1.8, 2.8))
			if b._reserved.overlaps(p, e.dir, half + Vector2(0.2, 0.2)):
				half = Vector2(1.2, 1.2)
				if b._reserved.overlaps(p, e.dir, half):
					continue
			if half.x > 1.5 and p.x < edge - _green(p.y) - half.x and rng.randf() < 0.7:
				shack(b, p, e.right, half.x * 2.0, half.y * 2.0)
			else:
				b._reserved.add(p, e.dir, half)
				_yard(b, p, e.dir, half, p.x > edge - _green(p.y))
	_verdure(b)

## Reeds at the water, and trees, bamboo, bananas and long grass on the strip behind.
static func _verdure(b: CityBuilder) -> void:
	var rng := b.rng
	var z := -362.0
	while z < 570.0:
		var x := shore(z)
		z += 0.75
		if CityData.district_of(Vector2(x - 3.0, z)) != DISTRICT:
			continue
		for i in 2: # on the slope and in the shallows
			if rng.randf() < 0.72:
				var out := rng.randf_range(0.6, 4.6)
				_reed(b, Vector2(x + out, z + rng.randf_range(-0.4, 0.4)), -0.16 * out, 1.35)
		for i in 2:
			var p := Vector2(x - rng.randf_range(0.9, _green(z)), z + rng.randf())
			var way := b.graph.edges[b.graph.locate(p).edge]
			if Geometry2D.get_closest_point_to_segment(p, way.pa, way.pb).distance_to(p) < way.half + 0.9:
				continue
			var roll := rng.randf()
			var tall := room(b, p, 3.5) > 20.0
			if roll < 0.1 and tall and not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(1.0, 1.0)):
				b._reserved.add(p, Vector2.RIGHT, Vector2(1.0, 1.0))
				b.solid.add(p, Vector2.RIGHT, Vector2(0.3, 0.3), 2.0)
				if roll < 0.045:
					b.plant(p, rng.randf_range(0.8, 1.2))
				else:
					b._b["bamboo" if roll < 0.075 else "papaya"].add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.05)), b.v3(p)), Color.WHITE)
			elif roll < 0.18 and room(b, p, 2.0) > 5.0 and not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(0.7, 0.7)):
				b._reserved.add(p, Vector2.RIGHT, Vector2(0.7, 0.7))
				b.solid.add(p, Vector2.RIGHT, Vector2(0.25, 0.25), 2.0)
				b._b.banana.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), b.v3(p)), Color.WHITE)
			elif roll < 0.75 and not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(0.4, 0.4)):
				_reed(b, p, 0.0, 0.62)

static func _reed(b: CityBuilder, p: Vector2, y: float, size: float) -> void:
	b._b.reeds.add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * size * b.rng.randf_range(0.75, 1.25)), b.v3(p, y)), Color.WHITE)

## Open ground: vegetables and bananas by the water, salvage elsewhere.
static func _yard(b: CityBuilder, p: Vector2, dir: Vector2, half: Vector2, green := false) -> void:
	var rng := b.rng
	var side := dir.orthogonal()
	var r := rng.randf() * (0.7 if green else 1.0) # no salvage by the water
	if r < 0.45:
		b.block(p, 0.04, Vector3(half.x * 2.0, 0.08, half.y * 2.0), side, Color("5d4a34"))
		for i in 3:
			b.block(p + side * half.y * (i - 1) * 0.62, 0.17, Vector3(half.x * 1.8, 0.26, 0.4), side, [Color("5fa03a"), Color("7dbb45"), Color("3f7d34")][(i + int(r * 40.0)) % 3])
	elif r < 0.7:
		b._b.banana.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), b.v3(p)), Color.WHITE)
		b.solid.add(p, dir, Vector2(0.25, 0.25), 2.0)
	else: # sorted salvage: cardboard, bottles, drums
		b.solid.add(p, dir, half * 0.7, 1.0)
		for i in 5:
			var at := p + dir * rng.randf_range(-0.6, 0.6) * half.x + side * rng.randf_range(-0.6, 0.6) * half.y
			b.block(at, 0.3, Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0.4, 0.8), 0.7), dir.rotated(rng.randf()), b._pick(["b08a5a", "c9a878", "8f8f88", "6d8fa8", "7c5a3c"]))
		b.put("tank", p + dir * half.x * 0.5, 0.45, Vector3(0.6, 0.9, 0.6), dir, Color(0.16, 0.38, 0.66, 0))

## Stilt houses along the shore, then rafts and sampans further out.
static func _waterfront(b: CityBuilder) -> void:
	var rng := b.rng
	var z := -330.0
	while z < 535.0:
		var x := shore(z)
		if room(b, Vector2(x, z), 4.0) < 9.0: # the next pier stands there
			z += 3.0
			continue
		if rng.randf() < 0.62:
			var w := rng.randf_range(3.4, 5.0)
			_on_water(b, Vector2(x + 4.2, z), w, 4.6, 0.55, true)
			z += w + rng.randf_range(1.0, 4.0)
		else:
			_boat(b, Vector2(x + 7.0, z + 2.0))
			z += rng.randf_range(6.0, 9.0)
	for i in 48:
		var at := Vector2(0, rng.randf_range(-320.0, 530.0))
		at.x = shore(at.y) + rng.randf_range(17.0, 40.0)
		if room(b, at, 4.0) < 9.0:
			continue
		if i % 2 == 0:
			_on_water(b, at, rng.randf_range(4.0, 6.0), rng.randf_range(4.0, 5.5), -0.1, false)
		else:
			_boat(b, at)

static func _boat(b: CityBuilder, p: Vector2) -> void:
	b._b.sampan.add(Transform3D(Basis(Vector3.UP, b.rng.randf_range(-0.5, 0.5)), b.v3(p, -0.6)), Color.WHITE)

## A hut above the river: on poles when `stilts`, else afloat on oil drums.
static func _on_water(b: CityBuilder, p: Vector2, w: float, depth: float, deck: float, stilts: bool) -> void:
	var rng := b.rng
	var out := Vector2.LEFT
	b.block(p, deck, Vector3(w + 1.2, 0.14, depth + 1.4), out, Color("6b5236"))
	for sx: float in [-0.5, 0.0, 0.5]:
		for sz: float in [-0.5, 0.5]:
			var at := p + Vector2(sz * (depth + 0.8), sx * (w + 0.6))
			if stilts:
				b.block(at, deck * 0.5 - 0.6, Vector3(0.16, deck + 1.6, 0.16), out, Color("5a4630"))
			else:
				b.put("tank", at, deck - 0.36, Vector3(0.7, 0.6, 0.7), out, Color(0.16, 0.38, 0.66, 0) if rng.randf() < 0.7 else Color(0.62, 0.3, 0.2, 0))
	var hh := rng.randf_range(2.2, 2.7)
	var col := b._pick(EARTH)
	b.put("house", p, deck + hh * 0.5, Vector3(w, hh, depth), out, Color(col.r, col.g, col.b, 10.0 + rng.randf_range(0.05, 0.95)))
	_roof(b, p, out, w, depth, deck + hh)
	if stilts: # gangplank to the bank
		b.block(p + out * (depth * 0.5 + 1.5), deck * 0.7, Vector3(0.7, 0.08, 2.4), out, Color("8a6a42"))
	elif rng.randf() < 0.6:
		for i in 3:
			b.block(p + Vector2(-depth * 0.5 - 0.5, (i - 1) * 0.8), deck + 1.3, Vector3(0.5, 0.6, 0.04), out, b._pick(CLOTH))
