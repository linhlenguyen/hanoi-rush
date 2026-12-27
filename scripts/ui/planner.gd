class_name Planner extends PixelUI
## The heart of the game: choose parcels, order the stops, watch the ETAs.

signal closed

var game: Node
var wid := ""                 ## warehouse id, or "" when opened on the road
var map := MapView.new()
var closeness := 3.8         ## how far in the map opens: where the wheel last left it
var desk := CompanyScreen.new()     ## the Company tab
var you := YouScreen.new()           ## the You tab
var plan := []                ## GS.simulate result
const HIGHLIGHT := Color("ffe11f")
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
var _route_card := Rect2()          ## where the passenger's details are
var _shown := 0                      ## jobs in view in the cargo panel
var _scroll := 0
var _pan := false

const LEFT := 208.0
const RIGHT := 160.0

func _ready() -> void:
	desk.planner = self
	add_child(desk)
	desk.hide()
	you.planner = self
	add_child(you)
	you.hide()

## How tall the bar at the top is. An upright screen has the title on a line of its own.
static func bar_height(ui: PixelUI) -> float:
	return 54.0 if ui.tall() else 31.0

## The three tabs, the title in the middle and your purse, on whichever of them is showing.
func header(ui: PixelUI, tab: int, title: String) -> void:
	ui.app_bar(bar_height(ui))
	var up := ui.tall()
	var x := 5.0
	for i in 3:
		var name: String = ["Route", "Company", "You"][i]
		var q := Rect2(x, 31 if up else 5, 14 + width(name), bar_height(ui) - (31 if up else 5))
		var over := ui.hit(q, show_tab.bind(i))
		ui.labels[name] = q
		ui.rbox(q, PANEL if i == tab else APP.darkened(0.3 if over else 0.5), 4, Color.TRANSPARENT, 1, 1)
		ui.text(q.position + Vector2(7, floorf(q.size.y * 0.5) - 7), name, GOLD if i == tab else Color("bfeccf"))
		x += q.size.x + 3
	var y := 36.0 if up else 9.0
	var purse := GS.cash(GS.money)
	var when := "Day %d  %s" % [GS.day, GS.clock_text(GS.minute)]
	ui.text_right(Vector2(size.x - 8, y), purse, GOLD)
	Glyphs.put(ui, "coin", Vector2(size.x - 21 - width(purse), y + 3))
	ui.text_right(Vector2(size.x - 30 - width(purse), y), when, TEXT)
	var end := size.x - 47 - width(purse) - width(when)
	Glyphs.put(ui, Glyphs.sky(GS.weather.kind(GS.minute), GS.minute), Vector2(end, y + 1))
	var middle := floorf(size.x * 0.5)
	var room := size.x - 12.0 if up else (minf(middle - x, end - middle) - 6.0) * 2.0
	var big := width(title, 32) <= room
	ui.text_mid(Vector2(middle, 0 if big else (8 if up else 9)), title if big else fit(title, room), Color.WHITE, 32 if big else 16)

func show_tab(i: int) -> void:
	desk.hide()
	you.hide()
	if i == 1:
		desk.open()
	elif i == 2:
		you.open()
	else:
		replan()

func open(id: String) -> void:
	desk.hide()
	you.hide()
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

## Beside the map, or upright: below it, side by side and equally wide.
func _left_rect() -> Rect2:
	var top := bar_height(self) + 3.0
	if tall():
		return Rect2(6, size.y - _panels(), floorf((size.x - 16) * 0.5), _panels() - 6)
	return Rect2(6, top, LEFT, size.y - top - 6)

func _right_rect() -> Rect2:
	if tall():
		var l := _left_rect()
		return Rect2(size.x - 6 - l.size.x, l.position.y, l.size.x, l.size.y)
	var top := bar_height(self) + 3.0
	return Rect2(size.x - RIGHT - 6, top, RIGHT, size.y - top - 6)

## Upright, the panels grow with the number of jobs, as long as the map keeps its half.
func _panels() -> float:
	return floorf(clampf(_jobs().size() * ROW + 42.0, minf(280.0, size.y * 0.5), size.y * 0.52))

func _map_rect() -> Rect2:
	var top := bar_height(self) + 3.0
	var foot := 43.0 + _notes.size() * 14.0
	if tall():
		return Rect2(6, top, size.x - 12, size.y - _panels() - top - foot)
	return Rect2(LEFT + 12, top, size.x - LEFT - RIGHT - 24, size.y - top - foot)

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
	var title: String = GS.poi(wid).name if wid != "" else "Route planner"
	header(self, 0, title)
	_draw_left(_left_rect())
	_draw_map(_map_rect())
	_draw_route(_right_rect())

const ROW := 34.0                  ## a job in the list, and the least it is squeezed to
const ROW_LEAST := 17.0

## What the cargo panel lists: [parcel, whether it is on the bike].
func _jobs() -> Array:
	var rows := []
	if wid != "":
		for p in GS.offers[wid]:
			rows.append([p, false])
		rows.sort_custom(func(a, b): return a[0].due < b[0].due)
	for p in GS.cargo:
		rows.append([p, true])
	return rows

## Writes over as many lines as it takes.
func _lines(p: Vector2, s: String, wide: float, col: Color) -> void:
	var line := ""
	for w in s.split(" "):
		if line != "" and width(line + " " + w) > wide:
			text(p, line, col)
			p.y += 14
			line = w
		else:
			line = w if line == "" else line + " " + w
	text(p, line, col)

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
	var rows := _jobs()
	var room := r.end.y - y - 3
	var rh := clampf(floorf(room / maxi(1, rows.size())), ROW_LEAST, ROW) # all of them, on one line each if need be
	var fit_rows := int(room / rh)
	_shown = mini(rows.size(), fit_rows)
	if spot != null and spot != _shown_spot: # bring its row into view
		var at := rows.find_custom(func(q): return is_same(q[0], spot))
		if at >= 0:
			_scroll = clampi(_scroll, at - fit_rows + 1, at)
	_shown_spot = spot
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - fit_rows))
	if rows.is_empty():
		_lines(Vector2(r.position.x + 6, y + 4), "Warehouses open again at 06:00. Pick up passengers on the street" if GS.minute >= GS.LAST else "Pick up parcels at the warehouse or passengers on the street", r.size.x - 12, DIM)
	for n in range(_scroll, mini(rows.size(), _scroll + fit_rows)):
		_row(Rect2(r.position.x + 3, y, r.size.x - 6, rh - (2 if rh > 20 else 1)), rows[n][0], rows[n][1])
		y += rh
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
	if mine:
		hit(r, give_back.bind(p))
	elif not on_bike:
		hit(r, take.bind(p))
	var fee := GS.cash(p.fee)
	var due := GS.clock_text(p.due)
	var due_col := GOLD if p.due - GS.minute < p.direct * 1.6 + 15.0 else TEXT
	if r.size.y < 28.0: # one line: where to, what it pays and by when
		var at := r.position + Vector2(0, floorf(r.size.y * 0.5) - 8)
		icon_pkg(at + Vector2(3, 4), Color(k.col))
		text_right(Vector2(r.end.x - 4, at.y), due, due_col)
		var x := r.end.x - 10 - width(due)
		text_right(Vector2(x, at.y), fee, GOLD if ok else DIM)
		x -= width(fee) + 6
		if p.slots > 1:
			text_right(Vector2(x, at.y), "x%d" % p.slots, TEXT if ok else RED)
			x -= width("x%d" % p.slots) + 5
		text(at + Vector2(15, 0), fit(p.label, x - at.x - 15), TEXT if ok else DIM)
		return
	icon_pkg(r.position + Vector2(4, 4), Color(k.col))
	text(r.position + Vector2(17, 1), fit(p.name, r.size.x - 34 - width(fee) if k.tag == "" else 78), TEXT if ok else DIM)
	text(r.position + Vector2(97, 1), fit(k.tag, r.size.x - 102 - width(fee)) if k.tag != "" else "", Color(k.col))
	text_right(Vector2(r.end.x - 4, r.position.y + 1), fee, GOLD if ok else DIM)
	draw_rect(Rect2(r.position + Vector2(4, 19), Vector2(9, 9)), CityData.DISTRICT_COLORS[p.district])
	text(r.position + Vector2(17, 15), fit(p.label, minf(112, r.size.x - 74)), DIM)
	if p.slots > 0: # passengers take the seat, not the box
		text_right(Vector2(r.end.x - 40, r.position.y + 15), "x%d" % p.slots, TEXT if ok else RED)
	text_right(Vector2(r.end.x - 4, r.position.y + 15), due, due_col)

func _draw_map(r: Rect2) -> void:
	box(r, INK)
	map.layout(r.grow(-3))
	map.base(self)
	for i in range(plan.size() - 1, -1, -1):
		var c := Color("35e07c") if i == 0 else Color("35e07c").lerp(Color("3a7bd5"), minf(1.0, i / 4.0))
		map.path(self, plan[i].path.points, c)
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
	if wid != "": # where everything on offer here has to go, framed in yellow over all else
		for p in GS.offers[wid]:
			if map.shows(p.stop):
				var c := map.to_map(p.stop).floor()
				_highlight(c, 7.0)
				draw_rect(Rect2(c - Vector2(7, 7), Vector2(15, 15)), INK)
				icon_pkg(c - Vector2(6, 6), Color(GS.KINDS[p.kind].col), 13)
	for i in GS.route.size():
		var s: Dictionary = GS.route[i]
		if not map.shows(GS.stop_pos(s)):
			continue
		var c := map.to_map(GS.stop_pos(s)).floor()
		if s.has("pkg"):
			if wid != "":
				_highlight(c, 6.0)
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
		draw_rect(Rect2(c - Vector2(11, 11), Vector2(23, 23)), Color.WHITE, false, 2.0)
	elif who == null:
		for p in GS.city.pois:
			if MapView.listed(p) and Rect2(map.to_map(p.stop) - Vector2(7, 7), Vector2(14, 14)).has_point(mouse):
				var tip: String = ("Home: " if p.id == GS.home else {"home": "To let: ", "gym": "Training: ", "gear": "Gear: ", "bank": "Bank: "}.get(p.kind, "")) + p.name + (", %s a day" % GS.cash(p.data.rent) if p.kind == "home" and p.data.rent > 0 and not GS.homes.has(p.id) else "") + (", closed until 06:00" if p.kind == "warehouse" and not GS.depot_open(p.id) else "") + ("  (click to remove)" if GS.route.has({"poi": p.id}) else "  (click to add stop)")
				tip = fit(Touch.words(tip), r.size.x - 14)
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(width(tip) + 6, 15)), INK)
				text(r.position + Vector2(6, 3), tip, TEXT)
	_asked = Rect2()
	if asking and map.shows(chosen.spot.stop):
		_ask(chosen)
	_draw_notes(Rect2(r.position.x, r.end.y + 2, r.size.x, _notes.size() * 14.0 + 35.0))

## A yellow frame with a soft glow round a parcel's address, `half` the size of what is in it.
func _highlight(c: Vector2, half: float) -> void:
	for g in [[5.0, 0.22], [3.5, 0.4], [2.0, 1.0]]:
		var o: Vector2 = Vector2.ONE * (half + g[0])
		draw_rect(Rect2(c - o, o * 2.0 + Vector2.ONE), Color(HIGHLIGHT, g[1]))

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
		_trip = [w, g.path_to(there, w.spot), game.fares.way(w)]
	map.path(self, _trip[2].points, INK, 5.0)
	map.path(self, _trip[2].points, RIDE_COL, 3.0)
	var spots: Array = [w.spot] + game.fares.stops(w)
	for i in spots.size():
		var p: Vector2 = spots[i].stop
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

func _card_tall() -> float:
	return 98.0 + (14.0 if who.trip != "" else 0.0) + (14.0 if width(_ends(who)) > _right_rect().size.x - 20.0 else 0.0)

func _ends(w: Fares.Waiting) -> String:
	return ", ".join(game.fares.stops(w).map(func(a): return a.label))

## Everything about a passenger job, in the route panel; the buttons are by their face, see _ask.
func _job_card(q: Rect2, w: Fares.Waiting) -> void:
	var mine: bool = game.fares.is_booked(w)
	var at := q.position
	hit(q, func(): pass)
	box(q, PANEL2, RIDE_COL)
	Glyphs.put(self, "face", at + Vector2(6, 7), 2)
	text(at + Vector2(29, 3), fit("%s (%s)" % [w.name, Fares.TEMPERS[w.temper].tag], q.size.x - 34), TEXT)
	text(at + Vector2(29, 17), "taken" if mine else "until " + GS.clock_text(w.until), LIME if mine else DIM)
	text_right(Vector2(q.end.x - 6, at.y + 17), GS.cash(w.fee), GOLD)
	var y := at.y + 35
	if w.trip != "":
		Glyphs.put(self, Fares.TRIPS[w.trip].icon, Vector2(at.x + 10, y + 1))
		text(Vector2(at.x + 29, y - 3), Fares.TRIPS[w.trip].name, GOLD)
		y += 14
	var ways := [["From", w.spot.label, _trip[1]], ["To", _ends(w), _trip[2]]]
	for i in 2:
		var l: Dictionary = ways[i][2]
		text(Vector2(at.x + 6, y), ways[i][0], GOLD if i == 0 else RIDE_COL)
		text_right(Vector2(q.end.x - 6, y), "%s, %d min" % ["%.1f km" % (l.dist / 1000.0) if l.dist >= 100.0 else "%d m" % (ceili(l.dist / 10.0) * 10), maxi(1, ceili(l.time * GS.MIN_PER_SEC))], DIM)
		if i == 0:
			text(Vector2(at.x + 6, y + 13), fit(ways[i][1], q.size.x - 12), TEXT)
		else: # a tour has several stops
			_lines(Vector2(at.x + 6, y + 13), ways[i][1], q.size.x - 12, TEXT)
		y += 30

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
	var y := r.position.y + 19
	var n := GS.route.size()
	var bottom := r.end.y - 56
	if who != null:
		bottom -= _card_tall() + 2
		_route_card = Rect2(r.position.x + 3, bottom + 2, r.size.x - 6, _card_tall())
		_job_card(_route_card, who)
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
