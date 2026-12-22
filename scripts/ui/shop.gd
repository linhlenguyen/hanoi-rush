class_name Shop extends PixelUI
## Upgrades. Opened at a garage, or from the end-of-day screen.

signal closed
var at_garage := true
var note := ""
var _icons := {}

func _ready() -> void:
	for id in GS.UPGRADES:
		_icons[id] = load("res://assets/icons/%s.png" % id)

func open(garage: bool) -> void:
	at_garage = garage
	note = ""
	show()
	queue_redraw()

func close() -> void:
	hide()
	closed.emit()

func _buy(id: String) -> void:
	if GS.buy(id):
		Sfx.play("cash")
		note = "%s is now level %d" % [GS.UPGRADES[id].name, GS.up[id]]
		GS.save_game()
	else:
		Sfx.play("deny")

func _draw() -> void:
	fresh()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.07, 0.1, 0.95))
	text(Vector2(10, 4), "Garage & gear", GOLD)
	text_right(Vector2(size.x - 10, 4), "You have " + GS.cash(GS.money), GOLD if GS.money >= 0 else RED)
	var groups := {"RIDER": [], "BIKE": [], "CARGO": [], "PHONE": []}
	for id in GS.UPGRADES:
		groups[GS.UPGRADES[id].group].append(id)
	var cw := floorf((size.x - 28) / 2)
	_group("RIDER", groups.RIDER, Vector2(10, 22), cw)
	_group("BIKE", groups.BIKE, Vector2(18 + cw, 22), cw)
	_group("CARGO", groups.CARGO, Vector2(10, 178), cw)
	_group("PHONE", groups.PHONE, Vector2(18 + cw, 178), cw)
	var gy := 266.0
	var gr := Rect2(18 + cw, gy, cw, 46)
	box(gr, Color("3b2f16"), GOLD)
	text(gr.position + Vector2(6, 3), "Your own delivery company", GOLD)
	text(gr.position + Vector2(6, 17), "The dream: retire from the saddle", DIM)
	if GS.won:
		text_right(Vector2(gr.end.x - 6, gy + 30), "It's yours!", LIME)
	else:
		button(Rect2(gr.end.x - 84, gy + 26, 80, 17), GS.cash(GS.GOAL), _company, GS.money >= GS.GOAL, GOLD)
	var y := size.y - 24
	if at_garage:
		var rp := GS.repair_price()
		button(Rect2(10, y, 190, 18), "Repair bike %d%%  %s" % [roundi(GS.condition * 100), GS.cash(rp)] if rp > 0 else "Bike in top shape", _repair, rp > 0 and GS.money > 0, Color("f08a3c"))
	if note != "":
		text_mid(Vector2(size.x * 0.5, y - 18), note, LIME)
	button(Rect2(size.x - 130, y, 120, 18), "Done  [F]", close)

func _company() -> void:
	if GS.buy_company():
		Sfx.play("rank")
		note = "Congratulations, boss! Keep riding for fun."
		GS.save_game()

func _repair() -> void:
	if GS.repair():
		Sfx.play("cash")
		note = "Good as new" if GS.condition >= 1.0 else "Patched up to %d%%" % roundi(GS.condition * 100)

func _group(title: String, ids: Array, p: Vector2, w: float) -> void:
	text(p, title, DIM)
	var y := p.y + 15
	for id in ids:
		var u: Dictionary = GS.UPGRADES[id]
		var r := Rect2(p.x, y, w, 32)
		var c := GS.upgrade_cost(id)
		box(r, PANEL2 if r.has_point(mouse) else PANEL)
		draw_texture(_icons[id], r.position + Vector2(4, 4), Color.WHITE if GS.up[id] > 0 or GS.money >= c else Color(0.75, 0.75, 0.8))
		text(r.position + Vector2(33, 1), u.name, TEXT)
		for i in u.cost.size():
			draw_rect(Rect2(r.position + Vector2(138 + i * 9, 5), Vector2(7, 7)), GREEN if i < GS.up[id] else INK)
		text(r.position + Vector2(33, 15), u.desc, DIM)
		if c < 0:
			text_right(Vector2(r.end.x - 8, r.position.y + 1), "MAX", LIME)
		else:
			button(Rect2(r.end.x - 60, r.position.y + 2, 57, 15), GS.cash(c), _buy.bind(id), GS.money >= c, GREEN)
		y += 34
