class_name Leisure extends Node3D
## People enjoying themselves: joggers and cyclists circling the lakes, aerobics
## classes, badminton, tennis, pickleball, đá cầu, football, tai chi and chess. Everyone steps out of
## the way of a motorbike. The spots come from CityBuilder.activities and loops.

const SIGHT := 130.0             ## nothing further off is moved or drawn
const LOOKS := ["jogger", "person", "hat", "dancer", "racket", "bicycle", "ball", "shuttle", "attendant", "paddle", "lime_ball", "pupil", "nurse", "ao_dai", "ao_dai_yellow", "ao_dai_red", "ao_dai_white", "ao_dai_pink", "photographer"]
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
	var due := 0.0                ## at a school or a hospital: there while more than this share of them is
	var here := true

class Group:
	var kind: String
	var at: Vector2
	var out: Vector2
	var cast: Array[Actor] = []
	var near := false             ## drawn just now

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
var player_dir := Vector2.UP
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
		mi.custom_aabb = AABB(Vector3(-1500, -5, -1500), Vector3(3000, 40, 3000))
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
		"parents": # in front of the gate, looking at it; a few stroll up and down
			for i in 30:
				if i % 5 == 4:
					_add(g, "person", rng.randf_range(-8.0, 3.0), rng.randf_range(12.2, 13.8), -PI / 2, "stroll")
				else:
					var by := rng.randf_range(-2.4, 2.4) if i % 3 == 0 else rng.randf_range(-13.0, 13.0)
					_add(g, "hat" if i % 6 == 1 else "person", by, rng.randf_range(7.4, 13.6) if absf(by) < 2.5 else rng.randf_range(12.0, 13.8), rng.randf_range(-0.7, 0.7), "watch")
				g.cast[-1].due = (i + 0.5) / 31.0
		"pupils": # out of the gate and round their parents
			for i in 34:
				var out_far := i % 2 == 0
				_add(g, "pupil", rng.randf_range(-1.6, 1.6) if not out_far else rng.randf_range(-11.0, 11.0), rng.randf_range(4.5, 11.5) if not out_far else rng.randf_range(12.2, 13.7), 0.0, "mill")
				g.cast[-1].due = (i + 0.5) / 35.0
		"recess":
			for i in 9:
				_add(g, "pupil", 0, 0, 0, "chase", i * TAU / 9.0)
			_add(g, "ball", 0, 0, 0, "ball", 0.0)
		"depot": # mechanics round the pit and the tyres, drivers and passengers in the yard
			for q in [["attendant", 6.4, -8.6, 0.4, "watch"], ["attendant", 9.6, -5.0, -PI / 2, "watch"], ["attendant", 11.4, 7.6, PI / 2, "watch"], ["person", -4.0, 1.0, 0.0, "stroll"], ["person", -9.6, 2.6, PI / 2, "watch"], ["person", -9.0, 3.8, PI, "watch"], ["hat", 2.0, 6.0, PI, "stroll"], ["hat", -7.6, -3.4, PI, "watch"], ["person", -6.6, -3.2, PI, "watch"]]:
				_add(g, q[0], q[1], q[2], q[3], q[4])
				g.cast[-1].due = (g.cast.size() - 0.5) / 10.0
		"clinic": # people wait, come and go, and look for someone to take them home
			for i in 40:
				var k := i % 8
				if k == 0:
					_add(g, "nurse", rng.randf_range(-5.0, 5.0), rng.randf_range(-2.0, 2.4), PI, "stroll")
				elif k < 4: # through both gates in the fence
					_add(g, "person" if k < 3 else "hat", (7.9 + rng.randf_range(-2.4, 2.4)) * (1.0 if k == 2 else -1.0), rng.randf_range(6.6, 7.4), PI, "stroll")
				elif k < 6:
					_add(g, "person", rng.randf_range(-4.0, 4.0), rng.randf_range(5.0, 9.0), rng.randf() * TAU, "watch")
				else:
					_add(g, "hat" if k == 7 else "person", rng.randf_range(-13.0, 13.0), rng.randf_range(13.0, 14.2), PI + rng.randf_range(-0.8, 0.8), "watch")
				g.cast[-1].due = (i * 7 % 40 + 0.5) / 41.0
		"photos": # friends in áo dài lined up for a picture, sometimes one walking up to join them
			var n := rng.randi_range(2, 6)
			var alike := rng.randf() < 0.35 # all in the same
			var kinds := ["ao_dai", "ao_dai_red", "ao_dai_white", "ao_dai_pink", "ao_dai_yellow"]
			var one: String = kinds[rng.randi() % 5]
			for i in n:
				_add(g, one if alike else kinds[rng.randi() % 5], (i - (n - 1) * 0.5) * 0.72, 0.18 * (i % 2), PI + (i - (n - 1) * 0.5) * 0.12, "pose")
			_add(g, "photographer", rng.randf_range(-0.4, 0.4), 3.2 + n * 0.2, 0.0, "aim")
			if rng.randf() < 0.45:
				_add(g, kinds[rng.randi() % 5], rng.randf_range(2.6, 3.4), rng.randf_range(-3.5, 1.0), rng.randf() * TAU, "stroll")
		"shoppers": # between the rows of a flower market: some stroll, some look, and a picture in áo dài
			for i in 16:
				var out_row := [-3.4, 0.2, 3.4][i % 3] as float
				if i % 4 == 0:
					_add(g, "hat" if i % 8 else "person", rng.randf_range(-9.0, 2.0), out_row, -PI / 2, "stroll")
				else:
					_add(g, "person" if i % 5 else ["ao_dai_red", "ao_dai_pink", "ao_dai_yellow"][i % 3], rng.randf_range(-9.0, 9.0), out_row, PI * (i % 2), "watch")
		"buyers": # the same along a pavement
			for i in 6:
				_add(g, "person" if i % 3 else "ao_dai_red" if i else "hat", rng.randf_range(-7.0, 6.0) if i % 2 else -7.0, rng.randf_range(-0.3, 0.3), -PI / 2 if i % 2 == 0 else PI * (i % 4 / 3), "stroll" if i % 2 == 0 else "watch")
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
		if asleep and not g.kind in ["pumps", "clinic", "depot"] or g.at.distance_squared_to(player_pos) > SIGHT * SIGHT:
			g.near = false
			continue
		var share := _share(g.kind)
		var fresh := not g.near
		g.near = true
		var turn := atan2(g.out.x, g.out.y)
		var side := Vector2(g.out.y, -g.out.x)
		for a in g.cast:
			if a.here != (share > a.due) and (fresh or CityBuilder.unseen(g.at + side * a.home.x + g.out * a.home.y, player_pos, player_dir)):
				a.here = not a.here
			if a.here:
				_act(g, a, turn, side)
	for i in LOOKS.size():
		_mm[i].visible_instance_count = _n[i]

## How many of a group are there at this hour, 0 to 1.
func _share(kind: String) -> float:
	match kind:
		"parents": return Civic.waiting(GS.minute)
		"pupils": return Civic.let_out(GS.minute)
		"recess": return 1.0 if Civic.in_class(GS.minute) else 0.0
		"clinic", "depot": return 0.5 if asleep else 1.0
	return 1.0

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
		"stroll": # seven metres one way and back
			var on := fposmod(t * 1.1 + a.beat * 5.0, 14.0)
			at += Vector2(-sin(a.yaw), -cos(a.yaw)) * pingpong(on, 7.0)
			yaw += PI if on > 7.0 else 0.0
			y = absf(sin(t * 5.0 + a.beat)) * 0.04
		"mill":
			at += Vector2(sin(t * 0.7 + a.beat) * 0.9, cos(t * 0.9 + a.beat * 2.0) * 0.6)
			yaw = atan2(-cos(t * 0.7 + a.beat), sin(t * 0.9 + a.beat * 2.0))
			y = absf(sin(t * 6.0 + a.beat)) * 0.09
		"pose": # still for the picture, then another one
			var pick := floorf(t * 0.3 + a.beat)
			yaw += sin(pick * 2.4 + a.beat) * 0.28
			lean = Basis(Vector3.BACK, sin(pick * 1.7 + a.beat * 3.0) * 0.09)
		"aim":
			at += Vector2(sin(t * 0.35 + a.beat) * 0.5, sin(t * 0.5 + a.beat) * 0.3)
			yaw = atan2(at.x, at.y)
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
