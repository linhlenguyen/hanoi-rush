class_name MeshKit extends RefCounted
## Small builder that merges primitives into one flat-shaded, vertex-coloured mesh.
## tag.x: 0 own colour, 1 instance paint, 2 clothing palette, 3 instance colour + glow, 4 instance paint times own colour
## tag.y: how much the surface glows at night

const PLAIN := Vector2.ZERO
const PAINT := Vector2(1, 0)
const CLOTH := Vector2(2, 0)
const INST := Vector2(3, 0)
const TINT := Vector2(4, 0)         ## a shade of the instance paint

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var xf := Transform3D.IDENTITY

func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color, tag := PLAIN) -> void:
	a = xf * a
	b = xf * b
	c = xf * c
	var n := (b - a).cross(c - a).normalized()
	if n.dot(xf.basis * out) > 0.0: # Godot wants clockwise fronts
		var t := b
		b = c
		c = t
	else:
		n = -n
	for p in [a, b, c]:
		_v.append(p)
		_n.append(n)
		_c.append(col)
		_uv.append(tag)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, tag := PLAIN) -> void:
	tri(a, b, c, out, col, tag)
	tri(a, c, d, out, col, tag)

func box(center: Vector3, size: Vector3, col: Color, tag := PLAIN, rot := Basis.IDENTITY) -> MeshKit:
	var s := size * 0.5
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = s[(axis + 1) % 3]
			var w := Vector3.ZERO
			w[(axis + 2) % 3] = s[(axis + 2) % 3]
			var o := n * s
			quad(center + rot * (o - u - w), center + rot * (o + u - w), center + rot * (o + u + w), center + rot * (o - u + w), rot * n, col, tag)
	return self

## A five-pointed star that stands upright and faces along Z, `r` from its middle to a tip.
func star(center: Vector3, r: float, deep: float, col: Color, tag := PLAIN, rot := Basis.IDENTITY) -> MeshKit:
	var rim: Array[Vector3] = []
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		rim.append(Vector3(cos(a), sin(a), 0.0) * (r if i % 2 == 0 else r * 0.382))
	var z := Vector3(0, 0, deep * 0.5)
	for i in 10:
		var p := rim[i]
		var q := rim[(i + 1) % 10]
		tri(center + rot * z, center + rot * (p + z), center + rot * (q + z), rot * Vector3.BACK, col, tag)
		tri(center - rot * z, center + rot * (p - z), center + rot * (q - z), rot * Vector3.FORWARD, col, tag)
		quad(center + rot * (p - z), center + rot * (q - z), center + rot * (q + z), center + rot * (p + z), rot * (p + q), col, tag)
	return self

## Cylinder / cone along local Y.
func cyl(center: Vector3, r: float, height: float, col: Color, sides := 8, top := -1.0, tag := PLAIN, rot := Basis.IDENTITY) -> MeshKit:
	if top < 0.0:
		top = r
	var up := Vector3.UP * height * 0.5
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var out := rot * (d0 + d1 + Vector3.UP * 0.01)
		quad(center + rot * (d0 * r - up), center + rot * (d1 * r - up), center + rot * (d1 * top + up), center + rot * (d0 * top + up), out, col, tag)
		tri(center + rot * up, center + rot * (d0 * top + up), center + rot * (d1 * top + up), rot * Vector3.UP, col, tag)
		tri(center - rot * up, center + rot * (d0 * r - up), center + rot * (d1 * r - up), rot * Vector3.DOWN, col, tag)
	return self

func blob(center: Vector3, r: Vector3, col: Color, sides := 6, rings := 4, tag := PLAIN) -> MeshKit:
	for j in rings:
		var p0 := PI * j / rings
		var p1 := PI * (j + 1) / rings
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var q := [
				Vector3(sin(p0) * cos(a0), cos(p0), sin(p0) * sin(a0)), Vector3(sin(p0) * cos(a1), cos(p0), sin(p0) * sin(a1)),
				Vector3(sin(p1) * cos(a1), cos(p1), sin(p1) * sin(a1)), Vector3(sin(p1) * cos(a0), cos(p1), sin(p1) * sin(a0))]
			var out: Vector3 = q[0] + q[1] + q[2] + q[3]
			if j > 0:
				tri(center + q[0] * r, center + q[1] * r, center + q[2] * r, out, col, tag)
			if j < rings - 1:
				tri(center + q[0] * r, center + q[2] * r, center + q[3] * r, out, col, tag)
	return self

## Gable roof; ridge runs along Z. Origin at the base centre.
func gable(center: Vector3, size: Vector3, col: Color, tag := PLAIN) -> MeshKit:
	var x := size.x * 0.5
	var z := size.z * 0.5
	var y := size.y
	quad(center + Vector3(-x, 0, -z), center + Vector3(-x, 0, z), center + Vector3(0, y, z), center + Vector3(0, y, -z), Vector3(-1, 1, 0), col, tag)
	quad(center + Vector3(x, 0, -z), center + Vector3(x, 0, z), center + Vector3(0, y, z), center + Vector3(0, y, -z), Vector3(1, 1, 0), col, tag)
	tri(center + Vector3(-x, 0, z), center + Vector3(x, 0, z), center + Vector3(0, y, z), Vector3.BACK, col, tag)
	tri(center + Vector3(-x, 0, -z), center + Vector3(x, 0, -z), center + Vector3(0, y, -z), Vector3.FORWARD, col, tag)
	return self

func build() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	var m := ArrayMesh.new()
	if _v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
