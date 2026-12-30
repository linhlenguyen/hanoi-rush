class_name Convoy extends Node3D
## Now and then special guests cross the city under escort. Officers go ahead to the junctions of a
## big avenue and hold everybody up, as the barriers do for a train, until the last car has passed.
## Whoever rides through all the same is fined and sent back to where they came from.

const FIRST := [70.0, 160.0]       ## seconds of riding before the first of the day
const GAP := [260.0, 480.0]        ## and between two of them
const HOURS := [420.0, 1290.0]     ## minutes of the day in which guests travel
const SPEED := 12.5                ## m/s
const AHEAD := 190.0               ## metres ahead of the first bike from which junctions are closed
const LEAD := [150.0, 950.0]       ## metres of avenue before and behind the junction where you meet it, at most
const FINE := 100                  ## thousand dong
const ROOM := 4.2                  ## metres from the middle of the road that the convoy needs
const SEE := 45.0                  ## how far an officer watches
const CARS := [["bike", 0.0, 1.3], ["bike", 0.0, 3.0], ["police", 8.0, 2.3], ["limo", 17.0, 2.3], ["flags", 26.0, 2.3], ["limo", 35.0, 2.3], ["bus", 45.0, 2.3], ["police", 55.0, 2.3], ["bike", 63.0, 1.3], ["bike", 63.0, 3.0]]   ## what, how far back, how far right
const LONG := 66.0
const HALF := {"bike": Vector2(1.0, 0.45), "police": Vector2(2.1, 0.88), "limo": Vector2(2.55, 0.92), "flags": Vector2(2.55, 0.92), "bus": Vector2(3.0, 1.0), "ambulance": Vector2(2.4, 0.95), "fire": Vector2(3.3, 1.1)}
const WAIT := ["Dừng lại! Đoàn xe sắp qua!", "Đứng yên đó, có đoàn khách qua!", "Chờ một lát, đường đang cấm!"]
const BACK := ["Lùi lại! Ai cho qua đấy?", "Quay lại ngay! Đang cấm đường!", "Lùi về sau vạch!"]
const ASIDE := ["Tránh vào lề!", "Dẹp sang bên!"]

static var enabled := true         ## the play-tests ride alone

enum {NONE, READY, RUN}

class Car:
	var what: String
	var back: float
	var lat: float
	var node: Node3D
	var pos := Vector2.INF
	var dir := Vector2.UP
	var speed := 0.0
	var lift := 0.0
	var out := false               ## on the road by now

class Officer:
	var pos: Vector2
	var dir: Vector2
	var s: float                   ## where along the way
	var node: Node3D
	var off := 0.0                 ## seconds since the convoy passed: they ride after it

var game: Node
var graph: RoadGraph
var state := NONE
var cars: Array[Car] = []
var officers: Array[Officer] = []
var way := PackedVector2Array()    ## the junctions it passes,
var way_s := PackedFloat32Array()  ## how far along each is,
var way_n := PackedInt32Array()    ## and which they are
var way_e := PackedInt32Array()    ## the roads in between
var meet := 0.0                    ## where along it you are expected to cross
var front := 0.0
var speed := 0.0
var fined := 0                     ## for the tests
var _next := 0.0
var _time := 0.0
var _said := 0.0
var _told := false
var _mine := false                 ## you were on the avenue before it was closed
var _safe := Vector2.INF           ## the last spot where you were allowed to be
var _from := Vector2.INF           ## being sent back: from here to _safe
var _held := 0.0
var _grudge := 0.0                 ## seconds the convoy has waited for you
var _jam := 0.0                    ## and for others
var _past := {}                    ## who could not get out of the way: it squeezes by
var _siren := 0.0
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	rng.randomize()
	new_day()

func new_day() -> void:
	clear()
	_next = rng.randf_range(FIRST[0], FIRST[1])

func clear() -> void:
	for c in get_children():
		c.queue_free()
	cars.clear()
	officers.clear()
	state = NONE
	if _held > 0.0:
		_let_go()
	_held = 0.0
	if game != null:
		game.traffic.holds = {}
		game.traffic.cleared = {}

func on() -> bool:
	return state == RUN

## Whether somebody at p has to wait for it.
func holds_up(p: Vector2) -> bool:
	if state != RUN:
		return false
	var l := locate(p)
	return l.x > closed().x and l.x < closed().y and absf(l.y) < 60.0

## Whether the cars are going by there.
func near(p: Vector2) -> bool:
	return cars.any(func(c): return c.out and c.pos.distance_to(p) < 45.0)

## The part of the way that is closed now: from the last car to well ahead of the first.
func closed() -> Vector2:
	return Vector2(front - LONG - 5.0, front + AHEAD)

func step(dt: float) -> void:
	_said = maxf(0.0, _said - dt)
	if _held > 0.0:
		_send_back(dt)
	match state:
		NONE:
			_next -= dt
			if enabled and _next <= 0.0:
				_next = 8.0
				if GS.minute > HOURS[0] and GS.minute < HOURS[1] and game.trouble.hunted() == null and not game.intrigue.on() and not game.emergency.on() and game.mates.racers.is_empty():
					plan()
		READY:
			_time += dt
			var d := at(meet).distance_to(game.player.pos)
			if d < 125.0:
				_launch()
			elif _time > 100.0 or d > 480.0:
				_finish()
		RUN:
			_drive(dt)
			_guard(dt)
			_officers(dt)
			if front - LONG > way_s[-1] and officers.is_empty():
				_finish()

func _finish() -> void:
	clear()
	_next = rng.randf_range(GAP[0], GAP[1])

# ------------------------------------------------------------- the way
func _fits(e: RoadGraph.Edge) -> bool:
	return e.type == CityData.AVENUE and not e.deck and not e.rail and not e.shut and e.dug == 0 and e.inner == 0.0

## Looks for a junction you will come to on a big avenue, and sends officers there.
func plan() -> bool:
	var me: Vector2 = game.player.pos
	var f: Vector2 = game.player.forward()
	var route: PackedVector2Array = game.path_points
	var rails := {}
	for c in game.train.crossings:
		rails[c.node] = true
	var best := []
	for n in graph.nodes.size():
		var r := graph.nodes[n] - me
		var d := r.length()
		if d < 125.0 or d > 330.0 or graph.node_edges[n].size() < 3 or rails.has(n) or graph.rings.has(n):
			continue
		var cost := d * (1.6 - r.normalized().dot(f))
		for i in route.size() - 1:
			if Geometry2D.get_closest_point_to_segment(graph.nodes[n], route[i], route[i + 1]).distance_to(graph.nodes[n]) < 12.0:
				cost = d * 0.3
				break
		if best.is_empty() or cost < best[0]:
			for i in graph.node_edges[n]:
				var way_in := _chain(n, i, LEAD[0] + 60.0, rails)
				if way_in.is_empty() or graph.nodes[way_in[-1][0]].distance_to(graph.nodes[n]) < LEAD[0] or graph.nodes[way_in[-1][0]].distance_to(me) < 110.0:
					continue
				for j in graph.node_edges[n]:
					if i == j or _heading(n, i).dot(_heading(n, j)) > -0.9:
						continue
					var way_out := _chain(n, j, LEAD[1], rails)
					if not way_out.is_empty() and graph.nodes[way_out[-1][0]].distance_to(graph.nodes[n]) > 160.0:
						best = [cost, n, way_in, way_out]
	if best.is_empty():
		return false
	take(best[1], best[2], best[3])
	return true

func _heading(n: int, i: int) -> Vector2:
	return (graph.nodes[graph.edges[i].other(n)] - graph.nodes[n]).normalized()

## The avenue on from junction n by road i, as [junction, road]: straight on, as far as it goes.
func _chain(n: int, i: int, most: float, rails: Dictionary) -> Array:
	var out := []
	var gone := 0.0
	while gone < most and _fits(graph.edges[i]):
		var e := graph.edges[i]
		var d := _heading(n, i)
		n = e.other(n)
		if rails.has(n) or graph.rings.has(n):
			break
		out.append([n, i])
		gone += e.length
		var next := -1
		for j in graph.node_edges[n]:
			if j != i and _fits(graph.edges[j]) and _heading(n, j).dot(d) > 0.9:
				next = j
		if next < 0:
			break
		i = next
	return out

func take(n: int, way_in: Array, way_out: Array) -> void:
	clear()
	way.clear()
	way_s.clear()
	way_n.clear()
	way_e.clear()
	for k in range(way_in.size() - 1, -1, -1):
		way_n.append(way_in[k][0])
		way_e.append(way_in[k][1])
	way_n.append(n)
	for q in way_out:
		way_n.append(q[0])
		way_e.append(q[1])
	var s := 0.0
	for k in way_n.size():
		if k > 0:
			s += graph.edges[way_e[k - 1]].length
		way.append(graph.nodes[way_n[k]])
		way_s.append(s)
	meet = way_s[way_in.size()]
	for k in range(1, way_n.size() - 1):
		_post(k)
	state = READY
	_time = 0.0

func at(s: float, lat := 0.0) -> Vector2:
	var k := _part(s)
	var d := (way[k + 1] - way[k]).normalized()
	return way[k] + d * (s - way_s[k]) + Vector2(-d.y, d.x) * lat

func _part(s: float) -> int:
	var k := 0
	while k < way.size() - 2 and s > way_s[k + 1]:
		k += 1
	return k

func heading(s: float) -> Vector2:
	return (at(s + 3.0) - at(s - 3.0)).normalized()

## Where p is: metres along the way, and to the right of its middle.
func locate(p: Vector2) -> Vector2:
	var best := Vector2(0, INF)
	for k in way.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, way[k], way[k + 1])
		if q.distance_to(p) < absf(best.y):
			var d := (way[k + 1] - way[k]).normalized()
			best = Vector2(way_s[k] + q.distance_to(way[k]), q.distance_to(p) * (1.0 if (p - q).dot(Vector2(-d.y, d.x)) >= 0.0 else -1.0))
	return best

# ------------------------------------------------------------- who takes part
func _mesh(id: String, at_ := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh(id)
	m.material_override = Models.prop_material()
	m.position = at_
	return m

## One in the mouth of each side street, two at most, facing whoever would like to come out.
func _post(k: int) -> void:
	var n := way_n[k]
	var n_out := 0
	for i in graph.node_edges[n]:
		var e := graph.edges[i]
		if i == way_e[k - 1] or i == way_e[k] or e.deck or e.rail or n_out == 2:
			continue
		n_out += 1
		var o := Officer.new()
		o.dir = _heading(n, i)
		o.pos = graph.nodes[n] + o.dir * (graph.node_trim[n] - 0.7) + o.dir.orthogonal() * (0.9 if e.type > 0 else 0.0)
		o.s = way_s[k]
		o.node = Node3D.new()
		o.node.add_child(_mesh("police"))
		o.node.add_child(_mesh("police_rider"))
		o.node.get_child(1).visible = false
		o.node.position = Vector3(o.pos.x, 0.03 + Terrain.h(o.pos), o.pos.y)
		o.node.rotation.y = atan2(-o.dir.x, -o.dir.y)
		add_child(o.node)
		officers.append(o)

func _launch() -> void:
	state = RUN
	front = maxf(meet - LEAD[0] - 25.0, -40.0) # out of sight, and far enough for the first junction to empty
	speed = SPEED
	_told = false
	_mine = false
	_safe = Vector2.INF
	_grudge = 0.0
	_jam = 0.0
	_past.clear()
	for q in CARS:
		var c := Car.new()
		c.what = q[0]
		c.back = q[1]
		c.lat = q[2]
		c.node = Node3D.new()
		c.node.add_child(_mesh("police_rider" if c.what == "bike" else "guest_" + c.what))
		if c.what in ["police", "bike"]:
			for i in 2:
				var lamp := MeshInstance3D.new()
				lamp.mesh = Models.get_mesh("lamp_red" if i == 0 else "lamp_blue")
				lamp.material_override = Models.prop_material()
				lamp.position = Vector3(0.32 if i else -0.32, 1.62, 0.1) if c.what == "police" else Vector3(0.24 if i else -0.24, 1.05, -0.75)
				c.node.add_child(lamp)
		c.node.visible = false
		add_child(c.node)
		cars.append(c)

# ------------------------------------------------------------- on the road
func _drive(dt: float) -> void:
	var t: Traffic = game.traffic
	var pl: PlayerBike = game.player
	var want := SPEED
	var head := at(front)
	var d := heading(front)
	var right := Vector2(-d.y, d.x)
	var stuck: Traffic.Agent = null
	var off := right
	var off_x := 0.0
	var tail: float = cars[-1].back + 4.0
	for a in t.agents:
		if a.pos.distance_squared_to(head) > pow(maxf(26.0, tail + 8.0), 2.0) or absf(a.lift - Terrain.h(a.pos)) > 2.0: # far off, on a flyover or in a tunnel
			continue
		var l := locate(a.pos) # along the way, so that it sees round the corner it is about to take
		var on_ := l.x - front
		if on_ < 3.5 and on_ > -tail and l.x > 0.0: # caught between them, or right at the first one's nose: out to the side
			var h := heading(l.x)
			var reach: float = Traffic.HALF_LEN[a.kind] * absf(a.dir.cross(h)) + Traffic.HALF_WID[a.kind] * absf(a.dir.dot(h))
			var ends: float = Traffic.HALF_LEN[a.kind] * absf(a.dir.dot(h)) + Traffic.HALF_WID[a.kind] * absf(a.dir.cross(h))
			if on_ < ends + 0.5 and l.y > 0.3 - reach and l.y < 3.65 + reach:
				_shove(a, Vector2(-h.y, h.x), l.y)
		if on_ < -1.0 and on_ > -tail and a.speed > 0.0: # the rest are still passing: nobody slips in between
			var hw: float = Traffic.HALF_WID[a.kind]
			var nose := locate(a.pos + a.dir * (Traffic.HALF_LEN[a.kind] + 1.3)).y
			if (l.y < 0.4 - hw or l.y > 3.6 + hw) and nose > 0.4 - hw and nose < 3.6 + hw:
				a.speed = 0.0
		if on_ < -1.0 or on_ > 22.0 or l.x <= 0.0:
			continue
		var x := l.y
		var there := heading(l.x)
		var aside := Vector2(-there.y, there.x)
		var wide: float = Traffic.HALF_LEN[a.kind] * absf(a.dir.dot(aside)) + Traffic.HALF_WID[a.kind] * absf(a.dir.dot(there))
		var deep: float = Traffic.HALF_LEN[a.kind] * absf(a.dir.dot(there)) + Traffic.HALF_WID[a.kind] * absf(a.dir.dot(aside))
		if _past.has(a) and x > 0.2 - wide and x < 3.75 + wide: # still in the way: keep moving it aside
			_shove(a, aside, x)
		if x > 0.5 - wide and x < 3.45 + wide and not _past.has(a):
			var v := maxf(0.0, (on_ - deep - 3.0) * 0.9 + maxf(0.0, a.speed * a.dir.dot(there)))
			if v < want:
				want = v
				stuck = a
				off = aside
				off_x = x
	_jam = _jam + dt if stuck != null and want < 1.5 else 0.0
	if _jam > (4.0 if not stuck.turning else 8.0) if stuck != null else false:
		_past[stuck] = true
		_jam = 0.0
	if _jam > 2.5: # it cannot get out of the way by itself
		_shove(stuck, off, off_x)
	var r := pl.pos - head
	var in_way: bool = pl.deck < 0 and r.dot(d) > 0.0 and r.dot(d) < 24.0 and r.dot(right) > -0.2 and r.dot(right) < ROOM + 0.3
	if in_way:
		want = minf(want, maxf(0.0, (r.dot(d) - 5.0) * 0.9 + maxf(0.0, pl.vel.dot(d))))
		if _said <= 0.0:
			_say(cars[0], ASIDE)
		if want < 2.0 and _held <= 0.0 and pl.down <= 0.0:
			_grudge += dt
			if _grudge > 3.0:
				_grudge = 0.0
				_safe = head + d * r.dot(d) + right * 6.9
				_catch(cars[0], "holding up a convoy", ASIDE)
	else:
		_grudge = 0.0
	speed = move_toward(speed, want, (5.0 if want > speed else 13.0) * dt)
	front += speed * dt
	_siren -= dt
	if _siren <= 0.0 and head.distance_to(pl.pos) < 130.0:
		_siren = 1.4
		Sfx.play("siren", -9.0 - head.distance_to(pl.pos) * 0.12)
	t.chasers = Array(t.chasers, TYPE_NIL, &"", null) # they were all Hunters until now
	var blink := int(Time.get_ticks_msec() / 160.0) % 2
	for c in cars:
		var s := front - c.back
		c.out = s > 0.0 and s < way_s[-1]
		c.node.visible = c.out
		if not c.out:
			c.pos = Vector2.INF
			continue
		c.pos = at(s, c.lat)
		c.dir = heading(s)
		c.speed = speed
		c.lift = Terrain.h(c.pos)
		c.node.position = Vector3(c.pos.x, 0.03 + c.lift, c.pos.y)
		c.node.rotation.y = atan2(-c.dir.x, -c.dir.y)
		for i in range(1, c.node.get_child_count()):
			c.node.get_child(i).visible = i - 1 == blink
		_touch(c)
		t.chasers.append(c)
	t.holds = {}
	t.cleared = {}
	var q := closed()
	for k in range(1, way_n.size()):
		if way_s[k] > q.x and way_s[k] < q.y:
			t.holds[way_n[k]] = way_e[k - 1] if way_s[k] - front > 75.0 else -1
		if way_s[k] > q.x and way_s[k - 1] < q.y:
			t.cleared[way_e[k - 1]] = graph.edges[way_e[k - 1]].b == way_n[k]

## Moves something aside that cannot get out of the way by itself.
func _shove(a: Traffic.Agent, right: Vector2, x: float) -> void:
	a.flee = 1.5
	a.ghost = 2.0
	if a.turning: # in the middle of a junction: two-wheelers are walked to the nearer side, the rest finish their turn
		a.back = 0.0
		if Traffic.LIGHT[a.kind] and not a.next.deck and not a.edge.deck:
			a.loose = true
			var p := a.pos + right * (0.09 if x >= 1.95 else -0.09)
			if game.traffic._tarmac(a, p):
				a.pos = p
		else:
			a.speed = maxf(a.speed, 3.0)
			a.u = minf(a.u + 0.07 / maxf(a.ulen, 1.0), 0.99)
			a.pos = Traffic._on_turn(a, a.u)
		return
	game.traffic.nudge(a, right * 0.35 * (1.0 if a.lat >= 0.0 == (a.edge.right.dot(right) > 0.0) else -1.0))

## Nobody gets through one of them.
func _touch(c: Car) -> void:
	var pl: PlayerBike = game.player
	if pl.deck >= 0 or c.pos.distance_squared_to(pl.pos) > 25.0:
		return
	var h: Vector2 = HALF[c.what] + Vector2(0.4, 0.4)
	var r := pl.pos - c.pos
	var right := Vector2(-c.dir.y, c.dir.x)
	var l := Vector2(r.dot(c.dir), r.dot(right))
	if absf(l.x) >= h.x or absf(l.y) >= h.y:
		return
	var n := c.dir * signf(l.x) if h.x - absf(l.x) < h.y - absf(l.y) else right * (signf(l.y) if l.y != 0.0 else 1.0)
	pl.pos += n * minf(h.x - absf(l.x), h.y - absf(l.y))
	var hit := -(pl.vel - c.dir * c.speed).dot(n)
	if hit > 6.0 and pl.down <= 0.0 and pl.grace <= 0.0:
		pl.struck(n)
	elif hit > 0.0:
		pl.vel += n * hit

# ------------------------------------------------------------- keeping you out
func _guard(dt: float) -> void:
	var pl: PlayerBike = game.player
	if _held > 0.0:
		return
	var l := locate(pl.pos)
	var q := closed()
	var here := l.x > q.x and l.x < q.y and l.x > 1.0 and l.x < way_s[-1] - 1.0
	var wide: float = RoadGraph.HALF[CityData.AVENUE]
	var inside := pl.deck < 0 and absf(l.y) < wide - 0.3
	if not here:
		_mine = inside
	elif not inside:
		_mine = false
	if absf(l.y) > wide + 2.0:
		_safe = pl.pos
	if not here or pl.down > 0.0:
		return
	var o := _nearest(pl.pos)
	if o == null:
		return
	if not _told and absf(l.y) < 60.0:
		_told = true
		GS.toast.emit("Special guests coming through: wait behind the police", GS.INFO)
	if inside and not _mine and _safe != Vector2.INF and _safe.distance_to(pl.pos) < 30.0:
		_catch(o, "crossing a police line", BACK)
	elif not inside and absf(l.y) < wide + 16.0 and _said <= 0.0:
		_say(o, WAIT)

func _nearest(p: Vector2) -> Officer:
	var best: Officer = null
	for o in officers:
		if o.off <= 0.0 and o.pos.distance_to(p) < (SEE if best == null else best.pos.distance_to(p)):
			best = o
	return best

func _say(who: Object, lines: Array) -> void:
	_said = 5.5
	game.trouble.shout(who, lines[rng.randi() % lines.size()], Color("ffd35c"))

func _catch(who: Object, why: String, lines: Array) -> void:
	var pl: PlayerBike = game.player
	_held = 2.6
	_from = pl.pos
	pl.frozen = true
	pl.vel = Vector2.ZERO
	Sfx.play("whistle")
	_say(who, lines)
	fined += 1
	if not pl.pushing: # on foot they only tell you off
		GS.fine(FINE, why)
	game.traffic.make_way(_safe)

## They hold you for a moment, then walk the bike back to where you should have waited.
func _send_back(dt: float) -> void:
	var pl: PlayerBike = game.player
	_held -= dt
	pl.vel = Vector2.ZERO
	pl.pos = _from.lerp(_safe, smoothstep(1.5, 0.2, _held))
	if _held <= 0.0:
		_let_go()

func _let_go() -> void:
	var pl: PlayerBike = game.player
	pl.frozen = game.busy() or game.trouble.stopped > 0.0
	pl.grace = maxf(pl.grace, 0.5)

## Once it has passed they get on their bikes and ride after it.
func _officers(dt: float) -> void:
	for i in range(officers.size() - 1, -1, -1):
		var o := officers[i]
		if front - LONG - 4.0 < o.s:
			continue
		if o.off == 0.0:
			o.node.get_child(0).visible = false
			o.node.get_child(1).visible = true
		o.off += dt
		var s := o.s + 0.5 * 4.0 * minf(o.off, 3.5) * minf(o.off, 3.5) + maxf(0.0, o.off - 3.5) * 14.0
		if s > way_s[-1] - 4.0 or o.off > 4.0 and o.pos.distance_to(game.player.pos) > 100.0:
			o.node.queue_free()
			officers.remove_at(i)
			continue
		var before := o.pos
		o.pos = o.pos.lerp(at(s, 2.0 + (i % 3)), minf(1.0, dt * (1.0 + o.off * 2.0)))
		if o.pos.distance_to(before) > 0.01:
			o.dir = (o.pos - before).normalized()
		o.node.position = Vector3(o.pos.x, 0.03 + Terrain.h(o.pos), o.pos.y)
		o.node.rotation.y = lerp_angle(o.node.rotation.y, atan2(-o.dir.x, -o.dir.y), minf(1.0, dt * 6.0))
