class_name MapEditor extends PixelUI
## Draws and changes the city map: streets, buildings, depots, lakes and flood
## zones, in the real city or on a flat map. It works straight on the arrays in
## CityData. Buildings change in the city at once (_sync); streets and water are
## laid as a plain ribbon until main.gd builds the city again. Nothing is written
## to disk until Save.

signal leave(what: String)           ## "ride", "title" or "again": back here in a new city

enum {SELECT, ROAD, BUILD, PLACE, WATER, LAND}
const TOOLS := ["Select", "Road", "Build", "Depot", "Water", "Land"]
const SIDE := 204.0
const TYPES := ["Alley", "Street", "Avenue"]
const GROUP_COL := [Color("8d7f6a"), Color("c8553d"), Color("b98a3c"), Color("8a5fa8"), Color("4f8a4a"), Color("d08a4a"), Color("d8b14a"), Color("7a8fa0")]
const PLACES := [["warehouses", "Depot"], ["garages", "Garage"], ["fuels", "Petrol station"]]
const BLUE := Color("4a8fd8")
const GREY := Color("7a7f92")

# kept while the city is rebuilt for a test ride
static var dirty := false             ## changes not written to disk
static var past: Array = []           ## maps to go back to
static var future: Array = []
static var spot := Vector2(20, -20)
static var closeness := 5.0
static var yaw := PI / 4
static var flat := false             ## the drawn map instead of the city
static var again := false            ## come straight back after building

var game: Node
var map2 := MapView.new()
var map3 := CityView.new()
var map: MapView = map3
var swapping := false                 ## picking what goes in place of the chosen building
var _turning := false
var _late := true                     ## the city does not show the latest changes yet
var _late_houses := CollisionGrid.new()
var _models := {}                     ## look -> samples standing in the city
var _tall := {}                       ## the same: how high it is
var _where: Array = []                ## item on the map -> item in the city, or -1
var _hidden := {}                     ## houses out of sight
var _ribbons: MeshInstance3D
var _pending := false                 ## something that needs the city built again
var _over := []                       ## what is under the pointer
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
const BRUSH := [0.0, 8.0, 18.0, 36.0]  ## metres from the middle; 0 draws an outline instead
var brush := 2
var paint := []                       ## what the brush has covered since the button went down
var _last := Vector2.ZERO
var soil := "grass"                   ## kind of land being drawn
var _plots := {}                      ## land -> how it looks, for pieces the city does not have yet
var troubles: Array = []
var playable := true
var message := ""
var ask := ""                         ## question on screen: "reset", "keep" or "exit"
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
	for m in [map2, map3]:
		m.max_zoom = 24.0
		m.roam = true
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
	map3.yaw = yaw
	map3.frame = size
	map = map2 if flat else map3
	map.layout(_map_rect())
	map.zoom = closeness
	map.focus = spot
	map.layout(_map_rect())
	_check()

func _map_rect() -> Rect2:
	return Rect2(0, 0, size.x - SIDE, size.y)

func _spot(p: Vector2) -> Vector2:
	return map.to_world(p)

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
	if _late and not flat and not busy:
		_sync()
	if _name.has_focus() or ask != "":
		return
	var held := func(k: Key) -> int: return int(Input.is_physical_key_pressed(k) and not Input.is_key_pressed(KEY_CTRL))
	var d := Vector2(held.call(KEY_D) - held.call(KEY_A), held.call(KEY_S) - held.call(KEY_W)) + Vector2(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT)), int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	if d != Vector2.ZERO:
		map.focus += map.along(d.limit_length(1.0)) * 260.0 * dt / map.scale
		_moved()
	if not flat and not _turns():
		var t: int = held.call(KEY_E) - held.call(KEY_Q)
		if t != 0:
			_swing(t * 1.6 * dt)

## Whether Q and E turn a building rather than the view.
func _turns() -> bool:
	return tool == BUILD or not sel.is_empty() and sel[0] == "buildings"

func _swing(by: float) -> void:
	map3.yaw = wrapf(map3.yaw + by, -PI, PI)
	yaw = map3.yaw
	queue_redraw()

func _show_flat(on: bool) -> void:
	flat = on
	var from := map
	map = map2 if on else map3
	map.zoom = from.zoom
	map.focus = from.focus
	map.layout(_map_rect())
	_late = true
	_over = []
	game.view.visible = not on
	queue_redraw()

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
		"lands": return CityData.LANDS
	return CityData.BASINS

func _item():
	if not sel.is_empty() and sel[0] == "house":
		return city._houses[sel[1]]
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
	_late = true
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
	_late = true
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
	swapping = false
	_show_name()

func pick(what: String, i: int) -> void:
	_name.release_focus()
	sel = [what, i]
	vtx = -1
	swapping = false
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
	_name.position = Vector2(size.x - SIDE + 8, 80)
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
	for i in range(CityData.LANDS.size() - 1, -1, -1):
		if tool != WATER and Geometry2D.is_point_in_polygon(p, CityBuilder.points(CityData.LANDS[i][1])):
			return ["lands", i]
	if tool == WATER:
		for i in CityData.BASINS.size():
			var b: Array = CityData.BASINS[i]
			if p.distance_to(Vector2(b[0], b[1])) < b[2]:
				return ["basins", i]
	return []

## What the pointer is on. In the city that is whatever stands in front, not the ground behind it.
func pointed() -> Array:
	var p := _spot(mouse)
	if flat:
		var hit := under(p)
		if hit.is_empty() and map.zoom > 2.4:
			var h := city.house_at(p)
			if h >= 0 and not _hidden.has(h):
				return ["house", h]
		return hit
	for l in PLACES:
		for i in _list(l[0]).size():
			if map.to_map(_stands(l[0], i)).distance_to(mouse) < 8.0:
				return [l[0], i]
	var to := map3.toward()
	var u := Vector2(to.x, to.z).normalized()
	var rise := to.y / Vector2(to.x, to.z).length()
	var best := []
	var front := 0.0
	for i in CityData.BUILDINGS.size():
		if Landmarks.KINDS.has(CityData.BUILDINGS[i].kind):
			var k: Dictionary = Landmarks.KINDS[CityData.BUILDINGS[i].kind]
			if k.has("area") or k.has("life"):
				continue # flat: what stands on it comes first
			var q := Landmarks.plot(CityData.BUILDINGS[i], true)
			var d := _reach(p, u, _height(i) / rise, q[0], q[1], (q[2] as Vector2).max(Vector2.ONE * 0.6))
			if d > front:
				front = d
				best = ["buildings", i]
	var far := 60.0 / rise
	var mid := p + u * far * 0.5
	for id in _grid()._near(mid - (u * far * 0.5).abs() - Vector2.ONE * 9, mid + (u * far * 0.5).abs() + Vector2.ONE * 9):
		if _hidden.has(id) or city.item_houses.has(id):
			continue
		var h: Array = city._houses[id]
		var d := _reach(p, u, h[4] / rise, h[0], h[1].orthogonal(), Vector2(h[2], h[3]))
		if d > front:
			front = d
			best = ["house", id]
	if not best.is_empty() and best[0] == "house" and city.lot_houses.has(best[1]):
		var lot: Dictionary = city.lot_houses[best[1]]
		for l in PLACES:
			for i in _list(l[0]).size():
				if _list(l[0])[i].id == lot.id:
					return [l[0], i]
		return [] # homes and offices are not on the map file
	return best if not best.is_empty() else under(p)

## Depots are built on the nearest free lot: where this one stands, or the spot asked for.
func _stands(what: String, i: int) -> Vector2:
	var it: Dictionary = _list(what)[i]
	if not flat:
		for p in city.pois:
			if p.id == it.id and _print(p.data.at) == _print(it.at):
				return p.stop - p.out * 9.0
	return at_of(it)

## How far towards the camera the line from p leaves a box, 0 when it passes over or by.
static func _reach(p: Vector2, u: Vector2, far: float, c: Vector2, ax: Vector2, half: Vector2) -> float:
	var o := p - c
	var t0 := 0.0
	var t1 := far
	for k in 2:
		var a := ax if k == 0 else ax.orthogonal()
		var s := o.dot(a)
		var v := u.dot(a)
		if absf(v) < 0.0001:
			if absf(s) > half[k]:
				return 0.0
			continue
		var x := (-half[k] - s) / v
		var y := (half[k] - s) / v
		t0 = maxf(t0, minf(x, y))
		t1 = minf(t1, maxf(x, y))
	return maxf(0.01, t1) if t0 < t1 else 0.0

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
	return Geometry2D.is_point_in_polygon(p, CityBuilder.points(CityData.LIMITS)) or p.x < 1000.0 and p.y < 600.0 and p.y > -430.0 and p.x > 440.0 and FarBank.dry(p, 3.0) or Airport.LAND.has_point(p)

# ---------------------------------------------------------------- the real city
func _grid() -> CollisionGrid:
	if _late_houses.c.is_empty():
		for h in city._houses:
			_late_houses.add(h[0], h[1].orthogonal(), Vector2(h[2], h[3]) if h[4] > 0.0 else Vector2.ZERO)
	return _late_houses

func _height(i: int) -> float:
	if i < _where.size() and _where[i] >= 0:
		return city.tall_of(_where[i])
	return _tall.get(CityBuilder.form(CityData.BUILDINGS[i]), 2.5)

## Shows the map as it is now in the city: buildings that are new or changed as models
## of their own, those gone or in the way out of sight, and new streets and water as ribbons.
func _sync() -> void:
	_late = false
	var built := {}
	for i in city.items.size():
		var k: String = city.items[i].key
		if not built.has(k):
			built[k] = []
		built[k].append(i)
	_where = []
	var want := CityData.BUILDINGS.duplicate()
	if tool == BUILD and not flat and mouse.x < size.x - SIDE and not _pan and ask == "":
		var g := ghost.duplicate(true)
		_settle(g, _spot(mouse))
		want.append(g)
	var used := {}
	var houses := {}
	var left := {}
	for i in city.items.size():
		left[i] = true
	for i in want.size():
		var it: Dictionary = want[i]
		var k := CityBuilder.key(it) if Landmarks.KINDS.has(it.kind) else ""
		var at := -1
		if k == "" or i < CityData.BUILDINGS.size() and not built.get(k, []).is_empty():
			at = built[k].pop_back() if k != "" else -1
			left.erase(at)
		else:
			var f := CityBuilder.form(it)
			if not _models.has(f):
				_models[f] = []
			var n: int = used.get(f, 0)
			used[f] = n + 1
			if n >= _models[f].size():
				var m := city.sample(it)
				_tall[f] = (m as CityBuilder).tall_of(0)
				city.add_child(m)
				_models[f].append(m)
			var c := at_of(it)
			_models[f][n].transform = Transform3D(Basis(Vector3.UP, -deg_to_rad(it.get("turn", 0.0))), Vector3(c.x, Terrain.h(c), c.y))
			if not Landmarks.KINDS[it.kind].get("water", false):
				_clear(houses, Landmarks.plot(it, true))
		if i < CityData.BUILDINGS.size():
			_where.append(at)
	for f in _models.keys():
		while _models[f].size() > used.get(f, 0):
			_models[f].pop_back().queue_free()
		if _models[f].is_empty():
			_models.erase(f)
	for p in CityData.CLEARED:
		var h := city.house_at(Vector2(p[0], p[1]))
		if h >= 0:
			houses[h] = true
	var fresh := {}
	for i in CityData.LANDS.size():
		var k := Lands.key(CityData.LANDS[i])
		if not built.get(k, []).is_empty():
			left.erase(built[k].pop_back())
			continue
		fresh[k] = true
		if _drag != "" and sel == ["lands", i]:
			continue # the outline will do until it is let go
		if not _plots.has(k):
			_plots[k] = city.sample_land(i)
			city.add_child(_plots[k])
		var ground := Lands.shape(CityData.LANDS[i])
		if Lands.sound(ground):
			for h in city.houses_on(ground):
				houses[h] = true
	for k in _plots.keys():
		if not fresh.has(k):
			_plots[k].queue_free()
			_plots.erase(k)
	_lay_ribbons(houses)
	_pending = _pending or not fresh.is_empty() or left.keys().any(func(i): return city.items[i].key.begins_with("land "))
	_hidden = houses
	city.hide_things(houses, left)
	queue_redraw()

func _clear(houses: Dictionary, q: Array) -> void:
	for h in _grid().all_hits(q[0], q[1], q[2] - Vector2(0.1, 0.1)):
		if not city.item_houses.has(h):
			houses[h] = true

## Streets and lakes that are not in the city yet, and bare ground where one was.
func _lay_ribbons(houses: Dictionary) -> void:
	var k := MeshKit.new()
	var any := false
	var earth := Color("9a8f76")
	for w in [["roads", CityData.ROADS], ["lakes", CityData.LAKES]]:
		var was := {}
		for r in city.made[w[0]]:
			was[_print(r)] = r
		var now := {}
		for r in w[1]:
			now[_print(r)] = r
		for gone in [true, false]:
			for s in was if gone else now:
				if (now if gone else was).has(s):
					continue
				any = true
				var r: Array = was[s] if gone else now[s]
				if w[0] == "lakes":
					var c := Vector2(r[0], r[1])
					for i in 32:
						var a := c + Vector2.from_angle(TAU * i / 32.0) * Vector2(r[2], r[3])
						var b := c + Vector2.from_angle(TAU * (i + 1) / 32.0) * Vector2(r[2], r[3])
						k.tri(CityBuilder.v3(c, 0.24), CityBuilder.v3(a, 0.24), CityBuilder.v3(b, 0.24), Vector3.UP, earth if gone else Color("3f7f96"))
					if not gone:
						_clear(houses, [c, Vector2.RIGHT, Vector2(r[2], r[3]) * 0.8])
					continue
				var pts := points_of(r)
				var half: float = RoadGraph.HALF[r[1]]
				var walk: float = half + RoadGraph.WALK[r[1]]
				for i in pts.size() - 1:
					if gone:
						_strip(k, pts[i], pts[i + 1], walk, 0.2, earth)
					else:
						_strip(k, pts[i], pts[i + 1], walk, 0.22, Color("a39a8c"))
						_strip(k, pts[i], pts[i + 1], half, 0.26, Color("55585e"))
						var d := pts[i + 1] - pts[i]
						if d.length() > 0.1:
							_clear(houses, [(pts[i] + pts[i + 1]) * 0.5, d.normalized(), Vector2(d.length() * 0.5, walk)])
	if _ribbons == null:
		_ribbons = MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		_ribbons.material_override = m
		city.add_child(_ribbons)
	_ribbons.visible = any
	if any:
		_ribbons.mesh = k.build()
	_pending = any
	for l in ["warehouses", "garages", "fuels", "basins"]:
		_pending = _pending or _print(city.made[l]) != _print(_list(l))
	for i in _where.size():
		if _where[i] < 0 and Landmarks.KINDS.has(CityData.BUILDINGS[i].kind) and Landmarks.KINDS[CityData.BUILDINGS[i].kind].has("life"):
			_pending = true
	for h in houses:
		_pending = _pending or city.lot_houses.has(h)

## Numbers from a file are all floats, so 3 and 3.0 have to look alike.
static func _print(x) -> String:
	return JSON.stringify(x).replace(".0,", ",").replace(".0]", "]")

static func _strip(k: MeshKit, a: Vector2, b: Vector2, half: float, y: float, col: Color) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 8.0))
	var r := (b - a).normalized().orthogonal() * half
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		k.quad(CityBuilder.v3(p - r, y + Terrain.h(p)), CityBuilder.v3(q - r, y + Terrain.h(q)), CityBuilder.v3(q + r, y + Terrain.h(q)), CityBuilder.v3(p + r, y + Terrain.h(p)), Vector3.UP, col)

## An ordinary house becomes one of the map's own, so that it can be moved and changed.
func adopt(h: int) -> void:
	var was: Array = city._houses[h]
	var it := {"kind": "tube", "at": [snappedf(was[0].x, 0.01), snappedf(was[0].y, 0.01)], "turn": snappedf(rad_to_deg(atan2(-was[1].x, was[1].y)), 0.1),
		"w": snappedf(was[2] * 2.0, 0.01), "d": snappedf(was[3] * 2.0, 0.01), "floors": maxi(1, roundi(was[4] / 3.3)), "over": true}
	if was.size() > 6:
		it.floors = was[7]
		it.look = was[8]
		it.alley = was[9]
		for k in Landmarks.KINDS:
			if Landmarks.KINDS[k].get("style", -1) == was[6]:
				it.kind = k
	CityData.CLEARED.append([snappedf(was[0].x, 0.01), snappedf(was[0].y, 0.01)])
	CityData.BUILDINGS.append(it)
	pick("buildings", CityData.BUILDINGS.size() - 1)

## Puts another kind of building where the chosen one stands.
func swap_for(what: String) -> void:
	if sel.is_empty() or not sel[0] in ["buildings", "house"]:
		return
	begin()
	if sel[0] == "house":
		adopt(sel[1])
	var it: Dictionary = _item()
	var k: Dictionary = Landmarks.KINDS[what]
	var both: bool = k.has("style") and Landmarks.KINDS[it.kind].has("style")
	var front: Vector2 = at_of(it) + Vector2.DOWN.rotated(deg_to_rad(it.get("turn", 0.0))) * Landmarks.plot(it, true)[2].y
	it.kind = what
	it.over = true
	it.seed = randi()
	for x in ["look", "alley", "w", "d", "floors"]:
		it.erase(x)
	for x in ["w", "d", "floors"]:
		if k.has(x):
			it[x] = k[x]
	if both or not k.has("life"): # the front stays on the street, whatever the depth
		it.scale = 1.0
		var foot := Landmarks.plot(it, true)
		var c: Vector2 = front - Vector2.DOWN.rotated(deg_to_rad(it.get("turn", 0.0))) * foot[2].y - (foot[0] - at_of(it))
		it.at = [snappedf(c.x, 0.1), snappedf(c.y, 0.1)]
	end()
	swapping = true

func _choose_kind(k: String) -> void:
	kind = k
	if swapping:
		swap_for(k)
	else:
		_new_ghost()

# ---------------------------------------------------------------- buildings
func _new_ghost() -> void:
	_late = true
	var k: Dictionary = Landmarks.KINDS[kind]
	ghost = {"kind": kind, "at": [0.0, 0.0], "turn": ghost.get("turn", 0.0), "scale": 1.0, "over": true, "seed": randi()}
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
		_late = true
	elif not sel.is_empty() and sel[0] == "buildings":
		begin()
		_item().turn = fposmod(_item().get("turn", 0.0) + deg + 180.0, 360.0) - 180.0
		end()
	queue_redraw()

func remove() -> void:
	if sel.is_empty():
		return
	var it = _item()
	if sel[0] == "house":
		begin()
		CityData.CLEARED.append([snappedf(it[0].x, 0.01), snappedf(it[0].y, 0.01)])
		_pick_nothing()
		end()
		return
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
	elif sel[0] == "lands":
		if vtx >= 0 and it[1].size() > 6:
			begin()
			it[1].remove_at(vtx * 2)
			it[1].remove_at(vtx * 2)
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

## The fewest points that keep a line drawn by hand within `slack` metres.
static func _smooth(p: PackedVector2Array, slack: float) -> PackedVector2Array:
	if p.size() < 3:
		return p
	var at := 0
	var most := slack
	for i in range(1, p.size() - 1):
		var d := p[i].distance_to(Geometry2D.get_closest_point_to_segment(p[i], p[0], p[-1]))
		if d > most:
			most = d
			at = i
	if at == 0:
		return PackedVector2Array([p[0], p[-1]])
	var out := _smooth(p.slice(0, at + 1), slack)
	out.append_array(_smooth(p.slice(at), slack).slice(1))
	return out

## Covers the ground between two places with the round brush.
func _dab(a: Vector2, z: Vector2) -> void:
	_last = z
	var round := PackedVector2Array()
	for p in [a, z]:
		for i in 20:
			round.append(p + Vector2.from_angle(TAU * i / 20.0) * BRUSH[brush])
	var hull := Geometry2D.convex_hull(round)
	hull.remove_at(hull.size() - 1)
	paint = _blend(paint, hull)

## Adds a shape to some others, making one of those it touches. Holes fill up.
static func _blend(shapes: Array, add: PackedVector2Array) -> Array:
	var out := []
	if Geometry2D.is_polygon_clockwise(add):
		add.reverse()
	for q in shapes:
		var both := Geometry2D.merge_polygons(add, q).filter(func(r): return not Geometry2D.is_polygon_clockwise(r))
		if both.size() == 1:
			add = both[0]
		else:
			out.append(q)
	out.append(add)
	return out

## The same outline with far fewer points.
static func _ease_ring(p: PackedVector2Array, slack: float) -> PackedVector2Array:
	var far := 0
	for i in p.size():
		if p[i].distance_to(p[0]) > p[far].distance_to(p[0]):
			far = i
	var one := _smooth(p.slice(0, far + 1), slack)
	var rest := p.slice(far)
	rest.append(p[0])
	one.append_array(_smooth(rest, slack).slice(1, -1))
	return one

func _add_land(p: PackedVector2Array) -> void:
	var line := []
	for q in p:
		line.append_array([snappedf(q.x, 0.1), snappedf(q.y, 0.1)])
	CityData.LANDS.append([soil, line])

## Turns what was painted into land. It joins land of the same kind that it touches;
## with nothing picked ("") it rubs land out.
func finish_paint() -> void:
	var done := paint
	paint = []
	queue_redraw()
	begin()
	var kept := []
	for l in CityData.LANDS:
		var p := Lands.shape(l)
		var met := done.any(func(q): return not Geometry2D.intersect_polygons(p, q).is_empty())
		if met and soil == "":
			var parts := [p]
			for q in done:
				parts = Lands._carve(parts, q)
			for q in parts:
				if Lands.sound(q):
					var line := []
					for v in q:
						line.append_array([snappedf(v.x, 0.1), snappedf(v.y, 0.1)])
					kept.append([l[0], line])
		elif met and l[0] == soil:
			done = _blend(done, p)
		else:
			kept.append(l)
	CityData.LANDS = kept
	var fresh := []
	if soil != "":
		for p in done:
			var q := _ease_ring(p, 0.5 + BRUSH[brush] * 0.03)
			if Lands.sound(q):
				_add_land(q)
				fresh.append(CityData.LANDS.size() - 1)
	end()
	if soil == "":
		say("Rubbed out")
	elif soil == "rice" and not fresh.is_empty():
		_sync()
		var n := 0
		for i in fresh:
			var k := Lands.key(CityData.LANDS[i])
			n += _plots[k].fields.size() if _plots.has(k) else 0
		if n > 0:
			say("%d rice field%s laid out" % [n, "" if n == 1 else "s"])
		else:
			_sync_note(fresh[0])
	elif not fresh.is_empty():
		say("%s painted" % Lands.KINDS[soil].name)

func finish_land() -> void:
	_drag = ""
	var p := draft.duplicate()
	draft.clear()
	queue_redraw()
	if p.size() > 12:
		p = _smooth(p, 1.6)
	if p.size() < 3:
		say("Land needs at least three corners")
		return
	if not Lands.sound(p):
		say("Too small, or its sides cross: draw it again")
		return
	begin()
	var flat_list := []
	for q in p:
		flat_list.append_array([q.x, q.y])
	CityData.LANDS.append([soil, flat_list])
	end()
	_sync_note(CityData.LANDS.size() - 1)

## Rice needs room: small or narrow land stays grass.
func _sync_note(i: int, what := "%s added") -> void:
	var l: Array = CityData.LANDS[i]
	if l[0] == "rice" and Lands.pieces(game.graph, l, []).all(func(p): return FarBank.area(p) < FarBank.FIELD_LEAST):
		say("Too small for rice (%d m² at least): it stays grass" % FarBank.FIELD_LEAST)
	elif l[0] == "rice" and not Lands.level(Lands.shape(l)):
		say("Rice grows only on the flat: the slope stays grass")
	else:
		say(what % Lands.KINDS[l[0]].name)

func finish_road() -> void:
	if tool == LAND:
		finish_land()
		return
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
			map.focus -= _spot(mouse) - _spot(mouse - e.relative)
			_moved()
		elif _turning:
			_swing(-e.relative.x * 0.01)
		elif _drag != "":
			_dragging(_spot(mouse))
			_late = true
		elif tool == BUILD:
			_late = true
		elif tool == SELECT:
			_over = pointed() if mouse.x < size.x - SIDE and ask == "" else []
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
				if e.double_click and draft.size() >= 2 and (tool == ROAD or draft.size() > 2):
					finish_road()
				else:
					_press(_spot(mouse))
			elif _drag == "paint":
				_drag = ""
				finish_paint()
			elif _drag == "draw":
				_drag = ""
				if draft.size() > _pressed_at.x + 3: # drawn in one go
					finish_land()
			elif _drag != "":
				_drag = ""
				_late = true
				end()
		MOUSE_BUTTON_RIGHT:
			if e.pressed and tool in [ROAD, LAND] and not draft.is_empty():
				finish_road()
			else:
				_pan = e.pressed and over
		MOUSE_BUTTON_MIDDLE:
			if flat:
				_pan = e.pressed and over
			else:
				_turning = e.pressed and over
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
		LAND:
			if not inside(p):
				say("That is outside the city")
				return
			if brush > 0:
				paint = []
				_drag = "paint"
				_dab(p, p)
				return
			if draft.size() > 2 and map.to_map(draft[0]).distance_to(mouse) < 8.0:
				finish_land()
				return
			if draft.is_empty() or draft[-1].distance_to(p) > 1.5:
				draft.append((p * 2.0).round() * 0.5)
			_drag = "draw"
			_pressed_at = Vector2(draft.size(), 0)
		BUILD:
			if not inside(p):
				say("That is outside the city")
				return
			begin()
			_settle(ghost, p)
			CityData.BUILDINGS.append(ghost.duplicate(true))
			end()
			_new_ghost()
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
	if not sel.is_empty() and sel[0] == "lands":
		var pts := CityBuilder.points(_item()[1])
		for k in pts.size():
			if map.to_map(pts[k]).distance_to(mouse) < 6.0:
				vtx = k
				return ["point"]
		for k in pts.size():
			var next := pts[(k + 1) % pts.size()]
			if map.to_map((pts[k] + next) * 0.5).distance_to(mouse) < 5.0 and map.to_map(pts[k]).distance_to(map.to_map(next)) > 24.0:
				begin()
				_item()[1].insert(k * 2 + 2, (pts[k].y + next.y) * 0.5)
				_item()[1].insert(k * 2 + 2, (pts[k].x + next.x) * 0.5)
				vtx = k + 1
				return ["point"]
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
	return pointed()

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
	if sel[0] == "house":
		begin()
		_drag = "house"
		_grab = p - _item()[0]
	elif sel[0] == "roads":
		if same and not locked(_item()):
			begin()
			_drag = "road"
			_grab = p
	elif sel[0] == "lands":
		if same:
			begin()
			_drag = "land"
			_grab = p
	else:
		begin()
		_drag = "thing"
		var it = _item()
		_grab = p - (at_of(it) if it is Dictionary else Vector2(it[0], it[1]))

func _dragging(p: Vector2) -> void:
	if _drag == "paint":
		if inside(p) and p.distance_to(_last) > BRUSH[brush] * 0.25:
			_dab(_last, p)
		return
	if _drag == "draw": # by hand: a point every few pixels
		if inside(p) and map.to_map(draft[-1]).distance_to(mouse) > 7.0:
			draft.append((p * 2.0).round() * 0.5)
		return
	if _pressed_at != Vector2.INF:
		if mouse.distance_to(_pressed_at) < 3.0:
			return # a click, not a drag
		_pressed_at = Vector2.INF
		if _drag == "house":
			adopt(sel[1])
			_drag = "thing"
		if _drag == "thing" and sel[0] == "buildings": # it keeps its looks, and leaves its new neighbours alone
			_item().seed = CityBuilder.dice(_item())
			_item().over = true
	var it = _item()
	match _drag:
		"point" when sel[0] == "lands":
			if inside(p):
				it[1][vtx * 2] = snappedf(p.x, 0.5)
				it[1][vtx * 2 + 1] = snappedf(p.y, 0.5)
		"land":
			var d := (p - _grab).round()
			if d != Vector2.ZERO and Array(CityBuilder.points(it[1])).all(func(q): return inside(q + d)):
				for k in it[1].size():
					it[1][k] += d[k % 2]
				_grab += d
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
		KEY_R:
			if not sel.is_empty() and sel[0] in ["buildings", "house"]:
				swapping = not swapping
		KEY_TAB:
			_show_flat(not flat)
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
				_use(SELECT)
			elif swapping:
				swapping = false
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
	if what == "title":
		_sync()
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
		"first":
			begin()
			CityData.apply(CityData.built_in())
			_pick_nothing()
			end()
			say("Built-in city restored. Undo brings yours back")
		"keep":
			if save():
				if CityData.write(CityData.current(), CityData.original):
					say("Saved. This is the original map now")
				else:
					say("Saved, but the original could not be written")

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	fresh()
	map.layout(_map_rect())
	map3.frame = size
	if flat:
		_draw_map()
	else:
		_draw_city()
	_draw_bar()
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
		text_mid(Vector2(cx, 130), {"reset": "Go back to which map?" if CityData.has_original() else "Go back to the original map?", "keep": "Save, and make this the original map?"}.get(ask, "Save your changes to the map?"))
		if ask == "keep":
			button(Rect2(cx - 110, 156, 105, 20), "Make original", _answer.bind("keep"))
			button(Rect2(cx + 5, 156, 105, 20), "Cancel", func(): ask = "", true, GREY)
		elif ask == "reset" and CityData.has_original():
			button(Rect2(cx - 165, 156, 105, 20), "My original", _answer.bind("reset"), true, Color("d85545"))
			button(Rect2(cx - 52, 156, 105, 20), "Built-in city", _answer.bind("first"), true, Color("d85545"))
			button(Rect2(cx + 60, 156, 105, 20), "Keep mine", func(): ask = "")
		elif ask == "reset":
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

func _draw_bar() -> void:
	button(Rect2(6, 6, 74, 18), "Flat map" if not flat else "Real city", _show_flat.bind(not flat), true, BLUE)
	if not flat:
		button(Rect2(84, 6, 20, 18), "<", _swing.bind(-PI / 4), true, GREY)
		button(Rect2(106, 6, 20, 18), ">", _swing.bind(PI / 4), true, GREY)
		if _pending:
			button(Rect2(132, 6, 96, 18), "Build the city", _go.bind("again"), playable, Color("c98a2e"))

## A see-through box round something that stands in the city.
func _draw_box(q: Array, tall: float, col: Color, wide := 1.0) -> void:
	var u: Vector2 = q[1] * q[2].x
	var v: Vector2 = q[1].orthogonal() * q[2].y
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	for c: Vector2 in [q[0] - u - v, q[0] + u - v, q[0] + u + v, q[0] - u + v]:
		low.append(map3.lift(c, 0.0))
		high.append(map3.lift(c, tall))
	_outline(low, col, wide)
	if tall > 0.5:
		_outline(high, col, wide)
		for i in 4:
			draw_line(low[i], high[i], col, wide)

func _draw_street(r: Array, col: Color, wide := 1.0) -> void:
	var pts := points_of(r)
	for k in pts.size() - 1:
		var side: Vector2 = (pts[k + 1] - pts[k]).normalized().orthogonal() * RoadGraph.HALF[r[1]]
		for s: float in [-1.0, 1.0]:
			map.seg(self, pts[k] + side * s, pts[k + 1] + side * s, col, wide)

func _mark(what: Array, col: Color, wide: float) -> void:
	match what[0]:
		"roads":
			_draw_street(CityData.ROADS[what[1]], col, wide)
		"buildings":
			_draw_box(Landmarks.plot(CityData.BUILDINGS[what[1]], true), _height(what[1]), col, wide)
		"house":
			var h: Array = city._houses[what[1]]
			_draw_box([h[0], h[1].orthogonal(), Vector2(h[2], h[3])], h[4], col, wide)
		"lands":
			_outline(_edge(CityBuilder.points(CityData.LANDS[what[1]][1])), col, wide)
		"lakes":
			var l: Array = CityData.LAKES[what[1]]
			_outline(_oval(Vector2(l[0], l[1]), Vector2(l[2], l[3])), col, wide)

func _edge(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		out.append(map.to_map(q))
	return out

func _valid(what: Array) -> bool:
	return not what.is_empty() and what[1] >= 0 and (what[1] < city._houses.size() if what[0] == "house" else what[1] < _list(what[0]).size())

func called(what: Array) -> String:
	match what[0]:
		"house": return "House"
		"buildings": return Landmarks.KINDS[CityData.BUILDINGS[what[1]].kind].name if Landmarks.KINDS.has(CityData.BUILDINGS[what[1]].kind) else "?"
		"roads": return CityData.ROADS[what[1]][0]
		"lakes": return "Lake"
		"lands": return Lands.KINDS[CityData.LANDS[what[1]][0]].name
		"basins": return "Flood zone"
	return _list(what[0])[what[1]].name

func _draw_city() -> void:
	var seen := Rect2(_spot(map.rect.position), Vector2.ZERO)
	for c in [Vector2(map.rect.end.x, 0), map.rect.end, Vector2(0, map.rect.end.y)]:
		seen = seen.expand(_spot(c))
	for t in troubles:
		if t[1] >= 0 and _valid([t[0], t[1]]):
			_mark([t[0], t[1]], RED, 2.0)
	for i in CityData.BUILDINGS.size(): # people at play only turn up once the city is built
		var b: Dictionary = CityData.BUILDINGS[i]
		if Landmarks.KINDS.has(b.kind) and Landmarks.KINDS[b.kind].has("life") and seen.has_point(at_of(b)) and map.zoom > 3.0:
			_draw_box(Landmarks.plot(b, true), 0.0, GROUP_COL[Landmarks.GROUPS.find(Landmarks.KINDS[b.kind].group)])
	_draw_basins()
	_labels(seen)
	_draw_places()
	if _valid(_over) and _over != sel and _drag == "" and not _pan and tool == SELECT and mouse.x < map.rect.end.x and ask == "":
		_mark(_over, Color(TEXT, 0.8), 1.0)
		shadow_text(mouse + Vector2(10, -14), called(_over), TEXT)
	if _valid(sel):
		_mark(sel, GOLD, 2.0)
	_draw_handles()
	_draw_new()

func _draw_map() -> void:
	var area := map.rect
	var seen := Rect2(_spot(area.position), area.size / map.scale).grow(30.0)
	draw_rect(area, Color("23262b"))
	draw_colored_polygon(PackedVector2Array(Array(CityBuilder.points(CityData.LIMITS)).map(func(p): return map.to_map(p))), Color("30343a"))
	map._area(self, MapView.river(), Color("5a4238"))
	map.country(self, Color("2c382c"))
	for l in CityData.LANDS:
		if Lands.KINDS.has(l[0]):
			map._area(self, Lands.shape(l), Lands.KINDS[l[0]].color.darkened(0.45))
	if not sel.is_empty() and sel[0] == "lands":
		_mark(sel, GOLD, 2.0)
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
	_draw_basins()
	if not sel.is_empty() and sel[0] == "lakes":
		_outline(_oval(Vector2(_item()[0], _item()[1]), Vector2(_item()[2], _item()[3])), GOLD, 2.0)
	if not sel.is_empty() and sel[0] == "house":
		_outline(_corners([_item()[0], _item()[1].orthogonal(), Vector2(_item()[2], _item()[3])]), GOLD, 2.0)
	_labels(seen)
	_draw_places()
	_draw_handles()
	_draw_new()

func _draw_basins() -> void:
	if tool == WATER or not sel.is_empty() and sel[0] == "basins":
		for i in CityData.BASINS.size():
			var b: Array = CityData.BASINS[i]
			_outline(_oval(Vector2(b[0], b[1]), Vector2(b[2], b[2])), GOLD if sel == ["basins", i] else MapView.WATER, 1.0)

func _draw_places() -> void:
	for l in PLACES:
		var k: String = {"warehouses": "warehouse", "garages": "garage", "fuels": "fuel"}[l[0]]
		for i in _list(l[0]).size():
			var p := map.to_map(_stands(l[0], i)).floor()
			if sel == [l[0], i]:
				draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 18)), GOLD, false, 1.0)
			if map.rect.has_point(p):
				place_badge(p, k, MapView.POI_COL[k])

func _draw_handles() -> void:
	if not sel.is_empty() and sel[0] == "lands":
		var e := _edge(CityBuilder.points(_item()[1]))
		for k in e.size():
			var n := e[(k + 1) % e.size()]
			if e[k].distance_to(n) > 24.0:
				draw_rect(Rect2(((e[k] + n) * 0.5).floor() - Vector2(2, 2), Vector2(4, 4)), TEXT, false, 1.0)
			draw_rect(Rect2(e[k].floor() - Vector2(4, 4), Vector2(8, 8)), INK)
			draw_rect(Rect2(e[k].floor() - Vector2(3, 3), Vector2(6, 6)), LIME if k == vtx else TEXT)
	if not sel.is_empty() and sel[0] == "roads" and not locked(_item()):
		var pts := points_of(_item())
		for k in pts.size():
			var p := map.to_map(pts[k]).floor()
			if k + 1 < pts.size() and pts[k].distance_to(pts[k + 1]) * map.scale > 24.0:
				draw_rect(Rect2(map.to_map((pts[k] + pts[k + 1]) * 0.5).floor() - Vector2(2, 2), Vector2(4, 4)), TEXT, false, 1.0)
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), INK)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), LIME if k == vtx else TEXT)

func _draw_new() -> void:
	if mouse.x >= map.rect.end.x or ask != "" or _pan:
		return
	var m := _spot(mouse)
	if tool == ROAD:
		var q := _join(m)
		var pts := draft.duplicate()
		pts.append(q)
		for k in pts.size() - 1:
			if flat:
				map.seg(self, pts[k], pts[k + 1], LIME, maxf(2.0, RoadGraph.HALF[road_type] * 2.0 * map.scale))
			elif pts[k].distance_to(pts[k + 1]) > 0.5:
				var r: Vector2 = (pts[k + 1] - pts[k]).normalized().orthogonal() * RoadGraph.HALF[road_type]
				draw_colored_polygon(PackedVector2Array([map.to_map(pts[k] - r), map.to_map(pts[k + 1] - r), map.to_map(pts[k + 1] + r), map.to_map(pts[k] + r)]), Color(LIME, 0.6))
		for p in pts:
			draw_rect(Rect2(map.to_map(p).floor() - Vector2(2, 2), Vector2(5, 5)), TEXT)
		if draft.size() > 0:
			shadow_text(mouse + Vector2(10, -14), "%d m" % draft[-1].distance_to(q), GOLD)
	elif tool == LAND and brush > 0:
		var tone: Color = Lands.KINDS[soil].color.lightened(0.2) if soil != "" else RED
		for p in paint:
			var e := _edge(p)
			if not Geometry2D.triangulate_polygon(e).is_empty():
				draw_colored_polygon(e, Color(tone, 0.55))
			_outline(e, TEXT, 1.0)
		var ring := PackedVector2Array()
		for i in 28:
			ring.append(m + Vector2.from_angle(TAU * i / 28.0) * BRUSH[brush])
		_outline(_edge(ring), LIME if soil != "" else RED, 1.0)
	elif tool == LAND:
		var e := _edge(draft)
		if _drag == "":
			e.append(mouse)
		var col: Color = Lands.KINDS[soil].color.lightened(0.2)
		if e.size() > 2 and not Geometry2D.triangulate_polygon(e).is_empty():
			draw_colored_polygon(e, Color(col, 0.5))
		for k in e.size() - 1:
			draw_line(e[k], e[k + 1], LIME, 1.0)
		if draft.size() > 0:
			draw_rect(Rect2(e[0].floor() - Vector2(3, 3), Vector2(7, 7)), LIME)
	elif tool == BUILD:
		var b := ghost.duplicate(true)
		_settle(b, m)
		if flat:
			_draw_plot(b, Color(LIME if inside(m) else RED, 0.5), GREEN, 1.0)
		else:
			_draw_box(Landmarks.plot(b, true), _tall.get(CityBuilder.form(b), 2.0), LIME if inside(m) else RED)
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
	_late = true
	_over = []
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
	var w := floorf((SIDE - 8) / 3)
	for i in 6:
		button(Rect2(x + 5 + (i % 3) * w, 4 + (i / 3) * 19, w - 1, 18), TOOLS[i], _use.bind(i), true, GREEN if i == tool else GREY)
	var y := 46.0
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
		LAND:
			text(Vector2(x + 8, y), "Land", GOLD)
			y = _kinds_of_land(y + 18, soil, func(k): soil = k)
			button(Rect2(x + 8 + floorf((SIDE - 14) / 2), y - 22, floorf((SIDE - 14) / 2) - 2, 16), "Rub out", func():
				soil = ""
				brush = maxi(1, brush), true, RED if soil == "" else GREY)
			text(Vector2(x + 8, y), "Brush", GOLD)
			y = _chips(["Outline", "Small", "Medium", "Large"], brush, y + 18, func(i):
				brush = i
				draft.clear()
				soil = "grass" if i == 0 and soil == "" else soil, 2)
			if brush == 0:
				y = _note(y, ["Hold and draw round an area,", "or click its corners.", "First corner or Enter: done."])
			elif soil == "rice":
				y = _note(y, ["Hold and paint a large area.", "It is split into fields for", "you; edges become grass."])
			elif soil == "":
				y = _note(y, ["Hold and paint to take", "land away again."])
			else:
				y = _note(y, ["Hold and paint. It joins", "land of the same kind."])
			y = _note(y - 4, ["Houses on it make way.", "Roads and buildings stay."])
			if draft.size() > 2:
				button(Rect2(x + 8, y, SIDE - 16, 18), "Finish land", finish_land)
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

func _kinds_of_land(y: float, now: String, choose: Callable) -> float:
	var all := Lands.KINDS.keys()
	return _chips(all.map(func(k): return Lands.KINDS[k].name), all.find(now), y, func(i): choose.call(all[i]), 2)

func _snap_button(x: float, y: float) -> void:
	button(Rect2(x + 8, y, SIDE - 16, 18), "Snap to roads: " + ("on" if snap else "off"), func(): snap = not snap, true, GREY)

func _panel_build(x: float, y: float) -> void:
	var tight := 12.0 if Landmarks.KINDS.values().filter(func(k): return k.group == Landmarks.GROUPS[group]).size() > 9 else 13.0
	y = _chips(["Houses", "Ba Đình", "Sights", "Temples", "Parks", "Life", "Stalls", "Objects"], group, y, func(i):
		group = i
		for k in Landmarks.KINDS:
			if Landmarks.KINDS[k].group == Landmarks.GROUPS[i]:
				if not swapping:
					kind = k
					_new_ghost()
				break, 4)
	for k in Landmarks.KINDS:
		if Landmarks.KINDS[k].group != Landmarks.GROUPS[group]:
			continue
		var r := Rect2(x + 6, y, SIDE - 12, tight)
		if hit(r, _choose_kind.bind(k)):
			draw_rect(r, PANEL2)
		if k == (_item().kind if swapping and sel[0] == "buildings" else "" if swapping else kind):
			draw_rect(r, GREEN.darkened(0.45))
		text(Vector2(x + 10, y - 1), Landmarks.KINDS[k].name, TEXT if k == kind else DIM)
		y += tight
	if swapping:
		button(Rect2(x + 8, minf(y + 5, size.y - 108), SIDE - 16, 18), "Done  [R]", func(): swapping = false)
		return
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
		y = _note(y + 17, ["Click something to change it.", "Drag it to move it.", "WASD or right-drag: move", "Q/E or middle-drag: turn", "Wheel: zoom   Tab: flat map", "R: replace   Del: remove", "Ctrl+Z/Y: undo, redo"])
		button(Rect2(x + 8, y, wide, 18), "Original map...", func(): ask = "reset", true, GREY)
		button(Rect2(x + 8, y + 20, wide, 18), "Make this the original", func(): ask = "keep", playable, GREY)
		y += 44
		for t in troubles.slice(0, int((size.y - 90 - y) / 13)):
			var r := Rect2(x + 4, y, SIDE - 8, 13)
			if hit(r, _show_trouble.bind(t)):
				draw_rect(r, PANEL2)
			text(Vector2(x + 8, y - 1), fit(t[2], SIDE - 18), RED)
			y += 13
		return
	if swapping:
		text(Vector2(x + 8, y), "Replace with", GOLD)
		_panel_build(x, y + 16)
		return
	var it = _item()
	match sel[0]:
		"house":
			text(Vector2(x + 8, y), "House", GOLD)
			y = _note(y + 17, ["%d floors, %.1f x %.1f m" % [maxi(1, roundi(it[4] / 3.3)), it[2] * 2, it[3] * 2], "Drag it to move it."])
			button(Rect2(x + 8, y, wide, 18), "Replace...  [R]", func(): swapping = true)
			button(Rect2(x + 8, y + 20, wide, 18), "Change size", func():
				begin()
				adopt(sel[1])
				end(), true, GREY)
			button(Rect2(x + 8, y + 40, wide, 18), "Remove  [Del]", remove, true, Color("d85545"))
		"roads":
			text(Vector2(x + 8, y), "Road", GOLD)
			text(Vector2(x + 8, y + 16), "Name", DIM)
			y = 104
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
			button(Rect2(x + 8, y + 84, wide, 18), "Replace...  [R]", func(): swapping = true)
			button(Rect2(x + 8, y + 4, wide, 18), "Face the road", func():
				begin()
				if not face_road(it, 40.0):
					say("No road close enough")
				end(), true, GREY)
			_snap_button(x, y + 24)
			button(Rect2(x + 8, y + 44, wide, 18), "Copy  [Ctrl+D]", copy, true, GREY)
			button(Rect2(x + 8, y + 64, wide, 18), "Delete  [Del]", remove, true, Color("d85545"))
		"lands":
			text(Vector2(x + 8, y), "Land, %d m²" % FarBank.area(CityBuilder.points(it[1])), GOLD)
			y = _kinds_of_land(y + 18, it[0], func(k):
				begin()
				it[0] = k
				end()
				_sync_note(sel[1], "Changed to %s"))
			y = _note(y, ["Drag a corner to reshape it,", "small squares add one,", "the middle moves it all."])
			button(Rect2(x + 8, y, wide, 18), "Delete corner  [Del]" if vtx >= 0 and it[1].size() > 6 else "Delete land  [Del]", remove, true, Color("d85545"))
		"lakes", "basins":
			text(Vector2(x + 8, y), "Lake" if sel[0] == "lakes" else "Flood zone", GOLD)
			_panel_water(x, y + 20)
		_:
			text(Vector2(x + 8, y), {"warehouses": "Depot", "garages": "Garage", "fuels": "Petrol station"}[sel[0]], GOLD)
			text(Vector2(x + 8, y + 16), "Name", DIM)
			y = _note(104, ["Built on the nearest free", "spot along a street."])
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
