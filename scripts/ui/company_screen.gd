class_name CompanyScreen extends PixelUI
## The Company tab of the map view: register, then run the office, bikes, team and warehouses.

const PAGES := ["Office", "Bikes", "Team", "Warehouses"]
const WIDE := 306.0

var planner: Planner
var map := MapView.new()
var page := 0
var note := ""
var note_ok := true
var _title := 0                    ## which suggested name
var _paint := 4
var _sure := ""                    ## what has been clicked once and needs a second click
var _scroll := 0
var _over := ""                    ## place under the mouse in the list

func open() -> void:
	note = ""
	_sure = ""
	_scroll = 0
	map.zoom = 0.0 # all of it
	map.focus = CityData.WORLD.get_center()
	show()
	queue_redraw()

var _roll := 0.0

func _pull(_p: Vector2, by: Vector2) -> void:
	if map.rect.has_point(_landed):
		map.focus -= by / map.scale
		return
	_roll -= by.y
	if absf(_roll) > 20.0:
		_scroll = maxi(0, _scroll + int(signf(_roll)))
		_roll = 0.0

func _pinched(p: Vector2, ratio: float) -> void:
	if map.rect.has_point(p):
		map.zoom_at(p, ratio)
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var up: bool = e.button_index == MOUSE_BUTTON_WHEEL_UP
		if map.rect.has_point(e.position):
			map.zoom_at(e.position, 1.25 if up else 0.8)
		else:
			_scroll = maxi(0, _scroll + (-1 if up else 1))
		queue_redraw()
		accept_event()
		return
	super(e)

func _turn(p: int) -> void:
	page = p
	note = ""
	_sure = ""
	_scroll = 0

func _did(ok: bool, yes: String, no := "Not enough money") -> void:
	Sfx.play("cash" if ok else "deny")
	note = yes if ok else no
	note_ok = ok
	_sure = ""

## Runs the deed on the second click only.
func _ask(key: String, what: String, deed: Callable) -> void:
	if _sure == key:
		_sure = ""
		note = ""
		deed.call()
	else:
		_sure = key
		note = what
		note_ok = false

func _register() -> void:
	_did(GS.company.register(Company.TITLES[_title], Color(Company.COLORS[_paint])), "Registered! Now find an office")

func _draw() -> void:
	fresh()
	_over = ""
	planner.header(self, 1, GS.company.name if GS.company.registered else "Your company")
	var top := Planner.bar_height(self) + 3.0
	var c := GS.company
	var left := Rect2(6, top, WIDE, size.y - top - 6)
	var right := Rect2(left.end.x + 6, top, size.x - left.end.x - 12, size.y - top - 6)
	if tall(): # the map and the books above, the office below
		var h := minf(336.0, size.y - top - 198.0)
		left = Rect2(6, size.y - h - 6, size.x - 12, h)
		right = Rect2(6, top, size.x - 12, size.y - h - top - 12)
	box(left)
	if c.registered:
		_run(left, c)
	else:
		_form(left)
	var m := Rect2(right.position, right.size - Vector2(0, 92 if c.registered else 0))
	_draw_map(m, c)
	if c.registered:
		_books(Rect2(right.position.x, m.end.y + 4, right.size.x, 88), c)

# ------------------------------------------------------------- before there is a company
func _form(r: Rect2) -> void:
	var x := r.position.x + 10
	var y := r.position.y + 8
	text_mid(Vector2(r.get_center().x, y), "Start your own delivery company", GOLD)
	for l in ["Your riders deliver from 08:00 to 20:00 while", "you ride, eat or sleep. You get the money at", "once. Bills are paid at the end of the day."]:
		y += 16
		text(Vector2(x, y + 4), l, TEXT)
	y += 30
	text(Vector2(x, y), "Name", DIM)
	var plate := Rect2(x, y + 16, r.size.x - 20, 26)
	rbox(plate, Color(Company.COLORS[_paint]).darkened(0.2), 5, Color(Company.COLORS[_paint]).lightened(0.3))
	text_mid(plate.get_center() - Vector2(0, 7), Company.TITLES[_title], Color.WHITE)
	button(Rect2(x, y + 47, 100, 18), "Another name", func(): _title = (_title + 1) % Company.TITLES.size(), true, Color("56627a"))
	for i in Company.COLORS.size():
		var q := Rect2(x + 116 + i * 24, y + 47, 18, 18)
		hit(q, func(): _paint = i)
		rbox(q, Color(Company.COLORS[i]), 4, Color.WHITE if i == _paint else INK, 2)
	y += 78
	text(Vector2(x, y), "Then you need", DIM)
	var steps := ["An office, to rent or buy", "Bikes, to rent or buy", "Riders, one for each bike", "Space in a warehouse for them to load"]
	for i in steps.size():
		text(Vector2(x, y + 16 + i * 15), "%d" % (i + 1), GOLD)
		text(Vector2(x + 14, y + 16 + i * 15), steps[i], TEXT)
	var can := GS.money >= Company.FEE
	button(Rect2(x, r.end.y - 32, r.size.x - 20, 22), "Register for " + GS.cash(Company.FEE), _register, can)
	if not can:
		text_mid(Vector2(r.get_center().x, r.end.y - 50), "%s more to go" % GS.cash(Company.FEE - GS.money), DIM)

# ------------------------------------------------------------- running it
func _run(r: Rect2, c: Company) -> void:
	draw_rect(Rect2(r.position + Vector2(8, 5), Vector2(10, 10)), c.color)
	text(r.position + Vector2(24, 3), c.name, TEXT)
	text_right(Vector2(r.end.x - 8, r.position.y + 3), "Staff %d/%d" % [c.staff.size(), c.desks()] if c.hq != "" else "No office yet", DIM if c.hq != "" else RED)
	var x := r.position.x + 6
	var todo := [c.hq == "", c.fleet.size() < c.riders().size() or c.fleet.is_empty(), c.riders().is_empty(), c.depots.is_empty() or c.riders().any(func(q): return q.depot == "")]
	for i in 4:
		var w: float = [60.0, 56.0, 56.0, 104.0][i]
		var q := Rect2(x, r.position.y + 20, w, 18)
		button(q, PAGES[i], _turn.bind(i), true, GREEN if i == page else Color("56627a"))
		if todo[i]: # something is missing here
			draw_rect(Rect2(q.end.x - 7, q.position.y + 2, 5, 5), GOLD)
		x += w + 6
	var list := Rect2(r.position + Vector2(5, 43), Vector2(r.size.x - 10, r.size.y - 64))
	[_office_page, _bike_page, _team_page, _depot_page][page].call(list, c)
	text_mid(Vector2(r.get_center().x, r.end.y - 18), note if note != "" else ["Riders start and end the day at the office", "Every rider needs a bike", "Click a rider's warehouse to change it", "Up to %d riders each. Wheel: see the rest" % Company.PER_DEPOT][page], (LIME if note_ok else RED) if note != "" else DIM)

func _line(r: Rect2, i: int, tall: float) -> Rect2:
	var q := Rect2(r.position.x, r.position.y + i * (tall + 3), r.size.x, tall)
	return q

## A picture 24 pixels square, drawn by tools/make_icons.py.
var _pics := {}
func _pic(id: String, p: Vector2, bright := true) -> void:
	if not _pics.has(id):
		_pics[id] = load("res://assets/icons/%s.png" % id)
	draw_texture(_pics[id], p.floor(), Color.WHITE if bright else Color(0.8, 0.8, 0.85))

func _office_page(r: Rect2, c: Company) -> void:
	for i in Company.OFFICES.size():
		var o: Dictionary = Company.OFFICES[i]
		var q := _line(r, i, 48)
		var here: bool = o.id == c.hq
		var own := c.hq_owned.has(o.id)
		if q.has_point(mouse):
			_over = o.id
		box(q, PANEL2, c.color if here else LINE)
		_pic(o.id, q.position + Vector2(5, 3))
		text(q.position + Vector2(35, 1), o.name, TEXT)
		text_right(Vector2(q.end.x - 6, q.position.y + 1), "%d desks" % o.desks, GOLD)
		text(q.position + Vector2(35, 14), o.text, DIM)
		var y := q.end.y - 19
		if here:
			text(Vector2(q.position.x + 6, y + 2), "Headquarters" + (", yours" if own else ", %s/day" % GS.cash(o.rent)), LIME)
		elif own:
			button(Rect2(q.position.x + 5, y, 100, 16), "Move here", func(): _did(c.take_office(o.id), "Moved in", c.no_office(o.id, false)))
		else:
			button(Rect2(q.position.x + 5, y, 110, 16), "Rent  %s/day" % GS.cash(o.rent), func(): _did(c.take_office(o.id), "This is your headquarters now", c.no_office(o.id, false)), c.no_office(o.id, false) == "")
		if not own:
			button(Rect2(q.end.x - 105, y, 100, 16), "Buy  " + GS.cash(o.price), func(): _did(c.take_office(o.id, true), "Bought: no more rent", c.no_office(o.id, true)), c.no_office(o.id, true) == "", GOLD)

func _bike_page(r: Rect2, c: Company) -> void:
	var i := 0
	for id in Company.FLEET:
		var f: Dictionary = Company.FLEET[id]
		var q := _line(r, i, 72)
		var ready := c.hq != ""
		box(q, PANEL2)
		_pic("bike_" + id, q.position + Vector2(5, 4))
		text(q.position + Vector2(35, 1), GS.BIKES[id].name, TEXT)
		text(q.position + Vector2(95, 1), f.text, DIM)
		text(q.position + Vector2(35, 15), "%s a day to run" % GS.cash(f.gas), DIM)
		for own in [false, true]:
			var n := c.count(id, own)
			var y := q.position.y + (52 if own else 33)
			text(Vector2(q.position.x + 6, y + 1), "%d %s" % [n, "owned" if own else "rented"], TEXT if n > 0 else DIM)
			var price: int = f.price if own else f.rent
			button(Rect2(q.position.x + 76, y, 108, 16), ("Buy  %s" if own else "Rent  %s/day") % GS.cash(price), func(): _did(c.add_bike(id, own), "Bought" if own else "Rented"), ready and GS.money >= price, GOLD if own else GREEN)
			if n > 0:
				button(Rect2(q.end.x - 101, y, 96, 16), "Sell  " + GS.cash(f.price / 2) if own else "Hand back", _ask.bind(id + str(own), "Click again to %s a %s" % ["sell" if own else "hand back", GS.BIKES[id].name], func(): _did(c.drop_bike(id, own), "Sold" if own else "Handed back")), true, Color("a83a30"))
		i += 1
	if c.hq == "":
		text_mid(Vector2(r.get_center().x, r.position.y + i * 75 + 6), "Find an office first", RED)

func _team_page(r: Rect2, c: Company) -> void:
	var rows := []
	for p in c.staff:
		rows.append([p, true])
	for p in c.applicants:
		rows.append([p, false])
	var fits := int(r.size.y / 35.0)
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - fits))
	for i in range(_scroll, mini(rows.size(), _scroll + fits)):
		_someone(_line(r, i - _scroll, 32), rows[i][0], rows[i][1], c)
	_slider(r, rows.size(), fits)

## How far down the list you are.
func _slider(r: Rect2, n: int, fits: int) -> void:
	if n > fits:
		var tall := r.size.y - 6
		draw_rect(Rect2(r.end.x + 1, r.position.y, 3, tall), INK)
		draw_rect(Rect2(r.end.x + 1, r.position.y + tall * _scroll / n, 3, tall * fits / n), Color("9aa0b0"))

func _someone(q: Rect2, p: Dictionary, mine: bool, c: Company) -> void:
	box(q, PANEL2 if mine else PANEL, c.color if mine else LINE)
	var rider: bool = p.role == "rider"
	_pic("staff_" + ("rider_%d" % (Company.NAMES.find(p.name) % 3) if rider else p.role), q.position + Vector2(4, 4))
	text(q.position + Vector2(34, 1), p.name, TEXT)
	text(q.position + Vector2(84, 1), "%s/day" % GS.cash(p.wage), GOLD)
	if rider:
		text(q.position + Vector2(34, 15), "speed", DIM)
		bar(Rect2(q.position + Vector2(68, 21), Vector2(20, 5)), (p.pace - 0.75) / 0.45, Color("4a8fd8"))
		text(q.position + Vector2(94, 15), "care", DIM)
		bar(Rect2(q.position + Vector2(122, 21), Vector2(20, 5)), (p.care - 0.35) / 0.6, LIME)
	else:
		text(q.position + Vector2(34, 15), Company.ROLES[p.role].name + ": " + Company.ROLES[p.role].text, Color("8fc7ee"))
	if not mine:
		var full := c.staff.size() >= c.desks()
		var why := "No office" if c.hq == "" else ("No desk free" if full else ("Too dear" if GS.money < p.wage else ""))
		if why == "" and not rider and c.has(p.role):
			why = "Have one"
		button(Rect2(q.end.x - 86, q.position.y + 2, 82, 15), "Hire " + p.name if why == "" else why, func(): _did(c.hire(p), p.name + " works for you now"), why == "")
		return
	button(Rect2(q.end.x - 62, q.position.y + 1, 58, 14), "Let go", _ask.bind("fire" + p.name, "Click again to let %s go" % p.name, func(): c.fire(p); _did(true, p.name + " has left")), true, Color("a83a30"))
	if not rider:
		return
	var why := c.idle(p)
	text(q.position + Vector2(142, 1), GS.BIKES[c.bike_of(p)].name if why == "" else why, DIM if why == "" else RED)
	if not c.depots.is_empty():
		var b := Rect2(q.position.x + 148, q.position.y + 17, q.size.x - 152, 14)
		button(b, fit(Company.depot(p.depot).name if p.depot != "" else "Pick a warehouse", b.size.x - 8), func(): c.move_on(p), c.depots.size() > 1 or p.depot == "", Color("3a7bd5"))
		if b.has_point(mouse):
			_over = p.depot

func _depot_page(r: Rect2, c: Company) -> void:
	var fits := int((r.size.y + 3) / 34.0)
	_slider(r, CityData.WAREHOUSES.size(), fits)
	_scroll = clampi(_scroll, 0, maxi(0, CityData.WAREHOUSES.size() - fits))
	for i in range(_scroll, mini(CityData.WAREHOUSES.size(), _scroll + fits)):
		var w: Dictionary = CityData.WAREHOUSES[i]
		var q := _line(r, i - _scroll, 31)
		var mine := c.depots.has(w.id)
		if q.has_point(mouse):
			_over = w.id
		box(q, PANEL2 if mine else PANEL, c.color if mine else LINE)
		text(q.position + Vector2(6, 1), fit(w.name, 130), TEXT)
		text(q.position + Vector2(6, 15), "%s a drop" % GS.cash(Company.pay_of(w.id)), GOLD)
		text(q.position + Vector2(74, 15), "rent %s/day" % GS.cash(Company.depot_rent(w.id)), DIM)
		if mine:
			text_right(Vector2(q.end.x - 76, q.position.y + 1), "%d/%d riders" % [c.crew(w.id), Company.PER_DEPOT], LIME if c.crew(w.id) > 0 else RED)
			button(Rect2(q.end.x - 70, q.position.y + 8, 66, 16), "Give up", _ask.bind(w.id, "Click again to give up " + w.name, func(): c.drop_depot(w.id); _did(true, "Given up")), true, Color("a83a30"))
		else:
			var cost := Company.depot_rent(w.id) * Company.FIT_OUT
			button(Rect2(q.end.x - 104, q.position.y + 8, 100, 16), "Set up  " + GS.cash(cost), func(): _did(c.add_depot(w.id), "Riders can load here. Your own parcels pay +10%"), c.hq != "" and GS.money >= cost)

# ------------------------------------------------------------- the map and the books
func _draw_map(r: Rect2, c: Company) -> void:
	box(r, INK)
	map.layout(r.grow(-3))
	map.base(self)
	for p in c.riders():
		if not p.trip.is_empty():
			_rider(p, c)
	for p in GS.city.pois:
		var office: bool = p.kind == "office"
		if not office and p.kind != "warehouse" or not map.shows(p.stop):
			continue
		var at := map.to_map(p.stop).floor()
		var used: bool = p.id == c.hq or c.depots.has(p.id)
		if p.id == _over or Rect2(at - Vector2(8, 8), Vector2(16, 16)).has_point(mouse):
			draw_rect(Rect2(at - Vector2(9, 9), Vector2(19, 19)), Color.WHITE)
		place_badge(at, p.kind, c.color if used and c.registered else (Color("7a7f92") if office else MapView.POI_COL.warehouse))
	for p in GS.city.pois:
		if p.kind in ["office", "warehouse"] and map.shows(p.stop) and (p.id == _over or Rect2(map.to_map(p.stop) - Vector2(8, 8), Vector2(16, 16)).has_point(mouse)):
			var tip: String = p.name + (", %d min from the office" % roundi(c.commute(p.id)) if p.kind == "warehouse" and c.hq != "" else "")
			planner_label(r, map.to_map(p.stop).floor(), tip)
			break
	if map.shows(planner.game.player.pos):
		map.player(self, planner.game.player.pos, planner.game.player.heading)

func planner_label(r: Rect2, c: Vector2, label: String) -> void:
	var w := minf(width(label), r.size.x - 8)
	var tx := clampf(c.x - w * 0.5, r.position.x + 4, r.end.x - w - 4)
	var ty := c.y + 11 if c.y < r.end.y - 28 else c.y - 26
	draw_rect(Rect2(tx - 2, ty, w + 4, 14), INK)
	text(Vector2(tx, ty), fit(label, w + 1), TEXT)

## Somewhere along the way out to the furthest customer, or on the way back.
func _rider(p: Dictionary, c: Company) -> void:
	var t: Dictionary = p.trip
	if not t.has("way"):
		var from := GS.poi(t.from)
		if from.is_empty():
			return
		t.way = GS.graph.path_to(GS.graph.explore({"edge": from.edge, "s": from.s}, t.a, 0.9, false), t.to).points
	var u := clampf((GS.minute - t.a) / (t.b - t.a), 0.0, 1.0) * 2.0
	var left := 0.0
	var way: PackedVector2Array = t.way
	for i in way.size() - 1:
		left += way[i].distance_to(way[i + 1])
	left *= u if u < 1.0 else 2.0 - u
	for i in way.size() - 1:
		var d := way[i].distance_to(way[i + 1])
		if left <= d or i == way.size() - 2:
			var at := way[i].lerp(way[i + 1], clampf(left / maxf(d, 0.01), 0.0, 1.0))
			if map.shows(at):
				var q := map.to_map(at).floor()
				draw_rect(Rect2(q - Vector2(3, 3), Vector2(7, 7)), INK)
				draw_rect(Rect2(q - Vector2(2, 2), Vector2(5, 5)), c.color.lightened(0.25))
			return
		left -= d

func _books(r: Rect2, c: Company) -> void:
	box(r)
	var bill := c.bills()
	var x := r.position.x + 8
	var y := r.position.y + 3
	var mid := r.position.x + floorf(r.size.x * 0.5)
	text(Vector2(x, y), "Today", TEXT)
	text_right(Vector2(mid - 10, y), GS.cash(c.today), LIME if c.today > 0 else (RED if c.today < 0 else DIM))
	text(Vector2(x, y + 15), "%d parcels, %d out now" % [c.drops, c.riders().filter(func(p): return not p.trip.is_empty()).size()], DIM)
	text(Vector2(x, y + 32), "Yesterday", DIM)
	text_right(Vector2(mid - 10, y + 32), GS.cash(c.last), LIME if c.last > 0 else (RED if c.last < 0 else DIM))
	text(Vector2(x, y + 47), "All together", DIM)
	text_right(Vector2(mid - 10, y + 47), GS.cash(c.earned), LIME if c.earned > 0 else (RED if c.earned < 0 else DIM))
	text(Vector2(mid + 4, y), "Bills a day", TEXT)
	text_right(Vector2(r.end.x - 8, y), GS.cash(c.daily()), RED if c.daily() > 0 else DIM)
	for i in 4:
		text(Vector2(mid + 4, y + 15 + i * 13), ["Office", "Warehouses", "Bikes, petrol", "Wages"][i], DIM)
		text_right(Vector2(r.end.x - 8, y + 15 + i * 13), GS.cash(bill[i]), DIM)
	var line: String = c.news[0] if not c.news.is_empty() else ("You run the biggest courier company in Hanoi" if GS.won else "Goal: %d riders, the biggest in Hanoi (%d now)" % [Company.BIG, c.riders().size()])
	text(Vector2(x, y + 69), fit(line, r.size.x - 16), GOLD)
