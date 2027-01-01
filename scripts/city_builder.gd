class_name CityBuilder extends Node3D
## Grows the whole city out of the road graph: tube houses, wires, trees,
## stalls, landmarks and the lots for warehouses, garages and petrol stations.

const CHUNK := 80.0

class Batch:
	var mesh: Mesh
	var mat: Material
	var reach: float
	var shadow: bool
	var chunks := {}
	var nodes: Array = []
	var owned: Array = []             ## [multimesh, index, transform, house id]
	var tagged: Array = []            ## [multimesh, index, transform, stall id] of the ones that go home at night
	static var stall := -1            ## the one being set up, if it does
	static var item := -1             ## the thing off the map being built, see items
	static var mute := false          ## nothing is to be built just now
	static var gone := {}             ## houses that make way for something else
	var all: Array = []               ## [multimesh, where its middle is], one per chunk
	var placed: Array = []            ## [multimesh, index, transform, item]
	var crown := 0.0                  ## for a tree: metres its shade reaches, for one of size 1
	var shade := {}                   ## cell of SHADY metres -> [[where it stands, how far its shade reaches]...]
	static var owner := -1            ## house whose parts are being added
	static var frame := Transform3D.IDENTITY   ## where they are added, see set_frame
	static var level := NAN           ## fixed ground height for parts that belong together; NAN = the ground below each
	func _init(m: Mesh, mt: Material, r: float, s := true) -> void:
		mesh = m
		mat = mt
		reach = r
		shadow = s
	func add(xf: Transform3D, custom: Color) -> void:
		if mute:
			return
		if frame != Transform3D.IDENTITY:
			xf = frame * xf
		xf.origin.y += Terrain.h(Vector2(xf.origin.x, xf.origin.z)) if is_nan(level) else level
		var k := Vector2i(floori(xf.origin.x / CHUNK), floori(xf.origin.z / CHUNK))
		if not chunks.has(k):
			chunks[k] = [[], [], [], [], []]
		chunks[k][0].append(xf)
		chunks[k][1].append(custom)
		chunks[k][2].append(owner)
		chunks[k][3].append(stall)
		chunks[k][4].append(item)
		if crown > 0.0:
			var at := Vector2(xf.origin.x, xf.origin.z)
			shade.get_or_add(Vector2i((at / SHADY).floor()), []).append([at, crown * xf.basis.x.length()])
	func commit(parent: Node3D) -> void:
		for k in chunks.keys():
			if not gone.is_empty() and chunks[k][2].any(func(o): return gone.has(o)):
				var kept := range(chunks[k][2].size()).filter(func(i): return not gone.has(chunks[k][2][i]))
				if kept.is_empty():
					continue
				for j in 5:
					var all: Array = chunks[k][j]
					chunks[k][j] = kept.map(func(i): return all[i])
			var xfs: Array = chunks[k][0]
			var cus: Array = chunks[k][1]
			var origin := Vector3((k.x + 0.5) * CHUNK, 0, (k.y + 0.5) * CHUNK)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = Models.plain_colours() # the browser renderer paints them black without
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = xfs.size()
			Models.whiten(mm)
			for i in xfs.size():
				var x: Transform3D = xfs[i]
				x.origin -= origin
				mm.set_instance_transform(i, x)
				mm.set_instance_custom_data(i, cus[i])
				if chunks[k][2][i] >= 0:
					owned.append([mm, i, x, chunks[k][2][i]])
				if chunks[k][3][i] >= 0:
					tagged.append([mm, i, x, chunks[k][3][i]])
				if chunks[k][4][i] >= 0:
					placed.append([mm, i, x, chunks[k][4][i]])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			mi.position = origin
			mi.visibility_range_end = reach
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
			nodes.append(mi)
			all.append([mm, origin])
		chunks.clear()

const PLANTS := {"reeds": 0.9, "banana": 0.9, "bamboo": 0.8, "papaya": 0.5, "areca": 0.4, "longan": 0.6, "jackfruit": 0.6, "tree": 0.4, "willow": 0.4, "sau": 0.5, "rice": 0.2, "banyan": 0.8, "kapok": 0.6}
var weeded := {}                      ## how many of each were pulled up

## Nothing grows up through a bridge, nor out of the road at the end of one: [half the width of a
## plant, for one of size 1] above.
func _weed() -> void:
	for k: String in PLANTS:
		if not _b.has(k):
			continue
		var tall: float = _b[k].mesh.get_aabb().end.y
		for c: Array in _b[k].chunks.values():
			var keep := range(c[0].size()).filter(func(i): return not _in_bridge(c[0][i], tall, PLANTS[k]))
			if keep.size() < c[0].size():
				weeded[k] = weeded.get(k, 0) + c[0].size() - keep.size()
				for j in c.size():
					var all: Array = c[j]
					c[j] = keep.map(func(i): return all[i])

func _in_bridge(at: Transform3D, tall: float, wide: float) -> bool:
	var p := Vector2(at.origin.x, at.origin.z)
	var r := wide * at.basis.x.length()
	for e in graph.decks:
		if not e.bridge:
			continue
		var s := (p - e.pa).dot(e.dir)
		if s < -30.0 or s > e.length + 30.0 or absf((p - e.pa).dot(e.right)) > e.half + 0.35 + r:
			continue
		if s < 0.0 or s > e.length: # the road that leads up to it
			var way := graph.edges[graph.locate(p).edge]
			if Geometry2D.get_closest_point_to_segment(p, way.pa, way.pb).distance_to(p) < way.half + r:
				return true
		elif at.origin.y + tall * at.basis.y.length() > e.top(s) - 1.3 and at.origin.y < e.top(s) + 0.5: # not what stands beside a road above it
			return true
	return false

const PASTELS := ["f0dfae", "bfe0d2", "f2c9b8", "cfdcf0", "e8d2e4", "f4eed8", "d5e6b8", "f0c987"]
const CONCRETES := ["d8d6cf", "f0eee8", "b9bab6", "8f9498", "cbbfae"]
const LIMEWASH := ["d9b968", "cfc6a8", "c9a85e", "b7bfa6", "d8cfb8"]
const TOWER_COLORS := ["e4dfd4", "d9cdb8", "c8d2d6", "e6d7c6"]
const TIN := ["3f6fa8", "a8452f", "4f8a68", "9aa3a8", "7d5a48"]
const TUBE_COLORS := ["e0b354", "d9c48e", "c9d3c0", "9fbfae", "d68f63", "e6ddc6", "b7c7d6", "cf9d84", "e7cf72", "8fb0a4", "c5b3a0", "dcaea0"]
const VILLA_COLORS := ["e3b04b", "dda63f", "e8c873", "d9b777", "ead9a8"]
const MODERN_COLORS := ["c9ccc9", "aeb6ba", "d6cfc2", "9aa7ae"]
const LEAF := ["4f7d3a", "5f8f42", "44703a", "6d9447", "3f6b45"]
const BIKE_PAINT := ["c8322d", "24262c", "e9e6df", "2c5b9b", "8d9299", "7a1f2a", "2f7d6b"]

var graph: RoadGraph
var exits: Array = []                  ## closed roads out of town, see Outskirts
var solid := CollisionGrid.new()       ## what stops the bike
var _reserved := CollisionGrid.new()   ## road corridors, houses and lots
var hills: Array = []                  ## the same up in Tam Đảo, where ordinary jobs do not go
var _lot_on: Array = []                ## the roads a lot may stand on, if not any street
var bars: Array = []                   ## solids only a car runs into
var addresses: Array = []              ## {edge, s, side, no, label, stop, door, out, district}
var pois: Array = []                   ## {id, kind, name, edge, s, stop, out, data}
var rng := RandomNumberGenerator.new()
var metro_line := PackedVector2Array()
var fields: Array[PackedVector2Array] = []   ## the rice fields across the river
var _b := {}
var _limits := points(CityData.LIMITS)
var sites: Array = []                 ## houses still being built, see BuildingSite
var site_nodes := {}                  ## house -> what stands there
var site_meshes: Array = []           ## [mesh, metres from which it shows]
var _mute := false                    ## the next house is one of them
var _houses: Array = []                ## [centre, front, half width, half depth, height]
## Landmarks and flyovers, for telling whether they hide the rider. Their ids start at SIGHTS.
const SIGHTS := 100000
var _sights: Array = []                ## [centre, front, 0, 0, height, base], like _houses
var _blocks := {}                      ## sight -> its big pieces: [centre, front, half width, half depth, bottom, top]
var _block_cells := {}                 ## the same by collision cell: [sight, block]
var _sight_of := {}                    ## collision box -> the sight it belongs to
var overhead: Array[Overhead] = []

## A deck that hides what lies behind and below it.
class Overhead:
	var id: int                        ## of the sight
	var edge: RoadGraph.Edge           ## null for the metro
	var a: Vector2
	var dir: Vector2
	var length: float
	var half: float
	var bottom := 0.0                  ## where there is no edge to ask
	var top := 0.0
	## Whether it cuts the line from a rider at p, whose wheels are at height y, to the camera.
	func covers(p: Vector2, y: float, toward: Vector2, rise: float) -> bool:
		var q := p - a
		var right := dir.orthogonal()
		if absf(q.dot(right)) > half + 25.0 or q.dot(dir) < -25.0 or q.dot(dir) > length + 25.0:
			return false
		for i in 40:
			var s := q.dot(dir)
			if absf(q.dot(right) if edge == null else edge.lat_of(a + q)) < half + 0.5 and s > 0.0 and s < length:
				var hi := top
				var lo := bottom
				if edge != null:
					var up := edge.lift(s)
					hi = edge.base + up + 0.8
					lo = up - 1.3 if edge.bridge else edge.base + (up - Flyover.THICK if up > Flyover.CLEAR else 0.0)
				var line := y + i * 0.6 * rise
				if line < hi and line + 1.7 > lo:
					return true
			q += toward * 0.6
		return false
var _numbers := {}
var _sign_ids := {}
var _sign_texts: Array = []
var _sign_mat: ShaderMaterial
var lamp_mm: MultiMesh
var left_out := {}                     ## lakes and buildings that do not fit, by index
var lamps: Array = []                  ## [node, edge] per signal head

func build(g: RoadGraph) -> void:
	graph = g
	made = CityData.current()
	rng.seed = 36
	_sign_mat = ShaderMaterial.new()
	Cel.dress(_sign_mat, "sign")
	var facade := ShaderMaterial.new()
	Cel.dress(facade, "facade")
	var cube := Models.get_mesh("cube")
	var pm := Models.prop_material()
	_b.house = Batch.new(cube, facade, 420.0)
	_b.cube = Batch.new(cube, pm, 230.0)
	_b.far = Batch.new(cube, pm, 900.0)
	_b.star = Batch.new(Models.get_mesh("star"), pm, 900.0)
	_b.gable = Batch.new(Models.get_mesh("gable"), pm, 420.0)
	_b.tank = Batch.new(Models.get_mesh("drum"), pm, 230.0)
	_b.drum = Batch.new(Models.get_mesh("drum"), pm, 900.0)
	_b.cone = Batch.new(Models.get_mesh("cone"), pm, 900.0)
	_b.dome = Batch.new(Models.get_mesh("dome"), pm, 500.0)
	_b.tree = Batch.new(Models.get_mesh("tree"), Models.leaf_material(), 260.0)
	_b.sau = Batch.new(Models.get_mesh("sau"), Models.leaf_material(), 420.0)
	_b.swept = Batch.new(Models.get_mesh("swept"), pm, 900.0)
	_b.willow = Batch.new(Models.get_mesh("palm"), Models.leaf_material(), 220.0)
	_b.parked = Batch.new(Models.get_mesh("parked"), pm, 110.0)
	for k in ["folk", "folk_hat", "guard", "bench", "angler", "net", "chess", "gym", "speaker"]:
		_b[k] = Batch.new(Models.get_mesh({"folk": "person", "folk_hat": "hat"}.get(k, k)), pm, 130.0)
	_b.signal = Batch.new(cube, Models.solid_material(), 230.0) # never see-through
	_b.stools = Batch.new(Models.get_mesh("stools"), pm, 100.0)
	for k in ["farmer", "buffalo", "hen", "egret"]:
		_b[k] = Batch.new(Models.get_mesh(k), pm, 150.0, false)
	_b.rice = Batch.new(Grove.rice_row(), Models.rice_material(), 130.0, false)
	for k in FarBank.TREES:
		_b[k] = Batch.new(Models.get_mesh(k), Models.leaf_material(), 230.0)
	for k in ["well", "hip", "dinh", "cong_lang"]:
		_b[k] = Batch.new(Models.get_mesh(k), pm, 420.0)
	for k in TapThe.REACH.keys() + ["tin_sheet", "wedge"]:
		_b[k] = Batch.new(Models.get_mesh(k), pm, 230.0)
	for k in CROWNS:
		_b[k].crown = CROWNS[k]
	_b.roof_panel = Batch.new(Models.get_mesh("roof_panel"), pm, 420.0)
	for k in ["car", "suv", "mpv", "taxi", "taxi_hatch", "taxi_mpv", "ambulance", "bus"]: # waiting at the airport, at schools and hospitals
		_b[k] = Batch.new(Models.get_mesh(k), pm, 230.0)
	_b.vendor = Batch.new(Models.get_mesh("vendor"), pm, 110.0)
	for k in STALLS:
		_b[k] = Batch.new(Models.get_mesh(k), pm, 120.0)
	var vapour := ShaderMaterial.new()
	vapour.shader = load("res://shaders/steam.gdshader")
	_b.steam = Batch.new(Models.steam(), vapour, 90.0, false)
	_b.sampan = Batch.new(Models.get_mesh("sampan"), pm, 320.0)
	_b.reeds = Batch.new(Models.get_mesh("reeds"), Models.leaf_material(), 130.0)
	_b.banana = Batch.new(Models.get_mesh("banana"), Models.leaf_material(), 200.0)
	_b.lantern = Batch.new(Models.get_mesh("lantern"), pm, 110.0, false)
	var q := QuadMesh.new()
	_b.sign = Batch.new(q, _sign_mat, 150.0, false)
	for t in CityData.SHOP_SIGNS:
		_sign_id(t)
	TamDao.reserve(self)
	Outskirts.reserve(self)
	_roads()
	for e in graph.streets:
		_reserved.add((e.pa + e.pb) * 0.5, e.dir, Vector2(e.length * 0.5 + 0.5, e.half + RoadGraph.WALK[e.type] - 0.06))
	for n in graph.rings:
		for i in 4: # nothing stands on a roundabout or its pavement
			_reserved.add(graph.nodes[n], Vector2.from_angle(i * PI / 4), Vector2(RoadGraph.RING + RoadGraph.WALK[1], 7.8))
	for t in track_gaps():
		_reserved.add((t.pa + t.pb) * 0.5, t.dir, Vector2(t.length * 0.5, 2.6))
	_later = true
	_reserved.add(Train.river_gate(graph) - Vector2(0, 20), Vector2.RIGHT, Vector2(4.5, 20)) # under the railway bridge
	Rails.reserve(self)
	Airport.reserve(self)
	_buildings()
	_lots()
	_embankment()
	var before := addresses.size()
	var walls := solid.c.size()
	Villas.rows(self)
	_dead_ends()
	for t in [CityData.AVENUE, CityData.STREET, CityData.ALLEY]:
		for e in graph.streets:
			if e.type == t:
				for side in [1, -1]: # each road rolls its own dice, so editing one leaves the others alone
					_reseed("front", e.pa.round(), e.name + str(side))
					_frontage(e, side)
	_infill()
	Outskirts.suburbs(self)
	_reseed("river")
	Riverside.infill(self)
	_reseed("far bank")
	FarBank.infill(self)
	Sandbank.build(self)
	Outskirts.country(self)
	Outskirts.barriers(self)
	_reseed("airport")
	Airport.build(self)
	Outskirts.border(self)
	_make_way(before, walls)
	addresses = addresses.filter(func(a): return not graph.edges[a.edge].closed)
	for i in CityData.LANDS.size():
		_lay_land(i, self)
	Backs.build(self)
	BuildingSite.build(self)
	_later = false
	for e in graph.decks:
		if e.bow != 0.0:
			Flyover.keep_clear(self, e)
	for e in graph.streets:
		_reseed("furniture", e.pa.round(), e.name)
		_furniture(e)
	TamDao.build(self)
	_lakeside()
	_street_signs()
	_signals()
	_barricades()
	_roundabouts()
	Canal.build(self)
	for e in graph.decks:
		if e.under:
			Tunnel.build(self, e)
		elif not e.bridge:
			Flyover.build(self, e)
	_weed()
	_measure()
	_measure_crowns()
	for k in _b:
		_b[k].commit(self)
		for o in _b[k].tagged:
			_early[o[3]].parts.append(o)
		_b[k].tagged.clear()
	Batch.gone = {}
	_make_atlas()
	_flood_sheet()

# ---------------------------------------------------------------- helpers
func _reseed(what: String, at := Vector2.ZERO, extra := "") -> void:
	rng.seed = hash("%s %d %d %s" % [what, at.x, at.y, extra])

## Everything added until clear_frame() is drawn round `at`, turned and scaled.
func set_frame(at: Vector2, degrees: float, size := 1.0) -> void:
	var a := deg_to_rad(degrees)
	Batch.frame = Transform3D(Basis(Vector3.UP, -a).scaled(Vector3.ONE * size), v3(at))
	solid.frame = Transform2D(a, Vector2(size, size), 0.0, at)
	_reserved.frame = solid.frame
	Batch.level = Terrain.h(at)

func clear_frame() -> void:
	Batch.frame = Transform3D.IDENTITY
	Batch.level = NAN
	solid.frame = Transform2D.IDENTITY
	_reserved.frame = Transform2D.IDENTITY

## How high the thing behind a collision box reaches.
var _house_at := {}
func top_of(id: int) -> float:
	if _house_at.is_empty():
		for i in _houses.size():
			_house_at[Vector2i((_houses[i][0] * 10.0).round())] = i
	var c := solid.c[id]
	if _sight_of.has(id): # its pieces are looked at one by one
		return -INF
	var i: int = _house_at.get(Vector2i((c * 10.0).round()), -1)
	return _houses[i][4] + _houses[i][5] if i >= 0 else solid.height[id] + Terrain.h(c)

func _of(id: int) -> Array:
	return _sights[id - SIGHTS] if id >= SIGHTS else _houses[id]

## Everything added until end_sight() belongs to one landmark.
func begin_sight(c: Vector2, base := 0.0) -> int:
	Batch.owner = SIGHTS + _sights.size()
	_sights.append([c, Vector2.DOWN, 0.0, 0.0, 0.0, base])
	return Batch.owner

func end_sight() -> void:
	Batch.owner = -1

## 1: a shape measured from its middle, 2: from its foot, 0: not one to cut.
static func _shape(batch: String) -> int:
	return 1 if batch in ["cube", "far", "tank", "drum", "cone", "dome"] else 2 if batch in ["gable", "hip"] else 0

## Finds out how tall the landmarks are and which of their pieces can hide a road.
func _measure() -> void:
	var decks := {}
	for o in overhead:
		decks[o.id] = true
	for k in _b:
		var shape := _shape(k)
		if shape == 0:
			continue
		for ch in _b[k].chunks.values():
			for i in ch[0].size():
				var id: int = ch[2][i]
				if id < SIGHTS:
					continue
				var x: Transform3D = ch[0][i]
				var s: Array = _sights[id - SIGHTS]
				var tall := x.basis.y.length()
				var low := x.origin.y - (tall * 0.5 if shape == 1 else 0.0)
				s[4] = maxf(s[4], low + tall - s[5] + 0.1)
				var wide := x.basis.x.length()
				var deep := x.basis.z.length()
				if decks.has(id) or minf(wide, deep) < 1.2 or maxf(wide, deep) < 2.5 or low + tall - s[5] < 2.5 or x.basis.y.y < tall * 0.999:
					continue
				if not _blocks.has(id):
					_blocks[id] = []
				var c := Vector2(x.origin.x, x.origin.z)
				var f := Vector2(x.basis.z.x, x.basis.z.z).normalized()
				var bl := [c, f, wide * 0.5, deep * 0.5, low, low + tall]
				_blocks[id].append(bl)
				var r := Vector2(absf(f.y) * wide + absf(f.x) * deep, absf(f.x) * wide + absf(f.y) * deep) * 0.5
				for gx in range(floori((c.x - r.x) / CollisionGrid.CELL), floori((c.x + r.x) / CollisionGrid.CELL) + 1):
					for gy in range(floori((c.y - r.y) / CollisionGrid.CELL), floori((c.y + r.y) / CollisionGrid.CELL) + 1):
						var key := Vector2i(gx, gy)
						if not _block_cells.has(key):
							_block_cells[key] = []
						_block_cells[key].append([id, bl])

var _crowns := {}                      ## tree tops by collision cell: [middle, half width, half height]

func _measure_crowns() -> void:
	for k in _b:
		if _b[k].mat != Models.leaf_material():
			continue
		var box: AABB = _b[k].mesh.get_aabb()
		var wide := maxf(box.size.x, box.size.z) * 0.45
		for ch in _b[k].chunks.values():
			for x: Transform3D in ch[0]:
				var size := x.basis.y.length()
				var c := x.origin + Vector3(0, box.end.y * 0.68 * size, 0) # leaves start about a third of the way up
				var key := Vector2i(floori(c.x / CollisionGrid.CELL), floori(c.z / CollisionGrid.CELL))
				if not _crowns.has(key):
					_crowns[key] = []
				_crowns[key].append([c, wide * size, box.end.y * 0.32 * size])

## The isometric camera sits far away, so distance culling is off for it.
func far_sight(on: bool) -> void:
	for k in _b:
		for mi in _b[k].nodes:
			mi.visibility_range_end = 0.0 if on else _b[k].reach
	for q in site_meshes:
		q[0].visibility_range_end = 0.0 if on else q[1]

## Whether a tree top stands between a rider at p, height y, and the camera.
func behind_tree(p: Vector2, y: float, toward: Vector3) -> bool:
	var eye := Vector3(p.x, y, p.y)
	var on := p + Vector2(toward.x, toward.z).normalized() * 9.0
	var cell := Vector2i(floori(on.x / CollisionGrid.CELL), floori(on.y / CollisionGrid.CELL))
	for gx in range(-1, 2):
		for gy in range(-1, 2):
			for t in _crowns.get(cell + Vector2i(gx, gy), []):
				var squash := Vector3(t[1], t[2], t[1])
				var o: Vector3 = (eye - t[0]) / squash
				var d := toward / squash
				var near := maxf(0.0, -o.dot(d) / d.length_squared())
				if (o + d * near).length() < 0.95:
					return true
	return false

## Whether part of a landmark, stands at p and height y.
func sight_at(p: Vector2, y: float) -> bool:
	for e in _block_cells.get(Vector2i(floori(p.x / CollisionGrid.CELL), floori(p.y / CollisionGrid.CELL)), []):
		var bl: Array = e[1]
		if y < bl[4] or y > bl[5]:
			continue
		var q: Vector2 = p - bl[0]
		if absf(q.dot(bl[1])) < bl[3] + 0.4 and absf(q.dot(bl[1].orthogonal())) < bl[2] + 0.4:
			return true
	return false

## Notes a deck that may hide the rider. Its other pieces are added until end_sight().
func begin_deck(a: Vector2, dir: Vector2, length: float, half: float, edge: RoadGraph.Edge = null) -> Overhead:
	var o := Overhead.new()
	o.id = begin_sight(a + dir * length * 0.5, edge.base if edge != null else 0.0)
	o.a = a
	o.dir = dir
	o.length = length
	o.half = half
	o.edge = edge
	overhead.append(o)
	return o

func sheet(o: Overhead, mi: MeshInstance3D) -> void:
	mi.material_override = Models.prop_material()
	_sights[o.id - SIGHTS][4] = mi.mesh.get_aabb().end.y + 0.1

## Whether a deck stands between the camera and a rider at p, on deck `on` if any.
func covered(p: Vector2, y: float, toward: Vector2, rise: float, on := -1) -> bool:
	for o in overhead:
		if (on < 0 or o.edge == null or o.edge.id != on) and o.covers(p, y, toward, rise):
			return true
	return false

## The flyover whose ramp is still near the ground at p, or -1.
func ramp_at(p: Vector2) -> int:
	for o in overhead:
		if o.edge != null:
			var s := (p - o.a).dot(o.dir)
			if s > 0.0 and s < o.length and absf(o.edge.lat_of(p)) < o.half + 0.5 and o.edge.lift(s) < 1.5:
				return o.edge.id
	return -1

const OPEN := 24.0                     ## metres without a house

## Whether nothing taller than a rider stands anywhere near p.
const PATCH := 24.0
var _crops := {}                       ## square of PATCH metres -> the rice in it: [outline, its box, how tall]

func sow(f: PackedVector2Array, box: Rect2, tall: float) -> void:
	var to := (box.end / PATCH).floor()
	var from := (box.position / PATCH).floor()
	for x in range(int(from.x), int(to.x) + 1):
		for y in range(int(from.y), int(to.y) + 1):
			_crops.get_or_add(Vector2i(x, y), []).append([f, box, tall])

## How tall the rice is where you stand, and how many metres in from the bank that is: zero outside a field.
func rice_at(p: Vector2) -> Vector2:
	for c in _crops.get(Vector2i((p / PATCH).floor()), []):
		if c[1].has_point(p) and Geometry2D.is_point_in_polygon(p, c[0]):
			var f: PackedVector2Array = c[0]
			var least := INF
			for i in f.size():
				least = minf(least, Geometry2D.get_closest_point_to_segment(p, f[i - 1], f[i]).distance_to(p))
			return Vector2(c[2], least)
	return Vector2.ZERO

const MIRE := 0.42                 ## metres of water and mud in the middle of a rice field

static func mire(inset: float) -> float:
	return MIRE * smoothstep(0.6, 4.0, inset)

var _plots_out: Array = []             ## see field_spots
var _plots_done := false

## Corners of the banks out among the rice where somebody can wait for a delivery, like `addresses`; off: metres from the road.
func field_spots() -> Array:
	if _plots_done:
		return _plots_out
	_plots_done = true
	for f in fields:
		var c := Vector2.ZERO
		for q in f:
			c += q / f.size()
		for q in f:
			var p := q + (q - c).normalized() * FarBank.BUND
			var at := graph.locate(p)
			var road := graph.edges[at.edge]
			if at.dist < road.half + 16.0 or at.dist > 90.0 or road.deck or road.rail or road.shut or at.s < 4.0 or at.s > road.length - 4.0:
				continue
			if rice_at(p) != Vector2.ZERO or not CityData.open_land(p) or solid.push_out(p, 1.0)[1] != Vector2.ZERO or _plots_out.any(func(a): return a.stop.distance_to(p) < 12.0):
				continue
			var out := (q - c).normalized()
			_plots_out.append({"edge": road.id, "s": at.s, "side": 1 if at.lat > 0.0 else -1, "no": 0, "label": "Rice field, " + road.name, "stop": p, "door": p - out * 1.7, "out": out,
				"district": CityData.district_of(p), "off": at.dist})
	return _plots_out

func in_the_open(p: Vector2) -> bool:
	for list: Array in [_houses, _sights]:
		for h in list:
			if h[4] > 0.0 and h[0].distance_squared_to(p) < pow(OPEN + minf(h[2], h[3]), 2.0):
				return false
	return true

func _claim(c: Vector2, front: Vector2, w: float, depth: float, tall: float) -> void:
	Batch.owner = _houses.size()
	_houses.append([c, front, w * 0.5, depth * 0.5, tall, 0.0 if is_nan(Batch.level) else Batch.level])

static func points(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

## Basis whose +Z faces the given ground direction.
static func facing(d: Vector2) -> Basis:
	var z := Vector3(d.x, 0, d.y)
	return Basis(Vector3.UP.cross(z), Vector3.UP, z)

func put(batch: String, p: Vector2, y: float, size: Vector3, out: Vector2, col: Color) -> void:
	_b[batch].add(Transform3D(facing(out).scaled_local(size), v3(p, y)), col)

func block(p: Vector2, y: float, size: Vector3, out: Vector2, col: Color, glow := 0.0) -> void:
	put("cube", p, y, size, out, Color(col.r, col.g, col.b, glow))

func landmark(p: Vector2, y: float, size: Vector3, out: Vector2, col: Color, glow := 0.0) -> void:
	put("far", p, y, size, out, Color(col.r, col.g, col.b, glow))

## The yellow star on a flag this tall, whose cloth faces `out`.
func flag_star(p: Vector2, y: float, tall: float, out: Vector2, deep := 0.16) -> void:
	put("star", p, y, Vector3(tall * 0.72, tall * 0.72, deep), out, Color(1.0, 0.86, 0.16, 0.4))

func _pick(list: Array) -> Color:
	return Color(list[rng.randi() % list.size()])

func _sign_id(text: String) -> int:
	if not _sign_ids.has(text):
		_sign_ids[text] = _sign_texts.size()
		_sign_texts.append(text)
	return _sign_ids[text]

func _sign(text: String, p: Vector2, y: float, w: float, h: float, out: Vector2) -> void:
	_b.sign.add(Transform3D(facing(out).scaled_local(Vector3(w, h, 1)), v3(p, y)), Color(_sign_id(text), 0, 0))

# ---------------------------------------------------------------- ground
func _roads() -> void:
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	Tunnel.open(mat, graph, true)
	var k := MeshKit.new()
	var pave := Color("a39a8c")
	Outskirts.roads(self, k)
	for x in range(-1250, 280, 90):
		for z in range(-840, 960, 90):
			var o := Vector3(x, 0, z)
			var east := minf(90.0, 278.0 - x)
			if Terrain.near(Vector2(x, z), 90.0):
				_raised(k, Rect2(x, z, east, 90.0), pave)
				if x + 90 > 278:
					_raised(k, Rect2(278, z, 26, 90), pave, true)
				continue
			var land := PackedVector2Array([Vector2(x, z), Vector2(x + east, z), Vector2(x + east, z + 90), Vector2(x, z + 90)])
			var town := PackedVector2Array([Vector2(x, 9000), Vector2(x + east, 9000), Vector2(x + east, Outskirts.south(x + east))])
			for i in range(CityData.RIVER.size() - 2, -1, -2): # not under the river
				if CityData.RIVER[i] > x and CityData.RIVER[i] < x + east:
					town.insert(3, Vector2(CityData.RIVER[i], CityData.RIVER[i + 1]))
			town.append(Vector2(x, Outskirts.south(x)))
			for part in Geometry2D.intersect_polygons(land, town):
				var t := Geometry2D.triangulate_polygon(part)
				for i in range(0, t.size(), 3):
					k.tri(v3(part[t[i]]), v3(part[t[i + 1]]), v3(part[t[i + 2]]), Vector3.UP, pave, MeshKit.PAINT)
	var dirt := Color("86714f")
	var tone := [Color("77746e"), Color("55575c"), Color("4c4e54")]
	# every surface has a height of its own: two at the same one flicker through each other
	var soil := func(e: RoadGraph.Edge) -> bool: return Riverside.here(e) or FarBank.lane(e)
	for e in graph.streets:
		_strip(k, e, -e.half - 0.3, e.half + 0.3, 0.0, e.length, 0.008, Color("c9c2b2") if e.type > 0 else Color("5d5a55"))
	var low := range(graph.nodes.size()).filter(func(n): return not Array(graph.node_edges[n]).all(func(i): return graph.edges[i].hill))
	for n in low:
		_disc(k, n, 0.3, 0.008, Color("c9c2b2"))
	for t in 3:
		for e in graph.streets:
			if e.type == t:
				var bare: bool = soil.call(e)
				_strip(k, e, -e.half, e.half, 0.0, e.length, 0.016 if bare else 0.024 + 0.008 * t, dirt if bare else tone[t])
		for n in low:
			var best := 0
			for ei in graph.node_edges[n]:
				best = maxi(best, graph.edges[ei].type)
			if best == t:
				var bare := true # earth only where nothing but earth lanes meet
				for ei in graph.node_edges[n]:
					bare = bare and soil.call(graph.edges[ei])
				_disc(k, n, 0.0, 0.016 if bare else 0.024 + 0.008 * t, dirt if bare else tone[t])
	var paint := Color("d9d6c8")
	for e in graph.streets:
		for q: Vector2 in graph.lines(e):
			if e.type == CityData.AVENUE:
				for lat in [-0.18, 0.18]:
					_strip(k, e, lat - 0.08, lat + 0.08, q.x, q.y, 0.052, Color("d8b13f"))
				_dashes(k, e, [-4.0, 4.0], q, 2.5, 7.0, paint)
			else:
				_dashes(k, e, [0.0], q, 1.8, 5.0, paint)
		if e.rail:
			var s := 0.0
			while s < e.length:
				_strip(k, e, -1.1, 1.1, s, minf(s + 0.35, e.length), 0.045, Color("5b4a3a"))
				s += 1.1
			for lat in [-0.6, 0.6]:
				_strip(k, e, lat - 0.07, lat + 0.07, 0.0, e.length, 0.06, Color("b8b4ab"))
		for end in [e.a, e.b]:
			if graph.signals.has(end) and e.type > 0:
				var back := graph.stop_back(end, e)
				var on := graph.free_of(end, e)
				if back > on: # people cross on foot only where avenues meet
					var base := graph.node_trim[end] + on + 0.6 if end == e.a else e.length - graph.node_trim[end] - on - 3.0
					var lat := -e.half + 0.5
					while lat < e.half - 0.4:
						_strip(k, e, lat, lat + 0.5, base, base + 2.4, 0.052, paint)
						lat += 1.05
				# the stop line, over the lanes that lead up to the junction
				var line := graph.node_trim[end] + back + 0.2
				var near := e.inner + 0.3 if e.inner > 0.0 else 0.3
				if end == e.b:
					_strip(k, e, near, e.half - 0.3, e.length - line - 0.45, e.length - line, 0.052, paint)
				else:
					_strip(k, e, -e.half + 0.3, -near, line, line + 0.45, 0.052, paint)
	for t in track_gaps():
		_strip(k, t, -2.1, 2.1, 0.0, t.length, 0.02, Color("5d5a55"))
		var s := 0.0
		while s < t.length:
			_strip(k, t, -1.1, 1.1, s, minf(s + 0.35, t.length), 0.045, Color("5b4a3a"))
			s += 1.1
		for lat in [-0.6, 0.6]:
			_strip(k, t, lat - 0.07, lat + 0.07, 0.0, t.length, 0.06, Color("b8b4ab"))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Stretches of the railway on land that no road follows, as loose edges. The last
## one crosses the dyke road to the foot of the bridge.
func track_gaps() -> Array:
	var out := []
	for q in [[Train.LINE[0], Train.LINE[1]], [Train.LINE[Train.FORK - 1], Train.LINE[Train.FORK]], [Train.LINE[-2], Train.river_gate(graph)]]:
		var e := RoadGraph.Edge.new()
		e.pa = q[0]
		e.pb = q[1]
		e.steep = Terrain.h(e.pa) > 0.0
		e.length = e.pa.distance_to(e.pb)
		e.dir = (e.pb - e.pa) / e.length
		e.right = Vector2(-e.dir.y, e.dir.x)
		e.half = 2.1
		out.append(e)
	return out

## One sheet of water over all the low ground; the shader raises it with the flood.
func _flood_sheet() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 7.0
	var done := {}
	for b in CityData.BASINS:
		var n := ceili(b[2] / step) + 1
		var c := Vector2i(roundi(b[0] / step), roundi(b[1] / step))
		for x in range(c.x - n, c.x + n):
			for z in range(c.y - n, c.y + n):
				if done.has(Vector2i(x, z)):
					continue
				done[Vector2i(x, z)] = true
				var pts := [Vector2(x, z) * step, Vector2(x + 1, z) * step, Vector2(x + 1, z + 1) * step, Vector2(x, z + 1) * step]
				var lows := pts.map(Weather.bowl)
				if lows.max() <= 0.0 or x * step > maxf(278.0, Riverside.shore(z * step)) + 3.0:
					continue
				for i in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(lows[i], 0))
					st.add_vertex(v3(pts[i]))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/flood.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## A dashed line from q.x to q.y, spaced so that it comes out even and carries on into the next road.
func _dashes(k: MeshKit, e: RoadGraph.Edge, lats: Array, q: Vector2, long: float, every: float, col: Color) -> void:
	if q.y - q.x < long:
		return
	var n := maxi(1, roundi((q.y - q.x) / every))
	var gap := (q.y - q.x) / n
	for i in n:
		var s := q.x + (i + 0.5) * gap - long * 0.5
		for lat: float in lats:
			_strip(k, e, lat - 0.08, lat + 0.08, s, s + long, 0.052, col)

func _strip(k: MeshKit, e: RoadGraph.Edge, l0: float, l1: float, s0: float, s1: float, y: float, col: Color) -> void:
	if s1 <= s0:
		return
	if not e.steep:
		if e.high:
			y += Terrain.h(e.at(s0, l0))
		k.quad(v3(e.at(s0, l0), y), v3(e.at(s1, l0), y), v3(e.at(s1, l1), y), v3(e.at(s0, l1), y), Vector3.UP, col)
		return
	var s := s0
	while s < s1 - 0.001: # whole stretches where it is level, metre by metre where it slopes
		var to := minf(s + 6.0, s1)
		var up := [Terrain.h(e.at(s, l0)), Terrain.h(e.at(to, l0)), Terrain.h(e.at(s, l1)), Terrain.h(e.at(to, l1)), Terrain.h(e.at((s + to) * 0.5, (l0 + l1) * 0.5))]
		var level: bool = up.max() - up.min() < 0.002
		var n := 1 if level else ceili(to - s)
		var m := 1 if level else ceili((l1 - l0) / 2.0)
		for i in n:
			for j in m:
				var q := []
				for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
					var p := e.at(lerpf(s, to, c.x / n), lerpf(l0, l1, c.y / m))
					q.append(v3(p, Terrain.h(p) + y))
				k.quad(q[0], q[1], q[2], q[3], Vector3.UP, col)
		s = to

## Ground on and beside the embankment, laid in small tiles that follow the slope.
func _raised(k: MeshKit, r: Rect2, pave: Color, only_high := false) -> void:
	var gx := ceili(r.size.x / 10.0)
	var gy := ceili(r.size.y / 10.0)
	var size := Vector2(r.size.x / gx, r.size.y / gy)
	for i in gx:
		for j in gy:
			var o := r.position + size * Vector2(i, j)
			var up := 0.0
			for c in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE, Vector2(0.5, 0.5)]:
				up = maxf(up, Terrain.h(o + size * c))
			if up <= 0.0:
				if o.y + size.y < Outskirts.south(o.x + size.x * 0.5) - 6.0: # under the river
					continue
				if not only_high:
					k.quad(v3(o), v3(o + Vector2(size.x, 0)), v3(o + size), v3(o + Vector2(0, size.y)), Vector3.UP, pave, MeshKit.PAINT)
				continue
			var t := size / 5.0
			for a in 5:
				for b in 5:
					var q := []
					var hi := 0.0
					var lo := INF
					for c in [Vector2(a, b), Vector2(a + 1, b), Vector2(a + 1, b + 1), Vector2(a, b + 1)]:
						var p: Vector2 = o + t * c
						var y := Terrain.h(p)
						hi = maxf(hi, y)
						lo = minf(lo, y)
						q.append(v3(p, y - minf(0.05, y))) # a hair low, so that roads never sink into it
					var grass := hi - lo > 0.02 and _off_road(o + t * Vector2(a + 0.5, b + 0.5), 2.4)
					k.quad(q[0], q[1], q[2], q[3], Vector3.UP, Color("6d9348") if grass else pave, MeshKit.PLAIN if grass else MeshKit.PAINT)

func _disc(k: MeshKit, n: int, extra: float, y: float, col: Color) -> void:
	var r := 0.0
	for ei in graph.node_edges[n]:
		r = maxf(r, graph.edges[ei].half)
	if graph.rings.has(n):
		r = RoadGraph.RING
	r += extra
	var sides := 48 if graph.rings.has(n) else 14
	var c := v3(graph.nodes[n], y + Terrain.h(graph.nodes[n]))
	var uneven := false
	for ei in graph.node_edges[n]:
		uneven = uneven or graph.edges[ei].steep
	if uneven:
		var rings := ceili(r)
		for j in rings:
			for i in 14:
				var q := []
				for u in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
					var p: Vector2 = graph.nodes[n] + Vector2.from_angle(TAU * u.x / 14.0) * r * u.y / rings
					q.append(v3(p, Terrain.h(p) + y))
				k.quad(q[0], q[1], q[2], q[3], Vector3.UP, col)
		return
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		k.tri(c, c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(b), 0, sin(b)) * r, Vector3.UP, col)

# ---------------------------------------------------------------- buildings
func _style_for(e: RoadGraph.Edge, district: int, old := false) -> int:
	var odds: Array = MIX[district]
	var r := rng.randf()
	if CityData.old_lane(e.name) or old:
		return 7 if r < 0.62 else 0 if r < 0.86 else 1
	if e.type == CityData.AVENUE:
		if r < 0.2:
			return 2
		if r < (0.32 if district >= 4 else 0.24):
			return 9 if district != 0 else 8
		r = rng.randf()
	elif e.type == CityData.ALLEY:
		r *= 0.86 # the last entries are blocks too big for an alley
	for i in range(0, odds.size(), 2):
		r -= odds[i + 1]
		if r < 0.0:
			return odds[i]
	return 0

## House styles per district as [style, share, ...].
## 0 tube house, 1 villa, 2 office, 4 collective block, 6 new-built tube house,
## 7 merchant house, 8 pastel "palace", 9 apartment tower
const MIX := [
	[0, 0.42, 7, 0.36, 8, 0.10, 6, 0.08, 1, 0.04],
	[1, 0.45, 0, 0.22, 8, 0.12, 6, 0.11, 7, 0.02, 2, 0.08],
	[0, 0.40, 6, 0.24, 8, 0.20, 7, 0.04, 4, 0.12],
	[1, 0.48, 8, 0.18, 0, 0.18, 6, 0.10, 2, 0.06],
	[6, 0.32, 8, 0.28, 0, 0.18, 1, 0.12, 7, 0.06, 9, 0.04],
	[6, 0.30, 0, 0.26, 8, 0.20, 1, 0.08, 4, 0.08, 9, 0.08],
	[0, 0.36, 6, 0.24, 8, 0.18, 7, 0.06, 4, 0.12, 9, 0.04],
	[7, 1.0], # Phúc Tân builds its own shacks, see riverside.gd
	[0, 1.0], # and so do the villages, see far_bank.gd
	[1, 1.0], # and Tam Đảo, see tam_dao.gd
]

## A house closes off every dead end, looking back down the alley; a wall where no house fits.
func _dead_ends() -> void:
	for n in graph.nodes.size():
		if not graph.blind(n):
			continue
		var e := graph.edges[graph.node_edges[n][0]]
		if Riverside.here(e) or FarBank.here(e):
			continue
		_reseed("dead end", graph.nodes[n])
		var on := e.dir if e.b == n else -e.dir
		var across := RoadGraph.Edge.new() # stands in for a road, so that the house can face it
		across.type = CityData.ALLEY
		across.name = "dead end"
		across.id = e.id
		across.dir = -on.orthogonal()
		across.right = on
		var w := (e.half + RoadGraph.WALK[0]) * 2.0 - 0.1
		var built := false
		for depth in [8.0, 6.0, 4.0, 3.0]:
			var c: Vector2 = graph.nodes[n] + on * (0.62 + depth * 0.5)
			if not _reserved.overlaps(c, across.dir, Vector2(w * 0.5 - 0.03, depth * 0.5 - 0.03)):
				_house(across, 1, 0.0, c, -on, w, depth, [0, 6, 8][rng.randi() % 3], 0.0)
				built = true
				break
		if not built:
			var p: Vector2 = graph.nodes[n] + on * 0.75
			block(p, 1.2, Vector3(w, 2.4, 0.25), on, _pick(LIMEWASH))
			solid.add(p, across.dir, Vector2(w * 0.5, 0.13), 2.4)

func _frontage(e: RoadGraph.Edge, side: int) -> void:
	if Riverside.here(e):
		Riverside.frontage(self, e, side)
		return
	if FarBank.here(e):
		FarBank.frontage(self, e, side)
		return
	var out := -e.right * side      # house front looks back at the road
	var line: float = e.half + RoadGraph.WALK[e.type]
	var s := 1.0
	while s < e.length - 3.0:
		var mid := e.at(s, line * side)
		var district := CityData.district_of(mid)
		var old: bool = e.name in ["Thanh Niên", "Lạc Long Quân", "Nghi Tàm"] and Landmarks._lanes(self, e, e.at(s, (line + 14.0) * side), side)
		var style := _style_for(e, district, old)
		if Villas.plain(mid):
			style = [0, 6, 7, 8][rng.randi() % 4]
		var french := Villas.here(e, mid)
		if french:
			var taken := Villas.place(self, e, side, s, line)
			if taken > 0.0:
				s += taken
				continue
			style = 1
		var w := rng.randf_range(3.2, 4.8)
		var depth := rng.randf_range(9.0, 13.0)
		if style == 1:
			w = rng.randf_range(6.5, 10.0)
			depth = rng.randf_range(9.0, 12.0)
		elif style == 2:
			w = rng.randf_range(8.0, 14.0)
			depth = rng.randf_range(12.0, 15.0)
		elif style == 4:
			w = rng.randf_range(12.0, 18.0)
			depth = 9.0
		elif style == 9:
			w = rng.randf_range(15.0, 21.0)
			depth = rng.randf_range(13.0, 16.0)
		if e.type == CityData.ALLEY:
			depth = rng.randf_range(6.0, 9.0)
			style = 0 if style in [2, 4, 9] else style
			w = minf(w, 5.0)
		var placed := false
		for attempt in 3:
			if s + w > e.length + 1.0:
				w = maxf(3.0, e.length + 1.0 - s)
			var c := e.at(s + w * 0.5, (line + depth * 0.5) * side)
			if not _reserved.overlaps(c, e.dir, Vector2(w * 0.5 - 0.03, depth * 0.5 - 0.03)):
				_mute = not french and BuildingSite.here(e, c, w, style)
				_house(e, side, s + w * 0.5, c, out, w, depth, style, line)
				if _mute:
					BuildingSite.claim(self, e, s + w * 0.5, out, e.dir)
					_mute = false
				placed = true
				break
			if attempt == 0 and french: # a narrow town villa where no garden fits
				w = minf(w, 6.8)
			elif attempt == 0:
				style = 0 if style in [1, 2, 4, 9] else style
				w = 3.4
			depth = [6.5, 4.0, 3.0][attempt]
		s += w if placed else 1.2

## A house stands level with its door; where the ground falls away behind it, on a plinth.
func _house(e: RoadGraph.Edge, side: int, s: float, c: Vector2, out: Vector2, w: float, depth: float, style: int, line: float, want_floors := 0) -> void:
	Batch.level = _level(c + out * depth * 0.5, c, out, w, depth)
	_raise_house(e, side, s, c, out, w, depth, style, line, want_floors)
	Batch.level = NAN

func _level(at: Vector2, c: Vector2, out: Vector2, w: float, depth: float) -> float:
	var up := Terrain.h(at)
	if up > 0.0:
		Batch.level = up
		var was := Batch.owner
		Batch.owner = _houses.size() # the footing goes when the house about to be built does
		block(c, -up * 0.5, Vector3(w - 0.04, up, depth - 0.04), out, Color("8f8a7e"))
		Batch.owner = was
	return up

func _raise_house(e: RoadGraph.Edge, side: int, s: float, c: Vector2, out: Vector2, w: float, depth: float, style: int, line: float, want_floors := 0) -> void:
	_reserved.add(c, e.dir, Vector2(w * 0.5, depth * 0.5))
	Batch.mute = _mute
	var floors := rng.randi_range(2, 5)
	var alley := e.type == CityData.ALLEY
	if alley: # tall and thin: land is dear, so families build up
		floors = {6: rng.randi_range(5, 8), 8: rng.randi_range(5, 8), 7: rng.randi_range(2, 4)}.get(style, rng.randi_range(4, 7))
	elif style == 7:
		floors = rng.randi_range(1, 2)
	elif style == 1:
		floors = rng.randi_range(2, 3)
	elif style == 2:
		floors = rng.randi_range(5, 10)
	elif style == 4:
		floors = 5
	elif style == 7:
		floors = 2
	elif style == 9:
		floors = rng.randi_range(10, 17)
	elif style in [6, 8]:
		floors = rng.randi_range(4, 6)
	elif want_floors == 0 and CityData.district_of(c) == 0 and rng.randf() < 0.3:
		floors = 2
	if CityData.old_lane(graph.edges[e.id].name): # they have been here a while
		floors = mini(floors, 2 if style == 7 else 3)
	if want_floors > 0:
		floors = want_floors
	if _look != "":
		rng.state = _look.to_int()
	var look := str(rng.state)
	var hh := floors * 3.3
	solid.add(c, e.dir, Vector2(w * 0.5, depth * 0.5), hh)
	var pal := TUBE_COLORS
	if style == 1:
		pal = VILLA_COLORS
	elif style == 2:
		pal = MODERN_COLORS
	elif style == 4:
		pal = ["b9ab8f", "a8a596", "c2a884"]
	elif style == 6:
		pal = CONCRETES
	elif style == 7:
		pal = LIMEWASH
	elif style == 8:
		pal = PASTELS
	elif style == 9:
		pal = TOWER_COLORS
	var col := _pick(pal).lightened(rng.randf_range(-0.05, 0.08))
	var code := Color(col.r, col.g, col.b, style + rng.randf_range(0.05, 0.95))
	_claim(c, out, w, depth, hh)
	_houses[-1].append_array([style, floors, look, alley])
	put("house", c, hh * 0.5, Vector3(w, hh, depth), out, code)
	var front := c + out * depth * 0.5

	# roofline
	var flat := false
	if style in [6, 8, 9]:
		_crown(style, c, hh, front, w, depth, out, e.dir, col)
	elif style in [1, 7] or (style == 0 and floors <= 3 and rng.randf() < 0.45):
		var rc := Color("9c5236").lerp(Color("6f4738"), rng.randf())
		if style == 1:
			rc = Color("8a4a3a")
		elif style == 7:
			rc = Color("6b5148").lerp(Color("8a5a48"), rng.randf())
		var bs := facing(out) * Basis(Vector3.UP, PI / 2)
		_b.gable.add(Transform3D(bs.scaled_local(Vector3(depth + 0.8, 1.9, w + 0.1)), v3(c, hh)), Color(rc.r, rc.g, rc.b, 0))
	else:
		flat = true
		block(front - out * 0.12, hh + 0.4, Vector3(w, 0.8, 0.2), out, col.lightened(0.1))
		var top := rng.randf()
		if style == 0 and top < 0.35: # corrugated tin shed over the terrace
			var bs := facing(out) * Basis(Vector3.RIGHT, SHED_TILT)
			_b.cube.add(Transform3D(bs.scaled_local(Vector3(w * 0.98, 0.1, depth * 0.7)), v3(c, hh + 2.3)), _pick(TIN) * Color(1, 1, 1, 0))
			terraces.append(_houses.size() - 1)
			for sx in [-0.45, 0.45]: # a rail under each side, on posts from front to back
				var iron := Color("6e6a61")
				_b.cube.add(Transform3D(bs.scaled_local(Vector3(0.1, 0.12, depth * 0.69)), v3(c + e.dir * w * sx, hh + 2.2)), iron * Color(1, 1, 1, 0))
				for at: float in shed_posts(depth):
					var up := 2.16 - depth * at * tan(SHED_TILT)
					block(c + e.dir * w * sx + out * depth * at, hh + up * 0.5, Vector3(0.12, up, 0.12), out, iron)
		elif top < 0.7:
			block(c - out * depth * 0.2, hh + 1.1, Vector3(w * 0.6, 2.2, 3.0), out, col.darkened(0.1))
		if rng.randf() < 0.55: # steel water tank
			_tank(c + e.dir * w * 0.15 + out * depth * 0.1, hh, e.dir)
	_houses[-1].append_array([rng.state, _later, e.dir, col, style in [6, 8] or flat])
	if _later: # once the city stands it is known which sides are on a street, see Backs
		Batch.mute = true
		_dress(front, out, e.dir, w, style, floors, alley, col)
		Batch.mute = false
	else:
		_dress(front, out, e.dir, w, style, floors, alley, col)
	Batch.mute = false
	Batch.owner = -1

	var key := e.name + str(side)
	var step := 2 if side == 1 else 1
	_numbers[key] = _numbers.get(key, step - 2) + 2
	if style in [0, 1, 2, 4, 6, 7, 8, 9] and s > 4.0 and s < e.length - 4.0:
		var lat := (e.half - (1.1 if e.type > 0 else 1.0)) * side
		addresses.append({
			"edge": e.id, "s": s, "side": side, "no": _numbers[key],
			"label": "%d %s" % [_numbers[key], e.name], "stop": e.at(s, lat),
			"door": front + out * 0.7 if e.type > 0 else front + out * 0.95, "out": out, "district": CityData.district_of(front)})

## Shop sign, awning, balconies and flag on one front of a house.
func _dress(front: Vector2, out: Vector2, along: Vector2, w: float, style: int, floors: int, alley: bool, col: Color) -> void:
	if style in [0, 1, 6, 7, 8]:
		if style == 1 and not alley and Villas.QUARTER.has_point(front): # nobody keeps shop there
			block(front + out * 0.1, 1.45, Vector3(1.5, 2.7, 0.2), out, Villas.CREAM)
			block(front + out * 0.16, 1.4, Vector3(1.1, 2.4, 0.2), out, Color("5a3826"))
			block(front + out * 0.5, 2.95, Vector3(2.2, 0.16, 1.1), out, Villas.CREAM)
		elif not alley or rng.randf() < 0.35:
			if rng.randf() < 0.75:
				_sign(CityData.SHOP_SIGNS[rng.randi() % CityData.SHOP_SIGNS.size()], front + out * 0.14, 3.05, w * 0.92, 0.82, out)
			if rng.randf() < 0.6:
				var ac := _pick(["b8402f", "2f6d58", "31589a", "c9a13b", "7d7a73"])
				var bs := facing(out) * Basis(Vector3.RIGHT, 0.32)
				_b.cube.add(Transform3D(bs.scaled_local(Vector3(w * 0.94, 0.08, 1.7)), v3(front + out * 0.8, 2.5)), Color(ac.r, ac.g, ac.b, 0))
		for f in range(1, floors):
			if alley:
				if rng.randf() < 0.88:
					_alley_balcony(front, out, along, w, f * 3.3, style, col)
			elif style == 8 or style == 7:
				if style == 8 and rng.randf() < 0.75: # rounded balcony with a stone rail
					block(front + out * 0.4, f * 3.3 + 0.05, Vector3(w * 0.8, 0.18, 0.9), out, Color("f3ead2"))
					block(front + out * 0.8, f * 3.3 + 0.5, Vector3(w * 0.8, 0.12, 0.12), out, Color("f3ead2"))
					for sx in [-0.36, -0.12, 0.12, 0.36]:
						block(front + out * 0.8 + along * w * sx, f * 3.3 + 0.28, Vector3(0.12, 0.4, 0.12), out, Color("f3ead2"))
			elif rng.randf() < 0.06 and style == 0: # iron "tiger cage" hung off the front
				block(front + out * 0.55, f * 3.3 + 1.35, Vector3(w * 0.8, 0.08, 1.1), out, Color("6b6257"))
				for sx in 6:
					block(front + out * 1.06 + along * w * (sx - 2.5) * 0.155, f * 3.3 + 0.7, Vector3(0.05, 1.4, 0.05), out, Color("8a8f94"))
			elif rng.randf() < 0.42:
				var y := f * 3.3
				var bw := w * (0.9 if style == 0 else 0.4)
				block(front + out * 0.45, y + 0.08, Vector3(bw, 0.14, 0.9), out, col.darkened(0.15))
				block(front + out * 0.86, y + 0.58, Vector3(bw, 0.8, 0.07), out, _pick(["3c4a45", "6b6257", "d8d2c0", "2f5a52"]))
				if rng.randf() < 0.5:
					block(front + out * 0.8 + along * rng.randf_range(-0.3, 0.3) * bw, y + 1.12, Vector3(bw * 0.5, 0.45, 0.4), out, _pick(LEAF))
			elif rng.randf() < 0.2:
				block(front + out * 0.25 + along * w * 0.3, f * 3.3 + 0.5, Vector3(0.8, 0.55, 0.4), out, Color("d5d8d6"))
		if rng.randf() < 0.13: # national flag by the door
			var fp := front + out * 0.9 + along * w * 0.4
			block(fp, 3.9, Vector3(0.05, 0.05, 1.8), out, Color("c8c8c8"))
			block(fp + out * 0.5, 3.45, Vector3(0.06, 0.8, 1.1), out, Color("d8241c"), 0.12)
			flag_star(fp + out * 0.5, 3.45, 0.8, out.orthogonal(), 0.1)

## Alley houses hang something off nearly every floor: railings, stone
## balustrades, timber galleries or iron cages, with plants and washing.
func _alley_balcony(front: Vector2, out: Vector2, along: Vector2, w: float, y: float, style: int, col: Color) -> void:
	var deep := rng.randf_range(0.65, 0.95)
	var bw := w * (0.92 if rng.randf() < 0.7 else 0.55)
	var edge := front + out * deep
	var slab := Color("f3ead2") if style == 8 else (Color("6b4a35") if style == 7 else col.darkened(0.15))
	block(front + out * deep * 0.5, y + 0.06, Vector3(bw, 0.16, deep), out, slab)
	if style != 8 and style != 7 and rng.randf() < 0.2: # caged in, up to the slab above
		var iron := _pick(["8a8f94", "5b6a66", "3f6f8a"])
		block(front + out * deep * 0.5, y + 2.5, Vector3(bw, 0.08, deep), out, iron)
		block(edge, y + 0.95, Vector3(bw, 0.07, 0.07), out, iron)
		var n := maxi(4, roundi(bw / 0.55))
		for i in n + 1:
			block(edge + along * bw * (float(i) / n - 0.5) * 0.98, y + 1.3, Vector3(0.05, 2.4, 0.05), out, iron)
	else:
		var rail := Color("f3ead2") if style == 8 else (Color("5a3c2a") if style == 7 else _pick(["3c4a45", "6b6257", "d8d2c0", "2f5a52", "31589a"]))
		block(edge, y + 1.0, Vector3(bw, 0.09, 0.1), out, rail)
		if style in [0, 1] and rng.randf() < 0.45: # solid parapet
			block(edge, y + 0.55, Vector3(bw, 0.85, 0.07), out, rail)
		else:
			var n := maxi(4, roundi(bw / 0.5))
			for i in n + 1:
				block(edge + along * bw * (float(i) / n - 0.5) * 0.98, y + 0.55, Vector3(0.06, 0.85, 0.06), out, rail)
	var r := rng.randf()
	if r < 0.4: # pots along the rail
		block(edge - out * 0.12 + along * rng.randf_range(-0.2, 0.2) * bw, y + 1.15, Vector3(bw * rng.randf_range(0.3, 0.6), 0.45, 0.35), out, _pick(LEAF))
	elif r < 0.65: # washing on a pole
		block(edge - out * 0.15, y + 2.05, Vector3(bw * 0.9, 0.04, 0.04), out, Color("c8c8c8"))
		for i in 3:
			block(edge - out * 0.15 + along * bw * (i - 1) * 0.27, y + 1.7, Vector3(0.42, 0.66, 0.05), out, _pick(["e9e6df", "8fb0c9", "c98a86", "d9c48e", "5f6f86"]))

func _tank(p: Vector2, y: float, along: Vector2) -> void:
	var bs := facing(along) * Basis(Vector3.RIGHT, PI / 2)
	_b.tank.add(Transform3D(bs.scaled_local(Vector3(1.05, 1.7, 1.05)), v3(p, y + 1.25)), Color(0.76, 0.79, 0.81, 0.0))
	block(p, y + 0.35, Vector3(1.0, 0.7, 0.7), along, Color("7b7e80"))

const SHED_TILT := 0.1             ## slope of the tin over a terrace
var terraces: Array = []           ## houses with one

## Where the posts of such a roof stand, as shares of the depth: at both ends, and between them on a deep house.
static func shed_posts(depth: float) -> Array:
	return [-0.32, 0.3] if depth < 8.0 else [-0.32, 0.0, 0.3]

const CUPOLAS := 0.05               ## share of the French-style houses with a dome on top

## Roof of the taller house styles.
func _crown(style: int, c: Vector2, hh: float, front: Vector2, w: float, depth: float, out: Vector2, along: Vector2, col: Color) -> void:
	match style:
		6: # roof garden under a pergola
			block(front - out * 0.1, hh + 0.45, Vector3(w, 0.9, 0.15), out, Color("4a5358"))
			block(c - out * depth * 0.25, hh + 1.3, Vector3(w * 0.9, 2.6, depth * 0.4), out, col.darkened(0.06))
			for i in 4:
				block(c + out * depth * (0.05 + i * 0.12), hh + 2.6, Vector3(w * 0.9, 0.12, 0.14), out, Color("7a5a40"))
			var reach := depth * 0.46 + 0.1 # from the wall of the roof room to just past the last slat
			var posts := [0.41] if depth * 0.41 < 4.5 else [0.17, 0.41]
			for sx in [-0.41, 0.41]: # carried by a bar down each side, on posts
				block(c + along * w * sx + out * (reach * 0.5 - depth * 0.05), hh + 2.46, Vector3(0.14, 0.16, reach), out, Color("6b4d36"))
				for at in posts:
					block(c + along * w * sx + out * depth * at, hh + 1.2, Vector3(0.14, 2.4, 0.14), out, Color("6b4d36"))
			block(front - out * 0.6, hh + 0.75, Vector3(w * 0.85, 0.7, 0.6), out, _pick(LEAF))
			if rng.randf() < 0.6:
				_tank(c - out * depth * 0.25, hh + 2.6, along)
		8: # mansard with a dormer, or a little cupola
			var roof := _pick(["8a3f38", "3f5a78", "4f6b5a", "9c5236"])
			block(front + out * 0.1, hh + 0.15, Vector3(w + 0.1, 0.35, 0.6), out, Color("f3ead2"))
			block(c, hh + 1.2, Vector3(w * 0.88, 2.4, depth * 0.86), out, roof)
			block(front - out * depth * 0.06, hh + 1.2, Vector3(1.3, 1.9, 0.5), out, Color("f3ead2"))
			if rng.randf() < CUPOLAS:
				var p := front - out * w * 0.45
				_b.tank.add(Transform3D(Basis.from_scale(Vector3(w * 0.6, 1.6, w * 0.6)), v3(p, hh + 3.2)), Color(0.95, 0.91, 0.82, 0.0))
				_b.dome.add(Transform3D(Basis.from_scale(Vector3(w * 0.68, w * 0.75, w * 0.68)), v3(p, hh + 4.1)), Color(roof.r, roof.g, roof.b, 0.0))
				block(p, hh + 4.6 + w * 0.35, Vector3(0.1, 1.3, 0.1), out, Color("d8b13f"))
			else:
				_tank(c - out * depth * 0.2, hh + 2.4, along)
		9:
			block(c, hh + 0.5, Vector3(w + 0.5, 1.0, depth + 0.5), out, col.darkened(0.15))
			block(c, hh + 2.6, Vector3(w * 0.4, 3.6, depth * 0.5), out, col.darkened(0.05))
			block(c + along * w * 0.3, hh + 3.4, Vector3(0.15, 5.0, 0.15), out, Color("c8433a"), 0.5)
			for sx in [-0.36, 0.36]:
				_tank(c + along * w * sx, hh + 1.0, along)

func _infill() -> void:
	# Low roofs fill the hidden hearts of the blocks.
	for gx in range(-666, 270, 9):
		for gy in range(-580, 578, 9):
			_reseed("infill", Vector2(gx, gy))
			var p := Vector2(gx + rng.randf_range(-1.5, 1.5), gy + rng.randf_range(-1.5, 1.5))
			var loc := graph.locate(p)
			var e := graph.edges[loc.edge]
			if loc.dist > 75.0 or not _inside(p) or CityData.district_of(p) == Riverside.DISTRICT:
				continue
			var half := Vector2(rng.randf_range(3.0, 4.6), rng.randf_range(3.0, 4.6))
			if _reserved.overlaps(p, e.dir, half):
				half = Vector2(2.2, 2.2)
				if _reserved.overlaps(p, e.dir, half):
					continue
			_reserved.add(p, e.dir, half)
			var hh := rng.randi_range(1, 4) * 3.3
			if loc.dist > 42.0:
				hh = rng.randi_range(1, 2) * 3.3 # sheds and yards deep inside
			solid.add(p, e.dir, half, hh)
			var col := _pick(TUBE_COLORS).darkened(0.1)
			Batch.level = _level(p, p, e.right, half.x * 2, half.y * 2)
			_claim(p, e.right, half.x * 2, half.y * 2, hh)
			put("house", p, hh * 0.5, Vector3(half.x * 2, hh, half.y * 2), e.right, Color(col.r, col.g, col.b, rng.randf_range(0.05, 0.95)))
			if rng.randf() < 0.6:
				var rc := Color("9c5236").lerp(Color("6f5548"), rng.randf())
				_b.gable.add(Transform3D(facing(e.right).scaled_local(Vector3(half.x * 2.1, 1.6, half.y * 2.1)), v3(p, hh)), Color(rc.r, rc.g, rc.b, 0))
			Batch.owner = -1
			Batch.level = NAN

func _inside(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, _limits)

# ---------------------------------------------------------------- street life
## Street trade: [half length, half depth, height] of each stall.
const STALLS := {"tra_da": [1.25, 0.8, 1.2], "banh_mi": [0.85, 0.5, 1.4],
	"banh_mi_stand": [1.35, 0.8, 1.4], "cafe": [2.3, 0.8, 1.2], "pho": [2.1, 0.8, 1.2], "fruit_cart": [0.85, 0.5, 1.3],
	"sua_xe": [1.5, 0.8, 1.2], "xang_le": [1.1, 0.7, 1.2], "baskets": [0.95, 0.4, 0.6], "flower_bike": [0.9, 0.5, 1.2], "balloons": [0.25, 0.25, 1.2],
	"alley_cafe": [1.8, 0.36, 1.2], "alley_food": [1.8, 0.36, 1.2], "alley_banh_mi": [0.85, 0.3, 1.4], "alley_table": [0.85, 0.34, 1.2]}
## What lines the alleys, as [kind, share, ...]. All of it keeps within 0.75 m of the wall.
const ALLEY_TRADE := ["alley_cafe", 0.32, "alley_food", 0.24, "alley_table", 0.2, "alley_banh_mi", 0.1, "baskets", 0.14]
const TURN_ROOM := 5.0                ## metres kept free at a dead end, to turn round in
const ALLEY_BUSY := 0.22               ## chance that a free stretch of alley wall is used
const PARASOLS := ["c8322d", "2c6bb0", "e0a92e", "2f8a55", "d9622b", "f0ead8"]
const BOARDS := {"cafe": ["CÀ PHÊ", "CÀ PHÊ TRỨNG", "NÂU ĐÁ"], "pho": ["PHỞ BÒ", "PHỞ GÀ", "PHỞ GIA TRUYỀN"],
	"alley_cafe": ["CÀ PHÊ", "CÀ PHÊ TRỨNG", "TRÀ CHANH"], "alley_food": ["BÚN CHẢ", "BÚN ĐẬU", "NEM RÁN"], "alley_banh_mi": ["BÁNH MÌ"],
	"banh_mi_stand": ["BÁNH MÌ", "BÁNH MÌ PATÊ", "BÁNH MÌ TRỨNG"]}
const FIXER_GAP := 105.0               ## metres between pavement mechanics
const GAS_GAP := 150.0                 ## metres between petrol sellers
var _fixers: Array = []
var _gas: Array = []
const PAVEMENT_GAP := 120.0            ## metres between badminton courts on the pavement
var _pavement_courts: Array = []
const TARPS := ["2c6bb0", "2c6bb0", "2f8a55", "d9622b"]
var stall_spots: Array = []           ## [position, street direction, kind], for the tests
var park_stalls: Array = []            ## sellers away from any kerb: [position, direction, kind]
var stalls_on := {}                    ## road -> the ones that sell something, same layout
var stalls := {}                       ## kind -> how many stand in the city

func _stall(e: RoadGraph.Edge, s: float, side: int, kind: String) -> void:
	var size: Array = STALLS[kind]
	var out: Vector2 = -e.right * side
	var p := e.at(s, (e.half + 0.31 - size[1] if e.type == CityData.ALLEY else e.half + 0.35 + size[1]) * side)
	if GS.MENU.has(kind):
		if not stalls_on.has(e.id):
			stalls_on[e.id] = []
		stalls_on[e.id].append([p, e.dir, kind])
	_put_stall(p, e.dir, out, kind, e.id)

## A stall away from the kerb, by a lake or in a park: +Z of the mesh faces `out`.
func open_stall(p: Vector2, out: Vector2, kind: String) -> void:
	if GS.MENU.has(kind):
		park_stalls.append([p, out.orthogonal(), kind])
	_put_stall(p, out.orthogonal(), out, kind, graph.locate(p).edge)

const LATE := [1320.0, 300.0]         ## from 22:00 to 05:00 most sellers have gone home
const LATE_SHARE := {"pho": 0.45, "tra_da": 0.4, "sua_xe": 0.6, "xang_le": 0.6, "flower_bike": 0.0, "balloons": 0.0, "fruit_cart": 0.0, "baskets": 0.0}
const LATE_REST := 0.22               ## share of any other kind that stays open
const PACK_UP := 60.0                 ## nobody packs up or appears this close to the rider, metres
var _early: Array = []                 ## the ones that go home: {at, parts, solid, shut}
var _going := {}                       ## where they stand
var shut := {}                         ## and which are away right now, by position
var late := false
var _next := 0

## Tags whatever is added until _stays() as something that goes home at night.
func _goes(p: Vector2) -> int:
	_early.append({"at": p, "parts": [], "solid": [], "shut": false})
	_going[p] = true
	Batch.stall = _early.size() - 1
	return solid.c.size()

func _stays(first: int) -> void:
	_early[Batch.stall].solid = range(first, solid.c.size())
	Batch.stall = -1

var _visits: Array = []                ## the ones among them that come to a school gate instead

## The same for something that is only there while more than `share` of the parents are waiting, see Civic.
func comes_for(p: Vector2, share: float) -> int:
	_visits.append(_early.size())
	_early.append({"at": p, "parts": [], "solid": [], "shut": false, "share": share})
	Batch.stall = _early.size() - 1
	return solid.c.size()

func _show(q: Dictionary, yes: bool) -> void:
	q.shut = not yes
	for o in q.parts:
		o[0].set_instance_transform(o[1], o[2] if yes else o[2].scaled_local(Vector3.ONE * 0.001))
	for id in q.solid:
		if yes:
			solid.off.erase(id)
		else:
			solid.off[id] = true

## Whether something may appear or go at p without the rider seeing it happen right in front of them.
static func unseen(p: Vector2, me: Vector2, facing: Vector2) -> bool:
	var d := p - me
	return d.length_squared() > 32.0 * 32.0 or d.dot(facing) < -4.0

## Parents come and go, out of the rider's way.
func school_run(minute: float, me: Vector2, facing: Vector2, at_once := false) -> void:
	var there := Civic.waiting(minute)
	for i in _visits:
		var q: Dictionary = _early[i]
		if q.shut == (there > q.share) and (at_once or unseen(q.at, me, facing)):
			_show(q, q.shut)

## Closes and opens the stalls by the clock, a few at a time and out of sight, or all at once.
func keep_hours(minute: float, me: Vector2, at_once := false) -> void:
	late = minute >= LATE[0] or minute < LATE[1]
	for i in _early.size() if at_once else mini(12, _early.size()):
		_next = (_next + 1) % _early.size()
		var q: Dictionary = _early[_next]
		if q.has("share") or q.shut == late or not at_once and q.at.distance_squared_to(me) < PACK_UP * PACK_UP:
			continue
		_show(q, not late)
		if late:
			shut[q.at] = true
		else:
			shut.erase(q.at)

func _put_stall(p: Vector2, dir: Vector2, out: Vector2, kind: String, edge: int) -> void:
	if (absi(hash(p.round())) % 1000) / 1000.0 < LATE_SHARE.get(kind, LATE_REST):
		_set_up(p, dir, out, kind, edge)
		return
	var first := _goes(p)
	_set_up(p, dir, out, kind, edge)
	_stays(first)

func _set_up(p: Vector2, dir: Vector2, out: Vector2, kind: String, edge: int) -> void:
	var size: Array = STALLS[kind]
	var shade := _pick(TARPS if kind == "pho" else PARASOLS.slice(0, 5) if BOARDS.has(kind) else PARASOLS)
	put(kind, p, 0.0, Vector3.ONE, out, Color(shade.r, shade.g, shade.b, rng.randf()))
	solid.add(p, dir, Vector2(size[0], size[1]), size[2])
	stalls[kind] = stalls.get(kind, 0) + 1
	stall_spots.append([p, dir, kind, edge])
	match kind:
		"tra_da": # hand-painted board, readable from both directions
			_plaque("TRÀ ĐÁ", p + dir * 1.3 + out * 0.55, 0.62, 0.85, 0.4, dir.orthogonal(), 0.08)
			block(p + dir * 1.3 + out * 0.55, 0.45, Vector3(0.05, 0.9, 0.05), out, Color("8a6a42"))
		"sua_xe": # an old board hung on a post, for both directions
			var line: String = ["SỬA XE", "SỬA XE", "VÁ XĂM", "BƠM VÁ"][rng.randi() % 4]
			_plaque(line, p + facing_side(out) * 1.35 + out * 0.3, 1.55, 1.0, 0.42, dir.orthogonal(), 0.1)
		"xang_le":
			_plaque("XĂNG", p - out * 0.3 + facing_side(out) * -0.35, 1.72, 0.9, 0.36, dir.orthogonal(), 0.08)
		"banh_mi":
			_sign("BÁNH MÌ", p + out * 0.42, 0.63, 1.35, 0.4, out)
		"alley_cafe", "alley_food", "alley_banh_mi":
			var names: Array = BOARDS[kind]
			var board: String = names[rng.randi() % names.size()]
			var hang: Vector2 = p + dir * (size[0] - 0.1) * (1.0 if rng.randf() < 0.5 else -1.0)
			_plaque(board, hang, 2.55, 0.72, 0.3, dir.orthogonal(), 0.08) # hung out from the wall, facing both ways along the alley
			if kind == "alley_food":
				var grill := facing(out) * Vector3(-1.45, 0, 0.08)
				_b.steam.add(Transform3D(Basis.IDENTITY, v3(p, 0.42) + grill), Color())
		"cafe", "pho", "banh_mi_stand":
			var texts: Array = BOARDS[kind]
			var text: String = texts[rng.randi() % texts.size()]
			_sign(text, p + out * 0.58, 2.42, 1.7, 0.46, out) # over the awning, for the road
			var end: Vector2 = dir * (size[0] + 0.04)
			for f in [1.0, -1.0]: # and on both ends, for riders coming along it
				_sign(text, p + end * f - out * 0.1, 2.05, 1.05, 0.34, dir * f)
			if kind == "pho":
				var pot := facing(out) * Vector3(-1.62, 0, 0.15)
				_b.steam.add(Transform3D(Basis.IDENTITY, v3(p, 0.95) + pot), Color())

## The +X side of a mesh turned towards `out`.
func facing_side(out: Vector2) -> Vector2:
	var x := facing(out) * Vector3.RIGHT
	return Vector2(x.x, x.z)

## Sellers to show on maps, thinned out so that their icons do not pile up: [position, kind].
var _marks := {}                       ## late or not -> them
func goes_home(p: Vector2) -> bool:
	return _going.has(p)

func seller_marks() -> Array:
	if not _marks.has(late):
		_marks[late] = []
		var taken := {}
		for s in stall_spots.filter(func(q): return q[2] in ["sua_xe", "xang_le"]) + stall_spots: # mechanics first
			if not GS.MENU.has(s[2]) or graph.edges[s[3]].type == CityData.ALLEY or late and _going.has(s[0]):
				continue
			var c := Vector2i((s[0] / 26.0).floor())
			var free := true
			for dx in 3:
				for dy in 3:
					for q in taken.get(c + Vector2i(dx - 1, dy - 1), []):
						free = free and q.distance_to(s[0]) > 26.0
			if free:
				taken[c] = taken.get(c, []) + [s[0]]
				_marks[late].append([s[0], s[2]])
	return _marks[late]

## The stall a rider on this road could order from, or [].
func stall_near(p: Vector2, edge: int) -> Array:
	var best := []
	var least := 2.8
	for s in stalls_on.get(edge, []) + park_stalls:
		if shut.has(s[0]):
			continue
		var d: Vector2 = p - s[0]
		var dir: Vector2 = s[1]
		var gap := Vector2(maxf(0.0, absf(d.dot(dir)) - STALLS[s[2]][0]), maxf(0.0, absf(d.dot(dir.orthogonal())) - STALLS[s[2]][1])).length()
		if gap < least:
			least = gap
			best = s
	return best

func _pick_stall(e: RoadGraph.Edge, district: int) -> String:
	var lake: bool = e.name in LAKESIDE
	# somewhere to sit and eat first: phở in the old streets, coffee by the water
	var r := rng.randf()
	var pho := 0.24 if district == 0 else 0.15
	var cafe := 0.34 if lake else (0.24 if district in [0, 1, 4] else 0.16)
	if r < pho:
		return "pho"
	if r < pho + cafe:
		return "cafe"
	if r < pho + cafe + 0.12:
		return "banh_mi_stand"
	r = rng.randf()
	if lake and r < 0.3:
		return "balloons"
	if r < 0.4:
		return "tra_da"
	if r < 0.55:
		return "banh_mi"
	if r < 0.7:
		return "fruit_cart"
	if r < (0.92 if district == 4 else 0.82): # flowers come from the Tây Hồ gardens
		return "flower_bike"
	return "baskets"

func _pick_alley() -> String:
	var r := rng.randf()
	for i in range(0, ALLEY_TRADE.size(), 2):
		r -= ALLEY_TRADE[i + 1]
		if r < 0.0:
			return ALLEY_TRADE[i]
	return ALLEY_TRADE[0]

## The same for a stretch of alley wall, clear of anything already standing there.
func _alley_fits(e: RoadGraph.Edge, s: float, side: int, half: float, end: float) -> bool:
	if not _stall_fits(e, s, side, half, end):
		return false
	for x in [s, s + half, s + half * 2.0]: # clear of whatever crosses or joins here
		var p := e.at(x, 1.7 * side)
		for ei in graph.near(p):
			var o := graph.edges[ei]
			if ei != e.id and Geometry2D.get_closest_point_to_segment(p, o.pa, o.pb).distance_to(p) < o.half + RoadGraph.WALK[o.type]: # nor out on its pavement
				return false
	return not solid.overlaps(e.at(s + half, 2.05 * side), e.dir, Vector2(half, 0.33))

## True when a stall `half` long, starting at `s`, clears junctions, tracks, doorways and poles.
func _stall_fits(e: RoadGraph.Edge, s: float, side: int, half: float, end: float) -> bool:
	if s + half * 2.0 > end or _blocked(e, s, side) or _blocked(e, s + maxf(0.0, half * 2.0 - 3.0), side):
		return false
	if _at_pumps(e, s + half, side, half):
		return false
	if side == _pole_side(e):
		for at in _poles(e):
			if absf(at - s - half) < half + 0.25:
				return false
	if e.name in LEAFY and solid.overlaps(e.at(s + half, (e.half + 1.3) * side), e.dir, Vector2(half, 0.7)):
		return false
	return true

## Whether something this wide would stand in the way in to a petrol station.
func _at_pumps(e: RoadGraph.Edge, s: float, side: int, half: float) -> bool:
	return pois.any(func(q): return q.kind == "fuel" and q.edge == e.id and q.side == side and absf(q.s - s) < 11.0 + half)

## Streets under two rows of tall old trees, as on Phan Đình Phùng.
const LEAFY := ["Phan Đình Phùng", "Hoàng Diệu", "Hùng Vương", "Điện Biên Phủ", "Trần Phú", "Nguyễn Thái Học", "Kim Mã", "Liễu Giai", "Giảng Võ", "Tôn Đức Thắng", "Cát Linh",
	"Trần Hưng Đạo", "Lý Thường Kiệt", "Hai Bà Trưng", "Bà Triệu", "Tràng Thi", "Lò Đúc", "Nguyễn Chí Thanh", "Thanh Niên", "Võ Nguyên Giáp",
	"Độc Lập", "Bắc Sơn", "Lê Hồng Phong", "Nguyễn Tri Phương"]
const TALL_GAP := 7.4                  ## metres between them
var tall_trees := 0

## A row on either side, their crowns meeting high over the kerb. They go in before everything else on the pavement.
func _line_with_trees(e: RoadGraph.Edge) -> void:
	var from := graph.node_trim[e.a] + 5.5
	var to := e.length - graph.node_trim[e.b] - 5.5
	var n := int((to - from) / TALL_GAP)
	for side in [-1, 1]:
		for i in n + 1 if to > from else 0:
			var s := from + (to - from - n * TALL_GAP) * 0.5 + i * TALL_GAP
			if side == _pole_side(e): # not where the wires hang
				for at in _poles(e):
					if absf(at - s) < 1.3:
						s = at + 1.3 * (1.0 if s >= at else -1.0)
			var p := e.at(s, (e.half + 0.8) * side)
			if _blocked(e, s, side) or _blocked(e, s - 1.5, side) or vistas.overlaps(p, e.dir, Vector2(1.5, 0.5)) or solid.overlaps(p, e.dir, Vector2(0.6, 0.5)):
				continue
			var size := rng.randf_range(0.92, 1.12) * (1.0 if e.type == CityData.AVENUE else 0.86)
			var turn := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)) * facing(-e.right * side) # leaning out over the road
			_b.sau.add(Transform3D(turn.scaled_local(Vector3.ONE * size), v3(p)), _pick(LEAF))
			solid.add(p, e.dir, Vector2(0.42, 0.42), 3.0)
			tall_trees += 1

const LAKESIDE := ["Thanh Niên", "Đinh Tiên Hoàng", "Lê Thái Tổ", "Lạc Long Quân", "Tạ Quang Bửu"]

func _furniture(e: RoadGraph.Edge) -> void:
	if FarBank.lane(e):
		FarBank.furniture(self, e)
		return
	var district := CityData.district_of((e.pa + e.pb) * 0.5)
	for side in [-1, 1]:
		var out: Vector2 = -e.right * side
		var kerb: float = e.half + 0.75
		var s := graph.node_trim[e.a] + 3.5 + rng.randf() * 3.0
		var end := e.length - graph.node_trim[e.b] - 3.5
		if e.type == CityData.ALLEY:
			s = graph.node_trim[e.a] + 0.8 + rng.randf()
			end += 2.7
			var busy := 0.0 if e.narrow() else ALLEY_BUSY # no room for a table in a Hẻm
			s += TURN_ROOM if graph.blind(e.a) else 0.0
			end -= TURN_ROOM if graph.blind(e.b) else 0.0
			if Riverside.here(e): # fewer stalls, and none in the gates of the dyke
				busy = 0.15
				s += 8.0 if Riverside.gate_road(graph, e.a) else 0.0
				end -= 8.0 if Riverside.gate_road(graph, e.b) else 0.0
			while s < end:
				if rng.randf() < busy:
					var kind := _pick_alley()
					if not _alley_fits(e, s, side, STALLS[kind][0], end):
						kind = "alley_table"
					var half: float = STALLS[kind][0]
					if _alley_fits(e, s, side, half, end):
						_stall(e, s + half, side, kind)
						s += half * 2.0 + rng.randf_range(0.15, 1.2)
					else:
						s += 0.8
					continue
				if not _off_road(e.at(s, (e.half + 0.1) * side), -0.35):
					pass
				elif rng.randf() < 0.3:
					put("parked", e.at(s, (e.half - 0.05) * side), 0.0, Vector3.ONE, e.right, _pick(BIKE_PAINT))
					solid.add(e.at(s, (e.half + 0.1) * side), e.dir, Vector2(0.75, 0.22), 1.0)
				elif rng.randf() < 0.15:
					block(e.at(s, (e.half + 0.05) * side), 0.45, Vector3(0.7, 0.9, 0.5), out, _pick(LEAF))
				s += rng.randf_range(1.8, 3.2)
			continue
		var leafy := 0.5
		if e.name == "Lạc Long Quân" or district in [1, 3]:
			leafy = 0.8
		var lined := e.name in LEAFY
		if lined:
			leafy = 0.0 # the tall ones stand there already
			if side == -1:
				_line_with_trees(e)
		var trade: float = 0.0 if Traffic._nobody(e) else 0.34 if district == 0 or e.name in LAKESIDE else 0.2
		while s < end:
			var p := e.at(s, kerb * side)
			if _blocked(e, s, side) or vistas.overlaps(p, e.dir, Vector2(1.5, 0.5)):
				s += 3.0
				continue
			if lined and solid.overlaps(p, e.dir, Vector2(1.2, 0.7)):
				s += 1.2
				continue
			if _stall_fits(e, s, side, STALLS.sua_xe[0], end) and _fixers.all(func(q): return q.distance_to(p) > FIXER_GAP):
				_stall(e, s + STALLS.sua_xe[0], side, "sua_xe")
				_fixers.append(p)
				s += STALLS.sua_xe[0] * 2.0 + rng.randf_range(1.6, 4.0)
				continue
			if _stall_fits(e, s, side, STALLS.xang_le[0], end) and _gas.all(func(q): return q.distance_to(p) > GAS_GAP) and pois.all(func(q): return q.kind != "fuel" or q.stop.distance_to(p) > GAS_GAP * 0.6):
				_stall(e, s + STALLS.xang_le[0], side, "xang_le")
				_gas.append(p)
				s += STALLS.xang_le[0] * 2.0 + rng.randf_range(1.6, 4.0)
				continue
			if e.type == CityData.AVENUE and _pavement_courts.all(func(q): return q.distance_to(p) > PAVEMENT_GAP) and _stall_fits(e, s, side, 4.6, end):
				var mid := e.at(s + 4.6, (e.half + 1.72) * side)
				if not solid.overlaps(mid, e.dir, Vector2(4.6, 1.35)) and not _busy.overlaps(mid, e.dir, Vector2(4.6, 1.35)) and not vistas.overlaps(mid, e.dir, Vector2(4.6, 1.35)) and _off_road(e.at(s, (e.half + 1.3) * side), 0.5) and _off_road(e.at(s + 9.2, (e.half + 1.3) * side), 0.5):
					activity("pavement_badminton", mid, e.dir)
					_props("pavement_badminton", mid, activities[-1][2])
					_pavement_courts.append(p)
					s += 9.2 + rng.randf_range(1.6, 4.0)
					continue
			if rng.randf() < trade:
				var kind := _pick_stall(e, district)
				if not _stall_fits(e, s, side, STALLS[kind][0], end):
					kind = "tra_da"
				var half: float = STALLS[kind][0]
				if _stall_fits(e, s, side, half, end):
					_stall(e, s + half, side, kind)
					s += half * 2.0 + rng.randf_range(1.6, 4.0)
					continue
			var r := rng.randf()
			if r < leafy:
				var sc := rng.randf_range(0.85, 1.35) * (1.15 if e.type == CityData.AVENUE else 0.85)
				_b.tree.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), v3(p)), _pick(LEAF))
				solid.add(p, e.dir, Vector2(0.25, 0.25), 2.0)
				s += rng.randf_range(4.0, 7.0)
			elif r < leafy + 0.22:
				var n := rng.randi_range(2, 6)
				if _at_pumps(e, s + (n - 1) * 0.36, side, n * 0.36) or lined and solid.overlaps(e.at(s + (n - 1) * 0.36, (kerb + 0.55) * side), e.dir, Vector2(n * 0.36, 0.8)):
					s += 1.5
					continue
				for i in n: # a neat rank of parked scooters
					put("parked", e.at(s + i * 0.72, (kerb + 0.55) * side), 0.0, Vector3.ONE, out, _pick(BIKE_PAINT))
				solid.add(e.at(s + (n - 1) * 0.36, (kerb + 0.55) * side), e.dir, Vector2(n * 0.36, 0.8), 1.1)
				s += n * 0.72 + rng.randf_range(2.0, 5.0)
			elif r < leafy + 0.4 and trade == 0.0: # no one sits or stands here
				s += rng.randf_range(5.0, 9.0)
			elif r < leafy + 0.34:
				var mark := _goes(e.at(s, (kerb + 0.8) * side))
				for i in rng.randi_range(1, 3):
					_b.stools.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), v3(e.at(s + i * 1.7, (kerb + 0.8) * side))), Color(0, 0, 0, rng.randf()))
				_stays(mark)
				s += rng.randf_range(6.0, 9.0)
			elif r < leafy + 0.4:
				var mark := _goes(e.at(s, (kerb + 0.3) * side))
				_b.vendor.add(Transform3D(facing(e.dir), v3(e.at(s, (kerb + 0.3) * side))), Color(0, 0, 0, rng.randf()))
				_stays(mark)
				s += rng.randf_range(5.0, 9.0)
			else:
				s += rng.randf_range(3.0, 6.0)
	_wires(e)
	if e.name == "Hàng Mã" or e.name == "Tạ Hiện" or e.name == "Hàng Buồm":
		var s := 5.0
		while s < e.length - 5.0: # lantern strings across the street
			for i in 7:
				var f := i / 6.0
				var lat := lerpf(-e.half - 2.0, e.half + 2.0, f)
				_b.lantern.add(Transform3D(Basis.IDENTITY, v3(e.at(s, lat), 5.6 - sin(f * PI) * 0.9)), Color(1, 1, 1))
			_cable(e.at(s, -e.half - 2.0), 6.0, e.at(s, e.half + 2.0), 6.0, 0.9)
			s += 7.0

## A tree at a given spot, solid at the trunk.
func plant(p: Vector2, size := 1.0, col := Color.TRANSPARENT) -> void:
	_b.tree.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size * rng.randf_range(0.9, 1.1)), v3(p)), col if col.a > 0.0 else _pick(LEAF))
	solid.add(p, Vector2.RIGHT, Vector2(0.3, 0.3), 2.0)

const CROWNS := {"tree": 2.9, "sau": 4.2, "willow": 2.4, "banyan": 6.0, "kapok": 3.6, "longan": 2.8, "jackfruit": 2.4, "bamboo": 2.0}
const SHADY := 8.0                 ## no shade reaches further than this

## Whether a tree keeps the sun off p.
func under_leaves(p: Vector2) -> bool:
	var at := Vector2i((p / SHADY).floor())
	for k in CROWNS:
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for t in _b[k].shade.get(at + Vector2i(x, y), []):
					if t[0].distance_squared_to(p) < t[1] * t[1]:
						return true
	return false

## The trees of a kind, "tree" or "sau", in the squares of the city around p: [multimesh, index, its
## transform there, and what to add to that to be on the map].
func standing(kind: String, p: Vector2, reach: float) -> Array:
	var out := []
	for c in _b[kind].all:
		var mid := Vector2(c[1].x, c[1].z)
		if maxf(absf(mid.x - p.x), absf(mid.y - p.y)) > reach + CHUNK * 0.5:
			continue
		for i in c[0].instance_count:
			var x: Transform3D = c[0].get_instance_transform(i)
			if x.basis.y.length() > 0.1 and (Vector2(x.origin.x, x.origin.z) + mid).distance_to(p) < reach:
				out.append([c[0], i, x, mid])
	return out

func willow(p: Vector2) -> void:
	_b.willow.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), v3(p)), Color.WHITE)
	solid.add(p, Vector2.RIGHT, Vector2(0.25, 0.25), 2.0)

func bench(p: Vector2, out: Vector2) -> void:
	put("bench", p, 0.0, Vector3.ONE, out, Color(0, 0, 0, rng.randf()))
	solid.add(p, out.orthogonal(), Vector2(0.9, 0.3), 0.9)

const BLOOM := ["d8432e", "d8432e", "9a6fc0", "e8b83a", "e58fb0"]   ## phượng, bằng lăng, muồng, ban
## Lakeside life as [kind, share, ...]; sizes are in Landmarks.KINDS.
const LAKE_FUN := ["aerobics", 0.17, "badminton", 0.19, "da_cau", 0.15, "tai_chi", 0.13, "chess", 0.17, "gym", 0.14, "football", 0.05]
const LAKE_TRADE := ["tra_da", 0.38, "cafe", 0.18, "balloons", 0.14, "fruit_cart", 0.1, "banh_mi", 0.07, "flower_bike", 0.07, "baskets", 0.06]
var activities: Array = []            ## [kind, position, facing]
var loops: Array = []                 ## jogging rings: [centre, lake radii, people]
var lake_trees := 0
var vistas := CollisionGrid.new()      ## street fronts to keep clear of trees and stalls
var _busy := CollisionGrid.new()       ## ground in use by activities

func activity(kind: String, p: Vector2, out: Vector2) -> void:
	activities.append([kind, p, out.normalized()])
	var size: Array = Landmarks.KINDS[kind].plots[0]
	_busy.add(p, out.normalized().orthogonal(), Vector2(size[2], size[3]))

func _promenade(way: CityData.Shore) -> void:
	var ring := way.length()
	loops.append([way.c, way.r, clampi(int(ring / 13.0), 5, 46), way])
	var k := MeshKit.new()
	var near := way.rim(1.0)
	var far := way.rim(3.1)
	for i in near.size():
		var j := (i + 1) % near.size()
		k.quad(v3(near[i], 0.0095), v3(near[j], 0.0095), v3(far[j], 0.0095), v3(far[i], 0.0095), Vector3.UP, Color("b98a6a") if i / 2 % 2 else Color("ad8062"))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _draw_from(list: Array) -> String:
	var r := rng.randf()
	for i in range(0, list.size(), 2):
		r -= list[i + 1]
		if r < 0.0:
			return list[i]
	return list[0]

## True when a box by a lake is clear of roads, houses, trees, water and the railway.
func _open_ground(p: Vector2, axis: Vector2, half: Vector2) -> bool:
	if solid.overlaps(p, axis, half + Vector2(0.35, 0.35)) or _busy.overlaps(p, axis, half) or Train.near_any(p) < half.length() + 4.0:
		return false
	var side := axis.orthogonal()
	for q: Vector2 in [p, p + axis * half.x + side * half.y, p + axis * half.x - side * half.y, p - axis * half.x + side * half.y, p - axis * half.x - side * half.y]:
		if not _off_road(q, 0.7):
			return false
		for i in CityData.LAKES.size():
			var l: Array = CityData.LAKES[i]
			if not left_out.lakes.has(i) and CityData.in_lake(l, q, 2.9):
				return false
	for l in pois:
		if l.stop.distance_to(p) < 6.0:
			return false
	return true

## Trees, sellers, sport and exercise round every lake.
func _lakeside() -> void:
	for i in CityData.LAKES.size():
		if left_out.lakes.has(i):
			continue
		var l: Array = CityData.LAKES[i]
		var c := Vector2(l[0], l[1])
		var way := CityData.shore_of(l)
		_reseed("shore", c)
		# the big groups first, while there is still room for them
		for k in ["aerobics", "gym", "badminton", "tai_chi", "football"]:
			var size: Array = Landmarks.KINDS[k].plots[0]
			for t in 60:
				var on := way.at(rng.randf() * TAU)
				var n: Vector2 = on[1]
				var p: Vector2 = on[0] + n * (3.5 + size[3])
				if _open_ground(p, n.orthogonal(), Vector2(size[2], size[3])):
					activity(k, p, -n)
					_props(k, p, -n)
					break
		var a := 0.0
		while a < TAU: # next to the path: company and something to drink
			var on := way.at(a)
			var n: Vector2 = on[1]
			var edge: Vector2 = on[0]
			var roll := rng.randf()
			var went := 2.6
			if roll < 0.2:
				var kind := _draw_from(LAKE_FUN)
				var size: Array = Landmarks.KINDS[kind].plots[0]
				var half := Vector2(size[2], size[3])
				var p := edge + n * (3.5 + half.y)
				if _open_ground(p, n.orthogonal(), half):
					activity(kind, p, -n)
					_props(kind, p, -n)
					went = half.x * 2.0 + 1.5
			elif roll < 0.46:
				var kind := _draw_from(LAKE_TRADE)
				var half := Vector2(STALLS[kind][0], STALLS[kind][1])
				var p := edge + n * (3.9 + half.y)
				if _open_ground(p, n.orthogonal(), half):
					open_stall(p, -n, kind)
					went = half.x * 2.0 + 1.6
			elif roll < 0.62:
				var p := edge + n * 3.7
				if _open_ground(p, n.orthogonal(), Vector2(0.9, 0.3)):
					bench(p, -n)
			elif roll < 0.72: # patient men with rods
				put("angler", edge + n * 0.75, 0.0, Vector3.ONE, -n, Color(0, 0, 0, rng.randf()))
			elif roll < 0.93:
				_lake_tree(edge + n * rng.randf_range(3.9, 6.0))
			a += went / maxf(5.0, way.pace(a))
		for row in 4: # and trees wherever there is room behind
			var around := int(way.length() / 5.0)
			for j in around:
				var on := way.at(TAU * (j + rng.randf()) / around)
				_lake_tree(on[0] + on[1] * (5.0 + row * 4.2 + rng.randf_range(-1.2, 1.2)))
	for g in activities: # ones placed by hand or inside a park
		if g.size() < 4:
			_props(g[0], g[1], g[2])

func _lake_tree(p: Vector2) -> void:
	if _open_ground(p, Vector2.RIGHT, Vector2(0.9, 0.9)):
		lake_trees += 1
		plant(p, rng.randf_range(0.8, 1.35), _pick(BLOOM if rng.randf() < 0.24 else LEAF))

## The solid part of an activity: nets, tables, machines. The people are in Leisure.
func _props(kind: String, p: Vector2, out: Vector2) -> void:
	for g in activities:
		if g[1] == p and g.size() < 4:
			g.append("built")
	var side := out.orthogonal()
	match kind:
		"badminton":
			put("net", p, 0.0, Vector3.ONE, out, Color.WHITE)
			solid.add(p, side, Vector2(2.6, 0.15), 1.5)
			for s in [-1.0, 1.0]:
				landmark(p + side * s * 2.8, 0.02, Vector3(0.1, 0.05, 11.0), out, Color("f2f2ee"))
				landmark(p + out * s * 5.4, 0.02, Vector3(5.7, 0.05, 0.1), out, Color("f2f2ee"))
		"tennis":
			_court(p, out, Vector2(6.4, 12.4), Color("3f7f5a"), 3.0)
			_lines(p, out, Vector2(4.65, 10.0), Color("2f6fa8"), 5.4, 3.55)
			put("net", p, 0.0, Vector3(1.85, 0.68, 1.0), out, Color.WHITE)
			for s in [-1.0, 1.0]: # floodlights, and a chair for the umpire
				for t in [-1.0, 1.0]:
					var foot: Vector2 = p + side * s * 6.4 + out * t * 6.5
					landmark(foot, 3.6, Vector3(0.14, 7.2, 0.14), out, Color("8a9096"))
					landmark(foot - side * s * 0.35, 7.2, Vector3(0.9, 0.16, 0.5), out, Color("fff2cf"), 1.4)
			block(p + side * 5.4, 0.85, Vector3(0.6, 1.7, 0.6), out, Color("e8e6de"))
		"pickleball":
			_court(p, out, Vector2(7.2, 7.2), Color("35708f"), 1.3)
			for s in [-1.0, 1.0]:
				_lines(p + side * s * 3.45, out, Vector2(2.7, 5.9), Color("3f9a6b") if s > 0.0 else Color("8a62b8"), 1.9, 0.0)
				put("net", p + side * s * 3.45, 0.0, Vector3(1.05, 0.6, 1.0), out, Color.WHITE)
		"pavement_badminton": # chalk on the paving and a net between two sticks
			put("net", p, 0.0, Vector3(0.44, 1.0, 1.0), out, Color.WHITE)
			solid.add(p, side, Vector2(1.25, 0.12), 1.5)
			for s in [-1.0, 1.0]:
				block(p + side * s * 1.2, 0.02, Vector3(0.07, 0.05, 8.4), out, Color("f2f2ee"))
				block(p + out * s * 4.2, 0.02, Vector3(2.47, 0.05, 0.07), out, Color("f2f2ee"))
				block(p + out * s * 1.5, 0.02, Vector3(2.4, 0.05, 0.05), out, Color("f2f2ee"))
			block(p + out * 3.9 + side * 0.95, 0.2, Vector3(0.36, 0.4, 0.3), out, _pick(BIKE_PAINT)) # bags and bottles
		"football":
			for s in [-1.0, 1.0]: # sandals for goalposts
				for t in [-1.0, 1.0]:
					block(p + side * s * 5.4 + out * t * 1.2, 0.12, Vector3(0.4, 0.24, 0.3), out, Color("3f78c2"))
		"chess":
			put("chess", p, 0.0, Vector3.ONE, out, Color(0, 0, 0, rng.randf()))
			solid.add(p, side, Vector2(1.0, 0.45), 1.0)
		"gym":
			put("gym", p, 0.0, Vector3.ONE, out, Color.WHITE)
			solid.add(p, side, Vector2(3.0, 0.6), 1.5)
		"aerobics":
			put("speaker", p + side * 3.8 + out * 3.5, 0.0, Vector3.ONE, -out, Color.WHITE)

## Hard ground of the given half size with a mesh fence round it; the gate is on the +side.
func _court(p: Vector2, out: Vector2, half: Vector2, ground: Color, tall: float) -> void:
	var side := out.orthogonal()
	landmark(p, 0.0, Vector3(half.x * 2.0, 0.1, half.y * 2.0), out, ground)
	for s in [-1.0, 1.0]:
		for w in [[side, half.x, out, half.y], [out, half.y, side, half.x]]:
			var mid: Vector2 = p + w[0] * w[1] * s
			solid.add(mid, w[2], Vector2(w[3], 0.1), tall)
			var n := ceili(w[3] * 2.0 / 2.4)
			for i in n + 1:
				landmark(mid + w[2] * (i * 2.0 / n - 1.0) * w[3], tall * 0.5, Vector3(0.08, tall, 0.08), out, Color("2f6b4a"))
			var bars := maxi(3, roundi(tall / 0.4))
			for i in bars: # wires, closer together near the ground
				put("cube", mid, tall * pow((i + 1.0) / bars, 1.2), Vector3(0.035, 0.035, w[3] * 2.0), w[2], Color(0.25, 0.5, 0.37, 0))

## Court markings: painted ground, outline, centre line and service lines `serve` from the net.
func _lines(p: Vector2, out: Vector2, half: Vector2, paint: Color, serve: float, inside: float) -> void:
	var side := out.orthogonal()
	var white := Color("f4f4ee")
	landmark(p, 0.03, Vector3(half.x * 2.0, 0.1, half.y * 2.0), out, paint)
	for s in [-1.0, 1.0]:
		landmark(p + side * s * half.x, 0.06, Vector3(0.1, 0.1, half.y * 2.0 + 0.1), out, white)
		landmark(p + out * s * half.y, 0.06, Vector3(half.x * 2.0, 0.1, 0.1), out, white)
		landmark(p + out * s * serve, 0.06, Vector3((inside if inside > 0.0 else half.x) * 2.0, 0.1, 0.1), out, white)
		if inside > 0.0: # tennis: tramlines, and a centre line inside the service boxes
			landmark(p + side * s * inside, 0.06, Vector3(0.1, 0.1, half.y * 2.0), out, white)
			landmark(p + out * s * serve * 0.5, 0.06, Vector3(0.1, 0.1, serve), out, white)
		else: # pickleball: from the kitchen to the back
			landmark(p + out * s * (serve + half.y) * 0.5, 0.06, Vector3(0.1, 0.1, half.y - serve), out, white)

## True when a spot is off every carriageway by at least the margin.
func _off_road(p: Vector2, margin: float) -> bool:
	if Outskirts.mouth(self, p, margin):
		return false
	for ei in graph.near(p):
		var e := graph.edges[ei]
		if Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < e.half + margin:
			return false
	for n in graph.rings:
		if graph.nodes[n].distance_to(p) < RoadGraph.RING + margin:
			return false
	return true

func _blocked(e: RoadGraph.Edge, s: float, side: int) -> bool:
	if Train.locate(e.at(s, e.half * side), 1)[0] > Train.fork() + 3.0 and Train.locate(e.at(s, e.half * side), 1)[1] < 5.5:
		return true # under the viaduct
	if not e.rail and (Train.near_track(e.at(s, e.half * side)) < 5.5 or Train.near_track(e.at(s + 3.0, e.half * side)) < 5.5):
		return true
	if not _off_road(e.at(s, (e.half + 1.3) * side), 0.9) or not _off_road(e.at(s + 3.0, (e.half + 1.3) * side), 0.9):
		return true
	for p in pois:
		if p.edge == e.id and p.side == side and absf(p.s - s) < 10.0:
			return true
	return false

func _pole_side(e: RoadGraph.Edge) -> int:
	return 1 if e.id % 2 == 0 else -1

## How far along the road each power pole stands.
func _poles(e: RoadGraph.Edge) -> Array[float]:
	var out: Array[float] = []
	var a := graph.node_trim[e.a] + 0.5
	var span := e.length - a - graph.node_trim[e.b] - 0.5
	if span >= 12.0 and not vistas.overlaps(e.at(e.length * 0.5), e.dir, Vector2(span * 0.3, e.half)):
		var n := maxi(1, roundi(span / 26.0))
		for i in n + 1:
			out.append(a + span * i / n)
	return out

func _wires(e: RoadGraph.Edge) -> void:
	var side := _pole_side(e)
	var lat: float = (e.half + 0.45) * side if e.type > 0 else (e.half + 0.12) * side
	var prev := Vector2.INF
	var tall := 7.2 if e.type > 0 else 5.6
	for s in _poles(e):
		if pois.any(func(q): return q.kind == "fuel" and q.edge == e.id and q.side == side and absf(q.s - s) < 11.0):
			continue # not in the way in to the pumps
		var p := e.at(s, lat)
		if not _off_road(p, 0.05) or Riverside.here(e) and Riverside.room(self, p, 1.0) < tall + 0.6: # or up against a bridge
			prev = Vector2.INF
			continue
		block(p, tall * 0.5, Vector3(0.24, tall, 0.24), e.dir, Color("8c877c"))
		block(p, tall - 0.5, Vector3(1.5, 0.12, 0.12), e.dir, Color("6e6a61"))
		solid.add(p, e.dir, Vector2(0.14, 0.14), 2.0)
		if rng.randf() < 0.6: # a nest of coiled cable
			block(p, tall - 1.3, Vector3(0.6, 0.55, 0.5), e.dir, Color("1f1f22"))
		if e.type > 0:
			var o := -e.right * side
			block(p + o * 0.9, tall + 0.1, Vector3(0.1, 0.1, 1.9), o, Color("77736a"))
			block(p + o * 1.8, tall, Vector3(0.35, 0.14, 0.7), o, Color("ffdf9a"), 1.6)
		if prev != Vector2.INF:
			for j in 4:
				var off := e.right * (j - 1.5) * 0.4
				_cable(prev + off, tall - 0.45 - 0.22 * (j % 3), p + off, tall - 0.45 - 0.22 * (j % 3), 0.5 + 0.35 * j)
		prev = p

func _cable(a: Vector2, ya: float, b: Vector2, yb: float, sag: float) -> void:
	var pts := []
	for i in 4:
		var f := i / 3.0
		pts.append(v3(a.lerp(b, f), lerpf(ya, yb, f) - sin(f * PI) * sag + Terrain.h(a.lerp(b, f))))
	Batch.level = 0.0
	for i in 3:
		var d: Vector3 = pts[i + 1] - pts[i]
		var bs := Basis.looking_at(d.normalized(), Vector3.UP)
		_b.cube.add(Transform3D(bs.scaled_local(Vector3(0.06, 0.06, d.length())), (pts[i] + pts[i + 1]) * 0.5), Color(0.09, 0.09, 0.1, 0))
	Batch.level = NAN

## A solid board lying along `along`, readable from both sides.
func _plaque(text: String, p: Vector2, y: float, w: float, h: float, along: Vector2, thick := 0.12) -> void:
	var col := Color("1b4fa0") if text.begins_with("#") else Color("f2ede0") if text.begins_with("@") else Color(SCHEMES[_sign_id(text) % SCHEMES.size()][0])
	block(p, y, Vector3(w, h, thick - 0.01), along.orthogonal(), col.darkened(0.15), 0.15)
	for f in [1.0, -1.0]:
		var out: Vector2 = along.orthogonal() * f
		_sign(text, p + out * thick * 0.5, y, w, h, out)

var posts := PackedVector2Array()  ## where street names and traffic lights stand

## Where a post beside e can stand: `on` metres from its end at junction n and `out` past its edge,
## or further along if another road covers that. side: 1 or -1 of e.right. INF if there is no room.
func _post_at(e: RoadGraph.Edge, n: int, on: float, out: float, side: float) -> Vector2:
	var s := on
	while s < maxf(on + 0.1, e.length - graph.node_trim[e.other(n)] - 1.0):
		var p := e.at(s if e.a == n else e.length - s, (e.half + out) * side)
		if _off_road(p, 0.25):
			return p
		s += 0.4
	return Vector2.INF

func _street_signs() -> void:
	for n in graph.nodes.size():
		if not graph.blind(n) or Riverside.here(graph.edges[graph.node_edges[n][0]]) or FarBank.here(graph.edges[graph.node_edges[n][0]]):
			continue
		var way := graph.mouth(n)
		if way.is_empty():
			continue
		var e: RoadGraph.Edge = way[1]
		var into := e.dir if e.a == way[0] else -e.dir
		var hand := signf(into.orthogonal().dot(e.right)) * -1.0
		var p := _post_at(e, way[0], graph.node_trim[way[0]] + 1.2, 0.35, hand)
		if p == Vector2.INF:
			p = _post_at(e, way[0], graph.node_trim[way[0]] + 1.2, 0.35, -hand)
		if p == Vector2.INF:
			continue
		posts.append(p)
		if e.length < 14.0:
			block(p, 1.4, Vector3(0.09, 2.8, 0.09), into, Color("9aa0a6"))
		_plaque("@NGÕ CỤT", p, 2.15, 1.7, 0.5, into)
	for n in graph.nodes.size():
		var done := {}
		var meet: PackedInt32Array = graph.node_edges[n]
		if meet.size() == 2 and graph.edges[meet[0]].name == graph.edges[meet[1]].name or graph.blind(n):
			continue # just a bend, or the far end of a dead end
		var lanes := 0
		var streets := {}
		for ei in meet:
			if graph.edges[ei].type == CityData.ALLEY:
				lanes += 1
			else:
				streets[graph.edges[ei].name] = true
		var turning := lanes > 0 and streets.size() == 1 # an alley off a street: only the alley is named
		for ei in meet:
			var e := graph.edges[ei]
			if turning and e.type != CityData.ALLEY:
				continue
			if done.has(e.name) or e.length < 14.0 or e.deck or graph.feet.has(n):
				continue
			done[e.name] = true
			var side := 1.0 if e.a == n else -1.0
			var p := _post_at(e, n, graph.node_trim[n] + 1.4, 0.35, side)
			if p == Vector2.INF:
				p = _post_at(e, n, graph.node_trim[n] + 1.4, 0.35, -side)
			if p == Vector2.INF:
				continue
			posts.append(p)
			block(p, 1.4, Vector3(0.09, 2.8, 0.09), e.dir, Color("9aa0a6"))
			_plaque("#" + e.name, p, 2.75, 2.5, 0.55, e.dir)

## Red and white barriers from kerb to kerb where a street is closed for good, bollards on the pavements.
## The island in the middle of a roundabout: a painted kerb, flower beds, a monument and an arrow for every arm.
func _roundabouts() -> void:
	for n in graph.rings:
		var c := graph.nodes[n]
		var r := RoadGraph.ISLAND
		_reseed("round", c)
		for i in 32: # the kerb, red and white
			var d := Vector2.from_angle(TAU * i / 32.0)
			landmark(c + d * (r - 0.2), 0.2, Vector3(TAU * r / 32.0 + 0.03, 0.4, 0.4), d, Color("c8332b") if i % 2 else Color("f2efe6"))
		for q in [[r - 0.4, 0.3, Color("6a9a46")], [3.9, 0.36, Color("c6beaf")], [2.4, 0.62, Color("e2ddd0")]]:
			Landmarks._round(self, "drum", c, q[1] - 0.5, Vector3(q[0] * 2.0, 1.0, q[0] * 2.0), q[2])
		for i in 28: # flowers in two colours
			var d := Vector2.from_angle(TAU * (i + 0.5) / 28.0)
			landmark(c + d * 5.0, 0.52, Vector3(0.95, 0.45, 1.3), d, Color(Gardens.FLOWERS[i / 4 % 3]))
		for i in 4: # three sails round a lamp, and four lights
			var d := Vector2.from_angle(TAU * i / 4.0 + 0.4)
			BaDinh._lamp(self, c.x + d.x * 3.2, c.y + d.y * 3.2)
		for i in 3:
			var d := Vector2.from_angle(TAU * i / 3.0)
			for j in 6:
				landmark(c + d * (1.35 - j * 0.2), 1.1 + j * 1.25, Vector3(1.0 - j * 0.1, 1.35, 0.35), d, Color("d9d4c6").lightened(0.03 * j))
		Landmarks._round(self, "dome", c, 7.9, Vector3(1.5, 1.5, 1.5), Color("f0b93a"), 0.7)
		for i in 4:
			solid.add(c, Vector2.from_angle(i * PI / 4), Vector2(r, r * 0.42), 0.7)
		for ei in graph.node_edges[n]:
			var e := graph.edges[ei]
			var out := e.dir if e.a == n else -e.dir
			var side := out.orthogonal() # traffic is sent to its right, as it comes in
			landmark(c + out * (r - 0.9), 1.0, Vector3(2.5, 0.85, 0.12), out, Color("25507e"))
			for s: float in [-0.7, 0.0, 0.7]:
				for t: float in [-1.0, 1.0]:
					_b.far.add(Transform3D(facing(out) * Basis(Vector3.BACK, -0.7 * t).scaled_local(Vector3(0.42, 0.13, 0.1)), v3(c + out * (r - 0.82) + side * s, 1.0 + 0.13 * t)), Color(0.96, 0.96, 0.92, 0.25))

func _barricades() -> void:
	for e in graph.streets:
		if not e.closed:
			continue
		for far in [false, true]:
			var s: float = graph.node_trim[e.b if far else e.a] + 1.8
			var at := e.at(e.length - s if far else s)
			var out := e.dir if far else -e.dir # towards those who would like in
			var y := out.orthogonal()
			var wide: float = e.half + RoadGraph.WALK[e.type] - 0.2
			solid.add(at, y, Vector2(wide, 0.35), 1.1)
			var n := roundi(e.half * 2.0 / 2.3)
			var l := e.half * 2.0 / n
			for i in n:
				var p := at + y * ((i + 0.5) * l - e.half)
				for k in 5: # the striped boards
					for h: float in [0.98, 0.58]:
						block(p + y * ((k + 0.5) / 5.0 - 0.5) * (l - 0.3), h, Vector3((l - 0.3) / 5.0, 0.26, 0.08), out, Color("d5281e") if (k + int(h > 0.8)) % 2 else Color("f6f4ee"), 0.2)
				for x: float in [-1.0, 1.0]:
					var q := p + y * x * (l * 0.5 - 0.22)
					block(q, 0.6, Vector3(0.1, 1.2, 0.1), out, Color("4a5054"))
					block(q, 0.06, Vector3(0.14, 0.12, 0.9), out, Color("4a5054"))
			for x: float in [-1.0, 1.0]:
				for k in 3:
					var q := at + y * x * (e.half + 0.7 + k * 1.35)
					block(q, 0.45, Vector3(0.24, 0.9, 0.24), out, Color("d9d4c6"))
					block(q, 0.8, Vector3(0.26, 0.12, 0.26), out, Color("d5281e"))
				block(at - out * 0.5 + y * x * 2.4, 1.2, Vector3(0.1, 2.4, 0.1), out, Color("9aa0a6"))
			_sign("!ĐƯỜNG CẤM", at - out * 0.42, 2.1, 5.2, 0.95, out)

func _signals() -> void:
	lamp_mm = MultiMesh.new()
	lamp_mm.transform_format = MultiMesh.TRANSFORM_3D
	lamp_mm.use_colors = Models.plain_colours() # the browser renderer paints them black without
	lamp_mm.use_custom_data = true
	lamp_mm.mesh = Models.get_mesh("cube")
	var xfs: Array[Transform3D] = []
	for n in graph.signals:
		for ei in graph.node_edges[n]:
			var e := graph.edges[ei]
			if e.type == CityData.ALLEY or e.closed:
				continue
			var toward := e.dir if e.b == n else -e.dir # direction of approaching traffic
			var side := 1.0 if e.b == n else -1.0
			var p := _post_at(e, n, graph.node_trim[n] + 0.4, 0.4, side)
			if p == Vector2.INF:
				p = _post_at(e, n, graph.node_trim[n] + 0.4, 0.4, -side)
			if p == Vector2.INF:
				p = e.at(e.length - graph.node_trim[n] - 0.4 if e.b == n else graph.node_trim[n] + 0.4, (e.half + 0.4) * side)
			posts.append(p)
			put("signal", p, 1.9, Vector3(0.14, 3.8, 0.14), toward, Color("4c5a50"))
			put("signal", p, 3.6, Vector3(0.5, 1.3, 0.36), toward, Color("22262a"))
			lamps.append([n, e])
			for f in [-1.0, 1.0]: # lit on both faces, so it can be read after riding past or from any camera
				for i in 3:
					xfs.append(Transform3D(facing(toward * f).scaled_local(Vector3(0.34, 0.34, 0.12)), v3(p + toward * 0.22 * f, 4.0 - i * 0.4 + Terrain.h(p))))
	lamp_mm.instance_count = xfs.size()
	Models.whiten(lamp_mm)
	for i in xfs.size():
		lamp_mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = lamp_mm
	var glass := ShaderMaterial.new()
	glass.shader = load("res://shaders/lamp.gdshader")
	mi.material_override = glass
	add_child(mi)

const LAMP_ON := [Color("ff2a1c"), Color("ffc21a"), Color("1ee65a")]
func update_signals(clock: float) -> void:
	for i in lamps.size():
		var st := graph.signal_state(lamps[i][0], lamps[i][1], clock)
		for j in 3:
			var on := j == 2 - st
			var c: Color = LAMP_ON[j] if on else LAMP_ON[j].darkened(0.8)
			for f in 2:
				lamp_mm.set_instance_custom_data(i * 6 + f * 3 + j, c)

# ---------------------------------------------------------------- lots
func _lots() -> void:
	var first := _houses.size()
	for w in CityData.WAREHOUSES:
		_lot(w, "warehouse", 17.0, 13.0)
	for g in CityData.GARAGES:
		_lot(g, "garage", 9.0, 9.0)
	for f in CityData.FUELS:
		_lot(f, "fuel", 13.0, 9.0)
	for h in CityData.HOMES:
		_lot(h, "home", 9.0, 9.0)
	for o in Company.OFFICES:
		_lot(o, "office", 9.0, 9.0)
	for s in Gear.SHOPS:
		_lot(s, "gear" if s.sells == Gear.FASHION else "tech", 9.0, 8.0)
	for s in Gear.GYMS:
		_lot(s, "gym", 11.0, 9.0)
	for s in Bank.BRANCHES:
		_lot(s, "bank", 11.0, 9.0)
	for h in range(first, _houses.size()): # whose they are: a poi, by its nearest lot
		var best := INF
		for p in pois:
			var d: float = p.stop.distance_to(_houses[h][0])
			if d < best:
				best = d
				lot_houses[h] = p

func _lot(d: Dictionary, kind: String, w: float, depth: float) -> void:
	var want := Vector2(d.at[0], d.at[1])
	var best = null
	var score := INF
	for e in (graph.streets if _lot_on.is_empty() else _lot_on):
		if e.type == CityData.ALLEY or e.length < w + 4.0:
			continue
		for side in [-1, 1]:
			var s := w * 0.5 + 2.0 + graph.node_trim[e.a] * 0.5
			while s < e.length - w * 0.5 - 2.0:
				var lat: float = e.half + RoadGraph.WALK[e.type] + depth * 0.5
				var c := e.at(s, lat * side)
				var dist := c.distance_to(want)
				if dist < score and not _reserved.overlaps(c, e.dir, Vector2(w * 0.5, depth * 0.5)) and not _over.overlaps(c, e.dir, Vector2(w * 0.5, depth * 0.5)):
					score = dist
					best = [e, side, s, c]
				s += 3.0
	if best == null:
		push_warning("No room for " + d.name)
		return
	var e: RoadGraph.Edge = best[0]
	var side: int = best[1]
	var c: Vector2 = best[3]
	var out := -e.right * side
	_reserved.add(c, e.dir, Vector2(w * 0.5, depth * 0.5))
	var front := c + out * depth * 0.5
	pois.append({"id": d.id, "kind": kind, "name": d.name, "edge": e.id, "s": best[2], "side": side,
		"stop": e.at(best[2], (e.half - 1.3) * side), "out": out, "data": d})
	Batch.level = _level(front, c, out, w, depth)
	if Batch.level > 0.0:
		Terrain.pad(c, e.dir, Vector2(w * 0.5, depth * 0.5), Batch.level)
	match kind:
		"warehouse":
			solid.add(c, e.dir, Vector2(w * 0.5, depth * 0.5), 7.0)
			_claim(c, out, w, depth, 7.0)
			put("house", c, 3.5, Vector3(w, 7.0, depth), out, Color(0.33, 0.58, 0.66, 3.4))
			var bs := facing(out) * Basis(Vector3.UP, PI / 2)
			_b.gable.add(Transform3D(bs.scaled_local(Vector3(depth + 1.0, 2.4, w + 0.6)), v3(c, 7.0)), Color(0.75, 0.32, 0.22, 0))
			_sign("@" + d.name, front + out * 0.3, 5.7, w * 0.8, 1.9, out)
			Batch.owner = -1
			for i in 5:
				var p: Vector2 = front + out * 1.2 + e.dir * (rng.randf_range(4.8, 7.6) * (1 if i % 2 else -1))
				block(p, 0.5, Vector3(1.0, 1.0, 1.0), out.rotated(rng.randf() * 0.5), _pick(["b98b56", "c9a06b", "a77a49"]))
				solid.add(p, e.dir, Vector2(0.5, 0.5), 1.0)
		"home", "office":
			_home(d, c, e.dir, out)
		"gear", "tech", "gym", "bank":
			_parlour(d, kind, c, e.dir, out, w, depth)
		"garage":
			solid.add(c, e.dir, Vector2(w * 0.5, depth * 0.5), 6.0)
			_claim(c, out, w, depth, 6.0)
			put("house", c, 3.0, Vector3(w, 6.0, depth), out, Color(0.85, 0.45, 0.2, 3.7))
			_sign("@" + d.name, front + out * 0.3, 5.0, w * 0.92, 1.3, out)
			Batch.owner = -1
			for i in 4:
				put("parked", front + out * 1.4 + e.dir * (i * 0.8 + 2.0), 0.0, Vector3.ONE, out, _pick(BIKE_PAINT))
			for i in 3:
				block(front + out * 1.0 - e.dir * (3.0 + i * 0.1), 0.18 + i * 0.3, Vector3(0.75, 0.28, 0.75), out, Color("1f1f23"))
		"fuel":
			block(c + out * 1.0, 4.6, Vector3(w, 0.7, depth), out, Color("e8e6df"))
			block(c + out * (1.0 + depth * 0.5), 4.6, Vector3(w + 0.1, 0.72, 0.1), out, Color("e2572b"), 0.8)
			for sx in [-4.5, 4.5]:
				block(c + e.dir * sx, 2.2, Vector3(0.4, 4.4, 0.4), out, Color("d0cdc4"))
				solid.add(c + e.dir * sx, e.dir, Vector2(0.25, 0.25), 2.0)
				block(c + e.dir * sx * 0.5, 0.9, Vector3(0.8, 1.8, 0.5), out, Color("d83a2d"), 0.3)
				solid.add(c + e.dir * sx * 0.5, e.dir, Vector2(0.4, 0.3), 1.8)
			solid.add(c - out * (depth * 0.5 - 0.8), e.dir, Vector2(w * 0.5, 0.8), 4.0)
			block(c - out * (depth * 0.5 - 0.8), 1.7, Vector3(w, 3.4, 1.6), out, Color("cfd8d6"))
			vistas.add(front + out * 1.0, e.dir, Vector2(8.0, 2.2)) # a clear way in and out
			_sign("@" + d.name, c + out * (1.1 + depth * 0.5), 5.7, 8.0, 1.4, out)
	Batch.level = NAN

## A gym, a bank or a gear shop: a wide glass front under a bright sign, with what it is about standing outside.
func _parlour(d: Dictionary, kind: String, c: Vector2, along: Vector2, out: Vector2, w: float, depth: float) -> void:
	var col := Color(d.col)
	var tall := 6.6
	var deep := depth - 2.0
	var p := c - out * 1.0
	solid.add(p, along, Vector2(w, deep) * 0.5, tall)
	_claim(p, out, w, deep, tall)
	block(p, tall * 0.5, Vector3(w, tall, deep), out, col.lerp(Color("efe7d6"), 0.72))
	block(p, tall + 0.15, Vector3(w + 0.4, 0.3, deep + 0.4), out, col.darkened(0.2))
	var f := p + out * (deep * 0.5 + 0.03)
	for x: float in [-0.29, 0.29]: # shop windows, lit
		block(f + along * w * x, 1.5, Vector3(w * 0.36, 2.5, 0.08), out, col.darkened(0.3))
		block(f + along * w * x + out * 0.03, 1.5, Vector3(w * 0.36 - 0.3, 2.2, 0.08), out, Color("ffe9b8"), 0.4)
	block(f, 1.2, Vector3(1.5, 2.4, 0.1), out, Color("31434f"))
	for x: float in [-0.34, 0.0, 0.34]:
		block(f + along * w * x, 5.3, Vector3(1.7, 1.3, 0.08), out, Color("9cc4d4"), 0.15)
	block(f + out * 0.6, 2.95, Vector3(w, 0.14, 1.3), out, col) # awning
	_sign("@" + d.name, f + out * 0.25, 3.85, w * 0.94, 1.35, out)
	Batch.owner = -1
	var yard := f + out * 1.0
	if kind == "bank":
		for x: float in [-0.46, -0.13, 0.13, 0.46]: # white columns, and a gold coin over the door
			block(f + along * w * x + out * 1.0, 1.45, Vector3(0.42, 2.9, 0.42), out, Color("f3efe4"))
			solid.add(f + along * w * x + out * 1.0, along, Vector2(0.22, 0.22), 2.9)
		block(p + out * deep * 0.5, tall + 0.7, Vector3(2.4, 1.2, 0.3), out, Color("f3efe4"))
		block(p + out * (deep * 0.5 + 0.18), tall + 0.7, Vector3(0.8, 0.8, 0.1), out, Color("ffd35c"), 0.5)
		var atm := yard + along * w * 0.3
		block(atm, 1.05, Vector3(1.0, 2.1, 0.7), out, col.darkened(0.15))
		block(atm + out * 0.37, 1.45, Vector3(0.6, 0.45, 0.06), out, Color("9fe8ff"), 0.8)
		block(atm + out * 0.38, 1.0, Vector3(0.6, 0.12, 0.12), out, Color("dfe3e8"))
		solid.add(atm, along, Vector2(0.5, 0.35), 2.1)
	elif kind == "gym":
		for s: float in [-1.0, 1.0]: # punch bags on their frames
			var q := yard + along * w * 0.36 * s
			block(q, 2.3, Vector3(1.3, 0.1, 0.1), out, Color("4a4f57"))
			for t: float in [-0.6, 0.6]:
				block(q + along * t, 1.15, Vector3(0.1, 2.3, 0.1), out, Color("4a4f57"))
			block(q, 1.4, Vector3(0.45, 1.2, 0.45), out, Color("c23b2e"))
			block(q, 2.1, Vector3(0.05, 0.4, 0.05), out, Color("2b2d33"))
			solid.add(q, along, Vector2(0.7, 0.3), 2.0)
		for i in 3: # a rack of weights
			var q := yard + along * (w * 0.17 + i * 0.05)
			block(q, 0.3 + i * 0.4, Vector3(1.1, 0.07, 0.07), out, Color("b9bec6"))
			for t: float in [-0.45, 0.45]:
				block(q + along * t, 0.3 + i * 0.4, Vector3(0.12, 0.34, 0.34), out, Color("23262e"))
	elif kind == "tech":
		for s: float in [-1.0, 1.0]: # a phone and a watch as tall as you, on stands
			var q := yard + along * w * 0.33 * s
			block(q, 0.2, Vector3(1.2, 0.4, 0.7), out, Color("4a4f57"))
			solid.add(q, along, Vector2(0.6, 0.35), 2.6)
			if s < 0.0:
				block(q, 1.55, Vector3(1.1, 2.3, 0.2), out, Color("23262e"))
				block(q + out * 0.11, 1.6, Vector3(0.94, 1.9, 0.04), out, Color("6fc3f0"), 0.7)
			else:
				block(q, 1.55, Vector3(0.5, 2.3, 0.14), out, Color("2c2e36"))
				block(q + out * 0.06, 1.55, Vector3(1.1, 1.1, 0.24), out, Color("c9ccd2"))
				block(q + out * 0.19, 1.55, Vector3(0.9, 0.9, 0.04), out, Color("f6f3ea"), 0.4)
				block(q + out * 0.22, 1.72, Vector3(0.08, 0.4, 0.04), out, Color("23262e"))
				block(q + out * 0.22 + along * 0.14, 1.55, Vector3(0.32, 0.08, 0.04), out, Color("23262e"))
	else:
		for i in 3: # dummies dressed for the season
			var q: Vector2 = yard + along * w * [-0.4, -0.27, 0.36][i]
			var cloth: Color = _pick(["d8432e", "4a8fd8", "3fb062", "e8b23a", "9a6fc0"])
			block(q, 0.45, Vector3(0.12, 0.9, 0.12), out, Color("6b6f78"))
			block(q, 1.2, Vector3(0.55, 0.75, 0.3), out, cloth)
			block(q, 1.78, Vector3(0.24, 0.3, 0.24), out, Color("e8cfa8"))
			block(q, 1.98, Vector3(0.62, 0.08, 0.62), out, Color("e2c78a"))
			block(q, 2.06, Vector3(0.34, 0.1, 0.34), out, Color("d8b970"))
			solid.add(q, along, Vector2(0.3, 0.2), 1.8)
		block(yard + along * w * 0.2, 0.45, Vector3(1.0, 0.9, 0.6), out, Color("8a5a34"))
		for i in 3:
			block(yard + along * (w * 0.2 - 0.32 + i * 0.32), 0.98, Vector3(0.26, 0.16, 0.4), out, _pick(["f6f3ea", "c23b2e", "2f6fb0"]))
		solid.add(yard + along * w * 0.2, along, Vector2(0.5, 0.3), 0.9)

## A place you can live in: its own front yard and gate, so that it stands out from the row.
func _home(d: Dictionary, c: Vector2, along: Vector2, out: Vector2) -> void:
	var w := 7.6
	var deep := 6.0
	var tall: float = d.floors * 3.1 + 0.3
	var p := c - out * 1.4
	var wall := Color(d.wall)
	var trim := wall.lightened(0.35)
	solid.add(p, along, Vector2(w, deep) * 0.5, tall)
	_claim(p, out, w, deep, tall)
	block(p, tall * 0.5, Vector3(w, tall, deep), out, wall)
	var f := p + out * (deep * 0.5 + 0.03)
	for fl in int(d.floors):
		var y := fl * 3.1
		for x: float in [-0.3, 0.3] if fl == 0 else [-0.32, 0.0, 0.32]:
			block(f + along * w * x, y + 1.75, Vector3(1.4, 1.5, 0.08), out, trim)
			block(f + along * w * x + out * 0.03, y + 1.75, Vector3(1.16, 1.26, 0.08), out, Color("ffdf9a"), 0.35)
			for s: float in [-1.0, 1.0]:
				block(f + along * (w * x + 0.86 * s), y + 1.75, Vector3(0.36, 1.4, 0.1), out, Color("3f7d5a"))
		if fl > 0: # balconies with washing and plants
			block(f + out * 0.5, y + 0.1, Vector3(w - 0.4, 0.16, 1.0), out, trim)
			block(f + out * 0.98, y + 0.95, Vector3(w - 0.4, 0.07, 0.07), out, Color("4a4f57"))
			for i in 12:
				block(f + out * 0.98 + along * (w - 0.6) * (i / 11.0 - 0.5), y + 0.55, Vector3(0.05, 0.8, 0.05), out, Color("4a4f57"))
			for i in 3:
				block(f + out * 0.8 + along * rng.randf_range(-3.2, 3.2), y + 0.4, Vector3(0.4, 0.5, 0.3), out, _pick(LEAF))
	block(f, 1.1, Vector3(1.1, 2.2, 0.12), out, Color("8a3b2c"))
	block(f + out * 0.6, 2.62, Vector3(2.2, 0.12, 1.3), out, Color("b5442f"))
	block(f + along * 0.95 + out * 0.1, 2.2, Vector3(0.22, 0.3, 0.2), out, Color("ffd98a"), 1.4) # a lamp by the door
	match d.roof:
		"tile":
			_b.gable.add(Transform3D((facing(out) * Basis(Vector3.UP, PI / 2)).scaled_local(Vector3(deep + 1.2, 2.2, w + 0.8)), v3(p, tall - 0.05)), Color(0.66, 0.26, 0.18, 0))
		"tin":
			block(p, tall + 0.2, Vector3(w + 0.8, 0.14, deep + 1.0), out, Color("7f98a6"))
		_:
			block(p, tall + 0.15, Vector3(w + 0.4, 0.3, deep + 0.4), out, trim)
			put("tank", p - along * 1.6, tall + 1.0, Vector3(1.2, 1.5, 1.2), out, Color(0.8, 0.82, 0.85, 0))
	if d.floors > 1: # on the balcony rail, where it can be read
		_sign("@" + d.name, f + out * 1.06, 3.65, 5.8, 0.8, out)
	else:
		_sign("@" + d.name, f + out * 0.16, 3.05, 5.6, 0.7, out)
	Batch.owner = -1
	for s: float in [-1.0, 1.0]: # the yard: a low wall with a wide gap, and pots
		var g := c + out * 4.1 + along * 3.45 * s
		block(g, 0.5, Vector3(1.9, 1.0, 0.24), out, trim)
		solid.add(g, along, Vector2(0.95, 0.15), 1.0)
		block(g - out * 0.6, 0.55, Vector3(0.6, 0.8, 0.6), out, _pick(LEAF))
	put("parked", c + out * 2.6 + along * 2.9, 0.0, Vector3.ONE, along, _pick(BIKE_PAINT))

## The city side of Yên Phụ: no houses against the road, but an open grass bank
## with trees and steps going down to the streets below.
func _embankment() -> void:
	for e in graph.streets:
		if e.name != "Yên Phụ":
			continue
		var side := -1.0 if e.right.dot((e.pa + e.pb) * 0.5 - Vector2(-150, 0)) > 0.0 else 1.0
		_reseed("bank", e.pa.round())
		_reserved.add(e.at(e.length * 0.5, 22.0 * side), e.dir, Vector2(e.length * 0.5, 9.0))
		var s := 6.0
		var i := 0
		while s < e.length - 4.0:
			i += 1
			var lat := rng.randf_range(16.0, 28.0)
			var p := e.at(s, lat * side)
			if _off_road(p, 3.0) and not _on_lot(p, 3.0):
				if i % 5 == 3: # concrete steps
					for j in 22:
						var q := e.at(s, (13.6 + j * 0.62) * side)
						if _off_road(q, 1.0) and not _on_lot(q, 1.0):
							block(q, 0.04, Vector3(1.9, 0.16, 0.5), e.right, Color("c9c4b6"))
				else:
					put("tree", p, 0.0, Vector3.ONE * rng.randf_range(0.6, 0.95), Vector2.DOWN.rotated(rng.randf() * TAU), _pick(LEAF))
					solid.add(p, e.dir, Vector2(0.25, 0.25), 2.0)
			s += rng.randf_range(6.0, 10.0)

func _on_lot(p: Vector2, margin: float) -> bool:
	return Terrain._pads.any(func(q): return absf((p - q[0]).dot(q[1])) < q[2].x + margin and absf((p - q[0]).dot(q[1].orthogonal())) < q[2].y + margin)

# ---------------------------------------------------------------- landmarks
func _buildings() -> void:
	left_out = {"lakes": {}, "buildings": {}}
	for p in CityData.problems(graph):
		push_warning("Left off the map: " + p[2])
		if left_out.has(p[0]):
			left_out[p[0]][p[1]] = true
	for i in CityData.LAKES.size():
		if left_out.lakes.has(i):
			continue
		var l: Array = CityData.LAKES[i]
		_reseed("lake", Vector2(l[0], l[1]))
		var way := CityData.shore_of(l)
		_pond(way.c, way.r, l[4], Color("3d6b4f") if l[2] < 60 else Color("4d7a78"), 0.0, way)
		_promenade(way)
	_river()
	_gate()
	_reseed("scenery")
	Landmarks.scenery(self)
	Riverside.build(self)
	FarBank.build(self)
	for i in CityData.BUILDINGS.size():
		if not left_out.buildings.has(i):
			var b: Dictionary = CityData.BUILDINGS[i]
			_place(b)

# ---------------------------------------------------------------- things off the map
## What stands in CityData.BUILDINGS, as built: {key, tall, houses, nodes}.
var items: Array = []
var _later := false                    ## the fronts of the houses are not dressed yet
var corners := {}                      ## house -> its street sides besides the front: 1 right, 2 back, 3 left
var villas := {}                       ## house -> [two floors, wall colour] of the new village houses
var two_fronts := {}                   ## house -> what its back looks out on, see Backs
var lot_houses := {}                   ## house -> the depot, garage, home or office it is part of
var item_houses := {}                  ## house -> the item it belongs to
var made := {}                         ## the map this city was built from
var _over := CollisionGrid.new()       ## ground of things set down over the houses, see _make_way
var _look := ""                        ## the dice a house was built with, to build it again elsewhere

## Two things with one key look the same and stand in the same place.
static func key(it: Dictionary) -> String:
	return "%s %.2f %.2f %.2f" % [form(it), float(it.at[0]), float(it.at[1]), fposmod(float(it.get("turn", 0.0)), 360.0)]

## And with one form they only look the same.
static func form(it: Dictionary) -> String:
	var s: String = it.kind
	for k in ["scale", "w", "d", "floors"]:
		s += " %.2f" % float(it.get(k, 1.0 if k == "scale" else 0.0))
	return s + " %s %s %d%s" % [it.get("look", ""), it.get("alley", false), dice(it), it.get("label", "")]

static func dice(it: Dictionary) -> int:
	return int(it.seed) if it.has("seed") else hash("%s %d %d " % [it.kind, it.at[0], it.at[1]])

func _place(it: Dictionary) -> void:
	rng.seed = dice(it)
	var houses := _houses.size()
	var sights := _sights.size()
	var nodes := get_child_count()
	var keep := _reserved
	if it.has("over"):
		_reserved = _over
	Batch.item = items.size()
	Landmarks.raise(self, it)
	Batch.item = -1
	_reserved = keep
	for h in range(houses, _houses.size()):
		item_houses[h] = items.size()
	items.append({"key": key(it), "tall": 0.0, "houses": range(houses, _houses.size()), "sights": range(sights, _sights.size()), "nodes": get_children().slice(nodes)})

## How high an item reaches, for picking and outlines.
func tall_of(i: int) -> float:
	var out := 0.0
	for h in items[i].houses:
		out = maxf(out, _houses[h][4])
	for s in items[i].sights:
		out = maxf(out, _sights[s][4])
	return out if out > 0.0 else 2.5

## Things from the map editor are put down over whatever the streets grew: the houses
## in their way go and the rest of the street stays as it was. So do the houses
## removed by hand, listed in CityData.CLEARED.
func _make_way(addresses_from: int, walls_from: int) -> void:
	Batch.gone = {}
	for i in _houses.size():
		if item_houses.has(i) or lot_houses.has(i):
			continue
		var h: Array = _houses[i]
		if _over.overlaps(h[0], h[1].orthogonal(), Vector2(h[2] - 0.1, h[3] - 0.1)):
			Batch.gone[i] = true
	for p in CityData.CLEARED:
		var i := house_at(Vector2(p[0], p[1]))
		if i >= 0:
			Batch.gone[i] = true
	for l in CityData.LANDS:
		var ground := Lands.shape(l)
		for i in houses_on(ground):
			Batch.gone[i] = true
	var free := CollisionGrid.new()
	for i in Batch.gone:
		var h: Array = _houses[i]
		free.add(h[0], h[1].orthogonal(), Vector2(h[2], h[3]))
		h[4] = 0.0
	if not Batch.gone.is_empty():
		for i in range(walls_from, solid.c.size()):
			if free.overlaps(solid.c[i], Vector2.RIGHT, Vector2(0.05, 0.05)):
				solid.off[i] = true
		for i in range(addresses.size() - 1, addresses_from - 1, -1):
			if free.overlaps(addresses[i].door, Vector2.RIGHT, Vector2(1.0, 1.0)):
				addresses.remove_at(i)
	for i in _over.c.size():
		_reserved.add(_over.c[i], _over.ax[i], _over.h[i])

func houses_on(ground: PackedVector2Array) -> Array:
	var box := Lands.bounds(ground)
	return range(_houses.size()).filter(func(i): return _houses[i][4] > 0.0 and not item_houses.has(i) and not lot_houses.has(i) and Lands.under(_houses[i], ground, box))

## A piece of land is an item like any building, so that the editor can take it away.
func _lay_land(i: int, city: CityBuilder) -> void:
	var nodes := get_child_count()
	Batch.item = items.size()
	Lands.lay(self, city, i)
	Batch.item = -1
	items.append({"key": Lands.key(CityData.LANDS[i]), "tall": 0.0, "houses": [], "sights": [], "nodes": get_children().slice(nodes)})

## A piece of land on its own, where it belongs, for the editor.
func sample_land(i: int) -> Node3D:
	var n := _blank()
	n._lay_land(i, self)
	for k in n._b:
		n._b[k].commit(n)
	return n

## A bridge that is not in the city yet, on the roads of the map being drawn.
func sample_bridge(g: RoadGraph, e: RoadGraph.Edge) -> Node3D:
	var n := _blank()
	n.graph = g
	FarBank.raise_bridge(n, e)
	return _finished(n)

## And the airport, where it is now.
func sample_airport() -> Node3D:
	var n := _blank()
	Airport.build(n)
	return _finished(n)

func _finished(n: CityBuilder) -> Node3D:
	if n._sign_texts.size() > _sign_texts.size(): # a name no sign in the city bears yet
		n._sign_mat = _sign_mat.duplicate()
		Cel.dress(n._sign_mat, "sign")
		n._b.sign.mat = n._sign_mat
		n.ready.connect(n._make_atlas, CONNECT_ONE_SHOT)
	for k in n._b:
		n._b[k].commit(n)
	return n

## The ordinary house standing at p, or -1.
func house_at(p: Vector2) -> int:
	for i in _houses.size():
		var h: Array = _houses[i]
		var q: Vector2 = p - h[0]
		if h[4] > 0.0 and not item_houses.has(i) and not lot_houses.has(i) and absf(q.dot(h[1])) < h[3] and absf(q.dot(h[1].orthogonal())) < h[2]:
			return i
	return -1

var _house_parts := {}                 ## house -> its pieces
var _away := {}                        ## what the editor has taken out of sight
var _item_parts := {}

## Takes houses and items out of sight, and puts back the ones no longer named.
func hide_things(houses: Dictionary, which: Dictionary) -> void:
	if _house_parts.is_empty():
		for k in _b:
			for o in _b[k].owned:
				if not _house_parts.has(o[3]):
					_house_parts[o[3]] = []
				_house_parts[o[3]].append(o)
	if _item_parts.is_empty():
		for i in items.size():
			_item_parts[i] = []
		for k in _b:
			for o in _b[k].placed:
				_item_parts[o[3]].append(o)
	var now := {}
	for h in houses:
		now[h] = true
	for i in which:
		now[-1 - i] = true
	for id in _away:
		if not now.has(id):
			_draw_thing(id, true)
	for id in now:
		if not _away.has(id):
			_draw_thing(id, false)
	_away = now

func _draw_thing(id: int, on: bool) -> void:
	var parts: Array = _house_parts.get(id, []) if id >= 0 else _item_parts[-1 - id]
	for o in parts:
		o[0].set_instance_transform(o[1], o[2] if on else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), o[2].origin))
	if site_nodes.has(id):
		site_nodes[id].visible = on
	if id < 0:
		for n in items[-1 - id].nodes:
			n.visible = on

var _mown := []                        ## rows of rice cut short for the editor: [multimesh, index, transform]

## Takes the countryside's rice off some pieces of ground, and puts back what was taken before.
func mow(grounds: Array) -> void:
	_mown.reverse() # a row may have been cut twice
	for o in _mown:
		o[0].set_instance_transform(o[1], o[2])
	_mown = []
	if grounds.is_empty():
		return
	var drawn := {} # rows of land that is on the map already come and go with it
	for o in _b.rice.placed:
		drawn[[o[0], o[1]]] = true
	for g: PackedVector2Array in grounds:
		var box := Lands.bounds(g).grow(FarBank.ROW_PIECE)
		for node: MultiMeshInstance3D in _b.rice.nodes:
			var o := Vector2(node.position.x, node.position.z)
			if not box.intersects(Rect2(o - Vector2.ONE * CHUNK * 0.5, Vector2.ONE * CHUNK)):
				continue
			var mm := node.multimesh
			for i in mm.instance_count:
				var x := mm.get_instance_transform(i)
				var c := o + Vector2(x.origin.x, x.origin.z)
				if not box.has_point(c) or drawn.has([mm, i]):
					continue
				var half := Vector2(x.basis.x.x, x.basis.x.z) * 0.5
				if Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([c - half, c + half]), g).is_empty():
					continue
				_mown.append([mm, i, x])
				var left := PackedVector2Array()
				for bit in Geometry2D.clip_polyline_with_polygon(PackedVector2Array([c - half, c + half]), g):
					if left.is_empty() or bit[0].distance_to(bit[-1]) > left[0].distance_to(left[-1]):
						left = bit
				if left.is_empty():
					x.basis = Basis.from_scale(Vector3.ONE * 0.0001)
				else:
					var mid := (left[0] + left[-1]) * 0.5 - o
					x.origin = Vector3(mid.x, x.origin.y, mid.y)
					x.basis.x *= left[0].distance_to(left[-1]) / (half.length() * 2.0)
				mm.set_instance_transform(i, x)

func _blank() -> CityBuilder:
	var n := CityBuilder.new()
	n.graph = graph
	n._sign_mat = _sign_mat
	n._sign_ids = _sign_ids.duplicate()
	n._sign_texts = _sign_texts.duplicate()
	for k in _b:
		n._b[k] = Batch.new(_b[k].mesh, _b[k].mat, 0.0, _b[k].shadow)
	return n

## One thing on its own, standing at the origin and facing south, for the editor to move about.
func sample(it: Dictionary) -> Node3D:
	var n := _blank()
	var d := it.duplicate()
	d.seed = dice(it)
	d.at = [0.0, 0.0]
	d.turn = 0.0
	n._place(d)
	n._measure()
	return _finished(n)

## A house put down by hand. It gets an address when its door is near a road.
func place_house(b: Dictionary, style: int) -> void:
	var out := Vector2.DOWN.rotated(deg_to_rad(b.get("turn", 0.0)))
	var c := Vector2(b.at[0], b.at[1])
	var e := RoadGraph.Edge.new()
	e.type = CityData.ALLEY if b.get("alley", false) else CityData.STREET
	e.half = RoadGraph.HALF[CityData.STREET]
	e.right = -out
	e.dir = Vector2(e.right.y, -e.right.x)
	e.name = "placed %d %d" % [c.x, c.y]
	var d: float = b.get("d", 11.0)
	_look = b.get("look", "")
	_house(e, 1, 0.0, c, out, b.get("w", 4.0), d, style, 0.0, int(b.get("floors", 4)))
	_look = ""
	give_address(c, c + out * (d * 0.5 + 0.7), out, "Nhà mới")

## Lets parcels and passengers go to a door, if it is near a road.
func give_address(c: Vector2, door: Vector2, out: Vector2, what: String) -> void:
	var at := graph.locate(door)
	var road := graph.edges[at.edge]
	if at.dist > road.half + RoadGraph.WALK[road.type] + 5.0 or at.s < 4.0 or at.s > road.length - 4.0:
		return
	var side := 1 if at.lat > 0.0 else -1
	addresses.append({"edge": road.id, "s": at.s, "side": side, "no": 0, "label": what + ", " + road.name,
		"stop": road.at(at.s, (road.half - (1.1 if road.type > 0 else 1.0)) * side), "door": door, "out": out, "district": CityData.district_of(c)})

func _flat(c: Vector2, half: Vector2, y: float, col: Color) -> void:
	landmark(c, y - 0.5, Vector3(half.x * 2, 1.0, half.y * 2), Vector2.DOWN, col)

var pools := MeshKit.new() # the surfaces of the village ponds, laid by FarBank.infill

func _water(mesh: Mesh, at: Vector3, tint: Color, shallow := 0.0, look := "water") -> void:
	var m := ShaderMaterial.new()
	Cel.dress(m, look)
	m.set_shader_parameter("tint", tint)
	if look == "water":
		m.set_shader_parameter("shallow", shallow)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.transform = Batch.frame * Transform3D(Basis.IDENTITY, at)
	add_child(mi)

## A lake with a kerb the bike cannot cross and, optionally, willows.
## A lake whose shore was drawn by hand.
func _bay(way: CityData.Shore, willows: bool, tint: Color) -> void:
	var grass := MeshKit.new()
	var water := MeshKit.new()
	var p := way.pts
	var tri := Geometry2D.triangulate_polygon(p)
	for i in range(0, tri.size(), 3):
		water.tri(v3(p[tri[i]] - way.c), v3(p[tri[i + 1]] - way.c), v3(p[tri[i + 2]] - way.c), Vector3.UP, Color.WHITE)
	var d := 0.0
	var bank := way.rim(9.5)
	for i in p.size():
		var j := (i + 1) % p.size()
		grass.quad(v3(p[i], 0.006), v3(p[j], 0.006), v3(bank[j], 0.006), v3(bank[i], 0.006), Vector3.UP, Color("6d9348"))
		var l := p[i].distance_to(p[j])
		if l < 0.05:
			continue
		var ax := (p[j] - p[i]) / l
		var mid := (p[i] + p[j]) * 0.5 + ax.orthogonal() * 0.3
		solid.add(mid, ax, Vector2(l * 0.5 + 0.2, 0.4), 0.5)
		block(mid, 0.2, Vector3(0.6, 0.4, l + 0.3), ax, Color("b5ad9d"))
	while willows and d < way.total - 6.0:
		var on := way.at(TAU * d / way.total)
		var tp: Vector2 = on[0] + on[1] * 3.8
		_b.willow.add(Transform3D(Basis(Vector3.UP, -on[1].angle()), v3(tp)), Color.WHITE)
		solid.add(tp, on[1], Vector2(0.25, 0.25), 2.0)
		d += maxf(11.0, way.total / 36.0)
	var gm := MeshInstance3D.new()
	gm.mesh = grass.build()
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	gm.material_override = mat
	add_child(gm)
	_water(water.build(), v3(way.c, 0.05), tint)
	var box := Lands.bounds(p)
	var x := box.position.x
	while x < box.end.x: # keep houses out, strip by strip
		var w := minf(6.0, box.end.x - x)
		var strip := PackedVector2Array([Vector2(x, box.position.y - 1), Vector2(x + w, box.position.y - 1), Vector2(x + w, box.end.y + 1), Vector2(x, box.end.y + 1)])
		for q in Geometry2D.intersect_polygons(p, strip):
			var b := Lands.bounds(q)
			_reserved.add(b.get_center(), Vector2.RIGHT, b.size * 0.5 + Vector2(9.5, 10.5))
		x += 6.0

func _pond(c: Vector2, r: Vector2, willows: bool, tint: Color, rim := 0.0, way: CityData.Shore = null) -> void:
	if way != null and not way.pts.is_empty():
		_bay(way, willows, tint)
		return
	var bank := Vector2(rim, rim) if rim > 0.0 else Vector2(9, 10)
	var grass := MeshKit.new()
	var water := MeshKit.new()
	var n := 40 if r.x + r.y < 150.0 else 72
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var u := Vector2(cos(a), sin(a))
		var v := Vector2(cos(b), sin(b))
		water.tri(Vector3.ZERO, v3(u * r), v3(v * r), Vector3.UP, Color.WHITE)
		grass.quad(v3(c + u * r, 0.03 if rim > 0.0 else 0.006), v3(c + v * r, 0.03 if rim > 0.0 else 0.006), v3(c + v * (r + bank), 0.03 if rim > 0.0 else 0.006), v3(c + u * (r + bank), 0.03 if rim > 0.0 else 0.006), Vector3.UP, Color("6d9348"))
		var p := c + (u + v) * 0.5 * (r + Vector2(0.3, 0.3))
		var d := (v * r - u * r)
		var ax := d.normalized()
		solid.add(p, ax, Vector2(d.length() * 0.5 + 0.2, 0.4), 0.5)
		block(p, 0.2, Vector3(0.6, 0.4, d.length() + 0.2), ax, Color("b5ad9d"))
		if i % 2 == 0 and willows:
			var tp := c + u * (r + (Vector2(rim, rim) * 0.7 if rim > 0.0 else Vector2(3.6, 4.0)))
			_b.willow.add(Transform3D(Basis(Vector3.UP, -a), v3(tp)), Color.WHITE)
			solid.add(tp, ax, Vector2(0.25, 0.25), 2.0)
	var gm := MeshInstance3D.new()
	gm.mesh = grass.build()
	var mat := ShaderMaterial.new()
	Cel.dress(mat, "ground")
	gm.material_override = mat
	gm.transform = Batch.frame
	add_child(gm)
	_water(water.build(), v3(c, 0.05), tint)
	for i in 12: # keep houses out, strip by strip
		var x := (i + 0.5) / 6.0 - 1.0
		_reserved.add(c + Vector2(x * r.x, 0), Vector2.RIGHT, Vector2(r.x / 12.0 + 0.6, r.y * sqrt(1.0 - x * x) + bank.y + 1.0))
	_reserved.add(c, Vector2.RIGHT, Vector2(r.x + bank.x, r.y * 0.35))

## Turtle Tower on its islet.
func _turtle_tower(t: Vector2) -> void:
	landmark(t, 0.15, Vector3(12, 0.5, 9), Vector2.DOWN, Color("6b8a45"))
	var stone := Color("a49c86")
	landmark(t, 1.9, Vector3(6.6, 3.2, 5.0), Vector2.DOWN, stone)
	landmark(t, 4.6, Vector3(5.2, 2.4, 3.8), Vector2.DOWN, stone.lightened(0.06))
	landmark(t, 6.9, Vector3(2.8, 2.2, 2.6), Vector2.DOWN, stone)
	for x in [-2.0, 0.0, 2.0]:
		landmark(t + Vector2(x, 0), 1.5, Vector3(1.0, 2.2, 5.1), Vector2.DOWN, Color("3b3a33"), 0.0)
		landmark(t + Vector2(x * 0.75, 0), 4.5, Vector3(0.8, 1.5, 3.9), Vector2.DOWN, Color("3b3a33"))
	_b.gable.add(Transform3D(Basis.IDENTITY.scaled(Vector3(3.6, 1.4, 3.4)), v3(t, 8.0)), Color("7a6a55"))

## Ngoc Son islet and the red Huc bridge.
func _ngoc_son(isle: Vector2) -> void:
	landmark(isle, 0.2, Vector3(16, 0.6, 18), Vector2.DOWN, Color("6b8a45"))
	landmark(isle, 2.0, Vector3(8, 3.2, 9), Vector2.DOWN, Color("c99a4a"))
	_b.gable.add(Transform3D(Basis.IDENTITY.scaled(Vector3(10, 2.6, 11)), v3(isle, 3.6)), Color("8a4a3a"))
	for i in 4:
		_b.tree.add(Transform3D(Basis.IDENTITY, v3(isle + Vector2([-6, 6, -6, 6][i], [-7, -7, 7, 7][i]))), Color("44703a"))
	for i in 9:
		var f := i / 8.0
		var p := isle + Vector2(lerpf(8.0, 23.5, f), 0)
		var y := 0.7 + sin(f * PI) * 1.2
		landmark(p, y, Vector3(2.1, 0.25, 2.2), Vector2.DOWN, Color("b8322a"))
		for z in [-1.1, 1.1]:
			landmark(p + Vector2(0, z), y + 0.6, Vector3(2.1, 0.12, 0.12), Vector2.DOWN, Color("e0402f"), 0.35)
			landmark(p + Vector2(0, z), y * 0.5, Vector3(0.22, y + 1.1, 0.22), Vector2.DOWN, Color("c8372c"))

func _cathedral(c: Vector2) -> void:
	var g := Color("8d8b84")
	solid.add(c, Vector2.RIGHT, Vector2(14, 8), 14.0)
	landmark(c - Vector2(2, 0), 6.0, Vector3(24, 12, 12), Vector2.DOWN, g)
	_b.gable.add(Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(13, 5, 24)), v3(c - Vector2(2, 0), 12)), Color("6b5148"))
	for z in [-5.2, 5.2]:
		landmark(c + Vector2(11.5, z), 11.0, Vector3(5, 22, 5), Vector2.DOWN, g.lightened(0.04))
		for y in [5.0, 11.0, 17.0]:
			landmark(c + Vector2(14.05, z), y, Vector3(0.2, 3.4, 1.6), Vector2.DOWN, Color("33333a"), 0.0)
		landmark(c + Vector2(11.5, z), 22.8, Vector3(5.6, 0.7, 5.6), Vector2.DOWN, g.darkened(0.15))
	landmark(c + Vector2(12.0, 0), 7.0, Vector3(4.4, 14, 6), Vector2.DOWN, g)
	landmark(c + Vector2(14.3, 0), 2.2, Vector3(0.2, 4.4, 2.6), Vector2.DOWN, Color("4a3426"))
	landmark(c + Vector2(14.3, 0), 9.0, Vector3(0.2, 3.0, 3.0), Vector2.DOWN, Color("6fa4c9"), 0.8)
	landmark(c + Vector2(12.0, 0), 16.0, Vector3(0.4, 4.0, 0.4), Vector2.DOWN, Color("d8d3c4"))
	landmark(c + Vector2(12.0, 0), 16.6, Vector3(0.4, 0.4, 2.0), Vector2.DOWN, Color("d8d3c4"))

func _flag_tower(c: Vector2) -> void:
	var b := Color("a5674a")
	solid.add(c, Vector2.RIGHT, Vector2(12, 12), 9.0)
	landmark(c, 1.5, Vector3(24, 3, 24), Vector2.DOWN, b)
	landmark(c, 4.4, Vector3(17, 2.8, 17), Vector2.DOWN, b.lightened(0.05))
	landmark(c, 7.2, Vector3(11, 2.8, 11), Vector2.DOWN, b)
	landmark(c, 15.0, Vector3(4.4, 13, 4.4), Vector2.DOWN, b.lightened(0.08))
	landmark(c, 15.0, Vector3(4.4, 13, 4.4), Vector2.DOWN.rotated(PI / 4), b.lightened(0.02))
	landmark(c, 26.0, Vector3(0.3, 9, 0.3), Vector2.DOWN, Color("cfcfcf"))
	landmark(c + Vector2(3.6, 0), 28.2, Vector3(7, 4.4, 0.15), Vector2.DOWN, Color("da251d"), 0.35)
	flag_star(c + Vector2(3.6, 0), 28.2, 4.4, Vector2.DOWN, 0.24)

func _river() -> void:
	# Mosaic wall on the dyke, the Red River and Long Bien bridge behind it.
	for e in graph.streets:
		if not e.name in ["Trần Quang Khải", "Yên Phụ", "Nghi Tàm", "Trần Khánh Dư"]:
			continue
		var side := 1 if e.right.dot((e.pa + e.pb) * 0.5 - Vector2(-150, 0)) > 0.0 else -1
		var lat: float = e.half + RoadGraph.WALK[e.type] + 0.5
		# the wall stops short of the gates into Phúc Tân
		var s0 := _wall_gap(e.a, e.dir, lat)
		var s1 := e.length - _wall_gap(e.b, -e.dir, lat)
		var mid := e.at((s0 + s1) * 0.5, lat * side)
		_reserved.add(mid, e.dir, Vector2((s1 - s0) * 0.5, 1.0 if e.name in Riverside.DYKE_ROADS else 14.0))
		solid.add(mid, e.dir, Vector2((s1 - s0) * 0.5, 0.5), 3.0)
		var n := ceili((s1 - s0) / 5.0) if e.steep else 1
		for i in n: # in short lengths where the dyke comes down
			put("house", e.at(lerpf(s0, s1, (i + 0.5) / n), lat * side), 1.6, Vector3((s1 - s0) / n, 3.2, 1.0), -e.right * side, Color(0.7, 0.5, 0.4, 5.3))
	solid.add(Train.river_gate(graph), Vector2.RIGHT, Vector2(3.8, 0.4), 1.2) # only trains go out on the bridge
	var pm := PlaneMesh.new()
	pm.size = Vector2(440, 2400)
	_water(pm, Vector3(478, -0.6, 0), Color("9c6446"))
	var creek := PlaneMesh.new() # the Đuống, between the villages and the airport
	creek.size = Vector2(720, 250)
	_water(creek, Vector3(1058, -0.6, -374), Color("9c6446"))
	var beyond := PlaneMesh.new() # no gap anywhere, however far out you look
	beyond.size = Vector2(12000, 12000)
	var haze := MeshInstance3D.new()
	haze.mesh = beyond
	var earth := ShaderMaterial.new()
	Cel.dress(earth, "earth")
	Tunnel.open(earth, graph)
	haze.material_override = earth
	haze.position.y = -1.6
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(haze)
	Rails.build(self)
	# the river sweeps round the north of the city
	var bend := MeshKit.new()
	var bank := points(CityData.RIVER)
	bank.append(Vector2(-1340, Outskirts.south(-1340)))
	for i in bank.size() - 1:
		var n := ceili((bank[i].x - bank[i + 1].x) / 40.0)
		for j in n:
			var p := bank[i].lerp(bank[i + 1], float(j) / n)
			var q := bank[i].lerp(bank[i + 1], float(j + 1) / n)
			bend.quad(v3(p), v3(q), v3(Vector2(q.x, Outskirts.north(q.x) - 1.0)), v3(Vector2(p.x, Outskirts.north(p.x) - 1.0)), Vector3.UP, Color.WHITE)
	_water(bend.build(), Vector3(0, 0.03, 0), Color("9c6446"))

## How far from a junction the dyke wall starts: room for a gate, or for a bridge.
func _wall_gap(n: int, on := Vector2.ZERO, lat := 0.0) -> float:
	for ei in graph.node_edges[n]:
		if graph.edges[ei].rail: # the line goes straight on, out to its bridge
			var out := graph.edges[ei].dir if graph.edges[ei].b == n else -graph.edges[ei].dir
			var turn := maxf(0.3, absf(on.cross(out)))
			return maxf(-1.0, lat * on.dot(out) / turn + 3.6 / turn)
		if graph.edges[ei].type == CityData.STREET and (graph.feet.has(graph.edges[ei].other(n)) or CityData.BRIDGES.any(func(r): return r[0] == graph.edges[ei].name)):
			var e := graph.edges[ei]
			var out := e.dir if e.a == n else -e.dir
			var turn := absf(on.cross(out))
			return maxf(-1.0, lat * on.dot(out) / turn + 5.4 / turn) if turn > 0.3 else 5.4
	return 2.7 if Riverside.gate_road(graph, n) else -1.0

func _gate() -> void:
	# O Quan Chuong, the last old city gate, straddles Hang Chieu.
	for e in graph.streets:
		if e.name == "Hàng Chiếu" and e.pb.x > 240.0:
			var c := e.at(e.length * 0.62)
			var b := Color("8f7a63")
			Batch.level = Terrain.h(c)
			for s in [-1.0, 1.0]:
				var p: Vector2 = c + e.right * (e.half + 1.5) * s
				landmark(p, 3.0, Vector3(3.0, 6.0, 5.0), e.dir, b)
				solid.add(p, e.dir, Vector2(2.5, 1.45), 6.0)
				_reserved.add(p, e.dir, Vector2(3.0, 3.0))
			landmark(c, 6.4, Vector3(15.2, 2.0, 5.0), e.dir, b.lightened(0.05))
			landmark(c, 8.7, Vector3(6.0, 2.6, 4.0), e.dir, b)
			_b.gable.add(Transform3D((facing(e.dir) * Basis(Vector3.UP, PI / 2)).scaled_local(Vector3(5.4, 1.8, 7.4)), v3(c, 10.0)), Color("7d4636"))
			Batch.level = NAN
			return

# ---------------------------------------------------------------- sign atlas
const CELL := Vector2i(160, 32)
const COLS := 4
const SCHEMES := [["b3261e", "ffe24d"], ["f4d23c", "b3261e"], ["1d5f3a", "fff6da"], ["1f3f7a", "ffffff"], ["f2ede0", "b3261e"], ["2b2b30", "ffb347"], ["f2ede0", "1d5f3a"], ["d6601f", "fff6da"]]

func _make_atlas() -> void:
	var rows := ceili(_sign_texts.size() / float(COLS))
	_sign_mat.set_shader_parameter("cells", Vector2(COLS, rows))
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL.x * COLS, CELL.y * rows)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.disable_3d = true
	var art := Control.new()
	art.size = vp.size
	art.draw.connect(_paint_signs.bind(art))
	vp.add_child(art)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.generate_mipmaps()
	_sign_mat.set_shader_parameter("atlas", ImageTexture.create_from_image(img))
	vp.queue_free()

func _paint_signs(ci: Control) -> void:
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	font = load("res://fonts/VT323-Regular.ttf")
	for i in _sign_texts.size():
		var t: String = _sign_texts[i]
		var r := Rect2(Vector2(i % COLS, i / COLS) * Vector2(CELL), CELL)
		var bg: Color
		var fg: Color
		if t.begins_with("#"):
			bg = Color("1b4fa0")
			fg = Color.WHITE
			t = t.substr(1)
		elif t.begins_with("!"): # letters cut into grey granite
			bg = Color("a9a6a1")
			fg = Color("8a2a22")
			t = t.substr(1)
		elif t.begins_with("@"):
			bg = Color("f2ede0")
			fg = Color("b3261e")
			t = t.substr(1).to_upper()
		else:
			var s: Array = SCHEMES[i % SCHEMES.size()]
			bg = Color(s[0])
			fg = Color(s[1])
		ci.draw_rect(r, bg)
		ci.draw_rect(r.grow(-1.5), fg, false, 1.0)
		var icon := Glyphs.trade(_sign_texts[i])
		var left := 0.0
		if icon != "": # what they sell, on a pale tile
			left = 31.0
			ci.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(29, 28)), Color("f6f0de"))
			Glyphs.put(ci, icon, r.position + Vector2(3, 3), 3)
		var fs := 32 if font.get_string_size(t, 0, -1, 32).x < CELL.x - left - 6 else 16
		var w := font.get_string_size(t, 0, -1, fs).x
		ci.draw_string(font, r.position + Vector2(left + (CELL.x - left - w) * 0.5, 26 if fs == 32 else 21), t, 0, -1, fs, fg)
