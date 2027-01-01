class_name GymTree
## The skill tree the gyms and sports clubs teach. Everybody starts with "stamina"; from there four paths
## lead to four ways of playing. GS.up keeps the levels you have, for good.

const PATHS := {
	"start": {"name": "Start", "col": Color("f6f3ea")},
	"endurance": {"name": "Endurance", "col": Color("4fc36b")},
	"porter": {"name": "Porter", "col": Color("f09a3e")},
	"taxi": {"name": "Taxi", "col": Color("4aa3e8")},
	"street": {"name": "Street", "col": Color("ee6a60")},
}
const OPENS := 3                   ## levels of a node that open the ones after it, or all it has if fewer

## cost: of each level, in thousands. gives: what each level adds, asked for with GS.boon like what gear gives
## (see Gear): besides those there are steady (when tired or on a damaged bike), nimble (see GS.handling),
## stack (how much harder a bulky load is to tip), slots, calm (share of a passenger's fright that passes), up (share of the time it
## takes to get up) and wind (share the last bar of stamina is used more slowly). say: what that comes to, `per` at a time.
## from: any one of these opens it. at: steps along its path, and to which side.
const NODES := {
	"stamina":   {"path": "start", "name": "Stamina training", "say": "+%d%% stamina", "per": 1, "cost": [100, 150, 200, 250, 300], "gives": {"stamina": 0.01}, "from": [], "at": [0, 0]},

	"stamina2":  {"path": "endurance", "name": "Endurance training", "say": "+%d%% stamina", "per": 1, "cost": [150, 200, 250, 300, 350], "gives": {"stamina": 0.01}, "from": ["stamina"], "at": [0, 0]},
	"rest":      {"path": "endurance", "name": "Yoga", "say": "%d%% steadier when tired and riding a damaged bike", "per": 5, "cost": [40, 60, 80, 100, 120], "gives": {"steady": 0.05}, "from": ["stamina2"], "at": [1, -1]},
	"saver":     {"path": "endurance", "name": "Breathing exercises", "say": "%d%% less fuel", "per": 1, "cost": [40, 60, 80, 100, 120], "gives": {"thrift": 0.01}, "from": ["stamina2"], "at": [1, 1]},
	"stamina3":  {"path": "endurance", "name": "Endurance training", "say": "+%d%% stamina", "per": 1, "cost": [200, 250, 300, 350, 400], "gives": {"stamina": 0.01}, "from": ["rest", "saver"], "at": [2, 0]},
	"linger":    {"path": "endurance", "name": "Mindful eating", "say": "Food and drinks last %d%% longer", "per": 2, "cost": [60, 80, 100, 120, 140], "gives": {"linger_food": 0.02, "linger_drink": 0.02}, "from": ["stamina3"], "at": [3, -1]},
	"sauna":     {"path": "endurance", "name": "Hot yoga", "say": "Heat builds up %d%% slower", "per": 5, "cost": [40, 60, 80, 100, 120], "gives": {"cool": 0.05}, "from": ["stamina3"], "at": [3, 1]},
	"wind":      {"path": "endurance", "name": "Qigong", "say": "The last bar of stamina lasts twice as long", "per": 0, "cost": [400], "gives": {"wind": 0.5}, "from": ["linger", "sauna"], "at": [4, 0]},

	"strength":  {"path": "porter", "name": "Weightlifting", "say": "Heavy loads slow you %d%% less", "per": 4, "cost": [40, 60, 80, 100, 120], "gives": {"lift": 0.04}, "from": ["stamina"], "at": [0, 0]},
	"hands":     {"path": "porter", "name": "Speed bag", "say": "%d%% faster parcel handover", "per": 5, "cost": [40, 60, 80, 100, 120], "gives": {"quick": 0.05}, "from": ["strength"], "at": [1, -1]},
	"control":   {"path": "porter", "name": "Core workout", "say": "%d%% easier to turn with a heavy load", "per": 4, "cost": [40, 60, 80, 100, 120], "gives": {"nimble": 0.04}, "from": ["strength"], "at": [1, 1]},
	"stamina_p": {"path": "porter", "name": "Stamina training", "say": "+%d%% stamina", "per": 1, "cost": [150, 200, 250], "gives": {"stamina": 0.01}, "from": ["hands", "control"], "at": [2, 0]},
	"stack":     {"path": "porter", "name": "Farmer's carry", "say": "Bulky loads are %d%% harder to tip", "per": 4, "cost": [60, 80, 100, 120, 140], "gives": {"stack": 0.04}, "from": ["stamina_p"], "at": [3, 0]},
	"mule":      {"path": "porter", "name": "Strongman training", "say": "+2 cargo slots on any bike", "per": 0, "cost": [400], "gives": {"slots": 2.0}, "from": ["stack"], "at": [4, 0]},

	"calm":      {"path": "taxi", "name": "Tai chi", "say": "Passengers stay %d%% calmer", "per": 5, "cost": [40, 60, 80, 100, 120], "gives": {"calm": 0.05}, "from": ["stamina"], "at": [0, 0]},
	"chat":      {"path": "taxi", "name": "Laughter yoga", "say": "+%d%% on-time tips", "per": 1, "cost": [40, 60, 80, 100, 120], "gives": {"tips": 0.01}, "from": ["calm"], "at": [1, -1]},
	"tuck":      {"path": "taxi", "name": "Sprints", "say": "+%d%% top speed", "per": 1, "cost": [40, 60, 80], "gives": {"swift": 0.01}, "from": ["calm"], "at": [1, 1]},
	"stamina_t": {"path": "taxi", "name": "Stamina training", "say": "+%d%% stamina", "per": 1, "cost": [150, 200, 250], "gives": {"stamina": 0.01}, "from": ["chat", "tuck"], "at": [2, 0]},
	"medal":     {"path": "taxi", "name": "Dojo etiquette", "say": "Passengers pay %d%% more", "per": 1, "cost": [60, 80, 100, 120, 140], "gives": {"fares": 0.01}, "from": ["stamina_t"], "at": [3, 0]},
	"regulars":  {"path": "taxi", "name": "Group classes", "say": "20% more passenger ride calls", "per": 0, "cost": [400], "gives": {"calls": 0.2}, "from": ["medal"], "at": [4, 0]},

	"reflex":    {"path": "street", "name": "Horse stance", "say": "%d%% harder to fall", "per": 4, "cost": [40, 60, 80, 100, 120], "gives": {"balance": 0.29}, "from": ["stamina"], "at": [0, 0]},
	"core":      {"path": "street", "name": "Breakfalls", "say": "Reduce fall damage by %d%%", "per": 4, "cost": [40, 60, 80, 100, 120], "gives": {"pad": 0.04}, "from": ["reflex"], "at": [1, -1]},
	"feet":      {"path": "street", "name": "Burpees", "say": "Get up %d%% quicker", "per": 10, "cost": [40, 60, 80], "gives": {"up": 0.1}, "from": ["reflex"], "at": [1, 1]},
	"stamina_s": {"path": "street", "name": "Stamina training", "say": "+%d%% stamina", "per": 1, "cost": [150, 200, 250], "gives": {"stamina": 0.01}, "from": ["core", "feet"], "at": [2, 0]},
	"wet":       {"path": "street", "name": "Balance board", "say": "%d%% better grip in rain", "per": 3, "cost": [60, 80, 100, 120, 140], "gives": {"dry": 0.03}, "from": ["stamina_s"], "at": [3, -1]},
	"lungs":     {"path": "street", "name": "Swimming", "say": "Pollution builds up %d%% slower", "per": 5, "cost": [40, 60, 80, 100, 120], "gives": {"filter": 0.05}, "from": ["stamina_s"], "at": [3, 1]},
	"iron":      {"path": "street", "name": "Iron body training", "say": "Knocks damage the bike 15% less", "per": 0, "cost": [400], "gives": {"tough": 0.15}, "from": ["wet", "lungs"], "at": [4, 0]},
}

static func peak(id: String) -> int:
	return NODES[id].cost.size()

## What so many levels of it come to, in words.
static func says(id: String, levels := 1) -> String:
	var n: Dictionary = NODES[id]
	return n.say % (n.per * levels) if n.per > 0 else n.say

static func is_open(id: String, up: Dictionary) -> bool:
	var from: Array = NODES[id].from
	return from.is_empty() or up.get(id, 0) > 0 or from.any(func(k): return up.get(k, 0) >= mini(OPENS, peak(k)))

static var _givers := {}           ## what -> [[node, how much a level adds]...]

static func boon(what: String, up: Dictionary) -> float:
	if _givers.is_empty():
		for id in NODES:
			for w in NODES[id].gives:
				_givers.get_or_add(w, []).append([id, NODES[id].gives[w]])
	var sum := 0.0
	for g in _givers.get(what, []):
		sum += g[1] * up.get(g[0], 0)
	return sum

static func levels(up: Dictionary, path := "") -> int:
	var n := 0
	for id in NODES:
		if path in ["", NODES[id].path]:
			n += up.get(id, 0)
	return n

static func most(path := "") -> int:
	var n := 0
	for id in NODES:
		if path in ["", NODES[id].path]:
			n += peak(id)
	return n

const WAY := {"start": Vector2i.ZERO, "endurance": Vector2i(-1, -1), "porter": Vector2i(1, -1), "taxi": Vector2i(-1, 1), "street": Vector2i(1, 1)}

## Where each node goes in `r`: the start in the middle, the paths out along the longer side.
static func spots(r: Rect2) -> Dictionary:
	var out := {}
	var c := r.get_center()
	var tall := r.size.y > r.size.x
	var half := (r.size.y if tall else r.size.x) * 0.5
	var side := (r.size.x if tall else r.size.y) * 0.25
	var first := 44.0 if tall else 56.0
	var step := floorf((half - first - 18.0) / 4.0)
	for id in NODES:
		var n: Dictionary = NODES[id]
		var w: Vector2i = WAY[n.path]
		if w == Vector2i.ZERO:
			out[id] = c.floor()
			continue
		var along: float = (first + n.at[0] * step) * (w.y if tall else w.x)
		var across: float = side * (w.x if tall else w.y) + n.at[1] * (34.0 if tall else 21.0)
		out[id] = (c + (Vector2(across, along) if tall else Vector2(along, across))).floor()
	return out
