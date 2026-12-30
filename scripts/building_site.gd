class_name BuildingSite extends Node3D
## Houses and towers that are still going up. Now and then a plot on a street gets one instead of a
## finished house: a concrete frame behind a scaffold, or on the big plots a tower with a crane over it.

const FEW := 0.022                 ## share of ordinary plots that are building sites,
const MANY := 0.11                  ## and of the plots for offices and tower blocks
const BIG := 11.0                  ## metres wide from which a plot gets a crane
const JIB := 21.0                  ## metres the crane reaches
const SPREE := 0.55                ## how far it swings either way, away from the street

const CONCRETE := Color("a9a79f")
const BRICK := Color("a5553a")
const STEEL := Color("5a6068")
const PLANK := Color("a67c4a")
const NET := Color("2f8f62")
const CRANE := Color("f0b429")
const NAMES := ["CÔNG TRƯỜNG", "NHÀ ĐANG XÂY", "ĐANG THI CÔNG", "XÂY NHÀ TRỌN GÓI"]

## Whether that plot is one. It is the same every time, and no other house changes for it.
static func here(e: RoadGraph.Edge, c: Vector2, w: float, style: int) -> bool:
	if CityData.old_lane(e.name):
		return false
	var share := MANY if w >= BIG and style in [2, 4, 9] else FEW
	return absi(hash("site %d %d" % [roundi(c.x), roundi(c.y)])) % 1000 < share * 1000.0

## Takes the house that was just planned off its plot. The ground, the fence round it and the dice stay.
static func claim(b: CityBuilder, e: RoadGraph.Edge, s: float, out: Vector2, along: Vector2) -> void:
	var id := b._houses.size() - 1
	var h: Array = b._houses[id]
	var big: bool = h[2] * 2.0 >= BIG
	var dice := absi(hash("floors %d %d" % [roundi(h[0].x), roundi(h[0].y)]))
	var plan: int = maxi(h[7], 3)
	var done := clampi(plan - dice % (4 if big else 3), 2, 9 if big else 7)
	h.resize(6)
	h[4] = done * 3.3 + 0.6
	b.solid.height[b.solid.height.size() - 1] = h[4]
	if b.addresses.size() and b.addresses[-1].edge == e.id and b.addresses[-1].s == s: # nobody lives there yet
		b.addresses.pop_back()
	b.sites.append({"id": id, "c": h[0], "out": out, "along": along, "w": h[2] * 2.0, "depth": h[3] * 2.0, "floors": done, "big": big, "base": h[5], "dice": dice})

var _jibs: Array = []              ## [node, yaw it swings about, pace, phase]
var _t := 0.0

func _process(dt: float) -> void:
	_t += dt
	for j in _jibs:
		j[0].rotation.y = j[1] + sin(_t * j[2] + j[3]) * SPREE

## Once it is known which houses stand.
static func build(b: CityBuilder) -> void:
	var all := BuildingSite.new()
	b.add_child(all)
	var cranes := []
	for q in b.sites:
		if CityBuilder.Batch.gone.has(q.id):
			continue
		var n := Node3D.new()
		n.position = Vector3(q.c.x, q.base, q.c.y)
		n.basis = CityBuilder.facing(q.out)
		all.add_child(n)
		b.site_nodes[q.id] = n
		var k := MeshKit.new()
		if q.big:
			_tower(k, q)
		else:
			_frame(k, q)
		_show(b, n, k, 330.0 if q.big else 190.0)
		_board(n, q)
		if q.big and cranes.all(func(p): return p.distance_to(q.c) > JIB * 2.0): # out of each other's way
			cranes.append(q.c)
			all._crane(b, n, q)

static func _show(b: CityBuilder, n: Node3D, k: MeshKit, reach: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Models.prop_material()
	mi.visibility_range_end = reach
	n.add_child(mi)
	b.site_meshes.append([mi, reach])
	return mi

static func _bar(k: MeshKit, a: Vector3, z: Vector3, fat: float, col: Color) -> void:
	var d := z - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	k.box((a + z) * 0.5, Vector3(fat, fat, d.length()), col, MeshKit.PLAIN, Basis.looking_at(d, up))

# x runs along the street, z towards it
## A family house: posts and slabs, brick between them lower down, a scaffold with a net in front.
static func _frame(k: MeshKit, q: Dictionary) -> void:
	var w: float = q.w - 0.06
	var front: float = q.depth * 0.5 - 1.25
	var back: float = -q.depth * 0.5 + 0.03
	var mid := (front + back) * 0.5
	var deep := front - back
	var n: int = q.floors
	var cols := 2 if w < 6.0 else 3
	for f in n:
		var y := f * 3.3
		k.box(Vector3(0, y + 3.2, mid), Vector3(w, 0.22, deep), CONCRETE.lightened(0.05 * (f % 2)))
		for i in cols:
			for z: float in [front - 0.16, mid, back + 0.16]:
				k.box(Vector3(lerpf(-w * 0.5 + 0.16, w * 0.5 - 0.16, float(i) / (cols - 1)), y + 1.55, z), Vector3(0.28, 3.1, 0.28), CONCRETE.darkened(0.12))
		if f < n - 1: # brick comes after the concrete, a floor or so behind
			var up := 3.0 if f < n - 2 else 1.4
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 - 0.07), y + up * 0.5, mid), Vector3(0.12, up, deep - 0.1), BRICK.darkened(0.06 * (f % 2)))
			k.box(Vector3(0, y + up * 0.5, back + 0.07), Vector3(w - 0.1, up, 0.12), BRICK)
			if f > 0:
				k.box(Vector3(0, y + 0.45, front - 0.1), Vector3(w - 0.3, 0.9, 0.14), BRICK.lightened(0.06))
				if f < n - 2:
					for s: float in [-1.0, 1.0]:
						k.box(Vector3(s * (w * 0.5 - 0.42), y + 1.9, front - 0.1), Vector3(0.6, 2.2, 0.14), BRICK.lightened(0.03))
	for i in cols: # bars waiting for the next floor
		for z: float in [front - 0.16, mid, back + 0.16]:
			for s: float in [-0.08, 0.08]:
				k.box(Vector3(lerpf(-w * 0.5 + 0.16, w * 0.5 - 0.16, float(i) / (cols - 1)) + s, n * 3.3 + 0.45, z + s), Vector3(0.04, 0.9, 0.04), Color("7a4630"))
	_scaffold(k, w, front + 0.15, front + 1.1, n * 3.3 + 1.0)
	for f in range(1, n): # nets, not on every floor
		if (q.dice >> f) % 3 != 0:
			k.box(Vector3(0, f * 3.3 + 1.9, front + 1.16), Vector3(w - 0.1, 2.6, 0.04), NET.darkened(0.07 * (f % 2)))
	_fence(k, -w * 0.5, w * 0.5, q.depth * 0.5 - 0.06, 1.7, q.dice, w > 4.4)
	_heap(k, Vector3(-w * 0.22, 0, front - 1.4), 0.85, Color("c9a86a"))
	_bricks(k, Vector3(w * 0.24, 0, front - 1.5))

static func _scaffold(k: MeshKit, w: float, z0: float, z1: float, high: float) -> void:
	var bays := maxi(1, roundi(w / 2.2))
	for i in bays + 1:
		var x := lerpf(-w * 0.5 + 0.06, w * 0.5 - 0.06, float(i) / bays)
		for z: float in [z0, z1]:
			k.box(Vector3(x, high * 0.5, z), Vector3(0.07, high, 0.07), STEEL)
	var y := 3.3
	while y < high:
		k.box(Vector3(0, y, (z0 + z1) * 0.5), Vector3(w - 0.05, 0.07, z1 - z0), PLANK)
		k.box(Vector3(0, y + 0.95, z1), Vector3(w - 0.05, 0.05, 0.05), STEEL)
		y += 3.3
	for i in bays:
		var a := lerpf(-w * 0.5, w * 0.5, float(i) / bays)
		var z := lerpf(-w * 0.5, w * 0.5, float(i + 1) / bays)
		if i % 2 == 0:
			_bar(k, Vector3(a, 0.2, z1), Vector3(z, 3.2, z1), 0.05, STEEL)

## Corrugated sheets along the street, with a gate when there is room for one.
static func _fence(k: MeshKit, x0: float, x1: float, z: float, high: float, dice: int, gate := true) -> void:
	var tin: Color = [Color("3f78a8"), Color("3d8a62"), Color("9aa4ab")][dice % 3]
	var n := maxi(2, roundi((x1 - x0) / 0.7))
	var l := (x1 - x0) / n
	for i in n:
		var open := gate and i in [n / 2, n / 2 - 1]
		k.box(Vector3(x0 + (i + 0.5) * l, high * 0.5, z - (0.05 if i % 2 else 0.0)), Vector3(l, high, 0.05), Color("d8d2c0") if open else tin.darkened(0.12 * (i % 2)))
	for i in 7: # striped along the top, lit at night
		k.box(Vector3(lerpf(x0, x1, (i + 0.5) / 7.0), high + 0.07, z), Vector3((x1 - x0) / 7.0, 0.14, 0.09), Roadworks.ORANGE if i % 2 == 0 else Roadworks.WHITE, Vector2(0, 0.35))

static func _heap(k: MeshKit, p: Vector3, r: float, col: Color) -> void:
	k.cyl(p + Vector3(0, r * 0.38, 0), r, r * 0.76, col, 8, r * 0.16)
	k.cyl(p + Vector3(r * 0.7, r * 0.22, r * 0.3), r * 0.55, r * 0.44, col.darkened(0.08), 7, r * 0.1)

static func _bricks(k: MeshKit, p: Vector3) -> void:
	k.box(p + Vector3(0, 0.06, 0), Vector3(1.2, 0.12, 0.9), PLANK)
	k.box(p + Vector3(0, 0.45, 0), Vector3(1.1, 0.66, 0.8), BRICK)
	k.box(p + Vector3(-0.2, 0.9, 0), Vector3(0.6, 0.24, 0.8), BRICK.lightened(0.08))

static func _worker(k: MeshKit, p: Vector3, turn: float) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis.IDENTITY, p)
	Roadworks.worker(k, 0.0, 0.0, turn)
	k.xf = was

## An office or a block of flats: many posts, a lift shaft ahead of the rest, a yard with machines.
static func _tower(k: MeshKit, q: Dictionary) -> void:
	var w: float = q.w - 1.2
	var front: float = q.depth * 0.5 - 4.6
	var back: float = -q.depth * 0.5 + 0.5
	var mid := (front + back) * 0.5
	var deep := front - back
	var n: int = q.floors
	var cols := maxi(3, roundi(w / 4.0) + 1)
	for f in n:
		var y := f * 3.3
		k.box(Vector3(0, y + 3.18, mid), Vector3(w, 0.26, deep), CONCRETE.lightened(0.05 * (f % 2)))
		for i in cols:
			for z: float in [front - 0.3, mid, back + 0.3]:
				k.box(Vector3(lerpf(-w * 0.5 + 0.3, w * 0.5 - 0.3, float(i) / (cols - 1)), y + 1.52, z), Vector3(0.42, 3.05, 0.42), CONCRETE.darkened(0.14))
		if f < n - 2: # walls and the first windows
			for i in cols - 1:
				var x := lerpf(-w * 0.5 + 0.3, w * 0.5 - 0.3, (i + 0.5) / (cols - 1))
				var wide := (w - 0.6) / (cols - 1) - 0.45
				var glass: bool = f < n - 4 and (q.dice >> (i + f)) % 4 != 0
				k.box(Vector3(x, y + (1.5 if glass else 0.6), front - 0.3), Vector3(wide, 3.0 if glass else 1.2, 0.12), Color("5f8fa8") if glass else BRICK.darkened(0.05 * (i % 2)))
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 - 0.2), y + 1.5, mid), Vector3(0.12, 3.0, deep - 0.7), BRICK.darkened(0.08 * (f % 2)))
			k.box(Vector3(0, y + 1.5, back + 0.2), Vector3(w - 0.7, 3.0, 0.12), BRICK)
		else: # nets round the floors being worked on
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * (w * 0.5 + 0.25), y + 1.7, mid), Vector3(0.05, 3.2, deep + 0.4), NET.darkened(0.08 * (f % 2)))
			k.box(Vector3(w * 0.25 * (1.0 if f % 2 else -1.0), y + 1.7, front + 0.3), Vector3(w * 0.5, 3.2, 0.05), NET.darkened(0.08 * (f % 2)))
			_bar(k, Vector3(-w * 0.5, y + 0.9, front + 0.05), Vector3(w * 0.5, y + 0.9, front + 0.05), 0.07, Color("e0a92e"))
	var top := n * 3.3
	k.box(Vector3(w * 0.08, top + 1.9, mid - deep * 0.15), Vector3(3.2, 3.8, 3.0), CONCRETE.darkened(0.05))
	for i in cols:
		for z: float in [front - 0.3, mid, back + 0.3]:
			for s: float in [-0.12, 0.12]:
				k.box(Vector3(lerpf(-w * 0.5 + 0.3, w * 0.5 - 0.3, float(i) / (cols - 1)) + s, top + 0.65, z - s), Vector3(0.05, 1.3, 0.05), Color("7a4630"))
	_worker(k, Vector3(-w * 0.3, top - 0.05, front - 1.6), 0.7)
	_worker(k, Vector3(w * 0.33, top - 0.05, mid + 0.4), 2.4)
	# the yard
	var line: float = q.depth * 0.5 - 0.08
	_fence(k, -q.w * 0.5 + 0.05, q.w * 0.5 - 0.05, line, 2.2, q.dice)
	for s: float in [-1.0, 1.0]:
		var tin: Color = [Color("3f78a8"), Color("3d8a62"), Color("9aa4ab")][q.dice % 3]
		k.box(Vector3(s * (q.w * 0.5 - 0.06), 1.1, line - 2.1), Vector3(0.05, 2.2, 4.1), tin.darkened(0.08))
	k.box(Vector3(0, 0.05, line - 2.2), Vector3(q.w - 0.2, 0.1, 4.3), Color("8f7650")) # bare earth
	_heap(k, Vector3(-q.w * 0.5 + 1.7, 0.08, line - 1.7), 1.25, Color("c9a86a"))
	_bricks(k, Vector3(-q.w * 0.5 + 3.9, 0.08, line - 1.2))
	_worker(k, Vector3(-q.w * 0.5 + 3.4, 0.05, line - 3.0), -1.1)
	if q.w > 13.0:
		var was := k.xf
		k.xf = was * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.6, 0, line - 2.2))
		Roadworks.digger(k, 0.0, 0.0, 0.85)
		k.xf = was

## What is being built, over the fence.
static func _board(n: Node3D, q: Dictionary) -> void:
	var l := Label3D.new()
	l.text = NAMES[0] if q.big else NAMES[q.dice % NAMES.size()]
	l.font = PixelUI.font
	l.font_size = 64
	l.pixel_size = 0.0085 if q.big else minf(0.0058, (q.w - 0.5) / (PixelUI.width(l.text, 64) + 20.0))
	l.modulate = Color("fff6d0")
	l.outline_size = 0
	l.double_sided = false
	l.visibility_range_end = 120.0
	l.position = Vector3(0, 1.35 if q.big else 1.05, q.depth * 0.5 - 0.02)
	n.add_child(l)

## A tower crane beside the building, high enough to clear whatever stands around.
func _crane(b: CityBuilder, n: Node3D, q: Dictionary) -> void:
	var foot := Vector3(q.w * 0.5 - 1.5, 0, q.depth * 0.5 - 2.6)
	var at := n.transform * foot
	var need: float = q.floors * 3.3 + 10.0
	for h in b._houses + b._sights:
		if h[4] > 0.0 and h[0].distance_to(Vector2(at.x, at.z)) < JIB + 4.0 + maxf(h[2], h[3]):
			need = maxf(need, h[4] + h[5] - q.base + 6.0)
	need = minf(ceilf(need / 2.4) * 2.4, 76.8)
	var k := MeshKit.new()
	k.xf = Transform3D(Basis.IDENTITY, foot)
	k.box(Vector3(0, 0.35, 0), Vector3(2.6, 0.7, 2.6), CONCRETE)
	var r := 0.6
	for x: float in [-r, r]:
		for z: float in [-r, r]:
			k.box(Vector3(x, need * 0.5, z), Vector3(0.16, need, 0.16), CRANE)
	var y := 0.7
	var i := 0
	while y < need - 0.1:
		var up := minf(y + 2.4, need)
		var s := r if i % 2 else -r
		for z: float in [-r, r]:
			_bar(k, Vector3(-s, y, z), Vector3(s, up, z), 0.09, CRANE.darkened(0.1))
			_bar(k, Vector3(z, y, -s), Vector3(z, up, s), 0.09, CRANE.darkened(0.1))
		y = up
		i += 1
	_show(b, n, k, 520.0)
	var j := MeshKit.new()
	j.box(Vector3(0, 0.25, 0), Vector3(1.7, 0.5, 1.7), STEEL)
	j.box(Vector3(1.1, 1.0, 0.7), Vector3(1.0, 1.7, 1.3), Color("f4f0e4")) # the driver sits here
	j.box(Vector3(1.1, 1.15, 1.37), Vector3(0.86, 0.9, 0.06), Color("38566b"))
	for x: float in [-0.5, 0.5]: # the mast head
		_bar(j, Vector3(x, 0.5, 0.4), Vector3(0, 5.4, 0), 0.14, CRANE)
		_bar(j, Vector3(x, 0.5, -0.4), Vector3(0, 5.4, 0), 0.14, CRANE)
		j.box(Vector3(x, 0.75, JIB * 0.5), Vector3(0.13, 0.13, JIB), CRANE)
		j.box(Vector3(x, 0.75, -3.8), Vector3(0.15, 0.15, 7.6), CRANE)
	j.box(Vector3(0, 1.65, JIB * 0.5), Vector3(0.13, 0.13, JIB), CRANE)
	var z := 0.6
	i = 0
	while z < JIB - 0.5:
		var far := minf(z + 1.7, JIB)
		var x := 0.5 if i % 2 else -0.5
		_bar(j, Vector3(x, 0.75, z), Vector3(0, 1.65, (z + far) * 0.5), 0.07, CRANE.darkened(0.1))
		_bar(j, Vector3(0, 1.65, (z + far) * 0.5), Vector3(-x, 0.75, far), 0.07, CRANE.darkened(0.1))
		z = far
		i += 1
	_bar(j, Vector3(0, 5.3, 0), Vector3(0, 1.7, JIB * 0.72), 0.07, STEEL)
	_bar(j, Vector3(0, 5.3, 0), Vector3(0, 0.9, -7.2), 0.07, STEEL)
	j.box(Vector3(0, 0.1, -6.6), Vector3(1.3, 1.6, 1.8), CONCRETE.darkened(0.1))
	var trolley: float = JIB * (0.5 + 0.1 * (q.dice % 4))
	var rope: float = clampf(need - q.floors * 3.3 - 5.0, 3.0, 14.0)
	j.box(Vector3(0, 0.55, trolley), Vector3(1.1, 0.25, 0.9), STEEL)
	for x: float in [-0.12, 0.12]:
		j.box(Vector3(x, 0.5 - rope * 0.5, trolley), Vector3(0.04, rope, 0.04), Color("2c2f33"))
	j.box(Vector3(0, 0.4 - rope, trolley), Vector3(0.4, 0.5, 0.3), Color("d8382c"))
	j.box(Vector3(0, -0.35 - rope, trolley), Vector3(0.4, 0.3, 2.6), Color("9a5a3a")) # a bundle of steel
	for p: Vector3 in [Vector3(0, 5.6, 0), Vector3(0, 1.95, JIB)]:
		j.box(p, Vector3(0.36, 0.36, 0.36), Color("ff4438"), Vector2(0, 1.0))
	var arm := Node3D.new()
	arm.position = foot + Vector3(0, need, 0)
	n.add_child(arm)
	_show(b, arm, j, 520.0)
	# over the building and the yards behind it, never over the street
	_jibs.append([arm, PI + 0.35, 0.05 + 0.01 * (q.dice % 3), float(q.dice % 7)])
