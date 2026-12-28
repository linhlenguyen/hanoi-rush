class_name Stadium
## Hàng Đẫy: a pitch between four terraces, the main stand under a roof with the name on it,
## a scoreboard and four floodlight towers that shine at night. Its front is local +y.

const D := Vector2.DOWN
const HALF := Vector2(26, 22)
const PITCH := Vector2(17, 11.5)
const MID := Vector2(0, -1.5)      ## the centre spot
const WALL := Color("e9d9a8")
const TRIM := Color("f6f1e2")
const CONCRETE := Color("b9b4a7")
const STEEL := Color("dfe4e6")
const SEATS := [Color("c9342c"), Color("e8b730"), Color("2f62b0")]

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func raise(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, HALF, 0.03, Color("b3aa9b"))
	_pitch(b)
	# [middle of the lowest row, way it rises, half its length, rows]
	_stand(b, Vector2(0, 11.2), D, 21.0, 8)
	_stand(b, Vector2(0, -14.2), Vector2.UP, 21.0, 7)
	_stand(b, Vector2(-18.2, MID.y), Vector2.LEFT, 11.0, 7)
	_stand(b, Vector2(18.2, MID.y), Vector2.RIGHT, 11.0, 7)
	for x: float in [-1.0, 1.0]: # walls close the corners
		for z in [[-21.4, -12.5], [9.5, 19.5]]:
			var m: float = (z[0] + z[1]) * 0.5
			var l: float = z[1] - z[0]
			_box(b, 25.2 * x, 1.6, m, Vector3(0.4, 3.2, l), WALL)
			_box(b, 25.2 * x, 3.3, m, Vector3(0.6, 0.25, l + 0.2), TRIM)
			b.solid.add(Vector2(25.2 * x, m), Vector2.RIGHT, Vector2(0.3, l * 0.5), 3.2)
		for z: float in [-21.4, 19.3]:
			_box(b, 23.1 * x, 1.6, z, Vector3(4.4, 3.2, 0.4), WALL)
			_box(b, 23.1 * x, 3.3, z, Vector3(4.6, 0.25, 0.6), TRIM)
			b.solid.add(Vector2(23.1 * x, z), Vector2.RIGHT, Vector2(2.2, 0.3), 3.2)
		for z: float in [-18.8, 16.6]:
			_floodlight(b, Vector2(23.2 * x, z))
	_front(b)
	_scoreboard(b)

static func _pitch(b: CityBuilder) -> void:
	b._flat(MID, PITCH + Vector2(1.0, 1.0), 0.05, Color("4f9a43"))
	for i in 10:
		b._flat(MID + Vector2((i - 4.5) * PITCH.x * 0.2, 0), Vector2(PITCH.x * 0.1, PITCH.y), 0.07, Color("5fae4c") if i % 2 else Color("539f45"))
	var line := func(x: float, z: float, hx: float, hz: float) -> void: b._flat(MID + Vector2(x, z), Vector2(hx, hz), 0.1, Color("f4f5ef"))
	for s: float in [-1.0, 1.0]:
		line.call(0.0, (PITCH.y - 0.4) * s, PITCH.x - 0.3, 0.09)
		line.call((PITCH.x - 0.4) * s, 0.0, 0.09, PITCH.y - 0.4)
		for area in [[4.4, 6.0], [1.7, 3.0]]:
			line.call((PITCH.x - 0.4 - area[0]) * s, 0.0, 0.08, area[1])
			for t: float in [-1.0, 1.0]:
				line.call((PITCH.x - 0.4 - area[0] * 0.5) * s, area[1] * t, area[0] * 0.5, 0.08)
		# the goal and its net
		var g := (PITCH.x - 0.3) * s
		for t: float in [-1.0, 1.0]:
			_box(b, g, 0.95, MID.y + 1.8 * t, Vector3(0.14, 1.9, 0.14), Color.WHITE)
			_box(b, g + 0.6 * s, 0.7, MID.y + 1.8 * t, Vector3(1.1, 1.4, 0.04), Color("cfd8d2"))
		_box(b, g, 1.9, MID.y, Vector3(0.14, 0.14, 3.74), Color.WHITE)
		_box(b, g + 1.15 * s, 0.7, MID.y, Vector3(0.04, 1.4, 3.6), Color("cfd8d2"))
	line.call(0.0, 0.0, 0.08, PITCH.y - 0.4)
	for i in 20: # the centre circle
		var a := TAU * i / 20.0
		b.landmark(MID + Vector2.from_angle(a) * 3.2, 0.09, Vector3(1.02, 0.03, 0.16), Vector2.from_angle(a), Color("f4f5ef"))
	line.call(0.0, 0.0, 0.25, 0.25)

## One terrace: rows of concrete going up and back, with coloured seats in blocks and stairs between.
static func _stand(b: CityBuilder, foot: Vector2, up: Vector2, half: float, rows: int) -> void:
	var along := up.orthogonal()
	var blocks := roundi(half / 3.5)
	var wide := half * 2.0 / blocks
	b.landmark(foot - up * 0.15, 0.55, Vector3(half * 2.0, 1.1, 0.2), up, TRIM) # rail round the pitch
	for r in rows:
		var y := 0.9 + r * 0.72
		var p := foot + up * (0.5 + r * 0.95)
		b.landmark(p, y * 0.5, Vector3(half * 2.0, y, 0.96), up, CONCRETE.darkened(0.04 * (r % 2)))
		for i in blocks:
			b.landmark(p + along * (i - (blocks - 1) * 0.5) * wide + up * 0.15, y + 0.18, Vector3(wide - 0.9, 0.36, 0.42), up, SEATS[(i + int(half)) % 3].darkened(0.1 * (r % 2)))
	var deep := rows * 0.95
	var tall := 0.9 + rows * 0.72 + 0.9
	var back := foot + up * (deep + 0.25)
	b.landmark(back, tall * 0.5, Vector3(half * 2.0, tall, 0.5), up, WALL)
	b.landmark(back, tall + 0.1, Vector3(half * 2.0 + 0.3, 0.3, 0.8), up, TRIM)
	for i in blocks + 1: # pilasters outside, with dark gates and windows between them
		b.landmark(back + up * 0.3 + along * (i - blocks * 0.5) * wide * 0.99, tall * 0.5, Vector3(0.5, tall, 0.3), up, TRIM)
		if i < blocks:
			var q := back + up * 0.28 + along * (i - (blocks - 1) * 0.5) * wide
			b.landmark(q, 1.4, Vector3(wide * 0.5, 2.8, 0.14), up, Color("3b4a52") if i % 2 else Color("2f6a4f"))
			b.landmark(q, 4.4, Vector3(wide * 0.6, 1.2, 0.14), up, Color("5d7a86"), 0.35 if i % 3 else 0.0)
	b.solid.add(foot + up * (deep * 0.5 + 0.1), along, Vector2(half, deep * 0.5 + 0.45), tall)

## The main stand's roof, held by columns behind it and slanting girders, and the way in below the name.
static func _front(b: CityBuilder) -> void:
	var back := 11.2 + 8 * 0.95 + 0.25
	var tall := 10.4
	for i in 8:
		var x := (i - 3.5) * 5.8
		_box(b, x, tall * 0.5, back, Vector3(0.45, tall, 0.45), STEEL)
		_box(b, x, tall + 0.05, back - 4.2, Vector3(0.3, 0.55, 9.2), STEEL)
		_box(b, x, 8.6, back - 2.0, Vector3(0.22, 0.22, 4.6), STEEL) # a tie half way up, and the post that hangs it from the girder
		_box(b, x, 9.5, back - 4.2, Vector3(0.22, 1.8, 0.22), STEEL)
	_box(b, 0, tall + 0.45, back - 4.0, Vector3(42.4, 0.3, 10.2), Color("f1f4f4"))
	_box(b, 0, tall + 0.35, back - 9.1, Vector3(42.6, 0.8, 0.3), Color("c9342c"))
	for i in 7: # lamps under its edge
		_box(b, (i - 3) * 5.8, tall - 0.02, back - 8.4, Vector3(1.6, 0.16, 0.4), Color("fff0c4"), 1.6)
	# the front: steps, a canopy on columns, the name above it
	var out := back + 0.5
	_box(b, 0, 0.12, out + 0.95, Vector3(14.0, 0.24, 1.9), CONCRETE)
	_box(b, 0, 3.7, out + 0.9, Vector3(13.0, 0.3, 2.2), TRIM)
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		_box(b, x, 1.85, out + 1.75, Vector3(0.36, 3.5, 0.36), TRIM)
		b.solid.add(Vector2(x, out + 1.75), Vector2.RIGHT, Vector2(0.2, 0.2), 3.6)
	for x: float in [-4.0, 0.0, 4.0]:
		_box(b, x, 1.6, out + 0.02, Vector3(2.6, 2.8, 0.2), Color("35281f"), 0.15)
	_box(b, 0, 6.5, out + 0.1, Vector3(25.0, 2.7, 0.4), Color("b3261e"))
	b._sign("@SÂN VẬN ĐỘNG HÀNG ĐẪY", Vector2(0, out + 0.34), 6.5, 24.2, 2.2, D)
	for x: float in [-20.0, -16.5, 16.5, 20.0]: # flags along the roof
		_box(b, x, 12.2, back, Vector3(0.12, 3.4, 0.12), STEEL)
		_box(b, x + 0.9, 13.2, back, Vector3(1.7, 1.1, 0.06), Color("d8241c"), 0.12)
		_box(b, x + 0.9, 13.2, back, Vector3(0.4, 0.4, 0.09), Color("ffd428"), 0.25)

static func _scoreboard(b: CityBuilder) -> void:
	for z: float in [-3.0, 3.0]:
		_box(b, -25.3, 4.9, MID.y + z, Vector3(0.4, 9.8, 0.4), STEEL.darkened(0.3))
	_box(b, -25.1, 8.6, MID.y, Vector3(0.5, 3.0, 8.4), Color("1d2328"))
	b._sign("@HÀ NỘI 2 - 1 KHÁCH", Vector2(-24.82, MID.y), 8.6, 7.8, 2.1, Vector2.RIGHT)

static func _floodlight(b: CityBuilder, p: Vector2) -> void:
	var tall := 23.0
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.6, 0.6]:
			b.landmark(p + Vector2(x, z), tall * 0.5, Vector3(0.18, tall, 0.18), D, STEEL)
	for i in 10:
		b.landmark(p, 1.0 + i * 2.3, Vector3(1.35, 0.12, 1.35), D, STEEL.darkened(0.12))
	var to := (MID - p).normalized()
	b.landmark(p + to * 0.7, tall + 1.2, Vector3(5.2, 3.4, 0.4), to, Color("8f989c"))
	for r in 3:
		for i in 5:
			b.landmark(p + to * 0.98 + to.orthogonal() * (i - 2) * 1.0, tall + 0.15 + r * 1.05, Vector3(0.78, 0.8, 0.2), to, Color("fff6da"), 2.2)
	b.solid.add(p, Vector2.RIGHT, Vector2(0.8, 0.8), tall)
