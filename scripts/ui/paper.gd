class_name Paper
## The morning paper, drawn over the street before you set out: the story of the day, where it
## is crowded, the weather, and what is cheap or free. Upright it is one column.
## An old broadsheet: blackletter over book type on a yellowed, torn sheet (tools/newspaper.py makes it).

const INK := Color("2b2015")
const FADED := Color("6a5130")
const ACCENT := Color("7a2415")
const SHADE := Color("d9c08a")
const SHEET := Color("f0e2bd")
const SIZE := {"mast": 38.0, "lead": 23.0, "body": 12.5, "bold": 12.5}
const FACES := {"mast": "GrenzeGotisch", "lead": "OldStandard-Bold", "body": "OldStandard-Regular", "bold": "OldStandard-Bold"}
static var _faces := {}
static var _sheet: Texture2D          ## held on to: a picture let go of while it is on the screen turns white

static func face(k: String) -> Font:
	if not _faces.has(k):
		var f := FontVariation.new()
		f.base_font = load("res://fonts/%s.ttf" % FACES[k])
		if k == "mast":
			f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		else:
			f.variation_embolden = 0.35 # its hairlines are lost on a small screen
		_faces[k] = f
	return _faces[k]

static func wide_of(s: String, k: String, fs := 0.0) -> float:
	var at: float = fs if fs > 0.0 else float(SIZE[k])
	return face(k).get_string_size(s, 0, -1, roundi(at * 3.0)).x / 3.0

## Words with their foot at p; side -1 left, 0 middle, 1 right.
static func say(ui: Menus, p: Vector2, s: String, k: String, col: Color, side := -1, fs := 0.0) -> void:
	s = Touch.words(s)
	var at: float = fs if fs > 0.0 else float(SIZE[k])
	var w := wide_of(s, k, at)
	p.x -= [0.0, w * 0.5, w][side + 1]
	# drawn at three times the size, so that half sizes come out right and sharp
	ui.draw_set_transform(p, 0.0, Vector2.ONE / 3.0)
	ui.draw_string(face(k), Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(at * 3.0), col)
	ui.draw_set_transform(Vector2.ZERO)

static func cut_to(s: String, k: String, w: float) -> String:
	if wide_of(s, k) <= w:
		return s
	while s.length() > 1 and wide_of(s + "…", k) > w:
		s = s.left(-1)
	return s.strip_edges() + "…"

static func in_lines(s: String, w: float, face := "body") -> Array:
	var out := [""]
	for q in s.split(" "):
		var longer: String = (out[-1] + " " + q).strip_edges()
		if wide_of(longer, face) > w and out[-1] != "":
			out.append(q)
		else:
			out[-1] = longer
	return out

static func press(ui: Menus, r: Rect2, label: String, cb: Callable, on := true) -> void:
	var fill := ACCENT if on else SHADE
	if on and r.has_point(ui.mouse):
		fill = fill.lightened(0.15)
	ui.rbox(r, fill, 4, fill.darkened(0.25))
	say(ui, Vector2(r.get_center().x, r.get_center().y + 4), label, "bold", SHEET if on else FADED, 0)
	ui.labels[label] = r
	if on:
		ui.hot.append([r, cb, null])

static func draw(ui: Menus) -> void:
	var up := ui.tall()
	var card := Vector2(284, minf(584, ui.size.y - 12.0)) if up else Vector2(600, 344)
	var r := Rect2(((ui.size - card) * 0.5).floor(), card)
	ui.draw_rect(Rect2(r.position + Vector2(5, 5), card - Vector2(3, 3)), Color(0, 0, 0, 0.4))
	_sheet = load("res://assets/paper/%s.webp" % ("tall" if up else "wide"))
	ui.draw_texture_rect(_sheet, r, false)
	var x := r.position.x + 14
	var wide := r.size.x - 28
	var y := r.position.y + 9
	var mid := r.get_center().x
	say(ui, Vector2(mid, y + 27), "Phố Sáng", "mast", INK, 0)
	y += 34
	_rule(ui, x, y, wide)
	say(ui, Vector2(x, y + 13), "Day %d" % GS.day, "body", FADED)
	if not up:
		say(ui, Vector2(mid, y + 13), "Hanoi's morning paper", "body", FADED, 0)
	say(ui, Vector2(x + wide, y + 13), Calendar.ahead(GS.day), "body", FADED, 1)
	y += 18
	_rule(ui, x, y, wide)
	y += 6
	if up:
		y = _story(ui, Rect2(x, y, wide, 92))
		y = _strange(ui, Rect2(x, y, wide, 0))
		y = _crowds(ui, Rect2(x, y + 2, wide, 0), r.end.y - y - 262.0)
		y = _weather(ui, Rect2(x, y + 3, wide, 0))
		_offers(ui, Rect2(x, y + 3, wide, 0))
	else:
		var left := floorf(wide * 0.57)
		_story(ui, Rect2(x, y, left - 8, 100))
		_strange(ui, Rect2(x, y + 68, left - 8, 0))
		_weather(ui, Rect2(x, y + 124, left - 8, 0))
		ui.draw_rect(Rect2(x + left, y, 0.67, 184), FADED)
		_crowds(ui, Rect2(x + left + 9, y, wide - left - 9, 0), 166.0)
		_offers(ui, Rect2(x, y + 187, wide, 0))
	var b := Rect2(mid - 80, r.end.y - 31, 160, 21)
	press(ui, b, "Start the day  [F]" if ui.mode == "news" else "Done  [F]", ui.close_paper)
	ui.labels["Close paper"] = b

static func _rule(ui: Menus, x: float, y: float, wide: float) -> void:
	ui.draw_rect(Rect2(x, y, wide, 1), INK)
	ui.draw_rect(Rect2(x, y + 2, wide, 0.34), INK)

## A section's name between two rules.
static func _head(ui: Menus, r: Rect2, title: String) -> float:
	var p := r.position
	for y: float in [0.0, 15.0]:
		ui.draw_rect(Rect2(p + Vector2(0, y), Vector2(r.size.x, 0.67)), INK)
	say(ui, Vector2(r.get_center().x, p.y + 11.5), title, "bold", INK, 0)
	return p.y + 18

static func _story(ui: Menus, r: Rect2) -> float:
	var s := GS.news.lead()
	var side := 56.0
	var pic := Rect2(r.position, Vector2(side, side))
	ui.draw_rect(pic, INK)
	ui.draw_rect(pic.grow(-1), SHADE)
	var t := Glyphs.tex(s[2])
	var times := int((side - 8.0) / maxf(t.get_width(), t.get_height()))
	Glyphs.put(ui, s[2], pic.get_center() - t.get_size() * times * 0.5, times)
	var at := Vector2(pic.end.x + 9, r.position.y + 19)
	var room := r.end.x - at.x
	var fs := minf(SIZE.lead, SIZE.lead * room / wide_of(s[0], "lead"))
	say(ui, at, s[0], "lead", ACCENT, -1, fs)
	at.y += 17
	for l in in_lines(s[1], room):
		say(ui, at, l, "body", INK)
		at.y += 14
	return maxf(at.y - 9, pic.end.y) + 6

## Something odd from somewhere in the world, true all the same.
static func _strange(ui: Menus, r: Rect2) -> float:
	var y := _head(ui, r, "Strange but true")
	for l in in_lines(Oddities.of(GS.day), r.size.x):
		say(ui, Vector2(r.position.x, y + 10), l, "body", INK)
		y += 13 if ui.tall() else 12
	return y + 3

static func _crowds(ui: Menus, r: Rect2, most: float) -> float:
	var y := _head(ui, r, "Roads today")
	var last := y + most
	var all := GS.news.crowds()
	if all.is_empty():
		say(ui, Vector2(r.position.x, y + 11), "Clear roads everywhere", "body", INK)
		return y + 16
	for q in all:
		var names: Array = Array(in_lines(q[0], r.size.x - 11, "bold")).slice(0, 2)
		if y + 28 + 12 * (names.size() - 1) > last:
			break
		ui.draw_rect(Rect2(r.position.x + 1, y + 5, 5, 5), ACCENT)
		for l in names:
			say(ui, Vector2(r.position.x + 11, y + 11), cut_to(l, "bold", r.size.x - 11), "bold", INK)
			y += 12
		y -= 12
		say(ui, Vector2(r.position.x + 11, y + 23.5), cut_to(q[1], "body", r.size.x - 11), "body", FADED)
		y += 28
	return y

static func _weather(ui: Menus, r: Rect2) -> float:
	var y := _head(ui, r, "Weather")
	var sky := GS.weather.blocks(GS.minute, GS.DAWN)
	var cell := floorf(r.size.x / maxi(sky.size(), 5))
	for i in sky.size():
		var q := r.position.x + cell * (i + 0.5)
		var p := Rect2(floorf(q - 17), y, 34, 28)
		ui.rbox(p, Color("4a5a78") if int(sky[i][0]) % 1440 in range(360, 1080) else Color("232c44"), 4)
		var id: String = {"part": "cloudy", "part_night": "cloudy"}.get(sky[i][2], sky[i][2])
		Glyphs.put(ui, id, Vector2(floorf(q - 13), y + 1), 2)
		say(ui, Vector2(q, y + 40), GS.clock_text(sky[i][0]), "body", INK, 0)
	return y + 44

static func _offers(ui: Menus, r: Rect2) -> float:
	var y := _head(ui, r, "Today only")
	var all := GS.news.offers
	var up := ui.tall()
	var wide := r.size.x if up else floorf((r.size.x + 6) / maxi(1, all.size())) - 6
	for i in all.size():
		var o: Dictionary = all[i]
		var q := Rect2(r.position.x + (0.0 if up else i * (wide + 6)), y, wide, 33)
		ui.draw_rect(q, Color(SHADE, 0.85))
		for l in [[q.position, Vector2(q.end.x, q.position.y)], [Vector2(q.position.x, q.end.y), q.end], [q.position, Vector2(q.position.x, q.end.y)], [Vector2(q.end.x, q.position.y), q.end]]:
			ui.draw_dashed_line(l[0], l[1], FADED, 0.67, 4.0)
		Glyphs.put(ui, o.icon, q.position + Vector2(5, 9), 2)
		var room := q.size.x - 34 - (62.0 if up else 28.0)
		say(ui, q.position + Vector2(31, 14), cut_to(o.title, "bold", room), "bold", ACCENT)
		say(ui, q.position + Vector2(31, 27), cut_to(o.where, "body", room), "body", INK)
		var going := GS.news.heading_for(o)
		var b := Rect2(q.end.x - 60, q.position.y + 8, 56, 19) if up else Rect2(q.end.x - 31, q.position.y + 8, 29, 18)
		press(ui, b, "On route" if going else "Go", ui.go_offer.bind(o), not going)
		ui.labels["Go %d" % i] = b
		if up:
			y += 35
	return y
