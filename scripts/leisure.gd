class_name Leisure extends Node3D
## People enjoying themselves: joggers and cyclists circling the lakes, aerobics
## classes, badminton, tennis, pickleball, đá cầu, football, tai chi and chess. Everyone steps out of
## the way of a motorbike. The spots come from CityBuilder.activities and loops.

const SIGHT := 130.0             ## nothing further off is moved or drawn
const LOOKS := ["jogger", "person", "hat", "dancer", "racket", "bicycle", "ball", "shuttle", "attendant", "paddle", "lime_ball"]
const MAX := 500
## How the ball travels: reach either side of the net, lowest and extra height, speed, sideways.
const RALLY := {"badminton": [3.2, 1.7, 2.4, 0.8, 1.6], "pavement_badminton": [2.7, 1.7, 1.9, 0.85, 0.5], "tennis": [9.0, 0.8, 1.3, 0.5, 2.6], "pickleball": [4.6, 0.6, 0.9, 0.85, 1.4]}

class Actor:
	var look: int
	var home: Vector2             ## within the group, before turning
	var yaw: float
	var beat: float               ## phase, so that nobody moves in step unless they should
	var cloth: float
	var move: String

class Group:
	var kind: String
	var at: Vector2
	var out: Vector2
	var cast: Array[Actor] = []

class Runner:
	var way: CityData.Shore
	var c: Vector2
	var r: Vector2
	var a: float
	var speed: float              ## m/s, negative = the other way round
	var lane: float
	var look: int
	var cloth: float
	var paint: Color

var groups: Array[Group] = []
var runners: Array[Runner] = []
var player_pos := Vector2.INF
var shown := 0
var asleep := false              ## late at night only the pump staff are up
var _mm: Array[MultiMesh] = []
var _n: Array[int] = []
var _time := 0.0
var rng := RandomNumberGenerator.new()

func setup(city: CityBuilder) -> void:
	rng.seed = 12
	for l in LOOKS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = Models.plain_colours() # the browser renderer paints them black without
		mm.use_custom_data = true
		mm.mesh = Models.get_mesh(l)
		mm.instance_count = MAX
		Models.whiten(mm)
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Models.prop_material()
		mi.custom_aabb = AABB(Vector3(-1200, -5, -1200), Vector3(2400, 40, 2400))
		add_child(mi)
		_mm.append(mm)
		_n.append(0)
	for a in city.activities:
		_group(a[0], a[1], a[2])
	for p in city.pois:
		if p.kind == "fuel": # the staff; Forecourt brings the customers
			_group("pumps", p.stop + (RoadGraph.WALK[city.graph.edges[p.edge].type] + 5.8) * -p.out, p.out)
	for l in city.loops:
		for i in int(l[2]):
			var w := Runner.new()
			w.c = l[0]
			w.r = l[1]
			w.way = l[3]
			w.a = rng.randf() * TAU
			var kind := rng.randf()
			w.look = 5 if kind < 0.3 else (0 if kind < 0.72 else (1 if kind < 0.9 else 2))
			w.speed = (rng.randf_range(3.4, 4.6) if w.look == 5 else rng.randf_range(2.2, 3.3) if w.look == 0 else rng.randf_range(1.0, 1.4)) * (1.0 if rng.randf() < 0.6 else -1.0)
			w.lane = rng.randf_range(1.5, 2.7)
			w.cloth = rng.randf()
			w.paint = Color.from_hsv(rng.randf(), 0.6, 0.8)
			w.paint.a = w.cloth
			runners.append(w)

func _add(g: Group, look: String, x: float, z: float, yaw: float, move: String, beat := -1.0) -> void:
	var a := Actor.new()
	a.look = LOOKS.find(look)
	a.home = Vector2(x, z)
	a.yaw = yaw
	a.move = move
	a.beat = beat if beat >= 0.0 else rng.randf() * TAU
	a.cloth = rng.randf()
	g.cast.append(a)

## Positions are for a group facing south; people face -Z at yaw 0.
func _group(kind: String, at: Vector2, out: Vector2) -> void:
	var g := Group.new()
	g.kind = kind
	g.at = at
	g.out = out
	match kind:
		"aerobics": # three rows and a leader, all on the same beat
			for i in 12:
				_add(g, "dancer", (i % 4 - 1.5) * 1.9 + (0.5 if i / 4 % 2 else 0.0), -2.9 + (i / 4) * 1.9, PI, "dance", 0.12 * (i / 4))
			_add(g, "dancer", 0.0, 3.4, 0.0, "dance", 0.0)
		"badminton":
			for i in 4:
				_add(g, "racket", 1.2 if i % 2 else -1.2, (3.4 if i < 2 else -3.4) + (0.7 if i % 2 else -0.6), 0.0 if i < 2 else PI, "rally")
			_add(g, "shuttle", 0, 0, 0, "shuttle", 0.0)
		"pavement_badminton":
			for i in 2:
				_add(g, "racket", 0.0, 3.0 if i else -3.0, 0.0 if i else PI, "volley")
			_add(g, "person", 0.9, 4.0, PI / 2, "watch")
			_add(g, "shuttle", 0, 0, 0, "shuttle", 0.0)
		"tennis":
			for i in 2:
				_add(g, "racket", 0.0, 9.4 if i else -9.4, 0.0 if i else PI, "cover")
			_add(g, "person", 5.6, -2.2, PI / 2, "watch")
			_add(g, "lime_ball", 0, 0, 0, "shuttle", 0.0)
		"pickleball": # doubles on both courts
			for c in 2:
				for i in 4:
					_add(g, "paddle", (c * 2 - 1) * 3.45 + (1.2 if i % 2 else -1.2), (3.9 if i < 2 else -3.9) + (0.8 if i % 2 else -0.8), 0.0 if i < 2 else PI, "volley")
				_add(g, "lime_ball", (c * 2 - 1) * 3.45, 0, 0, "shuttle", c * 1.7)
		"football":
			for i in 7:
				_add(g, "jogger", 0, 0, 0, "chase", i * TAU / 7.0)
			_add(g, "ball", 0, 0, 0, "ball", 0.0)
		"da_cau":
			for i in 4:
				var a := TAU * i / 4.0 + 0.4
				_add(g, "person", cos(a) * 1.8, sin(a) * 1.8, atan2(cos(a), sin(a)), "kick", i * PI / 2)
			_add(g, "shuttle", 0, 0, 0, "feather", 0.4)
		"tai_chi":
			for i in 9:
				_add(g, "dancer", (i % 3 - 1) * 2.2, (i / 3 - 1) * 2.2, PI, "slow", 0.0)
		"chess": # onlookers; the players are part of the table
			_add(g, "person", 0.2, -1.05, PI, "watch")
			_add(g, "hat", 0.9, 1.0, -0.4, "watch")
			_add(g, "person", -0.7, 1.05, 0.4, "watch")
		"pumps":
			_add(g, "attendant", 0.75, 0.15, PI - 0.5, "watch")
			_add(g, "attendant", -0.75, 0.15, PI + 0.5, "watch")
		"gym":
			for i in 3:
				_add(g, "person", (i - 1) * 2.2, 0.0, PI, ["walk", "dip", "walk"][i])
	groups.append(g)

func step(dt: float) -> void:
	_time += dt
	_n.fill(0)
	shown = 0
	for w in runners:
		if asleep:
			break
		if not w.way.pts.is_empty():
			w.a += w.speed * dt / w.way.pace(w.a)
			var on: Array = w.way.at(w.a)
			var spot: Vector2 = on[0] + on[1] * w.lane
			if spot.distance_squared_to(player_pos) < SIGHT * SIGHT:
				_run(w, spot, -(on[1] as Vector2).orthogonal() * signf(w.speed))
			continue
		var ring := w.r + Vector2.ONE * w.lane
		w.a += w.speed * dt / maxf(4.0, (Vector2(-sin(w.a), cos(w.a)) * ring).length())
		var u := Vector2(cos(w.a), sin(w.a))
		var p := w.c + u * ring
		if p.distance_squared_to(player_pos) > SIGHT * SIGHT:
			continue
		var d := (Vector2(-u.y, u.x) * ring).normalized() * signf(w.speed)
		_run(w, p, d)
	for g in groups:
		if asleep and g.kind != "pumps" or g.at.distance_squared_to(player_pos) > SIGHT * SIGHT:
			continue
		var turn := atan2(g.out.x, g.out.y)
		var side := Vector2(g.out.y, -g.out.x)
		for a in g.cast:
			_act(g, a, turn, side)
	for i in LOOKS.size():
		_mm[i].visible_instance_count = _n[i]

func _run(w: Runner, p: Vector2, d: Vector2) -> void:
	var bob := absf(sin(_time * absf(w.speed) * 3.2 + w.cloth * 9.0)) * (0.0 if w.look == 5 else 0.05 if w.look > 0 else 0.13)
	_draw(w.look, _aside(p), bob, Basis(Vector3.UP, atan2(-d.x, -d.y)), w.paint if w.look == 5 else Color(0, 0, 0, w.cloth))

func _act(g: Group, a: Actor, turn: float, side: Vector2) -> void:
	var t := _time
	var at := a.home
	var y := 0.0
	var yaw := a.yaw
	var lean := Basis.IDENTITY
	match a.move:
		"dance": # step to one side and the other with a hop
			at.x += sin(t * 3.4 - a.beat) * 0.35
			y = absf(sin(t * 6.8 - a.beat)) * 0.12
			lean = Basis(Vector3.BACK, sin(t * 3.4 - a.beat) * 0.16)
		"slow":
			at.x += sin(t * 0.5) * 0.4
			yaw += sin(t * 0.35) * 0.7
			lean = Basis(Vector3.BACK, sin(t * 0.5 + 0.6) * 0.1)
		"rally":
			at += Vector2(sin(t * 1.3 + a.beat) * 0.9, sin(t * 0.9 + a.beat * 2.0) * 0.8)
			y = maxf(0.0, sin(t * 2.6 + a.beat)) * 0.3
		"shuttle": # over the net once a second or so
			var r: Array = RALLY[g.kind]
			t += a.beat
			var f := pingpong(t * r[3], 1.0)
			at = a.home + Vector2(sin(t * 0.9) * r[4], lerpf(-r[0], r[0], f))
			y = r[1] + sin(f * PI) * r[2]
		"volley": # close quarters
			at += Vector2(sin(t * 1.5 + a.beat) * 0.45, sin(t * 0.9 + a.beat * 2.0) * 0.5)
			y = maxf(0.0, sin(t * 2.4 + a.beat)) * 0.14
		"cover": # from one side of the baseline to the other
			at += Vector2(sin(t * 0.9 + (0.0 if a.home.y > 0.0 else 0.6)) * 2.4, sin(t * 0.7 + a.beat) * 0.6)
			y = absf(sin(t * 7.0)) * 0.06
		"chase": # a pack of children after the ball
			var b := _ball(t - 0.35)
			at = b + Vector2(cos(a.beat + t * 0.5), sin(a.beat + t * 0.5)) * (0.9 + 1.3 * absf(sin(a.beat * 3.0)))
			var to := _ball(t) - at
			yaw = atan2(-to.x, -to.y)
			y = absf(sin(t * 9.0 + a.beat)) * 0.12
		"ball":
			at = _ball(t)
			y = 0.14 + absf(sin(t * 3.1)) * 0.25
		"kick":
			var up := maxf(0.0, sin(t * 2.4 + a.beat))
			y = up * up * 0.16
			lean = Basis(Vector3.RIGHT, -up * 0.2)
		"feather": # goes from foot to foot round the ring
			var k := t * 2.4 / (PI / 2)
			var i0 := floorf(k)
			var p0 := Vector2.from_angle(-i0 * PI / 2 + 0.4) * 1.3
			var p1 := Vector2.from_angle(-(i0 + 1.0) * PI / 2 + 0.4) * 1.3
			at = p0.lerp(p1, k - i0)
			y = 0.5 + sin((k - i0) * PI) * 1.9
		"walk":
			y = 0.35
			at.y += sin(t * 2.8 + a.beat) * 0.12
			lean = Basis(Vector3.RIGHT, sin(t * 2.8 + a.beat) * 0.12)
		"dip":
			y = 0.35 + absf(sin(t * 1.4 + a.beat)) * 0.4
		"watch":
			yaw += sin(t * 0.4 + a.beat) * 0.25
	var p := g.at + side * at.x + g.out * at.y
	var flies := a.move in ["shuttle", "feather", "ball"]
	_draw(a.look, p if flies else _aside(p), y, Basis(Vector3.UP, turn + yaw) * lean, Color(0, 0, 0, a.cloth))

func _ball(t: float) -> Vector2:
	return Vector2(sin(t * 0.71) * 3.6 + sin(t * 1.9) * 0.9, sin(t * 0.93 + 1.0) * 2.6 + cos(t * 2.3) * 0.6)

## People step clear of the bike.
func _aside(p: Vector2) -> Vector2:
	var d := p - player_pos
	var l := d.length()
	return p if l > 2.4 or l < 0.01 else player_pos + d / l * (1.5 + l * 0.375)

func _draw(look: int, p: Vector2, y: float, b: Basis, custom: Color) -> void:
	var i := _n[look]
	if i < MAX:
		_mm[look].set_instance_transform(i, Transform3D(b, Vector3(p.x, y + Terrain.h(p), p.y)))
		_mm[look].set_instance_custom_data(i, custom)
		_n[look] = i + 1
		shown += 1
