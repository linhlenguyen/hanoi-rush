class_name Landmarks
## The catalogue of buildings the map can hold, and most of the sights. Which
## ones stand where is in CityData.BUILDINGS.

const D := Vector2.DOWN          ## facing south
const STONE := Color("b9b4a8")
const TILE := Color("8a4a3a")
const OCHRE := Color("e3b85a")
const CREAM := Color("f3ead2")

## Every building that can stand on the map. `plots` are the patches kept free of
## houses, as [dx, dy, half width, half depth] before turning; the first one is its
## footprint unless `foot` says otherwise. `water` ones may stand in a lake.
## `open` ones keep their street front clear of trees, stalls and wires.
## `area` ones take their own width and depth; `style` ones are ordinary houses.
const KINDS := {
	"tube": {"name": "Tube house", "group": "Houses", "style": 0, "w": 4.0, "d": 11.0, "floors": 4},
	"merchant": {"name": "Old merchant house", "group": "Houses", "style": 7, "w": 4.5, "d": 12.0, "floors": 2},
	"new_tube": {"name": "New tube house", "group": "Houses", "style": 6, "w": 4.5, "d": 12.0, "floors": 6},
	"pastel": {"name": "Pastel palace house", "group": "Houses", "style": 8, "w": 5.0, "d": 12.0, "floors": 5},
	"villa": {"name": "French villa", "group": "Houses", "style": 1, "w": 9.0, "d": 11.0, "floors": 2},
	"block": {"name": "Collective block", "group": "Houses", "style": 4, "w": 18.0, "d": 9.0, "floors": 5},
	"tap_the": {"name": "Khu tập thể", "group": "Houses", "flats": true, "plots": [[0, 0, 23.4, 6.2]]},
	"tap_the_long": {"name": "Old yellow row", "group": "Houses", "flats": true, "plots": [[0, 0, 23.4, 6.2]]},
	"tap_the_great": {"name": "Great caged block", "group": "Houses", "flats": true, "plots": [[0, 0, 14.4, 9.3]]},
	"tap_the_small": {"name": "Small caged block", "group": "Houses", "flats": true, "plots": [[0, 0, 8.4, 6.3]]},
	"office": {"name": "Office building", "group": "Houses", "style": 2, "w": 14.0, "d": 14.0, "floors": 8},
	"apartments": {"name": "Apartment tower", "group": "Houses", "style": 9, "w": 18.0, "d": 15.0, "floors": 15},
	"ba_dinh_square": {"open": true, "name": "Ba Đình square", "group": "Ba Đình", "plots": [[0, 0, 30.5, 57]]},
	"mausoleum": {"open": true, "name": "Ho Chi Minh mausoleum", "group": "Ba Đình", "plots": [[0, 0, 24, 22]]},
	"presidential_palace": {"open": true, "name": "Presidential palace", "group": "Ba Đình", "plots": [[0, 0, 16, 20]]},
	"ho_chi_minh_museum": {"open": true, "name": "Ho Chi Minh museum", "group": "Ba Đình", "plots": [[0, 0, 18, 18], [0, 23, 20, 6], [0, -21, 18, 4]]},
	"one_pillar": {"name": "One Pillar pagoda", "group": "Ba Đình", "plots": [[0, 0, 11, 12], [-3, -19, 19, 7]]},
	"stilt_house": {"name": "Uncle Hồ's stilt house", "group": "Ba Đình", "plots": [[0, 0, 13, 24]]},
	"bach_thao": {"name": "Bách Thảo park", "group": "Ba Đình", "plots": [[0, 0, 33, 52], [0, -59, 7, 7], [0, 60, 7, 8]]},
	"national_assembly": {"open": true, "name": "National Assembly", "group": "Ba Đình", "plots": [[0, 0, 23, 23]]},
	"party_office": {"name": "Party central office", "group": "Ba Đình", "plots": [[0, 0, 17, 22]]},
	"war_memorial": {"name": "Bắc Sơn war memorial", "group": "Ba Đình", "plots": [[0, 0, 9, 7], [0, 1.5, 24, 12]]},
	"doan_mon": {"open": true, "name": "Đoan Môn citadel gate", "group": "Ba Đình", "plots": [[0, 0, 13, 10], [0, 12, 12, 3]]},
	"foreign_ministry": {"name": "Foreign ministry", "group": "Ba Đình", "plots": [[0, 0, 12, 9.5]]},
	"cathedral": {"name": "St Joseph's cathedral", "group": "Sights", "plots": [[2, 0, 17, 11]], "foot": [0, 0, 14, 8]},
	"flag_tower": {"name": "Flag tower", "group": "Sights", "plots": [[0, 0, 15, 15]], "foot": [0, 0, 12, 12]},
	"opera": {"open": true, "name": "Opera house", "group": "Sights", "plots": [[0, 0, 17, 16]], "foot": [0, 0, 14, 11]},
	"temple_of_literature": {"name": "Temple of Literature", "group": "Sights", "plots": [[0, 0, 30, 36]]},
	"dong_xuan": {"name": "Đồng Xuân market", "group": "Sights", "plots": [[0, 0, 9, 17]]},
	"water_tower": {"name": "Hàng Đậu water tower", "group": "Sights", "plots": [[0, 0, 10, 10]]},
	"history_museum": {"name": "History museum", "group": "Sights", "plots": [[0, 0, 11, 14]]},
	"station": {"name": "Hanoi station", "group": "Sights", "plots": [[0, 0, 10, 24]]},
	"glass_tower": {"name": "Glass skyscraper", "group": "Sights", "plots": [[0, 0, 15, 19], [0, -21, 12, 3]]},
	"stadium": {"open": true, "name": "Hàng Đẫy stadium", "group": "Sights", "plots": [[0, 0, 26, 22]]},
	"bus_garage": {"open": true, "name": "Bus garage", "group": "Sights", "plots": [[0, 0, 15, 12]]},
	"lake_hotel": {"open": true, "name": "Lakeside hotel", "group": "Sights", "plots": [[0, 0, 13, 10]]},
	"twin_towers": {"name": "Three glass towers", "group": "Sights", "plots": [[0, 0, 28, 24], [0, -37, 26, 13]]},
	"hanoi_museum": {"name": "Hanoi museum", "group": "Sights", "plots": [[0, 0, 28, 28], [36, 5, 6, 20], [0, 37, 20, 9]]},
	"school": {"name": "School", "group": "Sights", "civic": true, "plots": [[0, 0, 17.4, 14.4]]},
	"hospital": {"name": "Hospital", "group": "Sights", "civic": true, "plots": [[0, 0, 18.4, 14.4]]},
	"bach_khoa": {"name": "Bách Khoa university", "group": "Sights", "plots": [[0, 0, 42, 27], [0, -33, 26, 6]]},
	"cua_bac": {"name": "Cửa Bắc church", "group": "Temples", "plots": [[0, 0, 10, 14]]},
	"quan_thanh": {"name": "Quán Thánh temple", "group": "Temples", "plots": [[0, 0, 14, 13]]},
	"two_sisters": {"name": "Hai Bà Trưng temple", "group": "Temples", "plots": [[0, 0, 21, 19], [0, 23, 17, 5]]},
	"tran_quoc": {"name": "Trấn Quốc pagoda", "group": "Temples", "plots": [[0, 0, 12, 13]], "water": true},
	"tay_ho_temple": {"name": "Tây Hồ temple", "group": "Temples", "plots": [[0, 0, 15, 11]], "water": true},
	"chua": {"name": "Pagoda and garden", "group": "Temples", "area": true, "w": 28.0, "d": 32.0},
	"turtle_tower": {"name": "Turtle Tower", "group": "Temples", "plots": [[0, 0, 6, 4.5]], "water": true},
	"ngoc_son": {"name": "Ngọc Sơn and Húc bridge", "group": "Temples", "plots": [[0, 0, 8, 9]], "water": true},
	"garden": {"name": "Small garden", "group": "Parks", "area": true, "w": 24.0, "d": 18.0},
	"plaza": {"name": "Paved plaza", "group": "Parks", "area": true, "w": 24.0, "d": 18.0},
	"park": {"name": "Park", "group": "Parks", "area": true, "w": 40.0, "d": 34.0},
	"flower_garden": {"name": "Flower garden", "group": "Parks", "area": true, "w": 28.0, "d": 20.0},
	"square": {"name": "City square", "group": "Parks", "area": true, "open": true, "w": 40.0, "d": 34.0},
	"dong_da_mound": {"name": "Đống Đa mound", "group": "Parks", "plots": [[0, 0, 25, 26]]},
	"thong_nhat": {"name": "Big wheel park", "group": "Parks", "plots": [[0, 0, 49, 45]], "water": true},
	"thu_le": {"name": "Thủ Lệ island", "group": "Parks", "plots": [[0, 0, 20, 9]], "water": true},
	"tennis": {"name": "Tennis court", "group": "Parks", "life": true, "plots": [[0, 0, 6.6, 12.6]]},
	"pickleball": {"name": "Pickleball", "group": "Parks", "life": true, "plots": [[0, 0, 7.4, 7.4]]},
	"statue": {"name": "Statue", "group": "Parks", "plots": [[0, 0, 3, 3]]},
	"fountain": {"name": "Fountain", "group": "Parks", "plots": [[0, 0, 5, 5]]},
	"pavilion": {"name": "Pavilion", "group": "Parks", "plots": [[0, 0, 3.5, 3.5]]},
	"tree": {"name": "Tree", "group": "Parks", "plots": [[0, 0, 0.4, 0.4]]},
	"sau": {"name": "Tall tree", "group": "Parks", "plots": [[0, 0, 0.5, 0.5]]},
	"flame_tree": {"name": "Flame tree", "group": "Parks", "plots": [[0, 0, 0.4, 0.4]]},
	"willow": {"name": "Willow", "group": "Parks", "plots": [[0, 0, 0.4, 0.4]]},
	"aerobics": {"name": "Aerobics class", "group": "Street life", "life": true, "plots": [[0, 0, 4.6, 4.4]]},
	"badminton": {"name": "Badminton court", "group": "Street life", "life": true, "plots": [[0, 0, 3.0, 5.6]]},
	"pavement_badminton": {"name": "Pavement badminton", "group": "Street life", "life": true, "plots": [[0, 0, 1.3, 4.4]]},
	"football": {"name": "Kids' football", "group": "Street life", "life": true, "plots": [[0, 0, 6.0, 4.5]]},
	"da_cau": {"name": "Đá cầu circle", "group": "Street life", "life": true, "plots": [[0, 0, 2.2, 2.2]]},
	"tai_chi": {"name": "Tai chi group", "group": "Street life", "life": true, "plots": [[0, 0, 3.4, 3.4]]},
	"chess": {"name": "Cờ tướng players", "group": "Street life", "life": true, "plots": [[0, 0, 1.4, 1.3]]},
	"gym": {"name": "Outdoor gym", "group": "Street life", "life": true, "plots": [[0, 0, 3.3, 1.2]]},
	"tra_da": {"name": "Trà đá stall", "group": "Stalls", "stall": true, "plots": [[0, 0, 1.25, 0.8]]},
	"cafe": {"name": "Street café", "group": "Stalls", "stall": true, "plots": [[0, 0, 2.3, 0.8]]},
	"pho": {"name": "Phở kitchen", "group": "Stalls", "stall": true, "plots": [[0, 0, 2.1, 0.8]]},
	"banh_mi_stand": {"name": "Bánh mì stand", "group": "Stalls", "stall": true, "plots": [[0, 0, 1.35, 0.8]]},
	"xang_le": {"name": "Petrol seller", "group": "Stalls", "stall": true, "plots": [[0, 0, 1.1, 0.7]]},
	"sua_xe": {"name": "Repair stand", "group": "Stalls", "stall": true, "plots": [[0, 0, 1.5, 0.8]]},
	"fruit_cart": {"name": "Fruit cart", "group": "Stalls", "stall": true, "plots": [[0, 0, 0.85, 0.5]]},
	"balloons": {"name": "Balloon seller", "group": "Stalls", "stall": true, "plots": [[0, 0, 0.25, 0.25]]},
	"bench": {"name": "Bench", "group": "Objects", "small": true, "plots": [[0, 0, 0.9, 0.3]]},
	"parked": {"name": "Parked motorbikes", "group": "Objects", "small": true, "plots": [[0, 0, 1.6, 1.0]]},
	"lamp_post": {"name": "Lamp post", "group": "Objects", "small": true, "plots": [[0, 0, 0.3, 0.3]]},
	"flag_pole": {"name": "Flag pole", "group": "Objects", "small": true, "plots": [[0, 0, 0.3, 0.3]]},
	"planter": {"name": "Flower planter", "group": "Objects", "small": true, "plots": [[0, 0, 0.9, 0.4]]},
	"wall": {"name": "Garden wall", "group": "Objects", "small": true, "plots": [[0, 0, 3.0, 0.15]]},
	"billboard": {"name": "Billboard", "group": "Objects", "small": true, "plots": [[0, 0, 2.6, 0.3]]},
}
const GROUPS := ["Houses", "Ba Đình", "Sights", "Temples", "Parks", "Street life", "Stalls", "Objects"]

## The ground a building takes, as [centre, direction of its width, half size].
static func plot(it: Dictionary, foot := false) -> Array:
	var k: Dictionary = KINDS[it.kind]
	var a := deg_to_rad(it.get("turn", 0.0))
	var at := Vector2(it.at[0], it.at[1])
	if k.has("style") or k.has("area"):
		return [at, Vector2.RIGHT.rotated(a), Vector2(it.get("w", k.w), it.get("d", k.d)) * 0.5]
	var p: Array = k.foot if foot and k.has("foot") else k.plots[0]
	var s: float = it.get("scale", 1.0)
	return [at + Vector2(p[0], p[1]).rotated(a) * s, Vector2.RIGHT.rotated(a), Vector2(p[2], p[3]) * s]

## Builds one item from CityData.BUILDINGS.
static func raise(b: CityBuilder, it: Dictionary) -> void:
	var k: Dictionary = KINDS[it.kind]
	var at := Vector2(it.at[0], it.at[1])
	if k.has("style"):
		b.place_house(it, k.style)
		return
	if k.has("flats"):
		TapThe.raise(b, it)
		return
	if k.has("civic"):
		Civic.raise(b, it)
		return
	var turn: float = it.get("turn", 0.0)
	if k.has("stall"):
		b._reserved.add(at, Vector2.RIGHT.rotated(deg_to_rad(turn)), Vector2(k.plots[0][2], k.plots[0][3]))
		b.open_stall(at, D.rotated(deg_to_rad(turn)), it.kind)
		return
	if k.has("life"):
		var q := plot(it)
		b._reserved.add(q[0], q[1], q[2])
		b.activity(it.kind, at, D.rotated(deg_to_rad(turn)))
		return
	b.set_frame(at, turn, it.get("scale", 1.0))
	if k.has("open") and k.has("plots"):
		b.vistas.add(at, Vector2.RIGHT.rotated(deg_to_rad(turn)), (Vector2(k.plots[0][2], k.plots[0][3]) + Vector2(8, 13)) * it.get("scale", 1.0))
	var o := Vector2.ZERO
	var dry: bool = k.get("water", false) and not CityData.LAKES.any(func(l): return CityData.in_lake(l, at)) # on an isle
	if k.has("area"):
		b._reserved.add(o, Vector2.RIGHT, Vector2(it.get("w", k.w), it.get("d", k.d)) * 0.5)
	elif not k.get("water", false) or dry:
		for p in k.plots:
			b._reserved.add(Vector2(p[0], p[1]), Vector2.RIGHT, Vector2(p[2], p[3]))
	if dry and it.kind == "tay_ho_temple": # nothing between the gate and the road
		b._reserved.add(Vector2(0, 15.0), Vector2.RIGHT, Vector2(13, 4))
	var boxes := b.solid.c.size()
	var sight := b.begin_sight(at, CityBuilder.Batch.level) if (not k.has("area") or it.kind == "chua") and not it.kind in ["tree", "sau", "flame_tree", "willow"] else -1
	match it.kind:
		"garden", "plaza": BaDinh.patch(b, Vector2(it.get("w", k.w), it.get("d", k.d)) * 0.5, it.kind == "garden")
		"park", "flower_garden", "square", "chua": Gardens.raise(b, it, Vector2(it.get("w", k.w), it.get("d", k.d)) * 0.5)
		"cathedral": b._cathedral(o)
		"flag_tower": b._flag_tower(o)
		"opera": Opera.raise(b)
		"lake_hotel": LakeHotel.raise(b, it.get("label", "HỒ TÂY"))
		"temple_of_literature": Gardens.literature(b)
		"turtle_tower": b._turtle_tower(o)
		"ngoc_son": b._ngoc_son(o)
		"one_pillar": _one_pillar(b, o)
		"quan_thanh": Gardens.quan_thanh(b)
		"cua_bac": _church(b, o)
		"water_tower": _water_tower(b, o)
		"dong_xuan": _market(b, o)
		"history_museum": _museum(b, o)
		"station": _station(b, o)
		"glass_tower": _glass_tower(b, o, Vector2(20, 24), 92.0, Color("7fa3b5"))
		"stadium": Stadium.raise(b)
		"bus_garage": BusGarage.raise(b)
		"twin_towers": _twins(b, o)
		"hanoi_museum": _pyramid(b, o)
		"dong_da_mound": _mound(b, o)
		"bach_khoa": _university(b, o)
		"two_sisters": Gardens.sisters(b)
		"thong_nhat": _park(b, o)
		"thu_le": _zoo(b, o)
		"tran_quoc": Gardens.tran_quoc(b)
		"tay_ho_temple": Gardens.tay_ho(b, dry)
		"statue": BaDinh.statue(b)
		"fountain": BaDinh.fountain(b)
		"pavilion": BaDinh.pavilion(b, o)
		"tree": _tree(b, o)
		"sau": Gardens._grown(b, "sau", o, 1.0, 0.45)
		"flame_tree": b.plant(o, 1.1, Color("d8432e"))
		"willow": b.willow(o)
		_:
			if k.has("small"):
				_object(b, it.kind)
			else:
				BaDinh.raise(b, it.kind)
	b.end_sight()
	if sight >= 0:
		for i in range(boxes, b.solid.c.size()):
			b._sight_of[i] = sight
	b.clear_frame()
	if it.kind == "stadium":
		var out := D.rotated(deg_to_rad(turn))
		var size: float = it.get("scale", 1.0)
		b.activities.append(["football", at + Stadium.MID.rotated(deg_to_rad(turn)) * size, out])
		b.give_address(at, at + out * (Stadium.HALF.y + 0.4) * size, out, "Sân vận động Hàng Đẫy")
	elif it.kind == "bus_garage":
		var out := D.rotated(deg_to_rad(turn))
		b.activities.append(["depot", at, out])
		b.give_address(at, at + out * (BusGarage.HALF.y + 0.4) * it.get("scale", 1.0), out, "Gara xe buýt")

## Street furniture that can be put anywhere.
static func _object(b: CityBuilder, kind: String) -> void:
	var o := Vector2.ZERO
	var iron := Color("4a5054")
	match kind:
		"bench": b.bench(o, D)
		"parked":
			for i in 4:
				b._b.parked.add(Transform3D(Basis(Vector3.UP, b.rng.randf_range(-0.12, 0.12)), Vector3(-1.2 + i * 0.8, 0, 0)), Color(b._pick(CityBuilder.BIKE_PAINT), b.rng.randf()))
			_solid(b, o, Vector2(1.5, 0.8), 1.1)
		"lamp_post":
			b.landmark(o, 3.2, Vector3(0.16, 6.4, 0.16), D, iron)
			b.landmark(Vector2(0, 0.8), 6.4, Vector3(0.12, 0.1, 1.7), D, iron)
			b.landmark(Vector2(0, 1.5), 6.3, Vector3(0.3, 0.12, 0.6), D, Color("ffe2a0"), 1.2)
			_solid(b, o, Vector2(0.15, 0.15), 6.0)
		"flag_pole":
			_flag(b, o, 0.0)
			_solid(b, o, Vector2(0.15, 0.15), 6.0)
		"planter":
			b.landmark(o, 0.3, Vector3(1.8, 0.6, 0.8), D, STONE)
			for i in 4:
				_round(b, "dome", Vector2(-0.6 + i * 0.4, 0), 0.7, Vector3(0.5, 0.5, 0.6), b._pick(["d8432e", "e8b83a", "e58fb0", "5f8f42"]))
			_solid(b, o, Vector2(0.9, 0.4), 0.8)
		"wall":
			b.landmark(o, 0.9, Vector3(6.0, 1.8, 0.22), D, Color("d9b968"))
			b.landmark(o, 1.85, Vector3(6.1, 0.12, 0.36), D, Color("9c5236"))
			_solid(b, o, Vector2(3.0, 0.15), 1.8)
		"billboard":
			for x: float in [-2.0, 2.0]:
				b.landmark(Vector2(x, 0), 2.0, Vector3(0.18, 4.0, 0.18), D, iron)
				_solid(b, Vector2(x, 0), Vector2(0.15, 0.15), 4.0)
			b.landmark(o, 5.0, Vector3(5.2, 2.6, 0.2), D, iron)
			b._sign(CityData.SHOP_SIGNS[b.rng.randi() % CityData.SHOP_SIGNS.size()], Vector2(0, 0.13), 5.0, 5.0, 2.4, D)

## What belongs to the shores, the river and the metro rather than to a plot.
static func scenery(b: CityBuilder) -> void:
	_shores(b)
	for l in CityData.LAKES:
		var c := Vector2(l[0], l[1])
		if l[2] > 60:
			var ring := minf(l[2], l[3]) * 0.4
			for off: float in [0.0, 0.2, 0.35]: # further from the north shore where an isle is in the way
				var mid := c + Vector2(0, off * l[3])
				if range(12).all(func(i): return CityData.in_lake(l, mid + Vector2.from_angle(TAU * i / 12.0) * (ring + 3.0))):
					_boats(b, mid, ring, 6)
					break
		if l[2] > 100:
			for i in 60: # lotus beds along the shore
				var a := b.rng.randf_range(0.3, 1.5)
				var p := c + Vector2(cos(a) * l[2], sin(a) * l[3]) * b.rng.randf_range(0.86, 0.95)
				if not CityData.in_lake(l, p):
					continue
				_round(b, "drum", p, 0.14, Vector3(2.6, 0.12, 2.6), Color("4f8a4a"))
				if i % 3 == 0:
					_round(b, "dome", p, 0.6, Vector3(0.8, 0.9, 0.8), Color("f08ab0"), 0.1)
	_rail_bridge(b)
	_viaduct(b)

# ---------------------------------------------------------------- helpers
static func _round(b: CityBuilder, kind: String, p: Vector2, y: float, size: Vector3, col: Color, glow := 0.0) -> void:
	b._b[kind].add(Transform3D(Basis.from_scale(size), Vector3(p.x, y, p.y)), Color(col.r, col.g, col.b, glow))

## Gable roof; `along` is the way the ridge runs, y the height of the eaves.
static func _roof(b: CityBuilder, p: Vector2, y: float, span: float, rise: float, length: float, along: Vector2, col := TILE) -> void:
	b._b.gable.add(Transform3D(CityBuilder.facing(along).scaled_local(Vector3(span, rise, length)), Vector3(p.x, y, p.y)), Color(col.r, col.g, col.b, 0))

## Temple roof with a second tier and upturned corners.
static func _curved_roof(b: CityBuilder, p: Vector2, y: float, w: float, d: float, along: Vector2) -> void:
	_roof(b, p, y, d, d * 0.3, w, along)
	var side := along.orthogonal()
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			b.landmark(p + along * s * w * 0.5 + side * t * d * 0.5, y + 0.25, Vector3(0.5, 0.7, 0.5), along, TILE.darkened(0.2))
		b.landmark(p + along * s * w * 0.47, y + d * 0.3 + 0.2, Vector3(0.4, 0.9, 0.9), along, TILE.darkened(0.25))

static func _solid(b: CityBuilder, p: Vector2, half: Vector2, tall: float) -> void:
	b.solid.add(p, Vector2.RIGHT, half, tall)

static func _tree(b: CityBuilder, p: Vector2, size := 1.0) -> void:
	b._b.tree.add(Transform3D(Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * size * b.rng.randf_range(0.85, 1.2)), Vector3(p.x, 0, p.y)), b._pick(CityBuilder.LEAF))
	_solid(b, p, Vector2(0.3, 0.3), 2.0)

static func _flag(b: CityBuilder, p: Vector2, y: float) -> void:
	b.landmark(p, y + 3.0, Vector3(0.15, 6.0, 0.15), D, Color("cfcfcf"))
	b.landmark(p + Vector2(1.3, 0), y + 5.0, Vector3(2.4, 1.6, 0.1), D, Color("da251d"), 0.3)
	b.landmark(p + Vector2(1.3, 0), y + 5.0, Vector3(0.6, 0.6, 0.16), D, Color("ffdf2b"), 0.4)

# ---------------------------------------------------------------- Ba Dinh and the north
static func _one_pillar(b: CityBuilder, c: Vector2) -> void:
	b._flat(c, Vector2(11, 12), 0.03, Color("6f9348"))
	b.landmark(c, 0.3, Vector3(11, 0.6, 11), D, STONE)
	b.landmark(c, 0.42, Vector3(10, 0.5, 10), D, Color("4a7a5a"))
	_solid(b, c, Vector2(5.6, 5.6), 2.0)
	_round(b, "drum", c, 1.9, Vector3(1.4, 3.4, 1.4), STONE)
	b.landmark(c, 3.8, Vector3(4.6, 0.4, 4.6), D, Color("7a4a30"))
	b.landmark(c, 5.1, Vector3(3.2, 2.2, 3.2), D, Color("a8452f"), 0.15)
	_curved_roof(b, c, 6.2, 5.6, 5.6, Vector2.RIGHT)
	for i in 5:
		b.landmark(c + Vector2(0, 3.4 + i * 0.8), 3.2 - i * 0.62, Vector3(1.6, 0.25, 0.9), D, STONE)
	for p in [Vector2(-9, -9), Vector2(9, -9), Vector2(-9, 9), Vector2(9, 9)]:
		_tree(b, c + p, 0.8)
	Gardens.one_pillar(b, c)

static func _church(b: CityBuilder, c: Vector2) -> void:
	var y := OCHRE # Cua Bac church, asymmetrical tower to the south
	_solid(b, c, Vector2(8, 12), 14.0)
	b.landmark(c + Vector2(0, -2), 4.0, Vector3(13, 8, 20), D, y)
	_roof(b, c + Vector2(0, -2), 8.0, 14, 4.5, 21, Vector2.DOWN, Color("9c4a36"))
	b.landmark(c + Vector2(0, 8.4), 6.0, Vector3(8, 12, 2.0), D, y.lightened(0.05))
	_roof(b, c + Vector2(0, 8.4), 12.0, 8.6, 3.0, 2.4, Vector2.DOWN, Color("9c4a36"))
	_round(b, "drum", c + Vector2(0, 9.45), 8.2, Vector3(3.0, 3.0, 0.3), Color("6fa4c9"), 0.7)
	b.landmark(c + Vector2(0, 9.5), 1.8, Vector3(2.6, 3.6, 0.3), D, Color("4a3426"))
	b.landmark(c + Vector2(6.0, 6.0), 9.5, Vector3(4.6, 19, 4.6), D, y.lightened(0.05))
	for h in [12.5, 16.0]:
		b.landmark(c + Vector2(6.0, 6.0), h, Vector3(1.6, 2.4, 4.8), D, Color("33333a"))
	_round(b, "cone", c + Vector2(6.0, 6.0), 21.5, Vector3(6.2, 5.0, 6.2), Color("9c4a36"))
	b.landmark(c + Vector2(6.0, 6.0), 25.0, Vector3(0.2, 2.2, 0.2), D, CREAM)
	b.landmark(c + Vector2(6.0, 6.0), 25.3, Vector3(1.2, 0.2, 0.2), D, CREAM)

static func _water_tower(b: CityBuilder, c: Vector2) -> void:
	var s := Color("8e8672") # Bốt Hàng Đậu
	_round(b, "drum", c, 6.0, Vector3(16, 12, 16), s)
	_round(b, "drum", c, 12.2, Vector3(16.8, 0.7, 16.8), s.darkened(0.2))
	_round(b, "cone", c, 14.0, Vector3(16.4, 3.0, 16.4), Color("6d6a66"))
	_round(b, "drum", c, 15.6, Vector3(2.4, 1.4, 2.4), s)
	for i in 14:
		var d := Vector2.from_angle(TAU * i / 14.0)
		for y in [3.0, 6.6, 10.0]:
			b.landmark(c + d * 7.9, y, Vector3(1.0, 2.0, 0.4), d, Color("3a3732"))
	for i in 3:
		b.solid.add(c, Vector2.from_angle(i * PI / 6.0), Vector2(7.2, 7.2), 12.0)

static func _market(b: CityBuilder, c: Vector2) -> void:
	_solid(b, c, Vector2(8.5, 15.5), 9.0) # Dong Xuan market faces west
	b.landmark(c + Vector2(1, 0), 4.0, Vector3(15, 8, 31), D, Color("d8cfb8"))
	var w := Vector2.LEFT
	for i in 5:
		var p := c + Vector2(-7.2, (i - 2) * 6.2)
		var tall := 11.5 if i in [1, 2, 3] else 9.0
		b.landmark(p, tall * 0.5, Vector3(5.8, tall, 1.4), w, Color("e6dcc0"))
		_roof(b, p, tall, 6.2, 2.4, 1.8, w, Color("9c5236"))
		b.landmark(p + w * 0.75, 2.4, Vector3(3.6, 4.4, 0.2), w, Color("3b332c"), 0.25)
		b.landmark(p + w * 0.75, tall - 2.0, Vector3(3.8, 1.4, 0.2), w, Color("b9a57c"))
	b._sign("@CHỢ ĐỒNG XUÂN", c + Vector2(-8.15, 0), 6.7, 12.0, 2.0, w)
	for i in 3:
		_roof(b, c + Vector2(2, (i - 1) * 10.0), 8.0, 10, 2.6, 12, w, Color("7d8f96"))

static func _museum(b: CityBuilder, c: Vector2) -> void:
	_solid(b, c, Vector2(9, 12), 14.0) # History museum: Indochine pagoda
	b.landmark(c + Vector2(0, 3), 4.5, Vector3(14, 9, 18), D, OCHRE)
	_roof(b, c + Vector2(0, 3), 9.0, 17, 3.0, 21, Vector2.DOWN)
	for i in 3:
		var r := 14.0 - i * 3.6
		var y := 5.0 + i * 4.8
		_round(b, "drum", c + Vector2(0, -6), y if i else 5.0, Vector3(r - 2.0, 4.8 if i else 10.0, r - 2.0), OCHRE.lightened(0.05))
		_round(b, "cone", c + Vector2(0, -6), 11.0 + i * 4.4, Vector3(r + 2.4, 2.6, r + 2.4), TILE)
	_round(b, "drum", c + Vector2(0, -6), 22.6, Vector3(0.5, 3.0, 0.5), Color("d8b13f"))

# ---------------------------------------------------------------- south
static func _station(b: CityBuilder, c: Vector2) -> void:
	var e := Vector2.RIGHT # Hanoi station looks east down Tran Hung Dao
	_solid(b, c, Vector2(8, 22), 10.0)
	for s in [-1.0, 1.0]:
		var p := c + Vector2(0, s * 14.0)
		b.landmark(p, 4.2, Vector3(16, 8.4, 14), e, OCHRE.lightened(0.15))
		_roof(b, p, 8.4, 15.5, 3.0, 17, Vector2.DOWN)
		for i in 5:
			b.landmark(p + Vector2(7.1, (i - 2) * 3.0), 4.6, Vector3(1.5, 4.6, 0.25), e, Color("4a6058"), 0.5)
	b.landmark(c, 7.5, Vector3(12.5, 15, 15.5), e, Color("cfcac0"))
	for i in 7:
		b.landmark(c + Vector2(8.1, (i - 3) * 1.75), 7.6, Vector3(0.5, 12.5, 0.7), e, Color("eeeae0"))
	b.landmark(c + Vector2(7.85, 0), 7.4, Vector3(11.5, 11.0, 0.3), e, Color("30424c"), 0.45)
	b._sign("@GA HÀ NỘI", c + Vector2(8.6, 0), 15.6, 11.0, 2.2, e)
	_round(b, "drum", c + Vector2(8.5, 0), 11.5, Vector3(2.6, 2.6, 0.5), CREAM, 0.7)

static func _park(b: CityBuilder, c: Vector2) -> void:
	for i in 40:
		var a := TAU * i / 40.0
		var p := c + Vector2(cos(a) * 45.0, sin(a) * 40.0) + Vector2(b.rng.randf_range(-3, 3), b.rng.randf_range(-3, 3))
		b._flat(p, Vector2(5.5, 5.5), 0.028, Color("6f9a4a"))
		if i % 2:
			_tree(b, p)
	var isle := c + Vector2(6, 2)
	b.landmark(isle, 0.15, Vector3(12, 0.5, 9), D, Color("6b8a45"))
	_round(b, "drum", isle, 1.8, Vector3(4.4, 2.8, 4.4), CREAM)
	_round(b, "cone", isle, 4.2, Vector3(6.4, 2.2, 6.4), Color("b3342a"))
	_boats(b, c, 12.0, 4)
	# ferris wheel
	var w := c + Vector2(-38, 38)
	_solid(b, w, Vector2(3, 1.5), 8.0)
	for i in 16:
		var a := TAU * i / 16.0
		var q := Vector3(w.x + cos(a) * 9.0, 11.5 + sin(a) * 9.0, w.y)
		b._b.far.add(Transform3D(Basis(Vector3.BACK, a + PI / 2).scaled_local(Vector3(3.7, 0.35, 0.35)), q), Color(0.9, 0.9, 0.92, 0.2))
		if i % 2 == 0:
			b._b.far.add(Transform3D(Basis(Vector3.BACK, a).scaled_local(Vector3(18.0, 0.18, 0.18)), Vector3(w.x, 11.5, w.y)), Color(0.8, 0.8, 0.84, 0.0))
		_round(b, "dome", Vector2(q.x, q.z), q.y - 1.0, Vector3(1.7, 1.7, 1.7), Color.from_hsv(i / 16.0, 0.65, 0.95), 0.5)
	for s in [-1.0, 1.0]:
		b._b.far.add(Transform3D(Basis(Vector3.BACK, s * 0.3).scaled_local(Vector3(0.6, 12.0, 0.6)), Vector3(w.x + s * 1.8, 5.7, w.y + 1.0)), Color(0.85, 0.3, 0.3, 0.0))

static func _university(b: CityBuilder, c: Vector2) -> void:
	var n := Vector2.UP # the parabola gate opens north to Lê Thanh Nghị
	b._flat(c, Vector2(42, 27), 0.03, Color("a39a8c"))
	for i in 12:
		var t0 := i / 12.0 * 2.0 - 1.0
		var t1 := (i + 1) / 12.0 * 2.0 - 1.0
		var p := Vector2(t0 * 8.0, 13.0 * (1.0 - t0 * t0))
		var q := Vector2(t1 * 8.0, 13.0 * (1.0 - t1 * t1))
		var d := q - p
		b._b.far.add(Transform3D(Basis(Vector3.BACK, d.angle()).scaled_local(Vector3(d.length() + 0.5, 1.2, 2.2)), Vector3(c.x + (p.x + q.x) * 0.5, (p.y + q.y) * 0.5, c.y - 22)), Color(0.93, 0.91, 0.86, 0.0))
	for s in [-1.0, 1.0]:
		_solid(b, c + Vector2(s * 7.8, -22), Vector2(0.9, 1.2), 5.0)
	_solid(b, c + Vector2(0, 8), Vector2(30, 7), 16.0)
	b.landmark(c + Vector2(0, 8), 8.0, Vector3(60, 16, 13), n, Color("d8c79c"))
	b.landmark(c + Vector2(0, 7), 10.0, Vector3(14, 20, 15), n, Color("e3d4ab"))
	for f in 4:
		for i in 15:
			if absi(i - 7) > 1:
				b.landmark(c + Vector2((i - 7) * 3.9, 1.4), 2.6 + f * 3.7, Vector3(2.6, 2.0, 0.3), n, Color("40565e"), 0.5 if (i * 7 + f * 3) % 5 < 2 else 0.0)
	b._sign("@BÁCH KHOA", c + Vector2(0, -0.7), 17.4, 11.0, 2.2, n)
	for x in [-30, -20, 20, 30]:
		_tree(b, c + Vector2(x, -12), 1.2)

static func _mound(b: CityBuilder, c: Vector2) -> void:
	b._flat(c, Vector2(25, 26), 0.03, Color("6f9a4a")) # Gò Đống Đa and Emperor Quang Trung
	_round(b, "dome", c + Vector2(4, -7), 0.0, Vector3(34, 17, 30), Color("5f8a42"))
	b.solid.add(c + Vector2(4, -7), Vector2.RIGHT, Vector2(15, 12), 6.0)
	var s := c + Vector2(-6, 16)
	_solid(b, s, Vector2(3, 3), 10.0)
	b.landmark(s, 1.8, Vector3(5.5, 3.6, 5.5), D, STONE)
	_round(b, "drum", s, 6.4, Vector3(2.4, 5.6, 2.0), Color("6d6a5e"))
	_round(b, "dome", s, 10.0, Vector3(1.8, 2.0, 1.8), Color("6d6a5e"))
	b.landmark(s + Vector2(1.5, 0.3), 7.4, Vector3(0.7, 3.0, 0.7), D, Color("6d6a5e"))
	for i in 7:
		_tree(b, c + Vector2(-21 + i * 7, 22 if i % 2 else 24), 0.9)

# ---------------------------------------------------------------- west
static func _glass_tower(b: CityBuilder, c: Vector2, base: Vector2, tall: float, col: Color) -> void:
	_solid(b, c, base * 0.5 + Vector2(3, 3), 20.0)
	b.landmark(c, 5.0, Vector3(base.x + 6, 10, base.y + 6), D, Color("c9ccc9"))
	for a in 4: # glazed shopfronts between columns, all the way round
		var out := D.rotated(a * PI / 2)
		var wide := (base.x if a % 2 == 0 else base.y) + 6.0
		var deep := (base.y if a % 2 == 0 else base.x) * 0.5 + 3.0
		var n := int(wide / 3.0)
		for i in n:
			var p := c + out * (deep + 0.12) + out.orthogonal() * (i - (n - 1) * 0.5) * 3.0
			b.landmark(p, 2.4, Vector3(2.4, 4.0, 0.2), out, Color("51707c"), 0.7 if i % 3 else 0.3)
			b.landmark(p, 7.4, Vector3(2.4, 3.0, 0.2), out, Color("6d8d99"), 0.25)
			if i % 2 == 0: # fins running up the tower
				var q := c + out * (deep - 3.0) + out.orthogonal() * (i - (n - 1) * 0.5) * (wide - 6.0) / wide * 3.0
				b.landmark(q, 10.0 + (tall - 10.0) * 0.1, Vector3(0.35, (tall - 10.0) * 0.2, 0.5), out, Color("e6ecee"))
		b.landmark(c + out * (deep + 1.4), 4.8, Vector3(wide * 0.4, 0.35, 3.0), out, Color("e6ecee"), 0.2)
	var steps := 5
	for i in steps:
		var k := 1.0 - 0.07 * i
		var h := (tall - 10.0) / steps
		var y := 10.0 + h * (i + 0.5)
		b.landmark(c, y, Vector3(base.x * k, h, base.y * k), D, col.lightened(0.05 * i))
		for f in int(h / 3.4): # lit floors
			var fy := y - h * 0.5 + 1.7 + f * 3.4
			b.landmark(c, fy, Vector3(base.x * k + 0.12, 0.7, base.y * k + 0.12), D, Color("dfeaee"), 0.35 if (f * 5 + i * 3) % 4 == 0 else 0.0)
	b.landmark(c, tall + 3.0, Vector3(base.x * 0.4, 6, base.y * 0.4), D, col.darkened(0.2))
	b.landmark(c, tall + 11.0, Vector3(0.6, 12, 0.6), D, Color("d8433a"), 0.8)

static func _twins(b: CityBuilder, c: Vector2) -> void:
	_glass_tower(b, c + Vector2(-13, 5), Vector2(14, 16), 72.0, Color("6f94b3"))
	_glass_tower(b, c + Vector2(13, 5), Vector2(14, 16), 72.0, Color("6f94b3"))
	_glass_tower(b, c + Vector2(0, -13), Vector2(18, 13), 108.0, Color("5f86a8"))

static func _pyramid(b: CityBuilder, c: Vector2) -> void:
	b._flat(c, Vector2(28, 28), 0.03, Color("8fa06a")) # Hanoi museum: a pyramid on its head
	_solid(b, c, Vector2(8, 8), 20.0)
	b.landmark(c, 1.0, Vector3(16, 2, 16), D, Color("6d7f88"))
	for i in 5:
		var w := 15.0 + i * 6.0
		b.landmark(c, 3.4 + i * 3.6, Vector3(w, 3.0, w), D, Color("c9b893").lightened(0.05 * i))
		b.landmark(c, 5.2 + i * 3.6, Vector3(w - 0.6, 0.7, w - 0.6), D, Color("3d5159"), 0.6)
	b.landmark(c, 21.2, Vector3(41, 0.8, 41), D, Color("e0d3b4"))
	for p in [Vector2(-24, -24), Vector2(24, -24), Vector2(-24, 24), Vector2(24, 24), Vector2(0, 25), Vector2(-25, 0)]:
		_tree(b, c + p, 1.1)

static func _zoo(b: CityBuilder, c: Vector2) -> void: # Thủ Lệ
	b.landmark(c + Vector2(-8, 0), 0.15, Vector3(24, 0.5, 18), D, Color("6b8a45"))
	b.landmark(c + Vector2(-8, 0), 2.0, Vector3(9, 3.4, 6), D, Color("a8452f"))
	_curved_roof(b, c + Vector2(-8, 0), 3.7, 12, 8, Vector2.RIGHT)
	for p in [Vector2(-17, -6), Vector2(1, -6), Vector2(-17, 6), Vector2(1, 6)]:
		_tree(b, c + p, 0.9)
	_boats(b, c + Vector2(24, 0), 9.0, 3)

static func _boats(b: CityBuilder, c: Vector2, r: float, n: int) -> void:
	for i in n: # swan pedal boats
		var p := c + Vector2.from_angle(TAU * i / n + 0.4) * r
		var f := Vector2.from_angle(TAU * i / n + 1.9)
		b.landmark(p, 0.45, Vector3(1.6, 0.7, 2.8), f, Color("f4f4ef"))
		b.landmark(p + f * 1.3, 1.5, Vector3(0.35, 1.7, 0.35), f, Color("f4f4ef"))
		b.landmark(p + f * 1.6, 2.3, Vector3(0.35, 0.35, 0.9), f, Color("f08a3c"))
		b.landmark(p, 1.9, Vector3(1.7, 0.12, 2.0), f, Color("d85545"))

## Whether old houses stand here instead: the lanes by the lake, on the same side of the road.
static func _lanes(b: CityBuilder, e: RoadGraph.Edge, p: Vector2, side: int) -> bool:
	for o in b.graph.streets:
		if CityData.old_lane(o.name):
			var q := Geometry2D.get_closest_point_to_segment(p, o.pa, o.pb)
			if q.distance_to(p) < 26.0 and (q - e.pa).dot(e.right) * side > e.half + 1.0:
				return true
	return false

## Lakeside promenades: no houses between the road and the water.
static func _shores(b: CityBuilder) -> void:
	for e in b.graph.streets:
		var mid := e.at(e.length * 0.5)
		var sides := []
		if e.name == "Thanh Niên" and mid.y < -320.0:
			sides = [-1, 1]
		elif e.name == "Lạc Long Quân" and mid.y < -280.0 or e.name == "Nghi Tàm" and mid.x < -330.0:
			sides = [1 if e.right.dot(Vector2(-478, -395) - mid) > 0.0 else -1]
		for s in sides:
			var lat: float = e.half + RoadGraph.WALK[e.type]
			var n := maxi(1, roundi(e.length / 9.0))
			var half := e.length / n * 0.5
			for i in n:
				if _lanes(b, e, e.at((i * 2 + 1) * half, (lat + 14.0) * s), s):
					continue
				b._reserved.add(e.at((i * 2 + 1) * half, (lat + 14.0) * s), e.dir, Vector2(half + 0.05, 14.0))
				var p := e.at((i * 2 + 1) * half, (lat + 3.0) * s)
				b.landmark(p, 0.45, Vector3(0.5, 0.12, 2.0), e.dir, Color("8a5a3a")) # benches facing the water
				b.landmark(p, 0.2, Vector3(0.4, 0.4, 1.4), e.dir, STONE)

# ---------------------------------------------------------------- bridges and the metro
## Carries Train street over the river: level with the top of the dyke all the
## way, with the track laid on it, then along a bank on the far side.
static func _rail_bridge(b: CityBuilder) -> void:
	var steel := Color("6e5a4e")
	var stone := Color("9b927f")
	var from := Train.river_gate(b.graph)
	var x := from.x
	var y := Terrain.h(from)
	var shore := Outskirts.north(x) - 3.0
	var end := Train.LINE[-1].y
	var k := MeshKit.new()
	var long := from.y - shore
	k.box(Vector3(x, y - 0.35, from.y - long * 0.5), Vector3(6.8, 0.7, long), steel)
	var n := roundi(long / 20.0)
	var bay := (long - 3.0) / n
	var slope := Basis(Vector3.RIGHT, atan2(5.4, bay * 0.5))
	var lean := Basis(Vector3.RIGHT, -atan2(5.4, bay * 0.5))
	var beam := Vector3(0.3, 0.3, Vector2(5.4, bay * 0.5).length())
	for i in n + 1:
		var z := from.y - 1.5 - i * bay
		for side: float in [-3.2, 3.2]:
			k.box(Vector3(x + side, y + 2.7, z), Vector3(0.4, 5.4, 0.4), steel)
			if i < n: # the top rail, and braces that meet it halfway along each bay
				k.box(Vector3(x + side, y + 5.4, z - bay * 0.5), Vector3(0.4, 0.5, bay), steel)
				k.box(Vector3(x + side, y + 2.7, z - bay * 0.25), beam, steel, MeshKit.PLAIN, slope)
				k.box(Vector3(x + side, y + 2.7, z - bay * 0.75), beam, steel, MeshKit.PLAIN, lean)
				k.box(Vector3(x + side, y + 1.1, z - bay * 0.5), Vector3(0.12, 0.12, bay), steel)
		k.box(Vector3(x, y + 5.4, z), Vector3(6.4, 0.35, 0.35), steel)
		if z < Outskirts.south(x) + 6.0 and i < n:
			k.box(Vector3(x, (y - 0.7 - 2.5) * 0.5, z), Vector3(7.4, y - 0.7 + 2.5, 2.4), stone)
	# the far bank
	k.box(Vector3(x, y * 0.5 - 0.9, shore), Vector3(8.4, y + 1.7, 3.0), stone)
	for side: float in [-1.0, 1.0]:
		k.quad(Vector3(x + 3.2 * side, y, shore), Vector3(x + 3.2 * side, y, end), Vector3(x + 8.5 * side, -0.1, end), Vector3(x + 8.5 * side, -0.1, shore), Vector3(side, 1, 0), Color("6d8a45"))
	k.quad(Vector3(x - 3.2, y, shore), Vector3(x + 3.2, y, shore), Vector3(x + 3.2, y, end), Vector3(x - 3.2, y, end), Vector3.UP, Color("7d776c"))
	b._reserved.add(Vector2(x, (shore + end) * 0.5), Vector2.RIGHT, Vector2(9.5, absf(end - shore) * 0.5 + 3.0))
	# the track
	var z := from.y - 0.4
	while z > end:
		k.box(Vector3(x, y + 0.03, z), Vector3(2.2, 0.08, 0.35), Color("5b4a3a"))
		z -= 1.1
	for side: float in [-0.6, 0.6]:
		k.box(Vector3(x + side, y + 0.09, (from.y + end) * 0.5), Vector3(0.14, 0.14, from.y - end), Color("b8b4ab"))
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Models.prop_material()
	b.add_child(mi)

const METRO_Y := 9.0

## Tô Lịch creek and the elevated metro share the strip west of the Láng road.
static func _viaduct(b: CityBuilder) -> void:
	var creek := MeshKit.new()
	var line := PackedVector2Array()
	var water := PackedVector2Array()
	for r in CityData.ROADS:
		if r[0] != "Đường Láng":
			continue
		var pts := CityBuilder.points(r[2])
		for i in pts.size():
			var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var west := Vector2(-d.y, d.x)
			if west.x > 0.0:
				west = -west
			water.append(pts[i] + west * 19.0)
			line.append(pts[i] + west * 32.0)
	b.metro_line = line
	for i in line.size() - 1:
		var a := line[i]
		var e := line[i + 1]
		var d := (e - a).normalized()
		var l := a.distance_to(e)
		var side := d.orthogonal()
		var w0 := water[i]
		var w1 := water[i + 1]
		creek.quad(CityBuilder.v3(w0 - side * 5.0, 0.04), CityBuilder.v3(w1 - side * 5.0, 0.04), CityBuilder.v3(w1 + side * 5.0, 0.04), CityBuilder.v3(w0 + side * 5.0, 0.04), Vector3.UP, Color.WHITE)
		for s in [-5.2, 5.2]:
			b.landmark((w0 + w1) * 0.5 + side * s, 0.4, Vector3(0.4, 0.8, w0.distance_to(w1)), d, STONE)
		b._reserved.add((a + w0 + e + w1) * 0.25, d, Vector2(l * 0.5 + 4.0, 14.5))
		b.solid.add((w0 + w1) * 0.5, d, Vector2(l * 0.5 + 1.0, 5.4), 1.0)
		var deck := b.begin_deck(a, d, l, 2.8)
		deck.bottom = METRO_Y - 1.2
		deck.top = METRO_Y + 0.9
		b.landmark((a + e) * 0.5, METRO_Y - 0.6, Vector3(5.4, 1.2, l + 1.0), d, Color("c4c2ba"))
		for s in [-2.6, 2.6]:
			b.landmark((a + e) * 0.5 + side * s, METRO_Y + 0.4, Vector3(0.25, 0.9, l + 1.0), d, Color("d8d6cf"))
		var n := int(l / 22.0)
		for k in n:
			var p := a.lerp(e, (k + 0.5) / n)
			_round(b, "drum", p, 3.6, Vector3(1.9, 7.4, 1.9), Color("b5b3ab"))
			b.landmark(p, 7.5, Vector3(4.6, 1.0, 1.9), d, Color("b5b3ab"))
			b.solid.add(p, d, Vector2(1.0, 1.0), 7.0)
		var m := (a + e) * 0.5
		if l > 110.0: # a station per long stretch
			b.landmark(m, METRO_Y + 0.1, Vector3(10.0, 0.6, 34), d, Color("d8d6cf"))
			for s in [-4.8, 4.8]:
				b.landmark(m + side * s, METRO_Y + 2.0, Vector3(0.3, 3.4, 34), d, Color("5f9fb5"), 0.35)
				for k in [-1.0, 1.0]:
					b.landmark(m + side * s + d * k * 14.0, 4.2, Vector3(0.9, 8.4, 0.9), d, Color("b5b3ab"))
			_roof(b, m, METRO_Y + 3.7, 12.0, 1.8, 35.0, d, Color("3f8f6a"))
			deck.half = 5.0
			deck.top = METRO_Y + 4.0
		b.end_sight()
	b._water(creek.build(), Vector3.ZERO, Color("4a5a48"))
