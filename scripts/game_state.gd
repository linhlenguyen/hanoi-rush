extends Node
## Autoload "GS": money, clock, parcels, route plan, upgrades and saving.

signal toast(text: String, color: Color)
signal cargo_changed
signal route_changed
signal shift_over

const MIN_PER_SEC := 1.0           ## game minutes per real second
const SHIFT_START := 420.0         ## 07:00
const SHIFT_END := 1140.0          ## 19:00
const OVERTIME := 60.0
const RENT := 60
const GOAL := 6000                 ## thousand dong

const GOOD := Color("7de08a")
const BAD := Color("ff7a66")
const INFO := Color("ffe08a")

## slots, weight, base fee, slack multiplier on direct ride, slack minutes, fragility, level, name pool
const KINDS := {
	"parcel":      {"slots": [1, 2], "kg": [1, 4], "fee": 15, "k": 2.6, "slack": [130, 260], "frag": 0.0, "lvl": 0, "tag": "PARCEL", "col": "c9a06b", "names": ["Shoebox", "Phone case", "Vitamins", "Board game", "Coffee beans", "Rice cooker"]},
	"document":    {"slots": [1, 1], "kg": [0, 1], "fee": 22, "k": 1.5, "slack": [45, 80], "frag": 0.0, "lvl": 0, "tag": "EXPRESS", "col": "f2f0e6", "names": ["Contract", "Visa papers", "Land deed", "Exam scripts"]},
	"food":        {"slots": [1, 2], "kg": [1, 3], "fee": 20, "k": 1.4, "slack": [38, 62], "frag": 0.3, "lvl": 0, "tag": "HOT", "col": "ff9152", "names": ["Phở bò x2", "Bún chả", "Bánh cuốn", "Xôi gà", "Chả cá"]},
	"fabric":      {"slots": [2, 3], "kg": [2, 5], "fee": 24, "k": 2.4, "slack": [110, 210], "frag": 0.0, "lvl": 0, "tag": "PARCEL", "col": "d98ac0", "names": ["Áo dài silk", "Denim roll", "Curtains", "School uniforms"]},
	"flower":      {"slots": [2, 2], "kg": [1, 2], "fee": 32, "k": 1.7, "slack": [55, 100], "frag": 0.6, "lvl": 1, "tag": "FRAGILE", "col": "ff8fb8", "names": ["Nhật Tân peach", "Lotus bunch", "Wedding roses"]},
	"bulky":       {"slots": [4, 6], "kg": [18, 34], "fee": 48, "k": 2.6, "slack": [130, 240], "frag": 0.0, "lvl": 1, "tag": "HEAVY", "col": "9db4c0", "names": ["Sack of rice", "Beer crate", "Mini fridge", "Gas bottle", "Kumquat tree"]},
	"ceramic":     {"slots": [2, 3], "kg": [4, 9], "fee": 42, "k": 2.4, "slack": [100, 190], "frag": 1.0, "lvl": 1, "tag": "FRAGILE", "col": "7fb7e8", "names": ["Bát Tràng vase", "Tea set", "Altar bowls"]},
	"electronics": {"slots": [2, 4], "kg": [2, 8], "fee": 62, "k": 2.0, "slack": [80, 150], "frag": 0.8, "lvl": 2, "tag": "FRAGILE", "col": "8f8cf0", "names": ["Laptop", "Game console", "Camera kit", "Monitor"]},
	"gift":        {"slots": [1, 2], "kg": [1, 2], "fee": 85, "k": 1.45, "slack": [42, 75], "frag": 0.5, "lvl": 3, "tag": "VIP", "col": "ffd24a", "names": ["Gold ring", "Aged whisky", "Jade pendant"]},
}

const LEVELS := [[0, "Rookie"], [15, "Regular"], [45, "Pro"], [90, "Street Ace"], [160, "Hanoi Legend"]]

## Costs in thousand dong, one per level.
const UPGRADES := {
	"hands":   {"group": "RIDER", "name": "Quick hands", "desc": "Hand parcels over faster", "cost": [90, 220, 480]},
	"reflex":  {"group": "RIDER", "name": "Street reflexes", "desc": "Take bigger knocks, get up sooner", "cost": [120, 300, 650]},
	"service": {"group": "RIDER", "name": "Customer charm", "desc": "+8% tip on every on-time drop", "cost": [150, 380, 800]},
	"stamina": {"group": "RIDER", "name": "Stamina", "desc": "Shift lasts 40 minutes longer", "cost": [200, 500, 1000]},
	"engine":  {"group": "BIKE", "name": "Engine", "desc": "More top speed and pull", "cost": [150, 340, 700, 1300, 2200]},
	"tires":   {"group": "BIKE", "name": "Tyres & brakes", "desc": "Grip, braking, wet roads", "cost": [100, 240, 520, 1000]},
	"tank":    {"group": "BIKE", "name": "Fuel system", "desc": "Bigger tank, burns less", "cost": [80, 200, 440]},
	"susp":    {"group": "BIKE", "name": "Suspension", "desc": "Fragile cargo takes 25% less", "cost": [110, 280, 600]},
	"box":     {"group": "CARGO", "name": "Cargo rack", "desc": "Slots: 6 / 9 / 12 / 16 / 20 / 26", "cost": [160, 380, 760, 1400, 2300]},
	"frame":   {"group": "CARGO", "name": "Stiff frame", "desc": "Heavy loads slow you less", "cost": [120, 320, 700]},
	"phone":   {"group": "PHONE", "name": "Smart phone", "desc": "1 live jams  2 police map  3 auto-route", "cost": [130, 260, 600]},
	"eyes":    {"group": "PHONE", "name": "Riders' chat", "desc": "Spot police at 70 / 120 / 180 m", "cost": [90, 210, 450]},
}
## Pavement food: price, game minutes it takes, what it does and for how many minutes.
const MENU := {
	"pho":           {"name": "Phở", "price": 30, "takes": 12.0, "gives": "full", "lasts": 300.0},
	"banh_mi_stand": {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 100.0},
	"banh_mi":       {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 100.0},
	"cafe":          {"name": "Cà phê", "price": 15, "takes": 5.0, "gives": "awake", "lasts": 150.0},
	"alley_cafe":    {"name": "Cà phê", "price": 15, "takes": 5.0, "gives": "awake", "lasts": 150.0},
	"alley_food":    {"name": "Bún chả", "price": 25, "takes": 10.0, "gives": "full", "lasts": 240.0},
	"alley_banh_mi": {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 100.0},
	"tra_da":        {"name": "Trà đá", "price": 4, "takes": 2.0, "gives": "awake", "lasts": 40.0},
	"sua_xe":        {"name": "Sửa xe", "price": 25, "takes": 10.0, "gives": "fix", "lasts": 0.0}, # not food: patches the bike
}
const PATCH := 0.2             ## what a pavement mechanic puts back
const PATCH_UP_TO := 0.6       ## and as good as they can get it; the rest takes a garage
const PERKS := {"full": "fewer falls, +10% tips", "awake": "+10% speed", "fix": "bike +20%, up to 60%"}
const SLOTS := [6, 9, 12, 16, 20, 26]

var save_path := "user://save.json"
var money := 80
var day := 1
var minute := SHIFT_START
var rating := 4.5
var delivered_total := 0
var up := {}
var fuel := 1.0
var condition := 1.0
var weather := Weather.new()
var raining: bool:                 ## enough to raise fees
	get: return weather.rain(minute) > 0.3
var won := false

var perks := {"full": 0.0, "awake": 0.0}  ## clock time each one wears off
var cargo: Array = []              ## parcels on the bike
var offers := {}                   ## warehouse id -> parcels
var route: Array = []              ## stops: {"pkg": id} or {"poi": id}
var streak := 0
var day_log := {}
var graph: RoadGraph
var city: CityBuilder
var rng := RandomNumberGenerator.new()
var _next_id := 1
var _restock_at := 0.0
var running := false
var saving := true                 ## tests switch this off

func _ready() -> void:
	reset()

func reset() -> void:
	money = 80
	day = 1
	rating = 4.5
	delivered_total = 0
	won = false
	fuel = 1.0
	condition = 1.0
	up.clear()
	for k in UPGRADES:
		up[k] = 0

var _reach_cache := {}             ## [depot, level] -> addresses
var _depot_times := {}             ## depot -> travel times on an average day

func attach(g: RoadGraph, c: CityBuilder) -> void:
	_reach_cache.clear()
	_depot_times.clear()
	graph = g
	graph.weather = weather
	city = c

# ------------------------------------------------------------- derived stats
func level() -> int:
	var l := 0
	for i in LEVELS.size():
		if delivered_total >= LEVELS[i][0]:
			l = i
	return l

func capacity() -> int:
	return SLOTS[up.box]

func used() -> int:
	var n := 0
	for p in cargo:
		n += p.slots
	return n

func load_kg() -> float:
	var n := 0.0
	for p in cargo:
		n += p.kg
	return n

func load_drag() -> float: ## 0 = empty, 0.5 = badly overloaded
	return clampf(load_kg() / 130.0 * (1.0 - 0.22 * up.frame), 0.0, 0.5)

func top_speed() -> float:
	return (14.0 + up.engine * 1.7) * (1.0 - 0.45 * load_drag()) * lerpf(0.55, 1.0, condition) * (1.1 if has_perk("awake") else 1.0)

## How the planner scales road speeds for this bike.
func pace(at := minute) -> float:
	return clampf(0.86 + (0.06 if at < perks.awake else 0.0) + up.engine * 0.07 - 0.3 * load_drag(), 0.6, 1.3)

func has_perk(id: String) -> bool:
	return minute < perks[id]

## The hardest knock you can take without coming off.
func balance() -> float:
	return 7.2 + 1.7 * up.reflex + (2.0 if has_perk("full") else 0.0)

## Why a stall will not serve you, or "" when it will.
func no_sale(kind: String) -> String:
	var m: Dictionary = MENU[kind]
	if m.gives == "fix":
		if condition > PATCH_UP_TO - 0.02:
			return "%s: %s" % [m.name, "your bike is fine" if condition > 0.85 else "too small a job, try a garage"]
	elif perks[m.gives] - minute > m.lasts * 0.6: # it would add little, so save the money
		return "%s: still %s until %s" % [m.name, m.gives, clock_text(perks[m.gives])]
	if money < m.price:
		return "%s costs %s" % [m.name, cash(m.price)]
	return ""

func pay_meal(kind: String) -> void:
	money -= MENU[kind].price
	if MENU[kind].gives == "fix":
		day_log.repair += MENU[kind].price
	else:
		day_log.food += MENU[kind].price

func finish_meal(kind: String) -> void:
	var m: Dictionary = MENU[kind]
	if m.gives == "fix":
		var before := condition
		condition = maxf(condition, minf(PATCH_UP_TO, condition + PATCH))
		toast.emit("Patched up: bike +%d%%, now %d%%" % [roundi((condition - before) * 100.0), roundi(condition * 100.0)], GOOD)
		return
	perks[m.gives] = maxf(perks[m.gives], minute + m.lasts)
	toast.emit("%s: %s until %s" % [m.name, PERKS[m.gives], clock_text(perks[m.gives])], GOOD)

func shift_end() -> float:
	return SHIFT_END + up.stamina * 40.0

func live_traffic() -> bool:
	return up.phone >= 1

## How far off you know about a police officer, in metres.
func spot_range() -> float:
	return [32.0, 70.0, 120.0, 180.0][up.eyes]

## 0 while the bike is sound, up to 1 for a wreck: drives the smoke, shaking and pulling.
func wreck() -> float:
	return clampf((0.55 - condition) / 0.45, 0.0, 1.0)

func handover_time() -> float:
	return 2.0 - 0.5 * up.hands

func fuel_price() -> int:
	return int(ceil((1.0 - fuel) * (45.0 + 12.0 * up.tank)))

func repair_price() -> int:
	return int(ceil((1.0 - condition) * 110.0))

func burn(metres: float) -> void:
	fuel = maxf(0.0, fuel - metres / (4200.0 * (1.0 + 0.3 * up.tank)))

static func clock_text(m: float) -> String:
	return "%02d:%02d" % [int(m / 60.0) % 24, int(m) % 60]

static func cash(k: int) -> String:
	var s := str(absi(k))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if k < 0 else "") + s + out + "k"

# ------------------------------------------------------------- the day
func start_day() -> void:
	rng.seed = hash("hanoi%d" % day) + delivered_total
	minute = SHIFT_START
	cargo.clear()
	route.clear()
	offers.clear()
	streak = 0
	for k in perks:
		perks[k] = 0.0
	weather.roll(day)
	graph.roll_day(rng)
	day_log = {"fees": 0, "tips": 0, "fuel": 0, "repair": 0, "food": 0, "fines": 0, "drops": 0, "late": 0, "metres": 0.0, "failed": 0, "best_streak": 0}
	for w in CityData.WAREHOUSES:
		offers[w.id] = []
		for i in _stock_size():
			_restock_one(w)
	_restock_at = minute + 8.0
	running = true
	cargo_changed.emit()
	route_changed.emit()

func _stock_size() -> int:
	return 6 + level()

func tick(delta: float) -> void:
	if not running:
		return
	advance(delta * MIN_PER_SEC)

func advance(minutes: float) -> void:
	minute += minutes
	if minute >= _restock_at:
		_restock_at = minute + 8.0
		_restock()
	var end := shift_end()
	if minute >= end + OVERTIME or (minute >= end and cargo.is_empty()):
		running = false
		shift_over.emit()

func _restock() -> void:
	if minute > shift_end() - 45.0:
		return
	for w in CityData.WAREHOUSES:
		var list: Array = offers[w.id]
		for p in list.duplicate():
			if p.due - minute < p.direct * 1.25 + 4.0:
				list.erase(p)
		if list.size() < _stock_size():
			_restock_one(w)

func _restock_one(w: Dictionary) -> void:
	var pool := []
	for g in w.goods:
		if KINDS[g].lvl <= level():
			pool.append(g)
	if pool.is_empty():
		pool = ["parcel"]
	offers[w.id].append(make_parcel(pool[rng.randi() % pool.size()], w))

func poi(id: String) -> Dictionary:
	for p in city.pois:
		if p.id == id:
			return p
	return {}

## How far from a depot customers live, in metres. New couriers get short trips.
func reach() -> float:
	return 430.0 + 150.0 * level()

func _in_reach(id: String, from: Vector2) -> Array:
	var key := [id, level()]
	if not _reach_cache.has(key):
		var far := reach()
		_reach_cache[key] = city.addresses.filter(func(a):
			var d: float = a.stop.distance_to(from)
			return d > 90.0 and d < far)
	return _reach_cache[key]

func make_parcel(kind: String, w: Dictionary) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	var from := poi(w.id)
	var addr: Dictionary
	# Lean towards one district per batch, so good bundles exist.
	var pool := _in_reach(w.id, from.stop)
	var fav: int = pool[hash([int(minute / 90.0), w.id, day]) % pool.size()].district
	for i in 12:
		addr = pool[rng.randi() % pool.size()]
		if addr.district == fav or rng.randf() < 0.35:
			break
	if not _depot_times.has(w.id): # an average day without hotspots, so it never changes
		graph.weather = null
		_depot_times[w.id] = graph.explore({"edge": from.edge, "s": from.s}, 720.0, 0.9, false)
		graph.weather = weather
	var secs := graph.time_to(_depot_times[w.id], addr)
	var direct := secs * MIN_PER_SEC
	var metres := secs * 7.5
	var slots := rng.randi_range(k.slots[0], k.slots[1])
	var fee: float = k.fee + metres * 0.036 * (1.0 + k.fee / 60.0) + (slots - k.slots[0]) * 6
	fee *= rng.randf_range(0.9, 1.15) * (1.0 + 0.4 * weather.rain(minute) if raining else 1.0)
	var due: float = minute + direct * k.k + rng.randf_range(k.slack[0], k.slack[1])
	due += 20.0 * weather.water(minute + 30.0) # customers know the streets are under water
	due = minf(due, maxf(shift_end() - 5.0, minute + direct * 1.4 + 10.0))
	_next_id += 1
	return {"id": _next_id, "kind": kind, "name": k.names[rng.randi() % k.names.size()], "slots": slots,
		"kg": rng.randf_range(k.kg[0], k.kg[1]), "fee": int(round(fee)), "due": due, "direct": direct,
		"frag": k.frag, "cond": 1.0, "from": w.id, "edge": addr.edge, "s": addr.s, "stop": addr.stop,
		"door": addr.door, "out": addr.out, "label": addr.label, "district": addr.district}

# ------------------------------------------------------------- cargo + route
func can_load(p: Dictionary) -> bool:
	return used() + p.slots <= capacity()

func load_parcel(wid: String, p: Dictionary) -> bool:
	if not can_load(p):
		return false
	offers[wid].erase(p)
	cargo.append(p)
	route.append({"pkg": p.id})
	cargo_changed.emit()
	route_changed.emit()
	return true

func unload_parcel(p: Dictionary) -> void:
	cargo.erase(p)
	offers[p.from].append(p)
	_drop_stop({"pkg": p.id})
	cargo_changed.emit()

func _drop_stop(stop: Dictionary) -> void:
	for i in route.size():
		if route[i] == stop:
			route.remove_at(i)
			break
	route_changed.emit()

func toggle_poi(id: String) -> void:
	var s := {"poi": id}
	if route.has(s):
		_drop_stop(s)
	else:
		route.append(s)
		route_changed.emit()

func move_stop(from: int, to: int) -> void:
	if from < 0 or from >= route.size():
		return
	var s = route[from]
	route.remove_at(from)
	route.insert(clampi(to, 0, route.size()), s)
	route_changed.emit()

func parcel(id: int) -> Dictionary:
	for p in cargo:
		if p.id == id:
			return p
	return {}

func stop_loc(stop: Dictionary) -> Dictionary:
	return parcel(stop.pkg) if stop.has("pkg") else poi(stop.poi)

func stop_pos(stop: Dictionary) -> Vector2:
	return stop_loc(stop).stop

## Walks the route in order. Returns [{path, eta, dist}] per stop.
func simulate(from: Dictionary, stops: Array) -> Array:
	var out := []
	var at := from
	var m := minute
	for s in stops:
		var to := stop_loc(s)
		var x := graph.explore(at, m, pace(m), live_traffic())
		var path := graph.path_to(x, to)
		m += (path.time + 1.5) * MIN_PER_SEC
		out.append({"path": path, "eta": m, "dist": path.dist})
		m += (handover_time() if s.has("pkg") else 1.0) * MIN_PER_SEC
		at = {"edge": to.edge, "s": to.s}
	return out

## Orders the stops to keep deadlines first, then shortest time.
func optimise(from: Dictionary) -> void:
	var n := route.size()
	if n < 2:
		return
	var locs := [from]
	for s in route:
		locs.append(stop_loc(s))
	var t := []
	for a in locs:
		var x := graph.explore({"edge": a.edge, "s": a.s}, minute, pace(), live_traffic())
		var row := PackedFloat32Array()
		for b in locs:
			row.append((graph.time_to(x, b) + 1.5) * MIN_PER_SEC)
		t.append(row)
	var hand := handover_time() * MIN_PER_SEC
	var score := func(order: Array) -> float:
		var m := minute
		var late := 0.0
		var at := 0
		for i in order:
			m += t[at][i]
			var s: Dictionary = route[i - 1]
			if s.has("pkg"):
				late += maxf(0.0, m - locs[i].due + 4.0)
				m += hand
			at = i
		return (m - minute) + late * 6.0
	var best := []
	var left := range(1, n + 1)
	var cur := 0
	while not left.is_empty():
		var pick: int = left[0]
		for i in left:
			if t[cur][i] < t[cur][pick]:
				pick = i
		best.append(pick)
		left.erase(pick)
		cur = pick
	var best_score: float = score.call(best)
	# also start from the order the player already has, so the result is never worse
	var own := range(1, n + 1)
	if score.call(own) < best_score:
		best = own
		best_score = score.call(own)
	var improved := true
	var rounds := 0
	while improved and rounds < 12:
		improved = false
		rounds += 1
		for i in n:
			for j in n:
				if i == j:
					continue
				var a := best.duplicate()
				var v = a.pop_at(i)
				a.insert(j, v)
				var sa: float = score.call(a)
				if sa < best_score - 0.01:
					best = a
					best_score = sa
					improved = true
				if j > i:
					var b := best.duplicate()
					var seg := b.slice(i, j + 1)
					seg.reverse()
					for k in seg.size():
						b[i + k] = seg[k]
					var sb: float = score.call(b)
					if sb < best_score - 0.01:
						best = b
						best_score = sb
						improved = true
	var ordered := []
	for i in best:
		ordered.append(route[i - 1])
	route = ordered
	route_changed.emit()

# ------------------------------------------------------------- outcomes
func deliver(p: Dictionary) -> Dictionary:
	var late: float = maxf(0.0, minute - p.due)
	streak = streak + 1 if late <= 0.0 else 0
	var fee: float = p.fee * lerpf(0.35, 1.0, p.cond)
	var tip := 0.0
	var stars := 5.0
	if late > 0.0:
		fee *= clampf(0.75 - late / 160.0, 0.3, 0.75)
		stars = clampf(3.6 - late / 25.0, 1.0, 3.6)
		day_log.late += 1
	else:
		tip = fee * (0.08 * up.service + (0.1 if has_perk("full") else 0.0) + minf(0.05 * (streak - 1), 0.4) + maxf(0.0, rating - 4.0) * 0.12)
	stars = maxf(1.0, stars - (1.0 - p.cond) * 3.0)
	rating = lerpf(rating, stars, 0.09)
	var before := level()
	delivered_total += 1
	money += int(round(fee)) + int(round(tip))
	day_log.fees += int(round(fee))
	day_log.tips += int(round(tip))
	day_log.drops += 1
	day_log.best_streak = maxi(day_log.best_streak, streak)
	cargo.erase(p)
	_drop_stop({"pkg": p.id})
	cargo_changed.emit()
	var gain := int(round(fee)) + int(round(tip))
	if late > 0.0:
		toast.emit("+%s  late by %d min" % [cash(gain), ceili(late)], BAD)
	else:
		toast.emit("+%s  on time%s" % [cash(gain), "  streak x%d" % streak if streak > 1 else ""], GOOD)
	if level() > before:
		toast.emit("Rank up: %s! New goods at the warehouses" % LEVELS[level()][1], INFO)
	return {"gain": gain, "late": late}

## Knock the bike and shake the cargo. force is impact speed in m/s.
func hurt(force: float) -> void:
	condition = maxf(0.0, condition - force * 0.006)
	for p in cargo:
		if p.frag > 0.0:
			p.cond = maxf(0.0, p.cond - force * 0.028 * p.frag * (1.0 - 0.25 * up.susp))

const FALL_BIKE := [0.15, 0.022]   ## share of the bike a fall costs: fixed, plus per unit of force
const FALL_CARGO := 0.07           ## damage to a fully fragile parcel per unit of force
const FALL_STURDY := 0.2           ## how fragile ordinary parcels count as in a fall

## Coming off the bike. Far worse than a knock: it wrecks the bike and every
## parcel takes some of it.
func fall(force: float) -> void:
	var was := condition
	condition = maxf(0.0, condition - FALL_BIKE[0] - force * FALL_BIKE[1])
	for p in cargo:
		p.cond = maxf(0.0, p.cond - force * FALL_CARGO * maxf(p.frag, FALL_STURDY) * (1.0 - 0.25 * up.susp))
	toast.emit("You fell!  Bike -%d%%%s" % [roundi((was - condition) * 100.0), "" if cargo.is_empty() else ", cargo damaged"], BAD)

## Takes money but never leaves you owing for it, nor wipes out what you owe already.
func _charge(amount: int) -> void:
	money = maxi(mini(money, 0), money - amount)

## Police fines are owed even when you cannot pay: they can take your money below zero.
func fine(amount: int, why: String, owed := false) -> void:
	if owed:
		money -= amount
	else:
		_charge(amount)
	day_log.fines += amount
	toast.emit("-%s  %s" % [cash(amount), why], BAD)
	if money < 0:
		toast.emit("You owe %s: deliveries pay it off" % cash(-money), BAD)

func refuel() -> bool:
	var price := fuel_price()
	if price <= 0:
		return false
	if money <= 0: # broke: enough on credit to keep earning
		if fuel >= 0.2:
			return false
		var owed := ceili(price * (0.3 - fuel) / (1.0 - fuel))
		fuel = 0.3
		money -= owed
		day_log.fuel += owed
		toast.emit("A little fuel on credit  -%s" % cash(owed), INFO)
		return true
	var paid := mini(price, money)
	fuel += (1.0 - fuel) * float(paid) / price
	money -= paid
	day_log.fuel += paid
	toast.emit("Filled up  -%s" % cash(paid), INFO)
	return true

func repair() -> bool:
	var price := repair_price()
	if price <= 0 or money <= 0:
		return false
	var paid := mini(price, money) # short of cash: fix what you can afford
	condition = 1.0 if paid == price else condition + (1.0 - condition) * float(paid) / price
	money -= paid
	day_log.repair += paid
	return true

func upgrade_cost(id: String) -> int:
	var c: Array = UPGRADES[id].cost
	return c[up[id]] if up[id] < c.size() else -1

func buy(id: String) -> bool:
	var c := upgrade_cost(id)
	if c < 0 or money < c:
		return false
	money -= c
	up[id] += 1
	cargo_changed.emit()
	return true

func buy_company() -> bool:
	if won or money < GOAL:
		return false
	money -= GOAL
	won = true
	return true

## Settles the shift: failed parcels, rent, and a free top-up trickle so nobody is stranded.
func close_day() -> Dictionary:
	running = false
	for p in cargo:
		var penalty := int(p.fee * 0.4)
		day_log.failed += 1
		day_log.fines += penalty
		_charge(penalty)
		rating = lerpf(rating, 1.0, 0.09)
	cargo.clear()
	route.clear()
	day_log.rent = RENT
	_charge(RENT)
	day += 1
	fuel = maxf(fuel, 0.5)
	condition = maxf(condition, 0.5)
	save_game()
	return day_log

# ------------------------------------------------------------- persistence
func save_game() -> void:
	if not saving:
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": 1, "money": money, "day": day, "rating": rating, "total": delivered_total,
			"up": up, "fuel": fuel, "condition": condition, "won": won}))

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not d is Dictionary or not d.has("money"):
		return false
	reset()
	money = int(d.money)
	day = int(d.day)
	rating = float(d.rating)
	delivered_total = int(d.total)
	fuel = float(d.fuel)
	condition = float(d.condition)
	won = bool(d.won)
	for k in d.up:
		if up.has(k):
			up[k] = clampi(int(d.up[k]), 0, UPGRADES[k].cost.size())
	return true
