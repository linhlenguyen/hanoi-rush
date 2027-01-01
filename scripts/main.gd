extends Node
## Wires the world, the riding state and the screens together.

enum {TITLE, RIDE, SCREEN, PAUSE, SUMMARY, EDIT}

static var start_at := Vector2.INF   ## where a test ride of an edited map begins
static var _started := false          ## false until the first time the scene loads

var graph := RoadGraph.new()
var city: CityBuilder
var traffic: Traffic
var train: Train
var metro := Metro.new()
var airport := Airport.new()
var forecourt := Forecourt.new() ## bikes and cars filling up at the petrol stations
var leisure := Leisure.new()   ## joggers, sport and exercise by the lakes
var trouble := Trouble.new()   ## police, and people with a grudge
var fares := Fares.new()       ## passengers
var intrigue := Intrigue.new() ## passengers with a secret
var errand := Errand.new()     ## someone stuck at the roadside
var mates := Mates.new()       ## riders who help you if you wear their gear, and racers
var roadworks := Roadworks.new()
var havoc := Havoc.new()
var convoy := Convoy.new()     ## special guests under escort, now and then
var emergency := Emergency.new() ## ambulances, fire engines and police cars on call
var festive := Festive.new()   ## what the streets wear on special days
var player: PlayerBike
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky := ShaderMaterial.new()
var _drift := Vector2.ZERO      ## how far the clouds have blown
var _churn := 0.0
const DRIFT_WRAP := 2560.0       ## the clouds in sky.gdshader repeat after 256 squares, and this times each of its scales is a whole number of those
var view := SubViewportContainer.new()
var world := SubViewport.new()
var hud := Hud.new()
var planner := Planner.new()
var shop := Shop.new()
var homes := HomesScreen.new()
var market := Market.new()
var menus := Menus.new()
var pad := TouchPad.new()
var editor := MapEditor.new()
var rain := CPUParticles3D.new()

var state := TITLE
var path_points := PackedVector2Array()
var path_edges: Array = []
var turn_hint := {}
var _path_wait := 0.0
var _hand := 0.0
var _hand_id := -1
var _shake := 0.0
var _cam_pos := Vector3.ZERO
var _cam_dir := Vector2.UP
var _signal_wait := 0.0
var _red_node := -1
var _markers := {}            ## parcel id -> Node3D
var _poi_rings: Array = []
var _signs: Array = []        ## the signs floating over them
var _ribbon := MeshInstance3D.new()
var _orbit := 0.0
var _fuel_warned := false
var _leaves := CPUParticles3D.new()
var _open := 0.0                   ## how far the see-through circle has opened
var _open_hold := 0.0
var pixels := 1              ## 3D detail: 0 chunky (320x180), 1 fine (640x360), 2 sharp (window resolution)
var iso := false              ## seen from high up (aerial or isometric) instead of the chase camera
var still := false            ## isometric: always from the same corner. Else aerial, which follows the bike
var _corner := PI / 4           ## the corner the isometric view looks from
var zoom := [CHASE_ZOOM, 1.0]        ## wheel zoom of the chase and isometric views, 1 = normal, more = further out
var _zoom := [CHASE_ZOOM, 1.0]       ## the same, eased
var upright := false          ## the screen is taller than wide
var _iso_on := false          ## what the world is currently set up for
var _iso_yaw := PI / 4         ## which way the isometric camera lies from the bike: behind it, like the chase camera
var _swing := 0.0             ## how far Q and E have swung the camera round the bike
var _swing_rest := 0.0        ## seconds since they were let go
var _bubble_at := Vector2.INF ## the see-through circle, following the bike smoothly
var _reach := 0.0             ## metres beyond the rider that the circle cuts, to show the road ahead
var _reach_hold := 0.0
var _iso_focus := Vector2.INF
var _back := 0.0               ## how far behind the bike the street camera is
var _room := 1.0               ## the share of the distance asked for that walls leave it
var _tilt := 0.0               ## the slope it looks along
var _beneath := -1            ## the flyover or bridge the rider has gone under, while it is in the way
var _eye := 0.0                ## ground height the camera has settled on
var _rain_drop := BoxMesh.new()
var _mist := ColorRect.new()    ## heavy rain in the views from above, where there is no distance to fog
var _mist_tint := Color.GRAY
var _visor := ColorRect.new()   ## the edges of a full-face helmet
var _blind := 0.0               ## how much of the view the rain takes now, 0..1
## Day and night light levels against the desktop renderer, matched to screenshots for browsers.
var sun_gain := [0.22, 0.3] if Models.plain_colours() else [1.0, 1.0]
var shade_gain := [0.98, 0.98] if Models.plain_colours() else [1.0, 1.0]
var traffic_us := 0.0         ## smoothed cost of the traffic step, for the bot report
var bot: Node = null

func _ready() -> void:
	_bind_keys()
	if OS.get_cmdline_user_args().has("--bot"):
		if not _started and not OS.get_cmdline_user_args().has("--my-map"):
			CityData.use_base() # tests know the built-in map
		zoom = [1.0, 1.0] # and its streets from close by
		_zoom = [1.0, 1.0]
	else:
		_load_settings()
	_started = true
	iso = iso or OS.get_cmdline_user_args().has("--iso")
	menus.pixels = pixels
	view.stretch = true
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	world.msaa_3d = Viewport.MSAA_DISABLED
	world.positional_shadow_atlas_size = 512
	view.add_child(world)
	if OS.has_feature("web"): # browser windows come in any size: fill them
		get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	get_window().size_changed.connect(_fit_view)
	_fit_view()
	graph.build()
	city = CityBuilder.new()
	world.add_child(city)
	city.build(graph)
	GS.attach(graph, city)
	traffic = Traffic.new()
	world.add_child(traffic)
	traffic.setup(graph)
	train = Train.new()
	world.add_child(train)
	train.setup(graph)
	traffic.train = train
	world.add_child(airport)
	world.add_child(metro)
	metro.city = city
	metro.setup(city.metro_line)
	world.add_child(leisure)
	leisure.setup(city)
	world.add_child(forecourt)
	forecourt.setup(city, graph, traffic)
	player = PlayerBike.new()
	player.solid = city.solid
	player.city = city
	player.traffic = traffic
	player.graph = graph
	player.train = train
	world.add_child(player)
	player.crashed.connect(func(f): _shake = minf(1.0, f * 0.09))
	world.add_child(trouble)
	trouble.setup(self)
	world.add_child(fares)
	fares.setup(self)
	world.add_child(mates)
	mates.setup(self)
	world.add_child(errand)
	errand.setup(self)
	world.add_child(intrigue)
	intrigue.setup(self)
	world.add_child(festive)
	festive.setup(self)
	world.add_child(roadworks)
	roadworks.setup(self)
	world.add_child(havoc)
	havoc.setup(self)
	world.add_child(convoy)
	convoy.setup(self)
	world.add_child(emergency)
	emergency.setup(self)
	_lights()
	_make_markers()
	hud.game = self
	planner.game = self
	pad.game = self
	editor.city = city
	editor.game = self
	_built = hash(CityData.current())
	if Touch.phone():
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
	for s in [hud, pad, planner, shop, homes, market, menus, editor]:
		add_child(s)
		s.hide()
	planner.closed.connect(_planner_closed)
	shop.closed.connect(_shop_closed)
	homes.closed.connect(_homes_closed)
	market.closed.connect(_ride)
	homes.sleep.connect(func(): GS.sleep_at(homes.at))
	menus.chosen.connect(_menu)
	editor.leave.connect(_leave_editor)
	GS.cargo_changed.connect(_cargo_changed)
	GS.route_changed.connect(func(): _path_wait = 0.0)
	GS.shift_over.connect(_shift_over)
	GS.dawn.connect(_new_date)
	_title()
	if start_at != Vector2.INF:
		_test_ride()
	elif MapEditor.again:
		MapEditor.again = false
		_edit()
		editor.say("The city is up to date")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"):
			bot = load("res://tests/edit_bot.gd" if OS.get_cmdline_user_args().has("--edit") else "res://tests/play.gd" if OS.get_cmdline_user_args().has("--play") else "res://tests/bot.gd").new()
			bot.game = self
			bot.args = OS.get_cmdline_user_args()
			add_child(bot)
			break

## The least there is to draw on. Upright, riding and the menus use a smaller sheet, so that everything
## on it comes out bigger; the planner and the shops need the room.
func _sheet() -> Vector2i:
	var win := get_window().size
	if win.x >= win.y or state == EDIT:
		return Vector2i(640, 360)
	return Vector2i(300, 533) if state == RIDE or menus.visible and menus.mode != "summary" else Vector2i(360, 640)

## Sizes the 3D view in its own pixels, then scales it to cover the screen.
func _fit_view() -> void:
	var win := Vector2(get_window().size)
	var sheet := _sheet()
	if get_window().content_scale_size != sheet:
		if OS.has_feature("web") or sheet.x < sheet.y: # narrow screens are filled to the edge
			get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		else:
			get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
		get_window().content_scale_size = sheet
		pad.drop() # turned round: the thumbs are somewhere else now
	var base := get_viewport().get_visible_rect().size
	upright = base.x < base.y
	var zoom := maxf(1.0, floorf(minf(win.x / sheet.x, win.y / sheet.y)))
	var k: float = [0.5, 1.0, zoom][pixels] * (360.0 / sheet.x if upright else 1.0) # the world keeps its detail
	view.size = (base * k).ceil()
	view.scale = Vector2.ONE / k

func _bind_keys() -> void:
	var keys := {"throttle": [KEY_W, KEY_UP], "brake": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"slide": [KEY_SPACE], "horn": [KEY_H], "use": [KEY_F, KEY_ENTER], "turn_left": [KEY_Q], "turn_right": [KEY_E], "plan": [KEY_TAB], "pause": [KEY_ESCAPE], "back_look": [KEY_C], "mute": [KEY_M], "radio": [KEY_R], "fullscreen": [KEY_F11], "view": [KEY_V], "phone_up": [KEY_PAGEUP], "phone_down": [KEY_PAGEDOWN], "phone": [KEY_P], "accept": [KEY_G], "decline": [KEY_X]}
	var pad := {"slide": JOY_BUTTON_B, "horn": JOY_BUTTON_LEFT_STICK, "radio": JOY_BUTTON_DPAD_UP, "use": JOY_BUTTON_A, "plan": JOY_BUTTON_Y, "pause": JOY_BUTTON_START, "back_look": JOY_BUTTON_RIGHT_SHOULDER, "view": JOY_BUTTON_LEFT_SHOULDER, "phone": JOY_BUTTON_DPAD_DOWN, "accept": JOY_BUTTON_X, "decline": JOY_BUTTON_DPAD_LEFT}
	var axes := {"throttle": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "brake": [JOY_AXIS_TRIGGER_LEFT, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"turn_left": [JOY_AXIS_RIGHT_X, -1.0], "turn_right": [JOY_AXIS_RIGHT_X, 1.0]}
	for a in keys:
		if InputMap.has_action(a): # the scene was reloaded after a change to the map
			return
		InputMap.add_action(a, 0.2)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if pad.has(a):
			var b := InputEventJoypadButton.new()
			b.button_index = pad[a]
			InputMap.action_add_event(a, b)
		if axes.has(a):
			var m := InputEventJoypadMotion.new()
			m.axis = axes[a][0]
			m.axis_value = axes[a][1]
			InputMap.action_add_event(a, m)

func _lights() -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_blur = 0.4
	world.add_child(sun)
	var s := Sky.new()
	sky.shader = load("res://shaders/sky.gdshader")
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.35
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	cam.fov = 68.0
	cam.size = ISO_SIZE
	cam.near = 0.12
	cam.far = 700.0
	world.add_child(cam)
	cam.make_current()
	Cel.ink(cam)
	Cel.turn(_cel, env)
	rain.amount = 420
	rain.lifetime = 0.7
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.particle_flag_align_y = true # each streak lies the way it falls
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 17.0
	rain.initial_velocity_max = 20.0
	var q := _rain_drop
	q.size = Vector3(0.025, 0.7, 0.025)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.78, 0.85, 0.92, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.render_priority = 1 # after the river and the ponds, which would paint over it
	q.material = m
	rain.mesh = q
	rain.emitting = false
	world.add_child(rain)
	var over := CanvasLayer.new()
	world.add_child(over)
	var wash := ShaderMaterial.new()
	wash.shader = load("res://shaders/downpour.gdshader")
	_mist.material = wash
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mist.hide()
	over.add_child(_mist)
	var rim := ShaderMaterial.new()
	rim.shader = load("res://shaders/visor.gdshader")
	_visor.material = rim
	_visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor.hide()
	over.add_child(_visor)
	_leaves.amount = 60 # torn off the trees in a gale
	_leaves.lifetime = 2.2
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(12, 2.2, 12)
	_leaves.spread = 14.0
	_leaves.gravity = Vector3(0, -0.6, 0)
	_leaves.initial_velocity_min = 9.0
	_leaves.initial_velocity_max = 17.0
	_leaves.angular_velocity_max = 400.0
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.16, 0.02, 0.1)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("6f8f3c")
	leaf.material = green
	_leaves.mesh = leaf
	_leaves.emitting = false
	world.add_child(_leaves)

## Sky and light for the time of day.
func _daylight(minute: float) -> void:
	var h := minute / 60.0
	var dawn := clampf(1.0 - absf(fmod(h, 24.0) - 6.6) / 1.8, 0.0, 1.0)
	var dusk := clampf(1.0 - absf(h - 17.6) / 1.3, 0.0, 1.0)
	var night := smoothstep(17.4, 18.9, h) * (1.0 - smoothstep(28.6, 29.9, h)) # 30 is six in the morning
	var grey := 0.8 * GS.weather.grey(minute)
	var haze := maxf(GS.weather.fog(minute), 0.75 * TamDao.mist(player.pos, minute, GS.day, GS.weather.rain(minute)) if state != TITLE else 0.0)
	var north := smoothstep(-640.0, -1120.0, player.pos.y) if state != TITLE and not _iso_on else 0.0 # the mountains show from far away
	if not _iso_on and state != EDIT:
		cam.far = lerpf(700.0, 1900.0, north)
	var hard := GS.weather.rain(minute)
	var gloom := GS.weather.gloom(minute)
	var warm := maxf(dawn, dusk) * (1.0 - 0.6 * gloom)
	var clear := 1.0 - grey
	var gold := smoothstep(13.3, 16.6, h) * (1.0 - night) * float(h < 24.0) # the afternoon turns yellow, then orange
	var noon := smoothstep(8.5, 11.5, h) * (1.0 - smoothstep(13.0, 15.5, h))
	var top := Color("3a8ee0").lerp(Color("1f74dc"), noon).lerp(Color("7f9cc4"), gold * 0.45).lerp(Color("d98d5a"), warm * 0.35).lerp(Color("7b858c"), grey).lerp(_deep(), gloom * 0.95).lerp(Color("10162e"), night)
	var low := Color("bcdcf4").lerp(Color("9fcdf4"), noon).lerp(Color("f0d493"), gold * 0.8).lerp(Color("ffb068"), warm * 0.8).lerp(Color("a3aaac"), grey).lerp(_deep().lightened(0.24), gloom * 0.9).lerp(Color("3d3350"), night)
	if _flash > 0.0:
		top = top.lerp(Color("8c9fd8"), 0.45 * _flash)
		low = low.lerp(Color("b4c0e6"), 0.45 * _flash)
	var scorch := GS.weather.heat(minute) * (1.0 - night)
	var dust := GS.weather.smog(minute)
	top = top.lerp(Color("8fb6d6"), 0.5 * scorch).lerp(Color("a39a86").lerp(Color("231f28"), night), 0.8 * dust)
	low = low.lerp(Color("f7e6bd"), 0.7 * scorch).lerp(Color("c2b08c").lerp(Color("3a3236"), night), 0.85 * dust)
	_clouds(top, low, grey, gloom, night, warm * clear)
	var arc := clampf((h - 5.5) / 13.0, 0.0, 1.0)
	sun.rotation = Vector3(-lerpf(0.35, 1.0, sin(arc * PI)), lerpf(1.9, -1.6, arc) + 0.3, 0)
	sun.light_color = Color("fffaf0").lerp(Color("ffd27a"), gold * 0.85 * clear).lerp(Color("ff8f45"), warm * 0.8 * (0.35 + 0.65 * clear)).lerp(Color("7f93d8"), night)
	sun.light_energy = lerpf((lerpf(1.4, 1.05, warm) - 0.1 * gold) * (1.0 - 0.65 * grey) * (1.0 - 0.62 * gloom), 0.16, night) * lerpf(sun_gain[0], sun_gain[1], night)
	env.ambient_light_color = Color("b7c4cf").lerp(Color("bdd0e4").lerp(Color("86b4f0"), noon), clear).lerp(Color("cfae88"), gold * 0.6 * clear).lerp(Color("d6a080"), warm * 0.5).lerp(Color("8fa6cc"), gloom * 0.7).lerp(Color("5a5f92"), night)
	env.ambient_light_energy = lerpf(0.62 * shade_gain[0] * (1.0 - 0.24 * gloom), 0.5 * shade_gain[1], night)
	sun.light_color = sun.light_color.lerp(Color("ffe2a8"), 0.5 * scorch).lerp(Color("e0b070"), 0.6 * dust * (1.0 - night))
	sun.light_energy *= 1.0 + 0.22 * scorch - 0.3 * dust
	env.ambient_light_color = env.ambient_light_color.lerp(Color("d8c49a"), 0.35 * scorch + 0.5 * dust * (1.0 - night))
	env.fog_light_color = low
	var gust := GS.weather.gust(minute, Time.get_ticks_msec() / 1000.0)
	_blow = minf(gust.length(), 1.3)
	RenderingServer.global_shader_parameter_set("wind", gust.limit_length(1.3)) # trees bend only so far
	RenderingServer.global_shader_parameter_set("sky_top", Vector3(top.r, top.g, top.b)) # for the water to mirror
	RenderingServer.global_shader_parameter_set("sky_low", Vector3(low.r, low.g, low.b))
	env.fog_density = (0.0042 * lerpf(1.0, 0.3, north) + 0.0035 * hard + 0.016 * haze) * (0.1 if _iso_on else 1.0) + (0.0 if _iso_on else 0.03 * _blind * minf(1.0, 12.0 / maxf(1.0, cam.position.distance_to(player.position)))) # zoomed out you still see yourself
	Cel.fog(env.fog_density)
	env.fog_sky_affect = lerpf(0.12, 0.35, minf(1.0, grey * 2.0 + haze)) * (1.0 - 0.8 * gloom) + 0.2 * _blind # the haze hides the streets, not the sky
	_mist_tint = low
	RenderingServer.global_shader_parameter_set("night", clampf(night + dusk * 0.25 + grey * 0.12 + gloom * 0.1, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("wetness", GS.weather.wet(minute))
	RenderingServer.global_shader_parameter_set("flood", GS.weather.water(minute))
	RenderingServer.global_shader_parameter_set("rainfall", hard)
	player.set_night(clampf(night + dusk * 0.4 + grey * 0.25 + haze * 0.3, 0.0, 1.0))
	if _flash > 0.0:
		env.ambient_light_energy += _flash
		env.ambient_light_color = env.ambient_light_color.lerp(Color("cdd8ff"), minf(1.0, _flash))

## The color a dark sky takes today.
func _deep() -> Color:
	var t: float = GS.weather.tone * 2.0
	return Color("1c2f52").lerp(Color("2b3447"), t) if t < 1.0 else Color("2b3447").lerp(Color("313d3b"), t - 1.0)

## The sky itself. Clouds blow with the wind; before heavy rain there are none, it only grows dark,
## and the storm brings its own.
func _clouds(top: Color, low: Color, grey: float, gloom: float, night: float, warm: float) -> void:
	var dt := minf(get_process_delta_time(), 0.1)
	var brew := GS.weather.brewing(GS.minute)
	_drift -= GS.weather.from * dt * (0.008 + 0.03 * minf(1.0, GS.weather.wind(GS.minute)) + 0.022 * brew)
	_churn = fposmod(_churn + dt * (0.01 + 0.03 * gloom), DRIFT_WRAP)
	_drift = _drift.posmod(DRIFT_WRAP) # unseen
	var lit := Color("dfe5e8").lerp(Color("ffd2a0"), warm * 0.6).lerp(Color("aeb6bb"), minf(1.0, grey * 0.8)).lerp(Color("62789a"), gloom * 0.95).lerp(Color("2a2f4a"), night)
	var belly := Color("b4bdc4").lerp(Color("7f898f"), grey).lerp(Color("1c2a42"), gloom).lerp(Color("12172a"), night)
	var deep := _deep().lerp(Color("0a0e1c"), night).lerp(Color("8c9fd8"), 0.4 * _flash)
	var storm := smoothstep(0.35, 0.85, GS.weather.rain(GS.minute)) * float(GS.weather.heavy(GS.minute))
	var rim := _deep().lerp(Color("8fa0b5"), 0.55).lerp(Color("2c3450"), night).lerp(Color("c4d0f4"), 0.6 * _flash)
	for q in [["storm", storm], ["rim", rim], ["top", top], ["low", low], ["under", low.darkened(0.3)], ["lit", lit], ["belly", belly], ["cover", clampf(maxf(grey * 0.75, 0.25 * grey + 0.8 * gloom), 0.0, 1.0) * (1.0 - smoothstep(0.2, 0.7, gloom) * float(GS.weather.heavy(GS.minute)))], ["dark", gloom * float(GS.weather.heavy(GS.minute))], ["deep", deep], ["front", -GS.weather.from * 0.4 * brew], ["drift", _drift], ["churn", _churn]]:
		sky.set_shader_parameter(q[0], q[1])

## Rain, lightning and word of what the sky is about to do.
var _rain_level := -1
var _bolt := 12.0
var _thunder := -1.0
var _flash := 0.0
var _sky := ""

func _set_rain(hard: float) -> void:
	var level := 0 if hard < 0.03 else (1 if hard < 0.45 else (2 if hard < 0.85 else 3))
	if level != _rain_level:
		_rain_level = level
	rain.emitting = level > 0 and state != TITLE and state != EDIT
	var blow := GS.weather.from * GS.weather.wind(GS.minute) # the streaks lean with the wind
	_lay_rain(Vector3(blow.x * 0.8, -1, blow.y * 0.8).normalized())
	_leaves.emitting = blow.length() > 0.45 and state != TITLE
	_leaves.direction = Vector3(blow.x, 0.05, blow.y)
	_leaves.position = Vector3(player.pos.x - blow.x * 14.0, player.height + 2.2, player.pos.y - blow.y * 14.0)
	Sfx.blow(GS.weather.gust(GS.minute, Time.get_ticks_msec() / 1000.0).length() if state != TITLE and state != EDIT else 0.0)

const SEE := [50.0, 23.0]       ## metres you can see from above, in rain that hardly blinds you and in a storm

## Heavy rain hides what is far off. From the street that is fog; from above it is mist round the rider.
func _set_blind(dt: float) -> void:
	var to := GS.blinded() if rain.visible and state != TITLE and state != EDIT else 0.0
	_blind = move_toward(_blind, to, dt * 0.7)
	_visor.visible = GS.boon("narrow") > 0.0 and state != EDIT and state != TITLE
	_mist.visible = _iso_on and _blind > 0.01 and state != EDIT and state != TITLE
	if not _mist.visible:
		return
	var m: ShaderMaterial = _mist.material
	var far := lerpf(SEE[0], SEE[1], _blind)
	m.set_shader_parameter("at", cam.unproject_position(Vector3(player.pos.x, player.height + 0.8, player.pos.y)) / Vector2(world.size))
	m.set_shader_parameter("metres", Vector2(cam.size * world.size.x / maxf(1.0, world.size.y), cam.size))
	m.set_shader_parameter("tint", Vector3(_mist_tint.r, _mist_tint.g, _mist_tint.b))
	m.set_shader_parameter("thick", 0.8 * minf(1.0, _blind * 2.5))
	m.set_shader_parameter("near", far * 0.35)
	m.set_shader_parameter("far", far)

const RAIN_DEEP := 16.0          ## metres in front of the high cameras, above every roof

## Rain where the camera looks. In the street it falls around the camera. From high up it falls just
## in front of it, over all of the picture however wide that is, and looks the same from any height.
func _lay_rain(fall: Vector3) -> void:
	var n := 420.0
	var k := 1.0
	if _iso_on:
		k = cam.size / ISO_SIZE
		var wide := float(world.size.x) / maxf(1.0, world.size.y)
		# how far a drop gets across the picture before it is gone, with the rider moving on meanwhile
		var way := cam.basis.inverse() * (fall * 18.5 * k - Vector3(player.vel.x, 0, player.vel.y)) * rain.lifetime
		rain.basis = cam.basis
		rain.position = cam.position - cam.basis.z * RAIN_DEEP - cam.basis * Vector3(way.x, way.y, 0) * 0.5
		rain.emission_box_extents = Vector3((cam.size * wide + absf(way.x)) * 0.5 + 1.0, (cam.size + absf(way.y)) * 0.5 + 1.0, 1.0)
		rain.direction = cam.basis.inverse() * fall
		n = 1500.0 * clampf((ISO_SIZE * wide + 4.0) / 64.0, 0.35, 1.6)
	else:
		rain.basis = Basis(Quaternion(Vector3.DOWN, fall))
		rain.position = cam.position + Vector3(0, 6, 0) - cam.global_basis.z * 5.0
		rain.emission_box_extents = Vector3(13, 0.5, 13)
		rain.direction = Vector3.DOWN
	rain.initial_velocity_min = 17.0 * k
	rain.initial_velocity_max = 20.0 * k
	rain.scale_amount_min = k
	rain.scale_amount_max = k
	var many := int(n * [0.3, 0.3, 0.9, 1.6][maxi(_rain_level, 0)])
	if rain.amount != many: # this starts the rain over, so only when it has to
		rain.amount = many

var _strike := MeshInstance3D.new()   ## a bolt of lightning
var _strike_left := 0.0

## One bolt somewhere in the picture, from the clouds down, with a branch or two.
const HITS := [0.0012, 0.014]      ## chance that a bolt finds the rider: among houses, and out in the open

func _in_reach() -> bool:
	return player.down <= 0.0 and player.grace <= 0.0 and player.lift > -1.0 and not city.covered(player.pos, player.lift, Vector2.ZERO, 1.0, player.deck)

## Lightning hits the rider.
func strike() -> void:
	_lightning(player.pos)
	_flash = 1.0
	_thunder = 0.0
	Sfx.play("thunder", 4.0, 1.15)
	GS.scorch()
	player.scorched()

func _lightning(hit := Vector2.INF) -> void:
	var ahead := Vector2(-cam.global_basis.z.x, -cam.global_basis.z.z).normalized()
	var far := randf_range(14.0, 24.0) if _iso_on else randf_range(90.0, 190.0)
	var foot := player.pos + ahead.rotated(randf_range(-0.5, 0.5) * (2.0 if _iso_on else 1.0)) * far
	var tall := 45.0 if _iso_on else 110.0
	var fat := 0.16 if _iso_on else far * 0.0045
	var base := 0.0
	if hit.is_finite():
		foot = hit
		fat = 0.05 if not _iso_on else 0.16
		tall = 14.0
		base = player.lift + 0.8
	var side := cam.global_basis.x
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := Vector3(foot.x + randf_range(-0.2, 0.2) * tall, base + tall, foot.y)
	var n := 11
	for i in n:
		var down := float(i + 1) / n
		var q := Vector3(lerpf(p.x, foot.x, 1.0 / (n - i)), base + tall * (1.0 - down), foot.y) + side * randf_range(-0.05, 0.05) * tall * float(i < n - 1) * (1.6 if hit.is_finite() else 1.0)
		_streak(m, p, q, side, fat)
		if i in [3, 6] :
			var b := q
			var lean := randf_range(0.05, 0.09) * (1.0 if randf() < 0.5 else -1.0)
			for j in 4:
				var c := b + (side * (lean + randf_range(-0.03, 0.03)) + Vector3.DOWN * 0.06) * tall
				_streak(m, b, c, side, fat * 0.5)
				b = c
		p = q
	m.surface_end()
	_strike.mesh = m
	if _strike.get_parent() == null:
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.albedo_color = Color("e6ecff")
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		light.disable_fog = true
		_strike.material_override = light
		_strike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(_strike)
	_strike.transparency = 0.0
	_strike.show()
	_strike_left = 0.55

func _streak(m: ImmediateMesh, a: Vector3, b: Vector3, side: Vector3, fat: float) -> void:
	var s := side * fat
	for v in [a - s, a + s, b + s, a - s, b + s, b - s]:
		m.surface_add_vertex(v)

func _storm(dt: float) -> void:
	_flash = move_toward(_flash, 0.0, dt * 1.6)
	if state != RIDE:
		return
	if _strike_left > 0.0:
		_strike_left -= dt
		_strike.transparency = clampf(1.0 - _strike_left / 0.3, 0.0, 1.0)
		_strike.visible = _strike_left > 0.0
	var electric := GS.weather.kind(GS.minute) == "thunder"
	if GS.weather.rain(GS.minute) > (0.5 if electric else 0.85):
		_bolt -= dt
		if _bolt <= 0.0: # one soft flash at a time, never a flicker
			_bolt = randf_range(5.0, 11.0) if electric else randf_range(18.0, 40.0)
			_flash = 0.8
			_thunder = randf_range(0.5, 2.2)
			if electric:
				if randf() < (HITS[1] if city.in_the_open(player.pos) else HITS[0]) and _in_reach():
					strike()
				else:
					_lightning()
	if _thunder > 0.0:
		_thunder -= dt
		if _thunder <= 0.0:
			Sfx.play("thunder", 1.0 if electric else -2.0, randf_range(0.85, 1.1))
	var k := GS.weather.kind(GS.minute)
	if k != _sky:
		if (_sky != "" or k in ["heat", "smog"]) and k in ["fog", "heat", "smog", "drizzle", "rain", "thunder", "storm", "typhoon", "super"]:
			GS.toast.emit({"fog": "Fog is rolling in", "heat": "Extreme heat! Keep to the shade and drink trà đá", "smog": "Heavy pollution! Wear a face mask, alleys are cleaner", "drizzle": "It starts to drizzle", "rain": "Rain! Slippery roads, better fees", "thunder": "Thunderstorm! Stay off open fields, low streets flood", "storm": "Storm! Strong gusts, and low streets will flood", "typhoon": "Typhoon! The wind will shove you, worst on the bridges", "super": "Super typhoon! Watch out for falling trees and flying roofs"}[k], GS.BAD if k == "super" else GS.INFO)
		_sky = k

func _make_markers() -> void:
	for p in city.pois:
		var small: bool = p.kind in ["home", "office", "gym", "gear", "tech", "bank"]
		var n := _marker(MapView.POI_COL[p.kind], 2.6 if small else 3.6, 4.0 if small else 9.0)
		n.position = Vector3(p.stop.x, 0.07 + Terrain.h(p.stop), p.stop.y)
		world.add_child(n)
		_poi_rings.append(n)
		if p.kind != "office": # that one has the company's name on it
			_float_sign(n, p.kind, MapView.POI_COL[p.kind])
		if p.kind == "warehouse":
			n.set_meta("depot", p.id)
		elif p.kind == "home":
			n.set_meta("let", p.id)
			var own := _marker(MapView.OWN_HOME, 3.7, 9.0) # green, once it is yours
			own.position = n.position
			world.add_child(own)
			_float_sign(own, "home", MapView.OWN_HOME)
			own.set_meta("own", p.id)
			_poi_rings.append(own)
		elif p.kind == "office":
			n.set_meta("office", p.id)
			n.hide()
	for p in GS.shrines:
		var n := _marker(Blessing.COL, 2.6, 4.0)
		n.position = Vector3(p.stop.x, 0.07 + Terrain.h(p.stop), p.stop.y)
		world.add_child(n)
		_poi_rings.append(n)
		_float_sign(n, "temple", Blessing.COL)
		n.set_meta("shrine", true)
	_ribbon.material_override = Models.marker_material(Color("35e07c"), 2)
	_ribbon.mesh = ArrayMesh.new()
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ribbon.custom_aabb = AABB(Vector3(-1500, -5, -1500), Vector3(3000, 20, 3000))
	world.add_child(_ribbon)

const SIGN_SIZE := 0.8           ## of everything that floats
const SIGN_UP := 10.0           ## metres from the ring to the middle of its sign

func _float_sign(ring: Node3D, kind: String, col: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Models.place_sign(kind, col)
	m.material_override = Models.sign_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = SIGN_UP
	ring.add_child(m)
	_signs.append(m)

const POINT_UP := 8.0          ## the same for the pyramids over people and drop-offs
const FARE_COL := Color("56c8ff")

## A pyramid on its tip over a place to pick someone up or drop something off.
func float_point(ring: Node3D, col: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Models.pointer(col)
	m.material_override = Models.sign_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = POINT_UP
	m.add_to_group("points")
	ring.add_child(m)

var _shields: Array = []      ## signs for the officers you have noticed, reused

## How much bigger to draw something at `at` for it to stay readable.
func _afar(at: Vector3, near: float, most: float) -> float:
	return clampf(cam.size / 34.0 if _iso_on else cam.global_position.distance_to(at) / near, 1.0, most)

func _shield_police() -> void:
	var seen: Array = trouble.spotted() if state not in [TITLE, EDIT] else []
	while _shields.size() < seen.size():
		var m := MeshInstance3D.new()
		m.material_override = Models.sign_material(true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
		_shields.append(m)
	var t := Time.get_ticks_msec() / 1000.0
	for i in _shields.size():
		var m: MeshInstance3D = _shields[i]
		m.visible = i < seen.size()
		if not m.visible:
			continue
		var h: Trouble.Hunter = seen[i]
		var hot := h.state == Trouble.HUNT
		m.mesh = Models.police_sign(hot and fmod(t, 0.5) < 0.35)
		var at := Vector3(h.pos.x, graph.height(h.pos, h.deck) + 2.4, h.pos.y)
		var s := 0.55 * SIGN_SIZE * _afar(at, 24.0, 4.0)
		m.transform = Transform3D(Basis(Vector3.UP, cam.global_rotation.y + sin(t * 1.3 + i) * 0.4).scaled(Vector3.ONE * s), at + Vector3.UP * (s * 2.8 + sin(t * 2.0 + i) * 0.08))

## They bob, swing a little to show their thickness, and grow with distance so they can be told apart from afar.
func _turn_signs() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var yaw := cam.global_rotation.y
	for i in _signs.size():
		var m: MeshInstance3D = _signs[i]
		var s := SIGN_SIZE * _afar(m.global_position, 45.0, 2.2)
		m.transform = Transform3D(Basis(Vector3.UP, yaw + sin(t * 1.1 + i) * 0.4).scaled(Vector3.ONE * s), Vector3(0, SIGN_UP + (s - SIGN_SIZE) * 2.8 + sin(t * 1.8 + i) * 0.25, 0))
	for m: MeshInstance3D in get_tree().get_nodes_in_group("points"):
		var s := SIGN_SIZE * _afar(m.global_position, 45.0, 2.2)
		m.transform = Transform3D(Basis(Vector3.UP, t * 1.6).scaled(Vector3.ONE * s), Vector3(0, POINT_UP + (s - SIGN_SIZE) * 1.3 + sin(t * 2.4) * 0.35, 0))
	_shield_police()

func _marker(col: Color, r: float, tall: float) -> Node3D:
	var n := Node3D.new()
	for i in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 20:
			var a := Vector2.from_angle(TAU * k / 20.0)
			var b := Vector2.from_angle(TAU * (k + 1) / 20.0)
			var q: Array
			if i == 0:
				q = [[a * r, 0.0, 0.0], [b * r, 0.0, 0.0], [b * r, tall, 1.0], [a * r, tall, 1.0]]
			else:
				q = [[a * r, 0.0, 0.0], [b * r, 0.0, 0.0], [b * (r - 0.45), 0.0, 1.0], [a * (r - 0.45), 0.0, 1.0]]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(0, q[j][2]))
				st.add_vertex(Vector3(q[j][0].x, q[j][1], q[j][0].y))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = Models.marker_material(col, i)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	return n

# ------------------------------------------------------------- state changes
func _show_only(s: Control) -> void:
	for x in [planner, shop, homes, market, menus, editor]:
		x.visible = x == s
	view.visible = s != editor or not MapEditor.flat
	hud.visible = state == RIDE

func _title() -> void:
	state = TITLE
	_fit_view()
	_apply_view()
	_still(false)
	GS.running = false
	GS.minute = 1020.0
	GS.weather.force("sunny")
	GS.graph.roll_day(GS.rng)
	GS.graph.set_events([])
	GS.energy = 1.0
	player.visible = false
	player.pos = Vector2(48, -100)
	trouble.clear()
	fares.clear()
	errand.clear()
	mates.clear()
	convoy.clear()
	emergency.clear()
	intrigue.clear()
	festive.clear()
	GS.works = []
	roadworks.clear()
	havoc.clear()
	traffic.fans = 0.0
	traffic.player_pos = player.pos
	traffic.refill()
	for id in _markers:
		_markers[id].queue_free()
	_markers.clear()
	_path_clear()
	_show_only(menus)
	menus.open("title")

var _built := 0               ## fingerprint of the map this city was built from

func _edit() -> void:
	if menus.testing: # back from a test ride: the real save counts again
		menus.testing = false
		GS.saving = bot == null
	_title()
	state = EDIT
	_fit_view()
	GS.minute = 660.0 # good light to work by
	_apply_view()
	_still(true)
	RenderingServer.global_shader_parameter_set("iso_open", 0.0)
	RenderingServer.global_shader_parameter_set("iso_bubble", 0.0)
	_show_only(editor)
	editor.open()

## The streets are empty while the map is being edited.
func _still(on: bool) -> void:
	for n in [traffic, train, metro, forecourt, airport]:
		n.visible = not on
	env.fog_enabled = not on
	cam.far = 700.0

func _leave_editor(what: String) -> void:
	for i in 3: # let the notice appear before the screen freezes
		await get_tree().process_frame
	if what == "ride":
		start_at = MapEditor.spot
	elif what == "again":
		MapEditor.again = true
	elif _built == hash(CityData.current()):
		_title()
		return
	get_tree().reload_current_scene()

## A day on the edited map with some money, starting where the editor was looking.
## The player's own game is neither read nor written.
func _test_ride() -> void:
	menus.testing = true
	GS.saving = false
	GS.reset()
	GS.money = 101000
	begin_day()
	var at := graph.locate(start_at)
	var e := graph.edges[at.edge]
	var s := clampf(at.s, 3.0, maxf(3.0, e.length - 3.0))
	start_at = Vector2.INF
	player.place(e.at(s, e.half * 0.5), e.dir)
	_cam_dir = e.dir
	traffic.player_pos = player.pos
	traffic.refill()

## Puts the rider at the side of the road nearest to p, and returns which way they face.
func _kerbside(p: Vector2) -> Vector2:
	var best: RoadGraph.Edge = null
	var least := INF
	for e in graph.ground:
		if e.rail or e.closed or e.shut or e.length < 14.0:
			continue
		var far := Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) - e.half * 0.5
		if far < least:
			least = far
			best = e
	var side := 1.0 if (p - best.pa).dot(best.right) >= 0.0 else -1.0
	var s := clampf((p - best.pa).dot(best.dir), minf(5.0, best.length * 0.4), best.length - minf(5.0, best.length * 0.4))
	player.place(best.at(s, side * maxf(0.4, best.half - 0.9)), best.dir * side)
	return best.dir * side

func begin_day(late := false) -> void:
	_stop_eating()
	GS.start_day(late)
	city.keep_hours(GS.minute, Vector2.INF, true)
	city.school_run(GS.minute, Vector2.INF, Vector2.UP, true)
	var bed := GS.poi(GS.bed)
	if bed.is_empty(): # an edited map may have no room for it
		for p in city.pois:
			if p.kind == "home":
				bed = p
				GS.bed = p.id
				break
	if bed.is_empty():
		bed = city.pois[0]
	var e := graph.edges[bed.edge]
	var d: Vector2 = e.dir * bed.side
	if GS.rough.is_finite(): # you never got there
		d = _kerbside(GS.rough)
	else:
		player.place(bed.stop, d)
	_bed_wait = 0.0
	_greet = 0.0
	player.visible = true
	player.refresh_look()
	traffic.player_pos = player.pos
	traffic.refill()
	train.reset()
	_cam_dir = d
	_cam_pos = Vector3.INF
	_iso_focus = Vector2.INF
	trouble.new_day()
	fares.new_day()
	errand.new_day()
	mates.new_day()
	convoy.new_day()
	emergency.new_day()
	intrigue.new_day()
	festive.dress(GS.events)
	havoc.clear()
	roadworks.dress()
	_fuel_warned = false
	_ride()
	_sky = ""
	_unread = papers and not menus.testing
	_yawned = false

## Something new since midnight, told in passing.
func _announce() -> void:
	GS.toast.emit("The new paper is out: read it in the pause menu", GS.INFO)
	for ev in GS.events:
		GS.toast.emit("%s: %s" % [Calendar.EVENTS[ev].name, Calendar.EVENTS[ev].text], Color("ff9ec4"))

## Six in the morning and still riding.
func _new_date() -> void:
	fares.new_date()
	errand.new_date()
	intrigue.new_date()
	festive.dress(GS.events)
	havoc.clear()
	roadworks.dress()
	train.reset()
	_announce()

## The rest of the day in a few words.
static func forecast() -> String:
	var w := GS.weather
	var out: String = Weather.KINDS[w.kind(GS.minute)].name.to_lower()
	var n := w.next(GS.minute)
	var steps := 0
	while not n.is_empty() and steps < 2:
		out += ", %s %s" % [Weather.KINDS[n[1]].name.to_lower(), GS.clock_text(n[0])]
		n = w.next(n[0])
		steps += 1
	return out

var _yawned := false

var _greet := 0.0               ## a new career: seconds until the how-to-play pages come up

## How it all works, over the street you are standing in. The clock waits.
func _welcome() -> void:
	_greet = 0.0
	state = PAUSE
	_show_only(menus)
	hud.visible = true
	menus.open("guide")

var papers := true               ## off for the tests that only want to ride
var _unread := false             ## the paper comes up before you set out; after the how-to-play pages, if those do

func _read_paper() -> void:
	_unread = false
	state = PAUSE
	_show_only(menus)
	menus.open("news")

func _ride() -> void:
	state = RIDE
	_apply_view()
	_show_only(null)

func open_planner(wid := "") -> void:
	state = SCREEN
	_show_only(planner)
	planner.open(wid)

func open_shop(barn := false) -> void:
	state = SCREEN
	_show_only(shop)
	shop.open(true, barn)

func _planner_closed() -> void:
	_ride()
	if planner.loaded > 0:
		GS.advance(2.0 * planner.loaded) # strapping parcels down takes time

func open_homes(door: String) -> void:
	state = SCREEN
	_show_only(homes)
	homes.open(door)

func _homes_closed() -> void:
	_bed_wait = 0.0
	_ride()

func _shop_closed() -> void:
	player.refresh_look()
	if shop.at_garage:
		_ride()
	else:
		state = SUMMARY
		_show_only(menus)
		menus.open("summary")

func _shift_over() -> void:
	_stop_eating()
	menus.log = GS.close_day()
	state = SUMMARY
	_show_only(menus)
	menus.open("summary")
	Sfx.play("rank")

func _menu(what: String) -> void:
	var first := what.begins_with("career_") or what.begins_with("over_")
	if what.begins_with("career_"):
		GS.use_slot(int(what))
		what = "resume_career" if GS.has_save() else "new_yes"
	elif what.begins_with("over_"):
		GS.use_slot(int(what))
		what = "new_yes"
	match what:
		"continue":
			GS.use_slot(maxi(0, GS.last_slot()))
			_menu("resume_career")
		"resume_career":
			if GS.load_game():
				GS.save_game() # so that Continue brings back this one, even if you leave before the day is over
				begin_day()
		"careers":
			menus.turn_to("careers")
		"way_bed":
			if GS.route.has({"poi": GS.near_bed}):
				GS.toggle_poi(GS.near_bed)
			GS.route.push_front({"poi": GS.near_bed})
			GS.route_changed.emit()
			_ride()
		"street":
			GS.pass_out()
		"new_yes":
			GS.reset()
			GS.save_game() # the career exists from its first minute
			begin_day()
			if first:
				_greet = 1.0
		"title":
			menus.open("title")
		"resume":
			_ride()
		"pixels":
			pixels = (pixels + 1) % 3
			_fit_view()
			_save_settings()
		"look":
			_cel = not _cel
			Cel.turn(_cel, env)
			_save_settings()
		"view":
			_switch_view()
		"mute":
			Sfx.toggle_mute()
			menus.queue_redraw()
		"radio":
			Sfx.play("click")
			Sfx.radio.next_station()
			_save_settings()
		"touch":
			Touch.mode = (Touch.mode + 1) % Touch.MODES.size()
			_save_settings()
		"screen":
			Touch.lay(not Touch.sideways)
			_save_settings()
		"radio_level":
			Sfx.radio.set_level(Sfx.radio.level + 1)
			_save_settings()
		"leave":
			_title()
		"edit":
			_edit()
		"shop":
			_show_only(shop)
			shop.open(false)
		"next":
			begin_day()
		"noon":
			begin_day(true)
		"quit":
			get_tree().quit()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_echo():
		return
	if e.is_action_pressed("fullscreen"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif e is InputEventMouseButton and e.pressed and state == RIDE and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var k := 1 if _iso_on else 0
		if not hud.zoom_map(e.position, e.button_index == MOUSE_BUTTON_WHEEL_UP):
			zoom[k] = clampf(zoom[k] * (1.12 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1.0 / 1.12), ZOOM_MIN[k], ZOOM_MAX[k])
		_zoom_dirty = 0.6
	elif e is InputEventMouseButton and e.pressed and state == RIDE and e.button_index == MOUSE_BUTTON_LEFT:
		tap(e.position)
	elif state == RIDE and e.is_action_pressed("accept"):
		fares.accept()
	elif state == RIDE and e.is_action_pressed("decline"):
		fares.decline()
	elif state == RIDE and (e.is_action_pressed("phone") or e.is_action_pressed("phone_up") or e.is_action_pressed("phone_down")):
		_fold_phone(e.is_action("phone_down") if not e.is_action("phone") else hud.raised())
	elif e.is_action_pressed("radio") and state in [RIDE, PAUSE]:
		_menu("radio")
	elif e.is_action_pressed("mute"):
		Sfx.toggle_mute()
	elif e.is_action_pressed("view") and state == RIDE:
		_switch_view()
	elif menus.visible and menus.page == "guide" and not e is InputEventJoypadMotion and (e.is_action_pressed("use") or e.is_action_pressed("slide") or e.is_action_pressed("right")):
		menus.turn_leaf(1)
	elif menus.visible and menus.page == "guide" and not e is InputEventJoypadMotion and e.is_action_pressed("left"):
		menus.turn_leaf(-1)
	elif menus.visible and menus.page == "news" and not e is InputEventJoypadMotion and (e.is_action_pressed("use") or e.is_action_pressed("slide")):
		menus.close_paper()
	elif e.is_action_pressed("pause"):
		if menus.visible and menus.back():
			pass
		elif state == RIDE:
			state = PAUSE
			_show_only(menus)
			menus.open("pause")
		elif state == PAUSE:
			_ride()
		elif planner.visible:
			planner.close()
		elif shop.visible:
			shop.close()
		elif homes.visible:
			homes.close()
		elif market.visible:
			market.close()
	elif e.is_action_pressed("plan"):
		get_viewport().set_input_as_handled()
		if state == RIDE:
			open_planner()
		elif planner.visible:
			planner.close()
	elif e.is_action_pressed("use"):
		if state == RIDE:
			use()
		elif planner.visible:
			planner.close()
		elif shop.visible:
			shop.close()
		elif homes.visible:
			homes.close()
		elif market.visible:
			market.close()

## A click, or a finger, on the riding display.
func tap(p: Vector2) -> void:
	var near := 9.0 if Touch.on() else 0.0 # fingers are blunt
	if hud.fold_tab().grow_individual(3 + near, 3 + near, 3, 3 + near).has_point(p):
		_fold_phone(hud.raised())
	elif hud.bell_tab().grow_individual(1, 3 + near, 3 + near, 1).has_point(p):
		fares.set_alerts(not GS.alerts)
		GS.toast.emit("Job alerts on" if GS.alerts else "Job alerts off", GS.GOOD if GS.alerts else GS.INFO)
		Sfx.play("click")
		_save_settings()
	elif hud.way_tab().grow_individual(3 + near, 3 + near, 1, 1).has_point(p):
		_ribbon.visible = not _ribbon.visible
		GS.toast.emit("Navigation on" if _ribbon.visible else "Navigation off", GS.GOOD if _ribbon.visible else GS.INFO)
		Sfx.play("click")
		_save_settings()
	elif fares.request != null and hud.raised() and hud.take_button.grow_individual(near, near, 2, near).has_point(p):
		fares.accept()
	elif fares.request != null and hud.raised() and hud.skip_button.grow_individual(2, near, near, near).has_point(p):
		fares.decline()
	elif Touch.on() and hud.prompt_button.grow(near).has_point(p):
		use()
	else:
		hud.tap_map(p)

## Two fingers spread by `ratio`: the phone's map zooms if they are on it, else the view.
func pinch(p: Vector2, ratio: float) -> void:
	if hud.raised() and hud._mini.get_rect().has_point(p):
		hud._mini.zoom = clampf(hud._mini.zoom * ratio, Hud.Minimap.FAR, Hud.Minimap.NEAR)
	else:
		var k := 1 if _iso_on else 0
		zoom[k] = clampf(zoom[k] / ratio, ZOOM_MIN[k], ZOOM_MAX[k])
	_zoom_dirty = 0.6

## A finger drawn over the road by so many pixels turns the camera.
func swing(by: float) -> void:
	if not (still and iso):
		_swing = wrapf(_swing - by * 0.01, -PI, PI)
		_swing_rest = 0.0

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		Touch.seen = true
	elif e is InputEventKey and e.pressed and Touch.seen:
		Touch.seen = false
	# Tab must not wander off into GUI focus handling
	if e.is_action_pressed("plan"):
		_unhandled_input(e)

## A farmhouse across the river that is on no map and keeps every bike there is: 1 Ngõ Vườn Ổi.
const BARN := {"house": Vector2(677.3, 405.0), "yard": Vector2(671.0, 403.4)}

func at_barn() -> bool:
	return player.pos.distance_to(BARN.yard) < 5.5 and _barn_stands()

var _barn_there := -1

func _barn_stands() -> bool:
	if _barn_there < 0: # an edited map may have something else there
		_barn_there = int(city._houses.any(func(h): return h[4] > 0.0 and h[0].distance_to(BARN.house) < 4.0))
	return _barn_there == 1

func near_poi() -> Dictionary:
	for p in city.pois:
		if p.stop.distance_to(player.pos) < 4.6 and MapView.listed(p):
			return p
	return {}

## A temple to pray at, or {}.
func near_shrine() -> Dictionary:
	for p in GS.shrines:
		if p.stop.distance_to(player.pos) < Blessing.REACH and player.deck < 0:
			if GS.prayed_on == GS.day and not city.stall_near(player.pos, player.loc.edge).is_empty(): # done here: lunch
				return {}
			return p
	return {}

func _pray(p: Dictionary) -> void:
	if GS.prayed_on == GS.day:
		Sfx.play("deny")
		return
	Sfx.play("gong")
	start_task("Praying at %s" % p.name, 2.2, Blessing.TAKES, func():
		if GS.pray(p.name):
			Sfx.play("ding", -4.0)
		_measure_beds())

const MEAL_SECONDS := 1.8            ## real time a meal takes; the clock runs fast meanwhile
var _meal := ""
var _meal_t := 0.0

func _order() -> void:
	var s := city.stall_near(player.pos, player.loc.edge)
	if s.is_empty():
		return
	if GS.no_sale(s[2], s[0]) != "":
		Sfx.play("deny")
		return
	GS.pay_meal(s[2], s[0])
	Sfx.play("load")
	_meal = s[2]
	_meal_t = 0.0
	player.frozen = true

func _eat(dt: float) -> void:
	var m: Dictionary = GS.MENU[_meal]
	_meal_t += dt
	hud.prompt = ""
	hud.progress = minf(1.0, _meal_t / MEAL_SECONDS)
	hud.progress_text = "%s, %d min" % [m.name, m.takes] if m.gives == "fix" else m.name
	GS.advance(m.takes * dt / MEAL_SECONDS)
	if _meal_t >= MEAL_SECONDS and _meal != "":
		GS.finish_meal(_meal)
		Sfx.play("cash")
		_stop_eating()

func _stop_eating() -> void:
	_meal = ""
	_task = {}
	player.frozen = false

var _task := {}                    ## something else that takes a moment: helping, or being helped

func busy() -> bool:
	return _meal != "" or not _task.is_empty()

## Stands still for `secs` while `minutes` go by on the clock, then does `done`.
func start_task(what: String, secs: float, minutes: float, done: Callable) -> void:
	_task = {"text": what, "secs": secs, "minutes": minutes, "t": 0.0, "done": done}
	player.frozen = true

func _work(dt: float) -> void:
	var job := _task
	job.t += dt
	hud.progress = minf(1.0, job.t / job.secs)
	hud.progress_text = job.text
	GS.advance(job.minutes * dt / job.secs)
	if job.t >= job.secs and not _task.is_empty(): # the shift may have ended meanwhile
		_task = {}
		player.frozen = false
		job.done.call()

func use() -> void:
	if player.vel.length() > 3.0 or player.down > 0.0 or busy() or trouble.stopped > 0.0:
		return
	if trouble.hunted() != null:
		GS.toast.emit("Not with the police after you!", GS.BAD)
		Sfx.play("deny")
		return
	if mates.ready_to_help():
		mates.accept_help()
		return
	var p := near_poi()
	if errand.use(p):
		return
	if p.is_empty() and at_barn():
		open_shop(true)
		return
	if p.is_empty():
		var w := fares.near()
		if w != null and GS.cargo.is_empty():
			fares.board(w)
			Sfx.play("load")
		elif w != null:
			Sfx.play("deny")
		elif not near_shrine().is_empty():
			_pray(near_shrine())
		else:
			_order()
		return
	if GS.route.size() > 0 and GS.route[0] == {"poi": p.id}:
		GS.toggle_poi(p.id)
	match p.kind:
		"warehouse":
			if GS.depot_open(p.id) and not GS.has_rider():
				open_planner(p.id)
			else:
				Sfx.play("deny")
		"garage":
			open_shop()
		"home":
			open_homes(p.id)
		"gym", "gear", "tech", "bank":
			state = SCREEN
			_show_only(market)
			market.open(p)
		"office":
			open_planner()
			planner.show_tab(1)
		"fuel":
			if GS.refuel():
				_fuel_warned = false
				Sfx.play("cash")
			else:
				Sfx.play("deny")

func player_loc() -> Dictionary:
	return {"edge": player.loc.edge, "s": player.loc.s, "lat": player.loc.get("lat", 0.0)}

func _cargo_changed() -> void:
	player.refresh_look()
	var alive := {}
	for p in GS.cargo:
		if p.kind == "fare" and intrigue.on():
			continue
		alive[p.id] = true
		if not _markers.has(p.id):
			var col := FARE_COL if p.get("kind", "") == "fare" else Color("35e07c")
			var n := _marker(col, 2.4 if graph.edges[p.edge].type > 0 else 1.7, 7.0)
			float_point(n, col)
			n.position = Vector3(p.stop.x, 0.07 + Terrain.h(p.stop), p.stop.y)
			var who := MeshInstance3D.new()
			who.mesh = Models.get_mesh("person")
			who.material_override = Models.prop_material()
			who.position = Vector3(p.door.x - p.stop.x, Terrain.h(p.door) - Terrain.h(p.stop), p.door.y - p.stop.y)
			who.rotation.y = atan2(-p.out.x, -p.out.y)
			if p.get("kind", "") == "fare": # nobody is waiting for them
				who.queue_free()
			else:
				n.add_child(who)
			world.add_child(n)
			_markers[p.id] = n
	for id in _markers.keys():
		if not alive.has(id):
			_markers[id].queue_free()
			_markers.erase(id)

# ------------------------------------------------------------- frame loops
func _physics_process(dt: float) -> void:
	if state == RIDE:
		if bot == null:
			player.read_input()
		player.step(dt)
		traffic.player_pos = player.pos
		traffic.player_vel = player.vel
		traffic.in_view = _iso_on
		traffic.player_dir = player.forward()
		var t0 := Time.get_ticks_usec()
		traffic.step(dt, GS.minute)
		forecourt.step(dt)
		trouble.step(dt)
		fares.step(dt)
		errand.step(dt)
		mates.step(dt)
		convoy.step(dt)
		emergency.step(dt)
		havoc.step(dt)
		intrigue.step(dt)
		traffic_us = lerpf(traffic_us, Time.get_ticks_usec() - t0, 0.01)
		train.step(dt, GS.minute, player.pos)
		_handover(dt)
		_red_lights()
		GS.rider = player.pos
		GS.tick(dt)
		city.keep_hours(GS.minute, player.pos)
		city.school_run(GS.minute, player.pos, player.forward())
	elif state == TITLE:
		traffic.player_vel = Vector2.ZERO
		traffic.step(dt, GS.minute)
		forecourt.step(dt)

func _handover(dt: float) -> void:
	hud.progress = -1.0
	hud.prompt = ""
	hud.prompt_icon = ""
	var speed := player.vel.length()
	if trouble.stopped > 0.0:
		hud.progress = 1.0 - trouble.stopped / 2.6
		hud.progress_text = "Police: %s for %s" % [GS.cash(trouble.fine_for(trouble._fined)), Trouble.WHY[trouble._fined.why]]
		return
	if _meal != "":
		_eat(dt)
		return
	if not _task.is_empty():
		_work(dt)
		return
	if player.down > 0.0:
		return
	for p in GS.cargo:
		if p.kind == "fare" and intrigue.on(): # nobody gets off now
			continue
		var reach := player.reach(p.edge, 3.4 if graph.edges[p.edge].type > 0 else 2.6)
		if p.stop.distance_to(player.pos) < reach:
			var touring: bool = p.kind == "fare" and not p.legs.is_empty()
			if speed > 1.6:
				hud.prompt = ("Stop here: %s wants photos" if touring else "Drop %s off here" if p.kind == "fare" else "Stop here for %s") % p.name
				return
			if _hand_id != p.id:
				_hand_id = p.id
				_hand = 0.0
			_hand += dt
			var needs := GS.handover_time(p) + maxf(0.0, p.stop.distance_to(player.pos) - 4.2) * PlayerBike.CARRIES
			hud.progress = _hand / needs
			hud.progress_text = "Photos at %s" % p.label if touring else ("%s is getting off" if p.kind == "fare" else "Unloading %s" if p.kind == "bulky" else "Handing over %s") % p.name
			if _hand >= needs:
				_hand_id = -1
				if touring:
					fares.photo(p)
					_markers[p.id].queue_free() # its ring moves on
					_markers.erase(p.id)
					GS.next_leg(p)
					return
				if p.kind == "fare":
					fares.bye(p)
				var res := GS.deliver(p)
				Sfx.play("late" if res.late > 0.0 else "cash")
			return
	_hand_id = -1
	var q := near_poi()
	GS.here = q.get("id", "")
	if mates.ready_to_help():
		hud.prompt_icon = "mate"
		hud.prompt = mates.ask_help()
	elif (speed < 3.0 or not q.is_empty()) and errand.prompt(q) != "":
		hud.prompt_icon = errand.icon()
		hud.prompt = errand.prompt(q)
	elif not q.is_empty():
		hud.prompt_icon = Glyphs.PLACE[q.kind]
		match q.kind:
			"warehouse":
				hud.prompt = "[F] Load parcels at %s" % q.name if GS.depot_open(q.id) else "%s: closed until 06:00" % q.name
				if GS.has_rider() and GS.depot_open(q.id):
					hud.prompt = "%s: no parcels while you have a passenger" % q.name
			"garage":
				hud.prompt = "[F] Repairs, parts and vehicles"
				if GS.news.price(100, "repair", q.id) < 100:
					hud.prompt = "[F] %s today, parts and vehicles" % GS.news.at_place(q.id).title
			"office":
				hud.prompt = "[F] %s: %s today" % [GS.company.name, GS.cash(GS.company.today)]
			"home":
				hud.prompt = "[F] %s: sleep here" % q.name if GS.mine(q.id) else "[F] %s" % q.name
			"gym":
				hud.prompt = "[F] %s: train" % q.name
			"bank":
				hud.prompt = "[F] %s: savings and loans" % q.name
			"gear", "tech":
				hud.prompt = "[F] %s: %s" % [q.name, "hats and clothes" if q.kind == "gear" else "watches and phones"]
				if not GS.news.at_place(q.id).is_empty():
					hud.prompt = "[F] %s: %s" % [q.name, GS.news.at_place(q.id).title]
			"fuel":
				hud.prompt = ("[F] Swap battery  %s" if GS.electric() else "[F] Fill up  %s") % GS.cash(GS.fuel_price()) if GS.fuel < 0.98 else ("Battery is full" if GS.electric() else "Tank is full")
	elif speed < 3.0 and at_barn():
		hud.prompt_icon = "house"
		hud.prompt = "[F] Go in"
	elif speed < 3.0:
		var ride := fares.near()
		if hud.prompt == "" and ride != null:
			hud.prompt_icon = ride.face
			hud.prompt = fares.offer(ride)
		var holy := near_shrine()
		if hud.prompt == "" and not holy.is_empty():
			hud.prompt_icon = Glyphs.PLACE.temple
			hud.prompt = "[F] Pray at %s: free, a boost for today" % holy.name if GS.prayed_on != GS.day else "%s: you have prayed today" % holy.name
		var s := city.stall_near(player.pos, player.loc.edge)
		if not s.is_empty() and hud.prompt == "":
			var m: Dictionary = GS.MENU[s[2]]
			hud.prompt_icon = Glyphs.STALL[s[2]]
			hud.prompt = GS.no_sale(s[2], s[0])
			if hud.prompt == "":
				hud.prompt = "[F] %s  %s%s: %s" % [m.name, GS.tag(GS.price_of(s[2], s[0])), ", %d min" % m.takes if m.gives == "fix" else "", (("one too many, you get dizzy" if m.gives == "awake" else "one too many, you get sluggish") if GS.one_too_many(s[2]) else ("cools you down, " if s[2] == "tra_da" and GS.exposure.heat > 0.0 else "") + GS.perk_text(m.gives))] if m.gives != "gas" else "[F] %s  %s: +%d%% fuel" % [m.name, GS.cash(GS.price_of(s[2])), roundi(GS.BOTTLE * 100.0)]
		if hud.prompt == "": # someone to talk to comes first: the barriers can be seen anyway
			for c in train.crossings:
				if c.closed and c.at.distance_to(player.pos) < 22.0:
					hud.prompt = "Barriers down: train passing"

const HACKS := 55.0                ## metres from which the hacker's phone reaches a light

var _turning := [-1, 0]            ## the light it reaches now, and how that stood a moment ago

func _hack_lights() -> void:
	var to := -1
	if GS.boon("lights") > 0.0 and not player.pushing and player.deck < 0:
		var e := graph.edges[player.loc.edge]
		var fwd := player.forward().dot(e.dir) > 0.0
		var n := e.b if fwd else e.a
		var left: float = e.length - player.loc.s if fwd else player.loc.s
		if player.loc.dist < e.half + 1.0 and left < HACKS and graph.signals.has(n):
			to = n
			graph.hack(n, e, traffic.clock)
			var now := graph.signal_state(n, e, traffic.clock)
			if _turning[0] == n and _turning[1] != 0 and now == 0:
				Sfx.play("hack", -3.0)
			_turning = [n, now]
	if to < 0:
		_turning[0] = -1
	graph.unhack(to, traffic.clock)

func _red_lights() -> void:
	_hack_lights()
	var e := graph.edges[player.loc.edge]
	var f := player.forward()
	var fwd := f.dot(e.dir) > 0.0
	var n := e.b if fwd else e.a
	if graph.signals.has(n) and e.type > 0:
		var left: float = (e.length - player.loc.s if fwd else player.loc.s) - graph.node_trim[n]
		if left > 1.0 and left < 9.0:
			_red_node = n if graph.signal_state(n, e, traffic.clock) == 2 else -1
	if _red_node >= 0:
		var d := graph.nodes[_red_node].distance_to(player.pos)
		if d < graph.node_trim[_red_node] * 0.6 and player.vel.length() > 2.0:
			trouble.offence("red")
			_red_node = -1
		elif d > 40.0:
			_red_node = -1

var _blow := 0.0                    ## the strength of the wind this instant
var _rice := 0.0                    ## how far the waves have rolled over the rice, in radians

func _process(dt: float) -> void:
	if get_window().content_scale_size != _sheet():
		_fit_view()
	_daylight(GS.minute)
	_rice = fposmod(_rice + minf(dt, 0.1) * (0.6 + 0.9 * minf(_blow, 1.5)), TAU * 10.0) # rice.gdshader takes 1, 0.7 and 0.2 of it, so it wraps unseen
	RenderingServer.global_shader_parameter_set("rice_wave", _rice)
	if _greet > 0.0 and state == RIDE:
		_greet -= minf(dt, 0.05) # a slow first moment does not count: the street has to be seen
		if _greet <= 0.0:
			_welcome()
	elif _unread and state == RIDE:
		_read_paper()
	traffic.draw_all()
	if _zoom_dirty > 0.0:
		_zoom_dirty -= dt
		if _zoom_dirty <= 0.0:
			_save_settings()
	var out := GS.weather.out(GS.minute)
	traffic.riders = out[0]
	traffic.drivers = out[1]
	traffic.density = lerpf(1.0, 0.45, smoothstep(1200.0, 1290.0, GS.minute) * (1.0 - smoothstep(1720.0, 1800.0, GS.minute)))
	traffic.sight = maxf(60.0, cam.size * 1.3) if _iso_on else 60.0
	if state != PAUSE:
		metro.step(dt)
		traffic.fans = 0.55 * smoothstep(Calendar.FULL_TIME - 5.0, Calendar.FULL_TIME + 10.0, GS.minute) * (1.0 - smoothstep(Calendar.PARTY_OVER - 40.0, Calendar.PARTY_OVER, GS.minute)) if "football" in GS.events and state != TITLE else 0.0
		if GS.energy > 0.2:
			_yawned = false
		elif GS.tired() > 0.6 and not _yawned and state == RIDE:
			_yawned = true
			GS.toast.emit("Your eyes are closing: coffee keeps you steady", GS.BAD)
		leisure.asleep = GS.minute > 1320.0
		leisure.player_pos = player.pos
		leisure.player_dir = player.forward()
		leisure.step(dt)
	_signal_wait -= dt
	if _signal_wait <= 0.0:
		_signal_wait = 0.25
		city.update_signals(traffic.clock)
	RenderingServer.global_shader_parameter_set("rider", Vector3(player.pos.x, player.height, player.pos.y)) # rice parts round them
	if state == EDIT:
		editor.map3.aim(cam)
		sun.directional_shadow_max_distance = cam.far * 0.6
	elif state == TITLE:
		_orbit += dt * 0.05
		var c := Vector3(48, 0, -124)
		var r := Vector3(sin(_orbit) * 3.0, 9.0 + sin(_orbit * 0.7) * 2.0, 44)
		cam.position = c + r
		cam.look_at(c + Vector3(sin(_orbit * 1.3) * 6.0, 5, -14))
	elif _iso_on:
		_iso_camera(dt)
	else:
		_camera(dt)
	_turn_signs()
	_set_rain(GS.weather.rain(GS.minute))
	_storm(dt)
	if state == RIDE:
		GS.exposure.step(player, dt)
	rain.visible = _pit() == null or absf((player.pos - _pit().pa).dot(_pit().dir) - _pit().length * 0.5) > _pit().cover + 3.0
	_set_blind(dt)
	Sfx.radio.on_air = state != TITLE and state != EDIT
	var out_there := state != TITLE and state != EDIT
	Sfx.ride(player.vel.length() if state == RIDE else 0.0, player.in_throttle if state == RIDE else 0.0, GS.weather.rain(GS.minute) if state != TITLE else 0.0, state == RIDE and not player.pushing, out_there and state != SUMMARY and not player.pushing)
	if Sfx.street != null:
		var ear := cam.global_basis.x
		Sfx.street.step(dt, traffic, player.pos, Vector2(ear.x, ear.z).normalized(), state != EDIT, state == RIDE)
	if state == RIDE:
		_bed_wait -= dt
		if _bed_wait <= 0.0:
			_bed_wait = 3.0
			_measure_beds()
		_path_wait -= dt
		if _path_wait <= 0.0:
			_path_wait = 0.4
			_navigate()
		var e := graph.edges[player.loc.edge]
		if GS.route.has(GS.MARK) and GS.poi("mark").stop.distance_to(player.pos) < 9.0:
			GS.clear_mark()
			GS.toast.emit("You have arrived", GS.GOOD)
			Sfx.play("ding")
		var temple := GS.stop_loc(GS.route[0]) if not GS.route.is_empty() else {}
		if temple.get("kind", "") == "temple" and temple.stop.distance_to(player.pos) < 9.0:
			GS.toggle_poi(temple.id)
			GS.toast.emit("You have arrived", GS.GOOD)
			Sfx.play("ding")
		if GS.fuel < 0.18 and not _fuel_warned:
			_fuel_warned = true
			GS.toast.emit("Battery is low: petrol stations swap them" if GS.electric() else "Fuel is low: look for an F on the map", GS.BAD)

const ISO_PITCH := 0.6155       ## true isometric: atan(1 / sqrt 2)
const ISO_SIZE := 34.0          ## metres from the bottom to the top of the screen
const ISO_FAR := 140.0
const BUBBLE := [12.5, 0.47]     ## see-through circle round the bike: least radius, and share of the view height
const CHASE_ZOOM := 1.7          ## how far out the chase view starts
const ZOOM_MIN := [0.65, 0.45]
const ZOOM_MAX := [2.6, 1.65]
var _zoom_dirty := 0.0          ## counts down to saving a new zoom

func _fold_phone(down: bool) -> void:
	if hud.raised() == down:
		hud.fold(down)
		Sfx.play("click")
		_save_settings()

func _switch_view() -> void:
	if iso and not still:
		still = true
	else:
		iso = not iso
		still = false
	_apply_view()
	_save_settings()
	GS.toast.emit("Camera: " + ("chase" if not iso else "isometric" if still else "aerial"), GS.INFO)

## Sets the camera, shadows, rain and houses up for the chosen view.
func _apply_view() -> void:
	menus.iso = iso
	menus.still = still
	menus.queue_redraw()
	var on := iso and state != TITLE or state == EDIT
	if on == _iso_on:
		return
	_cam_pos = Vector3.INF
	_iso_focus = Vector2.INF
	_swing = 0.0
	_iso_on = on
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL if on else Camera3D.PROJECTION_PERSPECTIVE
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if on else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 195.0 if on else 95.0
	_rain_level = -1
	_rain_drop.size = Vector3(0.07, 0.9, 0.07) if on else Vector3(0.025, 0.7, 0.025)
	RenderingServer.global_shader_parameter_set("iso", 1.0 if on else 0.0)
	city.far_sight(on)

var _narrow := 1.0
const TURN := 1.7               ## radians a second while Q or E is held

const AHEAD := 3.8              ## metres in front of the rider, about two bike lengths, that should be in view too

## Whether something stands between the isometric camera and the rider, or the road just ahead.
func rider_hidden() -> bool:
	return _hidden_at(player.pos, player.height, player.deck) < INF or ahead_hidden() < INF

## The second line of sight, from in front of the rider's chest: how far along it something is in
## the way, or INF. It stops short of a wall the bike is facing.
func ahead_hidden() -> float:
	var f := player.forward()
	var far := city.solid.ray(player.pos, player.pos + f * (AHEAD + 0.8), 1.2) * (AHEAD + 0.8) - 0.8
	if far < 1.0:
		return INF
	var p := player.pos + f * far
	var on := player.deck
	if on < 0:
		on = city.ramp_at(p) # about to ride up it: it is the road, not a roof
	return _hidden_at(p, GS.graph.height(p, on), on)

## How far towards the camera a wall, roof, tree or flyover hides someone at p, or INF if none does.
func _hidden_at(at: Vector2, ground: float, deck: int) -> float:
	var toward := Vector2(sin(_iso_yaw), cos(_iso_yaw))
	var solid := city.solid
	var d := 0.8
	while d < 160.0:
		var p := at + toward * d
		var y := ground + 1.0 + d * tan(ISO_PITCH)
		if city.sight_at(p, y):
			return d
		var pool = solid._cells.get(Vector2i(floori(p.x / CollisionGrid.CELL), floori(p.y / CollisionGrid.CELL)))
		if pool != null:
			for id in pool:
				var half := solid.h[id]
				if minf(half.x, half.y) < 1.05: # posts, pillars and thin walls hide nobody
					continue
				var q := p - solid.c[id]
				var ax := solid.ax[id]
				if absf(q.dot(ax)) < half.x + 0.4 and absf(q.dot(ax.orthogonal())) < half.y + 0.4 and city.top_of(id) > y:
					return d
		d += 0.8
	if deck >= 0 and graph.edges[deck].under and _roofed(graph.edges[deck], at, ground, toward):
		return 0.0
	if city.covered(at, ground, toward, tan(ISO_PITCH), deck):
		return 0.0
	if city.behind_tree(at, ground + 1.0, Vector3(toward.x * cos(ISO_PITCH), sin(ISO_PITCH), toward.y * cos(ISO_PITCH))):
		return 0.0
	return INF

func _iso_camera(dt: float) -> void:
	if still:
		_iso_yaw = lerp_angle(_iso_yaw, _corner, 1.0 - exp(-12.0 * dt))
	else:
		var d := _behind(dt)
		_iso_yaw = atan2(-d.x, -d.y)
	var toward := Vector3(sin(_iso_yaw) * cos(ISO_PITCH), sin(ISO_PITCH), cos(_iso_yaw) * cos(ISO_PITCH))
	# lean the view ahead so there is time to read the traffic
	var want := player.pos + player.vel * 0.75
	if not _iso_focus.is_finite() or _iso_focus.distance_to(want) > 40.0:
		_iso_focus = want
	_iso_focus = _iso_focus.lerp(want, 1.0 - exp(-4.0 * dt))
	_shake = maxf(0.0, _shake - dt * 1.8)
	_eye = lerpf(_eye, player.height, 1.0 - exp(-6.0 * dt))
	var p := Vector3(_iso_focus.x, _eye, _iso_focus.y) + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * _shake
	cam.basis = Basis.looking_at(-toward, Vector3.UP)
	# move in whole pixels, otherwise the low resolution picture crawls
	_zoom[1] = lerpf(_zoom[1], zoom[1], 1.0 - exp(-12.0 * dt))
	cam.size = ISO_SIZE * _zoom[1] * (UPRIGHT_ISO if upright else 1.0)
	if upright: # to the middle of what the panels leave of the road
		_nod[1] = lerpf(_nod[1], 0.5 - (104.0 + hud._road_end()) * 0.5 / hud.size.y, 1.0 - exp(-6.0 * dt))
		p -= cam.basis.y * cam.size * _nod[1]
	var px := cam.size / maxf(1.0, world.size.y)
	var b := cam.basis
	p += b.x * (snappedf(p.dot(b.x), px) - p.dot(b.x)) + b.y * (snappedf(p.dot(b.y), px) - p.dot(b.y))
	cam.position = p + toward * ISO_FAR
	RenderingServer.global_shader_parameter_set("iso_dir", toward)
	if not _bubble_at.is_finite() or _bubble_at.distance_to(player.pos) > 12.0:
		_bubble_at = player.pos
	_bubble_at = _bubble_at.lerp(player.pos, 1.0 - exp(-10.0 * dt))
	RenderingServer.global_shader_parameter_set("iso_focus", Vector3(_bubble_at.x, player.height, _bubble_at.y))
	# what hides only the road ahead may stand beyond the rider: then the circle cuts that much deeper
	var deep := player.forward().dot(-Vector2(sin(_iso_yaw), cos(_iso_yaw))) * AHEAD
	var ahead := ahead_hidden()
	if ahead < deep:
		_reach_hold = 0.5
	else:
		_reach_hold -= dt
	_reach = move_toward(_reach, maxf(deep, 0.0) if _reach_hold > 0.0 else 0.0, dt * 12.0)
	RenderingServer.global_shader_parameter_set("iso_reach", _reach)
	var hidden := ahead < INF or _hidden_at(player.pos, player.height, player.deck) < INF
	_open_hold = 0.5 if hidden else _open_hold - dt # no blinking in the gaps between houses
	_open = move_toward(_open, 1.0 if _open_hold > 0.0 else 0.0, dt * (5.0 if _open_hold > 0.0 else 2.5))
	RenderingServer.global_shader_parameter_set("iso_open", _open)
	var seen := Vector2(-player.forward().y, player.forward().x).dot(Vector2(sin(_iso_yaw), cos(_iso_yaw)))
	if absf(seen) > 0.15:
		player.near_side = -signf(seen)
	RenderingServer.global_shader_parameter_set("iso_scroll", Vector2(posmod(roundi(p.dot(b.x) / px), 4), posmod(-roundi(p.dot(b.y) / px), 4)))
	_narrow = move_toward(_narrow, 0.5 if player.deck >= 0 and player.height < -1.0 else 1.0, dt * 1.5) # only a peephole through the street
	RenderingServer.global_shader_parameter_set("iso_bubble", _narrow * maxf(BUBBLE[0], cam.size * minf(1.0, float(world.size.x) / world.size.y) * BUBBLE[1]))

## Where a spot in the world shows on screen, 0..1, or INF when out of view.
func on_screen(p: Vector2, y: float) -> Vector2:
	var at := Vector3(p.x, y + Terrain.h(p), p.y)
	if cam.is_position_behind(at):
		return Vector2.INF
	var q := cam.unproject_position(at) / Vector2(world.size)
	return q if Rect2(0, 0, 1, 1).has_point(q) else Vector2.INF

const SETTINGS := "user://settings.cfg"
var _cel := OS.get_cmdline_user_args().has("--cel") ## the look chosen in Settings: true for cel-shaded

func _load_settings() -> void:
	var f := ConfigFile.new()
	if f.load(SETTINGS) == OK:
		pixels = clampi(int(f.get_value("view", "pixels", pixels)), 0, 2)
		_cel = bool(f.get_value("view", "cel_shaded", _cel))
		Touch.mode = clampi(int(f.get_value("view", "touch", 0)), 0, 2)
		if bool(f.get_value("view", "sideways", false)):
			Touch.lay(true)
		var older := not f.has_section_key("view", "defaults") # from when the game began in a close chase view
		if int(f.get_value("view", "defaults", 0)) >= 3: # before that everyone was given the aerial view
			iso = bool(f.get_value("view", "isometric", iso))
			still = iso and bool(f.get_value("view", "by_hand", false))
		hud.folded = bool(f.get_value("view", "phone_down", false))
		GS.alerts = bool(f.get_value("view", "job_alerts", true))
		_ribbon.visible = bool(f.get_value("view", "road_arrows", true))
		hud._mini.zoom = clampf(float(f.get_value("view", "zoom_phone", Hud.Minimap.ZOOM)), Hud.Minimap.FAR, Hud.Minimap.NEAR)
		Sfx.radio.tune_to(int(f.get_value("radio", "station", 0)))
		Sfx.radio.set_level(int(f.get_value("radio", "level", 1)))
		for k in 2:
			zoom[k] = clampf(float(f.get_value("view", ["zoom_chase", "zoom_iso"][k], zoom[k])), ZOOM_MIN[k], ZOOM_MAX[k])
		if older and is_equal_approx(zoom[0], 1.0): # never touched
			zoom[0] = CHASE_ZOOM
		_zoom = zoom.duplicate()

func _save_settings() -> void:
	menus.pixels = pixels
	menus.queue_redraw()
	if GS.saving:
		var f := ConfigFile.new()
		f.set_value("view", "pixels", pixels)
		f.set_value("view", "cel_shaded", Cel.on)
		f.set_value("view", "touch", Touch.mode)
		f.set_value("view", "isometric", iso)
		f.set_value("view", "by_hand", still)
		f.set_value("view", "defaults", 3)
		f.set_value("view", "sideways", Touch.sideways)
		f.set_value("view", "phone_down", hud.folded)
		f.set_value("view", "job_alerts", GS.alerts)
		f.set_value("view", "road_arrows", _ribbon.visible)
		f.set_value("view", "zoom_chase", zoom[0])
		f.set_value("view", "zoom_iso", zoom[1])
		f.set_value("view", "zoom_phone", hud._mini.zoom)
		f.set_value("radio", "station", Sfx.radio.station)
		f.set_value("radio", "level", Sfx.radio.level)
		f.save(SETTINGS)

## The way both cameras look: along with the bike, swung round by Q and E, or back while C is held.
func _behind(dt: float) -> Vector2:
	var f := player.forward()
	var back := Input.is_action_pressed("back_look")
	_cam_dir = _cam_dir.slerp(f, 1.0 - exp(-5.5 * dt)) if _cam_dir.dot(f) > -0.95 else f
	var turn := Input.get_axis("turn_left", "turn_right")
	_swing = wrapf(_swing + turn * TURN * dt, -PI, PI)
	_swing_rest = 0.0 if turn != 0.0 else _swing_rest + dt
	if _swing_rest > 1.5 and player.vel.length() > 4.0: # riding on: settle behind the bike again
		_swing *= exp(-1.8 * dt)
	return -f if back else _cam_dir.normalized().rotated(-_swing)

const UPRIGHT_FOV := 84.0      ## an upright screen is narrow: take in more from top to bottom
const UPRIGHT_ISO := 1.35

var _nod := [0.0, 0.0]          ## upright, the phone and the joystick fill the foot of the screen: how far the chase and high views move the bike up

func _camera(dt: float) -> void:
	player.near_side = 1.0
	var back := Input.is_action_pressed("back_look")
	var d := _behind(dt)
	var v := player.vel.length()
	_zoom[0] = lerpf(_zoom[0], zoom[0], 1.0 - exp(-12.0 * dt))
	var dist: float = (4.6 + v * 0.07 + (1.9 if player.four else 0.0)) * _zoom[0]
	var free := 1.0 if player.deck >= 0 else city.solid.ray(player.pos, player.pos - d * (dist + 0.5), 1.9 if _zoom[0] < 1.05 else 2.1) # from further out, look past poles and trunks
	var fresh := not _cam_pos.is_finite() or back
	var pit := _pit()
	if pit: # between the walls of a tunnel
		var lat := (player.pos - pit.pa).dot(pit.right)
		var by := (-d * (dist + 0.5)).dot(pit.right)
		if absf(lat + by) > pit.half - 0.5:
			free = clampf((signf(by) * (pit.half - 0.5) - lat) / by, 0.0, 1.0)
	# a wall behind: come in at once, but back off slowly, and always at the same height. Between
	# close walls that keeps it still.
	var room := clampf(free * (dist + 0.5) - 0.5, minf(2.2, dist), dist)
	room /= dist
	_room = room if fresh else lerpf(_room, room, 1.0 - exp(-(12.0 if room < _room else 1.3) * dt))
	_back = dist * _room
	var up := lerpf(2.9, 2.45, clampf(dist / 5.0, 0.0, 1.0)) + maxf(0.0, dist - 6.0) * 0.4 + (0.5 if player.four else 0.0)
	var spot := player.pos - d * _back
	var rest := maxf(player.height, _floor(spot) - 1.0)
	# small ups and downs pass under the camera, a real climb takes it along
	_eye = player.height if fresh else lerpf(_eye, rest, 1.0 - exp(-(1.6 + 9.0 * clampf(absf(rest - _eye) - 0.25, 0.0, 1.0)) * dt))
	_tilt = lerpf(_tilt, clampf(player.slope * d.dot(player.forward()), -0.4, 0.4), 1.0 - exp(-4.0 * dt))
	var want := Vector3(spot.x, _eye + up, spot.y)
	if fresh or Vector2(_cam_pos.x - want.x, _cam_pos.z - want.z).length() > 14.0:
		_cam_pos = want
		_beneath = -1
	want.y = _between_decks(want)
	var level := lerpf(_cam_pos.y, want.y, 1.0 - exp(-(6.0 if want.y < _cam_pos.y else 4.0) * dt)) # never in one jump
	_cam_pos = _cam_pos.lerp(want, 1.0 - exp(-14.0 * dt))
	_cam_pos.y = want.y if fresh else maxf(level, _ground(Vector2(_cam_pos.x, _cam_pos.z)) + 0.9)
	if pit and absf((Vector2(_cam_pos.x, _cam_pos.z) - pit.pa).dot(pit.dir) - pit.length * 0.5) < pit.cover + 0.6:
		_cam_pos.y = minf(_cam_pos.y, -Tunnel.SOFFIT - 0.35)
	_shake = maxf(0.0, _shake - dt * 1.8)
	var j := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * _shake * 0.5
	cam.position = _cam_pos + j
	var ahead := lerpf(1.5, 3.5, clampf(_back / 5.0, 0.0, 1.0)) # keeps the bike in the picture from close by
	cam.look_at(Vector3(player.pos.x + d.x * ahead, 1.35 + lerpf(player.height, _eye, 0.5) + _tilt * 3.0, player.pos.y + d.y * ahead) + j)
	if upright:
		# look down just as far as it takes to have the wheels above the panels
		var half := tan(deg_to_rad(cam.fov) * 0.5)
		var foot := cam.to_local(Vector3(player.pos.x, player.height, player.pos.y))
		var goal := (1.0 - 2.0 * (hud._road_end() - 10.0) / hud.size.y) * half
		var by := clampf(atan(goal) - atan2(foot.y, -foot.z), 0.0, 0.7)
		_nod[0] = by if fresh else lerpf(_nod[0], by, 1.0 - exp(-6.0 * dt))
		cam.rotate_object_local(Vector3.RIGHT, -_nod[0])
	cam.fov = lerpf(cam.fov, (UPRIGHT_FOV if upright else 66.0) + v * 0.8, 1.0 - exp(-4.0 * dt))

## The tunnel the rider is in, or null.
func _pit() -> RoadGraph.Edge:
	return graph.edges[player.deck] if player.deck >= 0 and graph.edges[player.deck].under else null

## The street, or the road through the tunnel when the rider is down there.
func _floor(p: Vector2) -> float:
	var e := _pit()
	return e.lift(clampf((p - e.pa).dot(e.dir), 0.0, e.length)) if e else Terrain.h(p)

## How high the street camera may be at `want`: over the ramps and flyovers it is above, and under
## the one the rider has gone beneath. Both limits come on little by little, or the view would jump.
func _between_decks(want: Vector3) -> float:
	var y := want.y
	var spot := Vector2(want.x, want.z)
	var least := _floor(spot) + 1.4
	var head := player.height + 1.2
	var pit := _pit()
	if pit: # its line of sight stays under the roof
		for i in range(1, 17):
			var at := (player.pos.lerp(spot, i / 16.0) - pit.pa).dot(pit.dir)
			if absf(at - pit.length * 0.5) < pit.cover + 0.3:
				y = minf(y, head + maxf(0.5, -Tunnel.SOFFIT - 0.45 - head) * 16.0 / i)
		return maxf(y, least)
	for e in graph.decks:
		var mine := player.pos - e.pa
		var on := mine.dot(e.dir)
		var here := absf(e.lat_of(player.pos)) < e.half and on > 0.0 and on < e.length
		if here and e.id != player.deck and e.top(on) - player.height > Flyover.CLEAR - 0.6: # bridges start up on the dyke, so what counts is the room above the rider
			_beneath = e.id
		var q := spot - e.pa
		var s := clampf(q.dot(e.dir), 0.0, e.length)
		var out := Vector2(q.dot(e.dir) - s, maxf(0.0, absf(e.lat_of(spot)) - e.half - 0.6)).length()
		if e.id == _beneath and e.id != player.deck:
			var crossed := here
			for i in range(1, 17): # what the line of sight passes under
				var p := player.pos.lerp(spot, i / 16.0)
				var at := (p - e.pa).dot(e.dir)
				if at > 0.0 and at < e.length and absf(e.lat_of(p)) < e.half + 0.6 and e.top(at) > head:
					crossed = true
					y = minf(y, head + maxf(0.6, e.top(at) - Flyover.THICK - 0.35 - head) * 16.0 / i)
			if not crossed:
				_beneath = -1
		elif out < 6.0 and _over(e, s):
			least = maxf(least, e.top(s) + 1.4 - out * 0.7)
	return maxf(y, least)

## Whether the camera is above this ramp or flyover at `s`, rather than below it.
func _over(e: RoadGraph.Edge, s: float) -> bool:
	var up := e.top(s)
	return e.id == player.deck or up - Terrain.h(e.at(s)) <= Flyover.CLEAR or e.id != _beneath and _cam_pos.y > up - 0.25

## The ground under the street camera, ramps included.
func _ground(p: Vector2) -> float:
	var y := _floor(p)
	for e in graph.decks:
		var q := p - e.pa
		var s := q.dot(e.dir)
		if s > 0.0 and s < e.length and absf(e.lat_of(p)) < e.half and _over(e, s):
			y = maxf(y, e.top(s))
	return y

## Something has come down in the way: look for another.
func reroute() -> void:
	if state == RIDE:
		_navigate()

func _path_clear() -> void:
	path_points = PackedVector2Array()
	path_edges = []
	turn_hint = {}
	(_ribbon.mesh as ArrayMesh).clear_surfaces()

var _bed_wait := 0.0
var _told_bed := false

## Where the nearest bed is and how far, and a word when there is only just enough stamina to reach it.
func _measure_beds() -> void:
	for n in _poi_rings:
		if n.has_meta("let"):
			n.visible = not GS.mine(n.get_meta("let"))
		elif n.has_meta("own"):
			n.visible = GS.mine(n.get_meta("own"))
		elif n.has_meta("office"):
			n.visible = n.get_meta("office") == GS.company.hq
		elif n.has_meta("depot"): # dark once it has closed
			n.visible = GS.depot_open(n.get_meta("depot"))
		elif n.has_meta("shrine"): # until you have prayed today
			n.visible = GS.prayed_on != GS.day
	_show_company()
	var ways := graph.explore(player_loc(), GS.minute, GS.pace(), false)
	var least := [INF, INF]
	for p in city.pois:
		if p.kind != "home" or not GS.can_sleep(p.id):
			continue
		var d: float = graph.path_to(ways, p).dist
		if d < least[0]:
			least[0] = d
			GS.near_bed = p.id
			GS.bed_dist = d
		if d < least[1] and GS.mine(p.id):
			least[1] = d
			GS.near_own = p.id
	if not GS.should_sleep():
		_told_bed = false
	elif not _told_bed:
		_told_bed = true
		GS.toast.emit("Time to find a bed, or you will pass out on the way", GS.BAD)
		Sfx.play("ding")

## The company's name over its door and its colour on the bikes about town.
var _plate: Label3D
func _show_company() -> void:
	var c := GS.company
	var out := c.at_work()
	traffic.livery = c.color
	traffic.liveried = minf(0.5, 0.06 * out)
	if _plate == null:
		_plate = Label3D.new()
		_plate.font = PixelUI.font
		_plate.font_size = 64
		_plate.outline_size = 16
		_plate.modulate = Color.WHITE
		_plate.pixel_size = 0.02
		_plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world.add_child(_plate)
	var at := GS.poi(c.hq) if c.hq != "" else {}
	_plate.visible = not at.is_empty()
	if _plate.visible:
		var p: Vector2 = at.stop - at.out * 7.0
		_plate.text = c.name
		_plate.outline_modulate = c.color.darkened(0.4)
		_plate.position = Vector3(p.x, Terrain.h(at.stop) + 6.2, p.y)

func _navigate() -> void:
	if GS.route.is_empty():
		_path_clear()
		return
	var to := GS.stop_loc(GS.route[0])
	var x := graph.explore(player_loc(), GS.minute, GS.pace(), GS.live_traffic())
	var path := graph.path_to(x, to)
	if to.has("off") and player.loc.dist > graph.edges[player.loc.edge].half + 3.0 and player.pos.distance_to(to.stop) < to.off + 20.0: # over the banks already
		path.points = PackedVector2Array([to.stop])
		path.edges = [player.loc.edge]
	path_points = path.points
	path_edges = Array(path.edges)
	if player.loc.dist > graph.edges[player.loc.edge].half + 3.0: # out in a field: the way to the road first
		path_points.insert(0, player.pos)
		path_edges.push_front(path_edges[0])
	_hint(path)
	_draw_ribbon(to.stop)

## Whether the street, or the roof over the tunnel, is between the high cameras and someone down there.
func _roofed(e: RoadGraph.Edge, at: Vector2, ground: float, toward: Vector2) -> bool:
	var y := ground + 1.0
	var p := at - e.pa
	while y < 0.4:
		var s := p.dot(e.dir)
		if absf(p.dot(e.right)) > e.half or y > -Tunnel.SOFFIT and absf(s - e.length * 0.5) < e.cover or y < e.lift(clampf(s, 0.0, e.length)):
			return true
		p += toward * 0.3
		y += 0.3 * tan(ISO_PITCH)
	return false

## Whether the ramp in the middle of this road goes down into a tunnel.
func _dives(e: RoadGraph.Edge) -> bool:
	return graph.decks.any(func(d): return d.under and Geometry2D.get_closest_point_to_segment((e.pa + e.pb) * 0.5, d.pa, d.pb).distance_to((e.pa + e.pb) * 0.5) < 4.0)

func _hint(path: Dictionary) -> void:
	var pts: PackedVector2Array = path.points
	var dest: String = GS.stop_loc(GS.route[0]).get("label", GS.stop_loc(GS.route[0]).get("name", ""))
	var run := 0.0
	var ids: Array = path.edges
	if graph.edges[ids[0]].deck == false:
		var ahead := pts[0].distance_to(pts[1]) if pts.size() > 1 else INF
		if ids.size() > 1 and graph.edges[ids[1]].deck and ahead < 160.0:
			turn_hint = {"angle": 0.0, "dist": "%d m" % (roundi(ahead / 5.0) * 5), "text": ("Down " if graph.edges[ids[1]].under else "Up ") + graph.edges[ids[1]].name}
			return
		if ids.size() > 1 and graph.edges[ids[1]].inner > 0.0 and not graph.edges[ids[1]].canal and graph.edges[ids[0]].inner == 0.0 and ahead < 60.0 and graph.edges[ids[0]].dir.dot(graph.edges[ids[1]].dir) > 0.9:
			turn_hint = {"angle": 0.0, "dist": "%d m" % (roundi(ahead / 5.0) * 5), "text": "Stay %s, keep right" % ("above" if _dives(graph.edges[ids[1]]) else "below")}
			return
	for i in range(1, pts.size() - 1):
		run += pts[i].distance_to(pts[i - 1])
		var a := pts[i] - pts[i - 1]
		var b := pts[i + 1] - pts[i]
		if a.length() < 0.5:
			a = player.forward()
		var turn := a.angle_to(b)
		if absf(turn) > 0.5 and run > 3.0:
			turn_hint = {"angle": turn, "dist": "%d m" % (roundi(run / 5.0) * 5), "text": graph.edges[path.edges[mini(i, path.edges.size() - 1)]].name}
			return
	var goal := pts[-1] - pts[0]
	if goal.length() > 6.0 and player.forward().dot(pts[1] - pts[0]) < -0.3 * pts[0].distance_to(pts[1]):
		turn_hint = {"angle": PI, "dist": "Turn around", "text": dest}
	else:
		turn_hint = {"angle": 10.0, "dist": "%d m" % (roundi(path.dist / 5.0) * 5), "text": dest}

## Whether the way is drawn on the road, see the button on the phone.
func arrows_on() -> bool:
	return _ribbon.visible

const RIBBON := 0.2             ## half width of the route arrows on the road, metres

var _drape_y := PackedFloat32Array()

## Lays the route over the ground: up flyovers and embankments, and beside the ramps.
func _drape(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	_drape_y.clear()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var e := graph.edges[path_edges[i]] if i < path_edges.size() else null
		var beside := Vector2.ZERO
		if e and e.inner > 0.0 and a.distance_to(b) > 1.0:
			beside = (b - a).orthogonal().normalized() * -(e.inner + 1.5)
			if e.canal and i == pts.size() - 2: # the last few metres to the kerb
				beside = Vector2.ZERO
			elif e.canal and i == pts.size() - 3 and beside.dot(pts[-1] - b) < 0.0: # just past it
				beside = -beside
		var bumpy := e != null and (e.high or e.deck)
		var n := maxi(1, ceili(a.distance_to(b) / 2.0)) if bumpy else 1
		for j in n + 1:
			var p := a.lerp(b, float(j) / n) + beside
			out.append(p)
			_drape_y.append(graph.height(p, e.id if e and e.deck else -1))
	return out

func _draw_ribbon(stop: Vector2) -> void:
	var mesh := _ribbon.mesh as ArrayMesh
	mesh.clear_surfaces()
	var pts := path_points.duplicate()
	pts.append(stop)
	pts = _drape(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		if l < 0.2:
			continue
		var side := (b - a).orthogonal().normalized() * RIBBON
		var q := [[a - side, 0.0, run], [a + side, 1.0, run], [b + side, 1.0, run + l], [b - side, 0.0, run + l]]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(q[j][1], q[j][2]))
			st.add_vertex(Vector3(q[j][0].x, 0.09 + _drape_y[i + int(j in [2, 3])], q[j][0].y))
		run += l
		if run > 320.0:
			break
	if run > 0.0:
		st.commit(mesh)
