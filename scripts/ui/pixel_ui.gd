class_name PixelUI extends Control
## Tiny immediate-mode toolkit. Screens draw themselves and register hot
## rectangles while doing so; clicks run the callable of the topmost one.

const INK := Color("0f1218")
const PANEL := Color("1b2433")
const PANEL2 := Color("28344a")
const LINE := Color("3d4a61")
const TEXT := Color("eee9dc")
const DIM := Color("9aa0b0")
const GOLD := Color("ffd35c")
const GREEN := Color("2fbf62")
const LIME := Color("7de08a")
const RED := Color("ff7a66")

# the rider's phone
const BODY := Color("0f1218")
const RIM := Color("3b4454")
const APP := Color("0c9f55")          ## the delivery app's green
const SHEET := Color("171d28")
const ON_SHEET := TEXT
const ON_SHEET_DIM := DIM

static var _shapes := {}
static var font: Font = load("res://fonts/VT323-Regular.ttf")
var hot: Array = []          ## [rect, callable, id]
var labels := {}             ## button text -> its rectangle, for the tests
var mouse := Vector2(-1, -1)

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## Whether the screen stands upright. Then everything is stacked instead of side by side.
func tall() -> bool:
	return size.x < size.y

## Breaks a line in as many as it takes to stay within `most`.
func _wrap(s: String, most: float) -> Array:
	var out := [""]
	for word in s.split(" "):
		var longer: String = word if out[-1] == "" else out[-1] + " " + word
		if out[-1] != "" and width(longer) > most:
			out.append(word)
		else:
			out[-1] = longer
	return out

func text(p: Vector2, s: String, col := TEXT, fs := 16) -> float:
	s = Touch.words(s)
	draw_string(font, p.floor() + Vector2(0, 11 * fs / 16), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return width(s, fs)

func shadow_text(p: Vector2, s: String, col := TEXT, fs := 16) -> void:
	text(p + Vector2.ONE * (fs / 16), s, Color(0, 0, 0, 0.75), fs)
	text(p, s, col, fs)

func text_right(p: Vector2, s: String, col := TEXT, fs := 16) -> void:
	s = Touch.words(s)
	text(p - Vector2(width(s, fs), 0), s, col, fs)

func text_mid(p: Vector2, s: String, col := TEXT, fs := 16, shade := false) -> void:
	s = Touch.words(s)
	var q := p - Vector2(floorf(width(s, fs) * 0.5), 0)
	if shade:
		shadow_text(q, s, col, fs)
	else:
		text(q, s, col, fs)

static func width(s: String, fs := 16) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

static func fit(s: String, w: float) -> String:
	if width(s) <= w:
		return s
	while s.length() > 1 and width(s + "..") > w:
		s = s.left(-1)
	return s.strip_edges() + ".."

func box(r: Rect2, col := PANEL, edge := LINE) -> void:
	rbox(r, col, 3, edge)

## A rectangle with round corners. `ends`: 0 all corners, 1 only the upper ones, 2 none.
func rbox(r: Rect2, col: Color, radius := 5, edge := Color.TRANSPARENT, rim := 1, ends := 0) -> void:
	var key := [col.to_rgba32(), radius, edge.to_rgba32(), rim, ends]
	if not _shapes.has(key):
		if _shapes.size() > 400:
			_shapes.clear()
		var s := StyleBoxFlat.new()
		s.bg_color = col
		s.anti_aliasing = false
		s.set_corner_radius_all(radius if ends < 2 else 0)
		if ends == 1:
			s.corner_radius_bottom_left = 0
			s.corner_radius_bottom_right = 0
		if edge.a > 0.0:
			s.border_color = edge
			s.set_border_width_all(rim)
		_shapes[key] = s
	draw_style_box(_shapes[key], r)

## The phone's case.
func phone(r: Rect2) -> void:
	rbox(r, BODY, 11, RIM, 2)

## The green bar across the top of a full-screen app.
func app_bar(high: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BODY)
	draw_rect(Rect2(0, 0, size.x, high), APP.darkened(0.25))

## The same with a big title in the middle and your purse on the right; upright the purse
## has a line of its own. Returns how high it is.
func title_bar(title: String) -> float:
	var high := 31.0 if not tall() else 50.0
	app_bar(high)
	var purse := GS.cash(GS.money)
	var y := 9.0 if not tall() else 33.0
	var x := size.x - 8 if not tall() else floorf((size.x + width(purse) + 13.0) * 0.5)
	text_right(Vector2(x, y), purse, GOLD)
	Glyphs.put(self, "coin", Vector2(x - 13 - width(purse), y + 3))
	heading(Vector2(size.x * 0.5, 0), title, size.x - (12.0 if tall() else (width(purse) + 32.0) * 2.0), Color.WHITE)
	return high

## Big and centred, or in small letters when there is no room for that.
func heading(p: Vector2, s: String, room: float, col := GOLD) -> void:
	var big := width(s, 32) <= room
	text_mid(p if big else p + Vector2(0, 9), s if big else fit(s, room), col, 32 if big else 16)

func bar(r: Rect2, f: float, col: Color, back := INK) -> void:
	draw_rect(r, back)
	draw_rect(Rect2(r.position, Vector2(floorf(r.size.x * clampf(f, 0, 1)), r.size.y)), col)

func hit(r: Rect2, cb: Callable, id = null) -> bool:
	hot.append([r, cb, id])
	return r.has_point(mouse)

func button(r: Rect2, label: String, cb: Callable, enabled := true, col := GREEN) -> void:
	var over := r.has_point(mouse) and enabled
	var bg := col.darkened(0.45) if enabled else PANEL
	if over:
		bg = col.darkened(0.15)
	rbox(r, bg, 5, col.lightened(0.2) if enabled else LINE)
	text_mid(Vector2(r.position.x + r.size.x * 0.5, r.position.y + floorf(r.size.y * 0.5) - 7), label, TEXT if enabled else DIM)
	if enabled:
		labels[label] = r
		hot.append([r, cb, null])

## Something to buy: its icon, what it does, the levels it has and the price of the next.
func item(r: Rect2, icon: Texture2D, title: String, desc: String, level: int, levels: int, cost: int, cb: Callable, open_to_buy := true) -> void:
	box(r, PANEL2 if r.has_point(mouse) else PANEL)
	draw_texture(icon, r.position + Vector2(4, floorf((r.size.y - 24) * 0.5)), Color.WHITE if open_to_buy and (level > 0 or GS.money >= cost) else Color(0.75, 0.75, 0.8))
	text(r.position + Vector2(33, 0), title, TEXT)
	for i in levels:
		draw_rect(Rect2(r.end.x - 4 - (levels - i) * 9, r.position.y + 19, 7, 7), GREEN if i < level else INK)
	var say := _wrap(desc, r.size.x - 66) if r.size.y > 38.0 else [fit(desc, r.size.x - 66)]
	for i in say.size():
		text(r.position + Vector2(33, 13 + i * MORE), say[i], DIM)
	if cost < 0:
		text_right(Vector2(r.end.x - 8, r.position.y + 1), "MAX", LIME)
	elif open_to_buy:
		button(Rect2(r.end.x - 60, r.position.y + 2, 57, 14), GS.cash(cost), cb, GS.money >= cost, GREEN)
	else:
		text_right(Vector2(r.end.x - 8, r.position.y + 1), GS.cash(cost), DIM)

static var _gear := {}           ## the icons of the rider's own upgrades

func skill_icon(id: String) -> Texture2D:
	if not _gear.has(id):
		_gear[id] = load("res://assets/icons/%s.png" % id)
	return _gear[id]

func gear_icon(id: String) -> Texture2D:
	return skill_icon("gear_" + id)

const ONE_LINE := 192.0          ## the widest a thing's description can be before it takes a second line
const MORE := 13.0               ## and how much taller that makes its row

static func two_lines(id: String) -> bool:
	return id != "" and width(Gear.ITEMS[id].desc) > ONE_LINE

## One of Gear.ITEMS: to buy, or to put on and take off once it is yours.
func wares(r: Rect2, id: String, cb: Callable) -> void:
	var g: Dictionary = Gear.ITEMS[id]
	var mine := GS.gear.has(id)
	var on: bool = GS.worn[g.slot] == id
	var price := GS.gear_price(id)
	box(r, PANEL2 if r.has_point(mouse) else PANEL, LIME if on else LINE)
	draw_texture(gear_icon(id), r.position + Vector2(4, floorf((r.size.y - 24) * 0.5)), Color.WHITE if mine or GS.money >= price else Color(0.75, 0.75, 0.8))
	var say := _wrap(g.desc, r.size.x - 100) if two_lines(id) else [fit(g.desc, r.size.x - 100)]
	var by := r.position.y + floorf((r.size.y - MORE * (say.size() - 1)) * 0.5) - 15
	text(Vector2(r.position.x + 33, by), g.name, LIME if on else TEXT)
	for i in say.size():
		text(Vector2(r.position.x + 33, by + 14 + i * MORE), say[i], DIM if not g.gives.is_empty() else DIM.darkened(0.15))
	var b := Rect2(r.end.x - 63, r.position.y + floorf((r.size.y - 20) * 0.5), 59, 20)
	button(b, ("Take off" if on else "Wear") if mine and g.slot != "phone" else (("Put away" if on else "Use") if mine else GS.cash(price)), cb, mine or GS.money >= price, Color("56627a") if mine else GREEN)
	labels[id] = b

func upgrade(r: Rect2, id: String, cb: Callable) -> void:
	var u: Dictionary = GS.UPGRADES[id]
	item(r, skill_icon(id), u.name, u.desc, GS.up[id], u.cost.size(), GS.upgrade_cost(id), cb)

func fresh() -> void: ## call first in _draw
	hot.clear()
	labels.clear()

var _landed := Vector2.INF     ## where a finger went down
var _slid := false            ## and it has moved since, so it is no tap
var _fingers := {}

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_fingers.clear() # one lifted elsewhere must not count when the screen opens again
		_landed = Vector2.INF

func _gui_input(e: InputEvent) -> void:
	if Touch.on():
		_finger(e)
	elif e is InputEventMouseMotion:
		mouse = e.position
		queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		mouse = e.position
		click_at(e.position)
		accept_event()

## Fingers slide things about, so a tap counts when it is lifted, not when it lands.
func _finger(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_fingers[e.index] = e.position
			_slid = _slid or _fingers.size() > 1
		else:
			_fingers.erase(e.index)
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		if _fingers.size() == 2:
			var other: Vector2 = _fingers.values().filter(func(q): return q != _fingers[e.index]).front() if _fingers.values()[0] != _fingers.values()[1] else e.position
			_pinched((other + e.position) * 0.5, clampf(e.position.distance_to(other) / maxf(8.0, _fingers[e.index].distance_to(other)), 0.5, 2.0))
		_fingers[e.index] = e.position
	elif e is InputEventMouseMotion:
		mouse = e.position
		if _landed.is_finite():
			_slid = _slid or e.position.distance_to(_landed) > 8.0
			if _slid and _fingers.size() < 2:
				_pull(e.position, e.relative)
		queue_redraw()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		mouse = e.position
		queue_redraw()
		if e.pressed:
			_landed = e.position
			_slid = _fingers.size() > 1
			return
		var tapped := _landed.is_finite() and not _slid
		_landed = Vector2.INF
		if not tapped:
			_lifted(e.position)
			return
		for i in 2: # what lies under a finger is only known once it has been drawn
			await get_tree().process_frame
		if is_visible_in_tree():
			click_at(e.position)

func _pull(_p: Vector2, _by: Vector2) -> void: ## a finger moving over the screen
	pass

func _lifted(_p: Vector2) -> void: ## the end of that
	pass

func _pinched(_p: Vector2, _ratio: float) -> void:
	pass

func click_at(p: Vector2) -> bool:
	if Touch.on() and not hot.any(func(h): return h[0].has_point(p)): # fingers are blunt: the nearest will do
		var least := 10.0
		var best := p
		for h in hot:
			var q := p.clamp(h[0].position, h[0].end - Vector2.ONE)
			if q.distance_to(p) < least:
				least = q.distance_to(p)
				best = q
		p = best
	for i in range(hot.size() - 1, -1, -1):
		if hot[i][0].has_point(p):
			Sfx.play("click")
			hot[i][1].call()
			queue_redraw()
			return true
	return false

func icon_pkg(p: Vector2, col: Color, wide := 9) -> void:
	draw_rect(Rect2(p, Vector2(wide, wide)), col.darkened(0.45))
	draw_rect(Rect2(p + Vector2(1, 1), Vector2(wide - 2, wide - 2)), col)
	var tape := 1 if wide < 12 else 3
	draw_rect(Rect2(p + Vector2((wide - tape) / 2, 1), Vector2(tape, wide - 2)), col.darkened(0.35))

const CLOSED := Color("565b68")      ## the rim of one that is shut

## A warehouse, garage or petrol station: its icon on a pale tile with a coloured rim.
func place_badge(p: Vector2, kind: String, col: Color) -> void:
	p = p.floor()
	if kind.begins_with("stuck"):
		Glyphs.put(self, Glyphs.PLACE[kind], p - Vector2(4, 4))
		return
	if kind in ["fare", "mark"]:
		Glyphs.bare(self, Glyphs.PLACE[kind], p - Vector2(4, 4))
		return
	draw_rect(Rect2(p - Vector2(7, 7), Vector2(15, 15)), INK)
	draw_rect(Rect2(p - Vector2(6, 6), Vector2(13, 13)), col)
	if kind == "home": # white on its colour: green is yours
		Glyphs.put(self, Glyphs.PLACE[kind], p - Vector2(4, 4))
		return
	draw_rect(Rect2(p - Vector2(5, 5), Vector2(11, 11)), Color("f6f0de") if col != CLOSED else Color("8b8f9b"))
	Glyphs.put(self, Glyphs.PLACE[kind], p - Vector2(4, 4))

## A police shield on a dark plate with a bright rim; `hot` flashes it red. `p` is its middle.
func police_sign(p: Vector2, times := 1, hot := false) -> void:
	var flash := hot and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25
	var half := 4.5 * times + 2.0
	var r := Rect2((p - Vector2(half, half)).floor(), Vector2(half, half) * 2.0)
	draw_rect(r.grow(1), INK)
	draw_rect(r, Color.WHITE if flash else (RED if hot else GOLD))
	draw_rect(r.grow(-1), INK)
	Glyphs.put(self, "police_hot" if flash else "police", r.position + Vector2(2, 2), times)

func badge(p: Vector2, s: String, col: Color) -> void:
	var w := maxf(11.0, width(s) + 4.0)
	draw_rect(Rect2(p - Vector2(floorf(w * 0.5), 6), Vector2(w, 12)), INK)
	draw_rect(Rect2(p - Vector2(floorf(w * 0.5) - 1, 5), Vector2(w - 2, 10)), col)
	text(p - Vector2(floorf(width(s) * 0.5), 7), s, INK)
