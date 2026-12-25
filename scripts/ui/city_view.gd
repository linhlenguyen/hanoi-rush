class_name CityView extends MapView
## The map editor's look at the real city. It answers the same questions as the
## flat map (where is this spot on screen, what spot is under the pointer), but
## for an isometric camera that can be moved, turned and zoomed.

const PITCH := 0.72
var yaw := PI / 4
var frame := Vector2(640, 360)       ## the whole screen; the panel hides part of it

func layout(r: Rect2) -> void:
	super(r)
	origin = r.get_center()

func toward() -> Vector3:
	return Vector3(sin(yaw) * cos(PITCH), sin(PITCH), cos(yaw) * cos(PITCH))

func right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))

func up() -> Vector3:
	return toward().cross(right())

func _centre() -> Vector3:
	return Vector3(focus.x, Terrain.h(focus), focus.y)

func to_map(p: Vector2) -> Vector2:
	return lift(p, 0.0)

## Where a spot y metres above the ground shows.
func lift(p: Vector2, y: float) -> Vector2:
	var d := Vector3(p.x, Terrain.h(p) + y, p.y) - _centre()
	return origin + Vector2(d.dot(right()), -d.dot(up())) * scale

func to_world(p: Vector2) -> Vector2:
	var q := (p - origin) / scale
	var at := _centre() + right() * q.x - up() * q.y
	var to := toward()
	var out := Vector2(at.x, at.z)
	for i in 4: # the ground is not flat along the dyke
		var t := (at.y - Terrain.h(out)) / to.y
		out = Vector2(at.x - to.x * t, at.z - to.z * t)
	return out

func along(d: Vector2) -> Vector2:
	return Vector2(cos(yaw), -sin(yaw)) * d.x + Vector2(sin(yaw), cos(yaw)) * d.y * 1.5

func aim(cam: Camera3D) -> void:
	var tall := frame.y / scale
	var dist := maxf(160.0, tall * 1.6)
	cam.size = tall
	cam.far = dist * 2.0 + 400.0
	cam.basis = Basis.looking_at(-toward(), Vector3.UP)
	var shift := (frame * 0.5 - origin) / scale
	cam.position = _centre() + right() * shift.x - up() * shift.y + toward() * dist
