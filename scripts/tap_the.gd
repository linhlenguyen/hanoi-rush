class_name TapThe
## Khu tập thể: the big collective housing blocks of the 1960s to 80s. Shops fill
## the ground floor, and upstairs every family has hung a cage off its balcony.

const BAY := 3.4
const BAYS := 4                     ## flats side by side between two staircases
const STAIR := 3.0
const FLOORS := 5
const FH := 3.3
const DEEP := 9.6
const HALF := Vector2(23.4, 6.2)    ## the ground it takes, cages and forecourt included
const WALLS := ["d8bd7a", "cdb27c", "d3c49a", "c2b594", "d9b98c"]
const IRON := ["7a4a34", "8a5a3c", "5f7a72", "4f6f86", "8d9296", "6b6257"]
const CAGES := ["cage_bars", 0.36, "cage_belly", 0.3, "cage_tin", 0.26, "cage_open", 0.08]
const TRADES := ["TẠP HÓA", "PHỞ BÒ", "BÚN CHẢ", "CẮT TÓC", "BIA HƠI", "CÀ PHÊ", "GIẶT LÀ", "PHOTOCOPY", "NHÀ THUỐC", "XÔI CHÈ", "SỬA XE", "MAY ĐO", "BÚN ĐẬU", "CƠM RANG", "TRÀ SỮA", "ĐIỆN THOẠI"]
## What the estates are called, and roughly where they are.
const ESTATES := [["KIM LIÊN", -215, 471], ["TRUNG TỰ", -311, 405], ["THÀNH CÔNG", -507, 146], ["GIẢNG VÕ", -342, 30],
	["BÁCH KHOA", -80, 456], ["VÂN HỒ", 37, 359], ["THÁI THỊNH", -526, 426], ["KHƯƠNG THƯỢNG", -450, 471], ["AN DƯƠNG", -66, -398]]

static func estate(p: Vector2) -> String:
	var best: Array = ESTATES[0]
	for e in ESTATES:
		if p.distance_to(Vector2(e[1], e[2])) < p.distance_to(Vector2(best[1], best[2])):
			best = e
	return best[0]

static func raise(b: CityBuilder, it: Dictionary) -> void:
	var c := Vector2(it.at[0], it.at[1])
	var out := Vector2.DOWN.rotated(deg_to_rad(it.get("turn", 0.0)))
	var along := Vector2(out.y, -out.x)
	var z: float = it.get("scale", 1.0)
	var rng := b.rng
	b._reserved.add(c, along, HALF * z)
	CityBuilder.Batch.level = Terrain.h(c)
	var wall := b._pick(WALLS)
	var name_of := estate(c)
	var code := "%s%d" % [["A", "B", "C", "D", "E"][rng.randi() % 5], rng.randi_range(1, 12)]
	var wide := BAY * BAYS
	var shops := TRADES.duplicate()
	for i in range(shops.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = shops[i]
		shops[i] = shops[j]
		shops[j] = t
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
				var iron := b._pick(IRON).lightened(rng.randf_range(-0.08, 0.1))
				iron.a = rng.randf()
				b.put(b._draw_from(CAGES), p, fl * FH * z, Vector3(z, z, z * rng.randf_range(0.85, 1.05)), face, iron)
				if rng.randf() < 0.22: # an air conditioner squeezed in below
					b.block(p + face * 0.3 + along * rng.randf_range(-1.0, 1.0) * z, (fl * FH - 0.42) * z, Vector3(0.8, 0.55, 0.42), face, Color("d5d8d6"))
			if f == 0:
				b._sign(shops[i], p + out * 0.16, 2.92 * z, BAY * 0.93 * z, 0.7 * z, out)
				if rng.randf() < 0.7:
					var tin := b._pick(["b8402f", "2f6d58", "31589a", "c9a13b", "7d7a73"])
					b._b.cube.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.RIGHT, 0.3)).scaled_local(Vector3(BAY * 0.95 * z, 0.07, 1.4)), CityBuilder.v3(p + out * 0.72, 2.38 * z)), Color(tin.r, tin.g, tin.b, 0))
		for i in BAYS + 1: # rain pipes between the flats
			if i % 2 == 0:
				b.block(c + face * (DEEP * 0.5 * z + 0.08) + along * (i - BAYS * 0.5) * BAY * z * 0.985, tall * 0.5, Vector3(0.13, tall, 0.13), face, Color("8b8577"))
	if end != 0: # the blank end wall carries the name
		var side := along * end
		b._sign("@TT " + name_of, c + side * (w * 0.5 + 0.06), 13.4 * z, 7.4 * z, 1.5 * z, side)
	# the roof: a parapet, tin sheds, tanks and aerials
	for face: Vector2 in [out, -out]:
		b.block(c + face * (DEEP * 0.5 * z - 0.1), tall + 0.4, Vector3(w, 0.8, 0.2), out, wall.darkened(0.12))
	if rng.randf() < 0.75:
		var at := c + along * rng.randf_range(-3.0, 3.0) - out * 1.2
		b.block(at, tall + 1.1, Vector3(5.2, 2.2, 4.4), out, wall.darkened(0.2))
		b._b.cube.add(Transform3D((CityBuilder.facing(out) * Basis(Vector3.RIGHT, 0.1)).scaled_local(Vector3(5.9, 0.1, 5.4)), CityBuilder.v3(at, tall + 2.45)), b._pick(CityBuilder.TIN) * Color(1, 1, 1, 0))
	for i in 3:
		b._tank(c + along * ((i - 1) * 4.4 + rng.randf_range(-0.6, 0.6)) + out * 2.9 * z, tall, along)
	for i in 2:
		var q := c + along * rng.randf_range(-5.0, 5.0) - out * 3.9 * z
		b.block(q, tall + 1.7, Vector3(0.06, 3.4, 0.06), out, Color("7b7e80"))
		for j in 3:
			b.block(q, tall + 2.5 + j * 0.35, Vector3(1.1 - j * 0.25, 0.05, 0.05), out, Color("a9adb0"))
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

# ------------------------------------------------------------------ the cages
const WIDE := 3.12

## Hung on a wall behind z = 0, with its floor at y = 0. Instance colour: the iron; its alpha picks the washing.
static func cage(k: MeshKit, kind: String) -> void:
	var slab := Color("9a9284")
	var w := WIDE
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
			k.box(Vector3(0, 2.92, 0.72), Vector3(w + 0.1, 0.06, 1.62), Color("7f8a8c"), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.14))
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
			k.box(Vector3(0, 2.9, 0.75), Vector3(w + 0.12, 0.07, 1.7), Color("7d5a48"), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.13))
			k.box(Vector3(0.95, 0.75, d + 0.2), Vector3(0.75, 0.5, 0.34), Color("d9dcd8"))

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
