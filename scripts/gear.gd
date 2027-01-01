class_name Gear
## What you wear and carry, one thing in each slot, and where in the city it is sold;
## and the gyms and sports clubs that train you. GS keeps what you own (GS.gear, GS.worn).

const SLOTS := {"hat": "Hat", "watch": "Watch", "phone": "Phone", "clothes": "Clothes", "mask": "Face mask"}
const BARE := {"hat": "Your old helmet", "watch": "No watch", "phone": "Your old phone", "clothes": "Your old shirt", "mask": "No face mask"}

## gives: see GS.boon for who asks for what. stamina, tips, fares, dry, sight (in heavy rain) and calls are shares,
## balance is m/s of knock, grace is minutes, spot is metres, zest is how much better a meal works and linger how
## much longer it lasts, both shares, for _food (phở too), _pho or _drink, narrow is a helmet you see less from, lift is the
## share of a load you no longer feel, carry the share it no longer slows your turns by, quick the share of a handover it saves,
## thrift the share of fuel, tough the share of the bike's damage from knocks, repair and meals the share of a bill,
## swift is top speed, jobs how much sooner the next special job comes in, pad the share of fall damage it saves, seal the share of the damage
## it saves in a flood, cool and filter how much slower heat and bad air get to you (see Exposure), and rescue makes you one of the riders' club, who bring you things (see Mates): more so with
## each piece you wear. Plain things give nothing: they are for looks.
## How each of them looks on the rider is in Models._hat and Models._clothes.
const PLAIN := "Just for looks"
## Things no longer sold: what an old save gets for one, another in its place or its price.
const GONE := {"digital": "rubber", "pocket": "rubber", "clever": "sport", "egg": 140, "courier": 380, "tee": 15, "football": 40,
	"club": 380, "sos": 240, "rider": 340, "vest": 200}
const ITEMS := {
	"cap":      {"slot": "hat", "name": "Baseball cap", "desc": PLAIN, "price": 20, "gives": {}},
	"mu_coi":   {"slot": "hat", "name": "Mũ cối", "desc": PLAIN, "price": 35, "gives": {}},
	"beanie":   {"slot": "hat", "name": "Woolly hat", "desc": PLAIN, "price": 15, "gives": {}},
	"non_la":   {"slot": "hat", "name": "Nón lá", "desc": "Shade: +8% stamina", "price": 160, "gives": {"stamina": 0.08}},
	"helmet":   {"slot": "hat", "name": "Half helmet", "desc": "Harder to fall", "price": 150, "gives": {"balance": 0.9}},
	"fullface": {"slot": "hat", "name": "Full-face helmet", "desc": "Reduce fall damage significantly, reduced vision", "price": 300, "gives": {"pad": 0.4, "narrow": 1.0}},
	"visor":    {"slot": "hat", "name": "Visor helmet", "desc": "Harder to fall, better grip and a clearer view in rain", "price": 260, "gives": {"balance": 0.7, "dry": 0.2, "sight": 0.45}},
	"snorkel":  {"slot": "hat", "name": "Snorkel and mask", "desc": "30% less flood damage", "price": 90, "gives": {"seal": 0.3}},
	"cat":      {"slot": "hat", "name": "Cat-ear helmet", "desc": "+6% on-time tips", "price": 260, "gives": {"tips": 0.06}},
	"chef":     {"slot": "hat", "name": "Chef's hat", "desc": "Food is 20% more effective", "price": 120, "gives": {"zest_food": 0.2}},
	"bowl":     {"slot": "hat", "name": "Phở bowl hat", "desc": "Phở is 20% more effective and lasts 20% longer", "price": 90, "gives": {"zest_pho": 0.2, "linger_pho": 0.2}},
	"retro":    {"slot": "hat", "name": "Retro helmet", "desc": "Easy on the throttle: 10% less fuel", "price": 140, "gives": {"thrift": 0.1}},
	"racing":   {"slot": "hat", "name": "Racing helmet", "desc": "+5% top speed, uses 5% more fuel", "price": 300, "gives": {"swift": 0.05, "thrift": -0.05}},
	"porter":   {"slot": "hat", "name": "Porter's cap", "desc": "Easier to turn with a heavy load", "price": 130, "gives": {"carry": 0.25}},
	"plastic":  {"slot": "watch", "name": "Plastic watch", "desc": PLAIN, "price": 15, "gives": {}},
	"leather":  {"slot": "watch", "name": "Leather watch", "desc": PLAIN, "price": 50, "gives": {}},
	"rubber":   {"slot": "watch", "name": "Rubber watch", "desc": "No penalty when less than 10 minutes late", "price": 180, "gives": {"grace": 10.0}},
	"elastic":  {"slot": "watch", "name": "Ultra-elastic rubber watch", "desc": "No penalty when less than 30 minutes late", "price": 450, "gives": {"grace": 30.0}},
	"sport":    {"slot": "watch", "name": "Sports watch", "desc": "+8% stamina", "price": 200, "gives": {"stamina": 0.08}},
	"gold":     {"slot": "watch", "name": "Gold watch", "desc": "Passengers pay 15% more", "price": 650, "gives": {"fares": 0.15}},
	"stop":     {"slot": "watch", "name": "Stopwatch", "desc": "25% faster parcel handover", "price": 220, "gives": {"quick": 0.25}},
	"mechanic": {"slot": "watch", "name": "Mechanic's watch", "desc": "Repairs are 20% cheaper", "price": 160, "gives": {"repair": 0.2}},
	"thermos":  {"slot": "watch", "name": "Thermos watch", "desc": "Coffee and tea are 20% more effective", "price": 120, "gives": {"zest_drink": 0.2}},
	"smart":    {"slot": "phone", "name": "Smart phone", "desc": "Maps show traffic", "price": 130, "gives": {"jams": 1.0}},
	"dual":     {"slot": "phone", "name": "Two-SIM phone", "desc": "More passenger ride calls", "price": 270, "gives": {"jams": 1.0, "calls": 0.25}},
	"pro":      {"slot": "phone", "name": "Hacker's phone", "desc": "Traffic lights turn green for you", "price": 600, "gives": {"jams": 1.0, "lights": 1.0}},
	"health":   {"slot": "phone", "name": "Health phone", "desc": "+6% stamina", "price": 220, "gives": {"jams": 1.0, "stamina": 0.06}},
	"eco":      {"slot": "phone", "name": "Eco phone", "desc": "Plans gentle rides: 15% less fuel", "price": 240, "gives": {"jams": 1.0, "thrift": 0.15}},
	"depot":    {"slot": "phone", "name": "Depot phone", "desc": "More special jobs", "price": 260, "gives": {"jams": 1.0, "jobs": 0.4}},
	"foodie":   {"slot": "phone", "name": "Foodie phone", "desc": "Food and drinks are 20% cheaper", "price": 150, "gives": {"jams": 1.0, "meals": 0.2}},
	"flag":     {"slot": "clothes", "name": "Red star T-shirt", "desc": PLAIN, "price": 25, "gives": {}},
	"denim":    {"slot": "clothes", "name": "Denim jacket", "desc": PLAIN, "price": 80, "gives": {}},
	"poncho":   {"slot": "clothes", "name": "Rain poncho", "desc": "Keeps you dry, better grip and a clearer view in rain", "price": 90, "gives": {"cover": 1.0, "dry": 0.45, "sight": 0.3}},
	"waders":   {"slot": "clothes", "name": "Waders", "desc": "50% less flood damage", "price": 160, "gives": {"seal": 0.5}},
	"trada":    {"slot": "clothes", "name": "Trà đá T-shirt", "desc": "Drinks last 20% longer", "price": 120, "gives": {"linger_drink": 0.2}},
	"apron":    {"slot": "clothes", "name": "Phở cook's apron", "desc": "Food lasts 20% longer", "price": 130, "gives": {"linger_food": 0.2}},
	"sun":      {"slot": "clothes", "name": "Sun jacket", "desc": "+10% stamina", "price": 220, "gives": {"stamina": 0.1}},
	"belt":     {"slot": "clothes", "name": "Lifting belt", "desc": "Loads feel 15% lighter and turn easier", "price": 260, "gives": {"lift": 0.15, "carry": 0.12}},
	"overalls": {"slot": "clothes", "name": "Mechanic's overalls", "desc": "Knocks damage the bike 30% less", "price": 180, "gives": {"tough": 0.3}},
	"armour":   {"slot": "clothes", "name": "Armoured jacket", "desc": "Significantly reduce fall damage", "price": 380, "gives": {"pad": 0.4}},
	"aodai":    {"slot": "clothes", "name": "Áo dài", "desc": "Passengers pay 10% more", "price": 380, "gives": {"fares": 0.1}},
	"suit":     {"slot": "clothes", "name": "Tailored suit", "desc": "+20% on-time tips", "price": 900, "gives": {"tips": 0.2}},
	"cloth":    {"slot": "mask", "name": "Cloth mask", "desc": "Pollution builds up 25% slower", "price": 15, "gives": {"filter": 0.25}},
	"ninja":    {"slot": "mask", "name": "Ninja sun mask", "desc": "Pollution and heat build up 20% slower", "price": 70, "gives": {"filter": 0.2, "cool": 0.2}},
	"carbon":   {"slot": "mask", "name": "Carbon filter mask", "desc": "Pollution builds up 50% slower", "price": 120, "gives": {"filter": 0.5}},
	"gas":      {"slot": "mask", "name": "Respirator", "desc": "Pollution builds up 75% slower", "price": 320, "gives": {"filter": 0.75}},
}

## The riders' club gear, off sale while Mates.HELP is off: to bring it back, move these up into ITEMS and out of GONE.
const CLUB := {
	"club":     {"slot": "hat", "name": "Riders' club helmet", "desc": "Reduce fall damage, member's assistance", "price": 380, "gives": {"pad": 0.2, "rescue": 1.0}},
	"sos":      {"slot": "watch", "name": "Rider watch", "desc": "Member's assistance", "price": 240, "gives": {"rescue": 1.0}},
	"rider":    {"slot": "phone", "name": "Riders' phone", "desc": "Member's assistance", "price": 340, "gives": {"rescue": 1.0}},
	"vest":     {"slot": "clothes", "name": "Riders' club vest", "desc": "Member's assistance", "price": 200, "gives": {"rescue": 1.0}},
}

const FASHION := ["hat", "clothes", "mask"]
const ELECTRONICS := ["watch", "phone"]
## `at`: roughly where; the builder finds the nearest free lot on a street. `sells`: every one of
## ITEMS in these slots.
const SHOPS := [
	{"id": "sh_non", "name": "Thời Trang Hàng Nón", "at": [-20, -120], "sells": FASHION, "col": "d8a13c"},
	{"id": "sh_dongho", "name": "Điện Tử Hàng Đào", "at": [60, -60], "sells": ELECTRONICS, "col": "4a6fae"},
	{"id": "sh_phone", "name": "Điện Tử Thái Hà", "at": [-300, 215], "sells": ELECTRONICS, "col": "3f9a8c"},
	{"id": "sh_ao", "name": "Thời Trang Chùa Bộc", "at": [-330, 390], "sells": FASHION, "col": "c65b86"},
	{"id": "sh_caugiay", "name": "Thời Trang Cầu Giấy", "at": [-520, 120], "sells": FASHION, "col": "8a62b8"},
	{"id": "sh_gialam", "name": "Thời Trang Gia Lâm", "at": [540, 40], "sells": FASHION, "col": "8a62b8"},
]

## Every one of them teaches the whole of GymTree.
const GYMS := [
	{"id": "gym_langha", "name": "Gym Láng Hạ", "at": [-400, 230], "col": "b8433a"},
	{"id": "gym_haiba", "name": "Gym Bạch Mai", "at": [120, 390], "col": "b8433a"},
	{"id": "club_tayho", "name": "CLB Cầu Lông Tây Hồ", "at": [-199, -480], "col": "3f8f5a"},
	{"id": "club_cg", "name": "Võ Đường Cầu Giấy", "at": [-560, -60], "col": "3f8f5a"},
	{"id": "club_lb", "name": "CLB Thể Thao Long Biên", "at": [470, -60], "col": "3f8f5a"},
]

## What a shop has on its shelves, or only its hats, watches...
static func stock(shop: Dictionary, slot := "") -> Array:
	return ITEMS.keys().filter(func(id): return ITEMS[id].slot in shop.sells and slot in ["", ITEMS[id].slot])
