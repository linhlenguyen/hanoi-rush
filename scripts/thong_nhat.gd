class_name ThongNhat
## Thống Nhất park round Bảy Mẫu lake: gates to the streets on all four sides, a walk round
## the edge, a big wheel, a merry-go-round, flower beds, and an isle with a pavilion. The
## lake is one of CityData.LAKES with its own path, joggers and stalls.

const D := Vector2.DOWN
const HALF := Vector2(63, 42)
const WALK := Vector2(58.5, 37.0)  ## where the walk round the edge runs
const ISLE := Vector2(15, -3)

static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func raise(b: CityBuilder) -> void:
	var at: Vector2 = b.solid.frame.origin
	var lake: Array = []
	for l in CityData.LAKES:
		if CityData.in_lake(l, at):
			lake = l
	var wet := func(p: Vector2, grow: float) -> bool: return not lake.is_empty() and CityData.in_lake(lake, b.solid.frame * p, grow)
	# the walks: round the edge, and in from every gate to the path by the water
	var lines := []
	for s: float in [-1.0, 1.0]:
		lines.append([Vector2(-WALK.x, WALK.y * s), Vector2(WALK.x, WALK.y * s)])
		lines.append([Vector2(WALK.x * s, -WALK.y), Vector2(WALK.x * s, WALK.y)])
		for way: Vector2 in [Vector2(0, s), Vector2(s, 0)]:
			var from: Vector2 = way * (Vector2(HALF.x + 0.5, HALF.y + 2.0) if way.y >= 0.0 else Vector2(HALF.x, HALF.y + 3.5))
			var to := from
			while not wet.call(to, 2.4) and to.length() > 8.0:
				to -= way
			lines.append([from, to])
		for t: float in [-1.0, 1.0]: # across the four corners
			lines.append([Vector2(41.0 * s, WALK.y * t), Vector2(41.0 * s, 25.0 * t)])
	for l in lines:
		Gardens._path(b, l[0], l[1], 2.6)
	var clear := [] # rounds without trees
	for q in [[Vector2(0, -HALF.y - 1.5), 0.0, "CÔNG VIÊN THỐNG NHẤT"], [Vector2(0, HALF.y - 0.5), 0.0, "CÔNG VIÊN THỐNG NHẤT"], [Vector2(HALF.x - 1.0, 0), PI / 2, ""], [Vector2(-HALF.x + 1.0, 0), PI / 2, ""]]:
		_gate(b, q[0], q[1], q[2])
		clear.append([q[0], 7.0])
	_wheel(b, Vector2(-50, 25))
	_carousel(b, Vector2(-50.5, -25.5))
	_beds(b, Vector2(50, -26))
	_playground(b, Vector2(50, 26))
	for c in [Vector2(-50, 25), Vector2(-50, -25.5), Vector2(50, -26), Vector2(50, 26)]:
		clear.append([c, 8.6])
	if not lake.is_empty() and wet.call(ISLE, 0.0):
		_isle(b, ISLE, wet)
		Landmarks._boats(b, Vector2(-20, 4), 7.0, 5)
	for l in lines: # benches and lamps beside the walks
		var d: Vector2 = (l[1] - l[0]).normalized()
		var long: float = l[0].distance_to(l[1])
		for i in int(long / 9.0):
			var side := d.orthogonal() * (2.0 if i % 2 else -2.0)
			var p: Vector2 = l[0] + d * (i + 0.5) * long / int(long / 9.0)
			if clear.any(func(q): return q[0].distance_to(p) < q[1]) or wet.call(p, 5.0) or lines.any(func(o): return o != l and Geometry2D.get_closest_point_to_segment(p, o[0], o[1]).distance_to(p) < 3.4):
				continue
			if i % 3 == 2:
				BaDinh._lamp(b, p.x + side.x, p.y + side.y)
			else:
				b.bench(p + side, -side.normalized())
			clear.append([p + side, 1.7])
	# old trees along the edge, all sorts on the lawns
	var stood: Array = []
	var fits := func(p: Vector2, gap: float) -> bool:
		return not (wet.call(p, 4.6) or clear.any(func(q): return q[0].distance_to(p) < q[1] + 0.4) or stood.any(func(q): return q.distance_to(p) < gap)
			or lines.any(func(q): return Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) < 2.0))
	for s: float in [-1.0, 1.0]:
		for i in 18:
			var p := Vector2(lerpf(-HALF.x + 1.5, HALF.x - 1.5, i / 17.0), (HALF.y - 1.4) * s)
			if fits.call(p, 5.5):
				stood.append(p)
				Gardens._grown(b, "sau", p, b.rng.randf_range(0.8, 1.05), 0.4)
		for i in 10:
			var p := Vector2((HALF.x - 1.4) * s, lerpf(-HALF.y + 7.0, HALF.y - 7.0, i / 9.0))
			if fits.call(p, 5.5):
				stood.append(p)
				Gardens._grown(b, "sau", p, b.rng.randf_range(0.8, 1.05), 0.4)
	for i in 700:
		var p := Vector2(b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1)) * (HALF - Vector2(2.5, 2.5))
		if not fits.call(p, 4.4):
			continue
		stood.append(p)
		var kind := b.rng.randf()
		if kind < 0.12:
			Gardens._grown(b, "areca", p)
		elif kind < 0.18:
			Gardens._grown(b, "bamboo", p, 0.8, 0.6)
		elif kind < 0.24:
			Gardens._grown(b, "banyan", p, 0.85, 1.0)
		else:
			b.plant(p, b.rng.randf_range(0.8, 1.4), b._pick(CityBuilder.LEAF if kind < 0.75 else CityBuilder.BLOOM))

## Two pairs of posts under a curved beam with the name on both sides; plain posts at the side gates.
static func _gate(b: CityBuilder, at: Vector2, turn: float, title: String) -> void:
	var x := Vector2.RIGHT.rotated(turn)
	var out := D.rotated(turn)
	for s: float in [-1.0, 1.0]:
		for q in [[4.0, 4.6], [7.4, 3.2]]:
			var p := at + x * float(q[0]) * s
			b.landmark(p, q[1] * 0.5, Vector3(1.0, q[1], 1.0), out, Gardens.LIME)
			b.landmark(p, q[1] + 0.15, Vector3(1.4, 0.3, 1.4), out, Gardens.ROOF)
			b.solid.add(p, x, Vector2(0.55, 0.55), q[1])
		b.landmark(at + x * 5.7 * s, 1.2, Vector3(2.4, 2.0, 0.12), out, Color("3f6b52"))
		b.solid.add(at + x * 5.7 * s, x, Vector2(1.2, 0.15), 2.2)
	if title == "":
		return
	for i in 9:
		var u := (i - 4) / 4.0
		b.landmark(at + x * u * 4.4, 5.3 + 0.9 * (1.0 - u * u), Vector3(1.15, 1.3, 0.5), out, Gardens.RED)
	for s: float in [-1.0, 1.0]:
		b._sign("@" + title, at + out * 0.31 * s, 5.75, 8.2, 1.0, out * s)

static func _wheel(b: CityBuilder, w: Vector2) -> void:
	b._flat(w, Vector2(7.5, 5.0), 0.056, Gardens.PAVE)
	b.solid.add(w, Vector2.RIGHT, Vector2(3, 1.5), 8.0)
	for i in 16:
		var a := TAU * i / 16.0
		var q := Vector3(w.x + cos(a) * 9.0, 11.5 + sin(a) * 9.0, w.y)
		b._b.far.add(Transform3D(Basis(Vector3.BACK, a + PI / 2).scaled_local(Vector3(3.7, 0.35, 0.35)), q), Color(0.9, 0.9, 0.92, 0.2))
		if i % 2 == 0:
			b._b.far.add(Transform3D(Basis(Vector3.BACK, a).scaled_local(Vector3(18.0, 0.18, 0.18)), Vector3(w.x, 11.5, w.y)), Color(0.8, 0.8, 0.84, 0.0))
		Landmarks._round(b, "dome", Vector2(q.x, q.z), q.y - 1.0, Vector3(1.7, 1.7, 1.7), Color.from_hsv(i / 16.0, 0.65, 0.95), 0.5)
	for s: float in [-1.0, 1.0]:
		b._b.far.add(Transform3D(Basis(Vector3.BACK, s * 0.3).scaled_local(Vector3(0.6, 12.0, 0.6)), Vector3(w.x + s * 1.8, 5.7, w.y + 1.0)), Color(0.85, 0.3, 0.3, 0.0))
	_box(b, w.x + 5.6, 1.2, w.y + 3.0, Vector3(1.8, 2.4, 1.8), Color("e8b83a"))
	_box(b, w.x + 5.6, 2.55, w.y + 3.0, Vector3(2.4, 0.3, 2.4), Color("c0392b"))
	b.solid.add(w + Vector2(5.6, 3.0), Vector2.RIGHT, Vector2(0.9, 0.9), 2.4)

static func _carousel(b: CityBuilder, c: Vector2) -> void:
	Landmarks._round(b, "drum", c, 0.2, Vector3(9.0, 0.4, 9.0), Color("d9c9a0"))
	Landmarks._round(b, "drum", c, 2.2, Vector3(1.6, 3.8, 1.6), Color("e8b83a"), 0.3)
	Landmarks._round(b, "drum", c, 4.1, Vector3(9.4, 0.5, 9.4), Color("c0392b"), 0.4)
	Landmarks._round(b, "cone", c, 5.4, Vector3(9.8, 2.2, 9.8), Color("f0e6cc"))
	b.solid.add(c, Vector2.RIGHT, Vector2(4.2, 4.2), 5.0)
	b.solid.add(c, Vector2.from_angle(PI / 4), Vector2(4.2, 4.2), 5.0)
	for i in 8: # horses on their poles
		var a := TAU * i / 8.0
		var p := c + Vector2.from_angle(a) * 3.4
		var f := Vector2.from_angle(a + PI / 2)
		var up := 1.2 + 0.35 * (i % 3)
		b.landmark(p, 2.2, Vector3(0.08, 3.6, 0.08), f, Color("f3d77a"))
		b.landmark(p, up, Vector3(0.45, 0.6, 1.5), f, Color.from_hsv(i / 8.0, 0.5, 0.95))
		b.landmark(p + f * 0.75, up + 0.55, Vector3(0.3, 0.8, 0.35), f, Color("f7f4ea"))

static func _beds(b: CityBuilder, c: Vector2) -> void:
	Landmarks._round(b, "drum", c, -0.44, Vector3(8.0, 1.0, 8.0), Gardens.PAVE)
	BaDinh.pavilion(b, c)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			Gardens._bed(b, c + Vector2(5.2 * s, 5.6 * t), Vector2(4.4, 1.7))

static func _playground(b: CityBuilder, c: Vector2) -> void:
	b._flat(c, Vector2(7.0, 5.6), 0.056, Color("d9b27a"))
	var steel := Color("4f8fc0")
	for x: float in [-5.6, -1.8]: # swings
		for s: float in [-1.0, 1.0]:
			b._b.far.add(Transform3D(Basis(Vector3.RIGHT, 0.28 * s).scaled_local(Vector3(0.14, 2.9, 0.14)), Vector3(c.x + x, 1.35, c.y - 2.6 + 0.4 * s)), steel)
	_box(b, c.x - 3.7, 2.7, c.y - 2.6, Vector3(4.0, 0.14, 0.14), steel)
	for x: float in [-4.6, -2.8]:
		for s: float in [-0.28, 0.28]:
			_box(b, c.x + x + s, 1.65, c.y - 2.6, Vector3(0.04, 2.1, 0.04), Color("d0d0d0"))
		_box(b, c.x + x, 0.6, c.y - 2.6, Vector3(0.7, 0.08, 0.3), Color("e8b83a"))
	b.solid.add(c + Vector2(-3.7, -2.6), Vector2.RIGHT, Vector2(2.1, 0.5), 2.6)
	# a slide from a little tower
	_box(b, c.x + 3.0, 1.0, c.y - 1.0, Vector3(1.7, 0.2, 1.7), Color("c0392b"))
	for s: float in [-0.75, 0.75]:
		for t: float in [-0.75, 0.75]:
			_box(b, c.x + 3.0 + s, 1.5, c.y - 1.0 + t, Vector3(0.14, 3.0, 0.14), steel)
	Landmarks._round(b, "cone", c + Vector2(3.0, -1.0), 3.5, Vector3(2.8, 1.1, 2.8), Color("e8b83a"))
	b._b.far.add(Transform3D(Basis(Vector3.RIGHT, 0.45).scaled_local(Vector3(0.9, 0.12, 3.2)), Vector3(c.x + 3.0, 0.75, c.y + 1.2)), Color("5fae4c"))
	b.solid.add(c + Vector2(3.0, 0.2), Vector2.RIGHT, Vector2(0.9, 2.4), 2.0)
	for s: float in [-1.0, 1.0]:
		b.bench(c + Vector2(3.4 * s, 4.4), Vector2.UP)

## An isle with a two-tiered pavilion and a humped white bridge to the southern shore.
static func _isle(b: CityBuilder, c: Vector2, wet: Callable) -> void:
	Landmarks._round(b, "drum", c, 0.05, Vector3(15, 0.7, 13), Color("6b8a45"))
	Landmarks._round(b, "drum", c, 0.6, Vector3(6.4, 0.5, 6.4), Gardens.PAVE)
	for i in 8:
		var p := c + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * 2.5
		_box(b, p.x, 2.2, p.y, Vector3(0.28, 3.0, 0.28), Color("a83a2a"))
	Landmarks._round(b, "cone", c, 4.3, Vector3(7.6, 1.7, 7.6), Gardens.ROOF)
	Landmarks._round(b, "drum", c, 5.2, Vector3(2.6, 1.0, 2.6), Color("a83a2a"))
	Landmarks._round(b, "cone", c, 6.3, Vector3(4.4, 1.5, 4.4), Gardens.ROOF)
	for q in [Vector2(-5.4, 1.0), Vector2(5.2, -1.6), Vector2(-3.6, -4.0), Vector2(4.2, 3.4)]:
		b._b.willow.add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * 0.75), Vector3(c.x + q.x, 0.4, c.y + q.y)), Color.WHITE)
	var from := c.y + 6.0
	var to := from
	while wet.call(Vector2(c.x, to), 1.2) and to < 60.0:
		to += 0.5
	var n := 12
	for i in n:
		var u := (i + 0.5) / n
		var v := (i + 1.0) / n
		var w := float(i) / n
		var rise := 1.7 * (sin(v * PI) - sin(w * PI))
		var step := (to - from) / n
		var z := lerpf(from, to, u)
		var y := 0.45 + 1.7 * sin(u * PI)
		var tilt := Basis(Vector3.RIGHT, -atan2(rise, step))
		var l := Vector2(step, rise).length() + 0.12
		b._b.far.add(Transform3D(tilt.scaled_local(Vector3(2.4, 0.25, l)), Vector3(c.x, y, z)), Color("e9e4d6"))
		for s: float in [-1.0, 1.0]:
			b._b.far.add(Transform3D(tilt.scaled_local(Vector3(0.14, 0.14, l)), Vector3(c.x + 1.15 * s, y + 0.95, z)), Color("fbf8ee"))
			_box(b, c.x + 1.15 * s, y + 0.5, z, Vector3(0.14, 0.9, 0.14), Color("fbf8ee"))
		if i % 4 == 2:
			for s: float in [-0.9, 0.9]:
				_box(b, c.x + s, y * 0.5 - 0.2, z, Vector3(0.3, y + 0.4, 0.3), Color("cfc9ba"))
	b.solid.add(Vector2(c.x, to + 0.3), Vector2.RIGHT, Vector2(1.4, 0.3), 1.0) # people only
