class_name Festive extends Node3D
## Dresses the streets for the day's events: barriers and games on the walking
## streets, lanterns for Mid-Autumn, flags and peach trees for Tết and football.

var game: Node
var graph: RoadGraph
var city: CityBuilder
var pieces := {}                  ## mesh -> how many stand today, for the tests
var _games: Array = []
var _lots: Array = []             ## where the flower markets stand: [middle, away from the road, its street], see lots()
var _looked := false
var _stock := {}                  ## what stands in them: mesh -> places
var _stands: PackedInt32Array = [] ## what is solid in them, only while they are open
const LOT := Vector2(12.0, 6.0)    ## half their length along the road and half their depth

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	city = g.city

func clear() -> void:
	for c in get_children():
		c.queue_free()
	pieces.clear()
	for g in _games:
		game.leisure.groups.erase(g)
	_games.clear()
	for i in _stands:
		city.solid.off[i] = true

func dress(events: Array) -> void:
	clear()
	if "walking" in events:
		_close_roads()
	if "midautumn" in events:
		_lanterns()
	if "tet" in events or "rush" in events or "football" in events:
		_along("flag_pole", 34.0, 0.5, [CityData.STREET, CityData.AVENUE])
	if "tet" in events or "rush" in events:
		_along("peach_stall", 85.0, 1.35, [CityData.STREET, CityData.AVENUE])
	if "rush" in events: # over by New Year's day
		_blossom_streets()
		_flower_markets()

func _put(mesh: String, spots: Array) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = Models.plain_colours()
	mm.mesh = Models.get_mesh(mesh)
	mm.instance_count = spots.size()
	Models.whiten(mm)
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Models.prop_material()
	add_child(mi)
	pieces[mesh] = pieces.get(mesh, 0) + spots.size()

static func _stand(p: Vector2, out: Vector2, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)), Vector3(p.x, y + Terrain.h(p), p.y))

func _close_roads() -> void:
	var bars := []
	var turn := 0
	for e in graph.streets:
		if not e.shut or e.closed or e.dug > 0:
			continue
		for n in [e.a, e.b]:
			var inside := true # between two closed stretches
			for ei in graph.node_edges[n]:
				inside = inside and graph.edges[ei].shut
			if inside:
				continue
			var s: float = graph.node_trim[n] + 1.5
			for side in [-1.0, 1.0]: # a gap in the middle for people
				bars.append(_stand(e.at(s if n == e.a else e.length - s, side * (e.half - 1.7)), e.dir))
		var s := 14.0
		while s < e.length - 14.0:
			var kind: String = ["da_cau", "aerobics", "pavement_badminton", "tai_chi"][turn % 4]
			turn += 1
			game.leisure._group(kind, e.at(s, 0.0), e.dir)
			_games.append(game.leisure.groups[-1])
			s += 24.0
	_put("barrier", bars)

func _lanterns() -> void:
	var strings := []
	for e in graph.streets:
		if e.name in Calendar.LANTERN_ROADS:
			var s := 5.0
			while s < e.length - 3.0:
				strings.append(_stand(e.at(s), e.dir))
				s += 8.0
	_put("lantern_string", strings)

## One every so often on the pavement, wherever there is room.
func _along(mesh: String, gap: float, back: float, types: Array) -> void:
	var spots := []
	for e in graph.streets:
		if e.rail or e.shut or not e.type in types:
			continue
		for side in [-1.0, 1.0]:
			var s := gap * (0.35 if side > 0.0 else 0.85)
			while s < e.length - 6.0:
				var p := e.at(s, side * (e.half + back))
				if city.solid.push_out(p, 0.45 if back < 1.0 else 0.9)[1] == Vector2.ZERO and city._off_road(p, back * 0.5):
					spots.append(_stand(p, -e.right * side))
				s += gap
	_put(mesh, spots)

# ------------------------------------------------------------- before Tết
func _people(kind: String, at: Vector2, out: Vector2) -> void:
	game.leisure._group(kind, at, out)
	_games.append(game.leisure.groups[-1])

func _free(p: Vector2, r: float) -> bool:
	return city.solid.push_out(p, r)[1] == Vector2.ZERO and city._off_road(p, r * 0.6)

func _board(words: String, p: Vector2, out: Vector2, y := 3.35) -> void:
	for s: float in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = words
		l.font = PixelUI.font
		l.font_size = 64
		l.pixel_size = minf(0.0115, 5.3 / (PixelUI.width(words, 64) + 8.0))
		l.modulate = Color("ffe27a")
		l.outline_size = 0
		l.double_sided = false
		l.visibility_range_end = 140.0
		l.transform = Transform3D(Basis(Vector3.UP, atan2(out.x * s, out.y * s)), Vector3(p.x, y + Terrain.h(p), p.y)).translated_local(Vector3(0, 0, 0.07))
		add_child(l)

## Streets in the old town where peach trees stand all along the pavement, for sale.
func _blossom_streets() -> void:
	var by := {"blossom_tree": [], "blossom_small": [], "kumquat_tree": [], "flower_row": [], "blossom_bike": [], "lantern_string": []}
	for e in graph.streets:
		if not e.name in Calendar.BLOSSOM_ROADS or e.shut:
			continue
		for side: float in [-1.0, 1.0]:
			var s: float = graph.node_trim[e.a] + 2.5
			var i := 0
			while s < e.length - graph.node_trim[e.b] - 2.0:
				var what: String = ["blossom_tree", "blossom_small", "blossom_tree", "flower_row", "blossom_tree", "kumquat_tree", "blossom_small", "blossom_bike"][i % 8]
				var p := e.at(s, side * (e.half + 0.95))
				if not _free(p, 0.35): # a tree or a food stall is there already: right after it
					s += 0.7
					continue
				by[what].append(_stand(p, e.right * -side if what != "blossom_bike" else e.dir))
				i += 1
				s += 3.0 if what != "flower_row" else 3.6
			s = 18.0
			while s < e.length - 12.0:
				_people("buyers", e.at(s, side * (e.half + 1.9)), e.right * -side)
				s += 30.0
		var s := 9.0
		while s < e.length - 7.0:
			by.lantern_string.append(_stand(e.at(s), e.dir))
			s += 17.0
	for what in by:
		_put(what, by[what])

## The flower markets in the suburbs, each on open ground beside its street.
func lots() -> Array:
	if _looked:
		return _lots
	_looked = true
	for street: String in Calendar.FLOWER_ROADS:
		var best := []
		var least := 7
		for e in graph.streets:
			if e.name != street or e.deck or e.rail or e.length < LOT.x * 2.0 + 10.0:
				continue
			for side: float in [-1.0, 1.0]:
				var s := LOT.x + 5.0
				while s < e.length - LOT.x - 5.0:
					var bad := 0
					for i in 78:
						var p := e.at(s + (i % 13 - 6) * 2.0, side * (e.half + 2.2 + (i / 13) * 2.1))
						if not CityData.open_land(p) or not _free(p, 0.6) or absf(Terrain.h(p) - Terrain.h(e.at(s))) > 0.5 or city.fields.any(func(f): return Geometry2D.is_point_in_polygon(p, f)):
							bad += 1
							if bad >= least:
								break
					if bad < least:
						least = bad
						best = [e.at(s, side * (e.half + 1.4 + LOT.y)), e.right * side, street]
					s += 5.0
		if not best.is_empty():
			_lots.append(best)
	return _lots

func _flower_markets() -> void:
	var fresh := _stands.is_empty()
	for l in lots():
		var c: Vector2 = l[0]
		var out: Vector2 = l[1]
		var along := out.orthogonal()
		var spots := [] # [what, how far along, how deep, how far it is solid]
		for i in 8: # tall trees at the back, small ones and kumquats in the middle, cut flowers by the road
			spots.append(["blossom_tree" if i % 4 != 2 else "kumquat_tree", (i - 3.5) * 3.0, 4.9, 0.5])
			spots.append(["kumquat_tree" if i % 2 else "blossom_small", (i - 3.5) * 2.9, 1.6, 0.4])
		for i in 4:
			spots.append(["flower_row", [-10.2, -5.6, 5.0, 9.6][i], -2.0, 1.3])
		for i in 6:
			spots.append(["blossom_bike" if i % 3 == 0 else "blossom_small", [-11.0, -8.4, -4.4, 4.4, 8.0, 11.0][i], -4.9, 0.4])
		for q in spots if fresh else []:
			var p: Vector2 = c + along * q[1] + out * q[2]
			if _free(p, q[3]):
				_stock[q[0]] = _stock.get(q[0], []) + [_stand(p, -out if q[0] != "blossom_bike" else along)]
				_stands.append(city.solid.add(p, along, Vector2(q[3], 0.4), 2.0))
		var door := c - out * (LOT.y - 0.3)
		_put("market_gate", [_stand(door, out)])
		_board("CHỢ HOA TẾT", door, -out)
		_people("shoppers", c, -out)
	for i in _stands:
		city.solid.off.erase(i)
	for what in _stock:
		_put(what, _stock[what])
