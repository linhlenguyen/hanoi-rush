class_name News
## What the morning paper says: what goes on in the city, where it will be crowded, and who
## has something cheap or free today. All of it is true: gatherings fill their street, and the
## offers count at the till. It follows from the day alone, so a loaded game has the same paper.

## Something on in one street: [headline, what is said of it, icon, from, to].
const GATHERINGS := [
	["Street food fair", "Every cook in town brings a stove to %s.", "bowl", 1020.0, 1320.0],
	["Open-air concert", "A stage goes up on %s. Expect singing, and a lot of parked bikes.", "mic", 1110.0, 1350.0],
	["Flower market", "Growers from Tây Hồ sell their best on %s.", "flower", 420.0, 660.0],
	["Book fair", "Second-hand books by the metre on %s.", "book", 540.0, 960.0],
	["Fun run", "Hundreds run up and down %s this morning.", "shoe", 420.0, 600.0],
	["Lion dance", "Drums and lions on %s. The whole neighbourhood comes to watch.", "lantern", 960.0, 1200.0],
	["Craft market", "Pots from Bát Tràng and silk from Vạn Phúc on %s.", "vase", 600.0, 1080.0],
]
const GATHER_ODDS := 0.65              ## on a day with nothing else on
const PACKED := 0.45                   ## how much fuller the street gets
const QUIET := [
	["A quiet day", "Nothing much on in the city. A good day to earn some money.", "sunny"],
	["Tea price holds", "Trà đá is still 4k a glass. The city breathes again.", "glass"],
	["Turtle seen again?", "Three people saw it in Hoàn Kiếm lake. None had a camera.", "photo"],
	["Best phở? No answer", "Forty readers, forty addresses. The debate goes on tomorrow.", "bowl"],
]
const LEADS := {
	"football": ["Football night!", "The whole city watches at 16:30 and the roads are empty. From 18:15 the fans are out."],
	"walking": ["Lake streets closed", "The streets by Hoàn Kiếm lake are for walking only today. Riders go round."],
	"midautumn": ["Mid-Autumn night", "Lanterns, drums and mooncakes: the Old Quarter is packed all day."],
	"rush": ["Tết is coming!", "Flower markets are open all over town. Delivery fees are up 30%, and so are the jams."],
	"tet": ["Happy New Year!", "The streets are empty, and there is lucky money with every delivery."],
}
const FIRST := ["tet", "football", "midautumn", "rush", "walking"]  ## which of them makes the front page
const NEAR := 900.0                    ## metres from bed within which offers are looked for first

var gather := {}                       ## {"title", "text", "icon", "street", "from", "to", "at"}, or empty
var offers: Array = []                 ## {"what", "id" or "at", "cut", "icon", "title", "where"}; cut 1.0 is free
var _quiet: Array = QUIET[0]

func roll(day: int, events: Array) -> void:
	var rng := RandomNumberGenerator.new() # its own, so that the parcels stay what they were
	rng.seed = hash("paper%d" % day)
	_quiet = QUIET[rng.randi() % QUIET.size()]
	gather = {}
	if (events.is_empty() or events == ["walking"]) and rng.randf() < GATHER_ODDS:
		_gather(rng)
	offers = []
	_food(rng)
	var others := ["repair", "gear", "fuel", "gym"]
	var a: String = others[rng.randi() % 2] # every day at least the garage or a shop
	_place(rng, a)
	others.erase(a)
	if rng.randf() < 0.6:
		_place(rng, others[rng.randi() % others.size()])

func _gather(rng: RandomNumberGenerator) -> void:
	var long := {}
	for e in GS.graph.streets:
		if e.type == CityData.STREET and e.name != "" and not e.bridge and not e.rail and not e.name in Calendar.LAKE_ROADS:
			long[e.name] = long.get(e.name, 0.0) + e.length
	var names := long.keys().filter(func(n): return long[n] > 120.0)
	if names.is_empty():
		return
	names.sort()
	var street: String = names[rng.randi() % names.size()]
	var g: Array = GATHERINGS[rng.randi() % GATHERINGS.size()]
	var best: RoadGraph.Edge = null
	for e in GS.graph.streets:
		if e.name == street and (best == null or e.length > best.length):
			best = e
	gather = {"title": g[0], "text": g[1] % street, "icon": g[2], "street": street, "from": g[3], "to": g[4], "at": best.at(best.length * 0.5)}

func _bed() -> Vector2:
	var b := GS.poi(GS.bed)
	return b.stop if not b.is_empty() else Vector2.ZERO

func _pick(rng: RandomNumberGenerator, all: Array, spot: Callable) -> Variant:
	var from := _bed()
	var near := all.filter(func(x): return spot.call(x).distance_to(from) < NEAR)
	if near.is_empty():
		near = all
	return near[rng.randi() % near.size()] if not near.is_empty() else null

## One stall on a street that stays put all day.
func _food(rng: RandomNumberGenerator) -> void:
	var kinds := ["pho", "banh_mi_stand", "cafe", "tra_da"]
	var kind: String = kinds[rng.randi() % kinds.size()]
	var free := kind != "pho" and rng.randf() < 0.5
	var s = _pick(rng, GS.city.stall_spots.filter(func(q): return q[2] == kind and GS.graph.edges[q[3]].type > 0 and not GS.graph.edges[q[3]].name in Calendar.LAKE_ROADS and not GS.city.goes_home(q[0])), func(q): return q[0])
	if s == null:
		return
	var m: Dictionary = GS.MENU[kind]
	var e: RoadGraph.Edge = GS.graph.edges[s[3]]
	offers.append({"what": "food", "at": s[0], "road": e.at(clampf((s[0] - e.pa).dot(e.dir), 0.0, e.length)), "cut": 1.0 if free else 0.5, "icon": Glyphs.STALL[kind], "title": "%s %s" % [m.name, "free" if free else "half price"], "where": e.name})

func _place(rng: RandomNumberGenerator, what: String) -> void:
	var kind: String = {"repair": "garage"}.get(what, what)
	var p = _pick(rng, GS.city.pois.filter(func(q): return q.kind == kind or kind == "gear" and q.kind == "tech"), func(q): return q.stop)
	if p == null:
		return
	var cut := 0.5
	var title := "Petrol half price"
	match what:
		"repair":
			cut = 1.0 if rng.randf() < 0.4 else 0.5
			title = "Free bike repair" if cut == 1.0 else "Repairs half price"
		"gear":
			cut = 0.3 if rng.randf() < 0.6 else 0.2
			title = "%d%% off everything" % roundi(cut * 100.0)
		"gym":
			cut = 0.5
			title = "Training half price"
	offers.append({"what": what, "id": p.id, "at": p.stop, "cut": cut, "icon": Glyphs.PLACE[p.kind], "title": title, "where": p.name})

## What is left to pay of a price at the place `id`.
func price(full: int, what: String, id: String) -> int:
	for o in offers:
		if o.what == what and id != "" and o.get("id", "") == id:
			return ceili(full * (1.0 - o.cut) - 0.001)
	return full

## The same at the stall standing at `at`.
func meal(full: int, at: Vector2) -> int:
	for o in offers:
		if o.what == "food" and at != Vector2.INF and o.at.distance_to(at) < 0.5:
			return ceili(full * (1.0 - o.cut) - 0.001)
	return full

## The offer at a place, or {}.
func at_place(id: String) -> Dictionary:
	for o in offers:
		if o.get("id", "") == id:
			return o
	return {}

## Makes it the next stop.
func head_for(o: Dictionary) -> void:
	if o.has("id"):
		if not heading_for(o):
			GS.go_next({"poi": o.id})
	else:
		GS.set_mark(o.road)

func heading_for(o: Dictionary) -> bool:
	if o.has("id"):
		return GS.route.has({"poi": o.id})
	return GS.route.has(GS.MARK) and GS.poi("mark").stop.distance_to(o.road) < 3.0

## [headline, text, icon] for the front page.
func lead() -> Array:
	var blow := GS.weather.typhoon()
	var due := Weather.super_in(GS.day)
	var then := "" if due == 0 else "tomorrow" if due == 1 else "in %d days" % due
	if Weather.super_on(GS.day):
		return ["Super typhoon!", "The strongest wind in years, from %s to %s. Trees and roofs will come down and block roads. %s" % [GS.clock_text(blow[0]), GS.clock_text(blow[1]), "Another comes %s." % then if due else "Stay in if you can."], "super"]
	if not blow.is_empty():
		return ["Typhoon!", "Very strong wind from %s to %s, and floods. Keep off the bridges. %s" % [GS.clock_text(blow[0]), GS.clock_text(blow[1]), "A super typhoon comes %s." % then if due else "Fees are higher."], "typhoon"]
	match due:
		1:
			return ["Super typhoon tomorrow", "It comes ashore in the morning and may last all day, with falling trees and flying roofs. Fill up today.", "super"]
		2:
			return ["Super typhoon in 2 days", "It has turned towards Hanoi. Expect falling trees and blocked roads on day %d." % (GS.day + due), "super"]
		3:
			return ["Super typhoon in 3 days", "It is still out at sea, growing and heading our way. Plan your work around day %d." % (GS.day + due), "super"]
	for e in FIRST:
		if e in GS.events and not (e == "walking" and not gather.is_empty()):
			return LEADS[e] + [Calendar.EVENTS[e].icon]
	if Weather.heat_on(GS.day) or Weather.smog_on(GS.day):
		for q in GS.weather.plan:
			var i: int = GS.weather.plan.find(q)
			if q[1] == "heat":
				return ["Extreme heat!", "Over 40 degrees from %s. %s" % [GS.clock_text(q[0]), "A thunderstorm breaks the heat at about %s: take a poncho." % GS.clock_text(GS.weather.plan[i + 1][0]) if Weather.breaks(GS.day) else "Ride in the shade of trees and alleys, and stop for trà đá."], "heat"]
			if q[1] == "smog":
				return ["The air is very bad", "Heavy pollution until %sabout %s. Wear a face mask, and keep off the avenues." % ["rain at " if Weather.breaks(GS.day) else "", GS.clock_text(GS.weather.plan[i + 1][0])], "smog"]
	return [gather.title, gather.text, gather.icon] if not gather.is_empty() else _quiet

## Where not to ride today, worst first: [where, when and why].
func crowds() -> Array:
	var out := []
	if "football" in GS.events:
		out.append(["Around Hoàn Kiếm lake", "Football fans, %s-%s" % [GS.clock_text(Calendar.FULL_TIME), GS.clock_text(Calendar.PARTY_OVER)]])
	if "midautumn" in GS.events:
		out.append(["Hàng Mã, Đồng Xuân, Hàng Đào", "Packed all day"])
	if "rush" in GS.events:
		out.append([", ".join(Calendar.BLOSSOM_ROADS), "Blossom street market, packed all day"])
	if not gather.is_empty():
		out.append([gather.street, "%s, %s-%s" % [gather.title, GS.clock_text(gather.from), GS.clock_text(gather.to)]])
	if "walking" in GS.events:
		out.append([", ".join(Calendar.LAKE_ROADS), "Closed to traffic all day"])
	for whole in [true, false]:
		var some := GS.works.filter(func(w): return w.whole == whole).map(func(w): return w.street)
		if not some.is_empty():
			out.append([", ".join(some), "Roadworks: closed, go round" if whole else "Roadworks: only part of the road is open"])
	if not "tet" in GS.events:
		for n in jams():
			out.append([n, "Heavy traffic all day"])
	return out

## The streets with the longest jams today.
func jams() -> Array:
	var by := {}
	var long := {}
	for e in GS.graph.streets:
		long[e.name] = long.get(e.name, 0.0) + e.length
		if e.type > 0 and e.hot > 0.3 and not e.shut and e.name != "" and e.name != gather.get("street", ""):
			by[e.name] = by.get(e.name, 0.0) + e.length * e.hot * (1.5 if e.type == CityData.AVENUE else 1.0)
	var names := by.keys()
	names.sort_custom(func(a, b): return by[a] / sqrt(long[a]) > by[b] / sqrt(long[b])) # or the longest street would always win
	return names.slice(0, 3)
