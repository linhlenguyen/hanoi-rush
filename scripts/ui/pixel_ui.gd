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
## And what the case and the screen of each phone look like; "" is the old one everybody starts with.
const CASES := {
	"": {"mark": "old", "body": Color("4b525c"), "rim": Color("8d959e"), "app": Color("5b7180"), "sheet": Color("1c2026"), "ink": Color("20281c"), "round": 6},
	"smart": {"mark": "smart", "body": BODY, "rim": Color("5b667a"), "app": APP, "sheet": SHEET, "ink": Color.WHITE, "round": 11},
	"dual": {"mark": "dual", "body": Color("0f1a33"), "rim": Color("5f86c9"), "app": Color("2f6cc4"), "sheet": Color("152240"), "ink": Color.WHITE, "round": 8},
	"pro": {"mark": "hacker", "body": Color("050a07"), "rim": Color("2bd96b"), "app": Color("0f5a30"), "sheet": Color("08160e"), "ink": Color("5cf59a"), "round": 1},
	"health": {"mark": "health", "body": Color("e9edf2"), "rim": Color("f0708a"), "app": Color("c8405f"), "sheet": Color("2a1c26"), "ink": Color("ffe3e9"), "round": 13},
	"eco": {"mark": "eco", "body": Color("6b4a2c"), "rim": Color("8fc25a"), "app": Color("4f8a34"), "sheet": Color("1b2616"), "ink": Color("e6f5d2"), "round": 9},
	"depot": {"mark": "depot", "body": Color("2b2d33"), "rim": Color("f2b51f"), "app": Color("a8741a"), "sheet": Color("26211a"), "ink": Color("ffe9b8"), "round": 4},
	"foodie": {"mark": "foodie", "body": Color("a83226"), "rim": Color("ffd9a0"), "app": Color("c25a28"), "sheet": Color("2e1a15"), "ink": Color("fff0d8"), "round": 12},
	"rider": {"mark": "rider", "body": Color("0a3d25"), "rim": Color("ffd35c"), "app": Color("0c9f55"), "sheet": Color("0d3020"), "ink": Color("fff3c4"), "round": 11}}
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
func phone(r: Rect2, skin: Dictionary = CASES.smart) -> void:
	rbox(r, skin.body, skin.round, skin.rim, 2)
	var a := r.position
	var b := Vector2(r.end.x, r.position.y)
	match skin.mark:
		"old": # knocks and scratches
			for q in [[Vector2(2, 22), Vector2(5, 27)], [Vector2(5, 27), Vector2(3, 33)], [Vector2(5, 27), Vector2(8, 30)]]:
				draw_line(a + q[0], a + q[1], skin.rim.lightened(0.25), 1.0)
			draw_rect(Rect2(b + Vector2(-13, 0), Vector2(6, 2)), skin.body)
		"smart": # buttons on its side
			for y: float in [40.0, 60.0]:
				draw_rect(Rect2(a + Vector2(-2, y), Vector2(2, 14)), skin.rim)
		"dual": # two cards in its side
			for i in 2:
				var c := Rect2(a + Vector2(-5, 38 + i * 19), Vector2(7, 15))
				draw_rect(c, [Color("ffb04a"), Color("7cc8f5")][i])
				draw_rect(Rect2(c.position + Vector2(1, 4), Vector2(3, 6)), INK)
		"hacker": # corners like a gun sight
			for q in [[a, 1.0], [b, -1.0]]:
				draw_rect(Rect2(q[0] + Vector2(-3.0 if q[1] > 0.0 else -15.0, -3), Vector2(18, 3)), skin.rim)
				draw_rect(Rect2(q[0] + Vector2(-3.0 if q[1] > 0.0 else 0.0, -3), Vector2(3, 16)), skin.rim)
		"health": # a heart on a clip
			draw_rect(Rect2(b + Vector2(-2, 38), Vector2(4, 20)), skin.rim)
			for q in [Rect2(40, -11, 4, 3), Rect2(46, -11, 4, 3), Rect2(40, -8, 10, 3), Rect2(42, -5, 6, 2), Rect2(44, -3, 2, 1)]:
				draw_rect(Rect2(a + q.position, q.size), skin.rim)
		"eco": # two leaves sprouting from the top
			draw_rect(Rect2(a + Vector2(44, -8), Vector2(2, 9)), Color("5f8a3a"))
			for q in [Rect2(38, -10, 6, 3), Rect2(40, -7, 4, 2), Rect2(46, -13, 6, 3), Rect2(46, -10, 4, 2)]:
				draw_rect(Rect2(a + q.position, q.size), skin.rim)
		"depot": # rubber corners and warning stripes
			for i in 5:
				draw_rect(Rect2(a + Vector2(-2, 24 + i * 9), Vector2(4, 5)), skin.rim)
				draw_rect(Rect2(b + Vector2(-2, 24 + i * 9), Vector2(4, 5)), skin.rim)
		"foodie": # chopsticks behind it
			for i in 2:
				draw_line(a + Vector2(43 + i * 4, 1), a + Vector2(39 + i * 9, -14), Color("e0b070"), 2.0)
		"rider": # an aerial, and the club's stripe down its side
			draw_rect(Rect2(a + Vector2(43, -14), Vector2(3, 15)), skin.rim)
			draw_rect(Rect2(a + Vector2(42, -17), Vector2(5, 5)), skin.rim)
			draw_rect(Rect2(a + Vector2(2, 12), Vector2(2, r.size.y - 14)), Color("2fbf62"))

## What is on the screen of the phone you ride with, behind the clock: `r` is that strip, `sheet` the list of stops
## below the map. Every phone has a picture, a casing and a badge of its own.
func wallpaper(ph: Rect2, r: Rect2, sheet: Rect2, skin: Dictionary) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var a := r.position
	var w := r.size.x
	var h := r.size.y
	var at := a + Vector2(w - 41, 5) # the badge
	var left := ph.position.x
	var right := ph.end.x
	match skin.mark:
		"old": # a liquid crystal display in a case held together with screws and tape
			_shade(r, Color("b6c49a"), Color("a3b388"))
			for i in int(h / 2.0):
				draw_rect(Rect2(a + Vector2(0, i * 2), Vector2(w, 1)), Color(0.1, 0.15, 0.05, 0.05))
			draw_rect(Rect2(a, Vector2(w, 2)), Color(0, 0, 0, 0.25))
			for x: float in [left + 3, right - 5]:
				for y: float in [120.0, 200.0]:
					draw_rect(Rect2(x, ph.position.y + y, 2, 2), Color("23272d"))
			draw_colored_polygon(PackedVector2Array([Vector2(right - 6, ph.position.y + 74), Vector2(right + 2, ph.position.y + 70), Vector2(right + 2, ph.position.y + 84), Vector2(right - 6, ph.position.y + 88)]), Color("cfc39a"))
			draw_polyline(PackedVector2Array([a + Vector2(w, 9), a + Vector2(w - 7, 13), a + Vector2(w - 5, 19), a + Vector2(w - 13, 26)]), Color(1, 1, 1, 0.5), 1.0)
		"smart": # the city at dusk
			_shade(r, Color("1d3b6b"), Color("b5617a"))
			var tall := [7, 11, 5, 14, 9, 6, 12, 17, 8, 5, 10, 13, 6, 9, 15, 7, 11, 5, 8, 12]
			for i in tall.size():
				var x := a.x + i * w / tall.size()
				draw_rect(Rect2(x, a.y + h - tall[i], ceilf(w / tall.size()), tall[i]), Color("16233f"))
				if tall[i] > 8:
					draw_rect(Rect2(x + 2, a.y + h - tall[i] + 3, 1, 2), Color("ffd98a"))
			draw_rect(Rect2(ph.get_center().x - 9, ph.position.y + 1, 18, 1), Color("5b667a"))
		"dual": # one half for each card
			_shade(r, Color("1c4f9c"), Color("153a75"))
			draw_colored_polygon(PackedVector2Array([a, a + Vector2(w * 0.62, 0), a + Vector2(w * 0.46, h), a + Vector2(0, h)]), Color("8a4a1c"))
			draw_colored_polygon(PackedVector2Array([a, a + Vector2(w * 0.62, 0), a + Vector2(w * 0.54, h * 0.5), a + Vector2(0, h * 0.5)]), Color("9c5722"))
			draw_line(a + Vector2(w * 0.62, 0), a + Vector2(w * 0.46, h), Color("dfe9ff"), 1.0)
			for k in 2:
				for i in 3:
					draw_rect(Rect2(at + Vector2(k * 7 + i * 2, 6 - i * 2), Vector2(1, 2 + i * 2)), [Color("ffb04a"), Color("7cc8f5")][k])
			draw_rect(Rect2(left + 2, ph.position.y + 34, 2, ph.size.y - 34), Color("ffb04a"))
			draw_rect(Rect2(right - 4, ph.position.y + 34, 2, ph.size.y - 34), Color("7cc8f5"))
		"hacker": # figures running down, and a circuit board for a case
			draw_rect(r, Color("03100a"))
			for i in int(w / 6.0):
				var run := fmod(t * (5.0 + i * 7 % 5) + i * 11.0, h + 14.0)
				for j in 5:
					var y := floorf((run - j * 4.0) / 4.0) * 4.0
					if y >= 0.0 and y < h - 3.0:
						draw_rect(Rect2(a + Vector2(i * 6 + 1, y), Vector2(1 + (i + int(y / 4.0)) % 2 * 2, 3)), Color(0.17, 0.85, 0.42, (0.5 if j == 0 else 0.3 - j * 0.05)))
			for i in int(sheet.size.y / 3.0):
				draw_rect(Rect2(sheet.position + Vector2(0, i * 3), Vector2(w, 1)), Color(0.17, 0.85, 0.42, 0.05))
			for q in [[left + 3, 50, 40], [left + 3, 130, 26], [right - 4, 70, 52], [right - 4, 160, 30]]:
				draw_rect(Rect2(q[0], ph.position.y + q[1], 1, q[2]), Color("1c8a48"))
				for y: float in [q[1], q[1] + q[2]]:
					draw_rect(Rect2(q[0] - 1, ph.position.y + y, 3, 3), Color("2bd96b"))
			if fmod(t, 1.0) < 0.6:
				draw_rect(Rect2(at + Vector2(6, 0), Vector2(5, 8)), Color("5cf59a"))
			draw_polyline(PackedVector2Array([at + Vector2(0, 1), at + Vector2(3, 4), at + Vector2(0, 7)]), Color("5cf59a"), 1.0)
		"health": # a heartbeat
			_shade(r, Color("5a1f38"), Color("35162a"))
			for i in int(w / 10.0):
				draw_rect(Rect2(a + Vector2(i * 10 + 4, 0), Vector2(1, h)), Color(1, 0.6, 0.7, 0.07))
			var beat := [0, 0, 0, -1, 0, 1, -9, 7, -2, 0, 0, -3, -3, 0, 0, 0]
			var pts := PackedVector2Array()
			for i in int(w / 3.0) + 1:
				pts.append(a + Vector2(minf(i * 3, w), h - 10 + beat[i % beat.size()]))
			draw_polyline(pts, Color(0.94, 0.44, 0.54, 0.45), 1.0)
			var head := fmod(t * 45.0, w)
			for i in pts.size() - 1:
				var behind := head - (pts[i].x - a.x)
				if behind >= 0.0 and behind < 34.0:
					draw_line(pts[i], pts[i + 1], Color(1, 0.75, 0.82, 1.0 - behind / 34.0), 1.0)
			var big := 1.0 if fmod(t, 1.0) < 0.2 else 0.0
			for q in [Rect2(0, 0, 4, 3), Rect2(6, 0, 4, 3), Rect2(0, 3, 10, 2), Rect2(2, 5, 6, 2), Rect2(4, 7, 2, 1)]:
				draw_rect(Rect2(at + q.position - Vector2(0, big), q.size), Color("ff8fa8"))
			for y: float in [70.0, 90.0, 110.0]: # a strap of silicone
				draw_rect(Rect2(left + 2, ph.position.y + y, 2, 8), Color("c9d2dc"))
				draw_rect(Rect2(right - 4, ph.position.y + y, 2, 8), Color("c9d2dc"))
		"eco": # hills in the morning, in a wooden case
			_shade(r, Color("2f6b4a"), Color("9cb865"))
			for i in int(w / 2.0):
				var x := i * 2.0
				var far := 9.0 + 4.0 * sin(x * 0.06 + 1.0)
				var near := 5.0 + 3.0 * sin(x * 0.1 + 3.0)
				draw_rect(Rect2(a + Vector2(x, h - far), Vector2(2, far)), Color("4c8a45"))
				draw_rect(Rect2(a + Vector2(x, h - near), Vector2(2, near)), Color("2c6236"))
			for q in [Rect2(5, 0, 5, 2), Rect2(3, 2, 7, 3), Rect2(3, 5, 4, 2), Rect2(1, 7, 2, 2)]:
				draw_rect(Rect2(at + q.position, q.size), Color("d8f0a0"))
			for x: float in [left + 2, left + 4, right - 3, right - 5]: # the grain
				var y := 20.0 + fmod(x * 7.0, 13.0)
				while y < ph.size.y - 20.0:
					draw_rect(Rect2(x, ph.position.y + y, 1, 22), Color("4d331d"))
					y += 31.0
		"depot": # warning tape and bolts
			_shade(r, Color("3a3d45"), Color("2a2c32"))
			for i in int(w / 10.0) + 1:
				var x := minf(i * 10.0, w)
				draw_colored_polygon(PackedVector2Array([a + Vector2(x, h - 4), a + Vector2(minf(x + 5, w), h - 4), a + Vector2(minf(x + 2, w), h), a + Vector2(maxf(x - 3, 0), h)]) if x < w - 3 else PackedVector2Array([a + Vector2(w - 3, h - 4), a + Vector2(w, h - 4), a + Vector2(w, h)]), Color("f2b51f"))
			for x: float in [left + 2, right - 5]:
				for y: float in [5.0, 96.0, 168.0]:
					draw_rect(Rect2(x, ph.position.y + y, 3, 3), Color("8d929c"))
					draw_rect(Rect2(x + 1, ph.position.y + y + 1, 1, 1), Color("1d1f24"))
			var x := 0
			for n in [2, 1, 1, 3, 1, 2, 1, 1, 2, 3, 1, 1]: # a label with a bar code
				draw_rect(Rect2(sheet.end.x - 34 + x, sheet.end.y - 40, n, 9), Color(1, 0.8, 0.4, 0.16))
				x += n + 1
		"foodie": # lacquer with waves in gold, and something hot
			_shade(r, Color("9c2f1f"), Color("5e1a16"))
			for row in 3:
				for i in int(w / 12.0) + 1:
					var c := a + Vector2(i * 12 + row % 2 * 6, h - row * 6)
					if c.x < a.x + w - 5 and c.x > a.x + 5:
						for q: float in [5.0, 2.5]:
							draw_arc(c, q, PI, TAU, 7, Color(1, 0.8, 0.45, 0.28), 1.0)
			draw_rect(Rect2(at + Vector2(0, 5), Vector2(11, 2)), Color("fff0d8"))
			draw_rect(Rect2(at + Vector2(1, 7), Vector2(9, 2)), Color("8fd8ee"))
			draw_rect(Rect2(at + Vector2(3, 9), Vector2(5, 1)), Color("fff0d8"))
			for i in 3:
				draw_rect(Rect2(at + Vector2(2 + i * 3 + int(fmod(t * 2.0 + i, 2.0)), 0), Vector2(1, 3)), Color(1, 1, 1, 0.7))
			draw_rect(Rect2(left + 3, ph.position.y + 14, 1, ph.size.y), Color("ffd9a0"))
			draw_rect(Rect2(right - 4, ph.position.y + 14, 1, ph.size.y), Color("ffd9a0"))
		"rider":
			_shade(r, Color("0e6b3d"), Color("0a3d25"))
	_round_top(ph, r, skin)
	draw_rect(Rect2(sheet.position, Vector2(w, 1)), skin.rim) # the list hangs from a line
	draw_rect(Rect2(sheet.position + Vector2(0, 1), Vector2(w, 2)), Color(skin.app, 0.5))

## The case again over the upper corners of the picture, which would otherwise stick out over a round frame.
func _round_top(ph: Rect2, r: Rect2, skin: Dictionary) -> void:
	var turn: float = skin.round
	var n := clampi(skin.round - 4, 0, 9)
	for y in n:
		var cut := roundi(n - sqrt(n * n - pow(n - y - 0.5, 2.0)))
		for x in cut:
			var off := Vector2(turn, turn) - (r.position - ph.position + Vector2(x, y) + Vector2.ONE * 0.5)
			var col: Color = skin.rim if off.x > 0.0 and off.y > 0.0 and off.length() > turn - 2.0 else skin.body
			draw_rect(Rect2(r.position + Vector2(x, y), Vector2.ONE), col)
			draw_rect(Rect2(r.end.x - 1 - x, r.position.y + y, 1, 1), col)

## From one colour to another in flat steps.
func _shade(r: Rect2, top: Color, foot: Color) -> void:
	var n := 6
	for i in n:
		var y := floorf(r.size.y * i / n)
		draw_rect(Rect2(r.position + Vector2(0, y), Vector2(r.size.x, floorf(r.size.y * (i + 1) / n) - y)), top.lerp(foot, i / (n - 1.0)))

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

const BIKE_BARS := [["Speed", "speed", 12.0, 23.0], ["Acceleration", "pull", 3.0, 10.8], ["Grip", "grip", -0.8, 4.0], ["Handling", "nimble", 0.6, 1.7], ["Cargo", "slots", 0.0, 26.0],
	["Range", "range", 0.0, 7300.0], ["Strength", "carry", 40.0, 420.0], ["Running cost", "fill", 0.0, 1.0]]

## What a bike is good at, as bars; the light end of one is what its parts and your training add.
func bike_bars(id: String, at: Vector2, long: float, step := 11.0) -> void:
	for n in BIKE_BARS.size():
		var s: Array = BIKE_BARS[n]
		var y := at.y + n * step
		text(Vector2(at.x, y - 2), s[0], DIM)
		var v := GS.strength(id) if s[1] == "carry" else GS.handling(id) if s[1] == "nimble" else GS.stat(s[1], id) + (GS.boon("slots") if s[1] == "slots" else 0.0)
		var q := Rect2(at.x + 88, y + 3, long, 5)
		labels["bar " + s[0]] = q
		if s[1] == "fill": # what a kilometre costs, the shorter the better
			bar(q, GS.stat("fill", id) / GS.stat("range", id) / 0.0135, Color("e0a43a"))
		else:
			var g: float = GS.BIKES[id][s[1]] * (GS.BIKES[id].pull / GS.GRUNT if s[1] == "carry" else 1.0)
			bar(q, (v - s[2]) / (s[3] - s[2]), LIME)
			bar(Rect2(q.position, Vector2(floorf(long * clampf((g - s[2]) / (s[3] - s[2]), 0.0, 1.0)), 5)), 1.0, GREEN)

## The gyms' skill tree: an icon for each node and its levels below it. `pick` is told of a tap on one.
func tree(r: Rect2, chosen: String, pick: Callable) -> void:
	var at := GymTree.spots(r)
	var high := r.size.y > r.size.x
	for id in at: # the ways from one to the next, lit once they are open
		for k in GymTree.NODES[id].from:
			var a: Vector2 = at[k]
			var b: Vector2 = at[id]
			var on: bool = GS.up[k] >= mini(GymTree.OPENS, GymTree.peak(k))
			var col: Color = GymTree.PATHS[GymTree.NODES[id].path].col if on else LINE
			if k == "stamina": # out of the sides of the first one
				a += Vector2(8.0 * signf(b.x - a.x), 0) if high else Vector2(0, 8.0 * signf(b.y - a.y))
			var turn := ((a + b) * 0.5).floor()
			var bends := [a, Vector2(a.x, turn.y), Vector2(b.x, turn.y), b] if high else [a, Vector2(turn.x, a.y), Vector2(turn.x, b.y), b]
			for i in 3:
				draw_rect(Rect2(bends[i], Vector2.ZERO).expand(bends[i + 1]).grow(1.0), col)
	for p in GymTree.PATHS:
		if p != "start": # its name, beside where it ends
			var last: String = GymTree.NODES.keys().filter(func(id): return GymTree.NODES[id].path == p)[-1]
			var q: Vector2 = at[last]
			var says: String = GymTree.PATHS[p].name
			var wide := width(says)
			q = q + Vector2(20, -8) if high else Vector2(clampf(q.x - wide * 0.5, r.position.x, r.end.x - wide), q.y - 33)
			text(q, says, GymTree.PATHS[p].col)
	for id in at:
		node(at[id], id, id == chosen, pick.bind(id))

## The same where there is little room: a row for each path. Returns where it ends.
func tree_rows(p: Vector2, wide: float, chosen: String, pick: Callable, first := true) -> float: ## `first`: with a name for the first row
	var beside := wide > 270.0 # its name goes before the row, or else above it
	var gap := minf(40.0, floorf((wide - 96.0) / 6.0)) if beside else (wide - 28.0) / 6.0
	var y := p.y
	for path in GymTree.PATHS:
		var ids: Array = GymTree.NODES.keys().filter(func(id): return GymTree.NODES[id].path == path)
		var x := p.x + 14.0
		if beside:
			if first or path != "start":
				text(Vector2(p.x, y + 7), GymTree.PATHS[path].name, GymTree.PATHS[path].col)
			x = p.x + wide - 14.0 - 6 * gap
		elif path != "start":
			text(Vector2(p.x, y - 1), GymTree.PATHS[path].name, GymTree.PATHS[path].col)
			y += 13.0
		for i in ids.size():
			node(Vector2(floorf(x + i * gap), y + 16.0), ids[i], ids[i] == chosen, pick.bind(ids[i]))
		y += 36.0
	return y

func node(c: Vector2, id: String, chosen: bool, cb: Callable) -> void:
	var t := Rect2(c - Vector2(14, 16), Vector2(28, 28))
	var n := GymTree.peak(id)
	var col: Color = GymTree.PATHS[GymTree.NODES[id].path].col
	var open_ := GymTree.is_open(id, GS.up)
	var over := hit(Rect2(c - Vector2(17, 17), Vector2(34, 36)), cb)
	labels["node " + id] = t
	var edge := Color.WHITE if chosen or over else GOLD if n == 1 and open_ else col if open_ else LINE
	rbox(t, col.darkened(0.65) if GS.up[id] > 0 else PANEL2 if open_ else INK, 5, edge, 2 if chosen else 1)
	draw_texture(skill_icon(id), t.position + Vector2(2, 2), Color.WHITE if open_ else Color(0.45, 0.47, 0.52))
	for i in n:
		draw_rect(Rect2(c.x - n * 3 + i * 6, c.y + 14, 5, 4), LINE.lightened(0.15) if open_ else LINE)
		if i < GS.up[id]:
			draw_rect(Rect2(c.x - n * 3 + i * 6, c.y + 14, 5, 4).grow(-0.5), col)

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
func place_badge(p: Vector2, kind: String, col: Color, face := "") -> void:
	p = p.floor()
	if face != "": # somebody in particular
		Glyphs.bare(self, face, p - Vector2(4, 4))
		return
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
