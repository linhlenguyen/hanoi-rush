class_name TouchPad extends PixelUI
## Riding with two thumbs: a small joystick on the left, a few buttons on the right.
## A tap anywhere else does what a click does; a finger dragged over the road turns the camera, two zoom it.

var reach := 34.0                    ## how far the stick goes from its middle
const ACTIONS := ["throttle", "brake", "left", "right"]

var game: Node
var stick := Vector2.ZERO            ## -1..1, up is negative
var fingers := {}                    ## finger -> {what, from, at, moved}
var buttons := {}                    ## name -> [middle, radius, word or icon, action]
var _middle := Vector2.INF           ## where the thumb came down

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func home() -> Vector2:
	return Vector2(66, size.y - 62) if not tall() else Vector2(68, size.y - 68)

func active() -> bool:
	return Touch.on() and game.state == game.RIDE

func _process(_dt: float) -> void:
	visible = active()
	if not visible:
		drop()
		return
	_layout()
	queue_redraw()

func _layout() -> void:
	reach = 34.0 if not tall() else 55.0
	if tall(): # all down the right side, over the phone: the longer the screen, the bigger
		var x := size.x - 28.0
		var t := clampf((size.y - 533.0) / 100.0, 0.0, 1.0)
		var h := lerpf(22.0, 27.0, t)
		var s := lerpf(24.0, 31.0, t)
		buttons = {"horn": [Vector2(size.x - 6 - h, 157 + h), h, "horn", "horn"], "slide": [Vector2(size.x - 6 - s, 162 + h * 2 + s), s, "slide", "slide"],
			"pause": [Vector2(x, 30), 22.0, "pause", "pause"], "plan": [Vector2(x, 80), 22.0, "map", "plan"], "view": [Vector2(x, 130), 22.0, "camera", "view"]}
		return
	var ph: Rect2 = game.hud.phone_rect()
	var down: float = smoothstep(0.0, 1.0, game.hud._fold)
	# beside the phone while it is up, above it once it is folded away
	var foot := Vector2(lerpf(ph.position.x - 32.0, size.x - 38.0, down), lerpf(size.y - 34.0, ph.position.y - 46.0, down))
	buttons = {"slide": [foot, 23.0, "slide", "slide"], "horn": [foot - Vector2(0, 50), 20.0, "horn", "horn"],
		"pause": [Vector2(size.x - 25, 23), 17.0, "pause", "pause"], "plan": [Vector2(size.x - 65, 23), 17.0, "map", "plan"], "view": [Vector2(size.x - 105, 23), 17.0, "camera", "view"]}

func _act(action: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	e.strength = 1.0 if down else 0.0
	Input.parse_input_event(e)

func _input(e: InputEvent) -> void:
	if not active():
		return
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: # the same finger again, as a mouse
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index, e.canceled)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		_move(e.index, e.position)
		get_viewport().set_input_as_handled()

func _stick_zone() -> Rect2:
	return Rect2(0, size.y - 156.0, 176, 156) if not tall() else Rect2(0, size.y - Hud.THUMBS, Hud.THUMBS, Hud.THUMBS)

func _down(i: int, p: Vector2) -> void:
	_layout()
	var what := "free"
	for b in buttons:
		if p.distance_to(buttons[b][0]) < buttons[b][1] + 5.0:
			what = b
	if what == "free" and _stick_zone().has_point(p) and not fingers.values().any(func(f): return f.what == "stick"):
		what = "stick"
		_middle = p.clamp(Vector2(reach + 6, 0), Vector2(size.x, size.y - reach - 6))
	fingers[i] = {"what": what, "from": p, "at": p, "moved": false}
	if buttons.has(what):
		_act(buttons[what][3], true)
	elif what == "stick":
		_steer(p)

func _up(i: int, canceled := false) -> void:
	if not fingers.has(i):
		return
	var f: Dictionary = fingers[i]
	fingers.erase(i)
	if buttons.has(f.what):
		_act(buttons[f.what][3], false)
	elif f.what == "stick":
		_let_go()
	elif not f.moved and not canceled:
		game.tap(f.at)

func _move(i: int, p: Vector2) -> void:
	if not fingers.has(i):
		return
	var f: Dictionary = fingers[i]
	var by: Vector2 = p - f.at
	if f.what == "stick":
		f.at = p
		_steer(p)
		return
	if f.what != "free":
		return
	f.moved = f.moved or p.distance_to(f.from) > 9.0
	var others := fingers.keys().filter(func(k): return k != i and fingers[k].what == "free")
	if not others.is_empty(): # two fingers: closer or further
		var o: Dictionary = fingers[others[0]]
		o.moved = true
		f.moved = true
		game.pinch((p + o.at) * 0.5, p.distance_to(o.at) / maxf(1.0, f.at.distance_to(o.at)))
	elif f.moved and not game.hud.phone_rect().has_point(f.from):
		game.swing(by.x)
	f.at = p

func _steer(p: Vector2) -> void:
	stick = ((p - _middle) / reach).limit_length(1.0)
	var side := signf(stick.x) * pow(clampf((absf(stick.x) - 0.12) / 0.8, 0.0, 1.0), 1.25)
	# to the side alone still creeps forward, or a bike at rest could not turn
	var go := clampf(-stick.y * 1.4 + 0.2, 0.0, 1.0) if stick.length() > 0.3 and stick.y < 0.3 else 0.0
	var halt := clampf((stick.y - 0.35) / 0.45, 0.0, 1.0)
	for a in [["throttle", go], ["brake", halt], ["left", maxf(0.0, -side)], ["right", maxf(0.0, side)]]:
		if a[1] > 0.0:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])

func _let_go() -> void:
	stick = Vector2.ZERO
	_middle = Vector2.INF
	for a in ACTIONS:
		Input.action_release(a)

## Lets go of everything, when a menu opens under the thumbs.
func drop() -> void:
	if fingers.is_empty():
		return
	for f in fingers.values():
		if f.what == "slide" or f.what == "horn":
			Input.action_release(f.what)
	fingers.clear()
	_let_go()

func _draw() -> void:
	var held := _middle.is_finite()
	var c := _middle if held else home()
	var big := reach / 34.0
	draw_circle(c, reach + 5.0, Color(INK, 0.42 if held else 0.3))
	draw_arc(c, reach + 5.0, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 1.0)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var tip := c + d * reach
		var s := d.orthogonal() * 4.0 * big
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 5.0 * big + s, tip - d * 5.0 * big - s]), Color(1, 1, 1, 0.45))
	draw_circle(c + stick * reach * 0.75, 14.0 * big, Color(APP.lightened(0.15) if held else Color.WHITE, 0.85 if held else 0.55))
	var pressed := fingers.values().map(func(f): return f.what)
	for b in buttons:
		var q: Array = buttons[b]
		var lit: bool = b in pressed
		draw_circle(q[0], q[1], Color(APP, 0.85) if lit else Color(INK, 0.5))
		draw_arc(q[0], q[1], 0.0, TAU, 32, Color(1, 1, 1, 0.55), 1.0)
		if Glyphs.ART.has(q[2]):
			var times := 2 if not tall() else 3
			Glyphs.put(self, q[2], q[0] - Glyphs.tex(q[2]).get_size() * times * 0.5 + Vector2(0.5, 0.5), times)
		else:
			text_mid(q[0] - Vector2(0, 7), q[2], Color.WHITE)
