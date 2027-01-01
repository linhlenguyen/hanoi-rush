class_name Blessing
## Praying at a temple: free, once a day, and good for something different each time. It holds until
## you go to bed or the date changes.

## gives: the same as for what you wear, see GS.boon.
const ALL := {
	"stamina": {"text": "+10% stamina", "icon": "heart", "gives": {"stamina": 0.1}},
	"speed":   {"text": "+4% top speed", "icon": "way", "gives": {"swift": 0.04}},
	"fares":   {"text": "passengers pay 10% more", "icon": "coin", "gives": {"fares": 0.1}},
	"tips":    {"text": "+10% on-time tips", "icon": "star", "gives": {"tips": 0.1}},
	"fuel":    {"text": "15% less fuel", "icon": "pump", "gives": {"thrift": 0.15}},
	"balance": {"text": "harder to fall", "icon": "shield", "gives": {"balance": 0.9}},
	"pad":     {"text": "reduce fall damage", "icon": "shield", "gives": {"pad": 0.25}},
	"quick":   {"text": "25% faster parcel handover", "icon": "box", "gives": {"quick": 0.25}},
	"meals":   {"text": "food and drinks 25% cheaper", "icon": "bowl", "gives": {"meals": 0.25}},
	"repair":  {"text": "repairs 25% cheaper", "icon": "wrench", "gives": {"repair": 0.25}},
	"grace":   {"text": "no penalty when less than 10 minutes late", "icon": "clock", "gives": {"grace": 10.0}},
}
const TAKES := 5.0                 ## minutes on the clock
const REACH := 4.6                 ## metres from the ring in the street
const COL := Color("e0a83a")

## Every temple, pagoda and church with somewhere to stop: {name, stop, edge}. Clear of shops and stalls,
## so that the key does only one thing there.
static func spots(graph: RoadGraph, city: CityBuilder) -> Array:
	var out := []
	for a in Places.all(graph):
		if a.trip != "temple" or out.any(func(q): return q.name == a.label):
			continue
		var e := graph.edges[a.edge]
		var at: Vector2 = a.stop
		var free := -1.0
		for i in 21: # the nearest spot that is clear, or the clearest there is
			var s: float = a.s + ceilf(i * 0.5) * 3.5 * (1.0 if i % 2 else -1.0)
			if s < 8.0 or s > e.length - 8.0:
				continue
			var p := e.at(s, (e.half - 1.1) * a.side)
			var room := 7.0
			for q in city.stall_spots:
				room = minf(room, q[0].distance_to(p))
			for q in city.pois:
				room = minf(room, q.stop.distance_to(p) - REACH - 1.0)
			if room > free:
				free = room
				at = p
			if room >= 7.0:
				break
		out.append({"id": "temple " + a.label, "kind": "temple", "name": a.label, "stop": at, "edge": a.edge, "s": clampf((at - e.pa).dot(e.dir), 0.0, e.length)})
	return out

static func draw(day: int, where: String, luck: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = hash("pray%d%s%d" % [day, where, luck])
	return ALL.keys()[r.randi() % ALL.size()]
