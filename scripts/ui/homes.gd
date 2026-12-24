class_name HomesScreen extends PixelUI
## Where to live: rooms and houses to rent by the day or to buy. Opened at any of
## their doors, from the end-of-day screen, and once before a new game.

signal closed
signal sleep
var mode := "door"                 ## "door", "evening" after the day is done, "first" before the first one
var at := ""                       ## whose door this is
var pick := ""
var note := ""
var map := MapView.new()

func open(how: String, door := "") -> void:
	mode = how
	at = door
	pick = door if door != "" else GS.home
	note = ""
	map.zoom = 1.0
	show()
	queue_redraw()

func close() -> void:
	hide()
	closed.emit()

func _look_at(id: String) -> void:
	pick = id
	note = ""

func _done(ok: bool, what: String) -> void:
	if ok:
		Sfx.play("cash")
		note = what
		if mode == "evening":
			GS.save_game()
	else:
		Sfx.play("deny")

func _rent() -> void:
	_done(GS.rent_home(pick, mode == "first"), "You live here now")

func _buy() -> void:
	_done(GS.buy_home(pick), "It's yours: no more rent")

func _move() -> void:
	_done(GS.move_home(pick), "You live here now")

func _sleep() -> void:
	hide()
	sleep.emit()

func _draw() -> void:
	fresh()
	app_bar("Choose your first room" if mode == "first" else "Homes", "You start every day at home" if mode == "first" else "")
	text_right(Vector2(size.x - 10, 3), "You have " + GS.cash(GS.money), GOLD if GS.money >= 0 else RED)
	var y := 24.0
	for h in CityData.HOMES:
		_row(Rect2(8, y, 232, 40), h)
		y += 43
	text(Vector2(10, y + 2), "Rent is paid when you go to bed.", DIM)
	text(Vector2(10, y + 16), "If you can't pay, you move to the", DIM)
	text(Vector2(10, y + 30), "cheapest room.", DIM)
	var r := Rect2(248, 24, size.x - 256, size.y - 56)
	_card(r)
	if note != "":
		text_mid(Vector2((r.position.x + size.x - 132) * 0.5, size.y - 25), note, LIME)
	if mode == "first":
		button(Rect2(size.x - 168, size.y - 27, 160, 20), "Start here", close, true)
	else:
		button(Rect2(size.x - 128, size.y - 27, 120, 20), "Done  [F]", close, true, Color("56627a"))
	if mode == "door" and at == GS.home:
		button(Rect2(8, size.y - 27, 232, 20), "Go to bed, end the day", _sleep, true, Color("8f6fd8"))

func _row(r: Rect2, h: Dictionary) -> void:
	var over := hit(r, _look_at.bind(h.id))
	labels[h.id] = r
	box(r, PANEL2 if over or h.id == pick else PANEL, GOLD if h.id == pick else LINE)
	Glyphs.put(self, "house", r.position + Vector2(6, 5), 2)
	text(r.position + Vector2(30, 3), h.name, TEXT)
	var state := "%s/day" % GS.cash(h.rent)
	var col := GOLD
	if h.id == GS.home:
		state = "home"
		col = LIME
	elif GS.homes.has(h.id):
		state = "yours"
		col = Color("8fc7ee")
	text_right(Vector2(r.end.x - 6, r.position.y + 3), state, col)
	text(r.position + Vector2(30, 20), CityData.DISTRICTS[CityData.district_of(Vector2(h.at[0], h.at[1]))], DIM)
	text_right(Vector2(r.end.x - 6, r.position.y + 20), _stamina(h), DIM)

func _stamina(h: Dictionary) -> String:
	var n := roundi((h.rest - 1.0) * 100.0)
	return "stamina %+d%%" % n if n != 0 else "stamina normal"

func _card(r: Rect2) -> void:
	var h := CityData.home(pick)
	box(r)
	text(r.position + Vector2(8, 3), h.name, GOLD)
	text(r.position + Vector2(8, 18), h.text, TEXT)
	var m := Rect2(r.position + Vector2(6, 38), Vector2(r.size.x - 12, r.size.y - 108))
	box(m, INK)
	map.layout(m.grow(-3))
	map.base(self)
	for p in GS.city.pois:
		if p.kind == "home":
			var over := hit(Rect2(map.to_map(p.stop) - Vector2(8, 8), Vector2(16, 16)), _look_at.bind(p.id))
			map.poi(self, p, over or p.id == pick)
		elif p.kind == "warehouse":
			draw_rect(Rect2(map.to_map(p.stop).floor() - Vector2(2, 2), Vector2(5, 5)), MapView.POI_COL.warehouse)
	draw_rect(Rect2(m.position + Vector2(8, m.size.y - 13), Vector2(5, 5)), MapView.POI_COL.warehouse)
	text(m.position + Vector2(17, m.size.y - 18), "warehouses", DIM)
	var y := m.end.y + 5
	var here: bool = h.id == GS.home
	var mine := GS.homes.has(h.id)
	var x := r.position.x + 8
	if mine:
		text(Vector2(x, y), "You own it: no rent.", LIME)
	else:
		text(Vector2(x, y), "Rent %s a day" % GS.cash(h.rent), TEXT)
		if not here and mode != "first":
			text(Vector2(x, y + 15), "and %s deposit" % GS.cash(GS.deposit(h.id)), DIM)
		text_right(Vector2(r.end.x - 8, y), "or buy: %s" % GS.cash(h.price), TEXT)
	text_right(Vector2(r.end.x - 8, y + 15), _stamina(h), LIME if h.rest > 1.0 else (DIM if h.rest == 1.0 else RED))
	var a := Rect2(x, r.end.y - 27, 150, 20)
	if here:
		text(a.position + Vector2(0, 3), "You live here", LIME)
	elif mine:
		button(a, "Move in", _move)
	elif mode == "first":
		var can: bool = h.rent <= GS.money
		button(a, "Rent it" if can else "Too dear for now", _rent, can)
	else:
		button(a, "Rent  %s" % GS.cash(GS.deposit(h.id)), _rent, GS.money >= GS.deposit(h.id))
	if not mine:
		button(Rect2(r.end.x - 158, a.position.y, 150, 20), "Buy  %s" % GS.cash(h.price), _buy, GS.money >= h.price, GOLD)
