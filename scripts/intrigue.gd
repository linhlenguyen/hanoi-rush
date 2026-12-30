class_name Intrigue extends Node3D
## Some passengers are not what they seem. They ask for an ordinary ride, and once they sit
## behind you it turns out that you have to tail somebody, or shake off somebody who is after them.

const ON := false                  ## switched off for now: set to true to bring these rides back
const ODDS := 0.16                 ## how many of the ordinary rides are like this
const AFTER := 3                   ## deliveries before the first one
const TELL := 3.5                  ## seconds on the road before they come out with it
const PAY := {"tail": 1.8, "flee": 1.7}   ## what a job well done multiplies the fee by

const FAR := 85.0                  ## metres: further behind and you are losing them
const NEAR := 9.0                  ## nearer and they notice you
const PATIENCE := {"far": 18.0, "near": 7.0}   ## seconds of either before it goes wrong
const TAIL_LONG := [380.0, 800.0]  ## how far off, as the crow flies, they lead you
const TAIL_SPEED := [4.0, 7.8, 10.8]       ## m/s: with you far behind, following well, and right on their wheel

const CHASER_SPEED := [13.5, 10.2] ## m/s: until they have caught up with you once, and then; the police do 12.6
const SAFE := 80.0                 ## this far off counts as getting away
const SHAKEN := 7.0                ## seconds out of sight, or beyond that, to be rid of them
const LONGEST := 140.0             ## seconds, then whoever you follow stops where they are
const TIRES := 100.0               ## and nobody chases for longer than this
const GRAB := 3.4                  ## seconds beside you when you hardly move, and they have your passenger

const SAY := {
	"tail": ["Bám theo xe kia! Đừng để nó thấy!", "Khoan! Đi theo xe máy kia cho mình!", "Đổi ý rồi: theo cái xe kia, kín đáo thôi!"],
	"flee": ["Chạy đi! Có người đuổi theo tôi!", "Nó kia rồi! Cắt đuôi nó giúp mình!", "Phóng đi! Đừng để nó bắt được!"],
	"far": ["Nhanh lên, sắp mất dấu rồi!", "Nó đâu rồi? Đuổi đi!"],
	"near": ["Gần quá, nó thấy mất!", "Lùi lại chút, kẻo lộ!"],
	"lost": ["Mất dấu rồi... Thôi, về địa chỉ cũ vậy.", "Hỏng rồi. Đi như ban đầu nhé."],
	"seen": ["Lộ rồi! Thôi, về địa chỉ cũ vậy."],
	"there": ["Ra là nó vào đây! Cho mình xuống nhé!", "Biết ngay mà! Dừng ở đây nhé!"],
	"free": ["Thoát rồi! Giỏi quá!", "Cắt đuôi được rồi! Cảm ơn nhé!"],
	"caught": ["Thôi chết, nó bắt được rồi!"],
	"behind": ["Nó vẫn sau lưng kìa!", "Rẽ vào ngõ đi!", "Đừng dừng lại!"],
}

var game: Node
var graph: RoadGraph
var player: PlayerBike
var rider: Trouble.Hunter = null   ## the one you follow, or who follows you
var ride := {}                     ## the passenger it is about
var kind := ""                     ## "tail" or "flee" while it lasts
var strain := {"far": 0.0, "near": 0.0}
var _tell := 0.0
var _to := {}                      ## the address they lead you to
var _old := {}                     ## the one your passenger gave
var _away := 0.0
var _beside := 0.0
var _nag := 0.0
var _time := 0.0
var _tick := 0
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	player = g.player

func clear() -> void:
	if rider != null:
		rider.node.queue_free()
	rider = null
	kind = ""
	ride = {}

func new_day() -> void:
	clear()
	rng.seed = hash("intrigue%d%s" % [GS.day, GS.night])

## Clock times when the date changes under way.
func new_date() -> void:
	if _old.has("due"):
		_old.due -= GS.DAY

## What an ordinary ride turns into, or "" when it stays one.
func twist() -> String:
	if not ON or GS.delivered_total < AFTER or rng.randf() > ODDS:
		return ""
	return "tail" if rng.randf() < 0.5 else "flee"

## Your passenger has got on, and has not said a word about it yet.
func board(p: Dictionary) -> void:
	clear()
	ride = p
	_tell = TELL

func on() -> bool:
	return kind != ""

## In a few words, what to do right now.
func goal() -> String:
	if kind == "flee":
		return "shake them off"
	var d := rider.pos.distance_to(player.pos)
	return "too close" if d < NEAR else ("too far" if d > FAR * 0.8 else "follow them")

## 0 all is well, 1 it is about to go wrong; when fleeing, how close you are to being rid of them.
func meter() -> float:
	if kind == "flee":
		return maxf(clampf(_away / SHAKEN, 0.0, 1.0), clampf(rider.pos.distance_to(player.pos) / SAFE, 0.0, 1.0) * 0.8)
	return maxf(strain.far / PATIENCE.far, strain.near / PATIENCE.near)

func _speak(list: String) -> void:
	game.trouble.shout(player, SAY[list][rng.randi() % SAY[list].size()], Color("bfe8ff"))
	_nag = 7.0

func step(dt: float) -> void:
	if ride.is_empty():
		return
	if not ride in GS.cargo: # gone, for whatever reason
		clear()
		return
	if kind == "":
		if player.vel.length() > 2.0:
			_tell -= dt
		if _tell <= 0.0 and player.deck < 0 and game.trouble.hunted() == null and not game.busy() and player.down <= 0.0:
			if ride.twist == "tail":
				_begin_tail()
			else:
				_begin_flee()
		return
	_time += dt
	_nag -= dt
	_tick += 1
	if kind == "tail":
		_tail(dt)
	else:
		_flee(dt)
	if rider != null:
		rider.node.position = Vector3(rider.pos.x, 0.03 + graph.height(rider.pos, rider.deck), rider.pos.y)
		rider.node.rotation.y = atan2(-rider.dir.x, -rider.dir.y)
		game.traffic.chasers.append(rider)

func _start(what: String, mesh: String, at: Vector2) -> void:
	kind = what
	_time = 0.0
	_away = 0.0
	_beside = 0.0
	strain = {"far": 0.0, "near": 0.0}
	rider = Trouble.Hunter.new()
	rider.pos = at
	rider.solid = true
	rider.state = Trouble.HUNT
	rider.deck = graph.deck_at(at, -1)
	rider.node = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh(mesh)
	m.material_override = Models.prop_material()
	rider.node.add_child(m)
	var tip := MeshInstance3D.new()
	tip.mesh = Models.pointer(Color("ffb02e") if what == "tail" else Color("ff4a3a"))
	tip.material_override = Models.sign_material()
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.position.y = 4.4
	tip.scale = Vector3.ONE * 0.6
	rider.node.add_child(tip)
	add_child(rider.node)
	_speak(what)
	Sfx.play("ring")
	GS.cargo_changed.emit() # the ring where they wanted to go changes
	GS.route_changed.emit()

func _loc(p: Vector2) -> Dictionary:
	var l := graph.locate(p)
	return {"edge": l.edge, "s": l.s}

const PLACE := ["edge", "s", "stop", "door", "out", "label", "district"]

## Someone just ahead of you sets off for an address of their own.
func _begin_tail() -> void:
	var x := graph.explore({"edge": player.loc.edge, "s": player.loc.s}, GS.minute, 1.0, false)
	for i in 40:
		var a: Dictionary = GS.city.addresses[rng.randi() % GS.city.addresses.size()]
		var d: float = a.stop.distance_to(player.pos)
		if d < TAIL_LONG[0] or d > TAIL_LONG[1] or graph.edges[a.edge].type == 0 or graph.edges[a.edge].barred():
			continue
		var way: PackedVector2Array = graph.path_to(x, a).points
		if way.size() < 3 or (way[1] - way[0]).dot(player.forward()) < 0.0 and i < 25: # better not behind your back
			continue
		var gone := 0.0
		var k := 1
		while k < way.size() - 1 and gone + way[k].distance_to(way[k - 1]) < 32.0:
			gone += way[k].distance_to(way[k - 1])
			k += 1
		var at := way[k - 1].move_toward(way[k], 32.0 - gone)
		_to = a
		_old = {"due": ride.due}
		for f in PLACE:
			_old[f] = ride[f]
		_start("tail", "mate_%d" % (rng.randi() % 4), at)
		rider.path = _on_the_right(way.slice(k), at)
		rider.path.append(a.stop)
		rider.dir = (rider.path[0] - at).normalized()
		ride.label = "Follow them"
		ride.due = GS.minute + 240.0
		return
	ride = {} # nowhere to go: it stays an ordinary ride

## The same way, kept to the right-hand side of the road.
func _on_the_right(way: PackedVector2Array, from: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var last := from
	for i in way.size():
		var d := (way[i] - last).normalized() if i == way.size() - 1 else (way[i + 1] - last).normalized()
		var e := graph.edges[graph.locate(way[i]).edge]
		out.append(way[i] + Vector2(-d.y, d.x) * (maxf(e.inner + 1.0, 2.0) if e.type > 0 else 0.4))
		last = way[i]
	return out

func _tail(dt: float) -> void:
	var d := rider.pos.distance_to(player.pos)
	var v: float = TAIL_SPEED[0] if d > 52.0 else (TAIL_SPEED[2] if d < 14.0 else TAIL_SPEED[1])
	if _red(rider):
		v = 0.0
	if _time > LONGEST: # stuck in a jam somewhere: they go in at the nearest door
		for a in GS.city.addresses:
			if not graph.edges[a.edge].barred() and a.stop.distance_squared_to(rider.pos) < _to.stop.distance_squared_to(rider.pos):
				_to = a
	if game.trouble._follow_path(rider, dt, v) or _time > LONGEST:
		_arrived()
		return
	if _tick % 30 == 0: # the line on the road leads to them
		var l := graph.locate(rider.pos)
		ride.edge = l.edge
		ride.s = l.s
		ride.stop = rider.pos
		GS.route_changed.emit()
	strain.far = maxf(0.0, strain.far + (dt if d > FAR else -dt * 1.5))
	strain.near = maxf(0.0, strain.near + (dt if d < NEAR and player.vel.length() > 1.0 and rider.speed > 2.5 else -dt))
	if _nag <= 0.0 and strain.far > 2.0:
		_speak("far")
	elif _nag <= 0.0 and strain.near > 1.0:
		_speak("near")
	if strain.far > PATIENCE.far or strain.near > PATIENCE.near:
		_speak("lost" if strain.far > PATIENCE.far else "seen")
		for f in _old:
			ride[f] = _old[f]
		var x := graph.explore({"edge": player.loc.edge, "s": player.loc.s}, GS.minute, GS.pace(), GS.live_traffic())
		ride.due = GS.minute + graph.time_to(x, ride) * GS.MIN_PER_SEC * 1.8 + 12.0
		_over()

## Whether a red light is just ahead of them.
func _red(h: Trouble.Hunter) -> bool:
	if h.deck >= 0:
		return false
	var l := graph.locate(h.pos)
	var e := graph.edges[l.edge]
	var fwd := h.dir.dot(e.dir) > 0.0
	var n := e.b if fwd else e.a
	var left: float = (e.length - l.s if fwd else l.s) - graph.node_trim[n]
	return left > 0.0 and left < 7.0 and graph.signal_state(n, e, game.traffic.clock) == 2

## They have gone in: that is where your passenger wants to get off.
func _arrived() -> void:
	for f in PLACE:
		ride[f] = _to[f]
	var x := graph.explore({"edge": player.loc.edge, "s": player.loc.s}, GS.minute, GS.pace(), GS.live_traffic())
	ride.due = GS.minute + graph.time_to(x, ride) * GS.MIN_PER_SEC * 2.0 + 12.0
	ride.fee = roundi(ride.fee * PAY.tail)
	ride.fun = 1.0
	_speak("there")
	GS.toast.emit("They stopped at %s. The fare is now %s" % [ride.label, GS.cash(ride.fee)], GS.GOOD)
	_over()

func _over() -> void:
	ride.cond = maxf(ride.cond, 0.6) # the bumps on the way are forgiven
	clear()
	GS.cargo_changed.emit()
	GS.route_changed.emit()

## Someone a street away has spotted your passenger.
func _begin_flee() -> void:
	var from := Vector2.INF
	var least := INF
	for n in graph.nodes.size():
		var d := graph.nodes[n].distance_to(player.pos)
		if d < 50.0 or d > 120.0:
			continue
		if (graph.nodes[n] - player.pos).dot(player.forward()) > 0.0: # better from behind
			d += 60.0
		if d < least and Array(graph.node_edges[n]).all(func(i): return not graph.edges[i].deck):
			from = graph.nodes[n]
			least = d
	if from == Vector2.INF:
		_tell = 2.0 # not here
		return
	_start("flee", "racer_%d" % (rng.randi() % Models.RACERS.size()), from)
	rider.vmax = CHASER_SPEED[0]
	rider.path = game.trouble._route(from, player.pos)
	rider.crumb = game.trouble._trail_from + game.trouble._trail.size() - 1
	ride.due += 25.0

func _flee(dt: float) -> void:
	game.trouble._hunt(rider, dt)
	var d := rider.pos.distance_to(player.pos)
	if d < 22.0 or _time > 14.0:
		rider.vmax = CHASER_SPEED[1]
	var hidden: bool = _time > 14.0 and (d > SAFE or not rider.sees and rider.path.is_empty() and d > 25.0)
	_away = _away + dt * (1.6 if d > SAFE else 1.0) if hidden else maxf(0.0, _away - dt * 2.0)
	_beside = _beside + dt if d < Trouble.CATCH and player.vel.length() < 2.2 and game.trouble._level_with(rider) else maxf(0.0, _beside - dt)
	if _nag <= 0.0 and rider.sees:
		_speak("behind")
	if _away > SHAKEN or _time > TIRES or d > SAFE * 2.0:
		ride.fee = roundi(ride.fee * PAY.flee)
		ride.fun = 1.0
		_speak("free")
		GS.toast.emit("You shook them off! The fare is now %s" % GS.cash(ride.fee), GS.GOOD)
		_over()
	elif _beside > GRAB:
		_speak("caught")
		var part := roundi(ride.fee * 0.4)
		GS.money += part
		GS.day_log.fees += part
		GS.drop_passenger(ride, "%s was caught, and pays %s for the way so far" % [ride.name, GS.cash(part)])
		clear()
