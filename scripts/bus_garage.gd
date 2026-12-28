class_name BusGarage
## A small bus depot: an open shed of four bays, an office, and a yard you can ride into
## through the gate. Its front is local +y.

const D := Vector2.DOWN
const HALF := Vector2(15, 12)
const WALL := Color("ead9a6")
const TRIM := Color("f4efe0")
const BLUE := Color("2b6a9e")
const STEEL := Color("7b868c")
const BAY := 4.3
const SHED := 5.75                 ## x of the middle of the shed
const BACK := -11.4
const FRONT := -1.0                ## the shed's open side

static func place() -> Dictionary:
	return {"kind": "bus_garage", "at": [-416.4, 38.5], "turn": -88.6, "scale": 1}

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func raise(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, HALF, 0.03, Color("77756f"))
	b._flat(Vector2(0, 10.6), Vector2(5.6, 1.4), 0.05, Color("8d8b84"))
	_shed(b)
	_office(b)
	# buses: three in the bays, one waiting in the yard
	for i in [0, 1, 3]:
		_bus(b, Vector2(SHED + (i - 1.5) * BAY, -6.1), PI)
	_bus(b, Vector2(-12.6, 3.6), PI)
	for i in 4: # bay lines
		var x := SHED + (i - 1.5) * BAY
		for s: float in [-1.0, 1.0]:
			b._flat(Vector2(x + s * 1.75, 1.6), Vector2(0.07, 2.4), 0.05, Color("e6c64a"))
	# the empty bay: a pit, and tools along the wall
	var pit := SHED + 0.5 * BAY
	b._flat(Vector2(pit, -6.0), Vector2(0.65, 3.4), 0.05, Color("25262a"))
	for s: float in [-0.8, 0.8]:
		b._flat(Vector2(pit + s, -6.0), Vector2(0.12, 3.6), 0.06, Color("e6c64a"))
	_box(b, pit, 0.5, BACK + 0.75, Vector3(2.8, 1.0, 0.8), Color("8a5a35"))
	b.solid.add(Vector2(pit, BACK + 0.75), Vector2.RIGHT, Vector2(1.4, 0.4), 1.0)
	_box(b, pit, 2.0, BACK + 0.3, Vector3(2.8, 1.3, 0.1), Color("d0d4d2"))
	for i in 6:
		_box(b, pit - 1.1 + i * 0.44, 2.0, BACK + 0.38, Vector3(0.1, 0.5 + 0.25 * (i % 3), 0.06), Color("c0392b") if i % 2 else STEEL)
	# worn tyres and oil drums in the corner of the yard
	for q in [[12.9, 9.6, 5], [13.9, 8.4, 4], [12.6, 8.2, 3]]:
		for i in q[2]:
			b.put("drum", Vector2(q[0], q[1]), 0.14 + i * 0.27, Vector3(0.95, 0.25, 0.95), D, Color(0.13, 0.13, 0.15, 0))
			b.put("drum", Vector2(q[0], q[1]), 0.15 + i * 0.27, Vector3(0.45, 0.26, 0.45), D, Color(0.3, 0.3, 0.32, 0))
	b.solid.add(Vector2(13.2, 8.8), Vector2.RIGHT, Vector2(1.2, 1.3), 1.4)
	for i in 3:
		b.put("drum", Vector2(14.0, 5.4 - i * 0.8), 0.46, Vector3(0.62, 0.92, 0.62), D, [Color(0.17, 0.42, 0.62, 0), Color(0.75, 0.23, 0.17, 0), Color(0.17, 0.42, 0.62, 0)][i])
	b.solid.add(Vector2(14.0, 4.6), Vector2.RIGHT, Vector2(0.35, 1.2), 0.9)
	_fence(b)

static func _bus(b: CityBuilder, p: Vector2, yaw: float) -> void:
	Civic._stands(b, "bus", p, yaw, Vector2(1.15, 4.5))

## Tin on steel posts, closed at the back and at the far side, lit from under the girders.
static func _shed(b: CityBuilder) -> void:
	var w := BAY * 4.0 + 0.6
	var mid := (BACK + FRONT) * 0.5
	var deep := FRONT - BACK
	var tall := 4.9
	_box(b, SHED, tall * 0.5, BACK, Vector3(w, tall, 0.3), WALL)
	b.solid.add(Vector2(SHED, BACK), Vector2.RIGHT, Vector2(w * 0.5, 0.2), tall)
	_box(b, SHED + w * 0.5, tall * 0.5, mid, Vector3(0.3, tall, deep), WALL)
	b.solid.add(Vector2(SHED + w * 0.5, mid), Vector2.RIGHT, Vector2(0.2, deep * 0.5), tall)
	for i in 5:
		var x := SHED + (i - 2.0) * BAY
		for z: float in [FRONT, mid]:
			_box(b, x, tall * 0.5, z, Vector3(0.26, tall, 0.26), STEEL)
			b.solid.add(Vector2(x, z), Vector2.RIGHT, Vector2(0.16, 0.16), tall)
		_box(b, x, tall - 0.2, mid, Vector3(0.2, 0.4, deep), STEEL)
	for i in 4:
		_box(b, SHED + (i - 1.5) * BAY, tall - 0.3, mid + 2.0, Vector3(0.25, 0.12, 2.6), Color("fff0c4"), 1.7)
		b._plaque("#%d" % [32, 9, 22, 50][i], Vector2(SHED + (i - 1.5) * BAY, FRONT + 0.1), tall - 0.5, 2.6, 0.8, Vector2.RIGHT)
	# two slopes of blue tin with ribs
	for s: float in [-1.0, 1.0]:
		for i in 4:
			_box(b, SHED, tall + 0.12 + 0.24 * i, mid + s * (deep * 0.5 + 0.3 - (i + 0.5) * (deep * 0.5 + 0.3) / 4.0), Vector3(w + 0.8, 0.3, (deep * 0.5 + 0.3) / 4.0 + 0.1), BLUE.lightened(0.05 * i))
	_box(b, SHED, 6.0, FRONT + 0.35, Vector3(w + 0.8, 1.5, 0.25), TRIM)
	b._sign("@GARA XE BUÝT", Vector2(SHED, FRONT + 0.5), 6.0, 10.0, 1.25, D)

static func _office(b: CityBuilder) -> void:
	var c := Vector2(-9.0, -8.0)
	var size := Vector3(10.2, 7.0, 7.0)
	var front := c.y + size.z * 0.5
	_box(b, c.x, size.y * 0.5, c.y, size, WALL)
	b.solid.add(c, Vector2.RIGHT, Vector2(size.x, size.z) * 0.5, size.y)
	_box(b, c.x, size.y + 0.15, c.y, Vector3(size.x + 0.5, 0.35, size.z + 0.5), TRIM)
	_box(b, c.x, 3.5, c.y, Vector3(size.x + 0.2, 0.3, size.z + 0.2), TRIM)
	for i in 4:
		_box(b, c.x + (i - 1.5) * 2.4, 5.2, front + 0.05, Vector3(1.4, 1.4, 0.12), Color("5d7a86"), 0.35 if i % 2 else 0.0)
		if i != 1:
			_box(b, c.x + (i - 1.5) * 2.4, 1.9, front + 0.05, Vector3(1.4, 1.3, 0.12), Color("5d7a86"), 0.4)
	_box(b, c.x - 1.2, 1.25, front + 0.05, Vector3(1.2, 2.5, 0.12), Color("3d5a48"))
	_box(b, c.x, 3.05, front + 0.6, Vector3(size.x * 0.9, 0.12, 1.3), BLUE)
	for x: float in [-4.3, 4.3]:
		_box(b, c.x + x, 1.5, front + 1.15, Vector3(0.1, 3.0, 0.1), STEEL)
	b._sign("@BÁN VÉ THÁNG", Vector2(c.x + 2.4, front + 0.2), 3.55, 3.6, 0.7, D)
	b.put("tank", c + Vector2(2.6, -1.0), size.y + 1.3, Vector3(1.5, 1.7, 1.5), D, Color(0.75, 0.78, 0.8, 0))

static func _fence(b: CityBuilder) -> void:
	var h := HALF - Vector2(0.3, 0.3)
	for x: float in [-1.0, 1.0]: # open between x -6 and 6
		Civic._railing(b, Vector2(6.0 * x, h.y), Vector2(h.x * x, h.y), WALL)
		b.solid.add(Vector2((6.0 + h.x) * 0.5 * x, h.y), Vector2.RIGHT, Vector2((h.x - 6.0) * 0.5, 0.2), 2.0)
		_box(b, 6.0 * x, 1.5, h.y, Vector3(0.6, 3.0, 0.6), WALL)
		_box(b, 6.0 * x, 3.1, h.y, Vector3(0.8, 0.2, 0.8), TRIM)
		_box(b, 6.0 * x, 3.4, h.y, Vector3(0.35, 0.4, 0.35), Color("ffe2a0"), 1.4)
	for q in [[-h.x, -4.4, h.y], [h.x, FRONT, h.y]]:
		var m: float = (q[1] + q[2]) * 0.5
		_box(b, q[0], 1.0, m, Vector3(0.25, 2.0, q[2] - q[1]), WALL.darkened(0.06))
		b.solid.add(Vector2(q[0], m), Vector2.RIGHT, Vector2(0.2, (q[2] - q[1]) * 0.5), 2.0)
