class_name AirportTown
## What goes with an airport: a multi-storey car park and a cargo terminal across the road (both can
## be placed in the map editor), and the fuel tanks, fire station and radar on the field itself.
## The fronts are local +y. Nobody walks about here.

const D := Vector2.DOWN
const WHITE := Color("e6e8e4")
const GREY := Color("b4b8b6")
const DARK := Color("4e565c")
const BLUE := Color("2c5b9b")
const GLASS := Color("5f93ad")
const YELLOW := Color("e6c64a")
const LEVEL := 3.1

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func _wall(b: CityBuilder, x: float, z: float, hx: float, hz: float, tall: float) -> void:
	b.solid.add(Vector2(x, z), Vector2.RIGHT, Vector2(hx, hz), tall)

static func _car(b: CityBuilder, x: float, z: float, y: float, yaw: float) -> void:
	var kind: String = ["car", "suv", "mpv", "taxi", "car"][b.rng.randi() % 5]
	b._b[kind].add(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z)), Color(b._pick(["e8e6e0", "2f3338", "9aa0a4", "a3302a", "2f4a6b", "c9b48a"]), b.rng.randf()))

# ---------------------------------------------------------------- the car park
## Four open decks of cars with a ramp tower, and an open-air strip in front.
static func parking(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(18, 14), 0.03, Color("66686a"))
	var w := 27.0
	var deep := 17.0
	var c := Vector2(-4.0, -4.6)
	var floors := 4
	for f in floors + 1:
		var y := f * LEVEL
		if f > 0:
			_box(b, c.x, y, c.y, Vector3(w, 0.35, deep), GREY)
			for s: float in [-1.0, 1.0]: # parapets
				_box(b, c.x, y + 0.6, c.y + s * (deep * 0.5 - 0.1), Vector3(w, 0.9, 0.18), WHITE if f % 2 else Color("cfd8dc"))
				_box(b, c.x + s * (w * 0.5 - 0.1), y + 0.6, c.y, Vector3(0.18, 0.9, deep), WHITE if f % 2 else Color("cfd8dc"))
		for i in 9:
			for s: float in [-1.0, 1.0]:
				if b.rng.randf() < 0.72:
					_car(b, c.x - w * 0.5 + 2.0 + i * 2.85, c.y + s * (deep * 0.5 - 3.0), y + (0.18 if f > 0 else 0.03), 0.0 if s > 0.0 else PI)
		if f < floors:
			for x in 5:
				for z: float in [-1.0, 0.0, 1.0]:
					_box(b, c.x - w * 0.5 + 0.4 + x * (w - 0.8) / 4.0, y + LEVEL * 0.5, c.y + z * (deep * 0.5 - 0.4), Vector3(0.5, LEVEL, 0.5), GREY.darkened(0.08))
			_box(b, c.x, y + LEVEL - 0.3, c.y, Vector3(w - 3.0, 0.08, 0.25), Color("fff0c4"), 1.3)
	_wall(b, c.x, c.y, w * 0.5, deep * 0.5, floors * LEVEL + 1.0)
	# the ramps, wound up in a drum at the side
	var r := Vector2(13.7, -6.6)
	b.put("drum", r, 6.4, Vector3(7.6, 12.8, 7.6), D, Color(WHITE.r, WHITE.g, WHITE.b, 0))
	for f in 5:
		b.put("drum", r, 1.7 + f * LEVEL * 0.92, Vector3(7.75, 0.8, 7.75), D, Color(DARK.r, DARK.g, DARK.b, 0))
	b.put("drum", r, 13.0, Vector3(8.2, 0.5, 8.2), D, Color(BLUE.r, BLUE.g, BLUE.b, 0))
	_wall(b, r.x, r.y, 3.4, 3.4, 13.0)
	# the name, a big P, and the way in
	var front := c.y + deep * 0.5
	_box(b, c.x, 7.8, front + 0.2, Vector3(17.0, 1.9, 0.3), BLUE)
	b._sign("#BÃI ĐỖ XE SÂN BAY", Vector2(c.x, front + 0.38), 7.8, 16.0, 1.6, D)
	_box(b, 13.7, 5.0, 4.4, Vector3(0.3, 10.0, 0.3), DARK)
	_box(b, 13.7, 9.2, 4.4, Vector3(2.4, 2.4, 0.3), BLUE, 0.3)
	b._sign("#P", Vector2(13.7, 4.58), 9.2, 2.1, 2.1, D)
	_wall(b, 13.7, 4.4, 0.2, 0.2, 8.0)
	for i in 9: # the strip in front
		var x := -16.0 + i * 2.9
		b._flat(Vector2(x - 1.45, 7.4), Vector2(0.06, 2.4), 0.05, Color("d8d6cc"))
		if absf(x) > 3.6 and b.rng.randf() < 0.8:
			_car(b, x, 7.4, 0.03, 0.0)
			_wall(b, x, 7.4, 1.0, 2.2, 1.4)
	for s: float in [-1.0, 1.0]: # the booth between two arms
		_box(b, s * 1.6, 1.0, 12.2, Vector3(0.2, 1.1, 0.2), YELLOW)
	_box(b, 5.2, 1.3, 12.2, Vector3(1.6, 2.6, 1.6), WHITE)
	_box(b, 5.2, 1.7, 12.2, Vector3(1.7, 0.9, 1.7), GLASS, 0.5)
	_box(b, 5.2, 2.7, 12.2, Vector3(2.1, 0.2, 2.1), BLUE)
	_wall(b, 5.2, 12.2, 0.8, 0.8, 2.6)
	for x: float in [-16.0, -11.5, 10.5, 16.0]:
		Gardens._grown(b, "areca", Vector2(x, 12.6), 1.0, 0.15)

# ---------------------------------------------------------------- freight
## A long shed with loading doors, containers in stacks, and lorries backed up to it.
static func cargo(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(26, 14), 0.03, Color("77787a"))
	var w := 38.0
	var c := Vector2(-6.0, -7.0)
	var deep := 12.0
	var tall := 8.0
	var front := c.y + deep * 0.5
	_box(b, c.x, tall * 0.5, c.y, Vector3(w, tall, deep), Color("cdd3d6"))
	_box(b, c.x, 0.6, c.y, Vector3(w + 0.1, 1.2, deep + 0.1), DARK)
	_box(b, c.x, tall - 0.7, c.y, Vector3(w + 0.2, 1.4, deep + 0.2), BLUE)
	_wall(b, c.x, c.y, w * 0.5, deep * 0.5, tall)
	for i in 4: # shallow roofs, one behind another
		b._b.gable.add(Transform3D(CityBuilder.facing(D).scaled_local(Vector3(w / 4.0, 1.5, deep + 0.6)), Vector3(c.x - w * 0.5 + (i + 0.5) * w / 4.0, tall, c.y)), Color(0.72, 0.76, 0.79, 0))
	b._sign("#KHO HÀNG HÓA NỘI BÀI", Vector2(c.x, front + 0.2), tall - 0.7, 22.0, 1.25, D)
	for i in 8: # doors, one in three open and lit
		var x := c.x - w * 0.5 + 3.0 + i * (w - 6.0) / 7.0
		var lit := i % 3 == 1
		_box(b, x, 2.3, front + 0.06, Vector3(3.2, 3.6, 0.15), Color("ffdf9c") if lit else Color("8d979d"), 0.8 if lit else 0.0)
		if not lit:
			for j in 4:
				_box(b, x, 1.0 + j * 0.85, front + 0.15, Vector3(3.2, 0.07, 0.06), Color("727c82"))
		_box(b, x, 4.35, front + 0.7, Vector3(3.6, 0.15, 1.4), BLUE.lightened(0.15))
		for s: float in [-1.75, 1.75]:
			_box(b, x + s, 0.7, front + 0.25, Vector3(0.25, 1.4, 0.4), YELLOW)
	for i in [0, 2, 5]: # lorries at the doors
		var x: float = c.x - w * 0.5 + 3.0 + i * (w - 6.0) / 7.0
		var paint: Color = [Color("c8402f"), Color("e8e6e0"), Color("2f7a55")][i % 3]
		_box(b, x, 2.1, front + 3.6, Vector3(2.3, 2.6, 5.2), Color("e9e7df") if i else Color("d9a23a"))
		_box(b, x, 1.55, front + 7.2, Vector3(2.2, 2.0, 1.8), paint)
		_box(b, x, 2.0, front + 8.13, Vector3(1.9, 0.8, 0.08), Color("2b3a44"))
		_box(b, x, 0.65, front + 4.8, Vector3(1.5, 0.4, 6.6), Color("2b2d31"))
		for z: float in [1.8, 3.0, 7.0]:
			for s: float in [-1.0, 1.0]:
				_box(b, x + s, 0.45, front + z, Vector3(0.3, 0.9, 0.9), Color("1f2124"))
		_wall(b, x, front + 4.6, 1.15, 3.6, 3.4)
	var stack := [["c0452f", "2c6a94", "3f7f55"], ["d59a35", "8a4a35"], ["2c6a94", "d8d6cf"]]
	for i in 3: # containers
		var z := -11.2 + i * 2.9
		for f in stack[i].size():
			var col := Color(stack[i][f])
			_box(b, 19.5, 1.3 + f * 2.55, z, Vector3(6.2, 2.5, 2.4), col)
			for j in 9:
				_box(b, 16.8 + j * 0.68, 1.3 + f * 2.55, z + 1.22, Vector3(0.12, 2.2, 0.06), col.darkened(0.16))
		_wall(b, 19.5, z, 3.1, 1.2, 7.0)
	for i in 4: # and air pallets under nets
		_box(b, 16.6 + i * 2.2, 0.75, -1.4, Vector3(1.7, 1.3, 1.7), [Color("b8955a"), Color("cfc9ba"), Color("a98a58"), Color("8fa3ae")][i])
		_wall(b, 16.6 + i * 2.2, -1.4, 0.85, 0.85, 1.4)
	for s: float in [-1.0, 1.0]: # a low fence, open in the middle
		Civic._railing(b, Vector2(7.0 * s, 13.6), Vector2(25.6 * s, 13.6), WHITE)
	_box(b, 9.4, 1.3, 11.4, Vector3(2.4, 2.6, 2.0), WHITE)
	_box(b, 9.4, 1.7, 11.4, Vector3(2.5, 0.9, 2.1), GLASS, 0.5)
	_box(b, 9.4, 2.7, 11.4, Vector3(2.9, 0.2, 2.5), BLUE)
	_wall(b, 9.4, 11.4, 1.2, 1.0, 2.6)

# ---------------------------------------------------------------- on the field
## Tanks, fire engines and the radar at the west end; laid out like the rest of Airport.
static func apron(b: CityBuilder) -> void:
	var s := Airport.SOUTH
	for i in 3:
		var p := Airport.at(Vector2(525, -583 + i * 12.5))
		b.put("drum", p, 3.0, Vector3(9.0, 6.0, 9.0), s, Color(0.9, 0.91, 0.89, 0))
		b.put("cone", p, 6.4, Vector3(9.0, 0.9, 9.0), s, Color(0.78, 0.8, 0.79, 0))
		b.put("drum", p, 4.6, Vector3(9.1, 0.6, 9.1), s, Color(0.17, 0.36, 0.61, 0))
		b.solid.add(p, Airport.EAST, Vector2(4.2, 4.2), 6.0)
	var c := Vector2(528, -536) # the fire station: three red doors and a hose tower
	b.landmark(Airport.at(c), 2.6, Vector3(16, 5.2, 9), s, WHITE)
	b.landmark(Airport.at(c), 5.4, Vector3(16.6, 0.5, 9.6), s, Color("b03a2c"))
	b.landmark(Airport.at(c + Vector2(-6.2, -2.4)), 5.0, Vector3(3.0, 10, 3.0), s, WHITE.darkened(0.05))
	b.landmark(Airport.at(c + Vector2(-6.2, -2.4)), 10.2, Vector3(3.5, 0.5, 3.5), s, Color("b03a2c"))
	for i in 3:
		b.landmark(Airport.at(c + Vector2(-3.0 + i * 4.4, 4.55)), 1.9, Vector3(3.5, 3.6, 0.15), s, Color("c23a2a"))
	b._sign("!CỨU HỎA", Airport.at(c + Vector2(1.4, 4.65)), 4.4, 6.0, 0.9, s)
	b.solid.add(Airport.at(c), Airport.EAST, Vector2(8, 4.5), 5.2)
	for i in 2:
		var p := Airport.at(c + Vector2(-0.8 + i * 5.0, 9.4))
		b.landmark(p, 1.5, Vector3(2.4, 2.0, 6.6), s, Color("cf3527"))
		b.landmark(p, 0.5, Vector3(2.2, 0.8, 6.0), s, Color("25272b"))
		b.landmark(p + s * 3.0, 2.0, Vector3(2.2, 0.8, 0.8), s, Color("2b3a44"))
		b.landmark(p, 2.75, Vector3(0.7, 0.3, 4.6), s, Color("d8d8d4"))
	var r := Airport.at(Vector2(526, -508)) # the radar on its lattice
	for x: float in [-1.4, 1.4]:
		for z: float in [-1.4, 1.4]:
			b.landmark(r + Vector2(x, z), 4.5, Vector3(0.25, 9, 0.25), s, Color("c9402f"))
	for i in 3:
		b.landmark(r, 2.0 + i * 3.0, Vector3(3.1, 0.18, 3.1), s, Color("e9e7df"))
	b.landmark(r, 9.2, Vector3(4.2, 0.4, 4.2), s, GREY)
	b.landmark(r, 10.8, Vector3(5.6, 2.2, 0.4), s.rotated(0.5), Color("d8432e"), 0.2)
	b.solid.add(r, Airport.EAST, Vector2(1.6, 1.6), 9.0)
