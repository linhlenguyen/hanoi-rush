class_name Trouble extends Node3D
## Everyone who may come after the rider: traffic police who saw something, and
## people who have just been hit. All of them hunt the same way: straight at
## the rider when nothing stands between, otherwise along the rider's own trail.

const FINES := {"red": 120, "wrong": 100, "pavement": 50, "block": 80, "hit": 160, "walk": 80}   ## thousand dong
const WHY := {"red": "running a red light", "wrong": "riding on the wrong side", "pavement": "riding on the pavement", "block": "blocking the road", "hit": "hitting someone", "walk": "riding on a walking street"}
const WARN := {"wrong": "WRONG SIDE", "pavement": "ON THE PAVEMENT", "block": "BLOCKING THE ROAD", "walk": "WALKING STREET"}
const PATIENCE := {"wrong": 1.6, "pavement": 0.9, "walk": 3.0}   ## seconds of it before an officer acts
const RUNAWAY := 1.5             ## the fine is multiplied by this if you made them chase you
const SEE := 42.0                ## how far an officer notices things, metres
const COP_SPEED := 12.6          ## m/s; a sound, unloaded scooter does 14
const RIDER_SPEED := 12.0
const WALKER_SPEED := 5.2
const CATCH := 2.6               ## this close, and they have you
const POSTS_ON_ROADS := 9        ## officers away from junctions, on top of RoadGraph.CHECKPOINTS
const AT_NIGHT := [3, 1]         ## how many are left after 21:00: at junctions, and along the roads
const BLOCK_NAG := 6.0           ## seconds of holding people up before they shout
const BLOCK_CALL := 13.0         ## and before somebody fetches the police
const YELLS := ["Đi đứng kiểu gì thế!", "Mắt để đâu đấy?", "Ê! Nhìn đường đi!", "Trời ơi là trời!", "Mù à?!", "Có biết đi xe không?", "Ối giời ơi!", "Đi ẩu thế!", "Vội đi đâu đấy?!", "Ơ hay nhỉ!"]
const THREATS := ["Đứng lại đấy!", "Lại đây tao bảo!", "Chạy đâu cho thoát!", "Đứng lại! Đền đi!", "Mày chết với tao!"]
const BLOWS := ["Cho chừa!", "Nhớ mặt tao đấy!", "Đáng đời!", "Lần sau chừa nhé!"]
const NAGS := ["Tránh ra!", "Đi đi chứ!", "Xe gì mà chắn đường!", "Dẹp vào lề đi!", "Đỗ thế à?!"]

const HORN := ["Bấm còi gì lắm thế!", "Điếc hết cả tai!", "Còi vừa vừa thôi!", "Nhà có mỗi cái còi à?", "Bóp còi ít thôi!", "Giật cả mình!", "Ồn quá đi mất!", "Làm gì mà còi inh ỏi thế?", "Nghe rồi, nghe rồi!", "Còi nữa là tôi nhét bông vào tai đấy!", "Có còi thì ai chẳng có!", "Từ từ thì chết ai!", "Trời ơi, đau cả đầu!"]
const HORN_JAM := ["Tắc đường, còi thì được gì!", "Còi nữa cũng có đi được đâu!", "Ai cũng đang kẹt đây này!"]
const HORN_NIGHT := ["Đêm hôm rồi còn bóp còi!", "Cho người ta ngủ với!", "Khuya rồi, bé bé thôi!"]
const HORN_BORED := 4.0            ## this many hoots in a row and those close by have had enough
const HORN_FADES := 0.45           ## hoots forgotten a second
const HORN_NEAR := 9.0             ## how close they are, metres

enum {POST, HUNT, LEAVE}

class Hunter:
	var deck := -1               ## the flyover they are on, or -1
	var state := POST
	var who: Object = null        ## the Traffic.Agent or Traffic.Walker this is, null for police
	var node: Node3D = null       ## police only
	var pos: Vector2
	var dir := Vector2.UP
	var speed := 0.0
	var vmax := 0.0
	var home: Vector2             ## an officer's post
	var home_dir: Vector2
	var called := false           ## sent for, has no post
	var why := ""
	var path := PackedVector2Array()  ## to follow before (or instead of) the trail
	var crumb := 0
	var sees := false
	var time := 0.0
	var lost := 0.0
	var close := 0.0
	var wait := 0.0
	var mad := 0.0                ## seconds since they lost their temper
	var solid := false            ## rides round other vehicles, not through them
	var lift := 0.0               ## how high up a flyover
	var held := 0.0               ## seconds without getting on
	var veer := 0.0               ## the way round they are taking

var game: Node
var city: CityBuilder
var graph: RoadGraph
var traffic: Traffic
var player: PlayerBike
var cops: Array[Hunter] = []
var angry: Array[Hunter] = []
var shouts: Array = []            ## [who has a pos, text, age, colour]
var warning := ""                 ## what you are doing wrong right now
var stopped := 0.0                ## seconds left at the roadside with an officer
var _fined: Hunter = null
var _calm := 0.0                  ## no new offences for a moment after a fine
var _trail := PackedVector2Array()
var _trail_from := 0              ## index of the first point still kept
var _wrong := {"wrong": 0.0, "pavement": 0.0, "walk": 0.0}
var _tick := 0
var _held := 0                    ## vehicles waiting behind the rider
var _block := 0.0
var _nag := 0.0
var _bump := 0.0
var _nudge := 0.0                  ## still the same light knock
var _hoots := 0.0                  ## of your horn lately
var _hushed := 0.0                 ## until the next one complains about it
var _tutted := 0.0                 ## until the next one may yell about one
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	city = g.city
	graph = g.graph
	traffic = g.traffic
	player = g.player
	player.bumped.connect(_bumped)
	player.nudged.connect(_nudged)
	player.honked.connect(_honked)

func clear() -> void:
	for h in cops:
		h.node.queue_free()
	cops.clear()
	for h in angry:
		_let_go(h)
	angry.clear()
	shouts.clear()
	warning = ""
	stopped = 0.0
	_fined = null
	_calm = 0.0
	_block = 0.0
	_hoots = 0.0
	_hushed = 0.0
	_trail = PackedVector2Array([player.pos])
	_trail_from = 0

var _few := false

## Changes the guard after dark and at dawn, when nobody is looking.
func _change_guard() -> void:
	if GS.night != _few and hunted() == null and stopped <= 0.0 and spotted().is_empty():
		new_day()

## Puts the day's officers out: at the marked junctions, and here and there along the roads.
func new_day() -> void:
	clear()
	rng.seed = hash("police%d%s" % [GS.day, GS.night])
	var few := GS.night             # fewer of them after dark
	_few = few
	graph.manned.clear()
	for n in graph.police:
		if few and graph.manned.size() >= AT_NIGHT[0]:
			break
		graph.manned[n] = true
		var e := graph.edges[graph.node_edges[n][0]]
		var out := e.dir if e.a == n else -e.dir
		var side := Vector2(-out.y, out.x)
		_post(graph.nodes[n] + (out + side).normalized() * (graph.node_trim[n] * 1.25), -(out + side).normalized())
	var tries := 300
	var left: int = AT_NIGHT[1] if few else POSTS_ON_ROADS
	while left > 0 and tries > 0:
		tries -= 1
		var e := graph.edges[rng.randi() % graph.edges.size()]
		if e.type == CityData.ALLEY or e.length < 45.0:
			continue
		if e.deck:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := e.at(rng.randf_range(15.0, e.length - 15.0), (e.half + 0.8) * side)
		if city.solid.push_out(p, 0.7)[1] == Vector2.ZERO and city._off_road(p, 0.2) and p.distance_to(player.pos) > 60.0:
			_post(p, -e.right * side)
			left -= 1

func _part(id: String, at := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh(id)
	m.material_override = Models.prop_material()
	m.position = at
	return m

func _officer(p: Vector2, d: Vector2) -> Hunter:
	var h := Hunter.new()
	h.pos = p
	h.dir = d
	h.vmax = COP_SPEED
	h.solid = true
	h.node = Node3D.new()
	h.node.add_child(_part("police"))
	h.node.add_child(_part("police_moto", Vector3(1.1, 0, 0.3)))
	h.node.add_child(_part("police_rider"))
	add_child(h.node)
	cops.append(h)
	_place(h)
	return h

func _post(p: Vector2, d: Vector2) -> void:
	var h := _officer(p, d)
	h.home = p
	h.home_dir = d

func _place(h: Hunter) -> void:
	h.node.position = Vector3(h.pos.x, 0.03 + city.graph.height(h.pos, h.deck), h.pos.y)
	h.node.rotation.y = atan2(-h.dir.x, -h.dir.y)
	var afoot := h.state == POST or h.speed < 0.3 and h == _fined
	h.node.get_child(0).visible = afoot
	h.node.get_child(1).visible = afoot
	h.node.get_child(2).visible = not afoot

# ---------------------------------------------------------------- each tick
func step(dt: float) -> void:
	_tick += 1
	if _tick % 60 == 0:
		_change_guard()
	_calm = maxf(0.0, _calm - dt)
	_bump = maxf(0.0, _bump - dt)
	_nudge = maxf(0.0, _nudge - dt)
	_tutted = maxf(0.0, _tutted - dt)
	_hoots = maxf(0.0, _hoots - dt * HORN_FADES)
	_hushed = maxf(0.0, _hushed - dt)
	if player.pos.distance_to(_trail[-1]) > 1.5:
		_trail.append(player.pos)
		if _trail.size() > 260:
			_trail = _trail.slice(60)
			_trail_from += 60
	for i in range(shouts.size() - 1, -1, -1):
		shouts[i][2] += dt
		if shouts[i][2] > reading(shouts[i][1]):
			shouts.remove_at(i)
	if stopped > 0.0:
		_at_roadside(dt)
	else:
		_watch(dt)
		_holding_up(dt)
		_walkers()
	traffic.chasers = (cops + angry).filter(func(h): return h.solid and h.state != POST and h.wait <= 0.0)
	for i in range(cops.size() - 1, -1, -1):
		var h := cops[i]
		if h.state != POST and h != _fined:
			_police(h, dt)
			_place(h)
			if h.state == LEAVE and h.called and (h.time > 20.0 or h.pos.distance_to(player.pos) > 90.0):
				h.node.queue_free()
				cops.remove_at(i)
	for i in range(angry.size() - 1, -1, -1):
		if not _chase_angrily(angry[i], dt):
			_let_go(angry[i])
			angry.remove_at(i)

func hunted() -> Hunter: ## the nearest officer who is after you
	var best: Hunter = null
	for h in cops:
		if h.state == HUNT and (best == null or h.pos.distance_squared_to(player.pos) < best.pos.distance_squared_to(player.pos)):
			best = h
	return best

## Officers the rider has noticed: close by, or as far as the riders' chat reaches.
func spotted() -> Array[Hunter]:
	var out: Array[Hunter] = []
	for h in cops:
		if h.state == HUNT or h.pos.distance_to(player.pos) < GS.spot_range():
			out.append(h)
	return out

## Seconds a line stays up, by its length.
static func reading(line: String) -> float:
	return maxf(2.4, 1.1 + line.length() * 0.06)

func shout(who: Object, line: String, col := Color("ffe9c4")) -> void:
	for s in shouts:
		if s[0] == who:
			s[1] = line
			s[2] = 0.0
			return
	shouts.append([who, line, 0.0, col])

func _say(list: Array) -> String:
	return list[rng.randi() % list.size()]

## Whether someone is on the same level as the rider, not above or below them on a flyover.
func _level_with(h: Hunter) -> bool:
	return absf(graph.height(h.pos, h.deck) - player.height) < 2.2

func _clear_line(a: Vector2, b: Vector2) -> bool:
	return city.solid.ray(a, b, 2.1) >= 1.0

# ---------------------------------------------------------------- the law
## Wrong side of the road and pavement riding, with a little tolerance. Nobody minds someone pushing a bike.
func _watch(dt: float) -> void:
	warning = ""
	if player.pushing:
		for k in _wrong:
			_wrong[k] = 0.0
		return
	if player.loc.is_empty() or player.down > 0.0:
		return
	var e := graph.edges[player.loc.edge]
	var v := player.vel.length()
	var doing := {"wrong": false, "pavement": false, "walk": false}
	if e.type != CityData.ALLEY:
		var s: float = player.loc.s
		var inside := s > graph.node_trim[e.a] + 3.0 and s < e.length - graph.node_trim[e.b] - 3.0
		var along := player.vel.dot(e.dir)
		var lat: float = player.loc.lat * signf(along)
		doing.walk = inside and e.shut and not e.closed and e.dug == 0 and v > 2.6 and player.loc.dist < e.half
		doing.wrong = not e.shut and not e.shared(s) and inside and absf(along) > 3.0 and lat < -0.9 and lat > -e.half - 0.2
		if v > 2.6 and player.loc.dist > e.half + 0.45 and player.loc.dist < e.half + RoadGraph.WALK[e.type] + 0.3: # further out is open ground, where anyone may ride
			doing.pavement = true
			for ei in graph.near(player.pos): # a corner of another road, or an alley mouth, is fine
				var o := graph.edges[ei]
				if Geometry2D.get_closest_point_to_segment(player.pos, o.pa, o.pb).distance_to(player.pos) < o.half + 0.45:
					doing.pavement = false
	for k in _wrong:
		_wrong[k] = minf(_wrong[k] + dt, PATIENCE[k] + 0.1) if doing[k] else maxf(0.0, _wrong[k] - dt * 2.0)
		if _wrong[k] > 0.5:
			warning = k
		if doing[k] and _wrong[k] > PATIENCE[k]: # not for what you have already stopped doing
			offence(k)

## The rider broke the law. Any officer who can see it gives chase.
func offence(why: String) -> void:
	if _calm > 0.0 or stopped > 0.0 or player.pushing:
		return
	for h in cops:
		var d := h.pos.distance_to(player.pos)
		if h.state == HUNT:
			if d < SEE and FINES[why] > FINES[h.why]:
				h.why = why
			continue
		if d > SEE or not _level_with(h) or not _clear_line(h.pos, player.pos):
			continue
		_begin(h, why)

func _begin(h: Hunter, why: String) -> void:
	if hunted() == null:
		GS.toast.emit("Police! Pull over, or lose them", GS.BAD)
	h.state = HUNT
	h.why = why
	h.time = 0.0
	h.lost = 0.0
	h.close = 0.0
	h.wait = 0.7 # getting on the bike
	h.crumb = _trail_from + _trail.size() - 1
	Sfx.play("whistle")
	shout(h, "Dừng xe lại!", Color("ffd35c"))

func _police(h: Hunter, dt: float) -> void:
	h.time += dt
	if h.state == LEAVE:
		if _follow_path(h, dt, 9.0) and not h.called:
			h.state = POST
			h.pos = h.home
			h.dir = h.home_dir
			h.speed = 0.0
		return
	if player.pushing: # out of petrol: they let it go
		_go_home(h)
		if hunted() == null:
			_calm = 2.0
			GS.toast.emit("You lost the police", GS.GOOD)
		return
	h.wait -= dt
	if h.wait > 0.0:
		return
	var d := h.pos.distance_to(player.pos)
	if h.why == "block" and h.called and h.time > 2.0 and _block <= 0.0 and d > 26.0:
		GS.toast.emit("Traffic moves again: the police turn back", GS.INFO)
		_go_home(h)
		return
	_hunt(h, dt)
	if _tick % 40 == 0:
		Sfx.play("siren", -7.0)
		traffic.horn(h.pos, h.dir, false)
	h.lost = 0.0 if h.sees else h.lost + dt * (2.0 if d > 45.0 else 1.0)
	h.close = h.close + dt if d < CATCH and _level_with(h) else maxf(0.0, h.close - dt)
	if h.close > (0.1 if player.vel.length() < 4.0 else 0.45):
		_catch(h)
	elif d > 120.0 or h.lost > 9.0 or h.time > 60.0:
		if not h.path.size() or h.time > 45.0:
			_go_home(h)
			if hunted() == null:
				_calm = 2.0
				GS.toast.emit("You lost the police", GS.GOOD)

func _catch(h: Hunter) -> void:
	_fined = h
	h.speed = 0.0
	stopped = 2.6
	player.frozen = true
	player.vel *= 0.2
	Sfx.play("whistle")
	shout(h, "Cho kiểm tra giấy tờ!", Color("ffd35c"))
	for o in cops:
		if o != h and o.state == HUNT:
			_go_home(o)
	for a in angry:
		a.time = 99.0

func fine_for(h: Hunter) -> int:
	return roundi(FINES[h.why] * (RUNAWAY if h.time > 9.0 and h.why != "block" else 1.0))

func _at_roadside(dt: float) -> void:
	stopped -= dt
	player.vel = player.vel.move_toward(Vector2.ZERO, 14.0 * dt)
	_place(_fined)
	if stopped <= 0.0:
		stopped = 0.0
		player.frozen = game.busy()
		GS.fine(fine_for(_fined), WHY[_fined.why] + (", and running from the police" if fine_for(_fined) > FINES[_fined.why] else ""))
		GS.advance(6.0) # the paperwork
		_go_home(_fined)
		_fined = null
		_calm = 8.0
		_block = 0.0

func _go_home(h: Hunter) -> void:
	h.state = LEAVE
	h.time = 0.0
	h.path = _route(h.pos, h.home if not h.called else graph.nodes[rng.randi() % graph.nodes.size()])

func _route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := graph.locate(from)
	var b := graph.locate(to)
	var p := graph.beside_canals(graph.path_to(graph.explore({"edge": a.edge, "s": a.s}, GS.minute), {"edge": b.edge, "s": b.s}))
	p.append(to)
	return p

# ---------------------------------------------------------------- blocking the road
func _holding_up(dt: float) -> void:
	if _tick % 12 == 0:
		_held = 0
		if _in_the_way():
			for a in traffic.agents:
				if a.held and a.pos.distance_squared_to(player.pos) < 260.0:
					_held += 1
	_nag -= dt
	if _held > 0:
		_block += dt * (1.0 + 0.15 * mini(_held - 1, 4))
	else:
		_block = maxf(0.0, _block - dt * 1.5)
	if _block > 2.5:
		warning = "block"
	if _block > BLOCK_NAG and _nag <= 0.0 and _held > 0:
		_nag = 2.6
		for a in traffic.agents:
			if a.held and rng.randf() < 0.6:
				shout(a, _say(NAGS))
				Sfx.play("horn" if not Traffic.LIGHT[a.kind] else "horn2", -5.0, rng.randf_range(0.85, 1.1))
				break
	if _block > BLOCK_CALL and _calm <= 0.0 and hunted() == null:
		_call_police()

## Standing on the carriageway for no good reason. Red lights, barriers, a jam
## ahead and the kerb are all good reasons.
func _in_the_way() -> bool:
	if player.pushing or player.vel.length() > 1.0 or player.down > 0.0 or player.loc.is_empty():
		return false
	var e := graph.edges[player.loc.edge]
	if e.type == CityData.ALLEY or absf(player.loc.lat) > e.half - 2.0 or player.loc.dist > e.half:
		return false
	var f := player.forward()
	var fwd := f.dot(e.dir) > 0.0
	var n := e.b if fwd else e.a
	var left: float = e.length - player.loc.s if fwd else player.loc.s
	if left > graph.node_trim[n] - 1.0 and left < 40.0 and graph.signal_state(n, e, traffic.clock) > 0:
		return false
	for c in game.train.crossings:
		if c.closed and c.at.distance_to(player.pos) < 35.0:
			return false
	if game.convoy.holds_up(player.pos) or game.emergency.holds_up(player.pos):
		return false
	for a in traffic.agents:
		var r: Vector2 = a.pos - player.pos
		var al := r.dot(f)
		if al > 0.0 and al < 8.0 and absf(r.dot(f.orthogonal())) < 1.6 and a.speed < 2.0 and a.dir.dot(f) > 0.3:
			return false
	return true

## Someone has rung them: an officer sets out from a few streets away.
func _call_police() -> void:
	var from := player.pos
	var best := INF
	for n in graph.nodes.size():
		var d := graph.nodes[n].distance_to(player.pos)
		if d > 65.0 and d < 140.0 and d < best:
			best = d
			from = graph.nodes[n]
	if best == INF:
		return
	var h := _officer(from, Vector2.UP)
	h.called = true
	_begin(h, "block")
	h.path = _route(from, player.pos)
	GS.toast.emit("Someone called the police about the jam", GS.INFO)

# ---------------------------------------------------------------- people you hit
func _bumped(a: Traffic.Agent, _force: float) -> void:
	if _bump > 0.0 or a.hunted:
		return
	_bump = 1.2
	if rng.randf() < 0.8:
		shout(a, _say(YELLS))
		Sfx.play("yell", -4.0, rng.randf_range(0.8, 1.25))
	if Traffic.tough(a) and angry.size() < 2 and rng.randf() < HARD_TEMPER:
		enrage(a)
	offence("hit")

## Hoot too often and whoever is close lets you know, one at a time.
func _honked() -> void:
	_hoots = minf(_hoots + 1.0, HORN_BORED * 2.0)
	if _hoots < HORN_BORED or _hushed > 0.0:
		return
	var who: Object = null
	var least := HORN_NEAR
	var jam := 0
	for a in traffic.agents:
		var d := a.pos.distance_to(player.pos)
		if d < HORN_NEAR and a.speed < 1.0:
			jam += 1
		if d < least and not a.hunted and not a.fuming and absf(a.lift - player.lift) < 2.2 and not _speaking(a):
			least = d
			who = a
	for w in traffic.walkers:
		var d := w.pos.distance_to(player.pos)
		if d < least and w.fallen <= 0.0 and not w.hunted and not _speaking(w):
			least = d
			who = w
	if who == null:
		return
	_hushed = rng.randf_range(2.2, 3.6)
	var h := fmod(GS.minute / 60.0, 24.0)
	var list := HORN
	if (h > 22.0 or h < 5.0) and rng.randf() < 0.6:
		list = HORN_NIGHT
	elif jam > 4 and player.vel.length() < 1.5 and rng.randf() < 0.5:
		list = HORN_JAM
	shout(who, _say(list))

func _speaking(who: Object) -> bool:
	return shouts.any(func(s): return s[0] == who)

const HARD_TEMPER := 0.9           ## how often one with a temper (Traffic.tough) comes after you for a hard knock,
const LIGHT_TEMPER := 0.25         ## and for a light one

## A light knock: a thump and a yell, and hardly ever more. The police let it go.
func _nudged(who: Object, force: float, mine: bool) -> void:
	var fresh := _nudge <= 0.0
	_nudge = 0.5 # leaning on someone is one knock, not one a frame
	if not fresh or force < 0.7:
		return
	Sfx.play("bump", clampf(force * 1.5 - 9.0, -8.0, 0.0), rng.randf_range(1.0, 1.25))
	player.crashed.emit(minf(2.0, 0.8 + force * 0.15)) # shakes the picture, nothing worse
	if not mine or who.hunted or _tutted > 0.0:
		return
	_tutted = 2.5
	shout(who, _say(YELLS))
	Sfx.play("yell", -6.0, rng.randf_range(0.9, 1.3))
	if Traffic.tough(who) and angry.is_empty() and rng.randf() < LIGHT_TEMPER:
		enrage(who)

func _walkers() -> void:
	var v := player.vel.length()
	if v < 2.2 or player.down > 0.0:
		return
	var ends: Array[Vector2] = []
	if player.wide > 0.0:
		ends = player.corners()
	for w in traffic.walkers:
		if w.fallen > 0.0 or w.hunted:
			continue
		var me := player.nearest(w.pos)
		if w.pos.distance_squared_to(me) > (1.25 if player.four else 0.72):
			for c in ends: # brushed by a wide load
				if w.pos.distance_squared_to(c) < 0.25:
					_nudged(w, v * 0.4, true)
					traffic._dodge(w, player.pos)
			continue
		var away := (w.pos - me).normalized()
		if not PlayerBike.hard_hit(player.vel, away): # brushed past: they step aside
			_nudged(w, v * 0.5, true)
			traffic._dodge(w, player.pos)
			continue
		w.hop = (player.vel.normalized() + away).normalized() * minf(2.4, 0.8 + v * 0.15)
		w.aside = Vector2.ZERO
		w.fallen = 2.2
		player.vel *= 0.6
		Sfx.play("bump")
		Sfx.play("yell", -3.0, rng.randf_range(0.95, 1.4))
		player.crashed.emit(2.0)
		shout(w, _say(YELLS))
		GS.rating = maxf(1.0, GS.rating - 0.03)
		if Traffic.tough(w) and angry.size() < 2 and rng.randf() < HARD_TEMPER:
			enrage(w)
		offence("hit")

const FUME := 2.5                 ## seconds an angry person glares at you before coming after you

## Someone in the traffic, or on foot, has had enough and comes after the rider.
func enrage(who: Object) -> void:
	var h := Hunter.new()
	h.who = who
	if who is Traffic.Agent:
		who.sway = 0.0
		h.solid = true
	h.state = HUNT
	h.pos = who.pos
	h.dir = who.dir
	h.vmax = RIDER_SPEED if who is Traffic.Agent else WALKER_SPEED
	h.wait = FUME + (who.fallen if who is Traffic.Walker else 0.0) # up off the ground first
	who.fuming = true
	h.crumb = _trail_from + _trail.size() - 1
	who.hunted = true
	angry.append(h)
	shout(who, _say(THREATS), Color("ff9a86"))

## Returns false when they have finished with you.
func _chase_angrily(h: Hunter, dt: float) -> bool:
	h.wait -= dt
	h.mad += dt
	if h.wait > 0.0:
		if h.who is Traffic.Walker: # still sliding along the road, then on their feet and facing you
			h.pos = h.who.pos
			if h.who.fallen <= 0.0 and player.pos.distance_to(h.pos) > 0.1:
				h.who.dir = (player.pos - h.pos).normalized()
				h.dir = h.who.dir
		return true
	h.who.fuming = false
	h.time += dt
	var afoot := h.who is Traffic.Walker
	if h.time > (9.0 if afoot else 16.0) or h.pos.distance_to(player.pos) > 75.0:
		return false
	_hunt(h, dt)
	h.who.pos = h.pos
	h.who.dir = h.dir
	if h.who is Traffic.Agent:
		h.who.lift = graph.edges[h.deck].lift((h.pos - graph.edges[h.deck].pa).dot(graph.edges[h.deck].dir)) if h.deck >= 0 else 0.0
	if _level_with(h) and h.pos.distance_to(player.pos) < (1.3 if afoot else 1.7) and player.down <= 0.0 and player.grace <= 0.0 and stopped <= 0.0:
		player.struck((player.pos - h.pos).normalized())
		shout(h.who, _say(BLOWS), Color("ff9a86"))
		return false
	return true

## Gives the vehicle or walker back to the traffic where it stands.
func _let_go(h: Hunter) -> void:
	traffic.rejoin(h.who, h.pos, h.dir)

# ---------------------------------------------------------------- finding the way
func _hunt(h: Hunter, dt: float) -> void:
	var d := h.pos.distance_to(player.pos)
	if (_tick + h.get_instance_id()) % 6 == 0:
		h.sees = d < 40.0 and h.deck == player.deck and _clear_line(h.pos, player.pos)
	if h.sees:
		h.path = PackedVector2Array()
		h.crumb = _trail_from + _trail.size() - 1
		var aim := player.pos + player.vel * minf(0.6, d / 25.0)
		_move(h, aim, minf(h.vmax, player.vel.length() + d * 1.6), dt)
	elif h.path.size():
		if _follow_path(h, dt, h.vmax):
			h.path = PackedVector2Array()
			h.crumb = _nearest_crumb(h.pos)
	else:
		h.crumb = maxi(h.crumb, _trail_from)
		while h.crumb < _trail_from + _trail.size() - 1 and h.pos.distance_to(_trail[h.crumb - _trail_from]) < (4.0 if h.solid else 2.5): # a bus may stand on it
			h.crumb += 1
		_move(h, _trail[h.crumb - _trail_from], h.vmax, dt)

func _nearest_crumb(p: Vector2) -> int:
	var best := _trail.size() - 1
	for i in _trail.size():
		if _trail[i].distance_squared_to(p) < _trail[best].distance_squared_to(p):
			best = i
	return _trail_from + best

func _follow_path(h: Hunter, dt: float, v: float) -> bool:
	while h.path.size() and h.pos.distance_to(h.path[0]) < 3.0:
		h.path.remove_at(0)
	if h.path.is_empty():
		return true
	_move(h, h.path[0], v, dt)
	return false

func _move(h: Hunter, to: Vector2, v: float, dt: float) -> void:
	var want := (to - h.pos).normalized()
	if want == Vector2.ZERO:
		return
	if h.solid:
		var way := _round(h, want, h.pos.distance_to(to))
		want = way[0]
		v = minf(v, way[1])
	h.dir = h.dir.slerp(want, 1.0 - exp(-7.0 * dt)).normalized() if h.dir.dot(want) > -0.95 else want
	h.speed = move_toward(h.speed, v, (22.0 if v < h.speed and h.solid else 8.0) * dt)
	var was := h.pos
	h.pos += (h.dir if h.dir.dot(want) > 0.4 else want) * minf(h.speed * dt, h.pos.distance_to(to))
	h.deck = graph.deck_at(h.pos, h.deck)
	h.lift = graph.edges[h.deck].lift((h.pos - graph.edges[h.deck].pa).dot(graph.edges[h.deck].dir)) if h.deck >= 0 else 0.0
	if h.solid:
		_bump_off(h, was, dt)

const GIRTH := 0.55               ## a motorbike's elbows

## The way past whatever stands between a chaser and where they want to go: [direction, top speed].
func _round(h: Hunter, want: Vector2, far: float) -> Array:
	var best := want
	var room := -1.0
	var side := signf(h.veer) if h.veer != 0.0 else 1.0
	for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.45, -1.45]:
		var d := want.rotated(turn * side) # the side taken last time first, so they do not dither
		var free := 0.0
		var reach := minf(6.5, far)
		while free < reach:
			var p := h.pos + d * minf(free + 0.9, reach)
			if not traffic.contact(p, GIRTH + 0.1, h.lift).is_empty() or h.deck < 0 and turn != 0.0 and city.solid.push_out(p, GIRTH)[1] != Vector2.ZERO:
				break
			free += 0.9
		if free >= reach:
			h.veer = turn * side
			return [d, INF]
		if free > room + 0.5:
			room = free
			best = d
	return [best, 1.0 + maxf(0.0, room) * 2.2]

## Vehicles push a chaser out, and walls as well. Held up for long, they get the traffic to let them by.
func _bump_off(h: Hunter, was: Vector2, dt: float) -> void:
	for i in 4:
		var hit := traffic.contact(h.pos, GIRTH, h.lift)
		if hit.is_empty():
			break
		h.pos += hit[1] * (hit[2] + 0.01)
		h.speed = minf(h.speed, maxf(1.5, hit[0].speed + 1.0))
	if h.deck < 0:
		h.pos = city.solid.push_out(h.pos, GIRTH)[0]
	h.held = h.held + dt if h.pos.distance_to(was) < 1.2 * dt else maxf(0.0, h.held - dt * 2.0)
	if h.held > 1.0:
		h.held = 0.0
		h.veer = -h.veer
		traffic.make_way(h.pos, h.lift)
