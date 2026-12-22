class_name Menus extends PixelUI
## Title, pause and end-of-day screens.

signal chosen(what: String)
var mode := ""
var log := {}
var pixels := 1
var iso := false
var buildings := 0
var testing := false         ## riding a map from the editor

func open(m: String) -> void:
	mode = m
	show()
	queue_redraw()

func _pick(what: String) -> void:
	chosen.emit(what)

func _draw() -> void:
	fresh()
	var cx := floorf(size.x * 0.5)
	match mode:
		"title":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0.05, 0.06, 0.1, 0.35))
			draw_rect(Rect2(0, 62, size.x, 74), Color(0.05, 0.06, 0.1, 0.8))
			text_mid(Vector2(cx, 62), "HANOI RUSH", GOLD, 64)
			text_mid(Vector2(cx, 116), "Plan the route. Beat the traffic. Mind the train.", TEXT)
			var y := 160
			if GS.has_save():
				button(Rect2(cx - 70, y, 140, 20), "Continue", _pick.bind("continue"))
				y += 25
			button(Rect2(cx - 70, y, 140, 20), "New game", _pick.bind("new"), true, Color("4a8fd8"))
			button(Rect2(cx - 70, y + 25, 140, 20), "Map editor", _pick.bind("edit"), true, Color("f08a3c"))
			if not OS.has_feature("web"): # a browser tab has its own way out
				button(Rect2(cx - 70, y + 50, 140, 20), "Quit", _pick.bind("quit"), true, Color("7a7f92"))
			_help(Vector2(cx, size.y - 74))
		"confirm":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0.05, 0.06, 0.1, 0.7))
			text_mid(Vector2(cx, 130), "Start over? Your current save will be replaced.", TEXT)
			button(Rect2(cx - 110, 160, 105, 20), "Start over", _pick.bind("new_yes"), true, Color("d85545"))
			button(Rect2(cx + 5, 160, 105, 20), "Keep it", _pick.bind("title"))
		"pause":
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0.05, 0.06, 0.1, 0.75))
			text_mid(Vector2(cx, 40), "Paused", GOLD, 32)
			button(Rect2(cx - 70, 74, 140, 20), "Resume  [Esc]", _pick.bind("resume"))
			button(Rect2(cx - 70, 97, 140, 20), "Pixels: " + ["chunky", "fine", "sharp"][pixels], _pick.bind("pixels"), true, Color("7a7f92"))
			button(Rect2(cx - 70, 120, 140, 20), "Camera: " + ("isometric" if iso else "chase"), _pick.bind("view"), true, Color("7a7f92"))
			button(Rect2(cx - 90, 143, 180, 20), "Buildings: " + ["lowered", "see-through", "whole"][buildings] if iso else "Buildings (isometric)", _pick.bind("buildings"), iso, Color("7a7f92"))
			button(Rect2(cx - 110, 166, 220, 20), "Radio: " + Sfx.radio.station_name() + "  [R]", _pick.bind("radio"), true, Color("8a5a34"))
			button(Rect2(cx - 90, 189, 180, 20), "Radio volume: " + ["quiet", "normal", "loud"][Sfx.radio.level], _pick.bind("radio_level"), Sfx.radio.station >= 0, Color("7a7f92"))
			button(Rect2(cx - 70, 212, 140, 20), "Sound on/off  [M]", _pick.bind("mute"), true, Color("7a7f92"))
			button(Rect2(cx - 90, 235, 180, 20), "Back to map editor" if testing else "Quit to title", _pick.bind("edit" if testing else "leave"), true, Color("d85545"))
			text_mid(Vector2(cx, 259), "This is a test ride: nothing is saved." if testing else "The game saves at the end of each shift.", DIM)
			_help(Vector2(cx, size.y - 74))
		"summary":
			_summary(cx)

func _help(p: Vector2) -> void:
	var lines := ["W/S or arrows: throttle, brake     A/D: steer     Space: slide     R: radio", "Tab: route planner     F: enter, buy     H: horn     F11: full screen     Green ring: deliver", "Q/E: turn camera     Wheel: zoom     V: chase / isometric     C: look back / quarter turn"]
	draw_rect(Rect2(p.x - 302, p.y - 4, 604, 54), Color(0.05, 0.06, 0.1, 0.75))
	for i in lines.size():
		text_mid(p + Vector2(0, i * 15), lines[i], DIM)

func _summary(cx: float) -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.05, 0.06, 0.1, 0.8))
	var r := Rect2(cx - 190, 26, 380, size.y - 62)
	box(r)
	text_mid(Vector2(cx, r.position.y + 6), "Day %d done" % (GS.day - 1), GOLD, 32)
	var net: int = log.fees + log.tips - log.fuel - log.repair - log.food - log.fines - log.rent
	var rows := [["Delivery fees", log.fees, 1], ["Tips and streaks", log.tips, 1], ["Fuel", log.fuel, -1], ["Repairs", log.repair, -1], ["Food and coffee", log.food, -1], ["Fines and failed parcels", log.fines, -1], ["Room rent", log.rent, -1]]
	var y := r.position.y + 46
	for w in rows:
		text(Vector2(r.position.x + 20, y), w[0], TEXT)
		text_right(Vector2(r.position.x + 230, y), GS.cash(w[1] * w[2]), DIM if w[1] == 0 else (LIME if w[2] > 0 else RED))
		y += 16
	draw_line(Vector2(r.position.x + 20, y + 1), Vector2(r.position.x + 230, y + 1), LINE)
	text(Vector2(r.position.x + 20, y + 4), "Today", GOLD)
	text_right(Vector2(r.position.x + 230, y + 4), GS.cash(net), LIME if net >= 0 else RED)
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
	for s in side:
		text(Vector2(x, yy), s[0], DIM)
		text_right(Vector2(r.end.x - 16, yy), s[1], TEXT)
		yy += 16
	text(Vector2(x, yy + 8), "Route", DIM)
	text(Vector2(x, yy + 20), "efficiency", DIM)
	text_right(Vector2(r.end.x - 18, yy + 6), grade, GOLD, 32)
	var l := GS.level()
	var goal: Array = GS.LEVELS[mini(l + 1, GS.LEVELS.size() - 1)]
	y += 34
	text(Vector2(r.position.x + 20, y), "Rank: %s" % GS.LEVELS[l][1], TEXT)
	if l + 1 < GS.LEVELS.size():
		bar(Rect2(r.position.x + 20, y + 17, 210, 6), float(GS.delivered_total) / goal[0], Color("4a8fd8"))
		text(Vector2(r.position.x + 20, y + 24), "%d/%d drops to %s" % [GS.delivered_total, goal[0], goal[1]], DIM)
	y += 48
	text(Vector2(r.position.x + 20, y), "Own company: %s / %s" % [GS.cash(GS.money), GS.cash(GS.GOAL)] if not GS.won else "You own the company. Living the dream.", GOLD)
	button(Rect2(cx - 150, size.y - 30, 140, 20), "Upgrades", _pick.bind("shop"), true, Color("f08a3c"))
	button(Rect2(cx + 10, size.y - 30, 140, 20), "Start day %d" % GS.day, _pick.bind("next"))
