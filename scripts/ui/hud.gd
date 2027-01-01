class_name Hud extends PixelUI
## Riding overlay: the rider's phone with the clock, turns, map and stops, a purse and a dashboard.

var game: Node
var map := MapView.new()
const LOST_FOR := 6.0          ## seconds the alert about a lost passenger stays
var lost: Array = []          ## [what, why, age], or empty
const STAYS := 6.0               ## seconds a message can be read
var toasts: Array = []        ## [text, colour, age]
var prompt := ""
var _radio_t := 0.0
var prompt_button := Rect2()  ## where it can be tapped, when something can be done
var prompt_icon := ""         ## what is sold there, see Glyphs
var _purse := 0               ## money last frame, to show what changed
var _change := 0
var _change_t := 0.0
var progress := -1.0
var progress_text := ""
var folded := false           ## the phone is down: only its clock and weather show
var _peek := false            ## an alert has brought the folded phone up
var _alert := ""              ## the one showing now
var _fold := 0.0              ## the same, eased
var _mini := Minimap.new()

const GLASS := Color(0.06, 0.07, 0.095, 0.86)   ## dark plates over the road
const PERK_COL := {"full": Color("ff9152"), "awake": Color("7fd6e8")}

class Minimap extends PixelUI:
	const ZOOM := 0.42         ## pixels to a metre, before the wheel
	const NEAR := 1.3
	const FAR := 0.19           ## further out the icons cover the streets; the planner has the whole city
	var zoom := ZOOM
	var k := ZOOM               ## the same, eased
	var hud: Hud
	func _draw() -> void:
		var g := GS.graph
		var pl: PlayerBike = hud.game.player
		var c := (size * 0.5).floor()
		var sight := size.length() * 0.5 / k
		var thick := clampf(k / ZOOM, 0.45, 2.2)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.1, 0.14, 0.88))
		var live := GS.live_traffic()
		for t in 4:
			for e in (g.ground if t < 3 else g.decks):
				if t < 3 and e.type != t:
					continue
				var a := (e.pa - pl.pos)
				var b := (e.pb - pl.pos)
				if minf(a.length(), b.length()) > sight + e.length:
					continue
				var col: Color = MapView.ROAD[t] if t < 3 else MapView.DECK
				if e.bow != 0.0:
					var curve := PackedVector2Array()
					for i in 9:
						curve.append(c + (e.at(e.length * i / 8.0) - pl.pos) * k)
					draw_polyline(curve, INK, 5.0 * thick)
					draw_polyline(curve, col, maxf(1.0, 3.0 * thick))
					continue
				if t == 3:
					draw_line(c + a * k, c + b * k, INK, 5.0 * thick)
				if live and t > 0 and t < 3:
					col = col.lerp(MapView.jam_color(g.congestion(e, GS.minute)), 0.75)
				if g.flooded(e, GS.minute) > 0.04:
					col = MapView.WATER
				if e.shut:
					col = Color("4a4e58") if e.closed or e.dug > 0 else Color("ff9ec4")
				draw_line(c + a * k, c + b * k, col, maxf(1.0, [2.0, 3.0, 5.0, 3.0][t] * thick))
				if e.canal:
					var r := Canal.reach(g, e)
					if not r.is_empty():
						draw_line(c + (e.at(r[0]) - pl.pos) * k, c + (e.at(r[1]) - pl.pos) * k, MapView.CANAL, maxf(1.0, 2.0 * thick))
		for n in g.rings:
			var at: Vector2 = c + (g.nodes[n] - pl.pos) * k
			if g.nodes[n].distance_to(pl.pos) < sight + RoadGraph.RING:
				draw_circle(at, RoadGraph.RING * k, MapView.ROAD[2])
				draw_circle(at, RoadGraph.ISLAND * k, Color("3f7a3c"))
		var path: PackedVector2Array = hud.game.path_points
		for i in path.size() - 1:
			draw_line(c + (path[i] - pl.pos) * k, c + (path[i + 1] - pl.pos) * k, Color("35e07c"), 2.0)
		for way: PackedVector2Array in [Train.LINE, Train.branch()]:
			for i in way.size() - 1:
				draw_dashed_line(c + (way[i] - pl.pos) * k, c + (way[i + 1] - pl.pos) * k, Color("e8e4da"), 1.0, 4.0)
		for s in GS.city.seller_marks(): # places to eat and drink; not the alley ones, they are everywhere
			if k > 0.28 and s[0].distance_to(pl.pos) < sight: # from further out they would cover the streets
				Glyphs.put(self, Glyphs.STALL[s[1]], c + (s[0] - pl.pos) * k - Vector2(4, 4))
		if GS.prayed_on != GS.day:
			for p in GS.shrines:
				if p.stop.distance_to(pl.pos) < sight:
					Glyphs.put(self, "pagoda", c + (p.stop - pl.pos) * k - Vector2(4, 4))
		for w in hud.game.fares.on_offer():
			_call(c + (w.spot.stop - pl.pos) * k, w.face, w == hud.game.fares.request and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.35)
			if w.trip != "":
				Glyphs.put(self, Fares.TRIPS[w.trip].icon, (c + (w.spot.stop - pl.pos) * k).floor() + Vector2(3, -11))
		if hud.game.errand.on_offer():
			var at: Vector2 = c + (hud.game.errand.job.spot.stop - pl.pos) * k
			if hud.game.errand.booked: # at the edge of the map when far off
				at = at.clamp(Vector2(6, 12), size - Vector2(13, 6))
			_call(at, hud.game.errand.icon())
			Glyphs.put(self, "help", at.floor() + Vector2(3, -11))
		for h: Trouble.Hunter in hud.game.mates.coming():
			_call((c + (h.pos - pl.pos) * k).clamp(Vector2(7, 7), size - Vector2(7, 7)), "mate")
		for r in hud.game.train.runs:
			for m in r.cars:
				if m.visible:
					var q := c + (Vector2(m.position.x, m.position.z) - pl.pos) * k
					draw_rect(Rect2(q.floor() - Vector2(2, 2), Vector2(4, 4)), Color("ff4a3a"))
		for p in GS.city.pois:
			if GS.should_sleep() and p.id == GS.near_bed or not MapView.listed(p):
				continue
			_place(c + (p.stop - pl.pos) * k, p.kind, p.kind == "warehouse" and GS.cargo.is_empty() and GS.depot_open(p.id), MapView.poi_col(p))
			if p.kind == "warehouse" and GS.has_job(p.id):
				Glyphs.put(self, "star", c + (p.stop - pl.pos) * k + Vector2(3, -11))
		for w in GS.works:
			if w.at.distance_to(pl.pos) < sight:
				var q: Vector2 = (c + (w.at - pl.pos) * k).floor()
				draw_rect(Rect2(q - Vector2(5, 5), Vector2(11, 11)), INK)
				Glyphs.put(self, "fallen" if w.get("fallen", "rock") != "rock" else "works", q - Vector2(4, 4))
		for o in GS.news.offers:
			var q: Vector2 = c + (o.at - pl.pos) * k
			if o.what == "food" and o.at.distance_to(pl.pos) < sight:
				Glyphs.bare(self, o.icon, q.floor() - Vector2(4, 4))
			Glyphs.put(self, "sale", q + Vector2(3, -11))
		var bed := GS.poi(GS.near_bed) # once you are tired: at the edge of the map when far off
		if not bed.is_empty() and GS.should_sleep() and fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.5:
			_place(c + (bed.stop - pl.pos) * k, "home", true, MapView.poi_col(bed))
		for i in range(GS.route.size() - 1, -1, -1):
			if GS.route[i].has("pkg"):
				_pin(c + (GS.stop_pos(GS.route[i]) - pl.pos) * k, str(i + 1), CityData.DISTRICT_COLORS[GS.parcel(GS.route[i].pkg).district], i == 0)
		if GS.route.has(GS.MARK): # the flag stands on its spot
			var at: Vector2 = (c + (GS.poi("mark").stop - pl.pos) * k).clamp(Vector2(4, 10), size - Vector2(8, 2))
			Glyphs.bare(self, "mark", at.floor() - Vector2(2, 8))
		if hud.game.intrigue.on():
			var x: Intrigue = hud.game.intrigue
			var q := (c + (x.rider.pos - pl.pos) * k).clamp(Vector2(6, 6), size - Vector2(6, 6)).floor()
			draw_rect(Rect2(q - Vector2(5, 5), Vector2(10, 10)), INK)
			draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color("ffb02e") if x.kind == "tail" else Color("ff4a3a"))
		for h in hud.game.trouble.spotted():
			police_sign((c + (h.pos - pl.pos) * k).clamp(Vector2(7, 7), size - Vector2(7, 7)), 1, h.state == Trouble.HUNT)
		draw_set_transform(c, pl.heading) # north stays up; the arrow turns
		draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(5, 5), Vector2(-5, 5)]), INK)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(3.5, 4), Vector2(-3.5, 4)]), Color("4dff8c"))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(size.x - 14, 2, 12, 13), INK)
		text_mid(Vector2(size.x - 8, 1), "N", Color.WHITE)
	## Where a place in the city is drawn.
	func spot(at: Vector2) -> Vector2:
		return (size * 0.5).floor() + (at - hud.game.player.pos) * k
	func _call(p: Vector2, icon: String, lit := false) -> void:
		p = p.floor()
		Glyphs.bare(self, icon, p - Vector2(4, 4), GOLD if lit else Color(0, 0, 0, 0.75))
	func _place(p: Vector2, kind: String, clampit: bool, col: Color) -> void:
		if clampit:
			p = p.clamp(Vector2(9, 9), size - Vector2(9, 9))
		place_badge(p, kind, col)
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
	GS.walked_out.connect(func(face, what, why):
		lost = [what, why, 0.0]
		_lost_icon = Faces.big(face, -1) if Faces.is_face(face) else face
		Sfx.play("late"))
	GS.broke.connect(func(what, why):
		lost = [what, why, 0.0]
		_lost_icon = "fragile"
		Sfx.play("late"))
	Sfx.radio.tuned.connect(func(_station, _tune): _radio_t = 6.0)
	visibility_changed.connect(func():
		_purse = GS.money
		_change_t = 0.0)

const THUMBS := 124.0            ## upright: what the joystick needs at the foot, both ways

## Where the rider's phone sits: the lower right corner, its foot out of sight.
func phone_rect() -> Rect2:
	return Rect2(size.x - 160, size.y - lerpf(260.0, 33.0, smoothstep(0.0, 1.0, _fold)), 152, 272)

## The looks of the phone you carry.
func _case() -> Dictionary:
	return CASES[GS.worn.phone]

func raised() -> bool:
	return not folded or _peek

## By hand. An alert does not keep the phone up: it can be put away while it rings.
func fold(down: bool) -> void:
	folded = down
	_peek = false

## The tab on top of the phone that folds it away and brings it back.
func fold_tab() -> Rect2:
	var ph := phone_rect()
	return Rect2(ph.get_center().x - 23, ph.position.y - 15, 46, 17)

## The bell beside it: job alerts on or off.
func bell_tab() -> Rect2:
	var ph := phone_rect()
	return Rect2(ph.end.x - 37, ph.position.y - 15, 27, 17)

func _draw_bell() -> void:
	var r := bell_tab()
	var over := r.has_point(get_local_mouse_position())
	var col: Color = _case().app if GS.alerts else Color("4a5264")
	rbox(r, col.lightened(0.12) if over else col, 6, Color.WHITE if over else _case().rim, 1, 1)
	Glyphs.put(self, "bell" if GS.alerts else "bell_off", r.position + Vector2(9, 4))

## And on the other side: the green arrows on the road, shown or not.
func way_tab() -> Rect2:
	var ph := phone_rect()
	return Rect2(ph.position.x + 10, ph.position.y - 15, 27, 17)

func _draw_way() -> void:
	var r := way_tab()
	var over := r.has_point(get_local_mouse_position())
	var on: bool = game.arrows_on()
	var col: Color = _case().app if on else Color("4a5264")
	rbox(r, col.lightened(0.12) if over else col, 6, Color.WHITE if over else _case().rim, 1, 1)
	Glyphs.put(self, "way" if on else "way_off", r.position + Vector2(9, 4))

func _draw_tab() -> void:
	var r := fold_tab()
	var over := r.has_point(get_local_mouse_position())
	var col: Color = _case().app
	rbox(r, col.lightened(0.12) if over else col, 6, Color.WHITE if over else _case().rim, 1, 1)
	var c := r.get_center().floor()
	var d := 1.0 if raised() else -1.0 # points where the phone will go
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -3 * d), c + Vector2(7, -3 * d), c + Vector2(0, 4 * d)]), Color.WHITE)
	if _alert != "" and not raised() and fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.5: # still ringing in the pocket
		Glyphs.bare(self, game.mates.status().get("icon", "face") if game.fares.request == null else game.fares.request.face, r.position + Vector2(5, 4), Color(0, 0, 0, 0.75))

func _process(dt: float) -> void:
	for i in range(toasts.size() - 1, -1, -1):
		toasts[i][2] += dt
		if toasts[i][2] > STAYS:
			toasts.remove_at(i)
	if not lost.is_empty() and visible:
		lost[2] += dt
		if lost[2] > LOST_FOR:
			lost = []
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
		var alert := str(game.fares.request.get_instance_id()) if game.fares.request != null else ("help" if not game.mates.status().is_empty() else "")
		if alert != _alert: # each new one brings the phone up, once
			_alert = alert
			_peek = alert != ""
		_fold = move_toward(_fold, 0.0 if raised() else 1.0, dt * 5.0)
		_mini.visible = _fold < 1.0
		var ph := phone_rect()
		var up := 31.0 if _idle() else 0.0 # nothing to steer by: the map takes the room
		_mini.size = Vector2(ph.size.x - 12, 106 + up)
		_mini.position = ph.position + Vector2(6, 64 - up)
		_mini.k = lerpf(_mini.k, _mini.zoom, 1.0 - exp(-14.0 * get_process_delta_time()))
		_mini.queue_redraw()
		queue_redraw()

## Upright: the foot of the road view, just above the phone and the joystick.
func _road_end() -> float:
	return floorf(minf(phone_rect().position.y, size.y - (THUMBS if Touch.on() else 0.0)) - 40.0)

var _left := 56.0              ## the same on a wide screen
var _down := 0.0                ## upright: how far down the left side the notices have come

## How far right the green button may reach: upright, a short screen has the horn beside it.
func _prompt_end() -> float:
	var q: Array = game.pad.buttons.get("horn", [])
	if tall() and Touch.on() and q.size() and _road_end() - 32.0 < q[0].y + q[1]:
		return q[0].x - q[1] - 8.0
	return size.x - 8.0

func _draw() -> void:
	_down = 106.0
	_left = 56.0
	_street_talk()
	_purse_pill()
	_phone()
	_dash()
	var b := size.y - ((74.0 if not tall() else 60.0) if Touch.on() else 0.0) # above the joystick
	var px := 8.0
	for id in GS.perks: # what you ate, running out
		if GS.has_perk(id):
			_buff(Vector2(px, b - 82), id)
			px += 30
	for id in GS.perks: # and what you had too much of
		if GS.sick(id) > 0.0:
			_queasy(Vector2(px, b - 82), id)
			px += 30
	if GS.blessing != "": # what you prayed for, until 06:00
		_boon(Vector2(px, b - 82))
		px += 30
	_aside(_minded(b - (100.0 if px > 8.0 else 72.0)))
	_bed_chip()
	_water_chip()
	_weather_chips()
	_tip_chip()
	_police_chip()
	_radio_chip()
	# messages
	var top := 60.0 if not tall() else _down + 4.0
	var room := size.x if not tall() else size.x - 64.0 # the buttons are on the right
	if not lost.is_empty():
		top += _walked_out(top, room)
	for i in toasts.size():
		var t: Array = toasts[i]
		if tall() and i < toasts.size() - 2: # the latest two will do
			continue
		var a := snappedf(clampf((STAYS - t[2]) * 2.0, 0.0, 1.0), 0.1)
		var c: Color = t[1]
		var lines := _wrap(Touch.words(t[0]), room - 24.0)
		var w: float = lines.map(func(l): return width(l)).max() + 14
		var at := Vector2(floorf(room * 0.5 - w * 0.5), top - minf(t[2] * 20.0, 6.0))
		top += 4 + 14 * lines.size()
		at.x = clampf(at.x, 4.0, maxf(4.0, phone_rect().position.x - w - 4.0) if at.y > phone_rect().position.y - 18.0 and not tall() else size.x)
		rbox(Rect2(at.floor(), Vector2(w, 2 + 14 * lines.size())), Color(GLASS, GLASS.a * a), 6)
		for j in lines.size():
			text(at + Vector2(7, 1 + j * 14), lines[j], Color(c.r, c.g, c.b, a))
	prompt_button = Rect2()
	if progress >= 0.0:
		var r := Rect2(size.x * 0.5 - 60, size.y * 0.86 if not tall() else _road_end() - 4.0, 120, 9)
		text_mid(Vector2(size.x * 0.5, r.position.y - 16), progress_text, TEXT, 16, true)
		box(r.grow(1), INK, TEXT)
		bar(r, progress, GREEN)
	elif prompt != "":
		var gap := 14.0 if prompt_icon != "" else 0.0
		var tap := Touch.on() and prompt.begins_with("[F]")
		var lines := _wrap(Touch.words(prompt), (size.x if not tall() else _prompt_end()) - 40.0 - gap)
		var w: float = lines.map(func(l): return width(l)).max() + 16 + gap
		var r := Rect2(maxf(4.0, floorf(minf(size.x * 0.5 - w * 0.5, phone_rect().position.x - w - 4.0))), floorf(size.y * 0.72), w, 3 + 14 * lines.size())
		if tall():
			r.position = Vector2(floorf(minf(size.x * 0.5 - w * 0.5, _prompt_end() - w)), _road_end() + 14.0 - r.size.y)
		if tap:
			prompt_button = r.grow(5)
			rbox(prompt_button, APP.darkened(0.2), 7, Color.WHITE)
		else:
			box(r, INK, GOLD)
		if prompt_icon != "":
			draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(11, 11)), Color("f6f0de"))
			if prompt_icon == "house":
				draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(11, 11)), MapView.OWN_HOME.darkened(0.2))
			Glyphs.put(self, prompt_icon, r.position + Vector2(5, 4))
		for i in lines.size():
			text(r.position + Vector2(8 + gap, 1 + i * 14), lines[i], Color.WHITE if tap else GOLD)

## A buff: the picture of what gave it, and a clock hand that goes round it once while it works.
func _buff(at: Vector2, id: String) -> void:
	rbox(Rect2(at, Vector2(26, 25)), GLASS, 5, PERK_COL[id].darkened(0.25))
	Glyphs.put(self, Glyphs.STALL[GS.bites[id][0]] if GS.bites.has(id) else {"full": "bowl", "awake": "cup"}[id], at + Vector2(4, 4), 2)
	_worn_off(at, 1.0 - clampf((GS.perks[id] - GS.minute) / (GS.bites[id][1] if GS.bites.has(id) else 300.0), 0.0, 1.0))

## Dizzy or sluggish, framed in red, until it has gone down.
func _queasy(at: Vector2, id: String) -> void:
	rbox(Rect2(at, Vector2(26, 25)), GLASS, 5, RED)
	Glyphs.put(self, {"full": "snail", "awake": "dizzy"}[id], at + Vector2(4, 4), 2)
	_worn_off(at, clampf((GS.minute - GS.sick_from[id]) / maxf(1.0, GS.sick_until(id) - GS.sick_from[id]), 0.0, 1.0))

## The same for what you got at the temple.
func _boon(at: Vector2) -> void:
	rbox(Rect2(at, Vector2(26, 25)), GLASS, 5, Blessing.COL)
	Glyphs.put(self, Blessing.ALL[GS.blessing].icon, at + Vector2(4, 4), 2)
	_worn_off(at, clampf((GS.minute - GS.prayed_at) / maxf(1.0, GS.DAWN - GS.prayed_at), 0.0, 1.0))

func _worn_off(at: Vector2, gone: float) -> void:
	var mid := at + Vector2(13, 12.5)
	for i in ceili(gone * 32.0): # the time that has gone is in the shade
		draw_primitive([mid, mid + _dial(i / 32.0), mid + _dial(minf((i + 1) / 32.0, gone))], [Color(0.02, 0.03, 0.06, 0.74)], [])

## From the middle of a buff to its edge, a part of the way round from twelve o'clock.
static func _dial(part: float) -> Vector2:
	var d := Vector2.UP.rotated(part * TAU)
	return d * minf(11.0 / maxf(absf(d.x), 0.001), 10.5 / maxf(absf(d.y), 0.001))

## How the passenger and the delicate loads are doing, stacked upwards from y. Returns where the stack ends.
func _minded(y: float) -> float:
	for p in GS.cargo.filter(func(q): return q.kind != "fare") + GS.cargo.filter(func(q): return q.kind == "fare"): # the passenger on top
		var k: Dictionary = GS.KINDS[p.kind]
		if p.kind != "fare" and not k.has("rule"):
			continue
		var rule: String = Fares.TEMPERS[p.temper].rule if p.kind == "fare" else k.rule
		var plot: bool = p.kind == "fare" and game.intrigue.on()
		if plot:
			rule = game.intrigue.goal()
		var r := Rect2(8, y - 13, 212 if not tall() else 126, 28) # upright: beside the phone, over the joystick
		rbox(r, GLASS)
		var guest: String = p.get("face", "") if p.kind == "fare" else ""
		var portrait := Faces.is_face(guest) and not tall() # upright there is only room for a small one
		var left := 25.0 if portrait else 0.0
		if portrait:
			Glyphs.put(self, Faces.big(guest, Faces.mood(p)), r.position + Vector2(5, 3))
		else:
			Glyphs.put(self, guest if guest != "" else "face" if p.kind == "fare" else ("fragile" if GS.breaks(p) else "star"), r.position + Vector2(5, 3))
		text(r.position + Vector2(maxf(18.0, left + 5.0), -1), fit(p.name, r.size.x - 28 - width(rule) - maxf(0.0, left - 13.0)), TEXT)
		text_right(Vector2(r.end.x - 5, r.position.y - 1), rule, DIM if not plot else (RED if rule.begins_with("too") else GOLD))
		var mood := LIME if p.cond > 0.7 else (GOLD if p.cond > 0.4 else RED)
		var long := r.size.x - (10.0 if p.kind != "fare" else 77.0)
		bar(Rect2(r.position + Vector2(5 + left, 17), Vector2(long - left, 5)), p.cond, mood)
		if plot: # losing them, or getting away
			Glyphs.put(self, "mark", r.position + Vector2(r.size.x - 68, 15))
			var far: float = game.intrigue.meter()
			bar(Rect2(r.position + Vector2(r.size.x - 56, 17), Vector2(51, 5)), far, LIME if game.intrigue.kind == "flee" else (RED if far > 0.4 else GOLD))
		elif p.kind == "fare": # the tip they are thinking of
			Glyphs.put(self, "coin", r.position + Vector2(r.size.x - 68, 15))
			bar(Rect2(r.position + Vector2(r.size.x - 56, 17), Vector2(51, 5)), p.fun, GOLD)
		y -= 30.0
	return y

## Where what is said on the bike was last drawn: tests look at this.
var said := Rect2()

## What is said on your own bike: a comic speech bubble over the passenger's panel, its tail on
## their face, in every view. Over the bike it would cover the road.
func _aside(y: float) -> void:
	said = Rect2()
	for s in game.trouble.shouts:
		if s[0] != game.player:
			continue
		var words: String = s[1]
		var who := str(GS.passenger().get("name", ""))
		if who != "": # the panel says who it is
			words = words.trim_prefix(who + ": ")
		var loud: bool = words.ends_with("!") and s[3] != Mates.KIND
		var lines := _wrap(words, 168.0 if not tall() else 102.0)
		var b := _bubble_size(lines, loud)
		var up := 0.0
		if tall() and prompt != "": # clear of the green button
			var foot := _road_end() + 14.0
			var top := foot - 13.0 - 14.0 * _wrap(Touch.words(prompt), _prompt_end() - 54.0).size()
			if y + 6 - b.y < foot:
				up = maxf(0.0, y + 6 - top)
		said = _speech(Rect2(Vector2(10, y + 6 - b.y - up), b), lines, loud, 36.0, Vector2(17, y + 17), s[2])

const PAD := Vector2(11, 6)
const PAD_LOUD := Vector2(11, 9)

func _bubble_size(lines: Array, loud: bool) -> Vector2:
	return Vector2(maxf(30.0, lines.map(func(l): return width(l)).max()), 14.0 * lines.size()) + (PAD_LOUD if loud else PAD) * 2.0

## A comic speech bubble. Its tail leaves the lower edge at `root_x` for `tip`. Returns where it was drawn.
func _speech(r: Rect2, lines: Array, loud: bool, root_x: float, tip: Vector2, age: float) -> Rect2:
	var pop := 1.0 - 0.25 * maxf(0.0, 1.0 - age * 9.0) # it pops up
	r = Rect2(tip + (r.position - tip) * pop, r.size * pop)
	root_x = tip.x + (root_x - tip.x) * pop
	var pad := PAD_LOUD if loud else PAD
	var shape := _bubble(r, loud)
	var root := Vector2(root_x, r.end.y - pad.y)
	var tail := PackedVector2Array([root + Vector2(-7, 0), root + Vector2(7, 0), tip])
	for o: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)]:
		draw_colored_polygon(Transform2D(0.0, o) * shape, INK_LINE)
		draw_colored_polygon(Transform2D(0.0, o) * tail, INK_LINE)
	draw_colored_polygon(shape, PAPER)
	draw_colored_polygon(tail, PAPER)
	if pop >= 0.99:
		for i in lines.size():
			text_mid(Vector2(r.get_center().x, r.position.y + pad.y - 1 + i * 14.0), lines[i], INK_LINE)
	return r

var _lost_icon := "face"

## Your passenger has left you, or something fragile broke: what and why, over the other messages. Returns the room it takes.
func _walked_out(top: float, room: float) -> float:
	var w := maxf(width(lost[0]), width(lost[1])) + 42.0
	var r := Rect2(floorf(room * 0.5 - w * 0.5), top, w, 35)
	var lit: bool = lost[2] < 1.8 and fmod(lost[2], 0.4) < 0.2 # flashes at first
	rbox(r, Color("2b1c17"), 6, Color.WHITE if lit else Color("e2572b"), 2)
	if Faces.is_face(_lost_icon):
		Glyphs.put(self, _lost_icon, r.position + Vector2(8, 7))
	else:
		Glyphs.put(self, _lost_icon, r.position + Vector2(8, 8), 2)
	text(r.position + Vector2(34, 3), lost[0], Color.WHITE)
	text(r.position + Vector2(34, 17), lost[1], Color("ffb08f"))
	return r.size.y + 5.0

const PAPER := Color("fffdf6")
const INK_LINE := Color("15161c")
const ZIG := 4.0                 ## how far the teeth of a shout stick out

## A bubble's outline: an egg-shaped box for talking, a box with an even zigzag edge for shouting.
func _bubble(r: Rect2, loud: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	if loud:
		var q := r.grow(-ZIG)
		for side: Array in [[q.position, Vector2(q.end.x, q.position.y), Vector2.UP], [Vector2(q.end.x, q.position.y), q.end, Vector2.RIGHT],
				[q.end, Vector2(q.position.x, q.end.y), Vector2.DOWN], [Vector2(q.position.x, q.end.y), q.position, Vector2.LEFT]]:
			var teeth := maxi(2, roundi(side[0].distance_to(side[1]) / 9.0))
			for i in teeth:
				out.append(side[0].lerp(side[1], float(i) / teeth))
				out.append(side[0].lerp(side[1], (i + 0.5) / teeth) + side[2] * ZIG)
		return out
	var c := r.get_center()
	var n := 40
	for i in n:
		var u := Vector2.from_angle(TAU * i / n)
		var p := Vector2(signf(u.x) * pow(absf(u.x), 0.45), signf(u.y) * pow(absf(u.y), 0.45)) * r.size * 0.5
		out.append((c + p).round())
	return out

var warned := []                 ## where the red arrows are, as last drawn

## A red arrow over whatever is about to come down on you, and over the first of the racers until they are
## past: while they are out of sight it is beside you and points to them.
func _tempers() -> void:
	warned.clear()
	var t: float = Time.get_ticks_msec() / 1000.0
	for q in game.havoc.threats():
		var on: Vector2 = game.on_screen(q[0], q[1])
		if on.is_finite():
			_warn((on * size + Vector2(0, absf(sin(t * 9.0)) * -5.0)).floor(), Vector2.DOWN, 1.25)
	var racer: Mates.Racer = game.mates.charging() # one arrow for the whole pack
	if racer == null:
		return
	var at: Vector2 = game.on_screen(racer.spot(), 2.1 + racer.lift)
	if at.is_finite():
		_warn((at * size + Vector2(0, absf(sin(t * 6.0)) * -4.0)).floor(), Vector2.DOWN, 1.0)
		return
	var me: Vector2 = game.on_screen(game.player.pos, 1.0)
	if not me.is_finite():
		me = Vector2(0.5, 0.6)
	var away: Vector2 = racer.spot() - game.player.pos
	var b: Basis = game.cam.global_transform.basis
	var ahead := Vector2(b.x.z, -b.x.x) # flat on the ground, up the screen
	var d := Vector2(away.dot(Vector2(b.x.x, b.x.z)), -away.dot(ahead)).normalized()
	_warn((me * size + d * (62.0 + 3.0 * sin(t * 8.0))).floor(), d, 1.0)

## The arrow, with its point at `at`.
func _warn(at: Vector2, d: Vector2, big: float) -> void:
	warned.append([at, d])
	var s := d.orthogonal()
	for q in [[3.5, INK_LINE], [2.0, Color.WHITE], [0.0, Color("ff2020")]]:
		var g: float = q[0]
		var on := func(x: float, y: float) -> Vector2: return at + (s * x - d * y) * big
		draw_colored_polygon(PackedVector2Array([on.call(0, -g * 1.3), on.call(9 + g * 1.6, 10 + g * 0.7), on.call(-9 - g * 1.6, 10 + g * 0.7)]), q[1])
		draw_colored_polygon(PackedVector2Array([on.call(4 + g, 8), on.call(4 + g, 20 + g), on.call(-4 - g, 20 + g), on.call(-4 - g, 8)]), q[1])

## The station and tune, for a few seconds after either changes.
func _radio_chip() -> void:
	if _radio_t <= 0.0:
		return
	var set_: Radio = Sfx.radio
	var name_ := set_.station_name() if set_.station >= 0 else "Radio off"
	var line: String = set_.tune if set_.tune != "" else ("tuning in..." if set_.station >= 0 else "R: turn it on")
	var w := maxf(width(name_), width(line)) + 34
	var at := Vector2(phone_rect().position.x - w - (64 if Touch.on() else 6), size.y - 40)
	if tall(): # the foot of the screen is full
		w = minf(w, size.x - 64.0)
		at = Vector2(8, _down)
		_down += 36.0
		line = fit(line, w - 32)
	rbox(Rect2(at, Vector2(w, 32)), GLASS, 7)
	Glyphs.put(self, "radio", at + Vector2(5, 7), 2)
	text(at + Vector2(28, 1), name_, GOLD if set_.station >= 0 else DIM)
	text(at + Vector2(28, 14), line, TEXT)

## Money first, in figures that can be read at a glance; then the day and your rating.
func _purse_pill() -> void:
	rbox(Rect2(8, 8, 190, 44), GLASS, 9)
	Glyphs.put(self, "coin", Vector2(15, 12), 2)
	text(Vector2(39, 8), GS.cash(GS.money), GOLD, 32)
	if _change_t > 0.0 and _change != 0:
		text_right(Vector2(191, 14), ("+" if _change > 0 else "") + GS.cash(_change), LIME if _change > 0 else RED)
	text(Vector2(15, 34), "Day %d" % GS.day, TEXT)
	if GS.night:
		text(Vector2(68, 34), "night +%d%%" % roundi((GS.NIGHT_PAY - 1.0) * 100.0), Color("b9a4ff"))
	if not GS.events.is_empty():
		Glyphs.put(self, Calendar.EVENTS[GS.events[0]].icon, Vector2(145, 37))
	Glyphs.put(self, "star", Vector2(158, 37))
	text_right(Vector2(191, 34), "%.1f" % GS.rating, LIME if GS.rating >= 4.0 else RED)

## Whether there is no route, so no next turn to show.
func _idle() -> bool:
	return game.turn_hint.is_empty() and GS.route.is_empty()

## The phone on the handlebar: clock and weather, the next turn, the map, the stops, the load.
func _phone() -> void:
	var ph := phone_rect()
	_draw_tab()
	_draw_bell()
	_draw_way()
	var skin := _case()
	phone(ph, skin)
	var x := ph.position.x + 6
	var y := ph.position.y
	var w := ph.size.x - 12
	var top := Rect2(x, y + 3, w, 30)
	var list := Rect2(x, y + 170, w, ph.size.y - 176)
	draw_rect(list, skin.sheet)
	wallpaper(ph, top, list, skin)
	if skin.ink.get_luminance() > 0.5: # stands out from the picture behind it
		text(Vector2(x + 6, y + 6), GS.clock_text(GS.minute), Color(0, 0, 0, 0.55), 32)
	text(Vector2(x + 4, y + 4), GS.clock_text(GS.minute), skin.ink, 32)
	Glyphs.put(self, Glyphs.sky(GS.weather.kind(GS.minute), GS.minute), Vector2(x + 72, y + 4), 2)
	_next_turn(x, y + 33, w)
	# stops and load
	if game.fares.request != null:
		_ride_request(Rect2(x, y + 170, w, 88))
		return
	var sos: Dictionary = game.mates.status()
	if not sos.is_empty():
		_rescue(Rect2(x, y + 170, w, 88), sos)
		return
	_stops(x, y + 172, w)
	y = ph.position.y + 243
	draw_rect(Rect2(x + 4, y - 2, w - 8, 1), LINE)
	var kg := "%d/%d  %d kg" % [GS.used(), GS.capacity(), roundi(GS.load_kg())]
	icon_pkg(Vector2(x + 5, y + 3), Color("c9a06b"))
	text(Vector2(x + 19, y), kg, _load_col())
	bar(Rect2(x + w - 34, y + 5, 30, 5), float(GS.used()) / GS.capacity(), skin.app.lightened(0.15), LINE)

func _load_col() -> Color:
	var tippy := maxf(GS.top_heavy(), GS.bulk()) # orange: careful in the bends, red: about to go over
	return RED if game.player.sway > 0.2 else Color("ffb04a") if tippy > 0.15 else ON_SHEET

func _next_turn(x: float, y: float, w: float) -> void:
	if not _idle():
		var skin := _case()
		rbox(Rect2(x, y, w, 31), skin.app, 5, Color.TRANSPARENT, 1, 1)
		draw_rect(Rect2(x + 4, y, w - 8, 1), skin.app.lightened(0.35))
		draw_rect(Rect2(x, y + 29, w, 2), skin.app.darkened(0.3))
		rbox(Rect2(x + 3, y + 4, 22, 22), skin.app.darkened(0.3), 4)
	var hint: Dictionary = game.turn_hint
	if hint.is_empty():
		if not GS.route.is_empty(): # between two routes
			text(Vector2(x + 7, y + 8), "Finding the way...", Color.WHITE)
	else:
		_arrow(Vector2(x + 14, y + 16), hint.angle)
		text(Vector2(x + 28, y + 1), hint.dist, Color.WHITE)
		text(Vector2(x + 28, y + 14), fit(hint.text, w - 32), Color("d4f5e0"))

func _stops(x: float, y: float, w: float, most := 3) -> void:
	for i in mini(GS.route.size(), most):
		if i == most - 1 and GS.route.size() > most:
			text(Vector2(x + 5, y), "+%d more stops" % (GS.route.size() - i), ON_SHEET_DIM)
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
			text_right(Vector2(x + w - 3, y), due, RED if left < 15 else (GOLD if left < 40 else LIME))
			if i == 0:
				text(Vector2(x + 20, y + 13), fit(p.name, w - 24), ON_SHEET_DIM)
		else:
			var p := GS.poi(s.poi)
			place_badge(Vector2(x + 10, y + 7), p.kind, MapView.poi_col(p), p.get("face", ""))
			if s == Errand.STOP: # how long they will wait
				var left: float = game.errand.job.until - GS.minute if game.errand.job != null else 0.0
				var due := "%d min" % ceili(left)
				text(Vector2(x + 20, y), fit(game.errand.job.name if game.errand.job != null else "", w - 26 - width(due)), col)
				text_right(Vector2(x + w - 3, y), due, RED if left < 15.0 else (GOLD if left < 40.0 else LIME))
			else:
				text(Vector2(x + 20, y), fit(p.name, w - 24), col)
			if game.errand.booked and i == 0:
				text(Vector2(x + 20, y + 13), fit(game.errand.note(s), w - 24), ON_SHEET_DIM)
		y += 29 if i == 0 else 15
	if GS.route.is_empty():
		text(Vector2(x + 5, y), "No deliveries yet", ON_SHEET)
		text(Vector2(x + 5, y + 14), "Tab: plan a route", ON_SHEET_DIM)

## A click on the phone's map: on a face for their job, on a parcel's number or a
## shop to go there next, anywhere else to put a flag down and head for it.
func tap_map(p: Vector2) -> bool:
	if not raised() or not _mini.visible or not Rect2(_mini.position, _mini.size).has_point(p):
		return false
	var who := face_at(p)
	var stops: Array = GS.route.filter(func(s): return s.has("pkg") or s == GS.MARK) + GS.city.pois.map(func(q): return {"poi": q.id})
	var best := {}
	var least := 8.0
	for s in stops:
		var on: Vector2 = _mini.spot(GS.stop_pos(s))
		if s == GS.MARK: # drawn at the edge when it lies further out
			on = on.clamp(Vector2(4, 10), _mini.size - Vector2(8, 2))
		var d := (_mini.position + on).distance_to(p)
		if d < least:
			least = d
			best = s
	if stuck_at(p) and (_mini.position + _mini.spot(game.errand.job.spot.stop)).distance_to(p) <= least and (who == null or game.errand.booked):
		game.errand.ask()
		return true
	if who != null and (_mini.position + _mini.spot(who.spot.stop)).distance_to(p) <= least: # whichever is nearer
		game.fares.ask(who)
		return true
	if best == GS.MARK:
		GS.clear_mark()
	elif not best.is_empty():
		GS.go_next(best)
	else:
		GS.set_mark(game.player.pos + (p - _mini.position - (_mini.size * 0.5).floor()) / _mini.k)
	Sfx.play("click")
	return true

## The wheel over the phone's map: `closer` than now or further out. False when it is elsewhere.
func zoom_map(p: Vector2, closer: bool) -> bool:
	if not raised() or not _mini.visible or not Rect2(_mini.position, _mini.size).has_point(p):
		return false
	_mini.zoom = clampf(_mini.zoom * (1.2 if closer else 1.0 / 1.2), Minimap.FAR, Minimap.NEAR)
	return true

## The person whose face on the phone's map is at `p`, or null.
func face_at(p: Vector2) -> Fares.Waiting:
	if not raised() or not _mini.visible or not Rect2(_mini.position, _mini.size).has_point(p):
		return null
	var best: Fares.Waiting = null
	var least := 9.0
	for w in game.fares.on_offer():
		var d := (_mini.position + _mini.spot(w.spot.stop)).distance_to(p)
		if d < least:
			least = d
			best = w
	return best

## Whether whoever is stuck at the roadside is at `p` on the phone's map.
func stuck_at(p: Vector2) -> bool:
	if not raised() or not _mini.visible or not game.errand.on_offer() or not Rect2(_mini.position, _mini.size).has_point(p):
		return false
	return (_mini.position + _mini.spot(game.errand.job.spot.stop)).distance_to(p) < 9.0

var take_button := Rect2()
var skip_button := Rect2()

## Someone near by wants a ride: who, how far off, where to, for how much, and seconds to answer.
func _ride_request(r: Rect2) -> void:
	var w: Fares.Waiting = game.fares.request
	rbox(r, Color("172a3d"), 4, Color("2b8fd0"), 2)
	Glyphs.put(self, Faces.big(w.face), r.position + Vector2(5, 5))
	text(r.position + Vector2(28, 2), fit(w.name, 60), ON_SHEET)
	text_right(Vector2(r.end.x - 6, r.position.y + 2), "%d m" % (roundi(w.spot.stop.distance_to(game.player.pos) / 10.0) * 10), Color("7cc8f5"))
	text(r.position + Vector2(28, 15), "(%s)" % Fares.TEMPERS[w.temper].tag, ON_SHEET_DIM)
	if w.trip != "":
		Glyphs.put(self, Fares.TRIPS[w.trip].icon, Vector2(r.end.x - 16, r.position.y + 18))
	text(r.position + Vector2(6, 30), fit("to " + game.fares.dest(w), r.size.x - 12), ON_SHEET)
	text(r.position + Vector2(6, 44), "%.1f km" % (w.metres / 1000.0), ON_SHEET_DIM)
	text_right(Vector2(r.end.x - 6, r.position.y + 44), GS.cash(w.fee), LIME)
	bar(Rect2(r.position + Vector2(6, 59), Vector2(r.size.x - 12, 4)), game.fares.ringing / Fares.CALL_TIME, Color("2b8fd0"), Color("2c4256"))
	take_button = Rect2(r.position + Vector2(5, 66), Vector2(74, 18))
	skip_button = Rect2(r.position + Vector2(83, 66), Vector2(r.size.x - 88, 18))
	rbox(take_button, Color("14915a"), 5)
	text_mid(take_button.position + Vector2(37, 2), "[G] Take", Color.WHITE)
	rbox(skip_button, Color("7b8794"), 5)
	text_mid(skip_button.position + Vector2(skip_button.size.x * 0.5, 2), "[X] No", Color.WHITE)

## You are stuck: whether a friend is coming, who, and how far off.
func _rescue(r: Rect2, sos: Dictionary) -> void:
	var col := Color("e2572b") if sos.bad else Color("14915a")
	rbox(r, Color("2b1c17") if sos.bad else Color("12301f"), 4, col, 2)
	Glyphs.put(self, sos.icon, r.position + Vector2(6, 5), 2)
	text(r.position + Vector2(28, 5), fit(sos.title, r.size.x - 34), Color("ffb08f") if sos.bad else Color("9df0bd"))
	var y := r.position.y + 27
	for l in _wrap(sos.text, r.size.x - 14):
		text(Vector2(r.position.x + 7, y), l, ON_SHEET)
		y += 14
	if sos.bar >= 0.0:
		bar(Rect2(r.position + Vector2(6, 79), Vector2(r.size.x - 12, 4)), sos.bar, col, Color("3a4048"))

## A name over somebody's head.
func _name_tag(p: Vector2, s: String, col: Color, up := 3.0) -> void:
	var at: Vector2 = game.on_screen(p, up)
	if not at.is_finite():
		return
	at = (at * size).floor()
	at.y = maxf(at.y, 76.0) # below the money
	var w := width(s) + 10
	at.x = clampf(at.x, w * 0.5 + 2, size.x - w * 0.5 - 2)
	rbox(Rect2(at + Vector2(-w * 0.5, -17), Vector2(w, 16)), col, 5, INK)
	text_mid(at - Vector2(0, 17), s, Color.WHITE)

## Under the money: how far the nearest bed is, once there is only just enough stamina left to get there.
func _bed_chip() -> void:
	if not GS.should_sleep():
		return
	var far := GS.energy < GS.bed_need()
	var s := "Nearest bed  %.1f km" % (GS.bed_dist / 1000.0)
	var r := Rect2(8, _next_chip(), width(s) + 30, 18)
	var lit := fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.5
	rbox(r, Color("8a2a1c") if far else Color("8a5a12"), 6, GOLD if lit else Color.TRANSPARENT)
	Glyphs.put(self, "house", r.position + Vector2(7, 4))
	text(r.position + Vector2(21, 2), s, Color.WHITE)

## How much water the engine has taken in, while there is any: once it is full the bike suffers.
func _water_chip() -> void:
	var full: float = game.player.soaked
	if full <= 0.0:
		return
	_meter("drip", full, Color("1d3f66"), Color("6fc3f0"))

## How far down the left side the next notice goes.
func _next_chip() -> float:
	var y := _down if tall() else _left
	_down += 22.0
	_left += 22.0
	return y

func _meter(icon: String, full: float, back: Color, col: Color) -> void:
	var r := Rect2(8, _next_chip(), 86, 18)
	var lit := full >= 1.0 and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4
	rbox(r, Color("7a241a") if full >= 1.0 else back, 6, GOLD if lit else Color.TRANSPARENT)
	Glyphs.put(self, icon, r.position + Vector2(7, 4))
	draw_rect(Rect2(r.position + Vector2(21, 6), Vector2(58, 6)), INK)
	draw_rect(Rect2(r.position + Vector2(21, 6), Vector2(roundf(58.0 * full), 6)), Color("ff6a4d") if full >= 1.0 else col)

## With a load that can take the bike over: how near it is to that in this bend. Past the mark it is going over.
func _tip_chip() -> void:
	var full: float = game.player.tipping
	if full < 0.0:
		return
	var limit := PlayerBike.TIPS_FROM
	var r := Rect2(8, _next_chip(), 86, 18)
	var over := full > limit + 0.001
	rbox(r, Color("7a241a") if over else Color("2c3a30"), 6, GOLD if over and fmod(Time.get_ticks_msec() / 1000.0, 0.24) < 0.14 else Color.TRANSPARENT)
	Glyphs.put(self, "lean", r.position + Vector2(7, 4))
	var b := Rect2(r.position + Vector2(21, 6), Vector2(58, 6))
	draw_rect(b, INK)
	draw_rect(Rect2(b.position, Vector2(roundf(58.0 * minf(full, 1.0)), 6)), Color("ff6a4d") if over else Color("ffd35c") if full > limit * 0.75 else Color("8fd06a"))
	draw_rect(Rect2(b.position + Vector2(roundf(58.0 * limit), -2), Vector2(1, 10)), Color.WHITE)

## The same for the heat, blue while you cool down, for the bad air and for wet clothes.
func _weather_chips() -> void:
	var x := GS.exposure
	if x.heat > 0.0:
		var cooling := x.shaded or GS.weather.heat(GS.minute) <= 0.0
		_meter("therm", x.heat, Color("1d3f66") if cooling else Color("6b3a12"), Color("6fc3f0") if cooling else Color("ffb03a"))
	if x.smog > 0.0:
		_meter("dust", x.smog, Color("4a4436"), Color("cdb98a"))
	if x.soak > 0.0:
		_meter("soak", x.soak, Color("17505a"), Color("7fe0e6"))

## Speed, fuel and how the bike is holding up, on a small digital display.
func _dash() -> void:
	var r := Rect2(204, 7, 122, 46) if Touch.on() else Rect2(8, size.y - 54, 122, 46) # the joystick is there
	if tall():
		r.position = Vector2(8, 56) # under the money
	rbox(r, Color("b9c7a0"), 4, Color("23262e"), 2)
	var dark := Color("1d2618")
	text(r.position + Vector2(8, 0), "%d" % roundi(game.player.vel.length() * 3.6), dark, 32)
	text(r.position + Vector2(8, 27), "km/h", dark)
	var y := r.position.y + 2
	for g in [["volt_bar" if GS.electric() else "fuel_bar", GS.fuel, 0.2], ["bike_bar", GS.condition, 0.4], ["stamina_bar", maxf(0.0, GS.energy), 0.2]]:
		var low: bool = g[1] < g[2]
		var ink := Color("a3231a") if low else dark
		var dim: bool = low and g[0] != "bike_bar" and fmod(Time.get_ticks_msec() / 1000.0, 0.7) > 0.4 # fuel and stamina flash
		draw_texture(Glyphs.shape(g[0]), Vector2(r.position.x + 53, y + 3), Color(ink, 0.12) if dim else ink)
		for i in 10:
			draw_rect(Rect2(r.position.x + 65 + i * 5, y + 4, 4, 7), ink if i < ceili(g[1] * 10.0 - 0.01) else Color(dark, 0.14))
		if g[0] == "stamina_bar": # a mark at what it takes to get to a bed
			var at := r.position.x + 65 + clampf(GS.bed_need(), 0.0, 1.0) * 49.0
			draw_rect(Rect2(floorf(at), y + 2, 2, 11), Color("c8281e"))
		y += 13

var heard: Array = []            ## the bubbles over other people, as last drawn

## What people shout, and what the sellers around you have.
func _street_talk() -> void:
	for v in _vendors():
		var at: Vector2 = game.on_screen(v[0], 2.75)
		if at.is_finite():
			at = (at * size).floor() - Vector2(4, 9)
			Glyphs.bare(self, Glyphs.STALL[v[1]], at)
	for call in game.fares.on_offer().map(func(w): return [w.spot.door, w.face]):
		if call[0].distance_to(game.player.pos) < 75.0:
			var at: Vector2 = game.on_screen(call[0], 2.6)
			if at.is_finite():
				at = (at * size).floor() - Vector2(0, 8)
				Glyphs.bare(self, call[1], at - Vector2(4, 4))
	if game.errand.on_offer() and game.errand.job.pos.distance_to(game.player.pos) < 75.0:
		var at: Vector2 = game.on_screen(game.errand.job.pos, 2.6)
		if at.is_finite():
			Glyphs.bare(self, game.errand.icon(), (at * size).floor() - Vector2(4, 12))
	for friend: Trouble.Hunter in game.mates.coming():
		_name_tag(friend.pos, "%s, riders' club" % (game.mates.saviour_name if friend == game.mates.saviour else game.mates.giver_name), Color("14915a"), 2.9)
	_tempers()
	heard.clear()
	var drawn := []
	for s in game.trouble.shouts:
		if s[0] == game.player: # see _aside
			continue
		var at: Vector2 = game.on_screen(s[0].pos, 2.3)
		if not at.is_finite():
			continue
		at = (at * size).floor() - Vector2(0, 34 if s[0] is Trouble.Hunter and s[0] in game.trouble.cops else 16) # over an officer's sign
		var loud: bool = s[3] != Mates.KIND # the riders' club does not snap at you
		var lines := _wrap(s[1], 168.0)
		var b := _bubble_size(lines, loud)
		at.x = clampf(at.x, 14.0, size.x - 14.0)
		var r := Rect2(Vector2(at.x - b.x * 0.5, at.y - b.y - 5.0), b)
		for q in heard: # two at once: one above the other
			if r.grow(3).intersects(q):
				r.position.y = q.position.y - b.y - 5.0
		var edge := size.x - 4.0
		if tall():
			edge -= 44.0 if Touch.on() else 0.0 # clear of the buttons
		elif r.end.y > phone_rect().position.y - 16.0: # and of the phone
			edge = phone_rect().position.x - 4.0
		r.position.x = clampf(r.position.x, 4.0, maxf(4.0, edge - b.x))
		r.position.y = maxf(r.position.y, 104.0 if tall() and Touch.on() else 56.0) # below the money
		r.position = r.position.floor()
		at.y = maxf(at.y, r.end.y + 5.0)
		heard.append(r)
		drawn.append([r, lines, loud, clampf(at.x, r.position.x + 16.0, r.end.x - 16.0), at, s[2]])
	drawn.reverse() # the upper ones first, so that their tails pass behind the lower
	for q in drawn:
		_speech(q[0], q[1], q[2], q[3], q[4], q[5])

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
				if s[0].distance_to(me) < VENDORS_SEEN and not city.shut.has(s[0]) and (game.iso or city.solid.ray(me, s[0], 2.6) > 0.96):
					_seen.append([s[0], s[2]])
		for s in city.park_stalls:
			if s[0].distance_to(me) < VENDORS_SEEN and not city.shut.has(s[0]):
				_seen.append([s[0], s[2]])
		_seen.sort_custom(func(a, b): return a[0].distance_squared_to(me) > b[0].distance_squared_to(me)) # nearest on top
		_seen = _seen.slice(maxi(0, _seen.size() - 12))
	return _seen

## Top right, above the phone: what you are doing wrong, while you are doing it.
func _police_chip() -> void:
	var t: Trouble = game.trouble
	if t.warning != "":
		var s: String = Trouble.WARN[t.warning]
		var w := width(s) + 12
		var y := 46.0 if Touch.on() else 8.0 # under the buttons
		var x := size.x - w - 8
		if tall():
			x = 8.0
			y = _down
			_down += 20.0
		rbox(Rect2(x, y, w, 16), Color("8a4a12"), 6)
		text(Vector2(x + 6, y + 1), s, GOLD)

func _arrow(c: Vector2, a: float) -> void:
	if a > 9.0: # arrival dot
		draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), GOLD)
		return
	var f := Vector2.UP.rotated(clampf(a, -2.4, 2.4))
	var s := Vector2(-f.y, f.x)
	draw_line(c + Vector2(0, 9), c, TEXT, 3.0)
	draw_line(c, c + f * 6, TEXT, 3.0)
	draw_colored_polygon(PackedVector2Array([c + f * 11, c + f * 4 + s * 5, c + f * 4 - s * 5]), TEXT)
