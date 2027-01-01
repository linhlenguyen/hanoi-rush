class_name Models
## Every 3D model in the game, assembled from primitives. Forward is -Z.

static var _cache := {}
static var _prop_mat: ShaderMaterial

static func prop_material() -> ShaderMaterial:
	if _prop_mat == null:
		_prop_mat = ShaderMaterial.new()
		Cel.dress(_prop_mat, "prop")
	return _prop_mat

static var _solid_mat: ShaderMaterial
## The same, but it stays whole in front of the rider in the isometric view.
static func solid_material() -> ShaderMaterial:
	if _solid_mat == null:
		_solid_mat = ShaderMaterial.new()
		Cel.dress(_solid_mat, "prop")
		_solid_mat.set_shader_parameter("keep_whole", true)
	return _solid_mat

## A thick sign to float over a place: its map icon in blocks on a plate, with a point underneath.
static var _signs := {}
static func place_sign(kind: String, col: Color) -> Mesh:
	var key := kind + col.to_html()
	if not _signs.has(key):
		var k := MeshKit.new()
		k.box(Vector3.ZERO, Vector3(3.3, 3.3, 0.5), col)
		if kind != "home": # as on the map: white on its colour
			k.box(Vector3.ZERO, Vector3(2.8, 2.8, 0.64), Color("f6f0de"))
		k.cyl(Vector3(0, -2.25, 0), 0.02, 1.2, col, 4, 0.75)
		var rows: Array = Glyphs.ART[Glyphs.PLACE[kind]]
		var u := 2.43 / rows.size()
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != ".":
					k.box(Vector3((x - (rows[y].length() - 1) * 0.5) * u, ((rows.size() - 1) * 0.5 - y) * u, 0), Vector3(u, u, 1.0), Color(Glyphs.PAL[rows[y][x]]).darkened(0.15 if kind == "garage" else 0.0))
		_signs[key] = k.build()
	return _signs[key]

## A police shield in blocks, `hot` in red, with a point underneath.
static func police_sign(hot: bool) -> Mesh:
	var key := "police_hot" if hot else "police"
	if not _signs.has(key):
		var k := MeshKit.new()
		var col := PixelUI.RED if hot else PixelUI.GOLD
		var u := 0.27
		k.box(Vector3.ZERO, Vector3(3.1, 3.1, 0.5), col)
		k.box(Vector3.ZERO, Vector3(2.7, 2.7, 0.64), PixelUI.INK)
		k.cyl(Vector3(0, -2.15, 0), 0.02, 1.2, col, 4, 0.75)
		var rows: Array = Glyphs.ART[key]
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != ".":
					k.box(Vector3((x - 4) * u, (4 - y) * u, 0), Vector3(u, u, 1.0), Color(Glyphs.PAL[rows[y][x]]))
		_signs[key] = k.build()
	return _signs[key]

## A pyramid standing on its tip.
static func pointer(col: Color) -> Mesh:
	var key := "pointer" + col.to_html()
	if not _signs.has(key):
		_signs[key] = MeshKit.new().cyl(Vector3.ZERO, 0.02, 2.6, col, 4, 1.45).build()
	return _signs[key]

static var _sign_mats := {}
static func sign_material(in_front := false) -> ShaderMaterial:
	if not _sign_mats.has(in_front):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/float_sign.gdshader")
		m.set_shader_parameter("in_front", in_front)
		_sign_mats[in_front] = m
	return _sign_mats[in_front]

static var _rice_mat: ShaderMaterial
static func rice_material() -> ShaderMaterial:
	if _rice_mat == null:
		_rice_mat = ShaderMaterial.new()
		Cel.dress(_rice_mat, "rice")
	return _rice_mat

static var _leaf_mat: ShaderMaterial
## For trees, which bend in the wind.
static func leaf_material() -> ShaderMaterial:
	if _leaf_mat == null:
		_leaf_mat = ShaderMaterial.new()
		Cel.dress(_leaf_mat, "prop")
		_leaf_mat.set_shader_parameter("sway", 1.0)
	return _leaf_mat

## True in a browser, where the simpler Compatibility renderer is used.
static func plain_colours() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

static func whiten(mm: MultiMesh) -> void:
	if mm.use_colors:
		for i in mm.instance_count:
			mm.set_instance_color(i, Color.WHITE)

static func marker_material(color: Color, mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/marker.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("mode", mode)
	return m

static func get_mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var k := MeshKit.new()
		match id:
			"cube": k.box(Vector3.ZERO, Vector3.ONE, Color.WHITE, MeshKit.INST)
			"car_wheel": _wheel(k, Vector3.ZERO, 0.32)
			"star": k.star(Vector3.ZERO, 0.5, 1.0, Color.WHITE, MeshKit.INST) # as on the flag
			"drum": k.cyl(Vector3.ZERO, 0.5, 1.0, Color.WHITE, 12, -1.0, MeshKit.INST)
			"cone": k.cyl(Vector3.ZERO, 0.5, 1.0, Color.WHITE, 12, 0.0, MeshKit.INST)
			"dome": k.blob(Vector3.ZERO, Vector3.ONE * 0.5, Color.WHITE, 10, 6, MeshKit.INST)
			"gable": k.gable(Vector3(0, 0, 0), Vector3.ONE, Color.WHITE, MeshKit.INST)
			"bike": _bike(k, false)
			"bike_load": _bike(k, true)
			"solo", "cub", "vespa", "e_moto", "win", "sport", "family", "girls", "courier", "water", "gas", "kumquat", "crates": _street_bike(k, id)
			"tough", "tough_2": _tough_bike(k, "stripe", TATTOOS[0 if id == "tough" else 1])
			"outlaw", "outlaw_2": _tough_bike(k, "spikes", TATTOOS[2 if id == "outlaw" else 3])
			"bald", "bald_2": _tough_bike(k, "bald", TATTOOS[4 if id == "bald" else 5])
			"mohawk", "mohawk_2": _tough_bike(k, "mohawk", TATTOOS[6 if id == "mohawk" else 7])
			"thug", "thug_2": _thug(k, "crew", TATTOOS[3 if id == "thug" else 6])
			"thug_helmet", "thug_helmet_2": _thug(k, "stripe", TATTOOS[5 if id == "thug_helmet" else 0])
			"thug_bald", "thug_bald_2": _thug(k, "bald", TATTOOS[7 if id == "thug_bald" else 2])
			"thug_mohawk", "thug_mohawk_2": _thug(k, "mohawk", TATTOOS[1 if id == "thug_mohawk" else 4])
			"parked": _scooter(k, Color.WHITE, MeshKit.PAINT)
			"car": _car(k, false)
			"taxi": _car(k, true)
			"hatch", "suv", "mpv", "pickup", "minivan", "mini_ev", "jeep": _motor(k, id)
			"taxi_hatch": _motor(k, "hatch", true)
			"taxi_mpv": _motor(k, "mpv", true)
			"bus": _bus(k)
			"truck": _truck(k)
			"person": _person(k, false)
			"hat": _person(k, true)
			"pupil": _pupil(k)
			"nurse": _nurse(k)
			"ao_dai": _ao_dai(k, Color("58a6dc"), MeshKit.PLAIN)
			"ao_dai_yellow": _ao_dai(k, Color("f2c14b"), MeshKit.PLAIN, true)
			"ao_dai_red": _ao_dai(k, Color("cf2430"), MeshKit.PLAIN, false, Color("f0c04a"))
			"ao_dai_white": _ao_dai(k, Color("fbf9f4"), MeshKit.PLAIN, false, Color("f4a3bf"))
			"ao_dai_pink": _ao_dai(k, Color("f291b2"), MeshKit.PLAIN, true)
			"photographer": _photographer(k)
			"ambulance": _ambulance(k)
			"fire_engine": _fire_engine(k)
			"tree": _tree(k)
			"sau": Grove.sau(k)
			"swept": Grove.swept(k, Vector3.ZERO, Gardens.SWEPT, Gardens.ROOF)
			"palm": _willow(k)
			"cage_bars", "cage_belly", "cage_tin", "cage_open", "cage_room", "cage_half", "cage_glass", "cage_cloth", "cage_window": TapThe.cage(k, id)
			"tin_sheet": TapThe.tin_sheet(k)
			"wedge": TapThe.wedge(k)
			"roof_panel": TapThe.roof_panel(k)
			"stools": _stools(k)
			"vendor": _vendor(k)
			"bicycle": _bicycle(k, false)
			"bicycle_load": _bicycle(k, true)
			"xich_lo": _xich_lo(k)
			"tra_da": _tra_da(k)
			"banh_mi": _banh_mi(k)
			"banh_mi_stand": _banh_mi_stand(k)
			"sampan": _sampan(k)
			"banana": _banana(k)
			"reeds": _reeds(k)
			"alley_cafe": _alley_cafe(k)
			"alley_food": _alley_food(k)
			"alley_banh_mi": _alley_banh_mi(k)
			"alley_table": _alley_table(k)
			"cafe": _cafe(k)
			"pho": _pho(k)
			"fruit_cart": _fruit_cart(k)
			"baskets": _baskets(k)
			"sua_xe": _sua_xe(k)
			"xang_le": _xang_le(k)
			"areca": Grove.areca(k)
			"bamboo": Grove.bamboo(k)
			"jackfruit": Grove.jackfruit(k)
			"longan": Grove.longan(k)
			"kapok": Grove.kapok(k)
			"banyan": Grove.banyan(k)
			"papaya": Grove.papaya(k)
			"well": Grove.well(k)
			"hip": Grove.hip(k)
			"dinh": Grove.dinh(k)
			"cong_lang": Grove.gate(k)
			"farmer":
				for s in [-1.0, 1.0]:
					k.box(Vector3(0.11 * s, 0.4, 0.05), Vector3(0.15, 0.8, 0.17), TROUSERS)
					_bar(k, Vector3(0.2 * s, 0.98, -0.5), Vector3(0.12 * s, 0.35, -0.62), 0.1, SKIN)
				k.box(Vector3(0, 0.95, -0.22), Vector3(0.4, 0.3, 0.66), Color.WHITE, MeshKit.CLOTH)
				_head(k, Vector3(0, 1.0, -0.68), true)
			"buffalo": _buffalo(k)
			"hen":
				k.box(Vector3(0, 0.2, 0), Vector3(0.16, 0.17, 0.28), Color("9c5a30"))
				k.box(Vector3(0, 0.36, -0.13), Vector3(0.09, 0.18, 0.09), Color("b8743c"))
				k.box(Vector3(0, 0.47, -0.13), Vector3(0.04, 0.06, 0.09), Color("d8342b"))
				k.box(Vector3(0, 0.33, 0.16), Vector3(0.05, 0.18, 0.1), Color("3a2a20"))
			"egret":
				k.box(Vector3(0, 0.5, 0), Vector3(0.18, 0.2, 0.42), Color("f6f5ef"))
				_bar(k, Vector3(0, 0.55, -0.18), Vector3(0, 0.95, -0.28), 0.07, Color("f6f5ef"))
				k.box(Vector3(0, 0.97, -0.42), Vector3(0.05, 0.05, 0.26), Color("e8b83a"))
				k.box(Vector3(0, 0.2, 0), Vector3(0.05, 0.4, 0.05), Color("23262e"))
			"flower_bike": _flower_bike(k)
			"balloons": _balloons(k)
			"lantern": k.blob(Vector3.ZERO, Vector3(0.3, 0.36, 0.3), Color("e23b2e"), 6, 4, Vector2(0, 0.9))
			"police": _police(k)
			"guest_police", "guest_limo", "guest_flags", "guest_bus": _guest(k, id.trim_prefix("guest_"))
			"lamp_red": k.box(Vector3.ZERO, Vector3(0.3, 0.17, 0.22), Color("ff3226"), Vector2(0, 1.0))
			"lamp_blue": k.box(Vector3.ZERO, Vector3(0.3, 0.17, 0.22), Color("2f7dff"), Vector2(0, 1.0))
			"guard": _guard(k)
			"attendant": _attendant(k)
			"hero_leg":
				k.box(Vector3(0, -0.24, 0), Vector3(0.16, 0.5, 0.18), Color("31343f"))
				k.box(Vector3(0, -0.62, 0.02), Vector3(0.14, 0.36, 0.15), Color("31343f"))
				k.box(Vector3(0, -0.85, -0.05), Vector3(0.15, 0.1, 0.28), Color("e9e6df"))
			"jogger": _jogger(k)
			"dancer": _dancer(k)
			"racket": _racket(k)
			"paddle": _racket(k, true)
			"lime_ball": k.blob(Vector3.ZERO, Vector3.ONE * 0.1, Color("d8f03c"), 6, 4, Vector2(0, 0.4))
			"ball": k.blob(Vector3.ZERO, Vector3.ONE * 0.16, Color("f4f4ef"), 7, 5)
			"shuttle": k.cyl(Vector3.ZERO, 0.1, 0.2, Color("ffffff"), 6, 0.03, Vector2(0, 0.3))
			"bench": _bench(k)
			"angler": _angler(k)
			"net": _net(k)
			"chess": _chess(k)
			"gym": _gym(k)
			"speaker": _speaker(k)
			"police_moto": _police_moto(k)
			"police_rider": _police_rider(k)
			"wheel": _wheel(k, Vector3.ZERO, 0.3)
			"train": _train(k)
			"loco": _loco(k, Color("c5392c"), Color("f0c63c"))
			"loco_green": _loco(k, Color("2f6b4a"), Color("e8d27a"))
			"railcar": _railcar(k, true)
			"railcar_mid": _railcar(k, false)
			"wagon_box": _wagon(k, "box")
			"wagon_tank": _wagon(k, "tank")
			"wagon_hopper": _wagon(k, "hopper")
			"barrier": _barrier(k)
			"lantern_string": _lantern_string(k)
			"flag_pole": _flag_pole(k)
			"fan_flag": _fan_flag(k)
			"indicator": k.box(Vector3.ZERO, Vector3(0.17, 0.2, 0.26), Color("ff9a1f"), Vector2(0, 2.4))
			"peach_stall": _peach_stall(k)
			"blossom_tree": _blossom_tree(k, 1.0)
			"blossom_small": _blossom_tree(k, 0.66)
			"kumquat_tree": _kumquat_tree(k)
			"flower_row": _flower_row(k)
			"blossom_bike": _blossom_bike(k)
			"market_gate": _market_gate(k)
			_:
				var n := int(id.get_slice("_", 1))
				match id.get_slice("_", 0):
					"hail": _figure(k, Vector3.ZERO, SHIRTS[n], true)
					"pillion": _pillion(k, SHIRTS[n])
					"stopped": _scooter(k, SHIRTS[n].darkened(0.3), MeshKit.PLAIN)
					"going":
						_scooter(k, SHIRTS[n].darkened(0.3), MeshKit.PLAIN)
						_rider(k, SHIRTS[n], MeshKit.PLAIN, Color("e9e6df"), MeshKit.PLAIN)
					"mate": _mate(k, CLUB, MATES[n].darkened(0.35))
					"racer": _racer(k, RACERS[n])
		_cache[id] = k.build()
	return _cache[id]

static func _wheel(k: MeshKit, at: Vector3, r := 0.3) -> void:
	var rot := Basis(Vector3.BACK, PI / 2)
	k.cyl(at, r, 0.13, Color("1c1c20"), 8, -1, MeshKit.PLAIN, rot)
	k.cyl(at, r * 0.55, 0.16, Color("9a9ca3"), 6, -1, MeshKit.PLAIN, rot)

static func _scooter(k: MeshKit, paint: Color, tag: Vector2, wheels := true) -> void:
	if wheels:
		_wheel(k, Vector3(0, 0.3, -0.62))
		_wheel(k, Vector3(0, 0.3, 0.58))
	k.box(Vector3(0, 0.42, 0.0), Vector3(0.3, 0.14, 0.62), Color("2b2c31"))
	k.box(Vector3(0, 0.62, 0.42), Vector3(0.3, 0.3, 0.72), paint, tag)
	k.box(Vector3(0, 0.81, 0.36), Vector3(0.28, 0.1, 0.78), Color("26242a"))
	k.box(Vector3(0, 0.66, -0.4), Vector3(0.38, 0.55, 0.12), paint, tag, Basis(Vector3.RIGHT, 0.25))
	k.box(Vector3(0, 0.52, -0.6), Vector3(0.16, 0.1, 0.42), paint, tag)
	k.box(Vector3(0, 1.02, -0.46), Vector3(0.26, 0.2, 0.18), paint, tag)
	k.box(Vector3(0, 1.02, -0.56), Vector3(0.18, 0.12, 0.04), Color("fff3c8"), Vector2(0, 2.0))
	k.box(Vector3(0, 1.08, -0.4), Vector3(0.7, 0.05, 0.06), Color("2b2c31"))
	k.box(Vector3(0, 0.66, 0.8), Vector3(0.2, 0.1, 0.05), Color("e02b20"), Vector2(0, 1.4))
	k.box(Vector3(0.17, 0.34, 0.5), Vector3(0.1, 0.12, 0.5), Color("a7a9ad"))

static func _rider(k: MeshKit, shirt: Color, st: Vector2, helmet: Color, ht: Vector2, crown := Vector3(0.32, 0.2, 0.36), masked := true) -> void:
	var skin := Color("dba47c")
	k.box(Vector3(0, 1.18, 0.2), Vector3(0.42, 0.58, 0.28), shirt, st, Basis(Vector3.RIGHT, -0.1))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.16 * s, 0.84, -0.02), Vector3(0.15, 0.16, 0.5), Color("31343f"))
		k.box(Vector3(0.17 * s, 0.62, -0.24), Vector3(0.13, 0.42, 0.14), Color("31343f"))
		k.box(Vector3(0.26 * s, 1.22, -0.06), Vector3(0.12, 0.13, 0.56), shirt, st, Basis(Vector3.RIGHT, -0.25))
		k.box(Vector3(0.28 * s, 1.12, -0.36), Vector3(0.09, 0.09, 0.12), skin)
	k.box(Vector3(0, 1.58, 0.14), Vector3(0.22, 0.22, 0.24), skin)
	k.box(Vector3(0, 1.69, 0.16), crown, helmet, ht)
	if masked:
		k.box(Vector3(0, 1.53, 0.03), Vector3(0.2, 0.1, 0.05), Color("a9c7d6"))

static func _bike(k: MeshKit, load_up: bool) -> void:
	_scooter(k, Color.WHITE, MeshKit.PAINT)
	_rider(k, Color.WHITE, MeshKit.CLOTH, Color.WHITE, MeshKit.PAINT)
	if load_up:
		k.box(Vector3(0, 1.15, 0.72), Vector3(0.75, 0.7, 0.55), Color("b98b56"))
		k.box(Vector3(0, 1.66, 0.7), Vector3(0.6, 0.32, 0.5), Color("d8cfbf"))
		k.box(Vector3(0, 0.7, 0.6), Vector3(1.0, 0.5, 0.5), Color("8f6f4b"))
	else:
		# a pillion passenger with a mask, holding shopping
		k.box(Vector3(0, 1.17, 0.58), Vector3(0.36, 0.52, 0.24), Color("cf6f8c"))
		k.box(Vector3(0, 1.55, 0.56), Vector3(0.2, 0.22, 0.22), Color("dba47c"))
		k.box(Vector3(0, 1.67, 0.57), Vector3(0.3, 0.18, 0.32), Color("ece6da"))
		k.box(Vector3(0.3, 0.85, 0.55), Vector3(0.16, 0.3, 0.24), Color("e84c3d"))

## The other bikes in the traffic: different machines, and what people carry on them.
## None is longer or wider than the plain ones, see Traffic.HALF_LEN and HALF_WID.
static func _street_bike(k: MeshKit, id: String) -> void:
	var frame: String = {"cub": "co50", "vespa": "lua125", "e_moto": "dien", "win": "trau150", "sport": "gio155", "girls": "dien", "water": "trau150", "gas": "co50", "crates": "trau150", "kumquat": "co50"}.get(id, "song110")
	_wheel(k, Vector3(0, 0.3, -0.62))
	_wheel(k, Vector3(0, 0.3, 0.58))
	_frame(k, frame, MeshKit.PAINT)
	var white := Color("f3f1ea")
	match id:
		"courier": # another firm's rider: jacket, helmet and box in its colour
			_rider(k, Color.WHITE, MeshKit.PAINT, Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(0, 1.16, 0.74), Vector3(0.58, 0.56, 0.5), Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(0, 1.18, 1.0), Vector3(0.36, 0.16, 0.02), white, Vector2(0, 0.6))
			k.box(Vector3(0, 1.46, 0.74), Vector3(0.62, 0.05, 0.54), Color("2b2c31"))
		"girls": # two schoolgirls in white, with a red scarf
			_rider(k, white, MeshKit.PLAIN, Color.WHITE, MeshKit.PAINT)
			_back_seat(k, 0.5, white, Color("f0a8b8"))
			for z in [0.05, 0.38]:
				k.box(Vector3(0, 1.42, z), Vector3(0.24, 0.08, 0.06), Color("d8261c"))
			k.box(Vector3(0, 1.2, 0.7), Vector3(0.3, 0.38, 0.16), Color("4a6fae"))
		"sport":
			_rider(k, Color("23262e"), MeshKit.PLAIN, Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(0, 1.62, 0.12), Vector3(0.34, 0.32, 0.38), Color.WHITE, MeshKit.PAINT)
			k.box(Vector3(0, 1.6, -0.08), Vector3(0.28, 0.12, 0.03), Color("1d2a34"))
		"win": # an old hand in a sun helmet
			_rider(k, Color("6b7a4a"), MeshKit.PLAIN, Color("6d7a45"), MeshKit.PLAIN)
			k.cyl(Vector3(0, 1.67, 0.15), 0.29, 0.05, Color("5c683a"), 10)
		_:
			_rider(k, Color.WHITE, MeshKit.CLOTH, Color.WHITE, MeshKit.PAINT)
	match id:
		"family": # a small one standing in front, another squeezed in the middle
			k.box(Vector3(0, 0.95, -0.24), Vector3(0.24, 0.42, 0.18), Color("ffd35c"))
			k.box(Vector3(0, 1.25, -0.24), Vector3(0.18, 0.18, 0.18), SKIN)
			k.box(Vector3(0, 1.35, -0.23), Vector3(0.25, 0.14, 0.27), Color("e8518a"))
			k.box(Vector3(0, 1.08, 0.44), Vector3(0.28, 0.4, 0.16), Color("8fd3c4"))
			k.box(Vector3(0, 1.36, 0.43), Vector3(0.24, 0.24, 0.2), Color("4a8fd8"))
			_back_seat(k, 0.64, Color("b06a9a"), white)
		"cub":
			k.box(Vector3(0, 0.88, -0.66), Vector3(0.4, 0.24, 0.24), Color("a88a5c")) # a basket with greens
			k.box(Vector3(0, 1.02, -0.66), Vector3(0.32, 0.12, 0.18), Color("4f9a4a"))
		"water": # drinking water, twenty litres each
			for s in [-1.0, 1.0]:
				for z in [0.48, 0.8]:
					k.cyl(Vector3(0.33 * s, 0.72, z), 0.15, 0.42, Color("5fb4e8"), 8)
					k.cyl(Vector3(0.33 * s, 0.97, z), 0.05, 0.08, Color("2c5b9b"), 6)
			for z in [0.56, 0.84]:
				k.cyl(Vector3(0, 1.08, z), 0.15, 0.42, Color("7cc6f0"), 8)
				k.cyl(Vector3(0, 1.33, z), 0.05, 0.08, Color("2c5b9b"), 6)
		"gas": # cylinders for kitchens
			var cols := [Color("d8432e"), Color("8d929e"), Color("4a8fd8")]
			for i in 3:
				var at: Vector3 = [Vector3(-0.32, 0.72, 0.62), Vector3(0.32, 0.72, 0.62), Vector3(0, 1.16, 0.72)][i]
				k.cyl(at, 0.17, 0.52, cols[i], 8)
				k.cyl(at + Vector3(0, 0.3, 0), 0.1, 0.1, cols[i].darkened(0.35), 8)
		"kumquat": # a potted tree for the front door
			k.cyl(Vector3(0, 0.98, 0.7), 0.17, 0.3, Color("a8482e"), 8, 0.23)
			k.cyl(Vector3(0, 1.62, 0.7), 0.38, 1.1, Color("2f7d3c"), 8, 0.1)
			for i in 14:
				var a := i * 2.4
				var r := 0.36 - i * 0.02
				k.box(Vector3(cos(a) * r, 1.14 + i * 0.066, 0.7 + sin(a) * r), Vector3.ONE * 0.1, Color("ff9d2e"))
		"crates": # beer for a pavement bar
			for i in 4:
				k.box(Vector3(0, 0.98 + i * 0.27, 0.74), Vector3(0.66, 0.24, 0.46), Color("d8a11f") if i % 2 else Color("2f8f56"))
				k.box(Vector3(0, 1.1 + i * 0.27, 0.74), Vector3(0.58, 0.04, 0.38), Color("5a3a22"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.2 * s, 1.38, 0.74), Vector3(0.04, 1.08, 0.49), Color("c0392b"))

const INK := Color("1c2b5e")       ## tattoos

## What somebody has on the left arm, the right arm, the shins and between the shoulder blades, see _ink and _tank_top.
const TATTOOS := [
	["bands", "bands", "bands", "frame"], ["coil", "", "", "dragon"], ["scales", "full", "scales", "cross"], ["flames", "flames", "flames", "wings"],
	["full", "full", "coil", "wings"], ["scales", "scales", "", "dragon"], ["coil", "coil", "coil", "frame"], ["bands", "flames", "full", "cross"],
]

## A bare arm or leg from `a` to `b` with a tattoo right round it: rings, a full sleeve with windows in it, scales,
## a dragon that winds itself up, or flames that rise from the end.
static func _ink(k: MeshKit, a: Vector3, b: Vector3, w: float, pattern: String) -> void:
	_bar(k, a, b, w, SKIN)
	var d := b - a
	var turn := Basis.looking_at(d.normalized(), Vector3.RIGHT if absf(d.normalized().y) > 0.95 else Vector3.UP)
	var put := func(from: float, to: float, off: Vector2, wide: Vector2, col: Color) -> void:
		k.box(a.lerp(b, (from + to) * 0.5) + turn * Vector3(off.x, off.y, 0.0), Vector3(wide.x, wide.y, d.length() * (to - from)), col, MeshKit.PLAIN, turn)
	var over := w + 0.014
	match pattern:
		"bands":
			for q in [[0.06, 0.26], [0.34, 0.44], [0.52, 0.74], [0.82, 0.9]]:
				put.call(q[0], q[1], Vector2.ZERO, Vector2(over, over), INK)
		"full":
			put.call(0.04, 0.92, Vector2.ZERO, Vector2(over, over), INK)
			for t: float in [0.2, 0.48, 0.76]:
				put.call(t - 0.055, t + 0.055, Vector2.ZERO, Vector2(w * 0.4, over + 0.012), SKIN)
				put.call(t - 0.055, t + 0.055, Vector2.ZERO, Vector2(over + 0.012, w * 0.4), SKIN)
		"scales":
			for i in 6:
				for s in [-1.0, 1.0]:
					put.call(0.05 + i * 0.145, 0.195 + i * 0.145, Vector2(s, s if i % 2 else -s) * (w * 0.25 + 0.004), Vector2.ONE * w * 0.5, INK)
		"coil":
			for i in 9:
				var at: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i % 4]
				put.call(0.04 + i * 0.095, 0.16 + i * 0.095, at * (w * 0.2 + 0.006), Vector2.ONE * w * 0.6, INK)
		"flames":
			put.call(0.8, 0.92, Vector2.ZERO, Vector2(over, over), INK)
			for q in [[-0.34, 0.42], [0.0, 0.1], [0.34, 0.3]]:
				put.call(q[1], 0.82, Vector2(q[0] * w, 0.0), Vector2(w * 0.2, over), INK)
				put.call(q[1], 0.82, Vector2(0.0, q[0] * w), Vector2(over, w * 0.2), INK)

## A broad bare back in a tank top, `at` its middle, with a tattoo between the straps and a gold chain.
static func _tank_top(k: MeshKit, at: Vector3, col: Color, tattoo: String) -> void:
	k.box(at, Vector3(0.46, 0.6, 0.27), SKIN)
	k.box(at + Vector3(0, -0.1, 0), Vector3(0.475, 0.42, 0.285), col)
	for s in [-1.0, 1.0]:
		k.box(at + Vector3(0.13 * s, 0.2, 0), Vector3(0.07, 0.24, 0.285), col)
	for q in {
		"frame": [[0.0, 0.2, 0.15, 0.18]],
		"cross": [[0.0, 0.19, 0.05, 0.2], [0.0, 0.22, 0.16, 0.05]],
		"dragon": [[-0.04, 0.25, 0.08, 0.06], [0.035, 0.21, 0.08, 0.05], [-0.035, 0.165, 0.08, 0.05], [0.035, 0.125, 0.08, 0.05]],
		"wings": [[0.0, 0.18, 0.035, 0.17], [-0.06, 0.235, 0.07, 0.08], [0.06, 0.235, 0.07, 0.08], [-0.045, 0.17, 0.04, 0.06], [0.045, 0.17, 0.04, 0.06]],
	}[tattoo]:
		k.box(at + Vector3(q[0], q[1], 0.01), Vector3(q[2], q[3], 0.272), INK)
	if tattoo == "frame":
		k.box(at + Vector3(0.0, 0.2, 0.012), Vector3(0.06, 0.07, 0.272), SKIN)
	k.box(at + Vector3(0, 0.29, -0.02), Vector3(0.26, 0.05, 0.28), Color("f2c14b"))

## The head of someone with a temper, its middle at `c`: in a helmet with a stripe or with spikes, or bare:
## a crew cut, bald with a beard and ink on the skull, or a mohawk.
static func _tough_head(k: MeshKit, c: Vector3, head: String) -> void:
	k.box(c, Vector3(0.25, 0.26, 0.25), SKIN)
	var dark := Color("17181c")
	match head:
		"stripe":
			k.box(c + Vector3(0, 0.13, 0.02), Vector3(0.35, 0.2, 0.39), Color("c8282c"))
			k.box(c + Vector3(0, 0.235, 0.02), Vector3(0.1, 0.02, 0.4), Color("f6f3ea"))
		"spikes":
			k.box(c + Vector3(0, 0.13, 0.02), Vector3(0.35, 0.2, 0.39), Color("16171b"))
			k.box(c + Vector3(0, -0.02, -0.1), Vector3(0.26, 0.14, 0.08), Color("e9e6df")) # a skull on the mask
			for i in 4:
				k.box(c + Vector3(0, 0.26, i * 0.1 - 0.12), Vector3(0.05, 0.1, 0.05), Color("d8322b"))
			return
		"crew":
			k.box(c + Vector3(0, 0.15, 0.02), Vector3(0.14, 0.12, 0.27), dark)
		"bald":
			k.box(c + Vector3(0, 0.07, 0.02), Vector3(0.29, 0.2, 0.3), SKIN)
			k.box(c + Vector3(0, 0.19, 0.02), Vector3(0.21, 0.06, 0.22), SKIN)
			for s in [-1.0, 1.0]: # flames up the back and the sides of the skull
				k.box(c + Vector3(0.07 * s, -0.02, 0.166), Vector3(0.045, 0.14, 0.02), INK)
				k.box(c + Vector3(0.14 * s, 0.03, 0.07), Vector3(0.02, 0.13, 0.05), INK)
				k.box(c + Vector3(0.14 * s, 0.0, 0.0), Vector3(0.02, 0.08, 0.05), INK)
			k.box(c + Vector3(0, 0.02, 0.166), Vector3(0.045, 0.22, 0.02), INK)
			k.box(c + Vector3(0, -0.12, -0.08), Vector3(0.27, 0.15, 0.15), dark)
		"mohawk":
			k.box(c + Vector3(0, 0.07, 0.02), Vector3(0.28, 0.17, 0.29), SKIN)
			for i in 5: # higher in front, down to the neck behind
				k.box(c + Vector3(0, [0.24, 0.27, 0.26, 0.2, 0.06][i], [-0.1, -0.02, 0.06, 0.14, 0.19][i]), Vector3(0.08, [0.2, 0.26, 0.24, 0.22, 0.2][i], 0.085), Color("ff3d7f") if i % 2 == 0 else Color("e0246a"))
	k.box(c + Vector3(0, 0.03, -0.14), Vector3(0.25, 0.07, 0.04), dark) # dark glasses

## Someone you had better not touch, on a big low bike. What `head` can be: see _tough_head.
static func _tough_bike(k: MeshKit, head: String, ink: Array) -> void:
	var outlaw := head in ["spikes", "mohawk"]
	var rot := Basis(Vector3.BACK, PI / 2)
	var chrome := Color("c9ccd2")
	for w in [[-0.64, 0.33, 0.15], [0.58, 0.36, 0.24]]: # a fat one at the back
		k.cyl(Vector3(0, w[1], w[0]), w[1], w[2], Color("1c1c20"), 10, -1, MeshKit.PLAIN, rot)
		k.cyl(Vector3(0, w[1], w[0]), w[1] * 0.5, w[2] + 0.03, chrome, 6, -1, MeshKit.PLAIN, rot)
	k.box(Vector3(0, 0.46, -0.02), Vector3(0.36, 0.34, 0.46), Color("4a4d55"))
	for z in [-0.14, 0.1]:
		k.box(Vector3(0, 0.62, z), Vector3(0.42, 0.2, 0.15), chrome)
	k.box(Vector3(0, 0.84, -0.2), Vector3(0.34, 0.22, 0.48), Color.WHITE, MeshKit.PAINT)
	k.box(Vector3(0, 0.96, -0.2), Vector3(0.1, 0.02, 0.44), Color("f2c14b") if outlaw else Color("f3f1ea"))
	k.box(Vector3(0, 0.8, 0.32), Vector3(0.32, 0.1, 0.62), Color("1b1a1e"))
	k.box(Vector3(0, 0.76, 0.66), Vector3(0.28, 0.1, 0.44), Color.WHITE, MeshKit.PAINT)
	k.box(Vector3(0, 0.72, 0.89), Vector3(0.2, 0.09, 0.04), Color("e02b20"), Vector2(0, 1.4))
	k.box(Vector3(0, 0.7, -0.66), Vector3(0.2, 0.06, 0.4), Color.WHITE, MeshKit.PAINT)
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(0.1 * s, 0.34, -0.66), Vector3(0.12 * s, 1.0, -0.42), 0.06, chrome)
		k.box(Vector3(0.24 * s, 0.32, 0.42), Vector3(0.1, 0.1, 0.86), chrome)
		k.box(Vector3(0.24 * s, 0.32, 0.86), Vector3(0.07, 0.07, 0.03), Color("1c1c20"))
		_bar(k, Vector3(0.1 * s, 1.0, -0.44), Vector3(0.3 * s, 1.2, -0.36), 0.05, chrome) # high bars
	k.cyl(Vector3(0, 0.98, -0.56), 0.13, 0.12, Color("fff3c8"), 8, -1, Vector2(0, 2.0), Basis(Vector3.RIGHT, PI / 2))
	_tank_top(k, Vector3(0, 1.17, 0.22), Color("18191d") if outlaw else Color("f6f3ea"), ink[3])
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.17 * s, 0.86, -0.02), Vector3(0.16, 0.17, 0.52), Color("2b3040"))
		k.box(Vector3(0.19 * s, 0.62, -0.26), Vector3(0.14, 0.42, 0.15), Color("2b3040"))
		k.box(Vector3(0.19 * s, 0.42, -0.3), Vector3(0.15, 0.14, 0.26), Color("16161a"))
		_ink(k, Vector3(0.28 * s, 1.38, 0.18), Vector3(0.29 * s, 1.2, -0.32), 0.13, ink[0 if s < 0.0 else 1])
	_tough_head(k, Vector3(0, 1.59, 0.15), head)

## The same on foot: broad and in shorts.
static func _thug(k: MeshKit, head: String, ink: Array) -> void:
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.12 * s, 0.62, 0.05 * s), Vector3(0.2, 0.4, 0.22), Color("2b3040"))
		_ink(k, Vector3(0.12 * s, 0.46, 0.05 * s), Vector3(0.12 * s, 0.0, 0.05 * s), 0.14, ink[2])
		_ink(k, Vector3(0.3 * s, 1.38, 0), Vector3(0.36 * s, 0.82, -0.05 * s), 0.15, ink[0 if s < 0.0 else 1])
	_tank_top(k, Vector3(0, 1.12, 0), Color("18191d") if head in ["stripe", "mohawk"] else Color("f6f3ea"), ink[3])
	_tough_head(k, Vector3(0, 1.56, 0), head)

## Someone behind the rider, `z` along the seat.
static func _back_seat(k: MeshKit, z: float, shirt: Color, helmet: Color) -> void:
	k.box(Vector3(0, 1.17, z), Vector3(0.36, 0.52, 0.2), shirt)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.24 * s, 0.86, z - 0.14), Vector3(0.13, 0.14, 0.36), Color("4a4d5c"))
		k.box(Vector3(0.26 * s, 0.64, z - 0.3), Vector3(0.11, 0.38, 0.13), Color("4a4d5c"))
	k.box(Vector3(0, 1.55, z - 0.02), Vector3(0.2, 0.22, 0.2), SKIN)
	k.box(Vector3(0, 1.67, z - 0.01), Vector3(0.31, 0.18, 0.32), helmet)

static func _car(k: MeshKit, taxi: bool) -> void:
	for sx in [-0.78, 0.78]:
		for z in [-1.25, 1.25]:
			_wheel(k, Vector3(sx, 0.32, z), 0.32)
	k.box(Vector3(0, 0.62, 0), Vector3(1.7, 0.55, 4.0), Color.WHITE, MeshKit.PAINT)
	k.box(Vector3(0, 1.15, 0.2), Vector3(1.5, 0.56, 2.1), Color("232a33"))
	k.box(Vector3(0, 1.45, 0.2), Vector3(1.46, 0.08, 1.9), Color.WHITE, MeshKit.PAINT)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.6 * s, 0.7, -2.01), Vector3(0.34, 0.16, 0.05), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.6 * s, 0.72, 2.01), Vector3(0.34, 0.14, 0.05), Color("d8261c"), Vector2(0, 1.4))
	k.box(Vector3(0, 0.42, -2.0), Vector3(1.6, 0.16, 0.1), Color("2d2f35"))
	if taxi:
		k.box(Vector3(0, 1.6, 0.2), Vector3(0.6, 0.2, 0.24), Color("fff7d0"), Vector2(0, 1.2))
		k.box(Vector3(0, 0.68, 0), Vector3(1.72, 0.16, 2.6), Color("f5f1e4"))

## A cabin of glass with sloping ends and a roof: `foot` and `head` are its front and back at the bottom and the top.
static func _cabin(k: MeshKit, y0: float, y1: float, foot: Vector2, head: Vector2, w0: float, w1: float, roof := Color.WHITE, tag := MeshKit.PAINT) -> void:
	var glass := Color("232a33")
	var a := w0 * 0.5
	var b := w1 * 0.5
	k.quad(Vector3(-a, y0, foot.x), Vector3(a, y0, foot.x), Vector3(b, y1, head.x), Vector3(-b, y1, head.x), Vector3(0, 0.3, -1), glass)
	k.quad(Vector3(-a, y0, foot.y), Vector3(a, y0, foot.y), Vector3(b, y1, head.y), Vector3(-b, y1, head.y), Vector3(0, 0.3, 1), glass)
	for s in [-1.0, 1.0]:
		k.quad(Vector3(a * s, y0, foot.x), Vector3(a * s, y0, foot.y), Vector3(b * s, y1, head.y), Vector3(b * s, y1, head.x), Vector3(s, 0.1, 0), glass)
		var mid := lerpf(foot.x + head.x, foot.y + head.y, 0.5) * 0.5 # the post between the doors
		k.box(Vector3((a + b) * 0.5 * s, (y0 + y1) * 0.5, mid), Vector3(absf(a - b) + 0.05, y1 - y0, 0.09), roof, tag)
	k.box(Vector3(0, y1 + 0.03, (head.x + head.y) * 0.5), Vector3(w1 + 0.04, 0.08, head.y - head.x + 0.06), roof, tag)

## The other cars, none longer than 4.1 m or wider than 1.7: the traffic gives them all the same room.
static func _motor(k: MeshKit, id: String, taxi := false, white := Color.WHITE, paint := MeshKit.PAINT, wheels := true) -> void:
	var dark := Color("2d2f35")
	# half its length, floor, waist, wheel radius, where the axles are
	var q: Array = {"hatch": [1.8, 0.32, 0.88, 0.31, 1.15], "suv": [2.0, 0.42, 1.08, 0.38, 1.22], "mpv": [2.03, 0.34, 0.95, 0.33, 1.3], "pickup": [2.05, 0.46, 1.0, 0.39, 1.3],
		"minivan": [1.95, 0.36, 1.0, 0.32, 1.2], "mini_ev": [1.6, 0.34, 0.95, 0.32, 1.1], "jeep": [1.8, 0.5, 1.0, 0.4, 1.12]}[id]
	var l: float = q[0]
	var y0: float = q[1]
	var y1: float = q[2]
	for sx in [-0.76, 0.76] if wheels else []:
		for z in [-q[4], q[4]]:
			_wheel(k, Vector3(sx, q[3], z), q[3])
	k.box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(1.66, y1 - y0, l * 2.0 - 0.06), white, paint)
	k.box(Vector3(0, y0 + 0.04, 0), Vector3(1.69, 0.14, l * 2.0), dark)
	var top := 1.5
	match id:
		"hatch":
			top = 1.4
			_cabin(k, y1, top, Vector2(-0.85, 1.72), Vector2(-0.3, 1.35), 1.54, 1.3)
			k.box(Vector3(0, top + 0.06, 1.42), Vector3(1.2, 0.05, 0.26), dark)
		"suv":
			top = 1.68
			_cabin(k, y1, top, Vector2(-0.8, 1.94), Vector2(-0.35, 1.7), 1.58, 1.4)
			for s in [-0.6, 0.6]:
				k.box(Vector3(s, top + 0.12, 0.7), Vector3(0.06, 0.07, 1.7), dark)
			k.box(Vector3(0, 0.86, -l), Vector3(0.8, 0.3, 0.05), dark)
		"mpv":
			top = 1.62
			_cabin(k, y1, top, Vector2(-1.3, 1.98), Vector2(-0.45, 1.75), 1.56, 1.36, white, paint)
			k.box(Vector3(0, 0.7, -l), Vector3(0.9, 0.18, 0.05), dark)
		"pickup":
			top = 1.68
			_cabin(k, y1, top, Vector2(-1.0, 0.62), Vector2(-0.5, 0.45), 1.56, 1.38)
			k.box(Vector3(0, y1 + 0.005, 1.32), Vector3(1.4, 0.03, 1.25), Color("1d1e22")) # the bed, with its sides
			for s in [-0.78, 0.78]:
				k.box(Vector3(s, y1 + 0.12, 1.33), Vector3(0.1, 0.26, 1.38), white, paint)
			k.box(Vector3(0, y1 + 0.12, 1.98), Vector3(1.6, 0.26, 0.09), white, paint)
			k.box(Vector3(0, y1 + 0.35, 0.74), Vector3(1.4, 0.07, 0.07), dark)
			for s in [-0.68, 0.68]:
				k.box(Vector3(s, y1 + 0.2, 0.74), Vector3(0.07, 0.36, 0.07), dark)
			k.box(Vector3(0, 0.84, -l), Vector3(1.0, 0.26, 0.05), dark)
		"minivan": # goods behind closed sides
			top = 1.8
			_cabin(k, y1, top - 0.06, Vector2(-1.85, -0.5), Vector2(-1.35, -0.5), 1.6, 1.46)
			k.box(Vector3(0, (y1 + top) * 0.5, 0.72), Vector3(1.62, top - y1 + 0.06, 2.42), white, paint)
			k.box(Vector3(0, 1.42, 1.94), Vector3(1.2, 0.42, 0.03), Color("232a33"))
			for s in [-0.82, 0.82]:
				k.box(Vector3(s, 1.1, 0.35), Vector3(0.02, 0.05, 1.5), dark) # the rail of the sliding door
		"mini_ev":
			top = 1.56
			_cabin(k, y1, top, Vector2(-0.8, 1.5), Vector2(-0.45, 1.35), 1.52, 1.38, dark, MeshKit.PLAIN)
			k.box(Vector3(0, 0.84, -l), Vector3(1.2, 0.2, 0.04), dark)
		"jeep": # the old army kind, with a canvas top
			top = 1.72
			_cabin(k, y1, top, Vector2(-0.55, 1.74), Vector2(-0.45, 1.68), 1.5, 1.44, Color("8a8058"), MeshKit.PLAIN)
			k.box(Vector3(0, 1.36, 1.0), Vector3(1.54, 0.66, 0.8), Color("8a8058"))
			k.box(Vector3(0, 0.8, -l), Vector3(0.7, 0.34, 0.05), dark)
			k.cyl(Vector3(0, 0.95, l + 0.04), 0.33, 0.16, Color("1c1c20"), 8, -1.0, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
	var h := y1 - 0.17
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.63 * s, h, -l), Vector3(0.3, 0.15, 0.06), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.68 * s, h, l), Vector3(0.22, 0.2, 0.06), Color("d8261c"), Vector2(0, 1.4))
	k.box(Vector3(0, y0 + 0.16, -l), Vector3(0.44, 0.12, 0.08), Color("f1efe6")) # number plates
	if id != "jeep":
		k.box(Vector3(0, y0 + 0.22, l), Vector3(0.44, 0.12, 0.08), Color("f1efe6"))
	if taxi:
		k.box(Vector3(0, top + 0.17, 0.3), Vector3(0.6, 0.2, 0.24), Color("fff7d0"), Vector2(0, 1.2))
		k.box(Vector3(0, (y0 + y1) * 0.5 + 0.06, 0), Vector3(1.69, 0.15, 2.3), Color("f5f1e4"))

static func _bus(k: MeshKit) -> void:
	for sx in [-1.05, 1.05]:
		for z in [-2.9, 2.6]:
			_wheel(k, Vector3(sx, 0.42, z), 0.42)
	k.box(Vector3(0, 1.55, 0), Vector3(2.3, 2.3, 9.0), Color("d9b52c"))
	k.box(Vector3(0, 0.85, 0), Vector3(2.34, 0.6, 9.02), Color("c0392b"))
	k.box(Vector3(0, 1.95, -0.1), Vector3(2.36, 0.85, 8.2), Color("25303a"), Vector2(0, 0.12))
	k.box(Vector3(0, 1.9, -4.5), Vector3(2.0, 1.1, 0.08), Color("2c3a45"))
	k.box(Vector3(0, 2.58, -4.5), Vector3(1.4, 0.24, 0.1), Color("ff9d2e"), Vector2(0, 1.6))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.85 * s, 0.85, -4.53), Vector3(0.34, 0.22, 0.05), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.85 * s, 0.95, 4.53), Vector3(0.3, 0.3, 0.05), Color("d8261c"), Vector2(0, 1.4))

static func _truck(k: MeshKit) -> void:
	for sx in [-0.85, 0.85]:
		for z in [-1.7, 1.6]:
			_wheel(k, Vector3(sx, 0.38, z), 0.38)
	k.box(Vector3(0, 1.15, -1.9), Vector3(1.9, 1.5, 1.4), Color.WHITE, MeshKit.PAINT)
	k.box(Vector3(0, 1.5, -2.56), Vector3(1.6, 0.6, 0.12), Color("25303a"))
	k.box(Vector3(0, 0.7, 0.9), Vector3(1.95, 0.25, 4.0), Color("3b3d44"))
	k.box(Vector3(0, 1.6, 0.95), Vector3(1.95, 1.6, 3.9), Color("5f7f6a"))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.7 * s, 0.75, -2.62), Vector3(0.3, 0.2, 0.05), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.7 * s, 0.75, 2.93), Vector3(0.3, 0.2, 0.05), Color("d8261c"), Vector2(0, 1.4))

static func _person(k: MeshKit, hat: bool) -> void:
	var skin := Color("dba47c")
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.1 * s, 0.4, 0.06 * s), Vector3(0.15, 0.8, 0.17), Color("3a3d4b"))
		k.box(Vector3(0.27 * s, 1.08, -0.04 * s), Vector3(0.11, 0.56, 0.13), Color.WHITE, MeshKit.CLOTH)
	k.box(Vector3(0, 1.1, 0), Vector3(0.42, 0.62, 0.25), Color.WHITE, MeshKit.CLOTH)
	k.box(Vector3(0, 1.55, 0), Vector3(0.22, 0.26, 0.23), skin)
	if hat:
		k.cyl(Vector3(0, 1.76, 0), 0.42, 0.3, Color("e2cd8f"), 8, 0.02)
	else:
		k.box(Vector3(0, 1.68, 0.02), Vector3(0.26, 0.13, 0.28), Color("201c1c"))

## White shirt, red scarf and a satchel.
static func _pupil(k: MeshKit) -> void:
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.08 * s, 0.3, 0.04 * s), Vector3(0.12, 0.6, 0.14), Color("24365e"))
		k.box(Vector3(0.21 * s, 0.82, -0.03 * s), Vector3(0.09, 0.4, 0.1), Color("f7f6f0"))
	k.box(Vector3(0, 0.82, 0), Vector3(0.33, 0.46, 0.2), Color("f7f6f0"))
	k.box(Vector3(0, 0.98, -0.02), Vector3(0.24, 0.1, 0.23), Color("d2231f"))
	k.box(Vector3(0, 0.88, -0.12), Vector3(0.08, 0.2, 0.03), Color("d2231f"))
	k.box(Vector3(0, 0.84, 0.18), Vector3(0.3, 0.36, 0.16), Color.WHITE, MeshKit.CLOTH)
	k.box(Vector3(0, 1.17, 0), Vector3(0.2, 0.23, 0.2), SKIN)
	k.box(Vector3(0, 1.28, 0.02), Vector3(0.24, 0.12, 0.25), Color("201c1c"))

## Áo dài: a close-fitting tunic with long front and back panels over white trousers, and long hair;
## with flowers in the arm, or a conical hat.
static func _ao_dai(k: MeshKit, col: Color, tag: Vector2, hat := false, flowers := Color.TRANSPARENT) -> void:
	var white := Color("f7f5ef")
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.09 * s, 0.4, 0.0), Vector3(0.16, 0.8, 0.18), white)
		k.box(Vector3(0.22 * s, 1.08, -0.03), Vector3(0.09, 0.54, 0.11), col, tag, Basis(Vector3.BACK, 0.1 * s))
		k.box(Vector3(0, 0.55, 0.13 * s), Vector3(0.35, 0.72, 0.04), col, tag, Basis(Vector3.RIGHT, -0.07 * s))
	k.box(Vector3(0, 0.96, 0), Vector3(0.29, 0.22, 0.2), col, tag)
	k.box(Vector3(0, 1.2, 0), Vector3(0.35, 0.34, 0.22), col, tag)
	k.box(Vector3(0, 1.4, 0), Vector3(0.14, 0.09, 0.14), col, tag)
	k.box(Vector3(0, 1.54, 0), Vector3(0.2, 0.24, 0.2), SKIN)
	k.box(Vector3(0, 1.66, 0.03), Vector3(0.24, 0.1, 0.24), Color("201c1c"))
	k.box(Vector3(0, 1.36, 0.14), Vector3(0.23, 0.62, 0.07), Color("201c1c"))
	if hat:
		k.cyl(Vector3(0, 1.74, 0), 0.38, 0.27, Color("ecdca4"), 8, 0.02)
	if flowers.a > 0.0:
		k.box(Vector3(0.05, 1.08, -0.17), Vector3(0.1, 0.34, 0.1), Color("4f8f48"), MeshKit.PLAIN, Basis(Vector3.BACK, 0.5))
		k.box(Vector3(-0.06, 1.27, -0.2), Vector3(0.24, 0.17, 0.18), flowers)

## Somebody with a camera up to the eye.
static func _photographer(k: MeshKit) -> void:
	_person(k, false)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.17 * s, 1.36, -0.2), Vector3(0.1, 0.12, 0.42), Color.WHITE, MeshKit.CLOTH, Basis(Vector3.RIGHT, 0.45))
	k.box(Vector3(0, 1.56, -0.36), Vector3(0.3, 0.19, 0.12), Color("22252c"))
	k.box(Vector3(0, 1.56, -0.47), Vector3(0.13, 0.13, 0.12), Color("3a3f48"))

## A long white coat and a cap.
static func _nurse(k: MeshKit) -> void:
	var white := Color("f7f8f6")
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.1 * s, 0.3, 0.05 * s), Vector3(0.14, 0.6, 0.16), Color("5f8f9c"))
		k.box(Vector3(0.27 * s, 1.08, -0.04 * s), Vector3(0.11, 0.56, 0.13), white)
	k.box(Vector3(0, 0.98, 0), Vector3(0.42, 0.86, 0.26), white)
	k.box(Vector3(0, 1.55, 0), Vector3(0.22, 0.26, 0.23), SKIN)
	k.box(Vector3(0, 1.66, 0.03), Vector3(0.26, 0.12, 0.27), Color("201c1c"))
	k.box(Vector3(0, 1.75, 0), Vector3(0.24, 0.08, 0.24), white)
	k.box(Vector3(0, 1.49, -0.11), Vector3(0.18, 0.1, 0.04), Color("a9d3e0"))

static func _ambulance(k: MeshKit) -> void:
	var white := Color("f4f5f2")
	var red := Color("d2231f")
	for sx in [-0.82, 0.82]:
		for z in [-1.5, 1.45]:
			_wheel(k, Vector3(sx, 0.36, z), 0.36)
	k.box(Vector3(0, 0.86, 0.0), Vector3(1.86, 0.9, 4.7), white)
	k.box(Vector3(0, 1.72, 0.45), Vector3(1.8, 0.9, 3.7), white)
	k.box(Vector3(0, 1.66, -1.5), Vector3(1.62, 0.66, 0.5), Color("232a33"), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.3))
	k.box(Vector3(0, 1.0, 0.0), Vector3(1.9, 0.2, 4.74), red)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.91 * s, 1.78, -0.85), Vector3(0.04, 0.5, 0.8), Color("232a33"))
		k.box(Vector3(0.91 * s, 1.72, 0.9), Vector3(0.05, 0.62, 0.2), red)
		k.box(Vector3(0.91 * s, 1.72, 0.9), Vector3(0.05, 0.2, 0.62), red)
		k.box(Vector3(0.7 * s, 0.8, -2.36), Vector3(0.34, 0.18, 0.05), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.75 * s, 0.9, 2.36), Vector3(0.24, 0.3, 0.05), Color("d8261c"), Vector2(0, 1.4))
		k.box(Vector3(0.45 * s, 2.28, -0.9), Vector3(0.6, 0.2, 0.3), Color("2f7fe0") if s > 0.0 else red, Vector2(0, 2.2))
	k.box(Vector3(0, 1.72, 2.31), Vector3(1.4, 0.5, 0.05), Color("232a33"))

## A fire engine: a cab for the crew, shutters down its sides and a ladder on the roof.
static func _fire_engine(k: MeshKit) -> void:
	var red := Color("cf2219")
	var white := Color("f3f1ea")
	var steel := Color("b9bec4")
	var glass := Color("232a33")
	for sx: float in [-0.92, 0.92]:
		for z: float in [-2.15, 1.7]:
			_wheel(k, Vector3(sx, 0.46, z), 0.46)
	k.box(Vector3(0, 0.62, 0), Vector3(2.0, 0.34, 6.5), Color("2d2f35"))
	k.box(Vector3(0, 1.55, -2.25), Vector3(2.12, 1.7, 2.0), red)
	k.box(Vector3(0, 1.5, 1.05), Vector3(2.16, 1.6, 4.4), red)
	k.box(Vector3(0, 1.98, -3.26), Vector3(1.86, 0.72, 0.05), glass)
	k.box(Vector3(0, 0.95, -3.28), Vector3(2.16, 0.3, 0.12), white)
	k.box(Vector3(0, 2.52, -2.35), Vector3(1.9, 0.12, 0.4), Color("2d2f35"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.07 * s, 2.0, -2.3), Vector3(0.04, 0.6, 1.5), glass)
		k.box(Vector3(1.09 * s, 1.12, 0), Vector3(0.04, 0.16, 6.4), white)
		for z: float in [-0.35, 1.0, 2.35]:
			k.box(Vector3(1.09 * s, 1.76, z), Vector3(0.05, 0.86, 1.1), steel)
		k.box(Vector3(0.76 * s, 1.25, -3.3), Vector3(0.36, 0.2, 0.06), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.84 * s, 1.0, 3.27), Vector3(0.26, 0.3, 0.05), Color("d8261c"), Vector2(0, 1.4))
		k.box(Vector3(0.34 * s, 2.5, 0.7), Vector3(0.09, 0.12, 5.2), steel)
	for i in 11:
		k.box(Vector3(0, 2.5, -1.7 + i * 0.48), Vector3(0.62, 0.07, 0.07), steel)
	k.box(Vector3(0, 1.6, 3.27), Vector3(1.5, 1.1, 0.05), steel)

## Honour guard in white, rifle at the shoulder.
static func _guard(k: MeshKit) -> void:
	var white := Color("f4f3ee")
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.1 * s, 0.45, 0), Vector3(0.16, 0.9, 0.19), white)
		k.box(Vector3(0.28 * s, 1.15, 0), Vector3(0.11, 0.56, 0.13), white)
	k.box(Vector3(0, 1.17, 0), Vector3(0.44, 0.62, 0.26), white)
	k.box(Vector3(0, 0.9, 0), Vector3(0.46, 0.08, 0.28), Color("6b4a2a"))
	k.box(Vector3(0, 1.6, 0), Vector3(0.22, 0.25, 0.22), SKIN)
	k.box(Vector3(0, 1.77, 0), Vector3(0.34, 0.12, 0.36), white)
	k.box(Vector3(0, 1.73, 0), Vector3(0.35, 0.05, 0.37), Color("c0392b"))
	k.box(Vector3(0.3, 1.3, -0.12), Vector3(0.05, 1.2, 0.07), Color("4a3426"))

## Petrol station staff: blue overalls, a cap, and a nozzle in the right hand.
static func _attendant(k: MeshKit) -> void:
	var blue := Color("2c5fae")
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.1 * s, 0.44, 0), Vector3(0.17, 0.88, 0.2), Color("24365c"))
	k.box(Vector3(0, 1.16, 0), Vector3(0.44, 0.62, 0.27), blue)
	k.box(Vector3(0, 1.2, 0), Vector3(0.46, 0.1, 0.29), Color("f07f2e"))
	k.box(Vector3(-0.28, 1.13, 0), Vector3(0.11, 0.56, 0.13), blue)
	k.box(Vector3(0.27, 1.22, -0.2), Vector3(0.11, 0.12, 0.5), blue)
	k.box(Vector3(0.27, 1.17, -0.5), Vector3(0.07, 0.18, 0.2), Color("26262b"))
	k.box(Vector3(0.27, 1.1, -0.66), Vector3(0.04, 0.05, 0.22), Color("b9bcc2"))
	k.box(Vector3(0, 1.6, 0), Vector3(0.22, 0.25, 0.22), SKIN)
	k.box(Vector3(0, 1.76, 0.0), Vector3(0.27, 0.13, 0.28), Color("f07f2e"))
	k.box(Vector3(0, 1.72, -0.2), Vector3(0.24, 0.04, 0.16), Color("f07f2e"))

static func _jogger(k: MeshKit) -> void:
	k.box(Vector3(0, 1.16, -0.03), Vector3(0.4, 0.56, 0.24), Color.WHITE, MeshKit.CLOTH, Basis(Vector3.RIGHT, -0.12))
	k.box(Vector3(0, 0.82, 0), Vector3(0.38, 0.22, 0.25), Color("2b3040"))
	for s in [-1.0, 1.0]:
		var knee := Vector3(0.1 * s, 0.5, -0.24 * s - 0.04)
		_bar(k, Vector3(0.1 * s, 0.78, 0), knee, 0.14, SKIN)
		_bar(k, knee, knee + Vector3(0, -0.36, 0.2), 0.11, SKIN)
		k.box(knee + Vector3(0, -0.4, 0.17), Vector3(0.12, 0.1, 0.25), Color("f2f2ee"))
		_bar(k, Vector3(0.25 * s, 1.36, 0), Vector3(0.27 * s, 1.1, 0.12 * s), 0.1, SKIN)
		_bar(k, Vector3(0.27 * s, 1.1, 0.12 * s), Vector3(0.2 * s, 1.22, 0.12 * s - 0.24), 0.09, SKIN)
	_head(k, Vector3(0, 1.6, -0.07), false)

static func _dancer(k: MeshKit) -> void:
	k.box(Vector3(0, 1.14, 0), Vector3(0.4, 0.58, 0.24), Color.WHITE, MeshKit.CLOTH)
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(0.1 * s, 0.84, 0), Vector3(0.24 * s, 0.06, 0), 0.15, Color("3a3d4b"))
		_bar(k, Vector3(0.22 * s, 1.38, 0), Vector3(0.52 * s, 1.5, -0.08), 0.1, SKIN)
		_bar(k, Vector3(0.52 * s, 1.5, -0.08), Vector3(0.42 * s, 1.86, -0.1), 0.09, SKIN)
	_head(k, Vector3(0, 1.58, 0), false)

static func _racket(k: MeshKit, paddle := false) -> void:
	k.box(Vector3(0, 1.14, 0), Vector3(0.4, 0.58, 0.24), Color.WHITE, MeshKit.CLOTH)
	k.box(Vector3(0, 0.8, 0), Vector3(0.38, 0.22, 0.25), Color("f2f2ee"))
	for s in [-1.0, 1.0]:
		_bar(k, Vector3(0.1 * s, 0.76, 0), Vector3(0.2 * s, 0.06, -0.12 * s), 0.13, SKIN)
	_bar(k, Vector3(-0.22, 1.36, 0), Vector3(-0.44, 1.1, -0.2), 0.1, SKIN)
	_bar(k, Vector3(0.22, 1.38, 0), Vector3(0.38, 1.76, -0.14), 0.1, SKIN)
	_bar(k, Vector3(0.38, 1.76, -0.14), Vector3(0.42, 2.08, -0.26), 0.035, Color("33363f"))
	k.box(Vector3(0.43, 2.18 if paddle else 2.24, -0.32), Vector3(0.2, 0.26, 0.04) if paddle else Vector3(0.24, 0.32, 0.03), Color("e2542f") if paddle else Color("e6ecee"), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.35))
	_head(k, Vector3(0, 1.58, 0), false)

## Stone bench, sometimes with someone on it. +Z looks at the view.
static func _bench(k: MeshKit) -> void:
	k.box(Vector3(0, 0.44, 0), Vector3(1.8, 0.1, 0.5), Color("b9b4a8"))
	k.box(Vector3(0, 0.76, -0.24), Vector3(1.8, 0.36, 0.08), Color("b9b4a8"))
	for x in [-0.7, 0.7]:
		k.box(Vector3(x, 0.2, 0), Vector3(0.16, 0.4, 0.44), Color("a09b8f"))
	_sitter(k, Vector3(-0.42, 0.16, -0.02), PI, false, Color.WHITE, MeshKit.CLOTH, Color("b9b4a8"))
	_sitter(k, Vector3(0.12, 0.16, -0.02), PI - 0.2, false, Color("d98a9c"), MeshKit.PLAIN, Color("b9b4a8"))

static func _angler(k: MeshKit) -> void:
	_sitter(k, Vector3(0, 0, 0), PI, true, Color.WHITE, MeshKit.CLOTH, Color("3f78c2"))
	_bar(k, Vector3(0.2, 0.62, 0.4), Vector3(0.3, 2.1, 3.0), 0.035, Color("8a6a42"))
	_bar(k, Vector3(0.3, 2.1, 3.0), Vector3(0.3, 0.1, 3.3), 0.015, Color("e6ecee"))
	k.cyl(Vector3(0.55, 0.18, 0.05), 0.16, 0.34, Color("2f8a55"), 7)

static func _net(k: MeshKit) -> void:
	for x in [-2.7, 2.7]:
		k.box(Vector3(x, 0.78, 0), Vector3(0.08, 1.56, 0.08), Color("4a4e5c"))
	for i in 5:
		k.box(Vector3(0, 0.86 + i * 0.16, 0), Vector3(5.4, 0.03, 0.02), Color("e6ecee"))
	for i in 19:
		k.box(Vector3((i - 9) * 0.3, 1.18, 0), Vector3(0.025, 0.66, 0.02), Color("d5dadd"))
	k.box(Vector3(0, 1.54, 0), Vector3(5.4, 0.07, 0.04), Color("f8f8f4"))

## Two old friends over a cờ tướng board.
static func _chess(k: MeshKit) -> void:
	k.box(Vector3(0, 0.46, 0), Vector3(0.8, 0.07, 0.74), Color("d9b77a"))
	k.box(Vector3(0, 0.22, 0), Vector3(0.4, 0.42, 0.4), Color("a09b8f"))
	for i in 9:
		k.cyl(Vector3((i % 3 - 1) * 0.2 + 0.04 * (i % 2), 0.52, (i / 3 - 1) * 0.2), 0.05, 0.04, Color("c0392b") if i % 2 else Color("2b2b30"), 7)
	_sitter(k, Vector3(-0.78, 0, 0), -PI / 2, false, Color("e8e6df"), MeshKit.PLAIN, Color("a09b8f"))
	_sitter(k, Vector3(0.78, 0, 0), PI / 2, false, Color.WHITE, MeshKit.CLOTH, Color("a09b8f"))
	k.cyl(Vector3(0.5, 0.1, 0.5), 0.05, 0.2, Color("c98f2e"), 6)

## The yellow and green machines found in every Hanoi park.
static func _gym(k: MeshKit) -> void:
	var y := Color("f0b72c")
	var g := Color("2f8a55")
	for i in 3:
		var x := (i - 1) * 2.2
		k.box(Vector3(x, 0.05, 0), Vector3(1.0, 0.1, 0.9), Color("5b5d64"))
		k.box(Vector3(x, 0.8, 0.4), Vector3(0.12, 1.6, 0.12), y)
		k.box(Vector3(x, 1.5, 0.32), Vector3(0.9, 0.08, 0.08), g)
		for s in [-1.0, 1.0]:
			_bar(k, Vector3(x + 0.35 * s, 1.5, 0.3), Vector3(x + 0.3 * s, 0.3, -0.05), 0.07, y)
			k.box(Vector3(x + 0.2 * s, 0.28, -0.05), Vector3(0.18, 0.05, 0.4), g)
	k.box(Vector3(3.2, 1.0, 0.4), Vector3(0.08, 2.0, 0.08), y)
	k.box(Vector3(3.2, 1.7, 0.4), Vector3(0.5, 0.6, 0.05), g)

static func _speaker(k: MeshKit) -> void:
	k.box(Vector3(0, 0.55, 0), Vector3(0.55, 1.1, 0.45), Color("26262a"))
	for y in [0.35, 0.8]:
		k.cyl(Vector3(0, y, 0.24), 0.18, 0.04, Color("8d9298"), 9, -1, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
	k.box(Vector3(0, 1.06, 0.23), Vector3(0.3, 0.05, 0.02), Color("35e07c"), Vector2(0, 1.6))

static func _police_moto(k: MeshKit) -> void:
	_scooter(k, Color("f2f2ee"), MeshKit.PLAIN)
	k.box(Vector3(0, 0.62, 0.42), Vector3(0.32, 0.1, 0.74), Color("2456a8"))
	k.box(Vector3(0, 0.95, 0.84), Vector3(0.42, 0.34, 0.34), Color("2456a8"))
	k.box(Vector3(0, 0.95, 1.02), Vector3(0.3, 0.12, 0.02), Color("f2f2ee"), Vector2(0, 0.6))
	k.box(Vector3(-0.12, 1.2, 0.84), Vector3(0.14, 0.14, 0.14), Color("ff3a30"), Vector2(0, 2.6))
	k.box(Vector3(0.12, 1.2, 0.84), Vector3(0.14, 0.14, 0.14), Color("3a7bff"), Vector2(0, 2.6))

static func _police_rider(k: MeshKit) -> void:
	_police_moto(k)
	_rider(k, Color("d9b45a"), MeshKit.PLAIN, Color("f6f3e8"), MeshKit.PLAIN)

## The cars of a convoy: police in white and blue, long black ones for the guests, and a van for the rest.
static func _guest(k: MeshKit, id: String) -> void:
	var col: Color = {"police": Color("f4f5f3"), "limo": Color("17181c"), "flags": Color("17181c"), "bus": Color("1d2026")}[id]
	var l: float = {"police": 2.1, "limo": 2.55, "flags": 2.55, "bus": 3.0}[id]
	var wide := 1.94 if id == "bus" else 1.74
	var trim := Color("c9ced6")
	for sx: float in [-0.5, 0.5]:
		for z: float in [-l * 0.62, l * 0.62]:
			_wheel(k, Vector3(sx * (wide - 0.14), 0.34, z), 0.34)
	k.box(Vector3(0, 0.62, 0), Vector3(wide, 0.56, l * 2.0), col)
	k.box(Vector3(0, 0.36, 0), Vector3(wide + 0.03, 0.1, l * 2.0 + 0.03), Color("2d2f35"))
	if id == "bus":
		_cabin(k, 0.9, 2.05, Vector2(-2.75, 2.95), Vector2(-2.3, 2.85), 1.9, 1.76, col, MeshKit.PLAIN)
	else:
		_cabin(k, 0.9, 1.46, Vector2(-l * 0.42, l * 0.78), Vector2(-l * 0.18, l * 0.5), 1.6, 1.34, col, MeshKit.PLAIN)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (wide * 0.5 - 0.27), 0.7, -l - 0.01), Vector3(0.36, 0.15, 0.05), Color("fff6d8"), Vector2(0, 0.8))
		k.box(Vector3(s * (wide * 0.5 - 0.25), 0.72, l + 0.01), Vector3(0.36, 0.14, 0.05), Color("d8281e"), Vector2(0, 0.6))
		if id == "police":
			k.box(Vector3(s * (wide * 0.5 + 0.01), 0.68, 0), Vector3(0.03, 0.2, l * 2.0 - 0.3), Color("1f5fc4"))
		elif id != "bus":
			k.box(Vector3(s * (wide * 0.5 + 0.01), 0.88, 0), Vector3(0.03, 0.04, l * 1.9), trim)
		if id == "flags":
			var at := Vector3(s * (wide * 0.5 - 0.08), 0.9, -l + 0.35)
			k.box(at + Vector3(0, 0.25, 0), Vector3(0.03, 0.5, 0.03), trim)
			k.box(at + Vector3(0, 0.4, 0.2), Vector3(0.03, 0.25, 0.38), Color("da251d"), Vector2(0, 0.2))
			k.star(at + Vector3(0, 0.4, 0.2), 0.09, 0.05, Color("ffdf2b"), Vector2(0, 0.3), Basis(Vector3.UP, PI / 2))
	k.box(Vector3(0, 0.66, -l - 0.01), Vector3(0.8, 0.2, 0.05), trim if id != "police" else Color("2d2f35"))
	if id == "police":
		k.box(Vector3(0, 1.53, 0.1), Vector3(1.0, 0.07, 0.24), Color("2d2f35"))

static func _police(k: MeshKit) -> void:
	var tan_c := Color("d9b45a")
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.11 * s, 0.42, 0), Vector3(0.17, 0.84, 0.2), tan_c)
		k.box(Vector3(0.3 * s, 1.15, 0), Vector3(0.12, 0.58, 0.14), tan_c)
	k.box(Vector3(0, 1.14, 0), Vector3(0.46, 0.64, 0.28), tan_c)
	k.box(Vector3(0, 0.88, 0), Vector3(0.48, 0.08, 0.3), Color("f2f2ee"))
	k.box(Vector3(0, 1.58, 0), Vector3(0.23, 0.26, 0.23), Color("dba47c"))
	k.box(Vector3(0, 1.76, 0), Vector3(0.38, 0.14, 0.4), Color("f3ecd8"))
	k.box(Vector3(0.38, 1.2, -0.3), Vector3(0.07, 0.07, 0.6), Color("f4f4f4"), Vector2(0, 0.6))

static func _tree(k: MeshKit) -> void:
	k.cyl(Vector3(0, 1.9, 0), 0.26, 3.8, Color("6b5a48"), 6, 0.17)
	k.blob(Vector3(0, 5.0, 0), Vector3(2.5, 1.7, 2.5), Color.WHITE, 7, 4, MeshKit.PAINT)
	k.blob(Vector3(1.2, 6.0, 0.6), Vector3(1.7, 1.3, 1.7), Color.WHITE, 6, 4, MeshKit.PAINT)
	k.blob(Vector3(-1.0, 5.9, -0.7), Vector3(1.8, 1.4, 1.6), Color.WHITE, 6, 4, MeshKit.PAINT)
	k.cyl(Vector3(0, 0.5, 0), 0.29, 1.0, Color("e4e0d4"), 6)

static func _willow(k: MeshKit) -> void:
	k.cyl(Vector3(0, 1.6, 0), 0.24, 3.2, Color("5c5040"), 6, 0.14, MeshKit.PLAIN, Basis(Vector3.BACK, 0.2))
	k.blob(Vector3(-0.4, 4.1, 0), Vector3(2.3, 1.2, 2.3), Color("7fa04b"), 7, 4)
	for i in 9:
		var a := TAU * i / 9.0
		k.box(Vector3(-0.4 + cos(a) * 2.0, 2.9, sin(a) * 2.0), Vector3(0.4, 2.3, 0.4), Color("8fb158"))

static func _stools(k: MeshKit) -> void:
	k.box(Vector3(0, 0.4, 0), Vector3(0.6, 0.06, 0.6), Color("3f78c2"))
	k.box(Vector3(0, 0.2, 0), Vector3(0.4, 0.4, 0.4), Color("32619f"))
	for p in [Vector3(0.65, 0.16, 0.1), Vector3(-0.65, 0.16, -0.1), Vector3(0.1, 0.16, 0.65)]:
		k.box(p, Vector3(0.3, 0.32, 0.3), Color("d8392f"))
	k.cyl(Vector3(0.1, 0.52, 0), 0.08, 0.2, Color("d9c27a"), 5)
	# someone sipping iced tea
	k.box(Vector3(-0.65, 0.62, -0.1), Vector3(0.3, 0.55, 0.4), Color.WHITE, MeshKit.CLOTH)
	k.box(Vector3(-0.38, 0.4, -0.1), Vector3(0.45, 0.16, 0.34), Color("353846"))
	k.box(Vector3(-0.62, 1.02, -0.1), Vector3(0.22, 0.25, 0.22), Color("dba47c"))
	k.box(Vector3(-0.65, 1.16, -0.1), Vector3(0.27, 0.11, 0.26), Color("241f1f"))

static func _vendor(k: MeshKit) -> void:
	_person(k, true)
	k.box(Vector3(0.2, 1.42, 0), Vector3(0.07, 0.05, 2.1), Color("a9834c"))
	for z in [-1.0, 1.0]:
		k.box(Vector3(0.2, 0.92, z), Vector3(0.03, 1.0, 0.03), Color("7a623f"))
		k.cyl(Vector3(0.2, 0.36, z), 0.26, 0.22, Color("b89055"), 7, 0.36)
		k.blob(Vector3(0.2, 0.5, z), Vector3(0.3, 0.2, 0.3), Color("ef8d2c") if z > 0 else Color("7dbb45"), 6, 3)

# ------------------------------------------------ pedal power and street trade
const SKIN := Color("dba47c")
const STRAW := Color("e2cd8f")
const TROUSERS := Color("31343f")

static func _spokes(k: MeshKit, at: Vector3, r: float) -> void:
	var rot := Basis(Vector3.BACK, PI / 2)
	k.cyl(at, r, 0.05, Color("232327"), 10, -1, MeshKit.PLAIN, rot)
	k.cyl(at, r * 0.82, 0.06, Color("b9bcc2"), 10, -1, MeshKit.PLAIN, rot)
	k.cyl(at, r * 0.16, 0.12, Color("5b5d64"), 5, -1, MeshKit.PLAIN, rot)

## A thin bar between two points.
static func _bar(k: MeshKit, a: Vector3, b: Vector3, w: float, col: Color, tag := MeshKit.PLAIN) -> void:
	var d := b - a
	var up := Vector3.RIGHT if absf(d.normalized().y) > 0.95 else Vector3.UP
	k.box((a + b) * 0.5, Vector3(w, w, d.length()), col, tag, Basis.looking_at(d.normalized(), up))

static func _head(k: MeshKit, at: Vector3, cone: bool) -> void:
	k.box(at, Vector3(0.22, 0.25, 0.23), SKIN)
	if cone:
		k.cyl(at + Vector3(0, 0.21, 0), 0.4, 0.28, STRAW, 8, 0.02)
	else:
		k.box(at + Vector3(0, 0.13, 0.02), Vector3(0.26, 0.13, 0.28), Color("201c1c"))

## Someone on a low plastic stool, facing `yaw` (0 = -Z).
static func _sitter(k: MeshKit, at: Vector3, yaw: float, cone: bool, shirt := Color.WHITE, tag := MeshKit.CLOTH, stool := Color("d8392f")) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, yaw), at)
	k.box(Vector3(0, 0.15, 0), Vector3(0.32, 0.3, 0.32), stool)
	k.box(Vector3(0, 0.62, 0.02), Vector3(0.4, 0.56, 0.26), shirt, tag)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.11 * s, 0.42, -0.24), Vector3(0.15, 0.15, 0.46), TROUSERS)
		k.box(Vector3(0.11 * s, 0.2, -0.44), Vector3(0.13, 0.4, 0.13), TROUSERS)
		k.box(Vector3(0.24 * s, 0.62, -0.18), Vector3(0.1, 0.1, 0.42), SKIN)
	_head(k, Vector3(0, 1.04, 0), cone)
	k.xf = was

static func _stander(k: MeshKit, at: Vector3, yaw: float, cone := true) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, yaw), at)
	_person(k, cone)
	k.xf = was

static func _parasol(k: MeshKit, at: Vector3, r := 1.15, tall := 2.25) -> void:
	k.box(at + Vector3(0, tall * 0.5, 0), Vector3(0.05, tall, 0.05), Color("c9ccd0"))
	k.cyl(at + Vector3(0, tall, 0), r, 0.42, Color.WHITE, 8, 0.04, MeshKit.PAINT)
	k.cyl(at + Vector3(0, tall - 0.24, 0), r * 1.01, 0.09, Color("f3ead2"), 8)

static func _bulb(k: MeshKit, at: Vector3) -> void:
	k.box(at, Vector3(0.13, 0.17, 0.13), Color("ffe2a0"), Vector2(0, 1.8))

static func _bicycle_frame(k: MeshKit) -> void:
	var back := Vector3(0, 0.35, 0.52)
	var front := Vector3(0, 0.35, -0.55)
	var crank := Vector3(0, 0.36, 0.06)
	var saddle := Vector3(0, 0.86, 0.24)
	var neck := Vector3(0, 0.86, -0.36)
	_spokes(k, back, 0.35)
	_spokes(k, front, 0.35)
	for l in [[back, crank], [back, saddle], [crank, saddle], [crank, neck], [saddle, neck], [neck, front]]:
		_bar(k, l[0], l[1], 0.055, Color.WHITE, MeshKit.PAINT)
	k.box(saddle + Vector3(0, 0.07, 0.02), Vector3(0.17, 0.07, 0.28), Color("26242a"))
	_bar(k, neck, neck + Vector3(0, 0.22, 0.03), 0.05, Color("b9bcc2"))
	k.box(neck + Vector3(0, 0.22, 0.06), Vector3(0.56, 0.05, 0.05), Color("b9bcc2"))
	k.box(neck + Vector3(0, 0.02, -0.24), Vector3(0.34, 0.24, 0.26), Color("a08a62")) # wicker basket
	k.box(Vector3(0, 0.74, 0.58), Vector3(0.18, 0.04, 0.44), Color("5b5d64"))
	k.box(Vector3(0, 0.62, 0.86), Vector3(0.1, 0.07, 0.04), Color("d8261c"), Vector2(0, 0.7))

static func _cyclist(k: MeshKit, at: Vector3, cone: bool, shirt := Color.WHITE, tag := MeshKit.CLOTH) -> void:
	k.box(at + Vector3(0, 0.36, -0.03), Vector3(0.38, 0.56, 0.25), shirt, tag, Basis(Vector3.RIGHT, -0.12))
	for s in [-1.0, 1.0]: # one knee up, one leg down
		var knee := at + Vector3(0.12 * s, 0.02 + 0.07 * s, -0.36)
		_bar(k, at + Vector3(0.1 * s, 0.08, 0.0), knee, 0.14, TROUSERS)
		_bar(k, knee, at + Vector3(0.12 * s, -0.42 + 0.14 * s, -0.2), 0.11, TROUSERS)
		_bar(k, at + Vector3(0.22 * s, 0.54, -0.06), at + Vector3(0.24 * s, 0.24, -0.52), 0.1, SKIN)
	_head(k, at + Vector3(0, 0.78, -0.08), cone)

static func _flowers(k: MeshKit, at: Vector3, r: float) -> void:
	var cols := [Color("e8486f"), Color("f6d13c"), Color("f4f0ea"), Color("d86ad0"), Color("ef7f34")]
	k.blob(at - Vector3(0, r * 0.25, 0), Vector3(r, r * 0.6, r), Color("4f8a3e"), 7, 4)
	for i in 11:
		var a := i * 2.4
		var d := r * (0.25 + 0.65 * fmod(i * 0.37, 1.0))
		k.box(at + Vector3(cos(a) * d, r * 0.42 - d * 0.25, sin(a) * d), Vector3.ONE * r * 0.36, cols[i % 5], MeshKit.PLAIN, Basis(Vector3.UP, a))

static func _bicycle(k: MeshKit, flowers: bool) -> void:
	_bicycle_frame(k)
	_cyclist(k, Vector3(0, 0.94, 0.22), flowers)
	if flowers: # dawn flower seller with a bed of blooms over the back wheel
		k.box(Vector3(0, 0.84, 0.7), Vector3(0.95, 0.1, 0.62), Color("8a6a42"))
		_flowers(k, Vector3(0.24, 1.02, 0.72), 0.42)
		_flowers(k, Vector3(-0.26, 1.0, 0.72), 0.42)
	else:
		k.box(Vector3(0, 0.93, -0.6), Vector3(0.26, 0.14, 0.2), Color("7dbb45"))

## Xích lô: passengers ride up front under a hood, the driver pedals behind.
static func _xich_lo(k: MeshKit) -> void:
	var chrome := Color("c3c7cd")
	var red := Color("a8242a")
	for s in [-1.0, 1.0]:
		_spokes(k, Vector3(0.5 * s, 0.34, -0.62), 0.34)
		k.box(Vector3(0.5 * s, 0.73, -0.62), Vector3(0.12, 0.05, 0.62), chrome)
		_bar(k, Vector3(0.36 * s, 0.4, -0.2), Vector3(0.08 * s, 0.4, 0.98), 0.06, chrome)
		k.box(Vector3(0.42 * s, 0.86, -0.42), Vector3(0.09, 0.3, 0.72), red)
		_bar(k, Vector3(0.46 * s, 0.95, -0.1), Vector3(0.46 * s, 1.92, -0.06), 0.04, chrome)
	_spokes(k, Vector3(0, 0.36, 0.95), 0.36)
	k.box(Vector3(0, 0.5, -0.42), Vector3(0.8, 0.16, 0.78), red)
	k.box(Vector3(0, 0.61, -0.44), Vector3(0.72, 0.09, 0.68), Color("d9b13c"))
	k.box(Vector3(0, 1.02, -0.06), Vector3(0.82, 0.78, 0.12), red, MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.14))
	k.box(Vector3(0, 0.3, -1.05), Vector3(0.62, 0.05, 0.46), Color("8a6a42"))
	# folding hood with a yellow fringe
	k.box(Vector3(0, 2.0, -0.42), Vector3(1.04, 0.08, 0.96), Color.WHITE, MeshKit.PAINT)
	k.box(Vector3(0, 1.8, 0.08), Vector3(1.04, 0.42, 0.08), Color.WHITE, MeshKit.PAINT, Basis(Vector3.RIGHT, 0.3))
	k.box(Vector3(0, 1.92, -0.91), Vector3(1.04, 0.14, 0.03), Color("e9c84a"))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.52 * s, 1.92, -0.42), Vector3(0.03, 0.14, 0.96), Color("e9c84a"))
	# a visitor taking pictures
	k.box(Vector3(0, 0.98, -0.24), Vector3(0.4, 0.56, 0.26), Color("f1efe6"))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.12 * s, 0.72, -0.52), Vector3(0.15, 0.15, 0.5), Color("b9a57c"))
		k.box(Vector3(0.12 * s, 0.5, -0.78), Vector3(0.12, 0.42, 0.12), SKIN)
		_bar(k, Vector3(0.22 * s, 1.14, -0.26), Vector3(0.08 * s, 1.3, -0.5), 0.09, SKIN)
	k.box(Vector3(0, 1.4, -0.24), Vector3(0.22, 0.25, 0.23), Color("eec2a2"))
	k.box(Vector3(0, 1.53, -0.22), Vector3(0.26, 0.12, 0.28), Color("c98f3f"))
	k.box(Vector3(0, 1.34, -0.55), Vector3(0.17, 0.12, 0.1), Color("1c1c20"))
	# frame, saddle and driver
	_bar(k, Vector3(0, 0.4, 0.95), Vector3(0, 0.98, 0.78), 0.06, chrome)
	_bar(k, Vector3(0, 0.42, 0.1), Vector3(0, 0.98, 0.78), 0.06, chrome)
	k.box(Vector3(0, 1.04, 0.8), Vector3(0.2, 0.08, 0.3), Color("26242a"))
	k.box(Vector3(0, 1.32, 0.26), Vector3(0.7, 0.05, 0.05), chrome)
	_cyclist(k, Vector3(0, 1.08, 0.8), true, Color("4a6a8a"), MeshKit.PLAIN)

## Trà đá: iced tea, peanut sweets and gossip on ankle-high stools. +Z faces the road.
static func _tra_da(k: MeshKit) -> void:
	_parasol(k, Vector3(0.1, 0, -0.35), 1.3, 2.3)
	k.box(Vector3(0, 0.4, 0), Vector3(1.0, 0.06, 0.56), Color("8a6a42"))
	for x in [-0.42, 0.42]:
		k.box(Vector3(x, 0.19, 0), Vector3(0.07, 0.38, 0.46), Color("6b5236"))
	for i in 3: # jars of sweets, candy and sunflower seeds
		k.cyl(Vector3(-0.36 + i * 0.2, 0.55, -0.12), 0.085, 0.24, [Color("e0a24a"), Color("d8574a"), Color("e9e0c4")][i], 7)
		k.cyl(Vector3(-0.36 + i * 0.2, 0.69, -0.12), 0.09, 0.05, Color("c0392b"), 7)
	for i in 5: # glasses of tea
		k.cyl(Vector3(-0.36 + i * 0.13, 0.49, 0.14), 0.042, 0.13, Color("c98f2e"), 6)
	k.cyl(Vector3(0.32, 0.57, 0.02), 0.12, 0.28, Color("7a4a2c"), 8, 0.09) # teapot in its basket
	k.box(Vector3(0.47, 0.6, 0.02), Vector3(0.14, 0.05, 0.05), Color("7a4a2c"))
	k.box(Vector3(0.82, 0.24, -0.3), Vector3(0.48, 0.44, 0.38), Color("2f74c0")) # ice box
	k.box(Vector3(0.82, 0.49, -0.3), Vector3(0.52, 0.07, 0.42), Color("f2f4f5"))
	_bar(k, Vector3(-0.62, 0.05, -0.1), Vector3(-0.7, 0.72, -0.22), 0.09, Color("b08d4c")) # điếu cày
	_bulb(k, Vector3(0.1, 1.85, -0.2))
	_sitter(k, Vector3(0.1, 0, -0.62), PI, true, Color("8a4a6a"), MeshKit.PLAIN, Color("3f78c2"))
	_sitter(k, Vector3(-0.95, 0, 0.1), -PI / 2 - 0.2, false)
	_sitter(k, Vector3(0.05, 0, 0.72), 0.0, false, Color("e8e6df"), MeshKit.PLAIN, Color("3f78c2"))
	k.box(Vector3(0.72, 0.15, 0.55), Vector3(0.32, 0.3, 0.32), Color("d8392f"))
	k.box(Vector3(-0.68, 0.15, 0.72), Vector3(0.32, 0.3, 0.32), Color("3f78c2"))

static func _cart(k: MeshKit, col: Color) -> void:
	k.box(Vector3(0, 0.62, 0), Vector3(1.5, 0.5, 0.72), col)
	k.box(Vector3(0, 0.89, 0), Vector3(1.6, 0.06, 0.82), Color("c9ccd0"))
	for x in [-0.55, 0.55]:
		for z in [-0.38, 0.38]:
			_spokes(k, Vector3(x, 0.22, z), 0.22)
	_bar(k, Vector3(-0.75, 0.82, 0), Vector3(-1.08, 0.94, 0), 0.05, Color("9aa0a6"))

static func _banh_mi(k: MeshKit) -> void:
	_cart(k, Color("d8b13f"))
	k.box(Vector3(0.15, 1.16, 0), Vector3(1.1, 0.5, 0.6), Color("b9d3da"))
	k.box(Vector3(0.15, 1.43, 0), Vector3(1.16, 0.05, 0.66), Color("c0392b"))
	for i in 5:
		k.blob(Vector3(-0.22 + i * 0.18, 1.06, 0.31), Vector3(0.075, 0.075, 0.13), Color("d9964a"), 6, 4)
	for i in 6: # a pyramid of loaves on top
		k.blob(Vector3(-0.05 + (i % 3) * 0.2 + (0.1 if i > 2 else 0.0), 1.52 + (0.12 if i > 2 else 0.0), 0), Vector3(0.09, 0.085, 0.24), Color("d08a3c"), 6, 4)
	_parasol(k, Vector3(-0.55, 0, -0.3), 1.15, 2.4)
	_bulb(k, Vector3(-0.3, 1.75, 0.1))
	_stander(k, Vector3(0.1, 0, -0.72), PI)

## A roof sloping down to the road on four poles. Striped canvas, or one plain sheet of tarpaulin.
static func _awning(k: MeshKit, half: float, stripes: int) -> void:
	for x in [-half, half]:
		_bar(k, Vector3(x, 0, -0.76), Vector3(x, 2.62, -0.76), 0.05, Color("9aa0a6"))
		_bar(k, Vector3(x, 0, 0.5), Vector3(x, 2.2, 0.5), 0.05, Color("9aa0a6"))
	var tilt := Basis(Vector3.RIGHT, 0.33)
	var w := 2.0 * (half + 0.08) / stripes
	for i in stripes:
		var x := -half - 0.08 + w * (i + 0.5)
		var tag := MeshKit.PAINT if i % 2 == 0 else MeshKit.PLAIN
		k.box(Vector3(x, 2.4, -0.13), Vector3(w, 0.04, 1.42), Color("f3ead2"), tag, tilt)
		k.box(Vector3(x, 2.1, 0.54), Vector3(w, 0.2, 0.03), Color("f3ead2"), tag)

static func _low_table(k: MeshKit, at: Vector3, w: float, d: float, col: Color) -> void:
	k.box(at + Vector3(0, 0.42, 0), Vector3(w, 0.05, d), col)
	for x in [-1.0, 1.0]:
		k.box(at + Vector3(x * (w * 0.5 - 0.06), 0.2, 0), Vector3(0.05, 0.4, d * 0.8), col.darkened(0.25))

static func _stool(k: MeshKit, at: Vector3, col: Color) -> void:
	k.box(at + Vector3(0, 0.15, 0), Vector3(0.3, 0.3, 0.3), col)

## Bánh mì stand: a long glass counter, a hot plate and a hill of loaves. +Z faces the road.
static func _banh_mi_stand(k: MeshKit) -> void:
	k.box(Vector3(-0.2, 0.45, 0.05), Vector3(2.0, 0.9, 0.62), Color("c0392b"))
	k.box(Vector3(-0.2, 0.6, 0.37), Vector3(1.9, 0.12, 0.02), Color("f6d13c"))
	k.box(Vector3(-0.2, 0.92, 0.05), Vector3(2.1, 0.05, 0.72), Color("d5d9dd"))
	k.box(Vector3(-0.6, 1.15, -0.02), Vector3(1.1, 0.42, 0.42), Color("b9d3da")) # glass case of fillings
	k.box(Vector3(-0.6, 1.38, -0.02), Vector3(1.16, 0.04, 0.5), Color("e9ecef"))
	var filling := [Color("b5533a"), Color("e8b0a0"), Color("6fae3f"), Color("ef8d2c"), Color("8a4a2c")]
	for i in 5: # chả, pâté, herbs, pickled carrot, char siu
		k.box(Vector3(-1.02 + i * 0.21, 1.0, 0.24), Vector3(0.17, 0.09, 0.1), Color("d5d9dd"))
		k.blob(Vector3(-1.02 + i * 0.21, 1.06, 0.24), Vector3(0.075, 0.05, 0.06), filling[i], 6, 3)
	for i in 11: # loaves heaped on the case
		var row := 0 if i < 5 else (1 if i < 9 else 2)
		var n: int = i - [0, 5, 9][row]
		k.blob(Vector3(-1.0 + n * 0.2 + row * 0.1, 1.46 + row * 0.12, 0), Vector3(0.09, 0.08, 0.23), Color("d08a3c") if i % 3 else Color("e0a352"), 6, 4)
	k.cyl(Vector3(0.35, 0.98, 0.08), 0.24, 0.07, Color("26262a"), 9) # eggs on the hot plate
	k.cyl(Vector3(0.3, 1.03, 0.12), 0.1, 0.02, Color("f7f4ea"), 7)
	k.blob(Vector3(0.3, 1.05, 0.12), Vector3(0.04, 0.03, 0.04), Color("f0b429"), 5, 3)
	for i in 3: # chilli sauce, soy, mayonnaise
		k.cyl(Vector3(0.62 + i * 0.09, 1.05, -0.12), 0.035, 0.22, [Color("d8392f"), Color("3a2418"), Color("f3ead2")][i], 5)
	_awning(k, 1.28, 9)
	_bulb(k, Vector3(-0.2, 1.95, 0.1))
	_stander(k, Vector3(-0.1, 0, -0.55), PI)
	_stander(k, Vector3(1.12, 0, 0.12), PI / 2, false)
	k.blob(Vector3(0.8, 1.12, 0.06), Vector3(0.18, 0.07, 0.07), Color("d9964a"), 6, 4)

## Pavement café: everyone sits in a row and watches the traffic. +Z faces the road.
static func _cafe(k: MeshKit) -> void:
	k.box(Vector3(-1.8, 0.45, 0.1), Vector3(0.85, 0.9, 0.5), Color("6e4a2e"))
	k.box(Vector3(-1.8, 0.92, 0.1), Vector3(0.95, 0.05, 0.6), Color("b98a55"))
	for i in 3: # drip filters over glasses
		k.cyl(Vector3(-2.08 + i * 0.17, 1.0, 0.24), 0.045, 0.11, Color("3a2013"), 6)
		k.cyl(Vector3(-2.08 + i * 0.17, 1.09, 0.24), 0.06, 0.08, Color("c9ccd0"), 6)
	for i in 3: # jars of beans
		k.cyl(Vector3(-2.08 + i * 0.2, 1.06, -0.03), 0.08, 0.24, [Color("4a2a18"), Color("6b3d20"), Color("2c1a10")][i], 7)
		k.cyl(Vector3(-2.08 + i * 0.2, 1.2, -0.03), 0.085, 0.04, Color("d9c27a"), 7)
	k.cyl(Vector3(-1.5, 1.1, 0.05), 0.09, 0.32, Color("c8322d"), 7) # hot water flask
	_stander(k, Vector3(-1.8, 0, -0.52), PI, false)
	var red := Color("d8392f")
	var blue := Color("3f78c2")
	for t in 2:
		var x := -0.45 + t * 1.6
		_low_table(k, Vector3(x, 0, 0.38), 0.7, 0.36, Color("8a5a34"))
		for j in 3: # iced coffee, milk coffee, egg coffee
			var at := Vector3(x - 0.2 + j * 0.2, 0.5, 0.36 + 0.06 * (j % 2))
			k.cyl(at, 0.045, 0.12, Color("4a2817"), 6)
			k.cyl(at + Vector3(0, 0.07, 0), 0.047, 0.03, [Color("c9a27a"), Color("e9d9bd"), Color("f2cf63")][j], 6)
		_sitter(k, Vector3(x - 0.34, 0, -0.32), PI + 0.12, false, Color.WHITE if t == 0 else Color("e8e6df"), MeshKit.CLOTH if t == 0 else MeshKit.PLAIN, red if t == 0 else blue)
		if t == 0:
			_sitter(k, Vector3(x + 0.36, 0, -0.32), PI - 0.15, false, Color("d98a9c"), MeshKit.PLAIN, blue)
		else:
			_stool(k, Vector3(x + 0.36, 0, -0.32), red)
	_sitter(k, Vector3(1.98, 0, -0.3), PI + 0.35, false, Color("3d5a7a"), MeshKit.PLAIN, red)
	k.box(Vector3(1.86, 0.72, 0.1), Vector3(0.4, 0.28, 0.02), Color("e9e4d4")) # the morning paper
	_awning(k, 2.24, 14)
	for x in [-1.5, -0.1, 1.3]:
		_bulb(k, Vector3(x, 1.98, 0.3))

## Phở vỉa hè: stock pot on coals, beef in the glass case, bowls on low tables. +Z faces the road.
static func _pho(k: MeshKit) -> void:
	k.cyl(Vector3(-1.62, 0.2, 0.15), 0.3, 0.4, Color("7a5a48"), 9)
	k.box(Vector3(-1.62, 0.16, 0.44), Vector3(0.2, 0.14, 0.04), Color("ff7a2a"), Vector2(0, 1.2)) # coals
	k.cyl(Vector3(-1.62, 0.66, 0.15), 0.34, 0.54, Color("c3c8cd"), 10)
	k.cyl(Vector3(-1.62, 0.94, 0.15), 0.36, 0.04, Color("e6e9ec"), 10)
	k.cyl(Vector3(-1.62, 0.96, 0.15), 0.29, 0.02, Color("a8743a"), 10) # broth
	_bar(k, Vector3(-1.55, 0.9, 0.1), Vector3(-1.38, 1.3, -0.08), 0.04, Color("8d9298")) # ladle
	k.box(Vector3(-0.78, 0.38, 0.1), Vector3(0.95, 0.76, 0.5), Color("dfe3e6"))
	k.box(Vector3(-0.78, 0.78, 0.1), Vector3(1.0, 0.05, 0.56), Color("b7bcc1"))
	k.box(Vector3(-0.78, 1.06, -0.02), Vector3(0.9, 0.5, 0.26), Color("bcd6dc"))
	k.box(Vector3(-0.78, 1.33, 0.03), Vector3(0.96, 0.04, 0.4), Color("c0392b"))
	for i in 4: # brisket, flank and a poached chicken on hooks
		k.box(Vector3(-1.1 + i * 0.2, 1.15, 0.14), Vector3(0.12, 0.26, 0.06), [Color("8f3a2c"), Color("a8523c"), Color("e3b55a"), Color("7d2f25")][i])
	k.blob(Vector3(-1.05, 0.86, 0.26), Vector3(0.16, 0.08, 0.1), Color("f7f4ea"), 7, 3) # noodles
	k.blob(Vector3(-0.72, 0.85, 0.26), Vector3(0.12, 0.07, 0.09), Color("5fa03a"), 7, 3) # spring onion
	for i in 4: # bowls waiting
		k.cyl(Vector3(-0.44, 0.83 + i * 0.05, 0.25), 0.08, 0.045, Color("f4f6f8") if i % 2 else Color("6f93c4"), 8, 0.11)
	_stander(k, Vector3(-1.15, 0, -0.52), PI)
	_low_table(k, Vector3(0.95, 0, 0), 1.7, 0.42, Color("b9bfc5"))
	for i in 5:
		var at := Vector3(0.32 + i * 0.33, 0.48, -0.1 if i % 2 == 0 else 0.1)
		if i == 2: # chilli, lime, vinegar and chopsticks in the middle
			k.cyl(Vector3(0.93, 0.54, 0), 0.04, 0.2, Color("d8392f"), 6)
			k.cyl(Vector3(1.03, 0.52, 0.05), 0.045, 0.16, Color("c9a24a"), 6)
			k.cyl(Vector3(0.98, 0.46, -0.13), 0.09, 0.03, Color("7dbb45"), 7)
			k.box(Vector3(1.05, 0.58, -0.08), Vector3(0.07, 0.28, 0.07), Color("a06a3a"))
			continue
		k.cyl(at, 0.07, 0.08, Color("f4f6f8"), 8, 0.12)
		k.cyl(at + Vector3(0, 0.045, 0), 0.1, 0.01, Color("c08a4a"), 8)
		k.box(at + Vector3(0.02, 0.055, 0.01), Vector3(0.08, 0.02, 0.06), Color("5fa03a"))
	var red := Color("d8392f")
	var blue := Color("3f78c2")
	_sitter(k, Vector3(0.32, 0, -0.56), PI, false, Color("e8e6df"), MeshKit.PLAIN, blue)
	_sitter(k, Vector3(0.98, 0, -0.56), PI, false, Color.WHITE, MeshKit.CLOTH, red)
	_sitter(k, Vector3(1.64, 0, -0.56), PI, true, Color("8a4a6a"), MeshKit.PLAIN, blue)
	_sitter(k, Vector3(0.65, 0, 0.58), 0.0, false, Color("4f7a5a"), MeshKit.PLAIN, red)
	_sitter(k, Vector3(1.31, 0, 0.58), 0.0, false, Color("3d4a6a"), MeshKit.PLAIN, blue)
	_stool(k, Vector3(1.88, 0, 0.5), red)
	_awning(k, 2.04, 1)
	_bulb(k, Vector3(-0.8, 1.95, 0.25))
	_bulb(k, Vector3(1.0, 1.95, 0.1))

## A family's boat: a flat hull with a hooped bamboo cabin. Bow is -Z, waterline y = 0.
static func _sampan(k: MeshKit) -> void:
	var wood := Color("5f4630")
	k.box(Vector3(0, 0.1, 0), Vector3(1.5, 0.5, 4.2), wood)
	k.box(Vector3(0, 0.25, -2.5), Vector3(1.1, 0.4, 1.0), wood.lightened(0.05), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.25))
	k.box(Vector3(0, 0.25, 2.5), Vector3(1.2, 0.4, 0.9), wood.lightened(0.05), MeshKit.PLAIN, Basis(Vector3.RIGHT, -0.25))
	k.box(Vector3(0, 0.37, 0), Vector3(1.3, 0.05, 4.0), Color("8a6a42"))
	var mat := Color("a48a5a")
	for f in [-1.0, 1.0]:
		k.box(Vector3(0.64 * f, 0.75, 0.3), Vector3(0.06, 0.75, 2.2), mat)
		k.box(Vector3(0.38 * f, 1.25, 0.3), Vector3(0.68, 0.06, 2.3), mat.darkened(0.08), MeshKit.PLAIN, Basis(Vector3.BACK, -0.5 * f))
	k.box(Vector3(0.2, 0.55, -1.5), Vector3(0.5, 0.3, 0.4), Color("3f78c2"))
	k.box(Vector3(-0.5, 0.95, 2.3), Vector3(0.06, 0.06, 2.8), Color("a68f58"), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.4))

## Tall grass and reeds from the water's edge.
static func _reeds(k: MeshKit) -> void:
	for i in 9:
		var a := i * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * (0.15 + 0.08 * i)
		var tip := foot * 1.9 + Vector3(0, 1.1 + 0.17 * ((i * 5) % 7), 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.09
		var col := [Color("6f9a3c"), Color("88ab48"), Color("5a8436")][i % 3] as Color
		k.tri(foot - side, foot + side, tip, Vector3(cos(a), 0.6, sin(a)).normalized(), col)
		k.tri(foot + side, foot - side, tip, Vector3(-cos(a), 0.6, -sin(a)).normalized(), col)
		if i % 3 == 0: # a pale plume
			k.box(tip, Vector3(0.09, 0.4, 0.09), Color("d8c79a"))

## A banana clump, the first thing anyone plants on river silt.
static func _banana(k: MeshKit) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		var at := Vector3(cos(a), 0, sin(a)) * 0.3
		var tall := 1.6 + 0.35 * i
		k.cyl(at + Vector3(0, tall * 0.5, 0), 0.12, tall, Color("8a9a55"), 6, 0.08)
		for j in 5:
			var turn := Basis(Vector3.UP, a + TAU * j / 5.0)
			var bend := turn * Basis(Vector3.RIGHT, 0.45 if j % 2 else 0.05)
			k.box(at + Vector3(0, tall, 0) + bend * Vector3(0, 0.05, 0.75), Vector3(0.4, 0.04, 1.5), [Color("5f9a3a"), Color("4f8a34"), Color("79ab48")][(i + j) % 3], MeshKit.PLAIN, bend)

## A moulded plastic chair with a back, facing `yaw` (0 = -Z).
static func _chair(k: MeshKit, at: Vector3, yaw: float, col: Color) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, yaw), at)
	k.box(Vector3(0, 0.36, 0), Vector3(0.36, 0.05, 0.36), col)
	k.box(Vector3(0, 0.6, 0.17), Vector3(0.36, 0.44, 0.04), col)
	for x in [-0.15, 0.15]:
		for z in [-0.15, 0.15]:
			k.box(Vector3(x, 0.18, z), Vector3(0.04, 0.36, 0.04), col.darkened(0.15))
	k.xf = was

static func _glasses(k: MeshKit, at: Vector3, cols: Array) -> void:
	for i in cols.size():
		k.cyl(at + Vector3(i * 0.13 - 0.065 * (cols.size() - 1), 0.06, 0.05 * (i % 2)), 0.042, 0.12, cols[i], 6)

# The alley versions are under 0.75 m deep, so a lane stays open. +Z faces the road.

## Alley café: a wall of stools with coffee between them.
static func _alley_cafe(k: MeshKit) -> void:
	var red := Color("d8392f")
	var blue := Color("3f78c2")
	_sitter(k, Vector3(-1.42, 0, -0.14), PI + 0.1, false, Color.WHITE, MeshKit.CLOTH, blue)
	_low_table(k, Vector3(-0.95, 0, 0.05), 0.4, 0.4, Color("8a5a34"))
	_glasses(k, Vector3(-0.95, 0.445, 0.05), [Color("4a2817"), Color("c9a27a")])
	_sitter(k, Vector3(-0.48, 0, -0.14), PI - 0.15, false, Color("d98a9c"), MeshKit.PLAIN, red)
	_sitter(k, Vector3(0.12, 0, -0.14), PI + 0.1, true, Color("5d7f9a"), MeshKit.PLAIN, blue)
	_low_table(k, Vector3(0.6, 0, 0.05), 0.4, 0.4, Color("8a5a34"))
	_glasses(k, Vector3(0.6, 0.445, 0.05), [Color("f2cf63"), Color("4a2817")])
	_stool(k, Vector3(1.02, 0, -0.14), red)
	# the coffee maker's cupboard at the end
	k.box(Vector3(1.5, 0.45, -0.08), Vector3(0.5, 0.9, 0.44), Color("6e4a2e"))
	for i in 3:
		k.cyl(Vector3(1.36 + i * 0.14, 1.0, -0.02), 0.045, 0.2, [Color("4a2a18"), Color("c9ccd0"), Color("c8322d")][i], 6)
	k.box(Vector3(1.5, 1.62, -0.31), Vector3(0.6, 0.45, 0.05), Color("2f3b33")) # chalkboard menu
	_bulb(k, Vector3(-0.2, 2.1, -0.2))
	_bulb(k, Vector3(1.4, 2.1, -0.2))

## Bún chả: pork over charcoal, a cook with her back to the wall, two at the table.
static func _alley_food(k: MeshKit) -> void:
	k.box(Vector3(-1.45, 0.28, 0.08), Vector3(0.52, 0.18, 0.34), Color("4b4d52"))
	k.box(Vector3(-1.45, 0.1, 0.08), Vector3(0.4, 0.2, 0.26), Color("7a5a48"))
	k.box(Vector3(-1.45, 0.38, 0.08), Vector3(0.46, 0.02, 0.28), Color("ff7a2a"), Vector2(0, 1.0))
	for i in 5:
		k.box(Vector3(-1.62 + i * 0.085, 0.41, 0.08), Vector3(0.06, 0.03, 0.22), Color("8f4a2c") if i % 2 else Color("b5653a"))
	k.box(Vector3(-0.85, 0.36, 0.1), Vector3(0.6, 0.72, 0.4), Color("dfe3e6"))
	k.blob(Vector3(-1.0, 0.78, 0.1), Vector3(0.14, 0.09, 0.12), Color("f7f4ea"), 7, 3)
	k.blob(Vector3(-0.72, 0.78, 0.1), Vector3(0.12, 0.1, 0.12), Color("5fa03a"), 7, 3)
	_sitter(k, Vector3(-1.4, 0, -0.2), PI, true, Color("8a4a6a"), MeshKit.PLAIN, Color("3f78c2"))
	var tilt := Basis(Vector3.RIGHT, 0.2)
	k.box(Vector3(-1.12, 2.28, 0.0), Vector3(1.3, 0.04, 0.74), Color("2c6bb0"), MeshKit.PAINT, tilt)
	_low_table(k, Vector3(0.75, 0, 0), 0.6, 0.5, Color("b9bfc5"))
	for x in [0.6, 0.9]:
		k.cyl(Vector3(x, 0.48, 0.06), 0.07, 0.08, Color("f4f6f8"), 8, 0.1)
		k.box(Vector3(x, 0.53, 0.06), Vector3(0.09, 0.02, 0.07), Color("b5653a"))
	k.cyl(Vector3(0.75, 0.47, -0.14), 0.1, 0.05, Color("5fa03a"), 7)
	_sitter(k, Vector3(0.1, 0, 0), -PI / 2, false, Color.WHITE, MeshKit.CLOTH, Color("d8392f"))
	_sitter(k, Vector3(1.4, 0, 0), PI / 2, false, Color("4f7a5a"), MeshKit.PLAIN, Color("d8392f"))
	_bulb(k, Vector3(-1.0, 2.05, 0.05))

## A bánh mì case on a trolley you could park in a doorway.
static func _alley_banh_mi(k: MeshKit) -> void:
	k.box(Vector3(-0.2, 0.45, 0), Vector3(0.95, 0.9, 0.46), Color("d8b13f"))
	k.box(Vector3(-0.2, 1.12, 0), Vector3(0.9, 0.42, 0.42), Color("b9d3da"))
	k.box(Vector3(-0.2, 1.35, 0), Vector3(0.98, 0.04, 0.5), Color("c0392b"))
	for i in 7:
		k.blob(Vector3(-0.5 + (i % 4) * 0.2 + (0.1 if i > 3 else 0.0), 1.43 + (0.11 if i > 3 else 0.0), 0), Vector3(0.085, 0.075, 0.2), Color("d08a3c"), 6, 4)
	_stander(k, Vector3(0.6, 0, 0), PI)
	_bulb(k, Vector3(0.1, 1.95, 0))

## A spare table and plastic chairs, somebody halfway through a beer.
static func _alley_table(k: MeshKit) -> void:
	k.box(Vector3(0, 0.62, 0), Vector3(0.66, 0.05, 0.6), Color("3f78c2"))
	for x in [-0.27, 0.27]:
		for z in [-0.24, 0.24]:
			k.box(Vector3(x, 0.3, z), Vector3(0.05, 0.6, 0.05), Color("32619f"))
	_glasses(k, Vector3(0, 0.65, 0.05), [Color("e0a83a"), Color("e0a83a"), Color("d9e2d0")])
	k.cyl(Vector3(0.05, 0.68, -0.15), 0.1, 0.04, Color("c98f4a"), 7)
	_chair(k, Vector3(-0.62, 0, 0), -PI / 2, Color("d8392f"))
	_chair(k, Vector3(0.62, 0, 0), PI / 2, Color("e9e6df"))
	# the customer in the red chair
	k.box(Vector3(-0.62, 0.68, 0), Vector3(0.26, 0.56, 0.4), Color.WHITE, MeshKit.CLOTH)
	for z in [-0.11, 0.11]:
		k.box(Vector3(-0.42, 0.45, z), Vector3(0.42, 0.14, 0.14), TROUSERS)
		k.box(Vector3(-0.24, 0.22, z), Vector3(0.13, 0.44, 0.13), TROUSERS)
	k.box(Vector3(-0.62, 1.1, 0), Vector3(0.23, 0.25, 0.22), SKIN)
	k.box(Vector3(-0.64, 1.24, 0), Vector3(0.27, 0.12, 0.26), Color("201c1c"))

## Two crossed upright cards for the steam shader.
static func steam() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [Vector3(0.45, 0, 0), Vector3(0, 0, 0.45)]:
		for c in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_uv(Vector2(c[0] * 0.5 + 0.5, 1.0 - c[1]))
			st.add_vertex(d * c[0] + Vector3(0, c[1] * 1.3, 0))
	return st.commit()

static func _fruit_cart(k: MeshKit) -> void:
	_cart(k, Color("4f8a68"))
	var fruit := [Color("ef8d2c"), Color("d8392f"), Color("7dbb45"), Color("f0cf46"), Color("a8336a"), Color("e9a24a")]
	for i in 6:
		var at := Vector3(-0.5 + (i % 3) * 0.5, 0.95, -0.18 if i < 3 else 0.2)
		k.box(at, Vector3(0.44, 0.08, 0.34), Color("b08d5c"))
		for j in 5:
			k.blob(at + Vector3([-0.12, 0.12, -0.12, 0.12, 0.0][j], 0.1 if j < 4 else 0.2, [-0.08, -0.08, 0.08, 0.08, 0.0][j]), Vector3.ONE * 0.09, fruit[i], 5, 3)
	k.box(Vector3(0.62, 1.1, -0.2), Vector3(0.2, 0.22, 0.16), Color("d9dde0")) # scales
	_parasol(k, Vector3(0, 0, -0.36), 1.25, 2.35)
	_bulb(k, Vector3(0, 1.8, -0.1))
	_stander(k, Vector3(-0.3, 0, -0.72), PI)

## A pavement mechanic: a scooter in bits, tyres, a toolbox and an air compressor.
static func _sua_xe(k: MeshKit) -> void:
	_parasol(k, Vector3(-0.75, 0, -0.45), 1.2, 2.35)
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.35, 0.06, 0.12)) # up on its stand, front wheel off
	_scooter(k, Color("3f78c2"), MeshKit.PLAIN, false)
	_wheel(k, Vector3(0, 0.26, 0.58))
	k.xf = was
	_sitter(k, Vector3(-0.72, 0, 0.12), -PI / 2, false, Color("35506e"), MeshKit.PLAIN, Color("d8392f"))
	var flat := Color("1c1c20")
	for i in 4: # a stack of tyres
		k.cyl(Vector3(1.2, 0.08 + i * 0.15, -0.5), 0.3, 0.13, flat.lightened(0.06 * (i % 2)), 10)
	k.cyl(Vector3(0.55, 0.36, -0.55), 0.2, 0.66, Color("d8432e"), 8, -1.0, MeshKit.PLAIN, Basis(Vector3.BACK, PI / 2)) # compressor
	k.box(Vector3(0.55, 0.64, -0.55), Vector3(0.3, 0.2, 0.22), Color("3a3d44"))
	_bar(k, Vector3(0.3, 0.6, -0.5), Vector3(-0.25, 0.05, 0.1), 0.04, Color("e0a43a")) # its hose
	k.box(Vector3(-0.2, 0.11, 0.56), Vector3(0.44, 0.2, 0.24), Color("c8322d")) # toolbox
	k.box(Vector3(-0.2, 0.23, 0.56), Vector3(0.3, 0.04, 0.05), Color("d9dde0"))
	for i in 3:
		k.box(Vector3(0.2 + i * 0.13, 0.02, 0.62), Vector3(0.04, 0.03, 0.2), Color("b9bcc2"))
	_wheel(k, Vector3(-1.2, 0.3, 0.45)) # the wheel he is patching, and a basin to find the leak
	k.cyl(Vector3(-1.1, 0.08, 0.0), 0.24, 0.16, Color("4a8fd8"), 9, 0.28)
	_bar(k, Vector3(1.35, 0, 0.3), Vector3(1.35, 1.75, 0.3), 0.05, Color("9aa0a6")) # sign post
	_bulb(k, Vector3(-0.6, 1.85, -0.3))

static func _buffalo(k: MeshKit) -> void:
	var hide := Color("4d4a4c")
	k.box(Vector3(0, 1.05, 0.1), Vector3(0.85, 0.85, 1.9), hide)
	k.box(Vector3(0, 1.4, -0.45), Vector3(0.7, 0.3, 0.7), hide.lightened(0.05))
	for x in [-0.28, 0.28]:
		for z in [-0.65, 0.85]:
			k.box(Vector3(x, 0.35, z), Vector3(0.2, 0.7, 0.22), hide.darkened(0.15))
		_bar(k, Vector3(x * 0.6, 1.5, -1.25), Vector3(x * 2.4, 1.62, -1.1), 0.12, Color("8a8478"))
		_bar(k, Vector3(x * 2.4, 1.62, -1.1), Vector3(x * 2.3, 1.75, -0.7), 0.08, Color("8a8478"))
	k.box(Vector3(0, 1.25, -1.25), Vector3(0.42, 0.5, 0.75), hide)
	k.box(Vector3(0, 1.1, -1.62), Vector3(0.34, 0.28, 0.16), hide.lightened(0.18))
	_bar(k, Vector3(0, 1.3, 1.05), Vector3(0, 0.6, 1.2), 0.07, hide)

## Petrol by the bottle: a crate of old bottles, a hand pump on a drum and someone to pour.
static func _xang_le(k: MeshKit) -> void:
	_parasol(k, Vector3(-0.35, 0, -0.4), 1.05, 2.3)
	k.cyl(Vector3(-0.75, 0.46, 0.0), 0.29, 0.92, Color("c8322d"), 10) # drum with a hand pump
	k.cyl(Vector3(-0.75, 0.62, 0.0), 0.3, 0.05, Color("8f2a22"), 10)
	k.box(Vector3(-0.75, 1.15, 0.0), Vector3(0.09, 0.5, 0.09), Color("9aa0a6"))
	_bar(k, Vector3(-0.75, 1.38, 0.0), Vector3(-0.42, 1.5, 0.0), 0.05, Color("9aa0a6"))
	_bar(k, Vector3(-0.75, 1.2, 0.05), Vector3(-0.62, 0.75, 0.42), 0.05, Color("23262e"))
	k.box(Vector3(0.25, 0.3, 0.12), Vector3(0.8, 0.06, 0.44), Color("8a6a42")) # bench of bottles
	for x in [-0.08, 0.58]:
		k.box(Vector3(x, 0.14, 0.12), Vector3(0.06, 0.28, 0.4), Color("6b5236"))
	for i in 8:
		var at := Vector3(-0.06 + (i % 4) * 0.2, 0.5, 0.02 + (i / 4) * 0.2)
		k.cyl(at, 0.07, 0.34, Color("e8b83a") if i % 3 else Color("e0703a"), 7, 0.06, Vector2(0, 0.15))
		k.cyl(at + Vector3(0, 0.22, 0), 0.03, 0.12, Color("d9dde0"), 6)
	k.cyl(Vector3(0.85, 0.14, 0.3), 0.12, 0.2, Color("4a8fd8"), 8, 0.03) # funnel
	_sitter(k, Vector3(0.45, 0, -0.42), PI, true, Color("4f7d8a"), MeshKit.PLAIN)
	_bulb(k, Vector3(-0.35, 1.85, -0.3))

## Squatting beside flat baskets of herbs, limes and lotus pods.
static func _baskets(k: MeshKit) -> void:
	_sitter(k, Vector3(0, 0, -0.35), PI, true)
	for i in 3:
		var at := Vector3((i - 1) * 0.68, 0.1, 0.32 - absf(i - 1) * 0.16)
		k.cyl(at, 0.3, 0.14, Color("b89055"), 9, 0.36)
		k.blob(at + Vector3(0, 0.08, 0), Vector3(0.3, 0.16, 0.3), [Color("6fae3f"), Color("e0503c"), Color("e7d9a8")][i], 7, 4)
		k.box(at + Vector3(0.08, 0.2, 0.05), Vector3(0.16, 0.08, 0.12), [Color("3f7d34"), Color("f0b840"), Color("8fbf5a")][i])

static func _flower_bike(k: MeshKit) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, 0.1))
	_bicycle_frame(k)
	k.box(Vector3(0, 0.84, 0.62), Vector3(1.0, 0.08, 0.7), Color("8a6a42"))
	for p in [Vector3(0.28, 1.0, 0.45), Vector3(-0.28, 1.0, 0.45), Vector3(0.28, 1.0, 0.85), Vector3(-0.28, 1.0, 0.85), Vector3(0, 1.22, 0.65)]:
		_flowers(k, p, 0.36)
	_flowers(k, Vector3(0, 1.0, -0.6), 0.26)
	k.xf = was
	_stander(k, Vector3(-0.35, 0, -0.55), PI)

static func _balloons(k: MeshKit) -> void:
	_stander(k, Vector3.ZERO, PI, false)
	var cols := [Color("e8486f"), Color("4a9be0"), Color("f6d13c"), Color("5fbf6a"), Color("d86ad0"), Color("ef7f34")]
	for i in 12:
		var a := i * 2.4
		var d := 0.2 + 0.055 * i
		var p := Vector3(cos(a) * d, 2.75 - 0.045 * i + 0.25 * (i % 2), sin(a) * d)
		_bar(k, Vector3(0.25, 1.1, 0), p - Vector3(0, 0.2, 0), 0.015, Color("e9e9e9"))
		k.blob(p, Vector3(0.2, 0.25, 0.2), cols[i % 6], 7, 5, Vector2(0, 0.15))

static func _train(k: MeshKit) -> void:
	k.box(Vector3(0, 1.0, 0), Vector3(2.2, 0.5, 12.4), Color("2f3138"))
	k.box(Vector3(0, 2.2, 0), Vector3(2.5, 2.1, 12.4), Color("2b4f8f"))
	k.box(Vector3(0, 1.45, 0), Vector3(2.54, 0.35, 12.42), Color("c93a30"))
	k.box(Vector3(0, 3.35, 0), Vector3(2.3, 0.3, 12.2), Color("8f949c"))
	for i in 7:
		k.box(Vector3(0, 2.45, -5.1 + i * 1.7), Vector3(2.56, 0.7, 1.0), Color("ffe9ad"), Vector2(0, 0.7))

static func _bogies(k: MeshKit) -> void:
	var rot := Basis(Vector3.BACK, PI / 2)
	for z in [-4.6, -3.2, 3.2, 4.6]:
		for x in [-0.6, 0.6]:
			k.cyl(Vector3(x, 0.42, z), 0.42, 0.14, Color("26272b"), 8, -1, MeshKit.PLAIN, rot)
	k.box(Vector3(0, 0.95, 0), Vector3(1.9, 0.3, 12.6), Color("2f3138"))

static func _railcar(k: MeshKit, cab: bool) -> void:
	_bogies(k)
	k.box(Vector3(0, 2.15, 0), Vector3(2.5, 2.1, 12.4), Color("ece4cc"))
	k.box(Vector3(0, 1.35, 0), Vector3(2.54, 0.55, 12.42), Color("2f7d5b"))
	k.box(Vector3(0, 3.32, 0), Vector3(2.2, 0.25, 12.2), Color("8f949c"))
	for i in 6:
		k.box(Vector3(0, 2.45, -3.6 + i * 1.65), Vector3(2.56, 0.75, 1.1), Color("ffe9ad"), Vector2(0, 0.7))
	if cab:
		k.box(Vector3(0, 2.5, -6.2), Vector3(2.1, 0.9, 0.12), Color("22303b"))
		k.box(Vector3(0, 1.55, -6.25), Vector3(2.5, 0.5, 0.12), Color("e0a52e"))
		for s in [-1.0, 1.0]:
			k.box(Vector3(0.85 * s, 1.5, -6.33), Vector3(0.3, 0.24, 0.06), Color("fff6cf"), Vector2(0, 3.0))

static func _wagon(k: MeshKit, kind: String) -> void:
	_bogies(k)
	match kind:
		"box": # two containers on a flat car
			k.box(Vector3(0, 2.3, -3.05), Vector3(2.4, 2.4, 5.9), Color("b5532f"))
			k.box(Vector3(0, 2.3, 3.05), Vector3(2.4, 2.4, 5.9), Color("2f5f94"))
			for i in 14:
				k.box(Vector3(0, 2.3, -5.7 + i * 0.87), Vector3(2.46, 2.2, 0.14), Color("99452a") if i < 7 else Color("284f7c"))
		"tank":
			var rot := Basis(Vector3.RIGHT, PI / 2)
			k.cyl(Vector3(0, 2.2, 0), 1.15, 11.4, Color("c9ccd0"), 12, -1, MeshKit.PLAIN, rot)
			k.cyl(Vector3(0, 2.2, 0), 1.17, 1.4, Color("d8782f"), 12, -1, MeshKit.PLAIN, rot)
			k.cyl(Vector3(0, 3.45, 0), 0.4, 0.4, Color("8f949c"), 8)
		"hopper": # open wagon heaped with coal
			k.box(Vector3(0, 1.95, 0), Vector3(2.4, 1.7, 12.0), Color("7a4a3a"))
			for i in 8:
				k.box(Vector3(0, 1.95, -5.6 + i * 1.6), Vector3(2.5, 1.7, 0.16), Color("633a2d"))
			for i in 4:
				k.blob(Vector3(0, 2.75, -4.4 + i * 2.95), Vector3(1.1, 0.65, 1.8), Color("2a2a2e"), 7, 4)

static func _loco(k: MeshKit, body: Color, stripe: Color) -> void:
	k.box(Vector3(0, 1.0, 0), Vector3(2.2, 0.6, 11.0), Color("2f3138"))
	k.box(Vector3(0, 2.1, 0.6), Vector3(2.4, 1.9, 9.6), body)
	k.box(Vector3(0, 2.4, -4.4), Vector3(2.5, 2.4, 2.2), body)
	k.box(Vector3(0, 1.6, 0), Vector3(2.52, 0.35, 11.1), stripe)
	k.box(Vector3(0, 2.9, -5.5), Vector3(2.0, 0.7, 0.08), Color("22303b"))
	k.box(Vector3(0, 3.75, -5.3), Vector3(0.5, 0.35, 0.3), Color("fff6cf"), Vector2(0, 3.0))

## The player's bike body and rider, without the wheels (animated separately).
## The rider's bikes, one shape each. All share the wheels, the seat and the
## handlebar height, so the same rider sits on any of them.
const SHIRTS := [Color("e8e2d2"), Color("cf5f6e"), Color("4f7fc4"), Color("d9a441")]
const CLUB := Color("f07f2e")        ## what the riders' club wears
const MATES := [Color("f07f2e"), Color("e8c33a"), Color("2bb3a8"), Color("c8455f")]

## Someone standing, with an arm up if they want you to stop.
static func _figure(k: MeshKit, at: Vector3, shirt: Color, wave: bool, helmet := Color.TRANSPARENT) -> void:
	for s in [-1.0, 1.0]:
		k.box(at + Vector3(0.1 * s, 0.42, 0), Vector3(0.16, 0.84, 0.18), TROUSERS)
	k.box(at + Vector3(0, 1.12, 0), Vector3(0.42, 0.62, 0.26), shirt)
	_bar(k, at + Vector3(-0.26, 1.38, 0), at + Vector3(-0.3, 0.86, 0), 0.11, shirt)
	if wave:
		_bar(k, at + Vector3(0.24, 1.36, 0), at + Vector3(0.44, 1.72, -0.08), 0.11, shirt)
		_bar(k, at + Vector3(0.44, 1.72, -0.08), at + Vector3(0.36, 2.06, -0.12), 0.09, SKIN)
	else:
		_bar(k, at + Vector3(0.26, 1.38, 0), at + Vector3(0.3, 0.86, 0), 0.11, shirt)
	k.box(at + Vector3(0, 1.56, 0), Vector3(0.22, 0.25, 0.22), SKIN)
	if helmet.a > 0.0:
		k.box(at + Vector3(0, 1.68, 0), Vector3(0.32, 0.2, 0.34), helmet)
	else:
		k.box(at + Vector3(0, 1.69, 0.02), Vector3(0.26, 0.13, 0.28), Color("201c1c"))

## A passenger, squeezed in between the rider and the box.
static func _pillion(k: MeshKit, shirt: Color) -> void:
	k.box(Vector3(0, 1.21, 0.49), Vector3(0.4, 0.56, 0.23), shirt)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.24 * s, 0.86, 0.32), Vector3(0.14, 0.15, 0.44), Color("4a4d5c"))
		k.box(Vector3(0.26 * s, 0.62, 0.14), Vector3(0.12, 0.42, 0.14), Color("4a4d5c"))
		_bar(k, Vector3(0.23 * s, 1.38, 0.46), Vector3(0.27 * s, 1.08, 0.2), 0.1, shirt)
	k.box(Vector3(0, 1.62, 0.48), Vector3(0.22, 0.23, 0.22), SKIN)
	k.box(Vector3(0, 1.74, 0.49), Vector3(0.32, 0.19, 0.34), Color("17a04a"))

static func _mate(k: MeshKit, col: Color, paint: Color) -> void:
	_scooter(k, paint, MeshKit.PLAIN)
	_rider(k, col, MeshKit.PLAIN, col, MeshKit.PLAIN)
	k.box(Vector3(0, 1.12, 0.78), Vector3(0.52, 0.5, 0.5), col)
	k.box(Vector3(0, 1.12, 1.04), Vector3(0.3, 0.16, 0.02), Color("f6f3ea"), Vector2(0, 0.6))

const RACERS := [Color("e8e13a"), Color("e23b6e"), Color("35c6e8"), Color("7be04a"), Color("ff8a2b"), Color("b06cf0")]

static func _racer(k: MeshKit, col: Color) -> void:
	_scooter(k, col, MeshKit.PLAIN)
	_rider(k, Color("1d1f26"), MeshKit.PLAIN, col, Vector2(0, 0.5))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.17 * s, 0.6, 0.42), Vector3(0.02, 0.07, 0.66), col, Vector2(0, 2.4))
	k.box(Vector3(0, 0.26, 0), Vector3(0.36, 0.03, 0.7), col, Vector2(0, 2.4))

## Closes half a road: red and white, facing along it.
static func _barrier(k: MeshKit) -> void:
	for x in [-1.25, 1.25]:
		k.box(Vector3(x, 0.5, 0), Vector3(0.1, 1.0, 0.5), Color("e8e4da"))
	for y in [0.55, 0.92]:
		for i in 6:
			k.box(Vector3(-1.25 + i * 0.5, y, 0), Vector3(0.5, 0.2, 0.08), Color("d8342b") if i % 2 else Color("f6f3ea"), Vector2(0, 0.25))
	k.cyl(Vector3(0, 1.75, 0), 0.4, 0.06, Color("d8342b"), 14, -1, Vector2(0, 0.5), Basis(Vector3.RIGHT, PI / 2))
	k.cyl(Vector3(0, 1.75, 0), 0.29, 0.08, Color("f6f3ea"), 14, -1, Vector2(0, 0.5), Basis(Vector3.RIGHT, PI / 2))
	k.box(Vector3(0, 1.2, 0), Vector3(0.06, 0.7, 0.05), Color("9aa0a8"))

## Lanterns across an old street, hanging in a curve.
static func _lantern_string(k: MeshKit) -> void:
	var cols := [Color("e23b2e"), Color("f0b63a"), Color("e23b2e"), Color("e86aa0"), Color("5fc06a"), Color("e23b2e"), Color("f0b63a")]
	var last := Vector3.INF
	for i in 7:
		var x := (i - 3) * 1.45
		var y := 4.7 + 0.075 * x * x
		if last.is_finite():
			_bar(k, last, Vector3(x, y, 0), 0.03, Color("3a2a20"))
		last = Vector3(x, y, 0)
		k.blob(Vector3(x, y - 0.42, 0), Vector3(0.3, 0.34, 0.3), cols[i], 6, 4, Vector2(0, 0.9))
		k.box(Vector3(x, y - 0.86, 0), Vector3(0.05, 0.24, 0.05), Color("f0c040"))

static func _star_flag(k: MeshKit, at: Vector3, size: Vector2) -> void:
	k.box(at, Vector3(0.03, size.y, size.x), Color("d8241c"), Vector2(0, 0.12))
	k.star(at, size.y * 0.36, 0.06, Color("ffd428"), Vector2(0, 0.25), Basis(Vector3.UP, PI / 2))

static func _flag_pole(k: MeshKit) -> void:
	k.box(Vector3(0, 1.6, 0), Vector3(0.06, 3.2, 0.06), Color("c9ccd2"))
	_star_flag(k, Vector3(0, 2.72, -0.52), Vector2(0.98, 0.66))

## Held up from the pillion seat of a fan's bike.
static func _fan_flag(k: MeshKit) -> void:
	_bar(k, Vector3(0.2, 1.3, 0.55), Vector3(0.24, 3.0, 0.8), 0.05, Color("c9a46a"))
	_star_flag(k, Vector3(0.24, 2.6, 1.42), Vector2(1.3, 0.86))

static func _blossom(k: MeshKit, at: Vector3, r: float) -> void:
	_bar(k, at, at + Vector3(0.04, r * 0.9, 0.02), 0.07, Color("5b4334"))
	for i in 9:
		var a := i * 2.4
		var y := r * (0.75 + 0.14 * i)
		var out := r * (0.62 - 0.05 * i)
		var p := at + Vector3(cos(a) * out, y, sin(a) * out)
		_bar(k, at + Vector3(0, r * 0.6, 0), p, 0.03, Color("5b4334"))
		k.blob(p, Vector3.ONE * r * 0.2, Color("ff8fb8") if i % 3 else Color("ffb4d0"), 5, 3)

static func _peach_stall(k: MeshKit) -> void:
	for i in 3:
		var x := (i - 1) * 0.95
		k.cyl(Vector3(x, 0.2, 0.1), 0.22, 0.4, Color("8a3f2a"), 8, 0.28)
		if i == 2: # a kumquat tree among the peaches
			k.cyl(Vector3(x, 1.05, 0.1), 0.48, 1.3, Color("2f7d3c"), 8, 0.1)
			for j in 14:
				var a := j * 2.4
				var y := 0.5 + j * 0.075
				k.box(Vector3(x + cos(a) * (0.5 - j * 0.028), y, 0.1 + sin(a) * (0.5 - j * 0.028)), Vector3.ONE * 0.12, Color("ff9d2e"))
		else:
			_blossom(k, Vector3(x, 0.4, 0.1), 0.95)
	_sitter(k, Vector3(1.75, 0, 0.1), 0.3, true, Color("6f8fae"), MeshKit.PLAIN)

## A peach tree in a big pot, as they are sold before Tết, with fallen petals round it.
static func _blossom_tree(k: MeshKit, by: float) -> void:
	var wood := Color("4f3a30")
	var pinks := [Color("ff7fae"), Color("ff9cc2"), Color("ffc3d9"), Color("f26a9c")]
	k.cyl(Vector3(0, 0.26, 0), 0.4 * by, 0.52, Color("7d3b2b"), 8, 0.5 * by)
	k.cyl(Vector3(0, 0.53, 0), 0.44 * by, 0.03, Color("3d2c22"), 8)
	_bar(k, Vector3(0, 0.5, 0), Vector3(0.12, 1.5, 0.05) * by, 0.13 * by, wood)
	for i in 13:
		var a := i * 2.4
		var up := (1.35 + 0.145 * i) * by
		var out := (1.0 - 0.055 * i) * by
		var p := Vector3(cos(a) * out, up, sin(a) * out)
		_bar(k, Vector3(0.1, 1.05 + 0.07 * i, 0.04) * by, p, 0.05 * by, wood)
		k.blob(p, Vector3(0.44, 0.34, 0.44) * by, pinks[i % 4], 6, 4)
		k.blob(p * Vector3(0.55, 1.05, 0.55), Vector3.ONE * 0.26 * by, pinks[(i + 1) % 4], 5, 3)
	for i in 12:
		var a := i * 1.9
		var r := (0.6 + 0.09 * i) * by
		k.box(Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(0.09, 0.02, 0.07), pinks[i % 3])

static func _kumquat_tree(k: MeshKit) -> void:
	k.cyl(Vector3(0, 0.25, 0), 0.32, 0.5, Color("2f5f86"), 8, 0.42)
	k.cyl(Vector3(0, 1.25, 0), 0.66, 1.6, Color("2f7d3c"), 9, 0.12)
	for i in 26:
		var a := i * 2.4
		var y := 0.6 + i * 0.05
		var r := 0.68 - i * 0.021
		k.box(Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * 0.13, Color("ff9d2e") if i % 4 else Color("ffc23d"))

## Three metres of cut flowers in buckets on two steps, and the one who sells them.
static func _flower_row(k: MeshKit) -> void:
	k.box(Vector3(0, 0.24, 0.42), Vector3(3.1, 0.48, 0.5), Color("8a6a48"))
	var cols := [Color("ffd028"), Color("e8342c"), Color("ff8fb8"), Color("f7f3ea"), Color("ff8a1f"), Color("b46be0"), Color("ffe36b")]
	for row in 2:
		for i in 7:
			var at := Vector3((i - 3) * 0.44, 0.48 * row, -0.14 + 0.56 * row)
			k.cyl(at + Vector3(0, 0.15, 0), 0.14, 0.3, Color("3f6fa8") if (i + row) % 2 else Color("c9ccd2"), 6, 0.18)
			k.blob(at + Vector3(0, 0.42, 0), Vector3(0.2, 0.12, 0.2), Color("3f8a3c"), 5, 3)
			for j in 4:
				k.box(at + Vector3((j % 2 - 0.5) * 0.19, 0.53 + 0.05 * (j % 3), (j / 2 - 0.5) * 0.19), Vector3.ONE * 0.14, cols[(i * 2 + row * 3) % 7])
	_sitter(k, Vector3(1.95, 0, 0.35), 0.5, true, Color("b0506c"), MeshKit.PLAIN)

## Parked, with a tree tied on behind the seat.
static func _blossom_bike(k: MeshKit) -> void:
	_scooter(k, Color("3c6ea0"), MeshKit.PLAIN)
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.RIGHT, 0.5).scaled(Vector3.ONE * 0.8), Vector3(0, 0.72, 0.62))
	_blossom(k, Vector3.ZERO, 1.25)
	k.xf = was

## Bamboo over the way in, hung with red lanterns; the words on its board are put on separately.
static func _market_gate(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(2.9 * s, 1.85, 0), Vector3(0.14, 3.7, 0.14), Color("b39a58"))
		_bar(k, Vector3(2.9 * s, 3.0, 0), Vector3(2.9 * s, 0, 0.7), 0.08, Color("b39a58"))
		k.blob(Vector3(2.2 * s, 2.62, 0), Vector3(0.24, 0.28, 0.24), Color("e23b2e"), 6, 4, Vector2(0, 0.9))
		k.blob(Vector3(2.9 * s, 3.85, 0), Vector3(0.42, 0.34, 0.42), Color("ff8fb8"), 6, 4)
	k.box(Vector3(0, 3.35, 0), Vector3(5.7, 0.78, 0.1), Color("c8261e"))
	for y: float in [2.94, 3.76]:
		k.box(Vector3(0, y, 0), Vector3(5.9, 0.07, 0.14), Color("ffd24a"))

static func hero_body(id: String) -> ArrayMesh:
	var k := MeshKit.new()
	match id:
		"taxi": _motor(k, "mpv", true, Color("f2b41f"), MeshKit.PLAIN, false)
		"truck": _mini_truck(k)
		_: _frame(k, id)
	return k.build()

## Where each of a car's wheels goes, the front two first.
static func car_wheel(id: String, i: int) -> Vector3:
	var z: float = 1.3 if id == "taxi" else 1.15
	return Vector3(-0.72 if i % 2 == 0 else 0.72, 0.32, -z if i < 2 else z)

const BED := 0.74                  ## how high the mini truck's load stands

## Snub-nosed, with a flat bed behind low sides.
static func _mini_truck(k: MeshKit) -> void:
	var blue := Color("2f6fb5")
	var dark := Color("2d2f35")
	var glass := Color("232a33")
	k.box(Vector3(0, 0.46, 0.05), Vector3(1.3, 0.16, 3.6), dark)
	k.box(Vector3(0, 0.76, -1.33), Vector3(1.6, 0.62, 1.05), blue)
	_cabin(k, 1.07, 1.72, Vector2(-1.84, -0.8), Vector2(-1.5, -0.84), 1.58, 1.42, blue, MeshKit.PLAIN)
	k.box(Vector3(0, 0.92, -1.87), Vector3(1.2, 0.05, 0.03), Color("f1efe6"))
	k.box(Vector3(0, 0.5, -1.88), Vector3(1.6, 0.16, 0.1), Color("d9dbde"))
	k.box(Vector3(0, BED - 0.06, 0.62), Vector3(1.62, 0.1, 2.5), Color("8b6a46"))
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.79 * s, BED + 0.12, 0.62), Vector3(0.06, 0.3, 2.5), blue)
		k.box(Vector3(0.6 * s, 0.76, -1.87), Vector3(0.26, 0.17, 0.05), Color("fff3c8"), Vector2(0, 2.0))
		k.box(Vector3(0.64 * s, 0.56, 1.88), Vector3(0.24, 0.14, 0.05), Color("d8261c"), Vector2(0, 1.4))
		k.box(Vector3(0.88 * s, 1.2, -1.66), Vector3(0.14, 0.2, 0.06), dark)
		_bar(k, Vector3(0.7 * s, BED, -0.6), Vector3(0.7 * s, 1.62, -0.6), 0.06, dark)
	_bar(k, Vector3(-0.7, 1.62, -0.6), Vector3(0.7, 1.62, -0.6), 0.06, dark)
	k.box(Vector3(0, 1.3, -0.77), Vector3(0.9, 0.3, 0.03), glass)
	k.box(Vector3(0, BED + 0.12, 1.86), Vector3(1.64, 0.3, 0.06), blue)
	k.box(Vector3(0, 0.56, 1.89), Vector3(0.44, 0.12, 0.04), Color("f1efe6"))

## What is on the truck's bed or the taxi's roof.
static func car_load(id: String, fill: float, bulky := []) -> ArrayMesh:
	var k := MeshKit.new()
	var truck := id == "truck"
	var base := BED if truck else 1.7
	if not truck and (fill > 0.3 or not bulky.is_empty()):
		for z in [0.15, 1.1]:
			k.box(Vector3(0, base + 0.02, z), Vector3(1.3, 0.05, 0.06), Color("2d2f35"))
	base += 0.0 if truck else 0.05
	var y := base
	for i in bulky.size(): # two stacks on the truck, one behind the other
		if truck and i % 2 == 1:
			k.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.55))
		elif truck:
			k.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.55))
		var h := _haul(k, bulky[i][0], bulky[i][1], y)
		k.xf = Transform3D.IDENTITY
		if not truck or i % 2 == 1:
			y += h
	if bulky.is_empty():
		var tints := [Color("c1935c"), Color("a87846"), Color("128a3f"), Color("d0a570")]
		var spots := 18 if truck else 3
		for i in roundi(fill * spots):
			var at := Vector3((i % 3 - 1) * 0.48, base + 0.2 + (i / 9) * 0.4, -0.2 + (i / 3 % 3) * 0.72) if truck else Vector3((i % 3 - 1) * 0.42, base + 0.16, 0.62)
			k.box(at, Vector3(0.44, 0.38, 0.62) if truck else Vector3(0.38, 0.3, 0.6), tints[i % 4])
			k.box(at + Vector3(0, 0.005, 0), Vector3(0.07, 0.385, 0.625) if truck else Vector3(0.06, 0.305, 0.605), Color("e8dfc8"))
	return k.build() if k._v.size() > 0 else null

## The shape of a bike without its wheels. With `tag` PAINT it takes the colour of each one in the traffic.
static func _frame(k: MeshKit, id: String, tag := MeshKit.PLAIN) -> void:
	var own := tag != MeshKit.PLAIN
	var dark := Color("2b2c31")
	var chrome := Color("b9bcc2")
	var seat := Color("26242a")
	var lamp := Color("fff3c8")
	match id:
		"co50": # step-through moped with a white leg shield
			var teal := Color.WHITE if own else Color("3f8f86")
			var cream := Color("efe9d8")
			_bar(k, Vector3(0, 0.95, -0.42), Vector3(0, 0.45, 0.0), 0.13, teal, tag)
			_bar(k, Vector3(0, 0.45, 0.0), Vector3(0, 0.6, 0.6), 0.14, teal, tag)
			k.box(Vector3(0, 0.66, 0.38), Vector3(0.22, 0.2, 0.5), teal, tag)
			k.box(Vector3(0, 0.36, 0.05), Vector3(0.24, 0.2, 0.34), chrome)
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.17 * s, 0.62, -0.33), Vector3(0.13, 0.58, 0.05), cream, MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.28))
				_bar(k, Vector3(0.1 * s, 0.9, -0.44), Vector3(0.1 * s, 0.32, -0.62), 0.05, chrome)
			k.box(Vector3(0, 0.6, -0.62), Vector3(0.14, 0.06, 0.46), teal, tag)
			k.box(Vector3(0, 0.62, 0.66), Vector3(0.16, 0.06, 0.4), teal, tag)
			k.box(Vector3(0, 0.8, 0.3), Vector3(0.27, 0.12, 0.5), Color("7a3f2c"))
			k.box(Vector3(0, 0.98, -0.46), Vector3(0.2, 0.18, 0.16), teal, tag)
			k.cyl(Vector3(0, 0.98, -0.57), 0.09, 0.08, lamp, 8, -1, Vector2(0, 2.0), Basis(Vector3.RIGHT, PI / 2))
			k.box(Vector3(0.16, 0.32, 0.5), Vector3(0.07, 0.08, 0.6), chrome)
		"lua125": # full-bodied scooter with a flat floor
			var paint := Color.WHITE if own else Color("e8dcc6")
			k.box(Vector3(0, 0.36, -0.05), Vector3(0.36, 0.09, 0.56), dark)
			k.box(Vector3(0, 0.6, 0.45), Vector3(0.42, 0.36, 0.66), paint, tag)
			k.box(Vector3(0, 0.66, 0.78), Vector3(0.32, 0.22, 0.12), paint, tag)
			k.box(Vector3(0, 0.83, 0.36), Vector3(0.32, 0.12, 0.84), Color("7a4a34"))
			k.box(Vector3(0, 0.68, -0.38), Vector3(0.46, 0.68, 0.1), paint, tag, Basis(Vector3.RIGHT, 0.2))
			k.box(Vector3(0, 0.66, -0.45), Vector3(0.08, 0.5, 0.06), chrome, MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.2))
			k.box(Vector3(0, 0.5, -0.62), Vector3(0.22, 0.2, 0.46), paint, tag)
			k.box(Vector3(0, 1.03, -0.45), Vector3(0.3, 0.18, 0.2), paint, tag)
			k.cyl(Vector3(0, 1.04, -0.57), 0.1, 0.06, lamp, 8, -1, Vector2(0, 2.0), Basis(Vector3.RIGHT, PI / 2))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.215 * s, 0.56, 0.42), Vector3(0.02, 0.05, 0.5), chrome)
			k.box(Vector3(0.2, 0.3, 0.5), Vector3(0.1, 0.12, 0.42), chrome)
		"dien": # electric: slabs, a glowing line and no exhaust
			var paint := Color.WHITE if own else Color("f3f5f4")
			var glow := Color("4fe0d0")
			k.box(Vector3(0, 0.36, 0.0), Vector3(0.3, 0.16, 0.6), dark)
			k.box(Vector3(0, 0.62, 0.42), Vector3(0.28, 0.3, 0.7), paint, tag)
			k.box(Vector3(0, 0.79, 0.38), Vector3(0.28, 0.07, 0.84), seat)
			k.box(Vector3(0, 0.7, -0.4), Vector3(0.36, 0.62, 0.07), paint, tag, Basis(Vector3.RIGHT, 0.24))
			k.box(Vector3(0, 0.7, -0.445), Vector3(0.05, 0.56, 0.03), glow, Vector2(0, 1.6), Basis(Vector3.RIGHT, 0.24))
			k.box(Vector3(0, 0.6, -0.62), Vector3(0.15, 0.04, 0.4), dark)
			k.box(Vector3(0, 1.02, -0.48), Vector3(0.34, 0.1, 0.14), dark)
			k.box(Vector3(0, 1.02, -0.56), Vector3(0.3, 0.05, 0.03), lamp, Vector2(0, 2.2))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.145 * s, 0.6, 0.42), Vector3(0.015, 0.04, 0.6), glow, Vector2(0, 1.6))
			k.cyl(Vector3(0, 0.3, 0.58), 0.15, 0.2, chrome, 10, -1, MeshKit.PLAIN, Basis(Vector3.BACK, PI / 2)) # hub motor
		"trau150": # workhorse: a long tank, crash bars and racks fore and aft
			var paint := Color.WHITE if own else Color("2f5d46")
			k.box(Vector3(0, 0.4, 0.0), Vector3(0.34, 0.3, 0.42), Color("6c6f76"))
			k.box(Vector3(0, 0.78, -0.16), Vector3(0.32, 0.24, 0.46), paint, tag)
			k.box(Vector3(0, 0.62, 0.42), Vector3(0.3, 0.2, 0.7), paint, tag)
			k.box(Vector3(0, 0.8, 0.38), Vector3(0.34, 0.12, 0.74), seat)
			k.box(Vector3(0, 1.0, -0.5), Vector3(0.28, 0.22, 0.14), dark)
			k.cyl(Vector3(0, 1.0, -0.6), 0.11, 0.08, lamp, 8, -1, Vector2(0, 2.0), Basis(Vector3.RIGHT, PI / 2))
			k.box(Vector3(0, 0.66, -0.62), Vector3(0.17, 0.05, 0.5), paint, tag)
			for s in [-1.0, 1.0]:
				_bar(k, Vector3(0.12 * s, 0.98, -0.46), Vector3(0.12 * s, 0.32, -0.62), 0.07, chrome)
				_bar(k, Vector3(0.16 * s, 0.72, 0.5), Vector3(0.16 * s, 0.34, 0.58), 0.08, Color("d8b13f"))
				_bar(k, Vector3(0.3 * s, 0.3, -0.2), Vector3(0.3 * s, 0.68, -0.26), 0.05, chrome)
				_bar(k, Vector3(0.3 * s, 0.68, -0.26), Vector3(0.0, 0.7, -0.36), 0.05, chrome)
			k.box(Vector3(0, 1.16, -0.68), Vector3(0.42, 0.04, 0.32), dark)
			k.box(Vector3(0.2, 0.34, 0.5), Vector3(0.1, 0.12, 0.66), chrome)
		"gio155": # sharp nose, high tail
			var paint := Color.WHITE if own else Color("1f56c4")
			var hot := Color("ff7a2a")
			k.box(Vector3(0, 0.42, -0.02), Vector3(0.28, 0.26, 0.42), Color("4a4c54"))
			k.box(Vector3(0, 0.72, -0.12), Vector3(0.26, 0.2, 0.42), paint, tag, Basis(Vector3.RIGHT, -0.12))
			k.box(Vector3(0, 0.7, 0.5), Vector3(0.2, 0.16, 0.7), paint, tag, Basis(Vector3.RIGHT, -0.22))
			k.box(Vector3(0, 0.82, 0.36), Vector3(0.24, 0.08, 0.62), seat, MeshKit.PLAIN, Basis(Vector3.RIGHT, -0.08))
			k.box(Vector3(0, 0.88, -0.54), Vector3(0.3, 0.3, 0.24), paint, tag, Basis(Vector3.RIGHT, 0.5))
			k.box(Vector3(0, 1.12, -0.52), Vector3(0.22, 0.2, 0.03), Color("26313c"), MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.6))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.08 * s, 0.9, -0.67), Vector3(0.1, 0.05, 0.04), lamp, Vector2(0, 2.4), Basis(Vector3.BACK, 0.35 * s))
				k.box(Vector3(0.17 * s, 0.56, -0.2), Vector3(0.05, 0.34, 0.4), paint, tag, Basis(Vector3.RIGHT, 0.4))
				k.box(Vector3(0.2 * s, 0.56, -0.2), Vector3(0.02, 0.06, 0.42), hot, MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.4))
				_bar(k, Vector3(0.09 * s, 0.86, -0.46), Vector3(0.09 * s, 0.32, -0.62), 0.06, Color("d8b13f"))
			k.box(Vector3(0, 0.62, -0.62), Vector3(0.15, 0.04, 0.42), paint, tag)
			k.box(Vector3(0.18, 0.44, 0.56), Vector3(0.12, 0.14, 0.46), dark, MeshKit.PLAIN, Basis(Vector3.RIGHT, 0.2))
		_:
			_scooter(k, Color.WHITE if own else Color("c8322d"), tag, false)
	if id != "song110":
		k.box(Vector3(0, 1.08, -0.4), Vector3(0.7, 0.05, 0.06), dark)
		k.box(Vector3(0, 0.7, 0.86), Vector3(0.2, 0.08, 0.05), Color("e02b20"), Vector2(0, 1.4))

## Which of the six racks fits that many cargo slots.
static func rack_size(slots: int) -> int:
	var n := 0
	for most in [8, 11, 15, 19, 25]:
		n += int(slots > most)
	return n

## You on the bike, in what you are wearing (GS.worn).
static func hero_rider(worn: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var cloth := _cloth(worn.clothes)
	_rider(k, cloth, MeshKit.PLAIN, HAIR, MeshKit.PLAIN, HAIR_SIZE, false)
	if worn.clothes in SHORT_SLEEVES:
		for s in [-1.0, 1.0]:
			k.box(Vector3(0.265 * s, 1.165, -0.21), Vector3(0.125, 0.14, 0.28), SKIN, MeshKit.PLAIN, Basis(Vector3.RIGHT, -0.25))
	if worn.watch != "":
		k.box(Vector3(-0.28, 1.125, -0.29), Vector3(0.14, 0.15, 0.06), WATCHES[worn.watch])
	k.xf = Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0, 1.18, 0.2))
	_clothes(k, worn.clothes)
	k.xf = Transform3D(Basis.IDENTITY, Vector3(0, 1.69, 0.16))
	_hat(k, worn.hat)
	_face_mask(k, worn.get("mask", ""))
	return k.build()

## The rider on foot beside the bike, one hand on the bar and one on the seat.
static func hero_walker(worn: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var cloth := _cloth(worn.clothes)
	var lean := Basis(Vector3.RIGHT, -0.22)
	k.box(Vector3(0, 1.17, 0.05), Vector3(0.42, 0.6, 0.27), cloth, MeshKit.PLAIN, lean)
	k.box(Vector3(0, 1.58, -0.06), Vector3(0.22, 0.22, 0.24), SKIN)
	k.box(Vector3(0, 1.7, -0.04), HAIR_SIZE, HAIR)
	for arm in [[Vector3(-0.24, 1.38, -0.02), Vector3(0.2, 1.12, -0.46)], [Vector3(0.24, 1.38, 0.0), Vector3(0.5, 0.95, 0.1)]]: # to the left grip, and to the seat
		_bar(k, arm[0], arm[1], 0.12, cloth)
		if worn.clothes in SHORT_SLEEVES:
			_bar(k, arm[0].lerp(arm[1], 0.45), arm[1], 0.13, SKIN)
	k.box(Vector3(0.27, 1.11, -0.5), Vector3(0.11, 0.1, 0.12), SKIN)
	k.box(Vector3(0.53, 0.9, 0.12), Vector3(0.11, 0.1, 0.12), SKIN)
	if worn.watch != "":
		k.box(Vector3(0.15, 1.15, -0.41), Vector3(0.15, 0.15, 0.07), WATCHES[worn.watch])
	k.xf = Transform3D(lean, Vector3(0, 1.17, 0.05))
	_clothes(k, worn.clothes)
	k.xf = Transform3D(Basis.IDENTITY, Vector3(0, 1.7, -0.04))
	_hat(k, worn.hat)
	_face_mask(k, worn.get("mask", ""))
	return k.build()

## On the same head as the hat, its middle at c.
static func _face_mask(k: MeshKit, id: String) -> void:
	var c := Vector3(0, -0.11, -0.02)
	match id:
		"cloth":
			k.box(c + Vector3(0, -0.05, -0.115), Vector3(0.23, 0.12, 0.05), Color("7f9fd0"))
			k.box(c + Vector3(0, -0.01, 0), Vector3(0.235, 0.02, 0.25), Color("f4f0e4"))
		"ninja": # over the neck and ears as well, flowers on it
			k.box(c + Vector3(0, -0.06, 0), Vector3(0.25, 0.17, 0.27), Color("d9688f"))
			k.box(c + Vector3(0, -0.16, 0.03), Vector3(0.3, 0.08, 0.27), Color("c2557b"))
			for q in [[-0.07, -0.05], [0.06, -0.09], [0.0, 0.0]]:
				k.box(c + Vector3(q[0], q[1] - 0.02, 0.138), Vector3(0.05, 0.05, 0.02), Color("fbe3ea"))
				k.box(c + Vector3(q[0], q[1] - 0.02, -0.138), Vector3(0.05, 0.05, 0.02), Color("fbe3ea"))
		"carbon":
			k.box(c + Vector3(0, -0.05, -0.12), Vector3(0.23, 0.14, 0.07), Color("3a3d47"))
			k.box(c + Vector3(0.05, -0.06, -0.16), Vector3(0.07, 0.07, 0.02), Color("c9ccd2"))
			k.box(c + Vector3(0, -0.03, 0), Vector3(0.235, 0.025, 0.25), Color("23262e"))
		"gas": # two round filters
			k.box(c + Vector3(0, -0.05, -0.13), Vector3(0.2, 0.15, 0.09), Color("5b606c"))
			for s in [-1.0, 1.0]:
				k.cyl(c + Vector3(0.13 * s, -0.08, -0.15), 0.065, 0.08, Color("e06a9a"), 8, -1.0, MeshKit.PLAIN, Basis(Vector3.BACK, PI / 2))
			for y in [-0.06, 0.03]:
				k.box(c + Vector3(0, y, 0), Vector3(0.235, 0.025, 0.25), Color("23262e"))

const HAIR := Color("201c1c")
const HAIR_SIZE := Vector3(0.26, 0.1, 0.3) ## low enough to stay under a pointed hat
const SHORT_SLEEVES := ["flag", "trada", "apron", "overalls"]
const CLOTHS := {"flag": Color("d4291f"), "denim": Color("4a6a94"), "poncho": Color("4fa6dc"),
	"sun": Color("d98fb4"), "armour": Color("26282f"), "suit": Color("2b3654"), "aodai": Color("b8243c"), "vest": CLUB, "waders": Color("d9d2c0"), "trada": Color("8a9a3c"), "apron": Color("eeebe2"), "overalls": Color("e8dfc8")}
const WATCHES := {"plastic": Color("e8518a"), "leather": Color("8a5230"), "rubber": Color("2c2e36"), "elastic": Color("35c96f"), "sport": Color("f08a3c"), "gold": Color("ffd35c"), "stop": Color("c9ccd2"), "mechanic": Color("33557f"), "thermos": Color("b5462f"), "sos": CLUB}

static func _cloth(id: String) -> Color:
	return CLOTHS.get(id, Color("17a04a"))

## What goes on over a shirt of that colour. The origin is the middle of the chest, +z the back.
static func _clothes(k: MeshKit, id: String) -> void:
	var white := Color("eef7ee")
	match id:
		"flag":
			k.star(Vector3(0, 0.04, 0.146), 0.15, 0.02, Color("ffd22e"))
		"denim":
			k.box(Vector3(0, 0.27, 0.02), Vector3(0.36, 0.08, 0.3), Color("d9d2c0"))
			k.box(Vector3(0, 0.1, 0.145), Vector3(0.4, 0.025, 0.02), Color("c9a25a"))
			k.box(Vector3(0, -0.26, 0), Vector3(0.44, 0.06, 0.3), Color("36506f"))
		"poncho": # a cape over everything down to the seat
			k.box(Vector3(0, -0.02, 0.02), Vector3(0.56, 0.62, 0.36), Color("4fa6dc"))
			k.box(Vector3(0, -0.3, 0.08), Vector3(0.68, 0.24, 0.5), Color("5fb4e8"))
			k.box(Vector3(0, 0.31, 0.06), Vector3(0.3, 0.08, 0.26), Color("3f8fc4"))
		"waders": # rubber up to the chest, on braces
			k.box(Vector3(0, -0.12, 0), Vector3(0.45, 0.38, 0.31), Color("4d6b3a"))
			k.box(Vector3(0, 0.06, 0), Vector3(0.46, 0.04, 0.32), Color("33492a"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.11 * s, 0.19, 0), Vector3(0.05, 0.24, 0.31), Color("33492a"))
			k.box(Vector3(0, -0.31, 0.02), Vector3(0.48, 0.12, 0.36), Color("405a31"))
		"trada": # a glass of iced tea on the back
			k.box(Vector3(0, 0.03, 0.145), Vector3(0.17, 0.24, 0.02), Color("e8f4f0"))
			k.box(Vector3(0, 0.0, 0.15), Vector3(0.13, 0.16, 0.02), Color("d99a3c"))
			for x in [-0.03, 0.035]:
				k.box(Vector3(x, 0.05 + x * 0.5, 0.156), Vector3(0.05, 0.05, 0.02), Color("fbfdfc"))
		"apron": # tied at the back over a white shirt
			k.box(Vector3(0, -0.06, -0.145), Vector3(0.36, 0.5, 0.02), Color("a8322a"))
			k.box(Vector3(0, -0.14, 0), Vector3(0.44, 0.06, 0.3), Color("a8322a"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.06 * s, -0.2, 0.156), Vector3(0.05, 0.16, 0.02), Color("a8322a"), MeshKit.PLAIN, Basis(Vector3.BACK, 0.35 * s))
				k.box(Vector3(0.1 * s, 0.28, 0), Vector3(0.05, 0.05, 0.3), Color("a8322a"))
		"overalls": # blue, with braces crossed on the back and a spanner in the pocket
			var blue := Color("33557f")
			k.box(Vector3(0, -0.16, 0), Vector3(0.45, 0.32, 0.31), blue)
			k.box(Vector3(0, 0.08, -0.145), Vector3(0.28, 0.2, 0.02), blue)
			for s in [-1.0, 1.0]:
				k.box(Vector3(0, 0.15, 0.145), Vector3(0.05, 0.4, 0.025), blue, MeshKit.PLAIN, Basis(Vector3.BACK, 0.6 * s))
				k.box(Vector3(0.12 * s, 0.31, 0), Vector3(0.05, 0.03, 0.3), blue)
			k.box(Vector3(0.12, -0.16, 0.16), Vector3(0.12, 0.13, 0.02), Color("26405f"))
			k.box(Vector3(0.12, -0.07, 0.165), Vector3(0.03, 0.14, 0.02), Color("c9ccd2"))
		"sun": # with a hood, down the back
			k.box(Vector3(0, 0.29, 0.1), Vector3(0.34, 0.14, 0.18), Color("e8adc8"))
			for y in [-0.12, 0.08]:
				k.box(Vector3(0, y, 0), Vector3(0.43, 0.04, 0.29), Color("f4d3e2"))
		"belt":
			k.box(Vector3(0, 0.12, 0.145), Vector3(0.36, 0.1, 0.02), white, Vector2(0, 0.5))
			k.box(Vector3(0, -0.2, 0), Vector3(0.45, 0.16, 0.31), Color("7a4a2a"))
			k.box(Vector3(0, -0.2, 0.15), Vector3(0.2, 0.2, 0.03), Color("5a3520"))
		"vest": # the riders' club: bright bands and a badge on the back
			for y in [-0.14, 0.12]:
				k.box(Vector3(0, y, 0), Vector3(0.435, 0.06, 0.295), Color("fff6d0"), Vector2(0, 0.8))
			k.box(Vector3(0, 0.0, 0.146), Vector3(0.2, 0.14, 0.02), Color("23262e"))
		"armour":
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.23 * s, 0.2, -0.04), Vector3(0.16, 0.16, 0.26), Color("e2483a"))
			for i in 4: # a spine guard
				k.box(Vector3(0, 0.18 - i * 0.12, 0.15), Vector3(0.16 - i * 0.015, 0.09, 0.05), Color("5b606c"))
		"suit":
			k.box(Vector3(0, 0.29, 0), Vector3(0.24, 0.06, 0.26), Color("f4f0e4"))
			k.box(Vector3(0, 0.12, -0.145), Vector3(0.14, 0.32, 0.02), Color("f4f0e4"))
			k.box(Vector3(0, 0.1, -0.158), Vector3(0.05, 0.3, 0.02), Color("c8322d"))
			k.box(Vector3(0, -0.2, 0.146), Vector3(0.02, 0.2, 0.02), Color("1c2439"))
		"aodai": # the long tail lies over the seat
			k.box(Vector3(0, -0.3, 0.16), Vector3(0.4, 0.16, 0.12), Color("b8243c"))
			k.box(Vector3(0, -0.4, 0.2), Vector3(0.36, 0.18, 0.06), Color("9a1c31"))
			k.box(Vector3(0, 0.3, 0), Vector3(0.24, 0.08, 0.26), Color("d9a93c"))
			for y in [-0.08, 0.06]:
				k.box(Vector3(0.08 * signf(y), y, 0.145), Vector3(0.1, 0.1, 0.02), Color("e8c25a"))
		_:
			k.box(Vector3(0, 0.04, 0.145), Vector3(0.36, 0.1, 0.03), white, Vector2(0, 0.5))

## On a head whose crown is the origin, facing -z.
static func _hat(k: MeshKit, id: String) -> void:
	var shell := Vector3(0.34, 0.2, 0.37)
	match id:
		"cap":
			k.box(Vector3(0, 0.02, 0.01), Vector3(0.31, 0.17, 0.35), Color("2f5fb0"))
			k.box(Vector3(0, -0.04, -0.24), Vector3(0.27, 0.035, 0.2), Color("24498a"))
		"chef": # tall and puffed out
			k.cyl(Vector3(0, 0.0, 0), 0.19, 0.16, Color("e4e6e8"), 10)
			k.cyl(Vector3(0, 0.17, 0), 0.2, 0.18, Color("fbfbf8"), 10, 0.27)
			k.cyl(Vector3(0, 0.3, 0), 0.27, 0.08, Color("fbfbf8"), 10, 0.2)
		"bowl": # upright, noodles, beef and spring onion showing
			k.cyl(Vector3(0, 0.02, 0), 0.18, 0.2, Color("f4f0e4"), 10, 0.3)
			k.cyl(Vector3(0, 0.07, 0), 0.268, 0.03, Color("3f6fb8"), 10, 0.28)
			k.cyl(Vector3(0, 0.125, 0), 0.26, 0.03, Color("e8c98a"), 10)
			for i in 5:
				k.box(Vector3(cos(i * 1.3) * 0.14, 0.15, sin(i * 1.3) * 0.14), Vector3(0.1, 0.03, 0.07), [Color("a8553c"), Color("4f9a3c")][i % 2])
			for x in [0.05, 0.1]:
				k.box(Vector3(x, 0.26, 0.05), Vector3(0.025, 0.3, 0.025), Color("8a5230"), MeshKit.PLAIN, Basis(Vector3.BACK, -0.35))
		"mu_coi": # a sun helmet with a small red badge
			var olive := Color("6d7a45")
			k.cyl(Vector3(0, -0.04, 0), 0.34, 0.05, olive.darkened(0.12), 10, 0.3)
			k.cyl(Vector3(0, 0.05, 0), 0.25, 0.18, olive, 10, 0.16)
			k.box(Vector3(0, 0.05, -0.21), Vector3(0.07, 0.07, 0.04), Color("e02b20"))
		"beanie":
			k.box(Vector3(0, 0.03, 0.01), Vector3(0.31, 0.22, 0.34), Color("9a3448"))
			k.box(Vector3(0, -0.06, 0.01), Vector3(0.34, 0.08, 0.37), Color("e0d6c0"))
			k.box(Vector3(0, 0.18, 0.01), Vector3(0.11, 0.1, 0.11), Color("e0d6c0"))
		"non_la":
			k.cyl(Vector3(0, 0.07, 0), 0.4, 0.27, Color("ecd49a"), 12, 0.0)
			k.cyl(Vector3(0, -0.055, 0), 0.41, 0.025, Color("c9a55e"), 12)
		"helmet":
			k.box(Vector3(0, 0.01, 0), shell, Color("3f7fe8"))
			k.box(Vector3(0, -0.05, -0.23), Vector3(0.28, 0.035, 0.12), Color("2f62bd"))
		"fullface":
			k.box(Vector3(0, -0.06, -0.01), Vector3(0.36, 0.38, 0.42), Color("d8382c"))
			k.box(Vector3(0, -0.06, -0.22), Vector3(0.31, 0.13, 0.03), Color("1d3a4c"))
			k.box(Vector3(0, 0.135, 0.0), Vector3(0.1, 0.02, 0.4), Color("f4f0e4"))
		"club":
			k.box(Vector3(0, 0.01, 0), shell, CLUB)
			k.box(Vector3(0, 0.115, 0), Vector3(0.1, 0.02, 0.38), Color("fff6d0"), Vector2(0, 0.6))
			k.box(Vector3(0, -0.05, -0.23), Vector3(0.28, 0.035, 0.12), Color("23262e"))
		"snorkel": # a mask pushed up over a helmet, and the tube beside it
			k.box(Vector3(0, 0.01, 0), shell, Color("2f8f8a"))
			k.box(Vector3(0, 0.02, -0.2), Vector3(0.32, 0.15, 0.06), Color("23262e"))
			k.box(Vector3(0, 0.02, -0.235), Vector3(0.26, 0.1, 0.02), Color("a9dcec"))
			k.box(Vector3(0, 0.0, 0.0), Vector3(0.36, 0.04, 0.39), Color("23262e"))
			k.box(Vector3(0.21, 0.12, -0.04), Vector3(0.05, 0.46, 0.05), Color("f0b429"))
			k.box(Vector3(0.21, 0.33, -0.04), Vector3(0.055, 0.07, 0.055), Color("e2483a"))
		"visor":
			k.box(Vector3(0, 0.01, 0), shell, Color("f0b429"))
			k.box(Vector3(0, -0.1, -0.21), Vector3(0.32, 0.22, 0.03), Color("a9dcec"))
		"retro": # an open one in cream, goggles pushed up
			k.box(Vector3(0, 0.02, 0.01), shell, Color("ead9ae"))
			k.box(Vector3(0, 0.02, 0.01), Vector3(0.07, 0.21, 0.38), Color("a8432f"))
			k.box(Vector3(0, 0.0, 0.01), Vector3(0.36, 0.045, 0.385), Color("6b3f22"))
			for s in [-1.0, 1.0]:
				k.box(Vector3(0.075 * s, 0.01, -0.2), Vector3(0.12, 0.09, 0.05), Color("8fd8ee"))
		"racing": # low and pointed, with a fin behind and a dark visor
			k.box(Vector3(0, -0.05, -0.01), Vector3(0.36, 0.36, 0.42), Color("22252d"))
			k.box(Vector3(0, -0.05, -0.22), Vector3(0.31, 0.12, 0.03), Color("e08a2e"))
			k.box(Vector3(0, 0.12, 0.0), Vector3(0.12, 0.03, 0.41), Color("f4d21f"))
			k.box(Vector3(0, 0.13, 0.22), Vector3(0.28, 0.05, 0.12), Color("f4d21f"))
			for i in 4:
				k.box(Vector3(-0.12 + 0.08 * i, -0.02 - 0.08 * (i % 2), 0.205), Vector3(0.08, 0.08, 0.02), Color("f4f0e4"))
		"porter": # a flat cap with a pad to rest a crate on
			k.box(Vector3(0, 0.0, 0.0), Vector3(0.32, 0.14, 0.36), Color("8a6a44"))
			k.cyl(Vector3(0, 0.08, 0.01), 0.23, 0.07, Color("c23a2e"), 10, 0.2)
			k.box(Vector3(0, -0.04, -0.21), Vector3(0.26, 0.035, 0.13), Color("6b5032"))
		"cat":
			k.box(Vector3(0, 0.01, 0), shell, Color("f08fb0"))
			for s in [-1.0, 1.0]:
				k.cyl(Vector3(0.11 * s, 0.17, -0.02), 0.075, 0.14, Color("f08fb0"), 4, 0.0)
			k.box(Vector3(0, 0.0, 0.19), Vector3(0.12, 0.05, 0.02), Color("f4f0e4"))
		_:
			k.box(Vector3.ZERO, Vector3(0.32, 0.2, 0.36), Color("17a04a"))
			k.box(Vector3(0, 0.03, 0.19), Vector3(0.2, 0.07, 0.02), Color("eef7ee"), Vector2(0, 0.5))

const ROPE := Color("c0392b")

## One big thing strapped across the rack from `y` up, seen best from behind. Returns how high it is.
static func _haul(k: MeshKit, what: String, half: float, y: float) -> float:
	var was := k.xf
	k.xf = was * Transform3D(Basis.IDENTITY, Vector3(0, y, 0.78))
	var h := 0.4
	var ropes := [-0.55, 0.55]
	match what:
		"Sofa", "Sofa chair": # facing backwards
			var cloth := Color("2f8f8a") if what == "Sofa" else Color("d9793c")
			var seats := 3 if what == "Sofa" else 1
			h = 0.72
			k.box(Vector3(0, 0.17, 0), Vector3(half * 2.0, 0.26, 0.62), cloth.darkened(0.2))
			k.box(Vector3(0, 0.45, -0.24), Vector3(half * 2.0, 0.54, 0.16), cloth)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * (half - 0.08), 0.34, 0.02), Vector3(0.16, 0.38, 0.6), cloth.darkened(0.08))
				for z in [-0.24, 0.24]:
					k.box(Vector3(s * (half - 0.08), 0.02, z), Vector3(0.06, 0.05, 0.06), Color("4a2f1c"))
			var wide := (half * 2.0 - 0.34) / seats
			for i in seats:
				var x := (i - (seats - 1) * 0.5) * wide
				k.box(Vector3(x, 0.35, 0.07), Vector3(wide - 0.03, 0.12, 0.46), cloth.lightened(0.18))
				k.box(Vector3(x, 0.53, -0.13), Vector3(wide - 0.05, 0.3, 0.09), cloth.lightened(0.1))
			ropes = [0.0] if seats == 1 else [-0.33, 0.33]
		"Bicycle": # standing across the rack
			h = 0.9
			var red := Color("d8382c")
			for s in [-1.0, 1.0]:
				var at := Vector3(s * (half - 0.33), 0.33, 0)
				k.cyl(at, 0.33, 0.05, Color("1c1c20"), 12, -1.0, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
				k.cyl(at, 0.27, 0.06, Color("b9bcc4"), 12, -1.0, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
				k.cyl(at, 0.05, 0.09, Color("3a3b42"), 6, -1.0, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
			var back := Vector3(-(half - 0.33), 0.33, 0)
			var front := Vector3(half - 0.33, 0.33, 0)
			var crank := Vector3(-0.08, 0.3, 0)
			var seat := Vector3(-0.2, 0.72, 0)
			var head := Vector3(0.36, 0.76, 0)
			for t in [[back, crank], [back, seat], [crank, seat], [crank, head], [seat, head], [head, front]]:
				_bar(k, t[0], t[1], 0.045, red)
			_bar(k, head, head + Vector3(-0.03, 0.12, 0), 0.04, Color("8d929e"))
			k.box(head + Vector3(-0.03, 0.13, 0), Vector3(0.05, 0.04, 0.46), Color("2c2e36"))
			k.box(seat + Vector3(0, 0.05, 0), Vector3(0.24, 0.06, 0.13), Color("2c2e36"))
			k.box(crank + Vector3(0, 0, 0.06), Vector3(0.16, 0.16, 0.02), Color("8d929e"))
			ropes = []
		"Flat-screen TV": # the screen looks back, foam on its corners
			h = 0.86
			k.box(Vector3(0, 0.44, 0), Vector3(half * 2.0, 0.82, 0.08), Color("16181f"))
			k.box(Vector3(0, 0.45, 0.042), Vector3(half * 2.0 - 0.1, 0.71, 0.01), Color("274a66"))
			k.box(Vector3(-half * 0.35, 0.58, 0.05), Vector3(half * 0.7, 0.07, 0.01), Color("5f8fb0"), MeshKit.PLAIN, Basis(Vector3.BACK, 0.7))
			for sx in [-1.0, 1.0]:
				for sy in [0.07, 0.81]:
					k.box(Vector3(sx * (half - 0.07), sy, 0), Vector3(0.17, 0.15, 0.15), Color("f0ede2"))
			ropes = [0.0]
		"Washing machine":
			h = 0.86
			k.box(Vector3(0, 0.42, 0), Vector3(0.78, 0.84, 0.64), Color("eef1f3"))
			k.box(Vector3(0, 0.76, 0.325), Vector3(0.74, 0.13, 0.02), Color("b9c2c9"))
			k.box(Vector3(0.24, 0.76, 0.34), Vector3(0.14, 0.05, 0.02), Color("35506a"))
			var out := Basis(Vector3.RIGHT, PI / 2)
			k.cyl(Vector3(0, 0.37, 0.33), 0.26, 0.05, Color("9aa3ab"), 14, -1.0, MeshKit.PLAIN, out)
			k.cyl(Vector3(0, 0.37, 0.35), 0.2, 0.05, Color("2b4256"), 14, -1.0, MeshKit.PLAIN, out)
			ropes = [-0.7, 0.7]
		"Rolled mattress":
			h = 0.62
			var side := Basis(Vector3.BACK, PI / 2)
			k.cyl(Vector3(0, 0.31, 0), 0.31, half * 2.0, Color("f0ede2"), 12, -1.0, MeshKit.PLAIN, side)
			for r in [[0.24, Color("8fb4d8")], [0.17, Color("f0ede2")], [0.09, Color("8fb4d8")]]:
				k.cyl(Vector3(0, 0.31, 0), r[0], half * 2.0 + 0.04 - r[0] * 0.1, r[1], 12, -1.0, MeshKit.PLAIN, side)
			for x in [-0.5, 0.0, 0.5]:
				k.cyl(Vector3(half * x, 0.31, 0), 0.325, 0.05, ROPE, 12, -1.0, MeshKit.PLAIN, side)
			ropes = []
		"Office desk": # upside down, legs in the air
			h = 0.3
			k.box(Vector3(0, 0.04, 0), Vector3(half * 2.0, 0.07, 0.66), Color("c08a52"))
			k.box(Vector3(half * 0.55, 0.21, 0), Vector3(half * 0.6, 0.28, 0.54), Color("9a6a3a"))
			for sx in [-1.0, 1.0]:
				for z in [-0.27, 0.27]:
					k.box(Vector3(sx * (half - 0.07), 0.4, z), Vector3(0.06, 0.66, 0.06), Color("3a3b42"))
			ropes = [-0.3]
		"Wardrobe": # on its back
			h = 0.5
			k.box(Vector3(0, 0.25, 0), Vector3(half * 2.0, 0.48, 0.66), Color("8a5230"))
			for x in [-0.5, 0.5]:
				k.box(Vector3(half * x, 0.25, 0.335), Vector3(half * 0.92, 0.4, 0.02), Color("a9693f"))
				k.box(Vector3(half * x * 0.25, 0.25, 0.35), Vector3(0.03, 0.14, 0.03), Color("e8c25a"))
		"Karaoke speaker":
			h = 0.92
			k.box(Vector3(0, 0.46, 0), Vector3(0.6, 0.9, 0.5), Color("23262e"))
			var face := Basis(Vector3.RIGHT, PI / 2)
			for c in [[0.28, 0.21], [0.68, 0.14]]:
				k.cyl(Vector3(0, c[0], 0.25), c[1], 0.05, Color("8d929e"), 12, -1.0, MeshKit.PLAIN, face)
				k.cyl(Vector3(0, c[0], 0.27), c[1] * 0.8, 0.05, Color("3a3b42"), 12, -1.0, MeshKit.PLAIN, face)
				k.cyl(Vector3(0, c[0], 0.29), c[1] * 0.3, 0.05, Color("e2483a"), 8, -1.0, MeshKit.PLAIN, face)
			ropes = []
		"Mini fridge":
			h = 0.72
			k.box(Vector3(0, 0.36, 0), Vector3(0.62, 0.7, 0.56), Color("e4ebee"))
			k.box(Vector3(0, 0.52, 0.285), Vector3(0.6, 0.02, 0.02), Color("8d98a0"))
			k.box(Vector3(-0.24, 0.34, 0.3), Vector3(0.04, 0.22, 0.04), Color("5b646c"))
			ropes = [0.3]
		"Gas bottle":
			h = 0.72
			k.cyl(Vector3(0, 0.27, 0), 0.26, 0.52, Color("4a7fb0"), 12)
			k.cyl(Vector3(0, 0.57, 0), 0.26, 0.1, Color("4a7fb0"), 12, 0.12)
			k.cyl(Vector3(0, 0.67, 0), 0.15, 0.1, Color("c9ccd2"), 10)
			k.cyl(Vector3(0, 0.27, 0), 0.27, 0.05, ROPE, 12)
			ropes = []
		"Kumquat tree":
			h = 0.5
			k.cyl(Vector3(0, 0.14, 0), 0.2, 0.28, Color("3f6fb8"), 8, 0.28)
			_bar(k, Vector3(0, 0.26, 0), Vector3(0, 0.6, 0), 0.07, Color("5b4334"))
			for i in 3:
				k.blob(Vector3(0, 0.62 + i * 0.27, 0), Vector3.ONE * (0.42 - i * 0.1), Color("3f7f36").lightened(i * 0.05), 8, 5)
			for i in 16:
				var up := i / 16.0
				var r := lerpf(0.42, 0.18, up)
				k.blob(Vector3(cos(i * 2.4) * r, 0.52 + up * 0.72, sin(i * 2.4) * r), Vector3.ONE * 0.065, Color("ff9a1f"), 5, 3)
			ropes = []
		"Cement bags":
			h = 0.56
			for i in 4:
				k.box(Vector3(0.03 * (i % 2), 0.07 + i * 0.14, 0), Vector3(half * 2.0 - 0.04 * (i % 2), 0.13, 0.58), Color("b9bab4").darkened(0.06 * (i % 2)))
				k.box(Vector3(0, 0.07 + i * 0.14, 0.295), Vector3(half, 0.07, 0.01), Color("2f62bd"))
		"Family altar": # a carved table with a red cloth
			h = 0.82
			k.box(Vector3(0, 0.76, 0), Vector3(half * 2.0, 0.1, 0.6), Color("6b2f1a"))
			k.box(Vector3(0, 0.55, 0), Vector3(half * 1.8, 0.3, 0.5), Color("8a3f22"))
			k.box(Vector3(0, 0.56, 0.256), Vector3(half * 1.5, 0.2, 0.01), Color("e8b04a"))
			k.box(Vector3(0, 0.68, 0.305), Vector3(half * 0.8, 0.26, 0.01), Color("c8372d"))
			for s in [-1.0, 1.0]:
				for z in [-0.22, 0.22]:
					k.box(Vector3(s * (half - 0.14), 0.2, z), Vector3(0.12, 0.42, 0.1), Color("6b2f1a"))
			ropes = [-0.75, 0.75]
		"Double fridge": # lying on its back
			h = 0.66
			k.box(Vector3(0, 0.32, 0), Vector3(half * 2.0, 0.64, 0.7), Color("aeb8bf"))
			k.box(Vector3(half * 0.2, 0.32, 0.355), Vector3(0.02, 0.6, 0.01), Color("5b646c"))
			for x in [0.08, 0.32]:
				k.box(Vector3(half * x, 0.42, 0.37), Vector3(0.04, 0.26, 0.04), Color("5b646c"))
		"Stone lions": # a pair, for a gate
			h = 0.8
			for s in [-1.0, 1.0]:
				var x: float = s * half * 0.52
				var stone := Color("a7a69c")
				k.box(Vector3(x, 0.07, 0), Vector3(half * 0.86, 0.14, 0.5), stone.darkened(0.2))
				k.box(Vector3(x, 0.32, -0.04), Vector3(0.34, 0.38, 0.4), stone)
				k.box(Vector3(x, 0.62, 0.04), Vector3(0.36, 0.32, 0.34), stone.lightened(0.08))
				k.box(Vector3(x, 0.56, 0.22), Vector3(0.2, 0.12, 0.08), stone.darkened(0.12))
				for q in [-0.09, 0.09]:
					k.box(Vector3(x + q, 0.68, 0.215), Vector3(0.05, 0.05, 0.02), Color("23262e"))
					k.box(Vector3(x + q, 0.24, 0.2), Vector3(0.1, 0.22, 0.1), stone)
			ropes = [0.0]
		"Upright piano":
			h = 1.0
			var wood := Color("2a1a14")
			k.box(Vector3(0, 0.5, -0.1), Vector3(half * 2.0, 1.0, 0.4), wood)
			k.box(Vector3(0, 0.52, 0.2), Vector3(half * 2.0, 0.09, 0.28), wood.lightened(0.08))
			k.box(Vector3(0, 0.58, 0.22), Vector3(half * 1.8, 0.04, 0.2), Color("f4f0e4"))
			for i in 15:
				if i % 7 not in [2, 6]:
					k.box(Vector3((i - 7) * half * 0.118, 0.61, 0.18), Vector3(0.04, 0.03, 0.11), Color("16181f"))
			k.box(Vector3(0, 0.8, 0.105), Vector3(half * 1.5, 0.22, 0.01), Color("4a2f1c"))
			ropes = [-0.8, 0.8]
		"Steel safe":
			h = 0.84
			k.box(Vector3(0, 0.42, 0), Vector3(half * 2.0, 0.84, 0.72), Color("46525e"))
			k.box(Vector3(0, 0.42, 0.365), Vector3(half * 1.7, 0.7, 0.02), Color("5d6b78"))
			k.cyl(Vector3(0.05, 0.46, 0.38), 0.13, 0.05, Color("d8b04a"), 10, -1.0, MeshKit.PLAIN, Basis(Vector3.RIGHT, PI / 2))
			k.box(Vector3(-0.22, 0.46, 0.39), Vector3(0.05, 0.2, 0.04), Color("d8b04a"))
			ropes = [-0.85, 0.85]
		"Truck engine":
			h = 0.78
			k.box(Vector3(0, 0.05, 0), Vector3(half * 2.0, 0.1, 0.7), Color("9a6a3a"))
			k.box(Vector3(0, 0.34, 0), Vector3(half * 1.6, 0.46, 0.5), Color("5a5f66"))
			k.box(Vector3(0, 0.63, 0), Vector3(half * 1.4, 0.14, 0.34), Color("c8372d"))
			for i in 4:
				_bar(k, Vector3((i - 1.5) * half * 0.36, 0.5, 0.22), Vector3((i - 1.5) * half * 0.36, 0.24, 0.36), 0.08, Color("8a5a3c"))
			k.cyl(Vector3(half * 0.88, 0.34, 0), 0.24, 0.06, Color("2c2e36"), 12, -1.0, MeshKit.PLAIN, Basis(Vector3.BACK, PI / 2))
			ropes = [-0.5]
		"Beer crate":
			h = 0.62
			for i in 2:
				k.box(Vector3(0, 0.15 + i * 0.31, 0), Vector3(half * 2.0, 0.29, 0.5), [Color("d8a02c"), Color("c8372d")][i])
				k.box(Vector3(0, 0.2 + i * 0.31, 0.255), Vector3(half * 1.0, 0.08, 0.01), Color("2c1c14"))
			for i in 10:
				k.cyl(Vector3((i % 5 - 2) * half * 0.36, 0.64, -0.12 + 0.24 * (i / 5)), 0.05, 0.08, Color("6b3a1c"), 6)
		"Sack of rice":
			h = 0.46
			k.blob(Vector3(0, 0.16, 0), Vector3(half, 0.17, 0.32), Color("e4dcc2"), 10, 5)
			k.blob(Vector3(0.03, 0.36, 0), Vector3(half * 0.92, 0.15, 0.3), Color("d6cba8"), 10, 5)
			k.box(Vector3(0.03, 0.36, 0.29), Vector3(0.3, 0.12, 0.02), Color("4f9a3c"))
		_:
			k.box(Vector3(0, 0.2, 0), Vector3(half * 2.0, 0.4, 0.5), Color("a9794a"))
	for s in ropes:
		k.box(Vector3(half * s, h * 0.5, 0), Vector3(0.05, h + 0.02, 0.69), ROPE)
	k.xf = was
	return h

## Rear rack that grows with the cargo upgrade; fill 0..1 stacks loose parcels.
## `bulky`: [name, half width] of each big thing, which lie across the top (GameState.HEAVY).
static func cargo(level: int, fill: float, bulky := [], odd := []) -> ArrayMesh:
	var k := MeshKit.new()
	var w: float = [0.5, 0.62, 0.7, 0.78, 0.86, 0.92][level]
	var tall: float = [0.42, 0.55, 0.66, 0.8, 0.95, 1.1][level]
	var green := Color("128a3f")
	k.box(Vector3(0, 0.88, 0.72), Vector3(w * 0.8, 0.05, 0.6), Color("3a3b42"))
	k.box(Vector3(0, 0.92 + tall * 0.5, 0.78), Vector3(w, tall, 0.56), green)
	k.box(Vector3(0, 0.92 + tall * 0.55, 1.07), Vector3(w * 0.7, tall * 0.3, 0.02), Color("eef7ee"), Vector2(0, 0.6))
	k.box(Vector3(0, 0.94 + tall, 0.78), Vector3(w + 0.04, 0.05, 0.6), Color("0c6b2f"))
	if level >= 2:
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.42, 0.66, 0.66), Vector3(0.26, 0.42, 0.6), Color("2c5f8a") if level < 4 else green)
	var top := 0.965 + tall
	for what in odd: # special jobs ride on top, where everyone can see them
		match what:
			"cake":
				k.cyl(Vector3(0, top + 0.03, 0.78), 0.36, 0.05, Color("d9b860"), 12)
				for i in 3:
					k.cyl(Vector3(0, top + 0.16 + i * 0.21, 0.78), 0.32 - i * 0.09, 0.2, Color("fff6ee"), 12)
					k.cyl(Vector3(0, top + 0.09 + i * 0.21, 0.78), 0.335 - i * 0.09, 0.05, Color("ff9ec4"), 12)
				k.box(Vector3(0, top + 0.72, 0.78), Vector3(0.1, 0.13, 0.06), Color("d8342b"))
				top += 0.8
			"fish":
				k.box(Vector3(0, top + 0.2, 0.78), Vector3(0.62, 0.4, 0.46), Color("5fb8dc"), Vector2(0, 0.15))
				k.box(Vector3(0, top + 0.41, 0.78), Vector3(0.66, 0.05, 0.5), Color("e8f4f8"))
				for i in 3:
					k.box(Vector3(-0.2 + i * 0.2, top + 0.14 + 0.07 * (i % 2), 1.015), Vector3(0.14, 0.07, 0.02), Color("ff8a2e"))
				top += 0.45
			"bowl": # a round one, on a ring of straw
				k.cyl(Vector3(0, top + 0.04, 0.78), 0.26, 0.08, Color("c9a35a"), 12)
				k.blob(Vector3(0, top + 0.3, 0.78), Vector3(0.33, 0.27, 0.3), Color("6cc3e6"), 12, 6)
				k.cyl(Vector3(0, top + 0.54, 0.78), 0.2, 0.05, Color("e8f4f8"), 12)
				k.box(Vector3(-0.08, top + 0.33, 1.07), Vector3(0.17, 0.09, 0.04), Color("ff8a2e"))
				k.box(Vector3(0.05, top + 0.33, 1.07), Vector3(0.06, 0.14, 0.03), Color("ff8a2e"))
				k.box(Vector3(0.14, top + 0.2, 1.03), Vector3(0.12, 0.07, 0.04), Color("ffb03a"))
				top += 0.57
			"vase": # blue on white, standing in straw
				var white := Color("f4f6f8")
				var blue := Color("2f5fb8")
				k.cyl(Vector3(0, top + 0.05, 0.78), 0.3, 0.1, Color("c9a35a"), 12)
				k.cyl(Vector3(0, top + 0.21, 0.78), 0.15, 0.22, white, 12, 0.27)
				k.cyl(Vector3(0, top + 0.36, 0.78), 0.275, 0.08, blue, 12)
				k.cyl(Vector3(0, top + 0.5, 0.78), 0.27, 0.2, white, 12, 0.12)
				k.cyl(Vector3(0, top + 0.63, 0.78), 0.115, 0.06, blue, 12)
				k.cyl(Vector3(0, top + 0.72, 0.78), 0.1, 0.12, white, 12, 0.17)
				top += 0.78
			"peach":
				k.cyl(Vector3(0, top + 0.14, 0.78), 0.2, 0.28, Color("8a3f2a"), 8, 0.26)
				_blossom(k, Vector3(0, top + 0.26, 0.78), 0.92)
				top += 0.5
			"fridge": # strapped down on its side
				k.box(Vector3(0, top + 0.3, 0.78), Vector3(1.72, 0.6, 0.6), Color("e4ebee"))
				k.box(Vector3(0.28, top + 0.3, 1.085), Vector3(0.03, 0.56, 0.02), Color("8d98a0"))
				k.box(Vector3(0.18, top + 0.46, 1.1), Vector3(0.05, 0.05, 0.05), Color("5b646c"))
				for s in [-0.5, 0.6]:
					k.box(Vector3(s, top + 0.3, 0.78), Vector3(0.06, 0.63, 0.63), Color("e0641e"))
				top += 0.6
	if not bulky.is_empty():
		var y := top
		for b in bulky:
			y += _haul(k, b[0], b[1], y)
	elif fill > 0.35 and odd.is_empty():
		k.box(Vector3(-0.05, 1.1 + tall, 0.76), Vector3(w * 0.75, 0.3, 0.44), Color("c1935c"))
		k.box(Vector3(-0.05, 1.1 + tall, 0.76), Vector3(w * 0.77, 0.05, 0.46), Color("e8dfc8"))
	if bulky.is_empty() and odd.is_empty() and fill > 0.75:
		k.box(Vector3(0.06, 1.38 + tall, 0.76), Vector3(w * 0.55, 0.26, 0.36), Color("a87846"))
	return k.build()
