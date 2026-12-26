class_name Planner extends PixelUI
## The heart of the game: choose parcels, order the stops, watch the ETAs.

signal closed

var game: Node
var wid := ""                 ## warehouse id, or "" when opened on the road
var map := MapView.new()
var closeness := 3.8         ## how far in the map opens: where the wheel last left it
var desk := CompanyScreen.new()     ## the Company tab
var plan := []                ## GS.simulate result
var hover = null              ## parcel under the mouse
var spot = null               ## the one whose dot on the map is under the mouse
var caller: Fares.Waiting = null   ## or the person waiting for a ride
var chosen: Fares.Waiting = null   ## whose job card stays open
var asking := false                ## their face was clicked: take the job, or not?
var _asked := Rect2()              ## where on the map those two buttons are
var who: Fares.Waiting = null      ## the one of those two on show
var _trip := []                     ## [who, way to them, their ride]
var _shown_spot = null
var loaded := 0
var drag := -1
var _route_rects: Array = []
var _scroll := 0
var _pan := false

const LEFT := 208.0
const RIGHT := 160.0

func _ready() -> void:
	desk.planner = self
	add_child(desk)
	desk.hide()

## The two tabs, the title and your purse, on whichever of them is showing.
func header(ui: PixelUI, tab: int, title := "", sub := "") -> void:
	ui.app_bar("")
	var x := 4.0
	for i in 2:
		var name: String = ["Route", "Company"][i]
		var q := Rect2(x, 2, 12 + width(name), 17)
		var over := ui.hit(q, show_tab.bind(i))
		ui.labels[name] = q
		ui.rbox(q, PANEL if i == tab else APP.darkened(0.3 if over else 0.5), 4, Color.TRANSPARENT, 1, 1)
		ui.text(q.position + Vector2(6, 1), name, GOLD if i == tab else Color("bfeccf"))
		x += q.size.x + 3
	var purse := GS.cash(GS.money)
	var when := "Day %d  %s" % [GS.day, GS.clock_text(GS.minute)]
	ui.text_right(Vector2(size.x - 8, 3), purse, GOLD if GS.money >= 0 else RED)
	Glyphs.put(ui, "coin", Vector2(size.x - 21 - width(purse), 6))
	ui.text_right(Vector2(size.x - 30 - width(purse), 3), when, TEXT)
	var end := size.x - 47 - width(purse) - width(when)
	Glyphs.put(ui, Glyphs.sky(GS.weather.kind(GS.minute), GS.minute), Vector2(end, 4))
	x += 6
	if x + width(title) > end - 4: # an upright screen has no room for it
		return
	ui.text(Vector2(x, 3), title, Color.WHITE)
	if sub != "" and end - x - 18 - width(title) > 50:
		ui.text(Vector2(x + 10 + width(title), 3), fit(sub, end - x - 18 - width(title)), Color("bfeccf"))

func show_tab(i: int) -> void:
	if i == 1:
		desk.open()
	else:
		desk.hide()
		replan()

func open(id: String) -> void:
	desk.hide()
	wid = id
	loaded = 0
	_scroll = 0
	chosen = game.fares.booked
	asking = false
	show()
	replan()
	_take_notes()
	# close in on the rider, leaning towards where they have to go
	map.layout(_map_rect().grow(-3))
	var spots := [game.player.pos]
	for p in GS.offers.get(wid, []) + GS.cargo:
		spots.append(p.stop)
	for s in GS.route:
		spots.append(GS.stop_pos(s))
	map.zoom = closeness
	map.focus = game.player.pos
	map.layout(map.rect)
	var box := Rect2(spots[0], Vector2.ZERO)
	for p in spots:
		box = box.expand(p)
	var most := map.rect.size * 0.3 / map.scale
	map.focus += (box.get_center() - map.focus).clamp(-most, most)
	map.layout(map.rect)

## Beside the map, or upright: below it, side by side.
func _left_rect() -> Rect2:
	if tall():
		return Rect2(6, size.y - _panels(), floorf((size.x - 16) * 0.55), _panels() - 6)
	return Rect2(6, 22, LEFT, size.y - 28)

func _right_rect() -> Rect2:
	if tall():
		var x := _left_rect().end.x + 4
		return Rect2(x, size.y - _panels(), size.x - 6 - x, _panels() - 6)
	return Rect2(size.x - RIGHT - 6, 22, RIGHT, size.y - 28)

func _panels() -> float:
	return floorf(clampf(size.y * 0.45, 280.0, 360.0))

func _map_rect() -> Rect2:
	if tall():
		return Rect2(6, 22, size.x - 12, size.y - _panels() - 65 - _notes.size() * 14.0)
	return Rect2(LEFT + 12, 22, size.x - LEFT - RIGHT - 24, size.y - 65 - _notes.size() * 14.0)

func replan() -> void:
	plan = GS.simulate(game.player_loc(), GS.route)
	queue_redraw()

func close() -> void:
	drag = -1
	hide()
	closed.emit()

var _roll := 0.0             ## how far a finger has pulled the list

func _pull(p: Vector2, by: Vector2) -> void:
	if _map_rect().has_point(_landed):
		map.focus -= by / map.scale
	elif _left_rect().has_point(_landed):
		_roll -= by.y
		if absf(_roll) > 20.0:
			_scroll = maxi(0, _scroll + int(signf(_roll)))
			_roll = 0.0
	elif drag < 0:
		drag = _route_rects.find_custom(func(r): return r.has_point(_landed))

func _lifted(p: Vector2) -> void:
	_roll = 0.0
	if drag >= 0:
		drop(p)

func _pinched(p: Vector2, ratio: float) -> void:
	if _map_rect().has_point(p):
		map.zoom_at(p, ratio)
		closeness = map.zoom
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if Touch.on():
		_finger(e)
		return
	if e is InputEventMouseMotion and _pan:
		map.focus -= e.relative / map.scale
		queue_redraw()
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			_pan = e.pressed and _map_rect().has_point(e.position)
			return
		if e.pressed and _map_rect().has_point(e.position) and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			map.zoom_at(e.position, 1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
			closeness = map.zoom
			queue_redraw()
			return
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_scroll += 1
			queue_redraw()
			return
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_scroll = maxi(0, _scroll - 1)
			queue_redraw()
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if not click_at(e.position):
					for i in _route_rects.size():
						if _route_rects[i].has_point(e.position):
							drag = i
			elif drag >= 0:
				drop(e.position)
			return
	super(e)

func drop(p: Vector2) -> void:
	var to := _route_rects.size() - 1
	for i in _route_rects.size():
		if p.y < _route_rects[i].position.y + _route_rects[i].size.y:
			to = i
			break
	if to != drag:
		GS.move_stop(drag, to)
		Sfx.play("load", -6.0)
		replan()
	drag = -1
	queue_redraw()

func take(p: Dictionary) -> void:
	if GS.load_parcel(wid, p):
		loaded += 1
		Sfx.play("load")
	else:
		Sfx.play("deny")
	replan()

func give_back(p: Dictionary) -> void:
	GS.unload_parcel(p)
	loaded = maxi(0, loaded - 1)
	Sfx.play("load", -4.0, 0.7)
	replan()

## The parcel whose dot on the map is nearest the mouse, or null.
func _dot_under(m: Vector2):
	if not _map_rect().grow(-3).has_point(m):
		return null
	map.layout(_map_rect().grow(-3))
	var best = null
	var least := 12.0 if Touch.on() else 8.0
	for p in GS.cargo + (GS.offers.get(wid, []) if wid != "" else []):
		var d := map.to_map(p.stop).distance_to(m)
		if d < least and map.shows(p.stop):
			least = d
			best = p
	caller = null
	for w in game.fares.on_offer():
		var d := map.to_map(w.spot.stop).distance_to(m)
		if d < least and map.shows(w.spot.stop):
			least = d
			best = null
			caller = w
	for p in GS.city.pois: # a shop icon in front
		if (best != null or caller != null) and MapView.listed(p) and map.shows(p.stop) and map.to_map(p.stop).distance_to(m) < least:
			best = null
			caller = null
	return best

## What a click on a parcel's dot does: [words for it, whether it can be done, the deed].
func _dot_click(p: Dictionary) -> Array:
	if not GS.cargo.any(func(q): return is_same(q, p)):
		return ["click to load", true, take.bind(p)] if GS.can_load(p) else ["no room for it", false, take.bind(p)]
	if wid != "" and p.from == wid and p.kind != "fare":
		return ["click to take it off", true, give_back.bind(p)]
	var at := GS.route.find_custom(func(s): return s.has("pkg") and s.pkg == p.id)
	if at <= 0:
		return ["next stop", true, func(): pass]
	return ["click to go there next", true, func(): GS.move_stop(at, 0); replan()]

## A click on a face opens their card, a click anywhere else on the map closes it.
func _choose(w: Fares.Waiting) -> void:
	chosen = w
	asking = w != null
	Sfx.play("click")
	queue_redraw()

func _fetch(w: Fares.Waiting) -> void:
	asking = false
	if game.fares.is_booked(w):
		GS.toggle_poi(game.fares._stop_of(w).poi)
	elif GS.passenger().is_empty():
		game.fares.book(w)
	else:
		Sfx.play("deny")
	replan()

func _due_col(p: Dictionary, eta: float) -> Color:
	var spare: float = p.due - eta
	return RED if spare < 0.0 else (GOLD if spare < 20.0 else LIME)

func _draw() -> void:
	fresh()
	_take_notes()
	spot = _dot_under(mouse)
	hover = spot
	if chosen != null and not chosen in game.fares.on_offer():
		chosen = null
	asking = asking and chosen != null
	if asking and _asked.has_point(mouse): # nothing under the buttons counts
		spot = null
		hover = null
		caller = null
	who = caller if caller != null and not asking else chosen
	var here := GS.poi(wid) if wid != "" else {}
	var title: String = here.name if wid != "" else "Route planner"
	header(self, 0, title, here.data.blurb if wid != "" else "")
	var left := _left_rect()
	_draw_left(left)
	_draw_map(_map_rect())
	_draw_route(_right_rect())
	var tall := _details_tall() # last, once it is known what is being pointed at
	_draw_details(Rect2(left.position.x + 3, left.end.y - tall - 3, left.size.x - 6, tall))

## The foot of the left panel tells about the job being looked at, so that nothing lies over the map.
func _details_tall() -> float:
	return 122.0 if who != null else 48.0

func _draw_details(r: Rect2) -> void:
	if who != null:
		_job_card(r, who)
		return
	box(r, INK)
	var at := r.position + Vector2(6, 2)
	var wide := r.size.x - 12
	if hover == null:
		text(at, "Point at a parcel, or at a", DIM)
		text(at + Vector2(0, 14), "face on the map, for details." if not tall() else "face on the map.", DIM)
		return
	var fee := GS.cash(hover.fee)
	text(at, fit(hover.name, wide - width(fee) - 8), TEXT)
	text_right(Vector2(r.end.x - 6, at.y), fee, GOLD)
	text(at + Vector2(0, 14), fit(hover.label, wide), Color("8fc7ee"))
	var due := "due " + GS.clock_text(hover.due)
	text_right(Vector2(r.end.x - 6, at.y + 28), due, DIM)
	var act := _dot_click(spot) if spot != null else [GS.KINDS[hover.kind].get("rule", ""), true]
	text(at + Vector2(0, 28), fit(act[0], wide - width(due) - 8), (LIME if act[1] else RED) if spot != null else GOLD)

func _draw_left(r: Rect2) -> void:
	box(r)
	var cap := GS.capacity()
	var used := GS.used()
	text(r.position + Vector2(6, 3), "Cargo %d/%d" % [used, cap], TEXT)
	text_right(Vector2(r.end.x - 6, r.position.y + 3), ("%d kg, slow in bends" if GS.top_heavy() > 0.15 and not tall() else "%d kg") % roundi(GS.load_kg()), Color("f0a848") if GS.top_heavy() > 0.15 else DIM)
	var cell := minf(12.0, (r.size.x - 12) / cap)
	var i := 0
	for p in GS.cargo:
		for j in p.slots:
			draw_rect(Rect2(r.position + Vector2(6 + i * cell, 19), Vector2(cell - 1, 7)), Color(GS.KINDS[p.kind].col))
			i += 1
	while i < cap:
		draw_rect(Rect2(r.position + Vector2(6 + i * cell, 19), Vector2(cell - 1, 7)), INK)
		i += 1
	var y := r.position.y + 31
	var rows := []
	if wid != "":
		for p in GS.offers[wid]:
			rows.append([p, false])
		rows.sort_custom(func(a, b): return a[0].due < b[0].due)
		for p in GS.cargo:
			rows.append([p, true])
	else:
		for p in GS.cargo:
			rows.append([p, true])
	var fit_rows := int((r.end.y - y - 5 - _details_tall()) / 34.0)
	if spot != null and spot != _shown_spot: # bring its row into view
		var at := rows.find_custom(func(q): return is_same(q[0], spot))
		if at >= 0:
			_scroll = clampi(_scroll, at - fit_rows + 1, at)
	_shown_spot = spot
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - fit_rows))
	if rows.is_empty():
		text(Vector2(r.position.x + 6, y + 4), "Nothing on board.", DIM)
		text(Vector2(r.position.x + 6, y + 20), "Ride to a", DIM)
		place_badge(Vector2(r.position.x + 6 + width("Ride to a") + 13, y + 27), "warehouse", MapView.POI_COL.warehouse)
		text(Vector2(r.position.x + 32 + width("Ride to a"), y + 20), "on the map", DIM)
		text(Vector2(r.position.x + 6, y + 34), "to pick up parcels.", DIM)
	for n in range(_scroll, mini(rows.size(), _scroll + fit_rows)):
		_row(Rect2(r.position.x + 3, y, r.size.x - 6, 32), rows[n][0], rows[n][1])
		y += 34
	if rows.size() > fit_rows:
		text_right(Vector2(r.end.x - 60, r.position.y + 3), ("wheel %d-%d/%d" if not tall() else "%d-%d/%d") % [_scroll + 1, mini(rows.size(), _scroll + fit_rows), rows.size()], DIM)

func _row(r: Rect2, p: Dictionary, on_bike: bool) -> void:
	var k: Dictionary = GS.KINDS[p.kind]
	var ok := on_bike or GS.can_load(p)
	var mine: bool = on_bike and wid != "" and p.from == wid
	var over := r.has_point(mouse) or is_same(p, spot)
	if over:
		hover = p
	var bg := Color("1f4632") if on_bike else PANEL2
	box(r, bg.lightened(0.08) if over else bg, GREEN if on_bike else LINE)
	if is_same(p, spot):
		draw_rect(r.grow(-1), GOLD, false, 2.0)
	icon_pkg(r.position + Vector2(4, 4), Color(k.col))
	text(r.position + Vector2(17, 1), fit(p.name, r.size.x - 124 if tall() and k.tag == "" else 78), TEXT if ok else DIM)
	text(r.position + Vector2(97, 1), k.tag, Color(k.col))
	text_right(Vector2(r.end.x - 4, r.position.y + 1), GS.cash(p.fee), GOLD if ok else DIM)
	draw_rect(Rect2(r.position + Vector2(4, 19), Vector2(9, 9)), CityData.DISTRICT_COLORS[p.district])
	text(r.position + Vector2(17, 15), fit(p.label, minf(112, r.size.x - 74)), DIM)
	if p.slots > 0: # passengers take the seat, not the box
		text_right(Vector2(r.end.x - 40, r.position.y + 15), "x%d" % p.slots, TEXT if ok else RED)
	text_right(Vector2(r.end.x - 4, r.position.y + 15), GS.clock_text(p.due), GOLD if p.due - GS.minute < p.direct * 1.6 + 15.0 else TEXT)
	if mine:
		hit(r, give_back.bind(p))
	elif not on_bike:
		hit(r, take.bind(p))

func _draw_map(r: Rect2) -> void:
	box(r, INK)
	map.layout(r.grow(-3))
	map.base(self)
	for i in range(plan.size() - 1, -1, -1):
		var c := Color("35e07c") if i == 0 else Color("35e07c").lerp(Color("3a7bd5"), minf(1.0, i / 4.0))
		map.path(self, plan[i].path.points, c)
	if wid != "":
		for p in GS.offers[wid]:
			if not map.shows(p.stop):
				continue
			var c := map.to_map(p.stop).floor()
			draw_circle(c, 6.0, INK)
			draw_circle(c, 4.5, Color(GS.KINDS[p.kind].col))
	if chosen != null:
		hit(r, _choose.bind(null))
	if who != null:
		_draw_trip(who)
	map.sellers(self)
	map.calls(self, game)
	for p in GS.city.pois:
		if not map.shows(p.stop) or not MapView.listed(p):
			continue
		var c := map.to_map(p.stop)
		var a := Rect2(c - Vector2(7, 7), Vector2(14, 14))
		var over := hit(a, func(): GS.toggle_poi(p.id); replan())
		map.poi(self, p, over)
	for i in GS.route.size():
		var s: Dictionary = GS.route[i]
		if not map.shows(GS.stop_pos(s)):
			continue
		var c := map.to_map(GS.stop_pos(s)).floor()
		if s.has("pkg"):
			badge(c, str(i + 1), CityData.DISTRICT_COLORS[GS.parcel(s.pkg).district])
			hit(Rect2(c - Vector2(7, 7), Vector2(14, 14)), func(): GS.move_stop(GS.route.find(s), 0); replan())
	if GS.route.has(GS.MARK):
		map._pin(self, GS.poi("mark").stop, "mark")
	if map.shows(game.player.pos):
		map.player(self, game.player.pos, game.player.heading)
	if spot != null: # last, so that it wins the click from whatever lies under it
		hit(Rect2(map.to_map(spot.stop) - Vector2(8, 8), Vector2(16, 16)).grow(5 if Touch.on() else 0), _dot_click(spot)[2])
	if caller != null:
		var c := map.to_map(caller.spot.stop).floor()
		hit(Rect2(c - Vector2(8, 8), Vector2(16, 16)).grow(5 if Touch.on() else 0), _choose.bind(caller))
	if who == null and hover != null and map.shows(hover.stop):
		var c := map.to_map(hover.stop).floor()
		draw_rect(Rect2(c - Vector2(9, 9), Vector2(19, 19)), GOLD if spot != null else Color.WHITE, false, 2.0 if spot != null else 1.0)
	elif who == null:
		for p in GS.city.pois:
			if MapView.listed(p) and Rect2(map.to_map(p.stop) - Vector2(7, 7), Vector2(14, 14)).has_point(mouse):
				var tip: String = ("Home: " if p.id == GS.home else "To let: " if p.kind == "home" else "") + p.name + (", %s a day" % GS.cash(p.data.rent) if p.kind == "home" and p.data.rent > 0 and not GS.homes.has(p.id) else "") + ("  (click to remove)" if GS.route.has({"poi": p.id}) else "  (click to add stop)")
				tip = fit(Touch.words(tip), r.size.x - 14)
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(width(tip) + 6, 15)), INK)
				text(r.position + Vector2(6, 3), tip, TEXT)
	_asked = Rect2()
	if asking and map.shows(chosen.spot.stop):
		_ask(chosen)
	_draw_notes(Rect2(r.position.x, r.end.y + 2, r.size.x, _notes.size() * 14.0 + 35.0))

## Take the job, or not: two buttons beside the face, on the side that covers least of the ways.
func _ask(w: Fares.Waiting) -> void:
	var mine: bool = game.fares.is_booked(w)
	var words := ["Keep it", "Cancel job"] if mine else ["Take job", "No thanks"]
	var tall := 24.0 if Touch.on() else 16.0
	var s := Vector2(maxf(width(words[0]), width(words[1])) + 18.0, tall * 2.0 + 7.0)
	var c := map.to_map(w.spot.stop).floor()
	var ways: Array = [_trip[1].points, _trip[2].points] + plan.map(func(l): return l.path.points)
	var least := INF
	for off: Vector2 in [Vector2(13, -19), Vector2(-13 - s.x, -19), Vector2(13, 6), Vector2(-13 - s.x, 6), Vector2(13, -6 - s.y), Vector2(-13 - s.x, -6 - s.y), Vector2(-floorf(s.x * 0.5), 13), Vector2(-floorf(s.x * 0.5), -13 - s.y)]:
		var q := Rect2(c + off, s)
		if not map.rect.encloses(q):
			continue
		var hidden := 200.0 if q.grow(6).has_point(map.to_map(w.to.stop)) else 0.0
		for pts in ways:
			for i in range(1, pts.size()):
				var a := map.to_map(pts[i - 1])
				var b := map.to_map(pts[i])
				var n := maxi(1, ceili(a.distance_to(b) / 4.0))
				for k in n:
					hidden += float(q.has_point(a.lerp(b, float(k) / n)))
		if hidden < least:
			least = hidden
			_asked = q
	hit(_asked, func(): pass)
	box(_asked, PANEL, RIDE_COL)
	var yes := Rect2(_asked.position + Vector2(3, 3), Vector2(s.x - 6, tall))
	var no := Rect2(yes.position + Vector2(0, tall + 1), yes.size)
	button(yes, words[0], _choose.bind(null) if mine else _fetch.bind(w))
	button(no, words[1], _fetch.bind(w) if mine else _choose.bind(null), true, Color("a83a30"))

## Where a passenger stands, where they are going, and the way there.
func _draw_trip(w: Fares.Waiting) -> void:
	if _trip.is_empty() or _trip[0] != w:
		var g := GS.graph
		var there := g.explore(game.player_loc(), GS.minute, GS.pace(), GS.live_traffic())
		var ride := g.explore({"edge": w.spot.edge, "s": w.spot.s}, GS.minute, GS.pace(), GS.live_traffic())
		_trip = [w, g.path_to(there, w.spot), g.path_to(ride, w.to)]
	map.path(self, _trip[2].points, INK, 5.0)
	map.path(self, _trip[2].points, RIDE_COL, 3.0)
	for i in 2:
		var p: Vector2 = [w.spot.stop, w.to.stop][i]
		if map.shows(p):
			var c := map.to_map(p).floor()
			if i == 0:
				draw_rect(Rect2(c - Vector2(9, 9), Vector2(19, 19)), GOLD, false, 2.0)
			else: # a flag where they get off
				draw_rect(Rect2(c - Vector2(1, 12), Vector2(3, 14)), INK)
				draw_rect(Rect2(c - Vector2(0, 11), Vector2(1, 12)), Color.WHITE)
				draw_rect(Rect2(c + Vector2(1, -12), Vector2(10, 8)), INK)
				draw_rect(Rect2(c + Vector2(1, -11), Vector2(9, 6)), RIDE_COL)

const RIDE_COL := Color("56c8ff")

## Everything about a passenger job; the buttons are by their face, see _ask.
func _job_card(q: Rect2, w: Fares.Waiting) -> void:
	var mine: bool = game.fares.is_booked(w)
	var s := q.size
	var at := q.position
	hit(q, func(): pass)
	box(q, PANEL, RIDE_COL)
	Glyphs.put(self, "face", at + Vector2(7, 6), 2)
	text(at + Vector2(31, 3), "%s (%s)" % [w.name, Fares.TEMPERS[w.temper].tag], TEXT)
	text_right(Vector2(q.end.x - 7, at.y + 3), GS.cash(w.fee), GOLD)
	text(at + Vector2(31, 17), "waits until " + GS.clock_text(w.until), DIM)
	var ways := [["From", w.spot, _trip[1]], ["To", w.to, _trip[2]]]
	for i in 2:
		var y := at.y + 36 + i * 29
		text(Vector2(at.x + 7, y), ways[i][0], GOLD if i == 0 else RIDE_COL)
		text(Vector2(at.x + 38, y), fit(ways[i][1].label, s.x - 44), TEXT)
		text(Vector2(at.x + 38, y + 13), "%s %s, %d min" % ["%.1f km" % (ways[i][2].dist / 1000.0) if ways[i][2].dist >= 100.0 else "%d m" % (ceili(ways[i][2].dist / 10.0) * 10), "away" if i == 0 else "ride", maxi(1, ceili(ways[i][2].time * GS.MIN_PER_SEC))], DIM)
	if not asking:
		text_mid(Vector2(q.get_center().x, q.end.y - 21), "Taken. Click face to change" if mine else "Click the face to take it", LIME if mine else DIM)

## Weather and events, in a panel of their own below the map: [text, colour].
var _notes: Array = []
var _sky: Array = []                 ## see Weather.blocks
func _take_notes() -> void:
	_notes = []
	var days := Calendar.names(GS.events)
	var soon := Calendar.ahead(GS.day)
	days += ("   " if days != "" and soon != "" else "") + soon
	if days != "":
		_notes.append([days, Color("ff9ec4")])
	var wet_at := GS.weather.flood_from(GS.minute)
	if wet_at >= 0.0:
		_notes.append(["Low streets are flooded" if wet_at <= GS.minute else "Floods likely from " + GS.clock_text(wet_at), Color("8fc7ee")])

func _draw_notes(r: Rect2) -> void:
	box(r)
	var y := r.position.y + 1
	for n in _notes:
		text(Vector2(r.position.x + 6, y), fit(n[0], r.size.x - 12), n[1])
		y += 14
	_sky = GS.weather.blocks(GS.minute, GS.DAWN)
	var strip := Rect2(r.position.x + 4, y, r.size.x - 8, 17)
	var cell := floorf(strip.size.x / maxi(_sky.size(), 5))
	for i in _sky.size(): # the rest of the day, four hours at a time
		var x := strip.position.x + cell * i
		Glyphs.put(self, {"part": "cloudy", "part_night": "cloudy"}.get(_sky[i][2], _sky[i][2]), Vector2(x + 1, y + 2))
		text(Vector2(x + 16, y + 1), "%02dh" % (int(_sky[i][0] / 60.0) % 24), TEXT if i == 0 else DIM)
	y += 17
	if strip.has_point(mouse): # when it changes, to the minute
		var sky: String = game.forecast()
		text(Vector2(r.position.x + 6, y), fit(sky[0].to_upper() + sky.substr(1), r.size.x - 12), TEXT)
		return
	var lx := r.position.x + 6
	for i in 3:
		draw_rect(Rect2(lx, y + 5, 5, 5), MapView.jam_color([0.1, 0.45, 0.8][i]))
		lx += 8 + text(Vector2(lx + 8, y), ["clear", "slow", "jam"][i], DIM) + 6
	if GS.weather.water(GS.minute) > 0.1:
		draw_rect(Rect2(lx, y + 5, 5, 5), MapView.WATER)
		text(Vector2(lx + 8, y), "flood", DIM)

func _draw_route(r: Rect2) -> void:
	box(r)
	_route_rects.clear()
	text(r.position + Vector2(6, 3), "Route", TEXT)
	text_right(Vector2(r.end.x - 6, r.position.y + 3), "drag to sort", DIM)
	var y := r.position.y + 19
	var n := GS.route.size()
	var bottom := r.end.y - 56
	var rh := 28.0
	if n * rh > bottom - y: # squeeze long routes to one line per stop
		rh = maxf(13.0, floorf((bottom - y) / n))
	var fees := 0
	var late := 0
	for i in n:
		var s: Dictionary = GS.route[i]
		var rr := Rect2(r.position.x + 3, y, r.size.x - 6, rh - 1)
		_route_rects.append(rr)
		if y + rh <= bottom + 1:
			var over := rr.has_point(mouse)
			box(rr, PANEL2.lightened(0.15) if drag == i else (PANEL2.lightened(0.06) if over else PANEL2))
			var eta: float = plan[i].eta if i < plan.size() else 0.0
			if s.has("pkg"):
				var p := GS.parcel(s.pkg)
				if over:
					hover = p
				if is_same(p, spot):
					draw_rect(rr, GOLD.darkened(0.55))
					draw_rect(rr, GOLD, false, 1.0)
				draw_rect(Rect2(rr.position + Vector2(2, 2), Vector2(15, rh - 5)), CityData.DISTRICT_COLORS[p.district])
				text_mid(rr.position + Vector2(10, floorf(rh * 0.5) - 8), str(i + 1), INK)
				text(rr.position + Vector2(21, -1 if rh < 20 else 0), fit(p.label, rr.size.x - 70 if rh < 20 else rr.size.x - 24), TEXT)
				if rh >= 20:
					text(rr.position + Vector2(21, 12), GS.clock_text(eta), _due_col(p, eta))
					text(rr.position + Vector2(56, 12), "due " + GS.clock_text(p.due), DIM)
				else:
					text_right(rr.position + Vector2(rr.size.x - 15, -1), GS.clock_text(eta), _due_col(p, eta))
			else:
				var p := GS.poi(s.poi)
				place_badge(rr.position + Vector2(9, floorf(rh * 0.5) - 1), p.kind, MapView.poi_col(p))
				text(rr.position + Vector2(21, -1 if rh < 20 else 0), fit(p.name, rr.size.x - 54 if rh < 20 else rr.size.x - 36), TEXT)
				if rh >= 20:
					text(rr.position + Vector2(21, 12), GS.clock_text(eta), DIM)
				var xr := Rect2(rr.end.x - 13, rr.position.y, 13, rh - 1)
				text(xr.position + Vector2(4, floorf(rh * 0.5) - 8), "x", RED)
				hit(xr, func(): GS.toggle_poi(p.id); replan())
			if drag == i:
				draw_rect(rr, GOLD, false, 1.0)
		if s.has("pkg"):
			var p := GS.parcel(s.pkg)
			fees += p.fee
			if i < plan.size() and plan[i].eta > p.due:
				late += 1
		y += rh
	if drag >= 0:
		draw_rect(Rect2(r.position.x + 3, mouse.y, r.size.x - 6, 1), GOLD)
	if n == 0:
		text(r.position + Vector2(8, 24), "Click parcels to load", DIM)
		text(r.position + Vector2(8, 38), "them, or a shop icon", DIM)
		text(r.position + Vector2(8, 52), "on the map for a stop.", DIM)
	var dist := 0.0
	for p in plan:
		dist += p.dist
	var by := r.end.y - 52
	draw_line(Vector2(r.position.x + 4, by), Vector2(r.end.x - 4, by), LINE)
	text(Vector2(r.position.x + 6, by + 2), "%.1f km" % (dist / 1000.0), TEXT)
	text(Vector2(r.position.x + 54, by + 2), "til " + GS.clock_text(plan[-1].eta) if n > 0 else "", DIM)
	text_right(Vector2(r.end.x - 6, by + 2), GS.cash(fees), GOLD)
	if late > 0:
		text(Vector2(r.position.x + 6, by + 15), "%d late" % late, RED)
	elif n > 0:
		text(Vector2(r.position.x + 6, by + 15), "On time", LIME)
	if n > 0: # what the ride takes out of you
		var toll := GS.effort(dist)
		text_right(Vector2(r.end.x - 6, by + 15), "stamina -%d%%" % roundi(toll * 100.0), RED if toll > GS.energy else DIM)
	button(Rect2(r.position.x + 5, r.end.y - 21, r.size.x - 10, 17), "Ride!  [F]" if wid != "" else "Back  [Tab]", close)
