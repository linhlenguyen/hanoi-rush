class_name Market extends PixelUI
## Inside a gym, a sports club, a gear shop or a bank: what they train, sell or lend.

signal closed
var place := {}
var note := ""
var leaf := 0                      ## which shelf of a shop is in view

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

const SHELF := {"hat": "Hats", "clothes": "Clothes"}

## A shop's things, a screenful at a time: [title, ids]. A long row of clothes takes two.
func shelves(high: float) -> Array:
	if place.kind == "tech":
		return [["", Gear.stock(place.data)]]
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
		text_mid(Vector2(mid, y), "Training counts on every bike you ride.", TEXT)
		text_mid(Vector2(mid, y + 15), "A session takes %d minutes." % int(Gear.SESSION) + ("" if deal.is_empty() else " %s today!" % deal.title), DIM if deal.is_empty() else GOLD)
		y += 38
		var each := 1 if up else 2 # side by side on a wide screen
		var wide := size.x - 12 if up else floorf((size.x - 26) * 0.5)
		var all: Array = GS.UPGRADES.keys()
		for i in range(0, all.size(), each):
			var row := all.slice(i, i + each)
			var high: float = 38.0 + MORE * (row.map(func(id): return _wrap(GS.UPGRADES[id].desc, wide - 66).size()).max() - 1)
			for k in row.size():
				upgrade(Rect2((6.0 if up else 10.0) + k * (wide + 6), y, wide, high), row[k], _train.bind(row[k]))
			y += high + 4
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
