class_name Forecourt extends Node3D
## Petrol stations at work. Bikes and cars out of the ordinary traffic turn in,
## wait at a pump while an attendant fills them up, then ride back out.
## Two rows: bikes beside the pumps, and an outer row for a car or two more bikes.
## Places on the lot are (u, z): u along the kerb the way the traffic goes, z towards the road.

const TURN_IN := {"bike": 0.3, "car": 0.22}   ## share of passing vehicles that stop when there is room
const FILL := {"bike": [9.0, 16.0], "car": [15.0, 26.0]}   ## seconds at the pump
const ROW := [1.2, 2.95]           ## z of the two rows
const SLOT := 1.2                  ## u of the front bike in a row; the second waits at -SLOT
const GATE := Vector2(5.9, 5.5)    ## where they cross the pavement, going out (and mirrored, coming in)

class Visit:
	var a: Traffic.Agent
	var row: int
	var u: float
	var path: Curve2D
	var d := 0.0
	var state := 0                  ## 0 coming in, 1 at the pump, 2 going out
	var left := 0.0
	var fed_up := 0.0               ## seconds spent held up

class Station:
	var c: Vector2
	var f: Vector2
	var out: Vector2
	var edge: RoadGraph.Edge
	var kerb: float
	var ahead: float                ## how far the road goes on past the pumps
	var bikes := true               ## whether they can get in and out without hitting anything
	var cars := true
	var awake := false
	var visits: Array[Visit] = []

	func at(u: float, z: float) -> Vector2:
		return c + f * u + out * z

var stations: Array[Station] = []
var served := 0                    ## came in from the traffic and left again, for tests
var _traffic: Traffic
var _fills := -1
var _hoses: MultiMesh
var rng := RandomNumberGenerator.new()

func setup(city: CityBuilder, graph: RoadGraph, traffic: Traffic) -> void:
	rng.seed = 95
	_traffic = traffic
	for p in city.pois:
		if p.kind != "fuel":
			continue
		var s := Station.new()
		s.edge = graph.edges[p.edge]
		s.out = p.out
		s.f = Vector2(-s.out.y, s.out.x)
		s.kerb = 4.5 + RoadGraph.WALK[s.edge.type]
		s.c = s.edge.at(p.s, (s.edge.half + s.kerb) * p.side)
		var on := s.f.dot(s.edge.dir) > 0.0
		s.ahead = clampf((s.edge.length - p.s - graph.node_trim[s.edge.b] if on else p.s - graph.node_trim[s.edge.a]) - 1.0, 7.5, 11.0)
		s.bikes = _clear(city, s, [[0, SLOT], [0, -SLOT], [1, SLOT], [1, -SLOT]], 0.36)
		s.cars = _clear(city, s, [[1, 0.0]], 0.8)
		stations.append(s)
	_hoses = MultiMesh.new()
	_hoses.transform_format = MultiMesh.TRANSFORM_3D
	_hoses.use_colors = Models.plain_colours()
	_hoses.use_custom_data = true
	_hoses.mesh = Models.get_mesh("cube")
	_hoses.instance_count = 32
	Models.whiten(_hoses)
	_hoses.visible_instance_count = 0
	_hoses.custom_aabb = AABB(Vector3(-1200, -5, -1200), Vector3(2400, 30, 2400))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _hoses
	mi.material_override = Models.prop_material()
	add_child(mi)

func _clear(city: CityBuilder, s: Station, spots: Array, r: float) -> bool:
	for spot in spots:
		for k in [way_in(s, s.at(-13.0, s.kerb + 2.5), s.f, spot[1], spot[0]), way_out(s, spot[1], spot[0])]:
			for p in k.get_baked_points():
				if city.solid.push_out(p, r)[1] != Vector2.ZERO:
					return false
	return true

func way_in(s: Station, from: Vector2, dir: Vector2, u: float, row: int) -> Curve2D:
	var k := Curve2D.new()
	k.bake_interval = 0.3
	k.add_point(from, Vector2.ZERO, dir * 3.0)
	var slant := (s.f * 0.75 - s.out * 0.66) * 1.6
	k.add_point(s.at(-GATE.x, GATE.y), -slant, slant)
	if u > 0.0: # in line before drawing level with anyone in the other row
		k.add_point(s.at(-2.0, ROW[row]), -s.f * 1.4, s.f)
		k.add_point(s.at(u, ROW[row]), -s.f, Vector2.ZERO)
	else:
		k.add_point(s.at(u, ROW[row]), -s.f * 2.0, Vector2.ZERO)
	return k

func way_out(s: Station, u: float, row: int) -> Curve2D:
	var k := Curve2D.new()
	k.bake_interval = 0.3
	if u < 0.0:
		k.add_point(s.at(u, ROW[row]), Vector2.ZERO, s.f)
		k.add_point(s.at(2.0, ROW[row]), -s.f, s.f * 1.4)
	else:
		k.add_point(s.at(u, ROW[row]), Vector2.ZERO, s.f * 2.0)
	var slant := (s.f * 0.75 + s.out * 0.66) * 1.4
	k.add_point(s.at(GATE.x, GATE.y), -slant, slant)
	k.add_point(s.at(s.ahead, s.kerb + 1.4), -s.f * 1.5, Vector2.ZERO)
	return k

func step(dt: float) -> void:
	var fresh := _fills != _traffic.fills
	_fills = _traffic.fills
	var hoses := 0
	for s in stations:
		if fresh:
			s.visits.clear()
			s.awake = false
		var far := s.c.distance_to(_traffic.player_pos)
		if far > 118.0:
			s.awake = false
		elif not s.awake and far < 105.0:
			s.awake = true
			_seed(s)
		if s.visits.is_empty() and not s.awake:
			continue
		for i in range(s.visits.size() - 1, -1, -1):
			var v := s.visits[i]
			if v.a.hunted or v.a not in _traffic.agents: # after the rider, or gone from the map
				v.a.visiting = false
				s.visits.remove_at(i)
			elif not _go(s, v, dt):
				s.visits.remove_at(i)
		if s.awake:
			_invite(s)
		hoses = _hose(s, hoses)
	_hoses.visible_instance_count = hoses

## Already at the pumps when the rider first comes near.
func _seed(s: Station) -> void:
	var car := s.cars and rng.randf() < 0.45
	for spot in [[0, SLOT], [0, -SLOT], [1, SLOT], [1, -SLOT]]:
		if spot[0] == 1 and car and spot[1] < 0.0:
			break
		if not (car and spot[0] == 1) and (not s.bikes or rng.randf() < 0.35):
			continue
		var kind := Traffic.BIKE
		if spot[0] == 1 and car:
			kind = Traffic.TAXI if rng.randf() < 0.3 else Traffic.CAR
		elif rng.randf() < 0.15:
			kind = Traffic.BIKE_LOAD
		var u: float = 0.0 if Traffic.LIGHT[kind] == false else spot[1]
		var a := _traffic.make(kind)
		a.edge = s.edge
		a.pos = s.at(u, ROW[spot[0]])
		a.dir = s.f
		a.visiting = true
		_traffic.agents.append(a)
		var v := Visit.new()
		v.a = a
		v.row = spot[0]
		v.u = u
		v.state = 1
		v.left = rng.randf_range(3.0, 14.0)
		s.visits.append(v)

## Where a vehicle could go: [row, u], or [] when the place is full.
func _room(s: Station, light: bool) -> Array:
	var rows := [[], []]
	for v in s.visits:
		if v.state == 0:
			return [] # one at a time through the gate
		rows[v.row].append(v)
	if not light:
		return [1, 0.0] if rows[1].is_empty() else []
	for r in 2:
		if rows[r].is_empty():
			return [r, SLOT]
		if rows[r].size() == 1 and Traffic.LIGHT[rows[r][0].a.kind] and rows[r][0].u > 0.0 and rows[r][0].state == 1:
			return [r, -SLOT]
	return []

func _invite(s: Station) -> void:
	for a in _traffic.agents:
		if a.edge != s.edge or a.asked == s or a.visiting or a.hunted or a.turning or a.ghost > 0.0 or a.kind > Traffic.TAXI or a.dir.dot(s.f) < 0.8:
			continue
		var r := a.pos - s.c
		var u := r.dot(s.f)
		if u < -26.0 or u > -10.5 or r.dot(s.out) > s.kerb + 6.0:
			continue
		var light: bool = Traffic.LIGHT[a.kind]
		var to := _room(s, light)
		if to.is_empty() or not (s.bikes if light else s.cars):
			continue
		a.asked = s
		if rng.randf() > TURN_IN["bike" if light else "car"]:
			continue
		var v := Visit.new()
		v.a = a
		v.row = to[0]
		v.u = to[1]
		v.path = way_in(s, a.pos, a.dir, v.u, v.row)
		a.visiting = true
		a.held = false
		a.stuck = 0.0
		s.visits.append(v)
		return

## Returns false when it is back in the traffic.
func _go(s: Station, v: Visit, dt: float) -> bool:
	var a := v.a
	a.ghost = maxf(0.0, a.ghost - dt)
	a.stuck = 0.0
	if v.state == 1:
		a.speed = 0.0
		a.sway = 0.0
		v.left -= dt
		if v.left <= 0.0 and _may_leave(s, v):
			v.state = 2
			v.d = 0.0
			v.path = way_out(s, v.u, v.row)
		return true
	var long := v.path.get_baked_length()
	var light: bool = Traffic.LIGHT[a.kind]
	var want := 4.6 if light else 3.8
	if v.state == 0:
		want = minf(want, sqrt(2.0 * 1.8 * maxf(0.0, long - v.d)) + 0.15)
	if _in_the_way(a, v.fed_up > 4.0):
		want = 0.0
		v.fed_up += dt
	elif a.speed > 1.0:
		v.fed_up = 0.0
	a.speed = move_toward(a.speed, want, (10.0 if want < a.speed else 2.6) * dt)
	v.d = minf(long, v.d + a.speed * dt)
	a.pos = v.path.sample_baked(v.d)
	var reach := 0.5 if light else 1.1
	var way := v.path.sample_baked(minf(long, v.d + reach)) - v.path.sample_baked(maxf(0.0, v.d - reach))
	if way.length_squared() > 0.01:
		var was := a.dir
		a.dir = a.dir.slerp(way.normalized(), 1.0 - exp(-9.0 * dt)).normalized()
		a.sway = lerpf(a.sway, clampf(was.angle_to(a.dir) / maxf(dt, 0.001) * a.speed * 0.06, -0.35, 0.35), 0.15) if light else 0.0
	if v.d < long - 0.02:
		return true
	if v.state == 0:
		var t: Array = FILL["bike" if light else "car"]
		v.state = 1
		v.left = rng.randf_range(t[0], t[1])
		return true
	a.visiting = false
	_traffic.rejoin(a, a.pos, a.dir)
	served += 1
	return false

## Nobody pulls out past the one in front, or while someone else is.
func _may_leave(s: Station, v: Visit) -> bool:
	for w in s.visits:
		if w != v and (w.state == 2 or (w.row == v.row and w.u > v.u)):
			return false
	return true

func _in_the_way(a: Traffic.Agent, impatient: bool) -> bool:
	var hl: float = Traffic.HALF_LEN[a.kind]
	var hw: float = Traffic.HALF_WID[a.kind]
	var side := a.dir.orthogonal()
	var r := _traffic.player_pos - a.pos
	if r.dot(a.dir) > 0.0 and r.dot(a.dir) < hl + 1.8 and absf(r.dot(side)) < hw + 0.6:
		return true
	if impatient:
		return false
	for b in _traffic.agents:
		if b == a or b.visiting or b.ghost > 0.0 or b.hunted:
			continue
		r = b.pos - a.pos
		if r.length_squared() < 60.0:
			var along := r.dot(a.dir)
			if along > 0.0 and along < hl + Traffic.HALF_LEN[b.kind] + 0.6 and absf(r.dot(side)) < hw + Traffic.HALF_WID[b.kind] + 0.3:
				return true
	return false

## A sagging hose from the pump to whoever is being filled up.
func _hose(s: Station, n: int) -> int:
	var inner := s.visits.any(func(v): return v.row == 0)
	for v in s.visits:
		if v.state != 1 or v.left < 1.0 or n + 2 > _hoses.instance_count or (v.row == 1 and (inner or Traffic.LIGHT[v.a.kind])):
			continue
		var hand := 1.0 if v.u > 0.0 else -1.0
		var p := s.at(1.95 * hand, 0.25)
		var q := s.at(v.u - 0.35, ROW[0] - 0.12) if v.row == 0 else s.at(-1.3, ROW[1] - 0.86)
		var a := Vector3(p.x, 1.35 + Terrain.h(p), p.y)
		var b := Vector3(q.x, 0.82 + Terrain.h(q), q.y)
		var mid := (a + b) * 0.5 - Vector3(0, 0.55, 0)
		for l in [[a, mid], [mid, b]]:
			var d: Vector3 = l[1] - l[0]
			_hoses.set_instance_transform(n, Transform3D(Basis.looking_at(d.normalized()).scaled_local(Vector3(0.07, 0.07, d.length())), (l[0] + l[1]) * 0.5))
			_hoses.set_instance_custom_data(n, Color(0.09, 0.09, 0.1, 0.0))
			n += 1
	return n
