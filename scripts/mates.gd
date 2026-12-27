class_name Mates extends Node3D
## Other riders. Help one who has broken down and they owe you: they pass on
## where the police are, and may turn up when the tank is empty or the bike has
## broken down completely. Late at night, street racers come through too.

const WANTED := 2                  ## how many are stuck somewhere near
const REACH := 3.8
const NAMES := ["Tuấn", "Hùng", "Sơn", "Dũng", "Thảo", "Long", "Vân", "Kiên", "Trang", "Nam", "Hiếu", "Oanh"]
## minutes it takes, and the share of your tank it costs
const TROUBLES := {
	"fuel": {"text": "is out of fuel", "act": "Share some fuel", "takes": 3.0, "fuel": 0.12},
	"flat": {"text": "has a flat tyre", "act": "Patch the tyre", "takes": 9.0, "fuel": 0.0},
	"engine": {"text": "can't start the engine", "act": "Get it going", "takes": 6.0, "fuel": 0.0},
}
const KIND := Color("ffd98a")       ## friendly words: their bubble stays round
const THANKS := ["Cảm ơn nhé, anh em!", "Cứu tinh đây rồi!", "Nợ một lần nhé!"]
const HERE := ["Có tôi đây!", "Để tôi giúp!", "Anh em với nhau mà!"]
const COMES_IF_OWED := 0.9         ## how likely someone turns up when a friend owes you
const COMES_ANYWAY := 0.35         ## and when nobody does, but you have friends
const CALL_AFTER := 6.0            ## seconds in trouble before you ring round
const CALL_AGAIN := 55.0
const LEND_FUEL := 0.25
const LEND_FIX := 0.2            ## bike health they get you back to
const RACE_FROM := 1380.0          ## 23:00
const PACK := [3, 8]               ## racers in a group: fewest and most
const RACE_HIT := 1.15             ## how close one has to come to knock you off

class Stuck:
	var name: String
	var look: int
	var what: String
	var spot: Dictionary
	var until: float
	var node: Node3D

class Racer extends Trouble.Hunter:
	var lane := 1.4               ## metres right of the middle of the road
	var sway := 0.0
	var aside := 1.4              ## where they are across it now

var game: Node
var graph: RoadGraph
var player: PlayerBike
var trouble: Trouble
var stuck: Array[Stuck] = []
var _aiding: Stuck = null           ## the one you are helping: they do not give up meanwhile
var saviour: Trouble.Hunter = null  ## the friend on the way
var saviour_name := ""
var racers: Array[Racer] = []
var _need := ""
var _since := 0.0
var _ask := 0.0
var _path_wait := 0.0
var _wait := 0.0
var _look_out := 0.0
var _race := 40.0
var _from := 1.0                   ## how far off they started
var _going := false                ## the friend has finished and is off
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	player = g.player
	trouble = g.trouble

func clear() -> void:
	for s in stuck:
		s.node.queue_free()
	stuck.clear()
	_aiding = null
	for h: Trouble.Hunter in Array(racers) + ([saviour] if saviour != null else []):
		h.node.queue_free()
	racers.clear()
	saviour = null
	_going = false
	_since = 0.0
	_ask = 0.0
	_wait = 0.0
	_race = 40.0

func new_day() -> void:
	clear()
	rng.seed = hash("mates%d%s" % [GS.day, GS.night])

func new_date() -> void:
	for s in stuck:
		s.until -= GS.DAY

func step(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.7
		for i in range(stuck.size() - 1, -1, -1):
			if stuck[i] == _aiding and game.busy():
				continue
			if GS.minute > stuck[i].until or stuck[i].spot.stop.distance_to(player.pos) > 460.0:
				stuck[i].node.queue_free()
				stuck.remove_at(i)
		if stuck.size() < WANTED:
			_break_down()
	_look_out -= dt
	if _look_out <= 0.0:
		_look_out = 1.0
		_tip_off()
	_call_for_help(dt)
	if GS.night:
		_race_by(dt)

# ---------------------------------------------------------------- helping
func _break_down() -> void:
	var at: Dictionary = game.fares._address(func(a):
		var d: float = a.stop.distance_to(player.pos)
		return d > 70.0 and d < 380.0 and graph.edges[a.edge].type > 0 and game.fares.people.all(func(w): return w.spot.stop.distance_to(a.stop) > 12.0))
	if at.is_empty():
		return
	var free := NAMES.filter(func(n): return stuck.all(func(s): return s.name != n) and n != saviour_name)
	add(at, free[rng.randi() % free.size()], TROUBLES.keys()[rng.randi() % TROUBLES.size()])

func add(at: Dictionary, who: String, what: String) -> Stuck:
	var s := Stuck.new()
	s.name = who
	s.what = what
	s.look = NAMES.find(who) % 4
	s.spot = at
	s.until = GS.minute + rng.randf_range(90.0, 170.0)
	s.node = game._marker(Color("ffb03c"), 1.9, 5.0)
	s.node.position = Vector3(at.stop.x, 0.07 + Terrain.h(at.stop), at.stop.y)
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh("stranded_%d" % s.look)
	m.material_override = Models.prop_material()
	m.position = Vector3(at.door.x - at.stop.x, Terrain.h(at.door) - Terrain.h(at.stop), at.door.y - at.stop.y)
	m.rotation.y = atan2(-at.out.x, -at.out.y)
	s.node.add_child(m)
	add_child(s.node)
	stuck.append(s)
	return s

func near() -> Stuck:
	for s in stuck:
		if s.spot.stop.distance_to(player.pos) < REACH:
			return s
	return null

func offer(s: Stuck) -> String:
	var t: Dictionary = TROUBLES[s.what]
	if t.fuel > 0.0 and GS.electric():
		return "%s %s, but you ride electric" % [s.name, t.text]
	if t.fuel > 0.0 and GS.fuel < t.fuel + 0.15:
		return "%s %s, and you have none to spare" % [s.name, t.text]
	return "[F] %s %s: %s  %d min%s" % [s.name, t.text, t.act.to_lower(), t.takes, ", %d%% of your tank" % roundi(t.fuel * 100.0) if t.fuel > 0.0 else ""]

func help(s: Stuck) -> void:
	if not offer(s).begins_with("[F]"):
		Sfx.play("deny")
		return
	var t: Dictionary = TROUBLES[s.what]
	Sfx.play("load")
	_aiding = s
	game.start_task("%s, %d min" % [t.act, t.takes], 2.4, t.takes, func():
		_aiding = null
		if s not in stuck: # gone after all: touching what is left of them would crash the game
			return
		GS.fuel -= t.fuel
		GS.befriend(s.name)
		trouble.shout(player, THANKS[rng.randi() % THANKS.size()], KIND)
		Sfx.play("rank", -6.0)
		s.node.queue_free()
		stuck.erase(s))

## Friends mention officers ahead that you have not noticed yet.
func _tip_off() -> void:
	if GS.friends.is_empty() or player.vel.length() < 3.0:
		return
	var known := trouble.spotted()
	for h in trouble.cops:
		var to := h.pos - player.pos
		if h.asked or h.state != Trouble.POST or h in known or to.length() > 150.0 or to.normalized().dot(player.forward()) < 0.5:
			continue
		h.asked = true # each of them comes up once
		if rng.randf() < 0.3 + 0.1 * GS.friends.size():
			h.tipped = true
			var who: String = GS.friends.keys()[rng.randi() % GS.friends.size()]
			GS.toast.emit("%s texts you: police on %s" % [who, graph.edges[graph.locate(h.pos).edge].name], GS.INFO)
			Sfx.play("ding", -10.0)
			return

# ---------------------------------------------------------------- being helped
## Friends come only when a bar is empty, not when it is low.
func need() -> String:
	if GS.fuel <= 0.0:
		return "fuel"
	return "bike" if GS.condition <= 0.001 else ""

## Beside you and ready to help.
func ready_to_help() -> bool:
	return saviour != null and not _going and need() != "" and saviour.pos.distance_to(player.pos) < 4.5

func ask_help() -> String:
	var flat := GS.fuel <= 0.0
	var worn := GS.condition <= 0.001
	var what := ("swap your battery" if GS.electric() else "fill your tank") + " +%d%%" % roundi(LEND_FUEL * 100.0) if flat else ""
	if worn:
		what += (" and " if flat else "") + "fix your bike +%d%%" % roundi(LEND_FIX * 100.0)
	return "[F] Let %s %s" % [saviour_name, what]

## For the phone: {} unless you are stuck. Whether anyone is coming, and how far off they are.
func status() -> Dictionary:
	var what := need()
	if what == "" or _going:
		return {}
	var title := ("Battery flat" if GS.electric() else "Out of fuel") if what == "fuel" else "Broken down"
	if saviour != null:
		var d := saviour.pos.distance_to(player.pos)
		if game.busy():
			return {"bad": false, "icon": "mate", "title": "%s is helping" % saviour_name, "text": "Hold on, nearly done.", "bar": -1.0}
		if ready_to_help():
			return {"bad": false, "icon": "mate", "title": "%s is here" % saviour_name, "text": "Stop and press F to let them help.", "bar": -1.0}
		return {"bad": false, "icon": "mate", "title": "%s is coming" % saviour_name, "text": "%d m away. Wait here, they will find you." % maxi(5, roundi(d / 5.0) * 5), "bar": clampf(1.0 - d / maxf(1.0, _from), 0.0, 1.0)}
	if GS.friends.is_empty():
		return {"bad": true, "icon": "help", "title": title, "text": "No friends to call. Help stuck riders and they will help you.", "bar": -1.0}
	if _ask > 0.0:
		return {"bad": true, "icon": "help", "title": title, "text": "No friend is free. Calling again in %d s." % ceili(_ask), "bar": 1.0 - _ask / CALL_AGAIN}
	return {"bad": true, "icon": "help", "title": title, "text": "Calling your friends...", "bar": minf(1.0, _since / CALL_AFTER)}

func _call_for_help(dt: float) -> void:
	_ask = maxf(0.0, _ask - dt)
	if saviour != null:
		_arrive(dt)
		return
	_need = need()
	if _need == "" or trouble.hunted() != null or trouble.stopped > 0.0 or game.busy():
		_since = 0.0
		return
	_since += dt
	if _since < CALL_AFTER or _ask > 0.0:
		return
	_ask = CALL_AGAIN
	if GS.friends.is_empty():
		return
	var owing := GS.friends.keys().filter(func(n): return GS.friends[n])
	var odds := COMES_IF_OWED if owing.size() else COMES_ANYWAY
	if rng.randf() > odds:
		return
	var pool: Array = owing if owing.size() else GS.friends.keys()
	come(pool[rng.randi() % pool.size()])

func come(who: String) -> void:
	var from := player.pos
	var best := INF
	for n in graph.nodes.size():
		var d := graph.nodes[n].distance_to(player.pos)
		if d > 60.0 and d < best:
			best = d
			from = graph.nodes[n]
	saviour_name = who
	_going = false
	saviour = _rider("mate_%d" % (maxi(0, NAMES.find(who)) % 4), from)
	_path_wait = 0.0
	_from = from.distance_to(player.pos)
	Sfx.play("ding")
	GS.toast.emit("%s heard you're stuck and is on the way" % who, GS.GOOD)

func _rider(mesh: String, at: Vector2, h := Trouble.Hunter.new()) -> Trouble.Hunter:
	h.pos = at
	h.node = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = Models.get_mesh(mesh)
	m.material_override = Models.prop_material()
	h.node.add_child(m)
	add_child(h.node)
	return h

func _show(h: Trouble.Hunter, aside := 0.0) -> void:
	var p := h.pos + h.dir.orthogonal() * -aside
	h.node.position = Vector3(p.x, 0.03 + graph.height(h.pos, h.deck), p.y)
	h.node.rotation.y = atan2(-h.dir.x, -h.dir.y)

func _arrive(dt: float) -> void:
	var h := saviour
	h.time += dt
	if _going:
		if trouble._follow_path(h, dt, 10.0) or h.pos.distance_to(player.pos) > 90.0:
			h.node.queue_free()
			saviour = null
			return
		_show(h, 1.6)
		return
	if need() == "" and not game.busy(): # sorted out without them
		trouble.shout(h, "Ổn rồi à? Đi nhé!", KIND)
		_leave()
		return
	var d := h.pos.distance_to(player.pos)
	if d > 2.4:
		_path_wait -= dt
		if d < 14.0:
			trouble._move(h, player.pos, minf(9.0, d * 1.5), dt)
		else:
			if _path_wait <= 0.0:
				_path_wait = 1.5
				h.path = trouble._route(h.pos, player.pos)
				if h.path.size() > 1: # not back to the last corner
					h.path.remove_at(0)
			trouble._follow_path(h, dt, 13.0)
		_show(h, clampf((d - 4.0) * 0.3, 0.0, 1.8))
	elif not h.called: # pulled up beside you: they say so once, then wait for F
		h.called = true
		trouble.shout(h, HERE[rng.randi() % HERE.size()], KIND)
		Sfx.play("bell", -6.0)

## F, with a friend beside you.
func accept_help() -> void:
	var flat := GS.fuel <= 0.0
	var worn := GS.condition <= 0.001
	Sfx.play("load")
	game.start_task("%s is %s" % [saviour_name, ("swapping your battery" if GS.electric() else "filling your tank") if flat else "fixing your bike"], 2.6, 4.0, func():
		if flat:
			GS.fuel = maxf(GS.fuel, LEND_FUEL)
			GS.toast.emit("%s gave you %s: +%d%%" % [saviour_name, "a spare battery" if GS.electric() else "fuel", roundi(LEND_FUEL * 100.0)], GS.GOOD)
		if worn:
			GS.condition = maxf(GS.condition, LEND_FIX)
			GS.toast.emit("%s fixed your bike: now %d%%" % [saviour_name, roundi(GS.condition * 100.0)], GS.GOOD)
		if GS.friends.get(saviour_name, false):
			GS.friends[saviour_name] = false
			GS.toast.emit("You and %s are even now" % saviour_name, GS.INFO)
		Sfx.play("rank", -6.0)
		_leave())

func _leave() -> void:
	_going = true
	_since = 0.0
	saviour.path = trouble._route(saviour.pos, graph.nodes[rng.randi() % graph.nodes.size()])

# ---------------------------------------------------------------- racers
## Every minute or so late at night a group of them tears past, lights or no lights. Keep out of their way.
func _race_by(dt: float) -> void:
	if racers.is_empty():
		if GS.minute < RACE_FROM:
			return
		_race -= dt
		if _race <= 0.0:
			_race = rng.randf_range(35.0, 70.0)
			start_race()
		return
	for i in range(racers.size() - 1, -1, -1):
		var h := racers[i]
		if h.wait > 0.0: # not off yet
			h.wait -= dt
			h.node.visible = h.wait <= 0.0
			continue
		h.time += dt
		var before := h.pos.distance_to(player.pos)
		var done := trouble._follow_path(h, dt, h.vmax)
		var road := graph.edges[h.deck if h.deck >= 0 else graph.locate(h.pos).edge]
		h.aside = move_toward(h.aside, clampf(h.lane + sin(h.time * 1.6 + h.sway) * 0.8, 0.2, maxf(0.3, road.half - 1.6)), 2.5 * dt) # weaving, but off the kerb
		_show(h, h.aside)
		var d := (h.pos - h.dir.orthogonal() * h.aside).distance_to(player.pos)
		if before < 45.0 and h.close <= 0.0:
			h.close = 1.0
			if rng.randf() < 0.6:
				Sfx.play("rev", -6.0, rng.randf_range(0.85, 1.25))
		if d < RACE_HIT and not h.called and graph.deck_at(h.pos, h.deck) == player.deck:
			h.called = true
			if player.down <= 0.0 and player.grace <= 0.0 and not game.busy() and trouble.stopped <= 0.0: # not while you stand there helping, eating or paying
				h.speed *= 0.6
				trouble.shout(h, "Tránh ra!", Color("ff9a86"))
				player.struck(h.dir)
		if done or h.time > 30.0:
			h.node.queue_free()
			racers.remove_at(i)

func start_race() -> void:
	var here := graph.edges[player.loc.edge]
	if here.type == CityData.ALLEY:
		return
	var f := player.forward()
	var back := -1
	var ahead := -1
	var least := [INF, INF]
	for n in graph.nodes.size():
		var r := graph.nodes[n] - player.pos
		var d := r.length()
		var along := r.normalized().dot(f)
		if d > 80.0 and d < 220.0 and d * (1.6 + along) < least[0]:
			least[0] = d * (1.6 + along)
			back = n
		if d > 200.0 and d < 420.0 and d * (1.6 - along) < least[1]:
			least[1] = d * (1.6 - along)
			ahead = n
	if back < 0 or ahead < 0:
		return
	var way := trouble._route(graph.nodes[back], player.pos)
	way.remove_at(way.size() - 1) # along the road, not up to where you stand
	way.append_array(trouble._route(player.pos, graph.nodes[ahead]))
	var n := rng.randi_range(PACK[0], PACK[1])
	for i in n:
		var h: Racer = _rider("racer_%d" % (i % Models.RACERS.size()), graph.nodes[back], Racer.new())
		h.path = way.duplicate()
		h.vmax = rng.randf_range(18.0, 21.5)
		h.speed = 12.0
		h.wait = i * 0.22 + rng.randf() * 0.12
		h.node.visible = h.wait <= 0.0
		h.lane = [1.2, 3.0, 4.8][(i + n) % 3] + rng.randf_range(-0.4, 0.4)
		h.aside = h.lane
		h.sway = rng.randf() * TAU
		h.dir = (way[mini(1, way.size() - 1)] - h.pos).normalized()
		racers.append(h)
