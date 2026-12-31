class_name CompanyScreen extends PixelUI
## The Company tab of the map view: register, take an office, hire people and tell them what work to look for.
## The map shows where everybody is and what they are doing, the report who earned what.

const PAGES := ["Office", "Hire", "Team", "Work", "Contracts", "Report"]
enum { OFFICE, HIRE, TEAM, WORK, CONTRACTS, REPORT }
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
var _now := false                  ## the report is about today, not yesterday
var who = null                     ## the person whose card is open

func open() -> void:
	note = ""
	_sure = ""
	_scroll = 0
	who = null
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
	who = null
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
	for l in ["Your riders work while you do, all over town.", "What they earn is yours at once. Wages and", "rent are paid at the end of the day."]:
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
	var steps := ["An office, to rent or buy", "Riders, who bring their own bike", "Tell them what work to look for,", "or let them find it themselves"]
	for i in steps.size():
		if i < 3:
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
	var todo := [c.hq == "", c.hq != "" and c.riders().is_empty()]
	var words := 0.0
	for p in PAGES:
		words += width(p)
	var pad := floorf((r.size.x - 12 - words - 2 * (PAGES.size() - 1)) / PAGES.size())
	for i in PAGES.size():
		var q := Rect2(x, r.position.y + 20, width(PAGES[i]) + pad, 18)
		button(q, PAGES[i], _turn.bind(i), true, GREEN if i == page else Color("56627a"))
		if i < 2 and todo[i]: # something is missing here
			draw_rect(Rect2(q.end.x - 5, q.position.y + 1, 4, 4), GOLD)
		x += q.size.x + 2
	var list := Rect2(r.position + Vector2(5, 43), Vector2(r.size.x - 10, r.size.y - 64))
	if who != null and not who in c.staff and not who in c.applicants:
		who = null
	if who != null:
		_card(list, who, c)
	else:
		[_office_page, _hire_page, _team_page, _work_page, _contract_page, _report_page][page].call(list, c)
	var tap := "Tap" if Touch.on() else "Click"
	var hint: String = ["Your riders start the day at the office", "%s somebody to see all about them" % tap, "%s somebody to give them orders" % tap, "It changes every day", "Your own deliveries count too", "What is left after wages"][page]
	if page in [TEAM, REPORT] and who == null and c.tip() != "":
		hint = c.tip()
	elif who != null:
		hint = "Green marks: how well it suits %s" % who.name
	text_mid(Vector2(r.get_center().x, r.end.y - 18), fit(note if note != "" else hint, r.size.x - 12), (LIME if note_ok else RED) if note != "" else DIM)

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

## The rows of a list that fit from where you have scrolled to: [index, rect] for each.
func _rows(r: Rect2, n: int, high: float) -> Array:
	var fits := int((r.size.y + 3) / (high + 3))
	_scroll = clampi(_scroll, 0, maxi(0, n - fits))
	_slider(r, n, fits)
	return range(_scroll, mini(n, _scroll + fits)).map(func(i): return [i, _line(r, i - _scroll, high)])

func _hire_page(r: Rect2, c: Company) -> void:
	for q in _rows(r, c.applicants.size(), 47):
		var p: Dictionary = c.applicants[q[0]]
		var b: Rect2 = q[1]
		_someone(b, p, c, false)
		var why := _no_hire(p, c)
		button(Rect2(b.end.x - 80, b.position.y + 2, 76, 14), "Hire  " + GS.cash(Company.sign_on(p)) if why == "" else why, _hire.bind(p), why == "")
		labels["Hire " + p.name] = Rect2(b.end.x - 80, b.position.y + 2, 76, 14)

func _no_hire(p: Dictionary, c: Company) -> String:
	if c.hq == "":
		return "No office"
	if c.staff.size() >= c.desks():
		return "No desk free"
	if p.role != "rider" and c.has(p.role):
		return "Have one"
	return "Costs " + GS.cash(Company.sign_on(p)) if GS.money < Company.sign_on(p) else ""

func _hire(p: Dictionary) -> void:
	_did(GS.company.hire(p), p.name + " works for you now")
	if who != null: # straight on to the orders
		page = TEAM

func _team_page(r: Rect2, c: Company) -> void:
	if c.staff.is_empty():
		text_mid(Vector2(r.get_center().x, r.position.y + 20), "Nobody works for you yet", DIM)
	for q in _rows(r, c.staff.size(), 47):
		_someone(q[1], c.staff[q[0]], c, true)

func _open(p: Dictionary) -> void:
	who = p
	note = ""
	if p in GS.company.staff and _where(p).is_finite() and not map.shows(_where(p)):
		map.focus = _where(p)
	_sure = ""
	Sfx.play("click")

## One line of the list: who they are, and what they do or what they bring.
func _someone(q: Rect2, p: Dictionary, c: Company, mine: bool) -> void:
	var rider: bool = p.role == "rider"
	var over := q.has_point(mouse)
	if mine:
		hit(q, _open.bind(p))
		labels["Card " + p.name] = q
	else: # the Hire button has the corner
		hit(Rect2(q.position.x, q.position.y + 17, q.size.x, q.size.y - 17), _open.bind(p))
		hit(Rect2(q.position, Vector2(q.size.x - 82, 17)), _open.bind(p))
		labels["Card " + p.name] = Rect2(q.position.x, q.position.y + 17, q.size.x, q.size.y - 17)
	box(q, PANEL2 if mine or over else PANEL, Color.WHITE if over else c.color if mine else LINE)
	Glyphs.put(self, Faces.big(p.face, 0 if c.idle(p) == "" else -1), q.position + Vector2(6, 5))
	text(q.position + Vector2(33, 1), p.name, TEXT)
	if not rider:
		_pic("staff_" + p.role, Vector2(q.end.x - 28, q.end.y - 27))
		text(q.position + Vector2(33, 15), Company.ROLES[p.role].name, GOLD)
		text(q.position + Vector2(33, 30), Company.ROLES[p.role].text, Color("8fc7ee"))
		if mine:
			text_right(Vector2(q.end.x - 6, q.position.y + 1), "%s/day" % GS.cash(p.wage), DIM)
		return
	if mine:
		var net: int = p.today - p.lost
		text_right(Vector2(q.end.x - 6, q.position.y + 1), "%d job%s  %s" % [p.jobs, "" if p.jobs == 1 else "s", GS.cash(net)], LIME if net > 0 else DIM)
		text(q.position + Vector2(33, 15), fit(c.doing(p, GS.minute), q.size.x - 39), RED if c.idle(p) != "" else Color("c8cedb"))
		var what := _orders(p)
		var w := text(q.position + Vector2(33, 30), what, Color("8fc7ee") if p.work != "" or p.area >= 0 else DIM)
		if p.work != "":
			_marks(q.position + Vector2(38 + w, 36), Company.marks(p, p.work))
		text_right(Vector2(q.end.x - 6, q.position.y + 30), Company.RIDES[p.bike].name, DIM)
		return
	text(q.position + Vector2(33 + width(p.name) + 8, 1), "%s/day" % GS.cash(p.wage), GOLD)
	text(q.position + Vector2(33, 15), Company.GRADES[p.grade].name + ", " + _ride(p), [DIM, TEXT, Color("8fc7ee"), GOLD][p.grade])
	_trait_line(q.position + Vector2(33, 30), p, q.size.x - 39)

func _ride(p: Dictionary) -> String:
	var how: String = Company.STATES[p.state]
	return Company.RIDES[p.bike].name + (" (%s)" % how if how != "" else "")

func _orders(p: Dictionary) -> String:
	var what: String = Company.JOBS[p.work].name if p.work != "" else "Any work"
	return what + (" in " + CityData.DISTRICTS[p.area] if p.area >= 0 else "")

## Up to three green squares.
func _marks(p: Vector2, n: int) -> void:
	for i in 3:
		draw_rect(Rect2(p + Vector2(i * 6, 0), Vector2(4, 4)), LIME if i < n else INK)

func _trait_line(p: Vector2, r: Dictionary, room: float) -> void:
	var x := 0.0
	for t in r.traits:
		var s := Company.trait_name(r, t) + (", " if t != r.traits[-1] else "")
		if x + width(s) > room:
			return
		x += text(p + Vector2(x, 0), s, LIME if Company.TRAITS[t].good else RED)
	if r.traits.is_empty():
		text(p, "Suits " + Company.JOBS[Company.best_job(r)].name.to_lower(), DIM)

## Everything about somebody, and what you want them to do.
func _card(r: Rect2, p: Dictionary, c: Company) -> void:
	var mine: bool = p in c.staff
	var rider: bool = p.role == "rider"
	var x := r.position.x
	var y := r.position.y
	box(r, PANEL2, c.color if mine else LINE)
	button(Rect2(x + 5, y + 4, 50, 15), "Back", func(): who = null; note = "")
	if mine:
		button(Rect2(r.end.x - 63, y + 4, 58, 15), "Let go", _ask.bind("fire" + p.name, "%s again to let %s go" % ["Tap" if Touch.on() else "Click", p.name], func(): c.fire(p); _did(true, p.name + " has left")), true, Color("a83a30"))
	else:
		var why := _no_hire(p, c)
		button(Rect2(r.end.x - 89, y + 4, 84, 15), "Hire  " + GS.cash(Company.sign_on(p)) if why == "" else why, _hire.bind(p), why == "")
	Glyphs.put(self, Faces.big(p.face, 0 if c.idle(p) == "" else -1), Vector2(x + 7, y + 25), 2)
	text(Vector2(x + 56, y + 21), p.name, TEXT)
	text(Vector2(x + 56, y + 35), ("%s, %s a day" % [Company.GRADES[p.grade].name if rider else Company.ROLES[p.role].name, GS.cash(p.wage)]), GOLD)
	if not rider:
		text(Vector2(x + 56, y + 49), Company.ROLES[p.role].text.capitalize(), Color("8fc7ee"))
		return
	_pic("ride_" + p.bike, Vector2(r.end.x - 32, y + 26))
	text(Vector2(x + 56, y + 49), _ride(p), Color("8fc7ee"))
	if mine:
		text(Vector2(x + 7, y + 71), fit(c.doing(p, GS.minute), r.size.x - 14), RED if c.idle(p) != "" else TEXT)
	else:
		text(Vector2(x + 7, y + 71), "Suits %s best" % Company.JOBS[Company.best_job(p)].name.to_lower(), TEXT)
	y += 85
	var i := 0
	var half := floorf(r.size.x * 0.5)
	for k in Company.SKILLS:
		var at := Vector2(x + 7 + (i % 2) * half, y + i / 2 * 12)
		text(at, Company.SKILLS[k], DIM)
		for n in 5:
			draw_rect(Rect2(at + Vector2(66 + n * 9, 5), Vector2(7, 6)), GOLD if n < p.skill[k] else INK)
		i += 1
	y += 38
	for t in p.traits:
		var good: bool = Company.TRAITS[t].good
		var name_ := Company.trait_name(p, t)
		text(Vector2(x + 7, y), name_, LIME if good else RED)
		text_right(Vector2(r.end.x - 7, y), fit(Company.TRAITS[t].does, r.size.x - 22 - width(name_)), DIM)
		y += 12
	y = r.position.y + 160
	text(Vector2(x + 7, y), "Work" if mine else "How well it suits them", GOLD)
	y += 14
	var third := floorf((r.size.x - 8) / 3.0)
	var all := [""] + Company.JOBS.keys() if mine else Company.JOBS.keys()
	for n in all.size():
		var j: String = all[n]
		var b := Rect2(x + 5 + n % 3 * third, y + n / 3 * 17, third - 2, 16)
		var on: bool = mine and p.work == j
		var label: String = "Anything" if j == "" else Company.JOBS[j].name
		if mine:
			hit(b, func(): c.order(p, j, p.area); _did(true, "%s: %s" % [p.name, _orders(p).to_lower() if p.work != "" else "any work that comes along"]))
			labels["Work " + (j if j != "" else "any")] = b
			rbox(b, GREEN.darkened(0.3) if on else Color("56627a").darkened(0.2 if b.has_point(mouse) else 0.45), 4, LIME if on else LINE)
		text(b.position + Vector2(3, 1), label, TEXT)
		if j != "":
			for m in 3:
				draw_rect(Rect2(Vector2(b.end.x - 5, b.position.y + 11 - m * 4), Vector2(3, 3)), LIME if m < Company.marks(p, j) else INK)
	if not mine:
		return
	y += 17 * 3 + 2
	text(Vector2(x + 7, y), "Area", GOLD)
	var many := CityData.DISTRICTS.size() + 1
	var name_: String = "Anywhere" if p.area < 0 else CityData.DISTRICTS[p.area] + ("  +10%" if c.hot.get(p.area, 0) > 0 else "")
	button(Rect2(x + 48, y, 22, 16), "<", func(): c.order(p, p.work, posmod(p.area, many) - 1 if p.area >= 0 else many - 2), true, Color("56627a"))
	button(Rect2(r.end.x - 28, y, 22, 16), ">", func(): c.order(p, p.work, p.area + 1 if p.area < many - 2 else -1), true, Color("56627a"))
	text_mid(Vector2((x + 70 + r.end.x - 28) * 0.5, y + 1), name_, LIME if c.hot.get(p.area, 0) > 0 else TEXT)

## What there is to do today and what it pays.
func _work_page(r: Rect2, c: Company) -> void:
	var i := 0
	for j in Company.JOBS:
		var q := _line(r, i, 27)
		var d := c.demand(j, c.opened)
		var up := roundi((c.price(j) - 1.0) * 100.0)
		var on := c.riders().filter(func(p): return p.work == j).size()
		var left: int = c.orders.get(j, 0)
		box(q, PANEL2)
		text(q.position + Vector2(6, 0), Company.JOBS[j].name, TEXT)
		text(q.position + Vector2(6, 12), d[1] if d[1] != "" else "Busy" if d[0] > 1.2 else "Quiet" if d[0] < 0.8 else "As usual", DIM)
		text_right(Vector2(q.end.x - 6, q.position.y), "%s%d%% pay" % ["+" if up >= 0 else "", up], LIME if up > 4 else RED if up < -4 else DIM)
		text_right(Vector2(q.end.x - 6, q.position.y + 12), "%d jobs left, %d rider%s" % [left, on, "" if on == 1 else "s"] if left > 0 else "all done today", TEXT if left > 0 else DIM)
		i += 1
	var y := r.position.y + i * 30 + 4
	text(Vector2(r.position.x + 6, y), "Busy areas, +10% pay", GOLD)
	for a in c.hot:
		y += 14
		text(Vector2(r.position.x + 6, y), CityData.DISTRICTS[a], TEXT)
		text_right(Vector2(r.end.x - 6, y), "%d jobs left" % c.hot[a], DIM)

## How far down the list you are.
func _slider(r: Rect2, n: int, fits: int) -> void:
	if n > fits:
		var tall := r.size.y - 6
		draw_rect(Rect2(r.end.x + 1, r.position.y, 3, tall), INK)
		draw_rect(Rect2(r.end.x + 1, r.position.y + tall * _scroll / n, 3, tall * fits / n), Color("9aa0b0"))

## What clients want done, so much of one kind of work a day, and who else asks.
func _contract_page(r: Rect2, c: Company) -> void:
	var rows := []
	for q in c.contracts:
		rows.append([q, true])
	for q in c.asks:
		rows.append([q, false])
	if rows.is_empty():
		text_mid(Vector2(r.get_center().x, r.position.y + 20), "Nobody asks today. Look again tomorrow", DIM)
		return
	var fits := int((r.size.y - 13) / 49.0)
	_slider(r, rows.size(), fits)
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - fits))
	text(r.position + Vector2(2, -2), "%d of %d signed" % [c.contracts.size(), c.most_contracts()], DIM)
	text_right(Vector2(r.end.x - 4, r.position.y - 2), "bigger office, more contracts", DIM)
	for i in range(_scroll, mini(rows.size(), _scroll + fits)):
		var o: Dictionary = rows[i][0]
		var mine: bool = rows[i][1]
		var q := _line(Rect2(r.position + Vector2(0, 14), r.size), i - _scroll, 46)
		box(q, PANEL2 if mine else PANEL, c.color if mine else LINE)
		text(q.position + Vector2(6, 1), fit(o.who, 150), TEXT)
		text_right(Vector2(q.end.x - 6, q.position.y + 1), "+%s a day" % GS.cash(o.bonus), GOLD)
		text(q.position + Vector2(6, 15), Company.JOBS[o.job].name, Color("8fc7ee"))
		text(q.position + Vector2(128, 15), "%d a day" % o.need, TEXT)
		text_right(Vector2(q.end.x - 6, q.position.y + 15), "%d day%s%s" % [o.left, "" if o.left == 1 else "s", " left" if mine else ""], DIM)
		if mine:
			bar(Rect2(q.position + Vector2(6, 36), Vector2(116, 5)), float(o.done) / o.need, LIME if o.paid else c.color)
			text(q.position + Vector2(128, 30), "bonus earned" if o.paid else "%d of %d" % [o.done, o.need], LIME if o.paid else TEXT)
			button(Rect2(q.end.x - 62, q.position.y + 30, 58, 14), "End", _ask.bind("end" + o.who, "Click again to end it with " + o.who, func(): c.call_off(o); _did(true, "Contract ended")), true, Color("a83a30"))
		else:
			var why := "" if c.contracts.size() < c.most_contracts() else "No office" if c.hq == "" else "No room for another"
			if why != "":
				text(q.position + Vector2(6, 30), why, DIM)
			else:
				button(Rect2(q.end.x - 92, q.position.y + 30, 88, 14), "Sign", func(): _did(c.sign_up(o), "Signed with " + o.who))

## What everyone brought in, cost, and left you with.
func _report_page(r: Rect2, c: Company) -> void:
	var today_ := _now or c.report.is_empty()
	for i in 2:
		button(Rect2(r.position.x + i * 72, r.position.y, 68, 15), ["Yesterday", "Today"][i], func(): _now = i == 1; _scroll = 0, i == 1 or not c.report.is_empty(), GREEN if (i == 1) == today_ else Color("56627a"))
	var cols := [r.end.x - 112, r.end.x - 60, r.end.x - 6]
	for i in 3:
		text_right(Vector2(cols[i], r.position.y + 17), ["earned", "costs", "left"][i], DIM)
	var rows := c.tally() if today_ else c.report
	var list := Rect2(r.position + Vector2(0, 32), r.size - Vector2(0, 32))
	var high := 27.0
	var fits := int(list.size.y / high)
	_slider(list, rows.size(), fits)
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - fits))
	var team := rows.filter(func(o): return o.kind == "rider" and o.n > 0)
	for i in range(_scroll, mini(rows.size(), _scroll + fits)):
		var o: Dictionary = rows[i]
		var q := Rect2(list.position + Vector2(0, (i - _scroll) * high), Vector2(r.size.x - 2, high - 1))
		var rider: bool = o.kind == "rider"
		draw_rect(q, PANEL if rider else PANEL2)
		var net: int = o.in - o.cost
		if rider:
			Glyphs.put(self, o.face, q.position + Vector2(4, 8))
			text(q.position + Vector2(19, 0), fit(o.name, 100), TEXT)
			var how := "%d job%s, mostly %s" % [o.n, "" if o.n == 1 else "s", Company.JOBS[o.job].name.to_lower()] if o.n > 0 else "Stayed home" if o.off else "Nothing done"
			if team.size() > 2 and o.n > 0 and o.name == team[0].name:
				text(q.position + Vector2(24 + width(o.name), 0), "best", LIME)
			elif team.size() > 2 and o.n > 0 and o.name == team[-1].name:
				text(q.position + Vector2(24 + width(o.name), 0), "last", RED)
			text(q.position + Vector2(19, 12), how, DIM)
			for h in c.staff:
				if h.name == o.name:
					hit(q, func(): page = TEAM; _open(h))
		else:
			text(q.position + Vector2(5, 6), o.name, TEXT)
		var y := q.position.y + (0.0 if rider else 6.0)
		text_right(Vector2(cols[0], y), GS.cash(o.in) if o.kind != "office" else "", DIM)
		text_right(Vector2(cols[1], y), GS.cash(o.cost), DIM)
		text_right(Vector2(cols[2], y), GS.cash(net), LIME if net > 0 else (RED if net < 0 else DIM))

# ------------------------------------------------------------- the map and the books
func _draw_map(r: Rect2, c: Company) -> void:
	box(r, INK)
	map.layout(r.grow(-3))
	map.base(self)
	if who != null and who.role == "rider" and who in c.staff and who.trip.has("way"): # where they are off to
		map.path(self, who.trip.way[0], Color("56c8ff"), 1.0)
		map.path(self, who.trip.way[1], Color("56c8ff"), 2.0)
	for p in GS.city.pois:
		if p.kind != "office" or not map.shows(p.stop):
			continue
		var at := map.to_map(p.stop).floor()
		var used: bool = p.id == c.hq
		if p.id == _over or Rect2(at - Vector2(8, 8), Vector2(16, 16)).has_point(mouse):
			draw_rect(Rect2(at - Vector2(9, 9), Vector2(19, 19)), Color.WHITE)
		place_badge(at, p.kind, c.color if used and c.registered else Color("7a7f92"))
	for p in GS.city.pois:
		if p.kind == "office" and map.shows(p.stop) and (p.id == _over or Rect2(map.to_map(p.stop) - Vector2(8, 8), Vector2(16, 16)).has_point(mouse)):
			planner_label(r, map.to_map(p.stop).floor(), p.name)
			break
	if map.shows(planner.game.player.pos):
		map.player(self, planner.game.player.pos, planner.game.player.heading)
	var under = null
	for p in c.riders():
		var at := _where(p)
		if c.idle(p) != "" or not at.is_finite() or not map.shows(at):
			continue
		var spot := map.to_map(at).floor()
		var tile := Rect2(spot - Vector2(7, 7), Vector2(15, 15))
		if hit(tile, func(): page = TEAM; _open(p)):
			under = p
		if p == who:
			draw_rect(tile.grow(1), Color.WHITE)
		Glyphs.bare(self, p.face, spot - Vector2(4, 4), GOLD if p == who else Color(0, 0, 0, 0.75))
	if under == null and who != null and who.role == "rider" and who in c.staff and c.idle(who) == "":
		under = who
	if under != null and _where(under).is_finite() and map.shows(_where(under)):
		planner_label(r, map.to_map(_where(under)).floor(), "%s: %s" % [under.name, c.doing(under, GS.minute)])

func planner_label(r: Rect2, c: Vector2, label: String) -> void:
	var w := minf(width(label), r.size.x - 8)
	var tx := clampf(c.x - w * 0.5, r.position.x + 4, r.end.x - w - 4)
	var ty := c.y + 11 if c.y < r.end.y - 28 else c.y - 26
	draw_rect(Rect2(tx - 2, ty, w + 4, 14), INK)
	text(Vector2(tx, ty), fit(label, w + 1), TEXT)

## Where somebody is now: on the way to a job, or on the way with it.
func _where(p: Dictionary) -> Vector2:
	var t: Dictionary = p.trip
	if t.is_empty():
		return p.at.stop if p.at.has("stop") else Vector2.INF
	if not t.has("way"):
		t.way = [_streets(t.from, t.pick, t.a), _streets(t.pick, t.to, t.m)]
	var busy: float = Company.JOBS[t.job].busy
	var now := GS.minute
	if now < t.m:
		return _along(t.way[0], (now - t.a) / maxf(t.m - t.a, 0.1))
	return _along(t.way[1], (now - t.m) / maxf(t.b - busy * 0.5 - t.m, 0.1))

func _streets(a: Dictionary, b: Dictionary, at: float) -> PackedVector2Array:
	if a.stop.distance_to(b.stop) < 1.0:
		return PackedVector2Array([a.stop, b.stop])
	return GS.graph.path_to(GS.graph.explore({"edge": a.edge, "s": a.s}, at, 0.9, false), b).points

func _along(way: PackedVector2Array, f: float) -> Vector2:
	var left := 0.0
	for i in way.size() - 1:
		left += way[i].distance_to(way[i + 1])
	left *= clampf(f, 0.0, 1.0)
	for i in way.size() - 1:
		var d := way[i].distance_to(way[i + 1])
		if left <= d:
			return way[i].lerp(way[i + 1], left / maxf(d, 0.01))
		left -= d
	return way[-1]

func _books(r: Rect2, c: Company) -> void:
	box(r)
	var bill := c.bills()
	var x := r.position.x + 8
	var y := r.position.y + 3
	var mid := r.position.x + floorf(r.size.x * 0.5)
	text(Vector2(x, y), "Today", TEXT)
	text_right(Vector2(mid - 10, y), GS.cash(c.today), LIME if c.today > 0 else (RED if c.today < 0 else DIM))
	text(Vector2(x, y + 15), "%d jobs, %d out now" % [c.jobs, c.riders().filter(func(p): return not p.trip.is_empty()).size()], DIM)
	text(Vector2(x, y + 32), "Yesterday", DIM)
	text_right(Vector2(mid - 10, y + 32), GS.cash(c.last), LIME if c.last > 0 else (RED if c.last < 0 else DIM))
	text(Vector2(x, y + 47), "All together", DIM)
	text_right(Vector2(mid - 10, y + 47), GS.cash(c.earned), LIME if c.earned > 0 else (RED if c.earned < 0 else DIM))
	text(Vector2(mid + 4, y), "Bills a day", TEXT)
	text_right(Vector2(r.end.x - 8, y), GS.cash(c.daily()), RED if c.daily() > 0 else DIM)
	for i in 3:
		text(Vector2(mid + 4, y + 15 + i * 13), ["Office", "Riders", "Helpers"][i], DIM)
		text_right(Vector2(r.end.x - 8, y + 15 + i * 13), GS.cash(bill[i]), DIM)
	var line: String = c.news[0] if not c.news.is_empty() else ("You run the biggest courier company in Hanoi" if GS.won else "Goal: %d riders, the biggest in Hanoi (%d now)" % [Company.BIG, c.riders().size()])
	text(Vector2(x, y + 69), fit(line, r.size.x - 16), GOLD)
