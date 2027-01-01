class_name Errand extends Node3D
## Now and then somebody stands at the kerb beside a bike that will not go: out of fuel, or broken
## down. Fetch them a can from a petrol station or a spanner from a garage, and they pay for it.

const FIRST := [50.0, 130.0]       ## seconds before the first of the day,
const GAP := [170.0, 320.0]        ## and between one and the next: some two to four a day
const NEAR := [60.0, 330.0]        ## how far from you they get stuck, metres
const SHOP := [200.0, 800.0]       ## and by road from the nearest pump or garage
const LOSE := 480.0                ## further off than this somebody else has helped them
const REACH := 4.2
const PATIENCE := 2.0              ## times what the trip takes, before they give up,
const SPARE := 15.0                ## and minutes on top
const QUICK := 1.3                 ## back within this many times that and they tip,
const TIP := 0.3                   ## this share of the pay
const SORRY := 0.05                ## stars lost if they waited for nothing
const LOOKS := 4
const STOP := {"poi": "errand"}    ## the way back to them, on the route
const NAMES := ["Tuấn", "Hoa", "Dũng", "Linh", "Nam", "Thảo", "Sơn", "Trang", "Long", "Hạnh"]
const SORTS := {
	"fuel": {"shop": "fuel", "icon": "jerry", "what": "a can of fuel", "title": "Out of fuel", "get": "Filling a can for %s", "do": "Filling %s's tank"},
	"tool": {"shop": "garage", "icon": "spanner", "what": "a spanner", "title": "Broken down", "get": "Borrowing a spanner for %s", "do": "Fixing %s's bike"},
}
const LINES := {
	"fuel": ["Ai ơi, xe tôi hết xăng rồi!", "Mua giúp tôi ít xăng với!", "Hết xăng giữa đường, khổ quá!", "Gần đây có cây xăng nào không ạ?"],
	"tool": ["Ai ơi, xe tôi hỏng rồi!", "Có ai có cờ lê không ạ?", "Xe chết máy rồi, giúp tôi với!", "Lấy hộ tôi cái cờ lê với!"],
	"wait": ["Cảm ơn nhé, tôi đợi ở đây!", "May quá, nhờ bạn nhé!", "Tôi đứng đây chờ nhé!"],
	"back": ["Đây rồi, may quá!", "Nhanh thế, cảm ơn nhé!", "Ôi, cứu tinh đây rồi!"],
	"thanks": ["Cảm ơn nhiều nhé!", "Chạy được rồi! Đội ơn bạn!", "Tốt bụng quá, đi cẩn thận nhé!", "Không có bạn thì chết dở!"],
	"late": ["Thôi, có người giúp tôi rồi.", "Lâu quá, tôi đi trước nhé."],
}

class Stuck:
	var pos: Vector2              ## where they stand; their words come from here
	var lift := 0.0
	var name: String
	var sort: String              ## one of SORTS
	var look: int
	var spot: Dictionary          ## an address: where you pull up
	var bike: Vector2
	var dir: Vector2
	var shop: Dictionary          ## the nearest that has what they need
	var metres: float             ## there and back
	var fee: int
	var until: float              ## when they give up
	var quick := 0.0              ## back by then and they tip
	var asked := false            ## you have said yes before, so the clock is running
	var have := false             ## you have got it with you
	var node: Node3D

var game: Node
var graph: RoadGraph
var player: PlayerBike
var job: Stuck = null
var booked := false
var leaving: Trouble.Hunter = null ## on their way again
var rng := RandomNumberGenerator.new()
var _next := 60.0
var _added := ""                  ## the shop this put on your route
var _asked_at := -Fares.DOUBLE
var _say_in := 0.0
var _greeted := false

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	player = g.player

func clear() -> void:
	_forget()
	if leaving != null:
		leaving.node.queue_free()
		leaving = null
	_next = rng.randf_range(FIRST[0], FIRST[1])

func new_day() -> void:
	clear()
	rng.seed = hash("errand%d%s" % [GS.day, GS.night])
	_next = rng.randf_range(FIRST[0], FIRST[1])

## Clock times when the date changes under way.
func new_date() -> void:
	if job != null:
		job.until -= GS.DAY
		job.quick -= GS.DAY

func _forget() -> void:
	if job == null:
		return
	if booked:
		_off_route()
	job.node.queue_free()
	job = null
	_next = rng.randf_range(GAP[0], GAP[1])

func step(dt: float) -> void:
	if leaving != null:
		if game.trouble._follow_path(leaving, dt, 9.0) or leaving.pos.distance_to(player.pos) > 90.0:
			leaving.node.queue_free()
			leaving = null
		else:
			game.mates._show(leaving, 1.6)
	if job == null:
		_next -= dt
		if _next <= 0.0:
			_next = 1.5 # looking for a place takes a route search
			appear("fuel" if rng.randf() < 0.5 else "tool")
		return
	if booked and not GS.route.has(STOP): # taken off the route in the planner
		drop()
	var far := job.pos.distance_to(player.pos)
	if GS.minute > job.until and not game.busy():
		if booked:
			GS.toast.emit("%s gave up waiting" % job.name, GS.BAD)
			GS.rating = maxf(1.0, GS.rating - SORRY)
		if far < 90.0:
			game.trouble.shout(job, _line("late"), Mates.KIND)
		_ride_off()
		return
	if not booked and far > LOSE:
		_forget()
		_next = 20.0
		return
	job.node.visible = far < 250.0
	_say_in -= dt
	if far < 26.0 and not GS.has_rider() and not game.busy():
		if not booked and _say_in <= 0.0:
			_say_in = rng.randf_range(7.0, 11.0)
			game.trouble.shout(job, _line(job.sort), Mates.KIND)
		elif booked and job.have and not _greeted:
			_greeted = true
			game.trouble.shout(job, _line("back"), Mates.KIND)

func _line(list: String) -> String:
	return LINES[list][rng.randi() % LINES[list].size()]

## Someone gets stuck near by, not too close to a pump or a garage nor too far from one.
func appear(sort: String) -> bool:
	var all: Array = GS.city.addresses
	for i in 40:
		var a: Dictionary = all[rng.randi() % all.size()]
		var e := graph.edges[a.edge]
		var d: float = a.stop.distance_to(player.pos)
		if d < NEAR[0] or d > NEAR[1] or e.type == CityData.ALLEY or e.barred() or e.deck:
			continue
		if a.s < graph.node_trim[e.a] + 8.0 or a.s > e.length - graph.node_trim[e.b] - 8.0 or not _free(a):
			continue
		return stand(sort, a)
	return false

## Whether there is room at the kerb there: nobody waiting, no shop door, nothing in the way.
func _free(a: Dictionary) -> bool:
	var e := graph.edges[a.edge]
	for lat: float in [e.half - 0.1, e.half + 0.8]:
		if game.city.solid.push_out(e.at(a.s, lat * a.side), 0.4)[0].distance_to(e.at(a.s, lat * a.side)) > 0.01:
			return false
	return game.fares.people.all(func(w): return w.spot.stop.distance_to(a.stop) > 14.0) \
		and GS.city.pois.all(func(p): return p.stop.distance_to(a.stop) > 14.0) \
		and game.city.stall_near(a.stop, a.edge).is_empty()

## False if no pump or garage is the right distance off.
func stand(sort: String, a: Dictionary) -> bool:
	var x := graph.explore({"edge": a.edge, "s": a.s}, GS.minute, GS.pace(), GS.live_traffic())
	var shop := {}
	var least := INF
	for p in shops(sort):
		var t := graph.time_to(x, p)
		if t < least:
			least = t
			shop = p
	if shop.is_empty():
		return false
	var way: float = graph.path_to(x, shop).dist
	if way < SHOP[0] or way > SHOP[1]:
		return false
	_forget()
	var e := graph.edges[a.edge]
	job = Stuck.new()
	job.name = NAMES[rng.randi() % NAMES.size()]
	job.sort = sort
	job.look = rng.randi() % LOOKS
	job.spot = a
	job.dir = e.dir * a.side # as the traffic on that side goes
	job.bike = e.at(a.s, (e.half - 0.1) * a.side)
	job.pos = e.at(a.s, (e.half + 0.8) * a.side)
	job.shop = shop
	job.metres = way * 2.0
	job.fee = roundi((12.0 + job.metres * 0.06) * GS.fee_factor()) # as a passenger pays for a ride that long
	job.until = GS.minute + rng.randf_range(150.0, 220.0)
	job.node = Node3D.new()
	_part("stopped_%d" % job.look, job.bike, job.dir)
	_part("hail_%d" % job.look, job.pos, (job.bike - job.pos).normalized())
	add_child(job.node)
	_say_in = 0.0
	_greeted = false
	return true

func _part(mesh: String, at: Vector2, face: Vector2) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh(mesh)
	m.material_override = Models.prop_material()
	m.position = Vector3(at.x, 0.03 + Terrain.h(at), at.y)
	m.rotation.y = atan2(-face.x, -face.y)
	job.node.add_child(m)

## Everywhere that has what they need.
func shops(sort: String) -> Array:
	return GS.city.pois.filter(func(p): return p.kind == SORTS[sort].shop)

# ---------------------------------------------------------------- the job
## Shown on the maps: not with a passenger on board, or waiting for you.
func on_offer() -> bool:
	return job != null and (booked or not GS.has_rider())

## You tapped them on a map: the job is yours. Tapped again it is off, and off the route.
func ask() -> void:
	if booked:
		if Time.get_ticks_msec() - _asked_at < Fares.DOUBLE:
			return
		drop()
		Sfx.play("click")
	elif on_offer():
		_asked_at = Time.get_ticks_msec()
		take()
	else:
		Sfx.play("deny")

## To the shop that makes the shortest trip of it, then back to them.
func take() -> void:
	booked = true
	var x := graph.explore({"edge": player.loc.edge, "s": player.loc.s}, GS.minute, GS.pace(), GS.live_traffic())
	var y := graph.explore({"edge": job.spot.edge, "s": job.spot.s}, GS.minute, GS.pace(), GS.live_traffic())
	var trip := graph.time_to(x, job.spot)
	if not job.have:
		trip = INF
		for p in shops(job.sort):
			var t := graph.time_to(x, p) + graph.time_to(y, p)
			if t < trip:
				trip = t
				job.shop = p
	if not job.asked: # taking it again does not win any time
		job.asked = true
		job.until = GS.minute + trip * GS.MIN_PER_SEC * PATIENCE + SPARE
		job.quick = GS.minute + trip * GS.MIN_PER_SEC * QUICK + SPARE * 0.5
	GS.pickups[STOP.poi] = {"id": STOP.poi, "kind": "stuck_" + job.sort, "name": "Back to " + job.name, "edge": job.spot.edge, "s": job.spot.s, "stop": job.spot.stop}
	GS.route.erase(STOP)
	GS.route.push_front(STOP.duplicate())
	_added = ""
	if not job.have:
		var there := {"poi": job.shop.id}
		if GS.route.has(there):
			GS.route.erase(there)
		else:
			_added = job.shop.id
		GS.route.push_front(there)
	GS.route_changed.emit()
	Sfx.play("click")
	if job.pos.distance_to(player.pos) < 26.0:
		game.trouble.shout(job, _line("wait"), Mates.KIND)

## Not after all. They go on waiting, and you can still change your mind.
func drop() -> void:
	booked = false
	_off_route()
	_say_in = 8.0

func _off_route() -> void:
	booked = false
	_shop_done()
	GS.route.erase(STOP)
	GS.pickups.erase(STOP.poi)
	GS.route_changed.emit()

func _shop_done() -> void:
	if _added != "":
		GS.route.erase({"poi": _added})
		_added = ""

## What pressing F would do for them here, or ""; `q` is the place you are at, if any.
func prompt(q: Dictionary) -> String:
	if job == null or GS.has_rider():
		return ""
	if booked and not job.have and q.get("kind", "") == SORTS[job.sort].shop:
		return "[F] Get %s for %s" % [SORTS[job.sort].what, job.name]
	if job.spot.stop.distance_to(player.pos) > player.reach(job.spot.edge, REACH):
		return ""
	if job.have and booked:
		return "[F] Give %s %s" % [job.name, SORTS[job.sort].what]
	if booked:
		return "%s needs %s from a %s" % [job.name, SORTS[job.sort].what, "petrol station" if job.sort == "fuel" else "garage"]
	return "[F] Fetch %s %s  %.1f km, %s" % [job.name, SORTS[job.sort].what, job.metres / 1000.0, GS.cash(job.fee)]

## Under the first stop on the phone.
func note(s: Dictionary) -> String:
	if job == null:
		return ""
	if s == STOP:
		return "with " + SORTS[job.sort].what if job.have else "still needs " + SORTS[job.sort].what
	return "get " + SORTS[job.sort].what if not job.have and GS.poi(s.get("poi", "")).get("kind", "") == SORTS[job.sort].shop else ""

func icon() -> String:
	return SORTS[job.sort].icon

## F. False when it has nothing to do with them.
func use(q: Dictionary) -> bool:
	var words := prompt(q)
	if words == "":
		return false
	if not words.begins_with("[F]"):
		Sfx.play("deny")
	elif not booked:
		take()
	elif not job.have:
		Sfx.play("load")
		game.start_task(SORTS[job.sort].get % job.name, 1.4, 2.0, _got.bind(job))
	else:
		Sfx.play("load")
		game.start_task(SORTS[job.sort].do % job.name, 2.6, 4.0, _done.bind(job))
	return true

func _got(w: Stuck) -> void:
	if w != job:
		return
	job.have = true
	_shop_done()
	GS.route_changed.emit()
	Sfx.play("ding")
	GS.toast.emit("Got %s: take it back to %s" % [SORTS[job.sort].what, job.name], GS.GOOD)

func _done(w: Stuck) -> void:
	if w != job:
		return
	var tip := roundi(job.fee * TIP) if GS.minute <= job.quick else 0
	GS.helped(job.fee, tip)
	Sfx.play("cash")
	GS.toast.emit("+%s  %s is on the road again" % [GS.cash(job.fee + tip), job.name], GS.GOOD)
	game.trouble.shout(job, _line("thanks"), Mates.KIND)
	_ride_off()

## On the bike and away, still finishing what they were saying.
func _ride_off() -> void:
	if leaving != null:
		leaving.node.queue_free()
	leaving = game.mates._rider("going_%d" % job.look, job.spot.stop)
	leaving.dir = job.dir
	leaving.path = game.trouble._route(job.spot.stop, graph.nodes[rng.randi() % graph.nodes.size()])
	for s in game.trouble.shouts:
		if s[0] == job:
			s[0] = leaving
	game.mates._show(leaving, 1.6)
	_forget()
