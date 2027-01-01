class_name Fares extends Node3D
## People at the kerb who want a ride, and how whoever and whatever is on the
## bike takes your riding. A passenger is a parcel that talks: comfort is its
## condition, and being ridden the way they like earns a tip.

const WANTED := 7                  ## how many wait around the rider at once
const REACH := 3.6
const CALL_GAP := [25.0, 60.0]     ## seconds between requests on the phone while you have no job
const CALL_NEAR := 260.0           ## and how far off the caller may be, metres
const CALL_TIME := 14.0            ## seconds to answer
## likes: what earns the tip. rush: how tight the time is.
const TEMPERS := {
	"careful": {"tag": "nervous", "rule": "keep under 36 km/h", "rush": 1.9, "pay": 1.15},
	"hurry":   {"tag": "hurried", "rule": "be early", "rush": 1.35},
	"thrill":  {"tag": "daring", "rule": "ride over 40 km/h", "rush": 1.9},
	"tourist": {"tag": "touring", "rule": "a smooth ride", "rush": 2.4},
}
## Longer rides, now and then: what to call them, how well they pay, and between which hours.
const TRIPS := {
	"airport": {"name": "Airport", "icon": "plane", "pay": 1.25, "from": 360.0, "to": 1800.0},
	"village": {"name": "Village", "icon": "village", "pay": 1.2, "from": 360.0, "to": 1260.0},
	"tour":    {"name": "City tour", "icon": "photo", "pay": 1.3, "from": 420.0, "to": 1140.0},
	"train":   {"name": "Train", "icon": "train", "pay": 1.15, "from": 300.0, "to": 1380.0},
	"clinic":  {"name": "Hospital", "icon": "cross", "pay": 1.15, "from": 0.0, "to": 1800.0},
	"study":   {"name": "Classes", "icon": "book", "pay": 1.1, "from": 390.0, "to": 1230.0},
	"work":    {"name": "Office", "icon": "office", "pay": 1.15, "from": 390.0, "to": 1140.0},
	"hotel":   {"name": "Hotel", "icon": "bed", "pay": 1.2, "from": 480.0, "to": 1800.0},
	"market":  {"name": "Market", "icon": "basket", "pay": 1.1, "from": 300.0, "to": 1140.0},
	"temple":  {"name": "Temple", "icon": "lantern", "pay": 1.1, "from": 330.0, "to": 1200.0},
	"hills":   {"name": "Tam Đảo", "icon": "peak", "pay": 1.35, "from": 360.0, "to": 1020.0},
	"leisure": {"name": "Day out", "icon": "leaf", "pay": 1.1, "from": 330.0, "to": 1320.0},
}
const TRIP_ODDS := 0.5             ## how often someone wants one of these, if nobody near by does yet
const HOME := 0.4                  ## how often someone on one of these is on the way back instead
const TRIP_FAR := 1600.0           ## and how far apart the ends may be, metres as the crow flies
const SIGHTS_SEEN := 3             ## stops on a tour
const PHOTOS := 4.0                ## minutes at each
const LINES := {
	"board": ["Đi thôi!", "Đợi mãi!", "Đi nhé!", "Chào nhé!", "May quá, có xe rồi!", "Ngồi chắc rồi, đi thôi!"],
	"fast": ["Đi chậm thôi!", "Sợ quá, từ từ thôi!", "Ối, nhanh thế!", "Không vội đâu mà!", "Tim mình rớt lại đằng sau rồi!"],
	"bend": ["Ôm cua gắt quá!", "Ối, nghiêng thế!", "Từ từ, ngã bây giờ!", "Ôi, suýt văng ra ngoài!", "Cua nhẹ thôi!"],
	"brake": ["Phanh từ từ thôi!", "Ui, giật cả mình!", "Ối, đập cả mũ vào nhau!", "Phanh gì mà gấp thế!"],
	"bump": ["Ui da!", "Cẩn thận chứ!", "Trời ơi!", "Ối giời ơi!", "Đau quá!"],
	"slow": ["Nhanh lên chút đi!", "Đi thế này bao giờ tới?", "Xe đạp vừa vượt mình kìa!", "Buồn ngủ quá, nhanh lên!"],
	"wait": ["Muộn mất rồi!", "Có đường tắt không?", "Họ đang đợi mình đấy!", "Lâu thế nhỉ?"],
	"happy": ["Đi êm quá!", "Hà Nội đẹp thật!", "Lái giỏi đấy!", "Êm như ngồi ghế nhà!", "Thích quá đi!"],
	"thrill": ["Đã quá!", "Nhanh nữa đi!", "Phê thật!", "Tuyệt vời!", "Bay luôn rồi!"],
	"quit": ["Cho tôi xuống! Sợ lắm rồi!"],
	"bye": ["Cảm ơn nhé!", "Đi cẩn thận nhé!", "Chúc một ngày vui!", "Năm sao nhé!"],
	"photo": ["Một, hai, ba... cười!", "Chụp cho mình một tấm!", "Đẹp quá đi mất!", "Đăng ngay lên mạng mới được!"],
	"grumble": ["Lần sau không đi nữa!", "Đau hết cả người!", "Lần sau mình đi bộ!"],
}
const TALK_GAP := [9.0, 19.0]      ## seconds of silence between remarks
const QUITS := 0.2                 ## comfort at which they get off
const LAT_SEAT := 14.0             ## sideways pull, m/s2, that bothers a passenger
const LAT_CAKE := 12.0             ## and a wedding cake

class Waiting:
	var name: String
	var temper: String
	var look: int
	var face := ""                ## see Faces
	var spot: Dictionary          ## an address: where they stand and you stop
	var to: Dictionary
	var trip := ""                ## one of TRIPS, or "" for an ordinary ride
	var twist := ""               ## what it turns out to be, see Intrigue
	var legs := []                ## where else after `to`, on a tour
	var fee: int
	var metres: float
	var direct: float
	var until: float
	var node: Node3D

var game: Node
var graph: RoadGraph
var player: PlayerBike
var people: Array[Waiting] = []
var request: Waiting = null       ## who is ringing
var ringing := 0.0                ## seconds left to answer
var booked: Waiting = null        ## who you are on your way to
var _next_call := 12.0
var _refused := []                ## they do not ask twice
var _wait := 0.0
var _hush := 0.0                  ## seconds until the passenger speaks again
var _still := 0.0
var _next_talk := 0.0             ## seconds until they say something again
var _told := []                   ## what they have said
var _was := Vector2.ZERO
var _lat := 0.0
var _cond := 1.0
var rng := RandomNumberGenerator.new()
var _port := []                    ## addresses at the airport,
var _farms := []                   ## in the villages,
var _town := []                    ## in the city,
var places := []                   ## at every landmark, see Places,
var _sights := []                  ## and at what tourists come to see

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	player = g.player

func clear() -> void:
	for w in people:
		w.node.queue_free()
	people.clear()
	request = null
	booked = null
	_refused.clear()
	_next_call = 12.0
	_wait = 0.0
	_was = player.vel

func new_day() -> void:
	clear()
	rng.seed = hash("fares%d%s" % [GS.day, GS.night])
	_survey()

## Where the longer rides may go. Done anew every day, as the map can be edited.
func _survey() -> void:
	var all: Array = GS.city.addresses
	_port = all.filter(func(a): return "Sân bay Nội Bài" in a.label)
	_farms = all.filter(func(a): return a.district == FarBank.DISTRICT and not "Sân bay Nội Bài" in a.label)
	_town = all.filter(func(a): return a.district != FarBank.DISTRICT)
	places = Places.all(graph)
	_sights = places.filter(func(a): return a.sight)

## Clock times when the date changes under way.
func new_date() -> void:
	for w in people:
		w.until -= GS.DAY

static func say(list: String, r: RandomNumberGenerator) -> String:
	return LINES[list][r.randi() % LINES[list].size()]

## A short reaction to the riding. It cuts into whatever they were talking about.
func _speak(list: String, always := false) -> void:
	if always or _hush <= 0.0:
		_hush = 9.0
		if list in ["happy", "thrill", "wait", "slow"]:
			_hush = 23.0
		_next_talk = rng.randf_range(4.0, 7.0)
		game.trouble.shout(player, say(list, rng), Color("bfe8ff"))

func step(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0: # looking for one takes a route search, so never more than one at a time
		_wait = 0.4
		for i in range(people.size() - 1, -1, -1):
			var w := people[i]
			if GS.minute > w.until or w != booked and w.spot.stop.distance_to(player.pos) > 420.0:
				if w == booked:
					GS.walked_out.emit(w.face, "%s gave up waiting" % w.name, "You took too long")
					_unbook()
				if w == request:
					request = null
				_refused.erase(w)
				w.node.queue_free()
				people.remove_at(i)
		if people.size() < WANTED:
			_appear()
	var full := not _open()
	for w in people:
		w.node.visible = not full
	_phone_calls(dt)
	_ride(dt)

## Rings now and then with someone close by, but only when there is nothing on the bike.
func _phone_calls(dt: float) -> void:
	if booked != null and not GS.route.has(_stop_of(booked)): # taken off the route in the planner
		_unbook()
	var idle: bool = game.mates.need() == "" and _open() and booked == null and game.trouble.hunted() == null and not game.busy()
	if request != null:
		ringing -= dt
		if ringing <= 0.0 or not request in people or not idle or game.trouble.hunted() != null:
			decline()
		return
	if not idle or not GS.alerts:
		return
	_next_call -= dt
	if _next_call > 0.0:
		return
	var best: Waiting = null
	for w in people:
		var d: float = w.spot.stop.distance_to(player.pos)
		if d < CALL_NEAR and d > 12.0 and w.until - GS.minute > 25.0 and not w in _refused and (best == null or d < best.spot.stop.distance_to(player.pos)):
			best = w
	if best == null:
		_next_call = 4.0
		return
	request = best
	ringing = CALL_TIME
	Sfx.play("ring")

const DOUBLE := 300                    ## ms: a second tap this soon belongs to the first
var _asked_at := -DOUBLE

## You tapped their face on a map: the job is yours at once. Tapped again it is off, and off the route.
func ask(w: Waiting) -> void:
	if is_booked(w):
		if Time.get_ticks_msec() - _asked_at < DOUBLE:
			return
		_unbook()
		_refused.append(w) # they will not ring you about it, but their face can be tapped again
		Sfx.play("click")
	elif _open():
		_asked_at = Time.get_ticks_msec()
		book(w)
	else:
		Sfx.play("deny")

## Job alerts on or off, with the bell on the phone. Whoever is ringing just now stops, but is not turned down.
func set_alerts(on: bool) -> void:
	GS.alerts = on
	_next_call = 4.0
	if not on and request != null:
		request = null

func _stop_of(w: Waiting) -> Dictionary:
	return {"poi": "ride_%d" % w.get_instance_id()}

## Off to fetch them: they become the first stop, and wait long enough for you to get there.
func accept() -> void:
	if request != null:
		book(request)

## Agree to fetch someone, from the phone or by clicking them on the planner's map.
func book(w: Waiting) -> void:
	if booked != null:
		_unbook()
	request = null
	_refused.erase(w)
	booked = w
	var x := graph.explore({"edge": player.loc.edge, "s": player.loc.s}, GS.minute, GS.pace(), GS.live_traffic())
	w.until = maxf(w.until, GS.minute + graph.time_to(x, w.spot) * GS.MIN_PER_SEC * 2.0 + 20.0)
	var stop := _stop_of(w)
	GS.pickups[stop.poi] = {"id": stop.poi, "kind": "fare", "name": "Pick up " + w.name, "face": w.face, "edge": w.spot.edge, "s": w.spot.s, "stop": w.spot.stop}
	GS.route.push_front(stop)
	GS.route_changed.emit()
	Sfx.play("click")

## Seconds until the phone rings again.
func _gap() -> float:
	return rng.randf_range(CALL_GAP[0], CALL_GAP[1]) * (1.0 - GS.boon("calls"))

func decline() -> void:
	if request != null:
		_refused.append(request)
		request = null
		_next_call = _gap()

## Whether this is who you are on your way to.
func is_booked(w: Waiting) -> bool:
	return booked == w and GS.route.has(_stop_of(w))

func _unbook() -> void:
	var stop := _stop_of(booked)
	booked = null
	_next_call = _gap()
	if GS.route.has(stop):
		GS.toggle_poi(stop.poi)
	GS.pickups.erase(stop.poi)

## Someone steps up to the kerb with an address to get to.
func _appear() -> void:
	if TamDao.up(player.pos):
		_from_the_hills()
		return
	var from := _address(func(a):
		var d: float = a.stop.distance_to(player.pos)
		return d > 45.0 and d < 330.0 and graph.edges[a.edge].type > 0 and not graph.edges[a.edge].barred() and people.all(func(w): return w.spot.stop.distance_to(a.stop) > 55.0))
	if from.is_empty():
		return
	if rng.randf() < TRIP_ODDS and _long_ride(from):
		return
	var far := GS.reach()
	var fits := func(a):
		var d: float = a.stop.distance_to(from.stop)
		return d > 170.0 and d < far
	var to := _address(fits, places) if rng.randf() < 0.25 else {}
	if to.is_empty():
		to = _address(fits)
	if to.is_empty():
		return
	add(from, to, TEMPERS.keys()[rng.randi() % TEMPERS.size()]).twist = game.intrigue.twist()

## Up in Tam Đảo people want to go across the town, or home down the mountain.
func _from_the_hills() -> void:
	var from := _address(func(a): return a.stop.distance_to(player.pos) > 30.0 and a.stop.distance_to(player.pos) < 330.0 and people.all(func(w): return w.spot.stop.distance_to(a.stop) > 45.0), GS.city.hills)
	if from.is_empty():
		return
	var temper: String = TEMPERS.keys()[rng.randi() % TEMPERS.size()]
	var down := _address(func(a): return a.stop.y < -900.0, _farms) if rng.randf() < 0.5 and not people.any(func(w): return w.trip == "hills") else {}
	if not down.is_empty():
		add(from, down, temper, "hills")
		return
	var to := _address(func(a): return a.stop.distance_to(from.stop) > 110.0, GS.city.hills)
	if not to.is_empty():
		add(from, to, temper)

## One of TRIPS from here, unless somebody near by wants the same already or it is the wrong hour.
func _long_ride(from: Dictionary) -> bool:
	var trip: String = TRIPS.keys()[rng.randi() % TRIPS.size()]
	if GS.minute < TRIPS[trip].from or GS.minute > TRIPS[trip].to or people.any(func(w): return w.trip == trip):
		return false
	var out: bool = from.district == FarBank.DISTRICT
	var fits := func(a): return a.stop.distance_to(from.stop) > 330.0 and a.stop.distance_to(from.stop) < TRIP_FAR
	if trip == "tour":
		if out:
			return false
		var some := _sights.filter(func(a): return not graph.edges[a.edge].barred() and a.stop.distance_to(from.stop) < 700.0)
		var at: Vector2 = from.stop
		var way := []
		while way.size() < SIGHTS_SEEN: # one of the two nearest each time, so that no two tours need be the same
			some = some.filter(func(a): return a.stop.distance_to(at) > 70.0)
			if some.is_empty():
				return false
			some.sort_custom(func(a, b): return a.stop.distance_squared_to(at) < b.stop.distance_squared_to(at))
			way.append(some.pop_at(rng.randi() % mini(2, some.size())))
			at = way[-1].stop
		add(from, way[0], "tourist", trip, way.slice(1))
		return true
	if trip == "hills": # a weekend in the mountains
		var up := _address(func(_a): return true, GS.city.hills)
		if up.is_empty():
			return false
		add(from, up, TEMPERS.keys()[rng.randi() % TEMPERS.size()], trip)
		return true
	if not trip in ["airport", "village"]: # to somewhere of that sort, or home from there
		var there := places.filter(func(a): return a.trip == trip)
		var back := there.filter(func(a): return a.stop.distance_to(player.pos) > 45.0 and a.stop.distance_to(player.pos) < 330.0 and not graph.edges[a.edge].barred() and people.all(func(w): return w.spot.stop.distance_to(a.stop) > 55.0))
		var goal := {}
		if not back.is_empty() and rng.randf() < HOME:
			from = back[rng.randi() % back.size()]
			goal = _address(func(a): return a.stop.distance_to(from.stop) > 250.0 and a.stop.distance_to(from.stop) < 900.0, _town)
		else:
			goal = _address(func(a): return a.stop.distance_to(from.stop) > 200.0 and a.stop.distance_to(from.stop) < TRIP_FAR, there)
		if goal.is_empty():
			return false
		add(from, goal, TEMPERS.keys()[rng.randi() % TEMPERS.size()], trip)
		return true
	var ends := _farms if trip == "village" else _port
	var to := {}
	if trip == "airport": # someone who has just landed, if you are out there
		var landed := _port.filter(func(a): return a.stop.distance_to(player.pos) < 330.0 and people.all(func(w): return w.spot.stop.distance_to(a.stop) > 20.0))
		if not landed.is_empty():
			from = landed[rng.randi() % landed.size()]
			ends = _town
	elif out:
		ends = _town
	to = _address(fits, ends)
	if to.is_empty():
		return false
	add(from, to, TEMPERS.keys()[rng.randi() % TEMPERS.size()], trip)
	return true

func _address(fits: Callable, all: Array = GS.city.addresses) -> Dictionary:
	if all.is_empty():
		return {}
	for i in 60:
		var a: Dictionary = all[rng.randi() % all.size()]
		if not graph.edges[a.edge].barred() and fits.call(a):
			return a
	return {}

## Everywhere they want to go, in order.
func stops(w: Waiting) -> Array:
	return [w.to] + w.legs

## The whole ride as one path.
func way(w: Waiting) -> Dictionary:
	var out := {"points": PackedVector2Array(), "dist": 0.0, "time": 0.0}
	var at := w.spot
	for to in stops(w):
		var path := graph.path_to(graph.explore({"edge": at.edge, "s": at.s}, GS.minute, 0.95, GS.live_traffic()), to)
		out.points.append_array(path.points)
		out.dist += path.dist
		out.time += path.time
		at = to
	return out

## In a few words, for the phone.
func dest(w: Waiting) -> String:
	if w.trip == "tour":
		return "%d sights" % stops(w).size()
	return "Nội Bài airport" if "Sân bay Nội Bài" in w.to.label else graph.edges[w.to.edge].name

## The passenger has seen one sight of their tour.
func photo(p: Dictionary) -> void:
	game.trouble.shout(player, say("photo", rng), Color("bfe8ff"))
	_next_talk = rng.randf_range(6.0, 10.0)
	p.fun = minf(1.0, p.fun + 0.15)
	GS.advance(PHOTOS)

func add(from: Dictionary, to: Dictionary, temper: String, trip := "", legs := []) -> Waiting:
	var w := Waiting.new()
	var seed_ := rng.randi()
	w.temper = temper
	w.look = rng.randi() % Models.SHIRTS.size()
	var who_ := Faces.cast(trip, temper, Models.SHIRTS[w.look], seed_)
	w.name = who_.name
	w.face = who_.face
	w.spot = from
	w.to = to
	w.trip = trip
	w.legs = legs
	var path := way(w)
	w.direct = path.time * GS.MIN_PER_SEC + legs.size() * PHOTOS
	w.metres = path.dist
	w.fee = roundi((12.0 + path.dist * 0.06) * GS.fee_factor() * (TRIPS[trip].pay if trip != "" else 1.0) * TEMPERS[temper].get("pay", 1.0))
	w.until = GS.minute + rng.randf_range(60.0, 130.0)
	w.node = game._marker(game.FARE_COL, 1.9, 5.0)
	game.float_point(w.node, game.FARE_COL)
	w.node.position = Vector3(from.stop.x, 0.07 + Terrain.h(from.stop), from.stop.y)
	var who := MeshInstance3D.new()
	who.mesh = Models.get_mesh("hail_%d" % w.look)
	who.material_override = Models.prop_material()
	who.position = Vector3(from.door.x - from.stop.x, Terrain.h(from.door) - Terrain.h(from.stop), from.door.y - from.stop.y)
	who.rotation.y = atan2(-from.out.x, -from.out.y)
	w.node.add_child(who)
	add_child(w.node)
	people.append(w)
	return w

## Room for a passenger: no parcels, nobody on the seat, and nobody at the roadside counting on you.
func _open() -> bool:
	return GS.cargo.is_empty() and not game.errand.booked

## Those who can be picked up: nobody asks while there is someone on your seat, or a parcel in the box.
func on_offer() -> Array[Waiting]:
	var none: Array[Waiting] = []
	return people if _open() else none

func near() -> Waiting:
	for w in on_offer():
		if w.spot.stop.distance_to(player.pos) < player.reach(w.spot.edge, REACH):
			return w
	return null

func offer(w: Waiting) -> String:
	return "[F] Take %s (%s) to %s  %.1f km, %s" % [w.name, TEMPERS[w.temper].tag, dest(w), w.metres / 1000.0, GS.cash(w.fee)]

func board(w: Waiting) -> bool:
	if not _open():
		return false
	if w == booked:
		_unbook()
	elif w == request:
		request = null
	_next_call = _gap()
	GS.take_passenger(w.name, w.temper, w.look, w.to, w.fee, w.direct, TEMPERS[w.temper].rush, w.trip, w.legs, w.face)
	if w.twist != "":
		var p := GS.passenger()
		p.twist = w.twist
		game.intrigue.board(p)
	_cond = 1.0
	_still = 0.0
	w.node.queue_free()
	people.erase(w)
	_speak("board", true)
	_next_talk = 4.5
	return true

## Now and then the passenger says whatever comes to mind.
func _chat(p: Dictionary, v: float, dt: float) -> void:
	_next_talk -= dt
	var sky := _sky()
	if sky != _sky_was: # everybody has something to say when the weather turns
		if _sky_was != "":
			_next_talk = minf(_next_talk, 2.5)
			_turned = "cleared" if _sky_was in WET and not sky in WET else sky
		_sky_was = sky
	if _next_talk > 0.0 or player.down > 0.0 or game.busy() or game.trouble.stopped > 0.0:
		return
	var line := Chatter.pick(_about(p, v), _told, rng).format({"to": graph.edges[p.edge].name, "here": graph.edges[player.loc.edge].name})
	_turned = ""
	line = "%s: %s" % [p.name, line]
	game.trouble.shout(player, line, Color("bfe8ff"))
	_next_talk = Trouble.reading(line) + rng.randf_range(TALK_GAP[0], TALK_GAP[1])

const WET := ["drizzle", "rain", "thunder", "storm", "typhoon", "super"]
var _sky_was := ""
var _turned := ""                  ## what the weather has just turned to, until somebody has said so

## The weather as people see it.
func _sky() -> String:
	var m := GS.minute
	var k: String = GS.weather.kind(m)
	if GS.weather.brewing(m) > 0.35 and GS.weather.rain(m) < 0.1 and GS.weather.gloom(m + 6.0) >= GS.weather.gloom(m):
		return "brewing"
	if k == "sunny" and (fmod(m, 1440.0) < 360.0 or fmod(m, 1440.0) > 1050.0):
		return "" # a clear night is nothing to talk about
	return k

## Which of Chatter's lists fit the moment.
func _about(p: Dictionary, v: float) -> Array:
	var h := fmod(GS.minute / 60.0, 24.0)
	var e := graph.edges[player.loc.edge]
	if game.trouble.hunted() != null:
		return ["police"]
	if game.intrigue.on():
		return [game.intrigue.kind]
	if p.stop.distance_to(player.pos) < 130.0:
		return ["near"]
	if game.convoy.on() and game.convoy.near(player.pos):
		return ["convoy"]
	if _turned != "":
		return [_turned]
	var out: Array = [TEMPERS[p.temper].tag, "district%d" % CityData.district_of(player.pos)]
	if p.trip != "":
		out.append(p.trip)
	var sky := _sky()
	if sky != "":
		out.append(sky)
	if sky in ["thunder", "storm", "typhoon", "super"]:
		out.append("rain")
	elif h > 11.0 and h < 15.0 and sky == "sunny":
		out.append("heat")
	if graph.flooded(e, GS.minute) > 0.04:
		out.append("flood")
	if h > 5.0 and h < 9.0:
		out.append("morning")
	elif h > 11.0 and h < 13.0:
		out.append("lunch")
	elif h > 16.5 and h < 20.0:
		out.append("evening")
	elif h > 21.0 or h < 5.0:
		out.append("night")
	if player.deck >= 0 and not player.graph.edges[player.deck].under:
		out.append("bridge")
	elif e.type == CityData.ALLEY:
		out.append("alley")
	elif _still > 2.5:
		out.append("jam")
	for q in [["tet", "tet"], ["rush", "tet"], ["football", "football"], ["midautumn", "lantern"]]:
		if q[0] in GS.events:
			out.append(q[1])
	return out

## What they say when they get off.
func bye(p: Dictionary) -> void:
	game.trouble.shout(player, say("bye" if p.cond > 0.6 else "grumble", rng), Color("bfe8ff"))

## Feels every bend, stop and burst of speed on behalf of the passenger and the odd load.
func _ride(dt: float) -> void:
	var push := (player.vel - _was) / dt
	_was = player.vel
	_hush = maxf(0.0, _hush - dt)
	var f := player.forward()
	var v := player.vel.length()
	var side := absf(push.dot(f.orthogonal()))
	_lat = lerpf(_lat, side if side < 40.0 else 0.0, 1.0 - exp(-12.0 * dt)) # knocks are counted elsewhere
	var braking := player.in_brake > 0.5 and v > 7.0 and push.dot(f) < -4.0
	for p in GS.cargo.duplicate():
		match p.kind:
			"cake": # tiers slide in a bend
				if _lat > LAT_CAKE:
					p.cond = maxf(0.0, p.cond - 0.3 * (_lat / LAT_CAKE - 1.0) * dt)
			"fish": # the water slops out
				if braking:
					p.cond = maxf(0.0, p.cond - 0.11 * dt)
			"peach": # blossom blows away
				if v > 10.0:
					p.cond = maxf(0.0, p.cond - 0.006 * (v - 10.0) * dt)
			"fare":
				_seat(p, v, braking, dt)

func _seat(p: Dictionary, v: float, braking: bool, dt: float) -> void:
	_chat(p, v, dt)
	if game.intrigue.on(): # they have other things on their mind than the ride
		_cond = p.cond
		return
	if p.cond < _cond - 0.03:
		_speak("bump", true)
	if player.down > 0.0:
		_cond = p.cond
	elif _lat > LAT_SEAT:
		p.cond -= 0.12 * (_lat / LAT_SEAT - 1.0) * dt
		_speak("bend")
	elif braking and v > 9.0:
		p.cond -= 0.05 * dt
		_speak("brake")
	_still = _still + dt if v < 1.0 else 0.0
	match p.temper:
		"careful":
			if v > 10.4:
				p.cond -= 0.018 * dt
				_speak("fast")
			elif v > 3.0:
				p.fun = minf(1.0, p.fun + dt / 40.0)
		"thrill":
			if v > 11.0:
				p.fun = minf(1.0, p.fun + dt / 14.0)
				_speak("thrill")
			elif _still > 9.0:
				_speak("slow")
		"hurry":
			p.fun = clampf((p.due - GS.minute) / maxf(1.0, p.spare), 0.0, 1.0)
			if _still > 7.0 or p.due < GS.minute + 3.0:
				_speak("wait")
		"tourist":
			if v > 3.0:
				p.fun = minf(1.0, p.fun + dt / 45.0)
				if p.fun > 0.5 and rng.randf() < dt * 0.08:
					_speak("happy")
	if p.cond < _cond: # you have learned to ride smoothly
		p.cond = lerpf(p.cond, _cond, GS.boon("calm"))
	p.cond = maxf(0.0, p.cond)
	_cond = p.cond
	if p.cond < QUITS and player.down <= 0.0:
		_speak("quit", true)
		GS.lose_passenger(p)
