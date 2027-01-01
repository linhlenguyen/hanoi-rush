class_name Market extends PixelUI
## Inside a gym, a sports club, a gear shop or a bank: what they train, sell or lend.

signal closed
var place := {}
var note := ""
var leaf := 0                      ## which shelf of a shop is in view
var chosen := "stamina"            ## the part of the skill tree you are looking at

func open(p: Dictionary) -> void:
	place = p
	note = ""
	leaf = 0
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
	_done(GS.train(id), "%s: level %d" % [GymTree.NODES[id].name, GS.up[id]])

func _look(id: String) -> void:
	chosen = id
	note = ""
	Sfx.play("click")

## What the chosen part of the tree does, what you have of it, and the next level.
func _lesson(r: Rect2) -> void:
	var n: Dictionary = GymTree.NODES[chosen]
	var lv: int = GS.up[chosen]
	var col: Color = GymTree.PATHS[n.path].col
	var open_ := GymTree.is_open(chosen, GS.up)
	box(r, PANEL, col)
	draw_texture(skill_icon(chosen), r.position + Vector2(6, 5))
	text(r.position + Vector2(36, 3), n.name, TEXT)
	text(r.position + Vector2(36 + width(n.name) + 8, 3), "%d/%d" % [lv, GymTree.peak(chosen)], col)
	var b := Rect2(r.end.x - 92, r.position.y + 6, 86, 24)
	var cost := GS.lesson(chosen)
	var line := ("Each level: " if n.per > 0 else "") + GymTree.says(chosen)
	if lv > 0 and n.per > 0:
		line += ". Now %d%%" % (n.per * lv)
	var y := r.position.y + (34.0 if tall() else 18.0)
	for l in _wrap(line, r.size.x - 14 if tall() else b.position.x - r.position.x - 44):
		text(Vector2(r.position.x + (7 if tall() else 36), y), l, DIM)
		y += MORE
	if cost < 0:
		text_right(Vector2(r.end.x - 10, r.position.y + 9), "MAX", LIME)
		return
	button(b, "Train %s" % GS.cash(cost), _train.bind(chosen), GS.can_train(chosen), GREEN)
	labels["train " + chosen] = b
	var why := ""
	if not open_:
		var names: Array = n.from.map(func(k): return GymTree.NODES[k].name)
		why = "Opens with %d levels of %s" % [GymTree.OPENS, " or ".join(names)]
	elif GS.money < cost:
		why = "%s short" % GS.cash(cost - GS.money)
	text(Vector2(r.position.x + (7 if tall() else 36), r.end.y - 17), why, GOLD if not open_ else RED)

func _take(id: String) -> void:
	if GS.gear.has(id):
		GS.wear(id)
		Sfx.play("click")
		note = ""
	else:
		_done(GS.buy_gear(id), "You are wearing it" if Gear.ITEMS[id].slot != "phone" else "It is in your pocket")

const STEPS := [100, 500, 1000000]  ## the last is all there is

func _bank(what: Callable, n: int, says: String) -> void:
	var moved: int = what.call(n)
	_done(moved > 0, says % GS.cash(moved))

## One side of the bank: what is there, what it does overnight, and two rows of buttons.
func _account(r: Rect2, title: String, sum: int, col: Color, lines: Array, rows: Array) -> void:
	box(r)
	var mid := r.get_center().x
	heading(Vector2(mid, r.position.y + 2), title, r.size.x - 12)
	text_mid(Vector2(mid, r.position.y + 34), GS.cash(sum), col, 32)
	var y := r.position.y + 70
	for l in lines:
		text_mid(Vector2(mid, y), l, DIM)
		y += 15
	y += 4
	var x := r.position.x + 8
	for w in rows: # [what, the most of it, the deed, what is said afterwards]
		text(Vector2(x, y + 4), w[0], TEXT if w[1] > 0 else DIM)
		var wide := floorf((r.size.x - 16 - 66) / 3.0)
		for i in 3:
			var q := Rect2(x + 66 + i * wide, y, wide - 4, 24)
			button(q, GS.cash(STEPS[i]) if i < 2 else "All" if w[0] != "Borrow" else "Most", _bank.bind(w[2], STEPS[i], w[3]), w[1] >= (STEPS[i] if i < 2 else 1))
			labels["%s %d" % [w[0], i]] = q
		y += 30

func _counter(y: float) -> void:
	var b := GS.bank
	var up := tall()
	var wide := size.x - 20 if up else floorf((size.x - 26) * 0.5)
	var high := 186.0
	_account(Rect2(10, y, wide, high), "Savings", b.savings, LIME if b.savings > 0 else DIM,
		["Earns %d%% every day" % roundi(Bank.SAVE_RATE * 100.0), "+%s tonight" % GS.cash(b.earns()) if b.savings > 0 else "Safe, and there when bills are due"],
		[["Put in", GS.money, b.put_in, "%s put in the bank"], ["Take out", b.savings, b.take_out, "%s taken out"]])
	_account(Rect2(10, y + high + 6, wide, high) if up else Rect2(16 + wide, y, wide, high), "Loan", b.loan, RED if b.loan > 0 else DIM,
		["Costs %d%% every day" % roundi(Bank.LOAN_RATE * 100.0) + (": -%s tonight" % GS.cash(b.costs()) if b.loan > 0 else ""), "You can borrow %s more" % GS.cash(b.room()) if b.room() > 0 else "They will not lend you more"],
		[["Borrow", b.room(), b.borrow, "%s borrowed"], ["Pay back", mini(GS.money, b.loan), b.pay_back, "%s paid back"]])
	y += high * (2.0 if up else 1.0) + (14.0 if up else 8.0)
	for l in _wrap("Interest you cannot pay is added to your loan, and your debt grows. The better your rank, the more you can borrow.", size.x - 24):
		text_mid(Vector2(size.x * 0.5, y), l, TEXT)
		y += 15

const SHELF := {"hat": "Hats", "clothes": "Clothes", "watch": "Watches", "phone": "Phones", "mask": "Masks"}

## A shop's things, a screenful at a time: [title, ids]. A long row takes two.
func shelves(high: float) -> Array:
	var out := []
	for slot in place.data.sells:
		var all := Gear.stock(place.data, slot)
		var each := 31.0 if tall() else 19.0 # side by side on a wide screen
		if all.size() * each + MORE * all.filter(two_lines).size() * (1.0 if tall() else 0.5) <= high:
			out.append([SHELF[slot], all])
		else:
			var half := ceili(all.size() / 4.0) * 2
			out.append([SHELF[slot], all.slice(0, half)])
			out.append([SHELF[slot] + " 2", all.slice(half)])
	return out

func _turn(i: int) -> void:
	leaf = i

func _draw() -> void:
	fresh()
	var gym: bool = place.kind == "gym"
	var y := title_bar(place.name) + 8.0
	var mid := size.x * 0.5
	var up := tall()
	var deal := GS.news.at_place(place.id)
	if place.kind == "bank":
		_counter(y)
	elif gym:
		var low := 82.0 if up else 52.0
		var foot := size.y - 32 - low
		if not deal.is_empty():
			text_mid(Vector2(mid, y - 2), "Today only: %s" % deal.title, GOLD)
			y += 12
		if up and foot - y < 385.0: # a short phone
			tree_rows(Vector2(8, y + 4), size.x - 16, chosen, _look)
		else:
			tree(Rect2(6, y, size.x - 12, foot - 4 - y), chosen, _look)
		_lesson(Rect2(6 if up else 10, foot, size.x - (12 if up else 20), low))
	else:
		var pages := shelves(size.y - y - 60)
		leaf = mini(leaf, pages.size() - 1)
		if pages.size() > 1:
			var broad := minf(110.0, floorf((size.x - 8.0) / pages.size()))
			var from := floorf(mid - broad * pages.size() * 0.5)
			for i in pages.size():
				var q := Rect2(from + i * broad + 2, y - 4, broad - 4, 22)
				button(q, pages[i][0], _turn.bind(i), true, GREEN if i == leaf else Color("56627a"))
			y += 24
		else:
			text_mid(Vector2(mid, y), "You can use one of each kind.", TEXT)
			y += 22
		if not deal.is_empty() and note == "":
			text(Vector2(12, size.y - 24), fit("Today only: %s" % deal.title, size.x - 150), GOLD)
		var goods: Array = pages[leaf][1]
		var one: bool = up or goods.size() < 5
		var wide := size.x - 8 if up else (minf(size.x - 20, 420.0) if one else floorf((size.x - 26) * 0.5))
		var step := 38.0 if not up else minf(38.0, floorf((size.y - y - 32 - MORE * goods.filter(two_lines).size()) / goods.size()))
		var n := 0
		for id in goods:
			var row := [id] if one else goods.slice(n - n % 2, n - n % 2 + 2) # those side by side are as tall
			var high := step + (MORE if row.any(two_lines) else 0.0)
			var x := floorf((size.x - wide) * 0.5) if one else 10 + (n % 2) * (wide + 6)
			wares(Rect2(x, y, wide, high - 3), id, _take.bind(id))
			n += 1
			if one or n % 2 == 0:
				y += high
	if note != "":
		text(Vector2(12, size.y - 24), fit(note, size.x - 150), LIME)
	button(Rect2(size.x - 130, size.y - 28, 120, 22), "Done  [F]", close, true, Color("56627a"))
