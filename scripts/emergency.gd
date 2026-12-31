class_name Emergency extends Node3D
## Ambulances, fire engines and police cars on call. They cross the city with lights and siren and keep to
## no rule: past the queue on the wrong side, over the pavement, through a red light. Everybody else
## pulls over to the kerb and stands until they are by, and the junctions ahead of them are kept free.

const FIRST := [45.0, 110.0]       ## seconds of riding before the first of the day
const GAP := [110.0, 240.0]        ## and between two of them
const START := [110.0, 230.0]      ## metres from you where one sets out, and where it is lost to sight again
const MIX := ["ambulance", "ambulance", "ambulance", "fire", "police", "police"]
const SPEED := {"ambulance": 14.5, "fire": 12.5, "police": 16.0}
const PITCH := {"ambulance": 0.86, "fire": 0.66, "police": 1.0}
const LAMPS := {"ambulance": Vector3(0.45, 2.46, -0.9), "fire": Vector3(0.6, 2.72, -2.35), "police": Vector3(0.32, 1.62, 0.1)}
const YIELD := 48.0                ## metres ahead of one at which the others begin to pull over
const STAND := 24.0                ## and stand still
const CLEAR := 40.0                ## from how far off a junction is kept free
const PAST := 7.0                  ## metres behind it before they go on
const PAVE := 1.7                  ## metres of the pavement it uses
const CROSS := ["Tránh đường! Có cấp cứu!", "Dẹp vào lề đi!", "Cho xe ưu tiên qua!"]

static var enabled := true         ## the play-tests ride alone

class Unit extends Convoy.Car:
	var want_lat := 1.8
	var free := 20.0              ## metres ahead of it that are clear
	var yaw := 0.0
	var jam := 0.0                ## seconds it has got nowhere
	var rev := 0.0                ## seconds left of backing out
	var tries := 0                ## how often it has had to, here
	var mark := 0.0               ## the furthest it has got
	var shun := INF               ## the line it was wedged on

var game: Node
var graph: RoadGraph
var unit: Unit = null
var way := PackedVector2Array()    ## its way, a point every metre, corners rounded off
var way_e := PackedInt32Array()    ## and the road each of them is on
var stops := {}                    ## junction on it -> [metres along, the road it is reached by]
var roads := {}                    ## road on it -> [metres along at its a, 1 or -1 as it is ridden from a or from b]
var s := 0.0
var runs := 0                      ## for the tests
var _next := 0.0
var _think := 0
var _said := 0.0
var _siren := 0.0
var _held := false                 ## it is keeping junctions free
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	rng.randomize()
	new_day()

func new_day() -> void:
	clear()
	_next = rng.randf_range(FIRST[0], FIRST[1])

func on() -> bool:
	return unit != null

func clear() -> void:
	for c in get_children():
		c.queue_free()
	unit = null
	roads = {}
	stops = {}
	if game != null:
		game.traffic.urgent = null
		if _held:
			game.traffic.holds = {}
	_held = false

func step(dt: float) -> void:
	_said = maxf(0.0, _said - dt)
	if unit != null:
		_run(dt)
		return
	_next -= dt
	if enabled and _next <= 0.0:
		_next = 6.0
		if game.convoy.state == Convoy.NONE and not game.intrigue.on() and plan():
			_next = rng.randf_range(GAP[0], GAP[1])

## Whether somebody standing at p has pulled over for one.
func holds_up(p: Vector2) -> bool:
	return unit != null and unit.pos.distance_to(p) < YIELD + 10.0

# ------------------------------------------------------------- the way
func _fits(e: RoadGraph.Edge) -> bool:
	return e.type != CityData.ALLEY and not e.deck and not e.rail and not e.shut and e.dug == 0 and e.length > 8.0

## From somewhere out of sight, past you, and out of sight again; an ambulance towards a hospital.
func plan(what := "") -> bool:
	var me: Vector2 = game.player.pos
	var shy := {}
	for c in game.train.crossings:
		shy[c.node] = true
	for n in graph.rings:
		shy[n] = true
	for e in graph.edges: # where riders come down a flyover or a bridge, straight into its side
		if e.deck:
			shy[e.a] = true
			shy[e.b] = true
	var hub := -1
	for n in graph.nodes.size():
		if not shy.has(n) and Array(graph.node_edges[n]).any(func(i): return _fits(graph.edges[i])) and (hub < 0 or graph.nodes[n].distance_to(me) < graph.nodes[hub].distance_to(me)):
			hub = n
	if hub < 0 or graph.nodes[hub].distance_to(me) > 90.0:
		return false
	if what == "":
		what = MIX[rng.randi() % MIX.size()]
	var via := _reach(hub, shy)
	var ends := via.keys().filter(func(n): return graph.nodes[n].distance_to(me) > START[0] and graph.nodes[n].distance_to(me) < START[1])
	var ward := _hospital(graph.nodes[hub])
	var best := []
	var least := INF
	for i in 60:
		if ends.size() < 2:
			break
		var a := _back(ends[rng.randi() % ends.size()], via)
		var b := _back(ends[rng.randi() % ends.size()], via)
		if a.is_empty() or b.is_empty() or a[-1][1] == b[-1][1]: # out by the road it came in by
			continue
		var seen := {}
		for q in a:
			seen[q[0]] = true
		if b.any(func(q): return seen.has(q[0])):
			continue
		var cost := rng.randf() * 60.0 + _dir(hub, a[-1][1]).dot(_dir(hub, b[-1][1])) * 60.0
		if what == "ambulance":
			cost += graph.nodes[b[0][0]].distance_to(ward) * 0.4
		if cost < least:
			least = cost
			best = [a, b]
	if best.is_empty():
		return false
	var ns := []
	var es := []
	for q in best[0]:
		ns.append(q[0])
		es.append(q[1])
	ns.append(hub)
	for i in range(best[1].size() - 1, -1, -1):
		es.append(best[1][i][1])
		ns.append(best[1][i][0])
	take(ns, es, what)
	return true

func _dir(n: int, i: int) -> Vector2:
	return (graph.nodes[graph.edges[i].other(n)] - graph.nodes[n]).normalized()

func _hospital(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for e in graph.edges:
		if e.clinic and (best == Vector2.INF or e.pa.distance_to(p) < best.distance_to(p)):
			best = e.pa
	return best if best != Vector2.INF else p

## Every junction it can get to from this one within a few streets -> [the one before, the road between, metres].
func _reach(from: int, shy: Dictionary) -> Dictionary:
	var out := {from: [-1, -1, 0.0]}
	var open := [from]
	while not open.is_empty():
		var k := 0
		for i in open.size():
			if out[open[i]][2] < out[open[k]][2]:
				k = i
		var n: int = open.pop_at(k)
		for i in graph.node_edges[n]:
			var e := graph.edges[i]
			var m := e.other(n)
			var far: float = out[n][2] + e.length
			if not _fits(e) or shy.has(m) or far > 420.0 or out.has(m) and out[m][2] <= far:
				continue
			out[m] = [n, i, far]
			if not m in open:
				open.append(m)
	return out

## The way from junction n back to the middle of a _reach: [junction, the road on from it], the furthest first.
func _back(n: int, via: Dictionary) -> Array:
	var out := []
	while via[n][0] >= 0:
		out.append([n, via[n][1]])
		n = via[n][0]
	return out

func take(ns: Array, es: Array, what: String) -> void:
	clear()
	var pts := PackedVector2Array()
	var on_e := PackedInt32Array()
	var far := 0.0
	for k in es.size():
		var e := graph.edges[es[k]]
		var fwd: bool = e.a == ns[k]
		stops[ns[k]] = [far, es[maxi(0, k - 1)]]
		roads[e.id] = [far if fwd else far + e.length, 1.0 if fwd else -1.0]
		var n := maxi(1, roundi(e.length))
		for i in n:
			var x := e.length * i / n
			pts.append(e.at(x if fwd else e.length - x))
			on_e.append(e.id)
		far += n
		if not fwd:
			roads[e.id][0] = far
	stops[ns[-1]] = [far, es[-1]]
	way = pts.duplicate()
	for i in range(1, pts.size() - 1): # round the corners
		var r := mini(6, mini(i, pts.size() - 1 - i))
		var sum := Vector2.ZERO
		for j in range(i - r, i + r + 1):
			sum += pts[j]
		way[i] = sum / (r * 2 + 1)
	way_e = on_e
	s = 6.0
	unit = Unit.new()
	unit.what = what
	unit.node = Node3D.new()
	unit.node.add_child(_mesh({"ambulance": "ambulance", "fire": "fire_engine", "police": "guest_police"}[what]))
	for i in 2:
		var lamp := _mesh("lamp_red" if i == 0 else "lamp_blue")
		var at_: Vector3 = LAMPS[what]
		lamp.position = Vector3(at_.x * (1.0 if i else -1.0), at_.y, at_.z)
		lamp.scale = Vector3.ONE * (1.0 if what == "police" else 1.7)
		unit.node.add_child(lamp)
	add_child(unit.node)
	unit.lat = 1.8
	unit.speed = SPEED[what] * 0.7
	unit.out = true
	unit.pos = at(s, unit.lat)
	unit.dir = heading(s)
	unit.yaw = atan2(-unit.dir.x, -unit.dir.y)
	_place(0.0)
	runs += 1

func _mesh(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh(id)
	m.material_override = Models.prop_material()
	return m

func at(x: float, lat := 0.0) -> Vector2:
	x = clampf(x, 0.0, way.size() - 1.001)
	var i := int(x)
	var p := way[i].lerp(way[i + 1], x - i)
	if lat == 0.0:
		return p
	var d := heading(x)
	return p + Vector2(-d.y, d.x) * lat

func heading(x: float) -> Vector2:
	return (at(x + 2.0) - at(x - 2.0)).normalized()

func edge(x: float) -> RoadGraph.Edge:
	return graph.edges[way_e[clampi(int(x), 0, way_e.size() - 1)]]

## How far ahead of it a vehicle on its way is, in metres; INF for one that need not mind.
func ahead(a: Traffic.Agent) -> float:
	var r = roads.get(a.edge.id)
	if r == null or absf(a.lift - unit.lift) > Traffic.LEVEL:
		return INF
	var d: float = r[0] + r[1] * a.s - s
	return d if d < YIELD and d > -PAST else INF

# ------------------------------------------------------------- driving
func _run(dt: float) -> void:
	var t: Traffic = game.traffic
	var pl: PlayerBike = game.player
	var u := unit
	var half: Vector2 = Convoy.HALF[u.what]
	t.urgent = self
	_think -= 1
	if _think <= 0:
		_think = 4
		_choose(half)
	var top: float = SPEED[u.what]
	var bend := heading(s).dot(heading(s + 9.0))
	if bend < 0.97:
		top = lerpf(6.0, 11.0, clampf((bend - 0.5) / 0.47, 0.0, 1.0))
	var want := minf(top, sqrt(maxf(0.0, 2.0 * 7.0 * (u.free - 1.2))))
	u.speed = move_toward(u.speed, want, (4.5 if want > u.speed else 12.0) * dt)
	var was := u.pos
	var on_ := s + u.speed * dt
	var over := move_toward(u.lat, u.want_lat, clampf(u.speed * 0.42, 0.9 if u.jam > 0.15 else 0.0, 3.2) * dt)
	if u.rev > 0.0:
		u.rev -= dt
		u.speed = 0.0
		on_ = maxf(s - 2.2 * dt, 2.0)
		over = move_toward(u.lat, minf(1.8, edge(s).half * 0.4) if edge(s).inner == 0.0 else u.lat, 0.8 * dt)
		if _fits_at(at(on_, over), half) and game.city.solid.push_out(at(on_ - half.x, over), half.y - 0.1)[1] == Vector2.ZERO:
			u.lat = over
			s = on_
	elif _fits_at(at(on_, over), half):
		u.lat = over
		s = on_
	elif _fits_at(at(on_, u.lat), half):
		s = on_
	elif u.jam > 0.15 and _fits_at(at(s, over), half):
		u.lat = over
		u.speed = 0.0
	else:
		u.speed = 0.0
	u.pos = at(s, u.lat)
	if u.rev <= 0.0:
		u.jam = u.jam + dt if u.speed < 1.0 else maxf(0.0, u.jam - dt * 2.0)
	if s > u.mark + 6.0:
		u.mark = s
		u.tries = 0
		u.shun = INF
	if u.jam > 2.2: # wedged: back out and try another line, further back each time
		u.jam = 0.0
		u.tries = mini(u.tries + 1, 5)
		u.rev = 0.8 + 0.7 * u.tries
		u.shun = u.lat
	if u.rev <= 0.0 and u.pos.distance_to(was) > 0.004:
		_swing(u.dir.slerp((u.pos - was).normalized(), minf(1.0, dt * 9.0)).normalized(), half)
	_place(dt)
	_push(half, u.jam > 0.5 or u.rev > 0.0)
	_people(half)
	game.convoy._touch(u)
	var near := u.pos.distance_to(pl.pos)
	if u.jam > 0.6 and _said <= 0.0 and near < 14.0 and (pl.pos - u.pos).dot(u.dir) > 0.0:
		_said = 5.0
		game.trouble.shout(u, CROSS[rng.randi() % CROSS.size()], Color("ffd35c"))
	_siren -= dt
	if _siren <= 0.0 and near < 140.0:
		_siren = 0.62 / PITCH[u.what] + 0.05
		Sfx.play("siren", -11.0 - near * 0.14, PITCH[u.what])
	t.chasers = Array(t.chasers, TYPE_NIL, &"", null)
	t.chasers.append(u)
	t.holds = {} # the junctions ahead: whoever is on its road may still go on, until it is close
	_held = true
	for n in stops:
		var d: float = stops[n][0] - s
		if d > -4.0 and d < CLEAR:
			t.holds[n] = stops[n][1] if d > STAND else -1
	if s > way.size() - 4.0 or u.pos.distance_to(pl.pos) > START[1] + 60.0:
		clear()

## Whether it can move there without driving (further) into somebody.
func _fits_at(p: Vector2, half: Vector2) -> bool:
	for a in game.traffic.agents:
		if a.pos.distance_squared_to(p) > 70.0 or absf(a.lift - unit.lift) > Traffic.LEVEL:
			continue
		var deep := _touch(p, half, a, a.pos, a.dir)
		if deep > 0.1 and deep > _touch(unit.pos, half, a, a.pos, a.dir) + 0.0005:
			return false
	return true

## Turns it that way, unless its tail or nose would swing into somebody.
func _swing(to: Vector2, half: Vector2) -> void:
	var was := unit.dir
	var near := []
	for a in game.traffic.agents:
		if a.pos.distance_squared_to(unit.pos) < 70.0 and absf(a.lift - unit.lift) <= Traffic.LEVEL:
			near.append([a, _touch(unit.pos, half, a, a.pos, a.dir)])
	unit.dir = to
	for n in near:
		var deep := _touch(unit.pos, half, n[0], n[0].pos, n[0].dir)
		if deep > 0.1 and deep > n[1] + 0.0005:
			unit.dir = was
			return

## How deep a vehicle standing at `at_`, facing `d`, would overlap with it at p.
func _touch(p: Vector2, half: Vector2, a: Traffic.Agent, at_: Vector2, d: Vector2) -> float:
	var rel := at_ - p
	var h := Vector2(Traffic.HALF_LEN[a.kind], Traffic.HALF_WID[a.kind] - 0.04)
	var c := absf(d.dot(unit.dir))
	var k := absf(d.cross(unit.dir))
	var deep := minf(half.x + h.x * c + h.y * k - absf(rel.dot(unit.dir)), half.y + h.x * k + h.y * c - absf(rel.cross(unit.dir)))
	if deep <= 0.0:
		return 0.0
	return maxf(0.0, minf(deep, minf(h.x + half.x * c + half.y * k - absf(rel.dot(d)), h.y + half.x * k + half.y * c - absf(rel.cross(d)))))

## Whether somebody would drive into its side.
func bars(a: Traffic.Agent, p: Vector2, d: Vector2) -> bool:
	if p.distance_squared_to(unit.pos) > 70.0 or absf(a.lift - unit.lift) > Traffic.LEVEL:
		return false
	var half: Vector2 = Convoy.HALF[unit.what]
	var deep := _touch(unit.pos, half, a, p, d)
	return deep > 0.05 and deep > _touch(unit.pos, half, a, a.pos, a.dir) + 0.0005

func _place(dt: float) -> void:
	var u := unit
	u.lift = Terrain.h(u.pos)
	var up := Terrain.h(u.pos + u.dir * 2.0)
	var back := Terrain.h(u.pos - u.dir * 2.0)
	u.yaw = lerp_angle(u.yaw, atan2(-u.dir.x, -u.dir.y), 1.0 - exp(-12.0 * dt))
	var e := edge(s)
	var kerb := smoothstep(e.half - 0.6, e.half + 0.4, absf(u.lat)) * 0.12
	u.node.position = Vector3(u.pos.x, 0.03 + u.lift + kerb, u.pos.y)
	u.node.basis = Basis(Vector3.UP, u.yaw) * Basis(Vector3.RIGHT, atan2(up - back, 4.0))
	var blink := int(Time.get_ticks_msec() / 160.0) % 2
	for i in 2:
		u.node.get_child(i + 1).visible = i == blink

## The line that gets it furthest: its own side for choice, then the other one, then the pavement.
func _choose(half: Vector2) -> void:
	var u := unit
	var e := edge(s + 6.0)
	var look := 10.0 + u.speed * 1.5
	var least := e.inner + half.y + 0.2 if e.inner > 0.0 else -(e.half + PAVE - half.y)
	var most := e.half + PAVE - half.y
	var best := -INF
	var lines := [clampf(u.want_lat, least, most)] # the one it is on first: most of the time nothing can beat it
	var x := least
	while x <= most + 0.01:
		lines.append(x)
		x += 0.6
	lines.sort_custom(func(a, b): return absf(a - u.want_lat) < absf(b - u.want_lat))
	for line: float in lines:
		x = line
		var cost := absf(x - u.lat) * 0.35 + absf(x - minf(1.9, e.half * 0.4)) * 0.2 + (1.0 if x < 0.6 else 0.0) + (4.0 if absf(x) + half.y > e.half + 0.1 else 0.0)
		if absf(x - u.shun) < 0.9:
			cost += 3.0 * u.tries
		if look - cost <= best:
			continue
		var free := _free(x, look, half)
		var worth := free - cost
		if worth > best:
			best = worth
			u.want_lat = x
			u.free = free

## Metres it can go if it moves over to that line.
func _free(lat: float, look: float, half: Vector2) -> float:
	var t: Traffic = game.traffic
	var pl: PlayerBike = game.player
	var d := half.x + 0.4
	while d < look:
		var on_ := lerpf(unit.lat, lat, clampf(d / (3.0 + absf(lat - unit.lat) * 2.6), 0.0, 1.0))
		var p := at(s + d, on_)
		var hit := t.contact(p, half.y + 0.25, Terrain.h(p))
		if not hit.is_empty():
			var a: Traffic.Agent = hit[0]
			if a.dir.dot(heading(s + d)) * a.speed < unit.speed * 0.8 or d < half.x + 3.0:
				return maxf(0.0, d - half.x + maxf(0.0, a.dir.dot(heading(s + d))) * a.speed * 0.5)
		if game.city.solid.push_out(p, half.y)[1] != Vector2.ZERO:
			return maxf(0.0, d - half.x)
		if pl.deck < 0 and p.distance_to(pl.pos) < half.y + 0.75:
			return maxf(0.0, d - half.x - 1.0)
		d += 1.4
	return look

## Whoever it touches squeezes over to the nearer side, and when it is boxed in whoever is right in front as well.
func _push(half: Vector2, boxed: bool) -> void:
	var u := unit
	var side := Vector2(-u.dir.y, u.dir.x)
	for a in game.traffic.agents:
		var r: Vector2 = a.pos - u.pos
		var on_ := r.dot(u.dir)
		if on_ < -half.x - 2.5 or on_ > half.x + 7.0 or absf(a.lift - u.lift) > Traffic.LEVEL:
			continue
		var x := r.dot(side) - (u.want_lat - u.lat)
		var wide: float = Traffic.HALF_LEN[a.kind] * absf(a.dir.dot(side)) + Traffic.HALF_WID[a.kind] * absf(a.dir.dot(u.dir))
		var touches := _touch(u.pos, half, a, a.pos, a.dir) > 0.08
		if touches:
			x = r.dot(side)
		elif not boxed or absf(x) > wide + half.y + 0.3:
			continue
		var out := side * (1.0 if x >= 0.0 else -1.0)
		a.flee = 0.4
		if a.turning:
			if Traffic.LIGHT[a.kind] and not a.next.deck and not a.edge.deck:
				a.loose = true
				var hop := 0.12 if boxed else 0.06
				if game.traffic._tarmac(a, a.pos + out * hop):
					a.pos += out * hop
			else:
				a.back = 0.0
				if touches and a.arc.is_empty() and game.traffic._tarmac(a, a.pos + out * 0.05): # its whole turn shifts over
					a.c0 += out * 0.05
					a.c1 += out * 0.05
					a.c2 += out * 0.05
					a.pos = Traffic._on_turn(a, a.u)
				else:
					a.speed = maxf(a.speed, 3.0)
			continue
		var by := 0.05 * signf(out.dot(a.edge.right)) * absf(out.dot(a.edge.right))
		var most: float = a.edge.half - Traffic.HALF_WID[a.kind] + (1.2 if Traffic.LIGHT[a.kind] else 0.7)
		a.lat = clampf(a.lat + by, -most, most)
		a.want_lat = a.lat
		a.s = clampf(a.s + 0.05 * out.dot(a.edge.dir), 0.5, a.edge.length - 0.5) # those who stand across its way roll back, or on
		a.pos = a.edge.at(a.s, a.lat)

## People on foot jump clear.
func _people(half: Vector2) -> void:
	var u := unit
	var side := Vector2(-u.dir.y, u.dir.x)
	for w in game.traffic.walkers:
		var r: Vector2 = w.pos - u.pos
		var on_ := r.dot(u.dir)
		var x := r.dot(side)
		if on_ > -half.x and on_ < half.x + 4.0 + u.speed * 0.8 and absf(x) < half.y + 0.9 and w.fallen <= 0.0:
			w.aside = w.hop + side * (1.0 if x >= 0.0 else -1.0) * (half.y + 1.1 - absf(x))
