class_name Fares extends Node3D
## People at the kerb who want a ride, and how whoever and whatever is on the
## bike takes your riding. A passenger is a parcel that talks: comfort is its
## condition, and being ridden the way they like earns a tip.

const WANTED := 7                  ## how many wait around the rider at once
const REACH := 3.6
## likes: what earns the tip. rush: how tight the time is.
const TEMPERS := {
	"careful": {"tag": "nervous", "rule": "keep under 36 km/h", "rush": 1.9},
	"hurry":   {"tag": "in a hurry", "rule": "be early", "rush": 1.35},
	"thrill":  {"tag": "wants speed", "rule": "ride over 40 km/h", "rush": 1.9},
	"tourist": {"tag": "sightseeing", "rule": "a smooth ride", "rush": 2.4},
}
const NAMES := ["Lan", "Hương", "Minh", "Tùng", "Bà Tâm", "Ông Lộc", "Quỳnh", "Đức", "Ngọc", "Hải", "Cô Thu", "Chú Bình", "Mai", "Khánh", "Yến", "Phúc"]
const LINES := {
	"board": ["Đi thôi!", "Đợi mãi!", "Đi nhé!"],
	"fast": ["Đi chậm thôi!", "Sợ quá, từ từ thôi!", "Ối, nhanh thế!"],
	"bend": ["Ôm cua gắt quá!", "Ối, nghiêng thế!", "Từ từ, ngã bây giờ!"],
	"brake": ["Phanh từ từ thôi!", "Ui, giật cả mình!"],
	"bump": ["Ui da!", "Cẩn thận chứ!", "Trời ơi!"],
	"slow": ["Nhanh lên chút đi!", "Đi thế này bao giờ tới?"],
	"wait": ["Muộn mất rồi!", "Có đường tắt không?"],
	"happy": ["Đi êm quá!", "Hà Nội đẹp thật!", "Lái giỏi đấy!"],
	"thrill": ["Đã quá!", "Nhanh nữa đi!", "Phê thật!"],
	"quit": ["Cho tôi xuống! Sợ lắm rồi!"],
	"bye": ["Cảm ơn nhé!", "Đi cẩn thận nhé!"],
	"grumble": ["Lần sau không đi nữa!", "Đau hết cả người!"],
}
const QUITS := 0.2                 ## comfort at which they get off
const LAT_SEAT := 14.0             ## sideways pull, m/s2, that bothers a passenger
const LAT_CAKE := 12.0             ## and a wedding cake

class Waiting:
	var name: String
	var temper: String
	var look: int
	var spot: Dictionary          ## an address: where they stand and you stop
	var to: Dictionary
	var fee: int
	var metres: float
	var direct: float
	var until: float
	var node: Node3D

var game: Node
var graph: RoadGraph
var player: PlayerBike
var people: Array[Waiting] = []
var _wait := 0.0
var _hush := 0.0                  ## seconds until the passenger speaks again
var _still := 0.0
var _was := Vector2.ZERO
var _lat := 0.0
var _cond := 1.0
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	player = g.player

func clear() -> void:
	for w in people:
		w.node.queue_free()
	people.clear()
	_wait = 0.0
	_was = player.vel

func new_day() -> void:
	clear()
	rng.seed = hash("fares%d%s" % [GS.day, GS.night])

static func say(list: String, r: RandomNumberGenerator) -> String:
	return LINES[list][r.randi() % LINES[list].size()]

func _speak(list: String, always := false) -> void:
	if always or _hush <= 0.0:
		_hush = 7.0
		game.trouble.shout(player, say(list, rng), Color("bfe8ff"))

func step(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0: # looking for one takes a route search, so never more than one at a time
		_wait = 0.4
		for i in range(people.size() - 1, -1, -1):
			var w := people[i]
			if GS.minute > w.until or w.spot.stop.distance_to(player.pos) > 420.0:
				w.node.queue_free()
				people.remove_at(i)
		if people.size() < WANTED and GS.minute < GS.shift_end() - 45.0:
			_appear()
	_ride(dt)

## Someone steps up to the kerb with an address to get to.
func _appear() -> void:
	var from := _address(func(a):
		var d: float = a.stop.distance_to(player.pos)
		return d > 45.0 and d < 330.0 and graph.edges[a.edge].type > 0 and people.all(func(w): return w.spot.stop.distance_to(a.stop) > 55.0))
	if from.is_empty():
		return
	var far := GS.reach()
	var to := _address(func(a):
		var d: float = a.stop.distance_to(from.stop)
		return d > 170.0 and d < far)
	if to.is_empty():
		return
	add(from, to, TEMPERS.keys()[rng.randi() % TEMPERS.size()])

func _address(fits: Callable) -> Dictionary:
	var all: Array = GS.city.addresses
	for i in 60:
		var a: Dictionary = all[rng.randi() % all.size()]
		if not graph.edges[a.edge].shut and fits.call(a):
			return a
	return {}

func add(from: Dictionary, to: Dictionary, temper: String) -> Waiting:
	var w := Waiting.new()
	w.name = NAMES[rng.randi() % NAMES.size()]
	w.temper = temper
	w.look = rng.randi() % 4
	w.spot = from
	w.to = to
	var path := graph.path_to(graph.explore({"edge": from.edge, "s": from.s}, GS.minute, 0.95, GS.live_traffic()), to)
	w.direct = path.time * GS.MIN_PER_SEC
	w.metres = path.dist
	w.fee = roundi((12.0 + path.dist * 0.06) * GS.fee_factor())
	w.until = GS.minute + rng.randf_range(60.0, 130.0)
	w.node = game._marker(Color("56c8ff"), 1.9, 5.0)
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

func near() -> Waiting:
	for w in people:
		if w.spot.stop.distance_to(player.pos) < REACH:
			return w
	return null

func offer(w: Waiting) -> String:
	if GS.passenger() != {}:
		return "%s needs a ride: your seat is taken" % w.name
	return "[F] Take %s (%s) to %s  %.1f km, %s" % [w.name, TEMPERS[w.temper].tag, graph.edges[w.to.edge].name, w.metres / 1000.0, GS.cash(w.fee)]

func board(w: Waiting) -> bool:
	if GS.passenger() != {}:
		return false
	GS.take_passenger(w.name, w.temper, w.look, w.to, w.fee, w.direct, TEMPERS[w.temper].rush)
	_cond = 1.0
	_still = 0.0
	w.node.queue_free()
	people.erase(w)
	_speak("board", true)
	return true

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
	p.cond = maxf(0.0, p.cond)
	_cond = p.cond
	if p.cond < QUITS and player.down <= 0.0:
		_speak("quit", true)
		GS.lose_passenger(p)
