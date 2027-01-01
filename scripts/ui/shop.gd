class_name Shop extends PixelUI
## Bikes and their parts. Opened at a garage, or from the end-of-day screen.

signal closed
const LIST := 124.0                ## how tall the list is when it is two by two
const ORANGE := Color("f08a3c")
var at_garage := true
var barn := false                  ## the one in the village, where every bike can be tried
var note := ""
var pick := GS.FIRST_BIKE          ## the bike being looked at
var _icons := {}
var _stage := BikeStage.new()      ## where the chosen bike turns

func _ready() -> void:
	for b in GS.BIKES.values():
		for p in b.parts:
			_icons[p.icon] = load("res://assets/icons/%s.png" % p.icon)
	add_child(_stage)

func open(garage: bool, tryout := false) -> void:
	at_garage = garage
	barn = tryout
	note = ""
	_look_at(GS.bike)
	_stage.run(true)
	show()
	queue_redraw()

func close() -> void:
	hide()
	_stage.run(false)
	closed.emit()

func _process(dt: float) -> void:
	if visible:
		_stage.turn(dt)
		queue_redraw()

func _look_at(id: String) -> void:
	pick = id
	_stage.put(id)

func _done(good: bool, what: String) -> void:
	if good:
		Sfx.play("cash")
		note = what
		GS.save_game()
	else:
		Sfx.play("deny")

func _buy_part(i: int) -> void:
	_done(GS.buy_part(pick, i), "%s fitted" % GS.BIKES[pick].parts[i].name)

func _buy_bike() -> void:
	if GS.buy_bike(pick):
		var on := pick == GS.bike or GS.ride_bike(pick)
		_done(true, "%s is yours%s" % [GS.BIKES[pick].name, "" if on else ". Unload some parcels to ride it"])
	else:
		_done(false, "")

func _ride() -> void:
	_done(GS.ride_bike(pick), "Riding the " + GS.BIKES[pick].name)

func _try() -> void:
	if GS.test_ride(pick):
		Sfx.play("load")
		note = "Riding the " + GS.BIKES[pick].name
	else:
		Sfx.play("deny")

func _draw() -> void:
	fresh()
	var top := title_bar("Garage" if not barn else "Test ride") + 4.0
	var up := tall()
	var deep := 297.0
	var deeper: float = 30.0 * (GS.BIKES[pick].parts.size() - 4) if up else 0.0
	_list(Rect2(10, top, 168, deep) if not up else Rect2(10, top, size.x - 20, LIST))
	if up:
		top += LIST - 93.0
	_card(Rect2(184, top, size.x - 194, deep) if not up else Rect2(10, top + 96, size.x - 20, 272 + deeper))
	var y := size.y - 24
	if GS.company.registered and not barn:
		var gr := Rect2(10, y, 190, 18) if not up else Rect2(10, y - 6, size.x - 150, 24)
		box(gr, Color("3b2f16"), GOLD)
		var line := gr.position.y + floorf(gr.size.y * 0.5) - 7
		var staff := "%d riders" % GS.company.riders().size()
		text(Vector2(gr.position.x + 6, line), fit(GS.company.name, gr.size.x - 20 - width(staff)), GOLD)
		text_right(Vector2(gr.end.x - 6, line), staff, LIME)
	if note != "":
		text_mid(Vector2(floorf((200.0 + size.x - 130.0) * 0.5) if not up else size.x * 0.5, y + 1 if not up else top + 372.0 + deeper), fit(note, size.x - (346 if not up else 16)), LIME)
	button(Rect2(size.x - 130, y, 120, 18) if not up else Rect2(size.x - 130, y - 6, 120, 24), "Done  [F]", close)

func _list(r: Rect2) -> void:
	var y := r.position.y
	var n := 0
	for id in GS.BIKES:
		var b: Dictionary = GS.BIKES[id]
		var step := 31.0 if tall() else floorf(r.size.y / GS.BIKES.size())
		var q := Rect2(r.position.x, y, r.size.x, step - 2)
		var top := y + floorf((step - 31.0) * 0.5)
		if tall(): # two by two
			var half := floorf((r.size.x - 4) * 0.5)
			q = Rect2(r.position.x + (n % 2) * (half + 4), y, half, 29)
		var over := hit(q, _look_at.bind(id), id)
		box(q, PANEL2 if over or id == pick else PANEL, GOLD if id == pick else LINE)
		text(Vector2(q.position.x + 6, top + 1), b.name, TEXT)
		var state := GS.cash(b.price)
		var col := GOLD if GS.money >= b.price else DIM
		if id == GS.bike:
			state = "riding" if id != GS.trial else "test ride"
			col = LIME
		elif barn and not GS.has_bike(id):
			state = ""
		elif GS.has_bike(id):
			state = "yours"
			col = Color("8fc7ee")
		text_right(Vector2(q.end.x - 6, top + 1), state, col)
		text(Vector2(q.position.x + 6, top + 14), "%d km/h, %d slots" % [roundi(GS.stat("speed", id) * 3.6), int(GS.stat("slots", id))], DIM)
		n += 1
		if not tall() or n % 2 == 0:
			y += step

## Everything about the chosen bike: how it looks, what it is good at, its parts.
func _card(r: Rect2) -> void:
	var b: Dictionary = GS.BIKES[pick]
	var mine := GS.has_bike(pick)
	box(r)
	var more: bool = b.parts.size() > 4 # five parts need the room of a bigger picture
	var roomy := not tall() and not more
	draw_texture_rect(_stage.get_texture(), Rect2(r.position + Vector2(4, 28), Vector2(150, 72) * (1.5 if roomy else 1.0)), false)
	var long_name := width(b.name, 32)
	var at := r.position + Vector2(floorf((r.size.x - long_name - 10 - width(b.desc)) * 0.5), 0)
	text(at - Vector2(0, 2), b.name, GOLD, 32)
	text(at + Vector2(long_name + 10, 9), b.desc, DIM)
	var x := r.position.x + (162 if not roomy else 248)
	var long := (90.0 if not roomy else r.size.x - 344.0) if not tall() else r.size.x - 258.0
	bike_bars(pick, Vector2(x, r.position.y + 29), long)
	var act := Rect2(r.end.x - 74, r.position.y + 52, 68, 20) if not tall() else Rect2(r.position.x + 6, r.position.y + 122, r.size.x - 12, 21)
	if roomy:
		act = Rect2(x, r.position.y + 120, r.end.x - 8 - x, 21)
	if barn:
		var room: bool = GS.used() <= int(GS.stat("slots", pick))
		if pick == GS.bike:
			text_mid(act.get_center() - Vector2(0, 7), "Riding", LIME)
		else:
			button(act, ("Ride" if mine else "Test ride") if room else "Too small", _try, room, Color("5fb4e8"))
		var say := _wrap("Take anything out for free. Keep it until you change in a garage, or until tomorrow.", r.size.x - 24)
		for i in say.size():
			text_mid(Vector2(r.get_center().x, r.position.y + (166 if roomy else 139 if not tall() else 158) + i * 15), say[i], DIM)
		return
	if not mine:
		button(act, "Buy " + GS.cash(b.price), _buy_bike, GS.money >= b.price, GOLD)
	elif pick == GS.bike:
		if not at_garage or not tall() and not roomy:
			text_mid(act.get_center() - Vector2(0, 7), "Riding", LIME)
	elif not at_garage:
		button(act, "Ride", _ride, GS.cargo.is_empty(), Color("5fb4e8"))
	else:
		var fits: bool = GS.used() <= int(GS.stat("slots", pick))
		button(act, "Ride" if fits else "Too small", _ride, fits, Color("5fb4e8"))
	var first := r.position.y + (149.0 if roomy else 119.0 if not tall() else 148.0)
	var step := 30.0 if tall() else 29.0
	if pick == GS.bike and at_garage:
		if not tall() and not roomy: # elsewhere it stands where the button to buy or ride would be
			first += step
		_repair_row(Rect2(r.position.x + 6, first - step, r.size.x - 12, step - 2))
	for i in b.parts.size():
		var p: Dictionary = b.parts[i]
		item(Rect2(r.position.x + 6, first + i * step, r.size.x - 12, step - 2), _icons[p.icon], p.name, p.desc, GS.owned[pick].lv[i] if mine else 0, p.cost.size(), GS.part_cost(pick, i), _buy_part.bind(i), mine)

## Mends the bike you ride on the spot, for as much of it as you can pay.
func _repair_row(r: Rect2) -> void:
	var price := GS.repair_price()
	var worn := GS.condition < 0.995
	var short := price > GS.money
	box(r, PANEL2 if worn and r.has_point(mouse) else PANEL, ORANGE if worn else LINE)
	draw_texture(skill_icon("staff_mechanic"), r.position + Vector2(4, floorf((r.size.y - 24) * 0.5)))
	text(r.position + Vector2(33, 0), "Repair now", TEXT)
	var after := GS.condition + (1.0 - GS.condition) * clampf(float(GS.money) / maxi(price, 1), 0.0, 1.0) if short else 1.0
	text(r.position + Vector2(33, 13), "Now at %d%%, repaired to %d%%" % [roundi(GS.condition * 100), roundi(after * 100)] if worn else "In top shape", DIM)
	if worn:
		button(Rect2(r.end.x - 90, r.position.y + 3, 87, r.size.y - 6), "Repair " + GS.tag(mini(price, GS.money)), _repair, price == 0 or GS.money > 0, ORANGE)
	else:
		text_right(Vector2(r.end.x - 8, r.position.y + floorf(r.size.y * 0.5) - 7), "100%", LIME)

func _repair() -> void:
	if GS.repair():
		Sfx.play("cash")
		note = "Good as new" if GS.condition >= 1.0 else "Patched up to %d%%" % roundi(GS.condition * 100)
