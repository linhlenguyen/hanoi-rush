class_name Airport extends Node3D
## Nội Bài, north of the Red River at the end of the road from Cầu Nhật Tân: a terminal
## along the street, parked planes, and now and then one that lands or
## takes off. The roads and bridges are in CityData; the buildings are fixed scenery.
## It is laid out square to the axes here, and at() turns it into place on the map. Where that is
## comes with the map: see CityData.AIRPORT.

const HALL := Vector2(640, -501)                ## the middle of the terminal as laid out,
static var PLACE := Vector2(-262.0, -1042.8)   ## where that is on the map,
static var TURN := 0.0063                      ## and how far all of it is turned
const LAND := Rect2(512, -652, 298, 170.5)     ## nothing else is built here
const RUNWAY := Rect2(516, -628, 284, 32)      ## its long side runs west to east
const APRON := Rect2(540, -574, 190, 52)
const GATES := [566.0, 606.0, 646.0, 686.0]    ## where planes stand, nose to the terminal
const FACE := -490.0                           ## front of the terminal, towards the road
static var EAST := Vector2.RIGHT.rotated(TURN) ## along the runway
static var SOUTH := Vector2.DOWN.rotated(TURN) ## from the terminal to the road
const PAINT := ["1f6f8b", "d8432e", "e0a92e", "3f9a5a", "2c5b9b"]

static func put(place: Vector2, turn: float) -> void:
	PLACE = place
	TURN = turn
	EAST = Vector2.RIGHT.rotated(turn)
	SOUTH = Vector2.DOWN.rotated(turn)

## Where it stands now, as a transform from one place to the next: see MapEditor.
static func pose() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -TURN), Vector3(PLACE.x, 0, PLACE.y))

static func key() -> String:
	return "airport %.2f %.2f %.4f" % [PLACE.x, PLACE.y, wrapf(TURN, 0.0, TAU)]

static func at(p: Vector2) -> Vector2:
	return PLACE + (p - HALL).rotated(TURN)

static func at3(x: float, y: float, z: float) -> Vector3:
	var p := at(Vector2(x, z))
	return Vector3(p.x, y, p.y)

## Whether a spot on the map is on its ground, or within so many metres of it.
static func holds(p: Vector2, margin := 0.0) -> bool:
	return LAND.grow(margin).has_point(HALL + (p - PLACE).rotated(-TURN))

static func reserve(b: CityBuilder) -> void:
	b._reserved.add(at(LAND.get_center()), EAST, LAND.size * 0.5)

## An item like any building, so that the editor can take it out of sight.
static func build(b: CityBuilder) -> void:
	var nodes := b.get_child_count()
	CityBuilder.Batch.item = b.items.size()
	_field(b)
	_terminal(b)
	_yard(b)
	CityBuilder.Batch.item = -1
	b.items.append({"key": key(), "tall": 0.0, "houses": [], "sights": [], "nodes": b.get_children().slice(nodes)})

static func _rect(k: MeshKit, r: Rect2, y: float, col: Color, tag := MeshKit.PLAIN) -> void:
	k.quad(at3(r.position.x, y, r.position.y), at3(r.end.x, y, r.position.y), at3(r.end.x, y, r.end.y), at3(r.position.x, y, r.end.y), Vector3.UP, col, tag)

static func _field(b: CityBuilder) -> void:
	var k := MeshKit.new()
	var tar := Color("4a4c52")
	var white := Color("e8e6dc")
	var mid := RUNWAY.get_center().y
	_rect(k, RUNWAY, 0.03, tar)
	_rect(k, APRON, 0.03, Color("8c8b85"))
	_rect(k, Rect2(536, -497, 212, 16.5), 0.03, Color("b3aa9a"), MeshKit.PAINT) # in front of the doors
	for x: float in [548.0, 714.0]: # taxiways
		_rect(k, Rect2(x - 7, RUNWAY.end.y, 14, APRON.position.y - RUNWAY.end.y), 0.032, tar)
		_rect(k, Rect2(x - 0.25, RUNWAY.end.y, 0.5, APRON.position.y - RUNWAY.end.y + 14), 0.05, Color("e0b53c"))
	_rect(k, Rect2(548, APRON.position.y + 14, 166, 0.5), 0.05, Color("e0b53c"))
	for x in GATES:
		_rect(k, Rect2(x - 0.2, APRON.position.y + 14, 0.4, 30), 0.05, Color("e0b53c"))
	var x := RUNWAY.position.x + 34.0
	while x < RUNWAY.end.x - 40.0:
		_rect(k, Rect2(x, mid - 0.45, 9, 0.9), 0.05, white)
		x += 16.0
	for end: float in [RUNWAY.position.x + 6.0, RUNWAY.end.x - 22.0]: # thresholds
		for i in 8:
			_rect(k, Rect2(end, mid - 13.4 + i * 3.5 + (1.6 if i > 3 else 0.0), 16, 1.5), 0.05, white)
	FarBank._ground_mesh(b, k)
	for i in 24: # lights along the runway
		for z: float in [RUNWAY.position.y - 1.0, RUNWAY.end.y + 1.0]:
			b.landmark(at(Vector2(RUNWAY.position.x + (i + 0.5) * RUNWAY.size.x / 24.0, z)), 0.25, Vector3(0.45, 0.5, 0.45), SOUTH, Color("ffe6a8"), 2.0)
	for i in GATES.size():
		if i == 2:
			continue # room for the next arrival
		var m := MeshInstance3D.new()
		m.mesh = plane(Color(PAINT[i]))
		m.material_override = Models.prop_material()
		m.position = at3(GATES[i], 0, -541)
		m.rotation.y = PI - TURN
		b.add_child(m)

static func _terminal(b: CityBuilder) -> void:
	var white := Color("e9ebe8")
	var glass := Color("5f93ad")
	b.begin_sight(at(Vector2(640, -503)))
	for w in [[640.0, 72.0, 11.0], [581.0, 46.0, 8.0], [699.0, 46.0, 8.0]]: # hall and two wings
		var c := Vector2(w[0], FACE - 11.0)
		b.landmark(at(c), w[2] * 0.5, Vector3(w[1], w[2], 22), SOUTH, white)
		b.landmark(at(c + Vector2(0, 11.05)), w[2] * 0.52, Vector3(w[1] - 3, w[2] - 3.0, 0.3), SOUTH, glass, 0.55)
		b.landmark(at(c - Vector2(0, 11.05)), w[2] * 0.52, Vector3(w[1] - 3, w[2] - 3.0, 0.3), SOUTH, glass, 0.55)
		var n := int(w[1] / 6.0)
		for i in n + 1: # ribs over the glass
			b.landmark(at(Vector2(w[0] - w[1] * 0.5 + 1.5 + i * (w[1] - 3.0) / n, FACE + 0.35)), w[2] * 0.5, Vector3(0.4, w[2], 0.5), SOUTH, white)
		b.landmark(at(c + Vector2(0, 1.0)), w[2] + 0.5, Vector3(w[1] + 4, 0.9, 28), SOUTH, Color("c5ccd0"))
	for i in 5: # the vaulted roof of the hall
		b.landmark(at(Vector2(640, -501)), 11.9 + i * 0.75, Vector3(68 - i * i * 2.4, 0.8, 22 - i * 3.6), SOUTH, Color("8fa6b2").lightened(i * 0.04))
	b._sign("#SÂN BAY NỘI BÀI", at(Vector2(640, FACE + 3.4)), 12.3, 22.0, 3.4, SOUTH)
	b._sign("GA ĐI", at(Vector2(581, FACE + 0.7)), 6.6, 7.0, 1.4, SOUTH)
	b._sign("GA ĐẾN", at(Vector2(699, FACE + 0.7)), 6.6, 7.0, 1.4, SOUTH)
	b.end_sight()
	b.solid.add(at(Vector2(640, FACE - 11)), EAST, Vector2(82, 11), 11.0)
	for x in GATES: # jet bridges
		b.landmark(at(Vector2(x + 4.6, -518)), 3.6, Vector3(2.4, 2.4, 13), SOUTH, Color("cfd4d6"))
		b.landmark(at(Vector2(x + 4.6, -523)), 1.3, Vector3(0.6, 2.6, 0.6), SOUTH, Color("8a8f94"))
	var t := Vector2(752, -516) # the tower
	b.begin_sight(at(t))
	b.landmark(at(t), 11.0, Vector3(4.2, 22, 4.2), SOUTH, white)
	b.landmark(at(t), 11.0, Vector3(4.2, 22, 4.2), SOUTH.rotated(PI / 4), white.darkened(0.06))
	b.landmark(at(t), 22.6, Vector3(7.4, 1.2, 7.4), SOUTH, Color("c5ccd0"))
	b.landmark(at(t), 24.6, Vector3(6.6, 2.8, 6.6), SOUTH.rotated(PI / 4), glass, 0.9)
	b.landmark(at(t), 26.4, Vector3(7.8, 0.8, 7.8), SOUTH, white)
	b.landmark(at(t), 29.0, Vector3(0.25, 5.0, 0.25), SOUTH, Color("d8432e"), 0.8)
	b.end_sight()
	b.solid.add(at(t), EAST, Vector2(3.4, 3.4), 22.0)
	for i in 2: # hangars, and freight
		var c := Vector2(766 + i * 27, -546)
		b.begin_sight(at(c))
		b.landmark(at(c), 5.0, Vector3(24, 10, 30), SOUTH, Color("b7c2c8"))
		b.landmark(at(c - Vector2(0, 15.1)), 4.2, Vector3(19, 8.2, 0.3), SOUTH, Color("5a646c"))
		b._b.gable.add(Transform3D(Basis(Vector3.UP, -TURN) * Basis.from_scale(Vector3(25.5, 4.0, 31.5)), b.v3(at(c), 10.0)), Color("3f6fa8"))
		b.end_sight()
		b.solid.add(at(c), EAST, Vector2(12, 15), 10.0)
	AirportTown.apron(b)
	for s in [["Ga đi, Sân bay Nội Bài", 581.0], ["Nhà ga T1, Sân bay Nội Bài", 625.0], ["Nhà ga T2, Sân bay Nội Bài", 655.0], ["Ga đến, Sân bay Nội Bài", 699.0]]:
		var on := b.graph.locate(at(Vector2(s[1], FACE + 6.0)))
		b.give_address(at(Vector2(s[1], FACE)), b.graph.edges[on.edge].at(on.s, on.lat * 0.98), SOUTH, s[0])

## The forecourt with taxis and flags, trees by the road, and the fence that keeps bikes off the runway.
static func _yard(b: CityBuilder) -> void:
	for i in 9:
		var p := Vector2(604 + i * 12.5, FACE + 3.0)
		b.put((["taxi", "taxi_mpv", "taxi_hatch"] if i % 3 else ["car", "suv", "mpv"])[i / 3], at(p), 0.0, Vector3.ONE, EAST, [Color("f2f0ea"), Color("2f9d5b"), Color("e8b23a")][i % 3])
		b.solid.add(at(p), EAST, Vector2(2.2, 1.0), 1.5)
	for i in 6:
		var p := Vector2(745 + i * 2.2, -484)
		b.landmark(at(p), 4.0, Vector3(0.12, 8, 0.12), SOUTH, Color("d8d8d4"))
		b.landmark(at(p + Vector2(0.75, 0)), 7.2, Vector3(1.4, 0.95, 0.05), SOUTH, Color("da251d") if i % 2 == 0 else Color("2c6bb0"), 0.2)
		if i % 2 == 0:
			b.flag_star(at(p + Vector2(0.75, 0)), 7.2, 0.95, SOUTH, 0.1)
	for i in 30: # across the road, where nobody has built
		var p := at(Vector2(530 + i * 8.2, b.rng.randf_range(-454, -452)))
		if not b._reserved.overlaps(p, EAST, Vector2(1.2, 1.2)) and b._off_road(p, 2.5) and FarBank.dry(p, 1.0):
			FarBank.tree(b, "areca" if i % 2 else "longan", p, 0.9)
	var w := Vector2(514, -486)
	var e := Vector2(808, -486)
	var n := LAND.position.y + 2.0
	for q in [[w, Vector2(558, -491)], [Vector2(724, -491), e], [w, Vector2(w.x, n)], [Vector2(w.x, n), Vector2(e.x, n)], [Vector2(e.x, n), e]]: # either side of the terminal, and all the way round
		var a: Vector2 = q[0]
		var z: Vector2 = q[1]
		var posts := roundi(a.distance_to(z) / 4.0)
		b.solid.add(at((a + z) * 0.5), (z - a).normalized().rotated(TURN), Vector2(a.distance_to(z) * 0.5, 0.25), 2.2)
		for i in posts:
			var c := a.lerp(z, (i + 0.5) / posts)
			b.landmark(at(c), 1.2, Vector3(0.12, 2.4, 0.12), SOUTH, Color("8a9298"))
			for y: float in [0.6, 1.4, 2.2]:
				b.landmark(at(c), y, Vector3(4.0, 0.06, 0.06), (z - a).normalized().rotated(TURN).orthogonal(), Color("a9b1b6"))

## A small airliner, its nose towards -Z.
static func plane(paint: Color) -> ArrayMesh:
	var k := MeshKit.new()
	var white := Color("eef0ee")
	var y := 3.1
	var rings := [[-15.6, 0.15, -0.5], [-14.4, 1.0, -0.25], [-12.0, 1.75, 0.0], [8.0, 1.8, 0.0], [13.0, 1.1, 0.55], [16.2, 0.3, 1.0]]
	for r in rings.size() - 1:
		for i in 10:
			var q := []
			for u in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				var a: float = TAU * u[1] / 10.0
				q.append(Vector3(cos(a) * rings[u[0]][1], y + rings[u[0]][2] + sin(a) * rings[u[0]][1], rings[u[0]][0]))
			var out := Vector3(cos(TAU * (i + 0.5) / 10.0), sin(TAU * (i + 0.5) / 10.0), 0)
			k.quad(q[0], q[1], q[2], q[3], out, paint if r >= 3 and out.y > -0.2 else (white if out.y > -0.5 else Color("b9c0c4")))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.78 * s, y + 0.4, -1.5), Vector3(0.12, 0.35, 19.0), Color("31414c"), Vector2(0, 0.8)) # windows
		k.box(Vector3(0.62 * s, y + 0.62, -13.4), Vector3(0.9, 0.5, 0.9), Color("28343c"))
		for w in [[-3.2, 3.4, 14.8, 4.6, 1.2, 2.55, 3.6], [12.2, 14.6, 5.6, 14.6, 1.4, 3.9, 4.1]]: # wing and tailplane: root front, root back, reach, tip front, tip length, heights
			var a := Vector3(0.9 * s, w[5], w[0])
			var c := Vector3(0.9 * s, w[5], w[1])
			var d := Vector3(w[2] * s, w[6], w[3] + w[4])
			var e := Vector3(w[2] * s, w[6], w[3])
			k.quad(a, c, d, e, Vector3.UP, Color("dfe3e4"))
			k.quad(a - Vector3(0, 0.3, 0), c - Vector3(0, 0.3, 0), d, e, Vector3.DOWN, Color("a9b0b4"))
			k.quad(a, e, a - Vector3(0, 0.3, 0), a - Vector3(0, 0.3, 0), Vector3.FORWARD, Color("c8cdd0"))
		k.cyl(Vector3(4.9 * s, 1.75, -0.4), 0.85, 3.2, paint, 10, 0.65, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
		k.box(Vector3(1.9 * s, 0.75, 1.6), Vector3(0.5, 1.5, 1.0), Color("2b2d31"))
	k.box(Vector3(0, 0.7, -11.5), Vector3(0.35, 1.4, 0.8), Color("2b2d31"))
	for s: float in [-0.13, 0.13]: # the fin
		k.quad(Vector3(s, y + 1.2, 10.4), Vector3(s, y + 1.2, 15.4), Vector3(s, y + 6.4, 17.0), Vector3(s, y + 6.4, 15.0), Vector3(s, 0, 0), paint)
	k.quad(Vector3(-0.13, y + 1.2, 10.4), Vector3(0.13, y + 1.2, 10.4), Vector3(0.13, y + 6.4, 15.0), Vector3(-0.13, y + 6.4, 15.0), Vector3.FORWARD, paint.lightened(0.15))
	return k.build()

# ---------------------------------------------------------------- one that flies
const PAUSE := [35.0, 80.0]        ## seconds between two flights
const TAKES := 26.0
var _jet := MeshInstance3D.new()
var _t := -12.0
var _lands := true

func _ready() -> void:
	_jet.mesh = plane(Color(PAINT[2]))
	_jet.material_override = Models.prop_material()
	_jet.visible = false
	add_child(_jet)

func _process(dt: float) -> void:
	_t += dt
	if _t < 0.0:
		return
	if _t > TAKES:
		_t = -randf_range(PAUSE[0], PAUSE[1])
		_lands = not _lands
		_jet.visible = false
		return
	_jet.visible = true
	var p := spot(_t, _lands)
	var q := spot(_t + 0.1, _lands)
	_jet.position = p
	_jet.basis = Basis.looking_at((q - p).normalized() if q.distance_to(p) > 0.01 else Vector3.RIGHT, Vector3.UP)

## Where it is t seconds in: down from the west and braking, or the other way about.
static func spot(t: float, lands: bool) -> Vector3:
	var u := t / TAKES
	if not lands:
		u = 1.0 - u
	# far out at u 0, touches down at 0.55, has slowed right down at 1
	var x := lerpf(-420.0, 545.0, u / 0.55) if u < 0.55 else 545.0 + 225.0 * (1.0 - pow(1.0 - (u - 0.55) / 0.45, 2.0))
	var h := 150.0 * pow(maxf(0.0, 1.0 - u / 0.55), 1.5)
	return at3(x if lands else RUNWAY.position.x + RUNWAY.end.x - x, h, RUNWAY.get_center().y)
