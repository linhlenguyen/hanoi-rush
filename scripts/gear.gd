class_name Gear
## What you wear and carry, one thing in each slot, and where in the city it is sold;
## and the gyms and sports clubs that train you. GS keeps what you own (GS.gear, GS.worn).

const SLOTS := {"hat": "Hat", "watch": "Watch", "phone": "Phone", "clothes": "Clothes"}
const BARE := {"hat": "Your old helmet", "watch": "No watch", "phone": "Your old phone", "clothes": "Your old shirt"}

## gives: see GS.boon for who asks for what. stamina, tips, fares, dry and calls are shares,
## balance is m/s of knock, up is seconds, grace is minutes, spot is metres, lift is the
## share of a load you no longer feel, rescue brings a rider when the tank or the bike is
## completely empty (see Mates). Plain things give nothing: they are for looks.
## How each of them looks on the rider is in Models._hat and Models._clothes.
const PLAIN := "Just for looks"
const ITEMS := {
	"cap":      {"slot": "hat", "name": "Baseball cap", "desc": PLAIN, "price": 20, "gives": {}},
	"mu_coi":   {"slot": "hat", "name": "Mũ cối", "desc": PLAIN, "price": 35, "gives": {}},
	"beanie":   {"slot": "hat", "name": "Woolly hat", "desc": PLAIN, "price": 15, "gives": {}},
	"non_la":   {"slot": "hat", "name": "Nón lá", "desc": "Shade: 10% more stamina", "price": 60, "gives": {"stamina": 0.1}},
	"helmet":   {"slot": "hat", "name": "Half helmet", "desc": "You fall less", "price": 180, "gives": {"balance": 0.9}},
	"fullface": {"slot": "hat", "name": "Full-face helmet", "desc": "Fall far less, up sooner", "price": 520, "gives": {"balance": 1.8, "up": 0.3}},
	"visor":    {"slot": "hat", "name": "Visor helmet", "desc": "Fall less, safer in rain", "price": 320, "gives": {"balance": 0.7, "dry": 0.2}},
	"club":     {"slot": "hat", "name": "Riders' club helmet", "desc": "Fall less, help if stuck", "price": 380, "gives": {"balance": 0.9, "rescue": 1.0}},
	"cat":      {"slot": "hat", "name": "Cat-ear helmet", "desc": "+6% on-time tips", "price": 260, "gives": {"tips": 0.06}},
	"plastic":  {"slot": "watch", "name": "Plastic watch", "desc": PLAIN, "price": 15, "gives": {}},
	"leather":  {"slot": "watch", "name": "Leather watch", "desc": PLAIN, "price": 50, "gives": {}},
	"digital":  {"slot": "watch", "name": "Digital watch", "desc": "4 minutes late is on time", "price": 120, "gives": {"grace": 4.0}},
	"sport":    {"slot": "watch", "name": "Sports watch", "desc": "15% more stamina", "price": 380, "gives": {"stamina": 0.15}},
	"sos":      {"slot": "watch", "name": "SOS watch", "desc": "Riders help when stuck", "price": 240, "gives": {"rescue": 1.0}},
	"pocket":   {"slot": "watch", "name": "Pocket watch", "desc": "7 minutes late is on time", "price": 340, "gives": {"grace": 7.0}},
	"clever":   {"slot": "watch", "name": "Smart watch", "desc": "+10% stamina, 4 min grace", "price": 640, "gives": {"stamina": 0.1, "grace": 4.0}},
	"gold":     {"slot": "watch", "name": "Gold watch", "desc": "Passengers pay 15% more", "price": 1600, "gives": {"fares": 0.15}},
	"smart":    {"slot": "phone", "name": "Smart phone", "desc": "Maps show jams", "price": 130, "gives": {"jams": 1.0}},
	"dual":     {"slot": "phone", "name": "Two-SIM phone", "desc": "Jams, more ride calls", "price": 270, "gives": {"jams": 1.0, "calls": 0.25}},
	"pro":      {"slot": "phone", "name": "Pro phone", "desc": "Jams and police on maps", "price": 390, "gives": {"jams": 1.0, "police": 1.0}},
	"rider":    {"slot": "phone", "name": "Riders' phone", "desc": "Pro, calls, police sooner", "price": 850, "gives": {"jams": 1.0, "police": 1.0, "spot": 90.0, "calls": 0.4}},
	"tee":      {"slot": "clothes", "name": "White T-shirt", "desc": PLAIN, "price": 15, "gives": {}},
	"flag":     {"slot": "clothes", "name": "Red star T-shirt", "desc": PLAIN, "price": 25, "gives": {}},
	"football": {"slot": "clothes", "name": "Football shirt", "desc": PLAIN, "price": 40, "gives": {}},
	"denim":    {"slot": "clothes", "name": "Denim jacket", "desc": PLAIN, "price": 80, "gives": {}},
	"poncho":   {"slot": "clothes", "name": "Rain poncho", "desc": "Rain is less slippery", "price": 90, "gives": {"dry": 0.45}},
	"sun":      {"slot": "clothes", "name": "Sun jacket", "desc": "12% more stamina", "price": 140, "gives": {"stamina": 0.12}},
	"belt":     {"slot": "clothes", "name": "Lifting belt", "desc": "Loads feel 15% lighter", "price": 260, "gives": {"lift": 0.15}},
	"courier":  {"slot": "clothes", "name": "Rider's jacket", "desc": "+8% on-time tips", "price": 380, "gives": {"tips": 0.08}},
	"vest":     {"slot": "clothes", "name": "Riders' club vest", "desc": "Riders help when stuck", "price": 200, "gives": {"rescue": 1.0}},
	"armour":   {"slot": "clothes", "name": "Armoured jacket", "desc": "Fall less, up sooner", "price": 700, "gives": {"balance": 1.3, "up": 0.3}},
	"aodai":    {"slot": "clothes", "name": "Áo dài", "desc": "Passengers pay 10% more", "price": 650, "gives": {"fares": 0.1}},
	"suit":     {"slot": "clothes", "name": "Tailored suit", "desc": "+20% on-time tips", "price": 1300, "gives": {"tips": 0.2}},
}

## `at`: roughly where; the builder finds the nearest free lot on a street. `sells`: which of ITEMS;
## no two shops have the same things, and some are sold in one place only.
const SHOPS := [
	{"id": "sh_non", "name": "Mũ Nón Hàng Nón", "at": [-20, -120], "sells": ["mu_coi", "beanie", "non_la", "helmet", "club", "cat"], "col": "d8a13c"},
	{"id": "sh_dongho", "name": "Đồng Hồ Hàng Đào", "at": [60, -60], "sells": ["plastic", "leather", "digital", "sos", "pocket", "sport", "gold"], "col": "4a6fae"},
	{"id": "sh_phone", "name": "Điện Thoại Thái Hà", "at": [-300, 215], "sells": ["smart", "dual", "pro", "rider", "clever"], "col": "3f9a8c"},
	{"id": "sh_ao", "name": "Thời Trang Chùa Bộc", "at": [-330, 390], "sells": ["cap", "tee", "denim", "football", "vest", "courier", "aodai", "suit"], "col": "c65b86"},
	{"id": "sh_caugiay", "name": "Chợ Đồ Cầu Giấy", "at": [-520, 120], "sells": ["cap", "non_la", "helmet", "visor", "plastic", "digital", "smart", "tee", "poncho", "sun"], "col": "8a62b8"},
	{"id": "sh_gialam", "name": "Chợ Đồ Gia Lâm", "at": [540, 40], "sells": ["mu_coi", "fullface", "leather", "flag", "football", "poncho", "vest", "belt", "armour"], "col": "8a62b8"},
]

## `trains`: which of GS.UPGRADES.
const GYMS := [
	{"id": "gym_langha", "name": "Gym Láng Hạ", "at": [-400, 230], "trains": ["strength", "stamina", "core"], "col": "b8433a"},
	{"id": "gym_haiba", "name": "Gym Bạch Mai", "at": [120, 390], "trains": ["strength", "stamina", "rest"], "col": "b8433a"},
	{"id": "club_tayho", "name": "CLB Cầu Lông Tây Hồ", "at": [-199, -480], "trains": ["reflex", "hands", "calm"], "col": "3f8f5a"},
	{"id": "club_cg", "name": "Võ Đường Cầu Giấy", "at": [-560, -60], "trains": ["reflex", "tumble", "core"], "col": "3f8f5a"},
	{"id": "club_lb", "name": "CLB Thể Thao Long Biên", "at": [470, -60], "trains": ["stamina", "hands", "tumble", "calm", "rest"], "col": "3f8f5a"},
]

## The kinds of thing a shop has, in the order of SLOTS.
static func kinds(shop: Dictionary) -> Array:
	return SLOTS.keys().filter(func(s): return shop.sells.any(func(id): return ITEMS[id].slot == s))

const SESSION := 45.0              ## game minutes a training session takes
