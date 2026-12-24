class_name MapEditor extends PixelUI
## Draws and changes the city map: streets, buildings, depots, lakes and flood
## zones. It works straight on the arrays in CityData; main.gd rebuilds the city
## for a test ride. Nothing is written to disk until Save.

signal leave(what: String)           ## "ride" or "title"

enum {SELECT, ROAD, BUILD, PLACE, WATER}
const TOOLS := ["Select", "Road", "Build", "Depot", "Water"]
const SIDE := 204.0
const TYPES := ["Alley", "Street", "Avenue"]
const GROUP_COL := [Color("8d7f6a"), Color("c8553d"), Color("b98a3c"), Color("8a5fa8"), Color("4f8a4a"), Color("d08a4a")]
const PLACES := [["warehouses", "Depot"], ["garages", "Garage"], ["fuels", "Petrol station"]]
const BLUE := Color("4a8fd8")
const GREY := Color("7a7f92")

# kept while the city is rebuilt for a test ride
static var dirty := false             ## changes not written to disk
static var past: Array = []           ## maps to go back to
static var future: Array = []
static var spot := Vector2(20, -20)
static var closeness := 1.0

var map := MapView.new()
var city: CityBuilder                 ## as last built, for the outlines of ordinary houses
var tool := SELECT
var sel := []                         ## [list, index] or []
var vtx := -1                         ## chosen point of the chosen road
var draft := PackedVector2Array()     ## road being drawn
var road_type := 1
var group := 0
var kind := "tube"
var ghost := {}                       ## the building about to be placed
var snap := true
var place := 0
var water := 0
var troubles: Array = []
var playable := true
var message := ""
var ask := ""                         ## question on screen: "reset" or "exit"
var busy := false
var _msg_left := 0.0
var _pan := false
var _drag := ""                       ## what the held left button is moving
var _grab := Vector2.ZERO
var _pressed_at := Vector2.ZERO
var _before := {}                     ## the map before the current gesture
var _name := LineEdit.new()
var _naming := []

func _ready() -> void:
	map.max_zoom = 24.0
	map.roam = true
	var plain := StyleBoxFlat.new()
	plain.bg_color = INK
	plain.border_color = LINE
	plain.set_border_width_all(1)
	plain.content_margin_left = 4
	for s in ["normal", "focus", "read_only"]:
		_name.add_theme_stylebox_override(s, plain)
	_name.add_theme_font_override("font", font)
	_name.add_theme_font_size_override("font_size", 16)
	_name.add_theme_constant_override("minimum_character_width", 0)
	_name.max_length = 32
	_name.context_menu_enabled = false
	_name.hide()
	_name.text_submitted.connect(func(_t): _name.release_focus())
	_name.focus_exited.connect(_rename)
	add_child(_name)
	_new_ghost()

func open() -> void:
	show()
	busy = false
	ask = ""
	tool = SELECT
	draft.clear()
	_pick_nothing()
	map.layout(_map_rect())
	map.zoom = closeness
	map.focus = spot
	map.layout(_map_rect())
	_check()

func _map_rect() -> Rect2:
	return Rect2(0, 0, size.x - SIDE, size.y)

func _spot(p: Vector2) -> Vector2:
	return (p - map.origin) / map.scale

func say(s: String) -> void:
	message = s
	_msg_left = 4.0
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _msg_left > 0.0:
		_msg_left -= dt
		if _msg_left <= 0.0:
			message = ""
			queue_redraw()
	if _name.has_focus() or ask != "":
		return
	var d := Vector2(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT)), int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	if d != Vector2.ZERO:
		map.focus += d * 260.0 * dt / map.scale
		_moved()

func _moved() -> void:
	map.layout(_map_rect())
	spot = map.focus
	closeness = map.zoom
	queue_redraw()

# ---------------------------------------------------------------- the data
static func points_of(r: Array) -> PackedVector2Array:
	return CityBuilder.points(r[2])

static func at_of(d: Dictionary) -> Vector2:
	return Vector2(d.at[0], d.at[1])

func _list(what: String) -> Array:
	match what:
		"roads": return CityData.ROADS
		"buildings": return CityData.BUILDINGS
		"warehouses": return CityData.WAREHOUSES
		"garages": return CityData.GARAGES
		"fuels": return CityData.FUELS
		"lakes": return CityData.LAKES
	return CityData.BASINS

func _item():
	return _list(sel[0])[sel[1]] if not sel.is_empty() else null

## The railway runs down these streets, so they stay where they are.
static func locked(r: Array) -> bool:
	return r[0].ends_with("Đường Tàu")

## Wrap every change: begin() first, then end().
func begin() -> void:
	if _before.is_empty():
		_before = CityData.current()

func end() -> void:
	if _before.is_empty():
		return
	if hash(_before) != hash(CityData.current()):
		past.append(_before)
		if past.size() > 80:
			past.pop_front()
		future.clear()
		dirty = true
		_check()
	_before = {}
	queue_redraw()

func undo() -> void:
	_swap(past, future, "Nothing to undo")

func redo() -> void:
	_swap(future, past, "Nothing to redo")

func _swap(from: Array, to: Array, none: String) -> void:
	if from.is_empty():
		say(none)
		return
	to.append(CityData.current())
	CityData.apply(from.pop_back())
	dirty = true
	_pick_nothing()
	_check()

func _check() -> void:
	var g := RoadGraph.new()
	g.build()
	troubles = CityData.problems(g)
	var need := CityData.WAREHOUSES.size() + CityData.GARAGES.size() + CityData.FUELS.size()
	playable = g.edges.filter(func(e): return e.type > 0 and e.length > 24.0).size() > need
	if not playable:
		troubles.push_front(["roads", -1, "Too few streets to ride on", map.focus])
	queue_redraw()

func save() -> bool:
	_name.release_focus()
	if not playable:
		say("Too few streets left: add some before saving")
		return false
	if not CityData.write(CityData.current()):
		say("Could not write the map file")
		return false
	dirty = false
	CityData.custom = true
	say("Saved")
	return true

# ---------------------------------------------------------------- choosing
func _pick_nothing() -> void:
	_name.release_focus()
	sel = []
	vtx = -1
	_show_name()

func pick(what: String, i: int) -> void:
	_name.release_focus()
	sel = [what, i]
	vtx = -1
	_show_name()
	queue_redraw()

func _show_name() -> void:
	_naming = []
	_name.hide()
	if sel.is_empty() or not sel[0] in ["roads", "warehouses", "garages", "fuels"]:
		return
	_naming = sel.duplicate()
	_name.text = _item()[0] if sel[0] == "roads" else _item().name
	_name.editable = not (sel[0] == "roads" and locked(_item()))
	_name.position = Vector2(size.x - SIDE + 8, 62)
	_name.size = Vector2(SIDE - 16, 18)
	_name.show()

func _rename() -> void:
	var t := _name.text.strip_edges()
	if _naming.is_empty() or t == "" or _naming[1] >= _list(_naming[0]).size() or t.ends_with("Đường Tàu"):
		return
	begin()
	var it = _list(_naming[0])[_naming[1]]
	if _naming[0] == "roads":
		it[0] = t
	else:
		it.name = t
	end()

static func _in_plot(q: Array, p: Vector2, slack := 0.0) -> bool:
	var d: Vector2 = p - q[0]
	return absf(d.dot(q[1])) <= q[2].x + slack and absf(d.dot(q[1].orthogonal())) <= q[2].y + slack

## What lies under a spot, as [list, index], smallest things first.
func under(p: Vector2) -> Array:
	var near := 7.0 / map.scale
	for l in PLACES:
		for i in _list(l[0]).size():
			if at_of(_list(l[0])[i]).distance_to(p) < near:
				return [l[0], i]
	var best := []
	var area := INF
	for i in CityData.BUILDINGS.size():
		if not Landmarks.KINDS.has(CityData.BUILDINGS[i].kind):
			continue
		var q := Landmarks.plot(CityData.BUILDINGS[i], true)
		if _in_plot(q, p, 2.0 / map.scale) and q[2].x * q[2].y < area:
			area = q[2].x * q[2].y
			best = ["buildings", i]
	var r := nearest_road(p, -1, 3.0 / map.scale)
	if not r.is_empty() and (best.is_empty() or area > 400.0):
		return ["roads", r.i]
	if not best.is_empty():
		return best
	for i in CityData.LAKES.size():
		var l: Array = CityData.LAKES[i]
		if ((p - Vector2(l[0], l[1])) / Vector2(l[2], l[3])).length() < 1.0:
			return ["lakes", i]
	if tool == WATER:
		for i in CityData.BASINS.size():
			var b: Array = CityData.BASINS[i]
			if p.distance_to(Vector2(b[0], b[1])) < b[2]:
				return ["basins", i]
	return []

## The closest road whose surface, plus some slack, reaches a spot.
func nearest_road(p: Vector2, skip := -1, slack := 0.0) -> Dictionary:
	var best := {}
	var score := slack
	for i in CityData.ROADS.size():
		if i == skip:
			continue
		var r: Array = CityData.ROADS[i]
		var pts := points_of(r)
		for k in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])
			var d: float = p.distance_to(q) - RoadGraph.HALF[r[1]]
			if d < score:
				score = d
				best = {"i": i, "k": k, "q": q, "dir": (pts[k + 1] - pts[k]).normalized(), "type": r[1]}
	return best

## Joins a road point to another road when it is close to one.
func _join(p: Vector2, skip := -1) -> Vector2:
	var reach := maxf(4.0, 7.0 / map.scale)
	if snap:
		var best := Vector2.INF
		var score := reach
		for i in CityData.ROADS.size():
			if i != skip:
				for q in points_of(CityData.ROADS[i]):
					if q.distance_to(p) < score:
						score = q.distance_to(p)
						best = q
		if best != Vector2.INF:
			return best
		var r := nearest_road(p, skip, reach - 2.0)
		if not r.is_empty():
			return (r.q * 10.0).round() / 10.0
	return p.round()

static func inside(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, CityBuilder.points(CityData.LIMITS)) or p.x > 505.0 and Geometry2D.is_point_in_polygon(p, CityBuilder.points(CityData.FAR))

# ---------------------------------------------------------------- buildings
func _new_ghost() -> void:
	var k: Dictionary = Landmarks.KINDS[kind]
	ghost = {"kind": kind, "at": [0.0, 0.0], "turn": ghost.get("turn", 0.0), "scale": 1.0}
	if k.has("style") or k.has("area"):
		ghost.w = k.w
		ghost.d = k.d
	if k.has("floors"):
		ghost.floors = k.floors

## Turns a building to the street and sets it on the building line.
func face_road(b: Dictionary, reach := 14.0) -> bool:
	var k: Dictionary = Landmarks.KINDS[b.kind]
	var q := Landmarks.plot(b, true)
	var p := at_of(b)
	var r := nearest_road(p, -1, q[2].y + reach)
	if r.is_empty() or p.distance_to(r.q) < 0.1:
		return false
	var out: Vector2 = (r.dir as Vector2).orthogonal()
	if out.dot(r.q - p) < 0.0:
		out = -out
	b.turn = snappedf(rad_to_deg(atan2(-out.x, out.y)), 0.1)
	var gap: float = RoadGraph.HALF[r.type] + (0.4 if k.has("stall") else RoadGraph.WALK[r.type] + 0.1) + q[2].y
	var foot: Vector2 = Landmarks.plot(b, true)[0] - at_of(b)
	var along: Vector2 = r.q + r.dir * (p - r.q).dot(r.dir)
	var c := along - out * gap - foot
	b.at = [snappedf(c.x, 0.1), snappedf(c.y, 0.1)]
	return true

func _settle(b: Dictionary, p: Vector2) -> void:
	b.at = [roundf(p.x), roundf(p.y)] if map.zoom < 6.0 else [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	var k: Dictionary = Landmarks.KINDS[b.kind]
	if snap and (k.has("style") or k.has("stall") or k.has("flats")):
		face_road(b)

func turn_by(deg: float) -> void:
	if tool == BUILD:
		ghost.turn = fposmod(ghost.turn + deg + 180.0, 360.0) - 180.0
	elif not sel.is_empty() and sel[0] == "buildings":
		begin()
		_item().turn = fposmod(_item().get("turn", 0.0) + deg + 180.0, 360.0) - 180.0
		end()
	queue_redraw()

func remove() -> void:
	if sel.is_empty():
		return
	var it = _item()
	if sel[0] == "roads":
		if locked(it):
			say("The railway needs this street")
			return
		if vtx >= 0 and it[2].size() > 4:
			begin()
			it[2].remove_at(vtx * 2)
			it[2].remove_at(vtx * 2)
			vtx = -1
			end()
			return
	elif sel[0] == "warehouses" and it.id == "ga":
		say("Every shift starts at this depot, so it has to stay")
		return
	elif sel[0] in ["garages", "fuels"] and _list(sel[0]).size() == 1:
		say("Riders need at least one of these")
		return
	begin()
	_naming = []
	_list(sel[0]).remove_at(sel[1])
	_pick_nothing()
	end()

func copy() -> void:
	if sel.is_empty() or sel[0] != "buildings":
		return
	begin()
	var b: Dictionary = _item().duplicate(true)
	var q := Landmarks.plot(b, true)
	var p: Vector2 = at_of(b) + q[1] * (q[2].x * 2.0 + 0.1)
	b.at = [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	CityData.BUILDINGS.append(b)
	pick("buildings", CityData.BUILDINGS.size() - 1)
	end()

func finish_road() -> void:
	if draft.size() >= 2:
		begin()
		var flat := []
		for p in draft:
			flat.append(p.x)
			flat.append(p.y)
		var n := 1
		while CityData.ROADS.any(func(r): return r[0] == "%s %d" % [["Ngõ Mới", "Phố Mới", "Đường Mới"][road_type], n]):
			n += 1
		CityData.ROADS.append(["%s %d" % [["Ngõ Mới", "Phố Mới", "Đường Mới"][road_type], n], road_type, flat])
		end()
		draft.clear()
		tool = SELECT
		pick("roads", CityData.ROADS.size() - 1)
		say("Road added. Give it a name on the right")
	draft.clear()
	queue_redraw()

# ---------------------------------------------------------------- input
func _gui_input(e: InputEvent) -> void:
	if busy:
		return
	if e is InputEventMouseMotion:
		mouse = e.position
		if _pan:
			map.focus -= e.relative / map.scale
			_moved()
		elif _drag != "":
			_dragging(_spot(mouse))
		queue_redraw()
		return
	if not e is InputEventMouseButton:
		return
	mouse = e.position
	accept_event()
	var over := mouse.x < size.x - SIDE and ask == ""
	match e.button_index:
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				if _name.has_focus():
					_name.release_focus()
				if click_at(mouse) or not over:
					return
				if e.double_click and draft.size() >= 2:
					finish_road()
				else:
					_press(_spot(mouse))
			elif _drag != "":
				_drag = ""
				end()
		MOUSE_BUTTON_RIGHT:
			if e.pressed and tool == ROAD and not draft.is_empty():
				finish_road()
			else:
				_pan = e.pressed and over
		MOUSE_BUTTON_MIDDLE:
			_pan = e.pressed and over
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed and over:
				map.zoom_at(mouse, 1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2)
				_moved()
	queue_redraw()

func _press(p: Vector2) -> void:
	match tool:
		ROAD:
			if not inside(p):
				say("That is outside the city")
				return
			var q := _join(p)
			if draft.is_empty() or draft[-1].distance_to(q) > 3.0:
				draft.append(q)
		BUILD:
			if not inside(p):
				say("That is outside the city")
				return
			begin()
			_settle(ghost, p)
			CityData.BUILDINGS.append(ghost.duplicate(true))
			end()
		PLACE:
			if not inside(p):
				say("That is outside the city")
				return
			begin()
			var what: String = PLACES[place][0]
			var n := 1
			while _list(what).any(func(x): return x.id == "new_%s_%d" % [what, n]):
				n += 1
			var d := {"id": "new_%s_%d" % [what, n], "name": "%s Mới %d" % [["Kho", "Sửa Xe", "Xăng"][place], n], "at": [roundf(p.x), roundf(p.y)]}
			if place == 0:
				d.goods = ["parcel", "food", "document", "gift"]
				d.blurb = "A new depot: a bit of everything"
			_list(what).append(d)
			end()
			tool = SELECT
			pick(what, _list(what).size() - 1)
		WATER:
			var hit := under(p)
			if hit == [] or hit[0] == ["lakes", "basins"][water]:
				pass
			elif hit[0] == "basins": # a lake may lie in a flood zone
				hit = []
			if not hit.is_empty() and hit[0] in ["lakes", "basins"]:
				_choose(hit, p)
				return
			if not inside(p):
				say("That is outside the city")
				return
			begin()
			if water == 0:
				CityData.LAKES.append([roundf(p.x), roundf(p.y), 14.0, 10.0, true])
			else:
				CityData.BASINS.append([roundf(p.x), roundf(p.y), 45.0])
			end()
			var l := "lakes" if water == 0 else "basins"
			pick(l, _list(l).size() - 1)
		_:
			_choose(_handle(p), p)

## A point or a halfway handle of the chosen road, else whatever is there.
func _handle(p: Vector2) -> Array:
	if not sel.is_empty() and sel[0] == "roads" and not locked(_item()):
		var pts := points_of(_item())
		for k in pts.size():
			if pts[k].distance_to(p) < 6.0 / map.scale:
				vtx = k
				return ["point"]
		for k in pts.size() - 1:
			var mid := (pts[k] + pts[k + 1]) * 0.5
			if mid.distance_to(p) < 5.0 / map.scale and pts[k].distance_to(pts[k + 1]) * map.scale > 24.0:
				begin()
				_item()[2].insert(k * 2 + 2, mid.y)
				_item()[2].insert(k * 2 + 2, mid.x)
				vtx = k + 1
				return ["point"]
	return under(p)

func _choose(hit: Array, p: Vector2) -> void:
	_pressed_at = mouse
	if hit.is_empty():
		_pick_nothing()
		return
	if hit[0] == "point":
		begin()
		_drag = "point"
		_name.release_focus()
		return
	var same := sel == hit
	if not same:
		pick(hit[0], hit[1])
	else:
		vtx = -1
	if sel[0] == "roads":
		if same and not locked(_item()):
			begin()
			_drag = "road"
			_grab = p
	else:
		begin()
		_drag = "thing"
		var it = _item()
		_grab = p - (at_of(it) if it is Dictionary else Vector2(it[0], it[1]))

func _dragging(p: Vector2) -> void:
	if _pressed_at != Vector2.INF:
		if mouse.distance_to(_pressed_at) < 3.0:
			return # a click, not a drag
		_pressed_at = Vector2.INF
	var it = _item()
	match _drag:
		"point":
			if inside(p):
				var q := _join(p, sel[1])
				it[2][vtx * 2] = q.x
				it[2][vtx * 2 + 1] = q.y
		"road":
			var d := (p - _grab).round()
			var pts := points_of(it)
			if d != Vector2.ZERO:
				for q in pts:
					if not inside(q + d):
						return
				for k in it[2].size():
					it[2][k] += d[k % 2]
				_grab += d
		"thing":
			var c := p - _grab
			if not inside(c):
				return
			if sel[0] == "buildings":
				_settle(it, c)
			elif it is Dictionary:
				it.at = [roundf(c.x), roundf(c.y)]
			else:
				it[0] = roundf(c.x)
				it[1] = roundf(c.y)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey or _name.has_focus():
		return
	if e.physical_keycode == KEY_F11 or e.physical_keycode == KEY_M:
		return
	get_viewport().set_input_as_handled() # the ride's own keys stay quiet here
	if not e.pressed or busy:
		return
	var ctrl: bool = e.ctrl_pressed or e.meta_pressed
	match e.physical_keycode:
		KEY_Z:
			if ctrl:
				redo() if e.shift_pressed else undo()
		KEY_Y:
			if ctrl:
				redo()
		KEY_S:
			if ctrl:
				save()
		KEY_D:
			if ctrl:
				copy()
		KEY_Q:
			turn_by(-5.0 if e.shift_pressed else -15.0)
		KEY_E:
			turn_by(5.0 if e.shift_pressed else 15.0)
		KEY_DELETE, KEY_BACKSPACE:
			if not draft.is_empty():
				draft.remove_at(draft.size() - 1)
			else:
				remove()
		KEY_ENTER:
			finish_road()
		KEY_ESCAPE:
			if ask != "":
				ask = ""
			elif not draft.is_empty():
				draft.clear()
			elif tool != SELECT:
				tool = SELECT
			elif not sel.is_empty():
				_pick_nothing()
			else:
				_exit()
	queue_redraw()

func _exit() -> void:
	_name.release_focus()
	if dirty:
		ask = "exit"
	else:
		_go("title")
	queue_redraw()

## "ride" keeps the changes in memory; "title" is only reached saved or discarded.
func _go(what: String) -> void:
	_name.release_focus()
	if what == "ride" and not playable:
		say("Too few streets left to ride on")
		return
	busy = true
	ask = ""
	queue_redraw()
	leave.emit(what)

func _answer(what: String) -> void:
	ask = ""
	match what:
		"save":
			if save():
				_go("title")
		"discard":
			CityData.open_saved()
			past.clear()
			future.clear()
			dirty = false
			_go("title")
		"reset":
			begin()
			CityData.apply(CityData.base())
			_pick_nothing()
			end()
			say("Original map restored. Undo brings yours back")

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	fresh()
	map.layout(_map_rect())
	_draw_map()
	_draw_panel()
	var w := size.x - SIDE
	if message != "":
		var tw := width(message) + 12
		box(Rect2(floorf((w - tw) * 0.5), size.y - 24, tw, 18), PANEL2)
		text(Vector2(floorf((w - tw) * 0.5) + 6, size.y - 22), message, GOLD)
	if ask != "":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.1, 0.7))
		hot.append([Rect2(Vector2.ZERO, size), func(): pass, null])
		var cx := floorf(size.x * 0.5)
		text_mid(Vector2(cx, 130), "Go back to the original map?" if ask == "reset" else "Save your changes to the map?")
		if ask == "reset":
			button(Rect2(cx - 110, 156, 105, 20), "Use original", _answer.bind("reset"), true, Color("d85545"))
			button(Rect2(cx + 5, 156, 105, 20), "Keep mine", func(): ask = "")
		else:
			button(Rect2(cx - 165, 156, 105, 20), "Save", _answer.bind("save"))
			button(Rect2(cx - 52, 156, 105, 20), "Discard", _answer.bind("discard"), true, Color("d85545"))
			button(Rect2(cx + 60, 156, 105, 20), "Keep editing", func(): ask = "", true, GREY)
	if busy:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.1, 0.8))
		text_mid(Vector2(floorf(size.x * 0.5), 160), "Building the city...", GOLD, 32)

func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 32:
		out.append(map.to_map(c + Vector2.from_angle(TAU * i / 32.0) * r))
	return out

func _corners(q: Array) -> PackedVector2Array:
	var u: Vector2 = q[1] * q[2].x
	var v: Vector2 = q[1].orthogonal() * q[2].y
	return PackedVector2Array([map.to_map(q[0] - u - v), map.to_map(q[0] + u - v), map.to_map(q[0] + u + v), map.to_map(q[0] - u + v)])

func _outline(pts: PackedVector2Array, col: Color, w := 1.0) -> void:
	for i in pts.size():
		draw_line(pts[i], pts[(i + 1) % pts.size()], col, w)

func _bad(what: String, i: int) -> bool:
	return troubles.any(func(t): return t[0] == what and t[1] == i)

func _draw_plot(b: Dictionary, col: Color, edge: Color, wide := 1.0) -> void:
	var q := Landmarks.plot(b, true)
	var c := _corners(q)
	if q[2].x * map.scale > 0.6 and q[2].y * map.scale > 0.6:
		draw_colored_polygon(c, col)
	else:
		draw_rect(Rect2(map.to_map(q[0]).floor(), Vector2.ONE * 2), col)
	if wide > 1.0 or q[2].x * map.scale > 3.0:
		_outline(c, edge, wide)
		draw_line((c[2] + c[3]) * 0.5, c[2], edge.lightened(0.5), wide + 1.0) # a light edge marks the front
		draw_line((c[2] + c[3]) * 0.5, c[3], edge.lightened(0.5), wide + 1.0)

func _draw_map() -> void:
	var area := map.rect
	var seen := Rect2(_spot(area.position), area.size / map.scale).grow(30.0)
	draw_rect(area, Color("23262b"))
	draw_colored_polygon(PackedVector2Array(Array(CityBuilder.points(CityData.LIMITS)).map(func(p): return map.to_map(p))), Color("30343a"))
	var river := CityBuilder.points(CityData.RIVER)
	river.append_array([Vector2(-760, -900), Vector2(900, -900), Vector2(900, 900), Vector2(278, 900)])
	var bank := CityBuilder.points(CityData.BANK)
	for i in range(bank.size() - 1, -1, -1):
		river.append(Vector2(maxf(bank[i].x, 278.0), bank[i].y))
	map._area(self, river, Color("5a4238"))
	map._area(self, CityBuilder.points(CityData.FAR), Color("2c382c"))
	for i in CityData.LAKES.size():
		var l: Array = CityData.LAKES[i]
		draw_colored_polygon(_oval(Vector2(l[0], l[1]), Vector2(l[2], l[3])), RED.darkened(0.3) if _bad("lakes", i) else Color("2f5f73"))
	if map.zoom > 2.4 and city != null: # houses as last built
		for h in city._houses:
			if seen.has_point(h[0]):
				draw_colored_polygon(_corners([h[0], (h[1] as Vector2).orthogonal(), Vector2(h[2], h[3])]), Color("3d4148"))
	for t in 3:
		for i in CityData.ROADS.size():
			var r: Array = CityData.ROADS[i]
			if r[1] != t:
				continue
			var col: Color = MapView.ROAD[t]
			if _bad("roads", i):
				col = RED
			elif sel == ["roads", i]:
				col = GOLD
			var wide := maxf([1.0, 2.0, 3.0][t], RoadGraph.HALF[t] * 2.0 * map.scale)
			var pts := points_of(r)
			for k in pts.size() - 1:
				map.seg(self, pts[k], pts[k + 1], col, wide)
				if k > 0 and wide > 4.0:
					draw_circle(map.to_map(pts[k]), wide * 0.5, col)
	for i in Train.LINE.size() - 1:
		map.seg(self, Train.LINE[i], Train.LINE[i + 1], INK, 3.0)
		map.seg(self, Train.LINE[i], Train.LINE[i + 1], Color("e8e4da"), 1.0)
	for i in CityData.BUILDINGS.size():
		var b: Dictionary = CityData.BUILDINGS[i]
		if not Landmarks.KINDS.has(b.kind):
			continue
		var g: int = Landmarks.GROUPS.find(Landmarks.KINDS[b.kind].group)
		var chosen := sel == ["buildings", i]
		var col: Color = RED if _bad("buildings", i) else GROUP_COL[g]
		_draw_plot(b, Color(col, 0.85), GOLD if chosen else col.darkened(0.45), 2.0 if chosen else 1.0)
	if tool == WATER or not sel.is_empty() and sel[0] == "basins":
		for i in CityData.BASINS.size():
			var b: Array = CityData.BASINS[i]
			_outline(_oval(Vector2(b[0], b[1]), Vector2(b[2], b[2])), GOLD if sel == ["basins", i] else MapView.WATER, 1.0)
	if not sel.is_empty() and sel[0] == "lakes":
		_outline(_oval(Vector2(_item()[0], _item()[1]), Vector2(_item()[2], _item()[3])), GOLD, 2.0)
	_labels(seen)
	for l in PLACES:
		var k: String = {"warehouses": "warehouse", "garages": "garage", "fuels": "fuel"}[l[0]]
		for i in _list(l[0]).size():
			var p := map.to_map(at_of(_list(l[0])[i])).floor()
			if sel == [l[0], i]:
				draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 18)), GOLD, false, 1.0)
			place_badge(p, k, MapView.POI_COL[k])
	if not sel.is_empty() and sel[0] == "roads" and not locked(_item()):
		var pts := points_of(_item())
		for k in pts.size():
			var p := map.to_map(pts[k]).floor()
			if k + 1 < pts.size() and pts[k].distance_to(pts[k + 1]) * map.scale > 24.0:
				draw_rect(Rect2(map.to_map((pts[k] + pts[k + 1]) * 0.5).floor() - Vector2(2, 2), Vector2(4, 4)), TEXT, false, 1.0)
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), INK)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), LIME if k == vtx else TEXT)
	if mouse.x >= area.end.x or ask != "" or _pan:
		return
	var m := _spot(mouse)
	if tool == ROAD:
		var q := _join(m)
		var pts := draft.duplicate()
		pts.append(q)
		for k in pts.size() - 1:
			map.seg(self, pts[k], pts[k + 1], LIME, maxf(2.0, RoadGraph.HALF[road_type] * 2.0 * map.scale))
		for p in pts:
			draw_rect(Rect2(map.to_map(p).floor() - Vector2(2, 2), Vector2(5, 5)), TEXT)
		if draft.size() > 0:
			shadow_text(mouse + Vector2(10, -14), "%d m" % draft[-1].distance_to(q), GOLD)
	elif tool == BUILD:
		var b := ghost.duplicate(true)
		_settle(b, m)
		_draw_plot(b, Color(LIME if inside(m) else RED, 0.5), GREEN, 1.0)
	elif tool == PLACE:
		place_badge(mouse, ["warehouse", "garage", "fuel"][place], LIME)

func _labels(seen: Rect2) -> void:
	var taken: Array[Rect2] = []
	var put := func(p: Vector2, s: String, col: Color) -> void:
		var w := width(s)
		var r := Rect2(p - Vector2(floorf(w * 0.5), 7), Vector2(w, 13))
		if r.position.x < 1 or r.end.x > map.rect.end.x - 1 or r.position.y < 1 or r.end.y > map.rect.end.y:
			return
		for t in taken:
			if t.intersects(r):
				return
		taken.append(r)
		shadow_text(r.position.floor(), s, col)
	for i in CityData.BUILDINGS.size():
		var b: Dictionary = CityData.BUILDINGS[i]
		if Landmarks.KINDS.has(b.kind):
			var q := Landmarks.plot(b, true)
			var named: String = Landmarks.KINDS[b.kind].name
			if seen.has_point(q[0]) and (sel == ["buildings", i] or q[2].x * 2.0 * map.scale > width(named) * 0.6):
				put.call(map.to_map(q[0]), named, TEXT)
	for t in [2, 1, 0]:
		if map.zoom < [6.0, 3.0, 1.7][t]:
			continue
		for r in CityData.ROADS:
			if r[1] == t:
				var pts := points_of(r)
				var k := (pts.size() - 1) / 2
				var c := (pts[k] + pts[k + 1]) * 0.5
				if seen.has_point(c):
					put.call(map.to_map(c), r[0], Color("cfd6ea"))

func _step(y: float, label: String, value: String, change: Callable, by: float) -> void:
	var x := size.x - SIDE + 8
	text(Vector2(x, y + 1), label, DIM)
	text_right(Vector2(size.x - 52, y + 1), value)
	button(Rect2(size.x - 46, y, 18, 16), "-", change.bind(-by), true, GREY)
	button(Rect2(size.x - 26, y, 18, 16), "+", change.bind(by), true, GREY)

func _tweak(d: Dictionary, key: String, lo: float, hi: float, by: float) -> void:
	begin()
	d[key] = clampf(snappedf(d.get(key, 1.0) + by, 0.05), lo, hi)
	end()

func _tweak_at(l: Array, i: int, lo: float, hi: float, by: float) -> void:
	begin()
	l[i] = clampf(l[i] + by, lo, hi)
	end()

## Sliders for whichever sizes this building has.
func _sizes(b: Dictionary, y: float) -> float:
	var k: Dictionary = Landmarks.KINDS[b.kind]
	_step(y, "Turn", "%d°" % roundi(b.get("turn", 0.0)), turn_by, 15.0)
	y += 18
	if k.has("w"):
		_step(y, "Width", "%.1f m" % b.get("w", k.w), func(by): _tweak(b, "w", 3.0, 80.0, by), 2.0 if k.has("area") else 0.5)
		_step(y + 18, "Depth", "%.1f m" % b.get("d", k.d), func(by): _tweak(b, "d", 5.0, 80.0, by), 2.0 if k.has("area") else 0.5)
		y += 36
	elif not k.has("life") and not k.has("stall"):
		_step(y, "Size", "%d%%" % roundi(b.get("scale", 1.0) * 100), func(by): _tweak(b, "scale", 0.4, 2.5, by), 0.1)
		y += 18
	if k.has("floors"):
		_step(y, "Floors", str(int(b.get("floors", k.floors))), func(by): _tweak(b, "floors", 1.0, 30.0, by), 1.0)
		y += 18
	return y

func _chips(names: Array, now: int, y: float, choose: Callable, per_row: int) -> float:
	var w := floorf((SIDE - 16) / per_row)
	for i in names.size():
		var r := Rect2(size.x - SIDE + 8 + (i % per_row) * w, y + (i / per_row) * 18, w - 2, 16)
		button(r, names[i], choose.bind(i), true, GREEN if i == now else GREY)
	return y + ceilf(float(names.size()) / per_row) * 18 + 4

func _use(t: int) -> void:
	tool = t
	draft.clear()
	_pick_nothing()

func _note(y: float, lines: Array) -> float:
	for l in lines:
		text(Vector2(size.x - SIDE + 8, y), l, DIM)
		y += 13
	return y + 4

func _draw_panel() -> void:
	var x := size.x - SIDE
	draw_rect(Rect2(x, 0, SIDE, size.y), PANEL)
	draw_line(Vector2(x, 0), Vector2(x, size.y), LINE)
	hot.append([Rect2(x, 0, SIDE, size.y), func(): pass, null])
	var w := floorf((SIDE - 8) / 5)
	for i in 5:
		button(Rect2(x + 5 + i * w, 4, w - 1, 18), TOOLS[i], _use.bind(i), true, GREEN if i == tool else GREY)
	var y := 28.0
	match tool:
		SELECT: _panel_select(x, y)
		ROAD:
			text(Vector2(x + 8, y), "New road", GOLD)
			y = _chips(TYPES, road_type, y + 18, func(i): road_type = i, 3)
			y = _note(y, ["Click to add points.", "Right-click or Enter to end.", "Backspace: last point off.", "Ends join nearby roads."])
			_snap_button(x, y)
			if draft.size() >= 2:
				button(Rect2(x + 8, y + 24, SIDE - 16, 18), "Finish road", finish_road)
		BUILD: _panel_build(x, y)
		PLACE:
			text(Vector2(x + 8, y), "New stop for riders", GOLD)
			y = _chips(PLACES.map(func(p): return p[1]), place, y + 18, func(i): place = i, 1)
			_note(y, ["Click on the map. It is", "built on the nearest free", "spot along a street."])
		WATER:
			text(Vector2(x + 8, y), "Water", GOLD)
			y = _chips(["Lake", "Flood zone"], water, y + 18, func(i): water = i, 2)
			if not sel.is_empty():
				_panel_water(x, y)
			else:
				_note(y, ["Click to add, or click one", "to change it. Drag to move.", "Flood zones fill up in", "heavy rain."])
	y = size.y - 82
	draw_line(Vector2(x + 6, y - 4), Vector2(size.x - 6, y - 4), LINE)
	var half := floorf((SIDE - 16) / 2)
	button(Rect2(x + 8, y, half - 2, 18), "Undo", undo, not past.is_empty(), GREY)
	button(Rect2(x + 8 + half, y, half, 18), "Redo", redo, not future.is_empty(), GREY)
	button(Rect2(x + 8, y + 20, half - 2, 18), "Save *" if dirty else "Save", save, dirty, BLUE)
	button(Rect2(x + 8 + half, y + 20, half, 18), "Exit", _exit, true, Color("d85545"))
	button(Rect2(x + 8, y + 40, SIDE - 16, 18), "Test ride from here", _go.bind("ride"), playable)
	var n := troubles.size()
	text(Vector2(x + 8, y + 62), "Everything fits" if n == 0 else "%d problem%s, marked red" % [n, "" if n == 1 else "s"], LIME if n == 0 else RED)

func _snap_button(x: float, y: float) -> void:
	button(Rect2(x + 8, y, SIDE - 16, 18), "Snap to roads: " + ("on" if snap else "off"), func(): snap = not snap, true, GREY)

func _panel_build(x: float, y: float) -> void:
	y = _chips(["Houses", "Ba Đình", "Sights", "Temples", "Parks", "Life"], group, y, func(i):
		group = i
		for k in Landmarks.KINDS:
			if Landmarks.KINDS[k].group == Landmarks.GROUPS[i]:
				kind = k
				break
		_new_ghost(), 3)
	for k in Landmarks.KINDS:
		if Landmarks.KINDS[k].group != Landmarks.GROUPS[group]:
			continue
		var r := Rect2(x + 6, y, SIDE - 12, 13)
		if hit(r, func(): kind = k; _new_ghost()):
			draw_rect(r, PANEL2)
		if k == kind:
			draw_rect(r, GREEN.darkened(0.45))
		text(Vector2(x + 10, y - 1), Landmarks.KINDS[k].name, TEXT if k == kind else DIM)
		y += 13
	y = _sizes_ghost(y + 3)
	if y < size.y - 106:
		_snap_button(x, y + 2)

func _sizes_ghost(y: float) -> float:
	# the ghost is not on the map yet, so its sliders must not touch the undo list
	var k: Dictionary = Landmarks.KINDS[kind]
	_step(y, "Turn (Q/E)", "%d°" % roundi(ghost.turn), turn_by, 15.0)
	y += 18
	if k.has("floors"):
		_step(y, "Floors", str(int(ghost.floors)), func(by): ghost.floors = clampf(ghost.floors + by, 1.0, 30.0), 1.0)
		y += 18
	return y

func _panel_water(x: float, y: float) -> void:
	var l = _item()
	if sel[0] == "lakes":
		_step(y, "Width", "%d m" % (l[2] * 2), func(by): _tweak_at(l, 2, 5.0, 160.0, by), 2.0)
		_step(y + 18, "Length", "%d m" % (l[3] * 2), func(by): _tweak_at(l, 3, 5.0, 160.0, by), 2.0)
		button(Rect2(x + 8, y + 38, SIDE - 16, 18), "Willows: " + ("yes" if l[4] else "no"), func():
			begin()
			l[4] = not l[4]
			end(), true, GREY)
	else:
		_step(y, "Radius", "%d m" % l[2], func(by): _tweak_at(l, 2, 15.0, 120.0, by), 5.0)
	button(Rect2(x + 8, y + 60, SIDE - 16, 18), "Delete  [Del]", remove, true, Color("d85545"))

func _panel_select(x: float, y: float) -> void:
	var wide := SIDE - 16
	if sel.is_empty():
		text(Vector2(x + 8, y), "Map editor", GOLD)
		y = _note(y + 17, ["Click something to change it.", "Drag it to move it.", "Right-drag or arrows: pan", "Wheel: zoom", "Ctrl+Z/Y: undo, redo"])
		button(Rect2(x + 8, y, wide, 18), "Original map...", func(): ask = "reset", true, GREY)
		y += 24
		for t in troubles.slice(0, int((size.y - 90 - y) / 13)):
			var r := Rect2(x + 4, y, SIDE - 8, 13)
			if hit(r, _show_trouble.bind(t)):
				draw_rect(r, PANEL2)
			text(Vector2(x + 8, y - 1), fit(t[2], SIDE - 18), RED)
			y += 13
		return
	var it = _item()
	match sel[0]:
		"roads":
			text(Vector2(x + 8, y), "Road", GOLD)
			text(Vector2(x + 8, y + 16), "Name", DIM)
			y = 86
			if locked(it):
				_note(y, ["The railway runs here, so", "this street is fixed."])
				return
			y = _chips(TYPES, it[1], y, func(i):
				begin()
				it[1] = i
				end(), 3)
			y = _note(y, ["Drag squares to bend it,", "small ones add a point,", "the line moves it all."])
			if vtx == 0 or vtx == it[2].size() / 2 - 1:
				button(Rect2(x + 8, y, wide, 18), "Extend from this end", _extend)
				y += 20
			button(Rect2(x + 8, y, wide, 18), "Delete point  [Del]" if vtx >= 0 and it[2].size() > 4 else "Delete road  [Del]", remove, true, Color("d85545"))
		"buildings":
			text(Vector2(x + 8, y), Landmarks.KINDS[it.kind].name, GOLD)
			y = _sizes(it, y + 20)
			button(Rect2(x + 8, y + 4, wide, 18), "Face the road", func():
				begin()
				if not face_road(it, 40.0):
					say("No road close enough")
				end(), true, GREY)
			_snap_button(x, y + 24)
			button(Rect2(x + 8, y + 44, wide, 18), "Copy  [Ctrl+D]", copy, true, GREY)
			button(Rect2(x + 8, y + 64, wide, 18), "Delete  [Del]", remove, true, Color("d85545"))
		"lakes", "basins":
			text(Vector2(x + 8, y), "Lake" if sel[0] == "lakes" else "Flood zone", GOLD)
			_panel_water(x, y + 20)
		_:
			text(Vector2(x + 8, y), {"warehouses": "Depot", "garages": "Garage", "fuels": "Petrol station"}[sel[0]], GOLD)
			text(Vector2(x + 8, y + 16), "Name", DIM)
			y = _note(86, ["Built on the nearest free", "spot along a street."])
			button(Rect2(x + 8, y, wide, 18), "Delete  [Del]", remove, true, Color("d85545"))

## Goes on drawing from the chosen end; the new stretch is a road of its own.
func _extend() -> void:
	var pts := points_of(_item())
	road_type = _item()[1]
	var p := pts[vtx]
	_use(ROAD)
	draft.append(p)

func _show_trouble(t: Array) -> void:
	map.zoom = maxf(map.zoom, 5.0)
	map.focus = t[3]
	_moved()
	if t[1] >= 0:
		pick(t[0], t[1])
