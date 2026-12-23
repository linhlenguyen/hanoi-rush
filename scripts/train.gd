class_name Train extends Node3D
## The railway through Phố Đường Tàu: a daily timetable of passenger, commuter
## and freight trains both ways, and barriers wherever a road crosses the line.

const LINE: PackedVector2Array = [Vector2(-105, 690), Vector2(-106, 560), Vector2(-106, 322), Vector2(-106, 155), Vector2(-105, -4), Vector2(-105, -47), Vector2(-98, -150), Vector2(-95, -253), Vector2(-92, -303), Vector2(-88, -363), Vector2(-84, -429), Vector2(-82, -491), Vector2(-82, -820)]
const GAP := 13.2                 ## from one car to the next
const KINDS := {
	"express": {"speed": 16.0, "cars": ["loco", "train", "train", "train", "train", "train", "train"]},
	"commuter": {"speed": 14.0, "cars": ["railcar", "railcar_mid", "railcar_mid", "railcar"]},
	"freight": {"speed": 11.0, "cars": ["loco_green", "wagon_box", "wagon_box", "wagon_tank", "wagon_tank", "wagon_hopper", "wagon_hopper", "wagon_box", "wagon_box"]},
}
## [minute it enters the line, northbound?, kind, name]. It is a single track:
## leave room for a train to clear the line before one comes the other way.
const TIMETABLE := [
	[440, true, "express", "SE2"], [500, true, "commuter", "HP1"], [620, false, "freight", "HH3"],
	[690, false, "commuter", "HP2"], [810, true, "freight", "HH4"], [880, true, "express", "SE4"],
	[985, false, "express", "SE1"], [1040, false, "commuter", "HP4"], [1160, true, "express", "SE6"],
	[1230, true, "freight", "HH6"], [1385, false, "express", "SE3"], [1495, true, "freight", "HH8"], [1650, false, "freight", "HH5"],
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
	var closed := false
	var drop := 0.0               ## 0 arms up, 1 down
	var arms: Array = []          ## [pivot, post, tip, lamp, lamp]

var runs: Array[Run] = []
var crossings: Array[Crossing] = []
var closed := {}                  ## junction -> true while its barriers are shut
var gate_dist := {}               ## (junction, road) -> metres from junction to barrier
var _ding := 0.0
static var _len := 0.0

static func length() -> float:
	if _len == 0.0:
		for i in LINE.size() - 1:
			_len += LINE[i].distance_to(LINE[i + 1])
	return _len

## A spot on the line, measured from the south end.
static func at(d: float) -> Vector2:
	for i in LINE.size() - 1:
		var l := LINE[i].distance_to(LINE[i + 1])
		if d <= l:
			return LINE[i].lerp(LINE[i + 1], maxf(0.0, d) / l)
		d -= l
	return LINE[-1]

## [metres along the line, distance from it]
static func locate(p: Vector2) -> Array:
	var best := [0.0, INF]
	var done := 0.0
	for i in LINE.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, LINE[i], LINE[i + 1])
		if c.distance_to(p) < best[1]:
			best = [done + c.distance_to(LINE[i]), c.distance_to(p)]
		done += LINE[i].distance_to(LINE[i + 1])
	return best

static func near_track(p: Vector2) -> float:
	return locate(p)[1]

func setup(g: RoadGraph) -> void:
	for n in g.nodes.size():
		var rail := false
		for ei in g.node_edges[n]:
			rail = rail or g.edges[ei].rail
		if not rail:
			continue
		var c := Crossing.new()
		c.node = n
		c.at = g.nodes[n]
		c.d = locate(c.at)[0]
		var t := (at(c.d + 6.0) - at(c.d - 6.0)).normalized()
		for ei in g.node_edges[n]:
			var e := g.edges[ei]
			if not e.rail:
				_barrier(c, e, t, g.node_trim[n])
		crossings.append(c)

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
	root.position = Vector3(post.x, 0, post.y)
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
	var here := locate(player)
	for row in TIMETABLE:
		var head := head_of(row, minute)
		var run: Run = null
		for r in runs:
			if r.row == row:
				run = r
		var cars: int = KINDS[row[2]].cars.size()
		if head < 0.0 or head > length() + cars * GAP:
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
		var there: float = here[0] if row[1] else length() - here[0]
		var gap := there - head
		if here[1] < 5.0 and gap > 0.0 and gap < run.speed * WARN and not run.warned:
			run.warned = true
			Sfx.play("train", 0.0)
			GS.toast.emit("Train coming! Get off the tracks", GS.BAD)
		elif int(before / 110.0) != int(head / 110.0) and _spot(run, head).distance_to(player) < 130.0:
			Sfx.play("train", -5.0)
		if run.warned and gap < -run.span:
			run.warned = false
	_gates(dt, player)

func _spot(r: Run, d: float) -> Vector2:
	return at(d if r.row[1] else length() - d)

func _place(r: Run) -> void:
	for i in r.cars.size():
		var d := r.head - i * GAP
		var a := _spot(r, d + 4.0)
		var b := _spot(r, d - 4.0)
		var m := r.cars[i]
		m.visible = d > 4.0 and d < length() - 4.0
		m.position = Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
		if a.distance_squared_to(b) > 0.1:
			var turned := PI if i > 0 and i == r.cars.size() - 1 and r.row[2] == "commuter" else 0.0
			m.rotation.y = atan2(-(a - b).x, -(a - b).y) + turned

func _gates(dt: float, player: Vector2) -> void:
	var nearest := INF
	for c in crossings:
		var shut := false
		for r in runs:
			var ahead := (c.d if r.row[1] else length() - c.d) - r.head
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
			if d < 4.0 or d > length() - 4.0:
				continue
			if Geometry2D.get_closest_point_to_segment(p, _spot(r, d + 5.8), _spot(r, d - 5.8)).distance_to(p) < reach:
				return true
	return false

## The next few departures, for the planner.
static func upcoming(minute: float, n: int) -> Array:
	var out := []
	for row in TIMETABLE:
		if row[0] > minute and out.size() < n:
			out.append(row)
	return out
