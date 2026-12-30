class_name LakeHotel
## A big hotel by West Lake: rooms with balconies on every side, a glazed lobby under a canopy,
## a drive with palms and flags. Its front is local +y.

const D := Vector2.DOWN
const HALF := Vector2(13, 10)
const FLOORS := 10
const RISE := 3.2
const LOBBY := 4.8
const LOOKS := {"HOA ĐÀO": ["f2dccf", "fbf4ec", "a8553f"], "NỘI BÀI": ["dfe6ea", "ffffff", "2c5b9b"]}   ## walls, trim, roof
const PLAIN := ["efe6d2", "ffffff", "3f6f7c"]

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func raise(b: CityBuilder, label: String) -> void:
	var look: Array = LOOKS.get(label, PLAIN)
	var wall := Color(look[0])
	var trim := Color(look[1])
	var roof := Color(look[2])
	b._flat(Vector2.ZERO, HALF, 0.03, Color("b9b2a4"))
	# the tower on its glass lobby
	var c := Vector2(0, -2.6)
	var w := 23.0
	var d := 13.0
	var tall := LOBBY + FLOORS * RISE
	b.solid.add(c, Vector2.RIGHT, Vector2(w, d) * 0.5, tall)
	_box(b, c.x, LOBBY * 0.5, c.y, Vector3(w - 0.6, LOBBY, d - 0.6), Color("4f6f7c"), 0.35)
	for i in 9:
		for s: float in [-1.0, 1.0]:
			_box(b, -w * 0.5 + 0.35 + i * (w - 0.7) / 8.0, LOBBY * 0.5, c.y + s * (d * 0.5 - 0.3), Vector3(0.6, LOBBY, 0.6), trim)
	_box(b, c.x, LOBBY + FLOORS * RISE * 0.5, c.y, Vector3(w, FLOORS * RISE, d), wall)
	for f in FLOORS + 1:
		_box(b, c.x, LOBBY + f * RISE, c.y, Vector3(w + 0.3, 0.28, d + 0.3), trim)
	# rooms: a door of glass and a balcony each, all round
	for side in 4:
		var out := D.rotated(side * PI * 0.5)
		var along := out.orthogonal()
		var wide := w if side % 2 == 0 else d
		var face := c + out * (d if side % 2 == 0 else w) * 0.5
		var n := int(wide / 3.6)
		for i in n:
			var p := face + along * (i - (n - 1) * 0.5) * (wide - 1.0) / n
			for f in FLOORS:
				var y := LOBBY + f * RISE
				b.landmark(p + out * 0.05, y + 1.5, Vector3(2.0, 2.3, 0.2), out, Color("5f8494"), 0.5 if b.rng.randf() < 0.35 else 0.0)
				b.landmark(p + out * 0.65, y + 0.1, Vector3(2.7, 0.2, 1.3), out, trim)
				b.landmark(p + out * 1.25, y + 0.65, Vector3(2.7, 0.9, 0.1), out, trim if f % 2 else trim.darkened(0.06))
	# the top: a set-back floor with a bar, and a hipped cap
	_box(b, c.x, tall + 1.6, c.y, Vector3(w - 5.0, 3.2, d - 4.0), Color("5f8494"), 0.45)
	for i in 4:
		_box(b, c.x, tall + 3.35 + i * 0.42, c.y, Vector3(w - 3.4 - i * 2.4, 0.44, d - 2.4 - i * 1.8), roof.lightened(0.04 * i))
	for s: float in [-1.0, 1.0]:
		_box(b, 0, tall + 1.15, c.y + s * (d * 0.5 + 0.35), Vector3(18.0, 2.1, 0.25), roof.darkened(0.25))
		b._sign("@" + label, Vector2(0, c.y + s * (d * 0.5 + 0.5)), tall + 1.15, 17.0, 1.9, D * s)
	# canopy and doors
	var front := c.y + d * 0.5
	_box(b, 0, 4.3, front + 2.4, Vector3(10.0, 0.5, 5.0), trim)
	_box(b, 0, 4.0, front + 2.4, Vector3(9.0, 0.1, 4.2), Color("ffe7b0"), 1.4)
	b._sign("@KHÁCH SẠN", Vector2(0, front + 4.95), 4.3, 6.0, 0.6, D)
	for x: float in [-4.6, 4.6]:
		_box(b, x, 2.1, front + 4.4, Vector3(0.5, 4.2, 0.5), roof)
		b.solid.add(Vector2(x, front + 4.4), Vector2.RIGHT, Vector2(0.3, 0.3), 4.2)
	_box(b, 0, 1.5, front - 0.15, Vector3(4.4, 3.0, 0.2), Color("ffe0a0"), 0.9)
	b._flat(Vector2(0, front + 3.0), Vector2(2.0, 3.0), 0.05, Color("a83a34"))
	# palms, hedges, flags and a car waiting
	for s: float in [-1.0, 1.0]:
		_box(b, 9.4 * s, 0.35, front + 1.4, Vector3(5.6, 0.7, 1.2), Color("4d7a38"))
		b.solid.add(Vector2(9.4 * s, front + 1.4), Vector2.RIGHT, Vector2(2.8, 0.6), 0.8)
		for x: float in [7.6, 11.6]:
			Gardens._grown(b, "areca", Vector2(x * s, front + 3.2), 1.05, 0.15)
	for i in 3:
		_box(b, 6.6 + i * 1.5, 3.5, front + 5.4, Vector3(0.1, 7.0, 0.1), Color("d8d8d4"))
		_box(b, 7.15 + i * 1.5, 6.3, front + 5.4, Vector3(1.0, 0.8, 0.06), [Color("da251d"), Color("f4f4ef"), roof][i], 0.2)
	b.flag_star(Vector2(7.15, front + 5.4), 6.3, 0.8, D, 0.1)
