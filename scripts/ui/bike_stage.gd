class_name BikeStage extends SubViewport
## A little stage where one of your bikes turns, for the garage and, with you on it, the You tab.

var _model := MeshInstance3D.new()
var _you := MeshInstance3D.new()
var _cam := Camera3D.new()
var _turn := 0.6
var _two := []                     ## the wheels of a bike,
var _four := []                    ## and those of a car

func _ready() -> void:
	size = Vector2i(150, 96)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam.fov = 30.0
	add_child(_cam)
	Cel.ink(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.1
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8d0dc")
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	_model.material_override = Models.solid_material()
	add_child(_model)
	_you.material_override = _model.material_override
	_model.add_child(_you)
	for i in 4:
		var w := MeshInstance3D.new()
		w.mesh = Models.get_mesh("car_wheel")
		w.material_override = _model.material_override
		_model.add_child(w)
		_four.append(w)
	for z in [-0.62, 0.58]:
		var w := MeshInstance3D.new()
		_two.append(w)
		w.mesh = Models.get_mesh("wheel")
		w.material_override = _model.material_override
		w.position = Vector3(0, 0.3, z)
		_model.add_child(w)

func put(id: String, ridden := false) -> void:
	_model.mesh = Models.hero_body(id)
	var car: bool = GS.on_four(id)
	for w in _two:
		w.visible = not car
	for i in 4:
		_four[i].visible = car
		_four[i].position = Models.car_wheel(id, i)
	_you.mesh = Models.hero_rider(GS.worn) if ridden and not car else null
	_cam.position = Vector3(0, 1.5, 4.3) if ridden else Vector3(0, 1.35, 3.7)
	_cam.rotation.x = -0.13 if ridden else -0.2
	if car:
		_cam.position = Vector3(0, 2.6, 7.6)
		_cam.rotation.x = -0.25

func run(on: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func turn(dt: float) -> void:
	_turn += dt * 0.7
	_model.rotation.y = _turn
