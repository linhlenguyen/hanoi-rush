class_name Shop extends PixelUI
## Bikes, their parts and the rider's own gear. Opened at a garage, or from the
## end-of-day screen.

signal closed
var at_garage := true
var note := ""
var pick := GS.FIRST_BIKE          ## the bike being looked at
var _icons := {}
var _stage := SubViewport.new()    ## where the chosen bike turns
var _model := MeshInstance3D.new()
var _turn := 0.6

func _ready() -> void:
	for id in GS.UPGRADES:
		_icons[id] = load("res://assets/icons/%s.png" % id)
	for b in GS.BIKES.values():
		for p in b.parts:
			_icons[p.icon] = load("res://assets/icons/%s.png" % p.icon)
	_stage.size = Vector2i(150, 96)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_stage)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.35, 3.7)
	cam.rotation.x = -0.2
	_stage.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.1
	_stage.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8d0dc")
	env.environment.ambient_light_energy = 0.7
	_stage.add_child(env)
	_model.material_override = Models.solid_material()
	_stage.add_child(_model)
	for z in [-0.62, 0.58]:
		var w := MeshInstance3D.new()
		w.mesh = Models.get_mesh("wheel")
		w.material_override = _model.material_override
		w.position = Vector3(0, 0.3, z)
		_model.add_child(w)

func open(garage: bool) -> void:
	at_garage = garage
	note = ""
	_look_at(GS.bike)
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	show()
	queue_redraw()

func close() -> void:
	hide()
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit()

func _process(dt: float) -> void:
	if visible:
		_turn += dt * 0.7
		_model.rotation.y = _turn
		queue_redraw()

func _look_at(id: String) -> void:
	pick = id
	_model.mesh = Models.hero_body(id)

func _done(good: bool, what: String) -> void:
	if good:
		Sfx.play("cash")
		note = what
		GS.save_game()
	else:
		Sfx.play("deny")

func _buy(id: String) -> void:
	var ok := GS.buy(id)
	_done(ok, "%s is now level %d" % [GS.UPGRADES[id].name, GS.up[id]])

func _buy_part(i: int) -> void:
	_done(GS.buy_part(pick, i), "%s fitted" % GS.BIKES[pick].parts[i].name)

func _buy_bike() -> void:
	if GS.buy_bike(pick):
		var on := GS.ride_bike(pick)
		_done(true, "%s is yours%s" % [GS.BIKES[pick].name, "" if on else ". Unload some parcels to ride it"])
	else:
		_done(false, "")

func _ride() -> void:
	_done(GS.ride_bike(pick), "Riding the " + GS.BIKES[pick].name)

func _draw() -> void:
	fresh()
	app_bar("Garage" if at_garage else "Garage and upgrades")
	text_right(Vector2(size.x - 10, 3), "You have " + GS.cash(GS.money), GOLD if GS.money >= 0 else RED)
	var up := tall()
	_list(Rect2(10, 22, 168, 186) if not up else Rect2(10, 22, size.x - 20, 93))
	_card(Rect2(184, 22, size.x - 194, 186) if not up else Rect2(10, 118, size.x - 20, 210))
	text(Vector2(10, 210 if not up else 330), "YOU AND YOUR PHONE", DIM)
	var cw := floorf((size.x - 32) / 3) if not up else size.x - 20
	var i := 0
	for id in GS.UPGRADES:
		var u: Dictionary = GS.UPGRADES[id]
		_item(Rect2(10 + (i % 3) * (cw + 6), 225 + (i / 3) * 34, cw, 32) if not up else Rect2(10, 345 + i * 33, cw, 31), _icons[id], u.name, u.next[GS.up[id]] if u.has("next") and GS.up[id] < u.cost.size() else u.desc, GS.up[id], u.cost.size(), GS.upgrade_cost(id), _buy.bind(id))
		i += 1
	var gr := Rect2(10, 296 if not up else 545, size.x - 20, 20)
	box(gr, Color("3b2f16"), GOLD)
	text(gr.position + Vector2(6, 3), GS.company.name if GS.company.registered else "Your own delivery company: open the map [Tab], then Company" if not up else "Your own company: on the map", GOLD)
	text_right(Vector2(gr.end.x - 6, gr.position.y + 3), "%d riders" % GS.company.riders().size() if GS.company.registered else GS.cash(Company.FEE), LIME if GS.company.registered else GOLD)
	var y := size.y - 24
	if at_garage:
		var rp := GS.repair_price()
		button(Rect2(10, y, 190, 18) if not up else Rect2(10, y - 6, 206, 24), "Repair bike %d%%  %s" % [roundi(GS.condition * 100), GS.cash(rp)] if rp > 0 else "Bike in top shape", _repair, rp > 0 and GS.money > 0, Color("f08a3c"))
	if note != "":
		text_mid(Vector2(size.x * 0.5, y - 18 if not up else 569.0), fit(note, size.x - 16), LIME)
	button(Rect2(size.x - 130, y, 120, 18) if not up else Rect2(size.x - 130, y - 6, 120, 24), "Done  [F]", close)

func _list(r: Rect2) -> void:
	var y := r.position.y
	var n := 0
	for id in GS.BIKES:
		var b: Dictionary = GS.BIKES[id]
		var q := Rect2(r.position.x, y, r.size.x, 29)
		if tall(): # two by two
			var half := floorf((r.size.x - 4) * 0.5)
			q = Rect2(r.position.x + (n % 2) * (half + 4), y, half, 29)
		var over := hit(q, _look_at.bind(id), id)
		box(q, PANEL2 if over or id == pick else PANEL, GOLD if id == pick else LINE)
		text(q.position + Vector2(6, 1), b.name, TEXT)
		var state := GS.cash(b.price)
		var col := GOLD if GS.money >= b.price else DIM
		if id == GS.bike:
			state = "riding"
			col = LIME
		elif GS.owned.has(id):
			state = "yours"
			col = Color("8fc7ee")
		text_right(Vector2(q.end.x - 6, y + 1), state, col)
		text(q.position + Vector2(6, 14), "%d km/h, %d slots" % [roundi(GS.stat("speed", id) * 3.6), int(GS.stat("slots", id))], DIM)
		n += 1
		if not tall() or n % 2 == 0:
			y += 31

## Everything about the chosen bike: how it looks, what it is good at, its parts.
func _card(r: Rect2) -> void:
	var b: Dictionary = GS.BIKES[pick]
	var mine := GS.owned.has(pick)
	box(r)
	draw_texture_rect(_stage.get_texture(), Rect2(r.position + Vector2(4, 16), Vector2(150, 72)), false)
	text(r.position + Vector2(8, 2), b.name, GOLD)
	text(r.position + Vector2(76, 2), fit(b.desc, r.size.x - 82), DIM)
	var x := r.position.x + 162
	var n := 0
	var long := 90.0 if not tall() else r.size.x - 258.0
	for s in [["Speed", "speed", 12.0, 23.0], ["Pull", "pull", 3.0, 10.8], ["Grip", "grip", -0.8, 4.0], ["Cargo", "slots", 0.0, 26.0],
			["Range", "range", 0.0, 6600.0], ["Smooth ride", "soft", 1.15, 0.1], ["Running cost", "fill", 0.0, 1.0]]:
		var y := r.position.y + 17 + n * 11
		text(Vector2(x, y - 2), s[0], DIM)
		var v := GS.stat(s[1], pick)
		if s[1] == "fill": # what a kilometre costs, the shorter the better
			var km := GS.stat("fill", pick) / GS.stat("range", pick)
			bar(Rect2(x + 88, y + 3, long, 5), km / 0.0135, Color("e0a43a"))
		else:
			var g: float = GS.BIKES[pick][s[1]]
			bar(Rect2(x + 88, y + 3, long, 5), (v - s[2]) / (s[3] - s[2]), LIME)
			bar(Rect2(x + 88, y + 3, floorf(long * clampf((g - s[2]) / (s[3] - s[2]), 0.0, 1.0)), 5), 1.0, GREEN)
		n += 1
	var act := Rect2(r.end.x - 74, r.position.y + 40, 68, 20) if not tall() else Rect2(r.position.x + 6, r.position.y + 95, r.size.x - 12, 21)
	if not mine:
		button(act, "Buy " + GS.cash(b.price), _buy_bike, GS.money >= b.price, GOLD)
	elif pick == GS.bike:
		text_mid(act.get_center() - Vector2(0, 7), "Riding", LIME)
	elif not at_garage:
		button(act, "Ride", _ride, GS.cargo.is_empty(), Color("5fb4e8"))
	else:
		var fits: bool = GS.used() <= int(GS.stat("slots", pick))
		button(act, "Ride" if fits else "Too small", _ride, fits, Color("5fb4e8"))
	for i in b.parts.size():
		var p: Dictionary = b.parts[i]
		_item(Rect2(r.position.x + 6, r.position.y + (94 if not tall() else 119) + i * 30, r.size.x - 12, 28), _icons[p.icon], p.name, p.desc, GS.owned[pick].lv[i] if mine else 0, p.cost.size(), GS.part_cost(pick, i), _buy_part.bind(i), mine)

func _item(r: Rect2, icon: Texture2D, title: String, desc: String, level: int, levels: int, cost: int, cb: Callable, open_to_buy := true) -> void:
	box(r, PANEL2 if r.has_point(mouse) else PANEL)
	draw_texture(icon, r.position + Vector2(4, floorf((r.size.y - 24) * 0.5)), Color.WHITE if open_to_buy and (level > 0 or GS.money >= cost) else Color(0.75, 0.75, 0.8))
	text(r.position + Vector2(33, 0), title, TEXT)
	for i in levels:
		draw_rect(Rect2(r.end.x - 4 - (levels - i) * 9, r.position.y + 19, 7, 7), GREEN if i < level else INK)
	text(r.position + Vector2(33, 13), fit(desc, r.size.x - 66), DIM)
	if cost < 0:
		text_right(Vector2(r.end.x - 8, r.position.y + 1), "MAX", LIME)
	elif open_to_buy:
		button(Rect2(r.end.x - 60, r.position.y + 2, 57, 14), GS.cash(cost), cb, GS.money >= cost, GREEN)
	else:
		text_right(Vector2(r.end.x - 8, r.position.y + 1), GS.cash(cost), DIM)

func _repair() -> void:
	if GS.repair():
		Sfx.play("cash")
		note = "Good as new" if GS.condition >= 1.0 else "Patched up to %d%%" % roundi(GS.condition * 100)
