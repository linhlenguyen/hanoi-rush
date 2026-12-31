class_name TapThe
## Khu tập thể: the big collective housing blocks of the 1960s to 80s. Shops fill
## the ground floor, and upstairs every family has hung a cage off its balcony.
## Four forms: the five-storey slab, the long low yellow one under a pitched roof of
## concrete panels, the great block and the small one, both caged in on all four sides.

const BAY := 3.4
const BAYS := 4                     ## flats side by side between two staircases
const STAIR := 3.0
const FLOORS := 5
const FH := 3.3
const DEEP := 9.6
const HALF := Vector2(23.4, 6.2)    ## the ground it takes, cages and forecourt included
const WALLS := ["d8bd7a", "cdb27c", "d3c49a", "c2b594", "d9b98c"]
const IRON := ["7a4a34", "8a5a3c", "5f7a72", "4f6f86", "8d9296", "6b6257"]
const YELLOW := ["dfb64c", "d8b05a", "e2c169", "d3a548", "dcbc72"]
const PAINTS := ["2f7d6b", "3f8f7c", "5f9a86", "2c5b9b", "6b8f4e", "9aa3a0", "7a4a34", "a8b0a6"]   ## what tin walls are painted
const CAGES := ["cage_bars", 0.19, "cage_belly", 0.15, "cage_tin", 0.12, "cage_open", 0.06, "cage_room", 0.14, "cage_half", 0.15, "cage_glass", 0.1, "cage_cloth", 0.09]
## How far each kind stands out from the wall.
const REACH := {"cage_bars": 1.25, "cage_belly": 1.56, "cage_tin": 1.3, "cage_open": 1.1, "cage_room": 1.9, "cage_half": 1.35, "cage_glass": 1.2, "cage_cloth": 1.45, "cage_window": 0.7}
## Tin roofs, over the cages and the lean-tos: teal, brick, blue, rust, green, grey and bleached.
const ROOFS := ["3f8f7c", "2f7d6b", "4fa08c", "a83a34", "b8483c", "c0605a", "2f6fb0", "4a8cc4", "8a5a40", "9a6a4c", "5f9a5a", "9aa09c", "7f8a8c", "c9bfa0"]
const PANELS := ["6f6558", "675e52", "776d5f", "5d554b", "6f6558", "3b3938"]   ## the roof slabs; the last is new tar
const TRADES := ["TẠP HÓA", "PHỞ BÒ", "BÚN CHẢ", "CẮT TÓC", "BIA HƠI", "CÀ PHÊ", "GIẶT LÀ", "PHOTOCOPY", "NHÀ THUỐC", "XÔI CHÈ", "SỬA XE", "MAY ĐO", "BÚN ĐẬU", "CƠM RANG", "TRÀ SỮA", "ĐIỆN THOẠI"]
## What the estates are called, and roughly where they are.
const ESTATES := [["KIM LIÊN", -215, 471], ["TRUNG TỰ", -311, 405], ["THÀNH CÔNG", -507, 146], ["GIẢNG VÕ", -342, 30],
	["BÁCH KHOA", -80, 456], ["VÂN HỒ", 37, 359], ["THÁI THỊNH", -526, 426], ["KHƯƠNG THƯỢNG", -450, 471], ["AN DƯƠNG", -66, -398]]

static func estate(p: Vector2) -> String:
	var best: Array = ESTATES[0]
	for e in ESTATES:
		if p.distance_to(Vector2(e[1], e[2])) < p.distance_to(Vector2(best[1], best[2])):
			best = e
	for e in CityData.ESTATES:
		if p.distance_to(Vector2(e[2], e[3])) < p.distance_to(Vector2(best[1], best[2])):
			best = [e[1], e[2], e[3]]
	for e in CityData.NAM_DONG:
		if p.distance_to(Vector2(e[1], e[2])) < p.distance_to(Vector2(best[1], best[2])):
			best = ["NAM ĐỒNG", e[1], e[2]]
	return best[0]

static func raise(b: CityBuilder, it: Dictionary) -> void:
	match it.kind:
		"tap_the_long": _low(b, it)
		"tap_the_great": _great(b, it)
		"tap_the_small": _small(b, it)
		_: _slab(b, it)

static func _slab(b: CityBuilder, it: Dictionary) -> void:
	var c := Vector2(it.at[0], it.at[1])
	var out := Vector2.DOWN.rotated(deg_to_rad(it.get("turn", 0.0)))
	var along := Vector2(out.y, -out.x)
	var z: float = it.get("scale", 1.0)
	var rng := b.rng
	b._reserved.add(c, along, (HALF + Vector2(1.5, 0)) * z) # the ends have cages as well
	CityBuilder.Batch.level = Terrain.h(c)
	var wall := b._pick(WALLS)
	var name_of := estate(c)
	var code := "%s%d" % [["A", "B", "C", "D", "E"][rng.randi() % 5], rng.randi_range(1, 12)]
	var wide := BAY * BAYS
	var shops := _trades(rng)
	for i in 3:
		_flats(b, c + along * (i - 1) * (wide + STAIR) * z, out, along, z, wall, shops.slice(i * BAYS, (i + 1) * BAYS), i - 1, name_of)
	for s: float in [-0.5, 0.5]:
		_stairs(b, c + along * s * (wide + STAIR) * z, out, along, z, wall, "%s - CỬA %d" % [code, 1 if s < 0.0 else 2])
	# life under the cages
	var front := c + out * (DEEP * 0.5 + 0.75) * z
	var kinds := ["pho", "cafe", "tra_da", "banh_mi_stand"]
	var first := rng.randi() % kinds.size()
	for i in 2:
		b.open_stall(front + along * (i * 2 - 1) * (wide + STAIR) * z, out, kinds[(first + i) % kinds.size()])
	for i in 7:
		var p := front + along * (i - 3) * 1.1 * z
		b.put("parked", p, 0.0, Vector3.ONE, along, b._pick(CityBuilder.BIKE_PAINT))
		b.solid.add(p, along, Vector2(0.25, 0.75), 1.0)
	CityBuilder.Batch.level = NAN
	for i in 3: # one for each staircase or so
		b.give_address(c + along * (i - 1) * 11.0 * z, c + along * (i - 1) * 11.0 * z + out * (DEEP * 0.5 + 0.9) * z, out, "Nhà %s TT %s" % [code, name_of.capitalize()])

## Four flats on each of the upper floors, over four shops.
static func _flats(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, z: float, wall: Color, shops: Array, end: int, name_of: String) -> void:
	var rng := b.rng
	var w := BAY * BAYS * z
	var tall := FLOORS * FH * z
	b.solid.add(c, along, Vector2(w, DEEP * z) * 0.5, tall)
	b._claim(c, out, w, DEEP * z, tall)
	b.put("house", c, tall * 0.5, Vector3(w, tall, DEEP * z), out, Color(wall.r, wall.g, wall.b, 12.0 + rng.randf_range(0.05, 0.95)))
	for f in 2:
		var face: Vector2 = out if f == 0 else -out
		for i in BAYS:
			var p := c + face * DEEP * 0.5 * z + along * (i - (BAYS - 1) * 0.5) * BAY * z
			for fl in range(1, FLOORS):
				if f == 1 and rng.randf() < 0.3:
					continue
				_hang(b, p, fl * FH * z, face, z, 1.0, 1.6 if f == 0 else 2.0)
				if rng.randf() < 0.22: # an air conditioner squeezed in below
					b.block(p + face * 0.3 + along * rng.randf_range(-1.0, 1.0) * z, (fl * FH - 0.42) * z, Vector3(0.8, 0.55, 0.42), face, Color("d5d8d6"))
			if f == 0:
				b._sign(shops[i], p + out * 0.16, 2.92 * z, BAY * 0.93 * z, 0.7 * z, out)
				if rng.randf() < 0.7:
					sheet(b, p, 2.6 * z, BAY * rng.randf_range(0.8, 1.0) * z, 1.4, out, 0.3)
		for i in BAYS + 1: # rain pipes between the flats
			if i % 2 == 0:
				b.block(c + face * (DEEP * 0.5 * z + 0.08) + along * (i - BAYS * 0.5) * BAY * z * 0.985, tall * 0.5, Vector3(0.13, tall, 0.13), face, Color("8b8577"))
	if end != 0: # the blank end wall carries the name
		var side := along * end
		b._sign("@TT " + name_of, c + side * (w * 0.5 + 0.06), 14.6 * z, 7.4 * z, 1.5 * z, side)
		for fl in range(1, FLOORS - 1): # cages and windows broken through it since
			for s: float in [-2.4, 2.4]:
				if rng.randf() < 0.5:
					_hang(b, c + side * w * 0.5 + out * s * z, fl * FH * z, side, z, 1.0, 1.45)
	# the roof: a parapet, tin sheds, tanks and aerials
	for face: Vector2 in [out, -out]:
		b.block(c + face * (DEEP * 0.5 * z - 0.1), tall + 0.4, Vector3(w, 0.8, 0.2), out, wall.darkened(0.12))
	if rng.randf() < 0.75:
		var at := c + along * rng.randf_range(-3.0, 3.0) - out * 1.2
		b.block(at, tall + 1.1, Vector3(5.2, 2.2, 4.4), out, wall.darkened(0.2))
		sheet(b, at - out * 2.7, tall + 2.7, 5.9, 5.4, out, 0.1)
		_under(b, at, tall + 2.2, Vector2(5.2, 4.4), 0.44, out, wall.darkened(0.2))
	for i in 3:
		b._tank(c + along * ((i - 1) * 4.4 + rng.randf_range(-0.6, 0.6)) + out * 2.9 * z, tall, along)
	for i in 2:
		_aerial(b, c + along * rng.randf_range(-5.0, 5.0) - out * 3.9 * z, tall, out)
	CityBuilder.Batch.owner = -1

## Open stairs behind a screen of pierced concrete.
static func _stairs(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, z: float, wall: Color, door: String) -> void:
	var tall := (FLOORS * FH + 1.4) * z
	var deep := (DEEP - 1.0) * z
	b.solid.add(c, along, Vector2(STAIR * z, deep) * 0.5, tall)
	b._claim(c, out, STAIR * z, deep, tall)
	b.put("house", c, tall * 0.5, Vector3(STAIR * z, tall, deep), out, Color(wall.r, wall.g, wall.b, 12.5))
	b._sign("@" + door, c + out * (deep * 0.5 + 0.1), 3.0 * z, 2.7 * z, 0.56 * z, out)
	b.block(c + out * (deep * 0.5 + 0.45), 2.55 * z, Vector3(2.8 * z, 0.14, 0.9), out, wall.darkened(0.25))
	CityBuilder.Batch.owner = -1

# ------------------------------------------------------------------ the other forms
static func _trades(rng: RandomNumberGenerator) -> Array:
	var shops := TRADES.duplicate()
	for i in range(shops.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = shops[i]
		shops[i] = shops[j]
		shops[j] = t
	return shops

static func _aerial(b: CityBuilder, q: Vector2, y: float, out: Vector2) -> void:
	b.block(q, y + 1.7, Vector3(0.06, 3.4, 0.06), out, Color("7b7e80"))
	for j in 3:
		b.block(q, y + 2.5 + j * 0.35, Vector3(1.1 - j * 0.25, 0.05, 0.05), out, Color("a9adb0"))

## A sheet of roofing: `p` and `y` are the middle of its upper edge, and it slopes away along `out`.
static func sheet(b: CityBuilder, p: Vector2, y: float, w: float, d: float, out: Vector2, tilt: float, col := Color.TRANSPARENT) -> void:
	if col.a == 0.0:
		col = b._pick(ROOFS).lightened(b.rng.randf_range(-0.12, 0.12))
	b._b.tin_sheet.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.RIGHT, tilt)).scaled_local(Vector3(w, 1, d)), CityBuilder.v3(p, y)), Color(col.r, col.g, col.b, 0))

## The walls of a room at p carried up to a sheet that slopes away along `out`: `rise` at the back, nothing in front.
static func _under(b: CityBuilder, p: Vector2, y: float, size: Vector2, rise: float, out: Vector2, col: Color) -> void:
	b.put("wedge", p, y, Vector3(size.x, rise, size.y), out, Color(col.r, col.g, col.b, 0))

## A cage on the wall at p with its floor at y, `wide` flats across and no deeper than `most`, under a roof of its own.
static func _hang(b: CityBuilder, p: Vector2, y: float, face: Vector2, z: float, wide := 1.0, most := 2.0) -> void:
	var rng := b.rng
	var kind := b._draw_from(CAGES)
	var iron := b._pick(PAINTS if kind in ["cage_room", "cage_half", "cage_tin"] else IRON).lightened(rng.randf_range(-0.08, 0.1))
	iron.a = rng.randf()
	var deep := minf(rng.randf_range(0.8, 1.15), most / REACH[kind])
	b.put(kind, p, y, Vector3(z * wide, z, z * deep), face, iron)
	if kind != "cage_open":
		sheet(b, p, y + 3.04 * z, (WIDE * wide + rng.randf_range(-0.05, 0.3)) * z, REACH[kind] * deep * z + rng.randf_range(0.25, 0.75), face, 0.14)

## A flat with nothing but its window: a small cage, a strip of tin against the rain, or bare.
static func _window(b: CityBuilder, p: Vector2, y: float, face: Vector2, z: float) -> void:
	var r := b.rng.randf()
	if r < 0.35:
		var iron := b._pick(IRON)
		iron.a = b.rng.randf()
		b.put("cage_window", p, y, Vector3.ONE * z, face, iron)
	if r < 0.75:
		sheet(b, p, y + 2.75 * z, b.rng.randf_range(1.7, 2.3) * z, b.rng.randf_range(0.6, 1.0), face, 0.3)
	if r > 0.6:
		b.block(p + face * 0.3 + face.orthogonal() * 1.25 * z, y + 0.7, Vector3(0.8, 0.55, 0.42), face, Color("d5d8d6"))

## Everything hung on one side of a block: `n` flats across, on the floors above the ground.
static func _side(b: CityBuilder, mid: Vector2, face: Vector2, n: int, bay: float, floors: int, z: float, busy: float, most := 2.0) -> void:
	var across := face.orthogonal()
	for fl in range(1, floors):
		var i := 0
		while i < n:
			var two := i + 1 < n and b.rng.randf() < 0.14 # one family with two flats
			var p := mid + across * (i + (1.0 if two else 0.5) - n * 0.5) * bay
			if b.rng.randf() < busy or two:
				_hang(b, p, fl * FH * z, face, z, (bay / BAY * (2.05 if two else 1.0)) / z, most)
			else:
				_window(b, p, fl * FH * z, face, z)
			i += 2 if two else 1

## Lean-tos all along the foot of a wall: shops, kitchens and sheds, each under its own tin. `gaps` stay open.
static func _sheds(b: CityBuilder, mid: Vector2, face: Vector2, long: float, deep: float, shops: Array, gaps: Array = []) -> void:
	var rng := b.rng
	var across := face.orthogonal()
	var s := -long * 0.5
	while s < long * 0.5 - 1.5:
		var w := minf(rng.randf_range(2.3, 5.4), long * 0.5 - s)
		var stop := INF
		for g: float in gaps:
			if g + 1.2 > s:
				stop = minf(stop, g)
		if s + w > stop - 1.2:
			w = stop - 1.2 - s
			if w < 1.5:
				s = stop + 1.2
				continue
		var d := deep * rng.randf_range(0.72, 1.0)
		var tall := rng.randf_range(2.25, 2.9)
		var p := mid + across * (s + w * 0.5)
		s += w
		if rng.randf() < 0.12: # a yard with a few pots and a bike
			b.put("parked", p + face * 0.9, 0.0, Vector3.ONE, across, b._pick(CityBuilder.BIKE_PAINT))
			b.solid.add(p + face * 0.9, across, Vector2(0.75, 0.3), 1.0)
			continue
		var c := p + face * d * 0.5
		b.solid.add(c, across, Vector2(w - 0.06, d) * 0.5, tall)
		var wall := b._pick(["b9ad92", "cfc6a8", "8fa39a", "a8937a", "d8cfb8", "7f9a92"])
		b.put("house", c, tall * 0.5, Vector3(w - 0.06, tall, d), face, Color(wall.r, wall.g, wall.b, 10.0 + rng.randf_range(0.05, 0.95)))
		var tilt := rng.randf_range(0.16, 0.26)
		var col := b._pick(ROOFS).lightened(rng.randf_range(-0.12, 0.12))
		var up := tall + (d + 0.1) * tan(tilt) + 0.04
		sheet(b, p, up, w + rng.randf_range(0.0, 0.3), (d + rng.randf_range(0.3, 0.6)) / cos(tilt), face, tilt, col)
		if rng.randf() < 0.3: # patched with another one
			sheet(b, p + across * rng.randf_range(-0.25, 0.25) * w, up + 0.06, w * 0.4, d * rng.randf_range(0.5, 0.9), face, tilt)
		if not shops.is_empty() and w > 2.2 and rng.randf() < 0.75:
			b._sign(shops.pop_back(), c + face * (d * 0.5 + 0.07), tall - 0.32, minf(w * 0.8, 3.2), 0.52, face)

## A way in between the lean-tos.
static func _door(b: CityBuilder, wall_at: Vector2, face: Vector2, title: String, wall: Color) -> void:
	b.block(wall_at + face * 0.04, 1.15, Vector3(1.3, 2.3, 0.08), face, Color("1c1f1f"))
	b.block(wall_at + face * 0.5, 2.5, Vector3(2.2, 0.12, 1.0), face, wall.darkened(0.25))
	b._sign("@" + title, wall_at + face * 0.09, 2.86, 2.2, 0.46, face)

## The block's number, white on blue enamel, on its end wall.
static func _plate(b: CityBuilder, code: String, at: Vector2, face: Vector2, z: float) -> void:
	b._sign("#" + code, at + face * 0.06, 2.95 * z, 2.3 * z, 0.58 * z, face)

static func _frame(b: CityBuilder, it: Dictionary, half: Vector2) -> Array:
	var c := Vector2(it.at[0], it.at[1])
	var out := Vector2.DOWN.rotated(deg_to_rad(it.get("turn", 0.0)))
	var along := Vector2(out.y, -out.x)
	var z: float = it.get("scale", 1.0)
	b._reserved.add(c, along, half * z)
	CityBuilder.Batch.level = Terrain.h(c)
	return [c, out, along, z, "%s%d" % [["A", "B", "C", "D", "E"][b.rng.randi() % 5], b.rng.randi_range(1, 24)]]

static func _body(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, w: float, deep: float, tall: float, wall: Color, style: float) -> void:
	b.solid.add(c, along, Vector2(w, deep) * 0.5, tall)
	b._claim(c, out, w, deep, tall)
	b.put("house", c, tall * 0.5, Vector3(w, tall, deep), out, Color(wall.r + 2.0, wall.g + 2.0, wall.b, style + b.rng.randf_range(0.05, 0.95)))

## A pitched roof of concrete panels, black with age, with a strip of new tin here and there.
static func _pitched(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, w: float, deep: float, tall: float, wall: Color, tin: bool) -> void:
	var rng := b.rng
	var rise := deep * 0.25
	b._b.gable.add(Transform3D(CityBuilder.facing(along).scaled_local(Vector3(deep, rise, w)), CityBuilder.v3(c, tall)), Color(wall.r, wall.g, wall.b, 0).darkened(0.1) * Color(1, 1, 1, 0))
	var n := roundi(w / BAY)
	var bay := (w + 0.7) / n
	var tilt := atan(rise / (deep * 0.5))
	var slope := (deep * 0.5 + 0.5) / cos(tilt)
	if tin: # all of it tin by now, no two sheets alike
		var main := b._pick(ROOFS)
		for face: Vector2 in [out, -out]:
			for i in n:
				sheet(b, c + along * (i + 0.5 - n * 0.5) * bay, tall + rise + 0.14 + 0.02 * (i % 2), bay * 1.03, slope, face, tilt, (main if rng.randf() < 0.65 else b._pick(ROOFS)).lightened(rng.randf_range(-0.1, 0.1)))
	else:
		for i in n:
			var col := b._pick(PANELS).lightened(rng.randf_range(-0.05, 0.08))
			b._b.roof_panel.add(Transform3D(CityBuilder.facing(out).scaled_local(Vector3(bay, rise + 0.35, deep + 1.0)), CityBuilder.v3(c + along * (i + 0.5 - n * 0.5) * bay, tall - 0.12)), Color(col.r, col.g, col.b, 0))
		for i in 2:
			if rng.randf() < 0.7:
				var many := rng.randi_range(1, 2)
				sheet(b, c + along * (rng.randi() % (n - 1) + 1 - n * 0.5) * bay, tall + rise + 0.42, bay * many * 0.98, slope * rng.randf_range(0.6, 1.0), out if i == 0 else -out, tilt)
	var from := rng.randf_range(-0.35, 0.1) * w # the water tanks stand together
	for i in clampi(n, 3, 6):
		var q := c + along * (from + i * 1.7) + out * (0.9 if i % 2 else -0.9)
		b._tank(q, tall + rise * (1.0 - 0.9 / (deep * 0.5)) + 0.3, along)
	for i in 2:
		_aerial(b, c + along * rng.randf_range(-0.45, 0.45) * w, tall + rise * 0.9, out)

## Three or four storeys of yellow limewash, forty metres long, with lean-tos on both sides.
static func _low(b: CityBuilder, it: Dictionary) -> void:
	var f := _frame(b, it, HALF)
	var c: Vector2 = f[0]
	var out: Vector2 = f[1]
	var along: Vector2 = f[2]
	var z: float = f[3]
	var rng := b.rng
	var wall := b._pick(YELLOW)
	var floors := 4 if rng.randf() < 0.4 else 3
	var w := BAY * 13 * z
	var deep := 8.4 * z
	var tall := (floors * FH + 0.3) * z
	_body(b, c, out, along, w, deep, tall, wall, 13.0)
	var shops := _trades(rng)
	var ways := [-14.0 * z, 0.0, 14.0 * z]
	for face: Vector2 in [out, -out]:
		var mid := c + face * deep * 0.5
		_side(b, mid, face, 13, w / 13.0, floors, z, 0.7 if face == out else 0.5, 1.9)
		_sheds(b, mid, face, w, 2.0 * z, shops, ways if face == out else [])
	for s: float in [-1.0, 1.0]:
		_side(b, c + along * s * w * 0.5, along * s, 2, deep * 0.5, floors, z, 0.35, 1.3)
		_plate(b, f[4], c + along * s * w * 0.5, along * s, z)
	for i in 3:
		_door(b, c + along * ways[i] + out * deep * 0.5, out, "%s - CỬA %d" % [f[4], i + 1], wall)
	_pitched(b, c, out, along, w, deep, tall, wall, false)
	_done(b, c, out, along, f[4], ways, deep * 0.5 + 2.2 * z)

## The great block: as deep as it can be with flats on all four sides, and every one has built outwards.
static func _great(b: CityBuilder, it: Dictionary) -> void:
	var f := _frame(b, it, Vector2(14.4, 9.3))
	var c: Vector2 = f[0]
	var out: Vector2 = f[1]
	var along: Vector2 = f[2]
	var z: float = f[3]
	var rng := b.rng
	var wall := b._pick(YELLOW + WALLS)
	var floors := rng.randi_range(5, 7)
	var w := BAY * 7 * z
	var deep := BAY * 4 * z
	var tall := floors * FH * z
	_body(b, c, out, along, w, deep, tall, wall, 12.0)
	var shops := _trades(rng)
	for q in [[out, 7, w, deep, [0.0]], [-out, 7, w, deep, [0.0]], [along, 4, deep, w, []], [-along, 4, deep, w, []]]:
		var mid: Vector2 = c + q[0] * q[3] * 0.5
		_side(b, mid, q[0], q[1], BAY * z, floors, z, 0.86)
		_sheds(b, mid, q[0], q[2], 2.3 * z, shops, q[4])
	_door(b, c + out * deep * 0.5, out, f[4] + " - CỬA 1", wall)
	_door(b, c - out * deep * 0.5, -out, f[4] + " - CỬA 2", wall)
	# a second village on the roof
	for face: Vector2 in [out, -out]:
		b.block(c + face * (deep * 0.5 - 0.1), tall + 0.4, Vector3(w, 0.8, 0.2), out, wall.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		b.block(c + along * s * (w * 0.5 - 0.1), tall + 0.4, Vector3(0.2, 0.8, deep), out, wall.darkened(0.12))
	for i in 4:
		var at := c + along * ((i - 1.5) * 5.6 + rng.randf_range(-0.4, 0.4)) * z + out * (2.9 if i % 2 else -2.9) * z
		var size := Vector2(rng.randf_range(4.0, 5.2), rng.randf_range(4.2, 5.8)) * z
		var up := rng.randf_range(2.3, 2.9)
		b.put("house", at, tall + up * 0.5, Vector3(size.x, up, size.y), out, Color(wall.r, wall.g, wall.b, 10.0 + rng.randf_range(0.05, 0.95)))
		sheet(b, at - out * (size.y * 0.5 + 0.3), tall + up + 0.1 + size.y * 0.13, size.x + 0.8, size.y + 1.0, out, 0.12)
		_under(b, at, tall + up, size, 0.04 + size.y * 0.13, out, wall)
	for i in 7:
		b._tank(c + along * ((i - 3) * 1.9 + rng.randf_range(-0.2, 0.2)) * z + out * (rng.randf_range(-0.5, 0.5)) * z, tall, along)
	for i in 4:
		_aerial(b, c + along * rng.randf_range(-10.0, 10.0) * z + out * rng.randf_range(-5.5, 5.5) * z, tall, out)
	_done(b, c, out, along, f[4], [-5.0 * z, 5.0 * z], deep * 0.5 + 2.5 * z)

## One staircase and a patchwork roof.
static func _small(b: CityBuilder, it: Dictionary) -> void:
	var f := _frame(b, it, Vector2(8.4, 6.3))
	var c: Vector2 = f[0]
	var out: Vector2 = f[1]
	var along: Vector2 = f[2]
	var z: float = f[3]
	var rng := b.rng
	var wall := b._pick(YELLOW + ["c9d3c0", "d9c48e"])
	var floors := rng.randi_range(3, 5)
	var w := BAY * 4 * z
	var deep := 8.4 * z
	var tall := (floors * FH + 0.3) * z
	_body(b, c, out, along, w, deep, tall, wall, 13.0)
	var shops := _trades(rng)
	for face: Vector2 in [out, -out]:
		_side(b, c + face * deep * 0.5, face, 4, BAY * z, floors, z, 0.8, 1.9)
		_sheds(b, c + face * deep * 0.5, face, w, 2.0 * z, shops, [0.0] if face == out else [])
	for s: float in [-1.0, 1.0]:
		_side(b, c + along * s * w * 0.5, along * s, 2, deep * 0.5, floors, z, 0.65, 1.5)
	_door(b, c + out * deep * 0.5, out, "CỬA 1", wall)
	for s: float in [-1.0, 1.0]:
		_plate(b, f[4], c + along * s * w * 0.5, along * s, z)
	_pitched(b, c, out, along, w, deep, tall, wall, true)
	_done(b, c, out, along, f[4], [0.0], deep * 0.5 + 2.2 * z)

## Its doors get addresses.
static func _done(b: CityBuilder, c: Vector2, out: Vector2, along: Vector2, code: String, ways: Array, reach: float) -> void:
	CityBuilder.Batch.owner = -1
	CityBuilder.Batch.level = NAN
	for s: float in ways:
		b.give_address(c + along * s, c + along * s + out * reach, out, "Nhà %s TT %s" % [code, estate(c).capitalize()])

# ------------------------------------------------------------------ roofing
## One sheet, a metre by a metre: its upper edge along x at the origin, running out along z. Instance colour.
static func tin_sheet(k: MeshKit) -> void:
	k.box(Vector3(0, -0.02, 0.5), Vector3(1, 0.04, 1), Color.WHITE, MeshKit.PAINT)
	for i in 9: # corrugations, seen as lines of shade
		k.box(Vector3((i - 4) * 0.111, 0.004, 0.5), Vector3(0.03, 0.012, 1), Color("bcbcbc"), MeshKit.TINT)
	k.box(Vector3(0.23, 0.006, 0.86), Vector3(0.44, 0.01, 0.28), Color("8a5f45")) # rust at the lower edge
	k.box(Vector3(-0.3, 0.006, 0.95), Vector3(0.3, 0.01, 0.1), Color("7a5038"))

## What fills the gap between a flat room and a sloping roof: a metre high at the back, down to nothing in front.
static func wedge(k: MeshKit) -> void:
	k.quad(Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 1, -0.5), Vector3(-0.5, 1, -0.5), Vector3(0, 0, -1), Color.WHITE, MeshKit.PAINT)
	k.quad(Vector3(-0.5, 1, -0.5), Vector3(0.5, 1, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5), Vector3(0, 1, 1), Color.WHITE, MeshKit.PAINT)
	for s: float in [-0.5, 0.5]:
		k.tri(Vector3(s, 0, -0.5), Vector3(s, 1, -0.5), Vector3(s, 0, 0.5), Vector3(s, 0, 0), Color.WHITE, MeshKit.PAINT)

## One bay of a pitched roof, a metre each way, the ridge along x at the top: three slabs a side, lapped, and the beam between bays.
static func roof_panel(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var a := j / 3.0
			var z := (j + 1) / 3.0
			var lap := 0.03 * (3 - j) / 3.0
			k.quad(Vector3(-0.5, 1.0 - a + lap, s * a * 0.5), Vector3(0.5, 1.0 - a + lap, s * a * 0.5), Vector3(0.5, 1.0 - z + lap, s * z * 0.5), Vector3(-0.5, 1.0 - z + lap, s * z * 0.5), Vector3(0, 1, s), Color.WHITE, MeshKit.PAINT)
			k.quad(Vector3(-0.5, 1.0 - z + lap, s * z * 0.5), Vector3(0.5, 1.0 - z + lap, s * z * 0.5), Vector3(0.5, 0.97 - z + lap - 0.03, s * z * 0.5), Vector3(-0.5, 0.97 - z + lap - 0.03, s * z * 0.5), Vector3(0, 0, s), Color("7a7a7a"), MeshKit.TINT)
			k.quad(Vector3(-0.5, 1.0 - z + lap + 0.05, s * (z * 0.5 - 0.02)), Vector3(0.5, 1.0 - z + lap + 0.05, s * (z * 0.5 - 0.02)), Vector3(0.5, 1.0 - z + lap + 0.004, s * z * 0.5), Vector3(-0.5, 1.0 - z + lap + 0.004, s * z * 0.5), Vector3(0, 1, s), Color("f4f4f4"), MeshKit.TINT)
		k.quad(Vector3(0.44, 1.07, 0), Vector3(0.5, 1.07, 0), Vector3(0.5, 0.05, s * 0.5), Vector3(0.44, 0.05, s * 0.5), Vector3(0, 1, s), Color("8f8473"))
		k.quad(Vector3(0.42, 1.035, 0), Vector3(0.44, 1.035, 0), Vector3(0.44, 0.02, s * 0.5), Vector3(0.42, 0.02, s * 0.5), Vector3(0, 1, s), Color("8c8c8c"), MeshKit.TINT)
	k.box(Vector3(0, 1.05, 0), Vector3(1, 0.08, 0.05), Color("8a806f"))

# ------------------------------------------------------------------ the cages
const WIDE := 3.12

## Hung on a wall behind z = 0, with its floor at y = 0. Instance colour: the iron; its alpha picks the washing.
static func cage(k: MeshKit, kind: String) -> void:
	var slab := Color("9a9284")
	var w := WIDE
	if kind != "cage_window":
		k.box(Vector3(0, 0.02, 0.55), Vector3(w, 0.16, 1.1), slab)
	match kind:
		"cage_open": # as it was built: a parapet and nothing else
			k.box(Vector3(0, 0.55, 1.05), Vector3(w, 0.9, 0.1), Color("cbb98f"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 - 0.05), 0.55, 0.55), Vector3(0.1, 0.9, 1.0), Color("cbb98f"))
			_plants(k, 0.98, 1.15, 5)
			_washing(k, 0.7, 2.35)
		"cage_bars":
			var d := 1.25
			for i in 12:
				k.box(Vector3((i / 11.0 - 0.5) * (w - 0.08), 1.42, d), Vector3(0.05, 2.7, 0.05), Color.WHITE, MeshKit.PAINT)
			for s in [-1.0, 1.0]:
				for i in 3:
					k.box(Vector3(s * (w * 0.5 - 0.04), 1.42, 0.15 + i * 0.38), Vector3(0.05, 2.7, 0.05), Color.WHITE, MeshKit.PAINT)
				for y in [0.95, 2.0]:
					k.box(Vector3(s * (w * 0.5 - 0.04), y, d * 0.5), Vector3(0.05, 0.06, d), Color.WHITE, MeshKit.PAINT)
			for y in [0.1, 0.95, 2.0, 2.75]:
				k.box(Vector3(0, y, d), Vector3(w, 0.07, 0.07), Color.WHITE, MeshKit.PAINT)
			_plants(k, 1.05, 0.3, 4)
			_washing(k, 0.75, 2.45)
		"cage_belly": # bulging like a bird cage, so that the pots have room
			var line := [Vector2(1.0, 0.08), Vector2(1.5, 0.42), Vector2(1.56, 0.95), Vector2(1.12, 1.6), Vector2(1.12, 2.8)]
			for i in 10:
				var x := (i / 9.0 - 0.5) * (w - 0.08)
				for j in line.size() - 1:
					Models._bar(k, Vector3(x, line[j].y, line[j].x), Vector3(x, line[j + 1].y, line[j + 1].x), 0.05, Color.WHITE, MeshKit.PAINT)
			for q: Vector2 in line:
				k.box(Vector3(0, q.y, q.x), Vector3(w, 0.06, 0.06), Color.WHITE, MeshKit.PAINT)
				for s in [-1.0, 1.0]:
					k.box(Vector3(s * (w * 0.5 - 0.04), q.y, q.x * 0.5), Vector3(0.05, 0.05, q.x), Color.WHITE, MeshKit.PAINT)
			for s in [-1.0, 1.0]:
				for i in 2:
					k.box(Vector3(s * (w * 0.5 - 0.04), 1.42, 0.35 + i * 0.4), Vector3(0.05, 2.7, 0.05), Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(0, 0.12, 1.2), Vector3(w - 0.2, 0.05, 0.5), Color("6f675a"))
			_plants(k, 1.25, 0.34, 6)
			_washing(k, 0.6, 2.5)
		"cage_tin": # closed in to make another room
			var d := 1.3
			k.box(Vector3(0, 0.62, d * 0.5), Vector3(w, 1.15, d), Color.WHITE, MeshKit.PAINT)
			for i in 11: # corrugations
				k.box(Vector3((i / 10.0 - 0.5) * (w - 0.15), 0.62, d + 0.02), Vector3(0.1, 1.1, 0.05), Color("a8aaa5"))
			k.box(Vector3(0, 1.72, d * 0.5), Vector3(w - 0.06, 1.05, d - 0.08), Color("2c3a42"), Vector2(0, 0.12))
			for i in 7:
				k.box(Vector3((i / 6.0 - 0.5) * (w - 0.06), 1.72, d), Vector3(0.06, 1.1, 0.06), Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(-0.75, 1.72, d - 0.02), Vector3(0.85, 0.98, 0.03), Color("ffd98a"), Vector2(0, 0.45))
			k.box(Vector3(0, 2.5, d * 0.5), Vector3(w, 0.55, d), Color("8f938f"))
			k.box(Vector3(0.95, 0.75, d + 0.2), Vector3(0.75, 0.5, 0.34), Color("d9dcd8"))

		"cage_room": # a whole room of tin on two struts
			var d := 1.9
			k.box(Vector3(0, 1.4, d * 0.5), Vector3(w, 2.75, d), Color.WHITE, MeshKit.PAINT)
			for i in 14:
				k.box(Vector3((i / 13.0 - 0.5) * (w - 0.1), 1.4, d + 0.005), Vector3(0.035, 2.75, 0.02), Color("a4a4a4"), MeshKit.TINT)
			for s in [-1.0, 1.0]:
				for i in 8:
					k.box(Vector3(s * (w * 0.5 + 0.005), 1.4, (i + 0.5) / 8.0 * d), Vector3(0.02, 2.75, 0.035), Color("a4a4a4"), MeshKit.TINT)
				Models._bar(k, Vector3(s * 1.35, -1.0, 0.05), Vector3(s * 1.35, -0.02, 1.6), 0.08, Color("5a4a40"))
			k.box(Vector3(0.6, 1.62, d + 0.02), Vector3(1.5, 1.1, 0.06), Color("22292c"), Vector2(0, 0.3))
			for i in 7:
				k.box(Vector3(0.6 + (i / 6.0 - 0.5) * 1.5, 1.62, d + 0.08), Vector3(0.045, 1.14, 0.045), Color("b9bdb8"))
			for y in [1.06, 1.62, 2.18]:
				k.box(Vector3(0.6, y, d + 0.08), Vector3(1.56, 0.05, 0.05), Color("b9bdb8"))
			k.box(Vector3(-0.95, 0.5, d + 0.2), Vector3(0.75, 0.52, 0.36), Color("d9dcd8"))
		"cage_half": # tin to the waist, bars above
			var d := 1.35
			k.box(Vector3(0, 0.6, d), Vector3(w, 1.05, 0.06), Color.WHITE, MeshKit.PAINT)
			for i in 12:
				k.box(Vector3((i / 11.0 - 0.5) * (w - 0.1), 0.6, d + 0.035), Vector3(0.03, 1.05, 0.02), Color("a4a4a4"), MeshKit.TINT)
			for i in 9:
				k.box(Vector3((i / 8.0 - 0.5) * (w - 0.06), 1.95, d), Vector3(0.05, 1.7, 0.05), Color.WHITE, MeshKit.PAINT)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 - 0.03), 0.6, d * 0.5), Vector3(0.06, 1.05, d), Color.WHITE, MeshKit.PAINT)
				for i in 3:
					k.box(Vector3(s * (w * 0.5 - 0.03), 1.95, 0.2 + i * 0.4), Vector3(0.05, 1.7, 0.05), Color.WHITE, MeshKit.PAINT)
			for y in [1.55, 2.78]:
				k.box(Vector3(0, y, d), Vector3(w, 0.06, 0.06), Color.WHITE, MeshKit.PAINT)
			_plants(k, d + 0.2, 1.2, 3)
			_washing(k, 0.7, 2.5)
		"cage_glass": # glazed in, by the ones with money
			var d := 1.2
			k.box(Vector3(0, 0.55, d * 0.5), Vector3(w, 0.95, d), Color("d8cfb4"))
			k.box(Vector3(0, 1.9, d * 0.5), Vector3(w - 0.06, 1.75, d - 0.06), Color("7f9ca4"), Vector2(0, 0.22))
			for i in 5:
				k.box(Vector3((i / 4.0 - 0.5) * (w - 0.07), 1.9, d), Vector3(0.08, 1.8, 0.07), Color("e6e8e5"))
			for y in [1.05, 2.3, 2.78]:
				k.box(Vector3(0, y, d), Vector3(w, 0.07, 0.07), Color("e6e8e5"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 - 0.02), 1.9, d * 0.5), Vector3(0.05, 1.8, 0.08), Color("e6e8e5"))
			k.box(Vector3(-0.38, 1.66, d + 0.01), Vector3(0.66, 1.1, 0.03), Color("e9dcc0"), Vector2(0, 0.5))
		"cage_cloth": # a parapet behind a striped awning
			k.box(Vector3(0, 0.55, 1.05), Vector3(w, 0.9, 0.1), Color("d3bd8a"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 - 0.05), 0.55, 0.55), Vector3(0.1, 0.9, 1.0), Color("d3bd8a"))
				k.box(Vector3(s * (w * 0.5 - 0.05), 1.9, 1.05), Vector3(0.07, 1.8, 0.07), Color("8d9296"))
			for i in 8:
				k.box(Vector3((i - 3.5) * w / 8.0, 2.3, 1.22), Vector3(w / 8.0, 1.15, 0.03), Color.WHITE if i % 2 else Color("ece8dc"), MeshKit.PAINT if i % 2 else MeshKit.PLAIN, Basis(Vector3.RIGHT, -0.35))
			_plants(k, 0.98, 1.15, 5)
		"cage_window": # a basket round one window
			var d := 0.7
			for y in [0.8, 1.55, 2.4]:
				k.box(Vector3(0, y, d), Vector3(1.6, 0.05, 0.05), Color.WHITE, MeshKit.PAINT)
				for s in [-1.0, 1.0]:
					k.box(Vector3(s * 0.78, y, d * 0.5), Vector3(0.05, 0.05, d), Color.WHITE, MeshKit.PAINT)
			for i in 7:
				k.box(Vector3((i / 6.0 - 0.5) * 1.56, 1.6, d), Vector3(0.04, 1.6, 0.04), Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(0, 0.78, d * 0.5), Vector3(1.56, 0.04, d), Color("6f675a"))
			for i in 3:
				k.box(Vector3((i - 1) * 0.45, 0.93, 0.45), Vector3(0.24, 0.24, 0.24), Color("a8583a"))
				k.box(Vector3((i - 1) * 0.45, 1.2 + 0.06 * i, 0.45), Vector3(0.36, 0.36, 0.34), [Color("4f7d3a"), Color("6d9447"), Color("3f6b45")][i])

static func _plants(k: MeshKit, z: float, y: float, n: int) -> void:
	for i in n:
		var x := (float(i) / (n - 1) - 0.5) * (WIDE - 0.7) + 0.09 * (i % 2)
		k.box(Vector3(x, y, z), Vector3(0.26, 0.24, 0.24), Color("a8583a") if i % 3 else Color("e4e1d6"))
		k.box(Vector3(x, y + 0.3 + 0.05 * (i % 3), z), Vector3(0.4, 0.42 + 0.1 * (i % 2), 0.36), [Color("4f7d3a"), Color("6d9447"), Color("3f6b45")][i % 3], MeshKit.PLAIN, Basis(Vector3.UP, 0.5 * i))

static func _washing(k: MeshKit, z: float, y: float) -> void:
	k.box(Vector3(0, y, z), Vector3(WIDE - 0.2, 0.04, 0.04), Color("c8c8c8"))
	for i in 5:
		var x := (i - 2) * 0.52
		k.box(Vector3(x, y - 0.36, z), Vector3(0.4, 0.66 if i % 2 else 0.5, 0.05), [Color("e9e6df"), Color.WHITE, Color("8fb0c9"), Color.WHITE, Color("c98a86")][i], MeshKit.CLOTH if i % 2 else MeshKit.PLAIN)
