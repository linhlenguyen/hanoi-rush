class_name Mates extends Node3D
## Other riders. With something of the riders' club on (Gear: `rescue`), one of them turns up
## when the tank is empty or the bike has broken down completely, and now and then one catches up
## with you to hand you something: fuel, food, or a quick fix. More often with each piece you wear. Late at night, street
## racers come through too.

const HELP := false                ## switched off for now, with all of the club's gear: see Gear.CLUB. The racers still ride

const NAMES := ["Tuấn", "Hùng", "Sơn", "Dũng", "Thảo", "Long", "Vân", "Kiên", "Trang", "Nam", "Hiếu", "Oanh"]
const KIND := Color("ffd98a")       ## friendly words: their bubble stays round
const HERE := ["Có tôi đây!", "Để tôi giúp!", "Anh em với nhau mà!"]
const CALL_AFTER := 6.0            ## seconds in trouble before you ring round
const CALL_AGAIN := 55.0
const LEND_FUEL := 0.25
const LEND_FIX := 0.2            ## bike health they get you back to
const GIFT_EVERY := [0.0, 210.0, 140.0, 90.0, 50.0] ## seconds of riding between two gifts, by pieces of club gear
const GIFT_FUEL := 0.15
const GIFT_FIX := 0.12
const GIFT_ROOM := 0.9            ## no fuel or fixing for a bike with more than this
const GIVE_UP := 40.0              ## seconds they try to catch you
const GIVING := {"fuel": ["Xăng đây, đổ thêm nhé!", "Còn dư ít xăng, cầm lấy!"], "bike": ["Xe kêu kìa, để tôi siết lại!", "Xong rồi đấy, đi tiếp đi!"], "food": ["Ăn gì chưa? Cầm lấy này!", "Mua thừa một suất, cho bạn này!"]}
const TREATS := {"full": ["banh_mi", "alley_food"], "awake": ["tra_da", "cafe"]}   ## of GS.MENU, by what they do
const RACE_FROM := 1380.0          ## 23:00
const RACE_GAP := [35.0, 70.0]     ## seconds between one group and the next
const MATCH_FROM := 1260.0         ## football nights: from 21:00 already,
const MATCH_GAP := [12.0, 25.0]    ## and far more of them
const PACK := [3, 8]               ## racers in a group: fewest and most
const WARN_FROM := 160.0           ## metres off when the red arrow shows where they come from
const RACE_HIT := 1.15             ## how close one has to come to knock you off

class Racer extends Trouble.Hunter:
	var lane := 1.4               ## metres right of the middle of the road
	var sway := 0.0
	var aside := 1.4              ## where they are across it now
	var least := INF              ## the closest they have been to you
	var past := false             ## and are riding away again

	func spot() -> Vector2:
		return pos - dir.orthogonal() * aside

var game: Node
var graph: RoadGraph
var player: PlayerBike
var trouble: Trouble
var saviour: Trouble.Hunter = null  ## the rider on the way to you
var saviour_name := ""
var racers: Array[Racer] = []
var giver: Trouble.Hunter = null    ## the one catching up with something for you
var giver_name := ""
var _gave := false
var _gift := 1.0                   ## what is left of the wait for the next one: 1 is a whole one
var _gift_path := 0.0
var _near := 0.0                   ## seconds they have been close by
var _need := ""
var _since := 0.0
var _ask := 0.0
var _path_wait := 0.0
var _race := 40.0
var _from := 1.0                   ## how far off they started
var _going := false                ## they have finished and are off
var rng := RandomNumberGenerator.new()

func setup(g: Node) -> void:
	game = g
	graph = g.graph
	player = g.player
	trouble = g.trouble

func clear() -> void:
	for h: Trouble.Hunter in Array(racers) + ([saviour] if saviour != null else []) + ([giver] if giver != null else []):
		h.node.queue_free()
	racers.clear()
	saviour = null
	giver = null
	_gave = false
	_going = false
	_since = 0.0
	_ask = 0.0
	_race = 40.0

func new_day() -> void:
	clear()
	rng.seed = hash("mates%d%s" % [GS.day, GS.night])

func step(dt: float) -> void:
	if HELP:
		_call_for_help(dt)
		_gifts(dt)
	if GS.night:
		_race_by(dt)

# ---------------------------------------------------------------- being helped
## Whether you wear anything that brings them.
func member() -> bool:
	return HELP and GS.boon("rescue") > 0.0

## Whoever is on the way to you.
func coming() -> Array:
	return ([saviour] if saviour != null and not _going else []) + ([giver] if giver != null and not _gave else [])

## What somebody could give you now: nothing you have enough of.
func wants() -> Array:
	var out := []
	if GS.fuel < GIFT_ROOM:
		out.append("fuel")
	if GS.condition < GIFT_ROOM:
		out.append("bike")
	for perk in TREATS:
		if not GS.has_perk(perk):
			out.append(perk)
	return out

func _gifts(dt: float) -> void:
	if giver != null:
		_catch_up(dt)
		return
	if not member() or need() != "" or saviour != null or player.down > 0.0 or trouble.hunted() != null or trouble.stopped > 0.0 or game.busy() or wants().is_empty():
		return
	_gift -= dt / GIFT_EVERY[clampi(roundi(GS.boon("rescue")), 1, GIFT_EVERY.size() - 1)]
	if _gift <= 0.0:
		_gift = rng.randf_range(0.6, 1.4)
		bring()

## One of them sets out from a junction behind you.
func bring() -> void:
	var from := player.pos
	var best := INF
	for n in graph.nodes.size():
		var r := graph.nodes[n] - player.pos
		var d := r.length() * (1.6 + r.normalized().dot(player.forward()))
		if r.length() > 45.0 and d < best:
			best = d
			from = graph.nodes[n]
	var i := rng.randi() % NAMES.size()
	giver_name = NAMES[i]
	giver = _rider("mate_%d" % (i % 4), from)
	giver.dir = (player.pos - from).normalized()
	giver.speed = 10.0
	_gave = false
	_near = 0.0
	_gift_path = 0.0

func _catch_up(dt: float) -> void:
	var h := giver
	h.time += dt
	var d := h.pos.distance_to(player.pos)
	if _gave:
		if trouble._follow_path(h, dt, 13.0) or d > 90.0:
			h.node.queue_free()
			giver = null
			return
		_show(h, 1.6)
		return
	if h.time > GIVE_UP or wants().is_empty():
		_ride_off()
		return
	var fwd := player.forward()
	var beside := player.pos + fwd * 4.5 + fwd.orthogonal() * 1.7 # where you can see them
	_near = _near + dt if d < 9.0 else 0.0
	if (h.pos.distance_to(beside) < 1.6 or _near > 6.0) and player.down <= 0.0 and trouble.stopped <= 0.0 and graph.deck_at(h.pos, h.deck) == player.deck:
		if not game.busy():
			give()
			_ride_off()
		_show(h, 1.6)
		return
	var pace := maxf(13.0, player.vel.length() + 7.0)
	if d < 12.0:
		trouble._move(h, beside, minf(pace, player.vel.length() + 1.0 + h.pos.distance_to(beside)), dt)
	else:
		_gift_path -= dt
		if _gift_path <= 0.0:
			_gift_path = 1.2
			h.path = trouble._route(h.pos, player.pos)
			if h.path.size() > 1: # not back to the last corner
				h.path.remove_at(0)
		trouble._follow_path(h, dt, pace)
	_show(h, clampf((d - 2.0) * 0.3, 1.2, 1.8))

func _ride_off() -> void:
	_gave = true
	giver.path = trouble._route(giver.pos, graph.nodes[rng.randi() % graph.nodes.size()])

## Hands over whatever you need most.
func give() -> void:
	var all := wants()
	var what: String = all[rng.randi() % all.size()]
	if need() != "":
		what = need()
	var says: Array = GIVING.get(what, GIVING.food)
	trouble.shout(giver, says[rng.randi() % says.size()], KIND)
	Sfx.play("rank", -8.0)
	match what:
		"fuel":
			GS.fuel = minf(1.0, GS.fuel + GIFT_FUEL)
			GS.toast.emit("%s gave you %s: +%d%%" % [giver_name, "a spare battery" if GS.electric() else "fuel", roundi(GIFT_FUEL * 100.0)], GS.GOOD)
		"bike":
			GS.condition = minf(1.0, GS.condition + GIFT_FIX)
			GS.toast.emit("%s fixed your bike: now %d%%" % [giver_name, roundi(GS.condition * 100.0)], GS.GOOD)
		_:
			GS.finish_meal(TREATS[what][rng.randi() % TREATS[what].size()])

## They come only when a bar is empty, not when it is low.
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
	if what == "" or _going or not member() and saviour == null:
		return {}
	var title := ("Battery flat" if GS.electric() else "Out of fuel") if what == "fuel" else "Broken down"
	if saviour != null:
		var d := saviour.pos.distance_to(player.pos)
		if game.busy():
			return {"bad": false, "icon": "mate", "title": "%s is helping" % saviour_name, "text": "Hold on, nearly done.", "bar": -1.0}
		if ready_to_help():
			return {"bad": false, "icon": "mate", "title": "%s is here" % saviour_name, "text": "Stop and press F to let them help.", "bar": -1.0}
		return {"bad": false, "icon": "mate", "title": "%s is coming" % saviour_name, "text": "%d m away. Wait here, they will find you." % maxi(5, roundi(d / 5.0) * 5), "bar": clampf(1.0 - d / maxf(1.0, _from), 0.0, 1.0)}
	if _ask > 0.0:
		return {"bad": true, "icon": "help", "title": title, "text": "Nobody is free. Calling again in %d s." % ceili(_ask), "bar": 1.0 - _ask / CALL_AGAIN}
	return {"bad": true, "icon": "help", "title": title, "text": "Calling the riders' club...", "bar": minf(1.0, _since / CALL_AFTER)}

func _call_for_help(dt: float) -> void:
	_ask = maxf(0.0, _ask - dt)
	if saviour != null:
		_arrive(dt)
		return
	_need = need()
	if _need == "" or trouble.hunted() != null or trouble.stopped > 0.0 or game.busy() or not member():
		_since = 0.0
		return
	_since += dt
	if _since < CALL_AFTER or _ask > 0.0:
		return
	_ask = CALL_AGAIN
	come(NAMES[rng.randi() % NAMES.size()])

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

## F, with one of them beside you.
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
		Sfx.play("rank", -6.0)
		_leave())

func _leave() -> void:
	_going = true
	_since = 0.0
	saviour.path = trouble._route(saviour.pos, graph.nodes[rng.randi() % graph.nodes.size()])

# ---------------------------------------------------------------- racers
## Every minute or so late at night a group of them tears past, lights or no lights. Keep out of their way.
## On football nights they start earlier and come much more often.
func _race_by(dt: float) -> void:
	if racers.is_empty():
		var match_night := "football" in GS.events
		var gap: Array = MATCH_GAP if match_night else RACE_GAP
		if GS.minute < (MATCH_FROM if match_night else RACE_FROM):
			return
		_race = minf(_race, gap[1]) - dt
		if _race <= 0.0:
			_race = rng.randf_range(gap[0], gap[1])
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
		h.aside = move_toward(h.aside, clampf(h.lane + sin(h.time * 1.6 + h.sway) * 0.8, maxf(0.2, road.core((h.pos - road.pa).dot(road.dir))), maxf(0.3 + road.core((h.pos - road.pa).dot(road.dir)), road.room((h.pos - road.pa).dot(road.dir), signf(h.dir.dot(road.dir))) - 1.6 - (road.inner + 1.6 if road.canal else 0.0))), 2.5 * dt) # weaving, but off the kerb
		_show(h, h.aside)
		var d := (h.pos - h.dir.orthogonal() * h.aside).distance_to(player.pos)
		h.least = minf(h.least, d)
		h.past = h.past or d > h.least + (12.0 if h.least < 30.0 else 60.0) # they may start with a bend away from you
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

## The nearest racer still on the way to you, or null.
func charging() -> Racer:
	var best: Racer = null
	for h in racers:
		if h.wait <= 0.0 and not h.past and (best == null or h.spot().distance_to(player.pos) < best.spot().distance_to(player.pos)):
			best = h
	return best if best != null and best.spot().distance_to(player.pos) < WARN_FROM else null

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
