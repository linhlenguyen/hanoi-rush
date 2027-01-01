class_name Company extends RefCounted
## Your own delivery company: an office and the riders who work from it, each on a bike of their own.
## They work while you do, from when you get up until you go to bed, and find jobs all over town by
## themselves. You can tell each what work to look for (JOBS) and in which part of town; how well somebody
## suits a job is up to their skills, their bike and their traits. What they take in is yours at once,
## there is no money but your own; the bills are paid when the date changes.

signal changed

const FEE := 1500                  ## to register, thousand dong
const BIG := 12                    ## riders that make you the biggest in town
const SIGN_ON := 3                 ## days of pay it costs to hire somebody; the first day is in it
const FULL_DAY := 600.0            ## minutes of work for a whole day's pay; a shorter day costs less
const DETOUR := 1.35               ## streets against a straight line
const PACE := 15.0                 ## metres a minute through town, by an ordinary rider
const RATE := 0.65                 ## thousand dong a minute, for ordinary work done by somebody ordinary
const HOT := 1.1                   ## what a job pays in a part of town that is busy today
const HOT_JOBS := 16               ## and how many of those there are in each

## Headquarters. desks: how many staff fit. Riders start the day there.
const OFFICES := [
	{"id": "of_giangvo", "name": "Tầng Trệt Cát Linh", "at": [-300, 40], "rent": 60, "price": 2000, "desks": 4, "floors": 2, "wall": "d9c9a0", "roof": "flat", "text": "One room at street level."},
	{"id": "of_longbien", "name": "Nhà Xưởng Long Biên", "at": [520, 90], "rent": 90, "price": 3000, "desks": 9, "floors": 1, "wall": "b9c4c9", "roof": "tin", "text": "Big and cheap, but over the river."},
	{"id": "of_phoco", "name": "Nhà Ống Hàng Bông", "at": [-40, -70], "rent": 150, "price": 5000, "desks": 7, "floors": 4, "wall": "e3b04b", "roof": "tile", "text": "Tube house, close to everything."},
	{"id": "of_caugiay", "name": "Văn Phòng Cầu Giấy", "at": [-500, 0], "rent": 190, "price": 6500, "desks": 11, "floors": 7, "wall": "cfd8df", "roof": "flat", "text": "Office block among the online shops."},
	{"id": "of_haiba", "name": "Tòa Nhà Hai Bà", "at": [130, 210], "rent": 320, "price": 11000, "desks": 18, "floors": 10, "wall": "9fb7c6", "roof": "flat", "text": "Ten floors and your name on top."},
]

## The work there is. skills: what it takes. n: parcels in one go. far: metres to the customer. busy: minutes
## of handing over, waiting, repairing. day: jobs in town for you on an ordinary day.
const JOBS := {
	"short":   {"name": "Short rides",   "skills": ["charm", "sense"],      "n": 1, "far": [250, 650],  "busy": 8.0,  "day": 22},
	"long":    {"name": "Long rides",    "skills": ["charm", "speed"],      "n": 1, "far": [900, 1600], "busy": 8.0,  "day": 14},
	"light":   {"name": "Light parcels", "skills": ["speed", "sense"],      "n": 5, "far": [250, 700],  "busy": 25.0, "day": 20},
	"heavy":   {"name": "Heavy parcels", "skills": ["strength", "stamina"], "n": 2, "far": [250, 700],  "busy": 24.0, "day": 16},
	"fragile": {"name": "Fragile goods", "skills": ["care", "strength"],    "n": 3, "far": [250, 700],  "busy": 20.0, "day": 16},
	"food":    {"name": "Food express",  "skills": ["speed", "stamina"],    "n": 4, "far": [200, 500],  "busy": 18.0, "day": 20},
	"help":    {"name": "Roadside help", "skills": ["care", "charm"],       "n": 1, "far": [0, 0],      "busy": 40.0, "day": 9},
}
const SKILLS := {"speed": "Speed", "care": "Care", "strength": "Strength", "charm": "Charm", "sense": "Shortcuts", "stamina": "Stamina"}
const GROWS := 11                  ## jobs that take a skill from 1 to 2; twice as many from 2 to 3, and so on

## What they ride. fit: how good it is for each kind of work, 1 to 5. pace: against an ordinary bike.
const RIDES := {
	"bicycle": {"name": "Bicycle",         "pace": 0.8,  "wage": 0,  "fit": {"short": 1, "long": 1, "light": 3, "heavy": 1, "fragile": 3, "food": 4, "help": 1}},
	"co50":    {"name": "Cò 50",           "pace": 0.92, "wage": 5,  "fit": {"short": 2, "long": 2, "light": 3, "heavy": 2, "fragile": 2, "food": 3, "help": 3}},
	"song110": {"name": "Sóng 110",        "pace": 1.0,  "wage": 10, "fit": {"short": 3, "long": 3, "light": 4, "heavy": 3, "fragile": 3, "food": 3, "help": 3}},
	"ebike":   {"name": "E-bike",          "pace": 0.92, "wage": 5,  "fit": {"short": 2, "long": 1, "light": 4, "heavy": 1, "fragile": 3, "food": 5, "help": 1}},
	"dien":    {"name": "Điện E1",         "pace": 1.08, "wage": 25, "fit": {"short": 4, "long": 2, "light": 4, "heavy": 2, "fragile": 4, "food": 5, "help": 2}},
	"lua125":  {"name": "Lụa 125",         "pace": 1.02, "wage": 25, "fit": {"short": 5, "long": 4, "light": 3, "heavy": 2, "fragile": 4, "food": 2, "help": 2}},
	"tour":    {"name": "Êm 250",          "pace": 1.1,  "wage": 40, "fit": {"short": 4, "long": 5, "light": 2, "heavy": 2, "fragile": 4, "food": 1, "help": 3}},
	"gio155":  {"name": "Gió 155",         "pace": 1.2,  "wage": 35, "fit": {"short": 2, "long": 4, "light": 5, "heavy": 1, "fragile": 1, "food": 5, "help": 3}},
	"racer":   {"name": "Bão 400",         "pace": 1.3,  "wage": 55, "fit": {"short": 1, "long": 5, "light": 5, "heavy": 1, "fragile": 1, "food": 5, "help": 3}},
	"trau150": {"name": "Trâu 150",        "pace": 0.92, "wage": 30, "fit": {"short": 2, "long": 3, "light": 3, "heavy": 5, "fragile": 3, "food": 2, "help": 4}},
	"sidecar": {"name": "Sidecar",         "pace": 0.88, "wage": 45, "fit": {"short": 3, "long": 3, "light": 2, "heavy": 5, "fragile": 5, "food": 1, "help": 5}},
	"cargo":   {"name": "Cargo trike",     "pace": 0.8,  "wage": 30, "fit": {"short": 1, "long": 1, "light": 3, "heavy": 5, "fragile": 5, "food": 1, "help": 4}},
}
const STATES := ["", "", "tuned up"] # 0 is no longer used: nobody turns up on a worn out bike

## Something about them that the name says all of. good: green or red. does: how much, in a few words.
const TRAITS := {
	"tips":      {"name": "Better tips",       "good": true,  "does": "+25% from passengers", "not": "notips"},
	"fast":      {"name": "Faster trips",      "good": true,  "does": "every trip 15% quicker", "not": "slow"},
	"safe":      {"name": "Fewer accidents",   "good": true,  "does": "half as many", "not": "clumsy"},
	"heavy":     {"name": "Carries more",      "good": true,  "does": "+25% from heavy parcels", "not": "weak"},
	"gentle":    {"name": "Gentle hands",      "good": true,  "does": "+25% from fragile goods", "not": "clumsy"},
	"rain":      {"name": "Fast in rain",      "good": true,  "does": "rain never slows them", "not": "norain"},
	"night":     {"name": "Fast at night",     "good": true,  "does": "25% quicker after 18:00", "not": "nonight"},
	"jam":       {"name": "Beats the jams",    "good": true,  "does": "no delay in rush hour", "not": ""},
	"rest":      {"name": "Short breaks",      "good": true,  "does": "half as long", "not": "lazy"},
	"learn":     {"name": "Learns faster",     "good": true,  "does": "skills grow twice as fast", "not": ""},
	"area":      {"name": "Fast in %s",        "good": true,  "does": "25% quicker there", "not": ""},
	"notips":    {"name": "Worse tips",        "good": false, "does": "-20% from passengers", "not": "tips"},
	"slow":      {"name": "Slower trips",      "good": false, "does": "every trip 15% slower", "not": "fast"},
	"clumsy":    {"name": "More accidents",    "good": false, "does": "twice as many", "not": "safe"},
	"weak":      {"name": "Carries less",      "good": false, "does": "-20% from heavy parcels", "not": "heavy"},
	"norain":    {"name": "Slow in rain",      "good": false, "does": "40% slower when it rains", "not": "rain"},
	"nonight":   {"name": "Slow at night",     "good": false, "does": "25% slower after 18:00", "not": "night"},
	"lazy":      {"name": "Long breaks",       "good": false, "does": "twice as long", "not": "rest"},
}
## How good somebody is all round. base: skills they have at least. best: how many they are good at, and how good.
const GRADES := [
	{"name": "Beginner", "wage": 45,  "base": [1, 2], "best": 1, "top": [2, 3], "good": 0.5, "bad": 0.6, "rides": ["bicycle", "co50", "co50", "ebike", "song110", "cargo"], "state": [1]},
	{"name": "Regular",  "wage": 95, "base": [2, 3], "best": 2, "top": [3, 4], "good": 1.0, "bad": 0.35, "rides": ["song110", "song110", "lua125", "dien", "trau150", "ebike", "tour", "cargo"], "state": [1]},
	{"name": "Pro",      "wage": 155, "base": [3, 3], "best": 3, "top": [4, 5], "good": 1.6, "bad": 0.15, "rides": ["lua125", "tour", "gio155", "dien", "trau150", "sidecar", "cargo"], "state": [1, 1, 2]},
	{"name": "Star",     "wage": 230, "base": [4, 4], "best": 4, "top": [5, 5], "good": 2.0, "bad": 0.0, "rides": ["tour", "racer", "sidecar", "dien", "gio155", "lua125"], "state": [2]},
]
## Who wants a contract, by the work they have.
const CLIENTS := {
	"short": ["Trường Hoa Sen", "Khách Sạn Sen Hồ", "Phòng Khám An Tâm"],
	"long": ["Du Lịch Cánh Diều", "Khách Sạn Phố Cổ", "Tour Đồng Quê"],
	"light": ["Sách Cú Mèo", "Shop Áo Dài Mây", "Bưu Phẩm Chim Sẻ"],
	"heavy": ["Gạo Sông Hồng", "Bia Hơi Góc Phố", "Nội Thất Tre Việt", "Gas Lửa Xanh"],
	"fragile": ["Gốm Nhà Mây", "Điện Máy Hà Thành", "Pha Lê Ánh Trăng"],
	"food": ["Phở Cô Hoa", "Bún Chả Bà Tư", "Trà Sữa Gấu Con"],
	"help": ["Bảo Hiểm Hai Bánh", "Hội Xe Cổ"],
}
const ROLES := {
	"rider": {"name": "Rider", "wage": 0},
	"dispatcher": {"name": "Dispatcher", "wage": 160, "text": "all trips 12% quicker"},
	"mechanic": {"name": "Mechanic", "wage": 130, "text": "half the accidents"},
}
const TITLES := ["Nhanh Như Gió", "Hà Nội Hỏa Tốc", "Rồng Vàng Express", "Phố Cổ Ship", "Sao Đỏ Giao Hàng", "Cò Trắng Express", "Ba Mươi Sáu Phố", "Chuồn Chuồn Ship", "Hoa Sữa Express", "Tia Chớp"]
const COLORS := ["e8463a", "f08a3c", "e8c33a", "35b56a", "3a8fe0", "8f5fd8", "e06aa8"]
## What the bikes of the company cost when it still had its own, to pay back whoever bought some.
const OLD_FLEET := {"song110": 800, "dien": 1600, "trau150": 2200}

var registered := false
var name: String = TITLES[0]
var color := Color(COLORS[4])
var hq := ""                       ## id of the office in use
var hq_owned := {}                 ## offices bought: id -> true
var hq_paid := false               ## today's rent went over the counter
var staff: Array = []              ## see _person
var applicants: Array = []
var today := 0                     ## what it has brought you today, or cost you
var jobs := 0                      ## done today
var last := 0                      ## yesterday's result
var earned := 0                    ## all results together
var worked := 0.0                  ## clock time everything has been played up to
var hours := 0.0                   ## minutes worked today
var news: Array = []               ## newest first
var orders := {}                   ## kind of work -> jobs still to be had today
var hot := {}                      ## busy part of town -> well-paid jobs left there
var opened := 0                    ## the day they are for
var contracts: Array = []          ## {who, job, need, bonus, left, done, paid}: see _offer
var asks: Array = []               ## the ones you could sign today
var bonus := 0                     ## from contracts, today
var report: Array = []             ## yesterday's tally
var rng := RandomNumberGenerator.new()

static func office(id: String) -> Dictionary:
	for o in OFFICES:
		if o.id == id:
			return o
	return {}

## What kind of work a delivery of your own counts as.
static func sort_of(p: Dictionary) -> String:
	if p.kind == "fare":
		return "long" if p.get("trip", "") in ["airport", "village", "tour"] or p.get("fee", 0) >= 66 else "short"
	if p.kind in ["bulky", "fridge", "peach"]:
		return "heavy"
	if p.kind in ["ceramic", "electronics", "fish", "vase", "cake"]:
		return "fragile"
	return "food" if p.kind in ["food", "flower"] else "light"

# ------------------------------------------------------------- setting up
func register(title: String, col: Color) -> bool:
	if registered or GS.money < FEE:
		return false
	GS.money -= FEE
	found(title, col)
	return true

func found(title: String, col: Color) -> void:
	registered = true
	name = title
	color = col
	worked = GS.minute
	_advertise(GS.day)
	open_day()
	changed.emit()

func desks() -> int:
	return office(hq).desks if hq != "" else 0

## Why you cannot move the company there, or "".
func no_office(id: String, buy: bool) -> String:
	if staff.size() > office(id).desks:
		return "Too small for your staff"
	if GS.money < (office(id).price if buy else office(id).rent) and not (hq_owned.has(id) and not buy):
		return "Not enough money"
	return ""

func take_office(id: String, buy := false) -> bool:
	if not registered or (id == hq and not buy) or (buy and hq_owned.has(id)) or no_office(id, buy) != "":
		return false
	if buy:
		GS.money -= office(id).price
		hq_owned[id] = true
	elif not hq_owned.has(id):
		GS.money -= office(id).rent
	hq = id
	hq_paid = true
	changed.emit()
	return true

func riders() -> Array:
	return staff.filter(func(r): return r.role == "rider")

func has(role: String) -> bool:
	return staff.any(func(r): return r.role == role)

# ------------------------------------------------------------- the people
## What it costs to take somebody on.
static func sign_on(p: Dictionary) -> int:
	return p.wage * (SIGN_ON if p.role == "rider" else 1)

func hire(p: Dictionary) -> bool:
	if hq == "" or staff.size() >= desks() or GS.money < sign_on(p) or (p.role != "rider" and has(p.role)):
		return false
	GS.money -= sign_on(p)
	p.paid = true
	p.free = maxf(GS.minute, worked)
	p.face = Faces.dressed(p.face, color)
	applicants = applicants.filter(func(q): return not is_same(q, p))
	staff.append(p)
	if riders().size() >= BIG and not GS.won:
		GS.won = true
		_tell("%d riders: you run the biggest courier company in Hanoi!" % BIG, GS.GOOD)
	changed.emit()
	return true

func fire(r: Dictionary) -> void:
	staff = staff.filter(func(q): return not is_same(q, r))
	changed.emit()

## Somebody new. grade: see GRADES, -1 for any. who: a name of an older save, or "".
func _person(role: String, who := "", grade := -1) -> Dictionary:
	var out := {"name": who, "role": role, "face": "", "grade": 0, "wage": ROLES[role].wage, "days": 0, "paid": false, "skill": {}, "xp": {}, "bike": "", "state": 1, "traits": [], "place": -1,
		"work": "", "area": -1, "today": 0, "jobs": 0, "done": {}, "lost": 0, "off": false, "unpaid": false, "free": 0.0, "trip": {}, "at": {}}
	if role != "rider":
		_name(out, "careful")
		return out
	if grade < 0:
		var x := rng.randf()
		grade = 0 if x < 0.42 else 1 if x < 0.8 else 2 if x < 0.96 else 3
	var g: Dictionary = GRADES[grade]
	out.grade = grade
	for k in SKILLS:
		out.skill[k] = rng.randi_range(g.base[0], g.base[1])
		out.xp[k] = 0
	# good at one kind of work first, then at whatever comes
	var forte: String = JOBS.keys()[rng.randi() % JOBS.size()]
	var best: Array = JOBS[forte].skills.duplicate()
	var rest := SKILLS.keys().filter(func(k): return not k in best)
	while rest.size():
		best.append(rest.pop_at(rng.randi() % rest.size()))
	for i in g.best:
		out.skill[best[i]] = maxi(out.skill[best[i]], rng.randi_range(g.top[0], g.top[1]))
	# and mostly on a bike that goes with it
	var rides: Array = g.rides.duplicate()
	out.bike = rides[rng.randi() % rides.size()]
	if rng.randf() < 0.6:
		rides.sort_custom(func(a, b): return RIDES[a].fit[forte] > RIDES[b].fit[forte])
		out.bike = rides[0]
	out.state = g.state[rng.randi() % g.state.size()]
	for good in [true, false]:
		var many: float = g.good if good else g.bad
		for i in int(many) + int(rng.randf() < many - int(many)):
			var pool := TRAITS.keys().filter(func(t): return TRAITS[t].good == good and not t in out.traits and not out.traits.any(func(q): return TRAITS[q]["not"] == t or TRAITS[t]["not"] == q))
			out.traits.append(pool[rng.randi() % pool.size()])
	out.place = rng.randi() % CityData.DISTRICTS.size()
	out.wage = _wage(out)
	_name(out, "tourist" if out.skill.charm >= 4 else "thrill" if out.skill.speed >= 4 else "tourist" if out.skill.charm == 3 else "careful")
	return out

func _wage(p: Dictionary) -> int:
	var sum := 0
	for k in p.skill:
		sum += p.skill[k]
	var likes := 0
	for t in p.traits:
		likes += 15 if TRAITS[t].good else -15
	return roundi((GRADES[p.grade].wage + sum * 3 + RIDES[p.bike].wage + p.state * 10 + likes) / 5.0) * 5

## A face, and a name nobody else here has unless there is one already.
func _name(p: Dictionary, temper: String) -> void:
	var taken := (staff + applicants).map(func(q): return q.name)
	for i in 80:
		var c := Faces.cast("rider", temper, Color("8a93a3"), rng.randi())
		p.face = c.face
		if p.name == "" and not c.name in taken:
			p.name = c.name
			return
		if p.name != "" and Faces.suits(c.face, p.name):
			return
	if p.name == "":
		p.name = "Số %d" % (taken.size() + 1)

## Six people a day come and ask for work.
func _advertise(day: int) -> void:
	rng.seed = hash("jobs%d" % day)
	applicants = []
	for i in 6:
		var role := "rider"
		if i == 5:
			var wanted := ["dispatcher", "mechanic"].filter(func(k): return not has(k))
			if not wanted.is_empty():
				role = wanted[day % wanted.size()]
		applicants.append(_person(role, "", 0 if i == 0 else -1)) # there is always somebody cheap

static func trait_name(r: Dictionary, t: String) -> String:
	return TRAITS[t].name % CityData.DISTRICTS[r.place] if "%s" in TRAITS[t].name else TRAITS[t].name

## How much of the usual somebody makes with this kind of work: 1 is ordinary.
static func suit(r: Dictionary, job: String) -> float:
	var s := 0.0
	for k in JOBS[job].skills:
		s += r.skill[k] * 0.5
	var f: float = (0.55 + 0.15 * s) * (0.7 + 0.1 * RIDES[r.bike].fit[job] + 0.06 * (r.state - 1))
	if job in ["short", "long"]:
		f *= 1.25 if "tips" in r.traits else 0.8 if "notips" in r.traits else 1.0
	elif job == "heavy":
		f *= 1.25 if "heavy" in r.traits else 0.8 if "weak" in r.traits else 1.0
	elif job == "fragile" and "gentle" in r.traits:
		f *= 1.25
	return f

## The same in marks out of three; 0 is a bad idea.
static func marks(r: Dictionary, job: String) -> int:
	var f := suit(r, job)
	return 3 if f >= 1.2 else 2 if f >= 1.0 else 1 if f >= 0.8 else 0

static func best_job(r: Dictionary) -> String:
	var best := "light"
	for j in JOBS:
		if suit(r, j) > suit(r, best):
			best = j
	return best

## What keeps somebody from working, or "".
func idle(r: Dictionary) -> String:
	if r.role != "rider":
		return ""
	if hq == "":
		return "no office"
	if r.unpaid:
		return "not paid, stays home"
	if r.off:
		return "hurt, back tomorrow"
	return ""

func at_work() -> int:
	return riders().filter(func(r): return idle(r) == "").size()

## "" is anything they come across; area -1 is anywhere.
func order(r: Dictionary, job: String, area: int) -> void:
	r.work = job
	r.area = area
	changed.emit()

# ------------------------------------------------------------- what there is to do
## Why there is more or less of some work today: [times the usual, reason].
func demand(job: String, day: int) -> Array:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash("orders%s%d" % [job, day])
	var f := luck.randf_range(0.6, 1.4)
	var why := ""
	if (GS.weather.rain(660.0) > 0.4 or GS.weather.rain(960.0) > 0.4) and job in ["food", "short", "help"]:
		f *= 1.35
		why = "Rain"
	if "football" in GS.events and job in ["food", "short"]:
		f *= 1.4
		why = "Football night"
	if "midautumn" in GS.events and job in ["light", "fragile"]:
		f *= 1.4
		why = "Mid-Autumn"
	if "rush" in GS.events and not job in ["short", "help"]:
		f *= 1.4
		why = "Tết rush"
	if "tet" in GS.events:
		f *= 0.6 if not job in ["short", "long"] else 1.2
		why = "Tết"
	return [f, why]

## What a job pays today against an ordinary day.
func price(job: String) -> float:
	return clampf(1.0 + 0.5 * (demand(job, opened)[0] - 1.0), 0.8, 1.35)

## A new date: there is work to be had, and there are contracts.
func open_day() -> void:
	if not registered or opened == GS.day:
		return
	opened = GS.day
	orders = {}
	for j in JOBS:
		orders[j] = roundi(JOBS[j].day * demand(j, GS.day)[0])
	hot = {}
	var luck := RandomNumberGenerator.new()
	luck.seed = hash("hot%d" % GS.day)
	var g: Dictionary = GS.news.gather
	if not g.is_empty():
		hot[_district(g.at)] = HOT_JOBS
	while hot.size() < 2:
		hot[luck.randi() % CityData.DISTRICTS.size()] = HOT_JOBS
	_offer(GS.day)
	changed.emit()

static func _district(p: Vector2) -> int:
	var best := 0
	var near := INF
	for a in GS.city.addresses:
		var d: float = a.stop.distance_squared_to(p)
		if d < near:
			near = d
			best = a.district
	return best

func most_contracts() -> int:
	return ceili(desks() / 4.0)

## Three clients a day ask, each for another kind of work.
func _offer(day: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash("contracts%d" % day)
	asks = []
	for i in 3:
		var free := JOBS.keys().filter(func(j): return not (contracts + asks).any(func(q): return q.job == j))
		if free.is_empty():
			return
		var job: String = free[luck.randi() % free.size()]
		var who: Array = CLIENTS[job]
		var trips := luck.randi_range(3, 6) if i == 0 else luck.randi_range(5, 12) # always one for a small company
		asks.append({"who": who[luck.randi() % who.size()], "job": job, "need": trips * JOBS[job].n, "left": luck.randi_range(3, 7), "done": 0, "paid": false,
			"bonus": roundi(trips * worth(job) * luck.randf_range(0.2, 0.35) / 10.0) * 10})

func sign_up(q: Dictionary) -> bool:
	if contracts.size() >= most_contracts():
		return false
	asks = asks.filter(func(o): return not is_same(o, q))
	contracts.append(q)
	changed.emit()
	return true

func call_off(q: Dictionary) -> void:
	contracts = contracts.filter(func(o): return not is_same(o, q))
	changed.emit()

## Work of this kind has been done, by one of your riders or by yourself.
func did(job: String, n: int) -> void:
	for q in contracts:
		if q.job == job:
			q.done += n
			if q.done >= q.need and not q.paid:
				q.paid = true
				GS.money += q.bonus
				today += q.bonus
				bonus += q.bonus
				_tell("%s: all done today, %s bonus" % [q.who, GS.cash(q.bonus)], GS.GOOD)

# ------------------------------------------------------------- who earns what
## Everybody's day: [{kind, name, face, n, in, cost, job}], the best first.
func tally() -> Array:
	var team := []
	for r in riders():
		var most := ""
		for j in r.done:
			if most == "" or r.done[j] > r.done[most]:
				most = j
		team.append({"kind": "rider", "name": r.name, "face": r.face, "n": r.jobs, "in": r.today, "cost": _pay_of(r) + int(r.lost), "job": most, "off": r.off or r.unpaid})
	team.sort_custom(func(a, b): return a.in - a.cost > b.in - b.cost)
	if bonus > 0:
		team.append({"kind": "bonus", "name": "Contract bonuses", "face": "", "n": 0, "in": bonus, "cost": 0, "job": "", "off": false})
	if hq != "":
		var rest: int = 0 if hq_owned.has(hq) else office(hq).rent
		for r in staff:
			rest += _pay_of(r) if r.role != "rider" else 0
		team.append({"kind": "office", "name": "Office and helpers", "face": "", "n": 0, "in": 0, "cost": rest, "job": "", "off": false})
	return team

## The most useful thing to know, or "".
func tip() -> String:
	var gain := 0.0
	var out := ""
	for r in riders():
		var best := best_job(r)
		if r.work == "" or r.work != best and marks(r, r.work) < marks(r, best):
			var more := suit(r, best) - (suit(r, r.work) if r.work != "" else 0.75)
			if more > gain and orders.get(best, 0) > 2:
				gain = more
				out = "Try %s for %s" % [JOBS[best].name.to_lower(), r.name]
	return out

# ------------------------------------------------------------- the working day
## You get up, and so does everyone else.
func clock_in() -> void:
	worked = GS.minute
	for r in riders():
		r.free = 0.0
		r.trip = {}
		r.at = {}

## You go to bed: they finish what they are doing.
func clock_out() -> void:
	for r in riders():
		if not r.trip.is_empty():
			_back(r)

## Plays the riders' day up to this time.
func work(until: float) -> void:
	if until <= worked:
		return
	open_day()
	while worked < until: # a little at a time, so that everybody gets a share of the work
		var now := minf(until, worked + 15.0)
		if registered:
			for r in riders():
				while true:
					if not r.trip.is_empty():
						if r.trip.b > now:
							break
						_back(r)
					elif idle(r) != "" or not _set_out(r, now):
						break
			hours += now - worked
		worked = now

## An address between these distances, in a part of town if it matters.
func _somewhere(from: Vector2, far: Array, area: int) -> Dictionary:
	var all: Array = GS.city.addresses if area < 0 else GS.in_district(area)
	var best := {}
	var off := INF
	for i in 40:
		var a: Dictionary = all[rng.randi() % all.size()]
		if GS.graph.edges[a.edge].barred():
			continue
		var d: float = a.stop.distance_to(from)
		var miss := maxf(maxf(far[0] - d, d - far[1]), 0.0)
		if miss < off:
			off = miss
			best = a
			if miss == 0.0:
				break
	return best

## What they look for next: what you told them, or anything that is going.
func _pick(r: Dictionary) -> String:
	if r.work != "" and orders.get(r.work, 0) > 0:
		return r.work
	var odds := {} # by themselves they lean a little to what they are good at
	var sum := 0.0
	for j in orders:
		if orders[j] > 0:
			odds[j] = orders[j] * pow(suit(r, j), 3.0)
			sum += odds[j]
	var x := rng.randf() * sum
	for j in odds:
		x -= odds[j]
		if x <= 0.0:
			return j
	return ""

## What an ordinary rider gets for a job like this one on an ordinary day.
static func worth(job: String, metres := -1.0) -> float:
	var j: Dictionary = JOBS[job]
	if metres < 0.0:
		metres = (j.far[0] + j.far[1]) * 0.5
	return RATE * (30.0 + metres * DETOUR / PACE + j.busy)

## Metres a minute at this time of day.
func speed(r: Dictionary, t: float, area: int) -> float:
	var clock := fmod(t, GS.DAY)
	var v: float = PACE * (0.85 + 0.05 * r.skill.speed) * RIDES[r.bike].pace / (0.88 if has("dispatcher") else 1.0)
	v *= 1.15 if "fast" in r.traits else 0.85 if "slow" in r.traits else 1.0
	if not "rain" in r.traits:
		v *= 1.0 - (0.4 if "norain" in r.traits else 0.2) * minf(1.0, GS.weather.rain(t))
	if clock >= 1080.0 or clock < 300.0:
		v *= 1.25 if "night" in r.traits else 0.75 if "nonight" in r.traits else 1.0
	if (clock > 450.0 and clock < 540.0 or clock > 990.0 and clock < 1110.0) and not "jam" in r.traits:
		v *= 0.7 + 0.05 * r.skill.sense
	if "area" in r.traits and area == r.place:
		v *= 1.25
	return v

func _set_out(r: Dictionary, until: float) -> bool:
	var a := maxf(r.free, worked)
	if a > until:
		return false
	var job := _pick(r)
	if job == "": # the town has nothing left today
		r.free = until + 30.0
		return false
	var j: Dictionary = JOBS[job]
	if r.at.is_empty():
		r.at = GS.poi(hq)
	var from: Dictionary = r.at
	var pick := {}
	if job in ["short", "long", "help"]:
		pick = _somewhere(from.stop, [0.0, 350.0], r.area)
	else: # from a warehouse close to where they work
		var middle: Vector2 = from.stop if r.area < 0 else _somewhere(from.stop, [0.0, 350.0], r.area).get("stop", from.stop)
		var depots := CityData.WAREHOUSES.filter(func(w): return w.id != "td_kho").map(func(w): return GS.poi(w.id)).filter(func(p): return not p.is_empty())
		depots.sort_custom(func(p, q): return p.stop.distance_squared_to(middle) < q.stop.distance_squared_to(middle))
		pick = depots[rng.randi() % mini(2 if r.area < 0 else 1, depots.size())]
	if pick.is_empty():
		r.free = until + 15.0
		return false
	var to: Dictionary = pick if job == "help" else _somewhere(pick.stop, j.far, -1 if job == "long" else r.area)
	if to.is_empty():
		to = pick
	var where: int = to.get("district", 0)
	var v := speed(r, a, where)
	var metres: float = pick.stop.distance_to(to.stop)
	var m: float = a + from.stop.distance_to(pick.stop) * DETOUR / v + 2.0
	var b: float = m + metres * DETOUR / v + j.busy
	var pay := worth(job, metres) * suit(r, job) * price(job)
	if hot.get(where, 0) > 0:
		hot[where] -= 1
		pay *= HOT
	orders[job] -= 1
	r.trip = {"job": job, "a": a, "m": m, "b": b, "from": from, "pick": pick, "to": to, "pay": roundi(pay), "who": ""}
	if job in ["short", "long", "help"]:
		r.trip.who = Faces.cast("", Fares.TEMPERS.keys()[rng.randi() % Fares.TEMPERS.size()], Color.WHITE, rng.randi()).name
	return true

## What they are up to right now.
func doing(r: Dictionary, now: float) -> String:
	var why := idle(r)
	if why != "" or r.role != "rider":
		return why.left(1).to_upper() + why.substr(1) if r.role == "rider" else ROLES[r.role].text
	var t: Dictionary = r.trip
	if t.is_empty():
		return "Having a break" if r.free > now else "Looking for a job"
	var j: Dictionary = JOBS[t.job]
	var left := "%d min" % maxi(1, ceili((t.m if now < t.m else t.b) - now))
	if t.job == "help":
		return "Riding to help %s, %s" % [t.who, left] if now < t.m else "Fixing %s's bike, %s" % [t.who, left]
	if t.who != "":
		return "Picking up %s, %s" % [t.who, left] if now < t.m else "Taking %s to %s, %s" % [t.who, t.to.get("label", "town"), left]
	var what: String = {"light": "small parcels", "heavy": "heavy parcels", "fragile": "fragile parcels", "food": "hot meals"}[t.job]
	return "Fetching %d %s, %s" % [j.n, what, left] if now < t.m else "%d %s to %s, %s" % [j.n, what, t.to.get("label", "town"), left]

func _back(r: Dictionary) -> void:
	var t: Dictionary = r.trip
	var job: String = t.job
	r.trip = {}
	r.at = t.to
	r.free = t.b + (3.0 + 4.0 * (5 - r.skill.stamina)) * (0.5 if "rest" in r.traits else 2.0 if "lazy" in r.traits else 1.0)
	var gain: int = t.pay
	var risk: float = (0.05 - 0.008 * r.skill.care) * (1.0 + minf(1.0, GS.weather.rain(t.b))) * (1.4 if job == "fragile" else 1.0)
	risk *= (0.5 if has("mechanic") else 1.0) * (0.5 if "safe" in r.traits else 2.0 if "clumsy" in r.traits else 1.0)
	if rng.randf() < risk:
		match rng.randi() % 3:
			0:
				gain /= 2
				_tell("%s %s: half the money" % [r.name, "got lost" if t.who != "" else "broke something"], GS.BAD)
			1:
				_pay(60)
				r.lost += 60
				_tell("%s was fined by the police: 60k" % r.name, GS.BAD)
			2:
				_pay(80)
				r.lost += 80
				r.off = true
				_tell("%s fell: 80k for repairs, back tomorrow" % r.name, GS.BAD)
	GS.money += gain
	today += gain
	r.today += gain
	r.jobs += 1
	r.done[job] = r.done.get(job, 0) + 1
	jobs += 1
	for k in JOBS[job].skills:
		if r.skill[k] < 5:
			r.xp[k] += 2 if "learn" in r.traits else 1
			if r.xp[k] >= GROWS * r.skill[k]:
				r.xp[k] = 0
				r.skill[k] += 1
				_tell("%s got better: %s %d" % [r.name, SKILLS[k].to_lower(), r.skill[k]], GS.GOOD)
	did(job, JOBS[job].n)

## For the Company tab only: nothing pops up while you ride, but for what you must know.
func _tell(what: String, col: Color, loud := false) -> void:
	news.push_front(what)
	news.resize(mini(news.size(), 4))
	if loud or GS.won and "biggest" in what:
		GS.toast.emit(what, col)

## Today's pay so far: a whole day's after FULL_DAY.
func _pay_of(r: Dictionary) -> int:
	return 0 if r.unpaid else roundi(r.wage * minf(1.0, hours / FULL_DAY)) if not r.paid else 0

## A full day's bills: [office, riders, helpers].
func bills() -> Array:
	var out := [0 if hq == "" or hq_owned.has(hq) else office(hq).rent, 0, 0]
	for r in staff:
		out[1 if r.role == "rider" else 2] += r.wage
	return out

func daily() -> int:
	var sum := 0
	for b in bills():
		sum += b
	return sum

## A cost of the company, out of your own money like any other: as much of it as you have.
func _pay(n: int) -> void:
	today -= GS._charge(n)

## The same for something you lose when you cannot pay all of it.
func _afford(n: int) -> bool:
	if GS.money + GS.bank.savings < n:
		return false
	_pay(n)
	return true

## The end of a date: the bills are paid. Whoever you cannot pay stays home the next day, but nobody leaves
## and it never puts you in debt. out: you are still riding, and so are they. Returns what the company brought you all day.
func settle(_next_day: int, out := false) -> int:
	if not registered:
		worked = 0.0
		return 0
	if not out:
		clock_out()
	report = tally()
	if hq != "" and not hq_owned.has(hq) and not hq_paid and not _afford(office(hq).rent):
		hq = hq_owned.keys()[0] if hq_owned.size() and office(hq_owned.keys()[0]).desks >= staff.size() else ""
		_tell("You could not pay the rent: the office is gone", GS.BAD, true)
	var home := []
	for r in staff:
		var due := _pay_of(r)
		r.unpaid = due > 0 and not _afford(due)
		if r.unpaid:
			home.append(r.name)
		r.merge({"paid": false, "off": false, "today": 0, "jobs": 0, "done": {}, "lost": 0, "days": r.days + 1}, true)
		if out: # the clock goes back a day
			r.free -= GS.DAY
			for k in ["a", "m", "b"]:
				if r.trip.has(k):
					r.trip[k] -= GS.DAY
	if home.size():
		_tell("No money for %s: they stay home tomorrow" % (home[0] if home.size() == 1 else "%d of your staff" % home.size()), GS.BAD, true)
	for q in contracts:
		q.left -= 1
		q.done = 0
		q.paid = false
		if q.left <= 0:
			_tell("The contract with %s is over" % q.who, GS.GOOD)
	contracts = contracts.filter(func(q): return q.left > 0).slice(0, most_contracts())
	hq_paid = false
	last = today
	earned += last
	today = 0
	bonus = 0
	jobs = 0
	hours = 0.0
	worked -= GS.DAY if out else 0.0
	_advertise(_next_day)
	changed.emit()
	return last

# ------------------------------------------------------------- saving
func pack() -> Dictionary:
	var people := []
	for r in staff:
		var q: Dictionary = r.duplicate(true)
		q.trip = {}
		q.at = {}
		q.free = 0.0
		people.append(q)
	return {"registered": registered, "name": name, "color": color.to_html(false), "hq": hq, "hq_owned": hq_owned.keys(), "hq_paid": hq_paid,
		"staff": people, "today": today, "jobs": jobs, "last": last, "earned": earned, "worked": worked, "hours": hours, "news": news, "bonus": bonus,
		"orders": orders, "hot": hot, "opened": opened, "contracts": contracts, "asks": asks, "report": report}

func unpack(d: Dictionary) -> void:
	registered = bool(d.get("registered", false))
	if not registered:
		return
	name = str(d.name)
	color = Color(str(d.color))
	for id in d.hq_owned:
		if office(id).size():
			hq_owned[id] = true
	hq = d.hq if office(d.hq).size() else ""
	hq_paid = bool(d.hq_paid)
	for k in ["today", "jobs", "last", "earned", "bonus"]:
		set(k, int(d.get(k, 0)))
	hours = float(d.get("hours", 0.0))
	if d.has("till"): # saved when the company kept its own money
		GS.money += int(d.till)
		today += int(d.till)
		_pay(int(d.spent))
	worked = float(d.worked)
	news = d.news
	if d.has("fleet"): # saved when the bikes were the company's and there were warehouses to rent
		_modern(d)
	else:
		for r in d.staff:
			var p := _person(r.role, r.name, 0)
			for k in p:
				if not k in ["trip", "at", "free"] and r.has(k):
					p[k] = _like(r[k], p[k])
			if p.role == "rider" and not RIDES.has(p.bike):
				p.bike = "song110"
			p.state = clampi(p.state, 1, 2)
			p.traits = p.traits.filter(func(t): return TRAITS.has(t))
			staff.append(p)
		if int(d.get("opened", 0)) == GS.day: # the same day goes on
			opened = GS.day
			for j in d.orders:
				orders[j] = int(d.orders[j])
			for a in d.hot:
				hot[int(a)] = int(d.hot[a])
		report = _whole(d.get("report", []))
		contracts = _whole(d.get("contracts", [])).filter(func(q): return JOBS.has(q.get("job", "")))
		asks = _whole(d.get("asks", [])).filter(func(q): return JOBS.has(q.get("job", "")))
	_advertise(GS.day)

## A company from before: everybody stays, now on a bike of their own, and the bikes you bought are paid back.
func _modern(d: Dictionary) -> void:
	for b in d.fleet:
		if bool(b.own):
			GS.refund += OLD_FLEET.get(b.model, 0) # GS pays it out
	var left: Array = d.fleet.map(func(b): return b.model)
	rng.seed = hash("modern" + name)
	for r in d.staff:
		var p := _person(r.role, r.name, 1 if int(r.get("days", 0)) > 5 else 0)
		if r.role == "rider":
			p.skill.speed = clampi(roundi((float(r.pace) - 0.75) * 10.0), 1, 5)
			p.skill.care = clampi(roundi((float(r.care) - 0.35) * 8.0), 1, 5)
			var knew: Dictionary = r.get("know", {}) if r.get("know") is Dictionary else {}
			for q in [["fragile", "care"], ["express", "speed"], ["heavy", "strength"]]:
				var rank := 0
				for need in [60, 180, 400]:
					rank += int(float(knew.get(q[0], 0)) >= need)
				p.skill[q[1]] = mini(5, p.skill[q[1]] + rank)
			var bike: String = r.get("bike", "")
			if bike == "" and left.size():
				bike = left.pop_front()
			if RIDES.has(bike):
				p.bike = bike
			p.wage = _wage(p)
		p.days = int(r.get("days", 0))
		p.paid = bool(r.get("paid", false))
		staff.append(p)
	for p in staff:
		p.face = Faces.dressed(p.face, color)

## A value out of a saved file, of the kind it should be: numbers come back with a fraction.
static func _like(v: Variant, as_: Variant) -> Variant:
	if as_ is int:
		return int(v)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = int(v[k])
		return out
	return v

## Rows that come out of a saved file: their numbers are whole again.
static func _whole(rows: Array) -> Array:
	var out := []
	for row in rows:
		var q: Dictionary = row.duplicate()
		for k in q:
			if q[k] is float:
				q[k] = int(q[k])
		out.append(q)
	return out
