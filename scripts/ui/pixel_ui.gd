class_name PixelUI extends Control
## Tiny immediate-mode toolkit. Screens draw themselves and register hot
## rectangles while doing so; clicks run the callable of the topmost one.

const INK := Color("16181f")
const PANEL := Color("20242e")
const PANEL2 := Color("2b303d")
const LINE := Color("4a5166")
const TEXT := Color("eee9dc")
const DIM := Color("9aa0b0")
const GOLD := Color("ffd35c")
const GREEN := Color("2fbf62")
const LIME := Color("7de08a")
const RED := Color("ff7a66")

static var font: Font = load("res://fonts/VT323-Regular.ttf")
var hot: Array = []          ## [rect, callable, id]
var labels := {}             ## button text -> its rectangle, for the tests
var mouse := Vector2(-1, -1)

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func text(p: Vector2, s: String, col := TEXT, fs := 16) -> float:
	draw_string(font, p.floor() + Vector2(0, 11 * fs / 16), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return width(s, fs)

func shadow_text(p: Vector2, s: String, col := TEXT, fs := 16) -> void:
	text(p + Vector2.ONE * (fs / 16), s, Color(0, 0, 0, 0.75), fs)
	text(p, s, col, fs)

func text_right(p: Vector2, s: String, col := TEXT, fs := 16) -> void:
	text(p - Vector2(width(s, fs), 0), s, col, fs)

func text_mid(p: Vector2, s: String, col := TEXT, fs := 16, shade := false) -> void:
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
	draw_rect(r, col)
	draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), edge, false, 1.0)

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
	box(r, bg, col.lightened(0.2) if enabled else LINE)
	text_mid(Vector2(r.position.x + r.size.x * 0.5, r.position.y + floorf(r.size.y * 0.5) - 7), label, TEXT if enabled else DIM)
	if enabled:
		labels[label] = r
		hot.append([r, cb, null])

func fresh() -> void: ## call first in _draw
	hot.clear()
	labels.clear()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse = e.position
		queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		mouse = e.position
		click_at(e.position)
		accept_event()

func click_at(p: Vector2) -> bool:
	for i in range(hot.size() - 1, -1, -1):
		if hot[i][0].has_point(p):
			Sfx.play("click")
			hot[i][1].call()
			queue_redraw()
			return true
	return false

func icon_pkg(p: Vector2, col: Color) -> void:
	draw_rect(Rect2(p, Vector2(9, 9)), col.darkened(0.45))
	draw_rect(Rect2(p + Vector2(1, 1), Vector2(7, 7)), col)
	draw_rect(Rect2(p + Vector2(4, 1), Vector2(1, 7)), col.darkened(0.35))

## A warehouse, garage or petrol station: its icon on a pale tile with a coloured rim.
func place_badge(p: Vector2, kind: String, col: Color) -> void:
	p = p.floor()
	draw_rect(Rect2(p - Vector2(7, 7), Vector2(15, 15)), INK)
	draw_rect(Rect2(p - Vector2(6, 6), Vector2(13, 13)), col)
	draw_rect(Rect2(p - Vector2(5, 5), Vector2(11, 11)), Color("f6f0de"))
	Glyphs.put(self, Glyphs.PLACE[kind], p - Vector2(4, 4))

func badge(p: Vector2, s: String, col: Color) -> void:
	var w := maxf(11.0, width(s) + 4.0)
	draw_rect(Rect2(p - Vector2(floorf(w * 0.5), 6), Vector2(w, 12)), INK)
	draw_rect(Rect2(p - Vector2(floorf(w * 0.5) - 1, 5), Vector2(w - 2, 10)), col)
	text(p - Vector2(floorf(width(s) * 0.5), 7), s, INK)
