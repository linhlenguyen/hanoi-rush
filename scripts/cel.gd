class_name Cel
## The cel-shaded look: light in flat steps, plain surfaces and ink lines, chosen in Settings.
## The standard look runs exactly the shaders in the files; this one has its own copy of each, and turn() swaps
## which of the two the materials use. (Rewriting a shader in use now and then crashes Godot 4.6's Compatibility renderer.)

const LIT := ["prop", "facade", "ground", "earth", "rice", "sign", "pond", "water", "jungle"]
static var on := false
static var _copies := {}           ## name -> its cel-shaded copy, made when first needed
static var _dressed: Array = []    ## [weak reference to a material, name] of all that change with the look
static var _inks: Array = []       ## the lines in front of each camera

static func turn(to: bool, env: Environment) -> void:
	env.adjustment_enabled = to
	env.adjustment_saturation = 1.22
	if to == on:
		return
	on = to
	_dressed = _dressed.filter(func(d): return d[0].get_ref() != null)
	for d in _dressed:
		d[0].get_ref().shader = _shader(d[1])
	_inks = _inks.filter(is_instance_valid)
	for i in _inks:
		i.visible = on

## Gives a material one of the game's shaders, in the look of the moment.
static func dress(mat: ShaderMaterial, name: String) -> void:
	mat.shader = _shader(name)
	if name in LIT:
		_dressed.append([weakref(mat), name])

static func _shader(name: String) -> Shader:
	var plain: Shader = load("res://shaders/%s.gdshader" % name)
	if not on or not name in LIT:
		return plain
	if not _copies.has(name):
		_copies[name] = Shader.new()
		_copies[name].code = coded(plain.code)
	return _copies[name]

static func coded(code: String) -> String:
	var line := code.find("\n") + 1
	return code.left(line) + "#define CEL\n" + code.substr(line) + "\n#include \"res://shaders/cel.gdshaderinc\"\n"

## Puts ink lines in front of a camera.
static func ink(cam: Camera3D) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ink.gdshader")
	mat.render_priority = -100 # under the river, the rings and the rain
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 16384.0
	m.position.z = -1.0
	m.visible = on
	cam.add_child(m)
	_inks.append(m)

## The fog swallows them as it does everything else.
static func fog(density: float) -> void:
	if on and _inks.size() and is_instance_valid(_inks[0]):
		_inks[0].material_override.set_shader_parameter("haze", density)
