class_name Canal
## A canal between the two halves of an avenue, as along Kim Ngưu: stone walls, green water and
## railings. Every street and alley that crosses it does so on the level, over a small bridge.
## CityData.CANALS says which avenues have one; RoadGraph keeps traffic beside it.

const HALF := 3.0                  ## half the width of the water
const RIM := 0.35                  ## and the width of the stone along it
const INNER := 4.2                 ## traffic keeps this far from the middle
const LEVEL := -1.0                ## how low the water stands
const STONE := Color("b9b1a0")
const WALL := Color("8b8475")
const RAIL := Color("2f6650")
const DARK := Color("15181a")

## Where the water lies along a road, metres from its start, or [] where there is no room for any.
static func reach(g: RoadGraph, e: RoadGraph.Edge) -> Array:
	var from := _bank(g, e, e.a)
	var to := e.length - _bank(g, e, e.b)
	return [from, to] if to - from > 8.0 else []

## How far from a junction it stops, so that whatever crosses there has its bridge.
static func _bank(g: RoadGraph, e: RoadGraph.Edge, n: int) -> float:
	var lanes := true
	for ei in g.node_edges[n]:
		lanes = lanes and (g.edges[ei].type == CityData.ALLEY or g.edges[ei].name == e.name)
	return 7.0 if lanes else g.node_trim[n] + g.stop_back(n, e) + 1.2

static func all(g: RoadGraph) -> Array:
	return g.streets.filter(func(e): return e.canal and not reach(g, e).is_empty())

static func build(b: CityBuilder) -> void:
	var water := MeshKit.new()
	var k := MeshKit.new()
	var some := false
	for e in all(b.graph):
		some = true
		b._reseed("canal", e.pa.round())
		_dig(b, e, k, water)
	if not some:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Tunnel.material()
	b.add_child(mi)
	b._water(water.build(), Vector3.ZERO, Color("4a6b52"))

static func _dig(b: CityBuilder, e: RoadGraph.Edge, k: MeshKit, water: MeshKit) -> void:
	var r := reach(b.graph, e)
	var s0: float = r[0]
	var s1: float = r[1]
	var long := s1 - s0
	var mid := (s0 + s1) * 0.5
	water.quad(Flyover._v(e.at(s0, -HALF), LEVEL), Flyover._v(e.at(s1, -HALF), LEVEL), Flyover._v(e.at(s1, HALF), LEVEL), Flyover._v(e.at(s0, HALF), LEVEL), Vector3.UP, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		var out := Vector3(e.right.x, 0, e.right.y) * -side
		Tunnel._face(k, e.at(s0, HALF * side), e.at(s1, HALF * side), LEVEL - 0.2, LEVEL - 0.2, LEVEL + 0.35, LEVEL + 0.35, out, WALL.darkened(0.35)) # slime at the waterline
		Tunnel._face(k, e.at(s0, HALF * side), e.at(s1, HALF * side), LEVEL + 0.35, LEVEL + 0.35, 0.3, 0.3, out, WALL)
		b.block(e.at(mid, (HALF + RIM * 0.5) * side), 0.14, Vector3(RIM, 0.32, long + 0.3), e.dir, STONE)
		var n := maxi(2, roundi(long / 2.4))
		for i in n + 1:
			b.block(e.at(lerpf(s0, s1, float(i) / n), (HALF + 0.17) * side), 0.68, Vector3(0.12, 0.8, 0.12), e.dir, RAIL)
		for y: float in [0.62, 1.02]:
			b.block(e.at(mid, (HALF + 0.17) * side), y, Vector3(0.07, 0.07, long), e.dir, RAIL)
		var s := s0 + 3.0
		while s < s1 - 2.0: # boxes of flowers hung on the railing
			if b.rng.randf() < 0.6:
				b.block(e.at(s, (HALF - 0.05) * side), 0.86, Vector3(0.3, 0.24, 1.3), e.dir, Color("7a5a3c"))
				b.block(e.at(s, (HALF - 0.05) * side), 1.06, Vector3(0.42, 0.22, 1.4), e.dir, Color("4a7a38"))
				b.block(e.at(s, (HALF - 0.05) * side), 1.17, Vector3(0.3, 0.12, 1.2), e.dir, b._pick(Gardens.FLOWERS))
			s += b.rng.randf_range(3.6, 6.5)
	for end in 2: # the side of the bridge, with the arch the water goes through
		var at: float = [s0, s1][end]
		var on := 1.0 if end == 0 else -1.0
		var face := Vector3(e.dir.x, 0, e.dir.y) * on
		var p := e.at(at, -HALF)
		var q := e.at(at, HALF)
		Tunnel._face(k, p, q, LEVEL - 0.2, LEVEL - 0.2, 0.3, 0.3, face, STONE.darkened(0.12))
		for i in 8:
			var a := (i - 3.5) / 4.0
			var tall := 0.72 * sqrt(1.0 - a * a)
			Tunnel._face(k, e.at(at + 0.03 * on, HALF * 0.78 * (i - 4) / 4.0), e.at(at + 0.03 * on, HALF * 0.78 * (i - 3) / 4.0), LEVEL - 0.1, LEVEL - 0.1, LEVEL + tall, LEVEL + tall, face, DARK)
		b.block(e.at(at - 0.16 * on), 0.45, Vector3(HALF * 2.0 + RIM * 2.0 + 0.2, 0.9, 0.32), e.dir, STONE)
		b.block(e.at(at - 0.16 * on), 0.94, Vector3(HALF * 2.0 + RIM * 2.0 + 0.4, 0.12, 0.46), e.dir, STONE.lightened(0.12))
		for side: float in [-1.0, 1.0]:
			b.block(e.at(at - 0.16 * on, (HALF + RIM) * side), 0.6, Vector3(0.44, 1.2, 0.44), e.dir, STONE.lightened(0.06))
	b.solid.add(e.at(mid), e.dir, Vector2(long * 0.5 + 0.35, HALF + RIM), 1.0)
