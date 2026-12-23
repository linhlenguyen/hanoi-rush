class_name FarBank
## Across the Red River: villages of low houses in big gardens along crooked lanes,
## and rice fields in between. The roads and bridges are in CityData; this fills in the rest.

const DISTRICT := 8
const EDGE := 430.0                ## everything east of this is the far bank
const FIELD := 15.0                ## metres from one dyke between the paddies to the next
const TILE := ["a8513a", "9c4732", "b5603f", "8d4a3a", "7c4a3e"]
const LIME := ["e8d9a8", "d9c48e", "e6dcc4", "cfd8c0", "d8b48a", "c9cfc4"]
const RICE := ["6fae3a", "7fbb42", "5d9c38", "a9b545", "d3b34a", "c9a63e"]
const BRICK := Color("a5654a")

static func here(e: RoadGraph.Edge) -> bool:
	return not e.deck and minf(e.pa.x, e.pb.x) > EDGE

static func lane(e: RoadGraph.Edge) -> bool:
	return e.type == CityData.ALLEY and here(e)

## Where the land begins.
static func shore(z: float) -> float:
	return 497.0 + 4.0 * sin(z / 90.0)

static func build(b: CityBuilder) -> void:
	_ground(b)
	_bank(b)
	for e in b.graph.decks:
		if e.bridge:
			_bridge(b, e)

# ---------------------------------------------------------------- the ground
static func _ground(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var grass := Color("6f8a45")
	for i in range(-22, 22):
		var z0 := i * 50.0
		var z1 := z0 + 50.0
		k.quad(b.v3(Vector2(shore(z0), z0)), b.v3(Vector2(shore(z1), z1)), b.v3(Vector2(640, z1)), b.v3(Vector2(640, z0)), Vector3.UP, grass)
		k.quad(b.v3(Vector2(640, z0)), b.v3(Vector2(640, z1)), b.v3(Vector2(1300, z1)), b.v3(Vector2(1300, z0)), Vector3.UP, grass.lerp(Color("8aa04a"), 0.4))
		k.quad(b.v3(Vector2(shore(z0), z0)), b.v3(Vector2(shore(z0) - 4.0, z0), -1.0), b.v3(Vector2(shore(z1) - 4.0, z1), -1.0), b.v3(Vector2(shore(z1), z1)), Vector3.UP, Color("7d6a48"))
	_ground_mesh(b, k)
	for i in 40: # hamlets and tree lines far off
		var p := Vector2(b.rng.randf_range(860, 1150), b.rng.randf_range(-700, 700))
		if i % 2:
			b.landmark(p, 2.5, Vector3(b.rng.randf_range(20, 60), 5, 8), Vector2.RIGHT, Color("4f7538"))
		else:
			b.landmark(p, 2.0, Vector3(9, 4, 14), Vector2.RIGHT, Color(LIME[i % LIME.size()]))
			b.landmark(p, 4.6, Vector3(10, 1.4, 15), Vector2.RIGHT, Color(TILE[i % TILE.size()]))

static func _ground_mesh(b: CityBuilder, k: MeshKit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)

## A low brick wall along the water, open where the bridges land.
static func _bank(b: CityBuilder) -> void:
	var z := -345.0
	while z < 375.0:
		var to := z + 6.0
		var mid := Vector2(shore(z + 3.0) + 1.0, z + 3.0)
		var clear := true
		for r in CityData.BRIDGES:
			clear = clear and absf(mid.y - r[4]) > 6.0
		if clear:
			b.solid.add(mid, Vector2.DOWN, Vector2(3.1, 0.3), 0.8)
			b.landmark(mid, 0.35, Vector3(6.1, 0.7, 0.4), Vector2.RIGHT, Color("9a7a62"))
		z = to
	for i in 14:
		b._b.sampan.add(Transform3D(Basis(Vector3.UP, b.rng.randf_range(-0.6, 0.6)), b.v3(Vector2(shore(0) - b.rng.randf_range(8, 30), b.rng.randf_range(-320, 350)), -0.6)), Color.WHITE)

# ---------------------------------------------------------------- the bridges
const STEEL := Color("7a8b96")

static func _bridge(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var k := MeshKit.new()
	var truss: bool = e.pa.y < 0.0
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
			var a := e.at(s0, w * side)
			var c := e.at(s1, w * side)
			var o := e.at(s0, (w + 0.35) * side)
			var q := e.at(s1, (w + 0.35) * side)
			var up := Vector3(0, 0.75, 0)
			k.quad(Flyover._v(a, y0), Flyover._v(c, y1), Flyover._v(c, y1) + up, Flyover._v(a, y0) + up, -out, Color("c9c4b8"))
			k.quad(Flyover._v(a, y0) + up, Flyover._v(c, y1) + up, Flyover._v(q, y1) + up, Flyover._v(o, y0) + up, Vector3.UP, Color("dad5c8"))
			k.quad(Flyover._v(o, y0 - 1.3), Flyover._v(q, y1 - 1.3), Flyover._v(q, y1) + up, Flyover._v(o, y0) + up, out, STEEL if truss else Color("b9b4a8"))
		k.quad(Flyover._v(e.at(s0, -w - 0.35), y0 - 1.3), Flyover._v(e.at(s1, -w - 0.35), y1 - 1.3), Flyover._v(e.at(s1, w + 0.35), y1 - 1.3), Flyover._v(e.at(s0, w + 0.35), y0 - 1.3), Vector3.DOWN, STEEL.darkened(0.4))
	var bay := 9.0
	var s := 30.0
	var i := 0
	while s < e.length - 45.0:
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
		elif i % 2 == 0: # Vĩnh Tuy: lamp posts, and flags between them
			for side: float in [-1.0, 1.0]:
				var a := Flyover._v(e.at(s, (w + 0.2) * side), y)
				var inward := Vector3(e.right.x, 0, e.right.y) * -side
				Models._bar(k, a, a + Vector3(0, 6.4, 0), 0.16, Color("d8d8d4"))
				Models._bar(k, a + Vector3(0, 6.4, 0), a + Vector3(0, 6.7, 0) + inward * 2.0, 0.12, Color("d8d8d4"))
				k.box(a + Vector3(0, 6.6, 0) + inward * 2.0, Vector3(0.5, 0.14, 0.5), Color("ffe2a0"), Vector2(0, 1.6))
				k.box(a + Vector3(0, 4.4, 0) + Vector3(e.dir.x, 0, e.dir.y) * 0.6, Vector3(1.0, 0.7, 0.04), Color("da251d"), Vector2(0, 0.2))
		s += bay
		i += 1
	s = 12.0
	while s < e.length - 8.0: # piers in the river
		var y := e.lift(s) - 1.2
		for side: float in [-1.0, 1.0]:
			k.box(Flyover._v(e.at(s, 2.6 * side), y * 0.5 - 2.0), Vector3(1.5, y + 4.0, 1.5), Color("a9a498"))
		k.box(Flyover._v(e.at(s), y - 0.4), Vector3(1.9, 0.9, w * 2.0 + 0.4), Color("b8b3a6"))
		k.box(Flyover._v(e.at(s), -0.6), Vector3(3.6, 1.6, w * 2.0 + 1.0), Color("8f8a7e"))
		s += 27.0
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Models.prop_material()
	b.add_child(mi)
	for end: float in [1.0, -1.0]: # rails from the river wall to the deck, and the name
		var at := 0.0 if end > 0.0 else e.length
		for side: float in [-1.0, 1.0]:
			var mid := e.at(at - end * 1.0, (w + 0.55) * side)
			b.solid.add(mid, e.dir, Vector2(4.5, 0.25), 1.2)
			b.landmark(mid, 0.45 + (Terrain.h(mid)), Vector3(0.4, 0.9, 9.0), e.dir, Color("c9c4b8"))
		var p := e.at(at + end * 6.0, (w + 0.15) * end)
		var up := e.lift(at + end * 6.0)
		CityBuilder.Batch.level = 0.0
		b.block(p, up + 1.7, Vector3(0.12, 3.4, 0.12), e.dir, Color("9aa0a6"))
		b._sign("#" + e.name, p - e.dir * 0.08 * end, up + 3.1, 3.2, 0.62, -e.dir * end)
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
			if c.x - depth * 0.6 < shore(c.y) + 2.0 or b._reserved.overlaps(c, e.dir, Vector2(w * 0.5 - 0.05, depth * 0.5 - 0.05)):
				continue
			_plot(b, e, side, s + w * 0.5, c, out, w, depth, line)
			placed = true
			break
		s += w + rng.randf_range(0.0, 4.0) if placed else 2.5

static func _plot(b: CityBuilder, e: RoadGraph.Edge, side: int, s: float, c: Vector2, out: Vector2, w: float, depth: float, line: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	b._reserved.add(c, along, Vector2(w * 0.5, depth * 0.5))
	var front := c + out * depth * 0.5
	var hw := minf(rng.randf_range(6.5, 9.5), w - 3.0)
	var hd := rng.randf_range(4.2, 5.4)
	var shift := (w - hw) * 0.5 * rng.randf_range(-0.8, 0.8)
	var home := c - out * (depth * 0.5 - hd * 0.5 - 0.8) + along * shift
	house(b, home, out, hw, hd, 2 if rng.randf() < 0.16 else 1)
	# the brick yard in front of it, where rice is dried
	var yard := depth - hd - 2.6
	var yc := home + out * (hd * 0.5 + yard * 0.5)
	b.block(yc, 0.02, Vector3(minf(5.5, hw), 0.05, yard), out, BRICK)
	if rng.randf() < 0.35:
		b.block(yc + along * 0.6, 0.06, Vector3(2.6, 0.05, 2.4), out, Color("e0bd58"))
	# hedge or wall along the lane, with a gate opposite the door
	var gate := along * shift
	var key := e.name + str(side)
	b._numbers[key] = b._numbers.get(key, (2 if side == 1 else 1) - 2) + 2
	var gs := s + gate.dot(e.dir)
	b.addresses.append({"edge": e.id, "s": gs, "side": side, "no": b._numbers[key], "label": "%d %s" % [b._numbers[key], e.name],
		"stop": e.at(gs, (e.half - (1.3 if e.type > 0 else 1.0)) * side), "door": e.at(gs, (line + 0.1) * side), "out": out, "district": DISTRICT})
	var walled := rng.randf() < 0.35
	for f: float in [-1.0, 1.0]:
		var from := gate.dot(along) + 1.5 * f
		var to := w * 0.5 * f
		var l := absf(to - from)
		if l > 0.6:
			var mid := front - out * 0.35 + along * (from + to) * 0.5
			if walled:
				b.block(mid, 0.6, Vector3(l, 1.2, 0.22), out, Color("c9b48c"))
				b.block(mid, 1.24, Vector3(l + 0.1, 0.1, 0.34), out, Color("9c5236"))
			else:
				b.block(mid, 0.55, Vector3(l, 1.1, 0.7), out, b._pick(["4c7a36", "5a8a3c", "436b30"]))
			b.solid.add(mid, along, Vector2(l * 0.5, 0.3), 1.2)
		var post := front - out * 0.35 + along * from
		b.block(post, 0.95, Vector3(0.42, 1.9, 0.42), out, Color("d8c69a"))
		b.solid.add(post, along, Vector2(0.2, 0.2), 1.9)
		b.block(c + along * w * 0.5 * f, 0.45, Vector3(0.45, 0.9, depth - 0.8), out, b._pick(["4c7a36", "5a8a3c", "436b30"])) # and down the sides
		b.solid.add(c + along * w * 0.5 * f, along, Vector2(0.2, depth * 0.5 - 0.4), 1.0)
	garden(b, c, out, w, depth, home, hw)

## Beds, bananas, fruit trees, a pond, a haystack: whatever fits round the yard.
static func garden(b: CityBuilder, c: Vector2, out: Vector2, w: float, depth: float, home: Vector2, hw: float) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var lane := (home - c).dot(along)
	for f: float in [-1.0, 1.0]: # the ground left and right of the yard
		var x0 := lane + 3.0 * f
		var x1 := (w * 0.5 - 0.6) * f
		var room := (x1 - x0) * f
		if room < 1.2:
			continue
		var mid := (x0 + x1) * 0.5
		var y := depth * 0.5 - 2.4
		while y > -depth * 0.5 + 6.5:
			var p := c + along * mid + out * y
			var r := rng.randf()
			if r < 0.42:
				b.block(p, 0.05, Vector3(room, 0.1, 2.4), out, Color("5d4a34"))
				for i in 3:
					b.block(p + out * (i - 1) * 0.8, 0.2, Vector3(room - 0.3, 0.26, 0.42), out, b._pick(["5fa03a", "7dbb45", "3f7d34", "8fbf5a"]))
			elif r < 0.62:
				b._b.banana.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.25)), b.v3(p)), Color.WHITE)
				b.solid.add(p, along, Vector2(0.3, 0.3), 2.0)
			elif r < 0.82:
				b.plant(p, rng.randf_range(0.4, 0.62))
			elif r < 0.9 and room > 2.6:
				b.block(p, 0.03, Vector3(room, 0.06, 2.6), out, Color("55757a"))
				b.block(p + along * 0.4, 0.07, Vector3(0.7, 0.03, 0.7), out, Color("5fa03a"))
			else: # a haystack round its pole
				b.put("cone", p, 1.1, Vector3(1.9, 2.4, 1.9), out, Color(0.85, 0.71, 0.36, 0))
				b.solid.add(p, along, Vector2(0.7, 0.7), 2.0)
			y -= rng.randf_range(2.8, 3.8)
	var q := home + out * 3.4 + along * hw * 0.36
	b.put("tank", q, 0.5, Vector3(0.9, 1.0, 0.9), out, Color(0.42, 0.27, 0.18, 0)) # water jar
	if rng.randf() < 0.3:
		b.put("folk_hat", home + out * 5.0 - along * 1.2, 0.0, Vector3.ONE, out.rotated(rng.randf()), Color(0, 0, 0, rng.randf()))
	for i in rng.randi_range(0, 4): # hens
		b.put("hen", home + out * rng.randf_range(3.4, 6.0) + along * rng.randf_range(-2.0, 2.0), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, 0))

## A low village house: three bays, a deep porch and a tiled roof.
static func house(b: CityBuilder, c: Vector2, out: Vector2, w: float, d: float, storeys: int) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var hh := 2.9 if storeys == 1 else 6.0
	b.solid.add(c, along, Vector2(w * 0.5, d * 0.5), hh)
	b._claim(c, out, w, d, hh)
	var wall := b._pick(LIME)
	b.block(c, hh * 0.5, Vector3(w, hh, d), out, wall)
	var roof := b._pick(TILE)
	var turn := CityBuilder.facing(out) * Basis(Vector3.UP, PI / 2) # the ridge runs along the front
	b._b.gable.add(Transform3D(turn.scaled_local(Vector3(d + 2.0, 1.9, w + 0.8)), b.v3(c + out * 0.35, hh - 0.15)), Color(roof.r, roof.g, roof.b, 0))
	var f := c + out * (d * 0.5 + 0.02)
	for i in 3:
		var at := f + along * w * 0.3 * (i - 1)
		b.block(at, 1.05, Vector3(1.3, 2.1, 0.08), out, Color("6b4630") if i != 1 else Color("54382a"))
		b.block(at, 2.3, Vector3(1.3, 0.22, 0.08), out, Color("e8c98a"), 0.5)
	for x: float in [-0.48, -0.16, 0.16, 0.48]:
		b.block(f + out * 0.95 + along * w * x, 1.3, Vector3(0.18, 2.6, 0.18), out, Color("e6dcc4"))
	b.block(f + out * 0.6, 0.1, Vector3(w, 0.2, 1.4), out, Color("b98a6a"))
	CityBuilder.Batch.owner = -1

# ---------------------------------------------------------------- the fields
## Everything the plots left over: paddies, a few ponds, people and buffalo at work.
static func infill(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var rng := b.rng
	for spot in KILNS:
		_kiln(b, Vector2(spot[0], spot[1]))
	for spot in SHRINES:
		_shrine(b, Vector2(spot[0], spot[1]))
	for gx in range(0, 22):
		for gz in range(-24, 27):
			var c := Vector2(505.0 + (gx + 0.5) * FIELD, (gz + 0.5) * FIELD)
			var half := Vector2.ONE * (FIELD * 0.5 - 0.45)
			if c.x - half.x < shore(c.y) + 4.0:
				continue
			if b._reserved.overlaps(c, Vector2.RIGHT, half):
				for q in 4: # try the quarters: small plots of vegetables and bananas
					var p := c + Vector2(-1 if q % 2 else 1, -1 if q > 1 else 1) * FIELD * 0.25
					if not b._reserved.overlaps(p, Vector2.RIGHT, half * 0.46):
						b._reserved.add(p, Vector2.RIGHT, half * 0.46)
						_patch(b, p)
				continue
			b._reserved.add(c, Vector2.RIGHT, half)
			_paddy(b, k, c, half)
	_ground_mesh(b, k)

static func _patch(b: CityBuilder, p: Vector2) -> void:
	var r := b.rng.randf()
	if r < 0.45:
		for i in 4:
			b.block(p + Vector2(0, (i - 1.5) * 1.5), 0.18, Vector3(5.4, 0.3, 0.6), Vector2.DOWN, b._pick(["5fa03a", "7dbb45", "3f7d34", "8fbf5a"]))
	elif r < 0.7:
		for i in 2:
			b._b.banana.add(Transform3D(Basis(Vector3.UP, r * 40.0 + i), b.v3(p + Vector2(i * 2.6 - 1.3, i - 0.5))), Color.WHITE)
	elif r < 0.9:
		b.plant(p, b.rng.randf_range(0.5, 0.85))

static func _paddy(b: CityBuilder, k: MeshKit, c: Vector2, half: Vector2) -> void:
	var rng := b.rng
	# neighbouring fields are sown together, so the colour runs in broad patches
	var phase := sin(c.x * 0.021) + sin(c.y * 0.017 + 1.3) + rng.randf_range(-0.35, 0.35)
	var flooded := phase > 1.25
	var col := Color(RICE[clampi(int((phase + 2.0) / 3.3 * RICE.size()), 0, RICE.size() - 1)])
	var bed := Color("7fa3ad") if flooded else col.darkened(0.28)
	k.quad(b.v3(c + Vector2(-half.x, -half.y), 0.03), b.v3(c + Vector2(half.x, -half.y), 0.03), b.v3(c + half, 0.03), b.v3(c + Vector2(-half.x, half.y), 0.03), Vector3.UP, bed)
	var shoots := Color("8cc84e") if flooded else col
	for x in 3:
		for z in 3:
			b.put("rice", c + Vector2(x - 1, z - 1) * (FIELD / 3.0 - 0.3), 0.0, Vector3(1, 0.55 if flooded else 1.0, 1), Vector2.DOWN, Color(shoots.r, shoots.g, shoots.b, 0))
	var r := rng.randf()
	if r < 0.1:
		for i in rng.randi_range(1, 4): # bent over, planting or cutting
			b.put("farmer", c + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5)), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, rng.randf()))
	elif r < 0.15:
		b.put("buffalo", c + Vector2(rng.randf_range(-4, 4), 2.0), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, 0))
	elif r < 0.19:
		for i in 5: # egrets
			b.put("egret", c + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), 0.0, Vector3.ONE, Vector2.from_angle(rng.randf() * TAU), Color(0, 0, 0, 0))
	elif r < 0.21: # an ancestor's grave in the corner of the field
		b.block(c + half * 0.8, 0.35, Vector3(1.2, 0.7, 1.8), Vector2.DOWN, Color("d8d4c8"))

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

## The communal house of a village under its banyan tree.
const SHRINES := [[640, -186], [556, 214]]
static func _shrine(b: CityBuilder, near: Vector2) -> void:
	var c := _room(b, near, Vector2(9.0, 7.0))
	if not c.is_finite():
		return
	b._reserved.add(c, Vector2.RIGHT, Vector2(9.0, 7.0))
	b.solid.add(c - Vector2(0, 1.5), Vector2.RIGHT, Vector2(6.0, 3.0), 5.0)
	b.block(c - Vector2(0, 1.5), 1.6, Vector3(12, 3.2, 6), Vector2.DOWN, Color("8d3f2c"))
	b.block(c - Vector2(0, 1.5), 0.2, Vector3(13.4, 0.4, 7.4), Vector2.DOWN, Color("b8b0a0"))
	b._b.gable.add(Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(9.4, 3.8, 15.0)), b.v3(c - Vector2(0, 1.5), 3.0)), Color(0.56, 0.28, 0.2, 0))
	for x in 5:
		b.block(c + Vector2(-5.2 + x * 2.6, 2.2), 1.7, Vector3(0.35, 3.0, 0.35), Vector2.DOWN, Color("b8402c"))
	b.plant(c + Vector2(7.2, 4.6), 1.5)
	b.plant(c + Vector2(-7.4, 4.8), 1.1)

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
			if fields and rng.randf() < 0.3 and b._off_road(p, 1.0):
				b.plant(p, rng.randf_range(0.5, 0.9))
			s += rng.randf_range(6.0, 12.0)
	b._wires(e)
