extends "res://tests/bot.gd"
## Drives the map editor with real clicks and keys: --bot --edit [--shots=dir].
## The city is rebuilt half way, so the progress lives in static variables.

const TEMP := "user://test_map.json"
static var phase := 0
static var snaps := 0
static var stop_at := Vector2.ZERO

func _ready() -> void:
	shots = opt("shots", "")
	GS.saving = false
	CityData.file = TEMP
	_shot_n = snaps
	[_first, _second, _third][phase].call_deferred()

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

func _first() -> void:
	await _frames(20)
	await _press(game.menus, "Map editor")
	var ed: MapEditor = game.editor
	_expect(ed.visible and game.state == game.EDIT, "the title screen opens the map editor")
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
	await _look(Vector2(-160, 70), 5.0)
	await _press(ed, "Select")
	await _mouse(_at(Vector2(-160, 70)), true, true)
	var depots := CityData.WAREHOUSES.size()
	await _tap(KEY_DELETE)
	_expect(ed.sel == ["warehouses", 1] and CityData.WAREHOUSES.size() == depots, "the first depot cannot be deleted")
	await _press(ed, "Save *")
	_expect(FileAccess.file_exists(TEMP) and not MapEditor.dirty and not CityData.read(TEMP).is_empty(), "Save writes the map")
	await _look(Vector2(-577, -222), 5.0)
	phase = 1
	snaps = _shot_n
	await _press(ed, "Test ride from here")

func _second() -> void:
	await _frames(30)
	_expect(game.state == game.RIDE and game.menus.testing and not GS.saving, "a test ride starts, without saving")
	_expect(game.graph.edges.any(func(e): return e.name == "Phan"), "the new street is in the city")
	_expect(game.player.pos.distance_to(Vector2(-577, -222)) < 25.0, "it starts where the map was centred (%s)" % game.player.pos.round())
	_expect(game.city.addresses.any(func(a): return a.label.begins_with("Nhà mới")), "the new flats take parcels")
	_expect(game.city.pois.any(func(p): return p.id.begins_with("new_")), "the new garage is open")
	_expect(game.city.left_out.buildings.size() == 1 and game.city.left_out.lakes.size() == 1, "a church on the avenue and a lake across an alley are left out")
	await _frames(60)
	await _snap("test_ride")
	await _tap(KEY_ESCAPE)
	await _snap("test_pause")
	phase = 2
	await _press(game.menus, "Back to map editor")
	await _frames(5)
	var ed: MapEditor = game.editor
	_expect(ed.visible and not game.menus.testing and not MapEditor.past.is_empty(), "back in the editor, with undo still there")
	var n := CityData.ROADS.size()
	await _press(ed, "Original map...")
	await _press(ed, "Use original")
	_expect(CityData.ROADS.size() == n - 1 and MapEditor.dirty, "the original map can be restored")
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
	print("EDIT DONE")
	get_tree().quit()
