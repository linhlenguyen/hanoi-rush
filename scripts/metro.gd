class_name Metro extends Node3D
## A green metro train shuttling along the viaduct beside the Láng road.

const CARS := 4
const CAR := 13.0
const SPEED := 15.0
var line := PackedVector2Array()
var _len := 0.0
var _at := 80.0
var _way := 1.0
var _hold := 0.0
var _cars: Array[MeshInstance3D] = []
var city: CityBuilder

func setup(pts: PackedVector2Array) -> void:
	line = pts
	for i in pts.size() - 1:
		_len += pts[i].distance_to(pts[i + 1])
	var k := MeshKit.new()
	k.box(Vector3(0, 1.75, 0), Vector3(2.7, 2.7, CAR - 0.5), Color("e8ebe8"))
	k.box(Vector3(0, 0.75, 0), Vector3(2.76, 0.6, CAR - 0.4), Color("2f8f5a"))
	k.box(Vector3(0, 2.1, 0), Vector3(2.78, 0.9, CAR - 1.6), Color("2b3a42"), Vector2(0, 0.9))
	k.box(Vector3(0, 3.2, 0), Vector3(1.8, 0.3, CAR - 3.0), Color("9aa3a8"))
	var mesh := k.build()
	for i in CARS:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = Models.prop_material()
		add_child(m)
		_cars.append(m)

func point(d: float) -> Vector2:
	for i in line.size() - 1:
		var l := line[i].distance_to(line[i + 1])
		if d <= l:
			return line[i].lerp(line[i + 1], maxf(0.0, d) / l)
		d -= l
	return line[-1]

func step(dt: float) -> void:
	if _len < CARS * CAR + 10.0: # the Láng road has been taken off the map
		visible = false
		return
	if _hold > 0.0:
		_hold -= dt
		return
	_at += _way * SPEED * dt
	var room := CARS * CAR * 0.5 + 2.0
	if _at < room or _at > _len - room: # end of the line: wait, then head back
		_at = clampf(_at, room, _len - room)
		_way = -_way
		_hold = 8.0
	for i in CARS:
		var d := _at + (i - (CARS - 1) * 0.5) * CAR
		var a := point(d - 4.0)
		var b := point(d + 4.0)
		_cars[i].position = Vector3((a.x + b.x) * 0.5, Landmarks.METRO_Y, (a.y + b.y) * 0.5)
		_cars[i].rotation.y = atan2(b.x - a.x, b.y - a.y)
