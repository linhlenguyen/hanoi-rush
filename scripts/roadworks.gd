class_name Roadworks extends Node3D
## Every day a few streets are dug up: some closed from one junction to the next. Of others only a lane
## is gone, or one whole half, so that both directions squeeze through on the other, or the middle. Traffic that would have used them
## fills the roads around. Which ones follows from the day, so a loaded game has the same.

const WHOLE := [2, 3]              ## streets closed a day: fewest and most
const PART := [4, 6]               ## and dug up on one side
enum {LANE, HALF, MIDDLE}
const PIT := [0.0, 2.9, 3.7]       ## what LANE leaves of its half of the road, metres, per type of road
const MID := [0.0, 0.8, 1.5]       ## and half the width of what MIDDLE takes
const APPROACH := 22.0             ## metres before it where everyone has moved over
const LONG := 30.0                 ## and where they have to cross to the other half
const APART := 150.0               ## metres between two of them
const NEAR := 650.0                ## half of them are within this of where you start the day
const ROUND := 480.0               ## a street is only closed if the way round it is no longer than this
const SPILL := {"part": 0.3, "next": 0.38, "after": 0.2}  ## how much fuller: the narrow stretch, the roads that meet it, and those beyond

static var enabled := true         ## the play-tests ride set streets, and do without

## Picks today's and marks them on the roads. `kept` has the ids of roads that must stay open,
## `from` is where you start, and none is within `clear` metres of `me`.
static func plan(g: RoadGraph, day: int, kept: Dictionary, from: Vector2, me := Vector2.INF, clear := 0.0) -> Array:
	var out: Array = []
	if not enabled:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("roadworks%d" % day)
	var fit := g.streets.filter(func(e): return _fits(g, e) and not kept.has(e.id))
	var many := {"whole": rng.randi_range(WHOLE[0], WHOLE[1]), "part": rng.randi_range(PART[0], PART[1])}
	for kind: String in many:
		var left: int = many[kind]
		for i in 400:
			if left == 0 or fit.is_empty():
				break
			var e: RoadGraph.Edge = fit[rng.randi() % fit.size()]
			var mid := e.at(e.length * 0.5)
			if left % 2 == 0 and mid.distance_to(from) > NEAR and i < 200:
				continue
			if me != Vector2.INF and mid.distance_to(me) < clear + e.length * 0.5:
				continue
			if out.any(func(w): return g.edges[w.edge].at(g.edges[w.edge].length * 0.5).distance_to(mid) < APART or g.edges[w.edge].name == e.name):
				continue
			if kind == "whole":
				if e.length > 130.0 or way_round(g, e) > ROUND:
					continue
				e.shut = true
				if out.any(func(w): return w.whole and way_round(g, g.edges[w.edge]) > ROUND): # it was the way round another
					e.shut = false
					continue
				e.dug = 2
			else:
				var sort: int = [LANE, HALF, MIDDLE][left % 3]
				var before := LONG if sort == HALF else APPROACH
				var room := e.length - (g.node_trim[e.a] + g.node_trim[e.b]) - before * 2.0
				var long := minf(rng.randf_range(10.0, 18.0), room)
				if long < 9.0:
					continue
				var s := g.node_trim[e.a] + before + rng.randf() * (room - long)
				e.dug = 1
				e.pit_kind = sort
				e.pit = Vector2(s, s + long)
				e.pit_side = 1.0 if rng.randf() < 0.5 else -1.0
			out.append({"edge": e.id, "whole": kind == "whole", "kind": e.pit_kind if kind == "part" else -1, "street": e.name, "at": e.at((e.pit.x + e.pit.y) * 0.5 if kind == "part" else e.length * 0.5)})
			left -= 1
	for w in out:
		_spill(g, g.edges[w.edge])
	return out

static func _fits(g: RoadGraph, e: RoadGraph.Edge) -> bool:
	if e.type == CityData.ALLEY or e.name == "" or e.length < 42.0 or e.deck or e.rail or e.shut or e.high or e.inner > 0.0 or e.school or e.clinic or e.crowd or e.lowest > 0.0:
		return false
	if g.feet.has(e.a) or g.feet.has(e.b) or g.rings.has(e.a) or g.rings.has(e.b):
		return false
	return not Airport.holds(e.at(e.length * 0.5), 120.0) and not e.name in Calendar.LAKE_ROADS

## Metres from one end of a road to the other without using it, over roads that cars can take.
static func way_round(g: RoadGraph, e: RoadGraph.Edge) -> float:
	var far := {e.a: 0.0}
	var open := [e.a]
	while not open.is_empty():
		var u: int = open[0]
		for n in open:
			if far[n] < far[u]:
				u = n
		if u == e.b:
			return far[u]
		if far[u] > ROUND:
			break
		open.erase(u)
		for i in g.node_edges[u]:
			var o := g.edges[i]
			if o == e or o.shut or o.type == CityData.ALLEY or o.deck:
				continue
			var v := o.other(u)
			if not far.has(v) or far[u] + o.length < far[v]:
				far[v] = far[u] + o.length
				if not v in open:
					open.append(v)
	return INF

## The traffic that went there goes somewhere: most of it to the roads right beside.
static func _spill(g: RoadGraph, e: RoadGraph.Edge) -> void:
	if e.dug == 1:
		e.detour = maxf(e.detour, SPILL.part)
	var next := {}
	for n in [e.a, e.b]:
		for i in g.node_edges[n]:
			next[i] = true
	var after := {}
	for i in next:
		for n in [g.edges[i].a, g.edges[i].b]:
			for j in g.node_edges[n]:
				after[j] = true
	var share := 1.0 if e.dug == 2 else 0.55
	for i in after:
		var o := g.edges[i]
		if o != e and o.type > 0 and not o.shut:
			o.detour = maxf(o.detour, (SPILL.next if next.has(i) else SPILL.after) * share)

# ------------------------------------------------------------- what stands there
var game: Node
var _boxes: Array = []

func setup(g: Node) -> void:
	game = g

func clear() -> void:
	for c in get_children():
		c.queue_free()
	for id in _boxes:
		game.city.solid.off[id] = true
	_boxes.clear()

func dress() -> void:
	clear()
	for w in GS.works:
		var e: RoadGraph.Edge = game.graph.edges[w.edge]
		if w.get("fallen", "") == "rock":
			_rocks(e)
		elif w.whole:
			_closed(e)
		elif e.pit_kind == MIDDLE:
			_middle(e)
		else:
			_narrow(e)

## A slide: rocks and red earth on the side of the slope, and a few cones before them.
func _rocks(e: RoadGraph.Edge) -> void:
	var k := _kit(e)
	var h0 := Terrain.h(e.at(e.pit.x))
	var climb := (Terrain.h(e.at(e.pit.y)) - h0) / (e.pit.y - e.pit.x)
	k.xf = Transform3D(Basis(k.xf.basis.x, Vector3.UP, Vector3(e.dir.x, climb, e.dir.y)), Vector3(e.pa.x, h0 - climb * e.pit.x + 0.08, e.pa.y))
	var side := -e.pit_side
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(e.at(0.0))
	var inner: float = PIT[e.type]
	for i in 15:
		var r := luck.randf_range(0.5, 1.5)
		k.box(Vector3(side * luck.randf_range(inner + 0.5, e.half + 1.6), r * 0.3, luck.randf_range(e.pit.x + 0.6, e.pit.y - 0.6)), Vector3(r, r * 0.85, r * 1.1), Color("8a8578").darkened(luck.randf() * 0.3), MeshKit.PLAIN, Basis(Vector3.UP, luck.randf() * TAU) * Basis(Vector3.RIGHT, luck.randf() * 0.6))
	k.box(Vector3(side * (inner + e.half + 0.8) * 0.5, 0.06, (e.pit.x + e.pit.y) * 0.5), Vector3(e.half - inner + 0.6, 0.3, e.pit.y - e.pit.x), SOIL)
	for z: float in [e.pit.x - 1.0, e.pit.y + 1.0]:
		for i in 2:
			_cone(k, side * (inner + 0.4 + i * 1.1), z)
	_show(k)
	_solid(e.at((e.pit.x + e.pit.y) * 0.5, e.pit_side * (inner + e.half) * 0.5), e.dir, Vector2((e.pit.y - e.pit.x) * 0.5, (e.half - inner) * 0.5 - 0.05))

const SOIL := Color("8a6238")
const HOLE := Color("33251b")
const ORANGE := Color("f07f1e")
const WHITE := Color("f6f3ea")
const YELLOW := Color("eab022")
const GLOW := Vector2(0, 0.9)

func _solid(p: Vector2, on: Vector2, half: Vector2, tall := 1.2) -> void:
	_boxes.append(game.city.solid.add(p, on, half, tall))

## x runs across the road to the left, z along it.
func _kit(e: RoadGraph.Edge) -> MeshKit:
	var k := MeshKit.new()
	k.xf = Transform3D(Basis(Vector3(-e.right.x, 0, -e.right.y), Vector3.UP, Vector3(e.dir.x, 0, e.dir.y)), Vector3(e.pa.x, 0, e.pa.y))
	return k

func _show(k: MeshKit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Models.prop_material()
	add_child(mi)

func _closed(e: RoadGraph.Edge) -> void:
	var g: RoadGraph = game.graph
	var k := _kit(e)
	var ends := [g.node_trim[e.a] + 2.2, e.length - g.node_trim[e.b] - 2.2]
	for i in 2:
		_boards(k, -e.half + 0.1, e.half - 0.1, ends[i])
		_solid(e.at(ends[i]), e.right, Vector2(e.half, 0.3))
		_words("ĐƯỜNG ĐÓNG", e, ends[i], 0.0, -1.0 if i == 0 else 1.0)
	var s: float = ends[0] + 5.0
	var last: float = ends[1] - 5.0
	_hole(k, -e.half * 0.45, e.half * 0.45, s, last)
	for side: float in [-1.0, 1.0]: # what came out of it lies beside it
		var at := s + 1.5
		var n := 0
		while at < last - 1.0:
			_heap(k, side * e.half * 0.72, at, 0.75 + 0.3 * fposmod(at * 0.37, 1.0))
			at += 3.1
			n += 1
	_solid(e.at((s + last) * 0.5), e.dir, Vector2((last - s) * 0.5, e.half * 0.9), 1.0)
	digger(k, 0.0, (s + last) * 0.5, 1.0)
	for z: float in [s - 1.6, last + 1.6]:
		worker(k, -e.half * 0.4, z, 0.6)
		worker(k, e.half * 0.35, z, -2.2)
		_pipes(k, e.half * 0.7, z)
	_show(k)

func _narrow(e: RoadGraph.Edge) -> void:
	var k := _kit(e)
	var side := -e.pit_side
	var inner: float = 0.35 if e.pit_kind == HALF else PIT[e.type]
	var a := minf(side * inner, side * e.half)
	var b := maxf(side * inner, side * e.half)
	var s := e.pit.x
	var last := e.pit.y
	for z: float in [s, last]:
		_boards(k, a + 0.05, b - 0.05, z)
	_words("CÔNG TRƯỜNG", e, s if side < 0.0 else last, -(a + b) * 0.5, side)
	if e.pit_kind == HALF: # and for those who will have company in their half
		_words("NHƯỜNG ĐƯỜNG", e, last if side < 0.0 else s, -(a + b) * 0.5, -side)
	_hole(k, a + 0.6, b - 0.35, s + 1.2, last - 1.2)
	var z := s + 1.4
	while z < last - 0.6: # cones along the lane that is left, tape between them
		_cone(k, side * (inner + 0.25), z)
		z += 2.0
	k.box(Vector3(side * (inner + 0.25), 0.62, (s + last) * 0.5), Vector3(0.03, 0.09, last - s), ORANGE, Vector2(0, 0.2))
	if e.type == CityData.AVENUE or e.pit_kind == HALF:
		digger(k, (a + b) * 0.5, (s + last) * 0.5, 0.72)
	else:
		_heap(k, (a + b) * 0.5, (s + last) * 0.5, 0.6)
	worker(k, (a + b) * 0.5, s + 0.9, 0.4)
	worker(k, (a + b) * 0.5 + 0.3, last - 0.9, 2.6)
	_solid(e.at((s + last) * 0.5, -(a + b) * 0.5), e.dir, Vector2((last - s) * 0.5, (b - a) * 0.5 - 0.05))
	for q: float in [-1.0, 1.0]: # cones that lead everyone over
		var from := s if q < 0.0 else last
		if q == -e.pit_side: # only for those who come towards it
			for i in 4:
				_cone(k, side * lerpf(inner + 0.4, e.half - 0.2, (i + 1) / 4.0), from + q * (i + 1) * 1.7)
	_show(k)

## A trench down the middle, with traffic on both sides of it.
func _middle(e: RoadGraph.Edge) -> void:
	var k := _kit(e)
	var m: float = MID[e.type]
	var s := e.pit.x
	var last := e.pit.y
	for z: float in [s, last]:
		_boards(k, -m, m, z)
	_words("CÔNG TRƯỜNG", e, s, 0.0, -1.0, m / 1.65)
	_words("CÔNG TRƯỜNG", e, last, 0.0, 1.0, m / 1.65)
	_hole(k, -m + 0.5, m - 0.5, s + 1.4, last - 1.4)
	for side: float in [-1.0, 1.0]:
		var z := s + 1.4
		while z < last - 0.6:
			_cone(k, side * (m - 0.1), z)
			z += 2.0
		k.box(Vector3(side * (m - 0.1), 0.62, (s + last) * 0.5), Vector3(0.03, 0.09, last - s), ORANGE, Vector2(0, 0.2))
		for i in 3: # a wedge of cones before either end
			_cone(k, side * m * (1.0 - (i + 1) / 3.0), s - (i + 1) * 1.6)
			_cone(k, side * m * (1.0 - (i + 1) / 3.0), last + (i + 1) * 1.6)
	if e.type == CityData.AVENUE:
		digger(k, 0.0, (s + last) * 0.5, 0.72)
	worker(k, 0.0, s + 0.8, 0.4)
	worker(k, 0.1, last - 0.8, 2.6)
	_solid(e.at((s + last) * 0.5), e.dir, Vector2((last - s) * 0.5, m - 0.05))
	_show(k)

## Striped boards across, with a lamp at either end.
func _boards(k: MeshKit, x0: float, x1: float, z: float) -> void:
	var n := maxi(1, roundi((x1 - x0) / 2.2))
	var l := (x1 - x0) / n
	for i in n:
		for j in 5:
			for h in 2:
				k.box(Vector3(x0 + (i + (j + 0.5) / 5.0) * l, 0.95 - h * 0.4, z), Vector3(l / 5.0 - (0.06 if j == 4 else 0.0), 0.26, 0.08), ORANGE if (j + h) % 2 else WHITE, Vector2(0, 0.25))
	for i in n + 1:
		var x := clampf(x0 + i * l, x0 + 0.08, x1 - 0.08)
		k.box(Vector3(x, 0.55, z), Vector3(0.09, 1.1, 0.09), Color("4a5054"))
		k.box(Vector3(x, 0.06, z), Vector3(0.13, 0.12, 0.8), Color("4a5054"))
		k.box(Vector3(x, 1.2, z), Vector3(0.2, 0.2, 0.2), Color("ffb02a"), GLOW)

func _hole(k: MeshKit, x0: float, x1: float, z0: float, z1: float) -> void:
	for l in [[0.35, 0.075, SOIL], [0.0, 0.095, HOLE]]:
		var o: float = l[0]
		var y: float = l[1]
		k.quad(Vector3(x0 - o, y, z0 - o), Vector3(x1 + o, y, z0 - o), Vector3(x1 + o, y, z1 + o), Vector3(x0 - o, y, z1 + o), Vector3.UP, l[2])
	k.box(Vector3(lerpf(x0, x1, 0.4), 0.14, (z0 + z1) * 0.5), Vector3(0.24, 0.16, z1 - z0 - 0.6), Color("4f7fa6")) # the pipe it is all about

func _heap(k: MeshKit, x: float, z: float, r: float) -> void:
	k.cyl(Vector3(x, r * 0.4, z), r, r * 0.8, SOIL, 7, r * 0.2)
	k.cyl(Vector3(x + r * 0.5, r * 0.24, z + r * 0.7), r * 0.6, r * 0.48, SOIL.darkened(0.12), 6, r * 0.12)

func _cone(k: MeshKit, x: float, z: float) -> void:
	k.box(Vector3(x, 0.09, z), Vector3(0.36, 0.06, 0.36), Color("3a3d42"))
	k.cyl(Vector3(x, 0.4, z), 0.15, 0.6, ORANGE, 7, 0.03, Vector2(0, 0.2))
	k.cyl(Vector3(x, 0.42, z), 0.13, 0.14, WHITE, 7, 0.1, Vector2(0, 0.3))

func _pipes(k: MeshKit, x: float, z: float) -> void:
	for q in [Vector2(-0.3, 0.27), Vector2(0.18, 0.27), Vector2(-0.06, 0.66)]:
		k.box(Vector3(x + q.x, q.y, z), Vector3(0.4, 0.4, 2.2), Color("4f7fa6").lightened(0.1 * q.y))

static func worker(k: MeshKit, x: float, z: float, turn: float) -> void:
	var r := Basis(Vector3.UP, turn)
	var on := func(p: Vector3) -> Vector3: return Vector3(x, 0.05, z) + r * p
	for s: float in [-1.0, 1.0]:
		k.box(on.call(Vector3(0.1 * s, 0.4, 0)), Vector3(0.15, 0.8, 0.17), Color("2f4468"), MeshKit.PLAIN, r)
		k.box(on.call(Vector3(0.27 * s, 1.1, -0.1)), Vector3(0.11, 0.5, 0.13), ORANGE, MeshKit.PLAIN, r)
	k.box(on.call(Vector3(0, 1.1, 0)), Vector3(0.42, 0.62, 0.25), ORANGE, Vector2(0, 0.15), r)
	k.box(on.call(Vector3(0, 1.12, 0)), Vector3(0.44, 0.09, 0.27), Color("f2ee7a"), Vector2(0, 0.4), r)
	k.box(on.call(Vector3(0, 1.55, 0)), Vector3(0.22, 0.26, 0.23), Color("dba47c"), MeshKit.PLAIN, r)
	k.box(on.call(Vector3(0, 1.72, -0.02)), Vector3(0.31, 0.15, 0.36), Color("f6d13a"), MeshKit.PLAIN, r)
	k.box(on.call(Vector3(0.22, 0.75, -0.3)), Vector3(0.05, 1.4, 0.05), Color("8a6238"), MeshKit.PLAIN, r) # a shovel
	k.box(on.call(Vector3(0.22, 0.1, -0.3)), Vector3(0.24, 0.3, 0.04), Color("9aa0a6"), MeshKit.PLAIN, r)

static func digger(k: MeshKit, x: float, z: float, by: float) -> void:
	var b := func(p: Vector3, size: Vector3, col: Color, r := Basis.IDENTITY) -> void:
		k.box(Vector3(x, 0.1, z) + p * by, size * by, col, MeshKit.PLAIN, r)
	for s: float in [-1.0, 1.0]:
		b.call(Vector3(0.95 * s, 0.4, 0), Vector3(0.5, 0.75, 3.2), Color("2c2f33"))
	b.call(Vector3(0, 0.95, 0), Vector3(1.6, 0.4, 1.8), Color("3a3d42"))
	b.call(Vector3(0, 1.6, -0.5), Vector3(2.0, 1.0, 2.3), YELLOW)
	b.call(Vector3(-0.5, 2.5, 0.2), Vector3(0.95, 1.1, 1.2), Color("38566b"))
	b.call(Vector3(-0.5, 3.1, 0.2), Vector3(1.05, 0.14, 1.35), YELLOW)
	b.call(Vector3(0.4, 2.7, 1.7), Vector3(0.36, 0.42, 3.0), YELLOW, Basis(Vector3.RIGHT, -0.55))
	b.call(Vector3(0.4, 2.45, 3.25), Vector3(0.3, 2.2, 0.32), YELLOW, Basis(Vector3.RIGHT, -0.25))
	b.call(Vector3(0.4, 1.2, 3.1), Vector3(0.95, 0.6, 0.7), Color("6d7379"))

## A board with words on it, to be read by those who come from `out` (1: from the far end).
func _words(text: String, e: RoadGraph.Edge, s: float, lat: float, out: float, by := 1.0) -> void:
	var p := e.at(s, lat)
	var turn := Basis.looking_at(Vector3(-e.dir.x, 0, -e.dir.y) * out, Vector3.UP)
	var k := MeshKit.new()
	k.xf = Transform3D(turn, Vector3(p.x, 0, p.y))
	for x: float in [-by, by]:
		k.box(Vector3(x, 1.0, 0), Vector3(0.09, 2.0, 0.09), Color("4a5054"))
	k.box(Vector3(0, 1.95, 0), Vector3(3.3 * by, 0.74 * maxf(0.7, by), 0.09), Color("f0b21e"), Vector2(0, 0.3))
	_show(k)
	var l := Label3D.new()
	l.text = text
	l.font = PixelUI.font
	l.font_size = 64
	l.pixel_size = 0.0085 * by
	l.modulate = Color("1c1a18")
	l.outline_size = 0
	l.transform = Transform3D(turn, Vector3(p.x, 1.95, p.y)).translated_local(Vector3(0, 0, 0.06))
	l.double_sided = false
	add_child(l)
