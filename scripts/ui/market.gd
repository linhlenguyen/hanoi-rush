class_name Market extends PixelUI
## Inside a gym, a sports club or a gear shop: what they train or sell.

signal closed
var place := {}
var note := ""

func open(p: Dictionary) -> void:
	place = p
	note = ""
	show()
	queue_redraw()

func close() -> void:
	hide()
	closed.emit()

func _done(ok: bool, what: String) -> void:
	Sfx.play("cash" if ok else "deny")
	if ok:
		note = what
		GS.save_game()

func _train(id: String) -> void:
	var ok := GS.buy(id)
	if ok:
		GS.advance(Gear.SESSION)
	_done(ok, "%s is now level %d. It is %s" % [GS.UPGRADES[id].name, GS.up[id], GS.clock_text(GS.minute)])

func _take(id: String) -> void:
	if GS.gear.has(id):
		GS.wear(id)
		Sfx.play("click")
		note = ""
	else:
		_done(GS.buy_gear(id), "You are wearing it" if Gear.ITEMS[id].slot != "phone" else "It is in your pocket")

func _draw() -> void:
	fresh()
	var gym: bool = place.kind == "gym"
	app_bar(place.name)
	text_right(Vector2(size.x - 10, 3), "You have " + GS.cash(GS.money), GOLD)
	var up := tall()
	var y := 28.0
	if gym:
		text(Vector2(12, y), "Training counts on every bike you ride.", TEXT)
		text(Vector2(12, y + 15), "A session takes %d minutes." % int(Gear.SESSION), DIM)
		y += 38
		var wide := minf(size.x - 20, 420.0)
		var x := floorf((size.x - wide) * 0.5)
		for id in place.data.trains:
			upgrade(Rect2(x, y, wide, 38), id, _train.bind(id))
			y += 42
	else:
		text(Vector2(12, y), "Things help while you wear or carry them, one of each kind." if not up else "You can use one of each kind.", TEXT)
		y += 22
		var goods := Gear.ITEMS.keys().filter(func(id): return Gear.ITEMS[id].slot in place.data.sells)
		var one: bool = up or goods.size() < 5
		var wide := size.x - 20 if up else (minf(size.x - 20, 420.0) if one else floorf((size.x - 26) * 0.5))
		var step := 38.0 if not up else minf(38.0, floorf((size.y - y - 32) / goods.size()))
		var n := 0
		for id in goods:
			var x := floorf((size.x - wide) * 0.5) if one else 10 + (n % 2) * (wide + 6)
			wares(Rect2(x, y, wide, step - 3), id, _take.bind(id))
			n += 1
			if one or n % 2 == 0:
				y += step
	if note != "":
		text(Vector2(12, size.y - 24), fit(note, size.x - 150), LIME)
	button(Rect2(size.x - 130, size.y - 28, 120, 22), "Done  [F]", close, true, Color("56627a"))
