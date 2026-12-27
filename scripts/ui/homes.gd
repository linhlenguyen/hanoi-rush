class_name HomesScreen extends PixelUI
## Where to live: rooms and houses to rent by the day or to buy. Opened at any of
## their doors; the others can be looked at, but you have to go there to take one.

signal closed
signal sleep
var at := ""                       ## whose door this is
var pick := ""
var note := ""
var map := MapView.new()

func open(door: String) -> void:
	at = door
	pick = door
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
	else:
		Sfx.play("deny")

func _rent() -> void:
	_done(GS.rent_home(pick), "You live here now")

func _buy() -> void:
	_done(GS.buy_home(pick), "It's yours: no more rent")

func _move() -> void:
	_done(GS.move_home(pick), "You live here now")

## The place on show becomes the next stop.
func _go_there() -> void:
	if GS.route.has({"poi": pick}):
		GS.toggle_poi(pick)
	GS.route.push_front({"poi": pick})
	GS.route_changed.emit()
	close()

func _sleep() -> void:
	hide()
	sleep.emit()

func _draw() -> void:
	fresh()
	var own := at == GS.home
	var top := title_bar("Your home" if own else "Homes") + 4.0
	var y := top
	var up := tall()
	var wide := 232.0 if not up else size.x - 16
	for h in CityData.HOMES:
		_row(Rect2(8, y, wide, 33 if not up else 31), h)
		y += 35 if not up else 32
	if up:
		text(Vector2(10, y), "Rent is paid when you go to bed.", DIM)
	else:
		text(Vector2(10, y + 2), "Rent is paid when you go to bed.", DIM)
		text(Vector2(10, y + 16), "If you can't pay, you go back to", DIM)
		text(Vector2(10, y + 30), "your free first room.", DIM)
	var r := Rect2(248, top, size.x - 256, size.y - top - 32)
	if up:
		r = Rect2(8, y + 16, size.x - 16, size.y - y - 66)
	_card(r)
	if note != "":
		text_mid(Vector2((r.position.x + size.x - 132) * 0.5 if not up else size.x * 0.5, size.y - (25 if not up else 47)), note, LIME)
	button(Rect2(size.x - 128, size.y - 27, 120, 20), "Done  [F]", close, true, Color("56627a"))
	if own:
		button(Rect2(8, size.y - 27, 232 if not up else size.x - 144, 20), "Go to bed, end the day", _sleep, true, Color("8f6fd8"))

func _row(r: Rect2, h: Dictionary) -> void:
	var over := hit(r, _look_at.bind(h.id))
	labels[h.id] = r
	box(r, PANEL2 if over or h.id == pick else PANEL, GOLD if h.id == pick else LINE)
	Glyphs.put(self, "house", r.position + Vector2(6, 3), 2)
	text(r.position + Vector2(30, 1), h.name, TEXT)
	var state := "%s/day" % GS.cash(h.rent) if h.rent > 0 else "free"
	var col := GOLD
	if h.id == GS.home:
		state = "home"
		col = LIME
	elif GS.homes.has(h.id):
		state = "yours"
		col = Color("8fc7ee")
	text_right(Vector2(r.end.x - 6, r.position.y + 1), state, col)
	text(r.position + Vector2(30, 16), CityData.DISTRICTS[CityData.district_of(Vector2(h.at[0], h.at[1]))], DIM)
	text_right(Vector2(r.end.x - 6, r.position.y + 16), _stamina(h), DIM)

func _stamina(h: Dictionary) -> String:
	var n := roundi((h.rest - 1.0) * 100.0)
	return "stamina %+d%%" % n if n != 0 else "stamina normal"

func _card(r: Rect2) -> void:
	var h := CityData.home(pick)
	box(r)
	heading(Vector2(r.get_center().x, r.position.y - 1), h.name, r.size.x - 12)
	text_mid(Vector2(r.get_center().x, r.position.y + 27), h.text, TEXT)
	var m := Rect2(r.position + Vector2(6, 46), Vector2(r.size.x - 12, r.size.y - 116))
	box(m, INK)
	map.layout(m.grow(-3))
	map.base(self)
	for p in GS.city.pois:
		if p.kind == "home":
			var over := hit(Rect2(map.to_map(p.stop) - Vector2(8, 8), Vector2(16, 16)), _look_at.bind(p.id))
			map.poi(self, p, over or p.id == pick, true)
		elif p.kind == "warehouse":
			draw_rect(Rect2(map.to_map(p.stop).floor() - Vector2(2, 2), Vector2(5, 5)), MapView.POI_COL.warehouse)
	draw_rect(Rect2(m.position + Vector2(8, 9), Vector2(5, 5)), MapView.POI_COL.warehouse)
	text(m.position + Vector2(17, 4), "warehouses", DIM)
	var y := m.end.y + 5
	var here: bool = h.id == GS.home
	var mine := GS.homes.has(h.id)
	var x := r.position.x + 8
	if mine:
		text(Vector2(x, y), "You own it: no rent.", LIME)
	elif h.rent == 0:
		text(Vector2(x, y), "Rent is free, for as long as you like.", LIME)
	else:
		text(Vector2(x, y), "Rent %s a day" % GS.cash(h.rent), TEXT)
		if not here:
			text(Vector2(x, y + 15), "and %s deposit" % GS.cash(GS.deposit(h.id)), DIM)
		text_right(Vector2(r.end.x - 8, y), "or buy: %s" % GS.cash(h.price), TEXT)
	text_right(Vector2(r.end.x - 8, y + 15), _stamina(h), LIME if h.rest > 1.0 else (DIM if h.rest == 1.0 else RED))
	var a := Rect2(x, r.end.y - 27, 150, 20)
	if here:
		text(a.position + Vector2(0, 3), "You live here", LIME)
	elif pick != at:
		button(a, "Show me the way", _go_there)
		text_right(Vector2(r.end.x - 8, a.position.y + 3), "Ride there first" if tall() else ("Ride there to move in" if mine or h.rent == 0 else "Ride there to rent or buy"), DIM)
	elif mine or h.rent == 0:
		button(a, "Move in", _move if mine else _rent)
	else:
		button(a, "Rent  %s" % GS.cash(GS.deposit(h.id)), _rent, GS.can_rent(h.id))
	if pick == at and not mine and h.price > 0:
		button(Rect2(r.end.x - 158, a.position.y, 150, 20), "Buy  %s" % GS.cash(h.price), _buy, GS.can_buy(h.id), GOLD)
