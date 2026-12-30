class_name YouScreen extends PixelUI
## The You tab of the map view: the bike you ride, what you wear and carry, what you have trained.

var planner: Planner
var _stage := BikeStage.new()
var _leaf := {}                 ## slot -> the first of its things to show, for those with several pages

func _ready() -> void:
	add_child(_stage)
	visibility_changed.connect(func(): _stage.run(is_visible_in_tree()))

func open() -> void:
	_leaf.clear()
	_stage.put(GS.bike, true)
	show()
	queue_redraw()

func _process(dt: float) -> void:
	if is_visible_in_tree():
		_stage.turn(dt)
		queue_redraw()

func _wear(id: String) -> void:
	GS.wear(id)
	var slot: String = Gear.ITEMS[id].slot
	_leaf[slot] = _yours(slot).find(id) # stay on its page, however many fit on one
	GS.save_game()
	_stage.put(GS.bike, true)

func _yours(slot: String) -> Array:
	return Gear.ITEMS.keys().filter(func(id): return GS.gear.has(id) and Gear.ITEMS[id].slot == slot)

func _draw() -> void:
	fresh()
	planner.header(self, 2, "You")
	var top := Planner.bar_height(self) + 3.0
	if tall():
		var w := size.x - 12
		_bike_panel(Rect2(6, top, w, 164))
		var more := _taller()
		_gear_panel(Rect2(6, top + 168, w, 20 + 4 * 36 + more))
		_skills_panel(Rect2(6, top + 336 + more, w, minf(24 + GS.UPGRADES.size() * 26 + _longer(w), size.y - top - 340 - more)))
	else:
		var h := size.y - top - 6
		var more := floorf((size.x - 640.0) / 3.0)
		var bike := 182.0 + more # as wide as the longest line in each
		var train := 226.0 + more
		_bike_panel(Rect2(4, top, bike, h))
		_gear_panel(Rect2(8 + bike, top, size.x - 16 - bike - train, h))
		_skills_panel(Rect2(size.x - 4 - train, top, train, h))

func _taller() -> float: ## for what you wear that needs a second line
	return MORE * Gear.SLOTS.keys().filter(func(s): return two_lines(GS.worn[s])).size()

func _longer(wide: float) -> float: ## and for training that does
	var n := 0
	for u in GS.UPGRADES.values():
		n += _wrap(u.desc, wide - 40).size() - 1
	return MORE * n

func _bike_panel(r: Rect2) -> void:
	box(r)
	var b: Dictionary = GS.BIKES[GS.bike]
	var up := tall()
	text(r.position + Vector2(8, 3), b.name, GOLD)
	if GS.owned.size() > 1:
		text_right(Vector2(r.end.x - 8, r.position.y + 3), "one of %d" % GS.owned.size(), DIM)
	var pic := Rect2(r.position + Vector2(8 if up else floorf((r.size.x - 150) * 0.5), 18), Vector2(150, 96))
	draw_texture_rect(_stage.get_texture(), pic, false)
	var x := r.position.x + (166 if up else 8)
	var y := r.position.y + (22 if up else 116)
	var wide := r.end.x - 8 - x
	for s in [["Speed", "%d km/h" % roundi(GS.stat("speed") * 3.6)], ["Cargo", "%d slots" % GS.capacity()], ["Range", "%.1f km" % (GS.stat("range") / 1000.0)],
			["Battery" if GS.electric() else "Fuel", "%d%%" % roundi(GS.fuel * 100)], ["Health", "%d%%" % roundi(GS.condition * 100)]]:
		text(Vector2(x, y), s[0], DIM)
		var low: bool = s[0] in ["Fuel", "Battery"] and GS.fuel < 0.2 or s[0] == "Health" and GS.condition < 0.3
		text_right(Vector2(x + wide, y), s[1], RED if low else TEXT)
		y += 16 if up else 14
	y = r.position.y + 116 if up else y + 6
	for i in b.parts.size():
		var p: Dictionary = b.parts[i]
		_pips(Vector2(r.position.x + 8, y), r.size.x - 16, p.name, GS.owned[GS.bike].lv[i], p.cost.size())
		y += 15
	if not up:
		text_mid(Vector2(r.get_center().x, y + 2), "Parts are fitted at a garage", DIM)

func _pips(at: Vector2, wide: float, name: String, level: int, levels: int) -> void:
	text(at, name, TEXT if level > 0 else DIM)
	for i in levels:
		draw_rect(Rect2(at.x + wide - (levels - i) * 9 + 2, at.y + 5, 7, 7), GREEN if i < level else INK)

func _gear_panel(r: Rect2) -> void:
	box(r)
	text(r.position + Vector2(8, 3), "Gear", GOLD)
	text_right(Vector2(r.end.x - 8, r.position.y + 3), "tap to change" if Touch.on() else "click to change", DIM)
	var step := 36.0 if tall() else minf(68.0, floorf((r.size.y - 22 - _taller()) / 4.0))
	var y := r.position.y + 20
	for slot in Gear.SLOTS:
		var on: String = GS.worn[slot]
		var mine := _yours(slot)
		var rows := 2 if two_lines(on) else 1
		var high := step + MORE * (rows - 1)
		var q := Rect2(r.position.x + 5, y, r.size.x - 10, high - 4)
		box(q, PANEL2)
		text(q.position + Vector2(6, 2), Gear.ITEMS[on].name if on != "" else Gear.BARE[slot], TEXT if on != "" else DIM)
		var say: String = Gear.ITEMS[on].desc if on != "" else (("Sold in fashion shops" if slot in Gear.FASHION else "Sold in electronics shops") if mine.is_empty() else "Pick one")
		var low := step > 60.0 # room for the tiles underneath
		var fits := int((q.size.x - 6) / 28.0) if low else 5
		var wide := 28.0
		if not low: # fewer tiles beside a long line, so that it can be read
			while fits > 3 and _wrap(say, q.size.x - 9 - mini(mine.size(), fits) * wide).size() > rows:
				fits -= 1
			if _wrap(say, q.size.x - 9 - mini(mine.size(), fits) * wide).size() > rows:
				wide = 26.0
		var pages := 1
		var leaf := 0
		if mine.size() > fits: # the last place turns to the others
			pages = ceili(mine.size() / float(fits - 1))
			leaf = maxi(0, _leaf.get(slot, mine.find(on))) / (fits - 1) % pages
			mine = mine.slice(leaf * (fits - 1), (leaf + 1) * (fits - 1))
		var x := q.end.x - 2 - (mine.size() + int(pages > 1)) * wide
		var room := q.size.x - 12 if low else x - q.position.x - 7
		var lines := _wrap(say, room) if rows > 1 else [fit(say, room)]
		for i in lines.size():
			text(q.position + Vector2(6, 16 + i * MORE), lines[i], LIME if on != "" and not Gear.ITEMS[on].gives.is_empty() else DIM)
		var ty := q.end.y - 28 if low else q.position.y + floorf((q.size.y - 26) * 0.5)
		if low:
			x = q.position.x + 5
		for id in mine:
			var t := Rect2(x, ty, 26, 26)
			var over := hit(t, _wear.bind(id))
			labels["wear " + id] = t
			box(t, PANEL if not over else APP, GOLD if id == on else LINE)
			draw_texture(gear_icon(id), t.position + Vector2(1, 1))
			x += wide
		if pages > 1:
			var t := Rect2(x, ty, 26, 26)
			var over := hit(t, func(): _leaf[slot] = (leaf + 1) % pages * (fits - 1))
			labels["more " + slot] = t
			box(t, PANEL if not over else APP, LINE)
			text_mid(t.get_center() - Vector2(0, 8), ">", TEXT)
		y += high

func _skills_panel(r: Rect2) -> void:
	box(r)
	text(r.position + Vector2(8, 3), "Training", GOLD)
	text_right(Vector2(r.end.x - 8, r.position.y + 3), "at gyms and clubs", DIM)
	var y := r.position.y + 21
	var step := minf(26.0 if tall() else 42.0, floorf((r.size.y - (20 if tall() else 74) - _longer(r.size.x)) / GS.UPGRADES.size()))
	for id in GS.UPGRADES:
		var u: Dictionary = GS.UPGRADES[id]
		draw_texture(skill_icon(id), Vector2(r.position.x + 7, y))
		_pips(Vector2(r.position.x + 36, y - 1), r.size.x - 44, u.name, GS.up[id], u.cost.size())
		var say := _wrap(u.desc, r.size.x - 40)
		for i in say.size():
			text(Vector2(r.position.x + 36, y + 12 + i * MORE), say[i], DIM)
		y += step + MORE * (say.size() - 1)
	if not tall():
		y += 4
		for l in [["Level", GS.LEVELS[GS.level()][1]], ["Rating", "%.2f" % GS.rating], ["Deliveries", str(GS.delivered_total)]]:
			text(Vector2(r.position.x + 8, y), l[0], DIM)
			text_right(Vector2(r.end.x - 8, y), l[1], TEXT)
			y += 15
