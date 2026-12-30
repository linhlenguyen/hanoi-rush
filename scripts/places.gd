class_name Places
## Where people go and parcels are sent apart from ordinary houses: sights,
## temples, hospitals, the station, the university, ministries, hotels, parks
## and lakes. Every entry becomes an address at the nearest proper street.

## kind of building -> [what to call it ("" = its own label), the trip it belongs to (see Fares.TRIPS), worth a photo stop]
const LIST := {
	"station": ["Ga Hà Nội", "train", false],
	"hospital": ["Bệnh viện", "clinic", false],
	"school": ["Trường", "study", false],
	"campus_tower": ["Đại học Bách Khoa", "study", false],
	"campus_library": ["Thư viện Bách Khoa", "study", false],
	"campus_hall": ["Giảng đường Bách Khoa", "study", false],
	"bach_khoa": ["Đại học Bách Khoa", "study", false],
	"foreign_ministry": ["Bộ Ngoại Giao", "work", false],
	"national_assembly": ["Nhà Quốc Hội", "work", true],
	"party_office": ["Văn phòng Trung ương", "work", false],
	"glass_tower": ["Tòa nhà kính", "work", false],
	"twin_towers": ["Tháp đôi", "work", false],
	"bus_garage": ["Gara xe buýt", "work", false],
	"lake_hotel": ["Khách sạn", "hotel", false],
	"dong_xuan": ["Chợ Đồng Xuân", "market", true],
	"stadium": ["Sân Hàng Đẫy", "leisure", false],
	"thong_nhat": ["Công Viên Thống Nhất", "leisure", true],
	"thu_le": ["Đảo Thủ Lệ", "leisure", false],
	"bach_thao": ["Vườn Bách Thảo", "leisure", true],
	"dong_da_mound": ["Gò Đống Đa", "leisure", true],
	"park": ["", "leisure", false],
	"flower_garden": ["", "leisure", false],
	"square": ["", "leisure", false],
	"chua": ["", "temple", false],
	"temple_of_literature": ["Văn Miếu", "temple", true],
	"one_pillar": ["Chùa Một Cột", "temple", true],
	"tran_quoc": ["Chùa Trấn Quốc", "temple", true],
	"quan_thanh": ["Đền Quán Thánh", "temple", true],
	"tay_ho_temple": ["Phủ Tây Hồ", "temple", true],
	"two_sisters": ["Đền Hai Bà Trưng", "temple", true],
	"ngoc_son": ["Đền Ngọc Sơn", "temple", true],
	"cua_bac": ["Nhà Thờ Cửa Bắc", "temple", true],
	"cathedral": ["Nhà Thờ Lớn", "temple", true],
	"turtle_tower": ["Hồ Gươm", "", true],
	"opera": ["Nhà Hát Lớn", "", true],
	"mausoleum": ["Lăng Bác", "", true],
	"ba_dinh_square": ["Quảng Trường Ba Đình", "", false],
	"presidential_palace": ["Phủ Chủ Tịch", "", false],
	"stilt_house": ["Nhà Sàn Bác Hồ", "", false],
	"ho_chi_minh_museum": ["Bảo Tàng Hồ Chí Minh", "", true],
	"war_memorial": ["Đài Liệt Sĩ Bắc Sơn", "", false],
	"doan_mon": ["Đoan Môn", "", true],
	"flag_tower": ["Cột Cờ", "", true],
	"history_museum": ["Bảo Tàng Lịch Sử", "", true],
	"hanoi_museum": ["Bảo Tàng Hà Nội", "", true],
	"water_tower": ["Bốt Hàng Đậu", "", true],
	"co_loa": ["Thành Cổ Loa", "", true],
}
const NEAR := 95.0                 ## how far from its street a place may lie, metres

## An address for every such place on the map, with "kind", "trip" and "sight" added.
static func all(graph: RoadGraph) -> Array:
	var out := []
	for b in CityData.BUILDINGS:
		if not LIST.has(b.kind):
			continue
		var what: Array = LIST[b.kind]
		var own: String = b.get("label", "")
		var name_of: String = what[0]
		if name_of == "":
			if own == "":
				continue
			name_of = own
		elif b.kind in ["hospital", "school", "lake_hotel"] and own != "":
			name_of += " " + _title(own)
		var a := _kerb(graph, Vector2(b.at[0], b.at[1]), name_of)
		if a.is_empty():
			continue
		a.kind = b.kind
		a.trip = what[1]
		a.sight = what[2]
		out.append(a)
	return out

static func _title(s: String) -> String:
	var out := PackedStringArray()
	for w in s.split(" "):
		out.append(w if w in ["THCS", "THPT"] else w.left(1) + w.substr(1).to_lower())
	return " ".join(out)

## The spot at the nearest proper street where you pull up for somewhere.
static func _kerb(graph: RoadGraph, c: Vector2, label: String) -> Dictionary:
	var best: RoadGraph.Edge = null
	var least := NEAR
	for e in graph.edges:
		if e.type == CityData.ALLEY or e.deck or e.bridge or e.rail or e.closed or e.length < 24.0:
			continue
		var d := Geometry2D.get_closest_point_to_segment(c, e.pa, e.pb).distance_to(c)
		if d < least:
			least = d
			best = e
	if best == null:
		return {}
	var lo := RoadGraph.RING + 3.0 if graph.rings.has(best.a) else 11.0
	var hi := best.length - (RoadGraph.RING + 3.0 if graph.rings.has(best.b) else 11.0)
	var s := clampf((c - best.pa).dot(best.dir), lo, maxf(lo, hi))
	var side := 1.0 if (c - best.at(s)).dot(best.right) > 0.0 else -1.0
	return {"edge": best.id, "s": s, "side": int(side), "no": 0, "label": label, "stop": best.at(s, (best.half - 1.1) * side),
		"door": best.at(s, (best.half + 0.8) * side), "out": best.right * -side, "district": CityData.district_of(c)}
