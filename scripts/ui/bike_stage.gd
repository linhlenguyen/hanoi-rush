class_name BikeStage extends SubViewport
## A little stage where one of your bikes turns, for the garage and the You tab.

var _model := MeshInstance3D.new()
var _turn := 0.6

func _ready() -> void:
	size = Vector2i(150, 96)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.35, 3.7)
	cam.rotation.x = -0.2
	add_child(cam)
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
	for z in [-0.62, 0.58]:
		var w := MeshInstance3D.new()
		w.mesh = Models.get_mesh("wheel")
		w.material_override = _model.material_override
		w.position = Vector3(0, 0.3, z)
		_model.add_child(w)

func put(id: String) -> void:
	_model.mesh = Models.hero_body(id)

func run(on: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func turn(dt: float) -> void:
	_turn += dt * 0.7
	_model.rotation.y = _turn
