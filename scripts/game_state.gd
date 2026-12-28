extends Node
## Autoload "GS": money, clock, parcels, route plan, upgrades and saving.

signal toast(text: String, color: Color)
signal cargo_changed
var alerts := true                 ## the phone tells you about jobs: rides close by and special parcels
signal route_changed
signal shift_over
signal dawn                          ## 06:00 while still out: a new date begins

const MIN_PER_SEC := 1.0           ## game minutes per real second
const DAY := 1440.0
const MORNING := 420.0             ## 07:00, when a day normally starts
const EVENING := 1080.0            ## 18:00, for those who sleep in to work the night
const NIGHT_START := 1260.0        ## 21:00: from here until dawn it is dark, empty and better paid
const DAWN := 1800.0               ## 06:00 the next morning
const SLEEP := 540.0               ## minutes between going to bed and setting out again
const STAMINA_RANGE := 5000.0      ## metres you can ride on a night's sleep
const START_MONEY := 80
const GROGGY := 0.6                ## stamina you start with after passing out in the street
const NIGHT_PAY := 1.5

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
	# the odd ones: special jobs, a festival order, and a passenger. rule: what they cannot stand
	"cake":        {"slots": [4, 4], "kg": [5, 8], "fee": 105, "k": 2.4, "slack": [170, 260], "frag": 1.2, "lvl": 0, "tag": "SPECIAL", "col": "ffc4dc", "names": ["Wedding cake"], "special": true, "rule": "gentle bends"},
	"fish":        {"slots": [3, 3], "kg": [9, 14], "fee": 85, "k": 2.2, "slack": [150, 230], "frag": 0.7, "lvl": 0, "tag": "SPECIAL", "col": "6fd0e8", "names": ["Live carp", "Goldfish tank"], "special": true, "rule": "brake softly"},
	"peach":       {"slots": [5, 5], "kg": [10, 15], "fee": 100, "k": 2.6, "slack": [170, 260], "frag": 0.6, "lvl": 0, "tag": "SPECIAL", "col": "ff8fb8", "names": ["Peach tree"], "special": true, "rule": "under 36 km/h", "wide": 0.72},
	"fridge":      {"slots": [10, 10], "kg": [48, 60], "fee": 170, "k": 2.8, "slack": [180, 280], "frag": 0.3, "lvl": 1, "tag": "SPECIAL", "col": "e4ebee", "names": ["Family fridge"], "special": true, "rule": "slow in bends", "wide": 0.86},
	"mooncake":    {"slots": [1, 2], "kg": [1, 3], "fee": 44, "k": 1.9, "slack": [80, 150], "frag": 0.4, "lvl": 0, "tag": "MOONCAKE", "col": "e8b04a", "names": ["Mooncake box", "Mooncake gift set"], "special": true},
	"fare":        {"slots": [0, 0], "kg": [18, 28], "fee": 12, "k": 1.9, "slack": [0, 0], "frag": 0.7, "lvl": 0, "tag": "RIDER", "col": "56c8ff", "names": ["Passenger"], "special": true},
}
const JOBS := ["cake", "fish", "peach", "fridge"]   ## turn up at a depot now and then, one at a time

const LEVELS := [[0, "Rookie"], [15, "Regular"], [45, "Pro"], [90, "Street Ace"], [160, "Hanoi Legend"]]

## What you can train, at a gym or a sports club (Gear.GYMS), whatever you ride. Costs in thousand dong, one per level.
const UPGRADES := {
	"stamina":  {"name": "Stamina", "desc": "Ride 20% further a day", "cost": [200, 500, 1000]},
	"strength": {"name": "Strength", "desc": "Heavy loads slow you less", "cost": [110, 280, 600]},
	"reflex":   {"name": "Street reflexes", "desc": "Fall less, up sooner", "cost": [120, 300, 650]},
	"hands":    {"name": "Quick hands", "desc": "Hand over faster", "cost": [90, 220, 480]},
	"core":     {"name": "Balance", "desc": "Heavy loads tip you less", "cost": [100, 260, 560]},
	"tumble":   {"name": "Falling well", "desc": "Falls break less", "cost": [120, 300, 620]},
	"calm":     {"name": "Smooth riding", "desc": "Passengers stay calmer", "cost": [130, 320, 680]},
	"rest":     {"name": "Yoga", "desc": "Steadier when tired", "cost": [90, 230, 500]},
}

## The bikes. speed: m/s, pull: acceleration, grip: tyres and brakes, slots: cargo,
## carry: kg that would weigh it right down, range: metres on a tank, fill: price of one,
## soft: share of a knock that reaches fragile cargo, tough: share the bike itself takes,
## nimble: how quickly it turns. Each part gives its numbers once per level.
const BIKES := {
	"co50": {"name": "Cò 50", "desc": "Grandad's old moped", "price": 0,
		"speed": 14.0, "pull": 5.2, "grip": 0.0, "slots": 6, "carry": 130.0, "range": 4200.0, "fill": 45.0, "soft": 1.0, "tough": 1.0, "nimble": 1.0,
		"parts": [
			{"name": "Rebuilt engine", "icon": "engine", "desc": "Faster, pulls harder", "cost": [120, 300], "gives": {"speed": 1.2, "pull": 0.8}},
			{"name": "Bigger rack", "icon": "box", "desc": "+3 cargo slots", "cost": [120, 280], "gives": {"slots": 3}},
			{"name": "New tyres", "icon": "tires", "desc": "Grip and brakes", "cost": [100], "gives": {"grip": 1.0}}]},
	"song110": {"name": "Sóng 110", "desc": "Does a bit of everything", "price": 900,
		"speed": 17.0, "pull": 6.4, "grip": 1.0, "slots": 9, "carry": 145.0, "range": 6500.0, "fill": 50.0, "soft": 0.9, "tough": 0.85, "nimble": 1.0,
		"parts": [
			{"name": "Bigger cylinder", "icon": "engine", "desc": "Faster, pulls harder", "cost": [350, 700], "gives": {"speed": 1.3, "pull": 0.8}},
			{"name": "Delivery box", "icon": "box", "desc": "+4 cargo slots", "cost": [350, 750], "gives": {"slots": 4}},
			{"name": "Grippy tyres", "icon": "tires", "desc": "Grip and brakes", "cost": [300], "gives": {"grip": 1.0}}]},
	"lua125": {"name": "Lụa 125", "desc": "Smooth scooter, kind to vases", "price": 1500,
		"speed": 17.5, "pull": 6.8, "grip": 2.0, "slots": 8, "carry": 140.0, "range": 5600.0, "fill": 55.0, "soft": 0.5, "tough": 1.0, "nimble": 1.15,
		"parts": [
			{"name": "Air shocks", "icon": "susp", "desc": "Fragile cargo safer", "cost": [300, 600], "gives": {"soft": -0.18}},
			{"name": "Seat locker", "icon": "box", "desc": "+4 cargo slots", "cost": [400, 800], "gives": {"slots": 4}},
			{"name": "Racing belt", "icon": "engine", "desc": "Faster, pulls harder", "cost": [500], "gives": {"speed": 1.4, "pull": 0.9}}]},
	"dien": {"name": "Điện E1", "desc": "Electric: quick, quiet, cheap to run", "price": 1900, "electric": true,
		"speed": 17.0, "pull": 9.0, "grip": 1.0, "slots": 8, "carry": 135.0, "range": 3400.0, "fill": 14.0, "soft": 0.85, "tough": 1.0, "nimble": 1.1,
		"parts": [
			{"name": "Battery pack", "icon": "tank", "desc": "Goes 1.4 km further", "cost": [300, 650], "gives": {"range": 1400.0}},
			{"name": "Hub motor", "icon": "engine", "desc": "Faster, pulls harder", "cost": [500, 900], "gives": {"speed": 1.4, "pull": 0.8}},
			{"name": "Side bags", "icon": "box", "desc": "+4 cargo slots", "cost": [450], "gives": {"slots": 4}}]},
	"trau150": {"name": "Trâu 150", "desc": "Workhorse: slow, carries a houseful", "price": 2400,
		"speed": 15.5, "pull": 6.2, "grip": 1.0, "slots": 18, "carry": 260.0, "range": 6500.0, "fill": 70.0, "soft": 0.85, "tough": 0.65, "nimble": 0.85,
		"parts": [
			{"name": "Steel panniers", "icon": "box", "desc": "+4 cargo slots", "cost": [600, 1100], "gives": {"slots": 4}},
			{"name": "Welded frame", "icon": "frame", "desc": "Heavy loads slow it less", "cost": [500], "gives": {"carry": 80.0}},
			{"name": "Low gears", "icon": "engine", "desc": "Faster, pulls harder", "cost": [600, 1000], "gives": {"speed": 1.3, "pull": 0.9}}]},
	"gio155": {"name": "Gió 155", "desc": "The fastest thing in the alley", "price": 3200,
		"speed": 20.5, "pull": 9.2, "grip": 3.0, "slots": 7, "carry": 115.0, "range": 5200.0, "fill": 65.0, "soft": 1.0, "tough": 1.1, "nimble": 1.1,
		"parts": [
			{"name": "Race tuning", "icon": "engine", "desc": "Faster, pulls harder", "cost": [900, 1500], "gives": {"speed": 1.2, "pull": 0.7}},
			{"name": "Tail box", "icon": "box", "desc": "+3 cargo slots", "cost": [500, 900], "gives": {"slots": 3}},
			{"name": "Soft slicks", "icon": "tires", "desc": "Grip and brakes", "cost": [500], "gives": {"grip": 1.0}}]},
}
const FIRST_BIKE := "co50"
## What the old bike upgrades cost, to pay back anyone whose save still has them.
const RETIRED := {"engine": [150, 340, 700, 1300, 2200], "tires": [100, 240, 520, 1000], "tank": [80, 200, 440], "susp": [110, 280, 600],
	"box": [160, 380, 760, 1400, 2300], "frame": [120, 320, 700], "service": [150, 380, 800], "eyes": [90, 210, 450]}
## Pavement food: price, game minutes it takes, what it does and for how many minutes.
const MENU := {
	"pho":           {"name": "Phở", "price": 30, "takes": 12.0, "gives": "full", "lasts": 480.0},
	"banh_mi_stand": {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 240.0},
	"banh_mi":       {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 240.0},
	"cafe":          {"name": "Cà phê", "price": 15, "takes": 5.0, "gives": "awake", "lasts": 300.0},
	"alley_cafe":    {"name": "Cà phê", "price": 15, "takes": 5.0, "gives": "awake", "lasts": 300.0},
	"alley_food":    {"name": "Bún chả", "price": 25, "takes": 10.0, "gives": "full", "lasts": 400.0},
	"alley_banh_mi": {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 240.0},
	"tra_da":        {"name": "Trà đá", "price": 4, "takes": 2.0, "gives": "awake", "lasts": 180.0},
	"sua_xe":        {"name": "Sửa xe", "price": 25, "takes": 10.0, "gives": "fix", "lasts": 0.0}, # not food: patches the bike
	"xang_le":       {"name": "Xăng lẻ", "price": 0, "takes": 3.0, "gives": "gas", "lasts": 0.0}, # petrol by the bottle, see price_of
}
const PATCH := 0.2             ## what a pavement mechanic puts back
const PATCH_UP_TO := 0.6       ## and as good as they can get it; the rest takes a garage
const AWAKE_SAVES := 0.25       ## how much slower coffee and tea make you tire
const PERKS := {"full": "fewer falls, +10% tips", "awake": "+10% speed, -25% stamina use", "fix": "bike +20%, up to 60%"}

var slots := ["user://save.json", "user://save_2.json", "user://save_3.json"] ## one file per career
var slot := 0                      ## the career being played
var save_path: String = slots[0]
var money := START_MONEY
var day := 1
var minute := MORNING
var energy := 1.0                  ## stamina: 1 rested, 0 and you pass out
var groggy := false                ## passed out last time: today starts short of stamina
var bed := CityData.FIRST_HOME     ## where you slept last, see CityData.HOMES: the day starts there, and how good it is decides how far today takes you
var gear := {}                     ## what you own of Gear.ITEMS: id -> true
var worn := {"hat": "", "watch": "", "phone": "", "clothes": ""}   ## and which of it you use
var homes := {}                    ## the places you have bought: id -> true
var near_bed := CityData.FIRST_HOME ## the nearest place where you can sleep tonight: yours, or one whose rent you have on you
var near_own := CityData.FIRST_HOME ## and the nearest that is yours
var bed_dist := 0.0                ## metres to near_bed. All three are kept up to date by main
var dawns := 0                     ## nights worked through without sleep
var rating := 4.5
var delivered_total := 0
var up := {}
var bike := FIRST_BIKE             ## the one being ridden
var owned := {}                    ## bike -> {lv: level of each part, fuel, condition}; the last two only while parked
var refund := 0                    ## paid back for upgrades that no longer exist
var fuel := 1.0
var condition := 1.0
var weather := Weather.new()
var raining: bool:                 ## enough to raise fees
	get: return weather.rain(minute) > 0.3
var won := false                   ## your company is the biggest in town
var company := Company.new()
var night: bool:                   ## out after dark
	get: return minute >= NIGHT_START
var wake := MORNING                ## when the next day starts
var events: Array = []             ## what is on today, see Calendar

var perks := {"full": 0.0, "awake": 0.0}  ## clock time each one wears off
var bites := {}                    ## perk -> [what gave it, minutes it had left just after]
var cargo: Array = []              ## parcels on the bike
var offers := {}                   ## warehouse id -> parcels
var route: Array = []              ## stops: {"pkg": id} or {"poi": id}
var streak := 0
var day_log := {}
var bank := Bank.new()
var news := News.new()             ## today's paper, with its offers
var here := ""                    ## the place you stand at, for what it has on offer
var graph: RoadGraph
var city: CityBuilder
var rng := RandomNumberGenerator.new()
var _next_id := 1
var _restock_at := 0.0
var _job_at := 0.0                   ## clock time the next special job comes in
var running := false
var saving := true                 ## tests switch this off

func _ready() -> void:
	reset()

func reset() -> void:
	money = START_MONEY
	day = 1
	rating = 4.5
	delivered_total = 0
	won = false
	company = Company.new()
	bank = Bank.new()
	wake = MORNING
	energy = 1.0
	groggy = false
	bed = CityData.FIRST_HOME
	near_bed = bed
	near_own = bed
	homes = {}
	gear = {}
	for s in Gear.SLOTS:
		worn[s] = ""
	events = []
	fuel = 1.0
	condition = 1.0
	refund = 0
	bike = FIRST_BIKE
	owned = {FIRST_BIKE: _new_bike(FIRST_BIKE)}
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

func _new_bike(id: String) -> Dictionary:
	var lv := []
	lv.resize(BIKES[id].parts.size())
	lv.fill(0)
	return {"lv": lv, "fuel": 1.0, "condition": 1.0}

## One of the numbers in BIKES, with the parts fitted.
func stat(what: String, id := bike) -> float:
	var v: float = BIKES[id][what]
	if owned.has(id):
		for i in BIKES[id].parts.size():
			v += BIKES[id].parts[i].gives.get(what, 0.0) * owned[id].lv[i]
	return v

func electric() -> bool:
	return BIKES[bike].has("electric")

func capacity() -> int:
	return int(stat("slots"))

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

## What the load feels like once you have trained for it.
func felt_kg() -> float:
	return load_kg() * (1.0 - 0.1 * up.strength - boon("lift"))

func load_drag() -> float: ## 0 = empty, 0.5 = badly overloaded
	return clampf(felt_kg() / stat("carry"), 0.0, 0.5)

## 0 while the load is easy to handle, 1 when it is so heavy that a sharp turn tips the bike.
func top_heavy() -> float:
	return smoothstep(0.1, 0.5, felt_kg() / stat("carry")) * (1.0 - 0.2 * up.core)

const PLAIN_WIDTH := [0.25, 0.31, 0.55, 0.55, 0.55, 0.55]   ## half width of each empty rack, panniers and all

## Half the width of the bike with its load, in metres. Bulky parcels lie across the
## rack and stick out on both sides, the bigger the further.
func girth() -> float:
	var w: float = PLAIN_WIDTH[Models.rack_size(capacity())]
	for p in cargo:
		if p.get("kind", "") == "bulky":
			w = maxf(w, 0.32 + 0.1 * p.slots)
		w = maxf(w, KINDS.get(p.get("kind", ""), {}).get("wide", 0.0))
	return w

func top_speed() -> float:
	return stat("speed") * (1.0 - 0.45 * load_drag()) * lerpf(0.55, 1.0, condition) * (1.1 if has_perk("awake") else 1.0) * (0.7 if energy <= 0.0 else 1.0)

## How the planner scales road speeds for this bike.
func pace(at := minute) -> float:
	return clampf(0.86 + (0.06 if at < perks.awake else 0.0) + (stat("speed") - 14.0) * 0.041 - 0.3 * load_drag(), 0.6, 1.3)

func has_perk(id: String) -> bool:
	return minute < perks[id]

## The hardest knock you can take without coming off.
func balance() -> float:
	return 7.2 + 1.7 * up.reflex + boon("balance") + (2.0 if has_perk("full") else 0.0)

## Why a stall will not serve you, or "" when it will.
const BOTTLE := 0.3                ## share of the tank a street seller pours in
const BOTTLE_DEAR := 1.7           ## and how much more it costs than at the pump

## `at`: where the stall stands, for the one with an offer in the paper.
func price_of(kind: String, at := Vector2.INF) -> int:
	return ceili(stat("fill") * BOTTLE * BOTTLE_DEAR) if MENU[kind].gives == "gas" else news.meal(int(MENU[kind].price), at)

func no_sale(kind: String, at := Vector2.INF) -> String:
	var m: Dictionary = MENU[kind]
	if m.gives == "fix":
		if condition > PATCH_UP_TO - 0.02:
			return "%s: %s" % [m.name, "your bike is fine" if condition > 0.85 else "too small a job, try a garage"]
	elif m.gives == "gas":
		if electric():
			return "%s: no use, your bike is electric" % m.name
		if fuel > 1.0 - BOTTLE:
			return "%s: your tank is full enough" % m.name
	elif perks[m.gives] - minute > m.lasts * 0.6: # it would add little, so save the money
		return "%s: still %s until %s" % [m.name, m.gives, clock_text(perks[m.gives])]
	if money < price_of(kind, at):
		return "%s costs %s" % [m.name, cash(price_of(kind, at))]
	return ""

func pay_meal(kind: String, at := Vector2.INF) -> void:
	var price := price_of(kind, at)
	money -= price
	if MENU[kind].gives == "fix":
		day_log.repair += price
	elif MENU[kind].gives == "gas":
		day_log.fuel += price
	else:
		day_log.food += price

func finish_meal(kind: String) -> void:
	var m: Dictionary = MENU[kind]
	if m.gives == "fix":
		var before := condition
		condition = maxf(condition, minf(PATCH_UP_TO, condition + PATCH))
		toast.emit("Patched up: bike +%d%%, now %d%%" % [roundi((condition - before) * 100.0), roundi(condition * 100.0)], GOOD)
		return
	if m.gives == "gas":
		fuel = minf(1.0, fuel + BOTTLE)
		toast.emit("A few bottles in the tank: %d%%" % roundi(fuel * 100.0), GOOD)
		return
	if minute + m.lasts > perks[m.gives]:
		perks[m.gives] = minute + m.lasts
		bites[m.gives] = [kind, m.lasts]
	toast.emit("%s: %s until %s" % [m.name, PERKS[m.gives], clock_text(perks[m.gives])], GOOD)

## Share of a day's stamina it takes to ride this far with what is on the bike. Coffee and tea make it less.
func effort(metres: float, awake := has_perk("awake")) -> float:
	return metres / (STAMINA_RANGE * CityData.home(bed).rest * (1.0 + 0.2 * up.stamina + boon("stamina"))) * (1.0 + 0.5 * load_drag()) * (1.0 - AWAKE_SAVES if awake else 1.0)

const LAST_BAR := 0.1               ## the last tenth of fuel and stamina
const LAST_BAR_USE := 0.6         ## goes this much slower than the rest

## What is left of a tank, or of your strength, after using `by`.
static func drain(level: float, by: float) -> float:
	var above := maxf(0.0, level - LAST_BAR)
	if by <= above:
		return level - by
	return maxf(0.0, level - above - (by - above) * LAST_BAR_USE)

func tire(metres: float) -> void:
	var was := energy
	energy = drain(energy, effort(metres))
	if was > 0.2 and energy <= 0.2:
		toast.emit("Getting tired: find a place to sleep", BAD)
	elif was > 0.07 and energy <= 0.07:
		toast.emit("You can hardly keep your eyes open!", BAD)

## Stamina it takes to get to the nearest bed from here, with a little to spare for the odd detour. Coffee may wear off on the way, so it does not count.
func bed_need() -> float:
	return effort(bed_dist, false) * 1.15 + 0.02

## Whether it is time to look for a bed.
func should_sleep() -> bool:
	return running and energy < bed_need() + 0.08

# ------------------------------------------------------------- where you sleep
## Somewhere you never pay for: bought, or the free first room.
func mine(id: String) -> bool:
	return homes.has(id) or CityData.home(id).rent == 0

func rent(id: String) -> int:
	return 0 if mine(id) else CityData.home(id).rent

func can_sleep(id: String) -> bool:
	return money >= rent(id)

## Pays for the night, if it is not yours, and that is the end of the day.
func sleep_at(id: String) -> bool:
	if not running or not can_sleep(id):
		return false
	money -= rent(id)
	day_log.rent += rent(id)
	bed = id
	end_day()
	return true

func can_buy(id: String) -> bool:
	return not mine(id) and money >= CityData.home(id).price

func buy_home(id: String) -> bool:
	if not can_buy(id):
		return false
	money -= CityData.home(id).price
	homes[id] = true
	return true

## 0 fine, 1 dropping off: once stamina runs low. Coffee holds it back.
func tired() -> float:
	return (1.0 - smoothstep(0.0, 0.2, energy)) * (0.3 if has_perk("awake") else 1.0) * (1.0 - 0.2 * up.rest)

## What the hour, the weather and the calendar add to every fee.
func fee_factor() -> float:
	return (1.0 + 0.4 * weather.rain(minute) if raining else 1.0) * (NIGHT_PAY if night else 1.0) * (1.3 if "rush" in events else 1.0)

func live_traffic() -> bool:
	return boon("jams") > 0.0

## How far off you know about a police officer, in metres.
func spot_range() -> float:
	return 32.0 + boon("spot")

## The map shows today's police junctions.
func knows_police() -> bool:
	return boon("police") > 0.0

## What everything you wear adds up to for one of the effects in Gear.ITEMS.
func boon(what: String) -> float:
	var sum := 0.0
	for id: String in worn.values():
		if id != "":
			sum += Gear.ITEMS[id].gives.get(what, 0.0)
	return sum

func gear_price(id: String) -> int:
	return news.price(Gear.ITEMS[id].price, "gear", here)

func buy_gear(id: String) -> bool:
	if gear.has(id) or money < gear_price(id):
		return false
	money -= gear_price(id)
	gear[id] = true
	worn[Gear.ITEMS[id].slot] = id
	cargo_changed.emit() # you look different now
	return true

## Puts on something you own, or takes it off again.
func wear(id: String) -> void:
	if gear.has(id):
		var slot: String = Gear.ITEMS[id].slot
		worn[slot] = "" if worn[slot] == id else id
		cargo_changed.emit()

## 0 while the bike is sound, up to 1 for a wreck: how much it smokes and rattles.
func wreck() -> float:
	return clampf((0.55 - condition) / 0.45, 0.0, 1.0)

## How hard it is to handle: nothing above a fifth of its health, all of it only at zero.
func unruly() -> float:
	return pow(clampf(1.0 - condition / 0.2, 0.0, 1.0), 2.0)

func handover_time() -> float:
	return 2.0 - 0.5 * up.hands

func fuel_price() -> int:
	return news.price(int(ceil((1.0 - fuel) * stat("fill"))), "fuel", here)

func repair_price() -> int:
	return news.price(int(ceil((1.0 - condition) * 110.0)), "repair", here)

func burn(metres: float) -> void:
	fuel = drain(fuel, metres / stat("range"))

static func clock_text(m: float) -> String:
	return "%02d:%02d" % [int(m / 60.0) % 24, int(m) % 60]

## A price to pay.
static func tag(k: int) -> String:
	return cash(k) if k > 0 else "free"

static func cash(k: int) -> String:
	var s := str(absi(k))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if k < 0 else "") + s + out + "k"

# ------------------------------------------------------------- the day
func start_day(evening := false) -> void:
	rng.seed = hash("hanoi%d" % day) + delivered_total
	minute = maxf(wake, EVENING) if evening else wake
	wake = MORNING
	energy = GROGGY if groggy else 1.0
	if groggy:
		toast.emit("Your whole body aches from passing out: only %d%% stamina today" % roundi(GROGGY * 100.0), BAD)
	groggy = false
	dawns = 0
	events = Calendar.on(day)
	cargo.clear()
	route.clear()
	pickups.clear()
	offers.clear()
	streak = 0
	for k in perks:
		perks[k] = 0.0
	bites.clear()
	weather.roll(day)
	graph.roll_day(rng)
	news.roll(day, events)
	graph.set_events(events, news.gather)
	day_log = {"fees": 0, "tips": 0, "fuel": 0, "repair": 0, "food": 0, "fines": 0, "drops": 0, "late": 0, "metres": 0.0, "failed": 0, "best_streak": 0, "rent": 0, "company": 0, "bank": 0, "passed_out": false}
	for w in CityData.WAREHOUSES:
		offers[w.id] = []
		for i in _stock_size():
			_restock_one(w)
	_restock_at = minute + 8.0
	_job_at = minute + 25.0
	running = true
	cargo_changed.emit()
	route_changed.emit()
	if refund > 0:
		toast.emit("New bikes at the garage! %s back for your old upgrades" % cash(refund), GOOD)
		refund = 0

func _stock_size() -> int:
	return 6 + level() + (3 if "rush" in events else 0)

func tick(delta: float) -> void:
	if not running:
		return
	advance(delta * MIN_PER_SEC)

func advance(minutes: float) -> void:
	minute += minutes
	if minute >= _restock_at:
		_restock_at = minute + 8.0
		_restock()
	if minute >= _job_at:
		_job_at = minute + 190.0
		special_job()
	company.work(minute)
	while minute >= DAWN:
		_new_date()
	if energy <= 0.0:
		pass_out()

## Too far from a bed: somebody carries you to the nearest place of your own, and tomorrow you feel it.
func pass_out() -> void:
	if running:
		groggy = true
		day_log.passed_out = true
		bed = near_own if mine(near_own) else CityData.FIRST_HOME
		end_day()

## There is no closing time: the day is over when you go to bed, or pass out.
func end_day() -> void:
	if running:
		running = false
		shift_over.emit()

## Still out at 06:00: the calendar turns, and you are as tired as before.
func _new_date() -> void:
	day_log.company += company.settle(day + 1)
	day += 1
	dawns += 1
	minute -= DAY
	_restock_at -= DAY
	_job_at -= DAY
	for k in perks:
		perks[k] -= DAY
	for p in cargo:
		p.due -= DAY
	for w in offers:
		for p in offers[w]:
			p.due -= DAY
	day_log.bank += bank.settle()
	events = Calendar.on(day)
	var was := weather.kind(minute + DAY)
	var standing := weather.water(minute + DAY)
	weather.roll(day)
	weather.carry_on(was, minute, standing)
	graph.roll_day(rng)
	news.roll(day, events)
	graph.set_events(events, news.gather)
	dawn.emit()

func _restock() -> void:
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
	if "midautumn" in events and rng.randf() < 0.35:
		pool = ["mooncake"]
	elif night and rng.randf() < 0.45 or minute > Calendar.KICK_OFF and "football" in events and rng.randf() < 0.4: # hungry people
		pool = ["food"]
	offers[w.id].append(make_parcel(pool[rng.randi() % pool.size()], w))

## An odd, well-paid thing to move turns up at one of the depots.
func special_job(kind := "") -> Dictionary:
	var pool := JOBS.filter(func(k): return KINDS[k].slots[1] <= capacity() and KINDS[k].lvl <= level() and (k != "peach" or "rush" in events or rng.randf() < 0.4))
	if "rush" in events and "peach" in pool:
		pool = ["peach"]
	if kind == "":
		kind = pool[rng.randi() % pool.size()] if pool.size() else ""
	if kind == "":
		return {}
	var depots := CityData.WAREHOUSES.filter(func(d): return depot_open(d.id) and depot_open(d.id, minute + 60.0)) # time to get there
	if depots.is_empty():
		return {}
	var w: Dictionary = depots[rng.randi() % depots.size()]
	var p := make_parcel(kind, w)
	offers[w.id].append(p)
	if alerts:
		toast.emit("Special job at %s: %s, %s" % [w.name, p.name.to_lower(), cash(p.fee)], INFO)
	return p

const LATE := 1260.0                ## 21:00: most warehouses close
const LAST := 1440.0                ## midnight: so do the rest, until 06:00
const LATE_DEPOTS := ["longbien", "quangan", "ga"] ## the ones that work until then

func depot_open(wid: String, at := minute) -> bool:
	if at < LATE or at >= DAWN:
		return true
	if at >= LAST:
		return false
	var late := CityData.WAREHOUSES.filter(func(w): return w.id in LATE_DEPOTS)
	if late.is_empty(): # a map of your own without any of them
		late = CityData.WAREHOUSES.slice(0, LATE_DEPOTS.size())
	return late.any(func(w): return w.id == wid)

func has_job(wid: String) -> bool:
	return depot_open(wid) and offers.get(wid, []).any(func(p): return p.kind in JOBS)

## Whoever is on the back seat, or {}.
func passenger() -> Dictionary:
	for p in cargo:
		if p.get("kind", "") == "fare":
			return p
	return {}

func take_passenger(who: String, temper: String, look: int, to: Dictionary, fee: int, direct: float, rush: float, trip := "", legs := []) -> void:
	_next_id += 1
	var spare := direct * (rush - 1.0) + 9.0
	var p := {"id": _next_id, "kind": "fare", "name": who, "slots": 0, "kg": rng.randf_range(KINDS.fare.kg[0], KINDS.fare.kg[1]), # they lean with you, so they count for less than they weigh
		"fee": fee, "due": minute + direct + spare, "spare": spare, "direct": direct, "frag": KINDS.fare.frag, "cond": 1.0, "from": "", "edge": to.edge, "s": to.s, "stop": to.stop,
		"door": to.door, "out": to.out, "label": to.label, "district": to.district, "temper": temper, "look": look, "fun": 0.0, "trip": trip, "legs": legs.duplicate(), "twist": ""}
	cargo.append(p)
	route.push_front({"pkg": p.id}) # nobody likes a detour, but you may still move them down
	cargo_changed.emit()
	route_changed.emit()

## A tour goes on: the next sight becomes the address.
func next_leg(p: Dictionary) -> void:
	var to: Dictionary = p.legs.pop_front()
	for k in ["edge", "s", "stop", "door", "out", "label", "district"]:
		p[k] = to[k]
	cargo_changed.emit()
	route_changed.emit()

## The ride ends early, and it is nobody's fault.
func drop_passenger(p: Dictionary, why: String) -> void:
	cargo.erase(p)
	_drop_stop({"pkg": p.id})
	cargo_changed.emit()
	toast.emit(why, INFO)

## They have had enough and walk.
func lose_passenger(p: Dictionary) -> void:
	cargo.erase(p)
	_drop_stop({"pkg": p.id})
	streak = 0
	day_log.failed += 1
	rating = lerpf(rating, 1.0, 0.06)
	cargo_changed.emit()
	toast.emit("%s got off and won't pay" % p.name, BAD)

var pickups := {}                  ## stops at people you have agreed to fetch, see Fares.accept

func poi(id: String) -> Dictionary:
	if pickups.has(id):
		return pickups[id]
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
		if graph.edges[addr.edge].shut:
			continue
		if addr.district == fav or rng.randf() < 0.35:
			break
	while graph.edges[addr.edge].shut: # nobody can be reached on a walking street
		addr = pool[rng.randi() % pool.size()]
	if not _depot_times.has(w.id): # an average day without hotspots, so it never changes
		graph.weather = null
		graph.ordinary = true
		_depot_times[w.id] = graph.explore({"edge": from.edge, "s": from.s}, 720.0, 0.9, false)
		graph.weather = weather
		graph.ordinary = false
	var secs := graph.time_to(_depot_times[w.id], addr)
	var direct := secs * MIN_PER_SEC
	var metres := secs * 7.5
	var slots := rng.randi_range(k.slots[0], k.slots[1])
	var fee: float = k.fee + metres * 0.036 * (1.0 + k.fee / 60.0) + (slots - k.slots[0]) * 6
	fee *= rng.randf_range(0.9, 1.15) * fee_factor() * (Company.OWN_BONUS if company.depots.has(w.id) else 1.0)
	var due: float = minute + direct * k.k + rng.randf_range(k.slack[0], k.slack[1])
	due += 20.0 * weather.water(minute + 30.0) # customers know the streets are under water
	_next_id += 1
	return {"id": _next_id, "kind": kind, "name": k.names[rng.randi() % k.names.size()], "slots": slots,
		"kg": rng.randf_range(k.kg[0], k.kg[1]), "fee": int(round(fee)), "due": due, "direct": direct,
		"frag": k.frag, "cond": 1.0, "from": w.id, "edge": addr.edge, "s": addr.s, "stop": addr.stop,
		"door": addr.door, "out": addr.out, "label": addr.label, "district": addr.district}

# ------------------------------------------------------------- cargo + route
## One kind of work at a time: no parcels with a passenger, or with one waiting for you.
func has_rider() -> bool:
	return not passenger().is_empty() or route.any(func(s): return str(s.get("poi", "")).begins_with("ride_"))

func can_load(p: Dictionary) -> bool:
	return used() + p.slots <= capacity() and (cargo.is_empty() if p.kind == "fare" else not has_rider())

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

## Make this the next stop; if it already is, take it off the route.
func go_next(stop: Dictionary) -> void:
	var at := route.find(stop)
	if at == 0 and stop.has("poi"):
		_drop_stop(stop)
		return
	if at >= 0:
		route.remove_at(at)
	route.push_front(stop)
	route_changed.emit()

## Head for any spot you like, on the road nearest to it.
const MARK := {"poi": "mark"}
func set_mark(p: Vector2) -> void:
	var l := graph.locate(p)
	var e := graph.edges[l.edge]
	pickups.mark = {"id": "mark", "kind": "mark", "name": e.name, "edge": e.id, "s": l.s, "stop": e.at(l.s)}
	route.erase(MARK)
	route.push_front(MARK.duplicate())
	route_changed.emit()

func clear_mark() -> void:
	if route.has(MARK):
		_drop_stop(MARK)
	pickups.erase("mark")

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
func optimise(from: Dictionary) -> void: ## only the test rider uses this: planning is the player's job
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
	var late: float = maxf(0.0, minute - p.due - boon("grace"))
	streak = streak + 1 if late <= 0.0 else 0
	var fee: float = p.fee * lerpf(0.35, 1.0, p.cond) * (1.0 + boon("fares") if p.kind == "fare" else 1.0)
	var tip := 0.0
	var stars := 5.0
	if late > 0.0:
		fee *= clampf(0.75 - late / 160.0, 0.3, 0.75)
		stars = clampf(3.6 - late / 25.0, 1.0, 3.6)
		day_log.late += 1
	else:
		tip = fee * (boon("tips") + (0.1 if has_perk("full") else 0.0) + minf(0.05 * (streak - 1), 0.4) + maxf(0.0, rating - 4.0) * 0.12)
	if p.kind == "fare":
		tip += p.fee * 0.45 * p.fun * p.cond
	if "tet" in events: # lì xì
		tip += 15.0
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
	if p.kind == "fare":
		toast.emit("+%s  %s %s" % [cash(gain), p.name, "loved the ride" if p.cond > 0.8 and p.fun > 0.7 else ("was late" if late > 0.0 else ("is fine" if p.cond > 0.6 else "is shaken"))], GOOD if late <= 0.0 and p.cond > 0.6 else BAD)
	elif late > 0.0:
		toast.emit("+%s  late by %d min" % [cash(gain), ceili(late)], BAD)
	else:
		toast.emit("+%s  on time%s" % [cash(gain), "  streak x%d" % streak if streak > 1 else ""], GOOD)
	if level() > before:
		toast.emit("Rank up: %s! New goods at the warehouses" % LEVELS[level()][1], INFO)
	return {"gain": gain, "late": late}

const KNOCK_BIKE := 0.01           ## share of the bike a knock costs, per unit of force

## Knock the bike and shake the cargo. force is impact speed in m/s.
func hurt(force: float) -> void:
	condition = maxf(0.0, condition - force * KNOCK_BIKE * stat("tough"))
	for p in cargo:
		if p.frag > 0.0:
			p.cond = maxf(0.0, p.cond - force * 0.028 * p.frag * stat("soft"))

const FALL_BIKE := [0.17, 0.026]   ## share of the bike a fall costs: fixed, plus per unit of force
const FALL_CARGO := 0.07           ## damage to a fully fragile parcel per unit of force
const FALL_STURDY := 0.2           ## how fragile ordinary parcels count as in a fall

## Coming off the bike. Far worse than a knock: it wrecks the bike and every
## parcel takes some of it.
func fall(force: float) -> void:
	var eased: float = 1.0 - 0.15 * up.tumble
	condition = maxf(0.0, condition - (FALL_BIKE[0] + force * FALL_BIKE[1]) * stat("tough") * eased)
	for p in cargo:
		p.cond = maxf(0.0, p.cond - force * FALL_CARGO * maxf(p.frag, FALL_STURDY) * stat("soft") * eased)

## Takes as much of an amount as you have, first in your pocket and then in the bank, never more:
## money does not go below zero. Returns what was paid.
func _charge(amount: int) -> int:
	var paid := clampi(amount, 0, maxi(0, money))
	money -= paid
	var saved := clampi(amount - paid, 0, bank.savings)
	bank.savings -= saved
	return paid + saved

func fine(amount: int, why: String) -> void:
	var paid := _charge(amount)
	day_log.fines += paid
	toast.emit("-%s  %s" % [cash(paid), why], BAD)

func refuel() -> bool:
	var price := fuel_price()
	if price <= 0:
		return false
	if money <= 0: # broke: enough for nothing to keep earning
		if fuel >= 0.2:
			return false
		fuel = 0.3
		toast.emit("A little fuel for free", INFO)
		return true
	var paid := mini(price, money)
	fuel += (1.0 - fuel) * float(paid) / price
	money -= paid
	day_log.fuel += paid
	toast.emit("Filled up  -%s" % cash(paid), INFO)
	return true

func repair() -> bool:
	var price := repair_price()
	if condition >= 1.0 or price > 0 and money <= 0:
		return false
	var paid := mini(price, money) # short of cash: fix what you can afford
	condition = 1.0 if paid == price else condition + (1.0 - condition) * float(paid) / price
	money -= paid
	day_log.repair += paid
	return true

func upgrade_cost(id: String) -> int:
	var c: Array = UPGRADES[id].cost
	return news.price(c[up[id]], "gym", here) if up[id] < c.size() else -1

func buy(id: String) -> bool:
	var c := upgrade_cost(id)
	if c < 0 or money < c:
		return false
	money -= c
	up[id] += 1
	cargo_changed.emit()
	return true

func part_cost(id: String, i: int) -> int:
	var c: Array = BIKES[id].parts[i].cost
	var lv: int = owned[id].lv[i] if owned.has(id) else 0
	return c[lv] if lv < c.size() else -1

func buy_part(id: String, i: int) -> bool:
	var c := part_cost(id, i)
	if not owned.has(id) or c < 0 or money < c:
		return false
	money -= c
	owned[id].lv[i] += 1
	cargo_changed.emit()
	return true

func buy_bike(id: String) -> bool:
	if owned.has(id) or money < BIKES[id].price:
		return false
	money -= BIKES[id].price
	owned[id] = _new_bike(id)
	return true

## Gets on another of your bikes. The one you leave keeps its fuel and its dents.
func ride_bike(id: String) -> bool:
	if id == bike or not owned.has(id) or used() > int(stat("slots", id)):
		return false
	owned[bike].fuel = fuel
	owned[bike].condition = condition
	bike = id
	fuel = owned[id].fuel
	condition = owned[id].condition
	cargo_changed.emit()
	return true

## Settles the shift: failed parcels, and a free top-up trickle so nobody is stranded.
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
	day_log.day = day
	if dawns > 0 and minute < 720.0: # in bed by noon after a night out: up again the same day, which is paid for
		wake = snappedf(minute + SLEEP, 5.0)
	else:
		day_log.company += company.settle(day + 1)
		day_log.bank += bank.settle()
		day += 1
		wake = snappedf(clampf(minute + SLEEP - DAY, MORNING, 780.0), 5.0)
	energy = GROGGY if groggy else 1.0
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
		f.store_string(JSON.stringify({"v": 2, "played": Time.get_unix_time_from_system(), "money": money, "day": day, "rating": rating, "total": delivered_total,
			"up": up, "gear": gear.keys(), "worn": worn, "bike": bike, "owned": owned, "fuel": fuel, "condition": condition, "won": won,
			"wake": wake, "bed": bed, "homes": homes.keys(), "groggy": groggy, "company": company.pack(), "bank": bank.pack()}))

func use_slot(i: int) -> void:
	slot = clampi(i, 0, slots.size() - 1)
	save_path = slots[slot]

## What is saved in a career, or {} when there is nothing that can be read.
func peek(i: int) -> Dictionary:
	if FileAccess.file_exists(slots[i]):
		var d = JSON.parse_string(FileAccess.get_file_as_string(slots[i]))
		if d is Dictionary and d.has("money"):
			return d
	return {}

## The career played last, or -1.
func last_slot() -> int:
	var best := -1
	var when := -1.0
	for i in slots.size():
		var d := peek(i)
		if d.is_empty():
			continue
		var at := float(d.get("played", FileAccess.get_modified_time(slots[i]))) # older saves do not say
		if at > when:
			when = at
			best = i
	return best

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not d is Dictionary or not d.has("money"):
		return false
	reset()
	money = maxi(0, int(d.money)) # older saves could be in debt
	day = int(d.day)
	rating = float(d.rating)
	delivered_total = int(d.total)
	fuel = float(d.fuel)
	condition = float(d.condition)
	won = bool(d.won)
	groggy = bool(d.get("groggy", false))
	if d.get("bank") is Dictionary:
		bank.unpack(d.bank)
	if d.get("company") is Dictionary:
		company.unpack(d.company)
	elif won: # bought for 6,000k when that was the end of the game: it starts with what is left of that
		company.found(Company.TITLES[0], Color(Company.COLORS[4]))
		money += 6000 - Company.FEE
		won = false
	for id in d.get("homes", []):
		if CityData.HOMES.any(func(h): return h.id == id):
			homes[id] = true
	bed = CityData.home(d.get("bed", d.get("home", CityData.FIRST_HOME))).id # older saves had one home
	wake = clampf(float(d.get("wake", MORNING)), MORNING, 1260.0)
	for id in d.get("gear", []):
		if Gear.ITEMS.has(id):
			gear[id] = true
	if d.get("worn") is Dictionary:
		for s in worn:
			var id := str(d.worn.get(s, ""))
			worn[s] = id if gear.has(id) and Gear.ITEMS[id].slot == s else ""
	for k in d.up:
		if k == "phone" and int(d.up[k]) > 0: # used to be trained like a skill; now it is a thing you carry
			worn.phone = "pro" if int(d.up[k]) > 1 else "smart"
			gear[worn.phone] = true
			if int(d.up[k]) > 2: # its third level planned the stop order, which is gone
				refund += 600
		elif up.has(k):
			up[k] = clampi(int(d.up[k]), 0, UPGRADES[k].cost.size())
		elif RETIRED.has(k): # paid back: these are bike parts or gear now
			for i in mini(int(d.up[k]), RETIRED[k].size()):
				refund += RETIRED[k][i]
	money += refund
	var kept = d.get("owned")
	if kept is Dictionary:
		for id in kept:
			if not BIKES.has(id):
				continue
			owned[id] = _new_bike(id)
			for i in mini(kept[id].lv.size(), owned[id].lv.size()):
				owned[id].lv[i] = clampi(int(kept[id].lv[i]), 0, BIKES[id].parts[i].cost.size())
			owned[id].fuel = float(kept[id].fuel)
			owned[id].condition = float(kept[id].condition)
		if owned.has(d.get("bike", "")):
			bike = d.bike
	return true
