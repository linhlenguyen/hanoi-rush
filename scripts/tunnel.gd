class_name Tunnel
## Underpasses: a flyover the other way up. The avenue dives between two walls, runs under a
## busy junction and comes up again; bikes and cars only. RoadGraph lays the road, this digs it
## and shaders/pits.gdshaderinc opens the ground.

const WALL := Color("cfc9ba")
const TILES := Color("e6e2d4")
const BLUE := Color("2f6f9c")
const DARK := Color("4a4136")
const THICK := 0.3
const SOFFIT := 0.6                ## how far below the street the ceiling is
const MARGIN := 0.06               ## the road lies this much above the ground where it begins

## Half the length of the roof: it carries the junction with its crossings.
static func roof(g: RoadGraph, e: RoadGraph.Edge) -> float:
	var most := 11.0
	for x in g.nodes.size(): # more than one, where it runs under two junctions
		var s := (g.nodes[x] - e.pa).dot(e.dir)
		if s < 26.0 or s > e.length - 26.0 or absf((g.nodes[x] - e.pa).dot(e.right)) > 4.0:
			continue
		for ei in g.node_edges[x]:
			var o := g.edges[ei]
			if o.inner > 0.0:
				most = maxf(most, absf(s - e.length * 0.5) + g.node_trim[x] + g.stop_back(x, o) + 1.2)
	return minf(most, e.length * 0.5 - 26.0)

## Where the ground opens: metres from the foot.
static func mouth(e: RoadGraph.Edge) -> float:
	var s := 0.0
	while e.lift(s) > -MARGIN - 0.02:
		s += 0.1
	return s

static func build(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var k := MeshKit.new()
	var w := e.half
	var mid := e.length * 0.5
	var from := mouth(e)
	var cuts := [0.0, from]
	var s := from
	while s < mid - e.cover - 1.4:
		s += 1.2
		cuts.append(s)
	for x: float in [mid - e.cover, mid]:
		cuts.append(x)
	for i in range(cuts.size() - 2, -1, -1):
		cuts.append(e.length - cuts[i])
	for i in cuts.size() - 1:
		var s0: float = cuts[i]
		var s1: float = cuts[i + 1]
		if s1 - s0 < 0.01:
			continue
		var y0 := e.lift(s0) + MARGIN
		var y1 := e.lift(s1) + MARGIN
		Flyover._slab(k, e, s0, s1, -w, w, y0, y1, Color("4c4e54"))
		if s0 < from - 0.01 or s1 > e.length - from + 0.01:
			continue
		Flyover._slab(k, e, s0, s1, -20.0, 20.0, y0 - 0.4, y1 - 0.4, DARK) # earth, for when the high cameras look through the street
		var covered := absf((s0 + s1) * 0.5 - mid) < e.cover
		var top := -SOFFIT if covered else 0.8
		for side: float in [-1.0, 1.0]:
			var out := Vector3(e.right.x, 0, e.right.y) * side
			var a := e.at(s0, w * side)
			var c := e.at(s1, w * side)
			var o := e.at(s0, (w + THICK) * side)
			var q := e.at(s1, (w + THICK) * side)
			_face(k, a, c, y0 - 0.1, y1 - 0.1, minf(y0 + 0.5, 0.0), minf(y1 + 0.5, 0.0), -out, Color("8f8a7e"))
			_face(k, a, c, minf(y0 + 0.5, 0.0), minf(y1 + 0.5, 0.0), minf(y0 + 2.0, minf(top, 0.0)), minf(y1 + 2.0, minf(top, 0.0)), -out, TILES)
			if y0 < -2.3 or y1 < -2.3:
				_face(k, a, c, minf(y0 + 2.0, 0.0), minf(y1 + 2.0, 0.0), minf(y0 + 2.3, minf(top, 0.0)), minf(y1 + 2.3, minf(top, 0.0)), -out, BLUE)
				_face(k, a, c, minf(y0 + 2.3, 0.0), minf(y1 + 2.3, 0.0), minf(top, 0.0), minf(top, 0.0), -out, TILES)
			if not covered: # the one parapet along the street
				var paint := Flyover.RED if i % 2 else Flyover.WHITE
				_face(k, a, c, 0.0, 0.0, top, top, -out, WALL)
				_face(k, o, q, 0.0, 0.0, 0.45, 0.45, out, WALL)
				_face(k, o, q, 0.45, 0.45, top, top, out, paint)
				k.quad(Flyover._v(a, top), Flyover._v(c, top), Flyover._v(q, top), Flyover._v(o, top), Vector3.UP, Flyover.WHITE)
	# centre line
	s = 2.0
	while s < e.length - 3.0:
		Flyover._slab(k, e, s, s + 1.2, -0.07, 0.07, e.lift(s) + MARGIN + 0.025, e.lift(s + 1.2) + MARGIN + 0.025, Color("d9d6c8"))
		s += 3.4
	# the ceiling with its lights
	var l := mid - e.cover
	var r := mid + e.cover
	k.quad(Flyover._v(e.at(l, -w), -SOFFIT), Flyover._v(e.at(r, -w), -SOFFIT), Flyover._v(e.at(r, w), -SOFFIT), Flyover._v(e.at(l, w), -SOFFIT), Vector3.DOWN, Color("a9a498"))
	k.quad(Flyover._v(e.at(l, -w), -0.1), Flyover._v(e.at(r, -w), -0.1), Flyover._v(e.at(r, w), -0.1), Flyover._v(e.at(l, w), -0.1), Vector3.UP, DARK)
	var turn := Basis.looking_at(Vector3(e.dir.x, 0, e.dir.y), Vector3.UP)
	s = l + 1.5
	while s < r - 1.0:
		for side: float in [-1.0, 1.0]:
			k.box(Flyover._v(e.at(s, 1.7 * side), -SOFFIT - 0.07), Vector3(0.4, 0.12, 1.7), Color("ffe9b8"), Vector2(0, 3.0), turn)
		s += 3.2
	for end: float in [-1.0, 1.0]: # the two portals: a beam across, and a parapet for the street above
		var at := mid + e.cover * end
		var beam := Flyover._v(e.at(at + 0.15 * end), 0.1)
		k.box(beam, Vector3(w * 2.0 + THICK * 2.0, 1.4 , 0.3), WALL, Vector2.ZERO, turn)
		for i in 8:
			k.box(Flyover._v(e.at(at + 0.31 * end, (i - 3.5) * w * 0.25), -SOFFIT + 0.13), Vector3(w * 0.25, 0.26, 0.04), Flyover.RED if i % 2 else Flyover.WHITE, Vector2(0, 0.3), turn)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = material()
	b.add_child(mi)
	var sight := b.begin_sight(e.pa + e.dir * mid)
	b._sights[-1][4] = 1.0
	var boxes := b.solid.c.size()
	for end: float in [-1.0, 1.0]: # nobody up in the street rides into the opening
		var deep := mid - e.cover
		b.solid.add(e.at(mid + end * (mid - (2.5 + deep) * 0.5)), e.dir, Vector2((deep - 2.5) * 0.5 + 0.15, w + THICK), 1.0)
	for i in range(boxes, b.solid.c.size()):
		b._sight_of[i] = sight
	CityBuilder.Batch.level = 0.0
	for end: float in [1.0, -1.0]:
		var at := mid - e.cover * end
		b._plaque("#" + e.name, e.at(at - 0.1 * end), 1.3, 5.2, 0.8, e.right, 0.14)
		var p := e.at(4.0 if end > 0.0 else e.length - 4.0, (w + 0.15) * end)
		b.block(p, 1.6, Vector3(0.1, 3.2, 0.1), e.dir, Color("9aa0a6"))
		b._plaque("#" + e.name, p, 3.0, 2.8, 0.55, e.dir)
	CityBuilder.Batch.level = NAN
	b.end_sight()

static func _face(k: MeshKit, a: Vector2, c: Vector2, a0: float, c0: float, a1: float, c1: float, out: Vector3, col: Color) -> void:
	if a1 - a0 < 0.001 and c1 - c0 < 0.001:
		return
	k.quad(Flyover._v(a, a0), Flyover._v(c, c0), Flyover._v(c, maxf(c1, c0)), Flyover._v(a, maxf(a1, a0)), out, col)

static var _mat: ShaderMaterial
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/prop.gdshader")
		_mat.set_shader_parameter("low", 1.1)
	return _mat

## Tells a ground material where the openings are, those of the canals too if it lies that high.
static func open(mat: ShaderMaterial, g: RoadGraph, canals := false) -> void:
	var at := PackedVector4Array()
	var size := PackedVector4Array()
	for e in g.decks:
		if e.under:
			var c := (e.pa + e.pb) * 0.5
			at.append(Vector4(c.x, c.y, e.dir.x, e.dir.y))
			size.append(Vector4(e.length * 0.5 - mouth(e), e.half + THICK * 0.5, e.cover, 0))
	for e in Canal.all(g) if canals else []:
		var r := Canal.reach(g, e)
		var c: Vector2 = e.at((r[0] + r[1]) * 0.5)
		at.append(Vector4(c.x, c.y, e.dir.x, e.dir.y))
		size.append(Vector4((r[1] - r[0]) * 0.5, Canal.HALF, 0, 0))
	mat.set_shader_parameter("pit_n", mini(at.size(), 16))
	at.resize(16)
	size.resize(16)
	mat.set_shader_parameter("pit_at", at)
	mat.set_shader_parameter("pit_size", size)
