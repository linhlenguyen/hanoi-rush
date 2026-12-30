class_name Villas
## The streets the French laid out round what is now Ba Đình square: ochre villas with green
## shutters under steep roofs, each in a garden behind a wall and an iron gate.

const STREETS := ["Điện Biên Phủ", "Hoàng Diệu", "Độc Lập", "Bắc Sơn", "Hùng Vương", "Lê Hồng Phong", "Nguyễn Tri Phương", "Phan Đình Phùng", "Ngọc Hà", "Trần Phú", "Chu Văn An"]
const QUARTER := Rect2(-462, -266, 338, 206)
## Blocks between two streets with nothing but large villas on them, and one with none.
const ROWS := [Rect2(-419, -92, 43, 20), Rect2(-353, -92, 66, 22), Rect2(-298, -92, 82, 36)]
const TOWN := Rect2(-470, -94, 51, 24)
const FACING := ["Kim Mã", "Nguyễn Thái Học"]
const WALLS := ["e3b04b", "dda63f", "e8c873", "e6bb5e", "ead9a8"]
const ROOFS := ["8a4a3a", "9c5236", "5d6a74", "66605e"]
const CREAM := Color("f6ecd0")
const SHUTTER := Color("2f6650")
const IRON := Color("2c3a36")
const FH := 3.3                      ## as in shaders/facade.gdshader

static func here(e: RoadGraph.Edge, p: Vector2) -> bool:
	return e.type > 0 and e.name in STREETS and QUARTER.has_point(p) and not plain(p)

## Ordinary town houses, though the street has villas further on.
static func plain(p: Vector2) -> bool:
	return TOWN.has_point(p)

## The large villas along the avenue, with lawns and old trees on whatever they leave free.
static func rows(b: CityBuilder) -> void:
	for r: Rect2 in ROWS:
		for e in b.graph.streets:
			if not e.name in FACING or e.type != CityData.AVENUE:
				continue
			for side: int in [1, -1]:
				if (e.right * side).y > 0.0: # the north side
					continue
				b._reseed("villas", e.pa.round(), str(r.position.x))
				var line: float = e.half + RoadGraph.WALK[e.type]
				var s := 0.0
				while s < e.length - 12.0:
					if r.has_point(e.at(s, (line + 1.0) * side)) and r.has_point(e.at(s + 13.0, (line + 1.0) * side)):
						var taken := place(b, e, side, s, line, GRAND)
						if taken > 0.0:
							s += taken
							continue
					s += 0.5
		_green(b, r)

const GRAND := [Vector2(21.0, 15.0), Vector2(20.0, 14.2), Vector2(19.0, 13.4), Vector2(16.5, 14.2), Vector2(16.5, 13.0), Vector2(13.5, 14.0), Vector2(13.0, 12.6)]

static func _green(b: CityBuilder, r: Rect2) -> void:
	for y in int(r.size.y):
		var from := -1
		for x in int(r.size.x) + 1:
			var p := r.position + Vector2(x + 0.5, y + 0.5)
			var free: bool = x < int(r.size.x) and not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(0.45, 0.45))
			if free and from < 0:
				from = x
			elif not free and from >= 0:
				b._flat(r.position + Vector2((from + x) * 0.5, y + 0.5), Vector2((x - from) * 0.5, 0.5), 0.03, Color("6f9a4c"))
				from = -1
	for y in range(1, int(r.size.y) - 1, 3): # and trees, before the rest is taken
		for x in range(1, int(r.size.x) - 1, 3):
			var p := r.position + Vector2(x + 0.5, y + 0.5)
			if not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(1.2, 1.2)):
				b._reserved.add(p, Vector2.RIGHT, Vector2(2.0, 2.0))
				b.plant(p, b.rng.randf_range(0.7, 0.95), b._pick(CityBuilder.LEAF))
	for y in int(r.size.y):
		for x in int(r.size.x):
			var p := r.position + Vector2(x + 0.5, y + 0.5)
			if not b._reserved.overlaps(p, Vector2.RIGHT, Vector2(0.45, 0.45)):
				b._reserved.add(p, Vector2.RIGHT, Vector2(0.45, 0.45))

## One villa with its garden at `s` along the road, if there is room. Returns the metres it takes, or 0.
static func place(b: CityBuilder, e: RoadGraph.Edge, side: int, s: float, line: float, sizes := []) -> float:
	var out := -e.right * side
	for size: Vector2 in sizes if not sizes.is_empty() else [Vector2(b.rng.randf_range(14.0, 17.5), b.rng.randf_range(16.5, 19.0)), Vector2(12.5, 15.0), Vector2(11.0, 13.0)]:
		if s + size.x > e.length + 1.0:
			continue
		var c := e.at(s + size.x * 0.5, (line + size.y * 0.5) * side)
		if b._reserved.overlaps(c, e.dir, size * 0.5 - Vector2(0.05, 0.05)):
			continue
		b._reserved.add(c, e.dir, size * 0.5)
		CityBuilder.Batch.level = Terrain.h(c + out * size.y * 0.5)
		_plot(b, e, side, s + size.x * 0.5, c, out, size.x, size.y, not sizes.is_empty())
		CityBuilder.Batch.level = NAN
		return size.x
	return 0.0

static func _plot(b: CityBuilder, e: RoadGraph.Edge, side: int, s: float, c: Vector2, out: Vector2, w: float, depth: float, large := false) -> void:
	var rng := b.rng
	var along := out.orthogonal()
	var front := c + out * depth * 0.5
	var hw := minf(rng.randf_range(8.6, 11.0), w - 3.4)
	var hd := minf(rng.randf_range(7.4, 9.0), depth - 6.0)
	if large:
		hw = w - rng.randf_range(5.0, 6.0)
		hd = depth - 5.6
	var home := c - out * (depth * 0.5 - hd * 0.5 - (1.0 if large else 1.4))
	var wall := b._pick(WALLS).lightened(rng.randf_range(-0.04, 0.05))
	b.block(c, 0.02, Vector3(w - 0.3, 0.06, depth - 0.3), out, Color("6f9a4c"))
	_house(b, home, out, along, hw, hd, wall, large)
	# the path, the beds beside it, trees
	var path := (front - home).dot(out) - hd * 0.5
	b.block(front - out * path * 0.5, 0.05, Vector3(2.2, 0.08, path), out, Color("cbbb9b"))
	for f: float in [-1.0, 1.0]:
		var bed := front - out * path * 0.5 + along * f * 1.6
		b.block(bed, 0.22, Vector3(0.6, 0.44, maxf(1.0, path - 2.0)), out, Color("3f6b35"))
		b.solid.add(bed, along, Vector2(0.3, maxf(0.5, path * 0.5 - 1.0)), 0.5)
		for i in 3:
			b.block(bed + out * (i - 1) * path * 0.24, 0.5, Vector3(0.45, 0.2, 0.7), out, b._pick(Gardens.FLOWERS))
		var tree := front - out * rng.randf_range(2.0, 3.2) + along * f * rng.randf_range(w * 0.5 - 2.4, w * 0.5 - 1.4)
		if rng.randf() < 0.45:
			FarBank.tree(b, "areca", tree, 1.15)
		else:
			b.plant(tree, rng.randf_range(0.75, 1.05), b._pick(CityBuilder.BLOOM if rng.randf() < 0.3 else CityBuilder.LEAF))
		if w * 0.5 - hw * 0.5 > 1.7:
			FarBank.tree(b, ["areca", "longan", "banana"][rng.randi() % 2], home + along * f * (w * 0.5 - 0.9) - out * hd * 0.2, 0.75)
	_boundary(b, c, out, along, w, depth, wall)
	var key := e.name + str(side)
	b._numbers[key] = b._numbers.get(key, (2 if side == 1 else 1) - 2) + 2
	if s > 4.0 and s < e.length - 4.0:
		b.addresses.append({"edge": e.id, "s": s, "side": side, "no": b._numbers[key], "label": "%d %s" % [b._numbers[key], e.name],
			"stop": e.at(s, (e.half - 1.1) * side), "door": front + out * 0.4, "out": out, "district": CityData.district_of(front)})

static func _house(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, w: float, d: float, wall: Color, large := false) -> void:
	var rng := b.rng
	var floors := 2 if rng.randf() < (0.4 if large else 0.75) else 3
	var hh := floors * FH
	b.solid.add(c, along, Vector2(w, d) * 0.5, hh)
	b._claim(c, out, w, d, hh)
	# all four sides are fronts: see the head of facade.gdshader
	b.put("house", c, hh * 0.5, Vector3(w, hh, d), out, Color(wall.r + 2.0, wall.g + 2.0, wall.b, -(1.0 + rng.randf_range(0.05, 0.95))))
	b.block(c, 0.25, Vector3(w + 0.3, 0.5, d + 0.3), out, Color("a9a08c"))
	for i in range(1, floors):
		b.block(c, i * FH, Vector3(w + 0.22, 0.22, d + 0.22), out, CREAM)
	for x: float in [-0.5, 0.5]: # corner stones
		for y: float in [-0.5, 0.5]:
			b.block(c + along * w * x + out * d * y, hh * 0.5, Vector3(0.5, hh, 0.5), out, CREAM)
	b.block(c, hh + 0.12, Vector3(w + 1.0, 0.24, d + 1.0), out, CREAM)
	var tile := b._pick(ROOFS)
	var rise := rng.randf_range(2.7, 3.5)
	b._b.hip.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(w + 1.2, rise, d + 1.2)), b.v3(c, hh + 0.2)), Color(tile.r, tile.g, tile.b, 0))
	b.block(c, hh + 0.2 + rise, Vector3(w * 0.62, 0.18, 0.3), out, tile.darkened(0.25))
	b.block(c + along * w * 0.28 - out * d * 0.12, hh + rise * 0.75, Vector3(0.7, rise * 1.1, 0.7), out, Color("a5573f")) # chimney
	b.block(c + along * w * 0.28 - out * d * 0.12, hh + rise * 1.32, Vector3(0.9, 0.14, 0.9), out, CREAM)
	var f := c + out * d * 0.5
	match rng.randi() % 3:
		0: _bay(b, f, out, w, hh, wall, tile)
		1: _turret(b, f, out, along, w, hh, wall, tile)
		_: _dormers(b, f, out, along, w, hh, wall, tile)
	_porch(b, f, out, along)
	CityBuilder.Batch.owner = -1

## Steps up to a double door under a balcony on two columns.
static func _porch(b: CityBuilder, f: Vector2, out: Vector2, along: Vector2) -> void:
	for i in 3:
		b.block(f + out * (1.75 + i * 0.3), 0.36 - i * 0.13, Vector3(2.6, 0.13, 0.4), out, Color("b8b0a0"))
	b.block(f + out * 0.85, 0.22, Vector3(3.2, 0.44, 1.6), out, Color("b8b0a0"))
	b.block(f + out * 0.08, 1.65, Vector3(1.9, 2.7, 0.2), out, CREAM)
	b.block(f + out * 0.14, 1.6, Vector3(1.4, 2.35, 0.2), out, Color("5a3826"))
	b.block(f + out * 0.17, 2.45, Vector3(1.2, 0.4, 0.2), out, Color("e8c98a"), 0.8)
	b.block(f + out * 0.17, 1.4, Vector3(0.05, 1.9, 0.2), out, Color("2f1f16"))
	b.block(f + out * 0.85, FH, Vector3(3.4, 0.24, 1.8), out, CREAM)
	for x: float in [-1.0, 1.0]:
		b.put("tank", f + out * 1.45 + along * x * 1.35, 1.75, Vector3(0.34, 2.7, 0.34), out, Color(CREAM.r, CREAM.g, CREAM.b, 0))
		b.block(f + out * 0.85 + along * x * 1.62, FH + 0.9, Vector3(0.1, 0.1, 1.7), out, IRON)
	b.block(f + out * 1.68, FH + 0.9, Vector3(3.34, 0.1, 0.1), out, IRON)
	for i in 9:
		b.block(f + out * 1.68 + along * (i - 4) * 0.41, FH + 0.5, Vector3(0.06, 0.8, 0.06), out, IRON)
	b.solid.add(f + out * 0.9, along, Vector2(1.6, 0.9), 1.0)

static func _window(b: CityBuilder, p: Vector2, y: float, out: Vector2, size := Vector2(1.0, 1.7)) -> void:
	var along := out.orthogonal()
	b.block(p + out * 0.05, y, Vector3(size.x + 0.4, size.y + 0.4, 0.14), out, CREAM)
	b.block(p + out * 0.1, y, Vector3(size.x, size.y, 0.14), out, Color("3a4a50"), 0.3)
	for x: float in [-1.0, 1.0]:
		b.block(p + out * 0.17 + along * x * size.x * 0.36, y, Vector3(size.x * 0.32, size.y, 0.1), out, SHUTTER)

## The middle steps forward under a gable of its own.
static func _bay(b: CityBuilder, f: Vector2, out: Vector2, w: float, hh: float, wall: Color, tile: Color) -> void:
	var bw := w * 0.4
	b.block(f + out * 0.35, hh * 0.5 + FH * 0.5 + 0.2, Vector3(bw, hh - FH + 0.4, 0.9), out, wall)
	b._b.gable.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(bw + 0.9, 2.3, 3.4)), b.v3(f - out * 0.6, hh + 0.2)), Color(tile.r, tile.g, tile.b, 0))
	b._b.gable.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(bw, 1.95, 1.7)), b.v3(f + out * 0.28, hh + 0.2)), Color(CREAM.r, CREAM.g, CREAM.b, 0))
	b.block(f + out * 1.15, hh + 0.9, Vector3(0.8, 0.8, 0.1), out, SHUTTER)
	var y := FH + 1.65
	while y < hh:
		_window(b, f + out * 0.8, y, out, Vector2(1.5, 2.0))
		y += FH

## A round tower on one corner with a pointed hat.
static func _turret(b: CityBuilder, f: Vector2, out: Vector2, along: Vector2, w: float, hh: float, wall: Color, tile: Color) -> void:
	var k := -1.0 if b.rng.randf() < 0.5 else 1.0
	var c := f + along * k * (w * 0.5 - 0.5) - out * 0.4
	var tall := hh + 1.5
	b.put("drum", c, tall * 0.5, Vector3(3.6, tall, 3.6), out, Color(wall.r, wall.g, wall.b, 0))
	b.put("drum", c, hh + 0.1, Vector3(3.9, 0.25, 3.9), out, Color(CREAM.r, CREAM.g, CREAM.b, 0))
	b.put("drum", c, tall, Vector3(4.2, 0.25, 4.2), out, Color(CREAM.r, CREAM.g, CREAM.b, 0))
	b.put("cone", c, tall + 1.8, Vector3(4.4, 3.5, 4.4), out, Color(tile.r, tile.g, tile.b, 0))
	b.solid.add(c, along, Vector2(1.6, 1.6), tall)
	for a: float in [0.0, 0.95 * k]:
		var d := out.rotated(-a if along.dot(out.rotated(-a)) * k >= 0.0 else a)
		var y := 1.8
		while y < hh:
			_window(b, c + d * 1.74, y, d, Vector2(0.8, 1.6))
			y += FH

## Two small windows in the roof.
static func _dormers(b: CityBuilder, f: Vector2, out: Vector2, along: Vector2, w: float, hh: float, wall: Color, tile: Color) -> void:
	for x: float in [-0.24, 0.24]:
		var p := f + along * w * x - out * 1.0
		b.block(p, hh + 0.95, Vector3(1.5, 1.5, 1.7), out, wall)
		b._b.gable.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(2.0, 0.9, 2.2)), b.v3(p, hh + 1.65)), Color(tile.r, tile.g, tile.b, 0))
		_window(b, p + out * 0.82, hh + 0.98, out, Vector2(0.8, 0.95))

## A low wall with railings and stone posts on the street, plain walls on the other sides.
static func _boundary(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, w: float, depth: float, wall: Color) -> void:
	var line := c + out * (depth * 0.5 - 0.3)
	for f: float in [-1.0, 1.0]:
		var from := 1.7
		var to := w * 0.5 - 0.15
		var mid := line + along * f * (from + to) * 0.5
		var l := to - from
		b.block(mid, 0.45, Vector3(l, 0.9, 0.34), out, wall)
		b.block(mid, 0.94, Vector3(l, 0.1, 0.46), out, CREAM)
		b.block(mid, 1.8, Vector3(l, 0.07, 0.07), out, IRON)
		var n := maxi(2, roundi(l / 0.6))
		for i in n:
			b.block(line + along * f * (from + l * (i + 0.5) / n), 1.45, Vector3(0.06, 1.0, 0.06), out, IRON)
		b.solid.add(mid, along, Vector2(l * 0.5, 0.25), 1.8)
		for x: float in [from, to]:
			b.block(line + along * f * x, 1.1, Vector3(0.5, 2.2, 0.5), out, wall)
			b.block(line + along * f * x, 2.26, Vector3(0.7, 0.14, 0.7), out, CREAM)
		b.put("dome", line + along * f * from, 2.55, Vector3(0.42, 0.5, 0.42), out, Color(0.98, 0.93, 0.8, 0.9)) # lamps on the gate posts
		b.solid.add(line + along * f * from, along, Vector2(0.25, 0.25), 2.2)
		var leaf := line + along * f * 1.4 - out * 0.75 # the gate stands open
		b.block(leaf, 1.75, Vector3(0.06, 0.08, 1.3), out, IRON)
		b.block(leaf, 0.35, Vector3(0.06, 0.5, 1.3), out, IRON)
		for i in 4:
			b.block(leaf + out * (i - 1.5) * 0.36, 1.05, Vector3(0.05, 1.5, 0.05), out, IRON)
		b.block(c + along * f * (w * 0.5 - 0.12), 0.8, Vector3(0.22, 1.6, depth - 0.6), out, wall.darkened(0.08))
		b.solid.add(c + along * f * (w * 0.5 - 0.12), along, Vector2(0.15, depth * 0.5 - 0.3), 1.6)
	b.block(c - out * (depth * 0.5 - 0.12), 0.8, Vector3(w - 0.4, 1.6, 0.22), out, wall.darkened(0.08))
	b.solid.add(c - out * (depth * 0.5 - 0.12), along, Vector2(w * 0.5 - 0.2, 0.15), 1.6)
