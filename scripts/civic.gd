class_name Civic
## Schools and hospitals. Twice a day the parents come to a school gate on their motorbikes
## and in cars; outside a hospital it is busy at any hour. Drawn facing south, front fence at +Z.

const D := Vector2.DOWN
const BELLS := [690.0, 990.0]       ## 11:30 and 16:30, when class is over
const PAVE := Color("bdb5a6")
const CREAM := Color("f3ead2")
const IRON := Color("3f5a52")
const WHITE := Color("eef0ea")
const BLUE := Color("3f8fb0")
const RED := Color("d2231f")

## [kind, name, x, y, turn]: what version 9 of the map brought.
const PLACES := [
	["school", "THCS GIẢNG VÕ", -296.0, 80.6, 89.1], ["school", "TIỂU HỌC THÁI THỊNH", -416.3, 460.3, 178.3], ["school", "THCS NGUYỄN CÔNG TRỨ", -30.7, -396.3, 91.6],
	["school", "THPT BÁCH KHOA", 47.1, 425.6, 91.6], ["school", "TIỂU HỌC KHƯƠNG THƯỢNG", -200.5, 531.7, 1.1],
	["hospital", "VIỆT ĐỨC", -72.2, 81.3, -124.1], ["hospital", "BẠCH MAI", -94.0, 295.2, 0.0], ["hospital", "HỮU NGHỊ", 192.0, -87.9, 98.2],
]

static func places() -> Array:
	return PLACES.map(func(p): return {"kind": p[0], "label": p[1], "at": [p[2], p[3]], "turn": p[4], "scale": 1})

## 0 to 1: how many of the parents are at the gate.
static func waiting(minute: float) -> float:
	if "tet" in GS.events: # holidays
		return 0.0
	var most := 0.0
	for t: float in BELLS:
		most = maxf(most, smoothstep(t - 45.0, t - 12.0, minute) * (1.0 - smoothstep(t + 16.0, t + 42.0, minute)))
	return most

## 0 to 1: how many of the children are out of the gate and not on their way home yet.
static func let_out(minute: float) -> float:
	if "tet" in GS.events:
		return 0.0
	var most := 0.0
	for t: float in BELLS:
		most = maxf(most, smoothstep(t - 2.0, t + 5.0, minute) * (1.0 - smoothstep(t + 14.0, t + 38.0, minute)))
	return most

static func in_class(minute: float) -> bool:
	return not "tet" in GS.events and (minute > 440.0 and minute < BELLS[0] or minute > 810.0 and minute < BELLS[1])

static func raise(b: CityBuilder, it: Dictionary) -> void:
	var at := Vector2(it.at[0], it.at[1])
	var turn: float = it.get("turn", 0.0)
	var size: float = it.get("scale", 1.0)
	var out := D.rotated(deg_to_rad(turn))
	var half := Vector2(Landmarks.KINDS[it.kind].plots[0][2], Landmarks.KINDS[it.kind].plots[0][3])
	var title: String = it.get("label", "")
	b.set_frame(at, turn, size)
	b.vistas.add(at, out.orthogonal(), (half + Vector2(2, 9)) * size)
	b._reserved.add(Vector2.ZERO, Vector2.RIGHT, half)
	var boxes := b.solid.c.size()
	var sight := b.begin_sight(at, CityBuilder.Batch.level)
	if it.kind == "school":
		_school(b, half, title if title != "" else "TIỂU HỌC HÀ NỘI")
	else:
		_hospital(b, half, title if title != "" else "HÀ NỘI")
	b.end_sight()
	for i in range(boxes, b.solid.c.size()):
		b._sight_of[i] = sight
	if it.kind == "school":
		_parents(b, at)
		b.activities.append_array([["parents", at, out], ["pupils", at, out], ["recess", at, out]])
	else:
		_waiting(b)
		b.activities.append(["clinic", at, out])
	b.clear_frame()
	b.give_address(at, at + out * (half.y + 0.4) * size, out, ("Trường " if it.kind == "school" else "Bệnh viện ") + title.capitalize())
	if it.kind == "hospital":
		var side := out.orthogonal()
		b.open_stall(at + (side * 14.9 + out * 13.4) * size, out, "pho")
		b.open_stall(at + (-side * 15.2 + out * 13.4) * size, out, "tra_da")

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func _wall(b: CityBuilder, x: float, z: float, hx: float, hz: float, tall: float) -> void:
	b.solid.add(Vector2(x, z), Vector2.RIGHT, Vector2(hx, hz), tall)

## A low wall with iron bars on it, from a to z along one axis.
static func _railing(b: CityBuilder, a: Vector2, z: Vector2, col := CREAM) -> void:
	var m := (a + z) * 0.5
	var l := (z - a).abs()
	_box(b, m.x, 0.35, m.y, Vector3(maxf(l.x, 0.3), 0.7, maxf(l.y, 0.3)), col)
	for y: float in [1.0, 1.85]:
		_box(b, m.x, y, m.y, Vector3(maxf(l.x, 0.07), 0.07, maxf(l.y, 0.07)), IRON)
	var n := maxi(1, roundi((l.x + l.y) / 0.75))
	for i in n + 1:
		var p := a.lerp(z, float(i) / n)
		var post := i % 5 == 0 or i == n
		_box(b, p.x, 1.1 if post else 1.35, p.y, Vector3(0.36, 2.2, 0.36) if post else Vector3(0.06, 1.3, 0.06), col if post else IRON)
	_wall(b, m.x, m.y, maxf(l.x * 0.5, 0.18), maxf(l.y * 0.5, 0.18), 2.0)

# ---------------------------------------------------------------- the school
const FENCE := 6.2                   ## z of the gate; the parents wait between it and the street

static func _school(b: CityBuilder, half: Vector2, title: String) -> void:
	var wall := b._pick(["e8b84f", "eac36b", "e3a94a"])
	var w := 30.0
	var z := -9.8
	var deep := 7.6
	var tall := 3 * 3.5
	b._flat(Vector2(0, 0), half, 0.03, PAVE)
	b._flat(Vector2(0, 0.6), Vector2(16.8, 5.2), 0.05, Color("b9705a")) # the yard, in brick
	_box(b, 0, tall * 0.5, z, Vector3(w, tall, deep), wall)
	_wall(b, 0, z + 0.8, w * 0.5, deep * 0.5 + 0.8, tall)
	BaDinh._tiles(b, 0, tall + 0.2, z + 0.7, w + 1.0, deep + 2.8, 2.2, Color("a8452f"))
	_box(b, 0, tall + 0.1, z + 0.7, Vector3(w + 0.6, 0.3, deep + 2.2), CREAM)
	var front := z + deep * 0.5
	var bays := 8
	var bay := w / bays
	for f in 3: # open galleries along the classrooms
		var y := f * 3.5
		if f > 0:
			_box(b, 0, y, front + 0.8, Vector3(w, 0.25, 1.7), CREAM)
			_box(b, 0, y + 0.95, front + 1.58, Vector3(w, 0.12, 0.14), CREAM)
			_box(b, 0, y + 0.45, front + 1.58, Vector3(w, 0.7, 0.08), wall.lightened(0.25))
		for i in bays:
			var x := (i + 0.5) * bay - w * 0.5
			var stairs := i == 0 or i == bays - 1
			_box(b, x - bay * 0.28, y + 1.3, front + 0.04, Vector3(1.0, 2.3, 0.1), Color("2f7d6b") if not stairs else Color("4a3a2e"))
			if not stairs:
				_box(b, x + bay * 0.2, y + 1.65, front + 0.04, Vector3(1.7, 1.5, 0.1), Color("e9f2ee"))
				_box(b, x + bay * 0.2, y + 1.65, front + 0.07, Vector3(1.5, 1.3, 0.1), Color("5f8f9c"), 0.25)
				_box(b, x + bay * 0.2, y + 1.65, front + 0.1, Vector3(0.08, 1.3, 0.1), Color("e9f2ee"))
	for i in bays + 1:
		_box(b, i * bay - w * 0.5, tall * 0.5, front + 1.55, Vector3(0.36, tall, 0.36), CREAM)
	for k: float in [-1.0, 1.0]: # windows in the ends and at the back
		BaDinh._windows(b, Vector2(w * 0.5 * k, z), Vector2(k, 0), deep, 2, [1.9, 5.4, 8.9], Vector2(1.2, 1.5), Color("5f8f9c"))
	BaDinh._windows(b, Vector2(0, z - deep * 0.5), Vector2.UP, w, 9, [1.9, 5.4, 8.9], Vector2(1.4, 1.5), Color("5f8f9c"))
	_box(b, 0, 7.15, front + 1.68, Vector3(13.4, 0.9, 0.1), RED)
	b._sign("@DẠY TỐT - HỌC TỐT", Vector2(0, front + 1.76), 7.15, 12.6, 0.8, D)
	b._b.drum.add(Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(1.7, 0.2, 1.7)), Vector3(0, 9.6, front + 1.7)), Color(0.96, 0.95, 0.9, 0.3))
	_box(b, 0, 9.85, front + 1.84, Vector3(0.1, 0.6, 0.06), Color("22262c"))
	_box(b, 0.2, 9.6, front + 1.84, Vector3(0.5, 0.1, 0.06), Color("22262c"))
	# the yard: the flag, flame trees, a hoop
	_box(b, 0, 0.25, -2.6, Vector3(2.6, 0.5, 1.8), CREAM)
	Landmarks._flag(b, Vector2(0, -2.6), 0.4)
	_wall(b, 0, -2.6, 1.3, 0.9, 1.0)
	for x: float in [-13.6, 13.6]:
		b.plant(Vector2(x, -1.6), 1.25, Color("d8432e"))
		_box(b, x, 0.25, -1.6, Vector3(2.2, 0.5, 2.2), Color("d8cdb4"))
		b.plant(Vector2(x * 0.62, 4.2), 0.85)
	_box(b, 16.0, 1.6, 3.2, Vector3(0.16, 3.2, 0.16), IRON)
	_box(b, 15.7, 3.1, 3.2, Vector3(0.08, 1.0, 1.5), Color("f4f4ef"))
	_box(b, 15.4, 2.8, 3.2, Vector3(0.5, 0.06, 0.5), Color("e0632a"))
	# fence and gate
	for k: float in [-1.0, 1.0]:
		_railing(b, Vector2(3.2 * k, FENCE), Vector2(17.1 * k, FENCE))
		_railing(b, Vector2(17.1 * k, FENCE), Vector2(17.1 * k, -13.8))
		_box(b, 3.0 * k, 1.9, FENCE, Vector3(0.9, 3.8, 0.9), wall)
		_box(b, 3.0 * k, 3.9, FENCE, Vector3(1.2, 0.2, 1.2), CREAM)
		_wall(b, 3.0 * k, FENCE, 0.45, 0.45, 3.8)
		_box(b, 2.5 * k, 1.1, FENCE - 1.2, Vector3(0.08, 1.9, 2.2), Color("2c5b9b")) # the gate stands open
		_wall(b, 2.5 * k, FENCE - 1.2, 0.1, 1.1, 1.9)
	_box(b, 0, 4.55, FENCE, Vector3(9.6, 1.1, 0.35), Color("1f5f9e"))
	for k: float in [-1.0, 1.0]:
		b._sign("@" + ("" if title.begins_with("T") else "TRƯỜNG ") + title, Vector2(0, FENCE + 0.2 * k), 4.55, 9.2, 0.95, D * k)
	_box(b, 5.6, 1.2, 4.4, Vector3(1.9, 2.4, 1.9), CREAM) # the caretaker's box
	_box(b, 5.6, 2.5, 4.4, Vector3(2.4, 0.16, 2.4), Color("a8452f"))
	_box(b, 5.6, 1.6, 5.36, Vector3(1.2, 0.8, 0.06), Color("5f8f9c"), 0.4)
	_wall(b, 5.6, 4.4, 0.95, 0.95, 2.4)

## The bikes and cars parents come with. Each has a moment of its own when it arrives and leaves.
static func _parents(b: CityBuilder, at: Vector2) -> void:
	var rng := b.rng
	for k: float in [-1.0, 1.0]:
		for row in 2:
			for i in 8:
				_comes(b, at, "parked", Vector2((3.4 + i * 0.86 + rng.randf_range(-0.08, 0.08)) * k, 8.1 + row * 2.3), rng.randf_range(-0.16, 0.16) + (PI if row == 1 else 0.0), Vector2(0.28, 0.75))
		for i in 3:
			_comes(b, at, ["car", "suv", "mpv", "car"][rng.randi() % 4], Vector2((11.5 + i * 2.35) * k, 9.6 + rng.randf_range(-0.3, 0.5)), 0.0 if rng.randf() < 0.5 else PI, Vector2(0.88, 2.05))

static func _comes(b: CityBuilder, at: Vector2, what: String, p: Vector2, yaw: float, half: Vector2) -> void:
	var first := b.comes_for(b.solid.frame * p, b.rng.randf_range(0.04, 0.9))
	b._b[what].add(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y)), Color(b._pick(CityBuilder.BIKE_PAINT), b.rng.randf()))
	_wall(b, p.x, p.y, half.x, half.y, 1.2)
	b._stays(first)

# ---------------------------------------------------------------- the hospital
static func _hospital(b: CityBuilder, half: Vector2, title: String) -> void:
	var w := 34.0
	var deep := 10.6
	var z := -8.6
	var tall := 5 * 3.4
	var front := z + deep * 0.5
	b._flat(Vector2.ZERO, half, 0.03, PAVE)
	b._flat(Vector2(0, 4.4), Vector2(17.0, 6.6), 0.05, Color("8d8f90"))
	_box(b, 0, tall * 0.5, z, Vector3(w, tall, deep), WHITE)
	_wall(b, 0, z, w * 0.5, deep * 0.5, tall)
	for f in range(1, 5):
		_box(b, 0, f * 3.4, z, Vector3(w + 0.24, 0.5, deep + 0.24), BLUE)
	_box(b, 0, tall + 0.35, z, Vector3(w + 0.3, 0.8, deep + 0.3), WHITE)
	_box(b, 0, tall * 0.5 + 0.6, front - 0.6, Vector3(7.0, tall + 1.2, 2.0), WHITE.darkened(0.06)) # the stair tower
	_box(b, 0, tall * 0.5 + 2.6, front + 0.45, Vector3(3.2, tall - 7.0, 0.1), Color("7fb0bd"), 0.3)
	BaDinh._windows(b, Vector2(-10.6, front), D, 12.6, 5, [1.9, 5.2, 8.6, 12.0, 15.4], Vector2(1.5, 1.5), Color("6fa0ad"), WHITE)
	BaDinh._windows(b, Vector2(10.6, front), D, 12.6, 5, [1.9, 5.2, 8.6, 12.0, 15.4], Vector2(1.5, 1.5), Color("6fa0ad"), WHITE)
	BaDinh._windows(b, Vector2(0, z - deep * 0.5), Vector2.UP, w - 2.0, 11, [1.9, 5.2, 8.6, 12.0, 15.4], Vector2(1.5, 1.5), Color("6fa0ad"), WHITE)
	for k: float in [-1.0, 1.0]:
		BaDinh._windows(b, Vector2(w * 0.5 * k, z), Vector2(k, 0), deep - 1.0, 3, [1.9, 5.2, 8.6, 12.0, 15.4], Vector2(1.4, 1.5), Color("6fa0ad"), WHITE)
	# the name on the roof and the red cross
	for x: float in [-6.5, 0.0, 6.5]:
		_box(b, x, tall + 1.4, front - 0.4, Vector3(0.14, 1.6, 0.14), IRON)
	_box(b, 0, tall + 3.0, front - 0.4, Vector3(16.5, 2.0, 0.25), Color("15599c"), 0.2)
	b._sign("@BỆNH VIỆN " + title, Vector2(0, front - 0.25), tall + 3.0, 15.6, 1.7, D)
	_box(b, 0, tall - 2.0, front + 0.55, Vector3(2.6, 0.8, 0.14), RED, 1.0)
	_box(b, 0, tall - 2.0, front + 0.56, Vector3(0.8, 2.6, 0.14), RED, 1.0)
	# emergencies: a canopy an ambulance can stop under
	_box(b, 0, 3.75, 0.0, Vector3(13.0, 0.4, 6.2), WHITE)
	_box(b, 0, 3.95, 3.15, Vector3(13.0, 1.0, 0.2), RED, 0.5)
	b._sign("@CẤP CỨU", Vector2(0, 3.27), 3.95, 6.0, 0.92, D)
	for k: float in [-1.0, 1.0]:
		_box(b, 6.1 * k, 1.8, 2.7, Vector3(0.45, 3.6, 0.45), WHITE)
		_wall(b, 6.1 * k, 2.7, 0.25, 0.25, 3.6)
	_box(b, 0, 1.35, front + 0.45, Vector3(5.2, 2.7, 0.16), Color("bfe3e8"), 1.1)
	for x: float in [-1.3, 0.0, 1.3]:
		_box(b, x, 1.35, front + 0.5, Vector3(0.1, 2.7, 0.16), Color("6d7a80"))
	# the front fence, with a way in and a way out
	_railing(b, Vector2(-4.4, 12.3), Vector2(4.4, 12.3), Color("d6dcd8"))
	for k: float in [-1.0, 1.0]:
		_railing(b, Vector2(11.4 * k, 12.3), Vector2(18.1 * k, 12.3), Color("d6dcd8"))
		_railing(b, Vector2(18.1 * k, 12.3), Vector2(18.1 * k, -13.8), Color("d6dcd8"))
		b.plant(Vector2(16.6 * k, 0.4), 1.0)
	_box(b, 0, 2.9, 12.3, Vector3(6.4, 1.1, 0.3), Color("15599c"), 0.2)
	b._sign("@BỆNH VIỆN " + title, Vector2(0, 12.47), 2.9, 6.1, 0.95, D)
	b._sign("@BỆNH VIỆN " + title, Vector2(0, 12.13), 2.9, 6.1, 0.95, -D)

## What always stands outside a hospital: ambulances, taxis, relatives' motorbikes and xe ôm.
static func _waiting(b: CityBuilder) -> void:
	var rng := b.rng
	_stands(b, "ambulance", Vector2(-3.6, 0.4), PI / 2, Vector2(2.4, 0.95))
	_stands(b, "ambulance", Vector2(9.4, 0.6), PI, Vector2(0.95, 2.4))
	for i in 3:
		_stands(b, ["taxi", "taxi_mpv", "taxi_hatch"][i], Vector2(-15.4 + i * 2.4, 4.4), 0.0, Vector2(0.88, 2.05))
	for i in 9: # xe ôm, side by side inside the fence
		_stands(b, "parked", Vector2(-3.8 + i * 0.95, 10.6), rng.randf_range(-0.12, 0.12), Vector2(0.28, 0.75))
	for row in 3:
		for i in 6:
			_stands(b, "parked", Vector2(12.0 + i * 0.85, 4.0 + row * 2.2), rng.randf_range(-0.12, 0.12), Vector2(0.28, 0.75))

static func _stands(b: CityBuilder, what: String, p: Vector2, yaw: float, half: Vector2) -> void:
	b._b[what].add(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y)), Color(b._pick(CityBuilder.BIKE_PAINT), b.rng.randf()))
	_wall(b, p.x, p.y, half.x, half.y, 1.2)
