class_name Menus extends PixelUI
## Title, pause and end-of-day screens.

signal chosen(what: String)
var mode := ""
var log := {}
var pixels := 1
var iso := false
var still := false
var testing := false         ## riding a map from the editor

var page := ""               ## "" the home screen, or an app: "settings", "controls", "careers", "guide", "news"
var leaf := 0                ## which page of the guide is open
var _careers: Array = []     ## what is saved in each, {} when empty
var _last := -1              ## the one played last
var _wipe := 0               ## the one about to be started over

func open(m: String) -> void:
	mode = m
	page = m if m in ["guide", "news"] else ""
	leaf = 0
	if m == "title":
		_careers = range(GS.slots.size()).map(func(i): return GS.peek(i))
		_last = GS.last_slot()
	show()
	queue_redraw()

## Out of an app, to the phone's home screen. False when already there.
func back() -> bool:
	if page == "" or mode in ["guide", "news"]:
		return false
	turn_to("controls" if page == "guide" else "")
	return true

## On through the guide, or back. Past the last page it is over.
func turn_leaf(by: int) -> void:
	if leaf + by >= GUIDE.size():
		_close_guide()
		return
	leaf = maxi(0, leaf + by)
	Sfx.play("click")
	queue_redraw()

func _close_guide() -> void:
	if mode == "guide": # a new career: off you go
		_pick("resume")
	else:
		leaf = 0
		back()

## Folds the paper away: out into the street, or back to the pause menu.
func close_paper() -> void:
	Sfx.play("click")
	if mode == "news":
		_pick("resume")
	else:
		back()

func go_offer(o: Dictionary) -> void:
	GS.news.head_for(o)
	Sfx.play("click")
	queue_redraw()

func turn_to(p: String) -> void:
	page = p
	queue_redraw()

func _pick(what: String) -> void:
	chosen.emit(what)

func _draw() -> void:
	fresh()
	var cx := floorf(size.x * 0.5)
	if mode == "summary":
		_summary(cx)
		return
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.03, 0.04, 0.08, 0.38 if mode in ["title", "guide"] else 0.66))
	if page == "guide":
		_guide()
		return
	if page == "news":
		Paper.draw(self)
		return
	var y := floorf(size.y * 0.5) - 62
	var left := cx - 268
	var r := Rect2(cx + 34, floorf(size.y * 0.5) - 166, 240, 332)
	if tall(): # the name above the phone
		var head := 166.0 if mode == "title" else 100.0
		left = cx - 120
		y = floorf(maxf(8.0, (size.y - head - 332.0) * 0.45))
		r.position = Vector2(cx - 120, y + head)
	if mode == "pause":
		shadow_text(Vector2(left, y), "PAUSED", Color.WHITE, 64)
		shadow_text(Vector2(left + 2, y + 58), "This is a test ride:" if testing else "The game saves at the", TEXT)
		shadow_text(Vector2(left + 2, y + 73), "nothing is saved." if testing else "end of each day.", TEXT)
	else:
		shadow_text(Vector2(left, y), "HANOI", Color.WHITE, 80)
		shadow_text(Vector2(left, y + 54), "RUSH", Color("3ddc84"), 80)
		shadow_text(Vector2(left + 2, y + 122), "Plan the route. Beat the traffic.", TEXT)
		shadow_text(Vector2(left + 2, y + 137), "Mind the train.", TEXT)
	phone(r)
	text(r.position + Vector2(13, 5), GS.clock_text(GS.minute), Color.WHITE)
	Glyphs.put(self, Glyphs.sky(GS.weather.kind(GS.minute), GS.minute), Vector2(r.end.x - 27, r.position.y + 6))
	var s := Rect2(r.position + Vector2(7, 23), r.size - Vector2(14, 32))
	rbox(s, PANEL, 5)
	s = s.grow(-9)
	match page:
		"settings": _settings(s)
		"controls": _controls(s)
		"sleep": _find_bed(s)
		"careers": _pick_career(s)
		"wipe": _confirm(s)
		_: _home(s)

static var _version := ""

## The number in version.txt, which goes up with every release.
static func version() -> String:
	if _version == "":
		_version = FileAccess.get_file_as_string("res://version.txt").strip_edges()
	return _version

func _home(s: Rect2) -> void:
	var top := Rect2(s.position, Vector2(s.size.x, 84 if mode == "pause" else 56))
	if mode == "pause":
		_card(top, "Resume", "[Esc]", GS.money, "resume")
	elif _last >= 0:
		_card(top, "Continue", "Career %d, day %d" % [_last + 1, int(_careers[_last].day)], maxi(0, int(_careers[_last].money)), "continue")
	else:
		_card(top, "New game", "Day 1", GS.START_MONEY, "careers")
	var apps := []
	if mode == "title":
		if _last >= 0:
			apps.append(["box", "Careers", "New game", "d8432e", _pick.bind("careers")])
		if not Touch.phone(): # it takes a mouse and keys
			apps.append(["picture", "Map editor", "Map editor", "2f6fd0", _pick.bind("edit")])
	else:
		apps.append(["radio", "Radio", "Radio", "8a5a34", _pick.bind("radio")])
		apps.append(["silent" if Sfx.muted else "speaker", "Sound", "Sound", "2f6fd0", _pick.bind("mute")])
	apps.append(["gear", "Settings", "Settings", "56627a", turn_to.bind("settings")])
	apps.append(["keys", "Controls", "Controls", "6a4fb0", turn_to.bind("controls")])
	if mode == "pause":
		if not testing:
			apps.append(["bed", "Sleep", "Sleep", "8f6fd8", turn_to.bind("sleep")])
		apps.append(["door", "Editor" if testing else "Quit", "Back to map editor" if testing else "Quit to title", "a83a30", _pick.bind("edit" if testing else "leave")])
	elif not OS.has_feature("web"): # a browser tab has its own way out
		apps.append(["door", "Quit", "Quit", "a83a30", _pick.bind("quit")])
	for i in apps.size():
		_app(Vector2(s.position.x + (i % 3) * 71.0, top.end.y + 16 + (i / 3) * 74), apps[i])
	if mode == "pause" and not testing:
		button(Rect2(s.position.x, s.end.y - 42, s.size.x, 22), "Read today's paper", turn_to.bind("news"), true, Color("8a7440"))
	if mode == "pause":
		text_mid(Vector2(s.get_center().x, s.end.y - 16), "Radio: " + Sfx.radio.station_name() if Sfx.radio.station >= 0 else "Radio is off", DIM)
	elif mode == "title":
		text_mid(Vector2(s.get_center().x, s.end.y - 16), "Version " + version(), DIM)

## The big green tile: carry on where you were.
func _card(r: Rect2, title: String, side: String, money: int, what: String) -> void:
	var over := hit(r, _pick.bind(what))
	labels[title] = r
	rbox(r, APP.lightened(0.1) if over else APP, 7, Color.WHITE if over else Color.TRANSPARENT)
	var x := r.position.x + 10
	text(Vector2(x, r.position.y + 7), title, Color.WHITE)
	text_right(Vector2(r.end.x - 10, r.position.y + 7), side, Color("d4f5e0"))
	text(Vector2(x, r.position.y + 21), GS.cash(money), GOLD, 32)
	if mode != "pause":
		return # how far the company is stays off the title screen
	bar(Rect2(x, r.position.y + 53, r.size.x - 20, 6), float(GS.company.riders().size()) / Company.BIG if GS.company.registered else float(money) / Company.FEE, GOLD, APP.darkened(0.4))
	text(Vector2(x, r.position.y + 63), "%d of %d company riders" % [GS.company.riders().size(), Company.BIG] if GS.company.registered else "of %s to start a company" % GS.cash(Company.FEE), Color("d4f5e0"))

## An app on the home screen: [icon, caption, name for the tests, colour, what it does].
func _app(p: Vector2, a: Array) -> void:
	var r := Rect2(p, Vector2(62, 62))
	var over := hit(r, a[4])
	labels[a[2]] = r
	var tile := Rect2(p + Vector2(12, 0), Vector2(38, 38))
	rbox(tile, Color(a[3]).lightened(0.15) if over else Color(a[3]), 9, Color.WHITE if over else Color.TRANSPARENT)
	Glyphs.put(self, a[0], tile.position + Vector2(10, 10), 2)
	text_mid(p + Vector2(31, 43), a[1], Color.WHITE)

## Three saved games side by side: carry one on, or begin in an empty one.
func _pick_career(s: Rect2) -> void:
	_head(s, "Choose a career")
	for i in _careers.size():
		var d: Dictionary = _careers[i]
		var r := Rect2(s.position + Vector2(0, 26 + i * 77), Vector2(s.size.x, 72))
		var x := r.position.x + 9
		var tap := Rect2(r.position, Vector2(r.size.x, 48)) if not d.is_empty() else r
		var over := hit(tap, _pick.bind("career_%d" % i))
		labels["Career %d" % (i + 1)] = tap
		rbox(r, APP if not d.is_empty() else PANEL2, 7, Color.WHITE if over else Color.TRANSPARENT)
		text(Vector2(x, r.position.y + 5), "Career %d" % (i + 1), Color.WHITE)
		if d.is_empty():
			text(Vector2(x, r.position.y + 27), "New game", LIME)
			text(Vector2(x, r.position.y + 47), "Empty", DIM)
			continue
		text_right(Vector2(r.end.x - 9, r.position.y + 5), "Day %d" % int(d.day), Color("d4f5e0"))
		var money := maxi(0, int(d.money))
		text(Vector2(x, r.position.y + 18), GS.cash(money), GOLD, 32)
		var firm = d.get("company")
		var owns: bool = firm is Dictionary and firm.get("registered", false)
		text(Vector2(x, r.position.y + 52), fit(str(firm.name) if owns else "%d deliveries" % int(d.get("total", 0)), r.size.x - 96), Color("d4f5e0"))
		var b := Rect2(r.end.x - 78, r.position.y + 50, 72, 18)
		button(b, "Start over", _ask_wipe.bind(i), true, Color("d85545"))
		labels["Start over %d" % (i + 1)] = b
	button(Rect2(s.position.x, s.end.y - 22, s.size.x, 22), "Back", back, true, Color("56627a"))

func _ask_wipe(i: int) -> void:
	_wipe = i
	turn_to("wipe")

func _confirm(s: Rect2) -> void:
	_head(s, "Start over?", 4.0)
	text(s.position + Vector2(2, 44), "Career %d, day %d, will be" % [_wipe + 1, int(_careers[_wipe].get("day", 1))], TEXT)
	text(s.position + Vector2(2, 59), "replaced by a new game.", TEXT)
	button(Rect2(s.position + Vector2(0, 92), Vector2(s.size.x, 26)), "Start over", _pick.bind("over_%d" % _wipe), true, Color("d85545"))
	button(Rect2(s.position + Vector2(0, 124), Vector2(s.size.x, 26)), "Keep it", turn_to.bind("careers"))

## The way to the nearest bed, or giving up right here.
func _find_bed(s: Rect2) -> void:
	_head(s, "Sleep", 4.0)
	var lost := 0
	for p in GS.cargo:
		lost += int(p.fee * 0.4)
	var short := GS.energy < GS.bed_need()
	var lines := [[fit(CityData.home(GS.near_bed).name, s.size.x - 4), TEXT], ["%.1f km, %s" % [GS.bed_dist / 1000.0, "yours" if GS.mine(GS.near_bed) else GS.cash(GS.rent(GS.near_bed)) + " a night"], TEXT],
		["Takes %d%% stamina" % ceili(GS.bed_need() * 100.0), TEXT], ["You have %d%%" % roundi(GS.energy * 100.0), RED if short else LIME],
		["Too far: you may pass out!" if short else "Press F at the door to sleep.", RED if short else DIM]]
	for i in lines.size():
		text(s.position + Vector2(2, 42 + i * 15), lines[i][0], lines[i][1])
	button(Rect2(s.position + Vector2(0, 124), Vector2(s.size.x, 24)), "Show the way", _pick.bind("way_bed"), true, Color("8f6fd8"))
	button(Rect2(s.position + Vector2(0, 153), Vector2(s.size.x, 24)), "Keep riding", _pick.bind("resume"))
	text(s.position + Vector2(2, 188), "Or stop here: %d%% stamina" % roundi(GS.GROGGY * 100.0), DIM)
	text(s.position + Vector2(2, 202), "tomorrow" + (", %d undelivered -%s" % [GS.cargo.size(), GS.cash(lost)] if GS.cargo.size() > 0 else ""), DIM)
	button(Rect2(s.position + Vector2(0, 221), Vector2(s.size.x, 24)), "Sleep in the street", _pick.bind("street"), true, Color("a83a30"))

## The name of a page, big and in the middle.
func _head(s: Rect2, title: String, y := -7.0) -> void:
	text_mid(Vector2(s.get_center().x, s.position.y + y), title, GOLD, 32)

func _settings(s: Rect2) -> void:
	_head(s, "Settings")
	var y := s.position.y + 27
	var rows := [["Pixels", ["chunky", "fine", "sharp"][pixels], "pixels", true],
			["Graphics", "cel-shaded" if Cel.on else "standard", "look", true],
			["Camera", ("isometric" if still else "aerial") if iso else "chase", "view", true],
			["Radio", Sfx.radio.station_name() if Sfx.radio.station >= 0 else "off", "radio", true],
			["Radio volume", ["quiet", "normal", "loud"][Sfx.radio.level], "radio_level", Sfx.radio.station >= 0],
			["Sound", "off" if Sfx.muted else "on", "mute", true],
			["Touch controls", Touch.MODES[Touch.mode], "touch", true]]
	if Touch.phone() and OS.has_feature("web"): # for a phone whose rotation is locked
		rows.append(["Screen", "on its side" if Touch.sideways else "as held", "screen", true])
	for q in rows:
		var r := Rect2(s.position.x, y, s.size.x, 25)
		var over := false
		if q[3]:
			over = hit(r, _pick.bind(q[2]))
			labels[q[0]] = r
		rbox(r, PANEL2.lightened(0.1) if over else PANEL2, 5)
		text(r.position + Vector2(8, 5), q[0], TEXT if q[3] else DIM.darkened(0.3))
		text_right(Vector2(r.end.x - 8, y + 5), q[1], Color("6fe3a0") if q[3] else DIM.darkened(0.3))
		y += 28
	button(Rect2(s.position.x, s.end.y - 22, s.size.x, 22), "Back", back, true, Color("56627a"))

const KEYS := [["W S", "throttle, brake"], ["A D", "steer"], ["Space", "slide"], ["F", "enter, buy"], ["Tab", "route planner"], ["Q E", "turn the camera"],
	["C", "look back"], ["V", "next camera (3)"], ["Wheel", "zoom view or phone map"], ["G X", "take a ride, or not"], ["P", "phone up, down"], ["H", "horn"], ["R", "next radio station"], ["M", "sound on, off"], ["F11", "full screen"], ["Esc", "pause"]]

const THUMBS := [["Joystick", "up to go, down to"], ["", "brake, sides to steer"], ["horn", "horn"], ["map", "route planner"], ["camera", "next camera (3)"],
	["Drag", "turn the camera"], ["Pinch", "zoom view or map"], ["Green", "button: enter, buy"], ["Phone", "tap the tab to fold"], ["bell", "job alerts on, off"], ["way", "navigation on, off"], ["pause", "pause, radio, sound"]]

func _controls(s: Rect2) -> void:
	_head(s, "Controls")
	var y := s.position.y + 25
	for k in THUMBS if Touch.on() else KEYS:
		if Glyphs.ART.has(k[0]):
			Glyphs.put(self, k[0], Vector2(s.position.x + 1, y + 3))
		else:
			text(Vector2(s.position.x + 1, y), k[0], GOLD)
		text(Vector2(s.position.x + (64 if Touch.on() else 48), y), k[1], TEXT)
		y += 14 if Touch.on() else 13
	text(Vector2(s.position.x + 1, y + 1), "Green ring: deliver here", Color("6fe3a0"))
	button(Rect2(s.position.x, s.end.y - 22, 100, 22), "How to play", turn_to.bind("guide"))
	button(Rect2(s.position.x + 108, s.end.y - 22, 100, 22), "Back", back, true, Color("56627a"))

## What a new rider needs to know: [title, three of [picture in assets/guide, name, words, icon after them if any], a name may be [icon, name], the line below].
## A pair of words is by keys and by touch.
const GUIDE := [
	["Deliver parcels", [
		["pick_up", "1. Pick up", "Pick up parcels at the warehouse", "warehouse"],
		["plan", "2. Plan", "Organise your delivery route efficiently"],
		["deliver", "3. Deliver", "Stop in the green ring to hand it over. Late ones pay less."]],
		["W S: go and brake.  A D: steer.  Esc, Controls: all keys.", "Ride with the joystick. More under pause, Controls."]],
	["Take passengers", [
		["hail", "1. Find", ["Stop beside someone waving, or click a face on the map", "Stop beside someone waving, or tap a face on the map"]],
		["seat", "2. Ride", "Ride the way they like and they tip. Too rough and they get off."],
		["drop", "3. Drop off", "Stop in the blue ring to get paid"]],
		"One passenger at a time, and no parcels with them."],
	["Keep going", [
		["fuel", ["fuel_bar", "Fuel"], "Fill up at a petrol station. If you run dry, you push."],
		["smoke", ["bike_bar", "Bike"], "Try to keep your bike in good condition!"],
		["sleep", ["stamina_bar", "Stamina"], "Nothing beats a good night's sleep. Find a place to sleep when you are out of stamina."]],
		"The three bars are next to your speed."],
	["Get better", [
		["garage", "Garage", "Repairs, upgrades, new bikes and cars"],
		["train", "Gym", "Pay for training. Pick a path in the skill tree."],
		["shop", "Shops", "Helmets, clothes, phones and more..."]],
		"Look for their signs in the street and on the map."],
	["Money and company", [
		["bank", "Bank", "Savings earn {save}% a day. A loan charges {loan}% interest a day."],
		["office", "Company", "Create your own delivery company"],
		["team", "Team", "Manage your staff, keep them delivering!"]],
		""],
]

func _said(q: Variant) -> String:
	var s: String = (q[1] if Touch.on() else q[0]) if q is Array else q
	return s.format({"save": roundi(Bank.SAVE_RATE * 100), "loan": roundi(Bank.LOAN_RATE * 100)})

## A card over the street, with three pictures side by side, or below each other upright.
func _guide() -> void:
	var g: Array = GUIDE[leaf]
	var end := leaf == GUIDE.size() - 1
	var up := tall()
	var pic := Vector2(144, 96)
	var foot := _wrap(_said(g[2]), 268.0 if up else 456.0)
	var card := Vector2(284, 416) if up else Vector2(480, 266)
	var r := Rect2(((size - card) * 0.5).floor(), card)
	rbox(r.grow(3), INK, 9)
	rbox(r, PANEL, 7, LINE)
	rbox(Rect2(r.position, Vector2(r.size.x, 34)), APP.darkened(0.25), 7, Color.TRANSPARENT, 1, 1)
	text_mid(Vector2(r.get_center().x, r.position.y + 2), g[0], Color.WHITE, 32)
	var x := r.position.x + (8 if up else 12)
	var y := r.position.y + 42
	for q in g[1]:
		var at := Rect2(Vector2(x, y), pic)
		draw_rect(at.grow(1), INK)
		draw_texture_rect(_photo(q[0]), at, false)
		var p := Vector2(at.end.x + 8, y) if up else Vector2(x, at.end.y + 4)
		if q[1] is Array:
			draw_texture(Glyphs.shape(q[1][0]), p + Vector2(0, 3), GOLD)
			text(p + Vector2(14, 0), q[1][1], GOLD)
		else:
			text(p, q[1], GOLD)
		for l in _wrap(_said(q[2]), r.end.x - 6 - p.x if up else pic.x + 4):
			p.y += 14
			text(p, l, TEXT)
		if q.size() > 3:
			place_badge(p + Vector2(width(_wrap(_said(q[2]), r.end.x - 6 - p.x if up else pic.x + 4)[-1]) + 12, 7), q[3], MapView.POI_COL[q[3]])
		if up:
			y += pic.y + 8
		else:
			x += pic.x + 12
	y = r.end.y - 36 - foot.size() * (14 if foot.size() > 1 or not up else 21)
	for l in foot:
		text_mid(Vector2(r.get_center().x, y), l, Color("6fe3a0"))
		y += 14
	var by := r.end.y - 30
	if not end:
		button(Rect2(r.position.x + 8, by, 56, 24), "Skip" if mode == "guide" else "Close", _close_guide, true, Color("56627a"))
	for i in GUIDE.size(): # where you are
		draw_rect(Rect2(r.get_center().x - GUIDE.size() * 6 + i * 12 + (0 if not up else -35), by + 9, 6, 6), GOLD if i == leaf else LINE)
	if leaf > 0:
		button(Rect2(r.end.x - 164 if not up else r.end.x - 142, by, 56, 24), "Back", turn_leaf.bind(-1), true, Color("56627a"))
	var wide := 92.0 if not up else 74.0
	button(Rect2(r.end.x - 8 - wide, by, wide, 24), "Next" if not end else ("Ride!" if mode == "guide" else "Done"), turn_leaf.bind(1))

static var _photos := {}

func _photo(id: String) -> Texture2D:
	if not _photos.has(id):
		_photos[id] = load("res://assets/guide/%s.png" % id)
	return _photos[id]

func _summary(cx: float) -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.05, 0.06, 0.1, 0.8))
	var up := tall()
	var r := Rect2(cx - 190, 34, 380, size.y - 78) if not up else Rect2(cx - 170, 48, 340, minf(size.y - 146, 520))
	var edge := r.position.x + (230 if not up else 320)
	var wide := 350.0 if not up else 304.0
	phone(r.grow(7))
	rbox(r, PANEL, 5)
	rbox(Rect2(r.position, Vector2(r.size.x, 38)), APP.darkened(0.15), 5, Color.TRANSPARENT, 1, 1)
	text_mid(Vector2(cx, r.position.y + 4), "Day %d done" % log.day, Color.WHITE, 32)
	var net: int = log.fees + log.tips - log.fuel - log.repair - log.food - log.fines - log.rent - log.get("gym", 0) + log.company + log.bank
	var rows := [["Delivery fees", log.fees, 1], ["Tips and streaks", log.tips, 1], ["Fuel", log.fuel, -1], ["Repairs", log.repair, -1], ["Food and coffee", log.food, -1], ["Fines and failed parcels", log.fines, -1], ["Rent", log.rent, -1]]
	if log.get("gym", 0) > 0:
		rows.append(["Training", log.gym, -1])
	if GS.company.registered:
		rows.insert(2, ["Your company", absi(log.company), 1 if log.company >= 0 else -1])
	if log.bank != 0 or GS.bank.loan > 0:
		rows.append(["Bank, you owe %s" % GS.cash(GS.bank.loan) if GS.bank.loan > 0 else "Bank interest", absi(log.bank), 1 if log.bank >= 0 else -1])
	var y := r.position.y + 46
	var step := 16.0 if rows.size() < 9 else 14.0
	for w in rows:
		text(Vector2(r.position.x + 20, y), w[0], TEXT)
		text_right(Vector2(edge, y), GS.cash(w[1] * w[2]), DIM if w[1] == 0 else (LIME if w[2] > 0 else RED))
		y += step
	draw_line(Vector2(r.position.x + 20, y + 1), Vector2(edge, y + 1), LINE)
	text(Vector2(r.position.x + 20, y + 4), "Today", GOLD)
	text_right(Vector2(edge, y + 4), GS.cash(net), LIME if net >= 0 else RED)
	var x := r.position.x + 256
	var km: float = log.metres / 1000.0
	var per: float = log.fees / maxf(km, 0.1)
	var grade := "D"
	for g in [["S", 260.0], ["A", 190.0], ["B", 130.0], ["C", 75.0]]:
		if log.drops < 4:
			grade = "-"
			break
		if per >= g[1]:
			grade = g[0]
			break
	var side := [["Drops", str(log.drops)], ["Late", str(log.late)], ["Failed", str(log.failed)], ["Best streak", str(log.best_streak)], ["Ridden", "%.1f km" % km], ["Per km", GS.cash(roundi(per))]]
	var yy := r.position.y + 46
	if up: # below the money instead of beside it, in two columns
		for i in side.size():
			var at := Vector2(r.position.x + 20 + (i / 3) * 160, y + 32 + (i % 3) * 16)
			text(at, side[i][0], DIM)
			text_right(at + Vector2(140, 0), side[i][1], TEXT)
		text(Vector2(r.position.x + 20, y + 92), "Route efficiency", DIM)
		text_right(Vector2(edge, y + 84), grade, GOLD, 32)
		y += 92
		side = []
	for s in side:
		text(Vector2(x, yy), s[0], DIM)
		text_right(Vector2(r.end.x - 16, yy), s[1], TEXT)
		yy += 16
	if not up:
		text(Vector2(x, yy + 8), "Route", DIM)
		text(Vector2(x, yy + 20), "efficiency", DIM)
		text_right(Vector2(r.end.x - 18, yy + 6), grade, GOLD, 32)
	var l := GS.level()
	var goal: Array = GS.LEVELS[mini(l + 1, GS.LEVELS.size() - 1)]
	y += 26 if rows.size() > 7 else 34
	text(Vector2(r.position.x + 20, y), "Rank: %s" % GS.LEVELS[l][1], TEXT)
	if l + 1 < GS.LEVELS.size():
		bar(Rect2(r.position.x + 20, y + 17, edge - r.position.x - 20, 6), float(GS.delivered_total) / goal[0], Color("4a8fd8"))
		text(Vector2(r.position.x + 20, y + 24), "%d/%d drops to %s" % [GS.delivered_total, goal[0], goal[1]], DIM)
	y += 40 if rows.size() > 7 else 48
	var firm: String = "Own company: %s / %s to start one" % [GS.cash(GS.money), GS.cash(Company.FEE)] if not GS.company.registered else fit("%s: %d riders%s" % [GS.company.name, GS.company.riders().size(), ", the biggest in Hanoi" if GS.won else " of %d" % Company.BIG], wide)
	for part in _wrap(firm, wide):
		text(Vector2(r.position.x + 20, y), part, GOLD)
		y += 15
	y -= 15
	if log.passed_out:
		for part in _wrap("You passed out in the street: %d%% stamina tomorrow" % roundi(GS.GROGGY * 100.0), wide):
			y += 15
			text(Vector2(r.position.x + 20, y), part, RED)
	var foot := r.end.y + 16
	button(Rect2(cx - 204, size.y - 30, 110, 20) if not up else Rect2(cx - 176, foot, 130, 28), "Garage", _pick.bind("shop"), true, Color("f08a3c"))
	button(Rect2(cx - 88, size.y - 30, 160, 20) if not up else Rect2(cx - 40, foot, 216, 28), "Sleep in, start 12:00", _pick.bind("noon"), GS.wake < GS.NOON, Color("8f6fd8"))
	button(Rect2(cx + 78, size.y - 30, 126, 20) if not up else Rect2(cx - 176, foot + 34, 352, 34), "Day %d, %s" % [GS.day, GS.clock_text(GS.wake)], _pick.bind("next"))
	var line := "After 21:00: pay +50% and empty roads"
	var today := Calendar.names(Calendar.on(GS.day))
	var soon := "Tomorrow: %s" % today if today != "" else Calendar.ahead(log.day)
	draw_rect(Rect2(0, 2, size.x, 23 if not up else 36), Color(0.05, 0.06, 0.1, 0.6))
	if up:
		text_mid(Vector2(cx, 5), line, Color("ff9ec4"))
		text_mid(Vector2(cx, 20), fit(soon, size.x - 12), Color("ff9ec4"))
	else:
		text_mid(Vector2(cx, 5), soon + "     " + line, Color("ff9ec4"))
