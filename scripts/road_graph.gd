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
const RING := 17.0                   ## a roundabout: from its middle to the outer kerb,
const ISLAND := 7.0                  ## and to the kerb of the island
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
	var dug := 0           ## roadworks today: 1 along one side, 2 all of it, see Roadworks
	var pit := Vector2.ZERO  ## from where to where they are, metres,
	var pit_side := 1.0    ## and on which side
	var pit_kind := 0      ## how much of it is dug up: Roadworks.LANE, HALF or MIDDLE
	var detour := 0.0      ## the traffic that comes this way because of others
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
	var hill := false      ## in the mountains, see TamDao
	var bridge := false    ## a deck over the river: as wide as a street, from the dyke down to the far bank
	var lane := false      ## a bike lane on the railway bridge, see LongBien,
	var one := false       ## ridden from a to b only
	var foot_y := 0.0      ## how high its near end stands,
	var foot_z := 0.0      ## and its far end
	var rush := 1.0        ## below 1 it climbs in a shorter run, to pass over a lane near its end
	var style := 0         ## how it is built: CityData.PLAIN and so on
	var gaps := PackedFloat32Array([-INF, -INF, -INF, -INF]) ## where a bridge's walls begin, in metres from its foot: left and right at a, left and right at b. Later on the inside of a bend, where the road needs the room
	var clear := PackedFloat32Array([0.0, 0.0]) ## metres past the edge of the junction at a and b before it is free of the roads beside it
	var base := 0.0        ## how high the ground is where a flyover stands
	var bow := 0.0         ## where the road below bends: how steeply a flyover's ramps lean to its right, off the straight line between its feet
	var ramp := 1.0        ## metres each end of a flyover takes to climb
	var inner := 0.0       ## traffic keeps this far from the middle, where a ramp stands or a canal runs
	var canal := false     ## a canal, see Canal: whoever wants to be on the other side goes round by the next bridge
	var high := false      ## some of it lies on the embankment
	var steep := false     ## and it goes up or down
	## Nobody can be called to a spot on it today.
	func barred() -> bool:
		return shut or dug > 0
	## How far from the middle there is road on that side.
	func room(s: float, side: float) -> float:
		if dug != 1 or pit_kind == Roadworks.MIDDLE or side * pit_side < 0.0 or s < pit.x - 1.0 or s > pit.y + 1.0:
			return half
		return 0.0 if pit_kind == Roadworks.HALF else Roadworks.PIT[type]
	## And how far out it begins.
	func core(s: float) -> float:
		return Roadworks.MID[type] + 0.5 if dug == 1 and pit_kind == Roadworks.MIDDLE and s > pit.x - 3.0 and s < pit.y + 3.0 else 0.0
	## Where everybody has to share the other half of the road, so that nobody is on the wrong side.
	func shared(s: float) -> bool:
		return dug == 1 and pit_kind == Roadworks.HALF and s > pit.x - Roadworks.LONG - 4.0 and s < pit.y + Roadworks.LONG + 4.0
	## Height of a flyover's deck above the ground, eased in at both ends of the ramp.
	func lift(s: float) -> float:
		if not deck:
			return 0.0
		if lane:
			return LongBien.lift(self, s)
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
var hills: Array[Edge] = []     ## the mountain roads are kept apart: nothing is built or planned along them that belongs in a city
var ground: Array[Edge] = []    ## streets and mountain roads
var feet := {}                  ## nodes where a flyover meets the ground
var signals := {}         ## node -> axis Vector2 of phase group 0
var big := {}             ## signals where avenues cross: these have zebra crossings
var rings := {}           ## roundabouts: node -> true. Traffic goes round these anticlockwise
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
	var lanes := LongBien.ways()
	for lane in lanes:
		for way in [lane[0], lane[2]]:
			roads.append(PackedVector2Array(way))
			kinds.append([LongBien.ROAD, CityData.ALLEY])
	var taken := {}
	for ri in roads.size():
		var pts: PackedVector2Array = roads[ri]
		for i in pts.size() - 1:
			var p := pts[i]
			var q := pts[i + 1]
			var cuts := [[0.0, p], [1.0, q]]
			for track in [[Vector2(Train.LAND, Train.EAST[-1].y), Train.EAST[-1]], [Vector2(Train.LINE[-1].x, Train.DOWN), Train.LINE[-1]]]:
				var over = _cross(p, q, track[0], track[1]) # a level crossing needs a junction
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
			if kinds[ri][1] == CityData.ALLEY:
				cuts = cuts.filter(func(c): return not Airport.holds(c[1], FENCE - 0.1))
				if cuts.size() < 2:
					continue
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
	LongBien.raise(self, lanes)
	_drop_islands()
	for i in feet_at.size():
		if not feet_at[i].is_empty():
			_span(i, _foot(feet_at[i][0]), _foot(feet_at[i][1]))
			if not spans.has(i):
				unbuilt.append(["bridges", i, "%s is not joined to the rest" % CityData.BRIDGES[i][0], feet_at[i][0]])
	for f in CityData.FLYOVERS:
		if f.size() > 3:
			_long_flyover(f[0], Vector2(f[1], f[2]), [Vector2(f[3], f[4]), Vector2(f[5], f[6])], f[7])
		else:
			_flyover(f[0], Vector2(f[1], f[2]))
	for f in CityData.TUNNELS:
		if f.size() > 3:
			_long_tunnel(f[0], Vector2(f[1], f[2]), Vector2(f[3], f[4]))
		else:
			_flyover(f[0], Vector2(f[1], f[2]), true)
	TamDao.join(self)
	for e in edges:
		(decks if e.deck else hills if e.hill else streets).append(e)
	ground = streets + hills
	_finish()
	for e in decks:
		if e.under:
			e.cover = Tunnel.roof(self, e)
	for e in streets:
		if e.name in CityData.CANALS and e.type == CityData.AVENUE and e.inner == 0.0 and not e.high:
			e.canal = true
			e.inner = Canal.INNER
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
	_raise_deck(road, [x, x], best, under)

## A tunnel under two junctions close to each other, or a junction and a level crossing.
func _long_tunnel(road: String, first: Vector2, last: Vector2) -> void:
	var at := [-1, -1]
	for n in nodes.size():
		for k in 2:
			if nodes[n].distance_to([first, last][k]) < 6.0 and node_edges[n].size() > 2:
				at[k] = n
	if at[0] < 0 or at[1] < 0:
		return
	var between: Edge = null
	for i in node_edges[at[0]]:
		if edges[i].other(at[0]) == at[1]:
			between = edges[i]
	if between == null or between.type != CityData.AVENUE:
		return
	var on := (nodes[at[1]] - nodes[at[0]]).normalized()
	var arms := [null, null]
	for k in 2:
		for i in node_edges[at[k]]:
			var e := edges[i]
			var d := (nodes[e.other(at[k])] - nodes[at[k]]).normalized()
			if e != between and e.type == CityData.AVENUE and road.contains(e.name) and d.dot(-on if k == 0 else on) > 0.9:
				arms[k] = e
	if arms[0] != null and arms[1] != null:
		_raise_deck(road, at, arms, true)

## A flyover over several junctions of a straight avenue, with its feet where they are told to be.
func _long_flyover(road: String, over: Vector2, foot_at: Array, climb: float) -> void:
	var x := -1
	for n in nodes.size():
		if nodes[n].distance_to(over) < 6.0 and node_edges[n].size() > 2:
			x = n
	if x < 0:
		return
	var arms := [[], []] # the stretches it runs above, from the junction outwards
	for k in 2:
		var on: Vector2 = (foot_at[k] - nodes[x]).normalized()
		var far: float = foot_at[k].distance_to(nodes[x])
		var n := x
		while true:
			var next: Edge = null
			for i in node_edges[n]:
				var e := edges[i]
				if e.type == CityData.AVENUE and road.contains(e.name) and not e.deck and e.inner == 0.0 and (nodes[e.other(n)] - nodes[n]).normalized().dot(on) > 0.998:
					next = e
			if next == null:
				return
			arms[k].append([next, n])
			n = next.other(n)
			var gone := nodes[n].distance_to(nodes[x])
			if gone > far + 9.0:
				break
			if gone > far - 9.0: # a junction at its foot
				return
	var ends := []
	for k in 2:
		for i in arms[k].size() - 1:
			arms[k][i][0].inner = DECK_HALF + 1.0
		var last: Array = arms[k][-1]
		ends.append(_foot_on(last[0], last[1], foot_at[k].distance_to(nodes[last[1]])))
	_lay_deck(road, ends, over, false)
	edges[-1].ramp = climb

## Cuts the avenue at both feet and lays the deck: `at` the junctions it crosses first and last, `best` the arms that lead away from them.
func _raise_deck(road: String, at: Array, best: Array, under: bool) -> void:
	var reach := minf(60.0, minf(best[0].length, best[1].length) - 12.0)
	if reach < 38.0:
		return
	var ends := []
	for k in 2:
		ends.append(_foot_on(best[k], at[k], reach))
	_lay_deck(road, ends, (nodes[at[0]] + nodes[at[1]]) * 0.5, under)

## Cuts a road `reach` metres from its end at node x, where a deck comes down.
func _foot_on(e: Edge, x: int, reach: float) -> int:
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
	return foot

func _lay_deck(road: String, ends: Array, mid: Vector2, under: bool) -> void:
	_add_edge(ends[0], ends[1], CityData.AVENUE, road.get_slice("|", 1))
	var deck := edges[-1]
	deck.deck = true
	deck.under = under
	deck.half = DECK_HALF
	deck.low.fill(0.0)
	deck.lowest = 0.0
	deck.ramp = deck.length * 0.5 - 9.0
	var lean := (mid - deck.pa).dot(deck.right) / (mid - deck.pa).dot(deck.dir)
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
		if wide >= 3 and not feet.has(n) and CityData.ROUNDABOUTS.any(func(q): return nodes[n].distance_to(Vector2(q[0], q[1])) < 4.0) and Array(node_edges[n]).all(func(i): return edges[i].length > RING + 10.0):
			rings[n] = true
			node_trim[n] = RING
			continue # nobody needs lights there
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
	for e in ground:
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

## Whether the lines of `e` run on through junction `n`: where a road goes straight on, or bends, and no more
## than one other joins it. Alleys never break a line.
const STRAIGHT := 1.0              ## radians a road may bend and still be the same one
func through(n: int, e: Edge) -> bool:
	if rings.has(n):
		return false
	var arms: Array = Array(node_edges[n]).map(func(i): return edges[i]).filter(func(o): return o.type > 0 and (not o.deck or o.bridge))
	if arms.size() < 2 or arms.size() > 3:
		return false
	var best := STRAIGHT
	var pair := []
	for i in arms.size():
		for j in i:
			var p: Edge = arms[i]
			var q: Edge = arms[j]
			var bend := absf((p.dir if p.b == n else -p.dir).angle_to(q.dir if q.a == n else -q.dir)) + (0.3 if p.type != q.type and arms.size() > 2 else 0.0)
			if bend < best:
				best = bend
				pair = [p, q]
	return e in pair and not pair.any(func(o): return o.canal or o.deck)

## From where to where along `e` its lines are painted, in metres: up to the stop line where there is one, else
## to the edge of the junction, and right through where the road goes on. A zebra crossing makes a gap.
func lines(e: Edge) -> Array:
	if e.type == CityData.ALLEY or e.canal: # the water is the middle line
		return []
	var out := []
	var span := [0.0, 0.0]
	for i in 2:
		var n: int = [e.a, e.b][i]
		var on := node_trim[n] + free_of(n, e)
		var back := node_trim[n] + stop_back(n, e)
		var lit := signals.has(n)
		var goes := through(n, e)
		if not goes and not lit: # a side road's line comes right up to the road it joins, however wide its own mouth
			for ei in node_edges[n]:
				var o := edges[ei]
				if o != e and through(n, o):
					on = minf(on, o.half / maxf(absf(o.dir.cross(e.dir)), 0.3))
		var zebra := lit and back > on
		span[i] = 0.0 if goes and not zebra else back + 0.65 if lit else on + 0.6
		if goes and zebra:
			out.append(Vector2(0.0, on + 0.5) if i == 0 else Vector2(e.length - on - 0.5, e.length))
	if e.length - span[1] - span[0] > 0.5:
		out.append(Vector2(span[0], e.length - span[1]))
	return out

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
		e.dug = 0
		e.detour = 0.0
		e.extra = 0.45 if "midautumn" in events and e.name in Calendar.LANTERN_ROADS else 0.22 if "rush" in events and e.name in Calendar.BLOSSOM_ROADS else 0.0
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
	if not ordinary:
		c += e.detour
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
	if e.lane: # no side streets and nobody coming
		v *= 1.35
	if e.hill:
		v *= 0.85 - minf(0.4, TamDao.steep(e) * 2.2)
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
	var first := absf(e.dir.dot(signals[n])) > 0.7
	var was := _cycle(n, first, clock)
	if not hacked.has(n):
		return was
	var h: Dictionary = hacked[n]
	var mine: bool = first == h.first
	if clock > h.until: # let go: the light changes back the way lights do
		return (1 if mine else 2) if was != (0 if mine else 2) else was
	if clock - h.since < CLEARS: # first the others get their yellow
		return was if mine else maxi(was, 1)
	return 0 if mine else 2

var hacked := {}                   ## lights the hacker's phone has turned: junction -> {"first", "since", "until"}
const CLEARS := 1.6                ## seconds until the other roads have stopped, and until it all goes back

## Turns the light at n green for whoever comes along e, and keeps it so.
func hack(n: int, e: Edge, clock: float) -> void:
	if signals.has(n) and (not hacked.has(n) or clock > hacked[n].until):
		hacked[n] = {"first": absf(e.dir.dot(signals[n])) > 0.7, "since": clock, "until": INF}

## Lets go of every light but that one.
func unhack(but: int, clock: float) -> void:
	for n in hacked.keys():
		if n != but and hacked[n].until == INF:
			hacked[n].until = clock
		elif clock > hacked[n].until + CLEARS:
			hacked.erase(n)

func _cycle(n: int, first: bool, clock: float) -> int:
	var t := fposmod(clock + n * 3.7, CYCLE)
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
	for n in rings: # all of the ring is road, whichever arm is nearest
		if p.distance_squared_to(nodes[n]) < RING * RING:
			var half: float = edges[best.edge].half
			best.dist = minf(best.dist, half * 0.5)
			best.lat = clampf(best.lat, -half + 2.2, half - 2.2)
	return best

## The way round a roundabout from one spot on or near its edge to another, `r` metres from the middle:
## in along `way_in`, anticlockwise round the island, and out along `way_out`.
func ring_way(n: int, from: Vector2, to: Vector2, r: float, way_in: Vector2, way_out: Vector2) -> PackedVector2Array:
	var c := nodes[n]
	var a0 := (from - c).angle()
	var sweep := fposmod(a0 - (to - c).angle(), TAU)
	var out := PackedVector2Array()
	var ease := 0.62
	if sweep < ease * 2.0 + 0.1: # the next arm: straight into the turn
		var reach := from.distance_to(to) * 0.4
		for i in 9:
			out.append(from.bezier_interpolate(from + way_in * reach, to - way_out * reach, to, i / 8.0))
		return out
	var on := func(a: float) -> Vector2: return c + Vector2.from_angle(a) * r
	var along := func(a: float) -> Vector2: return Vector2(sin(a), -cos(a))
	var p: Vector2 = on.call(a0 - ease)
	var q: Vector2 = on.call(a0 - sweep + ease)
	var h0 := from.distance_to(p) * 0.4
	var h1 := to.distance_to(q) * 0.4
	for i in 6:
		out.append(from.bezier_interpolate(from + way_in * h0, p - along.call(a0 - ease) * h0, p, i / 6.0))
	var steps := maxi(2, ceili((sweep - ease * 2.0) / 0.16))
	for i in steps:
		out.append(on.call(lerpf(a0 - ease, a0 - sweep + ease, float(i) / steps)))
	for i in 7:
		out.append(q.bezier_interpolate(q + along.call(a0 - sweep + ease) * h1, to - way_out * h1, to, i / 6.0))
	return out

## Seconds to every node from a location.
var cars := false                  ## looking for a way with four wheels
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
	if e0.lane: # no turning round on it
		cost[e0.a] = INF
		open = [e0.b]
	if e0.canal and absf(loc.get("lat", 0.0)) > 1.0: # only the way this side of the water goes
		var back: int = e0.a if loc.lat > 0.0 else e0.b
		cost[back] = INF
		open = [e0.other(back)]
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
			if done[w] or e.closed or e.one and (u != e.a or cars):
				continue
			var c: float = cost[u] + wait + e.length / (drive_speed(e, minute, live) * speed_mult) * (1.0 if shy.is_empty() else shy[3 if e.rail or e.deck and not e.bridge else e.type])
			if c < cost[w]:
				cost[w] = c
				prev[w] = u
				via[w] = ei
				open.append(w)
	return {"from": loc, "cost": cost, "prev": prev, "via": via, "minute": minute, "mult": speed_mult, "live": live}

## Whether you can ride straight from one spot to another on the same road: always, but for a canal in between.
func _same_bank(e: Edge, from: Dictionary, to: Dictionary) -> bool:
	var side: int = to.get("side", 0)
	if not e.canal or side == 0 or absf(from.get("lat", 0.0)) < 1.0:
		return true
	return from.lat * side > 0.0 and (to.s - from.s) * side > -8.0 # a little past it is no reason to go round again

## The points of a way with its stretches along a canal moved onto the right-hand lanes.
func beside_canals(path: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pts: PackedVector2Array = path.points
	for i in pts.size() - 1:
		var e := edges[path.edges[mini(i, path.edges.size() - 1)]]
		var d := pts[i + 1] - pts[i]
		if e.canal and d.length() > 1.0:
			var by := -d.normalized().orthogonal() * (e.inner + 1.6)
			var clear := minf(5.0, d.length() * 0.3)
			out.append(pts[i] + by + d.normalized() * clear)
			out.append(pts[i + 1] + by - d.normalized() * clear)
		else:
			out.append(pts[i])
			if i == pts.size() - 2:
				out.append(pts[i + 1])
	return out

func time_to(x: Dictionary, to: Dictionary) -> float:
	var e := edges[to.edge]
	var v: float = drive_speed(e, x.minute, x.live) * x.mult
	var t := minf(x.cost[e.a] + to.s / v, x.cost[e.b] + (e.length - to.s) / v)
	if e.canal and to.get("side", 0) != 0:
		t = x.cost[e.a] + to.s / v if to.side > 0 else x.cost[e.b] + (e.length - to.s) / v
	if x.from.edge == to.edge and _same_bank(e, x.from, to):
		t = minf(t, absf(x.from.s - to.s) / v)
	return t

## Full path: {points, edges, nodes, time, dist}
func path_to(x: Dictionary, to: Dictionary) -> Dictionary:
	var e := edges[to.edge]
	var v: float = drive_speed(e, x.minute, x.live) * x.mult
	var ta: float = x.cost[e.a] + to.s / v
	var tb: float = x.cost[e.b] + (e.length - to.s) / v
	if e.canal and to.get("side", 0) != 0: # come in on the side it is on
		if to.side > 0:
			tb = INF
		else:
			ta = INF
	var start: Vector2 = edges[x.from.edge].at(x.from.s)
	var goal := e.at(to.s)
	var pts := PackedVector2Array()
	var ns: Array[int] = []
	var es: Array[int] = []
	var t := minf(ta, tb)
	if x.from.edge == to.edge and _same_bank(e, x.from, to) and absf(x.from.s - to.s) / v <= t:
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
	for k in range(ns.size() - 1, -1, -1): # round the island, not over it
		if rings.has(ns[k]):
			var c := nodes[ns[k]]
			var d0 := (c - pts[k]).normalized()
			var d1 := (pts[k + 2] - c).normalized()
			var entry := c - d0 * minf(RING, c.distance_to(pts[k]))
			var leave := c + d1 * minf(RING, c.distance_to(pts[k + 2]))
			var way := ring_way(ns[k], entry, leave, 11.8, d0, d1)
			pts.remove_at(k + 1)
			for i in range(way.size() - 1, -1, -1):
				pts.insert(k + 1, way[i])
			for i in way.size() - 1:
				es.insert(k, es[k])
	for i in range(es.size() - 1, -1, -1): # round the bend of a flyover
		var c := edges[es[i]]
		if c.bow != 0.0:
			var s0 := (pts[i] - c.pa).dot(c.dir)
			var s1 := (pts[i + 1] - c.pa).dot(c.dir)
			for j in range(int(absf(s1 - s0) / 6.0), 0, -1):
				pts.insert(i + 1, c.at(s0 + j * 6.0 * signf(s1 - s0)))
				es.insert(i, c.id)
	if to.has("off"): # and on along the banks to someone out in the fields
		pts.append(to.stop)
		es.append(to.edge)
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
