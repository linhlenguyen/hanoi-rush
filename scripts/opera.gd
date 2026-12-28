class_name Opera
## Nhà hát Lớn: the steps, a loggia of columns over arched doors, two corner pavilions under
## slate domes, and the grey roofs climbing to the stage house behind.
## Built facing local -y, so x and z are turned round here and the front is +z.

const WALL := Color("ecc976")
const TRIM := Color("fbf2d8")
const SLATE := Color("68767f")
const GLASS := Color("5a4a3a")
const F := Vector2.UP
const BASE := 1.8                  ## the plinth, as high as the steps

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(-x, -z), y, size, F, col, glow)

static func _drum(b: CityBuilder, kind: String, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	Landmarks._round(b, kind, Vector2(-x, -z), y, size, col, glow)

## A slate roof with sloping sides, in courses, and a cornice under it.
static func _mansard(b: CityBuilder, x: float, y: float, z: float, w: float, d: float, tall: float, cut: float) -> void:
	_box(b, x, y + 0.15, z, Vector3(w + 0.7, 0.3, d + 0.7), TRIM)
	var n := 6
	for i in n:
		var t := float(i) / n
		var pull := cut * (1.0 - cos(t * PI * 0.5)) * 2.0 + t * cut * 0.4
		_box(b, x, y + 0.3 + (i + 0.5) * tall / n, z, Vector3(w - pull, tall / n + 0.02, d - pull), SLATE.lightened(0.035 * i))
	_box(b, x, y + 0.36 + tall, z, Vector3(w - cut * 2.3, 0.14, d - cut * 2.3), TRIM.darkened(0.12))

## A window with its frame; `arch` puts a round head on it.
static func _window(b: CityBuilder, x: float, y: float, z: float, w: float, h: float, out: Vector2, arch := false, glow := 0.0) -> void:
	var at := Vector2(-x, -z)
	b.landmark(at + out * 0.06, y, Vector3(w + 0.5, h + 0.4, 0.2), out, TRIM)
	b.landmark(at + out * 0.14, y, Vector3(w, h, 0.2), out, GLASS, glow)
	if arch:
		for i in 3:
			var a := (i + 0.5) / 3.0
			b.landmark(at + out * 0.05, y + h * 0.5 + 0.15 + a * w * 0.5, Vector3((w + 0.5) * sqrt(1.0 - a * a * 0.8), w / 6.0 + 0.04, 0.2), out, TRIM)
			b.landmark(at + out * 0.14, y + h * 0.5 + a * w * 0.42, Vector3(w * sqrt(1.0 - a * a * 0.8), w / 6.0 + 0.04, 0.2), out, GLASS, glow)
	else:
		b.landmark(at + out * 0.2, y + h * 0.5 + 0.35, Vector3(w + 0.9, 0.22, 0.5), out, TRIM)

static func raise(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(17, 16), 0.03, Color("c9c1b0"))
	b.solid.add(Vector2.ZERO, Vector2.RIGHT, Vector2(14, 11), 14.0)
	_box(b, 0, BASE * 0.5, -0.3, Vector3(28, BASE, 21.4), Color("b9b1a0"))
	for i in 8:
		var top := (i + 1) * BASE / 8.0
		_box(b, 0, top * 0.5, 14.3 - i * 0.42, Vector3(15.6 - i * 0.2, top, 0.5), Color("d9d2c2").darkened(0.05 * (i % 2)))
	_box(b, 0, BASE * 0.5, 10.4, Vector3(15.4, BASE, 1.6), Color("d9d2c2"))
	b.solid.add(Vector2(0, -12.6), Vector2.RIGHT, Vector2(7.8, 1.9), 1.0)
	# clipped gardens and lamps either side of the steps, up the slope of the dyke
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var x := (9.2 + i * 1.6) * s
			_box(b, x, 0.3 + _up(x, 14.7), 14.7, Vector3(1.7, 0.6, 0.4), Color("4d7a38"))
			_drum(b, "dome", x, 0.4 + _up(x, 13.0), 13.0, Vector3(0.9, 0.9, 0.9), Color("e58fb0") if i % 2 else Color("e8b83a"))
		b.solid.add(Vector2(11.6 * s, -14.7), Vector2.RIGHT, Vector2(3.4, 0.3), 0.7)
		var up := _up(8.6 * s, 14.2)
		_box(b, 8.6 * s, up + 1.7, 14.2, Vector3(0.14, 3.4, 0.14), Color("3a4044"))
		_drum(b, "dome", 8.6 * s, up + 3.5, 14.2, Vector3(0.6, 0.6, 0.6), Color("fff0c4"), 1.5)
	var was := CityBuilder.Batch.level
	CityBuilder.Batch.level = was + BASE - 0.9
	_hall(b)
	for s: float in [-1.0, 1.0]:
		_pavilion(b, 10.7 * s)
	_front(b)
	CityBuilder.Batch.level = was

## How far the ground at a spot lies above the middle of the building.
static func _up(x: float, z: float) -> float:
	var p := CityBuilder.Batch.frame * Vector3(-x, 0, -z)
	return maxf(0.0, Terrain.h(Vector2(p.x, p.z)) - CityBuilder.Batch.level)

## The auditorium, its side walls, and the stage house at the back.
static func _hall(b: CityBuilder) -> void:
	_box(b, 0, 5.4, -3.4, Vector3(25, 9.0, 14.8), WALL)
	for y: float in [5.3, 9.6]:
		_box(b, 0, y, -3.4, Vector3(25.5, 0.35, 15.3), TRIM)
	for s: float in [-1.0, 1.0]:
		var out := Vector2(-s, 0)
		for i in 5:
			var z := -9.2 + i * 2.75
			_window(b, 12.5 * s, 3.0, z, 1.2, 2.5, out, true, 0.35 if i % 2 else 0.0)
			_window(b, 12.5 * s, 7.4, z, 1.2, 2.4, out, false, 0.35 if i % 3 == 0 else 0.0)
			_box(b, 12.6 * s, 5.0, z + 1.38, Vector3(0.3, 8.4, 0.45), TRIM)
	for i in 6:
		_window(b, -10.0 + i * 4.0, 3.0, -10.8, 1.2, 2.5, Vector2.DOWN, true)
		_window(b, -10.0 + i * 4.0, 7.4, -10.8, 1.2, 2.4, Vector2.DOWN, false, 0.3 if i % 2 else 0.0)
	_mansard(b, 0, 9.8, -2.4, 24, 12.4, 2.6, 1.6)
	_box(b, 0, 13.4, -6.0, Vector3(14.4, 3.0, 8.4), WALL.darkened(0.04))
	for i in 5:
		for z: float in [-1.8, -10.2]:
			_window(b, -5.2 + i * 2.6, 13.4, z, 1.0, 1.2, Vector2.UP if z > -5.0 else Vector2.DOWN)
	_mansard(b, 0, 14.9, -6.0, 14.4, 8.4, 2.6, 1.5)
	_box(b, 0, 18.2, -6.0, Vector3(5.6, 0.4, 0.2), TRIM)
	for x: float in [-3.6, 3.6]:
		_box(b, x, 18.4, -6.0, Vector3(0.2, 1.4, 0.2), TRIM)

## The corner towers: a tall framed window on each floor, a parapet, and a swelling slate dome.
static func _pavilion(b: CityBuilder, x: float) -> void:
	var s := signf(x)
	_box(b, x, 6.2, 6.4, Vector3(6.0, 10.6, 7.4), WALL)
	for y: float in [1.3, 5.6, 10.6]:
		_box(b, x, y, 6.4, Vector3(6.4, 0.4, 7.8), TRIM)
	for k: float in [-1.0, 1.0]: # rusticated corners
		for i in 9:
			_box(b, x + 2.85 * k, 1.9 + i * 1.0, 10.02, Vector3(0.75 if i % 2 else 0.5, 0.5, 0.3), TRIM)
	_window(b, x, 3.2, 10.1, 1.7, 2.5, F, true, 0.5)
	_window(b, x, 7.9, 10.1, 1.7, 3.0, F, true, 0.6)
	_box(b, x, 6.1, 10.7, Vector3(3.0, 0.2, 1.1), TRIM) # its balcony
	for i in 6:
		_box(b, x - 1.3 + i * 0.52, 6.55, 11.15, Vector3(0.12, 0.7, 0.12), TRIM)
	_box(b, x, 6.95, 11.15, Vector3(3.0, 0.14, 0.2), TRIM)
	for i in 2:
		_window(b, x + 3.0 * s, 3.2, 4.8 + i * 3.0, 1.1, 2.3, Vector2(-s, 0))
		_window(b, x + 3.0 * s, 7.9, 4.8 + i * 3.0, 1.1, 2.8, Vector2(-s, 0), true, 0.4 if i else 0.0)
	_box(b, x, 11.3, 6.4, Vector3(5.4, 1.2, 6.8), WALL.lightened(0.08))
	_mansard(b, x, 11.8, 6.4, 5.4, 6.4, 3.6, 1.7)
	_drum(b, "drum", x, 12.9, 9.5, Vector3(1.5, 1.7, 0.7), TRIM) # the round window in the roof
	_drum(b, "drum", x, 12.9, 9.72, Vector3(0.9, 1.0, 0.5), GLASS, 0.5)
	_box(b, x, 16.4, 6.4, Vector3(1.2, 0.8, 1.2), TRIM)
	_drum(b, "cone", x, 17.5, 6.4, Vector3(0.9, 1.6, 0.9), SLATE.darkened(0.1))
	_box(b, x, 18.8, 6.4, Vector3(0.1, 1.4, 0.1), Color("d8b24a"))

## Steps, five arched doors, the loggia with its paired columns, and the name over it.
static func _front(b: CityBuilder) -> void:
	_box(b, 0, 5.6, 5.4, Vector3(15.6, 9.6, 6.0), WALL)
	_box(b, 0, 3.1, 9.0, Vector3(15.4, 4.6, 1.8), WALL.lightened(0.05))
	for i in 5:
		_window(b, (i - 2) * 2.9, 2.7, 9.9, 1.7, 2.9, F, true, 0.7)
		_window(b, (i - 2) * 2.9, 7.7, 8.4, 1.6, 3.2, F, true, 0.8)
	_box(b, 0, 5.55, 9.0, Vector3(15.8, 0.4, 2.4), TRIM) # the floor of the loggia
	for i in 27:
		_box(b, -7.3 + i * 0.56, 6.05, 9.95, Vector3(0.16, 0.6, 0.16), TRIM)
	_box(b, 0, 6.42, 9.95, Vector3(15.2, 0.16, 0.32), TRIM)
	for i in 6:
		for k: float in [-0.32, 0.32]:
			var x := (i - 2.5) * 2.9 + k
			_drum(b, "drum", x, 7.85, 9.55, Vector3(0.44, 4.2, 0.44), TRIM)
		_box(b, (i - 2.5) * 2.9, 5.95, 9.55, Vector3(1.3, 0.5, 0.7), TRIM)
		_box(b, (i - 2.5) * 2.9, 10.0, 9.55, Vector3(1.4, 0.35, 0.8), TRIM)
	_box(b, 0, 10.7, 8.6, Vector3(16.0, 1.2, 2.8), WALL.lightened(0.08)) # frieze
	_box(b, 0, 11.4, 8.6, Vector3(16.6, 0.3, 3.4), TRIM)
	_box(b, 0, 10.7, 10.02, Vector3(8.4, 0.95, 0.1), Color("7a2b22"))
	b._sign("@NHÀ HÁT LỚN", Vector2(0, -10.15), 10.7, 7.8, 0.9, F)
	for i in 7: # parapet with urns
		var x := -7.4 + i * 14.8 / 6.0
		_box(b, x, 12.0, 9.8, Vector3(0.5, 1.0, 0.5), TRIM)
		if i != 3:
			_drum(b, "dome", x, 12.6, 9.8, Vector3(0.6, 0.7, 0.6), TRIM)
	_box(b, 0, 11.85, 9.8, Vector3(14.8, 0.5, 0.25), TRIM)
	_mansard(b, 0, 11.4, 5.6, 15.0, 6.4, 3.0, 1.4)
	for x: float in [-4.6, 0.0, 4.6]: # dormers
		_box(b, x, 12.9, 8.3, Vector3(1.5, 1.7, 1.0), TRIM)
		_box(b, x, 12.8, 8.85, Vector3(0.9, 1.1, 0.1), GLASS, 0.5)
		_box(b, x, 13.85, 8.3, Vector3(1.9, 0.25, 1.3), SLATE)
	_box(b, 0, 17.0, 5.6, Vector3(0.14, 4.4, 0.14), Color("d8d8d4"))
	_box(b, 1.3, 18.3, 5.6, Vector3(2.4, 1.6, 0.1), Color("da251d"), 0.3)
	_box(b, 1.3, 18.3, 5.6, Vector3(0.6, 0.6, 0.16), Color("ffdf2b"), 0.4)
