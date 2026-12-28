class_name Backs extends RefCounted
## Corner houses: one with a side on a street has matching fronts on every street side,
## in an L or a U, with balconies that run on round the corner.
##
## Two-frontage houses: where the back of a house looks out on a road, water or open
## ground, it gets doors, windows and balconies like the front.

const REACH := 14.0           ## how far behind the house to look, metres
const OPEN := 8.0             ## this much free ground behind the middle counts as open,
const OPEN_ENDS := 5.0        ## and this much behind both ends
const ROOM := 1.05            ## what a balcony needs
const NEAR := 5.0             ## a street further than this from the side is not next to it
const DRESSED := [0, 1, 6, 7, 8]   ## house styles with a plain back; the shacks (10) only get a door
const PASSING := ["road", "lake"]  ## where shops pay

static func build(b: CityBuilder) -> void:
	var walls := {} # house -> its piece in the batch
	for k in b._b.house.chunks:
		var ch: Array = b._b.house.chunks[k]
		for i in ch[2].size():
			if ch[2][i] >= 0:
				walls[ch[2][i]] = [ch, i]
	for i in b._houses.size():
		if CityBuilder.Batch.gone.has(i):
			continue
		var style := floori(walls[i][0][1][walls[i][1]].a) if walls.has(i) else -1
		var h: Array = b._houses[i]
		var plain := not (style in DRESSED or style == 10) or b.lot_houses.has(i)
		if h.size() > 11 and h[11] and (plain or not _corner(b, i, style, walls[i])):
			_begin(b, i)
			b.rng.state = h[10]
			b._dress(h[0] + h[1] * h[3], h[1], h[12], h[2] * 2.0, h[6], h[7], h[9], h[13])
			_end()
		elif h.size() < 11 and not plain:
			_corner(b, i, style, walls[i])
		if b.corners.has(i) and 2 in b.corners[i] or plain and not b.villas.has(i):
			continue
		var view := outlook(b, h, 2)
		if view != "":
			b.two_fronts[i] = view
			_front(b, i, view, style, walls.get(i, []))

## The ways a house can face: 0 front, 1 right, 2 back, 3 left. The end of one to its right meets the next.
static func way(h: Array, face: int) -> Vector2:
	return [h[1], h[1].orthogonal(), -h[1], -h[1].orthogonal()][face]

static func _begin(b: CityBuilder, i: int) -> void:
	CityBuilder.Batch.owner = i
	CityBuilder.Batch.level = b._houses[i][5]
	CityBuilder.Batch.item = b.item_houses.get(i, -1)

static func _end() -> void:
	CityBuilder.Batch.owner = -1
	CityBuilder.Batch.level = NAN
	CityBuilder.Batch.item = -1

## What one face of a house looks out on: "road", "lake", "open", or "" for a wall.
static func outlook(b: CityBuilder, h: Array, face: int) -> String:
	var away := way(h, face)
	var half: float = h[2] if face % 2 == 0 else h[3]
	var along := away.orthogonal()
	var wall: Vector2 = h[0] + away * (h[3] if face % 2 == 0 else h[2])
	if b.solid.overlaps(wall + away * (ROOM * 0.5 + 0.05), along, Vector2(half - 0.15, ROOM * 0.5)):
		return ""
	var free: Array = [-0.8, 0.0, 0.8].map(func(x):
		var from: Vector2 = wall + along * half * x + away * 0.05
		return b.solid.ray(from, from + away * REACH, 1.8) * REACH)
	var drop: float = h[5] - Terrain.h(wall + away * 0.8)
	if drop < -0.4: # dug into a bank
		return ""
	var d := 0.4
	while d < minf(free.min(), REACH if face == 2 else NEAR):
		var p := wall + away * d
		for ei in b.graph.near(p):
			var e := b.graph.edges[ei]
			if not e.rail and Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < e.half + RoadGraph.WALK[e.type]:
				return "road"
		for i in CityData.LAKES.size():
			if not b.left_out.lakes.has(i) and CityData.in_lake(CityData.LAKES[i], p):
				return "lake"
		d += 1.0
	return "open" if free[1] >= OPEN and free.min() >= OPEN_ENDS else ""

static func _front(b: CityBuilder, i: int, view: String, style: int, wall: Array) -> void:
	var h: Array = b._houses[i]
	var out: Vector2 = -h[1]
	var along := out.orthogonal()
	var w: float = h[2] * 2.0
	var f: Vector2 = h[0] + out * h[3]
	b._reseed("back", (h[0] * 10.0).round())
	_begin(b, i)
	_steps(b, f, out, w, h[5])
	if b.villas.has(i):
		FarBank.town_front(b, f + out * 0.03, out, w, b.villas[i][0])
	else:
		var code: Color = wall[0][1][wall[1]]
		var quiet := not view in PASSING
		wall[0][1][wall[1]] = Color(code.r, code.g, code.b, -code.a - (20.0 if quiet else 0.0))
		if style != 10:
			var floors := roundi(h[4] / 3.3)
			var col := Color(code.r, code.g, code.b)
			if view == "road":
				b._dress(f, out, along, w, style, floors, h.size() > 9 and h[9], col)
			else: # everybody wants to sit out with a view
				if view == "lake" and b.rng.randf() < 0.45:
					b._sign(CityData.SHOP_SIGNS[b.rng.randi() % CityData.SHOP_SIGNS.size()], f + out * 0.14, 3.05, w * 0.92, 0.82, out)
				for n in range(1, floors):
					if b.rng.randf() < (0.85 if view == "lake" else 0.55):
						b._alley_balcony(f, out, along, w, n * 3.3, style, col)
	_end()

## Where the ground falls away behind the house, steps down from the door.
static func _steps(b: CityBuilder, f: Vector2, out: Vector2, w: float, level: float) -> void:
	var drop := level - Terrain.h(f + out * 0.8)
	var n := ceili(drop / 0.22)
	for i in mini(n - 1, 12):
		var top := -0.22 * (i + 1)
		var deep := drop + top + 0.3
		b.block(f + out * (0.15 + i * 0.3), top - deep * 0.5, Vector3(minf(w - 0.4, 1.6), deep, 0.3), out, Color("a39c8e"))

# ---------------------------------------------------------------- corners
## Gives a house on a corner its fronts, all of a piece. False when no side of it is on a street.
static func _corner(b: CityBuilder, i: int, style: int, wall: Array) -> bool:
	var h: Array = b._houses[i]
	var sides: Array = [1, 3].filter(func(f): return outlook(b, h, f) in PASSING)
	if sides.is_empty():
		return false
	if outlook(b, h, 2) in PASSING:
		sides.append(2)
	sides.sort()
	b.corners[i] = sides
	var code: Color = wall[0][1][wall[1]]
	var col := Color(code.r, code.g, code.b)
	wall[0][1][wall[1]] = Color(code.r + (2.0 if 1 in sides else 0.0), code.g + (2.0 if 3 in sides else 0.0), code.b, -code.a if 2 in sides else code.a)
	b._reseed("corner", (h[0] * 10.0).round())
	_begin(b, i)
	for f: int in sides:
		_steps(b, _mid(h, f), way(h, f), _wide(h, f), h[5])
	if style != 10: # the shacks make do with a second door
		var faces := sides.duplicate()
		if h.size() > 11: # the ones inside a block have no front of their own
			faces.push_front(0)
		_trade(b, h, faces)
		for n in range(1, roundi(h[4] / 3.3)):
			var r := b.rng.randf()
			if r < 0.5: # one long balcony round the corner
				_gallery(b, h, faces, n * 3.3, style, col)
			elif r < 0.9:
				for f: int in faces:
					var w := _wide(h, f)
					var bays := maxi(1, roundi(w / 4.5))
					for j in bays:
						if b.rng.randf() < 0.6:
							var at := _mid(h, f) + way(h, f).orthogonal() * w * ((j + 0.5) / bays - 0.5)
							b._alley_balcony(at, way(h, f), way(h, f).orthogonal(), w / bays - 0.3, n * 3.3, style, col)
		if h.size() > 11 and h[14]: # the wall round a flat roof, or a cornice
			for f: int in sides:
				var trim := Color("f3ead2") if style == 8 else Color("4a5358") if style == 6 else col.lightened(0.1)
				var tall := 0.35 if style == 8 else 0.88
				b.block(_mid(h, f) + way(h, f) * (0.1 if style == 8 else -0.12), _top(h) + tall * 0.5 - 0.02, Vector3(_wide(h, f) - 0.24, tall, 0.4 if style == 8 else 0.18), way(h, f), trim)
	_end()
	return true

static func _top(h: Array) -> float:
	return roundi(h[4] / 3.3) * 3.3

static func _mid(h: Array, face: int) -> Vector2:
	return h[0] + way(h, face) * (h[3] if face % 2 == 0 else h[2])

static func _wide(h: Array, face: int) -> float:
	return (h[2] if face % 2 == 0 else h[3]) * 2.0

## The same shop on every side: its name by each corner, and one colour of awning.
static func _trade(b: CityBuilder, h: Array, faces: Array) -> void:
	var title: String = CityData.SHOP_SIGNS[b.rng.randi() % CityData.SHOP_SIGNS.size()]
	var cloth := b._pick(["b8402f", "2f6d58", "31589a", "c9a13b", "7d7a73"])
	var named := b.rng.randf() < 0.85
	var shaded := b.rng.randf() < 0.55
	for f: int in faces:
		var out := way(h, f)
		var along := out.orthogonal()
		var w := _wide(h, f)
		var mid := _mid(h, f)
		if named:
			var board := minf(w * 0.92, 4.4)
			var on := (w - board) * 0.5 - 0.15 if board < w * 0.9 else 0.0
			on *= 1.0 if (f + 1) % 4 in faces else -1.0
			b._sign(title, mid + along * on + out * 0.14, 3.05, board, 0.82, out)
		if shaded:
			var bs := CityBuilder.facing(out) * Basis(Vector3.RIGHT, 0.32)
			var deep := 1.7 if f == 0 else 1.0 # the side streets are narrow
			b._b.cube.add(Transform3D(bs.scaled_local(Vector3(w * 0.94, 0.08, deep)), b.v3(mid + out * deep * 0.47, 2.5)), Color(cloth.r, cloth.g, cloth.b, 0))

## A balcony along several faces of a house, joined where they meet.
static func _gallery(b: CityBuilder, h: Array, faces: Array, y: float, style: int, col: Color) -> void:
	var deep := b.rng.randf_range(0.7, 0.9)
	var slab := Color("f3ead2") if style == 8 else Color("6b4a35") if style == 7 else col.darkened(0.15)
	var rail := Color("f3ead2") if style == 8 else Color("5a3c2a") if style == 7 else b._pick(["3c4a45", "6b6257", "d8d2c0", "2f5a52", "31589a"])
	var wall := style != 8 and style != 7 and b.rng.randf() < 0.4
	for f: int in faces:
		var out := way(h, f)
		var along := out.orthogonal()
		var from := -_wide(h, f) * 0.5
		var to := -from
		if (f + 1) % 4 in faces: # this one takes the corner, the next one starts behind it
			to += deep
		else:
			to -= 0.1
		if not (f + 3) % 4 in faces:
			from += 0.1
		var w := to - from
		var at := _mid(h, f) + along * (from + to) * 0.5
		b.block(at + out * deep * 0.5, y + 0.06, Vector3(w, 0.16, deep), out, slab)
		var back := 0.0 if not (f + 3) % 4 in faces else deep # the rail does go all the way
		at -= along * back * 0.5
		w += back
		b.block(at + out * (deep - 0.05), y + 1.0, Vector3(w, 0.09, 0.1), out, rail)
		if wall:
			b.block(at + out * (deep - 0.05), y + 0.55, Vector3(w - 0.02, 0.85, 0.07), out, rail)
		else:
			var n := maxi(4, roundi(w / 0.7))
			for i in n + 1:
				b.block(at + out * (deep - 0.05) + along * w * (float(i) / n - 0.5) * 0.99, y + 0.55, Vector3(0.06, 0.85, 0.06), out, rail)
		if b.rng.randf() < 0.6:
			b.block(at + out * (deep - 0.2) + along * b.rng.randf_range(-0.3, 0.3) * w, y + 0.4, Vector3(minf(w * 0.4, 2.0), 0.6, 0.35), out, b._pick(CityBuilder.LEAF))
		for end: int in [-1, 1]: # and closes the open ends
			if not (f + 4 + end) % 4 in faces:
				b.block(at + along * w * 0.5 * end + out * deep * 0.5, y + 1.0, Vector3(0.08, 0.09, deep), out, rail)
				if wall:
					b.block(at + along * w * 0.5 * end + out * deep * 0.5, y + 0.55, Vector3(0.06, 0.85, deep), out, rail)
