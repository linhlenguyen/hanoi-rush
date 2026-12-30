class_name Train extends Node3D
## The railway through Phố Đường Tàu: a daily timetable of passenger, commuter
## and freight trains both ways, and barriers wherever a road crosses the line.

## West of Lê Duẩn and behind the station, over the top of the street, up Train
## street and across the dyke to the northern bridge.
const LINE: PackedVector2Array = [Vector2(-150, 690), Vector2(-150, 559.5), Vector2(-150, 384), Vector2(-154, 321.4), Vector2(-167, 290), Vector2(-167, 248), Vector2(-158, 205), Vector2(-158, 60), Vector2(-152, 30), Vector2(-131.2, 0), Vector2(-110, -27.5), Vector2(-105, -47), Vector2(-98, -150), Vector2(-95, -253), Vector2(-92, -303), Vector2(-88, -363), Vector2(-84, -429), Vector2(-82, -491), Vector2(-82, -1260)]
const CREST := -610.0             ## y where the northern line starts to come down, still over the river,
const DOWN := -756.0              ## and where it is on the ground, for streets to cross
const FORK := 11                  ## the branch leaves the line between this corner and the next
## The branch to Long Biên: up onto a viaduct over the old town, down across the river,
## and along the ground through the villages.
const EAST: PackedVector2Array = [Vector2(-101.194, -103), Vector2(-90, -130), Vector2(-87, -185), Vector2(-80, -212), Vector2(-62, -231), Vector2(-38, -243.5), Vector2(110, -256), Vector2(255, -232), Vector2(1080, -232)]
const TOP := 8.6                  ## metres up over the old town and the near half of the river
const FOOT := 17.0                ## metres of the branch before it starts to climb
const RISE := 0.06
const DROP_AT := 361.0            ## x where it starts to come down,
const LAND := 495.0               ## and where it is on the ground, just ashore
const GAP := 13.2                 ## from one car to the next
const KINDS := {
	"express": {"speed": 16.0, "cars": ["loco", "train", "train", "train", "train", "train", "train"]},
	"commuter": {"speed": 14.0, "cars": ["railcar", "railcar_mid", "railcar_mid", "railcar"]},
	"freight": {"speed": 11.0, "cars": ["loco_green", "wagon_box", "wagon_box", "wagon_tank", "wagon_tank", "wagon_hopper", "wagon_hopper", "wagon_box", "wagon_box"]},
}
## [minute it enters the line, northbound?, kind, name, 0 for the northern bridge or 1 for Long Biên]. It is a single track:
## leave room for a train to clear the line before one comes the other way.
const TIMETABLE := [
	[440, true, "express", "SE2", 0], [500, true, "commuter", "HP1", 1], [620, false, "freight", "HH3", 0],
	[690, false, "commuter", "HP2", 1], [850, true, "freight", "HH4", 1], [900, true, "express", "SE4", 0],
	[1036, false, "express", "SE1", 0], [1060, false, "commuter", "HP4", 1], [1230, true, "express", "SE6", 0],
	[1265, true, "freight", "HH6", 1], [1362, false, "express", "SE3", 0], [1493, true, "freight", "HH8", 0], [1685, false, "freight", "HH5", 0],
]
const WARN := 8.0                 ## seconds the barriers close ahead of a train

class Run:
	var row: Array
	var speed: float
	var span: float               ## first car to last
	var head: float
	var cars: Array[MeshInstance3D] = []
	var warned := false

class Crossing:
	var node: int
	var at: Vector2
	var d: float                  ## metres along the line
	var way := 0                  ## 1 on the branch
	var closed := false
	var drop := 0.0               ## 0 arms up, 1 down
	var arms: Array = []          ## [pivot, post, tip, lamp, lamp]
	var gate: Node3D = null       ## the arm across the track itself, which goes the other way

var runs: Array[Run] = []
var crossings: Array[Crossing] = []
var closed := {}                  ## junction -> true while its barriers are shut
var gate_dist := {}               ## (junction, road) -> metres from junction to barrier
var _ding := 0.0
static var _east := PackedVector2Array()
static var _len := [0.0, 0.0]

## The branch alone, from the points.
static func branch() -> PackedVector2Array:
	return EAST

## A whole line from the south end: 0 to the northern bridge, 1 over Long Biên.
static func line(k: int) -> PackedVector2Array:
	if k == 0:
		return LINE
	if _east.is_empty():
		_east = LINE.slice(0, FORK + 1)
		_east.append_array(EAST)
	return _east

static func length(k := 0) -> float:
	if _len[k] == 0.0:
		var l := line(k)
		for i in l.size() - 1:
			_len[k] += l[i].distance_to(l[i + 1])
	return _len[k]

## How far along both lines the branch begins.
static func fork() -> float:
	return locate(EAST[0])[0]

## A spot on the line, measured from the south end.
static func at(d: float, k := 0) -> Vector2:
	var way := line(k)
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if d <= l:
			return way[i].lerp(way[i + 1], maxf(0.0, d) / l)
		d -= l
	return way[-1]

## [metres along the line, distance from it]
static func locate(p: Vector2, k := 0) -> Array:
	var way := line(k)
	var best := [0.0, INF]
	var done := 0.0
	for i in way.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1])
		if c.distance_to(p) < best[1]:
			best = [done + c.distance_to(way[i]), c.distance_to(p)]
		done += way[i].distance_to(way[i + 1])
	return best

static var _gate := Vector2.INF

## Where the line leaves the dyke road through the flood wall and goes onto its bridge.
static func river_gate(g: RoadGraph) -> Vector2:
	_gate = LINE[-2] + Vector2(0, -13)
	for n in g.nodes.size():
		if g.nodes[n].distance_to(LINE[-2]) > 6.0:
			continue
		for ei in g.node_edges[n]:
			var e := g.edges[ei]
			if not e.rail and absf(e.dir.x) > 0.3: # the wall runs along the back of the pavement
				_gate = Vector2(LINE[-2].x, g.nodes[n].y - (e.half + RoadGraph.WALK[e.type] + 0.5) / absf(e.dir.x))
	return _gate

## How high the rails are: on the ground, then level across the river.
static func height(p: Vector2) -> float:
	return Terrain.h(_gate) * clampf((p.y - DOWN) / (CREST - DOWN), 0.0, 1.0) if p.y < _gate.y else Terrain.h(p)

## The same `d` metres along a line, which may be up on the viaduct.
static func level(d: float, k: int) -> float:
	var p := at(d, k)
	return maxf(Terrain.h(p), deck(p, d - fork())) if k == 1 and d > fork() else height(p)

## The branch's own height at p, `s` metres from where it begins; 0 on the ground.
static func deck(p: Vector2, s: float) -> float:
	return minf(clampf((s - FOOT) * RISE, 0.0, TOP), TOP * clampf((LAND - p.x) / (LAND - DROP_AT), 0.0, 1.0))

## Whether p is on the far part of the branch, where streets cross it.
static func far_side(p: Vector2, margin := 0.5) -> bool:
	return p.x > LAND and absf(p.y - EAST[-1].y) < margin

## The same for the line north of the river.
static func north_side(p: Vector2, margin := 0.5) -> bool:
	return p.y < DOWN and absf(p.x - LINE[-1].x) < margin

## Metres from any track, the viaduct's too.
static func near_any(p: Vector2) -> float:
	return minf(locate(p)[1], locate(p, 1)[1])

## Metres from the track on the ground that streets cross.
static func near_track(p: Vector2) -> float:
	return minf(locate(p)[1], Geometry2D.get_closest_point_to_segment(p, Vector2(LAND, EAST[-1].y), EAST[-1]).distance_to(p))

func setup(g: RoadGraph) -> void:
	river_gate(g)
	for n in g.nodes.size():
		var rail := false
		for ei in g.node_edges[n]:
			rail = rail or g.edges[ei].rail
		var north := north_side(g.nodes[n])
		if not rail and not north and not far_side(g.nodes[n]):
			continue
		var c := Crossing.new()
		c.node = n
		c.at = g.nodes[n]
		c.way = 0 if rail or north else 1
		c.d = locate(c.at, c.way)[0]
		var t := (at(c.d + 6.0, c.way) - at(c.d - 6.0, c.way)).normalized()
		for ei in g.node_edges[n]:
			var e := g.edges[ei]
			if not e.rail:
				_barrier(c, e, t, g.node_trim[n])
		crossings.append(c)
	_bar_line()

## Gates across the track where riders could get onto a bridge: up only for a train.
func _bar_line() -> void:
	var last: Crossing = null
	var first: Crossing = null
	for c in crossings:
		if c.way == 0 and not north_side(c.at) and (last == null or c.d > last.d):
			last = c
		if c.way == 1 and (first == null or c.d < first.d):
			first = c
	if last != null:
		_rail_gate(last, Vector3(_gate.x - 3.4, height(_gate), _gate.y), 0.0)
	if first != null:
		_rail_gate(first, Vector3(LAND + 1.0, 0, EAST[-1].y + 3.4), PI / 2)

func _rail_gate(last: Crossing, foot: Vector3, turn: float) -> void:
	var root := Node3D.new()
	root.position = foot
	root.rotation.y = turn
	add_child(root)
	var k := MeshKit.new()
	k.box(Vector3(0, 0.6, 0), Vector3(0.32, 1.2, 0.32), Color("d9d6cc"))
	k.box(Vector3(6.8, 0.6, 0), Vector3(0.24, 1.2, 0.24), Color("d9d6cc"))
	_part(root, k.build(), Models.prop_material())
	k = MeshKit.new()
	for i in 8:
		k.box(Vector3((i + 0.5) * 0.85, 0, 0), Vector3(0.85, 0.16, 0.1), Color("d8342b") if i % 2 else Color("f3f1ea"))
	last.gate = Node3D.new()
	last.gate.position.y = 1.1
	root.add_child(last.gate)
	_part(last.gate, k.build(), Models.prop_material())
	_pose(last)

## A half barrier over the lane that leads to the track, far enough back that
## even on a slanting road no end of it reaches the train.
func _barrier(c: Crossing, e: RoadGraph.Edge, t: Vector2, trim: float) -> void:
	var away := e.dir if e.a == c.node else -e.dir
	var lane := -e.right if e.a == c.node else e.right # right-hand side when riding to the track
	var s := maxf(0.3, absf(away.cross(t)))
	var g := maxf(trim + 0.4, (3.0 + e.half * absf(away.dot(t))) / s)
	gate_dist[Vector2i(c.node, e.id)] = g
	var post := c.at + away * g + lane * (e.half + 0.4)
	var tip := c.at + away * g + lane * 0.3
	var l := post.distance_to(tip)
	var root := Node3D.new()
	root.position = Vector3(post.x, Terrain.h(post), post.y)
	root.basis = Basis(Vector3(-lane.x, 0, -lane.y), Vector3.UP, Vector3(-lane.x, 0, -lane.y).cross(Vector3.UP))
	add_child(root) # local +X points over the lane, +Z along the road
	var k := MeshKit.new()
	k.box(Vector3(0, 0.6, 0), Vector3(0.32, 1.2, 0.32), Color("d9d6cc"))
	k.box(Vector3(-0.35, 1.5, 0), Vector3(0.1, 3.0, 0.1), Color("e6e3da"))
	for r in [-0.7, 0.7]:
		k.box(Vector3(-0.35, 2.85, 0), Vector3(1.1, 0.16, 0.05), Color("d8342b"), MeshKit.PLAIN, Basis(Vector3.BACK, r))
	k.box(Vector3(-0.35, 2.15, 0), Vector3(0.75, 0.3, 0.12), Color("26272c"))
	_part(root, k.build(), Models.prop_material())
	k = MeshKit.new()
	var n := maxi(2, roundi(l / 0.8))
	for i in n:
		k.box(Vector3((i + 0.5) * l / n, 0, 0), Vector3(l / n, 0.14, 0.09), Color("d8342b") if i % 2 else Color("f3f1ea"))
	k.box(Vector3(-0.35, 0, 0), Vector3(0.5, 0.3, 0.26), Color("5b5d64"))
	var pivot := Node3D.new()
	pivot.position.y = 1.05
	root.add_child(pivot)
	_part(pivot, k.build(), Models.prop_material())
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("ff3a26")
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.24, 0.2, 0.2)
	var arm := [pivot, post, tip]
	for x in [-0.55, -0.15]:
		var lamp := _part(root, bulb, red)
		lamp.position = Vector3(x, 2.15, 0)
		lamp.visible = false
		arm.append(lamp)
	c.arms.append(arm)
	_pose(c)

func _part(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.visibility_range_end = 260.0
	parent.add_child(m)
	return m

func _pose(c: Crossing) -> void:
	if c.gate:
		c.gate.rotation.z = c.drop * 1.45
	for a in c.arms:
		a[0].rotation.z = (1.0 - c.drop) * 1.4
		a[0].scale.x = lerpf(0.6, 1.0, c.drop) # telescopes, so it stays clear of the wires

func reset() -> void:
	for r in runs:
		_drop_run(r)
	runs.clear()
	closed.clear()
	for c in crossings:
		c.closed = false
		c.drop = 0.0
		_pose(c)

func _drop_run(r: Run) -> void:
	for m in r.cars:
		m.queue_free()

func _start(row: Array) -> Run:
	var r := Run.new()
	r.row = row
	var kind: Dictionary = KINDS[row[2]]
	r.speed = kind.speed
	r.span = (kind.cars.size() - 1) * GAP
	for id in kind.cars:
		var m := MeshInstance3D.new()
		m.mesh = Models.get_mesh(id)
		m.material_override = Models.prop_material()
		add_child(m)
		r.cars.append(m)
	var beam := SpotLight3D.new()
	beam.position = Vector3(0, 3.0, -6.0)
	beam.rotation.x = -0.12
	beam.spot_range = 45.0
	beam.spot_angle = 24.0
	beam.light_color = Color("ffeec2")
	r.cars[0].add_child(beam)
	return r

## Where a train is depends only on the clock, so it always keeps its timetable.
static func head_of(row: Array, minute: float) -> float:
	return (minute - row[0]) / GS.MIN_PER_SEC * KINDS[row[2]].speed

func step(dt: float, minute: float, player: Vector2) -> void:
	var here := [locate(player), locate(player, 1)]
	for row in TIMETABLE:
		var head := head_of(row, minute)
		var run: Run = null
		for r in runs:
			if r.row == row:
				run = r
		var cars: int = KINDS[row[2]].cars.size()
		if head < 0.0 or head > length(row[4]) + cars * GAP:
			if run:
				_drop_run(run)
				runs.erase(run)
			continue
		if run == null:
			run = _start(row)
			runs.append(run)
		var before := run.head
		run.head = head
		_place(run)
		var spot: Array = here[row[4]]
		var there: float = spot[0] if row[1] else length(row[4]) - spot[0]
		var gap := there - head
		if spot[1] < 5.0 and level(spot[0], row[4]) < Terrain.h(player) + 2.0 and gap > 0.0 and gap < run.speed * WARN and not run.warned:
			run.warned = true
			Sfx.play("train", 0.0)
			GS.toast.emit("Train coming! Get off the tracks", GS.BAD)
		elif int(before / 110.0) != int(head / 110.0) and _spot(run, head).distance_to(player) < 130.0:
			Sfx.play("train", -5.0)
		if run.warned and gap < -run.span:
			run.warned = false
	_gates(dt, player)

func _spot(r: Run, d: float) -> Vector2:
	return at(d if r.row[1] else length(r.row[4]) - d, r.row[4])

func _up(r: Run, d: float) -> float:
	return level(d if r.row[1] else length(r.row[4]) - d, r.row[4])

func _place(r: Run) -> void:
	for i in r.cars.size():
		var d := r.head - i * GAP
		var a := _spot(r, d + 4.0)
		var b := _spot(r, d - 4.0)
		var m := r.cars[i]
		m.visible = d > 4.0 and d < length(r.row[4]) - 4.0
		var up := Vector2(_up(r, d + 4.0), _up(r, d - 4.0))
		m.position = Vector3((a.x + b.x) * 0.5, (up.x + up.y) * 0.5, (a.y + b.y) * 0.5)
		if a.distance_squared_to(b) > 0.1:
			var turned := PI if i > 0 and i == r.cars.size() - 1 and r.row[2] == "commuter" else 0.0
			m.rotation = Vector3(atan2(up.x - up.y, a.distance_to(b)) * (1.0 if turned == 0.0 else -1.0), atan2(-(a - b).x, -(a - b).y) + turned, 0)

func _gates(dt: float, player: Vector2) -> void:
	var nearest := INF
	for c in crossings:
		var shut := false
		for r in runs:
			if c.d > fork() and r.row[4] != c.way: # it turns off before it gets there
				continue
			var ahead := (c.d if r.row[1] else length(r.row[4]) - c.d) - r.head
			if ahead < r.speed * WARN and ahead > -r.span - 10.0:
				shut = true
		c.closed = shut
		if shut:
			closed[c.node] = true
			nearest = minf(nearest, c.at.distance_to(player))
		else:
			closed.erase(c.node)
		var to := 1.0 if shut else 0.0
		if c.drop != to:
			c.drop = move_toward(c.drop, to, dt / 2.2)
			_pose(c)
		var blink := int(Time.get_ticks_msec() / 400.0) % 2
		for a in c.arms:
			a[3].visible = shut and blink == 0
			a[4].visible = shut and blink == 1
	_ding -= dt
	if nearest < 60.0 and _ding <= 0.0:
		_ding = 0.55
		Sfx.play("ding", -6.0 - nearest * 0.2)

## Pushes a circle off any lowered arm: [new position, normal or zero].
func block(p: Vector2, r: float) -> Array:
	for c in crossings:
		if c.drop < 0.6 or c.at.distance_squared_to(p) > 900.0:
			continue
		for a in c.arms:
			var q := Geometry2D.get_closest_point_to_segment(p, a[1], a[2])
			var d := p.distance_to(q)
			if d < r + 0.08 and d > 0.001:
				return [q + (p - q) / d * (r + 0.08), (p - q) / d]
	return [p, Vector2.ZERO]

func hits(p: Vector2) -> bool:
	return touches(p, 1.55)

func touches(p: Vector2, reach: float) -> bool:
	for r in runs:
		for i in r.cars.size():
			var d := r.head - i * GAP
			if d < 4.0 or d > length(r.row[4]) - 4.0:
				continue
			if Geometry2D.get_closest_point_to_segment(p, _spot(r, d + 5.8), _spot(r, d - 5.8)).distance_to(p) < reach and _up(r, d) < Terrain.h(p) + 2.5: # not those overhead
				return true
	return false
