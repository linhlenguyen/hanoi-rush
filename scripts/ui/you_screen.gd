class_name YouScreen extends PixelUI
## The You tab of the map view: the bike you ride, what you wear and carry, what you have trained.

var planner: Planner
var _stage := BikeStage.new()
var _skill := "stamina"         ## the part of the skill tree you are looking at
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
		var fifth := 15.0 * (ceili(GS.BIKES[GS.bike].parts.size() / 2.0) - 2)
		var bike := (158.0 if _short() else 162.0) + fifth
		_bike_panel(Rect2(6, top, w, bike))
		top += bike + 3
		var gear := 20 + Gear.SLOTS.size() * _row() + _taller()
		_gear_panel(Rect2(6, top, w, gear))
		_skills_panel(Rect2(6, top + gear + 3, w, size.y - top - gear - 6))
	else:
		var h := size.y - top - 6
		var more := floorf((size.x - 640.0) / 3.0)
		var bike := 182.0 + more # as wide as the longest line in each
		var train := 226.0 + more
		_bike_panel(Rect2(4, top, bike, h))
		_gear_panel(Rect2(8 + bike, top, size.x - 16 - bike - train, h))
		_skills_panel(Rect2(size.x - 4 - train, top, train, h))

## A phone held upright without much height: everything closer together.
func _short() -> bool:
	return tall() and size.y < 700.0

func _row() -> float:
	return 33.0 if _short() else 36.0

func _taller() -> float: ## for what you wear that needs a second line
	return MORE * Gear.SLOTS.keys().filter(func(s): return two_lines(GS.worn[s])).size()

func _bike_panel(r: Rect2) -> void:
	box(r)
	var b: Dictionary = GS.BIKES[GS.bike]
	var up := tall()
	text(r.position + Vector2(8, 3), b.name, GOLD)
	if GS.trial != "":
		text_right(Vector2(r.end.x - 8, r.position.y + 3), "test ride", LIME)
	elif GS.owned.size() > 1:
		text_right(Vector2(r.end.x - 8, r.position.y + 3), "one of %d" % GS.owned.size(), DIM)
	var pic := Rect2(r.position + Vector2(4 if up else floorf((r.size.x - 125) * 0.5), 18 if up else 16), Vector2(150, 96) if up else Vector2(125, 80))
	draw_texture_rect(_stage.get_texture(), pic, false)
	var x := r.position.x + (160 if up else 8)
	var y := r.position.y + (22 if up else 101)
	var wide := r.end.x - 8 - x
	bike_bars(GS.bike, Vector2(x, y), wide - 88)
	y += PixelUI.BIKE_BARS.size() * 11 + 2
	var lines := [["Battery" if GS.electric() else "Fuel", GS.fuel, 0.2], ["Health", GS.condition, 0.3]]
	for i in 2: # side by side
		var half := floorf((r.size.x - 24) * 0.5)
		var from := r.position.x + 8 + i * (half + 8)
		text(Vector2(from, y), lines[i][0], DIM)
		text_right(Vector2(from + half, y), "%d%%" % roundi(lines[i][1] * 100), RED if lines[i][1] < lines[i][2] else TEXT)
	y += 17
	for i in b.parts.size():
		var p: Dictionary = b.parts[i]
		var half := floorf((r.size.x - 24) * 0.5)
		_pips(Vector2(r.position.x + 8 + (i % 2) * (half + 8), y) if up else Vector2(r.position.x + 8, y), half if up else r.size.x - 16, p.name, GS.owned[GS.bike].lv[i], p.cost.size())
		if not up or i % 2 == 1:
			y += 15
	if not up and y + 16 < r.end.y:
		text_mid(Vector2(r.get_center().x, y + 1), "Parts are fitted at a garage", DIM)

func _pips(at: Vector2, wide: float, name: String, level: int, levels: int) -> void:
	text(at, name, TEXT if level > 0 else DIM)
	for i in levels:
		draw_rect(Rect2(at.x + wide - (levels - i) * 9 + 2, at.y + 5, 7, 7), GREEN if i < level else INK)

func _gear_panel(r: Rect2) -> void:
	box(r)
	text(r.position + Vector2(8, 3), "Gear", GOLD)
	text_right(Vector2(r.end.x - 8, r.position.y + 3), "tap to change" if Touch.on() else "click to change", DIM)
	var step := _row() if tall() else minf(68.0, floorf((r.size.y - 22 - _taller()) / Gear.SLOTS.size()))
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
	var got := "%d/%d" % [GymTree.levels(GS.up), GymTree.most()]
	if _short():
		text(r.position + Vector2(8, 17), got, LIME)
	else:
		text_right(Vector2(r.end.x - 8, r.position.y + 3), got + " levels", LIME)
	var x := r.position.x + 8
	var y := tree_rows(Vector2(x, r.position.y + (3 if _short() else 21)), r.size.x - 16, _skill, func(id): _skill = id, not _short())
	var n: Dictionary = GymTree.NODES[_skill]
	var wide := r.size.x - 16
	if _short(): # beside the first of them
		x += 120.0
		wide -= 120.0
		y = r.position.y + 2
	text(Vector2(x, y), "%s %d/%d" % [n.name, GS.up[_skill], GymTree.peak(_skill)], GymTree.PATHS[n.path].col)
	var say := _wrap(GymTree.says(_skill, maxi(1, GS.up[_skill])), wide)
	for i in say.size():
		text(Vector2(x, y + 13 + i * MORE), say[i], TEXT if GS.up[_skill] > 0 else DIM)
	if not tall(): # beside the first of them
		y = r.position.y + 19
		for l in [["Level", GS.LEVELS[GS.level()][1]], ["Rating", "%.2f" % GS.rating], ["Deliveries", str(GS.delivered_total)]]:
			text(Vector2(x + 50, y), l[0], DIM)
			text_right(Vector2(r.end.x - 8, y), l[1], TEXT)
			y += 13
