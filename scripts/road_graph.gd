class_name RoadGraph extends RefCounted
## Turns the authored polylines into a graph with junctions, and answers
## "where am I", "how busy is it" and "what is the quickest way" questions.

const HALF := [2.1, 4.6, 8.0]        ## half road width per type
const HEM := 1.5                     ## half the width of an alley called Hẻm
const WALK := [0.35, 2.6, 4.2]       ## pavement width per type
const FLOW := [8.0, 11.5, 14.5]      ## free-flowing speed, m/s
const SIGNAL_WAIT := 3.5
const CYCLE := 26.0
const CELL := 40.0
const DECK := 5.0                   ## how high a flyover rises
const DECK_HALF := 3.2
const BEND := [26.0, 14.0]          ## a bent flyover: metres of straight ramp, and metres it takes to turn
const OVER := 7.5                   ## how high the river bridges rise
const CHECKPOINTS := 16             ## junctions with a traffic officer each day

class Edge:
	var id: int
	var a: int
	var b: int
	var type: int
	var name: String
	var pa: Vector2
	var pb: Vector2
	var dir: Vector2
	var right: Vector2
	var length: float
	var hot := 0.0
	var shut := false      ## closed to traffic today: a walking street
	var closed := false    ## and for good, behind barriers: see CityData.CLOSED
	var extra := 0.0       ## more traffic than usual because of an event
	var crowd := false     ## a fair or a concert is on in it, see News
	var school := false    ## a school gate opens on it: packed when class is over, see Civic
	var clinic := false    ## and a hospital's, busy at any hour
	var party := false     ## where football fans go to celebrate
	var half: float
	var low := PackedFloat32Array([0.0, 0.0, 0.0])  ## how low the ground lies along it
	var lowest := 0.0
	var rail := false      ## the train runs along it, so no traffic
	var deck := false      ## a flyover: a road of its own above another
	var under := false     ## a tunnel: a flyover the other way up, see Tunnel
	var cover := 0.0       ## half the length of the roof over its middle
	var bridge := false    ## a deck over the river: as wide as a street, from the dyke down to the far bank
	var foot_y := 0.0      ## how high its near end stands,
	var foot_z := 0.0      ## and its far end
	var rush := 1.0        ## below 1 it climbs in a shorter run, to pass over a lane near its end
	var style := 0         ## how it is built: CityData.PLAIN and so on
	var gaps := PackedFloat32Array([-INF, -INF, -INF, -INF]) ## where a bridge's walls begin, in metres from its foot: left and right at a, left and right at b. Later on the inside of a bend, where the road needs the room
	var clear := PackedFloat32Array([0.0, 0.0]) ## metres past the edge of the junction at a and b before it is free of the roads beside it
	var base := 0.0        ## how high the ground is where a flyover stands
	var bow := 0.0         ## where the road below bends: how steeply a flyover's ramps lean to its right, off the straight line between its feet
	var ramp := 1.0        ## metres each end of a flyover takes to climb
	var inner := 0.0       ## traffic keeps this far from the middle, where a ramp stands
	var high := false      ## some of it lies on the embankment
	var steep := false     ## and it goes up or down
	## Height of a flyover's deck above the ground, eased in at both ends of the ramp.
	func lift(s: float) -> float:
		if not deck:
			return 0.0
		if bridge and length < 140.0: # a short one is lower
			return maxf(lerpf(foot_y, foot_z, s / length), 0.0) + minf(5.4, length * 0.06) * _ease(minf(s, length - s) / (length * 0.5))
		if bridge:
			return minf(lerpf(foot_y, OVER, _ease(s / ((80.0 - foot_y * 8.3) * rush))), lerpf(foot_z, OVER, _ease((length - s) / ((80.0 - foot_z * 8.3) * rush))))
		var t := clampf(minf(s, length - s) / ramp, 0.0, 1.0)
		var up := DECK * 1.25 * (t - 0.1)
		if t < 0.2:
			up = DECK * 1.25 * t * t / 0.4
		elif t > 0.8:
			up = DECK * (1.0 - 1.25 * (1.0 - t) * (1.0 - t) / 0.4)
		return -up if under else up
	## The same above sea level.
	func top(s: float) -> float:
		return base + lift(s)
	## A bent flyover runs along the road below as far as its ramps are solid, then swings across.
	## This is how far it lies to the right of the straight line, `s` metres along that line.
	func off(s: float) -> float:
		if bow == 0.0:
			return 0.0
		var t := minf(s, length - s)
		var u := clampf(t - BEND[0], 0.0, BEND[1])
		return bow * (minf(t, BEND[0]) + u - u * u / (2.0 * BEND[1]))
	## Which way it heads there.
	func way(s: float) -> Vector2:
		if bow == 0.0:
			return dir
		var t := minf(s, length - s)
		var lean := bow * (1.0 - clampf((t - BEND[0]) / BEND[1], 0.0, 1.0))
		return (dir + right * (lean if s < length * 0.5 else -lean)).normalized()
	## How far p is to the right of its middle.
	func lat_of(p: Vector2) -> float:
		return (p - pa).dot(right) - (off((p - pa).dot(dir)) if bow != 0.0 else 0.0)
	static func _ease(t: float) -> float:
		t = clampf(t, 0.0, 1.0)
		return t * t * (3.0 - 2.0 * t)
	func at(s: float, lat := 0.0) -> Vector2:
		return pa + dir * s + right * (lat + (off(s) if bow != 0.0 else 0.0))
	func narrow() -> bool:
		return type == 0 and name.begins_with("Hẻm")
	func other(n: int) -> int:
		return b if n == a else a

var nodes := PackedVector2Array()
var node_edges: Array = []
var node_trim := PackedFloat32Array()
var edges: Array[Edge] = []
var streets: Array[Edge] = []   ## the ones on the ground
var decks: Array[Edge] = []     ## and the flyovers
var feet := {}                  ## nodes where a flyover meets the ground
var signals := {}         ## node -> axis Vector2 of phase group 0
var big := {}             ## signals where avenues cross: these have zebra crossings
var weather: Weather      ## null = always dry
var police := {}          ## node -> true, re-rolled daily
var manned := {}          ## those of them with an officer there now: fewer at night, see Trouble.new_day
var rush := 0.0           ## jam added everywhere, and the share of it all that is left
var quiet := 1.0
var kick_off := -1.0      ## when a match starts, or -1
var gather := [0.0, 0.0]  ## from when until when it is crowded there
var ordinary := false     ## leaves the events out of the sums
var _grid := {}
var _far := {}
var spans := {}           ## which of CityData.BRIDGES -> its edge
var leads := {}           ## and the pieces of street that lead up to it, as [from, to]
var unbuilt: Array = []   ## those left out, as CityData.problems has them
var islands: Array = []   ## roads left out because nothing joins them to the rest: [index in ROADS, where]

func build() -> void:
	Terrain.setup()
	var roads := []
	for r in CityData.ROADS:
		var pts := PackedVector2Array()
		for i in range(0, r[2].size(), 2):
			pts.append(Vector2(r[2][i], r[2][i + 1]))
		roads.append(pts)
	_snap_ends(roads)
	var kinds := CityData.ROADS.map(func(r): return [r[0], r[1]])
	var feet_at := []
	for i in CityData.BRIDGES.size():
		var r: Array = CityData.BRIDGES[i]
		feet_at.append(_approaches(i, r, roads.slice(0, CityData.ROADS.size())))
		for way in leads.get(i, []):
			roads.append(PackedVector2Array(way))
			kinds.append([r[0], CityData.STREET])
	var taken := {}
	for ri in roads.size():
		var pts: PackedVector2Array = roads[ri]
		for i in pts.size() - 1:
			var p := pts[i]
			var q := pts[i + 1]
			var cuts := [[0.0, p], [1.0, q]]
			var over = _cross(p, q, Vector2(Train.LAND, Train.EAST[-1].y), Train.EAST[-1]) # a level crossing needs a junction
			if over != null:
				cuts.append([(over - p).length() / (q - p).length(), over])
			for rj in roads.size():
				if rj == ri:
					continue
				var o: PackedVector2Array = roads[rj]
				for j in o.size() - 1:
					var x = _cross(p, q, o[j], o[j + 1])
					if x != null:
						cuts.append([(x - p).length() / (q - p).length(), x])
			if kinds[ri][1] == CityData.ALLEY: # a lane ends where the airport has been put on it
				for end in _fence(p, q):
					cuts.append([(end - p).length() / (q - p).length(), end])
			cuts.sort_custom(func(m, n): return m[0] < n[0])
			var prev := _node(cuts[0][1])
			for k in range(1, cuts.size()):
				var cur := _node(cuts[k][1])
				if cur == prev:
					continue
				if kinds[ri][1] == CityData.ALLEY and Airport.holds((cuts[k - 1][1] + cuts[k][1]) * 0.5, FENCE - 0.1):
					prev = cur
					continue
				var key := Vector2i(mini(cur, prev), maxi(cur, prev))
				if not taken.has(key):
					taken[key] = true
					_add_edge(prev, cur, kinds[ri][1], kinds[ri][0])
				prev = cur
	for i in feet_at.size():
		if not feet_at[i].is_empty():
			var a := _foot(feet_at[i][0])
			var b := _foot(feet_at[i][1])
			if a >= 0 and b >= 0 and a != b:
				_add_edge(a, b, CityData.STREET, CityData.BRIDGES[i][0])
	_drop_islands()
	for i in feet_at.size():
		if not feet_at[i].is_empty():
			_span(i, _foot(feet_at[i][0]), _foot(feet_at[i][1]))
			if not spans.has(i):
				unbuilt.append(["bridges", i, "%s is not joined to the rest" % CityData.BRIDGES[i][0], feet_at[i][0]])
	for f in CityData.FLYOVERS:
		_flyover(f[0], Vector2(f[1], f[2]))
	for f in CityData.TUNNELS:
		_flyover(f[0], Vector2(f[1], f[2]), true)
	for e in edges:
		(decks if e.deck else streets).append(e)
	_finish()
	for e in decks:
		if e.under:
			e.cover = Tunnel.roof(self, e)
	for q in CityData.CLOSED:
		for e in streets:
			if e.name == q[0] and Geometry2D.get_closest_point_to_segment(Vector2(q[1], q[2]), e.pa, e.pb).distance_to(Vector2(q[1], q[2])) < 3.0:
				e.closed = true
				e.shut = true
	for b in CityData.BUILDINGS:
		if b.kind == "school" or b.kind == "hospital":
			var q := Landmarks.plot(b)
			var at := locate(q[0] + Vector2.DOWN.rotated(deg_to_rad(b.get("turn", 0.0))) * q[2].y)
			if at.dist < 25.0:
				edges[at.edge].set("school" if b.kind == "school" else "clinic", true)

const FENCE := 5.0                  ## metres between the airport and the end of a lane
## Where a stretch of lane goes into the airport's grounds and out again.
func _fence(p: Vector2, q: Vector2) -> Array:
	var out := []
	var r := Airport.LAND.grow(FENCE)
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)].map(Airport.at)
	for i in 4:
		var x = Geometry2D.segment_intersects_segment(p, q, c[i], c[(i + 1) % 4])
		if x != null:
			out.append(x)
	return out

## The junction where a bridge begins, or -1 when the map has no road leading there.
func _foot(p: Vector2) -> int:
	var best := -1
	for n in nodes.size():
		if nodes[n].distance_to(p) < (7.0 if best < 0 else nodes[best].distance_to(p)):
			best = n
	return best

const SHORTEST := 40.0              ## no bridge is shorter than this between its feet

## Where the deck of a bridge starts and stops, or [] when it cannot be built.
func _approaches(i: int, r: Array, roads: Array) -> Array:
	var ends := [Vector2(r[1], r[2]), Vector2(r[3], r[4])]
	var out := []
	var ways := []
	for k in 2:
		var p: Vector2 = ends[k]
		var on := (ends[1 - k] as Vector2 - p).normalized()
		var arms := 0
		var half := 0.0
		var sharp := 1.0       ## how squarely it leaves the roads there
		var back := false
		for ri in roads.size():
			var pts: PackedVector2Array = roads[ri]
			for j in pts.size() - 1:
				if Geometry2D.get_closest_point_to_segment(p, pts[j], pts[j + 1]).distance_to(p) > 1.0:
					continue
				var d := (pts[j + 1] - pts[j]).normalized()
				var here := [pts[j].distance_to(p) > 1.0, pts[j + 1].distance_to(p) > 1.0]
				arms += int(here[0]) + int(here[1])
				half = maxf(half, HALF[CityData.ROADS[ri][1]])
				sharp = minf(sharp, absf(d.cross(on)))
				back = here[0] and on.dot(-d) > 0.5 or here[1] and on.dot(d) > 0.5 or back
		if arms == 0:
			unbuilt.append(["bridges", i, "%s does not reach a road" % r[0], p])
			return []
		if arms == 1 and not back:
			var start := _past_lanes(p, ends[1 - k], roads)
			out.append(start)
			if start != p:
				ways.append([p, start])
			continue
		if back and sharp < 0.4:
			unbuilt.append(["bridges", i, "%s leaves the road too sharply" % r[0], p])
			return []
		var foot := _past_lanes(p + on * (half / maxf(sharp, 0.4) + 7.0), ends[1 - k], roads)
		out.append(foot)
		ways.append([p, foot])
	if (out[1] - out[0]).dot(ends[1] - ends[0]) < 0.0 or out[0].distance_to(out[1]) < SHORTEST:
		unbuilt.append(["bridges", i, "%s is too short" % r[0], ends[0]])
		return []
	leads[i] = ways
	return out

## A dead end: nothing leaves it but the alley that leads there.
func blind(n: int) -> bool:
	return node_edges[n].size() == 1 and edges[node_edges[n][0]].type == CityData.ALLEY

## The way in to a dead end, as [junction, road], or [] when something branches off on the way.
func mouth(n: int) -> Array:
	var e := edges[node_edges[n][0]]
	var at := e.other(n)
	while node_edges[at].size() == 2:
		var on := edges[node_edges[at][0] if node_edges[at][0] != e.id else node_edges[at][1]]
		if on.name != e.name:
			break
		e = on
		at = e.other(at)
	for ei in node_edges[at]:
		if ei != e.id and edges[ei].name == e.name:
			return []
	return [at, e]

## A road too close to the foot of a bridge to pass under it crosses the way up to it instead:
## the foot moves on until the deck clears whatever is left.
func _past_lanes(foot: Vector2, to: Vector2, roads: Array) -> Vector2:
	for turn in 5:
		var e := Edge.new()
		e.pa = foot
		e.length = foot.distance_to(to)
		e.dir = (to - foot).normalized()
		e.deck = true
		e.bridge = true
		e.rush = RUSH[-1]
		e.foot_y = Terrain.h(foot)
		var next := 0.0
		for ri in roads.size():
			var pts: PackedVector2Array = roads[ri]
			for j in pts.size() - 1:
				var x = Geometry2D.segment_intersects_segment(foot, to, pts[j], pts[j + 1])
				if x == null:
					continue
				var s: float = (x - foot).length()
				var type: int = CityData.ROADS[ri][1]
				if s < e.length * 0.5 and s > 0.5 and e.lift(s) - Terrain.h(x) < CityData.HEADROOM[type] + 0.05:
					next = maxf(next, s + HALF[type] + 6.0)
		if next == 0.0:
			break
		foot += e.dir * next
	return foot

const RUSH := [1.0, 0.85, 0.72]

func _span(i: int, a: int, b: int) -> void:
	if a < 0 or b < 0:
		return
	for ei in node_edges[a]:
		var e := edges[ei]
		if e.other(a) == b and e.name == CityData.BRIDGES[i][0]:
			spans[i] = e
			e.style = CityData.BRIDGES[i][5]
			e.deck = true
			e.bridge = true
			e.foot_y = Terrain.h(e.pa)
			e.foot_z = Terrain.h(e.pb)
			e.low.fill(0.0)
			e.lowest = 0.0
			e.high = true
			e.steep = true
			for r: float in RUSH:
				e.rush = r
				if CityData.too_low(self, e).is_empty():
					break
			feet[a] = true
			feet[b] = true

## Carries the straightest avenue through a junction over the top of it. The
## avenue is cut at both feet of the bridge; nothing happens if there is no room.
func _flyover(road: String, near_to: Vector2, under := false) -> void:
	var x := -1
	for n in nodes.size():
		if nodes[n].distance_to(near_to) < 15.0:
			x = n
	if x < 0:
		return
	var best := []
	for i in node_edges[x]:
		for j in node_edges[x]:
			if i >= j or edges[i].type != CityData.AVENUE or edges[j].type != CityData.AVENUE or edges[i].name == edges[j].name and edges[i].length < 1.0:
				continue
			var d0 := (nodes[edges[i].other(x)] - nodes[x]).normalized()
			var d1 := (nodes[edges[j].other(x)] - nodes[x]).normalized()
			if d0.dot(d1) < -0.85 and (best.is_empty() or d0.dot(d1) < best[2]) and road.contains(edges[i].name) :
				best = [edges[i], edges[j], d0.dot(d1)]
	if best.is_empty():
		return
	var reach := minf(60.0, minf(best[0].length, best[1].length) - 12.0)
	if reach < 38.0:
		return
	var ends := []
	for k in 2:
		var e: Edge = best[k]
		var far := e.other(x)
		var foot := nodes.size()
		nodes.append(nodes[x] + (nodes[far] - nodes[x]).normalized() * reach)
		node_edges.append(PackedInt32Array())
		var list: PackedInt32Array = node_edges[far]
		list.remove_at(list.find(e.id))
		node_edges[far] = list
		if e.a == x:
			e.b = foot
		else:
			e.a = foot
		_fit(e)
		e.inner = DECK_HALF + 1.0
		node_edges[foot].append(e.id)
		_add_edge(foot, far, e.type, e.name)
		feet[foot] = true
		ends.append(foot)
	_add_edge(ends[0], ends[1], CityData.AVENUE, road.get_slice("|", 1))
	var deck := edges[-1]
	deck.deck = true
	deck.under = under
	deck.half = DECK_HALF
	deck.low.fill(0.0)
	deck.lowest = 0.0
	deck.ramp = deck.length * 0.5 - 9.0
	var lean := (nodes[x] - deck.pa).dot(deck.right) / (nodes[x] - deck.pa).dot(deck.dir)
	if absf(lean) > 0.08: # less than that is within the width of the ramps
		deck.bow = lean
	deck.base = minf(Terrain.h(deck.pa), Terrain.h(deck.pb))
	deck.high = true
	deck.steep = true

## Keeps the largest piece of the network, so nobody lives where you cannot ride.
func _drop_islands() -> void:
	var piece := PackedInt32Array()
	piece.resize(nodes.size())
	piece.fill(-1)
	var sizes := []
	for n in nodes.size():
		if piece[n] >= 0:
			continue
		var open := [n]
		piece[n] = sizes.size()
		var count := 0
		while not open.is_empty():
			var u: int = open.pop_back()
			count += 1
			for ei in node_edges[u]:
				var w := edges[ei].other(u)
				if piece[w] < 0:
					piece[w] = sizes.size()
					open.append(w)
		sizes.append(count)
	if sizes.size() < 2:
		return
	var main := sizes.find(sizes.max())
	var was_nodes := nodes
	var was_edges := edges
	nodes = PackedVector2Array()
	node_edges = []
	edges = []
	var id := {}
	for n in was_nodes.size():
		if piece[n] == main:
			id[n] = nodes.size()
			nodes.append(was_nodes[n])
			node_edges.append(PackedInt32Array())
	var told := {}
	for e in was_edges:
		if piece[e.a] == main:
			_add_edge(id[e.a], id[e.b], e.type, e.name)
		elif not told.has(e.name):
			told[e.name] = true
			for i in CityData.ROADS.size():
				if CityData.ROADS[i][0] == e.name:
					islands.append([i, (e.pa + e.pb) * 0.5])

func _snap_ends(roads: Array) -> void:
	for ri in roads.size():
		var pts: PackedVector2Array = roads[ri]
		for e in [0, pts.size() - 1]:
			if CityData.BRIDGES.any(func(r): return pts[e].distance_to(Vector2(r[1], r[2])) < 1.0 or pts[e].distance_to(Vector2(r[3], r[4])) < 1.0):
				continue
			var best := 14.0
			var target := pts[e]
			for rj in roads.size():
				if rj == ri:
					continue
				var o: PackedVector2Array = roads[rj]
				for j in o.size() - 1:
					var c := Geometry2D.get_closest_point_to_segment(pts[e], o[j], o[j + 1])
					var d := c.distance_to(pts[e])
					if d < best:
						best = d
						target = c
			pts[e] = target
		roads[ri] = pts

func _cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2):
	var x = Geometry2D.segment_intersects_segment(a, b, c, d)
	if x != null:
		return x
	# T junctions whose end lies on the other segment within rounding error
	for p in [c, d]:
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < 0.6:
			return q
	return null

func _node(p: Vector2) -> int:
	for i in nodes.size():
		if nodes[i].distance_squared_to(p) < 49.0:
			return i
	nodes.append(p)
	node_edges.append(PackedInt32Array())
	return nodes.size() - 1

func _add_edge(a: int, b: int, type: int, road: String) -> void:
	var e := Edge.new()
	e.id = edges.size()
	e.a = a
	e.b = b
	e.type = type
	e.name = road
	_fit(e)
	e.rail = road.ends_with("Đường Tàu")
	edges.append(e)
	node_edges[a].append(e.id)
	node_edges[b].append(e.id)

## Works out where a road runs from the junctions at its ends.
func _fit(e: Edge) -> void:
	e.pa = nodes[e.a]
	e.pb = nodes[e.b]
	e.length = e.pa.distance_to(e.pb)
	e.dir = (e.pb - e.pa) / e.length
	e.right = Vector2(-e.dir.y, e.dir.x)
	e.half = HEM if e.narrow() else HALF[e.type]
	e.lowest = 0.0
	for i in 3:
		e.low[i] = Weather.bowl(e.at(e.length * (i * 2 + 1) / 6.0))
		e.lowest = maxf(e.lowest, e.low[i])
	var up := []
	for i in ceili(e.length / 6.0) + 1:
		for lat in [-e.half, 0.0, e.half]:
			up.append(Terrain.h(e.at(minf(i * 6.0, e.length), lat)))
	e.high = up.max() > 0.0
	e.steep = up.max() - up.min() > 0.002

func _finish() -> void:
	node_trim.resize(nodes.size())
	for n in nodes.size():
		var trim := 1.0
		var avenues := 0
		var wide := 0
		var axis := Vector2.ZERO
		for ei in node_edges[n]:
			var e := edges[ei]
			if e.deck:
				continue
			trim = maxf(trim, e.half + 1.0)
			if e.type >= CityData.STREET:
				wide += 1
			if e.type == CityData.AVENUE:
				avenues += 1
				if axis == Vector2.ZERO:
					axis = e.dir
		node_trim[n] = 5.0 if feet.has(n) else trim
		if avenues >= 1 and wide >= 3 and node_edges[n].size() >= 3:
			signals[n] = axis
			if avenues >= 3:
				big[n] = true
	_thin_lights()
	for n in nodes.size():
		_part_ways(n)
	for n in big.keys(): # no room on any of its arms
		if Array(node_edges[n]).all(func(ei): return stop_back(n, edges[ei]) == free_of(n, edges[ei])):
			big.erase(n)
	for e in streets:
		var box := Rect2(e.pa, Vector2.ZERO).expand(e.pb).grow(30.0)
		for cx in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
			for cy in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
				var k := Vector2i(cx, cy)
				if not _grid.has(k):
					_grid[k] = PackedInt32Array()
				_grid[k].append(e.id)

const TEE_GAP := 120.0             ## a T junction has lights only if no others stand this close

## Crossroads keep their lights. Of the T junctions near one another only the busiest does, and none near a crossroads.
func _thin_lights() -> void:
	var tees := []
	var kept := []
	for n: int in signals:
		var arms := 0
		var weight := 0
		for ei in node_edges[n]:
			if edges[ei].type > 0 and not edges[ei].deck:
				arms += 1
				weight += edges[ei].type
		if arms > 3 or feet.has(n) or Array(node_edges[n]).any(func(i): return edges[i].deck):
			kept.append(n)
		else:
			tees.append([weight, n])
	tees.sort_custom(func(a, b): return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	for t in tees:
		if t[0] < 5 or kept.any(func(k): return nodes[k].distance_to(nodes[t[1]]) < TEE_GAP):
			signals.erase(t[1])
			big.erase(t[1])
		else:
			kept.append(t[1])

## How far before the edge of junction `n` traffic on `e` waits: behind the zebra crossing, if there is one.
const ZEBRA := 3.3
func stop_back(n: int, e: Edge) -> float:
	var room := e.length - node_trim[e.a] - node_trim[e.b] - e.clear[0] - e.clear[1]
	return free_of(n, e) + (ZEBRA if big.has(n) and e.type > 0 and room > 16.0 else 0.0)

func free_of(n: int, e: Edge) -> float:
	return e.clear[0 if n == e.a else 1]

## Where two roads meet at a sharp angle they share tarmac well past the junction.
## Lines, crossings and waiting traffic keep back to where each is on its own.
func _part_ways(n: int) -> void:
	var arms: Array = Array(node_edges[n]).map(func(i): return edges[i]).filter(func(e): return e.type > 0 and not e.deck)
	for e: Edge in arms:
		var way := e.dir if e.a == n else -e.dir
		var most := 0.0
		for o: Edge in arms:
			var t := absf(way.angle_to(o.dir if o.a == n else -o.dir))
			if o != e and t > 0.05 and t < PI * 0.5:
				most = maxf(most, (o.half + e.half * cos(t)) / sin(t) + 0.6 - node_trim[n])
		e.clear[0 if e.a == n else 1] = clampf(most, 0.0, maxf(0.0, e.length * 0.4 - node_trim[n]))

## Daily conditions: road-level hotspots and police checkpoints.
func roll_day(rng: RandomNumberGenerator) -> void:
	for e in edges:
		e.hot = rng.randf_range(-0.12, 0.12)
		if e.type != CityData.ALLEY and rng.randf() < 0.13:
			e.hot = rng.randf_range(0.35, 0.6)
	police.clear()
	var keys := signals.keys()
	while police.size() < mini(CHECKPOINTS, keys.size()):
		police[keys[rng.randi() % keys.size()]] = true

## What the calendar does to the roads.
func set_events(events: Array, gathering := {}) -> void:
	gather = [gathering.get("from", 0.0), gathering.get("to", 0.0)]
	rush = 0.18 if "rush" in events else 0.0
	quiet = 0.25 if "tet" in events else 1.0
	kick_off = Calendar.KICK_OFF if "football" in events else -1.0
	for e in edges:
		e.shut = e.closed or "walking" in events and e.name in Calendar.LAKE_ROADS
		e.extra = 0.45 if "midautumn" in events and e.name in Calendar.LANTERN_ROADS else 0.0
		e.crowd = not gathering.is_empty() and e.name == gathering.street
		e.party = e.type > 0 and ((e.pa + e.pb) * 0.5).distance_to(Vector2(60, 30)) < 340.0

func gathered(minute: float) -> bool:
	return minute >= gather[0] and minute < gather[1]

func congestion(e: Edge, minute: float, live := true) -> float:
	var peak := exp(-pow((minute - 485.0) / 65.0, 2.0)) + exp(-pow((minute - 1055.0) / 70.0, 2.0))
	var c := 0.06 + 0.1 * peak
	if e.type == CityData.AVENUE:
		c = 0.24 + 0.55 * peak
	elif e.type == CityData.STREET:
		c = 0.2 + 0.36 * peak
	if live:
		c += e.hot
	if minute > 1200.0: # the city goes to bed
		c *= lerpf(1.0, 0.3, smoothstep(1200.0, 1290.0, minute))
	if e.school:
		c += 0.5 * Civic.waiting(minute)
	elif e.clinic:
		c += 0.22 if minute < 1260.0 else 0.1
	if not ordinary and e.type > 0:
		c = (c + rush + e.extra) * quiet
		if e.crowd and gathered(minute):
			c += News.PACKED
		if kick_off > 0.0 and minute > kick_off - 10.0:
			if minute < Calendar.FULL_TIME: # everyone is watching
				c *= 0.35
			elif e.party:
				c += 0.5 * (1.0 - smoothstep(Calendar.PARTY_OVER - 50.0, Calendar.PARTY_OVER, minute))
	return clampf(c, 0.0, 0.95)

func drive_speed(e: Edge, minute: float, live := true) -> float:
	var v: float = FLOW[e.type] * (1.0 - 0.62 * congestion(e, minute, live))
	if e.shut and not e.closed and not ordinary: # so that routes go round
		v *= 0.12
	if weather:
		v *= 1.0 - 0.1 * weather.rain(minute)
		var water := weather.water(minute)
		if e.lowest + water > 1.0:
			var slow := 0.0
			for low in e.low:
				slow += 1.0 / Weather.wade(Weather.depth(low, water))
			v *= 3.0 / slow
	return v

## Metres of water at the deepest point of a road.
func flooded(e: Edge, minute: float) -> float:
	return Weather.depth(e.lowest, weather.water(minute)) if weather else 0.0

## Signal state for traffic entering node n from edge e: 0 green, 1 yellow, 2 red.
func signal_state(n: int, e: Edge, clock: float) -> int:
	if not signals.has(n):
		return 0
	var t := fposmod(clock + n * 3.7, CYCLE)
	var first := absf(e.dir.dot(signals[n])) > 0.7
	if not first:
		t = fposmod(t + CYCLE * 0.5, CYCLE)
	if t < CYCLE * 0.5 - 3.0:
		return 0
	return 1 if t < CYCLE * 0.5 - 1.0 else 2

## Ids of the roads within 30 m or so of a spot.
func near(p: Vector2) -> PackedInt32Array:
	return _grid.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), PackedInt32Array())

## Height of the surface at a spot: the ground, or the flyover with that id.
func height(p: Vector2, deck := -1) -> float:
	if deck < 0:
		return Terrain.h(p)
	var e := edges[deck]
	return e.top((p - e.pa).dot(e.dir))

## Which flyover you are on after moving to p, or -1 for the ground. You get on
## and off at its feet; in between, the parapets and the drop keep you there.
func deck_at(p: Vector2, was: int) -> int:
	if was >= 0:
		var s := (p - edges[was].pa).dot(edges[was].dir)
		return was if s > 0.4 and s < edges[was].length - 0.4 else -1
	for e in decks:
		var d := p - e.pa
		var s := d.dot(e.dir)
		if absf(e.lat_of(p)) < e.half and ((s > 0.4 and s < 3.6) or (s < e.length - 0.4 and s > e.length - 3.6)):
			return e.id
	return -1

## Nearest road position on the ground: {edge, s, dist, lat}
func locate(p: Vector2) -> Dictionary:
	var pool = _grid.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)))
	var best := {"edge": 0, "s": 0.0, "dist": INF, "lat": 0.0}
	if pool == null: # far from any road: look once which ones can be nearest from here
		var k := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
		if not _far.has(k):
			var mid := (Vector2(k) + Vector2(0.5, 0.5)) * CELL
			var gap := PackedFloat32Array()
			for e in edges:
				gap.append(Geometry2D.get_closest_point_to_segment(mid, e.pa, e.pb).distance_to(mid))
			var least: float = Array(gap).min() + CELL * 1.5 + 3.0
			_far[k] = range(edges.size()).filter(func(i): return gap[i] <= least)
		pool = _far[k]
	for ei in pool:
		var e := edges[ei]
		var s := clampf((p - e.pa).dot(e.dir), 0.0, e.length)
		var d := p.distance_to(e.pa + e.dir * s)
		# wider roads win when inside a junction
		var score := d - e.half * 0.3
		if score < best.dist:
			best = {"edge": ei, "s": s, "dist": score, "lat": (p - e.pa).dot(e.right)}
	best.dist += edges[best.edge].half * 0.3
	return best

## Seconds to every node from a location.
var shy := []                      ## the auto-player's dislike of [alleys, streets, avenues, rails and flyovers]; empty for everyone else

func explore(loc: Dictionary, minute: float, speed_mult := 1.0, live := true) -> Dictionary:
	var n := nodes.size()
	var cost := PackedFloat32Array()
	var prev := PackedInt32Array()
	var via := PackedInt32Array()
	var done := PackedByteArray()
	cost.resize(n)
	cost.fill(INF)
	prev.resize(n)
	prev.fill(-1)
	via.resize(n)
	via.fill(-1)
	done.resize(n)
	var e0 := edges[loc.edge]
	var v0 := drive_speed(e0, minute, live) * speed_mult
	cost[e0.a] = loc.s / v0
	cost[e0.b] = (e0.length - loc.s) / v0
	var open: Array[int] = [e0.a, e0.b]
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if cost[open[i]] < cost[open[bi]]:
				bi = i
		var u: int = open[bi]
		open[bi] = open[-1]
		open.pop_back()
		if done[u]:
			continue
		done[u] = 1
		var wait := SIGNAL_WAIT if signals.has(u) else 0.4
		for ei in node_edges[u]:
			var e := edges[ei]
			var w := e.other(u)
			if done[w] or e.closed:
				continue
			var c: float = cost[u] + wait + e.length / (drive_speed(e, minute, live) * speed_mult) * (1.0 if shy.is_empty() else shy[3 if e.rail or e.deck and not e.bridge else e.type])
			if c < cost[w]:
				cost[w] = c
				prev[w] = u
				via[w] = ei
				open.append(w)
	return {"from": loc, "cost": cost, "prev": prev, "via": via, "minute": minute, "mult": speed_mult, "live": live}

func time_to(x: Dictionary, to: Dictionary) -> float:
	var e := edges[to.edge]
	var v: float = drive_speed(e, x.minute, x.live) * x.mult
	var t := minf(x.cost[e.a] + to.s / v, x.cost[e.b] + (e.length - to.s) / v)
	if x.from.edge == to.edge:
		t = minf(t, absf(x.from.s - to.s) / v)
	return t

## Full path: {points, edges, nodes, time, dist}
func path_to(x: Dictionary, to: Dictionary) -> Dictionary:
	var e := edges[to.edge]
	var v: float = drive_speed(e, x.minute, x.live) * x.mult
	var ta: float = x.cost[e.a] + to.s / v
	var tb: float = x.cost[e.b] + (e.length - to.s) / v
	var start: Vector2 = edges[x.from.edge].at(x.from.s)
	var goal := e.at(to.s)
	var pts := PackedVector2Array()
	var ns: Array[int] = []
	var es: Array[int] = []
	var t := minf(ta, tb)
	if x.from.edge == to.edge and absf(x.from.s - to.s) / v <= t:
		t = absf(x.from.s - to.s) / v
		es.append(to.edge)
	else:
		es.append(to.edge)
		var u: int = e.a if ta <= tb else e.b
		while u != -1:
			ns.push_front(u)
			es.push_front(x.via[u] if x.via[u] != -1 else x.from.edge)
			u = x.prev[u]
	pts.append(start)
	for n in ns:
		pts.append(nodes[n])
	pts.append(goal)
	for i in range(es.size() - 1, -1, -1): # round the bend of a flyover
		var c := edges[es[i]]
		if c.bow != 0.0:
			var s0 := (pts[i] - c.pa).dot(c.dir)
			var s1 := (pts[i + 1] - c.pa).dot(c.dir)
			for j in range(int(absf(s1 - s0) / 6.0), 0, -1):
				pts.insert(i + 1, c.at(s0 + j * 6.0 * signf(s1 - s0)))
				es.insert(i, c.id)
	var d := 0.0
	for i in pts.size() - 1:
		d += pts[i].distance_to(pts[i + 1])
	return {"points": pts, "nodes": ns, "edges": es, "time": t, "dist": d}

func reachable_count() -> int:
	var x := explore({"edge": 0, "s": 0.0}, 600.0)
	var c := 0
	for v in x.cost:
		if v < INF:
			c += 1
	return c
