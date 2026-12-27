class_name Gear
## What you wear and carry, one thing in each slot, and where in the city it is sold;
## and the gyms and sports clubs that train you. GS keeps what you own (GS.gear, GS.worn).

const SLOTS := {"hat": "Hat", "watch": "Watch", "phone": "Phone", "clothes": "Clothes"}
const BARE := {"hat": "Bareheaded", "watch": "No watch", "phone": "Your old phone", "clothes": "Your old shirt"}

## gives: see GS.boon for who asks for what. stamina, tips, fares, dry and calls are shares,
## balance is m/s of knock, up is seconds, grace is minutes, spot is metres.
const ITEMS := {
	"non_la":   {"slot": "hat", "name": "Nón lá", "desc": "Shade: 10% more stamina", "price": 60, "gives": {"stamina": 0.1}},
	"helmet":   {"slot": "hat", "name": "Half helmet", "desc": "You fall less", "price": 180, "gives": {"balance": 0.9}},
	"fullface": {"slot": "hat", "name": "Full-face helmet", "desc": "Fall far less, up sooner", "price": 520, "gives": {"balance": 1.8, "up": 0.3}},
	"digital":  {"slot": "watch", "name": "Digital watch", "desc": "4 minutes late is on time", "price": 120, "gives": {"grace": 4.0}},
	"sport":    {"slot": "watch", "name": "Sports watch", "desc": "15% more stamina", "price": 380, "gives": {"stamina": 0.15}},
	"gold":     {"slot": "watch", "name": "Gold watch", "desc": "Passengers pay 15% more", "price": 1600, "gives": {"fares": 0.15}},
	"smart":    {"slot": "phone", "name": "Smart phone", "desc": "Maps show jams", "price": 130, "gives": {"jams": 1.0}},
	"pro":      {"slot": "phone", "name": "Pro phone", "desc": "Jams and police on maps", "price": 390, "gives": {"jams": 1.0, "police": 1.0}},
	"rider":    {"slot": "phone", "name": "Riders' phone", "desc": "Pro, calls, police sooner", "price": 850, "gives": {"jams": 1.0, "police": 1.0, "spot": 90.0, "calls": 0.4}},
	"poncho":   {"slot": "clothes", "name": "Rain poncho", "desc": "Rain is less slippery", "price": 90, "gives": {"dry": 0.45}},
	"courier":  {"slot": "clothes", "name": "Rider's jacket", "desc": "+8% on-time tips", "price": 380, "gives": {"tips": 0.08}},
	"armour":   {"slot": "clothes", "name": "Armoured jacket", "desc": "Fall less, up sooner", "price": 700, "gives": {"balance": 1.3, "up": 0.3}},
	"suit":     {"slot": "clothes", "name": "Tailored suit", "desc": "+20% on-time tips", "price": 1300, "gives": {"tips": 0.2}},
}

## `at`: roughly where; the builder finds the nearest free lot on a street. `sells`: slots.
const SHOPS := [
	{"id": "sh_non", "name": "Mũ Nón Hàng Nón", "at": [-20, -120], "sells": ["hat"], "col": "d8a13c"},
	{"id": "sh_dongho", "name": "Đồng Hồ Hàng Đào", "at": [60, -60], "sells": ["watch"], "col": "4a6fae"},
	{"id": "sh_phone", "name": "Điện Thoại Thái Hà", "at": [-300, 215], "sells": ["phone"], "col": "3f9a8c"},
	{"id": "sh_ao", "name": "Thời Trang Chùa Bộc", "at": [-330, 390], "sells": ["clothes"], "col": "c65b86"},
	{"id": "sh_caugiay", "name": "Chợ Đồ Cầu Giấy", "at": [-520, 120], "sells": ["hat", "watch", "phone", "clothes"], "col": "8a62b8"},
	{"id": "sh_gialam", "name": "Chợ Đồ Gia Lâm", "at": [540, 40], "sells": ["hat", "watch", "phone", "clothes"], "col": "8a62b8"},
]

## `trains`: which of GS.UPGRADES.
const GYMS := [
	{"id": "gym_langha", "name": "Gym Láng Hạ", "at": [-400, 230], "trains": ["strength", "stamina"], "col": "b8433a"},
	{"id": "gym_haiba", "name": "Gym Bạch Mai", "at": [120, 390], "trains": ["strength", "stamina"], "col": "b8433a"},
	{"id": "club_tayho", "name": "CLB Cầu Lông Tây Hồ", "at": [-199, -480], "trains": ["reflex", "hands"], "col": "3f8f5a"},
	{"id": "club_cg", "name": "Võ Đường Cầu Giấy", "at": [-560, -60], "trains": ["reflex", "hands"], "col": "3f8f5a"},
	{"id": "club_lb", "name": "CLB Thể Thao Long Biên", "at": [470, -60], "trains": ["strength", "stamina", "reflex", "hands"], "col": "3f8f5a"},
]
const SESSION := 45.0              ## game minutes a training session takes
