class_name Traffic extends Node3D
## A bubble of living traffic around the player: swarms of motorbikes, cars,
## buses and people on foot. Rendered with one MultiMesh per model.

const BIKE := 0
const BIKE_LOAD := 1
const CAR := 2
const TAXI := 3
const TRUCK := 4
const BUS := 5
const BICYCLE := 6
const FLOWER_BIKE := 7
const XICH_LO := 8
const MODEL := ["bike", "bike_load", "car", "taxi", "truck", "bus", "bicycle", "bicycle_load", "xich_lo"]
## What each kind can look like: [model, share, own colours if any]. All fit in the space of a plain one.
const BODIES := {
	BIKE: [["bike", 0.12], ["solo", 0.13], ["tough", 0.015, ["23262e", "7a1f2a", "26456f"]], ["tough_2", 0.015, ["23262e", "7a1f2a", "26456f"]], ["outlaw", 0.015, ["23262e", "c2521c", "4b2f6b"]], ["outlaw_2", 0.015, ["23262e", "c2521c", "4b2f6b"]], ["bald", 0.015, ["23262e", "7a1f2a", "3b4a2c"]], ["bald_2", 0.015, ["23262e", "7a1f2a", "3b4a2c"]], ["mohawk", 0.015, ["23262e", "4b2f6b", "26456f"]], ["mohawk_2", 0.015, ["23262e", "4b2f6b", "26456f"]], ["cub", 0.13, ["3f8f86", "2c5b9b", "7a1f2a", "2f7d4b", "8d9299"]], ["vespa", 0.12, ["e8dcc6", "8fd3c4", "f0a8b8", "c8322d", "f2d64b", "7fb4e0"]], ["e_moto", 0.09, ["f3f5f4", "2f7de0", "c8322d", "26282f"]],
		["win", 0.09, ["23262e", "7a1f2a", "2f5d46"]], ["sport", 0.09, ["1f56c4", "d8322b", "26282f", "ff8a2b"]], ["family", 0.07], ["girls", 0.04, ["f3f5f4", "f0a8b8", "8fd3c4"]]],
	BIKE_LOAD: [["bike_load", 0.28], ["courier", 0.3, ["f07a2c", "e8c33a", "2f7de0", "d8322b"]], ["water", 0.13], ["gas", 0.1], ["crates", 0.1], ["kumquat", 0.09]],
	CAR: [["car", 0.2], ["hatch", 0.17], ["suv", 0.19], ["mpv", 0.12], ["pickup", 0.1], ["minivan", 0.1, ["e9e9e6", "c9ccd0", "2c5b9b"]], ["mini_ev", 0.08, ["f2d64b", "8fd3c4", "f0a8b8", "e9e9e6", "7fb4e0"]], ["jeep", 0.04, ["5b6b3a", "6f7a4a"]]],
	TAXI: [["taxi", 0.45], ["taxi_hatch", 0.3], ["taxi_mpv", 0.25]],
}
## The ones with a temper, in tank tops and tattoos: nobody else comes after you (see Trouble). On bikes, and on foot.
const TOUGHS := ["tough", "tough_2", "outlaw", "outlaw_2", "bald", "bald_2", "mohawk", "mohawk_2"] ## each with two sets of tattoos
const TOUGH_WALKERS := 0.1         ## share of the people on foot
const WALKERS := ["person", "hat", "vendor", "thug", "thug_helmet", "thug_bald", "thug_mohawk", "thug_2", "thug_helmet_2", "thug_bald_2", "thug_mohawk_2"]
const HALF_LEN := [0.95, 1.0, 2.05, 2.05, 2.7, 4.5, 0.9, 1.0, 1.3]
const ALLEY_LANE := 1.6   ## half the width left between the tables in an alley
const HALF_WID := [0.36, 0.5, 0.85, 0.85, 0.98, 1.15, 0.3, 0.45, 0.54]
const VMAX := [11.5, 9.0, 11.5, 12.0, 9.5, 9.0, 5.2, 4.2, 3.9]
## Turn indicators: how far out, how high, and how far to the front and the back they sit on each model.
const CORNERS := {
	"car": [0.82, 0.8, 1.96, 1.96], "hatch": [0.8, 0.76, 1.76, 1.76], "suv": [0.8, 0.94, 1.96, 1.96], "mpv": [0.8, 0.82, 1.99, 1.99], "pickup": [0.8, 0.86, 2.01, 2.01],
	"minivan": [0.8, 0.86, 1.91, 1.91], "mini_ev": [0.8, 0.82, 1.56, 1.56], "jeep": [0.8, 0.86, 1.76, 1.76], "taxi": [0.82, 0.8, 1.96, 1.96], "taxi_hatch": [0.8, 0.76, 1.76, 1.76],
	"taxi_mpv": [0.8, 0.82, 1.99, 1.99], "truck": [0.93, 0.98, 2.56, 2.86], "bus": [1.14, 1.05, 4.47, 4.47],
}
const SIGNAL_FROM := 24.0          ## metres before the junction that a driver decides where to go
const SIGNAL_EARLY := 0.5          ## share of turns they indicate in good time,
const SIGNAL_LATE := 0.2           ## and only once they are turning; the rest they do not bother
const BLINK := 0.72                ## seconds on and off
## Narrow enough for alleys and for weaving through gaps.
const LIGHT := [true, true, false, false, false, false, true, true, true]
## Share of [bicycles, flower sellers, xích lô] per district; the rest is motorised.
const PEDAL := [[0.08, 0.035, 0.07], [0.07, 0.025, 0.045], [0.08, 0.02, 0.004], [0.08, 0.02, 0.012], [0.08, 0.04, 0.01], [0.06, 0.015, 0.0], [0.08, 0.02, 0.004], [0.16, 0.05, 0.0], [0.26, 0.05, 0.0], [0.0, 0.0, 0.0]]
const HOODS := ["a8242a", "2c5b9b", "2f7d4b", "b8862e"]
const PAINTS := ["c8322d", "24262c", "e9e6df", "2c5b9b", "8d9299", "7a1f2a", "2f7d6b", "1fa351"]
const CAR_PAINTS := ["e9e9e6", "2a2c33", "9aa0a8", "7c1f24", "26456f", "d8d0bd", "c23a2b", "5a4636", "3f5f52"]
const SPAWN_MAX := 118.0
const DROP := 135.0
const MAX_AGENTS := 210
const MAX_WALKERS := 95
const PEOPLE := 46             ## on foot on an ordinary day; more on a walking street
const HASH := 10.0

class Agent:
	var kind: int
	var look := ""               ## which of BODIES, "" for the one model of its kind
	var edge: RoadGraph.Edge
	var fwd: bool
	var s: float
	var lat: float
	var want_lat: float
	var speed := 0.0
	var pos: Vector2
	var dir: Vector2
	var turning := false
	var c0: Vector2
	var c1: Vector2
	var c2: Vector2
	var c3: Vector2
	var u := 0.0
	var ulen := 1.0
	var arc := PackedVector2Array() ## the way round a roundabout, in even steps; empty at other junctions
	var next: RoadGraph.Edge
	var node := -1               ## the junction being crossed
	var plan: RoadGraph.Edge = null ## where a car means to go at the junction ahead,
	var plan_at := -1            ## which is this one
	var bend := 0                ## which way that turns: -1 left, 1 right
	var signals := 0             ## how it indicates this turn: 0 not at all, 1 late, 2 in good time
	var rethink := 0.0           ## how long it may be stuck before it looks for another way
	var after := 0.0             ## seconds the indicator stays on after the turn
	var next_lat: float
	var stuck := 0.0
	var ghost := 0.0             ## pushes in without waiting its turn, but never through anyone
	var flee := 0.0             ## on the rails with a train coming: squeezes out past anybody
	var back := 0.0              ## seconds left of backing out of a knot
	var bold: float
	var paint: Color
	var sway := 0.0
	var honk := 0.0
	var want := 4.0
	var blocked := false
	var dodge := 0.0
	var lift := 0.0              ## metres above the ground, on a flyover
	var held := false            ## waiting behind the rider
	var yielding := false        ## pulled over for an emergency vehicle
	var giving := 0.0            ## seconds until it looks again whether the junction is free of cars crossing its way
	var loose := false           ## off its line across a junction, picking its own way round what is there
	var want_dir := Vector2.ZERO
	var veer := 1.0              ## the side it went round last
	var over := 0.0              ## seconds it may still ride over the middle line, to pass something standing
	var hunted := false          ## off after the rider: Trouble steers it
	var fuming := false          ## about to be, and standing still
	var visiting := false        ## at a petrol station: Forecourt steers it
	var asked: Object = null     ## the last station it thought about
	var turn_in := 0            ## staggers the thinking across frames

class Walker:
	var edge: RoadGraph.Edge
	var s: float
	var lat: float
	var way: float
	var cross := 0.0
	var pos: Vector2
	var dir: Vector2
	var hop := Vector2.ZERO    ## how far they are off their line, see _walk
	var aside := Vector2.ZERO  ## where a jump clear is taking them
	var face := INF            ## which way the body is turned; follows dir
	var cloth: float
	var look: int              ## which of WALKERS: bareheaded, conical hat, hawker with a shoulder pole, and those with a temper
	var phase: float
	var alert := true          ## looks up in time to jump clear
	var fallen := 0.0          ## seconds left on the ground
	var hunted := false
	var fuming := false

var graph: RoadGraph
var train: Train              ## for its level crossings; may be missing in tests
var agents: Array[Agent] = []
var walkers: Array[Walker] = []
var player_pos := Vector2.ZERO
var player_vel := Vector2.ZERO
var player_dir := Vector2.UP
var holds := {}                ## junctions the police keep closed for a convoy -> the road that may still empty into it, or -1
var cleared := {}              ## roads a convoy comes along -> whether it goes from their a to their b
var urgent: Emergency = null   ## the ambulance, fire engine or police car on call that everybody makes room for
var chasers: Array = []        ## Trouble's police and angry riders on the move
var _paths := 0.0             ## metres of road near the rider that people walk along
var player_lift := 0.0
var player_half := Vector2.ZERO    ## how much longer and wider than a bike the player is, each way
var clock := 0.0
var rng := RandomNumberGenerator.new()
var _hash := {}
var _close := {}              ## agent -> the others near enough to touch, refreshed with its thinking
var _mm := {}                 ## model -> MultiMesh
var _walk_mm: Array[MultiMesh] = []
var fans := 0.0                ## share of riders waving a flag
var _flags: MultiMesh
var _blinks: MultiMesh
var _busy_edges: Array = []    ## walking streets and lantern streets close by
var _near_edges: Array = []
var _near_weight := 0.0
var _scan := 0.0
var _filling := true
var sight := 60.0             ## nobody appears closer than this
var _people := MAX_WALKERS       ## how many there should be on foot
var density := 1.0
var riders := 1.0               ## share of the usual motorbikes, bicycles and people on foot who go out in this weather
var drivers := 1.0              ## and of the cars, trucks and buses
const TWO_WHEELS := 0.8         ## share of the traffic that is on two wheels on a fine day
var livery := Color.TRANSPARENT ## your company's colour
var liveried := 0.0            ## share of loaded bikes that ride for it
var _tick := 0
var _knots := {}               ## junction -> vehicles standing in the middle of it
var in_view := false          ## the isometric camera sees all round the rider
var crowd := 0.0
var fills := 0                ## times the streets were emptied and filled again

func setup(g: RoadGraph) -> void:
	graph = g
	for m in MODEL:
		_mm[m] = _layer(m, MAX_AGENTS)
	for k in BODIES:
		for q in BODIES[k]:
			if not _mm.has(q[0]):
				_mm[q[0]] = _layer(q[0], MAX_AGENTS)
	for m in WALKERS:
		_walk_mm.append(_layer(m, MAX_WALKERS))
	_flags = _layer("fan_flag", MAX_AGENTS)
	_blinks = _layer("indicator", MAX_AGENTS * 2)

func _layer(model: String, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = Models.plain_colours() # the browser renderer paints them black without
	mm.use_custom_data = true
	mm.mesh = Models.get_mesh(model)
	mm.instance_count = n
	Models.whiten(mm)
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-1500, -5, -1500), Vector3(3000, 30, 3000))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Models.prop_material()
	add_child(mi)
	return mm

func refill() -> void:
	agents.clear()
	_close.clear()
	walkers.clear()
	fills += 1
	_filling = true
	_scan = 0.0

func step(dt: float, minute: float) -> void:
	clock += dt
	_tick += 1
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.5
		_scan_edges(minute)
	_populate(minute)
	_hash.clear()
	if _close.size() > agents.size() + 30: # some were taken away by others
		_close.clear()
	for a in agents:
		var k := Vector2i(floori(a.pos.x / HASH), floori(a.pos.y / HASH))
		if not _hash.has(k):
			_hash[k] = []
		_hash[k].append(a)
	_knots.clear()
	for a in agents:
		if a.turning and absf(a.speed) < 0.6:
			_knots[a.node] = _knots.get(a.node, 0) + (1 if LIGHT[a.kind] else 2)
	crowd = 0.0
	var over := agents.size() > mini(MAX_AGENTS, int(_near_weight * 0.2 * density * lerpf(drivers, riders, TWO_WHEELS))) + 6 and riders < 0.95
	for i in range(agents.size() - 1, -1, -1):
		var a := agents[i]
		if not a.hunted and not a.visiting:
			if (_tick + a.turn_in) % 3 == 0:
				_think(a, dt * 3.0, minute)
			_drive(a, dt)
		var d := a.pos.distance_squared_to(player_pos)
		if d < 900.0:
			crowd += 0.05
		if over and LIGHT[a.kind] and d > 2500.0 and not a.hunted and not a.visiting and (d > 9000.0 or (a.pos - player_pos).dot(player_dir) < 0.0 and not in_view): # they get home while you look the other way
			_close.erase(a)
			agents[i] = agents[-1]
			agents.pop_back()
			over = false
		elif d > DROP * DROP or (a.stuck > 9.0 and (d > 2500.0 or d > 700.0 and (a.pos - player_pos).dot(player_dir) < 0.0 and not in_view)):
			_close.erase(a)
			agents[i] = agents[-1]
			agents.pop_back()
	for i in range(walkers.size() - 1, -1, -1):
		var w := walkers[i]
		_walk(w, dt)
		var off := w.pos.distance_squared_to(player_pos)
		if off > 12000.0 or walkers.size() > _people + 4 and off > 1600.0 and ((w.pos - player_pos).dot(player_dir) < 0.0 and not in_view or off > 8000.0):
			walkers[i] = walkers[-1]
			walkers.pop_back()

## Nobody walks at the airport or on the road past it.
static func _nobody(e: RoadGraph.Edge) -> bool:
	return Airport.holds((e.pa + e.pb) * 0.5, 15.0) or e.hill and not TamDao.in_town(e.pa)

func _scan_edges(minute: float) -> void:
	_near_edges.clear()
	_busy_edges.clear()
	_near_weight = 0.0
	_paths = 0.0
	for e in graph.edges:
		var c := Geometry2D.get_closest_point_to_segment(player_pos, e.pa, e.pb)
		if c.distance_to(player_pos) > SPAWN_MAX:
			continue
		var lanes: float = 0.6 if e.deck and not e.bridge else [0.10, 0.75, 1.5][e.type]
		if e.hill:
			lanes *= 0.45
		elif e.lane:
			lanes = 0.45
		if e.shut and e.dug == 0 or e.extra > 0.0 or e.crowd and graph.gathered(minute) or e.clinic or e.school and Civic.waiting(minute) > 0.3:
			_busy_edges.append(e)
		if not e.deck and not _nobody(e):
			_paths += minf(e.length, 200.0)
		var w: float = 0.0 if e.rail or e.shut else minf(e.length, 200.0) * lanes * (0.35 + 1.25 * graph.congestion(e, minute))
		_near_weight += w
		_near_edges.append([e, _near_weight])

func _pick_edge() -> RoadGraph.Edge:
	var r := rng.randf() * _near_weight
	for n in _near_edges:
		if n[1] >= r:
			return n[0]
	return _near_edges[-1][0]

func _populate(_minute: float) -> void:
	if _near_edges.is_empty():
		return
	var target := mini(MAX_AGENTS, int(_near_weight * 0.2 * density * lerpf(drivers, riders, TWO_WHEELS)))
	var tries := 400 if _filling else 4
	var min_d := 12.0 if _filling else sight
	while agents.size() < target and tries > 0:
		tries -= 1
		_spawn(min_d)
	tries = 200 if _filling else 2
	var people := PEOPLE if density > 0.8 else PEOPLE / 3
	if not _busy_edges.is_empty():
		people = MAX_WALKERS
	else: # few roads, few people: not everyone on the only one there is
		people = mini(people, int(_paths / 16.0))
	people = int(people * riders)
	_people = people
	while walkers.size() < people and tries > 0:
		tries -= 1
		_spawn_walker(min_d if _filling else sight - 5.0)
	_filling = false

## A spot along a street to appear at, never on a roundabout.
func _somewhere(e: RoadGraph.Edge, margin: float) -> float:
	var ring := RoadGraph.RING + 2.0
	return rng.randf_range(ring if graph.rings.has(e.a) else margin, e.length - (ring if graph.rings.has(e.b) else margin))

func _spawn(min_d: float) -> void:
	var e := _pick_edge()
	if e.rail or e.shut or e.length < 12.0 or cleared.has(e.id):
		return
	var a := Agent.new()
	var r := rng.randf()
	a.kind = BIKE if r < 0.62 else (BIKE_LOAD if r < 0.76 else (CAR if r < 0.9 else (TAXI if r < 0.96 else (TRUCK if r < 0.982 else BUS))))
	if e.type == CityData.ALLEY and not LIGHT[a.kind]:
		a.kind = BIKE
	if a.kind == BUS and e.type != CityData.AVENUE:
		a.kind = CAR
	if e.hill and a.kind == CAR and rng.randf() < 0.35: # vegetables down, cement up
		a.kind = TRUCK
	var odds: Array = PEDAL[CityData.district_of((e.pa + e.pb) * 0.5)]
	r = rng.randf()
	for i in 3:
		r -= odds[i]
		if r < 0.0:
			a.kind = BICYCLE + i
			break
	if a.kind == BICYCLE + 1 and (GS.minute >= CityBuilder.LATE[0] or GS.minute < CityBuilder.LATE[1]): # flowers sell by day
		a.kind = BICYCLE
	if e.deck and not e.bridge and not _may_climb(a.kind):
		a.kind = BIKE
	if riders < drivers and LIGHT[a.kind] and rng.randf() > riders / maxf(drivers, 0.01): # most two-wheelers sit it out
		return
	a.edge = e
	a.fwd = e.one or rng.randf() < 0.5
	a.s = _somewhere(e, 4.0)
	a.lat = _lane(a.kind, e, a.fwd)
	if e.dug == 1:
		var fits := _span(a)
		var sgn := 1.0 if a.fwd else -1.0
		a.lat = clampf(a.lat * sgn, fits.x, fits.y) * sgn
	a.want_lat = a.lat
	a.dir = e.way(a.s) if a.fwd else -e.way(a.s)
	a.pos = e.at(a.s, a.lat)
	a.lift = e.lift(a.s)
	var d := a.pos.distance_to(player_pos)
	if d < min_d or d > SPAWN_MAX + 10.0:
		return
	if not _filling and d < 98.0 and (a.pos - player_pos).dot(player_dir) > 0.35 * d:
		return # never pop up in plain sight
	for b in agents:
		if absf(a.lift - b.lift) < LEVEL and b.pos.distance_squared_to(a.pos) < pow(HALF_LEN[a.kind] + HALF_LEN[b.kind] + 0.6, 2.0):
			return
	a.speed = 4.0
	_dress(a)
	if liveried > 0.0 and a.kind == BIKE_LOAD and rng.randf() < liveried:
		a.paint = Color(livery, a.paint.a)
		a.look = "courier"
	agents.append(a)

## A vehicle standing still, for someone else to place.
func make(kind: int) -> Agent:
	var a := Agent.new()
	a.kind = kind
	_dress(a)
	return a

func _dress(a: Agent) -> void:
	a.bold = rng.randf()
	a.turn_in = rng.randi() % 3
	a.paint = Color(PAINTS[rng.randi() % PAINTS.size()]) if LIGHT[a.kind] else Color(CAR_PAINTS[rng.randi() % CAR_PAINTS.size()])
	if a.kind == XICH_LO:
		a.paint = Color(HOODS[rng.randi() % HOODS.size()])
	if a.kind == TAXI:
		a.paint = Color("1f9b56") if rng.randf() < 0.6 else Color("e9e9e6")
	a.paint.a = rng.randf()
	if BODIES.has(a.kind):
		var x := fposmod(a.paint.a * 97.0, 1.0)
		for q in BODIES[a.kind]:
			a.look = q[0]
			if x < q[1]:
				if q.size() > 2:
					a.paint = Color(Color(q[2][int(x / q[1] * q[2].size())]), a.paint.a)
				break
			x -= q[1]

const LEVEL := 2.2               ## further apart in height than this, two vehicles never meet

## Flyovers are for bikes and cars only.
static func _may_climb(kind: int) -> bool:
	return kind != TRUCK and kind != BUS and kind < BICYCLE

func _lane(kind: int, e: RoadGraph.Edge, fwd: bool) -> float:
	var sgn := 1.0 if fwd else -1.0
	if e.lane:
		return rng.randf_range(-0.6, 0.7)
	if e.deck and not e.bridge:
		return sgn * (rng.randf_range(0.9, 2.7) if LIGHT[kind] else 1.6)
	if e.type == CityData.ALLEY:
		return sgn * rng.randf_range(0.7, 1.1)
	if kind >= BICYCLE: # pedal power keeps to the kerb
		return sgn * (e.half - HALF_WID[kind] - rng.randf_range(0.1, 0.35))
	if e.type == CityData.STREET:
		return sgn * (rng.randf_range(1.0, 3.8) if LIGHT[kind] else 1.9)
	if e.inner > 0.0 and kind < BICYCLE: # past the ramp of a flyover
		return sgn * (rng.randf_range(e.inner + 0.7, 7.3) if LIGHT[kind] else 6.1)
	if LIGHT[kind]:
		return sgn * rng.randf_range(2.6, 7.2)
	return sgn * (2.1 if rng.randf() < 0.65 else 5.6)

## Reads the road ahead and decides on a speed. Runs on every third frame.
func _think(a: Agent, _dt: float, minute: float) -> void:
	var e := a.edge
	var cong := graph.congestion(e, minute)
	var want: float = minf(VMAX[a.kind], RoadGraph.FLOW[e.type]) * (1.0 - 0.6 * cong) * (0.85 + 0.35 * a.bold)
	if graph.weather and e.lowest > 0.0:
		var water := graph.weather.water(minute)
		if e.lowest + water > 1.0:
			want *= Weather.wade(Weather.depth(Weather.bowl(a.pos), water))
	if a.turning:
		want = minf(want, 5.5)
	elif e.dug == 1 and e.pit_kind == Roadworks.HALF:
		var pit := _pit(a)
		if pit.x < Roadworks.LONG and pit.y < 4.0:
			want = minf(want, 4.5)
	var side := Vector2(-a.dir.y, a.dir.x)
	var hl: float = HALF_LEN[a.kind]
	var hw: float = HALF_WID[a.kind]
	var look := 3.5 + a.speed * 1.1
	var blocked := false
	var dodge := 0.0
	var bar: Agent = null        # the nearest thing in the way, and how much room it needs
	var bar_gap := INF
	var bar_across := 0.0
	var bar_wide := 0.0
	var close: Array = []
	_close[a] = close
	var beside: Array = []       # everyone alongside or a little ahead, for a car that looks for a way round
	if a.back <= 0.0 or close.is_empty():
		var probe := a.pos + a.dir * (hl + look * 0.5)
		var kx := floori(probe.x / HASH)
		var ky := floori(probe.y / HASH)
		for gx in range(kx - 1, kx + 2):
			for gy in range(ky - 1, ky + 2):
				var cell = _hash.get(Vector2i(gx, gy))
				if cell == null:
					continue
				for b in cell:
					if b == a or b.hunted and not b.fuming or absf(b.lift - a.lift) > LEVEL:
						continue
					var rel: Vector2 = b.pos - a.pos
					var touch: float = hl + HALF_LEN[b.kind] + 2.5
					if rel.length_squared() < touch * touch:
						close.append(b)
					var along := rel.dot(a.dir)
					if not LIGHT[a.kind] and along > -hl - 3.0 and along < look + hl + 5.0:
						beside.append(b)
					if along <= 0.1 or along > look + hl + 5.0:
						continue
					var across := rel.dot(side)
					var align := absf(b.dir.dot(a.dir))
					var bl: float = lerpf(HALF_WID[b.kind], HALF_LEN[b.kind], align)
					var bw: float = lerpf(HALF_LEN[b.kind], HALF_WID[b.kind], align)
					if absf(across) > hw + bw + 0.18:
						continue
					var gap := along - hl - bl - 0.4
					if gap > look:
						continue
					var flow: float = maxf(0.0, b.dir.dot(a.dir)) * b.speed
					if a.ghost <= 0.0:
						want = minf(want, maxf(0.0, flow + gap * 0.9))
						blocked = true
					if gap < bar_gap:
						bar_gap = gap
						bar = b
						bar_across = across
						bar_wide = hw + bw + 0.25
	if bar != null:
		if LIGHT[a.kind]:
			dodge = _way_past(a, bar, bar_across, bar_wide)
		elif not a.turning and bar.speed < 2.5:
			dodge = _round(a, bar, bar_across, bar_wide, beside)
	# the player
	a.held = false
	var pr := player_pos - a.pos
	var pa := pr.dot(a.dir)
	if absf(player_lift - a.lift) < LEVEL and pa > 0.0 and pa < look + hl + 1.5 + player_half.x and absf(pr.dot(side)) < hw + 0.65 + lerpf(player_half.x, player_half.y, absf(player_dir.dot(a.dir))):
		want = minf(want, maxf(0.0, (pa - hl - 1.3 - lerpf(player_half.y, player_half.x, absf(player_dir.dot(a.dir)))) * 0.9 + maxf(0.0, player_vel.dot(a.dir))))
		dodge = -signf(pr.dot(side))
		if not LIGHT[a.kind]: # a car goes round someone at the kerb when its own half has room
			_rider.pos = player_pos
			_rider.speed = INF
			# someone out in the road is blocking it: the car waits, and before long somebody calls the police
			var kerb := absf(e.lat_of(player_pos)) > e.half - 2.0
			dodge = 0.0 if a.turning or not kerb or player_vel.length_squared() > 4.0 else _round(a, _rider, pr.dot(side), hw + 0.9 + player_half.y, beside)
		a.held = want < 1.2 and player_vel.length_squared() < 1.0
		if a.honk <= 0.0 and a.speed > 1.0 and pa < 7.0:
			a.honk = rng.randf_range(3.0, 8.0)
			Sfx.play("bell" if a.kind >= BICYCLE else "horn2" if LIGHT[a.kind] else ("truck" if a.kind in [TRUCK, BUS] else "horn"), -9.0, rng.randf_range(0.85, 1.15))

	for h in chasers: # police and others on the move brake for no one, so it is up to the rest
		if h.pos.distance_squared_to(a.pos) > 300.0 or absf(h.lift - a.lift) > LEVEL:
			continue
		var to: Vector2 = h.pos - a.pos
		var ahead := to.dot(a.dir)
		if ahead > 0.0 and ahead < look + hl + 1.5 and absf(to.dot(side)) < hw + 0.6:
			want = minf(want, maxf(0.0, (ahead - hl - 1.2) * 0.9 + maxf(0.0, h.speed * h.dir.dot(a.dir))))

	a.yielding = false
	if urgent != null and not a.turning:
		var off := urgent.ahead(a)
		if off < INF:
			a.yielding = true
			a.back = 0.0
			dodge = 0.0
			var over := absf(a.lat) > absf(_span(a).x) - 0.3 # at the kerb by now
			want = minf(want, 0.0 if over and off < Emergency.STAND else (2.4 if off < Emergency.STAND else 4.5))
			if off < Emergency.STAND:
				a.stuck = 0.0
	if not a.turning:
		var node := e.b if a.fwd else e.a
		var left := (e.length - a.s if a.fwd else a.s) - graph.node_trim[node] - graph.stop_back(node, e)
		if left < 14.0 and (left > 0.3 or holds.has(node)): # an officer stops those past the line as well
			var st := graph.signal_state(node, e, clock)
			var jumper: bool = LIGHT[a.kind] and a.bold > 0.93
			if holds.has(node): # an officer's hand goes before the lights
				st = 2 if _halted(a, node) else 0
				jumper = false
			var knot: bool = st != 2 and _knots.get(node, 0) >= (5 if LIGHT[a.kind] else 3) and a.stuck < 3.0 + a.bold * 3.0
			if knot: # let the junction clear first, but not for ever
				st = 2
				jumper = false
			if (st == 2 or (st == 1 and left > 4.0)) and not jumper:
				want = minf(want, maxf(0.0, (left - hl - 0.8) * 0.8))
				if left < hl + 3.0 and not knot:
					a.stuck = 0.0
	if train and not train.closed.is_empty():
		want = _at_barrier(a, want, hl)
	a.want = want
	a.blocked = blocked
	a.dodge = dodge
	if a.turning and LIGHT[a.kind] and not a.next.deck and not a.edge.deck:
		if not a.loose and blocked and a.speed < 1.2 and a.u > 0.02:
			a.loose = true
		if a.loose:
			_steer(a)

## Whether an officer at that junction keeps it back. Those still in the convoy's lane go on ahead of it.
func _halted(a: Agent, node: int) -> bool:
	if holds.get(node, a.edge.id) == a.edge.id:
		return false
	return cleared.get(a.edge.id) != a.fwd or absf(a.lat) - HALF_WID[a.kind] > Convoy.ROOM - 0.3

## How far left and right in its own lane a vehicle may go, metres from the middle of the road.
func _span(a: Agent) -> Vector2:
	var e := a.edge
	var hw: float = HALF_WID[a.kind]
	var lo := 0.55 if e.type == CityData.ALLEY else 0.7
	var hi := (minf(ALLEY_LANE, e.half - 0.1) if e.type == CityData.ALLEY else e.half - 0.1) - hw
	if e.inner > 0.0:
		lo = e.inner + hw * 0.5
	elif e.type > 0 and not e.deck and LIGHT[a.kind] and a.over > 0.0:
		lo = -1.8 # past something that stands in the way
	elif e.type > 0 and not e.deck and not LIGHT[a.kind] and a.over > 0.0:
		lo = -2.2
	elif a.kind <= BIKE_LOAD and e.type > 0 and a.bold > 0.8 and not e.deck:
		lo = -1.0 # the brave spill over the centre line
	if cleared.get(e.id) == a.fwd: # over to the side for the convoy
		lo = Convoy.ROOM + hw * 0.5
	elif cleared.has(e.id):
		lo = maxf(lo, 0.7) # and nobody across the middle
	if a.yielding: # hard against the kerb
		return Vector2(maxf(lo, hi - (0.9 if LIGHT[a.kind] else 0.15)), hi)
	if e.dug == 1:
		var pit := _pit(a)
		var gone: bool = pit.y > HALF_LEN[a.kind] + 1.0
		if e.pit_kind == Roadworks.HALF:
			var mid := e.half * 0.5 # what is left is shared between the two directions
			if a.fwd == (e.pit_side > 0.0):
				if pit.x < Roadworks.LONG and not gone:
					hi = -0.3 - hw
					return Vector2(minf(0.1 + hw - mid, hi), hi)
			elif pit.x < Roadworks.LONG and pit.y < Roadworks.LONG:
				return Vector2(minf(mid + 0.1 + hw, hi), hi)
		elif pit.x < Roadworks.APPROACH and not gone:
			if e.pit_kind == Roadworks.MIDDLE:
				return Vector2(minf(Roadworks.MID[e.type] + 0.2 + hw, hi), hi)
			hi = minf(hi, Roadworks.PIT[e.type] - 0.1 - hw)
	return Vector2(minf(lo + hw * 0.5, hi), hi)

## How far ahead the roadworks that this one has to pass begin, and how far behind it they end.
func _pit(a: Agent) -> Vector2:
	var e := a.edge
	if e.dug != 1 or e.pit_kind == Roadworks.LANE and a.fwd != (e.pit_side > 0.0):
		return Vector2(INF, INF)
	return Vector2(e.pit.x - a.s, a.s - e.pit.y) if a.fwd else Vector2(a.s - e.pit.y, e.pit.x - a.s)

## Which way to edge past something ahead: -1 left, 1 right, to the nearer side with room; 0 when there is none.
func _way_past(a: Agent, b: Agent, across: float, need: float) -> float:
	if a.turning:
		return -signf(across) if across != 0.0 else (1.0 if a.bold > 0.5 else -1.0)
	if b.dir.dot(a.dir) < -0.5 and a.lat * (1.0 if a.fwd else -1.0) < HALF_WID[a.kind] + 0.4: # on the wrong side with someone coming: back over
		a.over = 0.0
		a.veer = 1.0
		return 1.0
	if b.speed < 0.6 and a.stuck > 0.6 and a.over <= 0.0:
		var node := a.edge.b if a.fwd else a.edge.a
		var left := a.edge.length - a.s if a.fwd else a.s
		if left > 34.0 or not graph.signals.has(node): # not round the queue at a light
			a.over = 5.0
	var at := a.lat * (1.0 if a.fwd else -1.0)
	var span := _span(a)
	var best := 0.0
	var least := INF
	for s: float in [-1.0, 1.0]:
		var to := at + across + need * s
		if to < span.x - 0.02 or to > span.y + 0.02:
			continue
		var cost := absf(to - at) - (0.6 if s == a.veer else 0.0) # do not dither
		if cost < least:
			least = cost
			best = s
	if best != 0.0:
		a.veer = best
	return best

var _rider := Agent.new()      ## stands for the player where a car looks for a way round

## The same for cars and what is bigger: over to where nobody is, in its own half of the road. After
## waiting a while behind something that does not move it may cross the middle, if nobody is coming.
func _round(a: Agent, b: Agent, across: float, need: float, beside: Array) -> float:
	var sgn := 1.0 if a.fwd else -1.0
	var at := a.lat * sgn
	var side := Vector2(-a.dir.y, a.dir.x)
	var hw: float = HALF_WID[a.kind]
	if b.speed < 0.4 and a.stuck > 2.0 and a.over <= 0.0 and a.edge.type > 0 and not a.edge.deck and a.edge.inner == 0.0:
		var node := a.edge.b if a.fwd else a.edge.a
		var left := a.edge.length - a.s if a.fwd else a.s
		if (left > 40.0 or not graph.signals.has(node)) and _nobody_coming(a):
			a.over = 6.0
	var span := _span(a)
	var best := 0.0
	var least := INF
	for s: float in [-1.0, 1.0]:
		var to := at + across + need * s
		if to < span.x - 0.02 or to > span.y + 0.02:
			continue
		var free := true
		for c: Agent in beside:
			if c == b:
				continue
			var r := c.pos - a.pos
			var align := absf(c.dir.dot(a.dir))
			var wide: float = lerpf(HALF_LEN[c.kind], HALF_WID[c.kind], align) + hw + 0.12
			var x := r.dot(side)
			var ahead: bool = r.dot(a.dir) > HALF_LEN[a.kind] + HALF_LEN[c.kind]
			if ahead and c.speed > 1.5 and c.dir.dot(a.dir) > 0.5: # gone by the time we are there
				continue
			if x > minf(0.0, to - at) - wide and x < maxf(0.0, to - at) + wide and signf(x) == s:
				free = false
				break
		var cost := absf(to - at) - (0.6 if s == a.veer else 0.0)
		if free and cost < least:
			least = cost
			best = s
	if best != 0.0:
		a.veer = best
	return best

## Whether the other half of the road is empty far enough ahead to go round something.
func _nobody_coming(a: Agent) -> bool:
	for c in agents:
		var r := c.pos - a.pos
		var along := r.dot(a.dir)
		if c != a and along > 0.0 and along < 26.0 and c.dir.dot(a.dir) < 0.0 and absf(c.lift - a.lift) < LEVEL and absf(r.cross(a.dir)) < 5.0:
			return false
	return absf(player_lift - a.lift) > LEVEL or (player_pos - a.pos).dot(a.dir) < 0.0 or (player_pos - a.pos).dot(a.dir) > 26.0 or player_vel.dot(a.dir) > -1.0

const TRIES := [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6]

## Where a vehicle is once it has done this much of its turn, 0 to 1, and which way it moves there.
static func _on_turn(a: Agent, u: float) -> Vector2:
	if a.arc.is_empty():
		return a.c0.bezier_interpolate(a.c1, a.c2, a.c3, u)
	var f := clampf(u, 0.0, 1.0) * (a.arc.size() - 1)
	var i := mini(int(f), a.arc.size() - 2)
	return a.arc[i].lerp(a.arc[i + 1], f - i)

static func _along_turn(a: Agent, u: float) -> Vector2:
	if a.arc.is_empty():
		return a.c0.bezier_derivative(a.c1, a.c2, a.c3, u)
	return _on_turn(a, minf(u + 0.02, 1.0)) - _on_turn(a, minf(u, 0.98))

## Whether there is tarmac at a spot in or beside the junction a vehicle is crossing.
func _tarmac(a: Agent, p: Vector2) -> bool:
	if p.distance_to(graph.nodes[a.node]) < graph.node_trim[a.node]:
		return not graph.rings.has(a.node) or p.distance_to(graph.nodes[a.node]) > RoadGraph.ISLAND + 0.5
	for e: RoadGraph.Edge in [a.edge, a.next]:
		var r := p - e.pa
		if absf(r.dot(e.right)) < e.half - HALF_WID[a.kind] * 0.6 and r.dot(e.dir) > 0.0 and r.dot(e.dir) < e.length:
			return true
	return false

## Picks a heading for someone crossing on their own line: straight for the far side, or the nearest way round that is free.
func _steer(a: Agent) -> void:
	var out := a.next.dir if a.fwd else -a.next.dir
	var aim := a.c3 + out * 1.5 - a.pos
	if not a.arc.is_empty(): # a little further round the ring
		var near := 0
		for i in a.arc.size():
			if a.arc[i].distance_squared_to(a.pos) < a.arc[near].distance_squared_to(a.pos):
				near = i
		a.u = maxf(a.u, float(near) / (a.arc.size() - 1))
		if near + 4 < a.arc.size():
			aim = a.arc[near + 4] - a.pos
	if aim.length_squared() < 0.01:
		return
	aim = aim.normalized()
	var best := Vector2.ZERO
	var room := 0
	for turn: float in TRIES:
		var d := aim.rotated(turn * a.veer)
		var free := 0
		for far: float in [0.7, 1.5, 2.4]:
			var p := a.pos + d * far
			if not _tarmac(a, p) or not _room(a, p, d) or absf(player_lift - a.lift) < LEVEL and p.distance_to(player_pos) < 0.7 + player_half.x + HALF_WID[a.kind]:
				break
			free += 1
		if free > room:
			room = free
			best = d
			if free == 3:
				if turn != 0.0:
					a.veer *= signf(turn)
				break
	a.want_dir = best
	a.want = minf(a.want if a.want > 0.0 else 0.0, 4.0) if best == Vector2.ZERO else [0.0, 0.9, 1.8, 3.6][room]

## Moves someone who picks their own way across, until they are on the next road.
func _thread(a: Agent, dt: float) -> void:
	_lean(a, 0.0, dt)
	var sgn := 1.0 if a.fwd else -1.0
	if a.back > 0.0:
		var p := a.pos + a.dir * a.speed * dt
		if _tarmac(a, p) and _room(a, p, a.dir):
			a.pos = p
		else:
			a.back = 0.0
			a.speed = 0.0
		return
	if a.want_dir == Vector2.ZERO:
		a.speed = 0.0
		return
	var by := clampf(a.dir.angle_to(a.want_dir), -3.6 * dt, 3.6 * dt)
	var d := a.dir.rotated(by)
	if _room(a, a.pos, d):
		a.dir = d
	var off := absf(a.dir.angle_to(a.want_dir))
	var p := a.pos + a.dir.slerp(a.want_dir, 0.5).normalized() * a.speed * dt * clampf(1.4 - off, 0.15, 1.0) if off < 3.0 else a.pos
	if _room(a, p, a.dir):
		a.pos = p
	else:
		a.speed = 0.0
	var r := a.pos - a.next.pa
	var lat := r.dot(a.next.right)
	if (a.pos - a.c3).dot(a.next.dir * sgn) > -0.2 and a.dir.dot(a.next.dir * sgn) > 0.8 and lat * sgn > 0.2 and absf(lat) < a.next.half - HALF_WID[a.kind] * 0.5 and _room(a, a.pos, a.next.dir * sgn):
		a.turning = false
		a.loose = false
		a.edge = a.next
		a.s = clampf(r.dot(a.next.dir), 0.0, a.next.length)
		a.lat = lat
		a.want_lat = a.next_lat
		a.dir = a.next.dir * sgn
		a.lift = a.next.lift(a.s)

## How deep two vehicles overlap with `a` standing at `p`, facing `d`; 0 when they do not.
static func _touching(a: Agent, p: Vector2, d: Vector2, b: Agent) -> float:
	var rel := b.pos - p
	var al: float = HALF_LEN[a.kind]
	var aw: float = HALF_WID[a.kind] - 0.04
	var bl: float = HALF_LEN[b.kind]
	var bw: float = HALF_WID[b.kind] - 0.04
	if rel.length_squared() > (al + bl) * (al + bl) + (aw + bw) * (aw + bw):
		return 0.0
	var c := absf(d.dot(b.dir))
	var s := absf(d.cross(b.dir))
	var deep := minf(al + bl * c + bw * s - absf(rel.dot(d)), aw + bl * s + bw * c - absf(rel.cross(d)))
	if deep <= 0.0:
		return 0.0
	return maxf(0.0, minf(deep, minf(bl + al * c + aw * s - absf(rel.dot(b.dir)), bw + al * s + aw * c - absf(rel.cross(b.dir)))))

## Room to move there: nobody in the way, or at least no deeper into those already touching.
func _room(a: Agent, p: Vector2, d: Vector2) -> bool:
	if urgent != null and urgent.bars(a, p, d):
		return false
	if a.flee > 0.0:
		return true
	# locked in the middle of a junction: mirrors fold in and it squeezes by, a hand's breadth at most
	var squeeze := clampf((a.stuck - 4.0) * 0.06, 0.0, 0.3) if a.turning else 0.0
	for b in _close.get(a, []):
		if absf(b.lift - a.lift) > LEVEL or b.hunted and not b.fuming:
			continue
		var deep := _touching(a, p, d, b)
		if deep > squeeze:
			var was := _touching(a, a.pos, a.dir, b)
			if deep < was or deep < was + 0.002 and (p - a.pos).dot(b.pos - a.pos) < 0.0: # or driving off from someone who leans on its side
				continue
			return false
	return true

## Waits behind a closed barrier; anyone already past it hurries off the track.
func _at_barrier(a: Agent, want: float, hl: float) -> float:
	var e := a.edge
	if e.deck: # above or below the rails
		return want
	if not a.turning:
		var node := e.b if a.fwd else e.a
		if train.closed.has(node):
			var left: float = (e.length - a.s if a.fwd else a.s) - train.gate_dist.get(Vector2i(node, e.id), 0.0)
			if left > hl - 0.8:
				if left < hl + 14.0:
					want = minf(want, maxf(0.0, (left - hl - 0.5) * 0.8))
					if left < hl + 3.0:
						a.stuck = 0.0
				return want
	for n in train.closed:
		if graph.nodes[n].distance_squared_to(a.pos) < 200.0:
			var mid := Train.near_track(a.pos)
			var nose := Train.near_track(a.pos + a.dir * hl)
			if nose < mid and nose > 1.8: # past the barrier but short of the rails: hold there
				a.stuck = 0.0
				return minf(want, maxf(0.0, (nose - 2.3) * 0.9))
			if mid < hl + 2.2: # on the rails: get off them
				a.ghost = maxf(a.ghost, 0.4)
				a.flee = 0.1 # until it thinks again
				return maxf(want, 6.0)
	return want

## Riders lean into a change of line, but sit upright at walking pace and in a queue.
func _lean(a: Agent, across: float, dt: float) -> void:
	var to := clampf(across * 0.22, -0.3, 0.3) * smoothstep(1.5, 5.0, a.speed)
	a.sway = lerpf(a.sway, to, 1.0 - exp(-5.0 * dt))

func _drive(a: Agent, dt: float) -> void:
	var e := a.edge
	var want := a.want
	var hw: float = HALF_WID[a.kind]
	a.ghost = maxf(0.0, a.ghost - dt)
	a.flee = maxf(0.0, a.flee - dt)
	a.honk = maxf(0.0, a.honk - dt)
	if not a.turning:
		var node := e.b if a.fwd else e.a
		var left := (e.length - a.s if a.fwd else a.s) - graph.node_trim[node]
		a.giving = maxf(0.0, a.giving - dt)
		a.after = maxf(0.0, a.after - dt)
		if left < SIGNAL_FROM and a.plan_at != node and a.after <= 0.0 and not LIGHT[a.kind]:
			_plan(a, node, _choose(a, node))
		if left <= 0.0:
			if _halted(a, node):
				a.giving = 0.35
				a.stuck = 0.0
			if a.giving <= 0.0:
				var ahead := a.fwd
				_begin_turn(a, node)
				if _held_at_ring(a) if not a.arc.is_empty() else not LIGHT[a.kind] and a.stuck < 7.0 + a.bold * 5.0 and _crossed(a):
					a.turning = false
					a.fwd = ahead
					a.giving = 0.35
			if a.giving > 0.0: # wait at the line
				a.speed = 0.0
				a.back = 0.0
				a.stuck += dt
				return

	var acc := 4.0 if want > a.speed else 11.0
	a.speed = move_toward(a.speed, want, acc * dt)
	a.back = maxf(0.0, a.back - dt)
	if a.back > 0.0:
		a.speed = -1.3
	elif a.speed < 0.0:
		a.speed = 0.0
	if a.speed < 0.35 and a.back <= 0.0:
		a.stuck += dt
		var patience := 15.0 if a.held else (0.9 if a.turning else 3.0) # behind the rider: until someone fetches the police
		if a.stuck > patience + a.bold * 1.2 and a.ghost <= 0.0:
			a.ghost = 1.8
			a.stuck += 1.0
			if a.turning and LIGHT[a.kind] and not a.next.deck and not a.edge.deck:
				a.loose = true
				a.veer = -a.veer
			elif a.turning and rng.randf() < 0.75:
				_swerve(a)
			if a.stuck > 4.0 and not a.held and rng.randf() < 0.4: # a knot: back out a little and let someone else go
				a.back = rng.randf_range(0.7, 1.6)
				a.ghost = 0.0
	else:
		a.stuck = maxf(0.0, a.stuck - dt * 2.0)

	a.over = maxf(0.0, a.over - dt)
	if a.turning and a.loose:
		_thread(a, dt)
		return
	if a.turning:
		_lean(a, 0.0, dt)
		var to := clampf(a.u + a.speed * dt / a.ulen, 0.0, 1.0)
		var tp := _on_turn(a, to)
		var td := _along_turn(a, to)
		if not _room(a, tp, td.normalized() if td.length_squared() > 0.01 else a.dir): # turning on the spot needs room too
			a.speed = 0.0
			a.back = 0.0
			return
		a.u = to
		if a.u >= 1.0:
			a.turning = false
			a.edge = a.next
			_turned(a)
			a.pos = a.c3
			var along := (a.pos - a.edge.pa).dot(a.edge.dir)
			a.s = along
			a.lat = a.edge.lat_of(a.pos)
			a.want_lat = a.next_lat
			a.dir = a.edge.way(along) if a.fwd else -a.edge.way(along)
		else:
			var p := _on_turn(a, a.u)
			var d := _along_turn(a, a.u)
			a.pos = p
			for t: RoadGraph.Edge in [a.edge, a.next]:
				if t.deck:
					a.lift = t.lift((p - t.pa).dot(t.dir))
			if d.length_squared() > 0.01:
				a.dir = d.normalized()
		return
	# weave through gaps, the Hanoi way
	var sgn := 1.0 if a.fwd else -1.0
	if a.dodge != 0.0:
		a.want_lat += a.dodge * sgn * dt * (2.6 if LIGHT[a.kind] else 1.8)
	elif a.kind >= BICYCLE:
		a.want_lat = move_toward(a.want_lat, (e.half - hw - 0.2) * sgn, dt * 0.5)
	var span := _span(a)
	a.want_lat = clampf(a.want_lat * sgn, span.x, span.y) * sgn
	var before := a.lat
	var held := false # beside the cones already, but not over far enough to pass them
	if e.dug == 1:
		var pit := _pit(a)
		held = pit.x < HALF_LEN[a.kind] + 0.8 and pit.y < 0.0 and (a.lat * sgn > span.y + 0.15 or e.pit_kind == Roadworks.MIDDLE and a.lat * sgn < span.x - 0.15)
	a.lat = move_toward(a.lat, a.want_lat, 0.9 * dt if held else clampf(a.speed * 0.4, 1.0 if a.yielding or cleared.get(e.id) == a.fwd else (0.8 if LIGHT[a.kind] else 0.5) if a.dodge != 0.0 else 0.0, 1.5) * dt)
	if held:
		a.speed = minf(a.speed, 0.0)
	var on := a.s + a.speed * dt * sgn
	if a.back > 0.0:
		on = clampf(on, 1.0, e.length - 1.0)
	if not _room(a, e.at(on, a.lat), e.way(on) * sgn):
		if a.lat != before and _room(a, e.at(on, before), e.way(on) * sgn): # no room beside: stay in line
			a.lat = before
		elif a.lat != before and _room(a, e.at(a.s, a.lat), e.way(a.s) * sgn): # none ahead: edge sideways
			on = a.s
			a.speed = minf(a.speed, 0.3)
		else:
			on = a.s
			a.lat = before
			a.speed = 0.0
			a.back = 0.0
	_lean(a, (a.lat - before) / maxf(dt, 0.001) * sgn, dt)
	a.s = on
	a.lift = e.lift(a.s)
	a.pos = e.at(a.s, a.lat)
	a.dir = e.way(a.s) * sgn

## Round the corner: the indicator goes off a moment later.
func _turned(a: Agent) -> void:
	a.plan = null
	a.plan_at = -1
	if not a.arc.is_empty():
		a.bend = 1
	a.after = 0.9 if a.bend != 0 and a.signals > 0 else 0.0

## Wedged in a junction: take another line to the same road, round whoever is in the way.
func _swerve(a: Agent) -> void:
	if not a.arc.is_empty(): # there is only the one way round
		return
	var d2 := a.next.dir if a.fwd else -a.next.dir
	var trim := minf(graph.node_trim[a.next.a if a.fwd else a.next.b], a.next.length * 0.45)
	var best := -1.0
	var kept := [a.c0, a.c1, a.c2, a.c3, a.next_lat, a.dir]
	for i in 7: # the line with the longest clear start wins
		var turn := rng.randf_range(-0.5, 0.5) if LIGHT[a.kind] else rng.randf_range(-0.22, 0.22)
		var d: Vector2 = (kept[5] as Vector2).rotated(turn)
		var lat := _lane(a.kind, a.next, a.fwd)
		var c3 := a.next.at((trim if a.fwd else a.next.length - trim), lat)
		var reach := a.pos.distance_to(c3) * 0.42
		var c1 := a.pos + d * reach
		var c2 := c3 - d2 * reach
		var clear := 0.0
		for j in 7: # the first is the turn on the spot
			var t := j * 0.7 / maxf(1.5, a.pos.distance_to(c3))
			if t >= 1.0:
				break
			var td := a.pos.bezier_derivative(c1, c2, c3, t)
			if not _room(a, a.pos.bezier_interpolate(c1, c2, c3, t), td.normalized()):
				break
			clear = j
		if clear > best:
			best = clear
			a.c1 = c1
			a.c2 = c2
			a.c3 = c3
			a.next_lat = lat
	if best < 1.0:
		a.c1 = kept[1]
		a.c2 = kept[2]
		a.c3 = kept[3]
		a.next_lat = kept[4]
		return
	a.c0 = a.pos
	a.ulen = maxf(1.0, a.c0.distance_to(a.c3) * 1.08)
	a.u = 0.0

## Whether another car or bus in the junction is on a line that crosses this one's: two of them would lock horns.
func _crossed(a: Agent) -> bool:
	var way := PackedVector2Array()
	for i in 6: # on a roundabout only whoever is about to come past matters
		way.append(_on_turn(a, i / 5.0 * (1.0 if a.arc.is_empty() else minf(1.0, 9.0 / a.ulen))))
	for gx in range(-2, 3):
		for gy in range(-2, 3):
			for b: Agent in _hash.get(Vector2i(floori(a.pos.x / HASH) + gx, floori(a.pos.y / HASH) + gy), []):
				if b == a or not b.turning or b.node != a.node or LIGHT[b.kind] or b.edge == a.edge and b.fwd == a.fwd and b.next == a.next:
					continue
				for i in 5:
					var q := _on_turn(b, lerpf(b.u, 1.0 if b.arc.is_empty() else minf(1.0, b.u + 10.0 / b.ulen), i / 4.0))
					var p := Geometry2D.get_closest_point_to_segment(q, way[0], way[1])
					for j in range(1, 5):
						var r := Geometry2D.get_closest_point_to_segment(q, way[j], way[j + 1])
						if r.distance_squared_to(q) < p.distance_squared_to(q):
							p = r
					if p.distance_to(q) < HALF_WID[a.kind] + HALF_WID[b.kind] + 0.5:
						return true
	return false

const RING_ROOM := 24              ## how much fits on a roundabout before nobody else is let on: a rider is 1, a car 2, a bus 4

## At a roundabout whoever is on it goes first, and nobody drives on when it is full.
func _held_at_ring(a: Agent) -> bool:
	var c := graph.nodes[a.node]
	var room := RING_ROOM
	var way := PackedVector2Array()
	for i in 4:
		way.append(_on_turn(a, i * 1.7 / a.ulen))
	var rush: bool = a.stuck > (2.5 if LIGHT[a.kind] else 6.0) + a.bold * 2.0 # has waited long enough to push in
	for b: Agent in agents:
		if b == a or not b.turning or b.node != a.node or b.pos.distance_squared_to(c) > 400.0:
			continue
		room -= 1 if LIGHT[b.kind] else (4 if b.kind == BUS else 2)
		if room <= 0 and a.stuck < 12.0:
			return true
		if rush or b.pos.distance_squared_to(a.pos) > 150.0 or b.edge == a.edge and b.u * b.ulen < 8.0:
			continue
		for i in 4:
			var q := _on_turn(b, b.u + i * 2.2 / b.ulen)
			for p in way:
				if p.distance_to(q) < HALF_WID[a.kind] + HALF_WID[b.kind] + 0.5:
					return true
	return false

## Whether whoever stands at the near end of a road, going the same way, leaves no room to come out of the junction.
func _full(e: RoadGraph.Edge, node: int) -> bool:
	var out := e.a == node
	var p := e.at(graph.node_trim[node] + 3.0 if out else e.length - graph.node_trim[node] - 3.0, e.half * (0.5 if out else -0.5))
	var n := 0
	for gx in 2:
		for gy in 2:
			for b: Agent in _hash.get(Vector2i(floori(p.x / HASH - 0.5) + gx, floori(p.y / HASH - 0.5) + gy), []):
				if b.edge == e and not b.turning and b.fwd == out and b.speed < 0.6 and b.pos.distance_squared_to(p) < 30.0:
					n += 1 if LIGHT[b.kind] else 2
	return n >= 2

## Settles where a car goes at the junction ahead, and whether it lets anybody know.
func _plan(a: Agent, node: int, to: RoadGraph.Edge) -> void:
	if a.plan_at != node:
		var x := rng.randf()
		a.signals = 2 if x < SIGNAL_EARLY else 1 if x < SIGNAL_EARLY + SIGNAL_LATE else 0
	a.rethink = maxf(2.0, a.stuck + 1.5)
	a.plan = to
	a.plan_at = node
	var out := to.dir if to.a == node else -to.dir
	var by := (a.edge.dir if a.fwd else -a.edge.dir).angle_to(out)
	a.bend = -1 if to == a.edge else int(signf(by)) if absf(by) > 0.5 else 0 # turning back is a left turn

## The side a car indicates to right now: -1 left, 1 right, 0 neither.
static func indicating(a: Agent) -> int:
	if LIGHT[a.kind] or a.signals == 0 or a.visiting or a.hunted or a.yielding:
		return 0
	if a.turning:
		if not a.arc.is_empty(): # round an island: to say that it is coming off
			return 1 if (1.0 - a.u) * a.ulen < 13.0 else 0
		return a.bend
	if a.after > 0.0:
		return a.bend
	if a.plan_at < 0 or a.signals < 2 or a.plan_at != (a.edge.b if a.fwd else a.edge.a):
		return 0
	return a.bend

## Where to from here: big roads and straight on more often than not.
func _choose(a: Agent, node: int) -> RoadGraph.Edge:
	var options: Array = []
	var total := 0.0
	for ei in graph.node_edges[node]:
		var n := graph.edges[ei]
		if n == a.edge or n.rail or n.shut or n.length < 6.0 or n.one and n.a != node:
			continue
		if not LIGHT[a.kind] and n.type == CityData.ALLEY:
			continue
		if a.kind == BUS and n.type != CityData.AVENUE or n.deck and not n.bridge and not _may_climb(a.kind):
			continue
		var straight := (n.dir if n.a == node else -n.dir).dot(a.dir)
		if graph.feet.has(node) and straight < 0.0:
			continue
		var w: float = [0.12, 1.0, 1.7][n.type] * (1.0 + maxf(0.0, straight))
		if _full(n, node): # not into the back of a queue when there is another way
			w *= 0.12
		total += w
		options.append([n, total])
	var pick := a.edge
	var r := rng.randf() * total
	for o in options:
		if o[1] >= r:
			pick = o[0]
			break
	return pick

func _begin_turn(a: Agent, node: int) -> void:
	var pick := a.plan
	if LIGHT[a.kind]:
		pick = _choose(a, node)
	elif a.plan_at != node or pick == null or pick.shut or a.stuck > a.rethink or _full(pick, node) and a.stuck < 0.1: # has waited too long to go there, or it is full
		pick = _choose(a, node)
		_plan(a, node, pick)
	a.next = pick
	a.fwd = pick.a == node if pick != a.edge else not a.fwd
	a.next_lat = _lane(a.kind, pick, a.fwd)
	if graph.rings.has(node): # near the middle line, clear of whoever comes in from the street beside it
		a.next_lat = clampf(a.next_lat, -3.2, 3.2)
	if cleared.get(pick.id) == a.fwd: # keep out of the convoy's lane from the start
		a.next_lat = (1.0 if a.fwd else -1.0) * maxf(absf(a.next_lat), Convoy.ROOM + HALF_WID[a.kind] + 0.3)
	var trim := minf(graph.node_trim[node], pick.length * 0.45)
	var start := trim if a.fwd else pick.length - trim
	var d2 := pick.way(start) if a.fwd else -pick.way(start)
	a.c0 = a.pos
	a.c3 = pick.at(start, a.next_lat)
	var reach := a.c0.distance_to(a.c3) * 0.42
	a.c1 = a.c0 + a.dir * reach
	a.c2 = a.c3 - d2 * reach
	a.ulen = maxf(1.0, a.c0.distance_to(a.c3) * 1.08)
	a.arc = PackedVector2Array()
	if graph.rings.has(node):
		_go_round(a, node, d2)
	a.u = 0.0
	a.turning = true
	a.loose = false
	a.node = node

## The way round an island: cars keep to the middle of the ring, riders to whichever side they like.
func _go_round(a: Agent, node: int, d2: Vector2) -> void:
	var r := lerpf(RoadGraph.ISLAND + 1.5, RoadGraph.RING - 2.2, rng.randf()) if LIGHT[a.kind] else 12.0
	var way := graph.ring_way(node, a.c0, a.c3, r, a.dir, d2)
	var far := PackedFloat32Array([0.0])
	for i in range(1, way.size()):
		far.append(far[i - 1] + way[i].distance_to(way[i - 1]))
	a.ulen = maxf(1.0, far[-1])
	var n := maxi(6, ceili(a.ulen / 0.8))
	var j := 0
	for i in n + 1: # in even steps, so that the speed stays the same all the way
		var d := a.ulen * i / n
		while j < way.size() - 2 and far[j + 1] < d:
			j += 1
		a.arc.append(way[j].lerp(way[j + 1], clampf((d - far[j]) / maxf(0.001, far[j + 1] - far[j]), 0.0, 1.0)))

## The horn: riders ahead shuffle aside, people hurry.
func horn(at: Vector2, d: Vector2, people := true) -> void:
	var side := Vector2(-d.y, d.x)
	for a in agents:
		var r := a.pos - at
		var along := r.dot(d)
		if along > 0.0 and along < 20.0 and absf(a.lift - player_lift) < LEVEL and absf(r.dot(side)) < 2.6 and LIGHT[a.kind] and not a.turning:
			var push := signf(r.dot(side)) if absf(r.dot(side)) > 0.1 else 1.0
			a.want_lat += push * side.dot(a.edge.right) * 2.0
			var over: float = a.lat + push * side.dot(a.edge.right) * 0.25
			if _room(a, a.edge.at(a.s, over), a.dir):
				a.lat = over
	for w in walkers:
		if people and w.pos.distance_squared_to(at) < 200.0:
			_dodge(w, at)

# --------------------------------------------------------------- pedestrians
func _spawn_walker(min_d: float) -> void:
	var e: RoadGraph.Edge = _near_edges[rng.randi() % _near_edges.size()][0]
	if not _busy_edges.is_empty() and rng.randf() < 0.75:
		e = _busy_edges[rng.randi() % _busy_edges.size()]
	if e.length < 14.0 or e.deck or _nobody(e):
		return
	var w := Walker.new()
	w.edge = e
	w.s = _somewhere(e, 5.0)
	w.lat = _path_lat(e) * (1.0 if rng.randf() < 0.5 else -1.0)
	if e.shut and e.dug == 0: # the whole road is theirs
		w.lat = rng.randf_range(-e.half, e.half)
	w.way = 1.0 if rng.randf() < 0.5 else -1.0
	w.pos = e.at(w.s, w.lat)
	w.dir = e.dir * w.way
	var d := w.pos.distance_to(player_pos)
	if d < min_d or d > 100.0:
		return
	w.cloth = rng.randf()
	var sellers := 0.02 if GS.minute >= CityBuilder.LATE[0] or GS.minute < CityBuilder.LATE[1] else 0.14
	w.look = 2 if e.type != CityData.ALLEY and rng.randf() < sellers else (1 if rng.randf() < 0.3 else 0)
	if rng.randf() < TOUGH_WALKERS:
		w.look = 3 + mini(int(rng.randf() * 8.0), 7)
	w.phase = rng.randf() * TAU
	w.alert = rng.randf() < 0.7
	walkers.append(w)

## Whether they would come after you for hitting them: you can tell by the look of them.
static func tough(who: Object) -> bool:
	return who.look >= 3 if who is Walker else who.look in TOUGHS

func _path_lat(e: RoadGraph.Edge) -> float:
	return minf(1.5, e.half - 0.35) if e.type == CityData.ALLEY else e.half + RoadGraph.WALK[e.type] - 0.55

## Someone who went after the rider goes back to what they were doing.
func rejoin(who: Object, p: Vector2, d: Vector2) -> void:
	var l := graph.locate(p)
	var e := graph.edges[l.edge]
	who.hunted = false
	who.fuming = false
	who.edge = e
	who.s = clampf(l.s, 1.0, e.length - 1.0)
	if who is Walker:
		who.lat = clampf(l.lat, -_path_lat(e), _path_lat(e))
		who.way = 1.0 if d.dot(e.dir) > 0.0 else -1.0
		who.cross = signf(who.lat) if who.lat != 0.0 else 1.0 # and off the road
		who.aside = Vector2.ZERO
		who.hop = p - e.at(who.s, who.lat) # from where they stand, on foot
	else:
		who.fwd = d.dot(e.dir) > 0.0
		who.lat = clampf(l.lat, -e.half, e.half)
		who.want_lat = _lane(who.kind, e, who.fwd)
		who.turning = false
		who.speed = 2.0
		who.lift = 0.0
		who.ghost = 2.5

func _walk(w: Walker, dt: float) -> void:
	var to := atan2(-w.dir.x, -w.dir.y)
	w.face = lerp_angle(w.face, to, 1.0 - exp(-dt * 9.0)) if is_finite(w.face) else to
	if w.fallen > 0.0:
		w.fallen -= dt
		var slid := w.hop * minf(1.0, dt * 4.0)
		w.hop -= slid
		w.pos += slid
		if w.fallen <= 0.0 and not w.hunted:
			rejoin(w, w.pos, w.dir)
		return
	if w.hunted:
		w.phase += 0.0 if w.fuming else dt * 16.0
		return
	w.phase += dt * 9.0
	if w.alert and w.pos.distance_squared_to(player_pos + player_vel * 0.45) < 5.0 and player_vel.length_squared() > 6.0:
		_dodge(w, player_pos)
	if w.cross != 0.0:
		w.lat += signf(w.cross) * dt * (4.0 if w.edge.rail and _train_near(w.pos) else 1.25)
		w.dir = w.edge.right * signf(w.cross)
		if absf(w.lat) >= _path_lat(w.edge) and signf(w.lat) == signf(w.cross):
			w.cross = 0.0
			w.dir = w.edge.dir * w.way
	else:
		w.s += w.way * dt * (0.85 if w.look == 2 else 1.2)
		var ends := Vector2(RoadGraph.RING + 1.0 if graph.rings.has(w.edge.a) else 3.0, RoadGraph.RING + 1.0 if graph.rings.has(w.edge.b) else 3.0)
		if w.s < ends.x and w.way < 0.0 or w.s > w.edge.length - ends.y and w.way > 0.0:
			w.way = -w.way
			w.dir = w.edge.dir * w.way
		if rng.randf() < dt * 0.05 and w.edge.inner == 0.0 and w.edge.dug == 0 and not cleared.has(w.edge.id) and not (urgent != null and urgent.roads.has(w.edge.id)) and not (w.edge.rail and _train_near(w.pos)):
			w.cross = -signf(w.lat)
	if w.aside != Vector2.ZERO: # a few quick steps out of the way
		w.hop = w.hop.move_toward(w.aside, dt * 6.5)
		if w.hop.is_equal_approx(w.aside):
			w.aside = Vector2.ZERO
	else: # and back at a stroll
		w.hop = w.hop.move_toward(Vector2.ZERO, dt * 1.3)
	w.pos = w.edge.at(w.s, w.lat) + w.hop

func _train_near(p: Vector2) -> bool:
	return train != null and not train.closed.is_empty() and train.touches(p, 45.0)

func _dodge(w: Walker, from: Vector2) -> void:
	if w.aside == Vector2.ZERO and w.hop.length() < 0.3:
		var side := Vector2(-player_dir.y, player_dir.x)
		var sg := signf((w.pos - from).dot(side))
		w.aside = side * (sg if sg != 0.0 else 1.0) * 1.7

# --------------------------------------------------------------- drawing
func _ground(a: Agent, off: Vector2) -> float:
	var p := a.pos + off
	if a.lift != 0.0:
		var e := a.edge if a.edge.deck or not a.turning else a.next
		if e.deck:
			return e.top((p - e.pa).dot(e.dir))
	return a.lift + Terrain.h(p)

func draw_all() -> void:
	var n := {}
	for m in _mm:
		n[m] = 0
	var waving := 0
	var blinking := 0
	for a in agents:
		var model: String = a.look if a.look != "" else MODEL[a.kind]
		var i: int = n[model]
		var yaw := atan2(-a.dir.x, -a.dir.y)
		var b := Basis(Vector3.UP, yaw)
		if LIGHT[a.kind]:
			b = b * Basis(Vector3.FORWARD, a.sway)
		var y := a.lift
		if a.lift != 0.0 or a.visiting or a.hunted or a.edge.high or a.turning and a.next.high:
			var up := _ground(a, a.dir * 0.8)
			var back := _ground(a, a.dir * -0.8)
			y = (up + back) * 0.5
			b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan2(up - back, 1.6)) * Basis(Vector3.FORWARD, a.sway if LIGHT[a.kind] else 0.0)
		_mm[model].set_instance_transform(i, Transform3D(b, Vector3(a.pos.x, 0.03 + y, a.pos.y)))
		_mm[model].set_instance_custom_data(i, a.paint)
		if a.kind <= BIKE_LOAD and a.bold < fans:
			_flags.set_instance_transform(waving, Transform3D(b, Vector3(a.pos.x, 0.03 + y, a.pos.y)))
			waving += 1
		n[model] = i + 1
		var side := indicating(a)
		if side != 0 and fposmod(clock / BLINK + a.paint.a * 7.0, 1.0) < 0.5:
			var at: Array = CORNERS[model]
			for z: float in [-at[2], at[3]]:
				_blinks.set_instance_transform(blinking, Transform3D(b, Vector3(a.pos.x, 0.03 + y, a.pos.y) + b * Vector3(at[0] * side, at[1], z)))
				blinking += 1
	_blinks.visible_instance_count = blinking
	_flags.visible_instance_count = waving
	for k in _mm:
		_mm[k].visible_instance_count = n[k]
	var m := []
	m.resize(WALKERS.size())
	m.fill(0)
	for w in walkers:
		var k := w.look
		var b := Basis(Vector3.UP, w.face) * Basis(Vector3.BACK, sin(w.phase) * 0.06)
		var y := absf(sin(w.phase)) * 0.06
		if w.fallen > 0.0:
			var flat := minf(1.0, minf(w.fallen * 2.0, (2.2 - w.fallen) * 6.0))
			b = b * Basis(Vector3.RIGHT, flat * 1.5)
			y = 0.15 * flat
		_walk_mm[k].set_instance_transform(m[k], Transform3D(b, Vector3(w.pos.x, y + (Terrain.h(w.pos) if w.edge.high else 0.0), w.pos.y)))
		_walk_mm[k].set_instance_custom_data(m[k], Color(0, 0, 0, w.cloth))
		m[k] += 1
	for k in m.size():
		_walk_mm[k].visible_instance_count = m[k]

## Share of vehicles standing still, for tuning.
func standing() -> float:
	var n := 0
	for a in agents:
		if a.speed < 0.5:
			n += 1
	return float(n) / maxi(1, agents.size())

## The player leans on a rider: they give way a little.
func nudge(a: Agent, away: Vector2) -> void:
	if LIGHT[a.kind] and not a.turning and not a.visiting:
		var push := away.dot(a.edge.right)
		var most := a.edge.half + (-0.4 if a.edge.deck else 0.4)
		a.lat = clampf(a.lat + push, -most, most)
		a.want_lat = a.lat + push * 4.0
		a.pos = a.edge.at(a.s, a.lat)

## Someone boxed in the player: two-wheelers shuffle aside, and the rest go as soon as
## they have room. Nobody can be ridden through.
func make_way(p: Vector2, lift := player_lift) -> void:
	for a in agents:
		if a.pos.distance_squared_to(p) < 30.0 and absf(a.lift - lift) < LEVEL:
			a.ghost = 2.0
			a.stuck = 0.0
			nudge(a, (a.pos - p).normalized() * 0.2)

## Contact between a circle, the player's unless told otherwise, and vehicles: [agent, normal, depth] or [].
func contact(p: Vector2, r: float, lift := player_lift) -> Array:
	var best := []
	var kx := floori(p.x / HASH)
	var ky := floori(p.y / HASH)
	for gx in range(kx - 1, kx + 2):
		for gy in range(ky - 1, ky + 2):
			var cell = _hash.get(Vector2i(gx, gy))
			if cell == null:
				continue
			for a in cell:
				if a.hunted and not a.fuming or absf(a.lift - lift) > LEVEL:
					continue
				var rel: Vector2 = p - a.pos
				var side := Vector2(-a.dir.y, a.dir.x)
				var l := Vector2(rel.dot(a.dir), rel.dot(side))
				var h := Vector2(HALF_LEN[a.kind], HALF_WID[a.kind])
				var q := l.clamp(-h, h)
				var diff := l - q
				var dist := diff.length()
				if dist >= r:
					continue
				var nrm := diff / dist if dist > 0.001 else Vector2(0, 1 if l.y >= 0.0 else -1)
				var depth := r - dist if dist > 0.001 else r + h.y - absf(l.y)
				if dist <= 0.001 and h.x - absf(l.x) < h.y - absf(l.y): # right inside: out by the nearest end
					nrm = Vector2(1 if l.x >= 0.0 else -1, 0)
					depth = r + h.x - absf(l.x)
				if best.is_empty() or depth > best[2]:
					best = [a, a.dir * nrm.x + side * nrm.y, depth]
	return best
