class_name CollisionGrid extends RefCounted
## Flat-world collision: oriented boxes in a spatial hash.

const CELL := 14.0
var c := PackedVector2Array()
var ax := PackedVector2Array()
var h := PackedVector2Array()
var height := PackedFloat32Array()
var _cells := {}
var off := {}                    ## boxes that are not there just now
var frame := Transform2D.IDENTITY   ## where boxes are added, see CityBuilder.set_frame

func add(center: Vector2, axis: Vector2, half: Vector2, tall := 10.0) -> int:
	if frame != Transform2D.IDENTITY:
		center = frame * center
		half *= frame.get_scale().x
		axis = frame.basis_xform(axis).normalized()
	var id := c.size()
	c.append(center)
	ax.append(axis)
	h.append(half)
	height.append(tall)
	var ex := absf(axis.x) * half.x + absf(axis.y) * half.y
	var ey := absf(axis.y) * half.x + absf(axis.x) * half.y
	for gx in range(floori((center.x - ex) / CELL), floori((center.x + ex) / CELL) + 1):
		for gy in range(floori((center.y - ey) / CELL), floori((center.y + ey) / CELL) + 1):
			var k := Vector2i(gx, gy)
			if not _cells.has(k):
				_cells[k] = PackedInt32Array()
			_cells[k].append(id)
	return id

func _near(lo: Vector2, hi: Vector2) -> Dictionary:
	var out := {}
	for gx in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
		for gy in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
			var pool = _cells.get(Vector2i(gx, gy))
			if pool != null:
				for id in pool:
					out[id] = true
	if not off.is_empty():
		for id in out.keys():
			if off.has(id):
				out.erase(id)
	return out

func overlaps(center: Vector2, axis: Vector2, half: Vector2) -> bool:
	return first_hit(center, axis, half) >= 0

## Separating-axis test against everything stored: the box hit, or -1.
func first_hit(center: Vector2, axis: Vector2, half: Vector2) -> int:
	var r := half.length()
	var side := Vector2(-axis.y, axis.x)
	for id in _near(center - Vector2(r, r), center + Vector2(r, r)):
		var d := c[id] - center
		var bx := ax[id]
		var by := Vector2(-bx.y, bx.x)
		var bh := h[id]
		if absf(d.dot(axis)) >= half.x + absf(bx.dot(axis)) * bh.x + absf(by.dot(axis)) * bh.y:
			continue
		if absf(d.dot(side)) >= half.y + absf(bx.dot(side)) * bh.x + absf(by.dot(side)) * bh.y:
			continue
		if absf(d.dot(bx)) >= bh.x + absf(bx.dot(axis)) * half.x + absf(bx.dot(side)) * half.y:
			continue
		if absf(d.dot(by)) >= bh.y + absf(by.dot(axis)) * half.x + absf(by.dot(side)) * half.y:
			continue
		return id
	return -1

## Every box that touches this one.
func all_hits(center: Vector2, axis: Vector2, half: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	var r := half.length()
	var one := CollisionGrid.new()
	one.add(center, axis, half)
	for id in _near(center - Vector2(r, r), center + Vector2(r, r)):
		if one.overlaps(c[id], ax[id], h[id]):
			out.append(id)
	return out

## Pushes a circle out of the boxes. Returns [new position, contact normal or ZERO].
func push_out(p: Vector2, r: float) -> Array:
	var normal := Vector2.ZERO
	for pass_i in 3:
		var moved := false
		for id in _near(p - Vector2(r, r), p + Vector2(r, r)):
			var bx := ax[id]
			var by := Vector2(-bx.y, bx.x)
			var d := p - c[id]
			var l := Vector2(d.dot(bx), d.dot(by))
			var bh := h[id]
			var q := l.clamp(-bh, bh)
			var diff := l - q
			var dist := diff.length()
			if dist >= r:
				continue
			var n: Vector2
			var depth: float
			if dist > 0.0001:
				n = diff / dist
				depth = r - dist
			else:
				var gx := bh.x - absf(l.x)
				var gy := bh.y - absf(l.y)
				if gx < gy:
					n = Vector2(signf(l.x) if l.x != 0.0 else 1.0, 0)
					depth = gx + r
				else:
					n = Vector2(0, signf(l.y) if l.y != 0.0 else 1.0)
					depth = gy + r
			var wn := bx * n.x + by * n.y
			p += wn * (depth + 0.001)
			normal += wn
			moved = true
		if not moved:
			break
	return [p, normal.normalized()]

## Fraction of a->b that is free of boxes taller than min_height.
func ray(a: Vector2, b: Vector2, min_height := 2.5) -> float:
	var best := 1.0
	for id in _near(a.min(b), a.max(b)):
		if height[id] < min_height:
			continue
		var bx := ax[id]
		var by := Vector2(-bx.y, bx.x)
		var o := Vector2((a - c[id]).dot(bx), (a - c[id]).dot(by))
		var d := Vector2((b - a).dot(bx), (b - a).dot(by))
		var t0 := 0.0
		var t1 := best
		var hit := true
		for k in 2:
			if absf(d[k]) < 0.0001:
				if absf(o[k]) > h[id][k]:
					hit = false
					break
				continue
			var u := (-h[id][k] - o[k]) / d[k]
			var w := (h[id][k] - o[k]) / d[k]
			t0 = maxf(t0, minf(u, w))
			t1 = minf(t1, maxf(u, w))
		if hit and t0 < t1:
			best = t0
	return best
