class_name Calendar
## What happens on which day. Every month has thirty days and the same events,
## so a courier can look ahead: the planner and the evening summary show them.

const MONTH := 30
const KICK_OFF := 990.0            ## 16:30
const FULL_TIME := 1095.0          ## 18:15
const PARTY_OVER := 1390.0         ## the fans go home about now
const EVENTS := {
	"walking":   {"name": "Walking streets", "text": "Lake roads closed to traffic", "icon": "person"},
	"football":  {"name": "Football night", "text": "Quiet roads 16:30-18:15, then fans everywhere", "icon": "ball"},
	"midautumn": {"name": "Mid-Autumn", "text": "Mooncakes to deliver, Old Quarter packed", "icon": "lantern"},
	"rush":      {"name": "Tết rush", "text": "Fees up 30%, jams all day", "icon": "peach"},
	"tet":       {"name": "Tết", "text": "Empty streets, lucky money with every drop", "icon": "peach"},
}
const FOOTBALL := [4, 11, 18, 23]
const LAKE_ROADS := ["Lê Thái Tổ", "Đinh Tiên Hoàng"]            ## closed at weekends
const BLOSSOM_ROADS := ["Hàng Mã", "Chả Cá", "Quang Trung"]       ## pink with blossom trees for sale in the week before Tết
const FLOWER_ROADS := ["Lạc Long Quân", "Đường Đê Quai", "Đường Vườn Dâu", "Đường Vân Trì", "Đường Hoàng Sa"] ## in the suburbs: a flower market on open ground beside each
const LANTERN_ROADS := ["Hàng Mã", "Hàng Chiếu", "Đồng Xuân", "Hàng Ngang", "Hàng Đào"]

static func date(day: int) -> int:
	return posmod(day - 1, MONTH) + 1

static func on(day: int) -> Array:
	var d := date(day)
	var out := []
	if d in FOOTBALL:
		out.append("football")
	if d in [15, 16]:
		out.append("midautumn")
	if d >= 24 and d < MONTH:
		out.append("rush")
	if d == MONTH:
		out.append("tet")
	if d % 7 in [6, 0]:
		out.append("walking")
	return out

## The next day with something on: [days ahead, event], or [].
static func next(day: int) -> Array:
	var now := on(day)
	for i in range(1, MONTH):
		for e in on(day + i):
			if not e in now:
				return [i, e]
	return []

static func names(events: Array) -> String:
	return " + ".join(events.map(func(e): return EVENTS[e].name))

static func ahead(day: int) -> String:
	var n := next(day)
	if n.is_empty():
		return ""
	return "%s: %s" % ["Tomorrow" if n[0] == 1 else "In %d days" % n[0], EVENTS[n[1]].name]
