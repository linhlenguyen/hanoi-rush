class_name Paper
## The morning paper, drawn over the street before you set out: the story of the day, where it
## is crowded, the weather, and what is cheap or free. Upright it is one column.

const SHEET := Color("ece2c6")
const PRINT := Color("2a2620")
const FADED := Color("75694f")
const ACCENT := Color("a8321f")
const SHADE := Color("dccfa9")

static func draw(ui: Menus) -> void:
	var up := ui.tall()
	var card := Vector2(284, 522) if up else Vector2(600, 344)
	var r := Rect2(((ui.size - card) * 0.5).floor(), card)
	ui.draw_rect(Rect2(r.position + Vector2(4, 4), card), Color(0, 0, 0, 0.45))
	ui.draw_rect(r, SHEET)
	var x := r.position.x + 10
	var wide := r.size.x - 20
	var y := r.position.y + 7
	var mid := r.get_center().x
	ui.text_mid(Vector2(mid, y), "PHỐ SÁNG", PRINT, 32)
	y += 30
	_rule(ui, x, y, wide)
	ui.text(Vector2(x, y + 2), "Day %d" % GS.day, FADED)
	if not up:
		ui.text_mid(Vector2(mid, y + 2), "Hanoi's morning paper", FADED)
	ui.text_right(Vector2(x + wide, y + 2), Calendar.ahead(GS.day), FADED)
	y += 17
	_rule(ui, x, y, wide)
	y += 6
	if up:
		y = _story(ui, Rect2(x, y, wide, 92))
		y = _crowds(ui, Rect2(x, y, wide, 0), 4)
		y = _weather(ui, Rect2(x, y + 4, wide, 0))
		_offers(ui, Rect2(x, y + 4, wide, 0))
	else:
		var left := floorf(wide * 0.57)
		_story(ui, Rect2(x, y, left - 8, 104))
		_weather(ui, Rect2(x, y + 108, left - 8, 0))
		ui.draw_rect(Rect2(x + left, y, 1, 170), FADED)
		_crowds(ui, Rect2(x + left + 9, y, wide - left - 9, 0), 5)
		_offers(ui, Rect2(x, y + 175, wide, 0))
	var b := Rect2(mid - 80, r.end.y - 28, 160, 23)
	ui.button(b, "Start the day  [F]" if ui.mode == "news" else "Done  [F]", ui.close_paper)
	ui.labels["Close paper"] = b

static func _rule(ui: Menus, x: float, y: float, wide: float) -> void:
	ui.draw_rect(Rect2(x, y, wide, 1), PRINT)

## A section's name, white on black.
static func _head(ui: Menus, r: Rect2, title: String) -> float:
	ui.draw_rect(Rect2(r.position, Vector2(r.size.x, 15)), PRINT)
	ui.text_mid(Vector2(r.get_center().x, r.position.y), title, SHEET)
	return r.position.y + 18

static func _story(ui: Menus, r: Rect2) -> float:
	var s := GS.news.lead()
	var small := ui.tall()
	var side := 56.0 if small else 82.0
	var pic := Rect2(r.position, Vector2(side, side))
	ui.draw_rect(pic, PRINT)
	ui.draw_rect(pic.grow(-1), SHADE)
	var t := Glyphs.tex(s[2])
	var times := int((side - 8.0) / maxf(t.get_width(), t.get_height()))
	Glyphs.put(ui, s[2], pic.get_center() - t.get_size() * times * 0.5, times)
	var at := Vector2(pic.end.x + 8, r.position.y - 4)
	var room := r.end.x - at.x
	ui.text(at + Vector2(0, 0 if ui.width(s[0], 32) <= room else 9), s[0], ACCENT, 32 if ui.width(s[0], 32) <= room else 16)
	at.y += 31
	for l in ui._wrap(s[1], room):
		ui.text(at, l, PRINT)
		at.y += 14
	return maxf(at.y, pic.end.y) + 6

static func _crowds(ui: Menus, r: Rect2, most: int) -> float:
	var y := _head(ui, r, "Crowded today")
	var all := GS.news.crowds().slice(0, most)
	if all.is_empty():
		ui.text(Vector2(r.position.x, y), "Clear roads everywhere", PRINT)
		return y + 16
	for c in all:
		ui.draw_rect(Rect2(r.position.x + 1, y + 5, 5, 5), ACCENT)
		ui.text(Vector2(r.position.x + 11, y), ui.fit(c[0], r.size.x - 11), PRINT)
		ui.text(Vector2(r.position.x + 11, y + 13), ui.fit(c[1], r.size.x - 11), FADED)
		y += 29
	return y

static func _weather(ui: Menus, r: Rect2) -> float:
	var y := _head(ui, r, "Weather")
	var sky := GS.weather.blocks(GS.minute, GS.DAWN)
	var cell := floorf(r.size.x / maxi(sky.size(), 5))
	for i in sky.size():
		var c := r.position.x + cell * (i + 0.5)
		var p := Rect2(floorf(c - 17), y, 34, 30) # the pictures are made for a dark ground
		ui.rbox(p, Color("4a5a78") if int(sky[i][0]) % 1440 in range(360, 1080) else Color("232c44"), 4)
		var id: String = {"part": "cloudy", "part_night": "cloudy"}.get(sky[i][2], sky[i][2])
		Glyphs.put(ui, id, Vector2(floorf(c - 13), y + 2), 2)
		ui.text_mid(Vector2(c, y + 30), GS.clock_text(sky[i][0]), PRINT)
	return y + 46

static func _offers(ui: Menus, r: Rect2) -> float:
	var y := _head(ui, r, "Today only")
	var all := GS.news.offers
	var up := ui.tall()
	var wide := r.size.x if up else floorf((r.size.x + 6) / maxi(1, all.size())) - 6
	for i in all.size():
		var o: Dictionary = all[i]
		var q := Rect2(r.position.x + (0.0 if up else i * (wide + 6)), y, wide, 36 if up else 54)
		ui.draw_rect(q, SHADE)
		ui.draw_dashed_line(q.position, Vector2(q.end.x, q.position.y), FADED, 1.0, 4.0)
		ui.draw_dashed_line(Vector2(q.position.x, q.end.y), q.end, FADED, 1.0, 4.0)
		Glyphs.put(ui, o.icon, q.position + Vector2(5, 9), 2)
		var room := q.size.x - 32 - (62.0 if up else 0.0)
		ui.text(q.position + Vector2(29, 3), ui.fit(o.title, room), ACCENT)
		ui.text(q.position + Vector2(29, 17), ui.fit(o.where, room), PRINT)
		var going := GS.news.heading_for(o)
		var b := Rect2(q.end.x - 60, q.position.y + 8, 56, 20) if up else Rect2(q.position.x + 28, q.end.y - 21, wide - 34, 18)
		ui.button(b, "On route" if going else "Go", ui.go_offer.bind(o), not going, Color("2f6fd0"))
		ui.labels["Go %d" % i] = b
		if up:
			y += 39
	return y
