class_name LongBien
## The two bike lanes on Long Biên bridge, hung on the outside of the trusses: the southern one is for
## riding east, the northern one for riding back. They leave the dyke road beside the railway, climb
## to the height of the rails and come down with them on the far bank.

const ROAD := "Cầu Long Biên"
const OUT := 5.6                   ## metres from the rails to the middle of a lane
const HALF := 1.3
const WEST := 270.0                ## where a lane leaves the ground, just behind the flood wall,
const EAST := 500.0                ## and where it is back on it
const CLIMB := 52.0                ## metres it takes to get up to the rails
const SWING := 10.0                ## how far the way down swings out, to stay clear of the level crossing
const PLANKS := Color("8d8a83")
const RAILS := Color("6e5a4e")

## Where a bigger road passes at that height, with x from..to, or Vector2.INF.
static func _meets(y: float, from: float, to: float) -> Vector2:
	for r in CityData.ROADS:
		if r[1] == CityData.ALLEY:
			continue
		var p := CityBuilder.points(r[2])
		for i in p.size() - 1:
			var x = Geometry2D.segment_intersects_segment(p[i], p[i + 1], Vector2(from, y), Vector2(to, y))
			if x != null:
				return x
	return Vector2.INF

## The ways on and off, each in the direction it is ridden: [[on, deck, off] for both lanes], or [] when
## a map has no roads there to join.
static func ways() -> Array:
	var z := Train.EAST[-1].y
	var out := []
	for side: float in [1.0, -1.0]:
		var near := _meets(z + OUT * side, 225.0, WEST - 4.0)
		var far := _meets(z + (OUT + SWING) * side, EAST + 4.0, EAST + 70.0)
		if not near.is_finite() or not far.is_finite():
			return []
		var w := Vector2(WEST, z + OUT * side)
		var e := Vector2(EAST, z + OUT * side)
		out.append([[near, w], [w, e], [e, far]] if side > 0.0 else [[far, e], [e, w], [w, near]])
	return out

static func raise(g: RoadGraph, all: Array) -> void:
	for lane in all:
		var a := g._foot(lane[1][0])
		var b := g._foot(lane[1][1])
		if a < 0 or b < 0 or a == b:
			continue
		g._add_edge(a, b, CityData.ALLEY, ROAD)
		var e := g.edges[-1]
		e.half = HALF
		e.deck = true
		e.bridge = true
		e.lane = true
		e.foot_y = Terrain.h(e.pa)
		e.foot_z = Terrain.h(e.pb)
		e.low.fill(0.0)
		e.lowest = 0.0
		e.high = true
		e.steep = true
		e.gaps = PackedFloat32Array([0, 0, 0, 0])
		g.feet[a] = true
		g.feet[b] = true
	for e in g.edges:
		e.one = e.one or e.name == ROAD

static func lift(e: RoadGraph.Edge, s: float) -> float:
	var x := e.pa.x + e.dir.x * s
	var foot := e.foot_y if e.dir.x > 0.0 else e.foot_z
	var land := e.foot_z if e.dir.x > 0.0 else e.foot_y
	var rails := Train.TOP * clampf((EAST - 1.0 - x) / (EAST - 1.0 - Train.DROP_AT), 0.0, 1.0)
	return minf(lerpf(foot, Train.TOP, RoadGraph.Edge._ease((x - WEST) / CLIMB)), maxf(rails, land))

static func build(b: CityBuilder, e: RoadGraph.Edge) -> void:
	var k := MeshKit.new()
	var n := ceili(e.length / 3.0)
	var step := e.length / n
	var inner := -signf(e.right.y) * signf(e.pa.y - Train.EAST[-1].y) # the side the railway is on
	for i in n:
		var s0 := i * step
		var s1 := s0 + step
		var y0 := e.lift(s0) + 0.035
		var y1 := e.lift(s1) + 0.035
		Flyover._slab(k, e, s0, s1, -HALF, HALF, y0, y1, PLANKS.darkened(0.05 * (i % 2)))
		k.quad(Flyover._v(e.at(s0, -HALF), y0 - 0.35), Flyover._v(e.at(s1, -HALF), y1 - 0.35), Flyover._v(e.at(s1, HALF), y1 - 0.35), Flyover._v(e.at(s0, HALF), y0 - 0.35), Vector3.DOWN, RAILS.darkened(0.3))
		for side: float in [-1.0, 1.0]:
			var out := Vector3(e.right.x, 0, e.right.y) * side
			var a := Flyover._v(e.at(s0, HALF * side), y0)
			var c := Flyover._v(e.at(s1, HALF * side), y1)
			k.quad(a - Vector3(0, 0.36, 0), c - Vector3(0, 0.36, 0), c + Vector3(0, 0.12, 0), a + Vector3(0, 0.12, 0), out, RAILS)
			k.quad(a - Vector3(0, 0.02, 0), c - Vector3(0, 0.02, 0), c + Vector3(0, 0.12, 0), a + Vector3(0, 0.12, 0), -out, RAILS)
			Models._bar(k, a, a + Vector3(0, 1.0, 0), 0.1, RAILS)
			for up: float in [0.55, 1.0]:
				Models._bar(k, a + Vector3(0, up, 0), c + Vector3(0, up, 0), 0.08, RAILS.lightened(0.1))
		var x := e.at(s0).x
		if i % 3 == 0 and x > Rails.WALL_X + 6.0 and x < Train.LAND - 14.0: # brackets on the truss
			var rail := Rails._y(Rails._s_at(x))
			Models._bar(k, Flyover._v(e.at(s0, HALF * -inner), y0 - 0.3), Flyover._v(e.at(s0, inner * (OUT - 3.0)), minf(rail, y0) - 0.55), 0.22, RAILS)
		if i % 9 == 4: # which way it goes
			for side: float in [-1.0, 1.0]:
				var tip := e.at(s0 + 1.9)
				k.quad(Flyover._v(tip, y0 + 0.06), Flyover._v(tip - e.dir * 0.55, y0 + 0.06), Flyover._v(e.at(s0 + 0.5, 0.55 * side), y0 + 0.06), Flyover._v(e.at(s0 + 1.05, 0.55 * side), y0 + 0.06), Vector3.UP, Color("e9e6d8"))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	b.sheet(b.begin_deck(e.pa, e.dir, e.length, HALF + 0.1, e), mi)
	b.end_sight()
	b.add_child(mi)
	if e.dir.x > 0.0: # once: a gate keeps riders off the rails, see Train._rail_gate
		b.solid.add(Vector2(Train.LAND + 1.0, Train.EAST[-1].y), Vector2.DOWN, Vector2(3.9, 0.3), 1.2)
	for far in [false, true]: # nobody rides or walks in underneath where it is low
		var s := 4.0
		while s < 60.0 and e.lift(e.length - s if far else s) - 0.4 - Terrain.h(e.at(e.length - s if far else s)) < 2.4:
			s += 1.0
		if s > 4.0:
			b.solid.add(e.at(e.length - (s + 4.0) * 0.5 if far else (s + 4.0) * 0.5), e.dir, Vector2((s - 4.0) * 0.5, HALF + 0.1), 2.0)
		var at := e.at(e.length - 1.5 if far else 1.5)
		b.bars.append(b.solid.add(at, e.dir, Vector2(0.15, HALF + 0.3), 2.4)) # a low bar, which only matters to a car
		b.solid.off[b.bars[-1]] = true
		CityBuilder.Batch.level = Terrain.h(at)
		for side: float in [-1.0, 1.0]:
			b.block(at + e.right * side * (HALF + 0.25), 1.35, Vector3(0.14, 2.7, 0.14), e.dir, Color("9aa0a6"))
		b.block(at, 2.62, Vector3(HALF * 2.0 + 0.6, 0.16, 0.14), e.dir, Color("e9e4d6"))
		for j in 3:
			b.block(at + e.right * (j - 1) * 1.0, 2.62, Vector3(0.45, 0.17, 0.15), e.dir, Color("c93a2c"))
		if far: # no way in from this end
			var face := at + e.dir * 0.1 + e.right * (HALF + 0.25)
			b.block(face, 2.05, Vector3(0.62, 0.62, 0.06), e.dir, Color("c9281e"))
			b.block(face + e.dir * 0.04, 2.05, Vector3(0.44, 0.12, 0.04), e.dir, Color("f6f3ea"))
		CityBuilder.Batch.level = NAN
