class_name Flyover
## The light steel bridges that carry bikes and cars over a busy junction.
## RoadGraph adds them as roads of their own; this draws one and puts up its pillars.

const RED := Color("d23a2c")
const WHITE := Color("f1efe6")
const STEEL := Color("5f6f7c")
const STONE := Color("a9a69c")
const THICK := 0.5
const CLEAR := 2.6                 ## deck height from which a rider fits underneath

static func build(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var k := MeshKit.new()
	var w := e.half
	var step := 1.5
	var n := ceili(e.length / step)
	step = e.length / n
	for i in n:
		var s0 := i * step
		var s1 := s0 + step
		var y0 := e.lift(s0) + 0.035
		var y1 := e.lift(s1) + 0.035
		_slab(k, e, s0, s1, -w, w, y0, y1, Color("53555b"))
		if i % 3 == 0:
			_slab(k, e, s0, s1, -0.07, 0.07, y0 + 0.025, y1 + 0.025, Color("d9d6c8"))
		var paint := RED if i % 2 else WHITE
		for side: float in [-1.0, 1.0]:
			var a := e.at(s0, w * side)
			var c := e.at(s1, w * side)
			var o := e.at(s0, (w + 0.3) * side)
			var q := e.at(s1, (w + 0.3) * side)
			var out := Vector3(e.right.x, 0, e.right.y) * side
			var top := 0.42
			k.quad(_v(a, y0), _v(c, y1), _v(c, y1 + top), _v(a, y0 + top), -out, paint)
			k.quad(_v(a, y0 + top), _v(c, y1 + top), _v(q, y1 + top), _v(o, y0 + top), Vector3.UP, paint)
			# the ramps are solid walls, the span a steel girder
			var low := minf(y0, y1)
			var solid_wall := low < CLEAR
			var f0 := 0.0 if solid_wall else y0 - THICK
			var f1 := 0.0 if solid_wall else y1 - THICK
			k.quad(_v(o, f0), _v(q, f1), _v(q, y1), _v(o, y0), out, STONE if solid_wall else STEEL)
			k.quad(_v(o, y0), _v(q, y1), _v(q, y1 + top), _v(o, y0 + top), out, paint)
			if i > 1 and i < n - 2: # railing
				_rod(k, _v(o.lerp(a, 0.5), y0 + top), _v(o.lerp(a, 0.5), y0 + 1.05), 0.06, STEEL)
				for up in [0.72, 1.05]:
					_rod(k, _v(o.lerp(a, 0.5), y0 + up), _v(q.lerp(c, 0.5), y1 + up), 0.06, Color("c3cad0"))
			if i % 8 == 4 and i > 4 and i < n - 5: # flags along the parapet
				var foot := _v(o.lerp(a, 0.5), y0 + 1.0)
				_rod(k, foot, foot + Vector3(0, 2.1, 0), 0.05, Color("d8d8d4"))
				var on := e.way(s0)
				var along := Vector3(on.x, 0, on.y)
				var at := foot + Vector3(0, 1.75, 0) + along * 0.5
				var turn := Basis.looking_at(along, Vector3.UP)
				k.box(at, Vector3(0.04, 0.62, 0.95), Color("da251d"), Vector2(0, 0.15), turn)
				k.star(at, 0.22, 0.08, Color("ffdf2b"), Vector2(0, 0.3), turn * Basis(Vector3.UP, PI / 2))
		if minf(y0, y1) >= CLEAR:
			k.quad(_v(e.at(s0, -w - 0.3), y0 - THICK), _v(e.at(s1, -w - 0.3), y1 - THICK), _v(e.at(s1, w + 0.3), y1 - THICK), _v(e.at(s0, w + 0.3), y0 - THICK), Vector3.DOWN, STEEL.darkened(0.25))
		elif minf(e.lift(s0 - step), e.lift(s1 + step)) < CLEAR and maxf(e.lift(s0 - step), e.lift(s1 + step)) >= CLEAR: # the end wall of the ramp
			var s := s1 if s0 < e.length * 0.5 else s0
			var out := e.dir * (1.0 if s0 < e.length * 0.5 else -1.0)
			k.quad(_v(e.at(s, -w - 0.3), 0.0), _v(e.at(s, w + 0.3), 0.0), _v(e.at(s, w + 0.3), e.lift(s)), _v(e.at(s, -w - 0.3), e.lift(s)), Vector3(out.x, 0, out.y), STONE)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.position.y = e.base
	var deck := b.begin_deck(e.pa, e.dir, e.length, w + 0.3, e)
	b.sheet(deck, mi)
	b.add_child(mi)
	# what a bike down below runs into
	var s := 3.0
	while s < e.length - 3.0:
		if e.lift(s) < CLEAR + 0.1:
			b.solid.add(e.at(s), e.way(s), Vector2(0.5, w + 0.25), 1.5)
		s += 1.0
	_pillars(b, e)
	b.end_sight()
	for end: float in [1.0, -1.0]:
		var at := 5.0 if end > 0.0 else e.length - 5.0
		var p := e.at(at, (w + 0.15) * end)
		b.block(p, 1.6, Vector3(0.1, 3.2, 0.1), e.way(at), Color("9aa0a6"))
		b._plaque("#" + e.name, p, 3.0, 2.6, 0.55, e.way(at))

## Steel T-pillars on planted islands, clear of the road that crosses below.
static func _pillars(b: CityBuilder, e: RoadGraph.Edge) -> void:
	if e.bow != 0.0: # it leaves the middle of the road, so it only stands there next to its ramps
		_pillar(b, e, 31.0)
		_pillar(b, e, e.length - 31.0)
		var mid := e.length * 0.5
		var y := e.lift(mid) - THICK
		var away := -e.right * signf(e.bow)
		var leg := e.at(mid) + away * LEG
		b.landmark(leg, y * 0.5, Vector3(0.8, y, 0.8), e.dir, STEEL)
		b.landmark(leg - away * (LEG * 0.5 + 0.4), y - 0.25, Vector3(LEG + 1.6, 0.5, 0.8), e.dir, STEEL)
		b.landmark(leg, 0.25, Vector3(1.3, 0.5, 1.3), e.dir, Color("e8e4d8"))
		b.solid.add(leg, e.dir, Vector2(0.65, 0.65), 1.5)
		return
	var s := 0.0
	while s < e.length:
		s += 1.0
		if e.lift(s) < CLEAR + 0.6:
			continue
		var p := e.at(s)
		var clear := true
		for ei in b.graph.near(p):
			var o := b.graph.edges[ei]
			if absf(o.dir.dot(e.dir)) < 0.9 and Geometry2D.get_closest_point_to_segment(p, o.pa, o.pb).distance_to(p) < o.half + 2.4:
				clear = false
		if not clear:
			continue
		_pillar(b, e, s)
		s += 14.0

static func _pillar(b: CityBuilder, e: RoadGraph.Edge, s: float) -> void:
	var p := e.at(s)
	var on := e.way(s)
	var y := e.lift(s) - THICK
	b.landmark(p, y * 0.5, Vector3(0.7, y, 0.7), on, STEEL)
	b.landmark(p, y - 0.2, Vector3(e.half * 1.8, 0.4, 0.8), on, STEEL)
	b.solid.add(p, on, Vector2(1.7, 1.1), 1.5)
	b.landmark(p, 0.14, Vector3(2.2, 0.28, 3.4), on, Color("e8e4d8"))
	b.landmark(p, 0.32, Vector3(1.8, 0.2, 3.0), on, Color("4f8a3c"))
	for i in 4:
		var q := p + on * (1.05 if i % 2 else -1.05) + on.orthogonal() * (0.5 if i < 2 else -0.5)
		b.landmark(q, 0.55, Vector3(0.6, 0.4, 0.6), on, [Color("d8432e"), Color("e8b83a"), Color("5fa03a"), Color("d98ac0")][i])

const LEG := 4.3                   ## a bent one leans on a leg at the kerb, this far from its middle

## No trees or stalls on the pavement a bent flyover passes over.
static func keep_clear(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var s := BEND_FROM
	while s < e.length - BEND_FROM:
		b.vistas.add(e.at(s) - e.right * signf(e.bow) * 1.5, e.dir, Vector2(1.6, e.half + 3.0))
		s += 3.0

const BEND_FROM := 24.0

static func _slab(k: MeshKit, e: RoadGraph.Edge, s0: float, s1: float, l0: float, l1: float, y0: float, y1: float, col: Color) -> void:
	k.quad(_v(e.at(s0, l0), y0), _v(e.at(s1, l0), y1), _v(e.at(s1, l1), y1), _v(e.at(s0, l1), y0), Vector3.UP, col)

static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

static func _rod(k: MeshKit, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	Models._bar(k, a, b, w, col)
