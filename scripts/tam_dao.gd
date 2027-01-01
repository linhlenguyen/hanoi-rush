class_name TamDao
## The mountains north of the city: a valley between two ridges, Quốc lộ 2B winding up it, the old track on
## the other side of the water, the town of Tam Đảo in the hollow at its head, and the river from Thác Bạc,
## which runs on over the plain to the Red River. Their shape is in data/tam_dao.json, made by tools/make_tam_dao.py.

const FILE := "res://data/tam_dao.json"
const FOOT := -1330.0              ## north of this the ground rises
const START := Vector2(-4, -1182)  ## the end of Quốc lộ 3, where the road begins
const DISTRICT := 9
const TRACK := "Đường cũ Tam Đảo"  ## steep and rough, for those in a hurry
const TOWN := 117.0                ## metres from its middle that the town is level,
const SQUASH := 0.95               ## a little narrower from west to east
const VERGE := 1.3                 ## metres beside the road before the rail
const CHUNK := 32                  ## cells to a side of each piece of ground
const PLACES := {
	"warehouses": [{"id": "td_kho", "name": "Kho Tam Đảo", "at": [14, -1218], "goods": ["hill", "hill", "hill", "parcel", "food"], "blurb": "Foot of the mountain: long hauls up to the town"}],
	"garages": [{"id": "td_sua", "name": "Sửa Xe Chân Núi", "at": [-16, -1200]}],
	"fuels": [{"id": "td_xang", "name": "Xăng Chân Núi", "at": [-14, -1228]}]}
const TOWN_FUEL := {"id": "td_xang2", "name": "Xăng Tam Đảo", "at": [-20, -2215]}

static var on := true              ## off for a map somebody has made without the road up
static var town := Vector2.ZERO
static var fall := Vector2.ZERO
static var yards: Array = []       ## [middle, reach, way the view opens]
static var stream := PackedVector2Array()
static var water := PackedFloat32Array()
static var plain := PackedVector2Array()   ## the river from the foot of the hills to the Red River
static var roads: Array = []
static var picture: ImageTexture   ## the hills as the map shows them
static var pictured := Rect2()
static var _h := PackedFloat32Array()
static var _kind := PackedByteArray()
static var _cell := 4.0
static var _o := Vector2.ZERO
static var _nx := 0
static var _ny := 0
static var _bands := {}

static func read() -> void:
	if _nx > 0:
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_cell = d.cell
	_o = Vector2(d.x, d.y)
	_nx = int(d.nx)
	_ny = int(d.ny)
	var raw := Marshalls.base64_to_raw(d.heights).decompress(int(d.size), FileAccess.COMPRESSION_DEFLATE)
	_h.resize(_nx * _ny)
	for i in _h.size():
		_h[i] = raw.decode_s16(i * 2) * 0.02
	_kind = Marshalls.base64_to_raw(d.kinds).decompress(_nx * _ny, FileAccess.COMPRESSION_DEFLATE)
	town = Vector2(d.town[0], d.town[1])
	fall = Vector2(d.fall[0], d.fall[1])
	yards = d.yards.map(func(y): return [Vector2(y[0], y[1]), y[2], Vector2(y[3], y[4])])
	stream = CityBuilder.points(d.stream)
	water = PackedFloat32Array(d.water)
	plain = CityBuilder.points(d.plain)
	for r in d.roads:
		roads.append([r[0], int(r[1]), CityBuilder.points(r[2])])
	var m: Array = d.map
	var img := Image.create_from_data(int(m[2]), int(m[3]), false, Image.FORMAT_RGB8, Marshalls.base64_to_raw(d.picture).decompress(int(m[2]) * int(m[3]) * 3, FileAccess.COMPRESSION_DEFLATE))
	picture = ImageTexture.create_from_image(img)
	pictured = Rect2(m[0], m[1], m[2] * _cell, m[3] * _cell)

# ------------------------------------------------------------- the lie of the land
## Metres above the plain; exactly the ground that is drawn, two triangles to a cell.
static func h(p: Vector2) -> float:
	var u := clampf((p.x - _o.x) / _cell, 0.0, _nx - 1.001)
	var v := clampf((p.y - _o.y) / _cell, 0.0, _ny - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _nx + i
	var a := _h[k]
	var c := _h[k + _nx + 1]
	return a + (_h[k + 1] - a) * u + (c - _h[k + 1]) * v if u > v else a + (c - _h[k + _nx]) * u + (_h[k + _nx] - a) * v

static func kind(p: Vector2) -> int:
	return _kind[clampi(roundi((p.y - _o.y) / _cell), 0, _ny - 1) * _nx + clampi(roundi((p.x - _o.x) / _cell), 0, _nx - 1)]

static func up(p: Vector2) -> bool:
	return p.y < FOOT

static func in_town(p: Vector2) -> bool:
	return up(p) and Vector2((p.x - town.x) * SQUASH, p.y - town.y + 5.0).length() < TOWN

## How far p is from ground to ride on, below 0 when it is on it, and the way back there.
static func past(p: Vector2) -> Array:
	var best := FOOT - p.y
	var back := Vector2.DOWN
	var t := p - town + Vector2(0, 5)
	var d := Vector2(t.x * SQUASH, t.y).length() - TOWN
	if d < best:
		best = d
		back = -t.normalized()
	for y in yards:
		d = p.distance_to(y[0]) - y[1]
		if d < best:
			best = d
			back = (y[0] - p).normalized()
	for ei in GS.graph.near(p):
		var e := GS.graph.edges[ei]
		var c := Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb)
		d = c.distance_to(p) - e.half - VERGE
		if d < best:
			best = d
			back = (c - p).normalized()
	return [best, back]

static func open(p: Vector2, margin := 0.05) -> bool:
	return past(p)[0] <= margin

## Keeps whoever is `r` wide on the road: [position, normal of the rail they touched].
static func keep(p: Vector2, r: float) -> Array:
	var q := past(p)
	var over: float = q[0] + r
	return [p, Vector2.ZERO] if over <= 0.0 else [p + q[1] * over, q[1]]

## How thick the cloud is up here: most early in the morning, in the evening and after rain, and never the same.
static func mist(p: Vector2, minute: float, day: int, rain: float) -> float:
	if not up(p):
		return 0.0
	var high := smoothstep(55.0, 150.0, h(p))
	var m := fposmod(minute, 1440.0)
	var early := 1.0 - smoothstep(420.0, 600.0, m)
	var late := smoothstep(960.0, 1110.0, m)
	var some := 0.35 + 0.65 * (absi(hash("mist%d" % day)) % 100) / 100.0
	var drift := 0.8 + 0.2 * sin(minute * 0.11 + p.y * 0.012)
	return clampf(high * (maxf(0.12, maxf(early, late)) * some + 0.5 * rain) * drift, 0.0, 0.9)

# ------------------------------------------------------------- the river on the plain
## The bed of the river over the plain, `more` metres wider on both sides than the water.
static func band(more := 0.0) -> PackedVector2Array:
	if not _bands.has(more):
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var way := plain.duplicate()
		way.append(plain[-1] + Vector2(-4, 34))
		for i in way.size():
			var d := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized().orthogonal()
			var w := wide(float(i) / way.size()) + more
			left.append(way[i] + d * w)
			right.append(way[i] - d * w)
		right.reverse()
		left.append_array(right)
		_bands[more] = left
	return _bands[more]

static func wide(t: float) -> float:
	return lerpf(4.5, 9.5, t)

static var _spans: Array = []
## Where the roads of the plain cross it: [middle, direction of the road, half its length, half its width, edge].
static func spans() -> Array:
	return _spans

static func _find_spans(g: RoadGraph) -> void:
	_spans = []
	for e in g.streets:
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([e.pa, e.pb]), band()):
			var a: Vector2 = part[0]
			var b: Vector2 = part[-1]
			_spans.append([(a + b) * 0.5, e.dir, a.distance_to(b) * 0.5 + 3.5, e.half + RoadGraph.WALK[e.type], e])

static func on_bridge(p: Vector2) -> bool:
	for s in _spans:
		var d: Vector2 = p - s[0]
		if absf(d.dot(s[1])) < s[2] and absf(d.dot(s[1].orthogonal())) < s[3]:
			return true
	return false

# ------------------------------------------------------------- the roads
## Adds the roads last of all, so that every other one keeps its number.
static func join(g: RoadGraph) -> void:
	read()
	var first := -1
	for i in g.nodes.size():
		if g.nodes[i].distance_to(START) < 14.0 and not g.node_edges[i].is_empty():
			first = i
	on = first >= 0
	if not on:
		return
	for r in roads:
		var was := -1
		for i in r[2].size():
			var p: Vector2 = r[2][i]
			var n: int = first if p.distance_to(START) < 14.0 else _node(g, p)
			if was >= 0 and was != n:
				g._add_edge(was, n, r[1], r[0])
				var e := g.edges[-1]
				e.hill = up(e.pa) or up(e.pb)
			was = n

static func _node(g: RoadGraph, p: Vector2) -> int:
	for i in range(g.nodes.size() - 1, -1, -1):
		if g.nodes[i].distance_squared_to(p) < 4.0:
			return i
	g.nodes.append(p)
	g.node_edges.append(PackedInt32Array())
	return g.nodes.size() - 1

## Steep enough to feel: metres climbed for each along it.
static func steep(e: RoadGraph.Edge) -> float:
	return absf(h(e.pb) - h(e.pa)) / e.length if e.hill else 0.0

# ------------------------------------------------------------- rocks on the road
const SLIDES := 0.35               ## how much rain it takes for some to come down

## On a wet day rocks lie on one side of the road up.
static func slide(g: RoadGraph, day: int, weather: Weather) -> Dictionary:
	var rain := 0.0
	for i in 12:
		rain = maxf(rain, weather.rain(360.0 + i * 90.0))
	if not on or rain < SLIDES:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rocks%d" % day)
	var fit := g.hills.filter(func(e): return e.type == CityData.STREET and e.length > 16.0 and up(e.pa) and up(e.pb) and not in_town(e.pa) and steep(e) > 0.05 and not yards.any(func(y): return y[0].distance_to(e.at(e.length * 0.5)) < 40.0))
	if fit.is_empty():
		return {}
	var e: RoadGraph.Edge = fit[rng.randi() % fit.size()]
	e.dug = 1
	e.pit_kind = Roadworks.LANE
	e.pit = Vector2(e.length * 0.5 - 3.0, e.length * 0.5 + 3.0)
	var mid := e.at(e.length * 0.5)
	e.pit_side = 1.0 if h(mid + e.right * 12.0) > h(mid - e.right * 12.0) else -1.0 # from the side of the slope
	return {"edge": e.id, "whole": false, "kind": Roadworks.LANE, "street": e.name, "at": mid, "fallen": "rock"}

# ------------------------------------------------------------- what stands there
const GRASS := Color("6f8a45")
const WOODS := [Color("41683a"), Color("4b7540"), Color("3a5f38"), Color("577f43")]
const ROCK := Color("8a8578")
const SOIL := Color("8d7450")
const TARMAC := Color("54565b")
const GRAVEL := Color("8b7f68")
const PAVING := Color("a39a8c")
const STONE := Color("8f8b80")
const SQUARE := Vector2(-42, -14)  ## from the middle of the town
const WET := Color("5d8f8c")

static func reserve(b: CityBuilder) -> void:
	_find_spans(b.graph)
	if not on:
		return
	for i in plain.size() - 1:
		var d := plain[i + 1] - plain[i]
		b._reserved.add((plain[i] + plain[i + 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5 + 1.5, wide(float(i + 1) / plain.size()) + 3.0))
	b._reserved.add(Train.LINE[-1] + Vector2(0, 11), Vector2.DOWN, Vector2(15, 5.5))
	for e in b.graph.hills:
		b._reserved.add((e.pa + e.pb) * 0.5, e.dir, Vector2(e.length * 0.5 + 0.5, e.half + 2.4))

static func build(b: CityBuilder) -> void:
	if not on:
		return
	b._reseed("tam dao")
	_ground(b)
	_lay(b)
	_edges(b)
	_forest(b)
	Jungle.build(b)
	_river(b)
	_town(b)
	_yards(b)
	_waterfall(b)
	_shed(b)

static func _fine(cx: int, cy: int) -> bool:
	for j in range(cy * CHUNK, mini(_ny, (cy + 1) * CHUNK + 1)):
		for i in range(cx * CHUNK, mini(_nx, (cx + 1) * CHUNK + 1)):
			if _kind[j * _nx + i] != 0:
				return true
	return false

static func _ground(b: CityBuilder) -> void:
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	for cy in ceili((_ny - 1.0) / CHUNK):
		for cx in ceili((_nx - 1.0) / CHUNK):
			var step := 1 if _fine(cx, cy) else 4
			var xs := []
			var ys := []
			for i in range(0, CHUNK + 1, step):
				xs.append(mini(cx * CHUNK + i, _nx - 1))
				ys.append(mini(cy * CHUNK + i, _ny - 1))
			var n := xs.size()
			var v := PackedVector3Array()
			var nor := PackedVector3Array()
			var col := PackedColorArray()
			var idx := PackedInt32Array()
			for j in n:
				for i in n:
					var k: int = ys[j] * _nx + xs[i]
					var what := _kind[k]
					var y := _h[k]
					var s := Vector3(_h[k - 1 if xs[i] > 0 else k] - _h[k + 1 if xs[i] < _nx - 1 else k], _cell * 2.0, _h[k - _nx if ys[j] > 0 else k] - _h[k + _nx if ys[j] < _ny - 1 else k]).normalized()
					v.append(Vector3(_o.x + xs[i] * _cell, y - (0.4 if what == 1 else 0.0), _o.y + ys[j] * _cell))
					nor.append(s)
					var luck := (absi(hash(k)) % 100) / 100.0
					var c: Color = WOODS[absi(hash(k + 7)) % 4].lightened(0.06 * luck)
					if what == 2:
						c = GRASS.lerp(Color("86984f"), luck * 0.5)
					elif what == 4:
						c = ROCK.darkened(0.25 * luck)
					elif what != 0:
						c = c.lerp(GRASS, 0.35)
					if y < 3.0 and what == 0:
						c = c.lerp(GRASS, 0.6)
					c = c.lerp(SOIL if what == 3 else ROCK, smoothstep(0.78, 0.56, s.y) * (0.5 + 0.3 * luck))
					col.append(c)
			for j in n - 1:
				for i in n - 1:
					if xs[i] == xs[i + 1] or ys[j] == ys[j + 1]:
						continue
					var a := j * n + i
					idx.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n])
			for side in 4: # a skirt, so that no gap shows where the next piece has fewer corners
				for i in n - 1:
					var at := [i, (n - 1) * n + i, i * n, i * n + n - 1][side] as int
					var to := at + (1 if side < 2 else n)
					var first := v.size()
					for q: int in [at, to]:
						v.append(v[q] - Vector3(0, 7.0, 0))
						nor.append(nor[q])
						col.append(col[q])
					idx.append_array([at, first, to, to, first, first + 1, at, to, first, to, first + 1, first])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nor
			arr[Mesh.ARRAY_COLOR] = col
			arr[Mesh.ARRAY_TEX_UV] = _zeros(v.size())
			arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			_show(b, m, mat)

static func _zeros(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	return out

static func _show(b: CityBuilder, m: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)

static func _at(p: Vector2, lift: float) -> Vector3:
	return Vector3(p.x, h(p) + lift, p.y)

static func _lay(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var g := b.graph
	for e in g.hills:
		var track := e.name == TRACK
		var side := PAVING if in_town(e.pa) and in_town(e.pb) else GRAVEL
		var top := SOIL.darkened(0.12) if track else TARMAC
		var wide_ := 2.6 if side == PAVING and e.type > 0 else VERGE
		var n := ceili(e.length / 3.0)
		var rows := [[-e.half - wide_, -0.05, side], [-e.half, 0.1, top], [0.0, 0.1, top], [e.half, 0.1, top], [e.half + wide_, -0.05, side]]
		for i in n:
			var s0 := e.length * i / n
			var s1 := e.length * (i + 1) / n
			for r in 4:
				var q0: Array = rows[r]
				var q1: Array = rows[r + 1]
				var edge := r in [0, 3] # a little lower than the tarmac, for where two roads meet
				var y0: float = 0.05 if edge and q0[1] > 0.0 else q0[1]
				var y1: float = 0.05 if edge and q1[1] > 0.0 else q1[1]
				var in0: float = q0[0] - 0.5 * signf(q0[0]) * float(edge and q0[1] > 0.0) # and a little under it
				var in1: float = q1[0] - 0.5 * signf(q1[0]) * float(edge and q1[1] > 0.0)
				k.quad(_at(e.at(s0, in0), y0), _at(e.at(s1, in0), y0), _at(e.at(s1, in1), y1), _at(e.at(s0, in1), y1), Vector3.UP, side if edge else top)
		if e.type > 0:
			var s := 1.5
			while s < e.length - 1.5:
				k.quad(_at(e.at(s, -0.09), 0.15), _at(e.at(s + 2.0, -0.09), 0.15), _at(e.at(s + 2.0, 0.09), 0.15), _at(e.at(s, 0.09), 0.15), Vector3.UP, Color("d8b13f"))
				s += 4.6
	for n in g.nodes.size():
		var some := Array(g.node_edges[n]).map(func(i): return g.edges[i]).filter(func(e): return e.hill)
		if some.is_empty():
			continue
		var r: float = some.map(func(e): return e.half).max()
		var track: bool = some.all(func(e): return e.name == TRACK)
		_round(k, g.nodes[n], r + VERGE, -0.02, PAVING if in_town(g.nodes[n]) else GRAVEL)
		_round(k, g.nodes[n], r, 0.125, SOIL.darkened(0.12) if track else TARMAC)
	var sq := town + SQUARE
	for i in 9: # the square, and the way in from the street
		for j in 9:
			var p := sq + Vector2(i - 4.5, j - 4.5) * 3.8
			k.quad(_at(p, 0.045), _at(p + Vector2(3.8, 0), 0.045), _at(p + Vector2(3.8, 3.8), 0.045), _at(p + Vector2(0, 3.8), 0.045), Vector3.UP, Color("a8937c").darkened(0.07 * ((i + j) % 2)))
	for y in yards:
		_round(k, y[0], y[1] + 0.6, 0.06, Color("9a8f7c"))
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	_show(b, k.build(), mat)

static func _round(k: MeshKit, c: Vector2, r: float, lift: float, col: Color) -> void:
	for i in 12:
		var p := c + Vector2.from_angle(TAU * i / 12.0) * r
		var q := c + Vector2.from_angle(TAU * (i + 1) / 12.0) * r
		for j in 2:
			var a := j * 0.5
			k.quad(_at(c.lerp(p, a), lift), _at(c.lerp(q, a), lift), _at(c.lerp(q, a + 0.5), lift), _at(c.lerp(p, a + 0.5), lift), Vector3.UP, col)

## From where to where a rail along that side of the road runs, so that it closes round a bend.
static func _reach(g: RoadGraph, e: RoadGraph.Edge, side: float, lat: float) -> Vector2:
	var out := Vector2(0, e.length)
	for end in 2:
		var n := e.a if end == 0 else e.b
		var more := -lat
		if g.node_edges[n].size() == 2:
			var o := g.edges[g.node_edges[n][0] if g.node_edges[n][1] == e.id else g.node_edges[n][1]]
			var on_ := e.dir if end == 1 else -e.dir
			var way := o.dir if o.a == n else -o.dir
			var turn := on_.angle_to(way) * (1.0 if end == 1 else -1.0)
			more = lat * tan(clampf(-turn * side, -1.2, 1.2) * 0.5) if o.type == e.type else 0.0
		if end == 0:
			out.x = -more
		else:
			out.y = e.length + more
	return out

## Guard rails where the ground falls away, and a sign at every sharp bend.
static func _edges(b: CityBuilder) -> void:
	var g := b.graph
	for e in g.hills:
		if in_town(e.pa) and in_town(e.pb):
			continue
		for side: float in [-1.0, 1.0]:
			var lat := e.half + VERGE
			var span := _reach(g, e, side, lat)
			var n := ceili((span.y - span.x) / 4.5)
			if n < 1:
				continue
			for i in n:
				var s0 := lerpf(span.x, span.y, float(i) / n)
				var s1 := lerpf(span.x, span.y, float(i + 1) / n)
				var p := e.at(s0, lat * side)
				var q := e.at(s1, lat * side)
				var m := (p + q) * 0.5
				if h(m + e.right * side * 6.0) > h(m) + 0.6 or yards.any(func(y): return y[0].distance_to(m) < y[1] + 1.0) or up(m) and in_town(m):
					continue
				if e.type == CityData.ALLEY:
					b.block(p, 0.35, Vector3(0.28, 0.9, 0.28), e.dir, Color("e9e4d6"))
					b.block(p, 0.72, Vector3(0.3, 0.16, 0.3), e.dir, Color("c93a2c"))
					continue
				b.block(p, 0.35, Vector3(0.16, 0.9, 0.16), e.dir, Color("8f959a"))
				var on_ := Vector3(q.x - p.x, h(q) - h(p), q.y - p.y)
				var z := Vector3(e.right.x, 0, e.right.y)
				var x := on_.normalized()
				var beam := Basis(x, z.cross(x).normalized(), z)
				CityBuilder.Batch.level = (h(p) + h(q)) * 0.5
				b._b.cube.add(Transform3D(beam.scaled_local(Vector3(on_.length() + 0.05, 0.34, 0.08)), b.v3(m, 0.66)), Color(0.78, 0.8, 0.8, 0))
				CityBuilder.Batch.level = NAN
	for n in g.nodes.size():
		if g.node_edges[n].size() != 2 or not up(g.nodes[n]) or in_town(g.nodes[n]):
			continue
		var a := g.edges[g.node_edges[n][0]]
		var c := g.edges[g.node_edges[n][1]]
		if not a.hill or not c.hill or a.type == CityData.ALLEY:
			continue
		var i0 := -a.dir if a.a == n else a.dir
		var i1 := c.dir if c.a == n else -c.dir
		if absf(i0.angle_to(i1)) < deg_to_rad(36):
			continue
		var outer := (i0 - i1).normalized()
		var at := g.nodes[n] + outer * (a.half + VERGE + 0.9)
		b.block(at, 0.9, Vector3(0.12, 1.8, 0.12), outer, Color("8f959a"))
		b.block(at - outer * 0.1, 1.75, Vector3(1.5, 0.7, 0.07), outer, Color("f0c020"), 0.35)
		for j in 3:
			b.block(at - outer * 0.16 + outer.orthogonal() * (j - 1) * 0.46, 1.75, Vector3(0.17, 0.62, 0.05), outer, Color("1d1d20"))

static func _forest(b: CityBuilder) -> void:
	var rng := b.rng
	var size := CHUNK * _cell
	for cy in ceili((_ny - 1.0) / CHUNK):
		for cx in ceili((_nx - 1.0) / CHUNK):
			if not _fine(cx, cy):
				continue
			var o := _o + Vector2(cx, cy) * size
			for i in 196:
				var p := o + (Vector2(i % 14, i / 14) + Vector2(rng.randf(), rng.randf())) * size / 14.0
				if p.y > FOOT - 3.0 or rng.randf() < 0.3:
					continue
				var what := kind(p)
				if what in [1, 2, 4] or p.distance_to(fall) < 30.0 or _blocked(b, p, 3.4):
					continue
				var high := h(p)
				if rng.randf() < smoothstep(60.0, 190.0, high) * 0.55: # pines, the higher the more
					var tall := rng.randf_range(6.0, 11.0)
					b.put("cone", p, tall * 0.56, Vector3(tall * 0.42, tall, tall * 0.42), Vector2.DOWN, Color(0.17, 0.33, 0.2, 0).lightened(rng.randf() * 0.08))
					b.block(p, 0.5, Vector3(0.3, 1.6, 0.3), Vector2.DOWN, Color("5f4632"))
				else:
					b.put("tree", p, -1.9, Vector3.ONE * rng.randf_range(1.05, 1.75), Vector2.from_angle(rng.randf() * TAU), b._pick(CityBuilder.LEAF))

## Whether p is within so many metres of a road up here or of a yard beside one.
static func _blocked(b: CityBuilder, p: Vector2, by: float) -> bool:
	for ei in b.graph.near(p):
		var e := b.graph.edges[ei]
		if Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < e.half + by:
			return true
	return yards.any(func(y): return y[0].distance_to(p) < y[1] + 2.0)

static func _river(b: CityBuilder) -> void:
	var k := MeshKit.new()
	for i in stream.size() - 1:
		var d0 := (stream[i + 1] - stream[maxi(i - 1, 0)]).normalized().orthogonal()
		var d1 := (stream[mini(i + 2, stream.size() - 1)] - stream[i]).normalized().orthogonal()
		var w0 := lerpf(2.6, 4.6, float(i) / stream.size())
		var w1 := lerpf(2.6, 4.6, float(i + 1) / stream.size())
		k.quad(b.v3(stream[i] + d0 * w0, water[i]), b.v3(stream[i + 1] + d1 * w1, water[i + 1]), b.v3(stream[i + 1] - d1 * w1, water[i + 1]), b.v3(stream[i] - d0 * w0, water[i]), Vector3.UP, Color.WHITE)
		if b.rng.randf() < 0.55 and not _blocked(b, stream[i], 3.0): # boulders and white water
			var at := stream[i] + d0 * b.rng.randf_range(-1.1, 1.1) * w0
			var r := b.rng.randf_range(0.7, 1.9)
			CityBuilder.Batch.level = water[i]
			b.block(at, 0.1, Vector3(r, r * 0.8, r * 1.2), Vector2.from_angle(b.rng.randf() * TAU), ROCK.darkened(b.rng.randf() * 0.3))
			if water[i] - water[i + 1] > 0.5:
				b.block(stream[i] + d0 * 0.4, 0.08, Vector3(w0 * 1.3, 0.1, 0.7), (stream[i + 1] - stream[i]).normalized(), Color("dfeeee"))
			CityBuilder.Batch.level = NAN
	b._water(k.build(), Vector3.ZERO, WET)
	var f := MeshKit.new()
	var way := plain.duplicate()
	way.append(plain[-1] + Vector2(-2, 14))
	for i in way.size() - 1:
		var d0 := (way[i + 1] - way[maxi(i - 1, 0)]).normalized().orthogonal()
		var d1 := (way[mini(i + 2, way.size() - 1)] - way[i]).normalized().orthogonal()
		var t0 := float(i) / way.size()
		var t1 := float(i + 1) / way.size()
		var y := func(t: float) -> float: return lerpf(-0.55, -0.1, t) + 0.14 * smoothstep(0.93, 1.0, t)
		f.quad(b.v3(way[i] + d0 * wide(t0), y.call(t0)), b.v3(way[i + 1] + d1 * wide(t1), y.call(t1)), b.v3(way[i + 1] - d1 * wide(t1), y.call(t1)), b.v3(way[i] - d0 * wide(t0), y.call(t0)), Vector3.UP, Color.WHITE)
	b._water(f.build(), Vector3.ZERO, Color("7c6a4c"))
	for s in _spans:
		var e: RoadGraph.Edge = s[4]
		b.landmark(s[0], -0.32, Vector3(s[3] * 2.0, 0.64, s[2] * 2.0), s[1], Color("9d978a"))
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = s[0] + e.right * side * (s[3] - 0.15)
			b.solid.add(at, e.dir, Vector2(s[2], 0.18), 1.0)
			b.block(at, 0.45, Vector3(0.3, 0.9, s[2] * 2.0), e.dir, Color("cfc8b6"))
			for j in 5:
				b.block(at + e.dir * s[2] * (j - 2) * 0.48, 0.6, Vector3(0.42, 1.2, 0.42), e.dir, Color("b9b09c"))

## The railway ends in a shed out in the fields, now that one can see so far.
static func _shed(b: CityBuilder) -> void:
	var c := Train.LINE[-1] + Vector2(0, 11)
	for s: float in [-1.0, 1.0]:
		b.landmark(c + Vector2(s * 4.0, 0), 2.9, Vector3(0.4, 5.8, 28), Vector2.DOWN, Color("b98a5c"))
		b.solid.add(c + Vector2(s * 4.0, 0), Vector2.DOWN, Vector2(14, 0.3), 6.0)
		b.landmark(c + Vector2(s * 2.1, 0), 6.3, Vector3(4.5, 0.25, 29), Vector2.DOWN, Color("8d4a35").darkened(0.06 * (s + 1.0)))
	b.landmark(c - Vector2(0, 14), 2.9, Vector3(8.4, 5.8, 0.4), Vector2.DOWN, Color("b98a5c"))
	b.solid.add(c - Vector2(0, 14), Vector2.RIGHT, Vector2(4.2, 0.3), 6.0)
	b.landmark(c + Vector2(0, 14), 5.6, Vector3(8.4, 1.2, 0.3), Vector2.DOWN, Color("d8c9a4"))
	b._sign("GA VÂN TRÌ", c + Vector2(0, 14.2), 5.6, 5.0, 0.8, Vector2.DOWN)

# ------------------------------------------------------------- the town
static func _town(b: CityBuilder) -> void:
	var rng := b.rng
	var had := b.addresses.size()
	var mine: Array[RoadGraph.Edge] = []
	for e in b.graph.hills:
		if e.type > 0 and in_town(e.pa) and in_town(e.pb) and e.name != "Quốc lộ 2B":
			mine.append(e)
	_church(b, town + Vector2(48, -12))
	_square(b, town + SQUARE)
	var built := b._houses.size()
	b._lot_on = mine
	b._lot(TOWN_FUEL, "fuel", 13.0, 9.0)
	b._lot_on = []
	for i in range(built, b._houses.size()):
		b.lot_houses[i] = b.pois[-1]
	for e in mine:
		for side in [1, -1]:
			var s := 1.0
			while s < e.length - 5.0:
				var style: int = [1, 1, 2, 0, 1, 2, 7][rng.randi() % 7]
				var w := minf(rng.randf_range(7.5, 10.5) if style in [1, 2] else rng.randf_range(5.0, 6.5), e.length - 0.5 - s)
				var depth := rng.randf_range(9.0, 11.5)
				var line := e.half + 2.7
				var c := e.at(s + w * 0.5, (line + depth * 0.5) * side)
				if w < 4.6 or not in_town(c - e.right * side * depth * 0.5) or not in_town(c + e.right * side * (depth * 0.5 + 1.0)) or b._reserved.overlaps(c, e.dir, Vector2(w * 0.5 + 0.1, depth * 0.5)):
					s += 2.0
					continue
				b._house(e, side, s + w * 0.5, c, -e.right * side, w, depth, style, line, {1: rng.randi_range(2, 3), 2: rng.randi_range(4, 6), 0: rng.randi_range(3, 4)}.get(style, 2))
				s += w + rng.randf_range(0.4, 3.5)
	b.hills = b.addresses.slice(had)
	b.addresses.resize(had)
	for a in b.hills:
		a.district = DISTRICT
	for i in 60: # hydrangeas and young pines on the grass
		var p := town + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 110.0
		if not in_town(p) or _blocked(b, p, 3.5) or b._reserved.overlaps(p, Vector2.RIGHT, Vector2(1.2, 1.2)):
			continue
		if i % 2:
			FarBank.tree(b, "longan", p, rng.randf_range(0.7, 1.1))
		else:
			b.block(p, 0.35, Vector3(1.5, 0.7, 1.5), Vector2.DOWN, b._pick(["6c86d6", "a07ad0", "d68ab6", "5f9a48"]))
	_mast(b)
	_gardens(b)
	var gate := roads[1][2][0] as Vector2 # the town's gate over the road up
	var on_: Vector2 = (roads[1][2][1] - gate).normalized()
	for side: float in [-1.0, 1.0]:
		var at := gate + on_ * 10.0 + on_.orthogonal() * side * 6.1
		b.solid.add(at, on_, Vector2(0.5, 0.5), 6.0)
		b.block(at, 3.0, Vector3(0.9, 6.2, 0.9), on_, STONE)
	b.block(gate + on_ * 10.0, 5.7, Vector3(13.2, 0.9, 0.8), on_, Color("9c4732"))
	b._sign("TAM ĐẢO", gate + on_ * 9.5, 5.7, 6.0, 0.8, -on_)

## The stone church from 1937, with its square tower.
static func _church(b: CityBuilder, c: Vector2) -> void:
	var out := Vector2.LEFT
	var along := Vector2.DOWN
	b._reserved.add(c, out, Vector2(19, 11))
	CityBuilder.Batch.level = h(c)
	b.solid.add(c - out * 3.0, out, Vector2(11.0, 5.2), 9.0)
	b.solid.add(c + out * 9.6, out, Vector2(2.6, 2.8), 16.0)
	b.landmark(c, 0.15, Vector3(20, 0.9, 36), out, Color("9a9486"))
	b.landmark(c - out * 3.0, 4.4, Vector3(10, 8.0, 22), out, STONE)
	var bs := CityBuilder.facing(out)
	b._b.gable.add(Transform3D(bs.scaled_local(Vector3(11.2, 4.4, 23.0)), b.v3(c - out * 3.0, 8.4)), Color(0.36, 0.3, 0.28, 0))
	b.landmark(c + out * 9.6, 7.5, Vector3(5.6, 15.0, 5.2), out, STONE.lightened(0.05))
	b.put("cone", c + out * 9.6, 17.6, Vector3(6.4, 5.4, 6.4), out, Color(0.36, 0.3, 0.28, 0))
	b.landmark(c + out * 9.6, 21.2, Vector3(0.24, 2.2, 0.24), out, Color("e8e2d0"))
	b.landmark(c + out * 9.6, 21.5, Vector3(1.2, 0.24, 0.24), out, Color("e8e2d0"))
	b.block(c + out * 12.25, 2.0, Vector3(2.2, 3.4, 0.1), out, Color("4a3426"))
	b.block(c + out * 12.25, 8.0, Vector3(1.9, 1.9, 0.1), out, Color("6fa0c8"), 0.5)
	b.block(c + out * 12.25, 12.2, Vector3(1.3, 2.6, 0.1), out, Color("2b2a2c"))
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var p := c - out * (i * 4.2 - 5.6) + along * side * 5.06
			b.block(p, 4.2, Vector3(1.1, 4.0, 0.12), along * side, Color("f0c878"), 0.45)
			b.block(p - out * 2.1 + along * side * 0.3, 3.4, Vector3(0.7, 6.2, 0.8), along * side, STONE.darkened(0.12))
	CityBuilder.Batch.level = NAN

## The square, where the night market is.
static func _square(b: CityBuilder, c: Vector2) -> void:
	var rng := b.rng
	b._reserved.add(c, Vector2.RIGHT, Vector2(17, 17))
	b._reserved.add(c - Vector2(26, 0), Vector2.RIGHT, Vector2(14, 9)) # open to the street
	CityBuilder.Batch.level = h(c)
	b.put("drum", c, 0.45, Vector3(7, 0.9, 7), Vector2.DOWN, Color(0.66, 0.64, 0.6, 0))
	b.put("drum", c, 0.95, Vector3(6.2, 0.1, 6.2), Vector2.DOWN, Color(0.42, 0.62, 0.7, 0))
	b.solid.add(c, Vector2.RIGHT, Vector2(3.2, 3.2), 1.0)
	CityBuilder.Batch.level = NAN
	var kinds := ["pho", "cafe", "tra_da", "banh_mi_stand", "cafe", "pho"]
	for i in 6:
		var side := 1.0 if i % 2 else -1.0
		b.open_stall(c + Vector2(12.0 * side, (i / 2 - 1) * 9.0), Vector2(-side, 0), kinds[i])
	b.open_stall(c + Vector2(6.0, 8.0), Vector2.UP, "sua_xe")
	for i in 8: # stalls with brocade, honey and su su shoots
		var at := c + Vector2((i % 4) * 5.0 - 7.5, 13.0 if i < 4 else -13.0)
		var out := Vector2(0, -1.0 if i < 4 else 1.0)
		var cloth := b._pick(["b8402f", "2f6d58", "31589a", "c9a13b", "8a4a8f"])
		b.solid.add(at, Vector2.RIGHT, Vector2(1.7, 0.8), 1.2)
		b.block(at, 0.45, Vector3(3.2, 0.9, 1.3), out, Color("8a6a48"))
		for j in 4:
			b.block(at + Vector2(j * 0.75 - 1.1, 0), 1.02, Vector3(0.6, 0.26, 0.9), out, b._pick(["5fa03a", "c93a2c", "e0a030", "7a5ab0", "f0e6c8"]))
		for s: float in [-1.0, 1.0]:
			b.block(at + Vector2(s * 1.55, 0), 1.25, Vector3(0.08, 2.5, 0.08), out, Color("a68f58"))
		b.block(at, 2.5, Vector3(3.6, 0.1, 2.4), out, cloth)
		b._b.lantern.add(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.9), b.v3(at + out * 1.1, 2.1)), Color(0.9, 0.25 + rng.randf() * 0.5, 0.15, 0.9))
	b._sign("CHỢ ĐÊM TAM ĐẢO", c + Vector2(-16.8, 0), 3.2, 7.0, 0.9, Vector2.LEFT)
	for s: float in [-1.0, 1.0]:
		b.block(c + Vector2(-16.6, s * 3.4), 1.8, Vector3(0.16, 3.6, 0.16), Vector2.LEFT, Color("6e6a61"))
	for i in 6:
		b.put("parked", c + Vector2(-15.0, 6.0 + i * 0.8), 0.0, Vector3.ONE, Vector2.LEFT, b._pick(CityBuilder.BIKE_PAINT))

## The television mast at the top of its road.
static func _mast(b: CityBuilder) -> void:
	var top: PackedVector2Array
	for r in roads:
		if r[0] == "Dốc Tháp Truyền Hình":
			top = r[2]
	var on_ := (top[-1] - top[-2]).normalized()
	var c := top[-1] + on_ * 9.0
	CityBuilder.Batch.level = h(top[-1]) - 0.5
	b.landmark(c, 1.5, Vector3(9, 6, 8), on_, Color("d8d2c2"))
	for i in 9:
		var w := lerpf(5.0, 0.9, i / 8.0)
		var col := Color("d23b2a") if i % 2 == 0 else Color("f1ede2")
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				b.landmark(c + Vector2(sx, sy) * w * 0.5, 6.5 + i * 6.0, Vector3(0.42, 6.1, 0.42), on_, col)
		for y: float in [3.6, 6.4]:
			b.landmark(c, y + i * 6.0, Vector3(w, 0.22, w), on_, col)
	b.landmark(c, 64.0, Vector3(0.3, 12.0, 0.3), on_, Color("d23b2a"), 0.6)
	b.put("dome", c + on_.orthogonal() * 2.4, 22.0, Vector3(2.6, 2.6, 2.6), on_, Color(0.93, 0.93, 0.9, 0))
	CityBuilder.Batch.level = NAN

## Su su climbing over its trellises on the slope below the town.
static func _gardens(b: CityBuilder) -> void:
	for i in 48:
		var p := town + Vector2(62 + (i % 8) * 11.5, 92 + (i / 8) * 7.5)
		if in_town(p) or kind(p) == 1 or _blocked(b, p, 6.0):
			continue
		CityBuilder.Batch.level = h(p)
		b.landmark(p, 1.7, Vector3(9.5, 0.35, 4.6), Vector2.DOWN, b._pick(["78b442", "88c04c", "6aa53c"]))
		for s: float in [-1.0, 1.0]:
			b.block(p + Vector2(4.3 * s, 0), 0.3, Vector3(0.14, 3.0, 0.14), Vector2.DOWN, Color("9a8458"))
		CityBuilder.Batch.level = NAN

## A lookout: a low wall round it, and something to stop for.
static func _yards(b: CityBuilder) -> void:
	for i in yards.size():
		var c: Vector2 = yards[i][0]
		var r: float = yards[i][1]
		var view: Vector2 = yards[i][2]
		for j in 20:
			var a := TAU * j / 20.0
			var d := Vector2.from_angle(a)
			if d.dot(view) > -0.15:
				b.block(c + d * (r + 0.25), 0.4, Vector3(2.6, 0.9, 0.35), d, STONE.lightened(0.08))
		var along := view.orthogonal()
		if i == 0:
			b.open_stall(c + view * 5.4 + along * 2.4, -view, "tra_da")
			b.open_stall(c + view * 4.6 - along * 4.0, -view.rotated(0.5), "banh_mi_stand")
			b._sign("ĐÈO TAM ĐẢO", c + view * 7.4, 2.6, 4.6, 0.8, -view)
		else:
			_windmill(b, c + view * 3.6 + along * 3.6, -view)
			b.open_stall(c + view * 5.2 - along * 3.2, -view, "cafe")
			b._sign("CẦU MÂY", c + view * 7.4 - along * 0.5, 2.6, 3.6, 0.8, -view)
			for j in 9:
				b.block(c + view.rotated((j - 4) * 0.28) * 6.9, 0.25, Vector3(1.4, 0.55, 0.7), view, b._pick(["d6503a", "e0b030", "c86ab0", "f0e6c8"]))
		for s: float in [-1.0, 1.0]:
			b.block(c + view * 7.5 + along * s * 1.6, 1.3, Vector3(0.14, 2.6, 0.14), view, Color("6b4630"))

static func _windmill(b: CityBuilder, p: Vector2, out: Vector2) -> void:
	CityBuilder.Batch.level = h(p)
	b.solid.add(p, out, Vector2(1.7, 1.7), 7.0)
	b.put("drum", p, 3.0, Vector3(3.4, 6.0, 3.4), out, Color(0.93, 0.9, 0.82, 0))
	b.put("drum", p, 1.0, Vector3(3.7, 2.0, 3.7), out, Color(0.6, 0.56, 0.5, 0))
	b.put("cone", p, 7.0, Vector3(4.2, 2.4, 4.2), out, Color(0.72, 0.3, 0.22, 0))
	var hub := p + out * 2.1
	for i in 4:
		var bs := CityBuilder.facing(out) * Basis(Vector3.BACK, 0.4 + i * PI * 0.5)
		b._b.cube.add(Transform3D(bs.scaled_local(Vector3(0.9, 3.4, 0.1)), b.v3(hub, 5.6) + bs * Vector3(0, 2.0, 0)), Color(0.95, 0.94, 0.9, 0))
	b.block(hub, 5.6, Vector3(0.6, 0.6, 0.5), out, Color("6b4630"))
	CityBuilder.Batch.level = NAN

## Thác Bạc: white water down a dark rock face into its pool.
static func _waterfall(b: CityBuilder) -> void:
	var rng := b.rng
	var end: Vector2 = Vector2.ZERO
	for r in roads:
		if r[0] == "Đường Thác Bạc":
			end = r[2][-1]
	var out := (end - fall).normalized()
	var along := out.orthogonal()
	CityBuilder.Batch.level = water[0]
	for i in 26:
		var x := rng.randf_range(-11.0, 11.0)
		var tall := 19.0 - absf(x) * 0.75 + rng.randf_range(-2.0, 2.0)
		b.landmark(fall - out * rng.randf_range(6.6, 9.5) + along * x, tall * 0.5 - 2.0, Vector3(rng.randf_range(3.0, 5.5), tall, rng.randf_range(3.0, 5.0)), out.rotated(rng.randf_range(-0.35, 0.35)), Color("5f5d55").darkened(rng.randf() * 0.25))
	for i in 3:
		b.landmark(fall - out * (3.6 - i * 0.15) + along * (i - 1) * 1.15, 8.0 - i % 2, Vector3(1.25, 16.5 - (i % 2) * 2.0, 0.5), out, Color("e6f2f4").darkened(0.05 * (i % 2)), 0.12)
	for i in 7:
		b.block(fall - out * rng.randf_range(0.5, 3.0) + along * rng.randf_range(-2.4, 2.4), 0.1, Vector3(1.4, 0.3, 1.0), out, Color("e9f4f5"))
	for i in 3:
		b._b.steam.add(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.0), b.v3(fall - out * 2.2 + along * (i - 1) * 1.6, 0.4)), Color.WHITE)
	CityBuilder.Batch.level = NAN
	b._sign("THÁC BẠC", end - out * 1.6 + along * 3.0, 2.0, 3.0, 0.7, out)
	b.block(end - out * 1.7 + along * 3.0, 1.0, Vector3(0.14, 2.0, 0.14), out, Color("6b4630"))
