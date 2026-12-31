extends "res://tests/bot.gd"

const PORT := Vector2(143, -804)   ## where the airport can be moved to
const NEXT := 6                        ## the bridges there are, so the one drawn here comes after them
## Drives the map editor with real clicks and keys: --bot --edit [--shots=dir].
## The city is rebuilt half way, so the progress lives in static variables.

const TEMP := "user://test_map.json"
const OWN := "user://test_original.json"
static var phase := 0
static var snaps := 0
static var stop_at := Vector2.ZERO
static var street := []               ## houses that must not change when the city is built again

func _ready() -> void:
	shots = opt("shots", "")
	GS.saving = false
	CityData.file = TEMP
	CityData.original = OWN
	_shot_n = snaps
	[_city, _rebuilt, _second, _third][phase].call_deferred()

func _process(_dt: float) -> void:
	pass

func _physics_process(_dt: float) -> void:
	pass

func _press(ui: PixelUI, label: String) -> void:
	await _frames(2)
	if not ui.labels.has(label):
		_expect(false, "there is a button '%s' among %s" % [label, ui.labels.keys()])
		return
	await _mouse(ui.labels[label].get_center(), true, true)

func _at(p: Vector2) -> Vector2:
	return game.editor.map.to_map(p)

func _look(p: Vector2, zoom: float) -> void:
	game.editor.map.focus = p
	game.editor.map.zoom = zoom
	game.editor._moved()
	await _frames(2)

func _combo(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.ctrl_pressed = true
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)

## Where a thing shows in the 3D view, half way up.
func _on(p: Vector2, y := 0.0) -> Vector2:
	return game.editor.map3.lift(p, y)

## The middle of the new bridge on the screen, up on its deck.
func map3_mid(ed: MapEditor) -> Vector2:
	var e: RoadGraph.Edge = ed.net.spans[NEXT]
	return ed.map3.lift(e.at(e.length * 0.5), e.lift(e.length * 0.5))

func _drawn(h: int) -> bool: # whether a house is in the city right now
	return not game.city._away.has(h)

## Every row of rice in the countryside as it is now.
func _crop() -> int:
	return hash(game.city._b.rice.nodes.map(func(n): return range(n.multimesh.instance_count).map(func(i): return n.multimesh.get_instance_transform(i))))

func _city() -> void:
	await _frames(20)
	await _press(game.menus, "Map editor")
	var ed: MapEditor = game.editor
	var city: CityBuilder = game.city
	_expect(ed.visible and game.view.visible and not MapEditor.flat, "the editor opens in the real city")
	await _snap("city")
	var was := _on(Vector2(40, -150))
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 3)
	_expect(ed.map.zoom > 7.0, "the wheel zooms in (%.1f)" % ed.map.zoom)
	var spun: float = ed.map3.yaw
	await _press(ed, ">")
	_expect(absf(wrapf(ed.map3.yaw - spun, -PI, PI) - PI / 4) < 0.01 and was != _on(Vector2(40, -150)), "the view turns")
	await _press(ed, "<")
	# pointer and picture agree
	var off := 0.0
	for p in [Vector2(-300, 40), Vector2(60, -160), Vector2(215, -100), Vector2(560, 60)]:
		await _look(p, 9.0)
		for d in [Vector2(-12, 5), Vector2(9, 9)]:
			off = maxf(off, ed.map3.to_world(ed.map3.to_map(p + d)).distance_to(p + d))
			var at: Vector2 = game.cam.unproject_position(CityBuilder.v3(p + d, Terrain.h(p + d))) * game.view.scale
			off = maxf(off, at.distance_to(ed.map3.to_map(p + d)))
	_expect(off < 1.0, "a spot on screen is that spot in the city (%.2f off)" % off)
	# an ordinary house: replace, take back, move, remove
	var home := -1
	for i in city._houses.size():
		var h: Array = city._houses[i]
		if h.size() > 6 and h[6] == 0 and not h[9] and h[4] > 12.0 and h[0].distance_to(Vector2(-250, 130)) < 160.0 and not city.lot_houses.keys().any(func(l): return city._houses[l][0].distance_to(h[0]) < 45.0): # a depot in the way would move
			await _look(h[0], 12.0)
			ed.mouse = _on(h[0], h[4] * 0.9)
			if ed.pointed() == ["house", i]:
				home = i
				break
	_expect(home >= 0, "ordinary houses can be pointed at")
	var h: Array = city._houses[home]
	await _mouse(_on(h[0], h[4] * 0.9), true, true)
	_expect(ed.sel == ["house", home], "clicking a house picks it")
	await _snap("city_house")
	var things := CityData.BUILDINGS.size()
	await _press(ed, "Replace...  [R]")
	ed._choose_kind("villa")
	await _frames(3)
	_expect(CityData.BUILDINGS.size() == things + 1 and CityData.BUILDINGS[-1].kind == "villa" and not _drawn(home), "a villa takes its place")
	_expect(ed._models.size() == 1, "and stands in the city at once")
	await _snap("city_villa")
	ed._choose_kind("glass_tower")
	await _frames(3)
	_expect(CityData.BUILDINGS.size() == things + 1 and CityData.BUILDINGS[-1].kind == "glass_tower", "another kind can be tried in the same place")
	await _snap("city_tower")
	await _combo(KEY_Z)
	await _combo(KEY_Z)
	await _frames(3)
	_expect(CityData.BUILDINGS.size() == things and _drawn(home) and ed._models.is_empty(), "undo brings the house back")
	await _mouse(_on(h[0], h[4] * 0.9), true, true)
	await _mouse(_on(h[0], h[4] * 0.9), true)
	await _mouse(_on(h[0], h[4] * 0.9) + Vector2(60, 40), false)
	await _mouse(_on(h[0], h[4] * 0.9) + Vector2(60, 40), false, true)
	await _frames(3)
	_expect(CityData.BUILDINGS.size() == things + 1 and MapEditor.at_of(CityData.BUILDINGS[-1]).distance_to(h[0]) > 4.0 and not _drawn(home), "a house can be dragged elsewhere")
	_expect(CityData.BUILDINGS[-1].kind == "tube" and int(CityData.BUILDINGS[-1].floors) == h[7], "and stays the house it was")
	await _snap("city_moved")
	await _combo(KEY_Z)
	await _frames(3)
	await _mouse(_on(h[0], h[4] * 0.9), true, true)
	await _tap(KEY_DELETE)
	await _frames(3)
	_expect(CityData.CLEARED.size() == 1 and not _drawn(home), "Del takes a house away")
	# put something down: the houses in the way go
	await _press(ed, "Build")
	await _press(ed, "Objects")
	ed._choose_kind("office")
	var spot := Vector2.INF
	var most := 0.0
	for i in range(0, city._houses.size(), 3): # among the houses, as far from any road or sight as can be
		var p: Vector2 = city._houses[i][0]
		if p.distance_to(h[0]) > 250.0 or CityData.BUILDINGS.any(func(b): return MapEditor.at_of(b).distance_to(p) < 45.0) or city.lot_houses.keys().any(func(l): return city._houses[l][0].distance_to(p) < 45.0):
			continue
		var room := INF
		for e in city.graph.streets:
			room = minf(room, Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) - e.half)
		if room > most:
			most = room
			spot = p
	await _look(spot, 12.0)
	await _mouse(_on(spot))
	await _snap("city_ghost")
	await _mouse(_on(spot), true, true)
	await _press(ed, "Select")
	await _frames(3)
	_expect(city._away.size() > 1, "a new office pushes %d houses aside" % (city._away.size() - 1))
	await _snap("city_office")
	# a sight moves
	var temple := -1
	for i in CityData.BUILDINGS.size():
		if CityData.BUILDINGS[i].kind == "flag_tower":
			temple = i
	var t := MapEditor.at_of(CityData.BUILDINGS[temple])
	await _look(t, 9.0)
	await _mouse(_on(t, 4.0), true, true)
	_expect(ed.sel == ["buildings", temple], "clicking a sight picks it (%s)" % [ed.sel])
	await _snap("city_sight")
	# a street, shown at once and built on demand
	await _look(Vector2(-581, -210), 7.0)
	await _press(ed, "Road")
	await _press(ed, "Street")
	for p in [Vector2(-581, -174), Vector2(-577, -210), Vector2(-581, -245)]:
		await _mouse(_on(p), true, true)
	await _snap("city_road")
	await _tap(KEY_ENTER)
	await _frames(3)
	_expect(ed._pending and ed._ribbons.visible and ed.troubles.is_empty(), "a new street shows and asks for building")
	await _snap("city_street")
	# land: pick a kind, put it down, pull it into shape
	var lawns := CityData.LANDS.size() # the ones the map comes with
	await _look(Vector2(100, 300), 7.0)
	await _press(ed, "Land")
	await _press(ed, "Woodland")
	ed.mouse = _on(Vector2(100, 300))
	await _snap("city_land_draw")
	var before: int = city._away.size()
	await _mouse(_on(Vector2(100, 300)), true, true)
	await _frames(3)
	_expect(CityData.LANDS[lawns][1].size() == 16 and ed.sel == ["lands", lawns], "a piece has eight corners and is picked at once")
	_expect(CityData.LANDS.size() == lawns + 1 and ed._plots.size() == 1 and city._away.size() > before + 3, "woodland shows at once and %d houses make way" % (city._away.size() - before))
	await _snap("city_wood")
	await _press(ed, "Select")
	if ed.sel != ["lands", lawns]:
		ed.pick("lands", lawns)
	await _press(ed, "Vegetables")
	await _frames(3)
	_expect(CityData.LANDS[lawns][0] == "garden", "its kind can be changed")
	await _snap("city_garden")
	await _press(ed, "Paving")
	await _frames(3)
	await _snap("city_paving")
	await _press(ed, "Woodland")
	var corner: float = CityData.LANDS[lawns][1][0]
	await _mouse(_on(Vector2(76, 284)), true)
	await _mouse(_on(Vector2(68, 284)), false)
	await _mouse(_on(Vector2(68, 284)), false, true)
	_expect(absf(CityData.LANDS[lawns][1][0] - corner + 8.0) < 1.6, "a corner can be dragged")
	# a lake by its corners: one pulled out over the park, one added, one taken away
	await _look(Vector2(-545, 0), 6.0)
	await _press(ed, "Select")
	await _mouse(_on(Vector2(-572, 12)), true, true)
	_expect(ed.sel.size() == 2 and ed.sel[0] == "lakes", "clicking the water picks the lake")
	var pool: Array = CityData.LAKES[ed.sel[1]] if ed.sel.size() == 2 and ed.sel[0] == "lakes" else CityData.LAKES[3]
	var oval := CityData.lake_corners(pool)
	await _snap("lake_before")
	await _mouse(_on(oval[4]), true)
	await _mouse(_on(oval[4] + Vector2(14, 3)), false)
	await _mouse(_on(oval[4] + Vector2(14, 3)), false, true)
	await _frames(3)
	var bent := CityData.lake_corners(pool)
	_expect(pool.size() == 6 and bent[4].distance_to(oval[4] + Vector2(14, 3)) < 1.6 and bent[0].distance_to(oval[0]) < 0.1, "a lake's corner can be dragged and the others stay (%s)" % bent[4])
	_expect(ed._pending and ed._ribbons.visible, "the new shore shows at once")
	await _snap("lake_pulled")
	await _mouse(_on((bent[0] + bent[1]) * 0.5), true, true)
	_expect(CityData.lake_corners(pool).size() == 9, "a small square adds a corner")
	await _tap(KEY_DELETE)
	_expect(CityData.lake_corners(pool).size() == 8, "Del takes a corner away")
	ed.undo()
	ed.undo()
	await _frames(2)
	_expect(CityData.lake_corners(CityData.LAKES[3]).size() == 8, "and it can be undone")
	await _look(Vector2(720, 20), 6.0)
	await _press(ed, "Land")
	var crop := _crop()
	await _press(ed, "Ripe rice")
	await _mouse(_on(Vector2(720, 20)), true, true)
	await _frames(3)
	_expect(CityData.LANDS.size() == lawns + 2 and CityData.LANDS[lawns + 1][0] == "rice_ripe" and CityData.LANDS[lawns + 1][1].size() == 16, "a click puts down one rice field")
	await _snap("city_rice")
	for c in [[Vector2(696, 4), Vector2(684, -6)], [Vector2(744, 20), Vector2(756, 26)], [Vector2(720, 36), Vector2(718, 28)]]:
		await _mouse(_on(c[0]), true)
		await _mouse(_on(c[1]), false)
		await _mouse(_on(c[1]), false, true)
	await _frames(3)
	var field := CityBuilder.points(CityData.LANDS[lawns + 1][1])
	_expect(field.size() == 8 and field[0].distance_to(Vector2(684, -6)) < 1.6 and field[3].distance_to(Vector2(756, 26)) < 1.6 and field[5].distance_to(Vector2(718, 28)) < 1.6 and field[1].distance_to(Vector2(720, 4)) < 0.1, "its corners go where they are dragged (%s)" % field)
	await _snap("city_rice_shaped")
	await _mouse(_on(field[5]), true)
	for y in [15, 0, -30]:
		await _mouse(_on(Vector2(720, y)), false)
	await _mouse(_on(Vector2(720, -30)), false, true)
	_expect(Lands.sound(Lands.shape(CityData.LANDS[lawns + 1])), "its sides never cross")
	ed.undo()
	ed.pick("lands", lawns + 1)
	await _mouse(_on((field[0] + field[1]) * 0.5 + Vector2(0, 2.5)), true, true)
	await _tap(KEY_E)
	_expect(CityData.LANDS.size() == lawns + 2 and CityData.LANDS[lawns + 1][1].size() == 16 and CityData.LANDS[lawns + 1][1][0] != field[0].x, "it turns, and never gets more than eight corners")
	ed.undo()
	await _look(Vector2(720, 60), 5.0)
	await _press(ed, "Flooded paddy")
	await _mouse(_on(Vector2(720, 70)), true, true)
	await _frames(3)
	_expect(CityData.LANDS.size() == lawns + 3 and CityData.LANDS[lawns + 2][0] == "paddy", "a click beside it puts down another kind")
	await _snap("city_two_fields")
	_expect(not city._mown.is_empty(), "the rice that grew there makes way (%d rows)" % city._mown.size())
	await _press(ed, "Young rice")
	_expect(CityData.LANDS[lawns + 2][0] == "rice_young", "a picked field can change its kind")
	await _combo(KEY_D)
	_expect(CityData.LANDS.size() == lawns + 4, "and be copied")
	await _combo(KEY_Z)
	await _combo(KEY_Z)
	await _combo(KEY_Z)
	_expect(CityData.LANDS.size() == lawns + 2, "undo takes them away")
	await _frames(3)
	await _snap("city_field_undone")
	var kept := CityData.LANDS.duplicate()
	city.mow([])
	_expect(_crop() == crop, "and the old rice stands as it did")
	city.mow(kept.map(func(l): return Lands.shape(l)))
	# a bridge: click two roads, choose how it is built, move an end
	await _look(Vector2(380, -100), 2.6)
	await _press(ed, "Bridge")
	await _press(ed, "Arch")
	await _mouse(_on(Vector2(400, -60)), true, true)
	_expect(ed.draft.is_empty(), "a bridge cannot start in the water")
	await _mouse(_on(Vector2(240, -100)), true, true)
	await _mouse(_on(Vector2(520, -102)))
	await _snap("bridge_draw")
	await _mouse(_on(Vector2(524, -100)), true, true)
	await _frames(3)
	_expect(CityData.BRIDGES.size() == NEXT + 1 and ed.sel == ["bridges", NEXT] and ed.troubles.is_empty(), "two clicks draw a bridge (%s)" % [ed.troubles])
	_expect(ed._decks.size() == 1 and ed._pending, "and it stands at once")
	await _snap("bridge_new")
	await _press(ed, "Cables")
	await _frames(3)
	_expect(CityData.BRIDGES[NEXT][5] == CityData.CABLES and ed._decks.size() == 1, "it can be built another way")
	await _snap("bridge_cables")
	var end := Vector2(CityData.BRIDGES[NEXT][3], CityData.BRIDGES[NEXT][4])
	await _mouse(_on(end), true)
	await _mouse(_on(Vector2(470, -100)), false)
	await _snap("bridge_drag")
	await _mouse(_on(Vector2(470, -100)), false, true)
	await _frames(3)
	_expect(ed.troubles.size() == 1 and ed.message.contains("does not reach"), "an end in the water is a problem (%s)" % ed.message)
	await _combo(KEY_Z)
	_expect(ed.troubles.is_empty() and Vector2(CityData.BRIDGES[NEXT][3], CityData.BRIDGES[NEXT][4]) == end, "and undo puts it back")
	await _frames(3)
	ed.mouse = map3_mid(ed)
	_expect(ed.pointed() == ["bridges", NEXT], "a bridge can be pointed at (%s)" % [ed.pointed()])
	# an old one goes, and comes back
	ed.pick("bridges", 3)
	await _tap(KEY_DELETE)
	await _frames(3)
	_expect(CityData.BRIDGES.size() == NEXT and ed._pending, "Del takes a bridge away")
	await _combo(KEY_Z)
	# the new land in the north
	await _look(Vector2(420, -1100), 5.0)
	var stood_before := CityData.BUILDINGS.size()
	await _press(ed, "Road")
	for p in [Vector2(334, -1050), Vector2(400, -1060), Vector2(440, -1120)]:
		await _mouse(_on(p), true, true)
	await _tap(KEY_ENTER)
	await _frames(3)
	_expect(CityData.ROADS[-1][2][-1] < -1100.0 and ed.troubles.is_empty(), "a road can be laid in the north (%s)" % [ed.troubles])
	await _press(ed, "Build")
	ed._choose_kind("villa")
	await _mouse(_on(Vector2(470, -1140)), true, true)
	await _frames(3)
	_expect(CityData.BUILDINGS.size() == stood_before + 1 and ed.troubles.is_empty(), "and a house built there (%s)" % ed.message)
	await _snap("north")
	await _press(ed, "Select")
	while CityData.BUILDINGS.size() > stood_before or CityData.ROADS[-1][2][-1] < -1100.0 and CityData.ROADS[-1][0] != CityData.NORTH_ROADS[-1][0]:
		await _combo(KEY_Z)
	# the airport
	await _press(ed, "Airport")
	_expect(ed.sel == ["airport", 0], "a button finds the airport")
	await _frames(3)
	await _snap("airport")
	var stood := Airport.PLACE
	await _look(Vector2(-60, -900), 1.6)
	await _mouse(_on(stood), true)
	await _mouse(_on(Vector2(0, -900)), false)
	await _mouse(_on(PORT), false)
	await _frames(3)
	await _snap("airport_drag")
	await _mouse(_on(PORT), false, true)
	await _frames(3)
	_expect(Airport.PLACE.distance_to(PORT) < 25.0 and ed.troubles.is_empty() and ed._port.visible, "it can be dragged along the road, and faces it (%s)" % Airport.PLACE)
	await _snap("airport_moved")
	var now := Airport.PLACE
	await _mouse(_on(now), true)
	await _mouse(_on(Vector2(150, -620)), false)
	await _snap("airport_red")
	await _mouse(_on(Vector2(150, -620)), false, true)
	_expect(Airport.PLACE == now and ed.message.contains("dry land"), "in the river it goes back (%s)" % ed.message)
	await _tap(KEY_DELETE)
	_expect(ed.sel == ["airport", 0] and Airport.PLACE == now, "it cannot be deleted")
	await _press(ed, "Select")
	await _look(Vector2(0, 0), 1.0)
	await _frames(30)
	var t0 := Time.get_ticks_msec()
	await _frames(60)
	print("whole city: %.1f ms a frame" % ((Time.get_ticks_msec() - t0) / 60.0))
	await _snap("city_whole")
	await _look(Vector2(500, -232), 8.0)
	await _snap("city_bridge")
	await _look(h[0], 12.0)
	stop_at = h[0]
	for i in city._houses.size():
		if _drawn(i) and city._houses[i].size() > 6 and city._houses[i][0].distance_to(stop_at) < 90.0:
			street.append(str(city._houses[i]))
	for i in city.lot_houses:
		if city.lot_houses[i].kind == "garage":
			var g: Array = city._houses[i]
			await _look(g[0], 12.0)
			ed.mouse = _on(g[0], g[4])
			_expect(ed.pointed() != ["house", i] and city.house_at(g[0]) < 0, "a garage is not an ordinary house")
			break
	await _look(h[0], 12.0)
	phase = 1
	snaps = _shot_n
	await _press(ed, "Build the city")

func _rebuilt() -> void:
	await _frames(30)
	var ed: MapEditor = game.editor
	var city: CityBuilder = game.city
	_expect(ed.visible and game.state == game.EDIT, "building leads back to the editor")
	_expect(not ed._pending and ed._models.is_empty(), "with nothing left to build")
	_expect(game.graph.edges.any(func(e): return e.name.begins_with("Phố Mới")), "the new street is real now")
	_expect(city.house_at(stop_at) < 0, "the house taken away stays away")
	var now := city._houses.map(func(x): return str(x))
	var lost := street.filter(func(x): return not now.has(x)).size()
	_expect(street.size() > 40 and lost == 0, "the other houses are as they were (%d of %d changed)" % [lost, street.size()])
	_expect(not city.addresses.any(func(a): return a.door.distance_to(stop_at) < 1.0), "nobody orders parcels there")
	_expect(ed.map3.focus.distance_to(stop_at) < 1.0, "the view is where it was")
	await _snap("city_rebuilt")
	_expect(CityData.LANDS.size() == CityData.BLOCK_LANDS.size() + CityData.SOUTH_SIDE_LANDS.size() + 2 and ed._plots.is_empty() and city.items.filter(func(i): return i.key.begins_with("land ")).size() == CityData.LANDS.size(), "the land is part of the city now")
	_expect(city.houses_on(Lands.shape(CityData.LANDS[-2])).is_empty(), "with no houses left on it")
	_expect(city.fields.all(func(f): return FarBank._is_field(f) and f.size() <= FarBank.CORNERS), "and the fields of the countryside are large and plain")
	await _look(Vector2(100, 300), 7.0)
	await _snap("city_wood_built")
	_expect(ed._decks.is_empty() and not (ed._port != null and ed._port.visible) and game.graph.spans.has(NEXT), "the bridge and the airport are part of the city now")
	await _look(Vector2(380, -100), 2.6)
	await _snap("bridge_built")
	await _look(Vector2(290, -100), 8.0)
	await _snap("bridge_way_up")
	await _look(Vector2(350, -100), 8.0)
	await _snap("bridge_foot")
	await _look(Vector2(515, -100), 8.0)
	await _snap("bridge_far")
	await _look(PORT + Vector2(0, 20), 2.6)
	await _snap("airport_built")
	await _look(PORT + Vector2(0, 25), 6.0)
	await _snap("airport_front")
	await _press(ed, "Flat map")
	await _look(Vector2(150, -500), 1.2)
	await _snap("flat_moved")
	await _press(ed, "Real city")
	await _look(Vector2(720, 20), 6.0)
	await _snap("city_rice_built")
	ed.pick("lands", CityData.LANDS.size() - 1)
	await _tap(KEY_DELETE)
	await _frames(3)
	_expect(CityData.LANDS.size() == CityData.BLOCK_LANDS.size() + CityData.SOUTH_SIDE_LANDS.size() + 1 and ed._pending, "land can be taken away again")
	while not MapEditor.past.is_empty():
		await _combo(KEY_Z)
	stop_at = Vector2.ZERO
	await _press(ed, "Flat map")
	_expect(MapEditor.flat and not game.view.visible, "the flat map is still there")
	await _first()

func _first() -> void:
	var ed: MapEditor = game.editor
	await _look(Vector2(20, -20), 1.0)
	_expect(ed.troubles.is_empty(), "the built-in map has no problems")
	await _snap("editor")
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 3)
	_expect(ed.map.zoom > 1.5, "the wheel zooms")
	# a new street between Đội Cấn and Thụy Khuê
	await _look(Vector2(-560, -205), 5.0)
	await _press(ed, "Road")
	await _press(ed, "Street")
	var roads := CityData.ROADS.size()
	await _mouse(_at(Vector2(-581, -174)), true, true)
	await _mouse(_at(Vector2(-577, -210)), true, true)
	await _mouse(_at(Vector2(-581, -245)))
	await _snap("editor_road")
	await _mouse(_at(Vector2(-581, -245)), true, true)
	await _tap(KEY_ENTER)
	_expect(CityData.ROADS.size() == roads + 1 and CityData.ROADS[-1][2].size() == 6, "clicking draws a road")
	_expect(ed.troubles.is_empty(), "its ends join the streets: %s" % [ed.troubles])
	await _mouse(ed._name.position + Vector2(20, 8), true, true)
	await _combo(KEY_A)
	for c in "Phan":
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(c)
			e.unicode = c.unicode_at(0)
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(1)
	await _tap(KEY_ENTER)
	_expect(CityData.ROADS[-1][0] == "Phan", "typing renames it (%s)" % CityData.ROADS[-1][0])
	var bend: float = CityData.ROADS[-1][2][2]
	await _mouse(_at(Vector2(bend, CityData.ROADS[-1][2][3])), true)
	await _mouse(_at(Vector2(bend + 9, CityData.ROADS[-1][2][3])), false, true)
	_expect(absf(CityData.ROADS[-1][2][2] - bend - 9) < 1.6, "dragging bends it")
	# buildings
	var things := CityData.BUILDINGS.size()
	await _press(ed, "Build")
	await _press(ed, "Parks")
	await _snap("editor_parks")
	await _press(ed, "Houses")
	ed.kind = "apartments"
	ed._new_ghost()
	await _mouse(_at(Vector2(-596, -210)))
	await _snap("editor_build")
	await _mouse(_at(Vector2(-596, -210)), true, true)
	var b: Dictionary = CityData.BUILDINGS[-1]
	_expect(CityData.BUILDINGS.size() == things + 1 and b.kind == "apartments", "clicking puts a building down")
	_expect(absf(absf(b.turn) - 90.0) < 25.0 and ed.troubles.is_empty(), "it turns to the street (%d degrees) and stays off it" % b.turn)
	await _press(ed, "Temples")
	_expect(ed.group == 3 and Landmarks.KINDS[ed.kind].group == "Temples", "the catalogue changes page")
	ed.kind = "cua_bac"
	ed._new_ghost()
	await _mouse(_at(Vector2(-560, -176)), true, true)
	_expect(ed.troubles.size() == 1, "a church on a street is marked as a problem")
	await _snap("editor_problem")
	await _combo(KEY_Z)
	_expect(ed.troubles.is_empty() and CityData.BUILDINGS.size() == things + 1, "Ctrl+Z takes it back")
	await _mouse(_at(Vector2(-552, -210)), true, true)
	await _press(ed, "Select")
	b = CityData.BUILDINGS[-1]
	await _mouse(_at(MapEditor.at_of(b)), true, true)
	_expect(ed.sel == ["buildings", things + 1], "clicking selects a building")
	var was: float = b.turn
	await _tap(KEY_E)
	_expect(absf(CityData.BUILDINGS[-1].turn - was - 15.0) < 0.1, "E turns it")
	var from := MapEditor.at_of(CityData.BUILDINGS[-1])
	await _mouse(_at(from), true)
	await _mouse(_at(from + Vector2(6, 4)), false, true)
	_expect(MapEditor.at_of(CityData.BUILDINGS[-1]).distance_to(from + Vector2(6, 4)) < 1.6, "dragging moves it")
	await _snap("editor_building")
	await _combo(KEY_D)
	_expect(CityData.BUILDINGS.size() == things + 3, "Ctrl+D copies it")
	await _tap(KEY_DELETE)
	_expect(CityData.BUILDINGS.size() == things + 2, "Del removes it")
	# water and depots
	await _look(Vector2(-600, -60), 6.0)
	await _press(ed, "Water")
	var lakes := CityData.LAKES.size()
	await _mouse(_at(Vector2(-592, -148)), true, true)
	_expect(CityData.LAKES.size() == lakes + 1, "clicking digs a lake")
	await _press(ed, "Depot")
	await _press(ed, "Garage")
	await _mouse(_at(Vector2(-580, -108)), true, true)
	_expect(CityData.GARAGES[-1].id.begins_with("new_"), "clicking adds a garage")
	await _look(Vector2(-106, 70), 5.0)
	await _press(ed, "Select")
	await _mouse(_at(Vector2(-106, 70)), true, true)
	var depots := CityData.WAREHOUSES.size()
	await _tap(KEY_DELETE)
	_expect(ed.sel == ["warehouses", 1] and CityData.WAREHOUSES.size() == depots, "the first depot cannot be deleted")
	await _press(ed, "Save *")
	_expect(FileAccess.file_exists(TEMP) and not MapEditor.dirty and not CityData.read(TEMP).is_empty(), "Save writes the map")
	await _look(Vector2(-577, -222), 5.0)
	phase = 2
	snaps = _shot_n
	await _press(ed, "Test ride from here")

func _second() -> void:
	await _frames(30)
	_expect(game.state == game.RIDE and game.menus.testing and not GS.saving, "a test ride starts, without saving")
	_expect(GS.money == 101000, "with plenty to spend: %s" % GS.cash(GS.money))
	_expect(game.graph.edges.any(func(e): return e.name == "Phan"), "the new street is in the city")
	_expect(game.player.pos.distance_to(Vector2(-577, -222)) < 25.0, "it starts where the map was centred (%s)" % game.player.pos.round())
	_expect(game.city.addresses.any(func(a): return a.label.begins_with("Nhà mới")), "the new flats take parcels")
	_expect(game.city.pois.any(func(p): return p.id.begins_with("new_")), "the new garage is open")
	_expect(game.city.left_out.buildings.size() == 1 and game.city.left_out.lakes.size() == 1, "a church on the avenue and a lake across an alley are left out")
	await _frames(60)
	await _snap("test_ride")
	await _tap(KEY_ESCAPE)
	await _snap("test_pause")
	phase = 3
	await _press(game.menus, "Back to map editor")
	await _frames(5)
	var ed: MapEditor = game.editor
	_expect(ed.visible and not game.menus.testing and not MapEditor.past.is_empty(), "back in the editor, with undo still there")
	var n := CityData.ROADS.size()
	await _press(ed, "Original map...")
	await _press(ed, "Use original")
	_expect(CityData.ROADS.size() == n - 1 and MapEditor.dirty, "the original map can be restored")
	# the player's own original
	await _combo(KEY_Z)
	await _press(ed, "Make this the original")
	await _snap("editor_original")
	_expect(not CityData.has_original(), "nothing is replaced before the answer")
	await _press(ed, "Make original")
	_expect(CityData.has_original() and not MapEditor.dirty and CityData.base().roads.size() == n, "the edited map becomes the original")
	await _press(ed, "Original map...")
	await _snap("editor_which")
	await _press(ed, "Built-in city")
	_expect(CityData.ROADS.size() == n - 1, "the built-in city is still there")
	await _press(ed, "Original map...")
	await _press(ed, "My original")
	_expect(CityData.ROADS.size() == n and CityData.ROADS.any(func(r): return r[0] == "Phan"), "and so is the player's own")
	await _press(ed, "Original map...")
	await _press(ed, "Built-in city")
	await _press(ed, "Exit")
	_expect(ed.ask == "exit", "leaving asks about unsaved changes")
	snaps = _shot_n
	await _snap("editor_exit")
	await _press(ed, "Discard")
	await _frames(30)
	_third()

func _third() -> void: # reached with or without another rebuild
	if stop_at == Vector2.ONE:
		return
	stop_at = Vector2.ONE
	await _frames(20)

	_expect(CityData.ROADS.any(func(r): return r[0] == "Phan"), "Discard goes back to the saved map")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP + ".bak"))
	for f in [OWN, OWN + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("EDIT DONE")
	get_tree().quit()
