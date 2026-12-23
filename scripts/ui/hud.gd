class_name Hud extends PixelUI
## Riding overlay: the rider's phone with the clock, turns, map and stops, a purse and a dashboard.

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
var folded := false           ## the phone is down: only its clock and weather show
var _fold := 0.0              ## the same, eased
var _mini := Minimap.new()

const GLASS := Color(0.06, 0.07, 0.095, 0.86)   ## dark plates over the road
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
				if e.shut:
					col = Color("ff9ec4")
				draw_line(c + a.rotated(rot) * k, c + b.rotated(rot) * k, col, [2.0, 3.0, 5.0, 3.0][t])
		var path: PackedVector2Array = hud.game.path_points
		for i in path.size() - 1:
			draw_line(c + (path[i] - pl.pos).rotated(rot) * k, c + (path[i + 1] - pl.pos).rotated(rot) * k, Color("35e07c"), 2.0)
		for i in Train.LINE.size() - 1:
			draw_dashed_line(c + (Train.LINE[i] - pl.pos).rotated(rot) * k, c + (Train.LINE[i + 1] - pl.pos).rotated(rot) * k, Color("e8e4da"), 1.0, 4.0)
		for s in GS.city.seller_marks(): # places to eat and drink; not the alley ones, they are everywhere
			if s[0].distance_squared_to(pl.pos) < 22500.0:
				Glyphs.put(self, Glyphs.STALL[s[1]], c + (s[0] - pl.pos).rotated(rot) * k - Vector2(4, 4))
		for w in hud.game.fares.people:
			_call(c + (w.spot.stop - pl.pos).rotated(rot) * k, "person")
		for s in hud.game.mates.stuck:
			_call(c + (s.spot.stop - pl.pos).rotated(rot) * k, "help")
		if hud.game.mates.saviour != null:
			_call((c + (hud.game.mates.saviour.pos - pl.pos).rotated(rot) * k).clamp(Vector2(7, 7), size - Vector2(7, 7)), "mate")
		for r in hud.game.train.runs:
			for m in r.cars:
				if m.visible:
					var q := c + (Vector2(m.position.x, m.position.z) - pl.pos).rotated(rot) * k
					draw_rect(Rect2(q.floor() - Vector2(2, 2), Vector2(4, 4)), Color("ff4a3a"))
		for p in GS.city.pois:
			_place(c + (p.stop - pl.pos).rotated(rot) * k, p.kind, p.kind == "warehouse" and GS.cargo.is_empty())
			if p.kind == "warehouse" and GS.has_job(p.id):
				Glyphs.put(self, "star", c + (p.stop - pl.pos).rotated(rot) * k + Vector2(3, -11))
		for i in range(GS.route.size() - 1, -1, -1):
			if GS.route[i].has("pkg"):
				_pin(c + (GS.stop_pos(GS.route[i]) - pl.pos).rotated(rot) * k, str(i + 1), CityData.DISTRICT_COLORS[GS.parcel(GS.route[i].pkg).district], i == 0)
		if GS.up.phone >= 2:
			var seen: Array = hud.game.trouble.spotted()
			for n in g.police:
				if seen.any(func(h): return h.pos.distance_squared_to(g.nodes[n]) < 900.0):
					continue # the officer has a bigger sign
				police_sign(c + (g.nodes[n] - pl.pos).rotated(rot) * k)
		for h in hud.game.trouble.spotted():
			police_sign((c + (h.pos - pl.pos).rotated(rot) * k).clamp(Vector2(13, 13), size - Vector2(13, 13)), 2, h.state == Trouble.HUNT)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 5), c + Vector2(-5, 5)]), INK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3.5, 4), c + Vector2(-3.5, 4)]), Color("4dff8c"))
		if hud.street != "": # name plate
			var plate := fit(hud.street, size.x - 14)
			var w := width(plate) + 10
			var q := Rect2(floorf((size.x - w) * 0.5), size.y - 17, w, 15)
			draw_rect(q, Color("1b4fa0"))
			draw_rect(Rect2(q.position + Vector2(0.5, 0.5), q.size - Vector2.ONE), Color("dfe8f5"), false, 1.0)
			text(q.position + Vector2(5, 0), plate, Color.WHITE)
	func _call(p: Vector2, icon: String) -> void:
		p = p.floor()
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(13, 13)), INK)
		Glyphs.put(self, icon, p - Vector2(4, 4))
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
	GS.toast.connect(func(t, c):
		toasts.append([t, c, 0.0])
		if toasts.size() > 4: # leave the road in view
			toasts.pop_front())
	Sfx.radio.tuned.connect(func(_station, _tune): _radio_t = 6.0)
	visibility_changed.connect(func():
		_purse = GS.money
		_change_t = 0.0)

## Where the rider's phone sits: the lower right corner, its foot out of sight.
func phone_rect() -> Rect2:
	return Rect2(size.x - 160, size.y - lerpf(260.0, 33.0, smoothstep(0.0, 1.0, _fold)), 152, 272)

## The tab on top of the phone that folds it away and brings it back.
func fold_tab() -> Rect2:
	var ph := phone_rect()
	return Rect2(ph.get_center().x - 23, ph.position.y - 15, 46, 17)

func _draw_tab() -> void:
	var r := fold_tab()
	var over := r.has_point(get_local_mouse_position())
	rbox(r, APP.lightened(0.12) if over else APP, 6, Color.WHITE if over else RIM, 1, 1)
	var c := r.get_center().floor()
	var d := -1.0 if folded else 1.0 # points where the phone will go
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -3 * d), c + Vector2(7, -3 * d), c + Vector2(0, 4 * d)]), Color.WHITE)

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
		_fold = move_toward(_fold, 1.0 if folded else 0.0, dt * 5.0)
		_mini.visible = _fold < 1.0
		var ph := phone_rect()
		_mini.size = Vector2(ph.size.x - 12, 106)
		_mini.position = ph.position + Vector2(6, 64)
		_mini.queue_redraw()
		queue_redraw()

func _draw() -> void:
	var pl: PlayerBike = game.player
	var mark: Vector2 = game.rider_mark()
	if mark.is_finite(): # buildings stay whole, so point out the bike behind them
		var at := (mark * size).floor()
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -9), at + Vector2(7, -9), at + Vector2(0, 2)]), INK)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -7), at + Vector2(4, -7), at + Vector2(0, -1)]), Color("4dff8c"))
	_eyelids()
	_street_talk()
	_purse_pill()
	_phone()
	_dash()
	var b := size.y
	var px := 8.0
	for id in GS.perks: # what you ate and when it wears off
		if GS.has_perk(id):
			var t := "%s %s" % [id.capitalize(), GS.clock_text(GS.perks[id])]
			rbox(Rect2(px, b - 70, width(t) + 10, 15), GLASS)
			text(Vector2(px + 5, b - 70), t, PERK_COL[id])
			px += width(t) + 13
	_minded(b - (88.0 if px > 8.0 else 70.0))
	_police_chip()
	_radio_chip()
	# messages
	for i in toasts.size():
		var t: Array = toasts[i]
		var a := snappedf(clampf((3.6 - t[2]) * 2.0, 0.0, 1.0), 0.1)
		var c: Color = t[1]
		var w := width(t[0]) + 14
		var at := Vector2(floorf(size.x * 0.5 - w * 0.5), 60 + i * 18 - minf(t[2] * 20.0, 6.0))
		at.x = clampf(at.x, 4.0, maxf(4.0, phone_rect().position.x - w - 4.0) if at.y > phone_rect().position.y - 18.0 else size.x)
		rbox(Rect2(at.floor(), Vector2(w, 16)), Color(GLASS, GLASS.a * a), 6)
		text(at + Vector2(7, 1), t[0], Color(c.r, c.g, c.b, a))
	if progress >= 0.0:
		var r := Rect2(size.x * 0.5 - 60, size.y * 0.86, 120, 9)
		text_mid(Vector2(size.x * 0.5, r.position.y - 16), progress_text, TEXT, 16, true)
		box(r.grow(1), INK, TEXT)
		bar(r, progress, GREEN)
	elif prompt != "":
		var gap := 14.0 if prompt_icon != "" else 0.0
		var w := width(prompt) + 16 + gap
		var r := Rect2(maxf(4.0, floorf(minf(size.x * 0.5 - w * 0.5, phone_rect().position.x - w - 4.0))), floorf(size.y * 0.72), w, 17)
		box(r, INK, GOLD)
		if prompt_icon != "":
			draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(11, 11)), Color("f6f0de"))
			Glyphs.put(self, prompt_icon, r.position + Vector2(5, 4))
		text(r.position + Vector2(8 + gap, 1), prompt, GOLD)
	if pl.down > 0.0:
		text_mid(Vector2(size.x * 0.5, size.y * 0.4), "Ouch!", RED, 32, true)

## How the passenger and the delicate loads are doing, stacked upwards from y.
func _minded(y: float) -> void:
	for p in GS.cargo:
		var k: Dictionary = GS.KINDS[p.kind]
		if p.kind != "fare" and not k.has("rule"):
			continue
		var rule: String = Fares.TEMPERS[p.temper].rule if p.kind == "fare" else k.rule
		var r := Rect2(8, y - 13, 212, 28)
		rbox(r, GLASS)
		Glyphs.put(self, "person" if p.kind == "fare" else "star", r.position + Vector2(5, 3))
		text(r.position + Vector2(18, -1), p.name, TEXT)
		text_right(Vector2(r.end.x - 5, r.position.y - 1), rule, DIM)
		var mood := LIME if p.cond > 0.7 else (GOLD if p.cond > 0.4 else RED)
		var long := 202.0 if p.kind != "fare" else 135.0
		bar(Rect2(r.position + Vector2(5, 17), Vector2(long, 5)), p.cond, mood)
		if p.kind == "fare": # the tip they are thinking of
			Glyphs.put(self, "coin", r.position + Vector2(144, 15))
			bar(Rect2(r.position + Vector2(156, 17), Vector2(51, 5)), p.fun, GOLD)
		y -= 30.0

## Eyelids on the late shift: they droop slowly and never close all the way.
func _eyelids() -> void:
	var t: float = GS.tired()
	if t < 0.3:
		return
	var droop := maxf(0.0, sin(Time.get_ticks_msec() / 1000.0 * 0.8)) * t * 0.24 * size.y
	for i in 5:
		var h := droop * (1.0 - i * 0.12)
		draw_rect(Rect2(0, 0, size.x, h), Color(0.02, 0.02, 0.05, 0.3))
		draw_rect(Rect2(0, size.y - h, size.x, h), Color(0.02, 0.02, 0.05, 0.3))

## The station and tune, for a few seconds after either changes.
func _radio_chip() -> void:
	if _radio_t <= 0.0:
		return
	var set_: Radio = Sfx.radio
	var name_ := set_.station_name() if set_.station >= 0 else "Radio off"
	var line: String = set_.tune if set_.tune != "" else ("tuning in..." if set_.station >= 0 else "R: turn it on")
	var w := maxf(width(name_), width(line)) + 34
	var at := Vector2(phone_rect().position.x - w - 6, size.y - 40)
	rbox(Rect2(at, Vector2(w, 32)), GLASS, 7)
	Glyphs.put(self, "radio", at + Vector2(5, 7), 2)
	text(at + Vector2(28, 1), name_, GOLD if set_.station >= 0 else DIM)
	text(at + Vector2(28, 14), line, TEXT)

## Money first, in figures that can be read at a glance; then the day and your rating.
func _purse_pill() -> void:
	rbox(Rect2(8, 8, 190, 44), GLASS, 9)
	Glyphs.put(self, "coin", Vector2(15, 12), 2)
	text(Vector2(39, 8), GS.cash(GS.money), GOLD if GS.money >= 0 else RED, 32)
	if _change_t > 0.0 and _change != 0:
		text_right(Vector2(191, 14), ("+" if _change > 0 else "") + GS.cash(_change), LIME if _change > 0 else RED)
	elif GS.money < 0:
		text_right(Vector2(191, 14), "in debt", RED)
	text(Vector2(15, 34), ("Night %d" if GS.night else "Day %d") % GS.date(), TEXT)
	text(Vector2(68, 34), "until " + GS.clock_text(GS.shift_end()), DIM)
	if not GS.events.is_empty():
		Glyphs.put(self, Calendar.EVENTS[GS.events[0]].icon, Vector2(145, 37))
	Glyphs.put(self, "star", Vector2(158, 37))
	text_right(Vector2(191, 34), "%.1f" % GS.rating, LIME if GS.rating >= 4.0 else RED)

## The phone on the handlebar: clock and weather, the next turn, the map, the stops, the load.
func _phone() -> void:
	var ph := phone_rect()
	_draw_tab()
	phone(ph)
	var x := ph.position.x + 6
	var y := ph.position.y
	var w := ph.size.x - 12
	var over: bool = GS.minute > GS.shift_end() - 60.0
	text(Vector2(x + 4, y + 4), GS.clock_text(GS.minute), RED if over else Color.WHITE, 32)
	Glyphs.put(self, Glyphs.sky(GS.weather.kind(GS.minute), GS.minute), Vector2(x + 72, y + 4), 2)
	var ahead := GS.weather.next(GS.minute)
	if not ahead.is_empty(): # when it changes, and to what
		Glyphs.put(self, Glyphs.sky(ahead[1], ahead[0]), Vector2(x + 114, y + 4))
		text_right(Vector2(x + w - 2, y + 17), GS.clock_text(ahead[0]), DIM)
	# the next turn
	rbox(Rect2(x, y + 33, w, 31), APP, 5, Color.TRANSPARENT, 1, 1)
	var hint: Dictionary = game.turn_hint
	if hint.is_empty() and not GS.route.is_empty(): # between two routes
		text(Vector2(x + 7, y + 41), "Finding the way...", Color.WHITE)
	elif hint.is_empty():
		text(Vector2(x + 7, y + 34), "Pick up parcels", Color.WHITE)
		text(Vector2(x + 7, y + 47), "at a warehouse", Color.WHITE)
		place_badge(Vector2(x + w - 14, y + 48), "warehouse", MapView.POI_COL.warehouse)
	else:
		_arrow(Vector2(x + 14, y + 49), hint.angle)
		text(Vector2(x + 28, y + 34), hint.dist, Color.WHITE)
		text(Vector2(x + 28, y + 47), fit(hint.text, w - 32), Color("d4f5e0"))
	# stops and load
	draw_rect(Rect2(x, y + 170, w, ph.size.y - 176), SHEET)
	y += 172
	for i in mini(GS.route.size(), 3):
		if i == 2 and GS.route.size() > 3:
			text(Vector2(x + 5, y), "+%d more stops" % (GS.route.size() - 2), ON_SHEET_DIM)
			break
		var s: Dictionary = GS.route[i]
		var col := ON_SHEET if i == 0 else ON_SHEET_DIM
		if s.has("pkg"):
			var p := GS.parcel(s.pkg)
			var left: float = p.due - GS.minute
			var due: String = "LATE" if left <= 0.0 else ("%d min" % ceili(left) if left < 60.0 else GS.clock_text(p.due))
			rbox(Rect2(x + 4, y + 1, 12, 12), CityData.DISTRICT_COLORS[p.district], 2)
			text_mid(Vector2(x + 10, y - 1), str(i + 1), INK)
			text(Vector2(x + 20, y), fit(p.label, w - 26 - width(due)), col)
			text_right(Vector2(x + w - 3, y), due, Color("c02a1e") if left < 15 else (Color("a86200") if left < 40 else Color("08763d")))
			if i == 0:
				text(Vector2(x + 20, y + 13), fit(p.name, w - 24), ON_SHEET_DIM)
		else:
			var p := GS.poi(s.poi)
			place_badge(Vector2(x + 10, y + 7), p.kind, MapView.POI_COL[p.kind])
			text(Vector2(x + 20, y), fit(p.name, w - 24), col)
		y += 29 if i == 0 else 15
	if GS.route.is_empty():
		text(Vector2(x + 5, y), "No deliveries yet", ON_SHEET)
		text(Vector2(x + 5, y + 14), "Tab: plan a route", ON_SHEET_DIM)
	y = ph.position.y + 243
	draw_rect(Rect2(x + 4, y - 2, w - 8, 1), Color("cfd6d8"))
	var kg := "%d/%d  %d kg" % [GS.used(), GS.capacity(), roundi(GS.load_kg())]
	icon_pkg(Vector2(x + 5, y + 3), Color("c9a06b"))
	var tippy := GS.top_heavy() # orange: careful in the bends, red: about to go over
	text(Vector2(x + 19, y), kg, Color("c02a1e") if game.player.sway > 0.2 else Color("b05c00") if tippy > 0.15 else ON_SHEET)
	bar(Rect2(x + w - 34, y + 5, 30, 5), float(GS.used()) / GS.capacity(), APP, Color("cfd6d8"))

## Speed, fuel and how the bike is holding up, on a small digital display.
func _dash() -> void:
	var r := Rect2(8, size.y - 52, 196, 44)
	rbox(r, Color("b9c7a0"), 5, Color("23262e"), 3)
	var dark := Color("1d2618")
	text(r.position + Vector2(10, 1), "%d" % roundi(game.player.vel.length() * 3.6), dark, 48)
	text(r.position + Vector2(68, 21), "km/h", dark)
	var y := r.position.y + 6
	for g in [["F", GS.fuel, 0.2], ["B", GS.condition, 0.4]]:
		var low: bool = g[1] < g[2]
		var ink := Color("a3231a") if low else dark
		text(Vector2(r.position.x + 104, y), g[0], ink)
		for i in 10:
			draw_rect(Rect2(r.position.x + 116 + i * 7, y + 3, 6, 8), ink if i < ceili(g[1] * 10.0 - 0.01) else Color(dark, 0.14))
		y += 16

## What people shout, and a shield over every officer you have noticed.
func _street_talk() -> void:
	for h in game.trouble.spotted():
		var at: Vector2 = game.on_screen(h.pos, 2.7)
		if at.is_finite():
			var hot: bool = h.state == Trouble.HUNT
			var big := 3 if hot else 2
			at = (at * size).floor() - Vector2(0, 4.5 * big + 9)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 4.5 * big + 2), at + Vector2(6, 4.5 * big + 2), at + Vector2(0, 4.5 * big + 9)]), RED if hot else GOLD)
			police_sign(at, big, hot)
	for v in _vendors():
		var at: Vector2 = game.on_screen(v[0], 2.75)
		if at.is_finite():
			at = (at * size).floor() - Vector2(4, 9)
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(11, 11)), Color(INK, 0.6))
			Glyphs.put(self, Glyphs.STALL[v[1]], at)
	for call in game.fares.people.map(func(w): return [w.spot.door, "person"]) + game.mates.stuck.map(func(s): return [s.spot.door, "help"]):
		if call[0].distance_to(game.player.pos) < 75.0:
			var at: Vector2 = game.on_screen(call[0], 2.6)
			if at.is_finite():
				at = (at * size).floor() - Vector2(0, 8)
				draw_rect(Rect2(at - Vector2(7, 7), Vector2(15, 15)), INK)
				Glyphs.put(self, call[1], at - Vector2(4, 4))
	for s in game.trouble.shouts:
		var at: Vector2 = game.on_screen(s[0].pos, 2.3)
		if not at.is_finite():
			continue
		at = (at * size).floor() - Vector2(0, 62 if s[0] is Trouble.Hunter and s[0] in game.trouble.cops else 16) # over an officer's sign
		at.y = maxf(at.y, 72.0)
		var w := width(s[1]) + 8
		at.x = clampf(at.x, w * 0.5 + 2, size.x - w * 0.5 - 2)
		draw_rect(Rect2(at + Vector2(-w * 0.5, -15), Vector2(w, 15)), INK)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(4, 0), at + Vector2(0, 5)]), INK)
		text_mid(at - Vector2(0, 15), s[1], s[3])

## Street sellers close by and in plain view: [position, kind], worked out a few times a second.
var _seen: Array = []
var _seen_at := -1000
const VENDORS_SEEN := 34.0
func _vendors() -> Array:
	var now := Time.get_ticks_msec()
	if now - _seen_at > 250:
		_seen_at = now
		var city: CityBuilder = GS.city
		var me: Vector2 = game.player.pos
		_seen = []
		for ei in GS.graph.near(me):
			for s in city.stalls_on.get(ei, []):
				if s[0].distance_to(me) < VENDORS_SEEN and (game.iso or city.solid.ray(me, s[0], 2.6) > 0.96):
					_seen.append([s[0], s[2]])
		for s in city.park_stalls:
			if s[0].distance_to(me) < VENDORS_SEEN:
				_seen.append([s[0], s[2]])
		_seen.sort_custom(func(a, b): return a[0].distance_squared_to(me) > b[0].distance_squared_to(me)) # nearest on top
		_seen = _seen.slice(maxi(0, _seen.size() - 12))
	return _seen

## Top right, above the phone: how close the police are, and what you are doing wrong.
func _police_chip() -> void:
	var t: Trouble = game.trouble
	var y := 8.0
	var near := INF
	for h in t.spotted():
		near = minf(near, h.pos.distance_to(game.player.pos))
	var hot := t.hunted() != null
	if near < INF and t.stopped <= 0.0:
		var s := ("CHASE %d m" if hot else "POLICE %d m") % roundi(near)
		var w := width(s, 32) + 44
		var lit := hot and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25
		rbox(Rect2(size.x - w - 8, y, w, 32), Color("c8281c") if lit else (Color("7a1c16") if hot else Color("20386e")), 8, Color.WHITE if hot else GOLD, 2)
		Glyphs.put(self, "police_hot" if lit else "police", Vector2(size.x - w, y + 7), 2)
		text(Vector2(size.x - w + 25, y + 3), s, Color.WHITE, 32)
		y += 35.0
	if t.warning != "":
		var s: String = Trouble.WARN[t.warning]
		var w := width(s) + 12
		rbox(Rect2(size.x - w - 8, y, w, 16), Color("8a4a12"), 6)
		text(Vector2(size.x - w - 2, y + 1), s, GOLD)

func _arrow(c: Vector2, a: float) -> void:
	if a > 9.0: # arrival dot
		draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), GOLD)
		return
	var f := Vector2.UP.rotated(clampf(a, -2.4, 2.4))
	var s := Vector2(-f.y, f.x)
	draw_line(c + Vector2(0, 9), c, TEXT, 3.0)
	draw_line(c, c + f * 6, TEXT, 3.0)
	draw_colored_polygon(PackedVector2Array([c + f * 11, c + f * 4 + s * 5, c + f * 4 - s * 5]), TEXT)
