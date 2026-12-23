class_name Hud extends PixelUI
## Riding overlay: money, clock, next stops, turn hints, minimap, speed.

var game: Node
var map := MapView.new()
var toasts: Array = []        ## [text, colour, age]
var prompt := ""
var _radio_t := 0.0
var prompt_icon := ""         ## what is sold there, see Glyphs
var _purse := 0               ## money last frame, to show what changed
var _change := 0
var _change_t := 0.0
var progress := -1.0
var progress_text := ""
var street := ""
var _mini := Minimap.new()

const PERK_COL := {"full": Color("ff9152"), "awake": Color("7fd6e8")}

class Minimap extends PixelUI:
	var hud: Hud
	func _draw() -> void:
		var g := GS.graph
		var pl: PlayerBike = hud.game.player
		var c := size * 0.5 + Vector2(0, 14)
		var rot := -pl.heading
		var k := 0.42
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.1, 0.14, 0.88))
		var live := GS.live_traffic()
		for t in 4:
			for e in (g.streets if t < 3 else g.decks):
				if t < 3 and e.type != t:
					continue
				var a := (e.pa - pl.pos)
				var b := (e.pb - pl.pos)
				if minf(a.length(), b.length()) > 170.0 + e.length:
					continue
				var col: Color = MapView.ROAD[t] if t < 3 else MapView.DECK
				if t == 3:
					draw_line(c + a.rotated(rot) * k, c + b.rotated(rot) * k, INK, 5.0)
				if live and t > 0 and t < 3:
					col = col.lerp(MapView.jam_color(g.congestion(e, GS.minute)), 0.75)
				if g.flooded(e, GS.minute) > 0.04:
					col = MapView.WATER
				draw_line(c + a.rotated(rot) * k, c + b.rotated(rot) * k, col, [2.0, 3.0, 5.0, 3.0][t])
		var path: PackedVector2Array = hud.game.path_points
		for i in path.size() - 1:
			draw_line(c + (path[i] - pl.pos).rotated(rot) * k, c + (path[i + 1] - pl.pos).rotated(rot) * k, Color("35e07c"), 2.0)
		for i in Train.LINE.size() - 1:
			draw_dashed_line(c + (Train.LINE[i] - pl.pos).rotated(rot) * k, c + (Train.LINE[i + 1] - pl.pos).rotated(rot) * k, Color("e8e4da"), 1.0, 4.0)
		for s in GS.city.seller_marks(): # places to eat and drink; not the alley ones, they are everywhere
			if s[0].distance_squared_to(pl.pos) < 22500.0:
				Glyphs.put(self, Glyphs.STALL[s[1]], c + (s[0] - pl.pos).rotated(rot) * k - Vector2(4, 4))
		for r in hud.game.train.runs:
			for m in r.cars:
				if m.visible:
					var q := c + (Vector2(m.position.x, m.position.z) - pl.pos).rotated(rot) * k
					draw_rect(Rect2(q.floor() - Vector2(2, 2), Vector2(4, 4)), Color("ff4a3a"))
		for p in GS.city.pois:
			_place(c + (p.stop - pl.pos).rotated(rot) * k, p.kind, p.kind == "warehouse" and GS.cargo.is_empty())
		for i in range(GS.route.size() - 1, -1, -1):
			if GS.route[i].has("pkg"):
				_pin(c + (GS.stop_pos(GS.route[i]) - pl.pos).rotated(rot) * k, str(i + 1), CityData.DISTRICT_COLORS[GS.parcel(GS.route[i].pkg).district], i == 0)
		if GS.up.phone >= 2:
			for n in g.police:
				var q := c + (g.nodes[n] - pl.pos).rotated(rot) * k
				draw_rect(Rect2(q.floor() - Vector2(2, 2), Vector2(5, 5)), Color("f3d34a"))
		for h in hud.game.trouble.spotted():
			var q: Vector2 = (c + (h.pos - pl.pos).rotated(rot) * k).clamp(Vector2(4, 4), size - Vector2(4, 4)).floor()
			var lit: bool = h.state == Trouble.HUNT and fmod(Time.get_ticks_msec() / 1000.0, 0.4) < 0.2
			draw_rect(Rect2(q - Vector2(3, 3), Vector2(7, 7)), INK)
			draw_rect(Rect2(q - Vector2(2, 2), Vector2(5, 5)), Color("ff4a3a") if lit else Color("4a8dff"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 5), c + Vector2(-5, 5)]), INK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3.5, 4), c + Vector2(-3.5, 4)]), Color("4dff8c"))
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), LINE, false, 1.0)
	func _place(p: Vector2, kind: String, clampit: bool) -> void:
		if clampit:
			p = p.clamp(Vector2(9, 9), size - Vector2(9, 9))
		place_badge(p, kind, MapView.POI_COL[kind])
	func _pin(p: Vector2, s: String, col: Color, clampit: bool) -> void:
		if clampit:
			p = p.clamp(Vector2(8, 8), size - Vector2(8, 8))
		badge(p.floor(), s, col)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini.hud = self
	_mini.clip_contents = true
	_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mini.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_mini)
	GS.toast.connect(func(t, c): toasts.append([t, c, 0.0]))
	Sfx.radio.tuned.connect(func(_station, _tune): _radio_t = 6.0)
	visibility_changed.connect(func():
		_purse = GS.money
		_change_t = 0.0)

func _process(dt: float) -> void:
	for i in range(toasts.size() - 1, -1, -1):
		toasts[i][2] += dt
		if toasts[i][2] > 3.6:
			toasts.remove_at(i)
	if not visible: # only what happens on the road is worth pointing out
		_purse = GS.money
		_change_t = 0.0
	elif GS.money != _purse:
		_change = GS.money - _purse + (_change if _change_t > 2.0 else 0)
		_change_t = 3.0
		_purse = GS.money
	_change_t = maxf(0.0, _change_t - dt)
	if visible:
		_radio_t = maxf(0.0, _radio_t - dt)
	if visible:
		_mini.size = Vector2(118, 118)
		_mini.position = Vector2(size.x - 124, 6)
		_mini.queue_redraw()
		queue_redraw()

func _draw() -> void:
	var pl: PlayerBike = game.player
	var mark: Vector2 = game.rider_mark()
	if mark.is_finite(): # buildings stay whole, so point out the bike behind them
		var at := (mark * size).floor()
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -9), at + Vector2(7, -9), at + Vector2(0, 2)]), INK)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -7), at + Vector2(4, -7), at + Vector2(0, -1)]), Color("4dff8c"))
	_street_talk()
	_status()
	# next stops
	var y := 86.0
	for i in mini(GS.route.size(), 5):
		var s: Dictionary = GS.route[i]
		var r := Rect2(6, y, 172 if i == 0 else 150, 15)
		draw_rect(r, Color(0.09, 0.1, 0.14, 0.82 if i == 0 else 0.6))
		if s.has("pkg"):
			var p := GS.parcel(s.pkg)
			var left: float = p.due - GS.minute
			draw_rect(Rect2(6, y, 11, 15), CityData.DISTRICT_COLORS[p.district])
			text_mid(Vector2(12, y), str(i + 1), INK)
			text(Vector2(21, y), fit(p.label, r.size.x - 66), TEXT if i == 0 else DIM)
			text_right(Vector2(r.end.x - 4, y), "LATE" if left <= 0.0 else ("%d min" % ceili(left) if left < 60.0 else GS.clock_text(p.due)), RED if left < 15 else (GOLD if left < 40 else LIME))
		else:
			var p := GS.poi(s.poi)
			place_badge(Vector2(12, y + 7), p.kind, MapView.POI_COL[p.kind])
			text(Vector2(21, y), p.name, TEXT if i == 0 else DIM)
		y += 16
	if GS.route.size() > 5:
		shadow_text(Vector2(9, y), "+%d more" % (GS.route.size() - 5), DIM)
	if GS.route.is_empty():
		draw_rect(Rect2(6, y, 172, 29), Color(0.09, 0.1, 0.14, 0.82))
		text(Vector2(11, y), "Pick up parcels at a", TEXT)
		text(Vector2(11, y + 13), "warehouse", TEXT)
		place_badge(Vector2(84, y + 20), "warehouse", MapView.POI_COL.warehouse)
	# turn hint
	var hint: Dictionary = game.turn_hint
	if not hint.is_empty():
		var t: String = hint.text
		var w := maxf(width(t), width(hint.dist)) + 34
		var hx := floorf(size.x * 0.5 - w * 0.5)
		draw_rect(Rect2(hx, 6, w, 31), Color(0.06, 0.28, 0.16, 0.88))
		_arrow(Vector2(hx + 14, 21), hint.angle)
		text(Vector2(hx + 28, 7), hint.dist, LIME)
		text(Vector2(hx + 28, 20), t, TEXT)
	# speed cluster
	var b := size.y
	draw_rect(Rect2(6, b - 47, 128, 41), Color(0.09, 0.1, 0.14, 0.82))
	text(Vector2(11, b - 47), "%d" % roundi(pl.vel.length() * 3.6), TEXT, 32)
	text(Vector2(48, b - 37), "km/h", DIM)
	icon_pkg(Vector2(84, b - 40), Color("c9a06b"))
	text(Vector2(96, b - 43), "%d/%d" % [GS.used(), GS.capacity()], TEXT)
	var tippy := GS.top_heavy() # orange: careful in the bends, red: about to go over
	text(Vector2(84, b - 31), "%d kg" % roundi(GS.load_kg()), RED if pl.sway > 0.2 else Color("f0a848") if tippy > 0.15 else DIM)
	text(Vector2(11, b - 21), "F", RED if GS.fuel < 0.2 else DIM)
	bar(Rect2(20, b - 15, 48, 5), GS.fuel, RED if GS.fuel < 0.2 else Color("e0a43a"))
	text(Vector2(74, b - 21), "B", RED if GS.condition < 0.4 else DIM)
	bar(Rect2(83, b - 15, 46, 5), GS.condition, RED if GS.condition < 0.4 else Color("6fb7d8"))
	var px := 6.0
	for id in GS.perks: # what you ate and when it wears off
		if GS.has_perk(id):
			var t := "%s %s" % [id.capitalize(), GS.clock_text(GS.perks[id])]
			draw_rect(Rect2(px, b - 64, width(t) + 10, 15), Color(0.09, 0.1, 0.14, 0.82))
			text(Vector2(px + 5, b - 64), t, PERK_COL[id])
			px += width(t) + 13
	# street name plate
	if street != "":
		var w := width(street) + 12
		var r := Rect2(size.x - w - 6, 128, w, 15)
		draw_rect(r, Color("1b4fa0"))
		draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), Color("dfe8f5"), false, 1.0)
		text(r.position + Vector2(6, 0), street, Color.WHITE)
	_police_chip()
	_radio_chip()
	# messages
	for i in toasts.size():
		var t: Array = toasts[i]
		var a := clampf((3.6 - t[2]) * 2.0, 0.0, 1.0)
		var c: Color = t[1]
		text_mid(Vector2(size.x * 0.5, size.y * 0.27 + i * 15 - minf(t[2] * 20.0, 6.0)), t[0], Color(c.r, c.g, c.b, a), 16, a > 0.9)
	if progress >= 0.0:
		var r := Rect2(size.x * 0.5 - 60, size.y * 0.86, 120, 9)
		text_mid(Vector2(size.x * 0.5, r.position.y - 16), progress_text, TEXT, 16, true)
		box(r.grow(1), INK, TEXT)
		bar(r, progress, GREEN)
	elif prompt != "":
		var gap := 14.0 if prompt_icon != "" else 0.0
		var w := width(prompt) + 16 + gap
		var r := Rect2(floorf(size.x * 0.5 - w * 0.5), floorf(size.y * 0.72), w, 17)
		box(r, INK, GOLD)
		if prompt_icon != "":
			draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(11, 11)), Color("f6f0de"))
			Glyphs.put(self, prompt_icon, r.position + Vector2(5, 4))
		text(r.position + Vector2(8 + gap, 1), prompt, GOLD)
	if pl.down > 0.0:
		text_mid(Vector2(size.x * 0.5, size.y * 0.4), "Ouch!", RED, 32, true)

## The station and tune, for a few seconds after either changes.
func _radio_chip() -> void:
	if _radio_t <= 0.0:
		return
	var set_: Radio = Sfx.radio
	var name_ := set_.station_name() if set_.station >= 0 else "Radio off"
	var line: String = set_.tune if set_.tune != "" else ("tuning in..." if set_.station >= 0 else "R: turn it on")
	var w := maxf(width(name_), width(line)) + 34
	var at := Vector2(140, size.y - 38)
	draw_rect(Rect2(at, Vector2(w, 32)), Color(0.09, 0.1, 0.14, 0.86))
	Glyphs.put(self, "radio", at + Vector2(5, 7), 2)
	text(at + Vector2(28, 1), name_, GOLD if set_.station >= 0 else DIM)
	text(at + Vector2(28, 14), line, TEXT)

## Clock and weather, then money, in figures that can be read at a glance.
func _status() -> void:
	draw_rect(Rect2(6, 6, 190, 76), Color(0.09, 0.1, 0.14, 0.86))
	var over: bool = GS.minute > GS.shift_end() - 60.0
	text(Vector2(12, 6), GS.clock_text(GS.minute), RED if over else TEXT, 32)
	var kind: String = GS.weather.kind(GS.minute)
	var sky: Dictionary = Weather.KINDS[kind]
	Glyphs.put(self, Glyphs.sky(kind, GS.minute), Vector2(86, 7), 2)
	text(Vector2(118, 6), sky.name, Color("8fc7ee") if sky.rain > 0.0 else TEXT)
	var ahead := GS.weather.next(GS.minute)
	if not ahead.is_empty(): # when it changes, and to what
		text(Vector2(118, 20), GS.clock_text(ahead[0]), DIM)
		Glyphs.put(self, Glyphs.sky(ahead[1], ahead[0]), Vector2(158, 21))
	draw_rect(Rect2(10, 35, 182, 1), LINE)
	Glyphs.put(self, "coin", Vector2(12, 41), 2)
	text(Vector2(36, 37), GS.cash(GS.money), GOLD if GS.money >= 0 else RED, 32)
	if _change_t > 0.0 and _change != 0:
		text_right(Vector2(191, 43), ("+" if _change > 0 else "") + GS.cash(_change), LIME if _change > 0 else RED)
	elif GS.money < 0:
		text_right(Vector2(191, 43), "in debt", RED)
	text(Vector2(12, 65), "Day %d" % GS.day, DIM)
	text(Vector2(70, 65), "until " + GS.clock_text(GS.shift_end()), DIM)
	Glyphs.put(self, "star", Vector2(158, 68))
	text_right(Vector2(191, 65), "%.1f" % GS.rating, LIME if GS.rating >= 4.0 else RED)

## What people shout, and a shield over every officer you have noticed.
func _street_talk() -> void:
	for h in game.trouble.spotted():
		var at: Vector2 = game.on_screen(h.pos, 2.7)
		if at.is_finite():
			at = (at * size).floor()
			draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -13), at + Vector2(6, -13), at + Vector2(6, -5), at + Vector2(0, 1), at + Vector2(-6, -5)]), INK)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -11), at + Vector2(4, -11), at + Vector2(4, -6), at + Vector2(0, -1), at + Vector2(-4, -6)]), RED if h.state == Trouble.HUNT else Color("4a8dff"))
	for s in game.trouble.shouts:
		var at: Vector2 = game.on_screen(s[0].pos, 2.3)
		if not at.is_finite():
			continue
		at = (at * size).floor() - Vector2(0, 16)
		var w := width(s[1]) + 8
		at.x = clampf(at.x, w * 0.5 + 2, size.x - w * 0.5 - 2)
		draw_rect(Rect2(at + Vector2(-w * 0.5, -15), Vector2(w, 15)), INK)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(4, 0), at + Vector2(0, 5)]), INK)
		text_mid(at - Vector2(0, 15), s[1], s[3])

## Under the street name: how close the police are, and what you are doing wrong.
func _police_chip() -> void:
	var t: Trouble = game.trouble
	var y := 146.0
	var near := INF
	for h in t.spotted():
		near = minf(near, h.pos.distance_to(game.player.pos))
	var hot := t.hunted() != null
	if near < INF and t.stopped <= 0.0:
		var s := ("POLICE CHASE  %d m" if hot else "Police  %d m") % roundi(near)
		var w := width(s) + 12
		draw_rect(Rect2(size.x - w - 6, y, w, 15), Color("a8281e") if hot and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.35 else Color("20386e"))
		text(Vector2(size.x - w, y), s, Color.WHITE)
		y += 18.0
	if t.warning != "":
		var s: String = Trouble.WARN[t.warning]
		var w := width(s) + 12
		draw_rect(Rect2(size.x - w - 6, y, w, 15), Color("8a4a12"))
		text(Vector2(size.x - w, y), s, GOLD)

func _arrow(c: Vector2, a: float) -> void:
	if a > 9.0: # arrival dot
		draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), GOLD)
		return
	var f := Vector2.UP.rotated(clampf(a, -2.4, 2.4))
	var s := Vector2(-f.y, f.x)
	draw_line(c + Vector2(0, 9), c, TEXT, 3.0)
	draw_line(c, c + f * 6, TEXT, 3.0)
	draw_colored_polygon(PackedVector2Array([c + f * 11, c + f * 4 + s * 5, c + f * 4 - s * 5]), TEXT)
