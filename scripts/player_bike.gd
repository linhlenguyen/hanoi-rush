class_name PlayerBike extends Node3D
## Arcade scooter handling on the flat collision world.

signal crashed(force: float)
signal nudged(who: Object, force: float, mine: bool)   ## a light knock; mine: the rider rode into them
signal honked
signal bumped(who: Traffic.Agent, force: float)   ## rode into someone

const RADIUS := 0.5
const HULL := 0.78                 ## a car is a row of circles this big,
const ROW := [1.05, 0.0, -1.05]    ## so many metres ahead of its middle
const NEAR_ROAD := 34.0           ## metres from a street that can always be ridden, see also CityData.open_land
const WALK_SPEED := 3.2            ## m/s pushing the bike with an empty tank
var solid: CollisionGrid
var city: CityBuilder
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
var _late := Vector3.ZERO         ## steer, throttle and brake as they get through to the bike, see SLUGGISH
var in_slide := false
var frozen := false
var loc := {}
var deck := -1                   ## the flyover being ridden, or -1 on the ground
var lift := 0.0                  ## metres above the ground on it
var height := 0.0                ## metres above the flat city
var slope := 0.0                 ## rise per metre ahead
var odometer := 0.0
var wide := 0.0                  ## half width of the load where it sticks out past the bike, else 0
var sway := 0.0                  ## how far a heavy bike has tipped in a bend: it goes over at 1

var four := false                ## in a car or a truck
var _wheels: Array[MeshInstance3D] = []  ## its wheels, the front two first
var _heavy := 0.0                ## GS.top_heavy now
var _swing := 0.0                ## how far a heavy load hangs out of the bend, and how fast it is going
var _swung := 0.0
var _wedge := 0.0
var tipping := -1.0             ## for the meter: how near the load is to taking the bike over, 1 when it goes. -1: nothing on it can
var _lean := 0.0
var _steer := 0.0
var _tilt := Node3D.new()
var _front := MeshInstance3D.new()
var _rear := MeshInstance3D.new()
var _cargo := MeshInstance3D.new()
var _body := MeshInstance3D.new()
var _rider := MeshInstance3D.new()
var _pillion := MeshInstance3D.new()  ## a passenger
var _lamp := SpotLight3D.new()
var blown := Vector2.ZERO           ## the gust hitting the bike
var near_side := 1.0                ## the side of the bike the camera can see, set by the isometric view
var pushing := false             ## out of fuel: off the bike and walking it along
var _walker := Node3D.new()
var _foot: MeshInstance3D            ## you, on foot
var _wearing := {"none": true}
var _legs: Array[MeshInstance3D] = []
var _stride := 0.0
var _spin := 0.0
var _y := 0.0
var water := 0.0                   ## metres of flood under the wheels
var _spray := CPUParticles3D.new()
var soaked := 0.0                  ## how much water the engine has taken in: 1 is more than it can stand
var _smoke := CPUParticles3D.new()
var _age := 0.0
var _cough := 0.0                   ## seconds the engine still cuts out
var _smoking := false

func _ready() -> void:
	add_child(_tilt)
	for m in [_body, _rider, _pillion, _cargo, _front, _rear]:
		m.material_override = Models.prop_material()
		_tilt.add_child(m)
	for i in 4:
		var w := MeshInstance3D.new()
		w.mesh = Models.get_mesh("car_wheel")
		w.material_override = Models.prop_material()
		_tilt.add_child(w)
		_wheels.append(w)
	_front.mesh = Models.get_mesh("wheel")
	_rear.mesh = Models.get_mesh("wheel")
	_front.position = Vector3(0, 0.3, -0.62)
	_rear.position = Vector3(0, 0.3, 0.58)
	for part in ["hero_walker", "hero_leg", "hero_leg"]:
		var m := MeshInstance3D.new()
		if part == "hero_walker":
			_foot = m
		else:
			m.mesh = Models.get_mesh(part)
		m.material_override = Models.prop_material()
		_walker.add_child(m)
		if part == "hero_leg":
			m.position = Vector3(0.1 if _legs.is_empty() else -0.1, 0.9, 0.12)
			_legs.append(m)
	_walker.position = Vector3(-0.62, 0, 0.1) # on the left, like everyone does
	_walker.visible = false
	_tilt.add_child(_walker)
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
	if _wearing != GS.worn:
		_wearing = GS.worn.duplicate()
		_rider.mesh = Models.hero_rider(_wearing)
		_foot.mesh = Models.hero_walker(_wearing)
	_body.mesh = Models.hero_body(GS.bike)
	var guest := GS.passenger()
	four = GS.on_four()
	for m in [_front, _rear, _pillion]:
		m.visible = not four
	for i in 4:
		_wheels[i].visible = four
		if four:
			_wheels[i].position = Models.car_wheel(GS.bike, i)
	traffic.player_half = Vector2(1.1, 0.5) if four else Vector2.ZERO
	_lamp.position.z = -2.0 if four else -0.7
	_smoke.position = Vector3(0, 1.0, -1.7) if four else Vector3(0.15, 0.55, 0.75)
	_pillion.mesh = null if guest.is_empty() else Models.get_mesh("pillion_%d" % guest.look)
	_cargo.position.z = 0.0 if guest.is_empty() else 0.24 # shoved back to make room
	_cargo.mesh = Models.cargo(Models.rack_size(GS.capacity()), float(GS.used()) / GS.capacity(), GS.cargo.filter(func(p): return p.kind == "bulky").map(func(p): return [p.get("name", ""), GS.HEAVY[p.name].half if GS.HEAVY.has(p.get("name", "")) else 0.32 + 0.1 * p.slots]), GS.cargo.filter(func(p): return p.kind in GS.JOBS).map(func(p): return "bowl" if p.name == "Fish bowl" else p.kind))
	wide = GS.girth() if GS.girth() > RADIUS and not four else 0.0
	if four:
		_cargo.position.z = 0.0
		_cargo.mesh = Models.car_load(GS.bike, float(GS.used()) / GS.capacity(), GS.cargo.filter(func(p): return p.kind == "bulky").map(func(p): return [p.get("name", ""), GS.HEAVY[p.name].half if GS.HEAVY.has(p.get("name", "")) else 0.32 + 0.1 * p.slots]))

func forward() -> Vector2:
	return Vector2(sin(heading), -cos(heading))

func place(p: Vector2, d: Vector2) -> void:
	pos = p
	heading = atan2(d.x, -d.y)
	vel = Vector2.ZERO
	down = 0.0
	sway = 0.0
	_steer = 0.0
	_swing = 0.0
	_swung = 0.0
	grace = 1.5
	deck = -1
	lift = 0.0
	_level()
	loc = _locate()
	_sync(0.016)

func _locate() -> Dictionary:
	if deck < 0:
		return graph.locate(pos)
	var e := graph.edges[deck]
	var lat := e.lat_of(pos)
	return {"edge": deck, "s": clampf((pos - e.pa).dot(e.dir), 0.0, e.length), "dist": absf(lat), "lat": lat}

## How high the road is here, and how steep ahead.
func _level() -> void:
	var f := forward() * 0.6
	var up := graph.height(pos + f, deck)
	var back := graph.height(pos - f, deck)
	height = graph.height(pos, deck)
	lift = graph.edges[deck].lift((pos - graph.edges[deck].pa).dot(graph.edges[deck].dir)) if deck >= 0 else 0.0
	slope = clampf((up - back) / 1.2, -0.4, 0.4)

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
	honked.emit()

## How much of what the bike holds on with a wet road takes away, 0 to 1: nearly all of it from poor tyres.
static func slick(wet: float, tires: float) -> float:
	return wet * clampf(1.0 - 0.24 * tires, 0.1, 1.0)

## The share of its top speed a bike keeps among rice so tall.
static func thick(crop: float) -> float:
	return clampf(remap(crop, 0.45, 1.55, 0.68, 0.48), 0.48, 0.68)

func step(dt: float) -> void:
	grace = maxf(0.0, grace - dt)
	if frozen or down > 0.0:
		in_throttle = 0.0
		in_steer = 0.0
		in_brake = 1.0 if frozen else 0.0
	var full := 0.0 if pushing or frozen else GS.sick("full")
	var asked := Vector3(in_steer, in_throttle, in_brake)
	for i in 3: # a full belly answers late, on the bars and on the brakes
		_late[i] = move_toward(_late[i], asked[i], dt / (SLUGGISH * full)) if full > 0.0 else asked[i]
	if down > 0.0:
		down -= dt
		vel = vel.move_toward(Vector2.ZERO, 14.0 * dt)
		if down <= 0.0:
			grace = 1.6
	var wet := GS.weather.wet(GS.minute) * (1.0 - GS.boon("dry"))
	water = Weather.depth(Weather.bowl(pos), GS.weather.water(GS.minute)) if deck < 0 else 0.0
	var on_road: bool = loc.is_empty() or loc.dist < graph.edges[loc.edge].half + 0.3
	var hill := deck < 0 and TamDao.up(pos)
	if hill: # all of the town is paved or trodden
		on_road = on_road or TamDao.in_town(pos) or TamDao.yards.any(func(y): return y[0].distance_to(pos) < y[1])
	var rice := city.rice_at(pos) if city and deck < 0 and not on_road else Vector2.ZERO
	var crop := rice.x
	water = maxf(water, CityBuilder.mire(rice.y)) # a field is under water, all but its banks
	wet = maxf(wet, minf(1.0, water * 8.0))
	var tires := GS.stat("grip")
	if hill: # steep, and always some moss on it
		wet = minf(1.0, wet * 1.25)
	wet = slick(wet, tires)
	var top := GS.top_speed()
	if GS.fuel <= 0.0:
		top = WALK_SPEED
	if not on_road:
		top *= 0.7 if crop <= 0.0 else thick(crop) # and the water slows it again
	top *= Weather.wade(water)
	if hill and slope > 0.02: # a strong engine shows on the way up, and so does a load
		top *= clampf(1.0 - slope * LUGS * (1.0 + 1.5 * GS.burden()) / GS.stat("pull"), 0.35, 1.0)
	if not pushing: # a typhoon holds you back, or carries you along
		top *= clampf(1.0 + 0.3 * GS.weather.gale(GS.minute) * blown.dot(forward()), 0.55, 1.12)
	var f := forward()
	var v := vel.dot(f)
	_heavy = 0.0 if four else GS.top_heavy()
	var burden := GS.burden()
	var pull: float = GS.stat("pull") * (1.0 - 0.6 * GS.load_drag()) * (1.0 - LABOURS * burden) * (1.0 if crop <= 0.0 else 0.7)
	if _late.y > 0.0 and v < top and _cough <= 0.0:
		vel += f * pull * _late.y * dt * (1.0 - 0.3 * wet) * (1.0 if v < top * 0.6 else lerpf(1.0, 0.25, (v / top - 0.6) / 0.4))
	if v > top:
		vel -= f * minf(v - top, 6.0 * dt)
	if _late.z > 0.0:
		if v > 0.3:
			vel -= f * minf(v, (10.0 + 1.6 * tires) * (1.0 - FADES * smoothstep(0.55, 1.0, hot)) * (1.0 - 0.52 * wet) * (1.0 - 0.2 * _heavy) * (1.0 - RUNS_ON * burden) * _late.z * dt)
		elif not frozen and v > -2.6:
			vel -= f * 4.0 * dt
	if _late.y == 0.0 and _late.z == 0.0:
		vel = vel.move_toward(Vector2.ZERO, 1.7 * dt)
	if v < -0.3 and _late.z == 0.0 or v < -2.7: # rolling backwards: feet down
		vel += f * minf(-v, FEET * dt)
	if absf(slope) > 0.01 and absf(v) > 0.5: # hills cost and give a little speed
		vel -= f * slope * (4.0 if not hill else 7.0 + 3.0 * burden) * dt
	_brakes(dt, v, hill)
	v = vel.dot(f)
	if GS.fuel > 0.0:
		pushing = false
	elif not pushing and v < WALK_SPEED + 0.8: # let it roll to a walk before getting off
		pushing = true
		GS.toast.emit("Battery flat" if GS.electric() else "Out of fuel", GS.BAD)
	var bad := _ailing(dt, v)
	var sleepy := GS.tired()
	if sleepy > 0.0: # nodding off, and drifting with it
		bad += sin(_age * 0.9) * maxf(0.0, sin(_age * 0.37)) * 0.55 * sleepy * clampf(v / 6.0, 0.0, 1.0)
	var dizzy := GS.sick("awake")
	if dizzy > 0.0 and not pushing: # the road goes round and round
		bad += (sin(_age * 1.6) + 0.6 * sin(_age * 0.7 + 2.0)) * DIZZY * dizzy * clampf(v / 6.0, 0.0, 1.0)
	var bend := lerpf(2.7, 1.25, clampf(v / 20.0, 0.0, 1.0)) * (1.0 - 0.35 * GS.load_drag()) # what the load feels, whoever rides
	var felt := GS.unwieldy()
	var agility := lerpf(2.7, 1.25, clampf(v / 20.0, 0.0, 1.0)) * (1.0 - 0.4 * felt * minf(1.0, GS.load_drag())) * lerpf(1.0, GS.handling(), 0.6)
	var stiff := 0.0 if pushing else GS.stiff()
	var laden := minf(1.0, GS.load_drag() * 2.0)
	agility *= 1.0 - stiff * (0.12 + 0.13 * laden)
	if four: # it turns about a point well to the side
		agility *= 0.62
	if in_slide:
		agility *= 1.45
		bend *= 1.45
	bad -= _load_swing(bend * v, dt)
	_steer = move_toward(_steer, _late.x + bad, dt * maxf(1.6, 6.0 * (1.0 - 0.6 * felt * _heavy) * (1.0 - stiff * (0.3 + 0.2 * laden)))) # slow to lean in, and to come up again
	heading = wrapf(heading + _steer * agility * clampf(v / (4.5 if four else 3.0), -1.0, 1.0) * dt, -PI, PI)
	_tip(absf(_steer) * bend * v, wet, dt)
	f = forward()
	var side := Vector2(-f.y, f.x)
	var slip := vel.dot(side)
	var grip := (8.5 + 1.4 * tires) * (1.0 - 0.4 * GS.shaky()) * (1.0 - 0.68 * wet) * (0.22 if in_slide else 1.0)
	vel -= side * slip * (1.0 - exp(-grip * dt))
	_blow(side, v, dt)
	if in_slide and v > 0.0:
		vel -= f * minf(v, 3.0 * dt)

	var before := pos
	# sub-steps stop fast bikes from tunnelling through thin poles
	var n := maxi(1, ceili(vel.length() * dt / 0.35))
	for i in n:
		pos += vel * dt / n
		if four == city.solid.off.has(city.bars[0] if not city.bars.is_empty() else -1): # the bars over the bike lanes
			for id in city.bars:
				if four:
					city.solid.off.erase(id)
				else:
					city.solid.off[id] = true
		graph.cars = four
		deck = graph.deck_at(pos, deck)
		var r := _clear(solid.push_out) if deck < 0 else _parapet()
		pos = r[0]
		if r[1] != Vector2.ZERO:
			_impact(r[1], -vel.dot(r[1]), 1.0)
		if deck >= 0:
			continue
		if TamDao.up(pos): # the rail, or the bank on the other side
			r = TamDao.keep(pos, HULL if four else RADIUS)
			pos = r[0]
			if r[1] != Vector2.ZERO:
				_impact(r[1], -vel.dot(r[1]), 0.8)
		if wide > 0.0:
			_clip_walls()
		r = _clear(train.block)
		pos = r[0]
		if r[1] != Vector2.ZERO:
			_impact(r[1], -vel.dot(r[1]), 0.6)
	_level()
	_rattle(dt)
	traffic.player_lift = lift
	var c := _touching()
	if not c.is_empty():
		var a: Traffic.Agent = c[0]
		var rel := vel - a.dir * a.speed
		var closing := -rel.dot(c[1])
		pos += c[1] * minf(c[2], 0.25)
		traffic.nudge(a, -c[1] * minf(c[2], 0.08))
		for i in 3: # out of one must not mean into the next
			var next := _touching()
			if next.is_empty():
				break
			pos += next[1] * minf(next[2], 0.25)
			_shove(next[1], -(vel - next[0].dir * next[0].speed).dot(next[1]))
		if closing > 0.0:
			if hard_hit(rel, -c[1]):
				if vel.dot(-c[1]) > 3.0: # you rode into them, not they into you
					bumped.emit(a, closing)
				_impact(c[1], closing, 0.75 if Traffic.LIGHT[a.kind] else 1.0)
				a.speed *= 0.3
			else: # felt and heard, but no damage and no fall
				nudged.emit(a, closing, vel.dot(-c[1]) > 0.8)
				_shove(c[1], closing * 1.02)
				a.speed *= 0.8
		if in_throttle + in_brake > 0.0 and vel.length() < 1.5:
			_wedge += dt
			if _wedge > 0.6:
				_wedge = 0.0
				traffic.make_way(pos)
	else:
		_wedge = maxf(0.0, _wedge - dt * 0.5)
		if wide > 0.0:
			_clip_traffic()
	if deck < 0 and (train.hits(pos) or four and (train.hits(pos + f * 1.5) or train.hits(pos - f * 1.5))) and down <= 0.0 and grace <= 0.0:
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
	loc = _locate()
	if deck < 0 and not _ground_at(pos, loc.dist): # the water, or the edge of the map: slide along it
		if _ground_at(before, graph.locate(before).dist):
			var to := before
			for q: Vector2 in [Vector2(pos.x, before.y), Vector2(before.x, pos.y)]:
				if _ground_at(q, graph.locate(q).dist):
					to = q
					break
			vel = Vector2(vel.x if to.x != before.x else 0.0, vel.y if to.y != before.y else 0.0)
			pos = to
			loc = graph.locate(pos)
	var moved := pos.distance_to(before)
	odometer += moved
	GS.burn(moved)
	GS.tire(moved)
	GS.day_log.metres += moved
	_lean = lerpf(_lean, clampf(_steer * v * 0.055, -0.62, 0.62) * smoothstep(1.0, 4.0, absf(v)), 1.0 - exp(-9.0 * dt))
	_spin += v * dt / 0.3
	_sync(dt)

## Pushes the bike out of whatever `by` holds, or each part of a car, which swings round with it: [position, normal].
func _clear(by: Callable) -> Array:
	if not four:
		return by.call(pos, RADIUS)
	var n := Vector2.ZERO
	for along: float in ROW:
		var at := pos + forward() * along
		var r: Array = by.call(at, HULL)
		if r[1] == Vector2.ZERO:
			continue
		var push: Vector2 = r[0] - at
		n = r[1]
		if along != 0.0:
			heading = wrapf(heading + clampf(push.dot(Vector2(-forward().y, forward().x)) / along * 0.9, -0.08, 0.08), -PI, PI)
		pos += push * (0.6 if along != 0.0 else 1.0)
	return [pos, n]

## The vehicle the bike or any part of the car is deepest into, see Traffic.contact.
func _touching() -> Array:
	if not four:
		return traffic.contact(pos, RADIUS - 0.18)
	var best := []
	for along: float in ROW:
		var c := traffic.contact(pos + forward() * along, HULL - 0.06)
		if not c.is_empty() and (best.is_empty() or c[2] > best[2]):
			best = c
	return best

## How near you have to stop to hand something over or pick someone up. A car is longer, and where an alley gets
## too tight for it you walk the last bit.
func reach(street: int, near: float) -> float:
	return near if not four else ON_FOOT if graph.edges[street].type == CityData.ALLEY else near + 1.6

const ON_FOOT := 24.0
const CARRIES := 0.16              ## seconds that every metre on foot adds

## The part of the bike or the car nearest to p.
func nearest(p: Vector2) -> Vector2:
	return pos + forward() * clampf((p - pos).dot(forward()), -1.2, 1.2) if four else pos

const RUTS := 1.7                  ## metres between the bumps of the old track
const LUGS := 15.0                 ## how much a climb slows a bike, over its pull
const FADES := 0.62                ## how much of the brakes is gone when they glow
const BOILS := 42.0                ## metres of hard braking on the way down until they do,
const COOLS := 24.0                ## and seconds until they are cold again
var hot := 0.0                     ## the brakes, 0 to 1
var _smelt := false

## Brakes get hot on a long way down, and then hold less and less: let go of them on the straights.
func _brakes(dt: float, v: float, hill: bool) -> void:
	if hill and slope < -0.025 and _late.z > 0.0 and v > 3.0:
		hot = minf(1.0, hot + _late.z * v * dt / BOILS * (1.0 + 0.6 * GS.burden()))
	else:
		hot = maxf(0.0, hot - dt / COOLS)
	if hot > 0.6 and not _smelt:
		_smelt = true
		GS.toast.emit("Your brakes are getting hot! Ease off on the straights", GS.BAD)
	elif hot < 0.25:
		_smelt = false

## Whether there is ground to ride on at p, so many metres from the nearest street.
static func _ground_at(p: Vector2, away: float) -> bool:
	if p.y < TamDao.FOOT:
		return TamDao.on and TamDao.open(p, 0.3)
	return not CityData.in_river(p) if away <= NEAR_ROAD else CityData.open_land(p)

const WIND := 15.0                 ## how hard a full gale shoves the bike sideways

## The wind shoves you off your line: most on the bridges, hardly at all between alley walls.
func _blow(side: Vector2, v: float, dt: float) -> void:
	blown = GS.weather.gust(GS.minute, _age) * ((0.0 if graph.edges[deck].under else 1.5) if deck >= 0 else [0.25, 0.8, 1.0][graph.edges[loc.edge].type] if not loc.is_empty() else 1.0)
	if blown.length() > 0.12 and not pushing:
		vel += side * blown.dot(side) * WIND * (0.3 if four else 1.0) * clampf(v / 9.0, 0.35 * GS.weather.gale(GS.minute), 1.2) * dt

## The kerbs of a flyover: [position kept on the deck, normal of the side touched].
func _parapet() -> Array:
	var e := graph.edges[deck]
	var lat := e.lat_of(pos)
	var most := e.half - maxf(HULL if four else RADIUS, wide)
	var s := (pos - e.pa).dot(e.dir)
	var side := int(lat > 0.0)
	if absf(lat) <= most or s < e.gaps[side] or e.length - s < e.gaps[2 + side]:
		return [pos, Vector2.ZERO]
	return [pos - e.right * (lat - signf(lat) * most), -e.right * signf(lat)]

const CORNER := 0.2                ## the two back corners of a wide load are circles this big

## Where the load sticks out: behind the rider, one corner on each side.
func corners() -> Array[Vector2]:
	var f := forward()
	var out := Vector2(-f.y, f.x) * (wide - CORNER)
	return [pos - f * 0.76 + out, pos - f * 0.76 - out]

## A wide load catches on walls, poles and stalls that the bike itself would miss. The
## snag pulls the bike round towards it.
func _clip_walls() -> void:
	for i in 2:
		var c := corners()[i]
		var r := solid.push_out(c, CORNER)
		if r[1] == Vector2.ZERO:
			continue
		pos += r[0] - c
		var n: Vector2 = r[1].normalized()
		var closing := -vel.dot(n)
		if closing <= 0.0:
			continue
		pos += (pos - forward() * 0.76 - c).normalized() * 0.05 # and slides off it, or you would hang there
		vel += n * closing
		vel *= 0.93
		if closing > 1.5 and grace <= 0.0:
			heading += (0.12 if i == 0 else -0.12) * minf(1.0, closing / 6.0)
			_impact(n, closing, 0.7)

## Other vehicles only feel it as a knock.
func _clip_traffic() -> void:
	for c in corners():
		var hit := traffic.contact(c, CORNER)
		if hit.is_empty():
			continue
		var a: Traffic.Agent = hit[0]
		var closing: float = -(vel - a.dir * a.speed).dot(hit[1])
		pos += hit[1] * minf(hit[2], 0.12)
		traffic.nudge(a, -hit[1] * minf(hit[2], 0.08))
		if closing > 0.0:
			nudged.emit(a, closing, vel.dot(-hit[1]) > 0.8)
			_shove(hit[1], closing * 0.6)

const SWING := [9.0, 1.6, 0.64]    ## what pulls the load back, what calms it, what a bend does to it
const SWING_STEERS := 0.14

## A heavy load swings behind you like a pendulum: it is late into a bend, wants to carry on when you
## straighten up, and weaves if you jerk the bars. Riding straight or smoothly it lies still.
func _load_swing(bend: float, dt: float) -> float:
	if _heavy <= 0.0 or down > 0.0 or pushing:
		_swing = 0.0
		_swung = 0.0
		return 0.0
	_swung += (_steer * bend * SWING[2] - _swing * SWING[0] - _swung * SWING[1]) * dt
	_swing += _swung * dt
	return clampf(_swung * SWING_STEERS, -0.5, 0.5) * _heavy

const LABOURS := 0.62              ## share of its acceleration a bike loses under more than it can take,
const RUNS_ON := 0.45              ## and of its brakes
const UNWIELDY := 0.32             ## how much sooner the bulkiest load tips a bike, whatever it weighs
const TIPS_AT := [25.0, 12.5]      ## sideways pull (m/s2) that tips a bike with a light load, and with the heaviest

const TIPS_FROM := 0.6             ## where on that meter the limit is: past it the bike starts to go over

## A heavy load leans on in a bend. Turn too sharply for too long and the bike goes over.
func _tip(pull: float, wet: float, dt: float) -> void:
	var heavy := _heavy
	var bulk := GS.bulk()
	var most: float = lerpf(TIPS_AT[0], TIPS_AT[1], heavy) * (1.0 + (GS.boon("stack") if bulk > 0.0 else 0.0)) * (1.0 - 0.25 * wet) * (1.0 - 0.25 * GS.overloaded()) * (1.0 - UNWIELDY * bulk)
	if four or maxf(heavy, bulk) <= 0.04:
		tipping = -1.0
	else:
		var near := TIPS_FROM * minf(1.0, pull / most) if down <= 0.0 and not pushing else 0.0
		tipping = maxf(lerpf(maxf(0.0, tipping), near, 1.0 - exp(-12.0 * dt)), TIPS_FROM + (1.0 - TIPS_FROM) * sway if sway > 0.0 else 0.0)
	if four or maxf(heavy, bulk) <= 0.0 or pull <= most or down > 0.0 or grace > 0.0 or pushing:
		sway = maxf(0.0, sway - (2.0 - 0.8 * heavy) * dt)
		return
	if sway <= 0.0:
		Sfx.play("bump", -8.0, 0.7)
	sway += (0.7 + 3.0 * (pull / most - 1.0)) * (1.0 + 0.5 * bulk * clampf(vel.length() / 10.0, 0.0, 1.0)) * dt # the faster, the less time to save it
	if sway >= 1.0:
		sway = 0.0
		_crash(4.5)

const HARD_HIT := 7.0              ## m/s (25 km/h): riding into someone more gently than this is just a nudge
const SQUARE_ON := 0.75            ## and so is a glancing blow: 1 is dead centre, 0 a brush along the side

## Whether running into someone counts. `rel` is the speed between the two, `toward` points at them.
static func hard_hit(rel: Vector2, toward: Vector2) -> bool:
	return rel.dot(toward) >= HARD_HIT and rel.normalized().dot(toward) >= SQUARE_ON

const SHALLOW := 0.1               ## metres of water an engine does not mind
const GULP := 5.5                  ## seconds at speed through the deepest flood until it is full
const DRY_OUT := 14.0              ## and seconds on dry ground until it is empty again
const RUSH := 6.0                  ## m/s at which the bow wave comes in fastest; slowly takes a third of that

func _wade(dt: float, v: float) -> void:
	_spray.emitting = water > 0.03 and absf(v) > 2.0
	_spray.position.y = water
	_spray.initial_velocity_min = 1.0 + absf(v) * 0.15
	_spray.initial_velocity_max = 2.0 + absf(v) * 0.35
	var deep := clampf((water - SHALLOW) / (Weather.DEPTH - SHALLOW), 0.0, 1.0)
	if deep <= 0.0 or pushing: # the engine is off
		soaked = maxf(0.0, soaked - dt / DRY_OUT)
		return
	var before := soaked
	soaked = minf(1.0, soaked + dt / GULP * lerpf(0.35, 1.0, deep) * lerpf(0.33, 1.0, clampf(absf(v) / RUSH, 0.0, 1.0)) * GS.sealed())
	if soaked >= 1.0:
		if before < 1.0:
			GS.toast.emit("Warning: water in the engine!", GS.BAD)
		GS.drown(deep, dt)
		if _cough <= 0.0 and v > 1.0 and randf() < dt * 0.5: # it splutters
			_cough = randf_range(0.15, 0.4)
			Sfx.play("cough", -4.0, randf_range(0.8, 1.2))

## What a battered bike does to you: it smokes, and once it is all but finished it pulls to
## one side, weaves and now and then misses a beat. Returns the steering it adds by itself.
func _ailing(dt: float, v: float) -> float:
	var w := GS.wreck()
	_age += dt
	_smoke.emitting = w > 0.0
	if w > 0.0 and not _smoking:
		GS.toast.emit("The %s is damaged: get it fixed at a garage" % ("bike" if not four else "car" if GS.bike == "taxi" else "truck"), GS.BAD)
	_smoking = w > 0.0
	if w <= 0.0:
		_cough = maxf(0.0, _cough - dt)
		return 0.0
	var soot := Color("c9c9c6").lerp(Color("26242a"), w)
	soot.a = lerpf(0.35, 0.75, w)
	_smoke.color = soot
	_smoke.speed_scale = lerpf(0.7, 1.4, w)
	w = GS.unruly()
	_cough = maxf(0.0, _cough - dt)
	if _cough <= 0.0 and v > 1.0 and randf() < dt * 0.9 * maxf(0.0, w - 0.25):
		_cough = randf_range(0.15, 0.2 + 0.4 * w)
		Sfx.play("cough", -4.0, randf_range(0.8, 1.2))
	w = GS.shaky()
	var pull := 0.16 + 0.34 * sin(_age * 2.1) + 0.22 * sin(_age * 5.3 + 1.0)
	return pull * w * clampf(v / 6.0, 0.0, 1.0)

const SLUGGISH := 0.75             ## seconds from nothing to full steer, throttle or brake after eating far too much
const DIZZY := 0.24                ## how far too much coffee pulls the bars about

const REBOUND := 2.5               ## m/s: the fastest anything can send you off
const FEET := 9.0                  ## m/s2 with which you stop a bike that rolls backwards

## Pushes the bike along n. Whatever hit you, and however fast it came, you never bounce off faster
## than REBOUND; if you were already going that way faster, you just keep going.
func _shove(n: Vector2, by: float) -> void:
	var was := vel.dot(n)
	vel += n * maxf(0.0, minf(was + by, maxf(was, REBOUND)) - was)

## Hit by someone who caught up with you.
## By lightning.
func scorched() -> void:
	_crash(3.0)

func struck(away: Vector2) -> void:
	if four: # they kick the door
		grace = 1.0
		GS.hurt(5.0)
		Sfx.play("bump")
		crashed.emit(2.0)
		return
	_shove(away, 3.2)
	_crash(5.0)

## By something that comes down on you.
func floored(away: Vector2, force: float) -> void:
	_shove(away, 2.4)
	_crash(force)

const CRUMPLE := 3.0               ## how much harder a car has to hit something before it stops you

const SLEEPERS := 0.55             ## metres between two bumps on the railway
var _hop := 0.0                    ## how far a bump has thrown the bike up,
var _hop_v := 0.0                  ## and how fast it is going up
var _rolled := 0.0

## Over the rails and the sleepers between them.
func _rattle(dt: float) -> void:
	var v := vel.length()
	if deck < 0 and v > 2.0 and down <= 0.0 and TamDao.up(pos) and not loc.is_empty() and graph.edges[loc.edge].name == TamDao.TRACK: # ruts and stones
		_rolled += v * dt
		if _rolled > RUTS:
			_rolled = fmod(_rolled, RUTS)
			_hop_v += minf(0.45 + 0.05 * v, 1.1) * randf_range(0.5, 1.2) * lerpf(0.7, 1.0, GS.stat("soft"))
			heading += randf_range(-0.016, 0.016)
	if deck < 0 and v > 1.0 and down <= 0.0 and Train.near_track(pos) < 1.3:
		_rolled += v * dt
		if _rolled > SLEEPERS:
			_rolled = fmod(_rolled, SLEEPERS)
			_hop_v += minf(0.75 + 0.06 * v, 1.4) * randf_range(0.75, 1.2) * lerpf(0.7, 1.0, GS.stat("soft"))
			heading += randf_range(-0.012, 0.012)
			Sfx.play("bump", -13.0, randf_range(1.1, 1.5))
	_hop_v += (-_hop * 420.0 - _hop_v * 11.0) * dt
	_hop = clampf(_hop + _hop_v * dt, -0.02, 0.13)

func _impact(n: Vector2, closing: float, weight: float) -> void:
	if closing <= 0.0:
		return
	_shove(n, closing * 1.12)
	vel *= 0.82 if closing > 2.0 else 0.985
	var force := closing * weight
	if grace > 0.0 or down > 0.0:
		return
	if force > GS.balance() * (1.0 - 0.25 * _heavy) + (CRUMPLE if four else 0.0):
		_crash(force)
	elif force > 2.4:
		grace = 0.35
		GS.hurt(force * 0.5)
		sway = minf(0.9, sway + 0.3 * _heavy)
		Sfx.play("bump", -2.0)
		crashed.emit(force * 0.4)

func _crash(force: float) -> void:
	down = (0.9 if four else 1.7) * (1.0 - GS.boon("up"))
	vel *= 0.45
	GS.fall(force * (0.6 if four else 1.0))
	Sfx.play("crash")
	crashed.emit(force)

func _sync(dt: float) -> void:
	var target := 0.0
	if not loc.is_empty() and loc.dist > graph.edges[loc.edge].half + 0.2:
		target = 0.06
	_y = lerpf(_y, target, minf(1.0, dt * 14.0))
	position = Vector3(pos.x, 0.03 + _y + height, pos.y)
	rotation.y = -heading
	rotation.x = lerpf(rotation.x, atan(slope), minf(1.0, dt * 14.0))
	var fall := 0.0
	if down > 0.0:
		fall = clampf(minf(down * 4.0, 1.0), 0.0, 1.0) * 1.35
	var going := smoothstep(1.0, 6.0, vel.length()) # upright at a standstill, whatever the wind and the state of the bike
	_tilt.rotation.z = -_lean - _swing * _heavy * 0.06 - going * blown.dot(Vector2(-forward().y, forward().x)) * 0.16 - (0.09 * near_side if pushing else 0.0) - fall - signf(_steer) * sway * (0.35 + 0.08 * sin(Time.get_ticks_msec() * 0.03))
	var w := GS.shaky() * going # the bars of a bike on its last legs; only rails bump it up and down
	if four: # leans out of the bend a little, and never over
		_tilt.rotation.z = _lean * 0.07
	_tilt.position = Vector3(0, _hop, 0)
	_tilt.rotation.x = _hop_v * (0.02 if four else 0.055) * going
	_front.rotation = Vector3(-_spin, 0, 0)
	_rear.rotation = Vector3(-_spin, 0, 0)
	_rider.rotation.z = -_lean * 0.25
	_rider.visible = not pushing and not four
	for i in 4:
		_wheels[i].rotation = Vector3(-_spin, -_steer * 0.42 if i < 2 else 0.0, 0)
	_walker.visible = pushing
	if pushing: # beside the bike, on the side in view: -1 mirrors them to the right
		_walker.scale.x = near_side
		_walker.position.x = (-1.25 if four else -0.68) * near_side
		var pace := clampf(vel.length() / WALK_SPEED, 0.0, 1.0)
		_stride += vel.dot(forward()) * dt * 2.7
		_legs[0].rotation.x = sin(_stride) * 0.6 * pace
		_legs[1].rotation.x = -_legs[0].rotation.x
		_walker.position.y = absf(cos(_stride)) * 0.05 * pace
	_front.rotation.y = -_steer * 0.3 + sin(_age * 34.0) * 0.12 * w

func set_night(n: float) -> void:
	_lamp.light_energy = 5.0 * n
	_lamp.visible = n > 0.05
