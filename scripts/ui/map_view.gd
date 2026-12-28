class_name MapView
## Draws the city map into any PixelUI screen.

const ROAD := [Color("4b5163"), Color("6d748a"), Color("969db3")]
const POI_COL := {"warehouse": Color("5fb4e8"), "garage": Color("f08a3c"), "fuel": Color("e85d5d"), "fare": Color("56c8ff"), "mark": Color("e8463a"), "home": Color("7a7f92"), "office": Color("3a8fe0"), "gym": Color("9a6fe0"), "gear": Color("e86fa8"), "bank": Color("2fa89c")}
const OWN_HOME := Color("35c96f")   ## the ones that are yours; the others are grey

## Offices only matter on the Company tab, except the one you work from.
static func listed(p: Dictionary) -> bool:
	return p.kind != "office" or p.id == GS.company.hq

static func poi_col(p: Dictionary) -> Color:
	if p.kind == "office":
		return GS.company.color
	if p.kind == "warehouse" and not GS.depot_open(p.id):
		return PixelUI.CLOSED
	return OWN_HOME if p.kind == "home" and GS.mine(p.id) else POI_COL[p.kind]

const DECK := Color("f2ead2")        ## flyovers
const WATER := Color("3f8fe0")
const WORLD := CityData.WORLD

var rect := Rect2()
var scale := 1.0
var origin := Vector2.ZERO
var zoom := 1.0
var max_zoom := 5.0
var roam := false                    ## lets the edge of the city come to the middle
var focus := WORLD.get_center()      ## world spot in the middle of the map

func layout(r: Rect2) -> void:
	rect = r
	scale = minf(r.size.x / WORLD.size.x, r.size.y / WORLD.size.y) * zoom
	# never pan past the edge of the city
	var half := r.size * 0.5 / scale
	for k in 2:
		var lo := WORLD.position[k] + half[k]
		var hi := WORLD.end[k] - half[k]
		if roam:
			lo = WORLD.position[k]
			hi = WORLD.end[k]
		focus[k] = clampf(focus[k], lo, hi) if lo < hi else WORLD.get_center()[k]
	origin = r.get_center() - focus * scale

## Frames a set of places.
func fit(pts: Array) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	box = box.grow(45.0)
	var whole := minf(rect.size.x / WORLD.size.x, rect.size.y / WORLD.size.y)
	zoom = clampf(minf(rect.size.x / box.size.x, rect.size.y / box.size.y) / whole, 1.0, 3.0)
	focus = box.get_center()
	layout(rect)

## Zooms while keeping the spot under the pointer in place.
func zoom_at(p: Vector2, factor: float) -> void:
	var spot := to_world(p)
	zoom = clampf(zoom * factor, 1.0, max_zoom)
	layout(rect)
	focus += spot - to_world(p)
	layout(rect)

func shows(p: Vector2) -> bool:
	return rect.grow(-4).has_point(to_map(p))

## A line in world space, cut off at the edge of the map.
func seg(ui: PixelUI, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var p := to_map(a)
	var d := to_map(b) - p
	var t0 := 0.0
	var t1 := 1.0
	for k in 2:
		if absf(d[k]) < 0.001:
			if p[k] < rect.position[k] or p[k] > rect.end[k]:
				return
			continue
		var u := (rect.position[k] - p[k]) / d[k]
		var v := (rect.end[k] - p[k]) / d[k]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
	if t0 < t1:
		ui.draw_line(p + d * t0, p + d * t1, col, w)

func _area(ui: PixelUI, pts: PackedVector2Array, col: Color) -> void:
	var shape := PackedVector2Array()
	for p in pts:
		shape.append(to_map(p))
	var frame := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	for part in Geometry2D.intersect_polygons(shape, frame):
		if not Geometry2D.triangulate_polygon(part).is_empty(): # slivers at the edge of the map
			ui.draw_colored_polygon(part, col)

func to_map(p: Vector2) -> Vector2:
	return origin + p * scale

## The spot under a point on the screen.
func to_world(p: Vector2) -> Vector2:
	return (p - origin) / scale

## A direction on the screen as one on the ground.
func along(d: Vector2) -> Vector2:
	return d

static var _river := PackedVector2Array()
## All the water east and north of the city; the land across it is drawn on top.
static func river() -> PackedVector2Array:
	if _river.is_empty():
		_river = CityBuilder.points(CityData.RIVER)
		_river.append_array([Vector2(-760, -1400), Vector2(1400, -1400), Vector2(1400, 1400)])
		for line in [CityData.shoreline(CityData.NEAR_SOUTH), CityBuilder.points(CityData.BANK)]:
			for i in range(line.size() - 1, -1, -1):
				_river.append(Vector2(maxf(line[i].x, 278.0), line[i].y))
	return _river

## The land beyond the river, and the airport on it.
func country(ui: PixelUI, col: Color) -> void:
	_area(ui, Sandbank.shape(), Color("2f4a2a"))
	for land in CityData.far_lands().slice(0, 2):
		_area(ui, land, col)
	for r: Rect2 in [Airport.RUNWAY, Airport.APRON, Rect2(558, -512, 164, 22)]:
		_area(ui, PackedVector2Array([Airport.at(r.position), Airport.at(Vector2(r.end.x, r.position.y)), Airport.at(r.end), Airport.at(Vector2(r.position.x, r.end.y))]), Color("4b4f5a") if r != Airport.APRON else Color("3a3f48"))
	for x: Outskirts.Exit in GS.city.exits if GS.city != null else []: # closed roads: a red bar across a stub
		seg(ui, x.from, x.at + x.dir * 22.0, ROAD[1 if x.half < 6.0 else 2], 2.0)
		var y := x.dir.orthogonal() * 9.0
		seg(ui, x.at - y, x.at + y, Color("e8463a"), 2.0)

static func jam_color(c: float) -> Color:
	if c < 0.35:
		return Color("5fae6e")
	if c < 0.55:
		return Color("d8b24a")
	return Color("d85545")

const GREEN := ["park", "flower_garden", "garden", "square", "plaza", "chua", "bach_thao", "temple_of_literature", "dong_da_mound", "two_sisters", "quan_thanh"]

func base(ui: PixelUI) -> void:
	ui.draw_rect(rect, Color("1a1d26"))
	for l in CityData.LAKES:
		_area(ui, CityData.lake_shape(l, 0.0, 24), Color("2f5f73"))
	for b in CityData.BUILDINGS:
		if b.kind in GREEN:
			var q := Landmarks.plot(b)
			var x: Vector2 = q[1] * q[2].x
			var y: Vector2 = q[1].orthogonal() * q[2].y
			_area(ui, PackedVector2Array([q[0] - x - y, q[0] + x - y, q[0] + x + y, q[0] - x + y]), Color("4a443c") if b.kind in ["square", "plaza"] else Color("2c4a30"))
	for l in CityData.LANDS:
		if Lands.KINDS.has(l[0]):
			_area(ui, Lands.shape(l), Lands.KINDS[l[0]].color.darkened(0.62))
	_area(ui, river(), Color("5a4238"))
	country(ui, Color("222c22"))
	var g := GS.graph
	var live := GS.live_traffic()
	for e in g.streets: # walking streets
		if e.shut and not e.closed:
			seg(ui, e.pa, e.pb, Color("ff9ec4"), 5.0)
	for t in 3:
		for e in g.streets:
			if e.type != t:
				continue
			var col: Color = ROAD[t]
			if t > 0:
				col = col.lerp(jam_color(g.congestion(e, GS.minute, live)), 0.75 if live else 0.35)
			if e.closed: # a dead grey, with a red bar at both ends
				seg(ui, e.pa, e.pb, Color("4a4e58"), 3.0)
				for s: float in [10.0, e.length - 10.0]:
					seg(ui, e.at(s, -e.half - 3.0), e.at(s, e.half + 3.0), Color("ff4a3c"), 2.0)
				continue
			if g.flooded(e, GS.minute) > 0.04:
				seg(ui, e.pa, e.pb, WATER, [2.0, 3.0, 4.0][t])
				continue
			seg(ui, e.pa, e.pb, col, [1.0, 2.0, 3.0][t])
	for e in g.decks:
		var parts := 8 if e.bow != 0.0 else 1
		for pass_ in 2:
			for i in parts:
				seg(ui, e.at(e.length * i / parts), e.at(e.length * (i + 1) / parts), [PixelUI.INK, DECK][pass_], [4.0, 2.0][pass_])
	for way: PackedVector2Array in [Train.LINE, Train.branch()]: # the railway, drawn as black and white dashes
		for i in way.size() - 1:
			var a := way[i]
			var b := way[i + 1]
			seg(ui, a, b, PixelUI.INK, 3.0)
			var n := maxi(1, int(a.distance_to(b) / 24.0))
			for j in n:
				seg(ui, a.lerp(b, (j + 0.25) / n), a.lerp(b, (j + 0.75) / n), Color("e8e4da"), 1.0)
	if GS.knows_police():
		for n in g.manned:
			if not shows(g.nodes[n]):
				continue
			ui.police_sign(to_map(g.nodes[n]))

## People who want a ride, as far as word of them reaches.
func calls(ui: PixelUI, game: Node) -> void:
	for w in game.fares.on_offer():
		if shows(w.spot.stop):
			_pin(ui, w.spot.stop, "face")
			if w.trip != "":
				Glyphs.put(ui, Fares.TRIPS[w.trip].icon, to_map(w.spot.stop).floor() + Vector2(3, -11))

## What the paper has on offer, and where the crowd is.
func news(ui: PixelUI) -> void:
	for o in GS.news.offers:
		if shows(o.at):
			var c := to_map(o.at).floor()
			if o.what == "food":
				Glyphs.bare(ui, o.icon, c - Vector2(4, 4))
			Glyphs.put(ui, "sale", c + Vector2(3, -11))
	var g := GS.news.gather
	if not g.is_empty() and GS.minute < g.to and shows(g.at):
		Glyphs.bare(ui, g.icon, to_map(g.at).floor() - Vector2(4, 4), Color("ff9ec4"))

func _pin(ui: PixelUI, p: Vector2, icon: String) -> void:
	Glyphs.bare(ui, icon, to_map(p).floor() - Vector2(4, 4))

func path(ui: PixelUI, pts: PackedVector2Array, col: Color, w := 2.0) -> void:
	for i in pts.size() - 1:
		seg(ui, pts[i], pts[i + 1], col, w)

func poi(ui: PixelUI, p: Dictionary, bright := false, start := false) -> void:
	var c := to_map(p.stop).floor()
	var col := poi_col(p)
	if bright:
		ui.draw_rect(Rect2(c - Vector2(8, 8), Vector2(16, 16)), Color.WHITE)
	ui.place_badge(c, p.kind, col)
	if p.id == CityData.FIRST_HOME and (start or GS.bed == p.id): # where a new game begins
		var w := ui.width("START")
		var x := clampf(c.x - floorf(w * 0.5), rect.position.x + 2, rect.end.x - w - 2)
		var y := c.y + 9 if c.y + 24 < rect.end.y else c.y - 23
		ui.draw_rect(Rect2(x - 2, y + 1, w + 4, 13), PixelUI.INK)
		ui.text(Vector2(x, y), "START", OWN_HOME)
	if p.kind == "warehouse" and GS.has_job(p.id):
		Glyphs.put(ui, "star", c + Vector2(3, -11))

## Pavement mechanics and petrol sellers, once the map is close enough to tell them apart.
func sellers(ui: PixelUI) -> void:
	if scale < 0.42:
		return
	for s in GS.city.seller_marks():
		if shows(s[0]):
			if GS.MENU[s[1]].gives in ["fix", "gas"]: # food and drink only show on the phone
				Glyphs.put(ui, Glyphs.STALL[s[1]], to_map(s[0]) - Vector2(4, 4))

func player(ui: PixelUI, p: Vector2, heading: float) -> void:
	var c := to_map(p)
	var f := Vector2(sin(heading), -cos(heading))
	var s := Vector2(-f.y, f.x)
	ui.draw_colored_polygon(PackedVector2Array([c + f * 7, c - f * 5 + s * 5, c - f * 5 - s * 5]), PixelUI.INK)
	ui.draw_colored_polygon(PackedVector2Array([c + f * 5, c - f * 4 + s * 3.5, c - f * 4 - s * 3.5]), Color("4dff8c"))
