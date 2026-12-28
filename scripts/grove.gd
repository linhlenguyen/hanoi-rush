class_name Grove
## What grows and stands in a village of the Red River delta: areca palms before
## the house, bamboo round the fields, fruit trees in the garden, a banyan by the
## communal house. Meshes for Models, in metres.

static func areca(k: MeshKit) -> void:
	k.cyl(Vector3(0, 3.1, 0), 0.12, 6.2, Color("a39a86"), 6, 0.09)
	for y in [1.2, 2.4, 3.6, 4.8]:
		k.cyl(Vector3(0, y, 0), 0.13, 0.08, Color("cfc7b2"), 6)
	k.cyl(Vector3(0, 6.6, 0), 0.13, 0.9, Color("7fae4c"), 6, 0.09)
	for i in 4: # nuts
		var a := TAU * i / 4.0
		k.blob(Vector3(cos(a) * 0.22, 6.05, sin(a) * 0.22), Vector3(0.16, 0.24, 0.16), Color("d89a3a"), 5, 3)
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * i / 8.0)
		var knee := Vector3(0, 7.0, 0) + turn * Vector3(0, 0.55, 0.95)
		Models._bar(k, Vector3(0, 6.95, 0), knee, 0.2, Color("4f8a34"))
		Models._bar(k, knee, knee + turn * Vector3(0, -0.75, 0.95), 0.26, [Color("5f9a3a"), Color("6ea544")][i % 2])

static func bamboo(k: MeshKit) -> void:
	for i in 11:
		var a := i * 2.4
		var r := 0.18 * sqrt(i)
		var foot := Vector3(cos(a) * r, 0, sin(a) * r)
		var out := Vector3(cos(a), 0, sin(a))
		var tall := 6.0 + fmod(i * 1.7, 2.6)
		var last := foot
		for j in 3:
			var t := (j + 1) / 3.0
			var next := foot + Vector3(0, tall * t, 0) + out * (1.9 * t * t)
			Models._bar(k, last, next, 0.1 - 0.02 * j, [Color("8fa84a"), Color("7a9a40"), Color("a8b45c")][i % 3])
			last = next
		for j in 2:
			var at := foot + Vector3(0, tall * (0.66 + 0.3 * j), 0) + out * (0.9 + 0.9 * j)
			k.blob(at, Vector3(0.95, 0.55, 0.95), [Color("5e8f38"), Color("6fa043"), Color("527f33")][(i + j) % 3], 5, 3)

static func jackfruit(k: MeshKit) -> void:
	k.cyl(Vector3(0, 1.4, 0), 0.24, 2.8, Color("6d5a44"), 6, 0.18)
	k.blob(Vector3(0, 4.2, 0), Vector3(1.9, 2.1, 1.9), Color("2f6132"), 7, 5)
	k.blob(Vector3(0.7, 3.4, 0.5), Vector3(1.3, 1.1, 1.3), Color("3a703a"), 6, 4)
	for q in [[0.3, 1.0, 0.1], [-0.28, 1.5, 0.12], [0.05, 1.9, 0.32], [0.1, 0.7, -0.3]]: # they hang from the trunk
		k.blob(Vector3(q[0], q[1], q[2]), Vector3(0.19, 0.32, 0.19), Color("b3b048"), 6, 4)

static func longan(k: MeshKit) -> void:
	k.cyl(Vector3(0, 0.9, 0), 0.26, 1.8, Color("5e4e3c"), 6, 0.2)
	for q in [[0.0, 3.2, 0.0, 2.3], [1.3, 2.6, 0.7, 1.5], [-1.2, 2.7, -0.8, 1.6], [0.4, 2.5, -1.5, 1.4], [-0.5, 2.5, 1.5, 1.4]]:
		k.blob(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.68, q[3]), [Color("416f33"), Color("4a7c39")][int(q[3] * 10) % 2], 7, 4)
	for i in 9: # bunches of fruit
		var a := i * 2.1
		k.blob(Vector3(cos(a) * 2.0, 2.5 + 0.35 * (i % 3), sin(a) * 2.0), Vector3(0.22, 0.26, 0.22), Color("c79a55"), 5, 3)

## Hoa gạo: bare tiers of branches and red flowers, a landmark over the fields.
static func kapok(k: MeshKit) -> void:
	k.cyl(Vector3(0, 5.0, 0), 0.42, 10.0, Color("8d8578"), 7, 0.16)
	for i in 4:
		Models._bar(k, Vector3(0, 1.0, 0), Vector3(cos(i * PI / 2) * 0.8, 0, sin(i * PI / 2) * 0.8), 0.3, Color("857c6f"))
	for tier in 4:
		var y := 4.6 + tier * 1.5
		var reach := 3.4 - tier * 0.6
		for i in 5:
			var a := TAU * i / 5.0 + tier * 0.6
			var tip := Vector3(cos(a) * reach, y + 0.8, sin(a) * reach)
			Models._bar(k, Vector3(0, y, 0), tip, 0.13, Color("8d8578"))
			for t in [0.55, 0.8, 1.02]:
				k.blob(Vector3(0, y, 0).lerp(tip, t) + Vector3(0, 0.18, 0), Vector3(0.34, 0.24, 0.34), Color("d8402c") if (i + int(t * 10)) % 4 else Color("e8703a"), 5, 3)

static func banyan(k: MeshKit) -> void:
	k.cyl(Vector3(0, 1.8, 0), 1.1, 3.6, Color("6f6252"), 9, 0.7)
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		Models._bar(k, d * 1.9, d * 0.6 + Vector3(0, 1.4, 0), 0.4, Color("665949")) # buttresses
		Models._bar(k, Vector3(0, 3.2, 0), d * 3.4 + Vector3(0, 5.0, 0), 0.35, Color("6f6252"))
		Models._bar(k, d * 2.7 + Vector3(0, 4.8, 0), d.rotated(Vector3.UP, 0.2) * 2.7, 0.09 + 0.05 * (i % 2), Color("85765f")) # roots let down from the boughs
		k.blob(d * 3.3 + Vector3(0, 6.0, 0), Vector3(2.3, 1.6, 2.3), [Color("3f6f35"), Color("4a7d3b"), Color("386531")][i % 3], 7, 4)
	k.blob(Vector3(0, 7.2, 0), Vector3(3.6, 2.0, 3.6), Color("4a7d3b"), 8, 5)

## Sấu, the tall evergreen of the old avenues: a buttressed trunk, white below against insects,
## and a crown high up that leans over the road, towards +Z.
static func sau(k: MeshKit) -> void:
	var bark := Color("74675a")
	k.cyl(Vector3(0, 3.8, 0), 0.42, 7.6, bark, 7, 0.27)
	k.cyl(Vector3(0, 0.75, 0), 0.47, 1.5, Color("e4e0d4"), 7, 0.43)
	for i in 5:
		var a := TAU * i / 5.0
		Models._bar(k, Vector3(cos(a) * 0.75, 0, sin(a) * 0.75), Vector3(cos(a) * 0.2, 1.3, sin(a) * 0.2), 0.24, Color("cfcabd"))
	for q: Vector3 in [Vector3(2.4, 9.6, 1.6), Vector3(-2.4, 9.4, 1.5), Vector3(0.2, 10.0, 3.2), Vector3(0, 10.2, -0.9)]:
		Models._bar(k, Vector3(0, 6.6, 0), q, 0.26, bark)
	k.blob(Vector3(0, 10.4, 1.2), Vector3(3.3, 2.1, 2.9), Color.WHITE, 8, 5, MeshKit.PAINT)
	k.blob(Vector3(2.5, 9.7, 1.7), Vector3(2.1, 1.5, 2.0), Color.WHITE, 7, 4, MeshKit.PAINT)
	k.blob(Vector3(-2.5, 9.5, 1.6), Vector3(2.1, 1.5, 2.0), Color.WHITE, 7, 4, MeshKit.PAINT)
	k.blob(Vector3(0.3, 9.8, 3.6), Vector3(2.2, 1.4, 1.7), Color.WHITE, 7, 4, MeshKit.PAINT)
	k.blob(Vector3(-0.3, 12.0, 0.9), Vector3(2.2, 1.5, 1.9), Color.WHITE, 7, 4, MeshKit.PAINT)

static func papaya(k: MeshKit) -> void:
	k.cyl(Vector3(0, 1.4, 0), 0.11, 2.8, Color("a5a184"), 6, 0.08)
	for i in 7:
		var turn := Basis(Vector3.UP, TAU * i / 7.0)
		var tip := Vector3(0, 2.8, 0) + turn * Vector3(0, 0.35, 0.9)
		Models._bar(k, Vector3(0, 2.8, 0), tip, 0.05, Color("9ab85a"))
		k.box(tip, Vector3(0.75, 0.05, 0.75), Color("6fa544") if i % 2 else Color("5c933b"), MeshKit.PLAIN, turn * Basis(Vector3.RIGHT, 0.4))
	for i in 5:
		k.blob(Vector3(cos(i * 1.26) * 0.2, 2.35 + 0.12 * (i % 2), sin(i * 1.26) * 0.2), Vector3(0.13, 0.2, 0.13), Color("e0962f") if i < 2 else Color("7fa53f"), 5, 3)

## The village well: a ring of laterite, a windlass and a bucket.
static func well(k: MeshKit) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		k.box(Vector3(cos(a) * 1.1, 0.4, sin(a) * 1.1), Vector3(0.3, 0.8, 0.6), Color("a5583a") if i % 2 else Color("93492f"), MeshKit.PLAIN, Basis(Vector3.UP, -a))
	k.cyl(Vector3(0, 0.3, 0), 1.0, 0.1, Color("2f4a4c"), 12)
	k.cyl(Vector3(0, 0.03, 0), 2.4, 0.06, Color("a87058"), 12)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.1 * s, 1.1, 0), Vector3(0.14, 2.2, 0.14), Color("6b4a30"))
	k.box(Vector3(0, 2.1, 0), Vector3(2.5, 0.14, 0.14), Color("6b4a30"))
	k.box(Vector3(0, 1.6, 0), Vector3(0.03, 1.0, 0.03), Color("d8cba0"))
	k.cyl(Vector3(0, 1.0, 0), 0.17, 0.32, Color("8a6a42"), 7, 0.21)

## A hipped roof, 1 x 1 x 1 with its ridge along X, to be scaled.
static func hip(k: MeshKit) -> void:
	var a := [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]
	var l := Vector3(-0.3, 1, 0)
	var r := Vector3(0.3, 1, 0)
	k.quad(a[3], a[2], r, l, Vector3(0, 1, 1), Color.WHITE, MeshKit.INST)
	k.quad(a[0], a[1], r, l, Vector3(0, 1, -1), Color.WHITE, MeshKit.INST)
	k.tri(a[1], a[2], r, Vector3(1, 1, 0), Color.WHITE, MeshKit.INST)
	k.tri(a[0], a[3], l, Vector3(-1, 1, 0), Color.WHITE, MeshKit.INST)

## A roof with corners that sweep up, `size` over the eaves, ridge along X.
static func swept(k: MeshKit, at: Vector3, size: Vector3, col: Color) -> void:
	var n := 10
	var edge := func(t: float, z: float) -> Vector3: # along the front or back eave
		return at + Vector3((t - 0.5) * size.x, 0.16 * size.y * pow(absf(t * 2.0 - 1.0), 4.0) * 2.4, z * size.z * 0.5)
	var top := func(t: float) -> Vector3:
		return at + Vector3((t - 0.5) * size.x * 0.62, size.y * (1.0 + 0.1 * pow(absf(t * 2.0 - 1.0), 3.0)), 0)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		for z: float in [-1.0, 1.0]:
			var e0: Vector3 = edge.call(t0, z)
			var e1: Vector3 = edge.call(t1, z)
			var p0: Vector3 = top.call(t0)
			var p1: Vector3 = top.call(t1)
			var sag := Vector3(0, -0.1 * size.y, 0)
			var m0 := (e0 + p0) * 0.5 + sag
			var m1 := (e1 + p1) * 0.5 + sag
			var shade := col.darkened(0.07 * (i % 2))
			k.quad(e0, e1, m1, m0, Vector3(0, 1, z), shade)
			k.quad(m0, m1, p1, p0, Vector3(0, 1, z), shade)
	for x: float in [0.0, 1.0]:
		var side := Vector3(x * 2.0 - 1.0, 0.6, 0)
		var low := at + Vector3((x - 0.5) * size.x, 0, 0)
		k.tri(edge.call(x, -1.0), low, top.call(x), side, col.darkened(0.12))
		k.tri(low, edge.call(x, 1.0), top.call(x), side, col.darkened(0.12))
	for i in n:
		Models._bar(k, top.call(float(i) / n), top.call(float(i + 1) / n), 0.3, col.darkened(0.3))
	for x: float in [0.0, 1.0]: # the ridge ends curl
		var p: Vector3 = top.call(x)
		Models._bar(k, p, p + Vector3((x - 0.5) * 1.0, 0.7, 0), 0.26, col.darkened(0.3))

## Đình làng: the communal house, 15 x 8 m, front towards +Z.
static func dinh(k: MeshKit) -> void:
	var wood := Color("6e3324")
	k.box(Vector3(0, 0.3, 0), Vector3(16.4, 0.6, 9.4), Color("a9a294"))
	k.box(Vector3(0, 0.15, 5.2), Vector3(5.0, 0.3, 1.2), Color("b8b2a4"))
	k.box(Vector3(0, 2.0, -0.8), Vector3(13.6, 2.9, 5.6), Color("8d3f2c"))
	for i in 5: # folding doors between red columns
		k.box(Vector3((i - 2) * 2.7, 1.8, 2.05), Vector3(2.0, 2.4, 0.12), wood)
		for j in 3:
			k.box(Vector3((i - 2) * 2.7 + (j - 1) * 0.62, 2.3, 2.13), Vector3(0.44, 1.0, 0.05), Color("d8a24a"), Vector2(0, 0.25))
	for i in 6:
		k.cyl(Vector3((i - 2.5) * 2.7, 2.1, 3.7), 0.2, 3.0, Color("b0392a"), 8)
		k.cyl(Vector3((i - 2.5) * 2.7, 0.68, 3.7), 0.32, 0.2, Color("c9c2b2"), 8)
	k.box(Vector3(0, 3.5, 3.7), Vector3(13.9, 0.32, 0.26), Color("b0392a"))
	k.box(Vector3(0, 3.15, 3.86), Vector3(3.0, 0.6, 0.1), Color("d8a24a"), Vector2(0, 0.3))
	swept(k, Vector3(0, 3.5, 0), Vector3(18.0, 4.2, 11.4), Color("99482f"))

## Cổng làng: the brick arch over the way in, 5 m clear, facing +Z.
static func gate(k: MeshKit) -> void:
	var brick := Color("b0714f")
	var lime := Color("dccb9c")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(3.15 * s, 2.3, 0), Vector3(1.1, 4.6, 1.5), lime)
		k.box(Vector3(3.15 * s, 0.35, 0), Vector3(1.3, 0.7, 1.7), brick)
		k.box(Vector3(3.15 * s, 5.5, 0), Vector3(0.7, 1.4, 0.7), lime)
		k.blob(Vector3(3.15 * s, 6.5, 0), Vector3(0.36, 0.5, 0.36), brick, 6, 4)
		k.box(Vector3(2.2 * s, 4.05, 0), Vector3(0.9, 0.5, 1.3), lime, MeshKit.PLAIN, Basis(Vector3.BACK, -0.7 * s)) # the shoulders of the arch
	k.box(Vector3(0, 4.75, 0), Vector3(5.4, 0.9, 1.3), lime)
	k.box(Vector3(0, 5.7, 0), Vector3(3.6, 1.2, 1.0), lime)
	k.box(Vector3(0, 5.7, 0.52), Vector3(1.0, 0.8, 0.06), Color("8d4a35"))
	k.box(Vector3(0, 5.7, -0.52), Vector3(1.0, 0.8, 0.06), Color("8d4a35"))
	swept(k, Vector3(0, 5.2, 0), Vector3(6.0, 0.7, 2.6), Color("8d4a35"))
	swept(k, Vector3(0, 6.3, 0), Vector3(4.8, 1.3, 2.4), Color("99482f"))

## A row of rice: one upright plane, a metre long before FarBank stretches it, on which
## shaders/rice.gdshader draws the stalks. Cut along its length only so that it can bend.
const RICE_TALL := 0.68
const ROW_PARTS := 12
static func rice_row() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in ROW_PARTS:
		for y in 2:
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var u := (x + q.x) / ROW_PARTS
				var v := (y + q.y) * 0.5
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(u - 0.5, v * RICE_TALL, 0))
	st.index()
	return st.commit()
