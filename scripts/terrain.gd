class_name Terrain
## The lie of the land: flat, except where the dyke roads run along an embankment.
## Everything that stands or moves asks h() how high the ground is.

const DYKES := ["Trần Khánh Dư", "Trần Quang Khải", "Yên Phụ", "Nghi Tàm"]
const TALL := 3.0                  ## metres from the city up to the dyke road
const FLAT := 13.3                 ## the top reaches this far from the middle of the road
const RUN := 24.0                  ## and slopes down over this much more
const TAPER := 75.0                ## the two ends of the dyke come down over this length
const CELL := 40.0
const SHORE := 5.0                 ## round a lake it is flat for this far, path and all,
const SHORE_END := 16.0            ## and the slope is itself again from here

static var _line := []             ## [from, to, height at from, height at to]
static var _cells := {}
static var _shores := []           ## lakes at the foot of the slope: [the box round one, its outline]
static var _pads := []             ## level yards cut into the slope: [centre, axis, half size, height]

static func setup() -> void:
	TamDao.read()
	_line.clear()
	_cells.clear()
	_pads.clear()
	_shores.clear()
	var roads := []
	for r in CityData.ROADS:
		if r[0] in DYKES:
			var pts := PackedVector2Array()
			for i in range(0, r[2].size(), 2):
				pts.append(Vector2(r[2][i], r[2][i + 1]))
			roads.append(pts)
	for pts: PackedVector2Array in roads:
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var loose := [true, true]
		for k in 2:
			for o: PackedVector2Array in roads:
				if o != pts and (o[0].distance_to(pts[-k]) < 14.0 or o[-1].distance_to(pts[-k]) < 14.0):
					loose[k] = false
		var run := 0.0
		for i in pts.size() - 1:
			var l := pts[i].distance_to(pts[i + 1])
			var n := maxi(1, ceili(l / 12.0))
			for j in n:
				var ends := []
				for t in [float(j) / n, float(j + 1) / n]:
					var at: float = run + l * t
					var up := 1.0
					if loose[0]:
						up = minf(up, smoothstep(0.0, TAPER, at))
					if loose[1]:
						up = minf(up, smoothstep(0.0, TAPER, total - at))
					ends.append([pts[i].lerp(pts[i + 1], t), up * TALL])
				_line.append([ends[0][0], ends[1][0], ends[0][1], ends[1][1]])
			run += l
	for i in _line.size():
		var box := Rect2(_line[i][0], Vector2.ZERO).expand(_line[i][1]).grow(FLAT + RUN)
		for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
			for y in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
				var k := Vector2i(x, y)
				if not _cells.has(k):
					_cells[k] = PackedInt32Array()
				_cells[k].append(i)
	for l in CityData.LAKES:
		var shore := CityData.lake_shape(l, 0.0, 72)
		var box := Lands.bounds(shore).grow(SHORE_END)
		if near(box.position, maxf(box.size.x, box.size.y)):
			_shores.append([box, shore])

## Metres above the flat city.
static func h(p: Vector2) -> float:
	if p.y < TamDao.FOOT:
		return TamDao.h(p) if TamDao.on else 0.0
	var pool = _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)))
	if pool == null:
		return 0.0
	for q in _pads:
		var d: Vector2 = p - q[0]
		if absf(d.dot(q[1])) < q[2].x and absf(d.dot(q[1].orthogonal())) < q[2].y:
			return q[3]
	var best := 0.0
	var road := 0.0 # the top itself, which gives way to nothing
	for i in pool:
		var s: Array = _line[i]
		var c := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		var d := c.distance_to(p)
		if d < FLAT + RUN:
			var up := lerpf(s[2], s[3], s[0].distance_to(c) / s[0].distance_to(s[1]))
			best = maxf(best, up * (1.0 - smoothstep(FLAT, FLAT + RUN, d)))
			road = maxf(road, up * (1.0 - smoothstep(FLAT, FLAT + 6.0, d)))
	if best - road > 0.001:
		for s in _shores:
			if s[0].has_point(p):
				best = maxf(road, best * smoothstep(SHORE, SHORE_END, _from_shore(s[1], p)))
	return best

## Metres from the water, 0 on it.
static func _from_shore(shore: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, shore):
		return 0.0
	var least := INF
	for i in shore.size():
		least = minf(least, Geometry2D.get_closest_point_to_segment(p, shore[i], shore[(i + 1) % shore.size()]).distance_squared_to(p))
	return sqrt(least)

static func pad(at: Vector2, axis: Vector2, half: Vector2, level: float) -> void:
	_pads.append([at, axis, half, level])

## Whether any of a square of ground may be raised.
static func near(p: Vector2, size: float) -> bool:
	for x in range(floori(p.x / CELL), floori((p.x + size) / CELL) + 1):
		for y in range(floori(p.y / CELL), floori((p.y + size) / CELL) + 1):
			if _cells.has(Vector2i(x, y)):
				return true
	return false
