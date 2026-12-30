class_name Campus
## The university's modern buildings: a high-rise over a hall, a library of glass and
## louvres, and two rows of lecture halls joined by bridges. Their fronts are local +y.

const D := Vector2.DOWN
const WHITE := Color("eceae2")
const CONCRETE := Color("bdb9ae")
const GLASS := Color("4f7486")
const DARK := Color("2f4650")
const RED := Color("a8392c")
const WOOD := Color("b98552")
const PAVE := Color("bcb5a6")

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func _wall(b: CityBuilder, x: float, z: float, hx: float, hz: float, tall: float) -> void:
	b.solid.add(Vector2(x, z), Vector2.RIGHT, Vector2(hx, hz), tall)

## A pane that is lit now and then after dark.
static func _lit(b: CityBuilder) -> float:
	return 0.5 if b.rng.randf() < 0.42 else 0.05

## Wide steps up to a door.
static func _steps(b: CityBuilder, z: float, wide: float, n := 4) -> void:
	for i in n:
		_box(b, 0, 0.12 * (n - i) * 0.5, z + i * 0.5, Vector3(wide, 0.12 * (n - i), 0.5), CONCRETE.lightened(0.05 * (i % 2)))

static func _students(b: CityBuilder, spots: Array) -> void:
	for p: Vector2 in spots:
		b._b.folk.add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU), Vector3(p.x, 0, p.y)), Color(0, 0, 0, b.rng.randf()))

# ---------------------------------------------------------------- the high-rise
static func tower(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(21, 14.5), 0.05, PAVE)
	# a low hall right across, with a deep roof on columns
	_wall(b, 0, -2.5, 19.5, 10.0, 7.6)
	_box(b, 0, 3.4, -3.0, Vector3(38, 6.8, 18), GLASS.darkened(0.15), 0.18)
	for i in 14:
		_box(b, (i - 6.5) * 2.85, 3.5, 6.25, Vector3(0.35, 7.0, 0.7), WHITE)
	_box(b, 0, 7.2, -1.8, Vector3(40.5, 0.8, 23), WHITE)
	_box(b, 0, 7.7, -1.8, Vector3(39, 0.3, 21.5), Color("7f9a68"))
	for i in 6:
		var x := (i - 2.5) * 7.4
		_box(b, x, 3.5, 9.0, Vector3(0.6, 7.0, 0.6), WHITE)
		_wall(b, x, 9.0, 0.4, 0.4, 7.0)
	_box(b, 0, 1.9, 6.7, Vector3(6.0, 3.6, 0.2), DARK, 0.5)
	_steps(b, 9.8, 16.0)
	b._sign("@ĐẠI HỌC BÁCH KHOA", Vector2(0, 9.85), 7.25, 15.0, 1.5, D)
	# thirteen floors above it: a glass front between two white blades
	var tall := 13 * 3.3
	var top := 7.6 + tall
	_wall(b, 0, -4.0, 12.0, 7.0, top)
	_box(b, 0, 7.6 + tall * 0.5, -4.0, Vector3(22, tall, 12.5), WHITE)
	for s: float in [-1.0, 1.0]:
		_box(b, 11.6 * s, 7.6 + tall * 0.5 + 1.6, -4.0, Vector3(1.0, tall + 3.2, 14.4), RED)
		_box(b, 5.0 * s, 7.6 + tall * 0.5, 2.6, Vector3(0.5, tall, 0.9), WHITE)
	for f in 13:
		var y := 7.6 + f * 3.3
		for face: float in [-1.0, 1.0]:
			var z := -4.0 + face * 6.35
			for i in 8:
				_box(b, (i - 3.5) * 2.65, y + 1.75, z, Vector3(2.35, 2.2, 0.2), GLASS.lightened(0.05 * ((i + f) % 3)), _lit(b))
			_box(b, 0, y + 0.2, z + face * 0.2, Vector3(21.6, 0.4, 0.5), WHITE)
	_box(b, 0, top + 0.5, -4.0, Vector3(23, 1.0, 13.4), WHITE)
	_box(b, 2.0, top + 2.6, -4.5, Vector3(9, 3.4, 6.5), CONCRETE)
	b._sign("@HUST", Vector2(2.0, -1.2), top + 2.7, 6.4, 2.0, D)
	for i in 3:
		_box(b, -5.5 - i * 1.3, top + 3.5, -5.0, Vector3(0.1, 5.0 - i, 0.1), Color("cfd3d4"))
	for s: float in [-1.0, 1.0]:
		Gardens._bed(b, Vector2(15.0 * s, 12.2), Vector2(6.5, 1.7))
		Landmarks._flag(b, Vector2(10.4 * s, 12.6), 0.0)
	_students(b, [Vector2(-3, 11.9), Vector2(-2.1, 12.4), Vector2(4.4, 12.8), Vector2(8.6, 11.6), Vector2(-8.2, 10.6)])

# ---------------------------------------------------------------- the library
static func library(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(19, 14.5), 0.05, PAVE)
	_wall(b, 0, -2.0, 17.0, 10.0, 27.0)
	_box(b, 0, 2.2, -2.0, Vector3(31, 4.4, 17), DARK, 0.3) # set back at the ground
	for i in 7:
		_box(b, (i - 3) * 5.2, 2.2, 7.2, Vector3(0.7, 4.4, 0.7), WHITE)
	# the reading rooms: glass with upright louvres of wood, a slab between every two floors
	for k in 3:
		var y := 4.4 + k * 7.0
		var pull := 1.6 * (k % 2)
		_box(b, pull, y + 3.4, -2.0, Vector3(33, 6.8, 19), GLASS, 0.28)
		_box(b, pull, y + 0.2, -2.0, Vector3(34.4, 0.5, 20.4), WHITE)
		_box(b, pull, y + 6.8, -2.0, Vector3(34.4, 0.5, 20.4), WHITE)
		for face: float in [-1.0, 1.0]:
			for i in 24:
				if (i * 5 + k * 3) % 7 != 0:
					_box(b, pull + (i - 11.5) * 1.42, y + 3.5, -2.0 + face * 9.9, Vector3(0.22, 6.2, 0.7), WOOD.lightened(0.08 * (i % 2)))
			for i in 13:
				_box(b, pull + face * 16.9, y + 3.5, -2.0 + (i - 6) * 1.5, Vector3(0.7, 6.2, 0.22), WOOD)
	_box(b, -6, 27.2, -3.0, Vector3(14, 3.0, 9), WHITE)
	for i in 4: # panels in the sun
		for j in 2:
			b._b.far.add(Transform3D(Basis(Vector3.RIGHT, 0.35).scaled_local(Vector3(2.6, 0.12, 2.2)), Vector3(4.0 + i * 3.0, 26.5, -6.5 + j * 3.4)), Color(0.12, 0.18, 0.34, 0.0))
	_box(b, 0, 2.0, 6.7, Vector3(5.0, 3.6, 0.3), GLASS, 0.6)
	_box(b, 0, 4.0, 9.6, Vector3(9.0, 0.35, 5.0), RED) # porch
	for s: float in [-1.0, 1.0]:
		_box(b, 4.0 * s, 2.0, 11.6, Vector3(0.3, 4.0, 0.3), WHITE)
		_wall(b, 4.0 * s, 11.6, 0.25, 0.25, 4.0)
		b.bench(Vector2(9.0 * s, 11.0), D)
		b.plant(Vector2(13.5 * s, 12.0), 0.9)
	b._sign("@THƯ VIỆN TẠ QUANG BỬU", Vector2(0, 12.15), 4.75, 12.5, 1.3, D)
	_students(b, [Vector2(-6.2, 12.6), Vector2(-5.5, 12.1), Vector2(2.0, 12.9), Vector2(10.4, 12.3)])

# ---------------------------------------------------------------- lecture halls
static func halls(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(24, 9), 0.05, PAVE)
	for s: float in [-1.0, 1.0]:
		var x := 13.0 * s
		var col := Color("e6b24e") if s < 0.0 else Color("d9d5c8")
		_wall(b, x, -1.0, 9.6, 5.6, 21.0)
		_box(b, x, 10.4, -1.6, Vector3(18.6, 20.8, 9.4), col)
		for f in 6:
			var y := f * 3.45
			_box(b, x, y + 0.15, 3.9, Vector3(19.0, 0.3, 2.2), WHITE) # open galleries along the front
			if f > 0:
				_box(b, x, y + 0.75, 4.9, Vector3(19.0, 0.9, 0.18), WHITE)
			for i in 6:
				_box(b, x + (i - 2.5) * 3.0, y + 1.75, 3.15, Vector3(1.9, 2.3, 0.2), DARK, _lit(b))
				_box(b, x + (i - 2.5) * 3.0, y + 1.9, -6.35, Vector3(2.2, 1.7, 0.2), GLASS, _lit(b))
		for i in 7:
			_box(b, x + (i - 3) * 3.0, 10.4, 4.9, Vector3(0.35, 20.8, 0.35), WHITE)
		_box(b, x, 21.0, -0.9, Vector3(20, 0.6, 12.4), WHITE)
		b._sign("@GIẢNG ĐƯỜNG D%d" % (3 if s < 0.0 else 5), Vector2(x, 5.05), 4.2, 9.5, 1.1, D)
	for f in [1, 3, 5]: # bridges between the two
		_box(b, 0, f * 3.45 + 0.2, 0.0, Vector3(8.0, 0.4, 3.0), WHITE)
		_box(b, 0, f * 3.45 + 2.6, 0.0, Vector3(8.0, 0.25, 3.2), RED)
		for s: float in [-1.0, 1.0]:
			_box(b, 0, f * 3.45 + 0.9, 1.45 * s, Vector3(8.0, 1.0, 0.12), GLASS, 0.15)
	for i in 5:
		var p := Vector2(-20.0 + i * 1.0, 7.6)
		b.put("parked", p, 0.0, Vector3.ONE, Vector2.RIGHT, b._pick(CityBuilder.BIKE_PAINT))
	b.solid.add(Vector2(-18, 7.6), Vector2.RIGHT, Vector2(2.6, 0.75), 1.0)
	b.plant(Vector2(20.5, 7.2), 0.85)
	b.plant(Vector2(0, -5.5), 1.0, Color("d8432e"))
	_students(b, [Vector2(6, 7.0), Vector2(6.8, 7.4), Vector2(12, 7.7), Vector2(-9, 7.2), Vector2(-1.2, 3.4), Vector2(0.4, 4.2)])
