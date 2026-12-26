extends "res://tests/bot.gd"
## Plays the whole game from the title screen, for watching:
##   godot --path . -- --bot --play [--speed=N] [--fast] [--start=2300]
## It rides, eats, plans, shops and builds a company until it has twelve riders.
## Captions say what it is up to. Keys 1 to 4 set the speed, Esc pauses.
## Nothing is saved and your own save is left alone. --fast skips the pauses.

const SPEEDS := [1.0, 2.0, 4.0, 8.0]
const MAX_DAYS := 40

var fast := false
var top: Overlay
var target := {}
var why := ""
var bedtime := false
var hungry := {}                   ## the stall being ridden to
var _picked_speed := false
var _wait := 0.0
var _still := 0.0
var _spot := Vector2.INF
var _no_food := 0.0
var _won := false
var held := {}                     ## what slowed it down -> seconds
var _by := ""
var rescues := 0
var falls := 0
var fines := 0
var start_at := 2300
var leap := 3000                   ## savings that make the big office worth taking
var zeal := 1.0                    ## how hard it rides
var _fares := 0                    ## passengers taken today

class Overlay extends PixelUI:
	var line := ""
	var at := Vector2(320, 200)
	var pointer := false
	var game: Node
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var speed := "AUTO-PLAY  x%d   keys 1-4: speed, Esc: pause" % roundi(Engine.time_scale)
		if game.state == game.RIDE:
			var lines := [""]
			for w in line.split(" "):
				if width(lines[-1] + " " + w) > 196.0:
					lines.append("")
				lines[-1] = (lines[-1] + " " + w).strip_edges()
			var r := Rect2(8, 78, 206, 24 + lines.size() * 14)
			rbox(r, Color(0.05, 0.06, 0.1, 0.85), 5, GOLD)
			for i in lines.size():
				text(r.position + Vector2(6, 3 + i * 14), lines[i], TEXT)
			text(r.position + Vector2(6, 5 + lines.size() * 14), "Auto-play x%d  (keys 1-4: speed)" % roundi(Engine.time_scale), DIM)
		elif line != "":
			var w := minf(width(line) + 14.0, 330.0)
			var r := Rect2(floorf(300 - w * 0.5), 1, w, 17)
			if game.state in [game.TITLE, game.PAUSE]:
				r.position = Vector2(20, 320)
				text(Vector2(22, 340), speed, Color.WHITE)
			rbox(r, BODY, 4, GOLD)
			text(r.position + Vector2(7, 1), fit(line, w - 10), GOLD)
		if pointer and game.state != game.RIDE:
			for o in [[INK, 0], [Color.WHITE, 1]]:
				var g: float = o[1]
				draw_colored_polygon(PackedVector2Array([at + Vector2(g, g * 2), at + Vector2(10 - g * 2, 10 - g), at + Vector2(4, 10 - g), at + Vector2(g, 14 - g * 2)]), o[0])

func _ready() -> void:
	super()
	_pace(Engine.time_scale)
	fast = args.has("--fast")
	GS.graph.shy = [2.2, 1.0, 0.9, 6.0]
	zeal = float(opt("zeal", "1.15"))
	leap = int(opt("leap", "3000"))
	start_at = int(opt("start", "2300"))
	GS.slots = ["user://autoplay_none.json", "user://autoplay_none_2.json", "user://autoplay_none_3.json"] # there are no such files, so the title offers a new game
	GS.use_slot(0)
	game._title()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	top = Overlay.new()
	top.game = game
	layer.add_child(top)
	game.player.crashed.connect(func(_f):
		if game.player.down > 0.0: # not just a knock
			falls += 1
			_note("You fell" + _where()))
	GS.toast.connect(func(t, _c): if "fell" in t or "Police" in t or "-" in t.left(1) or "company" in t or "passed" in t: _note(t + (_where() if "fell" in t or "riding" in t else "")))
	_opening()

## Faster means more physics steps, not longer ones, so the bike handles the same.
func _pace(k: float) -> void:
	Engine.time_scale = k
	Engine.physics_ticks_per_second = roundi(60.0 * k)

func _where() -> String:
	var pl: PlayerBike = game.player
	var near = null
	for a in game.traffic.agents:
		if near == null or a.pos.distance_to(pl.pos) < near.pos.distance_to(pl.pos):
			near = a
	return " [%s %s lat %.1f of %.1f, v %.1f, nearest %s %.1fm at %d deg]" % [pl.pos.round(), GS.graph.edges[pl.loc.edge].name, pl.loc.dist, GS.graph.edges[pl.loc.edge].half, pl.vel.length(), Traffic.MODEL[near.kind] if near else "-", near.pos.distance_to(pl.pos) if near else 0.0, roundi(rad_to_deg(near.dir.angle_to(pl.forward()))) if near else 0]

func _note(t: String) -> void:
	print("PLAY day %d %s  %s  | %s" % [GS.day, GS.clock_text(GS.minute), GS.cash(GS.money), t])

func _say(t: String, secs := 1.6) -> void:
	top.line = t
	await _rest(secs)

## Real seconds, shorter when the game is sped up, so that captions can be read.
func _rest(secs: float) -> void:
	if fast:
		await get_tree().process_frame
		return
	await get_tree().create_timer(secs / (1.0 if Engine.time_scale < 3.0 else 1.6), true, false, true).timeout
	while game.state == game.PAUSE:
		await get_tree().process_frame

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_4:
		_pace(SPEEDS[e.physical_keycode - KEY_1])
		_picked_speed = true

# ------------------------------------------------------------- the pointer
func _click(ui: PixelUI, p: Vector2) -> void:
	top.pointer = true
	if not fast:
		var from := top.at
		var steps := 16
		for i in steps:
			top.at = from.lerp(p, smoothstep(0.0, 1.0, (i + 1.0) / steps))
			ui.mouse = top.at
			ui.queue_redraw()
			await get_tree().process_frame
	top.at = p
	ui.mouse = p
	ui.queue_redraw()
	await _rest(0.15)
	ui.click_at(p)
	ui.queue_redraw()
	await _rest(0.35)
	await get_tree().process_frame

func _label(ui: PixelUI, label: String) -> bool:
	ui.queue_redraw()
	await _frames(2)
	if not ui.labels.has(label):
		_note("no button '%s'" % label)
		return false
	await _click(ui, ui.labels[label].get_center())
	return true

## Clicks whatever calls `method` with these arguments.
func _call_of(ui: PixelUI, method: String, with := []) -> bool:
	ui.queue_redraw()
	await _frames(2)
	for h in ui.hot:
		if h[1].is_valid() and h[1].get_method() == method:
			var a: Array = h[1].get_bound_arguments()
			var same: bool = a.size() == with.size()
			for i in with.size():
				same = same and (is_same(a[i], with[i]) if with[i] is Dictionary else a[i] == with[i])
			if same:
				await _click(ui, h[0].get_center())
				return true
	return false

# ------------------------------------------------------------- the story
func _opening() -> void:
	_busy = true
	_begun = true
	await _say("A new game. The goal: a company with 12 riders", 4.0)
	await _label(game.menus, "New game")
	await _label(game.menus, "Career 1")
	await _say("80k to start with, and a room that costs nothing", 3.0)
	GS.money = int(opt("money", str(GS.money)))
	_note("started")
	top.line = "First job: find a warehouse"
	_busy = false

func _process(_dt: float) -> void:
	if not _begun or _busy:
		return
	if game.state == game.SUMMARY:
		_evening()
	elif game.state == game.RIDE and _won:
		_the_end()

func _physics_process(dt: float) -> void:
	if not _begun or _busy or _won or game.state != game.RIDE:
		return
	var pl: PlayerBike = game.player
	_wait -= dt
	_no_food -= dt
	_repath -= dt
	if game.busy() or game.trouble.stopped > 0.0:
		pl.in_throttle = 0.0
		pl.in_brake = 1.0
		return
	if _repath <= 0.0 or target.is_empty():
		_repath = 0.4
		target = _choose_goal()
		GS.graph.shy[3] = 6.0 if pl.deck < 0 else 1.0 # once on a flyover, carry on over it
		top.line = why
		var way := GS.graph.path_to(GS.graph.explore(game.player_loc(), GS.minute, GS.pace(), true), target)
		_path = way.points
		_ids = way.edges
	_every += 1
	if _every % 6000 == 0:
		pass
	if _every % 3 == 0 or _rev > 0.0:
		_steer(pl, target, dt * (1.0 if _rev > 0.0 else 3.0))
		_by = "steering" if pl.in_throttle < 0.5 else "open road"
		_look_ahead(pl)
	var slow := "stopped, " + _by if pl.vel.length() < 1.0 else _by
	held[slow] = held.get(slow, 0.0) + dt
	held.metres = held.get("metres", 0.0) + pl.vel.length() * dt
	# a person would lift the bike round whatever it is wedged against
	if pl.pos.distance_to(_spot) > 6.0:
		_spot = pl.pos
		_still = 0.0
	_still += dt
	if _still > 22.0:
		_still = 0.0
		rescues += 1
		pass
		print("STUCK thr %.1f br %.1f st %.1f rev %.1f by %s goal %.0fm%s solid %.2f path %s stopped-at-light %s" % [pl.in_throttle, pl.in_brake, pl.in_steer, _rev, _by, target.stop.distance_to(pl.pos), _where(), GS.city.solid.ray(pl.pos, pl.pos + pl.forward() * 3.0, 0.0), str(_path.slice(0, 4)), _red_ahead(pl)])
		_note("wedged at %s, lifted back onto the road" % pl.pos.round())
		var l := GS.graph.locate(pl.pos)
		var e := GS.graph.edges[l.edge]
		var s := clampf(l.s, 2.0, maxf(2.0, e.length - 2.0))
		var side := signf((target.stop - e.at(s)).dot(e.right)) # the side the stop is on, clear of any ramp in the middle
		if target.stop.distance_to(pl.pos) < 25.0:
			pl.place(target.stop, e.dir * side)
		else:
			pl.place(e.at(s, (e.inner + 1.5) * side if e.inner > 0.0 else 0.0), e.dir * signf(pl.forward().dot(e.dir)))
	if _wait <= 0.0 and target.stop.distance_to(pl.pos) < 3.8 and pl.vel.length() < 1.5 and not target.has("fee"):
		_wait = 1.5
		_arrive()

## Off the pavement and out of the oncoming lane, unless the stop is right there.
func _dislike(p: Vector2, left: float) -> float:
	if left < 9.0:
		return 0.0
	var g := GS.graph
	var bad := INF
	for id in [game.player.loc.edge] + _ids.slice(0, 3): # any of the roads we mean to be on will do
		var e := g.edges[id]
		var s := (p - e.pa).dot(e.dir)
		if s < -1.0 or s > e.length + 1.0:
			continue
		if s < g.node_trim[e.a] or s > e.length - g.node_trim[e.b]:
			return 0.0 # in the middle of a junction
		var lat: float = (p - e.pa).dot(e.right) * signf(game.player.forward().dot(e.dir))
		var cost := maxf(0.0, absf(lat) - (e.half - 0.7)) * 9.0
		if e.type != CityData.ALLEY and lat < 0.3:
			cost += 2.0 + minf(4.0, 0.3 - lat)
		bad = minf(bad, cost)
	return bad if bad < INF else 0.0

func _limit(cap: float, to: float, speed: float, what: String) -> float:
	if to < cap and speed > to:
		_by = what
	return minf(cap, to)

## Eases off for bends, for walls and for anyone whose way is about to cross ours.
func _look_ahead(pl: PlayerBike) -> void:
	var v := pl.vel
	var speed := v.length()
	if speed < 2.0 or _rev > 0.0:
		return
	var e := GS.graph.edges[pl.loc.edge]
	var cap: float = [6.0, 10.0, 12.0][e.type] * zeal * (0.8 if GS.weather.wet(GS.minute) > 0.3 else 1.0)
	if speed > cap:
		_by = "road speed"
	if e.type != CityData.ALLEY and pl.loc.dist > e.half + 0.3:
		cap = 2.4 # walking pace over a pavement is fine, riding is not
	elif game.trouble.warning != "":
		cap = 2.8
	var left := 4.0 + speed * 1.3
	var at := pl.pos
	for i in range(1, _path.size()):
		var l := at.distance_to(_path[i])
		var d := (_path[i] - at).normalized()
		if l > 0.5 and i > 1:
			cap = _limit(cap, lerpf(12.0, 4.5, clampf(absf(v.angle_to(d)) / 1.0, 0.0, 1.0)), speed, "bend")
		left -= l
		at = _path[i]
		if left < 0.0:
			break
	if pl.deck < 0:
		for off in [-0.45, 0.0, 0.45]:
			var p: Vector2 = pl.pos + v.normalized().orthogonal() * off
			var free: float = GS.city.solid.ray(p, p + v * 0.9, 0.0)
			if free < 1.0:
				cap = _limit(cap, maxf(1.8, (free * speed * 0.9 - 0.6) * 1.1), speed, "wall")
	for r in game.train.runs: # nothing is worth racing a train for
		for m in r.cars:
			if m.visible and not e.rail:
				var c := Vector2(m.position.x, m.position.z) - pl.pos
				if c.length() < 45.0 and _path.size() > 1:
					for i in mini(2, _ids.size() - 1):
						if GS.graph.edges[_ids[i + 1]].rail and pl.pos.distance_to(_path[i + 1]) < 14.0:
							cap = 0.0
	for a in _near:
		var r: Vector2 = a.pos - pl.pos
		var w: Vector2 = a.dir * a.speed - v
		if w.length() < 2.5:
			continue
		var t := clampf(-r.dot(w) / w.length_squared(), 0.0, 1.5)
		var miss := (r + w * t).length()
		var room: float = 0.6 + lerpf(Traffic.HALF_LEN[a.kind], Traffic.HALF_WID[a.kind], absf(a.dir.dot(r.normalized())))
		if t > 0.0 and miss < room and r.dot(v) > 0.0:
			cap = _limit(cap, maxf(1.5, speed * t * 0.55), speed, "traffic")
	if speed > cap:
		pl.in_throttle = 0.0
		pl.in_brake = 1.0 if speed > cap + 0.7 else 0.0

func _choose_goal() -> Dictionary:
	var need := GS.home_need()
	if bedtime or GS.energy < need + 0.02:
		bedtime = true
		why = "Tired: riding home to sleep before I pass out"
		return GS.poi(GS.home)
	if GS.fuel < 0.2 and GS.money > 0:
		why = "Nearly out of petrol: to the nearest station"
		return _closest("fuel")
	if GS.condition < 0.45 and GS.money >= 40:
		why = "The bike is battered: to a garage"
		return _closest("garage")
	if not GS.cargo.is_empty():
		var p := GS.stop_loc(GS.route[0])
		if not p.has("due"):
			return p
		why = ("Taking %s to %s, due %s" if p.kind == "fare" else "Delivering %s to %s, due %s") % [p.name, p.label, GS.clock_text(p.due)] + (", %d more after that" % (GS.cargo.size() - 1) if GS.cargo.size() > 1 else "")
		return p
	if GS.route.size() > 0:
		why = "Picking up a passenger I agreed to fetch"
		return GS.stop_loc(GS.route[0])
	if not hungry.is_empty():
		return hungry
	if GS.energy < 0.6 and GS.meals < 4 and GS.money > 70 and _no_food <= 0.0:
		_no_food = 60.0
		hungry = _food()
		if not hungry.is_empty():
			why = "Stamina at %d%%: stopping for %s" % [roundi(GS.energy * 100.0), GS.MENU[hungry.meal].name]
			return hungry
	if GS.energy < need + 0.12:
		bedtime = true
		return GS.poi(GS.home)
	if game.fares.request != null and _fares < 2 and GS.energy > need + 0.3 and game.fares.request.fee >= 40 and game.fares.request.spot.stop.distance_to(game.player.pos) < 150.0:
		_fares += 1
		_note("takes a passenger")
		game.fares.accept()
		return GS.stop_loc(GS.route[0])
	var best := {}
	var most := -INF
	for p in GS.city.pois:
		if p.kind == "warehouse":
			var fees: Array = GS.offers[p.id].filter(func(q): return q.slots <= GS.capacity() and q.due - GS.minute > q.direct * 1.5).map(func(q): return q.fee / float(maxi(1, q.slots)))
			fees.sort()
			fees.reverse()
			var sum := 0.0
			for f in fees.slice(0, 4):
				sum += f
			var score: float = sum / (180.0 + p.stop.distance_to(game.player.pos))
			if score > most:
				most = score
				best = p
	why = "Empty box: to %s for more parcels" % best.name
	return best

func _closest(kind: String) -> Dictionary:
	var best := {}
	for p in GS.city.pois:
		if p.kind == kind and (best.is_empty() or p.stop.distance_to(game.player.pos) < best.stop.distance_to(game.player.pos)):
			best = p
	return best

## The nearest place that serves a proper meal, as somewhere to stop on the road beside it.
func _food() -> Dictionary:
	var best := {}
	var least := 520.0
	for m in GS.city.seller_marks():
		var d: float = m[0].distance_to(game.player.pos) + (0.35 - GS.MENU.get(m[1], {}).get("rest", 0.0)) * 1200.0 # a filling meal is worth a detour
		if m[1] in ["pho", "alley_food", "banh_mi_stand", "banh_mi"] and d < least and not GS.city.shut.has(m[0]) and GS.no_sale(m[1]) == "":
			var l := GS.graph.locate(m[0])
			var e := GS.graph.edges[l.edge]
			var side := signf((m[0] - e.at(l.s)).dot(e.right))
			for lat in [e.half - 0.7, e.half - 1.2, e.half - 0.2]:
				var stop := e.at(l.s, lat * side)
				if not GS.city.stall_near(stop, e.id).is_empty() and GS.city.solid.push_out(stop, 0.6)[1] == Vector2.ZERO:
					least = d
					best = {"edge": e.id, "s": l.s, "stop": stop, "meal": m[1]}
					break
	return best

func _arrive() -> void:
	if target.has("meal"):
		hungry = {}
		_repath = 0.0
		if GS.city.stall_near(game.player.pos, game.player.loc.edge).is_empty():
			return
		_note("eats, stamina %d%%" % roundi(GS.energy * 100.0))
	elif target.get("kind", "") in ["warehouse", "garage", "home", "fuel"] and game.near_poi().is_empty():
		return
	game.use()
	_repath = 0.0
	if game.state == game.SCREEN:
		_busy = true
		match target.get("kind", ""):
			"warehouse": await _load_up()
			"garage": await _garage()
			"home":
				await _say("Home. Time for bed", 1.2)
				await _label(game.homes, "Go to bed, end the day")
		target = {}
		_busy = false

# ------------------------------------------------------------- choosing parcels
func _load_up() -> void:
	var pn: Planner = game.planner
	var id := pn.wid
	await _say("Which parcels make one good loop, on time?", 2.0)
	var had := GS.route.duplicate()
	var pick := _best_load(id)
	for q in pick[0]:
		var rows: Array = GS.offers[id].duplicate()
		rows.sort_custom(func(a, b): return a.due < b.due)
		pn._scroll = maxi(0, rows.find_custom(func(r): return is_same(r, q)) - 4)
		top.line = "%s: %s, due %s" % [q.name, GS.cash(q.fee), GS.clock_text(q.due)]
		if not await _call_of(pn, "take", [q]):
			pn.take(q)
	if pick[0].is_empty():
		await _say("Nothing here is worth it right now", 1.2)
		for q in GS.offers[id].filter(func(r): return r.slots > GS.capacity()):
			pass
	else:
		await _say("Now the order: short, and nothing late", 1.2)
		for i in pick[1].size():
			var at := GS.route.find(pick[1][i])
			if at > i:
				await _drag_stop(pn, at, i)
		await _say("%d parcels worth %s. Off we go" % [pick[0].size(), GS.cash(pick[0].reduce(func(s, q): return s + q.fee, 0))], 1.6)
		_note("loads %d parcels" % pick[0].size())
	if _next_move() != "":
		await _manage()
	if game.state == game.SCREEN:
		pn.close()
	if pick[0].is_empty(): # ride about until there is something new
		GS.advance(6.0)

func _drag_stop(pn: Planner, from: int, to: int) -> void:
	pn.queue_redraw()
	await _frames(2)
	if fast or pn._route_rects.size() <= from:
		GS.move_stop(from, to)
		pn.replan()
		return
	top.at = pn._route_rects[from].get_center()
	pn.drag = from
	var goal: Vector2 = pn._route_rects[to].get_center()
	for i in 14:
		top.at = top.at.lerp(goal, 0.25)
		pn.mouse = top.at
		pn.queue_redraw()
		await get_tree().process_frame
	pn.drop(goal)
	await _rest(0.15)

## What a careful courier would take: [parcels, the route]. Tried out and put back in one go.
func _best_load(id: String) -> Array:
	var before := GS.route.duplicate()
	var list: Array = GS.offers[id].duplicate()
	list.sort_custom(func(a, b): return a.fee / (a.slots + 1.0) > b.fee / (b.slots + 1.0))
	var taken := []
	var home: Vector2 = GS.poi(GS.home).stop
	for q in list:
		if GS.cargo.size() >= 8 or not GS.can_load(q) or q.kind == "fridge" or q.due - GS.minute < q.direct * 1.3:
			continue
		var was := GS.route.duplicate()
		GS.load_parcel(id, q)
		GS.optimise(game.player_loc())
		var fine := true
		var far := 0.0
		var sim := GS.simulate(game.player_loc(), GS.route)
		for i in sim.size():
			far += sim[i].dist
			if GS.route[i].has("pkg") and sim[i].eta + (sim[i].eta - GS.minute) * 0.25 > GS.parcel(GS.route[i].pkg).due - 5.0:
				fine = false
		far += GS.stop_pos(GS.route[-1]).distance_to(home) * 1.4
		if not fine or GS.effort(far) > GS.energy - 0.06:
			GS.unload_parcel(q)
			GS.route = was
		else:
			taken.append(q)
	var order := GS.route.duplicate()
	for q in taken:
		GS.unload_parcel(q)
	GS.route = before
	return [taken, order]

# ------------------------------------------------------------- money
func _garage() -> void:
	await _say("Repairs first", 1.0)
	await _call_of(game.shop, "_repair")
	await _say("Good as new", 0.8)
	game.shop.close()

## What to spend on before the company: a bigger rack, a livelier engine, then save up.
func _wish() -> Array:
	if GS.company.registered:
		if GS.money > 4000 and GS.bike == "co50":
			return ["bike", "song110", 900]
		return []
	for w in [["part", 1, 0], ["part", 0, 0], ["up", "hands", 0]]:
		if w[0] == "part" and GS.owned[GS.bike].lv[w[1]] <= w[2]:
			return ["part", w[1], GS.part_cost(GS.bike, w[1])]
		if w[0] == "up" and GS.up[w[1]] <= w[2]:
			return ["up", w[1], GS.upgrade_cost(w[1])]
	return []

func _evening() -> void:
	_busy = true
	bedtime = false
	_fares = 0
	hungry = {}
	target = {}
	var l: Dictionary = game.menus.log
	fines += l.fines
	_note("DAY %d DONE: fees %d tips %d company %d, costs %d, %d drops, %d late, %.1f km%s; falls %d, wedged %d, rating %.2f" % [l.day, l.fees, l.tips, l.company, l.fuel + l.repair + l.food + l.fines + l.rent, l.drops, l.late, l.metres / 1000.0, ", PASSED OUT" if l.passed_out else "", falls, rescues, GS.rating])
	await _say("Day %d: %d deliveries, %d late" % [l.day, l.drops, l.late], 4.0)
	var w := _wish()
	if not w.is_empty() and GS.money - w[2] > 60:
		await _label(game.menus, "Upgrades")
		while not w.is_empty() and w[2] > 0 and GS.money - w[2] > 60:
			match w[0]:
				"part":
					await _say("%s: %s" % [GS.BIKES[GS.bike].parts[w[1]].name, GS.BIKES[GS.bike].parts[w[1]].desc.to_lower()], 1.2)
					await _call_of(game.shop, "_buy_part", [w[1]])
				"up":
					await _say("%s: %s" % [GS.UPGRADES[w[1]].name, GS.UPGRADES[w[1]].desc.to_lower()], 1.2)
					await _call_of(game.shop, "_buy", [w[1]])
				"bike":
					await _say("The company can pay for a better bike now", 1.6)
					await _call_of(game.shop, "_look_at", [w[1]])
					await _call_of(game.shop, "_buy_bike")
			_note("buys %s" % [w])
			var again := _wish()
			if again == w:
				break
			w = again
		await _rest(1.0)
		game.shop.close()
	if GS.day > MAX_DAYS:
		await _say("Out of days: the game was not beaten", 3.0)
		_note("GAVE UP")
		_tell_all()
		return
	await _label(game.menus, "Day %d, %s" % [GS.day, GS.clock_text(GS.wake)])
	if not _picked_speed and not fast:
		_pace(maxf(Engine.time_scale, 4.0))
	if _next_move() != "":
		await _say("Morning: company business first", 1.4)
		game.open_planner()
		await _manage()
		if game.state == game.SCREEN:
			game.planner.close()
	_busy = false

## The next sensible thing to do for the company, or "" when it can wait.
func _next_move() -> String:
	var c := GS.company
	var m := GS.money
	if not c.registered:
		return "register" if m >= start_at else ""
	if c.riders().size() >= Company.BIG:
		return ""
	if c.hq == "":
		return "office of_giangvo" if m >= 300 else ""
	if c.staff.size() >= c.desks():
		return "office of_haiba" if m >= leap and c.hq != "of_haiba" else ""
	var room := 0
	for d in c.depots:
		room += Company.PER_DEPOT - c.crew(d)
	if room == 0:
		var best := ""
		for w in CityData.WAREHOUSES:
			if not c.depots.has(w.id) and Company.pay_of(w.id) >= 21 and Company.depot_rent(w.id) * Company.FIT_OUT + 250 <= m:
				if best == "" or Company.pay_of(w.id) - c.commute(w.id) * 0.08 > Company.pay_of(best) - c.commute(best) * 0.08:
					best = w.id
		return "depot " + best if best != "" else ""
	var who := c.applicants.filter(func(p): return p.role == "rider")
	if who.is_empty() or m < 330:
		return ""
	if c.fleet.size() <= c.riders().size():
		return "bike"
	who.sort_custom(func(a, b): return a.pace * 400.0 - a.wage > b.pace * 400.0 - b.wage)
	return "hire " + who[0].name

func _manage() -> void:
	var desk: CompanyScreen = game.planner.desk
	await _label(game.planner, "Company")
	var last := ""
	while true:
		var move := _next_move()
		if move == "" or move == last:
			break
		last = move
		_note("company: " + move)
		var arg := move.get_slice(" ", 1)
		match move.get_slice(" ", 0):
			"register":
				await _say("Enough saved. Time to start a company!", 2.5)
				await _label(desk, "Another name")
				await _label(desk, "Register for " + GS.cash(Company.FEE))
			"office":
				await _say("A small office is enough to begin" if arg == "of_giangvo" else "Every desk is taken: moving to a bigger office", 2.0)
				await _label(desk, "Office")
				await _label(desk, "Rent  %s/day" % GS.cash(Company.office(arg).rent))
			"depot":
				await _say("%s pays %s a drop" % [Company.depot(arg).name, GS.cash(Company.pay_of(arg))], 1.6)
				await _label(desk, "Warehouses")
				var i := CityData.WAREHOUSES.find_custom(func(w): return w.id == arg)
				desk._scroll = maxi(0, i - 4)
				desk.queue_redraw()
				await _frames(2)
				await _click(desk, Vector2(253, 65 + (i - desk._scroll) * 34 + 16))
			"bike":
				await _say("A rented bike for the next rider", 1.0)
				await _label(desk, "Bikes")
				await _label(desk, "Rent  55k/day")
			"hire":
				await _say("Hiring %s" % arg, 1.0)
				await _label(desk, "Team")
				desk._scroll = 99
				desk.queue_redraw()
				await _frames(2)
				await _label(desk, "Hire " + arg)
	if GS.won:
		_won = true
	await _rest(1.0)

func _the_end() -> void:
	_busy = true
	game.open_planner()
	await _frames(3)
	await _label(game.planner, "Company")
	await _label(game.planner.desk, "Team")
	_note("WON with %d riders" % GS.company.riders().size())
	_tell_all()
	top.line = "BEATEN on day %d: 12 riders! Close the window when done" % GS.day

func _tell_all() -> void:
	print("PLAY RESULT ", JSON.stringify({"won": GS.won, "day": GS.day, "money": GS.money, "drops": GS.delivered_total, "rating": GS.rating, "falls": falls, "fines": fines, "wedged": rescues, "backed_out": unstick, "company_made": GS.company.earned}))
	if fast:
		get_tree().quit()
