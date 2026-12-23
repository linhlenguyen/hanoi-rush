class_name PlayerBike extends Node3D
## Arcade scooter handling on the flat collision world.

signal crashed(force: float)
signal bumped(who: Traffic.Agent, force: float)   ## rode into someone

const RADIUS := 0.5
var solid: CollisionGrid
var traffic: Traffic
var graph: RoadGraph
var train: Train

var pos := Vector2.ZERO
var heading := 0.0               ## radians, 0 = north, clockwise
var vel := Vector2.ZERO
var down := 0.0                  ## seconds left on the tarmac after a crash
var grace := 0.0
var in_throttle := 0.0
var in_steer := 0.0
var in_brake := 0.0
var in_slide := false
var frozen := false
var loc := {}
var odometer := 0.0

var _wedge := 0.0
var _lean := 0.0
var _steer := 0.0
var _tilt := Node3D.new()
var _front := MeshInstance3D.new()
var _rear := MeshInstance3D.new()
var _cargo := MeshInstance3D.new()
var _body := MeshInstance3D.new()
var _rider := MeshInstance3D.new()
var _lamp := SpotLight3D.new()
var _spin := 0.0
var _y := 0.0
var water := 0.0                   ## metres of flood under the wheels
var _spray := CPUParticles3D.new()
var _drowned := 0.0
var _smoke := CPUParticles3D.new()
var _age := 0.0
var _cough := 0.0                   ## seconds the engine still cuts out
var _smoking := false

func _ready() -> void:
	add_child(_tilt)
	for m in [_body, _rider, _cargo, _front, _rear]:
		m.material_override = Models.prop_material()
		_tilt.add_child(m)
	_front.mesh = Models.get_mesh("wheel")
	_rear.mesh = Models.get_mesh("wheel")
	_front.position = Vector3(0, 0.3, -0.62)
	_rear.position = Vector3(0, 0.3, 0.58)
	_rider.mesh = Models.hero_rider()
	_lamp.position = Vector3(0, 1.0, -0.7)
	_lamp.rotation.x = -0.16
	_lamp.spot_range = 26.0
	_lamp.spot_angle = 34.0
	_lamp.light_color = Color("ffe9b8")
	_lamp.light_energy = 0.0
	_tilt.add_child(_lamp)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.09, 0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("b3a184")
	drop.material = m
	_spray.mesh = drop
	_spray.emitting = false
	_spray.local_coords = false
	_spray.amount = 46
	_spray.lifetime = 0.45
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(0.25, 0.05, 0.7)
	_spray.direction = Vector3(0, 1, 0.4)
	_spray.spread = 60.0
	_spray.gravity = Vector3(0, -11, 0)
	add_child(_spray)
	var puff := BoxMesh.new()
	puff.size = Vector3(0.22, 0.22, 0.22)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.vertex_color_use_as_albedo = true
	puff.material = pm
	_smoke.mesh = puff
	_smoke.emitting = false
	_smoke.local_coords = false
	_smoke.amount = 34
	_smoke.lifetime = 1.5
	_smoke.position = Vector3(0.15, 0.55, 0.75)
	_smoke.direction = Vector3(0, 1, 0.5)
	_smoke.spread = 22.0
	_smoke.gravity = Vector3(0.25, 0.9, 0)
	_smoke.initial_velocity_min = 0.5
	_smoke.initial_velocity_max = 1.3
	_smoke.angular_velocity_max = 90.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.45))
	grow.add_point(Vector2(1, 1.0))
	_smoke.scale_amount_curve = grow
	_smoke.scale_amount_min = 1.2
	_smoke.scale_amount_max = 2.4
	add_child(_smoke)
	refresh_look()

func refresh_look() -> void:
	var paints := ["c8322d", "2c5b9b", "24262c", "e9e6df", "d98a1f", "7b2fbf"]
	_body.mesh = Models.hero_body(Color(paints[GS.up.engine]))
	_cargo.mesh = Models.cargo(GS.up.box, float(GS.used()) / GS.capacity())

func forward() -> Vector2:
	return Vector2(sin(heading), -cos(heading))

func place(p: Vector2, d: Vector2) -> void:
	pos = p
	heading = atan2(d.x, -d.y)
	vel = Vector2.ZERO
	down = 0.0
	grace = 1.5
	loc = graph.locate(pos)
	_sync(0.016)

func read_input() -> void:
	in_throttle = Input.get_action_strength("throttle")
	in_brake = Input.get_action_strength("brake")
	in_steer = Input.get_axis("left", "right")
	in_slide = Input.is_action_pressed("slide")
	if Input.is_action_just_pressed("horn"):
		honk()

func honk() -> void:
	Sfx.play("horn", -2.0)
	traffic.horn(pos, forward())

func step(dt: float) -> void:
	grace = maxf(0.0, grace - dt)
	if frozen or down > 0.0:
		in_throttle = 0.0
		in_steer = 0.0
		in_brake = 1.0 if frozen else 0.0
	if down > 0.0:
		down -= dt
		vel = vel.move_toward(Vector2.ZERO, 14.0 * dt)
		if down <= 0.0:
			grace = 1.6
	var wet := GS.weather.wet(GS.minute)
	water = Weather.depth(Weather.bowl(pos), GS.weather.water(GS.minute))
	wet = maxf(wet, minf(1.0, water * 8.0))
	var tires: int = GS.up.tires
	var top := GS.top_speed()
	if GS.fuel <= 0.0:
		top = 3.2 # pushing it home
	var on_road: bool = loc.is_empty() or loc.dist < graph.edges[loc.edge].half + 0.3
	if not on_road:
		top *= 0.7
	top *= Weather.wade(water)
	var f := forward()
	var v := vel.dot(f)
	var pull: float = (5.2 + 0.9 * GS.up.engine) * (1.0 - 0.6 * GS.load_drag())
	if in_throttle > 0.0 and v < top and _cough <= 0.0:
		vel += f * pull * in_throttle * dt * (1.0 if v < top * 0.6 else lerpf(1.0, 0.25, (v / top - 0.6) / 0.4))
	if v > top:
		vel -= f * minf(v - top, 6.0 * dt)
	if in_brake > 0.0:
		if v > 0.3:
			vel -= f * minf(v, (10.0 + 1.6 * tires) * (1.0 - 0.3 * wet) * in_brake * dt)
		elif not frozen and v > -2.6:
			vel -= f * 4.0 * dt
	if in_throttle == 0.0 and in_brake == 0.0:
		vel = vel.move_toward(Vector2.ZERO, 1.7 * dt)
	v = vel.dot(f)
	var bad := _ailing(dt, v)
	var agility := lerpf(2.7, 1.25, clampf(v / 20.0, 0.0, 1.0)) * (1.0 - 0.35 * GS.load_drag())
	if in_slide:
		agility *= 1.45
	_steer = move_toward(_steer, in_steer + bad, dt * 6.0)
	heading = wrapf(heading + _steer * agility * clampf(v / 3.0, -1.0, 1.0) * dt, -PI, PI)
	f = forward()
	var side := Vector2(-f.y, f.x)
	var slip := vel.dot(side)
	var grip := (8.5 + 1.4 * tires) * (1.0 - 0.4 * GS.wreck()) * (1.0 - 0.45 * wet) * (0.22 if in_slide else 1.0)
	vel -= side * slip * (1.0 - exp(-grip * dt))
	if in_slide and v > 0.0:
		vel -= f * minf(v, 3.0 * dt)

	var before := pos
	# sub-steps stop fast bikes from tunnelling through thin poles
	var n := maxi(1, ceili(vel.length() * dt / 0.35))
	for i in n:
		pos += vel * dt / n
		var r := solid.push_out(pos, RADIUS)
		pos = r[0]
		if r[1] != Vector2.ZERO:
			_impact(r[1], -vel.dot(r[1]), 1.0)
		r = train.block(pos, RADIUS)
		pos = r[0]
		if r[1] != Vector2.ZERO:
			_impact(r[1], -vel.dot(r[1]), 0.6)
	var c := traffic.contact(pos, RADIUS - 0.18)
	if not c.is_empty():
		var a: Traffic.Agent = c[0]
		var rel := vel - a.dir * a.speed
		var closing := -rel.dot(c[1])
		pos += c[1] * minf(c[2], 0.25)
		traffic.nudge(a, -c[1] * minf(c[2], 0.08))
		if closing > 0.0:
			if hard_hit(rel, -c[1]):
				if vel.dot(-c[1]) > 3.0: # you rode into them, not they into you
					bumped.emit(a, closing)
				_impact(c[1], closing, 0.75 if Traffic.LIGHT[a.kind] else 1.0)
				a.speed *= 0.3
			else: # rub along and ride on: no damage, no fall, no hard feelings
				vel += c[1] * closing * 1.02
				a.speed *= 0.8
		if in_throttle + in_brake > 0.0 and vel.length() < 1.5:
			_wedge += dt
			if _wedge > 0.6:
				_wedge = 0.0
				traffic.make_way(pos)
	else:
		_wedge = maxf(0.0, _wedge - dt * 0.5)
	if train.hits(pos) and down <= 0.0 and grace <= 0.0:
		_crash(16.0)
		var away := graph.locate(pos)
		var e := graph.edges[away.edge]
		var n0 := e.a if away.s < e.length * 0.5 else e.b
		GS.fine(80, "hit by the train")
		var best: RoadGraph.Edge = null
		for ei in graph.node_edges[n0]:
			if not graph.edges[ei].rail and (best == null or graph.edges[ei].length > best.length):
				best = graph.edges[ei]
		if best:
			var s := 20.0 if best.a == n0 else best.length - 20.0
			pos = best.at(clampf(s, 2.0, best.length - 2.0), 0.0)
			vel = Vector2.ZERO
	_wade(dt, v)
	loc = graph.locate(pos)
	if loc.dist > 34.0: # keep riders inside the mapped city
		pos = before
		vel = -vel * 0.3
		loc = graph.locate(pos)
	var moved := pos.distance_to(before)
	odometer += moved
	GS.burn(moved)
	GS.day_log.metres += moved
	_lean = lerpf(_lean, clampf(_steer * v * 0.055, -0.62, 0.62), 1.0 - exp(-9.0 * dt))
	_spin += v * dt / 0.3
	_sync(dt)

const HARD_HIT := 7.0              ## m/s (25 km/h): riding into someone more gently than this is just a nudge
const SQUARE_ON := 0.75            ## and so is a glancing blow: 1 is dead centre, 0 a brush along the side

## Whether running into someone counts. `rel` is the speed between the two, `toward` points at them.
static func hard_hit(rel: Vector2, toward: Vector2) -> bool:
	return rel.dot(toward) >= HARD_HIT and rel.normalized().dot(toward) >= SQUARE_ON

const DEEP := 0.22                 ## deeper than this, riding fast floods the engine
const DEEP_SPEED := 3.6            ## m/s that is still safe in deep water

func _wade(dt: float, v: float) -> void:
	_spray.emitting = water > 0.03 and absf(v) > 2.0
	_spray.position.y = water
	_spray.initial_velocity_min = 1.0 + absf(v) * 0.15
	_spray.initial_velocity_max = 2.0 + absf(v) * 0.35
	_drowned = maxf(0.0, _drowned - dt)
	if water > DEEP and v > DEEP_SPEED:
		GS.condition = maxf(0.0, GS.condition - 0.014 * dt)
		if _drowned <= 0.0:
			GS.toast.emit("Water in the engine! Slow down or turn back", GS.BAD)
		_drowned = 9.0

## What a battered bike does to you: it smokes, pulls to one side, weaves and
## now and then misses a beat. Returns the steering it adds by itself.
func _ailing(dt: float, v: float) -> float:
	var w := GS.wreck()
	_age += dt
	_smoke.emitting = w > 0.0
	if w > 0.0 and not _smoking:
		GS.toast.emit("The bike is smoking: get it patched at a Sửa xe stand, or fixed at a garage", GS.BAD)
	_smoking = w > 0.0
	if w <= 0.0:
		_cough = 0.0
		return 0.0
	var soot := Color("c9c9c6").lerp(Color("26242a"), w)
	soot.a = lerpf(0.35, 0.75, w)
	_smoke.color = soot
	_smoke.speed_scale = lerpf(0.7, 1.4, w)
	_cough = maxf(0.0, _cough - dt)
	if _cough <= 0.0 and v > 1.0 and randf() < dt * 0.9 * maxf(0.0, w - 0.25):
		_cough = randf_range(0.15, 0.2 + 0.4 * w)
		Sfx.play("cough", -4.0, randf_range(0.8, 1.2))
	var pull := 0.16 + 0.34 * sin(_age * 2.1) + 0.22 * sin(_age * 5.3 + 1.0)
	return pull * w * clampf(v / 6.0, 0.0, 1.0)

## Hit by someone who caught up with you.
func struck(away: Vector2) -> void:
	vel += away * 3.2
	GS.toast.emit("They hit you back!", GS.BAD)
	_crash(5.0)

func _impact(n: Vector2, closing: float, weight: float) -> void:
	if closing <= 0.0:
		return
	vel += n * closing * 1.12
	vel *= 0.82 if closing > 2.0 else 0.985
	var force := closing * weight
	if grace > 0.0 or down > 0.0:
		return
	if force > GS.balance():
		_crash(force)
	elif force > 2.4:
		grace = 0.35
		GS.hurt(force * 0.5)
		Sfx.play("bump", -2.0)
		crashed.emit(force * 0.4)

func _crash(force: float) -> void:
	down = 1.7 - 0.35 * GS.up.reflex
	vel *= 0.45
	GS.fall(force)
	Sfx.play("crash")
	crashed.emit(force)

func _sync(dt: float) -> void:
	var target := 0.0
	if not loc.is_empty() and loc.dist > graph.edges[loc.edge].half + 0.2:
		target = 0.06
	_y = lerpf(_y, target, minf(1.0, dt * 14.0))
	position = Vector3(pos.x, 0.03 + _y, pos.y)
	rotation.y = -heading
	var fall := 0.0
	if down > 0.0:
		fall = clampf(minf(down * 4.0, 1.0), 0.0, 1.0) * 1.35
	_tilt.rotation.z = -_lean - fall
	var w := GS.wreck() * clampf(0.25 + vel.length() / 8.0, 0.0, 1.0) # a loose, rattling frame
	_tilt.position = Vector3(sin(_age * 47.0) * 0.022, absf(sin(_age * 39.0)) * 0.05, 0) * w
	_tilt.rotation.z += sin(_age * 31.0) * 0.05 * w
	_front.rotation = Vector3(-_spin, 0, 0)
	_rear.rotation = Vector3(-_spin, 0, 0)
	_rider.rotation.z = -_lean * 0.25
	_front.rotation.y = -_steer * 0.3 + sin(_age * 34.0) * 0.16 * w

func set_night(n: float) -> void:
	_lamp.light_energy = 5.0 * n
	_lamp.visible = n > 0.05
