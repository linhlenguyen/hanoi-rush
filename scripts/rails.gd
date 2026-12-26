class_name Rails
## The branch to Long Biên: a brick ramp off Train street, stone arches over the
## old town, the steel bridge over the river, and gravel on the ground through the villages.
## Where it goes and how high is in Train.

const HALF := 2.9                  ## half the width of the deck
const THICK := 0.8
const STONE := Color("9c8d78")
const COPING := Color("b3a590")
const STEEL := Color("6e5a4e")
const PIER := Color("9b927f")
const WALL_X := 268.0              ## the steel bridge begins behind the flood wall
const SPAN := 38.0

static func _point(s: float) -> Vector2:
	return Train.at(Train.fork() + s, 1)

static func _y(s: float) -> float:
	return Train.deck(_point(s), s)

static func _total() -> float:
	return Train.length(1) - Train.fork()

## Metres along the branch where it passes x on its last, straight stretch.
static func _s_at(x: float) -> float:
	return _total() - (Train.EAST[-1].x - x)

## Keeps houses, trees and fields away from it. Under the river bridge people live.
static func reserve(b: CityBuilder) -> void:
	var s := 0.0
	var over := Vector2(_s_at(WALL_X - 4.0), _s_at(Train.LAND - 1.0))
	while s < _total() - 4.0:
		if s < over.x or s > over.y:
			var wide := HALF + 1.2 if s < over.x else HALF + 1.2 * _y(s) + 1.5
			b._reserved.add(_point(s + 2.0), (_point(s + 4.0) - _point(s)).normalized(), Vector2(2.3, wide))
		s += 4.0

static func build(b: CityBuilder) -> void:
	var wall := _s_at(WALL_X)
	_arcade(b, Train.FOOT + 3.0, wall)
	_bridge(b)
	_gravel(b)
	_track(b, 0.0, _total())

## Stretches of [from, to] that no street crosses.
static func _clear(b: CityBuilder, s0: float, s1: float, margin: float) -> Array:
	var near := []
	for e in b.graph.streets:
		if not e.rail and range(Train.EAST.size() - 1).any(func(i): return Geometry2D.get_closest_points_between_segments(Train.EAST[i], Train.EAST[i + 1], e.pa, e.pb)[0].distance_to(Geometry2D.get_closest_points_between_segments(Train.EAST[i], Train.EAST[i + 1], e.pa, e.pb)[1]) < 18.0):
			near.append(e)
	var out := []
	var from := NAN
	var s := s0
	while s <= s1:
		var p := _point(s)
		var free: bool = near.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > e.half + RoadGraph.WALK[e.type] + margin)
		if free and is_nan(from):
			from = s
		if not is_nan(from) and (not free or s + 0.5 > s1):
			out.append(Vector2(from, s if free else s - 0.5))
			from = NAN
		s += 0.5
	return out

static func _mesh(b: CityBuilder, k: MeshKit, p: Vector2, q: Vector2, bottom: float, top: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var deck := b.begin_deck(p, (q - p).normalized(), p.distance_to(q), HALF)
	deck.bottom = bottom
	deck.top = top
	b.sheet(deck, mi)
	b.add_child(mi)
	b.end_sight()

static func _box(k: MeshKit, p: Vector2, y: float, size: Vector3, dir: Vector2, col: Color) -> void:
	k.box(CityBuilder.v3(p, y), size, col, MeshKit.PLAIN, CityBuilder.facing(dir))

## Square to the way at s, a metre out; at a bend it points along the mitre, so that two pieces meet there.
static func _side(s: float) -> Vector2:
	var d := 0.0
	for i in range(1, Train.EAST.size()):
		var on := (Train.EAST[i] - Train.EAST[i - 1]).normalized()
		d += Train.EAST[i].distance_to(Train.EAST[i - 1])
		if absf(s - d) < 0.25 and i + 1 < Train.EAST.size():
			var next := (Train.EAST[i + 1] - Train.EAST[i]).normalized()
			var mid := (on + next).normalized()
			return mid.orthogonal() / mid.dot(on)
		if s < d:
			return on.orthogonal()
	return (Train.EAST[-1] - Train.EAST[-2]).normalized().orthogonal()

## A beam with four sides between two spots on the way, `from` to `to` metres off the middle.
static func _strip(k: MeshKit, s0: float, s1: float, from: float, to: float, low: float, high: float, col: Color, under := true) -> void:
	var c := []
	for s: float in [s0, s1]:
		var p := _point(s)
		var o := _side(s)
		for lat: float in [from, to]:
			c.append(CityBuilder.v3(p + o * lat, _y(s)))
	var up := Vector3.UP
	var out := CityBuilder.v3(_side((s0 + s1) * 0.5))
	k.quad(c[0] + up * high, c[2] + up * high, c[3] + up * high, c[1] + up * high, up, col)
	if under:
		k.quad(c[0] + up * low, c[2] + up * low, c[3] + up * low, c[1] + up * low, -up, col.darkened(0.3))
	k.quad(c[0] + up * low, c[2] + up * low, c[2] + up * high, c[0] + up * high, -out, col)
	k.quad(c[1] + up * low, c[3] + up * low, c[3] + up * high, c[1] + up * high, out, col)

## A flat piece of deck with its parapets, as long as the way is straight.
static func _deck(k: MeshKit, s0: float, s1: float, col: Color, rim: Color) -> void:
	_strip(k, s0, s1, -HALF, HALF, -THICK, 0.0, col)
	for f: float in [-1.0, 1.0]:
		_strip(k, s0, s1, f * (HALF - 0.1) - 0.15, f * (HALF - 0.1) + 0.15, -0.01, 0.7, rim)

static func _corners(s0: float, s1: float) -> Array:
	var cuts := [s0]
	var d := 0.0
	for i in Train.EAST.size() - 1:
		d += Train.EAST[i].distance_to(Train.EAST[i + 1])
		if d > s0 + 0.2 and d < s1 - 0.2:
			cuts.append(d)
	cuts.append(s1)
	return cuts

static func _arcade(b: CityBuilder, s0: float, s1: float) -> void:
	var piers := []
	for run in _clear(b, s0, s1, 1.4):
		var n := maxi(1, roundi((run.y - run.x) / 9.5))
		if run.y - run.x < 2.0:
			piers.append((run.x + run.y) * 0.5)
			continue
		for i in n + 1:
			piers.append(lerpf(run.x, run.y, float(i) / n))
	piers.append(s1) # over the dyke road to the first pier of the river bridge
	for i in piers.size() - 1:
		var a: float = piers[i]
		var z: float = piers[i + 1]
		var k := MeshKit.new()
		var cuts := _corners(a, z)
		var arch := z - a < 13.5
		for j in cuts.size() - 1:
			_deck(k, cuts[j], cuts[j + 1], COPING if arch else STEEL, COPING if arch else STEEL.lightened(0.1))
		var p := _point(a)
		var q := _point(z)
		var dir := (q - p).normalized()
		var low := minf(_y(a), _y(z))
		if low < 3.4: # too low to pass under: a brick wall
			for j in cuts.size() - 1:
				var u: float = cuts[j]
				var v: float = cuts[j + 1]
				for f: float in [-1.0, 1.0]:
					var m := _point(u) + _side(u) * HALF * f
					var o := _point(v) + _side(v) * HALF * f
					k.quad(CityBuilder.v3(m, -0.2), CityBuilder.v3(o, -0.2), CityBuilder.v3(o, _y(v) - 0.1), CityBuilder.v3(m, _y(u) - 0.1), CityBuilder.v3(_side((u + v) * 0.5) * f), STONE)
			b.solid.add((p + q) * 0.5, dir, Vector2(p.distance_to(q) * 0.5, HALF), maxf(1.0, low))
		elif arch:
			if cuts.size() < 3:
				_arch(k, p, q, _y(a) - THICK, _y(z) - THICK)
			else: # round a bend it is a plain beam
				for j in cuts.size() - 1:
					_strip(k, cuts[j], cuts[j + 1], -HALF + 0.05, HALF - 0.05, -THICK - 0.65, -THICK + 0.05, STONE)
		if low >= 3.0:
			for s: float in [a]:
				var at := _point(s)
				var tall := _y(s) - THICK
				_box(k, at, tall * 0.5 - 0.2, Vector3(HALF * 2.0 + 0.3, tall + 0.4, 1.7), (_point(s + 1.0) - _point(s - 1.0)).normalized(), STONE)
				_box(k, at, tall - 0.2, Vector3(HALF * 2.0 + 0.7, 0.4, 2.1), (_point(s + 1.0) - _point(s - 1.0)).normalized(), COPING)
				b.solid.add(at, (_point(s + 1.0) - _point(s - 1.0)).normalized(), Vector2(0.9, HALF + 0.15), tall)
		_mesh(b, k, p, q, 0.0 if low < 3.4 else low - THICK - (1.0 if arch else 0.0), maxf(_y(a), _y(z)) + 0.8)

## A round arch between two piers, in slices.
static func _arch(k: MeshKit, p: Vector2, q: Vector2, y0: float, y1: float) -> void:
	var dir := (q - p).normalized()
	var side := dir.orthogonal() * (HALF - 0.05)
	var l := p.distance_to(q)
	var n := 10
	var rise := minf(l * 0.42, minf(y0, y1) - 2.6)
	var under := func(u: float) -> float: return lerpf(y0, y1, u) - 0.25 - rise * (1.0 - sqrt(maxf(0.0, 1.0 - pow(u * 2.0 - 1.0, 2.0))))
	for i in n:
		var u := float(i) / n
		var v := float(i + 1) / n
		var a := p.lerp(q, u)
		var z := p.lerp(q, v)
		var ya: float = under.call(u)
		var yz: float = under.call(v)
		for f: float in [-1.0, 1.0]:
			k.quad(CityBuilder.v3(a + side * f, ya), CityBuilder.v3(z + side * f, yz), CityBuilder.v3(z + side * f, lerpf(y0, y1, v) + 0.05), CityBuilder.v3(a + side * f, lerpf(y0, y1, u) + 0.05), CityBuilder.v3(side * f), STONE)
		k.quad(CityBuilder.v3(a - side, ya), CityBuilder.v3(z - side, yz), CityBuilder.v3(z + side, yz), CityBuilder.v3(a + side, ya), Vector3.DOWN, STONE.darkened(0.3))

## One steel span: posts, a top rail and braces on both sides, following the deck as it comes down.
static func _truss(k: MeshKit, x0: float, x1: float, high: float, bays: int) -> void:
	var z := Train.EAST[-1].y
	var spot := func(x: float, up: float, f: float) -> Vector3: return Vector3(x, _y(_s_at(x)) + up, z + f)
	var bay := (x1 - x0) / bays
	for f: float in [-3.2, 3.2]:
		for i in bays + 1:
			var x := x0 + bay * i
			Models._bar(k, spot.call(x, -THICK, f), spot.call(x, high + 0.2, f), 0.4, STEEL)
			if i == bays:
				break
			Models._bar(k, spot.call(x, high, f), spot.call(x + bay, high, f), 0.42, STEEL)
			Models._bar(k, spot.call(x, 1.1, f), spot.call(x + bay, 1.1, f), 0.12, STEEL)
			Models._bar(k, spot.call(x, 0.0, f), spot.call(x + bay * 0.5, high, f), 0.3, STEEL)
			Models._bar(k, spot.call(x + bay * 0.5, high, f), spot.call(x + bay, 0.0, f), 0.3, STEEL)
	for i in bays + 1:
		Models._bar(k, spot.call(x0 + bay * i, high, -3.2), spot.call(x0 + bay * i, high, 3.2), 0.35, STEEL)

static func _bridge(b: CityBuilder) -> void:
	var z := Train.EAST[-1].y
	var x := WALL_X
	var i := 0
	while x < Train.LAND - 1.0:
		var next := minf(Train.LAND, 285.0 if i == 0 else x + SPAN)
		var k := MeshKit.new()
		var y0 := _y(_s_at(x))
		var y1 := _y(_s_at(next))
		_strip(k, _s_at(x), _s_at(next), -3.4, 3.4, -THICK, 0.0, STEEL)
		_truss(k, x + 0.4, next - 0.4, 5.4 if i % 2 == 0 else 8.4, maxi(1, roundi((next - x) / 10.0)))
		var foot := -2.6
		_box(k, Vector2(x, z), (y0 - THICK + foot) * 0.5, Vector3(7.4, y0 - THICK - foot, 2.8), Vector2.RIGHT, PIER)
		b.solid.add(Vector2(x, z), Vector2.RIGHT, Vector2(1.5, 3.7), 6.0)
		b._reserved.add(Vector2(x, z), Vector2.RIGHT, Vector2(1.8, 3.9))
		_mesh(b, k, Vector2(x, z), Vector2(next, z), minf(y0, y1) - THICK, y0 + 0.8)
		x = next
		i += 1

## On the ground across the far bank: a bed of gravel, which stops at the kerb of every road.
static func _gravel(b: CityBuilder) -> void:
	var k := MeshKit.new()
	for r in _clear(b, _s_at(Train.LAND - 0.5), _total(), -0.1):
		for q in [[2.1, 0.03, "77726a"], [1.6, 0.05, "6a655e"]]:
			var o: Vector2 = _side(r.x) * q[0]
			var p := _point(r.x)
			var z := _point(r.y)
			k.quad(CityBuilder.v3(p - o, q[1]), CityBuilder.v3(z - o, q[1]), CityBuilder.v3(z + o, q[1]), CityBuilder.v3(p + o, q[1]), Vector3.UP, Color(q[2]))
	FarBank._ground_mesh(b, k)

static func _track(b: CityBuilder, s0: float, s1: float) -> void:
	var k := MeshKit.new()
	var s := s0 + 0.5
	while s < s1:
		var p := _point(s)
		_box(k, p, maxf(_y(s), Terrain.h(p) if _y(s) < 0.1 else 0.0) + 0.04, Vector3(2.2, 0.08, 0.35), (_point(s + 0.5) - _point(s - 0.5)).normalized(), Color("5b4a3a"))
		s += 1.1
	var cuts := _corners(s0, s1)
	for c: float in [Train.FOOT, Train.FOOT + Train.TOP / Train.RISE, _s_at(Train.DROP_AT), _s_at(Train.LAND)]:
		cuts.append(c)
	cuts.sort()
	for i in cuts.size() - 1:
		var p := _point(cuts[i])
		var q := _point(cuts[i + 1])
		var a := CityBuilder.v3(p, _y(cuts[i]) + 0.11)
		var z := CityBuilder.v3(q, _y(cuts[i + 1]) + 0.11)
		if a.distance_to(z) < 0.1:
			continue
		for f: float in [-0.6, 0.6]:
			_strip(k, cuts[i], cuts[i + 1], f - 0.07, f + 0.07, 0.04, 0.18, Color("b8b4ab"), false)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Models.prop_material()
	b.add_child(mi)
