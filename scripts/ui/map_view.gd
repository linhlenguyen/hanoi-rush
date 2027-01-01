class_name MapView
## Draws the city map into any PixelUI screen.

const ROAD := [Color("4b5163"), Color("6d748a"), Color("969db3")]
const POI_COL := {"warehouse": Color("5fb4e8"), "garage": Color("f08a3c"), "fuel": Color("e85d5d"), "fare": Color("56c8ff"), "stuck_fuel": Color("ffd98a"), "stuck_tool": Color("ffd98a"), "mark": Color("e8463a"), "home": Color("7a7f92"), "office": Color("3a8fe0"), "gym": Color("9a6fe0"), "gear": Color("e86fa8"), "tech": Color("3f6fd8"), "bank": Color("2fa89c"), "temple": Color("d8a03a")}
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
const WATER := Color("8fd4ff")       ## flooded streets
const WORLD := CityData.WORLD
const FRAME := Vector2(1484, 1650)   ## metres the map shows at zoom 1

var rect := Rect2()
var scale := 1.0
var origin := Vector2.ZERO
var zoom := 1.0
var max_zoom := 5.0
var roam := false                    ## lets the edge of the city come to the middle
var focus := WORLD.get_center()      ## world spot in the middle of the map

## The editor leaves the mountains alone.
func area() -> Rect2:
	return CityData.CITY if roam or not TamDao.on else WORLD

func layout(r: Rect2) -> void:
	rect = r
	zoom = maxf(zoom, least())
	scale = minf(r.size.x / FRAME.x, r.size.y / FRAME.y) * zoom
	# never pan past the edge of the city
	var half := r.size * 0.5 / scale
	for k in 2:
		var lo := area().position[k] + half[k]
		var hi := area().end[k] - half[k]
		if roam:
			lo = area().position[k]
			hi = area().end[k]
		focus[k] = clampf(focus[k], lo, hi) if lo < hi else area().get_center()[k]
	origin = r.get_center() - focus * scale

## The furthest out it goes: the city fills the map, with nothing beyond its edges in sight. In the
## editor all of it fits in.
func least() -> float:
	var fill := [rect.size.x / area().size.x, rect.size.y / area().size.y]
	return (minf(fill[0], fill[1]) if roam else maxf(fill[0], fill[1])) / minf(rect.size.x / FRAME.x, rect.size.y / FRAME.y)

## Frames a set of places.
func fit(pts: Array) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	box = box.grow(45.0)
	var whole := minf(rect.size.x / FRAME.x, rect.size.y / FRAME.y)
	zoom = clampf(minf(rect.size.x / box.size.x, rect.size.y / box.size.y) / whole, least(), 3.0)
	focus = box.get_center()
	layout(rect)

## Zooms while keeping the spot under the pointer in place.
func zoom_at(p: Vector2, factor: float) -> void:
	var spot := to_world(p)
	zoom = clampf(zoom * factor, least(), max_zoom)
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

const CANAL := Color("3f8aa0")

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
		_river.append_array([Vector2(-760, -1800), Vector2(1400, -1800), Vector2(1400, 1400)])
		for line in [CityData.shoreline(CityData.NEAR_SOUTH), CityBuilder.points(CityData.BANK)]:
			for i in range(line.size() - 1, -1, -1):
				_river.append(Vector2(maxf(line[i].x, 278.0), line[i].y))
	return _river

## The mountains, as a picture, and the stream that comes down from them.
func hills(ui: PixelUI) -> void:
	if not TamDao.on or roam:
		return
	var all := Rect2(to_map(TamDao.pictured.position), TamDao.pictured.size * scale)
	var seen := all.intersection(rect)
	if seen.size.x <= 0.0 or seen.size.y <= 0.0:
		return
	var px := Vector2(TamDao.picture.get_size()) / all.size
	ui.draw_texture_rect_region(TamDao.picture, seen, Rect2((seen.position - all.position) * px, seen.size * px))
	for i in range(0, TamDao.stream.size() - 1, 3):
		seg(ui, TamDao.stream[i], TamDao.stream[mini(i + 3, TamDao.stream.size() - 1)], WATER.darkened(0.25), 2.0)

## The land beyond the river, and the airport on it.
func country(ui: PixelUI, col: Color) -> void:
	_area(ui, Sandbank.shape(), col)
	for p in Sandbank.shoals():
		_area(ui, p, col)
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
		return Color("dcf5d6") # close to white, so that the green route stands out
	if c < 0.55:
		return Color("d8b24a")
	return Color("d85545")

const GREEN := ["park", "flower_garden", "garden", "square", "plaza", "chua", "bach_thao", "temple_of_literature", "dong_da_mound", "two_sisters", "quan_thanh", "thong_nhat"]

func base(ui: PixelUI) -> void:
	ui.draw_rect(rect, Color("1a1d26"))
	for l in CityData.LANDS:
		if Lands.KINDS.has(l[0]):
			var ground := Lands.shape(l)
			var town: bool = l[0] == "grass" and not CityData.across(ground[0]) # lawns look like the parks
			_area(ui, ground, Color("2c4a30") if town else Lands.KINDS[l[0]].color.darkened(0.62))
	for b in CityData.BUILDINGS:
		if b.kind in GREEN:
			var q := Landmarks.plot(b)
			var x: Vector2 = q[1] * q[2].x
			var y: Vector2 = q[1].orthogonal() * q[2].y
			_area(ui, PackedVector2Array([q[0] - x - y, q[0] + x - y, q[0] + x + y, q[0] - x + y]), Color("4a443c") if b.kind in ["square", "plaza"] else Color("2c4a30"))
	for l in CityData.LAKES:
		_area(ui, CityData.lake_shape(l, 0.0, 24), Color("2f5f73"))
	_area(ui, river(), Color("5a4238"))
	country(ui, Color("222c22"))
	hills(ui)
	for b in CityData.BUILDINGS:
		if b.kind == "co_loa": # its walls, one inside another
			var on := func(p: Vector2) -> Vector2: return Vector2(b.at[0], b.at[1]) + p.rotated(deg_to_rad(b.get("turn", 0.0))) * b.get("scale", 1.0)
			for w in CoLoa.WALLS:
				for i in 48:
					if CoLoa._open(w, TAU * (i + 0.5) / 48.0) > 0.0:
						seg(ui, on.call(CoLoa._on(w, TAU * i / 48.0)), on.call(CoLoa._on(w, TAU * (i + 1) / 48.0)), Color("8a6b48"), 1.0)
			var r := CoLoa.COURT
			_area(ui, PackedVector2Array([on.call(r.position), on.call(Vector2(r.end.x, r.position.y)), on.call(r.end), on.call(Vector2(r.position.x, r.end.y))]), Color("8a4a35"))
	var g := GS.graph
	var live := GS.live_traffic()
	for e in g.streets: # walking streets
		if e.shut and not e.closed and e.dug == 0:
			seg(ui, e.pa, e.pb, Color("ff9ec4"), 5.0)
	for t in 3:
		for e in g.ground:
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
			if e.dug == 2:
				seg(ui, e.pa, e.pb, Color("4a4e58"), 3.0)
				continue
			if g.flooded(e, GS.minute) > 0.04:
				seg(ui, e.pa, e.pb, WATER, [2.0, 3.0, 4.0][t])
				continue
			seg(ui, e.pa, e.pb, col, [1.0, 2.0, 3.0][t])
			if e.canal:
				var r := Canal.reach(g, e)
				if not r.is_empty():
					seg(ui, e.at(r[0]), e.at(r[1]), CANAL, 1.0)
	for n in g.rings:
		var ring := PackedVector2Array()
		for i in 21:
			ring.append(g.nodes[n] + Vector2.from_angle(TAU * i / 20.0) * (RoadGraph.RING + RoadGraph.ISLAND) * 0.5)
		if shows(g.nodes[n]):
			_area(ui, ring.slice(0, 20), Color("3f7a3c"))
			for i in 20:
				seg(ui, ring[i], ring[i + 1], ROAD[2], 2.0)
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

## People who want a ride, as far as word of them reaches.
func calls(ui: PixelUI, game: Node) -> void:
	for w in game.fares.on_offer():
		if shows(w.spot.stop):
			var c := to_map(w.spot.stop).floor()
			for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: # a white rim, to stand out
				ui.draw_texture_rect(Glyphs.shape(w.face), Rect2(c - Vector2(9, 9) + d, Vector2(18, 18)), false, Color.WHITE)
			Glyphs.put(ui, w.face, c - Vector2(9, 9), 2)
			if w.trip != "":
				Glyphs.put(ui, Fares.TRIPS[w.trip].icon, c + Vector2(7, -15))

## Somebody stuck at the roadside: what they need, and a warning triangle.
func stuck(ui: PixelUI, game: Node) -> void:
	var x: Errand = game.errand
	if x.on_offer() and shows(x.job.spot.stop):
		_pin(ui, x.job.spot.stop, x.icon())
		Glyphs.put(ui, "help", to_map(x.job.spot.stop).floor() + Vector2(3, -11))

## What the paper has on offer, and where the crowd is.
func news(ui: PixelUI) -> void:
	for o in GS.news.offers:
		if shows(o.at):
			var c := to_map(o.at).floor()
			if o.what == "food":
				Glyphs.bare(ui, o.icon, c - Vector2(4, 4))
			Glyphs.put(ui, "sale", c + Vector2(3, -11))
	for w in GS.works:
		if shows(w.at):
			_dug(ui, w)
	var g := GS.news.gather
	if not g.is_empty() and GS.minute < g.to and shows(g.at):
		Glyphs.bare(ui, g.icon, to_map(g.at).floor() - Vector2(4, 4), Color("ff9ec4"))

## A sign where a road is dug up, on a patch of its own: red where nobody gets through.
func _dug(ui: PixelUI, w: Dictionary) -> void:
	var c := to_map(w.at).floor()
	ui.draw_rect(Rect2(c - Vector2(6, 6), Vector2(13, 13)), Color("ff4a3c") if w.whole else Color("ffb02a"))
	ui.draw_rect(Rect2(c - Vector2(5, 5), Vector2(11, 11)), PixelUI.INK)
	Glyphs.put(ui, "fallen" if w.get("fallen", "rock") != "rock" else "works", c - Vector2(4, 4))

func _pin(ui: PixelUI, p: Vector2, icon: String) -> void:
	Glyphs.bare(ui, icon, to_map(p).floor() - Vector2(4, 4))

func path(ui: PixelUI, pts: PackedVector2Array, col: Color, w := 2.0) -> void:
	for i in pts.size() - 1:
		seg(ui, pts[i], pts[i + 1], col, w)

const BIG := 10.0                    ## half of a warehouse on the planner's map

func poi(ui: PixelUI, p: Dictionary, bright := false, start := false, big := false) -> void:
	var c := to_map(p.stop).floor()
	var col := poi_col(p)
	if big and p.kind == "warehouse":
		var r := Rect2(c - Vector2.ONE * BIG, Vector2.ONE * BIG * 2.0)
		ui.draw_rect(r.grow(1), Color.WHITE if bright else PixelUI.INK)
		ui.draw_rect(r, col)
		ui.draw_rect(r.grow(-1), Color("f6f0de") if col != PixelUI.CLOSED else Color("8b8f9b"))
		Glyphs.put(ui, Glyphs.PLACE[p.kind], c - Vector2(9, 9), 2)
		if GS.has_job(p.id):
			Glyphs.put(ui, "star", c + Vector2(5, -14))
		return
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

## Where you can pray. Any of them can be a stop on your way, prayed or not.
func shrines(ui: PixelUI) -> void:
	for p in GS.shrines:
		if shows(p.stop):
			if GS.route.has({"poi": p.id}):
				ui.place_badge(to_map(p.stop), "temple", POI_COL.temple)
			else:
				Glyphs.put(ui, "pagoda", to_map(p.stop) - Vector2(4, 4))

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
