extends Node
## Autoload "GS": money, clock, parcels, route plan, upgrades and saving.

signal walked_out(face: String, what: String, why: String) ## a passenger has left you
signal broke(what: String, why: String) ## a fragile parcel did not survive a fall
signal toast(text: String, color: Color)
signal cargo_changed
var alerts := true                 ## the phone tells you about jobs: rides close by and special parcels
signal route_changed
signal shift_over
signal dawn                          ## 06:00 while still out: a new date begins

const MIN_PER_SEC := 1.0           ## game minutes per real second
const DAY := 1440.0
const MORNING := 420.0             ## 07:00, when a day normally starts
const NOON := 720.0                ## for those who sleep in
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
	"field":       {"slots": [1, 3], "kg": [3, 12], "fee": 48, "k": 2.4, "slack": [90, 160], "frag": 0.0, "lvl": 0, "tag": "FIELD", "col": "b9cf52", "names": ["Harvest lunch", "Rice seedlings", "Water pump", "Fertiliser", "Sickles and hats", "Duck feed"]},
	"hill":        {"slots": [1, 4], "kg": [3, 16], "fee": 60, "k": 1.4, "slack": [120, 210], "frag": 0.0, "lvl": 0, "tag": "MOUNTAIN", "col": "7fd0a8", "names": ["Hotel linen", "Wine for a villa", "Church candles", "Warm blankets", "Guesthouse mail", "Hotpot set"]},
	"fabric":      {"slots": [2, 3], "kg": [2, 5], "fee": 24, "k": 2.4, "slack": [110, 210], "frag": 0.0, "lvl": 0, "tag": "PARCEL", "col": "d98ac0", "names": ["Áo dài silk", "Denim roll", "Curtains", "School uniforms"]},
	"flower":      {"slots": [2, 2], "kg": [1, 2], "fee": 32, "k": 1.7, "slack": [55, 100], "frag": 0.6, "lvl": 1, "tag": "FRAGILE", "col": "ff8fb8", "names": ["Nhật Tân peach", "Lotus bunch", "Wedding roses"]},
	"bulky":       {"slots": [4, 12], "kg": [12, 175], "fee": 48, "k": 2.6, "slack": [130, 240], "frag": 0.0, "lvl": 1, "tag": "HEAVY", "col": "9db4c0", "names": []},
	"ceramic":     {"slots": [2, 3], "kg": [4, 9], "fee": 42, "k": 2.4, "slack": [100, 190], "frag": 1.0, "lvl": 1, "tag": "FRAGILE", "col": "7fb7e8", "names": ["Bát Tràng plates", "Tea set", "Altar bowls"]},
	"electronics": {"slots": [2, 4], "kg": [2, 8], "fee": 62, "k": 2.0, "slack": [80, 150], "frag": 0.8, "lvl": 2, "tag": "FRAGILE", "col": "8f8cf0", "names": ["Laptop", "Game console", "Camera kit", "Monitor"]},
	"gift":        {"slots": [1, 2], "kg": [1, 2], "fee": 85, "k": 1.45, "slack": [42, 75], "frag": 0.5, "lvl": 3, "tag": "VIP", "col": "ffd24a", "names": ["Gold ring", "Aged whisky", "Jade pendant"]},
	# the odd ones: special jobs, a festival order, and a passenger. rule: what they cannot stand,
	# breaks: one fall and the delivery has failed
	"cake":        {"slots": [4, 4], "kg": [5, 8], "fee": 105, "k": 2.4, "slack": [170, 260], "frag": 1.2, "lvl": 0, "tag": "SPECIAL", "col": "ffc4dc", "names": ["Wedding cake"], "special": true, "rule": "gentle bends"},
	"fish":        {"slots": [3, 3], "kg": [9, 14], "fee": 85, "k": 2.2, "slack": [150, 230], "frag": 0.7, "lvl": 0, "tag": "FRAGILE", "col": "6fd0e8", "names": ["Live carp", "Fish bowl"], "special": true, "rule": "brake softly", "breaks": true},
	"vase":        {"slots": [3, 3], "kg": [7, 11], "fee": 95, "k": 2.4, "slack": [160, 240], "frag": 1.0, "lvl": 0, "tag": "FRAGILE", "col": "9fc4f2", "names": ["Ceramic vase"], "special": true, "rule": "don't fall", "breaks": true},
	"peach":       {"slots": [5, 5], "kg": [10, 15], "fee": 100, "k": 2.6, "slack": [170, 260], "frag": 0.6, "lvl": 0, "tag": "SPECIAL", "col": "ff8fb8", "names": ["Peach tree"], "special": true, "rule": "under 36 km/h", "wide": 0.72},
	"fridge":      {"slots": [10, 10], "kg": [48, 60], "fee": 170, "k": 2.8, "slack": [180, 280], "frag": 0.3, "lvl": 1, "tag": "SPECIAL", "col": "e4ebee", "names": ["Family fridge"], "special": true, "rule": "slow in bends", "wide": 0.86},
	"mooncake":    {"slots": [1, 2], "kg": [1, 3], "fee": 44, "k": 1.9, "slack": [80, 150], "frag": 0.4, "lvl": 0, "tag": "MOONCAKE", "col": "e8b04a", "names": ["Mooncake box", "Mooncake gift set"], "special": true},
	"fare":        {"slots": [0, 0], "kg": [18, 28], "fee": 12, "k": 1.9, "slack": [0, 0], "frag": 0.7, "lvl": 0, "tag": "RIDER", "col": "56c8ff", "names": ["Passenger"], "special": true},
}
## The big things (kind "bulky"), one at a time by name. half: half its width across the rack, in metres;
## extra: thousand dong on top of the usual fee; frag: how easily it breaks. Models._haul draws each.
const HEAVY := {
	"Sack of rice":    {"slots": 4, "kg": [22, 32], "half": 0.55, "extra": 0, "frag": 0.0},
	"Beer crate":      {"slots": 4, "kg": [18, 26], "half": 0.5, "extra": 0, "frag": 0.2},
	"Gas bottle":      {"slots": 4, "kg": [24, 34], "half": 0.4, "extra": 4, "frag": 0.0},
	"Mini fridge":     {"slots": 5, "kg": [22, 30], "half": 0.42, "extra": 6, "frag": 0.2},
	"Kumquat tree":    {"slots": 5, "kg": [16, 24], "half": 0.55, "extra": 8, "frag": 0.3},
	"Bicycle":         {"slots": 5, "kg": [12, 17], "half": 0.88, "extra": 8, "frag": 0.0},
	"Flat-screen TV":  {"slots": 5, "kg": [14, 22], "half": 0.72, "extra": 24, "frag": 0.9},
	"Karaoke speaker": {"slots": 5, "kg": [22, 32], "half": 0.42, "extra": 12, "frag": 0.4},
	"Sofa chair":      {"slots": 6, "kg": [20, 28], "half": 0.55, "extra": 10, "frag": 0.0},
	"Rolled mattress": {"slots": 6, "kg": [16, 24], "half": 0.9, "extra": 8, "frag": 0.0},
	"Office desk":     {"slots": 7, "kg": [26, 36], "half": 0.8, "extra": 12, "frag": 0.1},
	"Washing machine": {"slots": 8, "kg": [42, 54], "half": 0.45, "extra": 20, "frag": 0.3},
	"Sofa":            {"slots": 9, "kg": [38, 50], "half": 0.92, "extra": 30, "frag": 0.0},
	"Wardrobe":        {"slots": 9, "kg": [40, 55], "half": 0.9, "extra": 30, "frag": 0.1},
	"Cement bags":     {"slots": 6, "kg": [44, 56], "half": 0.5, "extra": 28, "frag": 0.0},
	"Family altar":    {"slots": 8, "kg": [54, 66], "half": 0.85, "extra": 45, "frag": 0.4},
	"Double fridge":   {"slots": 9, "kg": [66, 80], "half": 0.8, "extra": 62, "frag": 0.3},
	"Stone lions":     {"slots": 7, "kg": [84, 98], "half": 0.7, "extra": 85, "frag": 0.0},
	"Upright piano":   {"slots": 12, "kg": [104, 120], "half": 0.88, "extra": 125, "frag": 0.5},
	"Steel safe":      {"slots": 8, "kg": [128, 142], "half": 0.45, "extra": 150, "frag": 0.0},
	"Truck engine":    {"slots": 10, "kg": [152, 170], "half": 0.6, "extra": 190, "frag": 0.0},
}
const HAULAGE := 0.16              ## how often any depot gets one of these in place of its usual goods
const FIELD_TRIPS := 0.35          ## how often the depot nearest the rice fields sends something out to them by day,
const HARVEST := 1050.0            ## which ends at 17:30
const JOBS := ["cake", "fish", "vase", "peach", "fridge"]   ## turn up at a depot now and then, one at a time

const LEVELS := [[0, "Rookie"], [15, "Regular"], [45, "Pro"], [90, "Street Ace"], [160, "Hanoi Legend"]]

## What each level cost before there was a tree (GymTree), to pay back in older saves.
const TAUGHT := {"stamina": [250, 500, 800], "strength": [110, 280, 600], "reflex": [120, 300, 650], "hands": [90, 220, 480],
	"core": [100, 260, 560], "calm": [130, 320, 680], "control": [100, 260, 560], "rest": [90, 230, 500]}

## The bikes. speed: m/s, pull: acceleration, grip: tyres and brakes, slots: cargo,
## carry: kg that would weigh it right down, range: metres on a tank, fill: price of one,
## soft: share of a knock that reaches fragile cargo, tough: share the bike itself takes,
## nimble: how easily it turns, see handling. Each part gives its numbers once per level.
const BIKES := {
	"co50": {"name": "Cò 50", "desc": "Grandad's old moped", "price": 0,
		"speed": 14.0, "pull": 5.2, "grip": 0.0, "slots": 6, "carry": 130.0, "range": 4200.0, "fill": 45.0, "soft": 1.0, "tough": 1.0, "nimble": 0.92,
		"parts": [
			{"name": "Rebuilt engine", "icon": "engine", "desc": "Faster, better acceleration", "cost": [120, 300], "gives": {"speed": 1.2, "pull": 0.8}},
			{"name": "Bigger rack", "icon": "box", "desc": "+3 cargo slots", "cost": [120, 280], "gives": {"slots": 3}},
			{"name": "New tyres", "icon": "tires", "desc": "Grip and brakes, less slippery when wet", "cost": [100], "gives": {"grip": 1.0}},
			{"name": "Wide handlebars", "icon": "steer", "desc": "Easier to turn with a heavy load", "cost": [90, 220], "gives": {"nimble": 0.1}},
			{"name": "Clean carburettor", "icon": "tank", "desc": "10% less fuel", "cost": [90], "gives": {"range": 467.0}}]},
	"song110": {"name": "Sóng 110", "desc": "Does a bit of everything", "price": 900,
		"speed": 17.0, "pull": 6.4, "grip": 1.0, "slots": 9, "carry": 145.0, "range": 6500.0, "fill": 50.0, "soft": 0.9, "tough": 0.85, "nimble": 1.02,
		"parts": [
			{"name": "Bigger cylinder", "icon": "engine", "desc": "Faster, better acceleration", "cost": [350, 700], "gives": {"speed": 1.3, "pull": 0.8}},
			{"name": "Delivery box", "icon": "box", "desc": "+4 cargo slots", "cost": [350, 750], "gives": {"slots": 4}},
			{"name": "Grippy tyres", "icon": "tires", "desc": "Grip and brakes, less slippery when wet", "cost": [300], "gives": {"grip": 1.0}},
			{"name": "Wide handlebars", "icon": "steer", "desc": "Easier to turn with a heavy load", "cost": [250, 500], "gives": {"nimble": 0.1}},
			{"name": "Clean carburettor", "icon": "tank", "desc": "10% less fuel", "cost": [240], "gives": {"range": 722.0}}]},
	"lua125": {"name": "Lụa 125", "desc": "Smooth scooter, kind to vases", "price": 1500,
		"speed": 17.5, "pull": 6.8, "grip": 2.0, "slots": 8, "carry": 140.0, "range": 5600.0, "fill": 55.0, "soft": 0.5, "tough": 1.0, "nimble": 1.18,
		"parts": [
			{"name": "Air shocks", "icon": "susp", "desc": "Fragile cargo safer", "cost": [300, 600], "gives": {"soft": -0.18}},
			{"name": "Seat locker", "icon": "box", "desc": "+4 cargo slots", "cost": [400, 800], "gives": {"slots": 4}},
			{"name": "Racing belt", "icon": "engine", "desc": "Faster, better acceleration", "cost": [500], "gives": {"speed": 1.4, "pull": 0.9}},
			{"name": "Wide handlebars", "icon": "steer", "desc": "Easier to turn with a heavy load", "cost": [350, 650], "gives": {"nimble": 0.1}}]},
	"dien": {"name": "Điện E1", "desc": "Electric: quick, quiet, cheap to run", "price": 1900, "electric": true,
		"speed": 17.0, "pull": 9.0, "grip": 1.0, "slots": 8, "carry": 135.0, "range": 3400.0, "fill": 14.0, "soft": 0.85, "tough": 1.0, "nimble": 1.1,
		"parts": [
			{"name": "Battery pack", "icon": "tank", "desc": "Goes 1.4 km further", "cost": [300, 650], "gives": {"range": 1400.0}},
			{"name": "Hub motor", "icon": "engine", "desc": "Faster, better acceleration", "cost": [500, 900], "gives": {"speed": 1.4, "pull": 0.8}},
			{"name": "Side bags", "icon": "box", "desc": "+4 cargo slots", "cost": [450], "gives": {"slots": 4}},
			{"name": "Wide handlebars", "icon": "steer", "desc": "Easier to turn with a heavy load", "cost": [300, 650], "gives": {"nimble": 0.1}}]},
	"trau150": {"name": "Trâu 150", "desc": "Workhorse: slow, carries a houseful", "price": 2400,
		"speed": 15.5, "pull": 6.2, "grip": 1.0, "slots": 18, "carry": 260.0, "range": 6500.0, "fill": 70.0, "soft": 0.85, "tough": 0.65, "nimble": 0.8,
		"parts": [
			{"name": "Steel panniers", "icon": "box", "desc": "+4 cargo slots", "cost": [600, 1100], "gives": {"slots": 4}},
			{"name": "Welded frame", "icon": "frame", "desc": "Heavy loads slow it less", "cost": [500], "gives": {"carry": 80.0}},
			{"name": "Low gears", "icon": "engine", "desc": "Faster, better acceleration", "cost": [600, 1000], "gives": {"speed": 1.3, "pull": 0.9}},
			{"name": "Wide handlebars", "icon": "steer", "desc": "Easier to turn with a heavy load", "cost": [400, 800], "gives": {"nimble": 0.1}}]},
	"gio155": {"name": "Gió 155", "desc": "The fastest thing in the alley", "price": 3200,
		"speed": 20.5, "pull": 9.2, "grip": 3.0, "slots": 7, "carry": 115.0, "range": 5200.0, "fill": 65.0, "soft": 1.0, "tough": 1.1, "nimble": 1.25,
		"parts": [
			{"name": "Race tuning", "icon": "engine", "desc": "Faster, better acceleration", "cost": [900, 1500], "gives": {"speed": 1.2, "pull": 0.7}},
			{"name": "Tail box", "icon": "box", "desc": "+3 cargo slots", "cost": [500, 900], "gives": {"slots": 3}},
			{"name": "Soft slicks", "icon": "tires", "desc": "Grip and brakes", "cost": [500], "gives": {"grip": 1.0}},
			{"name": "Wide handlebars", "icon": "steer", "desc": "Easier to turn with a heavy load", "cost": [600, 1100], "gives": {"nimble": 0.1}}]},
	"taxi": {"name": "Taxi Én", "desc": "Passengers pay 40% more", "price": 5500, "wheels": 4, "fares": 0.4,
		"speed": 18.5, "pull": 6.0, "grip": 2.0, "slots": 14, "carry": 420.0, "range": 6800.0, "fill": 90.0, "soft": 0.5, "tough": 0.75, "nimble": 0.9,
		"parts": [
			{"name": "Air conditioning", "icon": "cold", "desc": "Passengers pay 10% more", "cost": [800, 1400], "gives": {"fares": 0.1}},
			{"name": "Roof rack", "icon": "box", "desc": "+4 cargo slots", "cost": [700, 1200], "gives": {"slots": 4}},
			{"name": "Tuned engine", "icon": "engine", "desc": "Faster, better acceleration", "cost": [1000, 1700], "gives": {"speed": 1.2, "pull": 0.8}},
			{"name": "Power steering", "icon": "steer", "desc": "Easier to turn", "cost": [700, 1200], "gives": {"nimble": 0.1}},
			{"name": "Soft seats", "icon": "susp", "desc": "Smoother for passengers and fragile cargo", "cost": [900], "gives": {"soft": -0.15}}]},
	"truck": {"name": "Voi 500", "desc": "Mini truck: moves a whole house", "price": 7000, "wheels": 4,
		"speed": 16.0, "pull": 5.6, "grip": 1.5, "slots": 32, "carry": 900.0, "range": 6500.0, "fill": 105.0, "soft": 0.7, "tough": 0.55, "nimble": 0.8,
		"parts": [
			{"name": "High sides", "icon": "box", "desc": "+6 cargo slots", "cost": [1100, 1900], "gives": {"slots": 6}},
			{"name": "Leaf springs", "icon": "susp", "desc": "Heavy loads slow it less", "cost": [900], "gives": {"carry": 250.0}},
			{"name": "Turbo diesel", "icon": "engine", "desc": "Faster, better acceleration", "cost": [1200, 2000], "gives": {"speed": 1.2, "pull": 0.8}},
			{"name": "Power steering", "icon": "steer", "desc": "Easier to turn", "cost": [800, 1400], "gives": {"nimble": 0.1}}]},
}
const FIRST_BIKE := "co50"
## What the old bike upgrades cost, to pay back anyone whose save still has them.
const RETIRED := {"engine": [150, 340, 700, 1300, 2200], "tires": [100, 240, 520, 1000], "tank": [80, 200, 440], "susp": [110, 280, 600],
	"box": [160, 380, 760, 1400, 2300], "frame": [120, 320, 700], "service": [150, 380, 800], "eyes": [90, 210, 450], "tumble": [120, 300, 620]}
## Pavement food: price, game minutes it takes, what it does and for how many minutes.
const MENU := {
	"pho":           {"name": "Phở", "price": 30, "takes": 12.0, "gives": "full", "lasts": 480.0},
	"banh_mi_stand": {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 180.0},
	"banh_mi":       {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 180.0},
	"cafe":          {"name": "Cà phê", "price": 15, "takes": 5.0, "gives": "awake", "lasts": 360.0},
	"alley_cafe":    {"name": "Cà phê", "price": 15, "takes": 5.0, "gives": "awake", "lasts": 360.0},
	"alley_food":    {"name": "Bún chả", "price": 25, "takes": 10.0, "gives": "full", "lasts": 360.0},
	"alley_banh_mi": {"name": "Bánh mì", "price": 12, "takes": 4.0, "gives": "full", "lasts": 180.0},
	"tra_da":        {"name": "Trà đá", "price": 4, "takes": 2.0, "gives": "awake", "lasts": 120.0},
	"sua_xe":        {"name": "Sửa xe", "price": 25, "takes": 10.0, "gives": "fix", "lasts": 0.0}, # not food: patches the bike
	"xang_le":       {"name": "Xăng lẻ", "price": 0, "takes": 3.0, "gives": "gas", "lasts": 0.0}, # petrol by the bottle, see price_of
}
const PATCH := 0.2             ## what a pavement mechanic puts back
const PATCH_UP_TO := 0.6       ## and as good as they can get it; the rest takes a garage
const AWAKE_SAVES := 0.15       ## how much slower coffee and tea make you tire
const AWAKE_STEADY := 0.5       ## share of the wobble when tired that they take away
const FULL_PAD := 0.2           ## share of fall damage a meal saves

var slots := ["user://save.json", "user://save_2.json", "user://save_3.json"] ## one file per career
var slot := 0                      ## the career being played
var save_path: String = slots[0]
var money := START_MONEY
var day := 1
var minute := MORNING
var energy := 1.0                  ## stamina: 1 rested, 0 and you pass out
var groggy := false                ## passed out last time: today starts short of stamina
var luck := 0                      ## a number of its own for every career
var rough := Vector2.INF           ## where you passed out: the day starts at that kerb instead of at your bed
var bed := CityData.FIRST_HOME     ## where you slept last, see CityData.HOMES: the day starts there, and how good it is decides how far today takes you
var gear := {}                     ## what you own of Gear.ITEMS: id -> true
var worn := {"hat": "", "watch": "", "phone": "", "clothes": "", "mask": ""}   ## and which of it you use
var homes := {}                    ## the places you have bought: id -> true
var near_bed := CityData.FIRST_HOME ## the nearest place where you can sleep tonight: yours, or one whose rent you have on you
var near_own := CityData.FIRST_HOME ## and the nearest that is yours
var bed_dist := 0.0                ## metres to near_bed. All three are kept up to date by main
var dawns := 0                     ## nights worked through without sleep
var rating := 4.5
var delivered_total := 0
var up := {}
var bike := FIRST_BIKE             ## the one being ridden
var trial := ""                    ## the same when it is only a test ride, see test_ride
var _left := ""                    ## and the bike of your own you got off for it
var owned := {}                    ## bike -> {lv: level of each part, fuel, condition}; the last two only while parked
var refund := 0                    ## paid back for upgrades that no longer exist
var fuel := 1.0
var condition := 1.0
var weather := Weather.new()
var exposure := Exposure.new()    ## what heat and bad air have done to you
var raining: bool:                 ## enough to raise fees
	get: return weather.rain(minute) > 0.3
var won := false                   ## your company is the biggest in town
var company := Company.new()
var night: bool:                   ## out after dark
	get: return minute >= NIGHT_START
var wake := MORNING                ## when the next day starts
var events: Array = []             ## what is on today, see Calendar

var blessing := ""                ## what praying today was good for, see Blessing
var prayed_at := 0.0              ## when that was
var prayed_on := 0                ## and on which day
var shrines: Array = []           ## where you can pray
var perks := {"full": 0.0, "awake": 0.0}  ## clock time each one wears off
var settles := {"full": 0.0, "awake": 0.0} ## clock time what you ate and drank has gone down, see `sick`
var sick_from := {"full": 0.0, "awake": 0.0}
var bites := {}                    ## perk -> [what gave it, minutes it had left just after]
var cargo: Array = []              ## parcels on the bike
var offers := {}                   ## warehouse id -> parcels
var route: Array = []              ## stops: {"pkg": id} or {"poi": id}
var streak := 0
var day_log := {}
var bank := Bank.new()
var works: Array = []              ## today's roadworks: {"edge", "whole", "street", "at"}
var rider := Vector2.INF           ## where you are, for what must not happen in front of you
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
	luck = randi() % 1000000
	rough = Vector2.INF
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
	blessing = ""
	prayed_on = 0
	bike = FIRST_BIKE
	trial = ""
	owned = {FIRST_BIKE: _new_bike(FIRST_BIKE)}
	up.clear()
	for k in GymTree.NODES:
		up[k] = 0

var _reach_cache := {}             ## [depot, level] -> addresses
var _places := []                  ## see Places
var _places_of: RoadGraph
var _depot_times := {}             ## depot -> travel times on an average day

func attach(g: RoadGraph, c: CityBuilder) -> void:
	_reach_cache.clear()
	_by_district.clear()
	_depot_times.clear()
	graph = g
	graph.weather = weather
	city = c
	shrines = Blessing.spots(g, c)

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
	var v: float = BIKES[id].get(what, 0.0)
	if owned.has(id):
		for i in BIKES[id].parts.size():
			v += BIKES[id].parts[i].gives.get(what, 0.0) * owned[id].lv[i]
	return v

## How easily a bike turns, most of all with a load: the garage's Handling. Practice helps on any bike.
func handling(id := bike) -> float:
	return stat("nimble", id) + GymTree.boon("nimble", up)

## How much of a load's weight you feel in a bend: nearly all of it on a clumsy bike, less than half on a nimble one.
func unwieldy(id := bike) -> float:
	return lerpf(1.2, 0.45, clampf((handling(id) - 0.8) / 0.75, 0.0, 1.0)) * (1.0 - boon("carry"))

## How lazily a bike answers the bars: 0 on one that handles really well, 1 on the clumsiest.
func stiff(id := bike) -> float:
	return clampf((1.4 - handling(id)) / 0.6, 0.0, 1.0)

## Whether you drive, rather than ride: nothing tips it over and the rain stays out, but it needs room.
func on_four(id := bike) -> bool:
	return BIKES[id].has("wheels")

func electric() -> bool:
	return BIKES[bike].has("electric")

func capacity() -> int:
	return int(stat("slots")) + roundi(boon("slots"))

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
	return load_kg() * (1.0 - boon("lift"))

func load_drag() -> float: ## 0 = empty, 0.5 = badly overloaded
	return clampf(felt_kg() / stat("carry"), 0.0, 0.5)

## 0 while the load is easy to handle, 1 when it is so heavy that a sharp turn tips the bike.
func top_heavy() -> float:
	return smoothstep(0.06, 0.36, topple_kg() / stat("carry"))

## And past that: 0 for one big thing on a bike made for it, 1 for a bike piled far too high.
func overloaded() -> float:
	return clampf((topple_kg() / stat("carry") - 0.36) / 0.4, 0.0, 1.0)

const GRUNT := 6.5                 ## the acceleration of a bike that carries what its frame can; a weaker engine carries less

## The kilos a bike is built for: a sturdy frame and an engine to move it. This is the garage's Strength.
func strength(id := bike) -> float:
	return stat("carry", id) * stat("pull", id) / GRUNT

## How hard the engine and the brakes have to work: 0 for ordinary parcels, 1 when the load is too
## much for this bike. A stronger engine, a sturdier frame, strength and the lifting belt all help.
func burden() -> float:
	var kg := 0.0
	for p in cargo:
		kg += p.kg * (LEANS if p.get("kind", "") == "fare" else 1.0)
	return smoothstep(0.06, 0.38, kg * felt_kg() / maxf(0.01, load_kg()) / strength())

## How far the biggest thing on the rack sticks out or up: 0 nothing does, 1 a sofa.
func bulk() -> float:
	var n := 0.0
	for p in cargo:
		if p.get("kind", "") == "bulky":
			var half: float = HEAVY[p.name].half if HEAVY.has(p.get("name", "")) else 0.32 + 0.1 * p.slots
			n = maxf(n, maxf((half - 0.3) / 0.6, (p.slots - 3.0) / 6.0))
	return clampf(n, 0.0, 1.0)

const TALL := 4.0                  ## kg that every slot past the third adds: a big thing sits high and far back
const LEANS := 0.6                 ## a passenger leans with you, which a sack of rice does not

## What the load weighs when you have to keep it upright. Training and the lifting belt help here too.
func topple_kg() -> float:
	var n := 0.0
	for p in cargo:
		n += p.kg * LEANS if p.get("kind", "") == "fare" else p.kg + TALL * maxf(0.0, p.get("slots", 0) - 3.0)
	return n * felt_kg() / maxf(0.01, load_kg())

const PLAIN_WIDTH := [0.25, 0.31, 0.55, 0.55, 0.55, 0.55]   ## half width of each empty rack, panniers and all

## Half the width of the bike with its load, in metres. Bulky parcels lie across the
## rack and stick out on both sides, the bigger the further.
func girth() -> float:
	var w: float = PLAIN_WIDTH[Models.rack_size(capacity())]
	for p in cargo:
		if p.get("kind", "") == "bulky":
			w = maxf(w, HEAVY[p.name].half if HEAVY.has(p.get("name", "")) else 0.32 + 0.1 * p.slots)
		w = maxf(w, KINDS.get(p.get("kind", ""), {}).get("wide", 0.0))
	return w

func top_speed() -> float:
	return stat("speed") * (1.0 + boon("swift")) * (1.0 - 0.45 * load_drag()) * lerpf(0.55, 1.0, condition) * (1.0 + 0.1 * taste("awake") if has_perk("awake") else 1.0) * (0.7 if energy <= 0.0 else 1.0)

## How the planner scales road speeds for this bike.
func pace(at := minute) -> float:
	return clampf(0.86 + (0.06 * taste("awake") if at < perks.awake else 0.0) + (stat("speed") - 14.0) * 0.041 + 0.6 * boon("swift") - 0.3 * load_drag() - 0.06 * burden(), 0.6, 1.3)

## How well what you had works, "full" or "awake", with what you wear.
func taste(perk: String) -> float:
	return 1.0 + _seasoning("zest", bites[perk][0] if bites.has(perk) else "", perk)

## The share a cook's clothes add to one thing on MENU.
func _seasoning(what: String, kind: String, perk: String) -> float:
	if perk == "awake":
		return boon(what + "_drink")
	return boon(what + "_food") + (boon(what + "_pho") if kind == "pho" else 0.0)

func meal_lasts(kind: String) -> float:
	return MENU[kind].lasts * (1.0 + _seasoning("linger", kind, MENU[kind].gives))

func perk_text(id: String) -> String:
	match id:
		"full":
			return "harder to fall, reduce fall damage"
		"awake":
			return "+%d%% speed, -%d%% stamina use" % [roundi(10.0 * taste("awake")), roundi(100.0 * AWAKE_SAVES * taste("awake"))]
	return "bike +20%, up to 60%"

func has_perk(id: String) -> bool:
	return minute < perks[id]

## The hardest knock you can take without coming off.
func balance() -> float:
	return 7.2 + boon("balance") + (2.0 * taste("full") if has_perk("full") else 0.0)

## Why a stall will not serve you, or "" when it will.
const BOTTLE := 0.3                ## share of the tank a street seller pours in
const BOTTLE_DEAR := 1.7           ## and how much more it costs than at the pump

## `at`: where the stall stands, for the one with an offer in the paper.
func price_of(kind: String, at := Vector2.INF) -> int:
	if MENU[kind].gives == "gas":
		return ceili(stat("fill") * BOTTLE * BOTTLE_DEAR)
	return _less(news.meal(int(MENU[kind].price), at), "repair" if MENU[kind].gives == "fix" else "meals")

## A bill with what your gear takes off it.
func _less(price: int, what: String) -> int:
	return ceili(price * (1.0 - boon(what)) - 0.001)

func no_sale(kind: String, at := Vector2.INF) -> String:
	var m: Dictionary = MENU[kind]
	if m.gives == "fix":
		if condition > PATCH_UP_TO - 0.02:
			return "%s: %s" % [m.name, "nothing to fix" if condition > 0.85 else "too small a job, try a garage"]
	elif m.gives == "gas":
		if electric():
			return "%s: no use, you ride on a battery" % m.name
		if fuel > 1.0 - BOTTLE:
			return "%s: your tank is full enough" % m.name
	if money < price_of(kind, at):
		return "%s costs %s" % [m.name, cash(price_of(kind, at))]
	return ""

## Too much of a good thing: more than this many portions still in you makes you dizzy (coffee, tea)
## or sluggish (food), until they have gone down.
const TOO_MUCH := 1.5
const DIGEST := 240.0              ## game minutes a whole portion takes
const FED_UP := 3.5                ## portions; it gets no worse than that
const PORTION := {"cafe": 1.0, "alley_cafe": 1.0, "tra_da": 0.35, "pho": 1.0, "alley_food": 0.9, "banh_mi": 0.5, "banh_mi_stand": 0.5, "alley_banh_mi": 0.5}

func portions(perk: String) -> float:
	return maxf(0.0, settles[perk] - minute) / DIGEST

## How bad it is, 0..1: "awake" is dizzy, "full" is sluggish.
func sick(perk: String) -> float:
	var n := portions(perk)
	return clampf(0.35 + 0.65 * (n - TOO_MUCH), 0.0, 1.0) if n > TOO_MUCH + 0.001 else 0.0

func sick_until(perk: String) -> float:
	return settles[perk] - TOO_MUCH * DIGEST

## Whether one more of these would be too much.
func one_too_many(kind: String) -> bool:
	return PORTION.has(kind) and portions(MENU[kind].gives) + PORTION[kind] > TOO_MUCH + 0.001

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
		toast.emit("Patched up: +%d%%, now %d%%" % [roundi((condition - before) * 100.0), roundi(condition * 100.0)], GOOD)
		return
	if m.gives == "gas":
		fuel = minf(1.0, fuel + BOTTLE)
		toast.emit("A few bottles in the tank: %d%%" % roundi(fuel * 100.0), GOOD)
		return
	if kind == "tra_da":
		exposure.drink()
	var lasts := meal_lasts(kind)
	if minute + lasts > perks[m.gives]:
		perks[m.gives] = minute + lasts
		bites[m.gives] = [kind, lasts]
	settles[m.gives] = minute + minf(FED_UP, portions(m.gives) + PORTION[kind]) * DIGEST
	if sick(m.gives) > 0.0:
		sick_from[m.gives] = minute
		toast.emit(("Too much coffee: dizzy until %s" if m.gives == "awake" else "Too much food: sluggish until %s") % clock_text(sick_until(m.gives)), BAD)
		return
	toast.emit("%s: %s until %s" % [m.name, perk_text(m.gives), clock_text(perks[m.gives])], GOOD)

## Share of a day's stamina it takes to ride this far with what is on the bike. Coffee and tea make it less, heat, bad air
## and wet clothes more.
func effort(metres: float, awake := has_perk("awake")) -> float:
	return metres / (STAMINA_RANGE * (1.0 if rough.is_finite() else CityData.home(bed).rest) * (1.0 + boon("stamina"))) * (1.0 + 0.5 * load_drag()) * (1.0 - AWAKE_SAVES * taste("awake") if awake else 1.0) * exposure.toll()

const LAST_BAR := 0.1               ## the last tenth of fuel and stamina
const LAST_BAR_USE := 0.6         ## goes this much slower than the rest

## What is left of a tank, or of your strength, after using `by`.
static func drain(level: float, by: float, last := LAST_BAR_USE) -> float:
	var above := maxf(0.0, level - LAST_BAR)
	if by <= above:
		return level - by
	return maxf(0.0, level - above - (by - above) * last)

func tire(metres: float) -> void:
	var was := energy
	energy = drain(energy, effort(metres), LAST_BAR_USE * (1.0 - boon("wind")))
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
	rough = Vector2.INF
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
	return (1.0 - smoothstep(0.0, 0.2, energy)) * (maxf(0.0, 1.0 - AWAKE_STEADY * taste("awake")) if has_perk("awake") else 1.0) * (1.0 - boon("steady"))

## What the hour, the weather and the calendar add to every fee.
func fee_factor() -> float:
	return (1.0 + 0.4 * weather.rain(minute) + 0.4 * weather.gale(minute) if raining else 1.0) * (NIGHT_PAY if night else 1.0) * (1.3 if "rush" in events else 1.0)

func live_traffic() -> bool:
	return boon("jams") > 0.0

## How far off you know about a police officer, in metres.
func spot_range() -> float:
	return 32.0

## How badly heavy rain blinds you, 0..1: a visor or a poncho's hood keeps some of it off.
func blinded() -> float:
	return weather.murk(minute) * maxf(0.0, 1.0 - boon("sight"))

## What everything you wear adds up to for one of the effects in Gear.ITEMS.
func boon(what: String) -> float:
	var sum := 0.0
	for id: String in worn.values():
		if id != "":
			sum += Gear.ITEMS[id].gives.get(what, 0.0)
	if blessing != "":
		sum += Blessing.ALL[blessing].gives.get(what, 0.0)
	return sum + GymTree.boon(what, up)

## Once a day, for nothing.
func pray(where: String) -> bool:
	if prayed_on == day:
		return false
	prayed_on = day
	prayed_at = minute
	blessing = Blessing.draw(day, where, delivered_total + money)
	toast.emit("%s: %s today" % [where, Blessing.ALL[blessing].text], GOOD)
	return true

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

## The same with yoga: how much of that gets through to your hands.
func shaky() -> float:
	return unruly() * (1.0 - boon("steady"))

## Seconds to hand something over: anything heavy or big has to be untied and lifted down first.
func handover_time(p := {}) -> float:
	var lift := 0.0
	if p.get("kind", "fare") != "fare":
		lift = 0.07 * maxf(0.0, p.kg - 10.0) + 0.35 * maxf(0.0, p.slots - 3.0)
	return (2.0 + lift) * (1.0 - boon("quick"))

func fuel_price() -> int:
	return news.price(int(ceil((1.0 - fuel) * stat("fill"))), "fuel", here)

func repair_price() -> int:
	return _less(news.price(int(ceil((1.0 - condition) * 110.0)), "repair", here), "repair")

func burn(metres: float) -> void:
	fuel = drain(fuel, metres / stat("range") * (1.0 - boon("thrift")))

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
func start_day(late := false) -> void:
	rng.seed = hash("hanoi%d" % day) + delivered_total
	minute = maxf(wake, NOON) if late else wake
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
		settles[k] = 0.0
	bites.clear()
	if prayed_on != day: # up again on the same date: it still holds
		blessing = ""
	prayed_at = minf(prayed_at, minute)
	weather.roll(day)
	exposure.clear()
	graph.roll_day(rng)
	news.roll(day, events)
	graph.set_events(events, news.gather)
	_dig()
	day_log = {"fees": 0, "tips": 0, "fuel": 0, "repair": 0, "food": 0, "fines": 0, "drops": 0, "late": 0, "metres": 0.0, "failed": 0, "best_streak": 0, "rent": 0, "company": 0, "bank": 0, "gym": 0, "passed_out": false}
	for w in CityData.WAREHOUSES:
		offers[w.id] = []
		for i in _stock_size():
			_restock_one(w)
	_restock_at = minute + 8.0
	_job_at = minute + 25.0
	running = true
	company.open_day()
	company.clock_in()
	cargo_changed.emit()
	route_changed.emit()
	if refund > 0:
		toast.emit("%s back for things that are no longer sold" % cash(refund), GOOD)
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
		_job_at = minute + 190.0 * (1.0 - boon("jobs"))
		special_job()
	company.work(minute)
	while minute >= DAWN:
		_new_date()
	if energy <= 0.0:
		pass_out()

## Too far from a bed: you drop off at the side of the road and wake up right there, and tomorrow you
## feel it.
func pass_out() -> void:
	if running:
		groggy = true
		day_log.passed_out = true
		rough = rider if rider.is_finite() else Vector2.INF
		end_day()

## There is no closing time: the day is over when you go to bed, or pass out.
func end_day() -> void:
	if running:
		running = false
		shift_over.emit()

## Still out at 06:00: the calendar turns, and you are as tired as before.
func _new_date() -> void:
	day_log.company += company.settle(day + 1, true)
	day += 1
	dawns += 1
	minute -= DAY
	_restock_at -= DAY
	_job_at -= DAY
	blessing = ""
	for k in perks:
		perks[k] -= DAY
		settles[k] -= DAY
		sick_from[k] -= DAY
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
	company.open_day()
	_dig(rider)
	dawn.emit()

## Today's roadworks: not where a place to visit is, nor where somebody waits for a parcel.
func _dig(me := Vector2.INF) -> void:
	var home := poi(bed)
	works = Roadworks.plan(graph, day, needed_roads(me != Vector2.INF), home.stop if not home.is_empty() else Vector2.ZERO, me, 330.0)
	var rocks := TamDao.slide(graph, day, weather) if Roadworks.enabled else {}
	if not rocks.is_empty() and (me == Vector2.INF or me.distance_to(rocks.at) > 330.0):
		works.append(rocks)

## The ids of roads that have to stay open; `out` when you are on the road already.
func needed_roads(out: bool) -> Dictionary:
	var kept := {}
	if rough.is_finite():
		kept[graph.locate(rough).edge] = true
	for p in city.pois:
		kept[graph.locate(p.stop).edge] = true
	for p in shrines:
		kept[p.edge] = true
	for o in news.offers:
		kept[graph.locate(o.at).edge] = true
	for s in route:
		kept[graph.locate(stop_pos(s)).edge] = true
	for p in cargo:
		kept[p.edge] = true
	if out: # with parcels on the shelves that go somewhere
		for w in offers:
			for p in offers[w]:
				kept[p.edge] = true
	return kept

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
	if KINDS.bulky.lvl <= level() and rng.randf() < HAULAGE:
		pool = ["bulky"]
	if "midautumn" in events and rng.randf() < 0.35:
		pool = ["mooncake"]
	elif night and rng.randf() < 0.45 or minute > Calendar.KICK_OFF and "football" in events and rng.randf() < 0.4: # hungry people
		pool = ["food"]
	if w.id == field_depot() and minute < HARVEST and rng.randf() < FIELD_TRIPS and offers[w.id].filter(func(p): return p.kind == "field").size() < 2 and _plots(w.id).size():
		pool = ["field"]
	if w.id != "td_kho" and level() > 0 and not city.hills.is_empty() and minute < 900.0 and rng.randf() < 0.05 and not offers[w.id].any(func(p): return p.kind == "hill"): # now and then all the way up the mountain
		pool = ["hill"]
	offers[w.id].append(make_parcel(pool[rng.randi() % pool.size()], w))

## The warehouse furthest east, which works for the farmers.
func field_depot() -> String:
	var best: Dictionary = CityData.WAREHOUSES[0]
	for w in CityData.WAREHOUSES:
		if w.at[0] > best.at[0]:
			best = w
	return best.id

## Where they wait: on the banks between the rice, not too far from there.
func _plots(wid: String) -> Array:
	var from: Vector2 = poi(wid).stop
	return city.field_spots().filter(func(a): return a.stop.distance_to(from) < 420.0 and not graph.edges[a.edge].barred())

## An odd, well-paid thing to move turns up at one of the depots.
func special_job(kind := "") -> Dictionary:
	var pool := JOBS.filter(func(k): return KINDS[k].slots[1] <= capacity() and KINDS[k].lvl <= level() and (k != "peach" or "rush" in events or rng.randf() < 0.4))
	if "rush" in events and "peach" in pool:
		pool = ["peach"]
	if kind == "":
		kind = pool[rng.randi() % pool.size()] if pool.size() else ""
	if kind == "":
		return {}
	var depots := CityData.WAREHOUSES.filter(func(d): return d.id != "td_kho" and depot_open(d.id) and depot_open(d.id, minute + 60.0)) # time to get there
	if depots.is_empty():
		return {}
	var w: Dictionary = depots[rng.randi() % depots.size()]
	var p := make_parcel(kind, w)
	offers[w.id].append(p)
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
	return depot_open(wid) and offers.get(wid, []).any(func(p): return p.kind in JOBS or p.kind == "field")

## Whoever is on the back seat, or {}.
func passenger() -> Dictionary:
	for p in cargo:
		if p.get("kind", "") == "fare":
			return p
	return {}

func take_passenger(who: String, temper: String, look: int, to: Dictionary, fee: int, direct: float, rush: float, trip := "", legs := [], face := "face") -> void:
	_next_id += 1
	var spare := direct * (rush - 1.0) + 9.0
	var p := {"id": _next_id, "kind": "fare", "name": who, "slots": 0, "kg": rng.randf_range(KINDS.fare.kg[0], KINDS.fare.kg[1]), # they lean with you, so they count for less than they weigh
		"fee": fee, "due": minute + direct + spare, "spare": spare, "direct": direct, "frag": KINDS.fare.frag, "cond": 1.0, "from": "", "edge": to.edge, "s": to.s, "stop": to.stop,
		"door": to.door, "out": to.out, "label": to.label, "district": to.district, "temper": temper, "look": look, "face": face, "fun": 0.0, "trip": trip, "legs": legs.duplicate(), "twist": ""}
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
	walked_out.emit(p.get("face", "face"), "%s got off" % p.name, "Rough ride: no pay")

var pickups := {}                  ## stops at people you have agreed to fetch, see Fares.accept

func poi(id: String) -> Dictionary:
	if pickups.has(id):
		return pickups[id]
	for p in city.pois:
		if p.id == id:
			return p
	for p in shrines:
		if p.id == id:
			return p
	return {}

## How far from a depot customers live, in metres. New couriers get short trips.
func reach() -> float:
	return 430.0 + 150.0 * level()

var _by_district := {}
func in_district(which: int) -> Array:
	if not _by_district.has(which):
		_by_district[which] = city.addresses.filter(func(a): return a.district == which)
	return _by_district[which] if _by_district[which].size() else city.addresses

func _in_reach(id: String, from: Vector2) -> Array:
	var key := [id, level()]
	if not _reach_cache.has(key):
		var far := reach()
		_reach_cache[key] = city.addresses.filter(func(a):
			var d: float = a.stop.distance_to(from)
			return d > 90.0 and d < far)
	return _reach_cache[key]

const TO_PLACE := 0.15             ## how many parcels go to a landmark: a ministry, a temple, the station
const LONG_HAUL := 0.03            ## how many go right across town, and how many more with every level
const HAUL_FAR := 1500.0

## Now and then another address than an ordinary one near by, so that every part of the map gets parcels.
func _special(from: Vector2, addr: Dictionary) -> Dictionary:
	var roll := rng.randf()
	var far := reach()
	var some := []
	if roll < TO_PLACE:
		if _places.is_empty() or _places_of != graph:
			_places = Places.all(graph)
			_places_of = graph
		some = _places.filter(func(a): return a.stop.distance_to(from) > 90.0 and a.stop.distance_to(from) < far)
	elif roll < TO_PLACE + LONG_HAUL * (1 + level()):
		var where := rng.randi() % CityData.DISTRICTS.size() # every district as often as the next
		some = city.addresses.filter(func(a): return a.district == where and a.stop.distance_to(from) >= far and a.stop.distance_to(from) < HAUL_FAR)
	return addr if some.is_empty() else some[rng.randi() % some.size()]

const HAULS := 0.42                ## share of a bike's strength that one thing may weigh

## Whether this bike can be asked to move a big thing: it has the room and the strength.
func can_haul(big: Dictionary) -> bool:
	return big.slots <= maxi(capacity(), 6) and (big.kg[0] + big.kg[1]) * 0.5 <= strength() * HAULS

func _asked(big: Dictionary) -> float:
	return 0.2 + big.kg[1] / (strength() * HAULS)

const OFF_PACE := 4.5              ## m/s along the banks between the fields

func make_parcel(kind: String, w: Dictionary) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	var from := poi(w.id)
	var addr: Dictionary
	# Lean towards one district per batch, so good bundles exist.
	var pool := _in_reach(w.id, from.stop)
	var fav: int = pool[hash([int(minute / 90.0), w.id, day]) % pool.size()].district
	for i in 12:
		addr = pool[rng.randi() % pool.size()]
		if graph.edges[addr.edge].barred():
			continue
		if addr.district == fav or rng.randf() < 0.35:
			break
	addr = _special(from.stop, addr)
	if kind == "field":
		var out := _plots(w.id)
		addr = out[rng.randi() % out.size()]
	elif kind == "hill":
		var up := city.hills.filter(func(a): return not graph.edges[a.edge].barred())
		addr = up[rng.randi() % up.size()]
	while graph.edges[addr.edge].barred(): # nobody can be reached on a walking street or behind roadworks
		addr = pool[rng.randi() % pool.size()]
	if not _depot_times.has(w.id): # an average day without hotspots, so it never changes
		graph.weather = null
		graph.ordinary = true
		_depot_times[w.id] = graph.explore({"edge": from.edge, "s": from.s}, 720.0, 0.9, false)
		graph.weather = weather
		graph.ordinary = false
	var secs := graph.time_to(_depot_times[w.id], addr)
	secs += addr.get("off", 0.0) / OFF_PACE
	var direct := secs * MIN_PER_SEC
	var metres := secs * 7.5
	var slots := rng.randi_range(k.slots[0], k.slots[1])
	var kg: Array = k.kg
	var big := {}
	var name := ""
	if kind == "bulky": # nothing that would never fit on this bike
		var fits := HEAVY.keys().filter(func(n): return can_haul(HEAVY[n]))
		var sum: float = fits.map(func(n): return _asked(HEAVY[n])).reduce(func(a, b): return a + b)
		var at := rng.randf() * sum # the stronger the bike, the heavier the jobs that come
		name = fits[-1]
		for n in fits:
			at -= _asked(HEAVY[n])
			if at < 0.0:
				name = n
				break
		big = HEAVY[name]
		slots = big.slots
		kg = big.kg
	var fee: float = k.fee + metres * 0.036 * (1.0 + k.fee / 60.0) + (slots - k.slots[0]) * 6
	fee = (fee + big.get("extra", 0)) * rng.randf_range(0.9, 1.15) * fee_factor()
	var due: float = minute + direct * k.k + rng.randf_range(k.slack[0], k.slack[1])
	due += 20.0 * weather.water(minute + 30.0) # customers know the streets are under water
	_next_id += 1
	var p := {"id": _next_id, "kind": kind, "name": name if name != "" else k.names[rng.randi() % k.names.size()], "slots": slots,
		"kg": rng.randf_range(kg[0], kg[1]), "fee": int(round(fee)), "due": due, "direct": direct,
		"frag": big.get("frag", k.frag), "cond": 1.0, "from": w.id, "edge": addr.edge, "s": addr.s, "stop": addr.stop,
		"door": addr.door, "out": addr.out, "label": addr.label, "district": addr.district}
	if addr.has("off"):
		p.off = addr.off
	return p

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
		m += (path.time + 1.5 + to.get("off", 0.0) / OFF_PACE) * MIN_PER_SEC
		out.append({"path": path, "eta": m, "dist": path.dist})
		m += (handover_time(to) if s.has("pkg") else 1.0) * MIN_PER_SEC
		m += to.get("off", 0.0) / OFF_PACE * MIN_PER_SEC # and back to the road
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
	var score := func(order: Array) -> float:
		var m := minute
		var late := 0.0
		var at := 0
		for i in order:
			m += t[at][i]
			var s: Dictionary = route[i - 1]
			if s.has("pkg"):
				late += maxf(0.0, m - locs[i].due + 4.0)
				m += handover_time(locs[i]) * MIN_PER_SEC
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
	var fee: float = p.fee * lerpf(0.35, 1.0, p.cond) * (1.0 + boon("fares") + stat("fares") if p.kind == "fare" else 1.0)
	var tip := 0.0
	var stars := 5.0
	if late > 0.0:
		fee *= clampf(0.75 - late / 160.0, 0.3, 0.75)
		stars = clampf(3.6 - late / 25.0, 1.0, 3.6)
		day_log.late += 1
	else:
		tip = fee * (boon("tips") + minf(0.05 * (streak - 1), 0.4) + maxf(0.0, rating - 4.0) * 0.12)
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
	company.did(Company.sort_of(p), 1)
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

## Pay for a good turn at the roadside, see Errand.
func helped(fee: int, tip: int) -> void:
	money += fee + tip
	day_log.fees += fee
	day_log.tips += tip

const KNOCK_BIKE := 0.01           ## share of the bike a knock costs, per unit of force

## Knock the bike and shake the cargo. force is impact speed in m/s.
const BOLT := 0.32                 ## share of the bike that lightning costs, besides the fall

func scorch() -> void:
	condition = maxf(0.0, condition - BOLT * stat("tough"))
	toast.emit("Struck by lightning!", BAD)

func hurt(force: float) -> void:
	condition = maxf(0.0, condition - force * KNOCK_BIKE * stat("tough") * (1.0 - boon("tough")))
	for p in cargo:
		if p.frag > 0.0:
			p.cond = maxf(0.0, p.cond - force * 0.028 * p.frag * stat("soft"))

const DROWN := 0.045               ## share of the bike a second in the deepest water costs once the engine is full of it

## Riding on with water in the engine. `deep` is 0 where it hardly reaches it, 1 in the deepest flood.
func drown(deep: float, dt: float) -> void:
	condition = maxf(0.0, condition - DROWN * lerpf(0.4, 1.0, deep) * sealed() * dt)

## Share of the flood's harm that gets through what you wear.
func sealed() -> float:
	return maxf(0.0, 1.0 - boon("seal")) * (0.7 if on_four() else 1.0)

const FALL_BIKE := [0.17, 0.026]   ## share of the bike a fall costs: fixed, plus per unit of force
const FALL_CARGO := 0.07           ## damage to a fully fragile parcel per unit of force
const FALL_STURDY := 0.2           ## how fragile ordinary parcels count as in a fall

## Coming off the bike. Far worse than a knock: it wrecks the bike and every
## parcel takes some of it.
func fall(force: float) -> void:
	var eased: float = (1.0 - GymTree.boon("pad", up)) * (1.0 - FULL_PAD * taste("full") if has_perk("full") else 1.0)
	for id: String in worn.values(): # each takes its share of what is left
		if id != "":
			eased *= 1.0 - Gear.ITEMS[id].gives.get("pad", 0.0)
	if blessing != "":
		eased *= 1.0 - Blessing.ALL[blessing].gives.get("pad", 0.0)
	condition = maxf(0.0, condition - (FALL_BIKE[0] + force * FALL_BIKE[1]) * stat("tough") * eased)
	for p in cargo:
		p.cond = maxf(0.0, p.cond - force * FALL_CARGO * maxf(p.frag, FALL_STURDY) * stat("soft") * eased)
	_smash(cargo.filter(breaks))

## Whether one fall is the end of it, whatever you wear and ride.
static func breaks(p: Dictionary) -> bool:
	return KINDS.get(p.get("kind", ""), {}).get("breaks", false)

## These deliveries have failed: off the bike and off the route, without pay.
func _smash(lost: Array) -> void:
	if lost.is_empty():
		return
	for p in lost:
		cargo.erase(p)
		_drop_stop({"pkg": p.id})
		day_log.failed += 1
		rating = lerpf(rating, 1.0, 0.06)
	streak = 0
	cargo_changed.emit()
	broke.emit("%d fragile parcels lost" % lost.size() if lost.size() > 1 else "%s %s" % [lost[0].name, "lost" if lost[0].name == "Live carp" else "smashed"], "Delivery failed: no pay")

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

## What the next level of it costs here, or -1 when there is none.
func lesson(id: String) -> int:
	return news.price(GymTree.NODES[id].cost[up[id]], "gym", here) if up[id] < GymTree.peak(id) else -1

func can_train(id: String) -> bool:
	return GymTree.is_open(id, up) and up[id] < GymTree.peak(id) and money >= lesson(id)

func train(id: String) -> bool:
	if not can_train(id):
		return false
	var cost := lesson(id)
	money -= cost
	day_log.gym += cost
	up[id] += 1
	cargo_changed.emit()
	return true

func part_cost(id: String, i: int) -> int:
	var c: Array = BIKES[id].parts[i].cost
	var lv: int = owned[id].lv[i] if owned.has(id) else 0
	return c[lv] if lv < c.size() else -1

func buy_part(id: String, i: int) -> bool:
	var c := part_cost(id, i)
	if not has_bike(id) or c < 0 or money < c:
		return false
	money -= c
	owned[id].lv[i] += 1
	cargo_changed.emit()
	return true

func buy_bike(id: String) -> bool:
	if has_bike(id) or money < BIKES[id].price:
		return false
	money -= BIKES[id].price
	if id == trial: # you keep the one you are on
		trial = ""
	else:
		owned[id] = _new_bike(id)
	return true

## Whether a bike is yours, not just lent to you.
func has_bike(id: String) -> bool:
	return owned.has(id) and id != trial

## The barn in the village: gets you on any bike, without owning it, until you change in a garage or the day is over.
func test_ride(id: String) -> bool:
	if has_bike(id):
		return ride_bike(id)
	if id == bike or used() > int(BIKES[id].slots):
		return false
	if trial == "":
		_left = bike
		owned[bike].fuel = fuel
		owned[bike].condition = condition
	else:
		owned.erase(trial)
	owned[id] = _new_bike(id)
	trial = id
	bike = id
	fuel = 1.0
	condition = 1.0
	cargo_changed.emit()
	return true

## Back on your own, as you left it.
func end_trial() -> void:
	if trial == "":
		return
	owned.erase(trial)
	trial = ""
	bike = _left
	fuel = owned[bike].fuel
	condition = owned[bike].condition
	cargo_changed.emit()

## Gets on another of your bikes. The one you leave keeps its fuel and its dents.
func ride_bike(id: String) -> bool:
	if id == bike or not has_bike(id) or used() > int(stat("slots", id)):
		return false
	owned[bike].fuel = fuel
	owned[bike].condition = condition
	if trial != "":
		owned.erase(trial)
		trial = ""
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
	end_trial()
	day_log.day = day
	company.clock_out()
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
		var lent := trial != "" # a career that is read again starts on your own bike
		var mine := owned.duplicate()
		mine.erase(trial)
		f.store_string(JSON.stringify({"v": 2, "played": Time.get_unix_time_from_system(), "money": money, "day": day, "rating": rating, "total": delivered_total,
			"up": up, "tree": 1, "gear": gear.keys(), "worn": worn, "bike": _left if lent else bike, "owned": mine, "fuel": owned[_left].fuel if lent else fuel, "condition": owned[_left].condition if lent else condition, "won": won,
			"wake": wake, "luck": luck, "bed": bed, "rough": [rough.x, rough.y] if rough.is_finite() else [], "homes": homes.keys(), "groggy": groggy, "company": company.pack(), "bank": bank.pack()}))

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
	luck = int(d.get("luck", luck))
	var out = d.get("rough", [])
	if out is Array and out.size() == 2:
		rough = Vector2(float(out[0]), float(out[1]))
	wake = clampf(float(d.get("wake", MORNING)), MORNING, 1260.0)
	for id in d.get("gear", []):
		if Gear.ITEMS.has(id):
			gear[id] = true
		elif Gear.GONE.get(id) is String:
			gear[Gear.GONE[id]] = true
		else:
			refund += Gear.GONE.get(id, 0)
	if d.get("worn") is Dictionary:
		for s in worn:
			var id := str(d.worn.get(s, ""))
			id = str(Gear.GONE.get(id, id))
			worn[s] = id if gear.has(id) and Gear.ITEMS[id].slot == s else ""
	for k in d.up:
		if k == "phone" and int(d.up[k]) > 0: # used to be trained like a skill; now it is a thing you carry
			worn.phone = "pro" if int(d.up[k]) > 1 else "smart"
			gear[worn.phone] = true
			if int(d.up[k]) > 2: # its third level planned the stop order, which is gone
				refund += 600
		elif up.has(k):
			if d.has("tree") or d.get("fades") is Dictionary: # for a while it was paid for with stamina alone
				up[k] = clampi(int(d.up[k]), 0, GymTree.peak(k))
			else: # from before the tree: all of it comes back, to spend on that
				for i in clampi(int(d.up[k]), 0, 3):
					refund += TAUGHT[k][i]
		elif RETIRED.has(k): # paid back: these are bike parts or gear now, or gone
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
