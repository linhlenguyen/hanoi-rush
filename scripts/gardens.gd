class_name Gardens
## Parks, flower gardens and squares of any size, and temples in their grounds.
## What stands where is GREENS at the end of CityData; all of it can be placed in the map editor too.

const D := Vector2.DOWN            ## the front
const PATH := Color("cdbb97")
const PAVE := Color("c6beaf")
const DARK_PAVE := Color("a99f90")
const LAWN := Color("6a9a46")
const BRICK := Color("a5573f")
const LIME := Color("e2cf9c")
const RED := Color("a83a2a")
const ROOF := Color("8f452f")
const FLOWERS := ["d8432e", "e8b83a", "e58fb0", "f3efe2", "b06fc0", "ef7f3a"]
const SWEPT := Vector3(18.0, 4.2, 11.4)   ## size of the temple roof mesh

static func raise(b: CityBuilder, it: Dictionary, half: Vector2) -> void:
	var title: String = it.get("label", "")
	if it.has("lane"): # keep the way to its front clear of houses
		b._reserved.add(Vector2(0, half.y + it.lane * 0.5), Vector2.RIGHT, Vector2(3.0, it.lane * 0.5))
	match it.kind:
		"park": park(b, half, title)
		"flower_garden": flowers(b, half, title)
		"square": square(b, half, title)
		"chua": chua(b, half, title)

# ---------------------------------------------------------------- pieces
static func _box(b: CityBuilder, p: Vector2, y: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(p, y, size, D, col, glow)

static func _wall(b: CityBuilder, p: Vector2, half: Vector2, tall: float) -> void:
	b.solid.add(p, Vector2.RIGHT, half, tall)

static func _path(b: CityBuilder, a: Vector2, z: Vector2, wide: float, col := PATH) -> void:
	var long := (z - a).abs() + Vector2(wide, wide)
	b._flat((a + z) * 0.5, long * 0.5, 0.055, col)

## One of the trees with their own colours: areca, bamboo, banyan, sau and so on.
static func _grown(b: CityBuilder, kind: String, p: Vector2, size := 1.0, trunk := 0.3) -> void:
	b._b[kind].add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * size * b.rng.randf_range(0.92, 1.08)), Vector3(p.x, 0, p.y)), b._pick(CityBuilder.LEAF))
	_wall(b, p, Vector2(trunk, trunk) * size, 2.0)

## Stripes of flowers inside a low clipped hedge.
static func _bed(b: CityBuilder, p: Vector2, size: Vector2) -> void:
	_box(b, p, 0.14, Vector3(size.x, 0.28, size.y), Color("4a7a38"))
	var n := maxi(2, roundi(size.x / 0.9)) if size.x > size.y else maxi(2, roundi(size.y / 0.9))
	var first := b.rng.randi() % FLOWERS.size()
	for i in n:
		var f := (i + 0.5) / n - 0.5
		var col := Color(FLOWERS[(first + i % 3) % FLOWERS.size()])
		if size.x > size.y:
			_box(b, p + Vector2(f * (size.x - 0.4), 0), 0.25, Vector3((size.x - 0.4) / n - 0.1, 0.4, size.y - 0.4), col)
		else:
			_box(b, p + Vector2(0, f * (size.y - 0.4)), 0.25, Vector3(size.x - 0.4, 0.4, (size.y - 0.4) / n - 0.1), col)
	_wall(b, p, size * 0.5, 0.5)

static func _hedge(b: CityBuilder, a: Vector2, z: Vector2) -> void:
	var long := (z - a).abs()
	if maxf(long.x, long.y) < 0.8:
		return
	_box(b, (a + z) * 0.5, 0.4, Vector3(long.x + 0.7, 0.8, long.y + 0.7), Color("3f6b35"))
	_wall(b, (a + z) * 0.5, long * 0.5 + Vector2(0.35, 0.35), 0.8)

## A hedge round the whole of it, open where paths come in: `ways` are places along x, `across` along z.
static func _border(b: CityBuilder, half: Vector2, ways: Array, across: Array, gap := 2.4) -> void:
	for s: float in [-1.0, 1.0]:
		var from := -half.x
		for x: float in ways + [half.x + gap]:
			_hedge(b, Vector2(from, half.y * s), Vector2(minf(x - gap, half.x), half.y * s))
			from = x + gap
		from = -half.y + 0.8
		for z: float in across + [half.y - 0.8 + gap]:
			_hedge(b, Vector2(half.x * s, from), Vector2(half.x * s, minf(z - gap, half.y - 0.8)))
			from = z + gap

## Two posts and a board with the name over the way in.
static func _entrance(b: CityBuilder, z: float, title: String) -> void:
	for s: float in [-1.0, 1.0]:
		_box(b, Vector2(2.9 * s, z), 1.9, Vector3(0.9, 3.8, 0.9), LIME)
		_box(b, Vector2(2.9 * s, z), 3.9, Vector3(1.2, 0.25, 1.2), ROOF)
		_wall(b, Vector2(2.9 * s, z), Vector2(0.5, 0.5), 3.8)
	if title != "":
		_box(b, Vector2(0, z), 4.5, Vector3(7.0, 0.95, 0.35), RED)
		for s: float in [-1.0, 1.0]:
			_box(b, Vector2(2.9 * s, z), 4.1, Vector3(0.3, 0.3, 0.3), RED)
			b._sign("@" + title.to_upper(), Vector2(0, z + 0.2 * s), 4.5, 6.7, 0.8, D * s)

## What stands in the middle, on a round of paving.
static func _heart(b: CityBuilder, kind: String, r: float) -> void:
	if kind != "pond":
		Landmarks._round(b, "drum", Vector2.ZERO, -0.42, Vector3(r * 2.0, 1.0, r * 2.0), PAVE)
	match kind:
		"pond":
			b._pond(Vector2.ZERO, Vector2(r, r * 0.8), false, Color("4a7a5a"), 2.4)
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0 + 0.2
				_grown(b, "willow", Vector2(cos(a), sin(a) * 0.8) * r + Vector2.from_angle(a) * 1.2, 0.85, 0.25)
			for i in 14:
				var a := b.rng.randf() * TAU
				var p := Vector2(cos(a), sin(a) * 0.8) * r * b.rng.randf_range(0.55, 0.88)
				Landmarks._round(b, "drum", p, 0.12, Vector3(1.3, 0.08, 1.3), Color("4f8a4a"))
				if i % 3 == 0:
					Landmarks._round(b, "dome", p, 0.42, Vector3(0.5, 0.6, 0.5), Color("f08ab0"), 0.1)
		"fountain": BaDinh.fountain(b)
		"pavilion": BaDinh.pavilion(b, Vector2.ZERO)
		"statue": BaDinh.statue(b)

# ---------------------------------------------------------------- the park
## Lawns under old trees, a walk round the edge and others across, and something in the middle.
static func park(b: CityBuilder, half: Vector2, title: String) -> void:
	var rng := b.rng
	b._flat(Vector2.ZERO, half, 0.02, LAWN)
	var small := minf(half.x, half.y)
	var big := small > 13.0
	var ring := small > 8.5
	var heart: String = "pond" if big else ["fountain", "pavilion", "statue"][rng.randi() % 3] if ring else "pavilion"
	var r := clampf(small * 0.42, 6.5, 11.0) if big else minf(6.5, small - 1.2)
	var clear := [[Vector2.ZERO, r + (3.6 if big else 0.8)]] # rounds without trees
	var lines := [] # paths, as [from, to]
	var inset := half - Vector2(3.4, 3.4)
	if ring:
		for s: float in [-1.0, 1.0]:
			lines.append([Vector2(-inset.x, inset.y * s), Vector2(inset.x, inset.y * s)])
			lines.append([Vector2(inset.x * s, -inset.y), Vector2(inset.x * s, inset.y)])
	var near := r + (2.6 if big else 0.0)
	var ways := [0.0]
	var across := [0.0]
	for s: float in [-1.0, 1.0]:
		lines.append([Vector2(0, near * s), Vector2(0, (half.y - 1.0) * s)] if not big else [Vector2(0, near * 0.85 * s), Vector2(0, (half.y - 1.0) * s)])
		lines.append([Vector2(near * s, 0), Vector2((half.x - 1.0) * s, 0)])
	for k in int((half.x - 14.0) / 24.0): # more ways across a long one
		for s: float in [-1.0, 1.0]:
			var x := s * (24.0 * (k + 1) + (half.x - 14.0 - 24.0 * int((half.x - 14.0) / 24.0)) * 0.5)
			lines.append([Vector2(x, -half.y + 1.0), Vector2(x, half.y - 1.0)])
			ways.append(x)
	ways.sort()
	for l in lines:
		_path(b, l[0], l[1], 2.2)
	if big: # a walk round the water
		for i in 28:
			var a := TAU * (i + 0.5) / 28.0
			var on := Vector2(r + 2.9, r * 0.8 + 2.9)
			var d := Vector2(-sin(a), cos(a)) * on
			b.landmark(Vector2(cos(a), sin(a)) * on, -0.45, Vector3(1.7, 1.0, d.length() * TAU / 28.0 + 0.4), d.normalized(), PATH)
	_heart(b, heart, r)
	_border(b, half - Vector2(0.45, 0.45), ways, across)
	_entrance(b, half.y - 0.5, title)
	# benches and lamps along the walks, and flowers where they meet
	for l in lines:
		var d: Vector2 = (l[1] - l[0]).normalized()
		var long: float = l[0].distance_to(l[1])
		var n := int(long / 11.0)
		for i in n:
			var side := d.orthogonal() * (1.75 if i % 2 else -1.75)
			var p: Vector2 = l[0] + d * long * (i + 0.5) / n + side
			if absf(p.x) > half.x - 1.0 or absf(p.y) > half.y - 1.0 or p.length() < r + 2.5 or lines.any(func(q): return q != l and Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) < 2.2):
				continue
			b.bench(p, -side.normalized())
			clear.append([p, 1.6])
			var q: Vector2 = p + d * 2.4
			if not lines.any(func(o): return Geometry2D.get_closest_point_to_segment(q, o[0], o[1]).distance_to(q) < 1.6):
				BaDinh._lamp(b, q.x, q.y)
				clear.append([q, 1.2])
	if ring:
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var p := Vector2((3.2 if half.x < 12.0 else 4.6) * sx, (inset.y - 2.6) * sy)
				if p.length() > r + 3.5 and absf(p.x) < inset.x - 2.6:
					_bed(b, p, Vector2(minf(4.2, inset.x - 3.6), 1.8) if half.x > 12.0 else Vector2(1.8, 1.8))
					clear.append([p, 3.4])
	# the morning crowd on one of the lawns
	if big and half.x > 14.0:
		var at := Vector2(inset.x * 0.62 * (1.0 if rng.randf() < 0.5 else -1.0), -inset.y * 0.66)
		if at.length() > r + 6.5:
			b.activity(["tai_chi", "aerobics"][rng.randi() % 2], b.solid.frame * at, b.solid.frame.basis_xform(D).normalized())
			clear.append([at, 5.2])
	# trees: tall ones along the edge, all sorts on the lawns
	var stood: Array = []
	var fits := func(p: Vector2, gap: float) -> bool:
		return not (clear.any(func(q): return q[0].distance_to(p) < q[1] + 0.4) or stood.any(func(q): return q.distance_to(p) < gap)
			or lines.any(func(q): return Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) < 1.8))
	for s: float in [-1.0, 1.0]:
		for axis in 2:
			var long := (half.x if axis == 0 else half.y) - 2.5
			var n := maxi(1, roundi(long * 2.0 / 8.5))
			for i in n + 1:
				var f := lerpf(-long, long, float(i) / n)
				var p := Vector2(f, (half.y - 1.7) * s) if axis == 0 else Vector2((half.x - 1.7) * s, f)
				if fits.call(p, 6.0):
					stood.append(p)
					_grown(b, "sau", p, rng.randf_range(0.72, 0.95), 0.4)
	var tries := int(half.x * half.y * 0.5)
	for i in tries:
		var p := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (half - Vector2(2.2, 2.2))
		if not fits.call(p, 4.6):
			continue
		stood.append(p)
		var kind := rng.randf()
		if kind < 0.1:
			_grown(b, "areca", p)
		elif kind < 0.16:
			_grown(b, "bamboo", p, 0.8, 0.6)
		elif kind < 0.2 and big:
			_grown(b, "banyan", p, 0.85, 1.0)
		else:
			b.plant(p, rng.randf_range(0.8, 1.45), b._pick(CityBuilder.LEAF if kind < 0.75 else CityBuilder.BLOOM))

# ---------------------------------------------------------------- the flower garden
## A French garden: a fountain, four quarters of clipped beds and palms at the corners.
static func flowers(b: CityBuilder, half: Vector2, title: String) -> void:
	b._flat(Vector2.ZERO, half, 0.02, LAWN)
	var small := minf(half.x, half.y)
	var r := minf(6.6, small - 1.0)
	_path(b, Vector2(0, -half.y + 1.1), Vector2(0, half.y - 1.1), 2.4)
	_path(b, Vector2(-half.x + 1.1, 0), Vector2(half.x - 1.1, 0), 2.4)
	_heart(b, "fountain" if small > 6.8 else "pavilion", r)
	_border(b, half - Vector2(0.45, 0.45), [0.0], [0.0])
	_entrance(b, half.y - 0.5, title)
	var stood: Array = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var q := Vector2(sx, sy)
			for p: Vector2 in [q * (half - Vector2(2.0, 2.0))]: # an areca palm in every corner
				_grown(b, "areca", p)
				stood.append(p)
			# rows of beds, as many as there is room for
			var from := Vector2(2.4, 2.4)
			var room := half - Vector2(3.6, 3.6) - from
			var nx := maxi(1, int(room.x / 6.4))
			var ny := maxi(1, int(room.y / 3.4))
			for i in nx:
				for j in ny:
					var p := (from + Vector2(room.x * (i + 0.5) / nx, room.y * (j + 0.5) / ny)) * q
					var size := Vector2(minf(4.6, room.x / nx - 1.0), minf(1.7, room.y / ny - 1.0))
					if size.x < 1.0 or size.y < 0.8 or p.length() < r + size.x * 0.5 + 0.6:
						continue
					if (i + j) % 3 == 2:
						b.plant(p, b.rng.randf_range(0.7, 0.95), b._pick(CityBuilder.BLOOM))
					else:
						_bed(b, p, size)
			for t: float in [0.45, 0.8]:
				var on := Vector2(half.x * t, 1.9)
				if on.length() > r + 1.0 and on.x < half.x - 2.0:
					b.bench(on * q, Vector2(0, -sy))
			var lit := Vector2(1.8, half.y * 0.62)
			if lit.length() > r + 0.6:
				BaDinh._lamp(b, lit.x * sx, lit.y * sy)
	for s: float in [-1.0, 1.0]: # shade along the two long sides
		var long := maxf(half.x, half.y) - 5.0
		for i in int(long / 4.5) * 2 + 1:
			var f := lerpf(-long, long, i / maxf(1.0, int(long / 4.5) * 2.0))
			var p := Vector2(f, (half.y - 1.8) * s) if half.x >= half.y else Vector2((half.x - 1.8) * s, f)
			if absf(f) > 3.6 and p.length() > r + 1.0:
				_grown(b, "sau", p, b.rng.randf_range(0.62, 0.78), 0.4)

# ---------------------------------------------------------------- the square
## Paving in two colours, a monument or a fountain, flags, and rows of trees round it.
## One too narrow for a fountain: a statue in the middle, and flowers, trees and benches down its length.
static func _strip(b: CityBuilder, half: Vector2, title: String) -> void:
	b._flat(Vector2.ZERO, half, 0.045, PAVE)
	for s: float in [-1.0, 1.0]:
		b._flat(Vector2(0, (half.y - 0.5) * s), Vector2(half.x, 0.22), 0.06, DARK_PAVE)
	for i in int(half.x * 2.0 / 4.0):
		b._flat(Vector2(-half.x + 2.0 + i * 4.0, 0), Vector2(0.14, half.y), 0.055, DARK_PAVE)
	BaDinh.statue(b)
	var n := maxi(1, int((half.x - 5.0) / 6.4))
	for s: float in [-1.0, 1.0]:
		for i in n:
			var x := (5.2 + i * 6.4) * s
			if i % 2 == 0:
				_bed(b, Vector2(x, 0), Vector2(4.2, 2.0))
				BaDinh._lamp(b, x + 3.0 * s, 0)
			else:
				_box(b, Vector2(x, 0), 0.2, Vector3(1.9, 0.4, 1.9), Color("d9d4c8"))
				_wall(b, Vector2(x, 0), Vector2(0.95, 0.95), 0.5)
				_grown(b, "sau", Vector2(x, 0), b.rng.randf_range(0.7, 0.85), 0.4)
				for t: float in [-1.0, 1.0]:
					b.bench(Vector2(x, 1.9 * t), D * t)
	if title != "":
		var p := Vector2(5.6, half.y - 0.6)
		_box(b, p, 0.55, Vector3(5.2, 1.1, 0.5), Color("8c8880"))
		_wall(b, p, Vector2(2.6, 0.25), 1.1)
		for s: float in [-1.0, 1.0]:
			b._sign("@" + title.to_upper(), p + Vector2(0, 0.27 * s), 0.6, 5.0, 0.72, D * s)

static func square(b: CityBuilder, half: Vector2, title: String) -> void:
	if half.y < 6.5:
		_strip(b, half, title)
		return
	b._flat(Vector2.ZERO, half, 0.02, PAVE)
	var n := Vector2i(maxi(2, roundi(half.x / 2.5)), maxi(2, roundi(half.y / 2.5)))
	for i in range(1, n.x):
		b._flat(Vector2(lerpf(-half.x, half.x, float(i) / n.x), 0), Vector2(0.22, half.y), 0.045, DARK_PAVE)
	for i in range(1, n.y):
		b._flat(Vector2(0, lerpf(-half.y, half.y, float(i) / n.y)), Vector2(half.x, 0.22), 0.045, DARK_PAVE)
	var small := minf(half.x, half.y)
	var grand := small > 13.0
	Landmarks._round(b, "drum", Vector2.ZERO, -0.41, Vector3(small * 1.15, 1.0, small * 1.15), DARK_PAVE)
	if grand: # the statue at the back, with a wall of reliefs behind it, and a fountain before it
		var at := Vector2(0, -half.y * 0.62)
		var was := CityBuilder.Batch.frame
		var held := b.solid.frame
		CityBuilder.Batch.frame = was * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(at.x, 0, at.y))
		b.solid.frame = held * Transform2D(0.0, Vector2(1.25, 1.25), 0.0, at)
		BaDinh.statue(b)
		CityBuilder.Batch.frame = was
		b.solid.frame = held
		_box(b, at - Vector2(0, 4.4), 1.5, Vector3(minf(18.0, half.x), 3.0, 0.7), Color("b0533f"))
		_box(b, at - Vector2(0, 4.4), 3.1, Vector3(minf(18.0, half.x) + 0.5, 0.25, 1.1), LIME)
		_wall(b, at - Vector2(0, 4.4), Vector2(minf(18.0, half.x) * 0.5, 0.4), 3.0)
		for s: float in [-1.0, 1.0]:
			_bed(b, at + Vector2(5.6 * s, 1.0), Vector2(3.4, 5.0))
			for k in 3:
				Landmarks._flag(b, at + Vector2((minf(18.0, half.x) * 0.5 + 2.2 + k * 3.2) * s, -3.6), 0.0)
	BaDinh.fountain(b)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			var c := Vector2(s, t)
			if small > 8.0:
				_bed(b, c * Vector2(minf(half.x * 0.5, 9.0), 6.2 if grand else half.y - 2.4), Vector2(4.4, 1.6))
			BaDinh._lamp(b, s * (half.x * 0.5 if half.x > 15.0 else 5.6), t * (half.y - 3.6 if grand else 5.6))
	# tall trees in stone rings on three sides, with benches between them; the front stays open
	var spots: Array = []
	var nz := maxi(1, roundi((half.y * 2.0 - 4.0) / 8.0))
	for i in nz + 1:
		for s: float in [-1.0, 1.0]:
			spots.append([Vector2((half.x - 1.8) * s, lerpf(-half.y + 1.8, half.y - 2.2, float(i) / nz)), Vector2(-s, 0)])
	var nx := maxi(1, roundi((half.x * 2.0 - 4.0) / 8.0))
	for i in range(1, nx):
		spots.append([Vector2(lerpf(-half.x + 1.8, half.x - 1.8, float(i) / nx), -half.y + 1.8), D])
	for q in spots:
		if grand and absf(q[0].x) < minf(18.0, half.x) * 0.5 + 1.0 and q[1] == D:
			continue
		_box(b, q[0], 0.2, Vector3(1.9, 0.4, 1.9), Color("d9d4c8"))
		_wall(b, q[0], Vector2(0.95, 0.95), 0.5)
		_grown(b, "sau", q[0], b.rng.randf_range(0.7, 0.9), 0.4)
		if grand:
			var p: Vector2 = q[0] + q[1].orthogonal() * 3.8
			if absf(p.x) < half.x - 1.0 and absf(p.y) < half.y - 1.0:
				b.bench(p, q[1])
	if title != "": # the name on a stone by the way in
		var p := Vector2(minf(half.x - 4.5, 7.5), half.y - 0.8)
		_box(b, p, 0.7, Vector3(5.2, 1.4, 0.6), Color("8c8880"))
		_wall(b, p, Vector2(2.6, 0.3), 1.4)
		for s: float in [-1.0, 1.0]:
			b._sign("@" + title.to_upper(), p + Vector2(0, 0.32 * s), 0.78, 5.0, 0.8, D * s)

# ---------------------------------------------------------------- temples
## A wooden hall on a stone plinth: red columns, lattice doors and a roof with swept corners.
static func hall(b: CityBuilder, c: Vector2, w: float, d: float, tall := 3.4, rise := 3.6, wall := Color("8d3f2c")) -> void:
	_box(b, c, 0.25, Vector3(w + 1.8, 0.5, d + 1.8), Color("a9a294"))
	_box(b, c + Vector2(0, d * 0.5 + 1.2), 0.12, Vector3(minf(5.0, w * 0.4), 0.24, 0.9), Color("b8b2a4"))
	_box(b, c - Vector2(0, 0.8), 0.5 + tall * 0.5, Vector3(w - 0.6, tall, d - 1.6), wall)
	_box(b, c, 0.5 + tall + rise * 0.3, Vector3(w * 0.7, rise * 0.6, d * 0.34), ROOF.darkened(0.2)) # fills the roof
	var bays := maxi(3, int(w / 2.7) | 1)
	var step := (w - 0.6) / bays
	var f := c + Vector2(0, d * 0.5 - 1.55)
	for i in bays:
		var p := f + Vector2((i - (bays - 1) * 0.5) * step, 0)
		_box(b, p, 0.5 + tall * 0.42, Vector3(step - 0.5, tall * 0.8, 0.14), Color("6e3324"))
		for j: float in [-0.26, 0.26]:
			_box(b, p + Vector2(j * (step - 0.5), 0.08), 0.5 + tall * 0.58, Vector3((step - 0.5) * 0.4, tall * 0.34, 0.06), Color("d8a24a"), 0.3)
	for i in bays + 1:
		var p := c + Vector2((i - bays * 0.5) * step, d * 0.5 - 0.1)
		Landmarks._round(b, "drum", p, 0.5 + tall * 0.5, Vector3(0.38, tall, 0.38), Color("b0392a"))
	_box(b, c + Vector2(0, d * 0.5 - 0.1), 0.3 + tall, Vector3(w - 0.3, 0.3, 0.26), Color("b0392a"))
	_box(b, c + Vector2(0, d * 0.5 + 0.06), tall - 0.05, Vector3(minf(3.0, w * 0.3), 0.6, 0.1), Color("d8a24a"), 0.3) # the board with its name
	swept(b, c, 0.4 + tall, Vector3(w + 3.4, rise, d + 3.2))
	_wall(b, c - Vector2(0, 0.3), Vector2(w * 0.5 + 0.2, d * 0.5), 4.0 + rise)

static func swept(b: CityBuilder, c: Vector2, y: float, size: Vector3) -> void:
	b._b.swept.add(Transform3D(Basis.from_scale(size / SWEPT), Vector3(c.x, y, c.y)), Color.WHITE)

## Tam quan: the gate with three ways in, the middle one under two roofs.
static func tam_quan(b: CityBuilder, c: Vector2, wide := 11.0, title := "") -> void:
	var side := wide * 0.5 - 1.0
	for x: float in [-side, -2.1, 2.1, side]:
		var tall := 5.4 if absf(x) < 3.0 else 3.6
		_box(b, c + Vector2(x, 0), tall * 0.5, Vector3(1.0, tall, 1.6), LIME)
		_box(b, c + Vector2(x, 0), 0.3, Vector3(1.25, 0.6, 1.85), Color("a9a294"))
		_wall(b, c + Vector2(x, 0), Vector2(0.55, 0.85), 4.0)
	_box(b, c, 4.4, Vector3(4.6, 1.2, 1.4), LIME)
	swept(b, c, 4.95, Vector3(7.0, 0.9, 3.4))
	_box(b, c, 6.1, Vector3(3.2, 1.3, 1.1), LIME)
	swept(b, c, 6.7, Vector3(5.4, 1.6, 3.0))
	for s: float in [-1.0, 1.0]:
		var m := (side + 2.1) * 0.5 * s
		_box(b, c + Vector2(m, 0), 3.3, Vector3(side - 2.0, 0.7, 1.2), LIME)
		swept(b, c + Vector2(m, 0), 3.6, Vector3(side + 0.2, 1.1, 2.8))
		if title != "":
			b._sign("@" + title.to_upper(), c + Vector2(0, 0.73 * s), 4.4, 4.0, 0.8, D * s)

## A lime-washed wall with a cap of tiles.
static func fence(b: CityBuilder, a: Vector2, z: Vector2, tall := 1.9) -> void:
	var long := (z - a).abs()
	if maxf(long.x, long.y) < 0.6:
		return
	var m := (a + z) * 0.5
	_box(b, m, tall * 0.5, Vector3(maxf(long.x, 0.4), tall, maxf(long.y, 0.4)), Color("d9b968"))
	_box(b, m, tall + 0.08, Vector3(maxf(long.x, 0.75), 0.2, maxf(long.y, 0.75)), ROOF)
	_wall(b, m, Vector2(maxf(long.x * 0.5, 0.2), maxf(long.y * 0.5, 0.2)), tall)

## Walls on four sides, open in the middle of the front.
static func _enclosed(b: CityBuilder, half: Vector2, gate: float) -> void:
	for s: float in [-1.0, 1.0]:
		fence(b, Vector2(half.x * s, -half.y), Vector2(half.x * s, half.y))
		fence(b, Vector2(gate * 0.5 * s, half.y), Vector2(half.x * s, half.y))
	fence(b, Vector2(-half.x, -half.y), Vector2(half.x, -half.y))

## The bronze urn for incense, smoking.
static func urn(b: CityBuilder, p: Vector2) -> void:
	_box(b, p, 0.3, Vector3(1.2, 0.6, 1.2), Color("a9a294"))
	Landmarks._round(b, "dome", p, 1.0, Vector3(1.2, 0.9, 1.2), Color("7a6236"))
	Landmarks._round(b, "drum", p, 1.32, Vector3(1.3, 0.14, 1.3), Color("8d7440"))
	b._b.steam.add(Transform3D(Basis.IDENTITY, Vector3(p.x, 1.4, p.y)), Color())
	_wall(b, p, Vector2(0.6, 0.6), 1.4)

## A tower of brick storeys, each a little smaller, with a white Buddha in every niche.
static func stupa(b: CityBuilder, c: Vector2, tiers: int, wide: float, storey := 1.9) -> void:
	_box(b, c, 0.4, Vector3(wide + 1.6, 0.8, wide + 1.6), Color("a9a294"))
	var y := 0.8
	for i in tiers:
		var r := wide * (1.0 - 0.055 * i)
		Landmarks._round(b, "drum", c, y + storey * 0.42, Vector3(r, storey * 0.84, r), Color("b0503c").lightened(0.02 * (i % 2)))
		Landmarks._round(b, "drum", c, y + storey * 0.9, Vector3(r + 1.1, storey * 0.14, r + 1.1), ROOF)
		if wide > 3.0:
			for k in 6:
				var out := Vector2.from_angle(TAU * k / 6.0)
				b.landmark(c + out * r * 0.49, y + storey * 0.42, Vector3(r * 0.2, storey * 0.55, 0.16), out, Color("5b2a20"))
				b.landmark(c + out * r * 0.51, y + storey * 0.36, Vector3(r * 0.1, storey * 0.36, 0.2), out, Color("f3efe2"))
		y += storey
	Landmarks._round(b, "cone", c, y + storey * 0.4, Vector3(wide * 0.5, storey * 0.9, wide * 0.5), ROOF)
	_box(b, c, y + storey, Vector3(0.14, storey, 0.14), Color("d8b13f"))
	_wall(b, c, Vector2(wide * 0.5 + 0.7, wide * 0.5 + 0.7), y)

## Stone slabs on tortoises, in a row along x under one roof.
static func steles(b: CityBuilder, c: Vector2, long: float, n: int) -> void:
	_box(b, c, 0.15, Vector3(3.4, 0.3, long), Color("a9a294"))
	for i in n:
		var p := c + Vector2(0, lerpf(-long * 0.5 + 1.0, long * 0.5 - 1.0, i / maxf(1.0, n - 1.0)))
		_box(b, p, 0.5, Vector3(1.7, 0.4, 0.9), Color("77746a"))
		_box(b, p, 1.5, Vector3(0.24, 1.7, 0.8), Color("8b887d"))
	for x: float in [-1.4, 1.4]:
		for i in 4:
			_box(b, c + Vector2(x, lerpf(-long * 0.5 + 0.3, long * 0.5 - 0.3, i / 3.0)), 1.6, Vector3(0.24, 2.7, 0.24), Color("6e3324"))
	Landmarks._roof(b, c, 2.9, 4.6, 1.3, long + 0.8, D, ROOF)
	_wall(b, c, Vector2(1.7, long * 0.5), 4.0)

## Frangipani: bare pale boughs and white flowers, in every temple yard.
static func _dai(b: CityBuilder, p: Vector2) -> void:
	b.plant(p, 0.62, Color("e9e3c4"))

static func _lanterns(b: CityBuilder, a: Vector2, z: Vector2, n: int, y := 3.4) -> void:
	for i in n:
		var p := a.lerp(z, (i + 0.5) / n)
		b._b.lantern.add(Transform3D(Basis.IDENTITY, Vector3(p.x, y, p.y)), Color(1, 1, 1))

## A pagoda in its garden, of any size: gate, yard, hall, tower, pond and old trees.
static func chua(b: CityBuilder, half: Vector2, title: String) -> void:
	var rng := b.rng
	b._flat(Vector2.ZERO, half, 0.02, Color("7a9a50"))
	var in_side := half - Vector2(0.5, 0.5)
	var gate := minf(10.0, half.x * 1.2)
	_enclosed(b, Vector2(in_side.x, in_side.y - 0.6), gate)
	tam_quan(b, Vector2(0, in_side.y - 0.6), gate + 1.0, title)
	var w := minf(half.x * 2.0 - 7.5, 17.0)
	var d := clampf(half.y * 0.5, 5.5, 8.0)
	var z := -half.y + d * 0.5 + 3.6 # the hall stands at the back, with a strip of garden behind
	b._flat(Vector2(0, (z + d * 0.5 + in_side.y) * 0.5), Vector2(minf(w * 0.5, half.x - 5.0), (in_side.y - z - d * 0.5) * 0.5), 0.05, Color("b08468"))
	hall(b, Vector2(0, z), w, d)
	var yard := z + d * 0.5 + 1.6
	urn(b, Vector2(0, yard + 2.2))
	_lanterns(b, Vector2(-w * 0.4, z + d * 0.5 + 0.3), Vector2(w * 0.4, z + d * 0.5 + 0.3), 5)
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	var front := in_side.y - 3.4
	var x := half.x - 2.7
	stupa(b, Vector2(-x * s, yard + 0.6), 5, 2.2, 1.3)
	_grown(b, "banyan" if half.x > 11.0 else "jackfruit", Vector2((half.x - 4.4) * s, front - 1.2), 0.85 if half.x > 11.0 else 1.1, 0.9 if half.x > 11.0 else 0.4)
	if half.x > 12.5: # lotus before the tower
		var at := Vector2(-(half.x - 5.2) * s, (yard + front) * 0.5 + 1.6)
		FarBank.pool(b, at, Vector2.RIGHT, Vector2(3.4, 2.4), 9)
	for k: float in [-1.0, 1.0]:
		_dai(b, Vector2(minf(w * 0.5, half.x - 5.0) * k * 0.92, front - 0.6 if k != s else yard + 1.0))
		for i in 4: # areca palms down the walls, bamboo behind
			var p := Vector2((half.x - 1.5) * k, lerpf(z - d * 0.4, front, i / 3.0))
			if k == -s and absf(p.y - yard - 0.6) < 2.4 or k == s and p.y > front - 5.0:
				continue
			_grown(b, "areca", p, 0.9, 0.15)
	for i in int(half.x / 2.6):
		var p := Vector2(lerpf(-half.x + 2.4, half.x - 2.4, (i + 0.5) / int(half.x / 2.6)), -half.y + 1.5)
		_grown(b, "bamboo" if i % 2 else "longan", p, 0.7, 0.4)

## A wall that need not run square to the rest.
static func _rampart(b: CityBuilder, a: Vector2, z: Vector2, tall := 2.4) -> void:
	var m := (a + z) * 0.5
	var along := (z - a).normalized()
	var out := along.orthogonal()
	b.landmark(m, tall * 0.5, Vector3(a.distance_to(z), tall, 0.45), out, Color("d9b968"))
	b.landmark(m, tall + 0.08, Vector3(a.distance_to(z) + 0.3, 0.2, 0.85), out, ROOF)
	b.solid.add(m, along, Vector2(a.distance_to(z) * 0.5, 0.25), tall)

## The block Văn Miếu fills: its corners from the north-west round, seen from the middle of the temple.
const BLOCK := [Vector2(-40.1, -47.9), Vector2(41.8, -40.1), Vector2(38.6, 40.7), Vector2(-38.6, 45.5)]

## The gardens between the wall along the four streets and the temple itself.
static func _precinct(b: CityBuilder) -> void:
	var rng := b.rng
	var lawn := Color("6f9a48")
	var gravel := Color("b08468")
	var x := -38.6
	while x < 38.5: # the lawn, in strips, because the block is not square
		var mid := x + 1.93
		var top := lerpf(BLOCK[0].y, BLOCK[1].y, (mid - BLOCK[0].x) / (BLOCK[1].x - BLOCK[0].x))
		var foot := lerpf(BLOCK[3].y, BLOCK[2].y, (mid - BLOCK[3].x) / (BLOCK[2].x - BLOCK[3].x))
		b._flat(Vector2(mid, (top + foot) * 0.5), Vector2(1.93, (foot - top) * 0.5), 0.02, lawn)
		x += 3.86
	for i in 20:
		var y := -40.0 + i * 4.1 + 2.05
		var f := (y + 44.0) / 87.0
		var w := lerpf(-40.1, -38.6, f)
		var e := lerpf(41.8, 38.6, f)
		b._flat(Vector2((w - 38.6) * 0.5, y), Vector2((-38.6 - w) * 0.5, 2.05), 0.02, lawn)
		b._flat(Vector2((e + 38.6) * 0.5, y), Vector2((e - 38.6) * 0.5, 2.05), 0.02, lawn)
	for i in 3:
		_rampart(b, BLOCK[[3, 0, 1][i]], BLOCK[[0, 1, 2][i]])
	# in front: four pillars, and the steles where riders had to dismount
	var way := func(at: float) -> Vector2: return Vector2(at, lerpf(BLOCK[3].y, BLOCK[2].y, (at - BLOCK[3].x) / (BLOCK[2].x - BLOCK[3].x)))
	_rampart(b, BLOCK[3], way.call(-8.6))
	_rampart(b, way.call(8.6), BLOCK[2])
	for s: float in [-1.0, 1.0]:
		for q: Array in [[3.0, 7.4], [8.0, 5.8]]:
			var p: Vector2 = way.call(q[0] * s)
			_box(b, p, q[1] * 0.5, Vector3(1.1, q[1], 1.1), LIME)
			_box(b, p, q[1] * 0.45, Vector3(0.7, q[1] * 0.6, 1.16), Color("c9ae72"))
			_box(b, p, q[1] + 0.1, Vector3(1.5, 0.3, 1.5), Color("cdb27a"))
			Landmarks._round(b, "cone", p, q[1] + 0.8, Vector3(1.1, 1.2, 1.1), Color("b9a06a"))
			_wall(b, p, Vector2(0.6, 0.6), 4.0)
		var stele := Vector2(13.0 * s, 39.6)
		_box(b, stele, 0.25, Vector3(2.4, 0.5, 1.8), Color("a9a294"))
		_box(b, stele, 1.4, Vector3(1.0, 1.9, 0.3), Color("8b887d"))
		swept(b, stele, 2.6, Vector3(2.8, 0.8, 2.2))
		_wall(b, stele, Vector2(1.2, 0.9), 2.4)
		_bed(b, Vector2(20.0 * s, 38.4), Vector2(7.0, 1.6))
		# a walk down either side and across the back, under old trees
		b._flat(Vector2(33.6 * s, -1.0), Vector2(1.3, 38.6), 0.05, gravel)
		b._flat(Vector2(21.0 * s, 37.0), Vector2(13.9, 0.8), 0.05, gravel)
		for i in 9:
			var z := -34.0 + i * 8.2
			_grown(b, "sau" if i % 2 else "banyan", Vector2(36.6 * s, z), rng.randf_range(0.62, 0.8), 0.4)
			if i < 8:
				b.bench(Vector2(31.6 * s, z + 4.1), Vector2.RIGHT * s)
				_hedge(b, Vector2(30.6 * s, z + 1.4), Vector2(30.6 * s, z + 2.6))
		for i in 5:
			b.plant(Vector2((5.0 + i * 6.4) * s, -37.6 + rng.randf_range(-0.6, 0.6)), rng.randf_range(0.8, 1.1))
	b._flat(Vector2(0, -38.9), Vector2(34.9, 0.8), 0.05, gravel)
	b._flat(Vector2(0, 39.0), Vector2(2.4, 4.4), 0.05, gravel)
	for i in 6: # the corner that is deepest
		_grown(b, "bamboo" if i % 2 else "longan", Vector2(-36.0 + i * 5.6, -42.4 + i * 0.35), 0.75, 0.4)

## Văn Miếu: five yards one behind the other, from the gate in the south to the sage's hall, in its own gardens.
static func literature(b: CityBuilder) -> void:
	var rng := b.rng
	_precinct(b)
	b._flat(Vector2.ZERO, Vector2(29.5, 35.0), 0.02, Color("6f9a48"))
	for s: float in [-1.0, 1.0]:
		fence(b, Vector2(29.3 * s, -35), Vector2(29.3 * s, 35), 2.4)
		fence(b, Vector2(4.4 * s, 35), Vector2(29.3 * s, 35), 2.4)
	fence(b, Vector2(-29.3, -35), Vector2(29.3, -35), 2.4)
	# Văn Miếu Môn, two storeys of stone
	for x: float in [-4.6, 4.6]:
		_box(b, Vector2(x, 35), 2.4, Vector3(3.2, 4.8, 3.4), Color("b9a888"))
		_wall(b, Vector2(x, 35), Vector2(1.6, 1.7), 8.0)
	_box(b, Vector2(0, 35), 4.4, Vector3(6.4, 1.2, 3.4), Color("b9a888"))
	swept(b, Vector2(0, 35), 5.0, Vector3(14.5, 1.4, 6.0))
	_box(b, Vector2(0, 35), 6.8, Vector3(7.0, 2.4, 2.6), Color("cbb996"))
	swept(b, Vector2(0, 35), 7.9, Vector3(10.0, 2.4, 5.0))
	for f: float in [-1.0, 1.0]:
		b._sign("@VĂN MIẾU", Vector2(0, 35 + 1.75 * f), 4.4, 4.4, 0.9, D * f)
	b._flat(Vector2(0, 14), Vector2(1.8, 21), 0.05, Color("b08468")) # the way down the middle
	b._flat(Vector2(0, -15.5), Vector2(15, 8.5), 0.05, Color("b08468"))
	# walls between the yards, with a gate in each
	for z: float in [21.0, 8.5, -9.0]:
		for s: float in [-1.0, 1.0]:
			fence(b, Vector2(3.6 * s, z), Vector2(29.0 * s, z), 1.7)
	tam_quan(b, Vector2(0, 21), 9.0)
	tam_quan(b, Vector2(0, -9.0), 9.0)
	# Khuê Văn Các: a red loft on four white pillars, with a round window on every side
	var k := Vector2(0, 8.5)
	for x: float in [-2.4, 2.4]:
		for z: float in [-2.4, 2.4]:
			_box(b, k + Vector2(x, z), 1.9, Vector3(0.9, 3.8, 0.9), Color("e6dcc6"))
			_wall(b, k + Vector2(x, z), Vector2(0.5, 0.5), 3.8)
	_box(b, k, 3.95, Vector3(6.4, 0.3, 6.4), Color("d9cfbb"))
	_box(b, k, 5.4, Vector3(4.6, 2.6, 4.6), Color("b3342a"))
	for i in 4:
		var out := D.rotated(i * PI / 2)
		b._b.drum.add(Transform3D(CityBuilder.facing(out) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1.9, 0.2, 1.9)), Vector3(k.x + out.x * 2.35, 5.5, k.y + out.y * 2.35)), Color(0.94, 0.75, 0.29, 0.6))
		for j in 8: # rays
			var a := TAU * j / 8.0
			b.landmark(k + out * 2.36 + out.orthogonal() * cos(a) * 1.25, 5.5 + sin(a) * 1.1, Vector3(0.14, 0.14, 0.16), out, Color("f0c04a"), 0.5)
	swept(b, k, 6.6, Vector3(8.0, 1.1, 8.0))
	_box(b, k, 7.7, Vector3(3.4, 1.0, 3.4), Color("b3342a"))
	swept(b, k, 8.1, Vector3(6.0, 1.7, 6.0))
	# Thiên Quang, the well of heaven's light, between the doctors' steles
	FarBank.pool(b, Vector2(0, -0.4), Vector2.RIGHT, Vector2(7.0, 5.4), 7)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]: # the balustrade
			_box(b, Vector2(0, -0.4 + 5.6 * s), 0.7, Vector3(14.4, 0.14, 0.2), Color("d9cfbb"))
			_box(b, Vector2(7.2 * s, -0.4), 0.7, Vector3(0.2, 0.14, 11.2), Color("d9cfbb"))
			_box(b, Vector2(7.2 * s, -0.4 + 5.6 * t), 0.6, Vector3(0.4, 1.2, 0.4), Color("d9cfbb"))
		steles(b, Vector2(12.5 * s, -0.4), 14.0, 9)
		steles(b, Vector2(20.0 * s, -0.4), 14.0, 9)
		_grown(b, "banyan", Vector2(25.6 * s, 3.4), 0.72, 0.9)
	# the great yard: side halls, urn, the house of ceremonies and the sanctuary behind it
	hall(b, Vector2(0, -23.0), 25.0, 7.0, 3.6, 3.8)
	hall(b, Vector2(0, -31.0), 17.0, 4.6, 3.8, 3.2, Color("a8452f"))
	urn(b, Vector2(0, -14.0))
	for s: float in [-1.0, 1.0]:
		_box(b, Vector2(21.5 * s, -18.5), 1.6, Vector3(4.6, 3.2, 13.0), Color("8d3f2c"))
		Landmarks._roof(b, Vector2(21.5 * s, -18.5), 3.1, 6.4, 2.2, 14.4, D, ROOF)
		_wall(b, Vector2(21.5 * s, -18.5), Vector2(2.3, 6.5), 5.0)
		for i in 4:
			_box(b, Vector2(19.15 * s, -23.2 + i * 3.1), 1.5, Vector3(0.12, 2.5, 1.9), Color("6e3324"))
		_dai(b, Vector2(11.5 * s, -12.0))
		_lanterns(b, Vector2(2.0 * s, -19.3), Vector2(11.0 * s, -19.3), 3)
		# the first two yards are gardens: clipped box, ponds and very old trees
		FarBank.pool(b, Vector2(20.0 * s, 28.0), Vector2.RIGHT, Vector2(5.0, 3.2), 9)
		for z: float in [31.6, 24.6, 17.6, 12.0]:
			_hedge(b, Vector2(3.6 * s, z - 1.6), Vector2(3.6 * s, z + 1.6))
			_grown(b, "sau", Vector2(6.8 * s, z), rng.randf_range(0.78, 0.95), 0.4)
		for p: Vector2 in [Vector2(12, 32), Vector2(12.5, 24.4), Vector2(27, 32.4), Vector2(27, 23.6), Vector2(13.0, 17.2), Vector2(19.0, 12.0), Vector2(25.5, 17.0), Vector2(26.4, -29.5), Vector2(15.5, -32.6)]:
			b.plant(Vector2(p.x * s, p.y), rng.randf_range(1.0, 1.45))
		_bed(b, Vector2(18.5 * s, 16.8), Vector2(5.0, 1.8))
		b.bench(Vector2(10.0 * s, 14.6), D)
		_grown(b, "bamboo", Vector2(27.2 * s, -33), 0.8, 0.5)

## Quán Thánh: four tall pillars on the street, an old banyan and the black statue's hall.
static func quan_thanh(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(14, 13), 0.02, Color("7a9a50"))
	b._flat(Vector2(0, 5.0), Vector2(6.0, 7.4), 0.05, Color("b08468"))
	for s: float in [-1.0, 1.0]:
		fence(b, Vector2(13.6 * s, -12.6), Vector2(13.6 * s, 11.6))
		fence(b, Vector2(8.6 * s, 11.6), Vector2(13.6 * s, 11.6))
		for q: Array in [[3.2, 6.6], [8.0, 5.0]]:
			var p := Vector2(q[0] * s, 11.6)
			_box(b, p, q[1] * 0.5, Vector3(1.1, q[1], 1.1), LIME)
			_box(b, p, q[1] * 0.45, Vector3(0.7, q[1] * 0.6, 1.16), Color("c9ae72"))
			_box(b, p, q[1] + 0.1, Vector3(1.5, 0.3, 1.5), Color("cdb27a"))
			Landmarks._round(b, "cone", p, q[1] + 0.8, Vector3(1.1, 1.2, 1.1), Color("b9a06a")) # a phoenix with folded wings
			_wall(b, p, Vector2(0.6, 0.6), 4.0)
		fence(b, Vector2(4.0 * s, 11.6), Vector2(7.3 * s, 11.6), 1.5)
		_dai(b, Vector2(5.4 * s, 3.2))
		for i in 3:
			_grown(b, "areca", Vector2(12.4 * s, -10.0 + i * 5.2), 0.95, 0.15)
		_box(b, Vector2(8.4 * s, 7.2), 1.1, Vector3(1.0, 1.9, 0.3), Color("8b887d")) # steles
		_wall(b, Vector2(8.4 * s, 7.2), Vector2(0.5, 0.3), 2.0)
	fence(b, Vector2(-13.6, -12.6), Vector2(13.6, -12.6))
	hall(b, Vector2(0, -2.2), 17.0, 6.6)
	hall(b, Vector2(0, -9.4), 12.0, 4.4, 4.6, 3.2, Color("a8452f"))
	urn(b, Vector2(0, 5.4))
	_lanterns(b, Vector2(-6, 1.4), Vector2(6, 1.4), 5)
	_grown(b, "banyan", Vector2(-10.6, 6.0), 0.8, 0.9)
	_grown(b, "sau", Vector2(10.8, 5.6), 0.9, 0.4)

## The Trưng sisters: a half-moon of water before the gate, elephants, and three halls deep.
static func sisters(b: CityBuilder) -> void:
	b._flat(Vector2.ZERO, Vector2(21, 19), 0.02, Color("7a9a50"))
	b._flat(Vector2(0, 23), Vector2(17, 5), 0.02, Color("7a9a50"))
	b._flat(Vector2(0, 5.5), Vector2(9, 5.6), 0.05, Color("b08468"))
	b._flat(Vector2(0, 24.0), Vector2(2.0, 4.0), 0.05, Color("b08468"))
	tam_quan(b, Vector2(0, 26.6), 11.0, "Đền Hai Bà Trưng")
	FarBank.pool(b, Vector2(0, 16.0), Vector2.RIGHT, Vector2(9.0, 3.4), 16)
	for s: float in [-1.0, 1.0]:
		fence(b, Vector2(5.4 * s, 26.6), Vector2(16.6 * s, 26.6))
		fence(b, Vector2(16.6 * s, 18.6), Vector2(16.6 * s, 26.6))
		fence(b, Vector2(16.6 * s, 18.6), Vector2(20.6 * s, 18.6))
		fence(b, Vector2(20.6 * s, -18.6), Vector2(20.6 * s, 18.6))
		var p := Vector2(s * 11.8, 7.0) # the elephants they rode to war
		_box(b, p, 1.7, Vector3(1.7, 1.7, 3.0), Color("9a958a"))
		_box(b, p + Vector2(0, 1.9), 2.0, Vector3(1.2, 1.3, 1.2), Color("9a958a"))
		_box(b, p + Vector2(0, 2.7), 1.1, Vector3(0.45, 1.8, 0.45), Color("8a857a"))
		_box(b, p, 0.5, Vector3(1.6, 1.0, 2.8), Color("807b70"))
		_box(b, p, 2.7, Vector3(1.8, 0.3, 1.4), Color("b8322a"))
		_wall(b, p, Vector2(1.0, 2.2), 2.4)
		_dai(b, Vector2(7.2 * s, 9.6))
		_grown(b, "banyan", Vector2(15.8 * s, 14.4), 0.85, 0.9)
		_grown(b, "sau", Vector2(12.6 * s, 23.0), 0.9, 0.4)
		for i in 5:
			_grown(b, "areca", Vector2(19.0 * s, -16.0 + i * 5.4), 1.0, 0.15)
		for z: float in [-14.5, -7.0, 0.5]:
			b.plant(Vector2(14.6 * s, z), b.rng.randf_range(0.9, 1.25), b._pick(CityBuilder.LEAF if z < 0.0 else CityBuilder.BLOOM))
	fence(b, Vector2(-20.6, -18.6), Vector2(20.6, -18.6))
	hall(b, Vector2(0, -3.4), 18.0, 6.4)
	hall(b, Vector2(0, -13.4), 14.0, 5.6, 4.0, 3.6, Color("a8452f"))
	urn(b, Vector2(0, 4.6))
	_lanterns(b, Vector2(-7, 0.2), Vector2(7, 0.2), 6)

## Trấn Quốc on its islet: the red tower of eleven storeys, small stupas, the hall and the bodhi tree.
static func tran_quoc(b: CityBuilder) -> void:
	_box(b, Vector2.ZERO, 0.2, Vector3(24, 0.6, 26), Color("6b8a45"))
	_box(b, Vector2.ZERO, 0.1, Vector3(24.8, 0.6, 26.8), Color("a9a294"))
	_box(b, Vector2(29, 0), 0.25, Vector3(36, 0.5, 3.0), Landmarks.STONE)
	for i in 10:
		for z: float in [-1.4, 1.4]:
			_box(b, Vector2(13.5 + i * 3.5, z), 0.9, Vector3(0.3, 0.9, 0.3), Color("d9cfbb"))
	for z: float in [-1.4, 1.4]:
		_box(b, Vector2(29, z), 1.2, Vector3(34, 0.14, 0.16), Color("d9cfbb"))
	stupa(b, Vector2(-4, -5), 11, 5.0, 1.75)
	hall(b, Vector2(3.4, 7.2), 11.5, 5.4, 3.2, 3.0)
	urn(b, Vector2(3.4, 1.8))
	for p: Vector2 in [Vector2(-9.6, -10.4), Vector2(-9.8, -1.6), Vector2(0.8, -11.0)]:
		stupa(b, p, 4, 1.6, 0.9)
	for z: float in [-2.4, 2.4]: # the gate at the end of the causeway
		_box(b, Vector2(11.2, z), 1.8, Vector3(1.4, 3.6, 0.9), Color("e3b85a"))
	_box(b, Vector2(11.2, 0), 3.5, Vector3(1.2, 0.8, 5.6), Color("e3b85a"))
	b._b.swept.add(Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(7.4, 1.3, 3.2) / SWEPT), Vector3(11.2, 3.9, 0)), Color.WHITE)
	_grown(b, "banyan", Vector2(6.6, -7.6), 0.85, 0.9) # the bodhi from Bodh Gaya
	_dai(b, Vector2(-3.4, 2.6))
	for p: Vector2 in [Vector2(-10.6, 3.4), Vector2(-10.6, 7.6), Vector2(-10.4, 11.6), Vector2(10.6, 11.4), Vector2(10.8, -4.0)]:
		_grown(b, "areca", p, 0.95, 0.15)
	b.plant(Vector2(-6.8, 8.6), 1.1)
	b.plant(Vector2(11.0, -11.4), 0.9, Color("d8432e"))

## Phủ Tây Hồ on its spit: the mother goddess's hall between banyans, with shrines at its sides.
static func tay_ho(b: CityBuilder, dry := false) -> void:
	if dry: # level with the ground, to walk about in
		b._flat(Vector2.ZERO, Vector2(15, 11), 0.03, Color("6b8a45"))
		b._flat(Vector2(0, 5.2), Vector2(6.5, 5.6), 0.05, Color("b08468"))
		b._flat(Vector2(0, 15.0), Vector2(13, 4), 0.03, Color("b9ad98"))
		for s: float in [-1.0, 1.0]:
			_lanterns(b, Vector2(5.0 * s, 13.0), Vector2(12.0 * s, 13.0), 4)
			_grown(b, "areca", Vector2(12.0 * s, 17.4), 0.95, 0.15)
			_grown(b, "areca", Vector2(7.6 * s, 17.4), 0.9, 0.15)
	else:
		_box(b, Vector2.ZERO, 0.2, Vector3(30, 0.6, 22), Color("6b8a45"))
		_box(b, Vector2.ZERO, 0.1, Vector3(30.8, 0.6, 22.8), Color("a9a294"))
		_box(b, Vector2(0, 5.2), 0.1, Vector3(13, 0.9, 10), Color("b08468"))
	hall(b, Vector2(0, -4.6), 15.0, 7.0, 3.8, 3.8, Color("c23b2c"))
	tam_quan(b, Vector2(0, 9.6), 9.0)
	urn(b, Vector2(0, 3.8))
	_lanterns(b, Vector2(-6, -0.6), Vector2(6, -0.6), 6)
	for s: float in [-1.0, 1.0]:
		_box(b, Vector2(11.8 * s, -5.6), 1.4, Vector3(3.6, 2.8, 4.0), Color("c23b2c"))
		b.solid.add(Vector2(11.8 * s, -5.6), Vector2.RIGHT, Vector2(1.8, 2.0), 4.0)
		swept(b, Vector2(11.8 * s, -5.6), 2.8, Vector3(5.6, 1.7, 6.0))
		_grown(b, "banyan", Vector2(10.6 * s, 4.8), 0.8, 0.9)
		_dai(b, Vector2(5.6 * s, 6.4))
		for i in 3:
			_grown(b, "areca", Vector2(13.8 * s, -1.6 + i * 5.6), 0.9, 0.15)

## Chùa Một Cột on its single pillar in a square lotus pond, with trees all round.
static func one_pillar(b: CityBuilder, c: Vector2) -> void:
	for i in 12:
		var p := c + Vector2(b.rng.randf_range(-4.4, 4.4), b.rng.randf_range(-4.4, 2.6))
		if (p - c).length() < 2.6:
			continue
		Landmarks._round(b, "drum", p, 0.7, Vector3(1.0, 0.06, 1.0), Color("4f8a4a"))
		if i % 2 == 0:
			Landmarks._round(b, "dome", p, 0.9, Vector3(0.45, 0.5, 0.45), Color("f08ab0"), 0.1)
	_dai(b, c + Vector2(-4.6, 8.6))
	_dai(b, c + Vector2(4.6, 8.6))
	for x: float in [-9.6, 9.6]:
		for i in 3:
			_grown(b, "areca" if i % 2 else "longan", c + Vector2(x, -5.0 + i * 5.0), 0.85, 0.2)
	for x: float in [-4.5, 0.0, 4.5]:
		_grown(b, "bamboo", c + Vector2(x, -9.8), 0.75, 0.5)
