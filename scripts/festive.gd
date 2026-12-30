class_name Festive extends Node3D
## Dresses the streets for the day's events: barriers and games on the walking
## streets, lanterns for Mid-Autumn, flags and peach trees for Tết and football.

var game: Node
var graph: RoadGraph
var city: CityBuilder
var pieces := {}                  ## mesh -> how many stand today, for the tests
var _games: Array = []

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
