class_name Company extends RefCounted
## Your own delivery company: a headquarters, bikes, staff and warehouse space.
## Riders work from 08:00 to 20:00 whatever you are doing. What they take in is
## yours at once, there is no money but your own; the bills are paid when the date changes.

signal changed

const FEE := 1500                  ## to register, thousand dong
const OPEN := 480.0
const CLOSE := 1200.0
const PER_DEPOT := 3               ## riders one warehouse can keep busy
const BIG := 12                    ## riders that make you the biggest in town
const DETOUR := 1.35               ## streets against a straight line
const FIT_OUT := 4                 ## days of rent it costs to set up in a warehouse
const OWN_BONUS := 1.1             ## your own parcels from a warehouse you rent pay this much more

## Headquarters. desks: how many staff fit. Riders start and end the day there, so a
## far corner of town costs them trips.
const OFFICES := [
	{"id": "of_giangvo", "name": "Tầng Trệt Cát Linh", "at": [-300, 40], "rent": 60, "price": 2000, "desks": 4, "floors": 2, "wall": "d9c9a0", "roof": "flat", "text": "One room at street level."},
	{"id": "of_longbien", "name": "Nhà Xưởng Long Biên", "at": [520, 90], "rent": 90, "price": 3000, "desks": 9, "floors": 1, "wall": "b9c4c9", "roof": "tin", "text": "Big and cheap, but over the river."},
	{"id": "of_phoco", "name": "Nhà Ống Hàng Bông", "at": [-40, -70], "rent": 150, "price": 5000, "desks": 7, "floors": 4, "wall": "e3b04b", "roof": "tile", "text": "Tube house, close to everything."},
	{"id": "of_caugiay", "name": "Văn Phòng Cầu Giấy", "at": [-500, 0], "rent": 190, "price": 6500, "desks": 11, "floors": 7, "wall": "cfd8df", "roof": "flat", "text": "Office block among the online shops."},
	{"id": "of_haiba", "name": "Tòa Nhà Hai Bà", "at": [130, 210], "rent": 320, "price": 11000, "desks": 18, "floors": 10, "wall": "9fb7c6", "roof": "flat", "text": "Ten floors and your name on top."},
]

## Company bikes. drops: parcels a trip, gas: a day's running costs.
const FLEET := {
	"song110": {"rent": 55, "price": 800, "gas": 30, "drops": 4, "pace": 1.0, "text": "4 parcels a trip"},
	"dien":    {"rent": 85, "price": 1600, "gas": 8, "drops": 4, "pace": 1.12, "text": "4 parcels, quick, cheap to run"},
	"trau150": {"rent": 115, "price": 2200, "gas": 45, "drops": 6, "pace": 0.88, "text": "6 parcels, slower"},
}
const ROLES := {
	"rider": {"name": "Rider", "wage": 0},
	"dispatcher": {"name": "Dispatcher", "wage": 160, "text": "all trips 12% quicker"},
	"mechanic": {"name": "Mechanic", "wage": 130, "text": "half the bike costs and falls"},
}
const NAMES := ["Tuấn", "Hùng", "Dũng", "Linh", "Hoa", "Minh", "Nam", "Quân", "Thảo", "Sơn", "Hải", "Lan", "Đức", "Phúc", "Mai", "Khánh", "Trang", "Bình", "Long", "Yến", "Cường", "Vân", "Thành", "Ngọc", "Kiên", "Hạnh", "Tú", "Giang", "Việt", "Oanh"]
const TITLES := ["Nhanh Như Gió", "Hà Nội Hỏa Tốc", "Rồng Vàng Express", "Phố Cổ Ship", "Sao Đỏ Giao Hàng", "Cò Trắng Express", "Ba Mươi Sáu Phố", "Chuồn Chuồn Ship", "Hoa Sữa Express", "Tia Chớp"]
const COLORS := ["e8463a", "f08a3c", "e8c33a", "35b56a", "3a8fe0", "8f5fd8", "e06aa8"]

var registered := false
var name: String = TITLES[0]
var color := Color(COLORS[4])
var hq := ""                       ## id of the office in use
var hq_owned := {}                 ## offices bought: id -> true
var hq_paid := false               ## today's rent went over the counter
var depots := {}                   ## warehouse id -> whether today is paid
var fleet: Array = []              ## {model, own, paid}
var staff: Array = []              ## see _person
var applicants: Array = []
var today := 0                     ## what it has brought you today, or cost you
var drops := 0
var last := 0                      ## yesterday's result
var earned := 0                    ## all results together
var worked := 0.0                  ## clock time everything has been played up to
var news: Array = []               ## newest first
var rng := RandomNumberGenerator.new()

static func office(id: String) -> Dictionary:
	for o in OFFICES:
		if o.id == id:
			return o
	return {}

static func depot(id: String) -> Dictionary:
	for w in CityData.WAREHOUSES:
		if w.id == id:
			return w
	return {}

## What one drop from this warehouse brings the company.
static func pay_of(id: String) -> int:
	var sum := 0.0
	var goods: Array = depot(id).goods
	for g in goods:
		sum += GS.KINDS[g].fee
	return roundi(7.0 + 0.34 * sum / maxi(1, goods.size()))

static func depot_rent(id: String) -> int:
	return maxi(30, (pay_of(id) - 10) * 7)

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

func add_depot(id: String) -> bool:
	if hq == "" or depots.has(id) or GS.money < depot_rent(id) * FIT_OUT:
		return false
	GS.money -= depot_rent(id) * FIT_OUT
	depots[id] = true
	for r in staff: # whoever was waiting for a place to work
		if r.role == "rider" and r.depot == "" and crew(id) < PER_DEPOT:
			r.depot = id
	changed.emit()
	return true

func drop_depot(id: String) -> void:
	depots.erase(id)
	for r in staff:
		if r.depot == id:
			r.depot = _free_depot()
	changed.emit()

func crew(id: String) -> int:
	return staff.filter(func(r): return r.depot == id).size()

func _free_depot() -> String:
	for id in depots:
		if crew(id) < PER_DEPOT:
			return id
	return ""

## Sends a rider to the next warehouse with room.
func move_on(r: Dictionary) -> void:
	var ids := depots.keys()
	var at := ids.find(r.depot)
	for i in range(1, ids.size() + 1):
		var id: String = ids[(at + i) % ids.size()]
		if id != r.depot and crew(id) < PER_DEPOT:
			r.depot = id
			break
	changed.emit()

func add_bike(model: String, own: bool) -> bool:
	var price: int = FLEET[model].price if own else FLEET[model].rent
	if hq == "" or GS.money < price:
		return false
	GS.money -= price
	fleet.append({"model": model, "own": own, "paid": true})
	changed.emit()
	return true

func count(model: String, own: bool) -> int:
	return fleet.filter(func(b): return b.model == model and b.own == own).size()

## Hands a rented bike back, or sells one of your own for half its price.
func drop_bike(model: String, own: bool) -> bool:
	for i in range(fleet.size() - 1, -1, -1):
		if fleet[i].model == model and fleet[i].own == own:
			fleet.remove_at(i)
			if own:
				GS.money += FLEET[model].price / 2
			changed.emit()
			return true
	return false

func riders() -> Array:
	return staff.filter(func(r): return r.role == "rider")

func has(role: String) -> bool:
	return staff.any(func(r): return r.role == role)

## The bike a rider gets: the best ones go to those hired first.
func bike_of(r: Dictionary) -> String:
	var at := riders().find_custom(func(q): return is_same(q, r))
	if at < 0 or at >= fleet.size():
		return ""
	var models := fleet.map(func(b): return b.model)
	models.sort_custom(func(a, b): return FLEET[a].drops * FLEET[a].pace > FLEET[b].drops * FLEET[b].pace)
	return models[at]

## What keeps a rider from working, or "".
func idle(r: Dictionary) -> String:
	if r.role != "rider":
		return ""
	if hq == "":
		return "no office"
	if r.off:
		return "hurt today"
	if r.depot == "":
		return "no warehouse"
	if bike_of(r) == "":
		return "no bike"
	return ""

func at_work() -> int:
	return riders().filter(func(r): return idle(r) == "").size()

func hire(p: Dictionary) -> bool:
	if hq == "" or staff.size() >= desks() or GS.money < p.wage or (p.role != "rider" and has(p.role)):
		return false
	GS.money -= p.wage
	p.paid = true
	p.free = maxf(GS.minute, worked)
	if p.role == "rider":
		p.depot = _free_depot()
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

func _person(role: String, who: String) -> Dictionary:
	var pace := snappedf(rng.randf_range(0.85, 1.2), 0.01)
	var care := snappedf(rng.randf_range(0.45, 0.95), 0.01)
	var wage: int = ROLES[role].wage if role != "rider" else roundi((60.0 + (pace - 0.85) * 150.0 + (care - 0.45) * 60.0 + rng.randf_range(0.0, 15.0)) / 5.0) * 5
	return {"name": who, "role": role, "pace": pace, "care": care, "wage": wage, "depot": "", "days": 0, "today": 0, "drops": 0, "off": false, "paid": false, "free": 0.0, "trip": {}}

## Four people a day come and ask for work.
func _advertise(day: int) -> void:
	rng.seed = hash("jobs%d" % day)
	var pool := NAMES.filter(func(n): return not staff.any(func(r): return r.name == n))
	applicants = []
	for i in 4:
		var who: String = pool.pop_at(rng.randi() % pool.size())
		var role := "rider"
		if i == 3:
			var wanted := ["dispatcher", "mechanic"].filter(func(k): return not has(k))
			if not wanted.is_empty():
				role = wanted[day % wanted.size()]
		applicants.append(_person(role, who))

# ------------------------------------------------------------- the working day
func _place(id: String) -> Vector2:
	var p := GS.poi(id)
	if not p.is_empty():
		return p.stop
	var d := office(id) if office(id).size() else depot(id)
	return Vector2(d.at[0], d.at[1]) if d.size() else Vector2.ZERO

## Minutes between the headquarters and a warehouse.
func commute(id: String) -> float:
	return _place(hq).distance_to(_place(id)) * DETOUR / 10.0 if hq != "" else 0.0

## Plays the riders' day up to this time.
func work(until: float) -> void:
	until = minf(until, CLOSE)
	if until <= worked:
		return
	var quiet := until - worked > 30.0 # catching up on hours you slept through
	if registered:
		for r in riders():
			while true:
				if not r.trip.is_empty():
					if r.trip.b > until:
						break
					_back(r, quiet)
				elif idle(r) != "" or not _set_out(r, until):
					break
	worked = until

func _set_out(r: Dictionary, until: float) -> bool:
	var way := commute(r.depot)
	var a := maxf(maxf(r.free, worked), OPEN + way)
	if a > until:
		return false
	var pool: Array = GS._in_reach(r.depot, _place(r.depot))
	if pool.is_empty():
		return false
	var to: Dictionary = pool[rng.randi() % pool.size()]
	var b: Dictionary = FLEET[bike_of(r)]
	var rain := GS.weather.rain(a)
	var pace: float = 7.5 * r.pace * b.pace * minf(1.1, 1.0 + 0.01 * r.days) * (1.0 - 0.2 * rain) / (0.88 if has("dispatcher") else 1.0)
	var home: float = a + _place(r.depot).distance_to(to.stop) * 2.0 * DETOUR / pace + 5.0 * b.drops
	if home + way > CLOSE:
		r.free = INF # that was the last one today
		return false
	r.trip = {"a": a, "b": home, "to": to, "from": r.depot, "n": b.drops, "pay": roundi(b.drops * pay_of(r.depot) * (1.0 + 0.3 * rain) * (1.3 if "rush" in GS.events else 1.0))}
	return true

func _back(r: Dictionary, quiet: bool) -> void:
	var t: Dictionary = r.trip
	r.trip = {}
	r.free = t.b + 4.0
	var gain: int = t.pay
	if rng.randf() < (1.0 - r.care) * 0.1 * (1.0 + GS.weather.rain(t.b)) * (0.5 if has("mechanic") else 1.0):
		match rng.randi() % 3:
			0:
				gain /= 2
				_tell("%s broke some parcels: half the money for that trip" % r.name, GS.BAD, quiet)
			1:
				_pay(60)
				_tell("%s was fined by the police: 60k" % r.name, GS.BAD, quiet)
			2:
				_pay(80)
				r.off = true
				_tell("%s fell: 80k for repairs, back tomorrow" % r.name, GS.BAD, quiet)
	GS.money += gain
	today += gain
	r.today += gain
	r.drops += t.n
	drops += t.n

func _tell(what: String, col: Color, quiet := false) -> void:
	news.push_front(what)
	news.resize(mini(news.size(), 4))
	if not quiet:
		GS.toast.emit(what, col)

func _gas(r: Dictionary) -> int:
	var b := bike_of(r)
	return 0 if b == "" else int(FLEET[b].gas * (0.5 if has("mechanic") else 1.0))

## A full day's bills: [office, warehouses, bikes and petrol, wages].
func bills() -> Array:
	var rents := 0
	for id in depots:
		rents += depot_rent(id)
	var bikes := 0
	for b in fleet:
		bikes += 0 if b.own else FLEET[b.model].rent
	var wages := 0
	for r in staff:
		wages += r.wage
		bikes += _gas(r)
	return [0 if hq == "" or hq_owned.has(hq) else office(hq).rent, rents, bikes, wages]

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

## The end of a date: the last trips come in and the bills are paid. Whatever you cannot pay for
## is lost, but it never puts you in debt. Returns what the company brought you all day.
func settle(next_day: int) -> int:
	if not registered:
		worked = 0.0
		return 0
	work(CLOSE)
	var lost := []
	for r in riders():
		if r.drops > 0:
			_pay(_gas(r))
	if hq != "" and not hq_owned.has(hq) and not hq_paid:
		if not _afford(office(hq).rent):
			lost.append("the office")
			hq = hq_owned.keys()[0] if hq_owned.size() and office(hq_owned.keys()[0]).desks >= staff.size() else ""
	for id in depots.keys():
		if depots[id]:
			depots[id] = false
		elif not _afford(depot_rent(id)):
			lost.append(depot(id).name)
			drop_depot(id)
	for b in fleet.duplicate():
		if not b.own and not b.paid and not _afford(FLEET[b.model].rent):
			lost.append("a rented bike")
			fleet = fleet.filter(func(q): return not is_same(q, b))
		b.paid = false
	for r in staff.duplicate():
		if not r.paid and not _afford(r.wage):
			lost.append(r.name)
			fire(r)
		r.merge({"paid": false, "off": false, "today": 0, "drops": 0, "free": 0.0, "trip": {}, "days": r.days + 1}, true)
	hq_paid = false
	last = today
	earned += last
	today = 0
	drops = 0
	worked = 0.0
	if not lost.is_empty():
		_tell("The company could not pay: you lost " + ", ".join(lost), GS.BAD)
	_advertise(next_day)
	changed.emit()
	return last

# ------------------------------------------------------------- saving
func pack() -> Dictionary:
	var people := []
	for r in staff:
		var q: Dictionary = r.duplicate()
		q.trip = {}
		q.free = 0.0
		people.append(q)
	return {"registered": registered, "name": name, "color": color.to_html(false), "hq": hq, "hq_owned": hq_owned.keys(), "hq_paid": hq_paid, "depots": depots, "fleet": fleet,
		"staff": people, "today": today, "drops": drops, "last": last, "earned": earned, "worked": worked, "news": news}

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
	for id in d.depots:
		if depot(id).size(): # an edited map may have done away with it
			depots[id] = bool(d.depots[id])
	for b in d.fleet:
		if FLEET.has(b.model):
			fleet.append({"model": b.model, "own": bool(b.own), "paid": bool(b.paid)})
	for r in d.staff:
		var p := _person(r.role, r.name)
		for k in p:
			if not k in ["trip", "free"] and r.has(k):
				p[k] = int(r[k]) if p[k] is int else r[k]
		if not depots.has(p.depot):
			p.depot = ""
		staff.append(p)
	for k in ["today", "drops", "last", "earned"]:
		set(k, int(d.get(k, 0)))
	if d.has("till"): # saved when the company kept its own money
		GS.money += int(d.till)
		today += int(d.till)
		_pay(int(d.spent))
	worked = float(d.worked)
	news = d.news
	_advertise(GS.day)
