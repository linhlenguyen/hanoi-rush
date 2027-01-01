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
var who: Fares.Waiting = null      ## the one of those two on show
var _trip := []                     ## [who, way to them, their ride]
var _shown_spot = null
var loaded := 0
var drag := -1
var _route_rects: Array = []
var stuck := false                  ## the pointer is on whoever is stuck at the roadside
var needy := false                  ## their job is on show
var _stuck_off := false             ## it was just dropped, with the pointer still on them
var _let_go: Fares.Waiting = null  ## whose job was just dropped, with the pointer still on their face
var aim = null                       ## the stop that was tapped in the route, pointed out on the map
var _glide: Tween = null
var _route_card := Rect2()          ## where the passenger's details are
var _shown := 0                      ## jobs in view in the cargo panel
var _scroll := 0
var _pan := false

const LEFT := RIGHT
const RIGHT := 160.0
const LIST := 240.0                  ## the one list at a warehouse: what you take in order, then the rest
var _grabbed := Vector2.INF          ## where the mouse took hold of a stop
var _rolling := false                ## a finger is moving the list, not a stop
var _edge_ms := 0                    ## when a dragged stop last moved the list on
var _ys := {}                        ## where each row of the list is on its way from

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
	_let_go = null
	stuck = false
	_stuck_off = false
	map.max_zoom = CLOSEST
	aim = null
	_halt()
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
	if wid != "":
		return Rect2(6, size.y - _panels(), size.x - 12, _panels() - 6) if tall() else Rect2(6, top, LIST, size.y - top - 6)
	if tall():
		return Rect2(6, size.y - _panels(), floorf((size.x - 16) * 0.5), _panels() - 6)
	return Rect2(6, top, LEFT, size.y - top - 6)

func _right_rect() -> Rect2:
	if wid != "":
		return _left_rect()
	if tall():
		var l := _left_rect()
		return Rect2(size.x - 6 - l.size.x, l.position.y, l.size.x, l.size.y)
	var top := bar_height(self) + 3.0
	return Rect2(size.x - RIGHT - 6, top, RIGHT, size.y - top - 6)

## Upright, the panels grow with the number of jobs, as long as the map keeps its half.
func _panels() -> float:
	return floorf(clampf(_jobs().size() * ROW + (92.0 if wid != "" else 42.0), minf(280.0, size.y * 0.5), size.y * 0.52))

func _map_rect() -> Rect2:
	var top := bar_height(self) + 3.0
	var foot := 43.0 + _notes.size() * 14.0
	if tall():
		return Rect2(6, top, size.x - 12, size.y - _panels() - top - foot)
	if wid != "":
		return Rect2(LIST + 12, top, size.x - LIST - 18, size.y - top - foot)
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
		_halt()
		map.focus -= by / map.scale
	elif drag >= 0:
		_past_the_edge(p)
	elif wid != "" and not _rolling and _grab(_landed) >= 0:
		drag = _grab(_landed)
	elif _left_rect().has_point(_landed):
		_rolling = true
		_roll -= by.y
		if absf(_roll) > 20.0:
			_scroll = maxi(0, _scroll + int(signf(_roll)))
			_roll = 0.0
	else:
		drag = _grab(_landed)

## Which stop of the route is under this point. When stops fill the whole list a finger has to
## take one by its number, and moves the list anywhere else.
func _grab(p: Vector2) -> int:
	var i := _route_rects.find_custom(func(r): return r.has_point(p))
	if i < 0 or wid == "":
		return i
	if not _rows_rect.has_point(p) or Touch.on() and _shown < _jobs().size() and _route_rects.size() - _scroll >= _shown and p.x > _rows_rect.position.x + 34.0:
		return -1
	return i

## Holding a stop at either end of a long list moves the list on.
func _past_the_edge(p: Vector2) -> void:
	if wid == "" or Time.get_ticks_msec() - _edge_ms < 120:
		return
	var by := -1 if p.y < _rows_rect.position.y + 6.0 else 1 if p.y > _rows_rect.end.y - 6.0 else 0
	if by != 0:
		_edge_ms = Time.get_ticks_msec()
		_scroll = clampi(_scroll + by, 0, maxi(0, _jobs().size() - _shown))
		queue_redraw()

func _lifted(p: Vector2) -> void:
	_roll = 0.0
	_rolling = false
	_grabbed = Vector2.INF
	if drag >= 0:
		drop(p)

func _pinched(p: Vector2, ratio: float) -> void:
	if _map_rect().has_point(p):
		_halt()
		map.zoom_at(p, ratio)
		closeness = map.zoom
		queue_redraw()

## The wheel, or two fingers on a trackpad, over the map; also on a computer that is played by touch.
func _zoomed(e: InputEvent) -> bool:
	var by := 1.0
	if e is InputEventMagnifyGesture:
		by = e.factor
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		by = 1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8
	if by == 1.0 or not _map_rect().has_point(e.position):
		return false
	_pinched(e.position, by)
	accept_event()
	return true

func _gui_input(e: InputEvent) -> void:
	if _zoomed(e):
		return
	if Touch.on():
		_finger(e)
		return
	if e is InputEventMouseMotion and _pan:
		_halt()
		map.focus -= e.relative / map.scale
		queue_redraw()
	if e is InputEventMouseMotion and drag >= 0:
		if e.position.distance_to(_grabbed) > 5.0:
			_grabbed = Vector2.INF
		_past_the_edge(e.position)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			_pan = e.pressed and _map_rect().has_point(e.position)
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
					drag = _grab(e.position)
					_grabbed = e.position
					mouse = e.position
			elif drag >= 0:
				drop(e.position)
			return
	super(e)

## The place in the route at this height.
func _slot(y: float) -> int:
	for i in _route_rects.size():
		if y < _route_rects[i].end.y:
			return i
	return _route_rects.size() - 1

## A click on a stop in a warehouse's list: its parcel goes back on the shelf, anything else is shown on the map.
func _tapped(s: Dictionary) -> void:
	var p := GS.parcel(s.pkg) if s.has("pkg") else {}
	if not p.is_empty() and p.from == wid and p.kind != "fare":
		give_back(p)
	else:
		Sfx.play("click")
		point_out(s)

func drop(p: Vector2) -> void:
	var to := _slot(p.y)
	if wid != "" and to == drag:
		if _grabbed.is_finite(): # it never left its place, so it was a click
			_tapped(GS.route[drag])
	elif to != drag:
		GS.move_stop(drag, to)
		Sfx.play("load", -6.0)
		replan()
	elif _route_rects[drag].has_point(p):
		point_out(GS.route[drag])
	drag = -1
	queue_redraw()

## A tap on a stop in the route slides the map there and marks it.
func point_out(s: Dictionary) -> void:
	aim = s
	_halt()
	map.layout(_map_rect().grow(-3))
	var from := map.focus
	map.focus = GS.stop_pos(s)
	map.layout(map.rect) # as near to it as the edge of the map allows
	var to := map.focus
	map.focus = from
	_glide = create_tween()
	_glide.tween_method(func(q: Vector2): map.focus = q; queue_redraw(), from, to, 0.3).set_trans(Tween.TRANS_SINE)

func _halt() -> void:
	if _glide != null:
		_glide.kill()
		_glide = null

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
	caller = null
	stuck = false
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
	for w in game.fares.on_offer() if wid == "" else []:
		var d := map.to_map(w.spot.stop).distance_to(m) * 0.6 # they are bigger than a dot
		if d < least and map.shows(w.spot.stop):
			least = d
			best = null
			caller = w
	if wid == "" and game.errand.on_offer() and map.shows(game.errand.job.spot.stop):
		var d := map.to_map(game.errand.job.spot.stop).distance_to(m)
		if d < least:
			least = d
			best = null
			caller = null
			stuck = true
	for p in GS.city.pois: # a shop icon in front
		if (best != null or caller != null or stuck) and MapView.listed(p) and _on_map(p) and map.shows(p.stop) and map.to_map(p.stop).distance_to(m) * (0.6 if p.kind == "warehouse" else 1.0) < least:
			best = null
			caller = null
			stuck = false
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

## A click anywhere else on the map puts the job card away.
func _choose(w: Fares.Waiting) -> void:
	chosen = w
	Sfx.play("click")
	queue_redraw()

## A click on a face takes the job, another drops it, as the cross in the route panel does.
func _fetch(w: Fares.Waiting) -> void:
	game.fares.ask(w)
	chosen = w if game.fares.is_booked(w) else null
	_let_go = null if chosen != null else w # its details and its route go too, until the pointer comes back
	replan()

## The same for whoever is stuck at the roadside.
func _help() -> void:
	game.errand.ask()
	_stuck_off = not game.errand.booked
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
	if caller != _let_go:
		_let_go = null
	who = null if wid != "" else caller if caller != null and caller != _let_go else chosen
	if not stuck:
		_stuck_off = false
	needy = who == null and game.errand.on_offer() and (game.errand.booked or stuck and not _stuck_off)
	var title: String = GS.poi(wid).name if wid != "" else "Route planner"
	header(self, 0, title)
	if wid != "":
		_draw_list(_left_rect())
		_draw_map(_map_rect())
		return
	_draw_left(_left_rect())
	_draw_map(_map_rect())
	_draw_route(_right_rect())

const CLOSEST := 14.0              ## how far the map zooms in: a couple of streets
const ROW := 34.0                  ## a job in the list, and the least it is squeezed to
const ROW_LEAST := 17.0

## What the list shows: [parcel, whether it is on the bike, its place in the route]. At a warehouse
## the route comes first, in order and with any other stop in it (without a parcel), then the shelf.
func _jobs() -> Array:
	var rows := []
	if wid != "":
		for i in GS.route.size():
			rows.append([GS.parcel(GS.route[i].pkg) if GS.route[i].has("pkg") else null, true, i])
		var shelf: Array = GS.offers[wid].duplicate()
		shelf.sort_custom(func(a, b): return a.due < b.due)
		for p in shelf:
			rows.append([p, false, -1])
		return rows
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

## How full the bike is, at the top of a panel. Returns where the rows start.
func _cargo_head(r: Rect2) -> float:
	var cap := GS.capacity()
	var used := GS.used()
	text(r.position + Vector2(6, 3), "Cargo %d/%d" % [used, cap], TEXT)
	text_right(Vector2(r.end.x - 6, r.position.y + 3), ("%d kg") % roundi(GS.load_kg()), Color("f0a848") if maxf(GS.top_heavy(), GS.bulk()) > 0.15 else DIM)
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
	if wid != "" and GS.has_rider():
		text(Vector2(r.position.x + 6, y - 2), fit("Not with a passenger", r.size.x - 12), GOLD)
		y += 15
	return y

var _rows_rect := Rect2()            ## where the rows of a warehouse's list are

## At a warehouse: one list. What you pick moves up into the route, in the order you pick it, and is
## dragged into another order there; what you put back closes the gap.
func _draw_list(r: Rect2) -> void:
	box(r)
	var y := _cargo_head(r)
	_route_rects.clear()
	var rows := _jobs()
	var room := r.end.y - 56 - y
	var rh := clampf(floorf(room / maxi(1, rows.size())), ROW_LEAST, ROW)
	var fits := int(room / rh)
	_shown = mini(rows.size(), fits)
	_rows_rect = Rect2(r.position.x + 3, y, r.size.x - 6, _shown * rh)
	if spot != null and spot != _shown_spot: # bring its row into view
		var at := rows.find_custom(func(q): return q[0] != null and is_same(q[0], spot))
		if at >= 0:
			_scroll = clampi(_scroll, at - fits + 1, at)
	_shown_spot = spot
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - fits))
	if rows.is_empty():
		_lines(Vector2(r.position.x + 6, y + 4), "Warehouses open again at 06:00" if GS.minute >= GS.LAST else "No parcels left here", r.size.x - 12, DIM)
	var tall_row := rh - (2 if rh > 20 else 1)
	for i in GS.route.size():
		_route_rects.append(Rect2(_rows_rect.position.x, y + (i - _scroll) * rh, _rows_rect.size.x, tall_row))
	var to := _slot(mouse.y) if drag >= 0 else -1
	var seen := {}
	var still := true
	var now := Time.get_ticks_msec()
	for n in rows.size():
		var at: int = n
		if drag >= 0 and n < GS.route.size() and n != drag: # the others make room for the one in your hand
			at -= int(n > drag)
			at += int(at >= to)
		var key: String = "p%d" % rows[n][0].id if rows[n][0] != null else "s%s" % GS.route[n].poi
		if seen.has(key):
			key += "_%d" % n
		var goal := at * rh
		var old: Array = _ys.get(key, [goal, goal, 0]) # [from, to, when it set off]
		var k := clampf((now - old[2]) / 130.0, 0.0, 1.0)
		var here := lerpf(old[0], old[1], k * (2.0 - k))
		if old[1] != goal:
			old = [here, goal, now]
			k = 0.0
		seen[key] = old
		if k < 1.0 and here != goal:
			still = false
		if n == drag or at < _scroll or at >= _scroll + _shown:
			continue
		var q := Rect2(_rows_rect.position.x, clampf(y + here - _scroll * rh, y, _rows_rect.end.y - rh), _rows_rect.size.x, tall_row)
		var place := Rect2(q.position.x, y + (at - _scroll) * rh, q.size.x, tall_row) # where a click finds it
		if rows[n][2] >= 0:
			_stop_row(_whole(q), place, n, rows[n][0])
		else:
			_row(_whole(q), rows[n][0], false, place)
	_ys = seen
	if drag >= 0 and drag < rows.size():
		var q := Rect2(_rows_rect.position.x + 2, clampf(mouse.y - rh * 0.5, y, _rows_rect.end.y - rh), _rows_rect.size.x, tall_row)
		_stop_row(_whole(q), Rect2(), drag, rows[drag][0])
		draw_rect(_whole(q), GOLD, false, 1.0)
	if rows.size() > _shown:
		text_right(Vector2(r.end.x - 50, r.position.y + 3), "%d-%d/%d" % [_scroll + 1, _scroll + _shown, rows.size()], DIM)
	_draw_foot(r)
	if not still:
		queue_redraw.call_deferred()

func _whole(q: Rect2) -> Rect2:
	return Rect2(q.position.round(), q.size)

## Three short bars: this can be dragged.
func _grip(p: Vector2) -> void:
	for i in 3:
		draw_rect(Rect2(p + Vector2(0, i * 3), Vector2(7, 1)), DIM)

## A stop of the route in a warehouse's list, with its number. `place` is where it can be clicked.
func _stop_row(r: Rect2, place: Rect2, i: int, parcel) -> void:
	var s: Dictionary = GS.route[i]
	var over := drag < 0 and place.has_point(mouse) or parcel != null and is_same(parcel, spot)
	var bg := Color("1f4632")
	box(r, bg.lightened(0.08) if over or drag == i else bg, GREEN)
	if Touch.on() and place.has_area():
		hit(place, _tapped.bind(s))
	var eta: float = plan[i].eta if i < plan.size() else 0.0
	var thin := r.size.y < 28.0
	var half := floorf(r.size.y * 0.5)
	var right := r.end.x - 4
	_grip(Vector2(right - 7, r.position.y + half - 4))
	right -= 13
	var x := r.position.x + 24
	if parcel == null or parcel.is_empty():
		var q := GS.poi(s.poi)
		place_badge(r.position + Vector2(11, half), q.kind, MapView.poi_col(q), q.get("face", ""))
		var c := Rect2(right - 13, r.position.y + half - 8, 15, 16)
		text(c.position + Vector2(5, 0), "x", RED)
		if place.has_area():
			hit(Rect2(c.position.x, place.position.y, c.size.x, place.size.y), func(): GS.toggle_poi(q.id); replan())
		right -= 17
		var when := GS.clock_text(eta)
		if thin:
			text_right(Vector2(right, r.position.y + half - 8), when, DIM)
			right -= width(when) + 5
		else:
			text(Vector2(x, r.position.y + 15), when, DIM)
		text(Vector2(x, r.position.y + (half - 8 if thin else 1)), fit(q.name, right - x), TEXT)
		return
	var p: Dictionary = parcel
	if over:
		hover = p
	if is_same(p, spot):
		draw_rect(r.grow(-1), GOLD, false, 2.0)
	draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(17, r.size.y - 6)), CityData.DISTRICT_COLORS[p.district])
	text_mid(r.position + Vector2(12, half - 8), str(i + 1), INK)
	var k: Dictionary = GS.KINDS[p.kind]
	var fee := GS.cash(p.fee)
	var size_text := "x%d" % p.slots if p.slots > 0 else ""
	var when := GS.clock_text(eta)
	if thin: # where to, its size, what it pays and when you get there
		var y := r.position.y + half - 8
		text_right(Vector2(right, y), when, _due_col(p, eta))
		right -= width(when) + 6
		text_right(Vector2(right, y), fee, GOLD)
		right -= width(fee) + 6
		text_right(Vector2(right, y), size_text, TEXT)
		right -= width(size_text) + 5
		if GS.breaks(p):
			Glyphs.put(self, "fragile", Vector2(x, y + 4))
			x += 12
		text(Vector2(x, y), fit(p.label, right - x), TEXT)
		return
	text_right(Vector2(right, r.position.y + 1), fee, GOLD)
	var room := right - width(fee) - 6
	text_right(Vector2(room, r.position.y + 1), size_text, TEXT)
	room -= width(size_text) + 5
	if GS.breaks(p):
		Glyphs.put(self, "fragile", Vector2(x, r.position.y + 5))
		text(Vector2(x + 13, r.position.y + 1), fit(p.name, room - x - 13), Color(k.col))
	else:
		text(Vector2(x, r.position.y + 1), fit(p.name, room - x), Color(k.col))
	var due := "due " + GS.clock_text(p.due)
	var y := r.position.y + 15
	text_right(Vector2(right, y), due, DIM)
	right -= width(due) + 6
	text_right(Vector2(right, y), when, _due_col(p, eta))
	right -= width(when) + 6
	text(Vector2(x, y), fit(p.label, right - x), DIM)

func _draw_left(r: Rect2) -> void:
	box(r)
	var y := _cargo_head(r)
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

func _row(r: Rect2, p: Dictionary, on_bike: bool, place := r) -> void:
	var k: Dictionary = GS.KINDS[p.kind]
	var ok := on_bike or GS.can_load(p)
	var over := place.has_point(mouse) and drag < 0 or is_same(p, spot)
	if over:
		hover = p
	var bg := Color("1f4632") if on_bike else PANEL2
	box(r, bg.lightened(0.08) if over else bg, GREEN if on_bike else LINE)
	if is_same(p, spot):
		draw_rect(r.grow(-1), GOLD, false, 2.0)
	if not on_bike:
		hit(place, take.bind(p))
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
		if p.slots > 0:
			text_right(Vector2(x, at.y), "x%d" % p.slots, TEXT if ok else RED)
			x -= width("x%d" % p.slots) + 5
		if GS.breaks(p):
			Glyphs.put(self, "fragile", at + Vector2(15, 4))
			at.x += 12
		text(at + Vector2(15, 0), fit(p.label, x - at.x - 15), TEXT if ok else DIM)
		return
	icon_pkg(r.position + Vector2(4, 4), Color(k.col))
	var name_room := r.size.x - 26 - width(fee)
	if GS.breaks(p): # a glass before its name, and the word where there is room
		var x := r.position.x + 17
		Glyphs.put(self, "fragile", Vector2(x, r.position.y + 5))
		text(Vector2(x + 13, r.position.y + 1), fit(p.name, name_room - 13), Color(k.col) if ok else DIM)
		if width(p.name) + 19 + width("Fragile") <= name_room:
			text(Vector2(x + 19 + width(p.name), r.position.y + 1), "Fragile", RED)
	else:
		text(r.position + Vector2(17, 1), fit(p.name, name_room), Color(k.col) if ok else DIM) # the colour tells its kind
	text_right(Vector2(r.end.x - 4, r.position.y + 1), fee, GOLD if ok else DIM)
	draw_rect(Rect2(r.position + Vector2(4, 19), Vector2(9, 9)), CityData.DISTRICT_COLORS[p.district])
	text(r.position + Vector2(17, 15), fit(p.label, r.size.x - 27 - width(due) - (width("x%d" % p.slots) + 5 if p.slots > 0 else 0.0)), DIM)
	if p.slots > 0:
		text_right(Vector2(r.end.x - 9 - width(due), r.position.y + 15), "x%d" % p.slots, TEXT if ok else RED)
	text_right(Vector2(r.end.x - 4, r.position.y + 15), due, due_col)

## A warehouse's map shows its parcels, the other warehouses and the places you are going to anyway.
func _on_map(p: Dictionary) -> bool:
	return wid == "" or p.kind == "warehouse" or GS.route.has({"poi": p.id})

## What a place takes up on the map.
func _sign(p: Dictionary) -> Rect2:
	var half := MapView.BIG if p.kind == "warehouse" else 7.0
	return Rect2(map.to_map(p.stop) - Vector2(half, half), Vector2(half, half) * 2.0)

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
	elif wid == "" and needy and not game.errand.booked:
		_draw_errand()
	if wid == "": # at a warehouse it is all about where the parcels go
		map.sellers(self)
		map.shrines(self)
		map.stuck(self, game)
	for p in GS.shrines if wid == "" else []:
		if map.shows(p.stop):
			var at := Rect2(map.to_map(p.stop) - Vector2(7, 7), Vector2(14, 14)).grow(3 if Touch.on() else 0)
			if hit(at, func(): GS.toggle_poi(p.id); replan()):
				draw_rect(at.grow(-1), Color.WHITE, false, 1.0)
	for depots in [false, true]: # warehouses are bigger, and over the rest
		for p in GS.city.pois:
			if not map.shows(p.stop) or not MapView.listed(p) or (p.kind == "warehouse") != depots or not _on_map(p):
				continue
			var a := _sign(p)
			var over := hit(a, func(): GS.toggle_poi(p.id); replan())
			map.poi(self, p, over, false, true)
	if wid == "":
		map.calls(self, game)
		map.news(self)
	if wid != "": # where everything on offer here has to go, framed in yellow over all else
		for p in GS.offers[wid]:
			if map.shows(p.stop):
				var c := map.to_map(p.stop).floor()
				_highlight(c, 6.0)
				draw_rect(Rect2(c - Vector2(6, 6), Vector2(13, 13)), INK)
				icon_pkg(c - Vector2(5, 5), Color(GS.KINDS[p.kind].col), 11)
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
	if who != null:
		_draw_flags(who)
	if aim != null and not GS.route.has(aim):
		aim = null
	if aim != null and map.shows(GS.stop_pos(aim)): # corners round it and an arrow from above
		var c := map.to_map(GS.stop_pos(aim)).floor()
		for q in [[4.0, INK], [2.0, HIGHLIGHT]]:
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var o := c + Vector2(sx, sy) * 13.0
					var fat: float = q[0]
					draw_rect(Rect2(o - Vector2(4 + sx * 4, 0) - Vector2.ONE * fat * 0.5, Vector2(8, 0) + Vector2.ONE * fat), q[1])
					draw_rect(Rect2(o - Vector2(0, 4 + sy * 4) - Vector2.ONE * fat * 0.5, Vector2(0, 8) + Vector2.ONE * fat), q[1])
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -30), c + Vector2(9, -30), c + Vector2(0, -16)]), INK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -28), c + Vector2(6, -28), c + Vector2(0, -19)]), HIGHLIGHT)
	if spot != null: # last, so that it wins the click from whatever lies under it
		hit(Rect2(map.to_map(spot.stop) - Vector2(8, 8), Vector2(16, 16)).grow(5 if Touch.on() else 0), _dot_click(spot)[2])
	if caller != null:
		var c := map.to_map(caller.spot.stop).floor()
		hit(Rect2(c - Vector2(11, 11), Vector2(22, 22)).grow(4 if Touch.on() else 0), _fetch.bind(caller))
	if stuck:
		var c := map.to_map(game.errand.job.spot.stop).floor()
		hit(Rect2(c - Vector2(8, 8), Vector2(16, 16)).grow(5 if Touch.on() else 0), _help)
	if who == null and hover != null and map.shows(hover.stop):
		var c := map.to_map(hover.stop).floor()
		draw_rect(Rect2(c - Vector2(11, 11), Vector2(23, 23)), Color.WHITE, false, 2.0)
	elif who == null and not stuck:
		for p in GS.city.pois:
			if MapView.listed(p) and _on_map(p) and _sign(p).has_point(mouse):
				var tip: String = ("Yours: " if p.kind == "home" and GS.mine(p.id) else {"home": "To rent: ", "gym": "Training: ", "gear": "Hats and clothes: ", "tech": "Watches and phones: ", "bank": "Bank: "}.get(p.kind, "")) + p.name + (", %s a night" % GS.cash(p.data.rent) if p.kind == "home" and not GS.mine(p.id) else "") + (", closed until 06:00" if p.kind == "warehouse" and not GS.depot_open(p.id) else "") + ("  (click to remove)" if GS.route.has({"poi": p.id}) else "  (click to add stop)")
				tip = fit(Touch.words(tip), r.size.x - 14)
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(width(tip) + 6, 15)), INK)
				text(r.position + Vector2(6, 3), tip, TEXT)
		for p in GS.shrines if wid == "" else []:
			if Rect2(map.to_map(p.stop) - Vector2(7, 7), Vector2(14, 14)).has_point(mouse):
				var tip: String = ("Pray for a free boost: " if GS.prayed_on != GS.day else "") + p.name + ("  (click to remove)" if GS.route.has({"poi": p.id}) else "  (click to add stop)")
				tip = fit(Touch.words(tip), r.size.x - 14)
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(width(tip) + 6, 15)), INK)
				text(r.position + Vector2(6, 3), tip, TEXT)
	_draw_notes(Rect2(r.position.x, r.end.y + 2, r.size.x, _notes.size() * 14.0 + 35.0))

## A yellow frame with a soft glow round a parcel's address, `half` the size of what is in it.
func _highlight(c: Vector2, half: float) -> void:
	for g in [[4.0, 0.22], [3.0, 0.4], [2.0, 1.0]]:
		var o: Vector2 = Vector2.ONE * (half + g[0])
		draw_rect(Rect2(c - o, o * 2.0 + Vector2.ONE), Color(HIGHLIGHT, g[1]))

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
				draw_rect(Rect2(c - Vector2(14, 14), Vector2(28, 28)), GOLD, false, 2.0)

## A flag wherever they get off, over every other icon.
func _draw_flags(w: Fares.Waiting) -> void:
	for t in game.fares.stops(w):
		if map.shows(t.stop):
			var c := map.to_map(t.stop).floor()
			draw_rect(Rect2(c - Vector2(1, 12), Vector2(3, 14)), INK)
			draw_rect(Rect2(c - Vector2(0, 11), Vector2(1, 12)), Color.WHITE)
			draw_rect(Rect2(c + Vector2(1, -12), Vector2(10, 8)), INK)
			draw_rect(Rect2(c + Vector2(1, -11), Vector2(9, 6)), RIDE_COL)

const RIDE_COL := Color("1f5fe0")    ## the way a passenger wants to go
const RIDE_TEXT := Color("56c8ff")
const HELP_COL := Color("ffb45a")

## Somebody stuck, the nearest place that has what they need, and the way between.
func _draw_errand() -> void:
	var w: Errand.Stuck = game.errand.job
	if _trip.is_empty() or not is_same(_trip[0], w):
		_trip = [w, GS.graph.path_to(GS.graph.explore({"edge": w.spot.edge, "s": w.spot.s}, GS.minute, GS.pace(), GS.live_traffic()), w.shop)]
	map.path(self, _trip[1].points, INK, 5.0)
	map.path(self, _trip[1].points, HELP_COL, 3.0)
	for p: Vector2 in [w.spot.stop, w.shop.stop]:
		if map.shows(p):
			draw_rect(Rect2(map.to_map(p).floor() - Vector2(9, 9), Vector2(19, 19)), GOLD, false, 2.0)

const HELP_TALL := 82.0

## Everything about helping them, in the route panel.
func _help_card(q: Rect2) -> void:
	var x: Errand = game.errand
	var w := x.job
	var at := q.position
	hit(q, func(): pass)
	box(q, PANEL2, HELP_COL)
	Glyphs.put(self, x.icon(), at + Vector2(6, 7), 2)
	text(at + Vector2(29, 3), fit(w.name, q.size.x - 34), TEXT)
	text(at + Vector2(29, 17), "until " + GS.clock_text(w.until), LIME if x.booked else DIM)
	text_right(Vector2(q.end.x - 6, at.y + 3), GS.cash(w.fee), GOLD)
	if x.booked:
		var c := Rect2(q.end.x - 21, at.y + 18, 17, 15)
		box(c, RED.darkened(0.45) if c.has_point(mouse) else RED.darkened(0.7), RED)
		text_mid(Vector2(c.get_center().x + 1, c.position.y - 1), "x", TEXT)
		hit(c, _help, "Cancel job")
		labels["Cancel job"] = c
	var s: Dictionary = Errand.SORTS[w.sort]
	text(at + Vector2(6, 35), s.title, HELP_COL)
	text_right(Vector2(q.end.x - 6, at.y + 35), "%.1f km" % (w.metres / 1000.0), DIM)
	text(at + Vector2(6, 49), fit(("Take them " if w.have else "Fetch ") + s.what, q.size.x - 12), TEXT)
	text(at + Vector2(6, 63), fit(w.spot.label if w.have else "from " + w.shop.name, q.size.x - 12), DIM)

func _card_tall() -> float:
	return 98.0 + (14.0 if who.trip != "" else 0.0) + (14.0 if width(_ends(who)) > _right_rect().size.x - 20.0 else 0.0)

func _ends(w: Fares.Waiting) -> String:
	return ", ".join(game.fares.stops(w).map(func(a): return a.label))

## Everything about a passenger job, in the route panel.
func _job_card(q: Rect2, w: Fares.Waiting) -> void:
	var mine: bool = game.fares.is_booked(w)
	var at := q.position
	hit(q, func(): pass)
	box(q, PANEL2, RIDE_COL)
	Glyphs.put(self, Faces.big(w.face), at + Vector2(5, 7))
	text(at + Vector2(29, 3), fit("%s (%s)" % [w.name, Fares.TEMPERS[w.temper].tag], q.size.x - 34), TEXT)
	text(at + Vector2(29, 17), "taken" if mine else "until " + GS.clock_text(w.until), LIME if mine else DIM)
	text_right(Vector2(q.end.x - (26 if mine else 6), at.y + 17), GS.cash(w.fee), GOLD)
	if mine: # the cross that calls it off
		var x := Rect2(q.end.x - 21, at.y + 18, 17, 15)
		box(x, RED.darkened(0.45) if x.has_point(mouse) else RED.darkened(0.7), RED)
		text_mid(Vector2(x.get_center().x + 1, x.position.y - 1), "x", TEXT)
		hit(x, _fetch.bind(w), "Cancel job")
		labels["Cancel job"] = x
	var y := at.y + 35
	if w.trip != "":
		Glyphs.put(self, Fares.TRIPS[w.trip].icon, Vector2(at.x + 10, y + 1))
		text(Vector2(at.x + 29, y - 3), Fares.TRIPS[w.trip].name, GOLD)
		y += 14
	var ways := [["From", w.spot.label, _trip[1]], ["To", _ends(w), _trip[2]]]
	for i in 2:
		var l: Dictionary = ways[i][2]
		text(Vector2(at.x + 6, y), ways[i][0], GOLD if i == 0 else RIDE_TEXT)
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
	elif needy:
		bottom -= HELP_TALL + 2
		_route_card = Rect2(r.position.x + 3, bottom + 2, r.size.x - 6, HELP_TALL)
		_help_card(_route_card)
	var rh := 28.0
	if n * rh > bottom - y: # squeeze long routes to one line per stop
		rh = maxf(13.0, floorf((bottom - y) / n))
	for i in n:
		var s: Dictionary = GS.route[i]
		var rr := Rect2(r.position.x + 3, y, r.size.x - 6, rh - 1)
		_route_rects.append(rr)
		if y + rh <= bottom + 1:
			var over := rr.has_point(mouse)
			box(rr, PANEL2.lightened(0.15) if drag == i else (PANEL2.lightened(0.06) if over else PANEL2))
			if Touch.on():
				hit(rr, point_out.bind(s))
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
				place_badge(rr.position + Vector2(9, floorf(rh * 0.5) - 1), p.kind, MapView.poi_col(p), p.get("face", ""))
				text(rr.position + Vector2(21, -1 if rh < 20 else 0), fit(p.name, rr.size.x - 54 if rh < 20 else rr.size.x - 36), TEXT)
				if rh >= 20:
					text(rr.position + Vector2(21, 12), GS.clock_text(eta), DIM)
				var xr := Rect2(rr.end.x - 13, rr.position.y, 13, rh - 1)
				text(xr.position + Vector2(4, floorf(rh * 0.5) - 8), "x", RED)
				hit(xr, func(): GS.toggle_poi(p.id); replan())
			if drag == i:
				draw_rect(rr, GOLD, false, 1.0)
			elif aim == s:
				draw_rect(rr, HIGHLIGHT, false, 1.0)
		y += rh
	if drag >= 0:
		draw_rect(Rect2(r.position.x + 3, mouse.y, r.size.x - 6, 1), GOLD)
	_draw_foot(r)

## At the bottom of a panel: how far the route goes, what it pays and what it takes, and the way out.
func _draw_foot(r: Rect2) -> void:
	var n := GS.route.size()
	var fees := 0
	var late := 0
	for i in n:
		var s: Dictionary = GS.route[i]
		if s.has("pkg"):
			var p := GS.parcel(s.pkg)
			fees += p.fee
			if i < plan.size() and plan[i].eta > p.due:
				late += 1
		elif s == Errand.STOP and game.errand.job != null:
			fees += game.errand.job.fee
	var dist := 0.0
	var toll := 0.0
	for p in plan:
		dist += p.dist
		toll += GS.effort(p.dist, p.eta < GS.perks.awake) # until the coffee wears off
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
		text_right(Vector2(r.end.x - 6, by + 15), "stamina -%d%%" % roundi(toll * 100.0), RED if toll > GS.energy else DIM)
	button(Rect2(r.position.x + 5, r.end.y - 21, r.size.x - 10, 17), "Ride!  [F]" if wid != "" else "Back  [Tab]", close)
