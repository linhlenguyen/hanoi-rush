class_name BaDinh
## The state quarter: the square, the mausoleum, the ministries, the museum and
## Bách Thảo park, plus small park pieces. All drawn round the origin facing
## south; CityBuilder.set_frame() puts them in place.

const D := Vector2.DOWN
const GRANITE := Color("9a9793")
const PALE := Color("d9d4c8")
const DARK := Color("4b3a38")
const OCHRE := Color("e8b84f")
const TRIM := Color("f6ecd0")
const SHUTTER := Color("3f5d4a")
const GLASS := Color("4f6f7c")
const TILE := Color("9c4a36")
const LAWN := Color("6fa048")

static func raise(b: CityBuilder, kind: String) -> void:
	match kind:
		"ba_dinh_square": _square(b)
		"mausoleum": _mausoleum(b)
		"presidential_palace": _palace(b)
		"ho_chi_minh_museum": _museum(b)
		"stilt_house": _stilt_house(b)
		"bach_thao": _bach_thao(b)
		"national_assembly": _assembly(b)
		"party_office": _party_office(b)
		"war_memorial": _memorial(b)
		"doan_mon": _doan_mon(b)
		"foreign_ministry": _ministry(b)

# ---------------------------------------------------------------- helpers
static func _box(b: CityBuilder, x: float, y: float, z: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b.landmark(Vector2(x, z), y, size, D, col, glow)

static func _wall(b: CityBuilder, x: float, z: float, hx: float, hz: float, tall: float) -> void:
	b.solid.add(Vector2(x, z), Vector2.RIGHT, Vector2(hx, hz), tall)

## Rows of framed windows on one face: c is the middle of the face, `out` its direction.
static func _windows(b: CityBuilder, c: Vector2, out: Vector2, wide: float, n: int, ys: Array, size: Vector2, col := SHUTTER, trim := TRIM, skip := 0) -> void:
	var side := out.orthogonal()
	for y: float in ys:
		for i in n:
			if absf(i - (n - 1) * 0.5) < skip:
				continue
			var p := c + side * (i - (n - 1) * 0.5) * wide / n
			b.landmark(p + out * 0.04, y, Vector3(size.x + 0.5, size.y + 0.5, 0.2), out, trim)
			b.landmark(p + out * 0.12, y, Vector3(size.x, size.y, 0.2), out, col, 0.35 if (i * 5 + int(y)) % 4 == 0 else 0.0)

## Windows on all four sides of a block.
static func _all_round(b: CityBuilder, c: Vector2, w: float, d: float, step: float, ys: Array, size: Vector2, col := SHUTTER, trim := TRIM) -> void:
	for k in 4:
		var out := D.rotated(k * PI / 2)
		var wide := w if k % 2 == 0 else d
		_windows(b, c + out * (d if k % 2 == 0 else w) * 0.5, out, wide - 1.0, maxi(1, int((wide - 1.0) / step)), ys, size, col, trim)

## Hip-like tiled roof: two crossed gables, or one along x.
static func _tiles(b: CityBuilder, x: float, y: float, z: float, w: float, d: float, rise: float, col := TILE) -> void:
	Landmarks._roof(b, Vector2(x, z), y, d, rise, w, Vector2.RIGHT, col)

static func _lawn(b: CityBuilder, x: float, z: float, hx: float, hz: float, y := 0.03, col := LAWN) -> void:
	b._flat(Vector2(x, z), Vector2(hx, hz), y, col)

static func _hedge(b: CityBuilder, x: float, z: float, w: float, d: float) -> void:
	_box(b, x, 0.4, z, Vector3(w, 0.8, d), Color("3f6b35"))
	_wall(b, x, z, w * 0.5, d * 0.5, 0.8)

static func _lamp(b: CityBuilder, x: float, z: float) -> void:
	_box(b, x, 2.2, z, Vector3(0.16, 4.4, 0.16), Color("2f3a38"))
	for s in [-0.45, 0.45]:
		Landmarks._round(b, "dome", Vector2(x + s, z), 4.5, Vector3(0.45, 0.45, 0.45), Color("fff3cf"), 1.8)
	_wall(b, x, z, 0.15, 0.15, 2.0)

static func _person(b: CityBuilder, x: float, z: float, out: Vector2, kind := "folk") -> void:
	b._b[kind].add(Transform3D(CityBuilder.facing(-out), Vector3(x, 0, z)), Color(0, 0, 0, b.rng.randf()))

static func _emblem(b: CityBuilder, x: float, y: float, z: float, r: float) -> void:
	b._b.drum.add(Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(r * 2, 0.3, r * 2)), Vector3(x, y, z)), Color(0.94, 0.75, 0.25, 0.3))
	b._b.drum.add(Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(r * 1.6, 0.4, r * 1.6)), Vector3(x, y, z)), Color(0.85, 0.15, 0.12, 0.3))
	b.flag_star(Vector2(x, z + 0.1), y, r * 1.1, D, 0.4)

# ---------------------------------------------------------------- the square
static func _square(b: CityBuilder) -> void:
	_lawn(b, 0, 0, 30.5, 57, 0.02, Color("c9c2b4"))
	for ix in 6: # the famous grid of lawns, with a broad walk on the axis of the mausoleum
		for iz in 12:
			_lawn(b, (ix - 2.5) * 8.6 + 4.0, (iz - 5.5) * 8.6 + (3.0 if iz > 5 else -3.0), 3.7, 3.7, 0.05)
	var pole := Vector2(-23, 0)
	for i in 3:
		_box(b, pole.x, 0.2 + i * 0.35, 0, Vector3(6.0 - i * 1.4, 0.4, 6.0 - i * 1.4), PALE)
	_wall(b, pole.x, 0, 3.0, 3.0, 1.2)
	_box(b, pole.x, 14.5, 0, Vector3(0.32, 28.0, 0.32), Color("dedede"))
	_box(b, pole.x + 3.3, 26.0, 0, Vector3(6.4, 4.2, 0.14), Color("da251d"), 0.35)
	b.flag_star(Vector2(pole.x + 3.3, 0), 26.0, 4.2, D, 0.24)
	for z in range(-54, 55, 12):
		if absi(z) > 5:
			_lamp(b, -29.0, z)
			_lamp(b, 29.0, z)
	for z: float in [-32.0, 32.0]:
		_hedge(b, 29.6, z, 0.9, 44)
	for i in 34: # visitors, some in áo dài and hats, looking at the mausoleum
		var x := b.rng.randf_range(-27.0, 26.0)
		var z := b.rng.randf_range(-52.0, 52.0) if i % 2 else b.rng.randf_range(-5.0, 5.0)
		_person(b, x, z, Vector2(-1, b.rng.randf_range(-0.6, 0.6)).normalized(), "folk" if i % 3 else "folk_hat")

const PHOTOS := 46                 ## groups of visitors in áo dài having their picture taken

## All over the square and on the closed street in front of the mausoleum, most with it behind them.
static func photos(b: CityBuilder, at: Vector2, turn: float, size: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1945
	var taken := PackedVector2Array([Vector2(-23, 0)]) # the flagpole
	for i in PHOTOS * 12:
		if taken.size() > PHOTOS:
			break
		var p := Vector2(r.randf_range(-26.0, 23.0), r.randf_range(-52.0, 52.0))
		if i % 4 == 0:
			p = Vector2(r.randf_range(-48.0, -39.0), r.randf_range(-34.0, 34.0))
		var close := false
		for q in taken:
			close = close or q.distance_to(p) < 6.4
		if close:
			continue
		var spot := at + p.rotated(turn) * size
		if b.graph.edges.any(func(e): return not e.closed and Geometry2D.get_closest_point_to_segment(spot, e.pa, e.pb).distance_to(spot) < e.half + 5.0):
			continue
		taken.append(p)
		b.activities.append(["photos", spot, Vector2(1, r.randf_range(-0.35, 0.35)).normalized().rotated(turn + (PI if taken.size() % 6 == 0 else 0.0))])

static func _mausoleum(b: CityBuilder) -> void:
	var g := GRANITE
	_lawn(b, 0, 0, 24, 22, 0.03, Color("b9b4aa"))
	_wall(b, 0, -2, 20.5, 17.5, 20.0)
	for i in 5: # stepped podium
		_box(b, 0, 0.45 + i * 0.75, -2, Vector3(41.0 - i * 1.8, 0.9, 35.0 - i * 1.8), g.lightened(0.05 * (i % 2)))
	_box(b, 0, 9.6, -2.5, Vector3(23, 11.6, 19), DARK) # the hall itself
	_box(b, 0, 7.6, 7.2, Vector3(5.6, 7.4, 0.5), Color("2b2220"), 0.25)
	_box(b, 0, 7.6, 7.5, Vector3(0.2, 7.0, 0.3), Color("b8924a"), 0.2)
	for s in [-1.0, 1.0]:
		_box(b, s * 1.5, 7.0, 7.5, Vector3(2.2, 5.6, 0.3), Color("6b4a35"), 0.2)
	for i in 7: # the colonnade, all the way round
		for z in [-15.6, 11.0]:
			if z < 0.0 or i != 3:
				_box(b, (i - 3) * 5.0, 9.6, z, Vector3(1.7, 11.6, 1.7), g.lightened(0.12))
	for i in 4:
		for x in [-15.0, 15.0]:
			_box(b, x, 9.6, -10.2 + i * 5.3, Vector3(1.7, 11.6, 1.7), g.lightened(0.12))
	_box(b, 0, 16.2, -2.3, Vector3(37, 1.7, 32), g.lightened(0.14))
	_box(b, 0, 17.7, -2.3, Vector3(33.5, 1.4, 28.5), g.lightened(0.05))
	_box(b, 0, 19.1, -2.3, Vector3(28, 1.6, 23), g.lightened(0.12))
	_box(b, 0, 20.4, -2.3, Vector3(23.5, 1.1, 18.5), g)
	b._sign("!CHỦ TỊCH HỒ CHÍ MINH", Vector2(0, 9.35), 19.15, 15.0, 1.35, D)
	for i in 9: # the grand stair
		_box(b, 0, 0.21 + i * 0.42, 19.0 - i * 0.75, Vector3(11.0, 0.42, 0.9), PALE)
	for s in [-1.0, 1.0]:
		for i in 4: # stands for parades on both sides
			_box(b, s * 14.2, 0.4 + i * 0.55, 19.4 - i * 1.25, Vector3(16.0, 0.8 + i * 1.1, 1.25), g.lightened(0.02 + 0.05 * (i % 2)))
		_wall(b, s * 14.2, 17.5, 8.0, 2.8, 2.0)
		_box(b, s * 5.9, 1.6, 17.0, Vector3(0.9, 3.2, 5.4), PALE)
		for i in 4 if s < 0.0 else 0: # bamboo clumps
			b._b.banana.add(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(0.9, 1.8, 0.9)), Vector3(s * 22.6, 0, -14.0 + i * 7.0)), Color.WHITE)
		_person(b, s * 2.4, 20.3, D, "guard")
		_person(b, s * 7.0, 20.6, D, "guard")
	for i in 14: # cycads in pots
		if i != 6 and i != 7:
			var x := (i - 6.5) * 3.2
			_box(b, x, 0.35, 21.3, Vector3(0.9, 0.7, 0.9), PALE)
			Landmarks._round(b, "dome", Vector2(x, 21.3), 1.2, Vector3(1.7, 1.3, 1.7), Color("4f7d3a"))
	for i in 26: # the morning queue
		_person(b, 22.6, 20.0 - i * 1.15 + b.rng.randf_range(-0.2, 0.2), D, "folk" if i % 4 else "folk_hat")

# ---------------------------------------------------------------- government
static func _assembly(b: CityBuilder) -> void:
	_lawn(b, 0, 0, 23, 23, 0.03, Color("bdb7ab"))
	_wall(b, 0, 0, 20, 20, 20.0)
	for i in 4:
		_box(b, 0, 0.25 + i * 0.5, 0, Vector3(44.0 - i * 1.4, 0.5, 44.0 - i * 1.4), PALE.darkened(0.03 * (i % 2)))
	_box(b, 0, 9.0, 0, Vector3(34, 14.0, 34), GLASS, 0.18)
	for k in 4: # stone fins between the glass, and a colonnade under the roof
		var out := D.rotated(k * PI / 2)
		var side := out.orthogonal()
		for i in 13:
			b.landmark(out * 17.1 + side * (i - 6) * 2.75, 9.0, Vector3(0.8, 14.0, 0.7), out, Color("cbbf9f"))
		for i in 9:
			b.landmark(out * 20.0 + side * (i - 4) * 4.95, 8.9, Vector3(0.75, 14.4, 0.75), out, Color("efe9da"))
		for y: float in [5.6, 9.4, 13.2]:
			b.landmark(out * 17.2, y, Vector3(33, 0.5, 0.5), out, Color("a89c80"))
	_box(b, 0, 16.7, 0, Vector3(44, 1.4, 44), Color("efe9da"))
	_box(b, 0, 17.7, 0, Vector3(41, 0.8, 41), Color("cfc8b6"))
	for i in 5: # the round chamber, wider at the top
		var r := 19.0 + i * 1.7
		Landmarks._round(b, "drum", Vector2.ZERO, 19.2 + i * 2.0, Vector3(r, 1.7, r), Color("b9925a").lightened(0.04 * i))
		Landmarks._round(b, "drum", Vector2.ZERO, 20.2 + i * 2.0, Vector3(r - 0.6, 0.5, r - 0.6), Color("f4e6b8"), 0.6)
	Landmarks._round(b, "drum", Vector2.ZERO, 29.0, Vector3(27.6, 0.8, 27.6), Color("e6dfcd"))
	_box(b, 0, 6.0, 17.6, Vector3(9.0, 8.0, 0.6), Color("2f454e"), 0.5)
	_box(b, 0, 10.6, 19.6, Vector3(13.0, 0.6, 5.0), Color("efe9da"))
	_emblem(b, 0, 14.0, 20.6, 1.9)
	Landmarks._flag(b, Vector2(0, 0), 29.3)
	for i in 8:
		_box(b, 0, 0.13 + i * 0.25, 22.6 - i * 0.35, Vector3(18, 0.26, 0.5), PALE)
	for x: float in [-21.6, 21.6]:
		for i in 6:
			Landmarks._round(b, "dome", Vector2(x, -18 + i * 7.0), 0.8, Vector3(1.8, 1.8, 1.8), Color("4f7d3a"))
	for s in [-1.0, 1.0]:
		_person(b, s * 6.0, 21.8, D, "guard")

static func _palace(b: CityBuilder) -> void:
	_lawn(b, 0, 0, 16, 20, 0.03, Color("b7a98c"))
	_wall(b, 0, -5, 14.5, 10.5, 16.0)
	var ys := [4.8, 9.0, 12.9]
	_box(b, 0, 1.2, -5, Vector3(29, 2.4, 21), PALE)
	_box(b, 0, 8.6, -5, Vector3(28, 12.6, 20), OCHRE)
	for y: float in [6.9, 11.0, 14.9]: # string courses and the cornice
		_box(b, 0, y, -5, Vector3(28.7, 0.45, 20.7), TRIM)
	_all_round(b, Vector2(0, -5), 28, 20, 3.0, ys, Vector2(1.2, 2.3))
	_box(b, 0, 8.9, 5.2, Vector3(9.6, 13.4, 2.4), OCHRE.lightened(0.06)) # the central pavilion
	for x: float in [-4.4, -1.6, 1.6, 4.4]:
		_box(b, x, 9.6, 6.6, Vector3(0.7, 8.6, 0.7), TRIM)
	_windows(b, Vector2(0, 6.4), D, 8.4, 3, [9.2, 12.9], Vector2(1.4, 2.4), Color("33474f"))
	_box(b, 0, 4.4, 6.5, Vector3(3.0, 4.2, 0.3), Color("4a3426"), 0.3)
	Landmarks._roof(b, Vector2(0, 5.2), 15.6, 10.4, 2.4, 3.2, D, TRIM)
	for k in 3: # mansard
		_box(b, 0, 15.6 + k * 0.7, -5, Vector3(27.0 - k * 2.2, 0.8, 19.0 - k * 2.2), Color("6f6a66"))
	for i in 6:
		_box(b, (i - 2.5) * 4.6, 16.6, 4.0, Vector3(1.3, 1.6, 1.0), TRIM)
	_box(b, 0, 6.6, 8.2, Vector3(6.4, 0.2, 3.6), Color("35544c"), 0.2) # iron and glass canopy
	for i in 7:
		_box(b, 0, 0.17 + i * 0.34, 11.2 - i * 0.45, Vector3(8.0 - i * 0.3, 0.34, 0.6), PALE)
	_lawn(b, -9.5, 13.0, 5.5, 4.0, 0.05)
	_lawn(b, 9.5, 13.0, 5.5, 4.0, 0.05)
	for s in [-1.0, 1.0]: # iron railings and the gate
		for i in 9:
			_box(b, s * (3.6 + i * 1.45), 1.3, 19.4, Vector3(0.09, 2.4, 0.09), Color("2f3a38"))
		_box(b, s * 9.4, 2.3, 19.4, Vector3(12.0, 0.12, 0.12), Color("2f3a38"))
		_wall(b, s * 9.4, 19.4, 6.2, 0.3, 2.4)
		_box(b, s * 3.0, 2.1, 19.4, Vector3(1.0, 4.2, 1.0), TRIM)
		_box(b, s * 9.5, 0.7, 13.0, Vector3(2.6, 1.0, 2.6), Color("c8485a"))
		b.plant(Vector2(s * 13.4, 9.0), 1.0)
		_person(b, s * 2.0, 18.4, D, "guard")
	Landmarks._flag(b, Vector2(0, 4.5), 17.4)

static func _party_office(b: CityBuilder) -> void:
	_lawn(b, 0, 0, 17, 22, 0.03, Color("b7a98c"))
	# a French lycée in its former life: a long range with two wings towards the square
	for part in [[0.0, -11.0, 32.0, 13.0], [-11.0, 3.0, 10.0, 17.0], [11.0, 3.0, 10.0, 17.0]]:
		var x: float = part[0]
		var z: float = part[1]
		var w: float = part[2]
		var d: float = part[3]
		_wall(b, x, z, w * 0.5, d * 0.5, 13.0)
		_box(b, x, 0.7, z, Vector3(w + 0.6, 1.4, d + 0.6), PALE)
		_box(b, x, 6.6, z, Vector3(w, 10.8, d), OCHRE.darkened(0.04))
		for y: float in [5.0, 8.7, 12.1]:
			_box(b, x, y, z, Vector3(w + 0.5, 0.4, d + 0.5), TRIM)
		_all_round(b, Vector2(x, z), w, d, 2.7, [3.2, 7.0, 10.5], Vector2(1.1, 2.0))
		if w > 20.0:
			_tiles(b, x, 12.3, z, w + 1.0, d + 1.4, 3.6)
		else:
			Landmarks._roof(b, Vector2(x, z), 12.3, w + 1.4, 3.4, d + 1.0, D, TILE)
	_box(b, 0, 8.0, -3.6, Vector3(8.0, 14.5, 2.6), OCHRE.lightened(0.05))
	Landmarks._roof(b, Vector2(0, -3.6), 15.2, 9.0, 2.6, 3.4, D, TILE)
	_box(b, 0, 3.0, -2.2, Vector3(3.0, 4.4, 0.3), Color("4a3426"), 0.3)
	_emblem(b, 0, 12.0, -2.2, 1.2)
	Landmarks._flag(b, Vector2(0, -8), 15.6)
	_lawn(b, 0, 6.0, 5.0, 5.0, 0.05)
	_hedge(b, 0, 21.0, 20, 0.9)
	for x: float in [-13.0, 13.0]:
		b.plant(Vector2(x, 17.5), 1.1)

## The Indochina-style ministry: tiled roofs in tiers round an eight-sided tower.
## The Foreign Ministry: an ochre palace with tiled roofs in tiers, a wing to either side and an
## eight-sided tower over the door, in a walled garden.
static func _ministry(b: CityBuilder) -> void:
	_lawn(b, 0, 0, 15, 9, 0.05, Color("b7a98c"))
	_wall(b, 0, -3.0, 14.4, 5.4, 13.0)
	_box(b, 0, 0.6, -3.0, Vector3(28.8, 1.2, 10.8), PALE)
	_box(b, 0, 6.2, -3.0, Vector3(17, 10.4, 9.6), OCHRE)
	_all_round(b, Vector2(0, -3.0), 17, 9.6, 2.4, [3.3, 6.9, 10.0], Vector2(1.05, 1.9))
	for s: float in [-1.0, 1.0]:
		_box(b, s * 11.2, 4.8, -3.0, Vector3(6.0, 7.6, 10.4), OCHRE.lightened(0.05))
		_all_round(b, Vector2(s * 11.2, -3.0), 6.0, 10.4, 2.3, [3.3, 6.9], Vector2(1.05, 1.9))
		for t in 2:
			_tiles(b, s * 11.2, 8.6 + t * 1.5, -3.0, 7.6 - t * 1.6, 12.0 - t * 2.4, 1.4 + t * 0.6, TILE)
	for t in 2: # double eaves over the middle
		_tiles(b, 0, 11.4 + t * 2.0, -3.0, 19.4 - t * 2.6, 12.2 - t * 2.8, 1.8 + t * 1.2, TILE)
	for i in 3: # the tower
		var r := 7.4 - i * 1.5
		Landmarks._round(b, "drum", Vector2(0, 1.6), 5.8 + i * 6.0, Vector3(r, 11.4 if i == 0 else 4.4, r), OCHRE.lightened(0.08))
		Landmarks._round(b, "cone", Vector2(0, 1.6), 12.6 + i * 4.4, Vector3(r + 3.0, 2.0, r + 3.0), TILE)
		for k in 8:
			var d := Vector2.from_angle(TAU * k / 8.0)
			b.landmark(Vector2(0, 1.6) + d * r * 0.49, 9.4 + i * 4.8, Vector3(0.9, 1.8, 0.3), d, SHUTTER, 0.4 if k % 3 else 0.0)
	_wall(b, 0, 2.0, 3.6, 3.4, 12.0)
	_box(b, 0, 3.2, 5.4, Vector3(2.6, 4.0, 0.4), Color("4a3426"), 0.3)
	_box(b, 0, 5.6, 6.0, Vector3(4.6, 0.35, 2.2), TRIM)
	for i in 4:
		_box(b, 0, 0.14 + i * 0.26, 7.2 - i * 0.4, Vector3(5.4 - i * 0.3, 0.28, 0.5), PALE)
	Landmarks._flag(b, Vector2(0, 1.6), 23.0)
	_emblem(b, 0, 7.2, 5.4, 0.75)
	for s: float in [-1.0, 1.0]: # the garden wall and its gate
		_box(b, s * 9.0, 0.5, 8.6, Vector3(11.6, 1.0, 0.4), PALE)
		for i in 10:
			_box(b, s * (3.9 + i * 1.15), 1.7, 8.6, Vector3(0.09, 1.5, 0.09), Color("2f3a38"))
		_wall(b, s * 9.0, 8.6, 5.8, 0.3, 2.4)
		_box(b, s * 2.9, 1.7, 8.6, Vector3(0.9, 3.4, 0.9), OCHRE)
		_box(b, s * 2.9, 3.5, 8.6, Vector3(1.3, 0.3, 1.3), TILE)
		_wall(b, s * 2.9, 8.6, 0.5, 0.5, 3.4)
		_box(b, s * 8.6, 0.55, 6.4, Vector3(6.0, 0.7, 1.4), Color("c8485a") if s < 0.0 else Color("e8b83a"))
		b.plant(Vector2(s * 13.4, 5.6), 0.8)
		_person(b, s * 1.9, 8.0, D, "guard")
	b._sign("@BỘ NGOẠI GIAO", Vector2(8.6, 8.85), 1.6, 7.6, 1.0, D)

static func _memorial(b: CityBuilder) -> void:
	_lawn(b, 0, 1.0, 23, 10.5, 0.02)
	for i in 14: # a small garden round it
		b.plant(Vector2((-1 if i % 2 else 1) * b.rng.randf_range(11, 22), b.rng.randf_range(-7, 6)), 0.9, b._pick(CityBuilder.LEAF if i % 4 else CityBuilder.BLOOM))
	_lawn(b, 0, 0, 9, 7, 0.03, Color("c9c2b4"))
	for i in 3:
		_box(b, 0, 0.2 + i * 0.35, 0, Vector3(13.0 - i * 1.6, 0.4, 10.0 - i * 1.4), PALE)
	_wall(b, 0, 0, 4.6, 3.4, 12.0)
	for x: float in [-3.4, 3.4]:
		for z: float in [-2.3, 2.3]:
			_box(b, x, 5.6, z, Vector3(1.7, 9.4, 1.7), Color("c7bfae"))
	_box(b, 0, 10.6, 0, Vector3(9.6, 1.4, 7.4), Color("d8d0bf"))
	_box(b, 0, 11.8, 0, Vector3(7.6, 1.2, 5.6), Color("c7bfae"))
	_tiles(b, 0, 12.4, 0, 7.0, 5.4, 1.5, Color("8f8a80"))
	_box(b, 0, 2.6, 0, Vector3(1.6, 2.6, 1.0), Color("6b2f22"))
	_box(b, 0, 4.2, 0, Vector3(0.8, 0.5, 0.8), Color("ff9a3a"), 1.6)
	for s in [-1.0, 1.0]:
		_person(b, s * 5.4, 5.8, D, "guard")

## The south gate of the imperial citadel: five arches and a pavilion on top.
static func _doan_mon(b: CityBuilder) -> void:
	_lawn(b, 0, 0, 13, 10, 0.03, Color("a08f72"))
	var brick := Color("a9795a")
	_wall(b, 0, -1, 12.5, 6.0, 8.0)
	_box(b, 0, 3.4, -1, Vector3(25, 6.8, 11), brick)
	_box(b, 0, 0.6, -1, Vector3(25.6, 1.2, 11.6), Color("8f8a80"))
	for i in 5:
		var tall := 4.8 if i == 2 else 3.8
		for z: float in [4.55, -6.55]:
			_box(b, (i - 2) * 4.8, tall * 0.5, z, Vector3(2.6, tall, 0.2), Color("2f2723"))
	for i in 13: # battlements
		_box(b, (i - 6) * 1.95, 7.3, 4.2, Vector3(1.1, 1.0, 0.5), brick.darkened(0.1))
	_box(b, 0, 8.8, -1.5, Vector3(17, 3.6, 7), OCHRE)
	_windows(b, Vector2(0, 2.0), D, 15.0, 5, [8.8], Vector2(1.6, 2.2), Color("8a2f26"))
	Landmarks._curved_roof(b, Vector2(0, -1.5), 10.6, 20, 10, Vector2.RIGHT)
	_box(b, 0, 13.2, -1.5, Vector3(9, 2.4, 4.5), OCHRE)
	Landmarks._curved_roof(b, Vector2(0, -1.5), 14.4, 12, 7, Vector2.RIGHT)

# ---------------------------------------------------------------- museum
## White and stepped like a lotus: each floor wider than the one below.
static func _museum(b: CityBuilder) -> void:
	var white := Color("f1efe8")
	_lawn(b, 0, 0, 18, 18, 0.03, Color("bdb7ab"))
	_lawn(b, 0, 21, 18, 3.0, 0.02)
	for i in 6:
		b.plant(Vector2((i - 2.5) * 5.4 + signf(i - 2.5) * 2.0, 21), 0.75)
	_wall(b, 0, -2, 14.5, 14.0, 18.0)
	_box(b, 0, 0.8, -2, Vector3(31, 1.6, 30), PALE)
	var diag := D.rotated(PI / 4)
	for i in 4:
		var w := 20.0 + i * 3.4
		var y := 3.6 + i * 3.6
		b.landmark(Vector2(0, -2), y, Vector3(w, 2.4, w), D, white)
		b.landmark(Vector2(0, -2), y, Vector3(w * 0.8, 2.4, w * 0.8), diag, white.darkened(0.04))
		b.landmark(Vector2(0, -2), y + 1.8, Vector3(w - 1.6, 1.4, w - 1.6), D, GLASS, 0.45)
		b.landmark(Vector2(0, -2), y + 1.8, Vector3(w * 0.8 - 1.2, 1.4, w * 0.8 - 1.2), diag, GLASS, 0.45)
		for s in [-1.0, 1.0]: # petals at the corners
			for t in [-1.0, 1.0]:
				b.landmark(Vector2(s * w * 0.46, -2 + t * w * 0.46), y + 0.4, Vector3(2.6, 3.2, 2.6), diag, white.lightened(0.02))
	b.landmark(Vector2(0, -2), 17.7, Vector3(27, 0.8, 27), D, white)
	b.landmark(Vector2(0, -2), 19.0, Vector3(13, 2.0, 13), diag, white)
	b.landmark(Vector2(0, -2), 20.3, Vector3(7, 0.8, 7), D, white.darkened(0.05))
	_box(b, 0, 9.6, 11.4, Vector3(7.0, 12.0, 0.8), Color("c9b893"))
	_emblem(b, 0, 12.4, 12.0, 1.7)
	_box(b, 0, 3.6, 11.9, Vector3(5.0, 4.0, 0.4), Color("2f454e"), 0.5)
	b._sign("@BẢO TÀNG HỒ CHÍ MINH", Vector2(0, 12.2), 7.6, 9.0, 1.4, D)
	for i in 8:
		_box(b, 0, 0.12 + i * 0.22, 17.0 - i * 0.55, Vector3(14, 0.24, 0.7), PALE)
	for s in [-1.0, 1.0]:
		_hedge(b, s * 12.5, 16.2, 8, 1.0)
		for i in 5:
			_person(b, s * b.rng.randf_range(1.0, 6.5), 17.4 + b.rng.randf_range(-0.3, 0.3), D.rotated(PI + b.rng.randf_range(-0.7, 0.7)))

# ---------------------------------------------------------------- gardens
static func _stilt_house(b: CityBuilder) -> void:
	var wood := Color("7a4f32")
	_lawn(b, 0, 0, 13, 24, 0.03)
	var c := Vector2(3, -11)
	_wall(b, c.x, c.y, 5.2, 4.0, 6.0)
	for x: float in [-4.2, 0.0, 4.2]:
		for z: float in [-3.0, 0.0, 3.0]:
			_box(b, c.x + x, 1.3, c.y + z, Vector3(0.3, 2.6, 0.3), wood.darkened(0.15))
	_box(b, c.x, 2.7, c.y, Vector3(10.4, 0.25, 7.6), wood)
	_box(b, c.x, 4.1, c.y, Vector3(8.2, 2.6, 5.4), wood.lightened(0.08))
	_windows(b, c + Vector2(0, 2.7), D, 7.6, 4, [4.1], Vector2(1.2, 1.5), Color("d9c89a"), wood.darkened(0.1))
	Landmarks._roof(b, c, 5.4, 9.4, 2.6, 12.0, Vector2.RIGHT, Color("8a5238"))
	for i in 6:
		_box(b, c.x - 6.0 + i * 0.35, 0.2 + i * 0.45, c.y + 2.4, Vector3(0.4, 0.2, 1.4), wood)
	b._pond(Vector2(0, 8), Vector2(9, 11), true, Color("4a7a5a"), 2.5)
	for i in 16:
		var a := TAU * i / 16.0
		b.plant(Vector2(cos(a) * 11.6, sin(a) * 22.0), b.rng.randf_range(0.7, 1.1), Color("6d9447") if i % 3 else Color("e8893a"))

static func _bach_thao(b: CityBuilder) -> void:
	var rng := b.rng
	_lawn(b, 0, 0, 33, 52, 0.015, Color("6a9645"))
	var path := Color("c8b48e")
	b._pond(Vector2(-4, 6), Vector2(17, 14), true, Color("4a7a5a"), 3.0)
	b.loops.append([_world(b, Vector2(-4, 6)), Vector2(17, 14), 7, CityData.Shore.new(_world(b, Vector2(-4, 6)), Vector2(17, 14))])
	for i in 40: # a path round the pond and a longer one round the park
		var a := TAU * (i + 0.5) / 40.0
		for r: Vector2 in [Vector2(21.5, 18.5), Vector2(29.5, 47.5)]:
			var p := Vector2(cos(a), sin(a)) * r + (Vector2(-4, 6) if r.x < 25.0 else Vector2.ZERO)
			var d := (Vector2(-sin(a), cos(a)) * r)
			b.landmark(p, -0.46, Vector3(2.4, 1.0, d.length() * TAU / 40.0 + 0.6), d.normalized(), path)
	b.landmark(Vector2(0, -34), -0.465, Vector3(4.0, 1.0, 34.0), D, path)
	b.landmark(Vector2(0, 38), -0.465, Vector3(4.0, 1.0, 26.0), D, path)
	# an islet with a pavilion and a red bridge
	b.landmark(Vector2(-4, 6), 0.15, Vector3(9, 0.5, 8), D, Color("6b8a45"))
	pavilion(b, Vector2(-4, 6))
	for i in 7:
		var f := i / 6.0
		var x := lerpf(0.6, 13.2, f)
		var y := 0.6 + sin(f * PI) * 1.0
		b.landmark(Vector2(x, 6), y, Vector3(2.2, 0.22, 2.0), D, Color("b8322a"))
		for z in [-1.0, 1.0]:
			b.landmark(Vector2(x, 6 + z), y + 0.6, Vector3(2.2, 0.12, 0.1), D, Color("e0402f"), 0.2)
	# Núi Nùng, the little hill with its shrine
	var hill := Vector2(17, -27)
	Landmarks._round(b, "dome", hill, 0.0, Vector3(23, 11, 21), Color("5f8a42"))
	b.solid.add(hill, Vector2.RIGHT, Vector2(8.6, 7.6), 5.0)
	_box(b, hill.x, 6.4, hill.y, Vector3(5.0, 2.6, 3.4), Color("a8452f"))
	Landmarks._curved_roof(b, hill, 7.6, 7.0, 5.0, Vector2.RIGHT)
	for i in 9:
		_box(b, hill.x, 0.5 + i * 0.56, hill.y + 10.6 - i * 0.85, Vector3(2.0, 0.3, 1.0), PALE)
	# the glasshouse and an aviary
	var g := Vector2(-20, -30)
	_wall(b, g.x, g.y, 6.0, 4.2, 5.0)
	_box(b, g.x, 1.9, g.y, Vector3(12, 3.8, 8), Color("9cc4c0"), 0.25)
	for i in 7:
		_box(b, g.x + (i - 3) * 2.0, 2.0, g.y, Vector3(0.16, 4.0, 8.2), TRIM)
	Landmarks._roof(b, g, 3.8, 8.4, 2.4, 12.4, Vector2.RIGHT, Color("b4d6d2"))
	var cage := Vector2(-21, 34)
	_wall(b, cage.x, cage.y, 3.6, 3.6, 5.0)
	for i in 12:
		var a := TAU * i / 12.0
		_box(b, cage.x + cos(a) * 3.8, 2.4, cage.y + sin(a) * 3.8, Vector3(0.1, 4.8, 0.1), Color("5b6a66"))
	Landmarks._round(b, "cone", cage, 5.8, Vector3(8.2, 2.0, 8.2), Color("5b6a66"))
	b.plant(cage, 0.6)
	# gates north and south, each with a paved way in from the street
	_lawn(b, 0, -59, 5, 8, 0.03, path)
	_lawn(b, 0, 60, 5, 8, 0.03, path)
	for z: float in [-51.0, 50.5]:
		b.vistas.add(_world(b, Vector2(0, z * 1.3)), Vector2.RIGHT, Vector2(6, 8))
		for s in [-1.0, 1.0]:
			_box(b, s * 3.6, 2.2, z, Vector3(1.2, 4.4, 1.2), OCHRE)
			_wall(b, s * 3.6, z, 0.7, 0.7, 4.0)
			_box(b, s * 18.6, 0.9, z, Vector3(28.6, 0.12, 0.12), Color("2f3a38"))
			for i in 15:
				_box(b, s * (5.2 + i * 2.0), 0.8, z, Vector3(0.1, 1.6, 0.1), Color("2f3a38"))
			_wall(b, s * 18.6, z, 14.2, 0.2, 1.4)
		_box(b, 0, 4.7, z, Vector3(8.6, 0.6, 1.0), TILE)
		b._sign("@VƯỜN BÁCH THẢO", Vector2(0, z + signf(z) * 0.65), 3.9, 6.0, 0.9, D * signf(z))
	# old trees of every sort, off the paths
	var set_down := 0
	for i in 400:
		if set_down >= 120:
			break
		var p := Vector2(rng.randf_range(-31.5, 31.5), rng.randf_range(-48.5, 48.5))
		var ring := absf((p / Vector2(29.5, 47.5)).length() - 1.0) * 30.0
		var pond := ((p - Vector2(-4, 6)) / Vector2(24, 21)).length()
		if ring < 2.2 or pond < 1.0 or absf(p.x) < 3.6 or p.distance_to(hill) < 11.0 or p.distance_to(g) < 9.0 or p.distance_to(cage) < 6.5 or (p - Vector2(15, 30)).abs() < Vector2(8, 9):
			continue
		if b.solid.overlaps(b.solid.frame * p, Vector2.RIGHT, Vector2(1.5, 1.5)):
			continue
		set_down += 1
		var kind := rng.randf()
		if kind < 0.12:
			b._b.banana.add(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.4), Vector3(p.x, 0, p.y)), Color.WHITE)
		else:
			b.plant(p, rng.randf_range(0.8, 1.6), b._pick(CityBuilder.LEAF if kind < 0.85 else CityBuilder.BLOOM))
	for i in 10:
		var a := TAU * i / 10.0
		b.bench(Vector2(-4, 6) + Vector2(cos(a), sin(a)) * Vector2(23.4, 20.4), -Vector2(cos(a), sin(a)))
	# the clearing in the south-east belongs to the morning crowd
	b.activity("aerobics", b.solid.frame * Vector2(15, 26), b.solid.frame.basis_xform(D))
	b.activity("badminton", b.solid.frame * Vector2(19, 37), b.solid.frame.basis_xform(Vector2.RIGHT))
	b.activity("tai_chi", b.solid.frame * Vector2(-24, -12), b.solid.frame.basis_xform(D))

static func _world(b: CityBuilder, p: Vector2) -> Vector2:
	return b.solid.frame * p

## An eight-sided pavilion with a tiled hat.
static func pavilion(b: CityBuilder, c: Vector2) -> void:
	Landmarks._round(b, "drum", c, 0.35, Vector3(6.0, 0.5, 6.0), PALE)
	for i in 6:
		var a := TAU * i / 6.0
		b.landmark(c + Vector2(cos(a), sin(a)) * 2.4, 2.1, Vector3(0.3, 3.2, 0.3), D, Color("a8452f"))
	Landmarks._round(b, "cone", c, 4.4, Vector3(7.4, 1.9, 7.4), TILE)
	Landmarks._round(b, "cone", c, 5.6, Vector3(3.4, 1.4, 3.4), TILE)
	b.solid.add(c, Vector2.RIGHT, Vector2(2.5, 2.5), 3.0)

static func statue(b: CityBuilder) -> void:
	for i in 3:
		_box(b, 0, 0.3 + i * 0.6, 0, Vector3(5.0 - i * 1.2, 0.6, 5.0 - i * 1.2), PALE)
	_box(b, 0, 3.2, 0, Vector3(1.8, 2.8, 1.8), GRANITE)
	var bronze := Color("6d6248")
	_box(b, 0, 5.8, 0, Vector3(1.0, 2.6, 0.8), bronze)
	_box(b, 0, 7.5, 0, Vector3(0.6, 0.8, 0.6), bronze.lightened(0.05))
	_box(b, 0.8, 6.6, 0.4, Vector3(0.35, 0.35, 1.4), bronze)
	_wall(b, 0, 0, 2.3, 2.3, 6.0)

static func fountain(b: CityBuilder) -> void:
	Landmarks._round(b, "drum", Vector2.ZERO, 0.35, Vector3(9.4, 0.7, 9.4), PALE)
	Landmarks._round(b, "drum", Vector2.ZERO, 0.5, Vector3(8.6, 0.6, 8.6), Color("5fa3b5"), 0.1)
	Landmarks._round(b, "drum", Vector2.ZERO, 1.6, Vector3(3.4, 0.3, 3.4), PALE)
	Landmarks._round(b, "cone", Vector2.ZERO, 2.6, Vector3(1.0, 4.2, 1.0), Color("dff2f6"), 0.3)
	for i in 8:
		var a := TAU * i / 8.0
		Landmarks._round(b, "cone", Vector2(cos(a), sin(a)) * 2.9, 1.2, Vector3(0.4, 1.4, 0.4), Color("dff2f6"), 0.3)
	_wall(b, 0, 0, 4.4, 4.4, 1.0)

## Grass with trees and benches, or paving with planters, of any size.
static func patch(b: CityBuilder, half: Vector2, green: bool) -> void:
	_lawn(b, 0, 0, half.x, half.y, 0.035, LAWN if green else Color("c3bbad"))
	var step := 6.0 if green else 10.0
	var nx := maxi(1, int(half.x * 2 / step))
	var nz := maxi(1, int(half.y * 2 / step))
	for ix in nx:
		for iz in nz:
			var p := Vector2((ix + 0.5) / nx * 2.0 - 1.0, (iz + 0.5) / nz * 2.0 - 1.0) * half
			if green:
				p += Vector2(b.rng.randf_range(-1.4, 1.4), b.rng.randf_range(-1.4, 1.4))
				b.plant(p, b.rng.randf_range(0.7, 1.2), b._pick(CityBuilder.LEAF if b.rng.randf() < 0.8 else CityBuilder.BLOOM))
			elif (ix + iz) % 2 == 0:
				_box(b, p.x, 0.35, p.y, Vector3(1.8, 0.7, 1.8), PALE)
				_wall(b, p.x, p.y, 0.9, 0.9, 0.7)
				Landmarks._round(b, "dome", p, 1.0, Vector3(1.9, 1.5, 1.9), Color("4f7d3a"))
