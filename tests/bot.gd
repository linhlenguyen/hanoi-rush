extends Node
## Self-driving courier used for automated play-tests:
##   godot --path . -- --bot [--days=N] [--day=N] [--from=MIN] [--until=MIN]
##                          [--shots=DIR] [--report=FILE] [--tour] [--ui] [--iso]
## It uses the same planner, handling and economy as a person would.

var game: Node
var args: PackedStringArray
var days := 1
var shots := ""
var report := ""
var _t := 0.0
var _shot_t := 0.0
var _shot_n := 0
var _stuck := 0.0
var _rev := 0.0
var _last := Vector2.ZERO
var _begun := false
var _busy := false
var unstick := 0
var results := []
var crashes := 0
var worst_ms := 0.0
var _path := PackedVector2Array()
var _ids := []
var _repath := 0.0
var _wary := 0.0
var _ms := 0.0
var _every := 0
var _until := 99999.0
var _stand := 0.0
var _stand_n := 0
var _near: Array = []
var _ms_n := 0

func opt(k: String, d: String) -> String:
	for a in args:
		if a.begins_with("--" + k + "="):
			return a.get_slice("=", 1)
	return d

func _ready() -> void:
	days = int(opt("days", "1"))
	shots = opt("shots", "")
	report = opt("report", "")
	Engine.time_scale = float(opt("speed", "1"))
	Engine.max_physics_steps_per_frame = 64
	if args.has("--fine"): # more steps instead of longer ones
		Engine.physics_ticks_per_second = roundi(60.0 * Engine.time_scale)
	GS.saving = false
	game.papers = false
	if opt("ride", "") != "":
		GS.owned[opt("ride", "")] = GS._new_bike(opt("ride", ""))
		GS.bike = opt("ride", "")
		game.player.refresh_look.call_deferred()
	seed(7)
	game.player.crashed.connect(func(f): if f > 5.0: crashes += 1)

## Long enough for the next tap to count as one of its own.
func _later() -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from <= Fares.DOUBLE:
		await get_tree().process_frame

func _snap(tag: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%02d_%s.png" % [shots, _shot_n, tag])
	_shot_n += 1

func _process(_dt: float) -> void:
	if _busy:
		return
	_t += _dt
	_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_ms_n += 1
	worst_ms = maxf(worst_ms, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if not _begun:
		if _t > 1.0 * Engine.time_scale or shots == "":
			_begun = true
			_busy = true
			await _snap("title")
			Roadworks.enabled = args.has("--works")
			Convoy.enabled = false
			Emergency.enabled = false
			GS.reset()
			var first := int(opt("day", "1"))
			GS.day = first
			game.begin_day()
			_until = float(opt("until", "99999"))
			if opt("from", "") != "":
				GS.minute = float(opt("from", "420"))
				for w in CityData.WAREHOUSES: # stock that matches the later hour
					GS.offers[w.id].clear()
					for i in 6 + GS.level():
						GS._restock_one(w)
			_busy = false
			if args.has("--tour"):
				_tour()
			elif args.has("--perf"):
				_perf()
			elif args.has("--ui"):
				_ui()
			elif args.has("--late"):
				_busy = true
				await _ticks(60)
				await _long_rides()
				await _racers()
				await _secrets()
				print("late rides done")
				get_tree().quit()
			elif args.has("--open"):
				_busy = true
				await _ticks(60)
				await _open()
				print("open ground done")
				get_tree().quit()
			elif args.has("--civic"):
				_civic()
			elif args.has("--pits"):
				await _pits()
				print("done pits")
				get_tree().quit()
			elif args.has("--hauls"):
				_hauls()
			elif args.has("--loads"):
				_loads()
			elif args.has("--flats"):
				_flats()
			elif args.has("--greens"):
				_greens()
			elif args.has("--corners"):
				_corners()
			elif args.has("--backs"):
				_backs()
			elif args.has("--plots"):
				_plots()
			elif args.has("--people"):
				_people()
			elif args.has("--skies"):
				_skies()
			elif args.has("--bounce"):
				_bounce()
			elif args.has("--extras"):
				_extras()
			elif args.has("--looks"):
				_looks()
			elif args.has("--terraces"):
				_terraces()
			elif args.has("--drive"):
				_drive()
			elif args.has("--handling"):
				if opt("part", "0") == "3":
					_super()
				elif opt("part", "0") == "2":
					_queasy()
				else:
					_handling()
			elif args.has("--sirens"):
				_sirens()
			elif args.has("--convoy"):
				_convoy()
			elif args.has("--works"):
				_works()
			elif args.has("--errand"):
				_errands()
			elif args.has("--sights"):
				_sights()
			elif args.has("--touch"):
				_touch()
			elif args.has("--upright"):
				_upright()
			elif args.has("--pray"):
				_praying()
			elif args.has("--cars"):
				_cars()
			elif args.has("--ends"):
				_ends()
			elif args.has("--pages"):
				_pages()
			elif args.has("--hills"):
				_hills()
			elif args.has("--flowers"):
				_flowers()
		return
	if args.has("--tour") or args.has("--ui") or args.has("--open") or args.has("--people") or args.has("--sights") or args.has("--touch") or args.has("--upright") or args.has("--pages") or args.has("--cars") or args.has("--pray") or args.has("--ends") or args.has("--hills") or args.has("--flowers") or args.has("--flats") or args.has("--civic") or args.has("--pits") or args.has("--loads") or args.has("--hauls") or args.has("--errand") or args.has("--skies") or args.has("--bounce") or args.has("--works") or args.has("--convoy") or args.has("--handling") or args.has("--drive") or args.has("--extras") or args.has("--terraces") or args.has("--looks") or args.has("--sirens"):
		return
	match game.state:
		game.SUMMARY:
			_busy = true
			await _snap("summary")
			var l: Dictionary = game.menus.log
			results.append(l.duplicate())
			if results.size() >= days:
				_finish()
				return
			_shop()
			game.begin_day()
			_busy = false
		game.RIDE:
			if shots != "":
				_shot_t -= _dt
				if _shot_t <= 0.0:
					_shot_t = 24.0
					_busy = true
					await _snap("ride")
					_busy = false

func _shop() -> void:
	for id in ["stamina", "strength", "hands", "reflex"]:
		if GS.money > 100 + GS.lesson(id):
			GS.train(id)

func _physics_process(dt: float) -> void:
	if not _begun or game.state != game.RIDE or args.has("--sights") or args.has("--tour") or args.has("--ui") or args.has("--people") or args.has("--touch") or args.has("--upright") or args.has("--pages") or args.has("--cars") or args.has("--pray") or args.has("--ends") or args.has("--hills") or args.has("--flowers") or args.has("--flats") or args.has("--civic") or args.has("--pits") or args.has("--loads") or args.has("--hauls") or args.has("--errand") or args.has("--skies") or args.has("--bounce") or args.has("--works") or args.has("--convoy") or args.has("--handling") or args.has("--drive") or args.has("--extras") or args.has("--terraces") or args.has("--looks") or args.has("--sirens"):
		return
	if opt("sky", "") != "" and GS.weather.plan.size() > 1:
		GS.weather.force(opt("sky", ""), float(opt("water", "0")))
	var pl: PlayerBike = game.player
	var target := _goal()
	_repath -= dt
	if _repath <= 0.0:
		_repath = 0.4
		var x := GS.graph.explore(game.player_loc(), GS.minute, GS.pace(), true)
		var way := GS.graph.path_to(x, target)
		_path = way.points
		_ids = way.edges
	_every += 1
	if _every % 60 == 0:
		_stand += game.traffic.standing()
		_stand_n += 1
	if GS.minute >= _until and results.size() >= days - 1:
		results.append(GS.day_log.duplicate())
		_finish()
		return
	if _every % 3 == 0 or _rev > 0.0:
		_steer(pl, target, dt * (1.0 if _rev > 0.0 else 3.0))
	var stop: Vector2 = target.stop
	if stop.distance_to(pl.pos) < 3.8 and pl.vel.length() < 1.5 and target.has("kind") and target.has("data"):
		game.use()
		if game.state == game.SCREEN:
			_screen(target)

func _goal() -> Dictionary:
	if GS.fuel < 0.2 and GS.money > 0:
		return _nearest("fuel")
	if GS.condition < 0.45 and GS.money >= 20:
		return _nearest("garage")
	if not GS.cargo.is_empty():
		return GS.stop_loc(GS.route[0])
	return _nearest("warehouse")

func _nearest(kind: String) -> Dictionary:
	var best := {}
	var d := INF
	for p in GS.city.pois:
		if p.kind == kind:
			if kind == "warehouse" and (GS.offers[p.id].size() < 3 or not GS.depot_open(p.id)):
				continue
			var q: float = p.stop.distance_to(game.player.pos)
			if q < d:
				d = q
				best = p
	return best if not best.is_empty() else GS.city.pois[0]

func _screen(p: Dictionary) -> void:
	if p.kind == "garage":
		GS.repair()
		_later_close(game.shop, "garage")
		return
	# greedy packing: best fee per slot among those we can still make
	var list: Array = GS.offers[p.id].duplicate()
	list.sort_custom(func(a, b): return a.fee / float(a.slots) > b.fee / float(b.slots))
	for q in list:
		if GS.cargo.size() < 8 and GS.can_load(q) and q.due - GS.minute > q.direct * 1.3:
			game.planner.take(q)
			GS.optimise(game.player_loc())
			var sim := GS.simulate(game.player_loc(), GS.route)
			for i in sim.size():
				if GS.route[i].has("pkg") and sim[i].eta > GS.parcel(GS.route[i].pkg).due - 5.0:
					game.planner.give_back(q)
					break
	game.planner.replan()
	_later_close(game.planner, "planner")

func _later_close(s: Control, tag: String) -> void:
	if shots != "":
		_busy = true
		await get_tree().process_frame
		await _snap(tag)
		_busy = false
	s.close()

## What speaks against riding through a spot, in metres of free road. The auto-player cares.
func _dislike(_p: Vector2, _left: float) -> float:
	return 0.0

func _steer(pl: PlayerBike, target: Dictionary, dt: float) -> void:
	# aim a little way along the path, keeping to the right-hand lane
	var stop: Vector2 = target.stop
	var aim := stop
	var look := 5.0 + pl.vel.length() * 0.75
	var straight := pl.pos.distance_to(stop)
	if straight > look or _path.size() > 2:
		var left := look
		var at := pl.pos
		for i in range(1, _path.size()):
			var l := at.distance_to(_path[i])
			if l >= left:
				var d := (_path[i] - at).normalized()
				at = at + d * left
				var lane := Vector2(-d.y, d.x)
				var ids: Array = _ids
				var e := GS.graph.edges[ids[i - 1] if i - 1 < ids.size() and GS.graph.decks.size() > 0 and (GS.graph.edges[ids[i - 1]].deck or GS.graph.edges[ids[i - 1]].inner > 0.0) else GS.graph.locate(at).edge]
				aim = at + lane * ((1.7 if e.deck else 6.0 if e.inner > 0.0 else [0.5, 2.6, 4.6][e.type]) if at.distance_to(stop) > 12.0 else 0.0)
				break
			left -= l
			at = _path[i]
	var to := aim - pl.pos
	var f := pl.forward()
	var ang := f.angle_to(to)
	var speed := pl.vel.length()
	# score a fan of sideways offsets and take the clearest one
	var tf := to.normalized()
	var side := Vector2(-tf.y, tf.x)
	var gap := 99.0
	var best := -INF
	var reach := minf(16.0, maxf(3.0, straight))
	_wary = maxf(0.0, _wary - dt)
	_near.clear()
	for a in game.traffic.agents:
		if a.pos.distance_squared_to(pl.pos) < 500.0 and absf(a.lift - pl.lift) < 2.2:
			_near.append(a)
	for off in [0.0, 1.1, -1.1, 2.2, -2.2, 3.4, -3.4, 4.8, -4.8]:
		var o: Vector2 = side * off
		var free := reach
		for sg in [-0.52, 0.0, 0.52]:
			var p0: Vector2 = pl.pos + side * sg
			if pl.deck >= 0:
				break
			free = minf(free, game.city.solid.ray(p0, p0 + tf * 3.0 + o, 0.0) * 3.4)
			if free > 3.0:
				free = minf(reach, 3.4 + game.city.solid.ray(p0 + tf * 3.0 + o, p0 + tf * reach + o, 0.0) * reach)
		for a in _near:
			var r: Vector2 = a.pos - pl.pos - o
			var al := r.dot(tf)
			if al > 0.0 and al < 16.0 and absf(r.dot(side)) < 0.75 + lerpf(Traffic.HALF_LEN[a.kind], Traffic.HALF_WID[a.kind], absf(a.dir.dot(tf))):
				free = minf(free, al - Traffic.HALF_LEN[a.kind] + maxf(0.0, a.dir.dot(tf)) * a.speed * 0.9)
		var sc := free - absf(off) * 0.7 - _dislike(pl.pos + tf * minf(6.0, straight) + o, straight)
		if sc > best:
			best = sc
			gap = free
			aim = pl.pos + tf * 6.0 + o
	if straight < 5.0:
		aim = stop
	ang = f.angle_to(aim - pl.pos)
	pl.in_steer = clampf(ang * 2.2, -1.0, 1.0)
	var want := 15.0
	want = minf(want, 4.0 + maxf(0.0, 1.2 - absf(ang)) * 11.0)
	want = minf(want, maxf(1.6, gap * 0.9))
	if straight < 26.0:
		want = minf(want, maxf(0.0, (straight - 1.8) * 0.75))
	want = minf(want, lerpf(20.0, 6.0, GS.top_heavy() * clampf(absf(ang) * 2.2, 0.0, 1.0))) # ease a heavy load round
	var red := _red_ahead(pl)
	want = minf(want, red)
	pl.in_slide = false
	pl.in_throttle = 1.0 if speed < want else 0.0
	pl.in_brake = 1.0 if speed > want + 1.0 or want < 0.1 else 0.0
	if want > 1.0 and pl.pos.distance_to(_last) < 0.02 * dt * 60.0 and pl.down <= 0.0:
		_stuck += dt
	else:
		_stuck = maxf(0.0, _stuck - dt * 0.5)
	_last = pl.pos
	if _stuck > 1.2:
		_rev = 1.3
		_stuck = 0.0
		unstick += 1
		pl.honk()
		if OS.has_environment("BOTLOG"):
			var near := 99.0
			for a in game.traffic.agents:
				near = minf(near, a.pos.distance_to(pl.pos))
			print("STUCK ", pl.pos.round(), " ", GS.graph.edges[pl.loc.edge].name, " off=", snappedf(pl.loc.dist, 0.1), " near=", snappedf(near, 0.1), " want=", snappedf(want, 0.1), " hdg=", snappedf(rad_to_deg(ang), 1), " goal=", stop.round())
	if _rev > 0.0:
		_rev -= dt
		pl.in_throttle = 0.0
		pl.in_brake = 1.0
		pl.in_steer = -pl.in_steer

func _red_ahead(pl: PlayerBike) -> float:
	var g := GS.graph
	var e := g.edges[pl.loc.edge]
	var fwd := pl.forward().dot(e.dir) > 0.0
	var n := e.b if fwd else e.a
	var left: float = (e.length - pl.loc.s if fwd else pl.loc.s) - g.node_trim[n]
	if left > 0.5 and left < 16.0 and g.signal_state(n, e, game.traffic.clock) == 2:
		return maxf(0.0, (left - 1.5) * 0.7)
	var gate: float = (e.length - pl.loc.s if fwd else pl.loc.s) - game.train.gate_dist.get(Vector2i(n, e.id), 0.0)
	if game.train.closed.has(n) and not e.rail and gate > 0.3 and gate < 16.0:
		return maxf(0.0, (gate - 1.6) * 0.7)
	return 99.0

func _finish() -> void:
	var out := {"days": results, "money": GS.money, "rating": GS.rating, "drops": GS.delivered_total, "upgrades": GS.up,
		"unstick": unstick, "crashes": crashes, "worst_physics_ms": worst_ms, "standing": snappedf(_stand / maxi(1, _stand_n), 0.01), "traffic_us": roundi(game.traffic_us), "avg_physics_ms": _ms / maxi(1, _ms_n), "agents": game.traffic.agents.size(), "fps": Engine.get_frames_per_second()}
	print("BOT ", JSON.stringify(out))
	if report != "":
		var fa := FileAccess.open(report, FileAccess.WRITE)
		fa.store_string(JSON.stringify(out, "  "))
	get_tree().quit()

## Postcards: jump round the landmarks at different hours.
func _tour() -> void:
	var stops := [
		["old_quarter", Vector2(46, -150), Vector2(0, 1), 540, false], ["lake", Vector2(27, -58), Vector2(-0.4, 1), 600, false],
		["alley", Vector2(-190, 75), Vector2(0.1, 1), 700, false], ["railway", Vector2(-158, 100), Vector2(0, -1), 720, false],
		["dyke", Vector2(243, -130), Vector2(-0.2, 1), 620, false], ["opera", Vector2(150, 122), Vector2(1, 0), 660, false],
		["temple", Vector2(-227, 30), Vector2(-0.8, -0.6), 640, false], ["flag", Vector2(-216, -140), Vector2(0.5, 1), 800, false],
		["cathedral", Vector2(0, 11), Vector2(-1, 0), 840, false], ["gate", Vector2(170, -210), Vector2(1, 0), 900, false],
		["rain", Vector2(-60, 62), Vector2(0.7, 1), 760, true], ["dusk", Vector2(48, -100), Vector2(0, -1), 1050, false],
		["night", Vector2(46, -150), Vector2(0, 1), 1145, false], ["night_avenue", Vector2(76, 200), Vector2(0, 1), 1150, false],
		["lanterns", Vector2(-50, -205), Vector2(1, 0), 1120, false], ["huc_bridge", Vector2(106, -28), Vector2(-0.8, 1), 560, false],
		["mausoleum", Vector2(-349, -169), Vector2(-1, 0), 600, false], ["square", Vector2(-292, -108), Vector2(-0.6, -1), 600, false], ["assembly", Vector2(-300, -140), Vector2(1, 0.1), 600, false],
		["palace", Vector2(-362, -205), Vector2(-1, -0.15), 600, false], ["hcm_museum", Vector2(-362, -124), Vector2(-1, 0), 600, false], ["bach_thao", Vector2(-488, -234), Vector2(0.1, 1), 600, false], ["bach_thao_in", Vector2(-478, -135), Vector2(-0.3, -1), 600, false],
		["party", Vector2(-292, -212), Vector2(1, 0), 600, false], ["doan_mon", Vector2(-218, -190), Vector2(1, -0.1), 600, false], ["stilt", Vector2(-437, -164), Vector2(0, -1), 600, false], ["ministry", Vector2(-245, -84.5), Vector2(0.45, -0.9), 600, false],
		["hoan_kiem", Vector2(24, 60), Vector2(0.25, -1), 390, false], ["west_shore", Vector2(-336, -430), Vector2(-0.5, 1), 1040, false], ["thong_nhat", Vector2(-50, 304), Vector2(0.1, -1), 600, false], ["thien_quang", Vector2(-41, 215), Vector2(1, -0.7), 600, false], ["roundabout", Vector2(-252, -60), Vector2(1, 0.05), 1020, false], ["ao_dai", Vector2(-346, -161), Vector2(1, -0.12), 560, false], ["ao_dai_street", Vector2(-352, -169), Vector2(-1, 0.1), 560, false], ["west_lake", Vector2(-313, -372), Vector2(-0.8, 0.6), 1040, false],
		["dong_xuan", Vector2(44, -226), Vector2(1, 0.1), 560, false], ["water_tower", Vector2(24, -262), Vector2(-0.9, -0.7), 580, false],
		["station", Vector2(-122, 160), Vector2(-1, -0.25), 640, false], ["kim_ma", Vector2(-380, -63), Vector2(-1, 0.1), 700, false],
		["towers", Vector2(-505, 316), Vector2(-0.7, 0.7), 800, false], ["museum", Vector2(-502, 470), Vector2(-1, 0.6), 620, false],
		["metro", Vector2(-624, 30), Vector2(-0.35, 1), 700, false], ["bach_khoa", Vector2(-60, 324), Vector2(-0.5, 1), 640, false], ["campus", Vector2(-61, 400), Vector2(0.9, -1), 640, false], ["campus_dorms", Vector2(-61, 402), Vector2(-1, 0.6), 640, false],
		["park", Vector2(20, 370), Vector2(-1, 0.4), 660, false], ["mound", Vector2(-328, 520), Vector2(1, -0.2), 640, false],
		["sisters", Vector2(214, 466), Vector2(-0.1, -1), 660, false], ["yen_phu", Vector2(70, -452), Vector2(-1, -0.2), 1080, false],
		["one_pillar", Vector2(-440, -112), Vector2(0.05, -1), 660, false], ["church", Vector2(-150, -249), Vector2(-1, -0.5), 600, false],
		["truc_bach", Vector2(-120, -380), Vector2(0, -1), 640, false], ["dong_da", Vector2(-180, 400), Vector2(0, 1), 700, false],
		["cau_giay", Vector2(-548, -150), Vector2(0, 1), 700, false], ["metro_night", Vector2(-615, 200), Vector2(0.1, 1), 1145, false],
		["tra_da", Vector2.ZERO, Vector2.ZERO, 560, false], ["banh_mi", Vector2.ZERO, Vector2.ZERO, 560, false], ["fruit_cart", Vector2.ZERO, Vector2.ZERO, 620, false],
		["petrol_a", Vector2(-1, 0), Vector2.ZERO, 560, false], ["petrol_b", Vector2(-2, 0), Vector2.ZERO, 600, false], ["petrol_c", Vector2(-3, 0), Vector2.ZERO, 1130, false], ["sua_xe", Vector2.ZERO, Vector2.ZERO, 560, false], ["cafe", Vector2.ZERO, Vector2.ZERO, 560, false], ["pho", Vector2.ZERO, Vector2.ZERO, 450, false], ["banh_mi_stand", Vector2.ZERO, Vector2.ZERO, 450, false],
		["cafe_night", Vector2.ZERO, Vector2.ZERO, 1130, false], ["pho_night", Vector2.ZERO, Vector2.ZERO, 1130, false],
		["baskets", Vector2.ZERO, Vector2.ZERO, 560, false], ["flower_bike", Vector2.ZERO, Vector2.ZERO, 560, false], ["balloons", Vector2.ZERO, Vector2.ZERO, 620, false], ["tra_da_night", Vector2.ZERO, Vector2.ZERO, 1130, false],
		["river_gate", Vector2(232, 32), Vector2(1, 0), 600, false], ["river_lane", Vector2(262, 0), Vector2(0, 1), 640, false], ["river_mid", Vector2(290, 0), Vector2(0, -1), 640, false], ["river_shore", Vector2(326, 80), Vector2(0, -1), 1040, false], ["river_night", Vector2(290, 60), Vector2(0, -1), 1180, false],
		["alley_two", Vector2(-222, 240), Vector2(0, -1), 640, false], ["alley_three", Vector2(120, 408), Vector2(0, -1), 1130, false], ["alley_rail", Vector2(-158, 195), Vector2(0, -1), 690, false],
		["flood_street", Vector2(-455, 312), Vector2(1, 0), 640, false], ["flood_alley", Vector2(-222, 240), Vector2(0, -1), 640, false], ["behind", Vector2(-415, 0), Vector2(1, 0), 600, false],
		["tu_lien", Vector2(-50, -470), Vector2(0.1, -1), 640, false], ["nhat_tan", Vector2(-598, -566), Vector2(0.42, -0.9), 640, false], ["airport", Vector2(-330, -1007), Vector2(1, -0.15), 640, false],
		["port_town", Vector2(-190, -1014), Vector2(-1, 0.25), 640, false], ["cargo", Vector2(-163, -1010), Vector2(0.1, 1), 640, false], ["airport_night", Vector2(-330, -1007), Vector2(1, -0.15), 1180, false], ["port_town_night", Vector2(-190, -1014), Vector2(-1, 0.25), 1180, false],
		["co_loa", Vector2(606, -672), Vector2(0, -1), 640, false], ["co_loa_wall", Vector2(606, -718), Vector2(-1, -0.25), 640, false], ["co_loa_court", Vector2(606, -734), Vector2(0, -1), 640, false], ["co_loa_night", Vector2(606, -726), Vector2(0, -1), 1180, false],
		["wet_bridge", Vector2(-524, -723), Vector2(0.42, -0.9), 760, true], ["wet_port", Vector2(-330, -1007), Vector2(1, -0.15), 760, true], ["wet_town", Vector2(46, -150), Vector2(0, 1), 760, true],
		["north_rail", Vector2(-52, -768), Vector2(-1, -0.2), 640, false], ["closed", Vector2(-125, 540), Vector2(0, 1), 640, false]]
	if opt("only", "") != "":
		stops = stops.filter(func(s): return s[0] in opt("only", "").split(","))
	if opt("half", "") != "": # split the tour so two runs can share it
		stops = stops.slice(0, stops.size() / 2) if opt("half", "") == "1" else stops.slice(stops.size() / 2)
	GS.up.merge({"stamina": 5, "stamina2": 5, "stamina3": 5}, true)
	for s in stops:
		var stall: String = s[0].trim_suffix("_night")
		if stall.begins_with("petrol"): # across the road from a station
			var st: Forecourt.Station = game.forecourt.stations[int(-s[1].x) - 1]
			s[1] = st.at(-4.5, st.kerb + 1.2)
			s[2] = (st.at(1.5, 1.5) - s[1]).normalized()
		if s[1] == Vector2.ZERO: # pull up beside a stall of that kind
			for mi in game.city._b[stall].nodes:
				var x: Transform3D = mi.multimesh.get_instance_transform(0)
				var at := Vector2(x.origin.x + mi.position.x, x.origin.z + mi.position.z)
				var out := Vector2(x.basis.z.x, x.basis.z.z)
				s[1] = at + out * 2.6 + out.orthogonal() * 3.2
				s[2] = (at - s[1]).normalized()
				if game.city.solid.push_out(s[1], 0.6)[1] == Vector2.ZERO:
					break
		GS.minute = s[3]
		GS.weather.force(opt("sky", "rain" if s[4] else "sunny"), float(opt("water", "0")))
		for id in opt("wear", "").split(",", false): # --wear=visor,poncho
			GS.worn[Gear.ITEMS[id].slot] = id
		game._blind = GS.blinded()
		game._sky = ""
		if opt("zoom", "") != "": # --zoom=1.65 pictures it from that far out
			game.zoom = [float(opt("zoom", "")), float(opt("zoom", ""))]
			game._zoom = game.zoom.duplicate()
		game.player.place(s[1], s[2])
		game._cam_dir = s[2].normalized()
		game._cam_pos = Vector3.INF
		game._iso_focus = Vector2.INF
		game.traffic.player_pos = s[1]
		game.traffic.refill()
		if s[0] == "railway":
			_call_train(0, s[1] + Vector2(0, 26), 0.0)
		game.player.grace = 9.0
		for i in 45:
			await get_tree().physics_frame
		await _snap(s[0])
	print("TOUR DONE")
	get_tree().quit()

## Real key presses and clicks through the engine's input system.
func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func _tap(code: Key) -> void:
	_key(code, true)
	await _frames(3)
	_key(code, false)
	await _frames(3)

## Game time, so results do not depend on the frame rate.
func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## A middling company, a day old, with something on every page.
func _fill_company() -> void:
	var c := GS.company
	c.rng.seed = 4
	c.take_office("of_phoco")
	for g in [2, 1, 0, 1, 3]:
		c.hire(c._person("rider", "", g))
	c.hire(c._person("dispatcher"))
	c.order(c.riders()[0], "heavy", 2)
	c.order(c.riders()[1], Company.best_job(c.riders()[1]), -1)
	var now := GS.minute
	c.worked = now - 700.0
	c.hours = 0.0
	for r in c.staff:
		r.free = 0.0
		r.paid = false
	c.work(now)
	c.settle(GS.day + 1)
	c.riders()[2].off = true
	c.opened = 0
	c.open_day()
	c.sign_up(c.asks[0])
	c.worked = now - 300.0
	for r in c.staff:
		r.free = 0.0
	c.work(now)

## Sets up a small company with nothing but clicks.
func _start_company() -> void:
	var had := GS.money
	GS.money = 9000
	await _tap(KEY_TAB)
	await _desk("Company", game.planner)
	_expect(game.planner.desk.visible, "the map has a Company tab")
	await _desk("Register for 1.500k")
	_expect(GS.company.registered, "registered")
	await _desk("Rent  60k/day")
	_expect(GS.company.hq == "of_giangvo", "rented the first office")
	await _snap("company_office")
	await _desk("Hire")
	var who: Dictionary = GS.company.applicants[0]
	await _snap("company_hire")
	await _desk("Card " + who.name)
	await _snap("company_card")
	await _desk("Back")
	await _desk("Hire " + who.name)
	_expect(GS.company.at_work() == 1, who.name + " is hired and can work")
	await _desk("Team")
	await _desk("Card " + who.name)
	await _desk("Work light")
	await _desk(">")
	_expect(who.work == "light" and who.area == 0, "told what to look for, and where")
	await _snap("company_team")
	await _desk("Let go")
	_expect(GS.company.staff.size() == 1, "one click does not send anybody away")
	await _desk("Route")
	_expect(not game.planner.desk.visible and game.planner.visible, "and back to the route")
	await _tap(KEY_TAB)
	_expect(game.state == game.RIDE, "Tab closes the map")
	GS.company = Company.new()
	GS.money = had

func _desk(label: String, on: PixelUI = null) -> void:
	if on == null:
		on = game.planner.desk
	await _frames(3)
	_expect(on.labels.has(label), "there is a button " + label)
	await _mouse(on.labels.get(label, Rect2()).get_center(), true, true)
	await _frames(3)

func _press_on(label: String) -> void:
	await _frames(3)
	_expect(game.menus.labels.has(label), "the phone shows " + label)
	await _mouse(game.menus.labels.get(label, Rect2()).get_center(), true, true)
	await _frames(3)

func _mouse(p: Vector2, press := false, release := false) -> void:
	var xf := get_viewport().get_screen_transform()
	var m := InputEventMouseMotion.new()
	m.position = xf * p
	Input.parse_input_event(m)
	await _frames(2)
	for down in ([true] if press else []) + ([false] if release else []):
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = xf * p
		Input.parse_input_event(b)
		await _frames(2)

func _finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_screen_transform() * p
	e.pressed = down
	Input.parse_input_event(e)
	await _frames(2)

func _drag(i: int, from: Vector2, to: Vector2) -> void:
	var xf := get_viewport().get_screen_transform()
	for k in 5:
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = xf * from.lerp(to, (k + 1) / 5.0)
		e.relative = xf.basis_xform((to - from) / 5.0)
		Input.parse_input_event(e)
		await _frames(1)
	await _frames(2)

func _touch_at(p: Vector2, i := 0) -> void:
	await _finger(i, p, true)
	await _finger(i, p, false)
	await _frames(5)

## The whole of it by thumb, on a screen shaped like a phone's.
func _touch() -> void:
	game.bot = null
	get_window().size = Vector2i(844, 390)
	await _frames(10)
	game._title()
	Touch.seen = false
	_expect(not Touch.on(), "no thumbs to begin with")
	await _frames(4)
	await _touch_at(game.menus.labels["New game"].get_center())
	_expect(Touch.on(), "a finger brings the touch controls")
	await _snap("title")
	game._menu("new_yes")
	await _frames(6)
	game._welcome()
	for i in Menus.GUIDE.size():
		await _within(game.menus, "guide_%d" % (i + 1))
		await _touch_at(game.menus.labels["Next" if i < Menus.GUIDE.size() - 1 else "Ride!"].get_center())
	_expect(game.state == game.RIDE, "thumbs get through the guide")
	var pad: TouchPad = game.pad
	var pl: PlayerBike = game.player
	_expect(pad.visible, "the joystick shows while riding")
	await _snap("ride")
	var view := Rect2(Vector2.ZERO, pad.size)
	for down in [false, true]:
		game.hud.fold(down)
		await _frames(40)
		var all := pad.buttons.values()
		for i in all.size():
			_expect(view.encloses(Rect2(all[i][0] - Vector2.ONE * all[i][1], Vector2.ONE * all[i][1] * 2.0)) and not game.hud.phone_rect().merge(game.hud.fold_tab()).has_point(all[i][0]), "button %s is on the screen and clear of the phone" % pad.buttons.keys()[i])
			for j in i:
				_expect(all[i][0].distance_to(all[j][0]) > all[i][1] + all[j][1], "and of the others")
		await _snap("folded" if down else "raised")
	game.hud.fold(false)
	await _frames(40)
	# the stick
	var start := pl.pos
	var c := pad.home()
	await _finger(0, c, true)
	await _drag(0, c, c + Vector2(0, -34))
	await _ticks(70)
	_expect(pl.in_throttle > 0.95 and absf(pl.in_steer) < 0.05 and pl.pos.distance_to(start) > 3.0, "up rides off (%.1f m)" % pl.pos.distance_to(start))
	await _drag(0, c + Vector2(0, -34), c + Vector2(26, -22))
	await _ticks(8)
	_expect(pl.in_throttle > 0.7 and pl.in_steer > 0.5, "up and right does both (%.2f, %.2f)" % [pl.in_throttle, pl.in_steer])
	await _snap("stick")
	_expect(not pad.buttons.has("slide"), "no button for sliding")
	await _finger(1, pad.buttons.horn[0], true)
	await _ticks(3)
	_expect(Input.is_action_pressed("horn") and pl.in_steer > 0.5, "the other thumb sounds the horn meanwhile")
	await _finger(1, pad.buttons.horn[0], false)
	await _ticks(3)
	_expect(not Input.is_action_pressed("horn"), "and lets go")
	await _drag(0, c + Vector2(26, -22), c + Vector2(0, 34))
	await _ticks(3)
	_expect(pl.in_brake > 0.9 and pl.in_throttle == 0.0, "down brakes")
	await _finger(0, c + Vector2(0, 34), false)
	await _ticks(3)
	_expect(pl.in_brake == 0.0 and pl.in_throttle == 0.0 and pl.in_steer == 0.0, "off the stick nothing is held")
	# the view
	var road := Vector2(pad.size.x * 0.45, pad.size.y * 0.5)
	var was: float = game._swing
	await _finger(0, road, true)
	await _drag(0, road, road + Vector2(60, 0))
	_expect(absf(game._swing - was) > 0.3, "a finger over the road turns the camera")
	await _finger(1, road + Vector2(0, 80), true)
	var k := 1 if game._iso_on else 0
	var far: float = game.zoom[k]
	await _drag(1, road + Vector2(0, 80), road + Vector2(0, 120))
	_expect(game.zoom[k] < far, "two fingers apart come closer")
	await _finger(0, road, false)
	await _finger(1, road, false)
	_expect(not GS.route.has(GS.MARK), "neither counts as a tap")
	# taps
	var m: Rect2 = game.hud._mini.get_rect()
	await _touch_at(m.position + m.size * Vector2(0.3, 0.25))
	_expect(not GS.route.is_empty(), "a tap on the phone's map sets a goal")
	await _touch_at(game.hud.fold_tab().get_center())
	_expect(not game.hud.raised(), "a tap on the tab folds the phone")
	await _touch_at(game.hud.fold_tab().get_center())
	await _touch_at(pad.buttons.view[0])
	_expect(game._iso_on == (k == 0), "Cam changes the view")
	await _touch_at(pad.buttons.pause[0])
	_expect(game.state == game.PAUSE and not pad.visible and pad.fingers.is_empty(), "II pauses")
	await _snap("pause")
	game.menus.turn_to("controls")
	await _frames(3)
	await _snap("controls")
	game.menus.turn_to("settings")
	await _frames(3)
	await _snap("settings")
	await _touch_at(game.menus.labels["Touch controls"].get_center())
	_expect(Touch.mode == 1, "the settings can fix it on")
	Touch.mode = 0
	game.menus.turn_to("")
	await _frames(3)
	await _touch_at(game.menus.labels["Resume"].get_center())
	_expect(game.state == game.RIDE, "Resume rides on")
	# a depot, by its button
	pl.place(GS.poi("ga").stop, pl.forward())
	await _frames(6)
	await _snap("prompt")
	_expect(game.hud.prompt_button.has_area(), "a button to go in")
	await _touch_at(game.hud.prompt_button.get_center())
	var P: Planner = game.planner
	_expect(P.visible, "it opens the depot")
	for i in 3:
		await _touch_at(Vector2(80, 70 + i * 34))
	_expect(GS.cargo.size() >= 2, "taps load parcels (%d)" % GS.cargo.size())
	var at := P.map.focus
	var mid := P._map_rect().get_center()
	var had := GS.route.duplicate()
	await _finger(0, mid, true)
	await _drag(0, mid, mid + Vector2(-50, 20))
	await _finger(0, mid + Vector2(-50, 20), false)
	_expect(P.map.focus.distance_to(at) > 10.0 and GS.route == had, "a finger moves the map and picks nothing")
	var close := P.map.zoom
	await _finger(0, mid - Vector2(20, 0), true)
	await _finger(1, mid + Vector2(20, 0), true)
	await _drag(1, mid + Vector2(20, 0), mid + Vector2(60, 0))
	_expect(P.map.zoom > close * 1.3, "two fingers zoom it")
	await _finger(1, mid, false)
	await _finger(0, mid, false)
	close = P.map.zoom
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 3, mid)
	_expect(P.map.zoom > close * 1.5, "so does a wheel, on a computer played by touch (%.1f to %.1f)" % [close, P.map.zoom])
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN, 4, mid)
	var n := GS.route.size()
	var second = GS.route[1]
	var from: Vector2 = P._route_rects[1].get_center()
	await _finger(0, from, true)
	await _drag(0, from, P._route_rects[0].get_center())
	await _finger(0, P._route_rects[0].get_center(), false)
	_expect(GS.route.size() == n and GS.route[0] == second, "stops are dragged into order")
	var gone: Dictionary = GS.parcel(GS.route[0].pkg)
	await _touch_at(P._route_rects[0].get_center())
	_expect(not GS.cargo.any(func(q): return is_same(q, gone)) and GS.route.size() == n - 1 and GS.route[0] != second, "a tap on a picked parcel puts it back and the rest move up")
	P.take(gone)
	GS.move_stop(n - 1, 0)
	var here_id := P.wid
	P.wid = "" # on the road
	P.replan()
	await _frames(3)
	P.map.focus = Vector2(-600, -1100)
	await _touch_at(P._route_rects[1].get_center())
	await _frames(30)
	_expect(P.aim == GS.route[1] and GS.route[0] == second and P.map.shows(GS.stop_pos(GS.route[1])), "a tap on a stop shows it on the map")
	P.wid = here_id
	P.replan()
	await _frames(12)
	await _snap("planner")
	_expect(game.fares.on_offer().is_empty(), "no faces with parcels on the bike")
	GS.cargo.clear()
	GS.route.clear()
	var depot: String = P.wid
	P.wid = "" # passengers are not shown at a warehouse
	P.replan()
	var w: Fares.Waiting = game.fares.on_offer()[-1]
	P.map.focus = w.spot.stop
	P.queue_redraw()
	await _frames(3)
	await _touch_at(P.map.to_map(w.spot.stop) + Vector2(4, 3))
	_expect(game.fares.is_booked(w), "a tap on a face takes the job")
	await _snap("ask")
	await _later()
	await _touch_at(P.map.to_map(w.spot.stop) + Vector2(4, 3))
	_expect(not game.fares.is_booked(w) and GS.route.is_empty(), "another tap drops it")
	await _frames(3)
	_expect(P.who == null, "and their route and details go with it")
	var temple: Dictionary = GS.shrines[0]
	var looked := P.map.focus
	P.map.focus = temple.stop
	P.queue_redraw()
	await _frames(3)
	await _touch_at(P.map.to_map(temple.stop))
	_expect(GS.route == [{"poi": temple.id}], "a tap on a temple makes it a stop")
	await _frames(3)
	await _snap("temple_stop")
	await _later()
	await _touch_at(P.map.to_map(temple.stop))
	_expect(GS.route.is_empty(), "and another takes it off")
	P.map.focus = looked
	P.queue_redraw()
	await _later()
	await _frames(3)
	await _touch_at(P.map.to_map(w.spot.stop) + Vector2(4, 3))
	await _frames(3)
	await _later()
	await _touch_at(P.labels["Cancel job"].get_center())
	_expect(not game.fares.is_booked(w) and GS.route.is_empty(), "so does the x in their details")
	P.show_tab(1)
	await _frames(4)
	await _snap("company")
	P.show_tab(0)
	await _frames(3)
	P.wid = depot
	P.queue_redraw()
	await _frames(3)
	await _touch_at(P.labels["Ride!  [F]"].get_center())
	_expect(game.state == game.RIDE, "Ride! rides off")
	game.open_shop()
	await _frames(4)
	await _snap("shop")
	game.shop.close()
	await _frames(3)
	await _finger(0, c, true)
	await _drag(0, c, c + Vector2(0, -34))
	get_window().size = Vector2i(390, 844)
	await _frames(6)
	_expect(game.state == game.RIDE and game.upright and not Input.is_action_pressed("throttle"), "turned upright the ride goes on, and nothing stays pressed")
	get_window().size = Vector2i(844, 390)
	await _frames(6)
	await _tap(KEY_ESCAPE)
	await _frames(3)
	_expect(not Touch.on() and not pad.visible, "a key brings the keyboard back")
	print("done touch")
	get_tree().quit()

## Everything a finger can press lies on the screen.
func _within(ui: PixelUI, what: String) -> void:
	ui.queue_redraw()
	await _frames(4)
	var view := Rect2(Vector2.ZERO, ui.size)
	var out: Array = ui.labels.keys().filter(func(k): return not view.encloses(ui.labels[k]))
	var over := []
	for a in ui.labels:
		for b in ui.labels:
			if a < b and ui.labels[a] != ui.labels[b] and ui.labels[a].grow(-1).intersects(ui.labels[b].grow(-1)) and not (a.begins_with("Career") or b.begins_with("Career")):
				over.append(a + " / " + b)
	_expect(ui.is_visible_in_tree() and out.is_empty() and over.is_empty(), "%s fits upright %s %s" % [what, out, over])
	await _snap(what)

## The same with the phone held upright: a tall one and a short one.
func _upright() -> void:
	game.bot = null
	var pad: TouchPad = game.pad
	var pl: PlayerBike = game.player
	var hud: Hud = game.hud
	var P: Planner = game.planner
	Touch.mode = 1
	for tall in [int(opt("height", "915"))]:
		get_window().size = Vector2i(412, tall)
		await _frames(10)
		game._title()
		await _frames(3)
		_expect(game.upright and is_equal_approx(pad.size.x, 300.0), "an upright screen %s" % pad.size)
		await _within(game.menus, "title")
		game.menus.turn_to("controls")
		await _within(game.menus, "controls_title")
		await _touch_at(game.menus.labels["How to play"].get_center())
		await _frames(3)
		_expect(game.menus.page == "guide", "the guide can be read again")
		await _touch_at(game.menus.labels["Close"].get_center())
		await _frames(3)
		_expect(game.menus.page == "controls" and game.state == game.TITLE, "and closes to where it was")
		game._menu("new_yes")
		await _frames(50)
		game._welcome()
		for i in Menus.GUIDE.size():
			await _within(game.menus, "guide_%d" % (i + 1))
			game.menus.turn_leaf(1)
		_expect(game.state == game.RIDE, "the guide ends on the road")
		await _papers()
		Touch.mode = 1
		game._menu("new_yes")
		await _frames(30)
		var view := Rect2(Vector2.ZERO, pad.size + Vector2.ONE)
		for down in [false, true]:
			hud.fold(down)
			await _frames(40)
			var stick := Rect2(pad.home() - Vector2.ONE * (pad.reach + 5.0), Vector2.ONE * (pad.reach + 5.0) * 2.0)
			_expect(stick.size.x > pad.size.x * 0.34, "the joystick is big")
			var ph := hud.phone_rect().merge(hud.fold_tab())
			_expect(view.encloses(stick) and not stick.intersects(ph), "the joystick is clear of the phone")
			for b in pad.buttons:
				var q: Array = pad.buttons[b]
				var r := Rect2(q[0] - Vector2.ONE * q[1], Vector2.ONE * q[1] * 2.0)
				_expect(view.encloses(r) and not r.intersects(ph) and q[0].distance_to(pad.home()) > q[1] + pad.reach + 5.0, "button %s has its own place" % b)
			var at: Vector2 = game.on_screen(pl.pos, 0.8) * pad.size
			_expect(at.y > 104.0 and at.y < hud._road_end() - 5.0, "the bike is in the open part (%d of %d)" % [at.y, tall])
			GS.toast.emit("This is a rather long message that needs more than one line on a narrow screen", GS.INFO)
			await _snap("folded" if down else "raised")
		hud.fold(false)
		var c := pad.home()
		var start := pl.pos
		await _finger(0, c, true)
		await _drag(0, c, c + Vector2(0, -34))
		await _ticks(70)
		_expect(pl.pos.distance_to(start) > 3.0, "the joystick rides off")
		await _finger(0, c + Vector2(0, -34), false)
		for i in 2: # aerial, isometric
			await _touch_at(pad.buttons.view[0])
			await _frames(60)
			var on: Vector2 = game.on_screen(pl.pos, 0.8) * pad.size
			_expect(on.y > 104.0 and on.y < hud._road_end(), "and is in the high views (%d)" % on.y)
			if game.rider_hidden():
				_expect(game._open > 0.9, "the circle is open (%.2f)" % game._open)
			await _snap("high")
		await _touch_at(pad.buttons.view[0])
		_expect(not game.iso, "round to chase again")
		# a passenger on the seat, with something to say
		var w: Fares.Waiting = null
		for q in game.fares.on_offer():
			w = q
		pl.place(GS.poi("ga").stop, pl.forward())
		await _frames(6)
		_expect(hud.prompt_button.has_area() and view.encloses(hud.prompt_button) and not hud.prompt_button.intersects(hud.fold_tab()), "the green button is clear of the phone")
		var near: Array = pad.buttons.horn
		_expect(near[0].distance_to(near[0].clamp(hud.prompt_button.position, hud.prompt_button.end)) > near[1], "and of the horn button")
		await _snap("prompt")
		await _touch_at(hud.prompt_button.get_center())
		_expect(P.visible, "it opens the depot")
		var l := P._left_rect()
		for i in 3:
			await _touch_at(l.position + Vector2(70, 46 + i * 34))
		_expect(GS.cargo.size() >= 2, "taps load parcels (%d)" % GS.cargo.size())
		var m := P._map_rect()
		_expect(Rect2(Vector2.ZERO, P.size).encloses(m) and m.size.y > 160.0 and not m.intersects(l) and l == P._right_rect() and Rect2(Vector2.ZERO, P.size).encloses(l), "the map and one list")
		var n := GS.route.size()
		var second = GS.route[1]
		var from: Vector2 = P._route_rects[1].get_center()
		await _finger(0, from, true)
		await _drag(0, from, P._route_rects[0].get_center())
		await _finger(0, P._route_rects[0].get_center(), false)
		_expect(GS.route.size() == n and GS.route[0] == second, "stops are dragged into order")
		await _within(P, "planner")
		GS.cargo.clear()
		GS.route.clear()
		var depot: String = P.wid
		P.wid = ""
		P.replan()
		w = game.fares.on_offer()[-1]
		if w != null:
			P.map.focus = w.spot.stop
			P.queue_redraw()
			await _frames(3)
			await _touch_at(P.map.to_map(w.spot.stop) + Vector2(3, 2))
			_expect(game.fares.is_booked(w), "a tap on a face takes the job")
			_expect(P._right_rect().encloses(P._route_card) and P._left_rect().size == P._right_rect().size, "with the details in the route panel, as wide as the cargo")
			await _within(P, "ask")
			await _later()
			await _touch_at(P.map.to_map(w.spot.stop) + Vector2(3, 2))
			_expect(not game.fares.is_booked(w) and GS.route.is_empty(), "another tap drops it")
		var at_depot := P.wid
		P.wid = GS.city.pois.filter(func(q): return q.kind == "warehouse")[0].id
		var more: Array = GS.offers[P.wid].duplicate()
		while GS.offers[P.wid].size() + GS.cargo.size() < 13: # a very full list still fits
			GS.offers[P.wid].append(more[GS.offers[P.wid].size() % more.size()].duplicate())
		P.queue_redraw()
		await _frames(3)
		_expect(P._shown == P._jobs().size(), "every job is in the cargo panel at once: %d of %d" % [P._shown, P._jobs().size()])
		await _within(P, "full")
		GS.offers[P.wid] = more
		P.wid = at_depot
		P.queue_redraw()
		await _frames(2)
		P.show_tab(1)
		await _within(P.desk, "register")
		GS.money = 30000
		GS.company.register("Hanoi Rush", Color("4a8fd8"))
		await _fill_company()
		for i in CompanyScreen.PAGES.size():
			P.desk._turn(i)
			await _within(P.desk, "company_" + CompanyScreen.PAGES[i])
		P.show_tab(0)
		await _frames(3)
		P.wid = depot
		P.queue_redraw()
		await _frames(3)
		await _touch_at(P.labels["Ride!  [F]"].get_center())
		_expect(game.state == game.RIDE, "Ride! rides off")
		# a passenger on the seat, with something to say
		var ride: Fares.Waiting = null
		for q in game.fares.on_offer():
			ride = q
		pl.place(ride.spot.stop, pl.forward())
		await _frames(8)
		await _touch_at(hud.prompt_button.get_center())
		await _frames(8)
		_expect(not GS.passenger().is_empty(), "a passenger gets on")
		GS.finish_meal("alley_food")
		GS.finish_meal("cafe")
		GS.minute += 60.0
		game.trouble.shouts.append([pl, "This is a long remark about the traffic, the weather and my cousin's wedding", 0.0, Color.WHITE])
		await _frames(30)
		_expect(hud.said.has_area() and view.encloses(hud.said) and hud.said.position.y > (game.on_screen(pl.pos, 0.2) * pad.size).y and not hud.said.intersects(hud.phone_rect()), "what they say is clear of the bike and the phone (%s, %s)" % [hud.said, game.on_screen(pl.pos, 0.2) * pad.size])
		await _snap("passenger")
		GS.condition = 0.7
		game.open_shop()
		await _within(game.shop, "garage")
		game.shop._look_at("trau150")
		await _within(game.shop, "garage_other")
		game.shop.close()
		await _frames(3)
		game._show_only(game.homes)
		game.homes.open(GS.bed)
		await _within(game.homes, "homes")
		game.homes._look_at("phoco")
		await _within(game.homes, "homes_other")
		game.homes.close()
		await _frames(3)
		GS.bank.unpack({"savings": 12500, "loan": 1200})
		for k in ["stamina", "stamina2", "rest", "strength", "hands", "control", "stamina_p", "stack"]:
			GS.up[k] = 3
		for id in ["gym_langha", "club_lb", "bk_dongda"] + Gear.SHOPS.map(func(s): return s.id):
			game._show_only(game.market)
			game.market.open(GS.poi(id))
			await _within(game.market, "market_" + id)
			for i in game.market.shelves(game.market.size.y - 130).size() if id.begins_with("sh_") else 0:
				game.market.leaf = i
				game.market.queue_redraw()
				await _within(game.market, "market_%s_%d" % [id, i])
			for i in Gear.stock(game.market.place.data) if id.begins_with("sh_") else []: # fit() cuts a line that is too long
				_expect(game.market._wrap(Gear.ITEMS[i].desc, game.market.size.x - 8.0 - 100.0).size() == (2 if PixelUI.two_lines(i) else 1), "its description fits: %s" % Gear.ITEMS[i].desc)
			game.market.close()
			await _frames(3)
		for id in Gear.ITEMS:
			GS.gear[id] = true
		GS.worn.hat = "helmet"
		game.open_planner()
		P.show_tab(2)
		await _within(P.you, "you")
		for id in ["fullface", "armour", "rubber", "elastic"]: # the longest lines, with every tile there to crowd them
			P.you._wear(id)
			await _within(P.you, "you_" + id)
			_expect(P.you.labels.has("wear " + id), "what you put on stays in view: " + id)
		P.show_tab(0)
		P.close()
		await _frames(3)
		await _touch_at(pad.buttons.pause[0])
		await _within(game.menus, "pause")
		for p in ["settings", "controls", "home"]:
			game.menus.turn_to(p)
			await _within(game.menus, p)
		game._menu("street")
		for i in 60:
			await _frames(5)
			if game.state == game.SUMMARY:
				break
		_expect(game.state == game.SUMMARY, "the day ends")
		await _within(game.menus, "summary")
	print("done upright")
	get_tree().quit()

## Sets the clock so that a train is `short` metres before a spot on the line.
func _call_train(row: int, spot: Vector2, short: float) -> void:
	var t: Array = Train.TIMETABLE[row]
	var d: float = Train.locate(spot, t[4])[0]
	if not t[1]:
		d = Train.length(t[4]) - d
	GS.minute = t[0] + (d - short) / Train.KINDS[t[2]].speed * GS.MIN_PER_SEC

func _wheel(button: MouseButton, clicks: int, at := Vector2.INF) -> void:
	for i in clicks:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = true
		e.position = at if at.is_finite() else Vector2(get_window().size) * 0.5
		Input.parse_input_event(e)
		var up := e.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await _frames(1)
	await _frames(45)

func _expect(c: bool, what: String) -> void:
	print("ok   " if c else "FAIL ", what)

## What hides the rider opens and nothing else; the push; dots on the map; petrol by the bottle.
func _sights() -> void:
	_lamps()
	_fields()
	game.bot = null
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	GS.minute = 600.0
	game.iso = true
	game._apply_view()
	var stand := func(p: Vector2, d: Vector2, frames: int):
		pl.place(p, d)
		pl.grace = 9.0
		game._iso_focus = Vector2.INF
		for i in frames:
			game.traffic.agents.clear()
			await get_tree().physics_frame
	var clear := Vector2.INF
	var clear_dir := Vector2.RIGHT
	for e in g.streets: # somewhere nothing stands in the way
		if e.type == CityData.AVENUE and e.length > 60.0 and not e.deck and clear == Vector2.INF:
			await stand.call(e.at(e.length * 0.5, 3.0), e.dir, 90)
			if not game.rider_hidden():
				clear = pl.pos
				clear_dir = e.dir
	await stand.call(clear, clear_dir, 120)
	_expect(not game.rider_hidden() and game._open == 0.0, "nothing turns transparent when nothing is in the way")
	await _snap("clear_view")
	var hid := 0
	var hid_at := Vector2.ZERO
	var hid_dir := Vector2.RIGHT
	var open := 0
	var whole := 0
	var free := 0
	var shown := [false, false]
	for i in range(0, g.streets.size(), 9):
		var e := g.streets[i]
		if e.length < 20.0 or e.pa.x > 400.0:
			continue
		await stand.call(e.at(e.length * 0.5, e.inner + 1.0 if e.inner > 0.0 else 0.0), e.dir if i % 2 else e.right, 110) # half of them across the street, so that the camera is behind the houses
		if game.rider_hidden():
			hid += 1
			hid_at = pl.pos
			hid_dir = e.dir if i % 2 else e.right
			open += int(game._open > 0.95)
			if not shown[0]:
				shown[0] = true
				await _snap("behind_house")
		else:
			free += 1
			whole += int(game._open < 0.05)
			if not shown[1] and e.type == CityData.ALLEY:
				shown[1] = true
				await _snap("alley_free")
		if hid > 0 and free > 24:
			break
	_expect(hid > 0, "somewhere a house hides the rider")
	print("hidden %d, opened %d; in view %d, left whole %d" % [hid, open, free, whole])
	_expect(open == hid and whole >= free - 1, "walls open only when they hide the rider")
	# the second line: from two bike lengths ahead
	var only := 0
	var opened := 0
	for i in range(0, g.streets.size(), 3):
		var e := g.streets[i]
		if e.type != CityData.ALLEY or e.length < 20.0 or e.pa.x > 400.0:
			continue
		game.still = true
		for turn in 8:
			game._corner = turn * PI / 4
			game._iso_yaw = game._corner
			pl.place(e.at(8.0), e.dir)
			if game._hidden_at(pl.pos, pl.height, pl.deck) == INF and game.ahead_hidden() < INF:
				only += 1
				await stand.call(e.at(8.0), e.dir, 60)
				opened += int(game._open > 0.95)
				await _snap("ahead_%d" % only)
				break
		if only >= 3:
			break
	game.still = false
	game._corner = PI / 4
	_expect(only == 3 and opened == only, "the circle opens when only the road ahead is hidden (%d of %d)" % [opened, only])
	await stand.call(clear, clear_dir, 120)
	_expect(game._open == 0.0 and game._reach == 0.0, "and closes again in the open")
	var from := Time.get_ticks_usec()
	for i in 200:
		game.rider_hidden()
	print("both sight lines: %.2f ms" % ((Time.get_ticks_usec() - from) / 200000.0))
	# street signs lie along their street, and an alley mouth names only the alley
	var names := {}
	for id in game.city._sign_texts.size():
		var called: String = game.city._sign_texts[id].substr(1)
		if game.city._sign_texts[id].begins_with("#") and g.edges.any(func(e): return e.name == called): # not the boards on the way out of town
			names[id] = called
	var across := 0
	var hung := []
	for node in game.city._b.sign.nodes:
		var mm: MultiMesh = node.multimesh
		for i in mm.instance_count:
			var id := roundi(mm.get_instance_custom_data(i).r)
			if names.has(id):
				var xf: Transform3D = node.global_transform * mm.get_instance_transform(i)
				var along := Vector2(xf.basis.x.x, xf.basis.x.z).normalized()
				hung.append([names[id], Vector2(xf.origin.x, xf.origin.z)])
				across += int(not g.edges.any(func(e): return e.name == names[id] and (e.under or absf(e.way(5.0).dot(along)) > 0.99 or absf(e.way(e.length - 5.0).dot(along)) > 0.99)))
	var extra := 0
	for n in g.nodes.size():
		var meet: Array = Array(g.node_edges[n]).map(func(k): return g.edges[k])
		var wide: Array = meet.filter(func(e): return e.type != CityData.ALLEY)
		if wide.is_empty() or wide.size() == meet.size() or wide.any(func(e): return e.name != wide[0].name):
			continue
		for e in wide:
			var post: Vector2 = e.at(g.node_trim[n] + 1.4, e.half + 0.35) if e.a == n else e.at(e.length - g.node_trim[n] - 1.4, -e.half - 0.35)
			extra += int(hung.any(func(q): return q[0] == e.name and q[1].distance_to(post) < 0.3))
	_expect(hung.size() > 500 and across == 0, "street signs lie along their street (%d, %d askew)" % [hung.size(), across])
	_expect(extra == 0, "and where an alley leaves a street only the alley is named (%d)" % extra)
	var eye := Camera3D.new() # one from the front, along its edge and from behind
	eye.fov = 40.0
	game.world.add_child(eye)
	var board: Vector2 = hung[0][1]
	for q in hung:
		if q[1].distance_to(pl.pos) < board.distance_to(pl.pos):
			board = q[1]
	var lies: RoadGraph.Edge = g.edges[g.locate(board).edge]
	for turn: float in [0.5, 1.45, 3.6]:
		var from_side := lies.right.rotated(turn) * 4.0
		eye.position = Vector3(board.x + from_side.x, 3.6 + Terrain.h(board), board.y + from_side.y)
		eye.look_at(Vector3(board.x, 2.7 + Terrain.h(board), board.y))
		eye.make_current()
		await _frames(6)
		await _snap("street_sign")
	game.cam.make_current()
	eye.queue_free()
	# the same circle opens in trees and flyovers
	var lens := Vector2.LEFT # the camera follows, and they ride east
	var under := Vector2.INF
	for pool in game.city._crowns.values():
		for t in pool:
			var p: Vector2 = Vector2(t[0].x, t[0].z) - lens * t[0].y / tan(game.ISO_PITCH)
			var at := g.locate(p)
			if t[1] > 2.0 and under == Vector2.INF and at.dist < 2.0 and g.edges[at.edge].type > 0 and p.x < 260.0:
				under = p
	await stand.call(under, Vector2.RIGHT, 60)
	await _frames(50) # the view is worked out as often as it is drawn, which on a busy computer is seldom
	_expect(game._open > 0.95, "behind a tree: open %.2f" % game._open)
	await _snap("behind_tree")
	for deck in g.decks:
		if deck.bridge or deck.under:
			continue
		await stand.call(deck.at(deck.length * 0.5) + deck.right * 4.0, deck.right, 60)
		await _frames(50)
		_expect(game._open > 0.95, "under %s: open %.2f" % [deck.name, game._open])
		await _snap("under_flyover")
		pl.place(deck.at(deck.length * 0.5), deck.dir)
		pl.deck = deck.id
		for i in 60:
			pl.grace = 9.0
			await get_tree().physics_frame
		await _frames(50)
		_expect(pl.deck == deck.id and not game.city.covered(pl.pos, pl.height, -deck.dir, tan(game.ISO_PITCH), deck.id), "and it does not hide you when you ride on it")
		break
	await stand.call(clear, clear_dir, 60)
	await _frames(60)
	_expect(game._open == 0.0, "closed again out in the open")
	# a real run dry, seen from both cameras
	for view in [true, false]:
		game.iso = view
		game._apply_view()
		var av := g.edges[g.locate(Vector2(-225, 320)).edge]
		pl.place(av.at(av.length * 0.1, 4.0), av.dir)
		GS.fuel = 0.002
		Input.action_press("throttle")
		for i in 420:
			game.traffic.agents.clear()
			await get_tree().physics_frame
		_expect(pl.pushing and pl._walker.visible and not pl._rider.visible and pl.vel.length() > 2.5, "out of petrol: they walk the bike")
		if view:
			var toward := Vector2(sin(game._iso_yaw), cos(game._iso_yaw))
			var at := pl._walker.global_position
			_expect(absf((Vector2(at.x, at.z) - pl.pos).dot(toward.orthogonal())) > 0.4, "beside it, where you can see them")
		await _snap("push_iso" if view else "push_chase")
		Input.action_release("throttle")
	# rush hour at a big junction: nobody drives through anybody
	GS.minute = 1055.0
	pl.place(Vector2(-125, 322) + Vector2(-14, 14), Vector2(1, 0))
	pl.frozen = true
	pl.grace = 99.0
	game.traffic.refill()
	var through := {} # pairs, as two that are caught in each other stay so for a while
	var looks := 0
	for i in 1200:
		game.trouble.clear()
		await get_tree().physics_frame
		if i > 200 and i % 20 == 0:
			looks += 1
			for a in game.traffic.agents:
				for b in game.traffic._close.get(a, []):
					if not a.visiting and not b.visiting and absf(a.lift - b.lift) < Traffic.LEVEL and Traffic._touching(a, a.pos, a.dir, b) > 0.15:
						through[[mini(a.get_instance_id(), b.get_instance_id()), maxi(a.get_instance_id(), b.get_instance_id())]] = true
	print("overlaps %d in %d looks" % [through.size(), looks])
	_expect(through.size() <= 5, "vehicles keep out of each other in a jam")
	await _snap("jam")
	pl.frozen = false
	pl.grace = 0.0
	GS.minute = 600.0
	# a petrol seller, with the real key
	var spots: Array = GS.city.stall_spots.filter(func(q): return q[2] == "xang_le" and g.edges[q[3]].type > 0)
	var s: Array = spots[0]
	var road := g.edges[s[3]]
	var lat := (s[0] as Vector2 - road.pa).dot(road.right)
	GS.money = 300
	pl.place(road.at((s[0] - road.pa).dot(road.dir), signf(lat) * (road.half - 0.7)), road.dir)
	pl.vel = Vector2.ZERO
	await _ticks(30)
	_expect("Xăng lẻ" in game.hud.prompt, "the petrol seller asks: %s" % game.hud.prompt)
	_expect(game.hud._vendors().any(func(v): return v[1] == "xang_le"), "a small icon hangs over the stall")
	await _snap("petrol_seller")
	await _tap(KEY_F)
	await _ticks(260)
	_expect(GS.fuel > 0.25 and not pl.pushing, "and back in the saddle (%.2f)" % GS.fuel)
	# point at a dot on the map
	var w: Dictionary = GS.poi("chohom")
	pl.place(w.stop, g.edges[w.edge].dir)
	await _ticks(20)
	await _tap(KEY_F)
	await _frames(5)
	var plan: Planner = game.planner
	_expect(plan.visible, "the planner opens")
	var last: Dictionary = GS.offers["chohom"][-1]
	plan.map.fit([game.player.pos, last.stop]) # the map opens close in, so it may lie outside
	var m := InputEventMouseMotion.new()
	m.position = plan.map.to_map(last.stop)
	plan._gui_input(m)
	await _frames(5)
	_expect(plan.spot != null and plan.map.to_map(plan.spot.stop).distance_to(m.position) < 1.5, "pointing at a dot picks out its parcel")
	_expect(plan.hover == plan.spot, "in the list as well")
	await _snap("dot")
	print("SIGHTS DONE")
	get_tree().quit()

## Passengers, special loads, riders to help, events and working into the night.
## To the airport, to a village, round the sights; and depots that shut at night.
func _long_rides() -> void:
	game.bot = null
	var fares: Fares = game.fares
	var pl: PlayerBike = game.player
	var clock := GS.minute
	var purse := GS.money
	var tank := GS.fuel
	var fit := GS.energy
	var said := GS.rating
	GS.minute = 600.0
	GS.cargo.clear()
	GS.route.clear()
	game._cargo_changed()
	_expect(fares._port.size() == 4 and fares._farms.size() > 100 and fares._sights.size() >= 10, "places for longer rides: %d at the airport, %d in the villages, sights %s" % [fares._port.size(), fares._farms.size(), ", ".join(fares._sights.map(func(a): return a.label))])
	for a in fares._sights:
		_expect(GS.city.solid.push_out(a.stop, 0.5)[1] == Vector2.ZERO, "you can stop at %s" % a.label)
	var from: Dictionary = GS.city.addresses.filter(func(a): return GS.graph.edges[a.edge].type > 0 and a.stop.distance_to(Vector2(-150, 60)) < 140.0 and not GS.graph.edges[a.edge].shut)[0]
	pl.place(from.stop - GS.graph.edges[from.edge].dir * 14.0, GS.graph.edges[from.edge].dir)
	for w in fares.people:
		w.node.queue_free()
	fares.people.clear()
	fares.booked = null
	fares.request = null
	var got := {}
	for i in 400:
		if got.size() == Fares.TRIPS.size():
			break
		if fares._long_ride(from):
			var w: Fares.Waiting = fares.people[-1]
			got[w.trip] = w
			if w.trip != "tour":
				var there: Array = {"airport": fares._port, "village": fares._farms, "hills": fares._farms}.get(w.trip, fares.places.filter(func(a): return a.trip == w.trip))
				_expect(w.to in there or w.spot in there or w.trip == "hills" and (w.to.stop.y < TamDao.FOOT) != (w.spot.stop.y < TamDao.FOOT), "%s: %s, %.1f km, %s" % [w.trip, w.to.label, w.metres / 1000.0, GS.cash(w.fee)])
	_expect(got.size() == Fares.TRIPS.size() and not fares._long_ride(from), "every kind of longer ride turns up, one of each at a time (%s)" % [got.keys()])
	for t in got:
		fares.request = got[t]
		fares.ringing = 14.0
		await _frames(30)
		await _snap("trip_phone_" + t)
		fares.request = null
		game.open_planner()
		game.planner.map.fit([from.stop] + fares.stops(got[t]).map(func(a): return a.stop))
		await _frames(3)
		game.planner._choose(got[t])
		await _frames(4)
		await _snap("trip_plan_" + t)
		game.planner._choose(null)
		await _tap(KEY_TAB)
		await _frames(3)
	# all the way round on a tour
	var w: Fares.Waiting = got.get("tour")
	var way := fares.stops(w)
	_expect(way.size() == 3 and w.temper == "tourist" and fares.dest(w) == "3 sights", "a tour sees three sights: " + ", ".join(way.map(func(a): return a.label)))
	_expect(fares.board(w), "they get on")
	var p := GS.passenger()
	for i in 3:
		_expect(p.label == way[i].label and p.legs.size() == 2 - i and GS.route[0] == {"pkg": p.id}, "next: %s" % way[i].label)
		game.traffic.agents.clear()
		pl.place(way[i].stop, GS.graph.edges[way[i].edge].dir)
		game._cam_pos = Vector3.INF
		for t in 160: # after such a jump a car may turn up on the very spot
			game.traffic.agents.clear()
			await _ticks(1)
			if t == 50:
				await _snap("tour_%d" % i)
	_expect(GS.passenger().is_empty() and GS.money > purse + w.fee * 0.9, "and pay at the last one: %s for a fee of %s" % [GS.cash(GS.money - purse), GS.cash(w.fee)])
	# the night shift
	var depots: Array = GS.city.pois.filter(func(q): return q.kind == "warehouse")
	for m in [1300.0, 1500.0]:
		GS.minute = m
		game._bed_wait = 0.0
		await _ticks(8)
		var lit: Array = game._poi_rings.filter(func(n): return n.has_meta("depot") and n.visible)
		_expect(lit.size() == (3 if m < 1440.0 else 0), "%d depots lit at %s" % [lit.size(), GS.clock_text(m)])
		var shut: Dictionary = depots.filter(func(q): return not GS.depot_open(q.id))[0]
		pl.place(shut.stop, pl.forward())
		await _ticks(5)
		_expect("closed until 06:00" in game.hud.prompt, game.hud.prompt)
		await _tap(KEY_F)
		await _ticks(3)
		_expect(game.state == game.RIDE, "and there is no getting in")
		await _snap("depot_shut")
		await _tap(KEY_TAB)
		await _frames(3)
		await _snap("planner_night_%d" % int(m))
		await _tap(KEY_TAB)
	GS.minute = clock
	GS.money = purse
	GS.fuel = tank
	GS.energy = fit
	GS.rating = said
	fares.clear()
	await _ticks(300)

## They come in groups of three to eight and knock you off if you are in their way, but not while you help someone.
func _racers() -> void:
	var clock := GS.minute
	GS.minute = 1450.0
	var mates: Mates = game.mates
	var pl: PlayerBike = game.player
	var av := GS.graph.edges[GS.graph.locate(Vector2(-225, 320)).edge]
	var shape := GS.condition
	var sizes := {}
	var hits := 0
	for i in 40:
		mates.start_race()
		if mates.racers.size() > 0:
			sizes[mates.racers.size()] = true
		for h in mates.racers:
			h.node.queue_free()
		mates.racers.clear()
	_expect(sizes.keys().min() == 3 and sizes.keys().max() == 8 and sizes.size() >= 5, "groups of every size: %s" % [sizes.keys()])
	var was_on := GS.events
	var passes := {}
	for night in [[[], 1300.0], [[], 1450.0], [["football"], 1200.0], [["football"], 1300.0], [["football"], 1450.0]]: # ten minutes of each
		GS.events = night[0]
		GS.minute = night[1]
		var groups := 0
		mates._race = 40.0
		pl.place(av.at(av.length * 0.5, av.half - 0.6), av.dir)
		for i in 12000:
			var none := mates.racers.is_empty()
			pl.grace = 1.0
			mates._race_by(0.05)
			groups += int(none and not mates.racers.is_empty())
		for h in mates.racers:
			h.node.queue_free()
		mates.racers.clear()
		passes["%s %d" % ["football" if night[0] else "usual", night[1]]] = groups
	GS.events = was_on
	GS.minute = 1450.0
	print("groups of racers in ten minutes: %s" % passes)
	_expect(passes["usual 1300"] == 0 and passes["football 1200"] == 0, "no racers before their time")
	_expect(passes["usual 1450"] > 0 and passes["football 1450"] >= passes["usual 1450"] * 1.5 and passes["football 1300"] >= passes["usual 1450"] * 1.5, "many more racers on football nights, and earlier")
	var falls := []
	var packs := ["in their way", "at the kerb", "helping", "in their way", "in their way", "in their way", "in their way", "in their way", "at the kerb", "at the kerb"]
	if not args.has("--packs"): # a group may well miss you: up to six tries
		packs = packs.slice(0, 8)
	for where in packs:
		if where == "in their way" and not args.has("--packs") and hits > 0:
			continue
		GS.condition = 1.0
		game.traffic.agents.clear()
		game.trouble.clear()
		var lat: float = av.half - 0.6 if where == "at the kerb" else 2.5
		pl.place(av.at(av.length * 0.5, lat), av.dir)
		pl.down = 0.0
		mates.start_race()
		if where == "helping":
			game.start_task("Helping", 40.0, 0.1, func(): pass)
		var fell := 0
		var seen := false
		for i in 1300:
			game.traffic.agents.clear()
			game.trouble.cops.clear()
			if pl.down <= 0.0 and fell == 0: # stand your ground
				pl.vel = Vector2.ZERO
				pl.pos = av.at(av.length * 0.5, lat)
			pl.grace = 0.0 if fell == 0 else pl.grace
			await _ticks(1)
			if pl.down > 0.0 and fell == 0:
				fell = 1
				await _ticks(6)
				await _snap("racer_hit")
			if not seen and mates.racers.any(func(h): return h.time > 0.0 and h.pos.distance_to(pl.pos) < 16.0):
				seen = true
				await _snap("racer_pack")
			if mates.racers.is_empty():
				break
		falls.append(fell if where != "in their way" else 0)
		hits += fell if where == "in their way" else 0
		print("racers, %s: fell %d, bike %.2f" % [where, fell, GS.condition])
		game._stop_eating()
		_expect(seen and mates.racers.is_empty(), "they come past and are gone (%s)" % where)
	_expect(hits > 0 and falls.max() == 0, "they knock you over in the road (%d), not at the kerb or while helping" % hits)
	GS.condition = shape
	GS.minute = clock
	pl.down = 0.0
	pl.grace = 0.0
	game.trouble.new_day()

## Someone about to give up waiting is still there when you have finished helping, racers or no racers.
## Holds a course for a while. Returns the metres covered, or -1 if there was a fine or a warning on the way.
func _across(from: Vector2, dir: Vector2, ticks: int, tag := "") -> float:
	var pl: PlayerBike = game.player
	pl.place(from, dir)
	game._cam_pos = Vector3.INF
	var warned := false
	var way := 0.0
	for i in ticks:
		game.traffic.agents.clear()
		pl.heading = atan2(dir.x, -dir.y)
		pl.vel = pl.forward() * 9.0
		var was := pl.pos
		await _ticks(1)
		way += pl.pos.distance_to(was)
		warned = warned or game.trouble.warning != ""
		if i == ticks / 2 and tag != "":
			await _snap(tag)
	return -1.0 if warned else way

## Full throttle on plain grass, in young rice and in ripe: the taller the crop, the slower.
func _mire() -> void:
	var pl: PlayerBike = game.player
	var got := {}
	for want: float in [0.0, FarBank.GROWN[0], FarBank.GROWN[4]]:
		for f: PackedVector2Array in game.city.fields:
			var c := Vector2.ZERO
			for q in f:
				c += q / f.size()
			var d := Vector2.ZERO
			for i in f.size():
				if (f[i] - c).length() > d.length():
					d = f[i] - c
			if d.length() < 24.0:
				continue
			var from := c - d.normalized() * 6.0
			if absf(game.city.rice_at(c).x - (want if want > 0.0 else FarBank.GROWN[0])) > 0.01 or game.city.solid.push_out(c, 5.0)[1] != Vector2.ZERO or GS.graph.locate(c).dist < 12.0:
				continue
			var kept: Dictionary = game.city._crops
			if want == 0.0:
				game.city._crops = {}
			pl.place(from, d.normalized())
			var most := 0.0
			Input.action_press("throttle")
			for i in 150:
				game.traffic.agents.clear()
				await _ticks(1)
				most = maxf(most, pl.vel.length())
				if game.city.rice_at(pl.pos).x == 0.0 and want > 0.0:
					break
			Input.action_release("throttle")
			await _snap("mire_%d" % roundi(want * 100))
			got[want] = most * 3.6
			game.city._crops = kept
			break
	print("speed off the road by height of the rice: ", got)
	_expect(got.size() == 3 and got.values()[1] < got.values()[0] * 0.8 and got.values()[2] < got.values()[1] * 0.85, "rice slows the bike, ripe rice most: %s" % got)

## A delivery out to somebody on a bank: dry on the bank, water in the engine in the middle of a field.
func _harvest() -> void:
	var pl: PlayerBike = game.player
	var w := CityData.WAREHOUSES.filter(func(d): return d.id == GS.field_depot())[0] as Dictionary
	var from := GS.poi(w.id)
	GS.minute = 660.0
	GS.cargo.clear()
	GS.route.clear()
	pl.place(from.stop, GS.graph.edges[from.edge].dir * from.side)
	var p := GS.make_parcel("field", w)
	GS.offers[w.id].push_front(p)
	await _ticks(20)
	await _tap(KEY_F)
	await _frames(4)
	await _snap("field_offer")
	await _tap(KEY_F)
	await _frames(3)
	GS.cargo.clear() # what F loaded by itself
	GS.route.clear()
	GS.load_parcel(w.id, p)
	await _ticks(30)
	var lane := GS.graph.edges[p.edge]
	var road := lane.at(p.s, (lane.half - 1.0) * signf((p.stop - lane.at(p.s)).dot(lane.right)))
	pl.place(road, (p.stop - road).normalized())
	game._cam_pos = Vector3.INF
	await _ticks(40)
	await _snap("field_way")
	_expect(game.path_points[-1].distance_to(p.stop) < 0.5, "the way leads on over the banks (%d m from the road)" % p.off)
	pl.place(p.stop, -p.out)
	pl.soaked = 0.0
	game._cam_pos = Vector3.INF
	await _ticks(30)
	await _snap("field_door")
	var paid := GS.money
	await _ticks(260)
	_expect(GS.money > paid and GS.cargo.is_empty() and pl.water == 0.0 and pl.soaked == 0.0, "handed over on a dry bank for %d" % (GS.money - paid))
	for f: PackedVector2Array in game.city.fields:
		var c := Vector2.ZERO
		for q in f:
			c += q / f.size()
		if game.city.rice_at(c).y > 9.0 and game.city.solid.push_out(c, 6.0)[1] == Vector2.ZERO:
			pl.place(c, (f[0] - c).normalized())
			break
	GS.condition = 1.0
	pl.soaked = 0.9
	for i in 200:
		pl.vel = pl.forward() * 2.0
		await _ticks(1)
	_expect(GS.condition < 0.99 and pl.water > 0.2, "the middle of a field drowns the engine (%.2f left, %.2f m)" % [GS.condition, pl.water])
	await _snap("field_drown")
	GS.condition = 1.0
	pl.soaked = 0.0

## Off the streets: fields, lake shores, the river and the edge of the map.
func _open() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	GS.minute = 660.0
	var clear := func(p: Vector2, d: Vector2, far: float) -> bool:
		for i in int(far):
			if game.city.solid.push_out(p + d * i, 0.7)[1] != Vector2.ZERO or not CityData.open_land(p + d * i):
				return false
		return true
	var fields := []
	for x in range(450, 800, 9): # as far from any street as it gets
		for y in range(-300, 760, 9):
			var p := Vector2(x, y)
			if CityData.open_land(p):
				fields.append([g.locate(p).dist, p])
	fields.sort_custom(func(a, b): return a[0] > b[0])
	var n := 0
	for f in fields:
		for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			if n < 3 and f[0] > 36.0 + n and clear.call(f[1], d, 34.0) and pl.pos.distance_to(f[1]) > 90.0:
				n += 1
				var far: float = await _across(f[1], d, 200, "field_%d" % n)
				_expect(far > 25.0, "you can ride through the fields, %d m from a street: %d m" % [f[0], far])
	await _mire()
	await _harvest()
	_expect(n == 3, "%d stretches of field tried" % n)
	# beside the pavement of a road, where it used to count as riding on it
	var beside := 0
	for e in g.streets:
		for k in 24:
			var lat: float = (e.half + RoadGraph.WALK[e.type] + 1.0 + k % 4) * (1.0 if k < 12 else -1.0)
			var from := e.at(6.0 + k % 12 / 4 * 12.0, lat)
			if beside == 0 and e.type != CityData.ALLEY and e.length > 70.0 and clear.call(from, e.dir, 28.0) and g.locate(from + e.dir * 14.0).edge == e.id:
				beside += 1
				for w in game.trouble._wrong:
					game.trouble._wrong[w] = 0.0
				_expect(await _across(from, e.dir, 160) > 18.0, "nobody minds you on the grass beside %s" % e.name)
	_expect(beside == 1, "there is grass beside a road to try")
	# lakes: some way round every one, on the path
	for i in CityData.LAKES.size():
		if game.city.left_out.lakes.has(i):
			continue
		var way := CityData.shore_of(CityData.LAKES[i])
		var free := 0
		for j in 72:
			var on := way.at(TAU * j / 72.0)
			var p: Vector2 = on[0] + on[1] * 2.0
			free += int(game.city.solid.push_out(p, 0.5)[1] == Vector2.ZERO and PlayerBike._ground_at(p, g.locate(p).dist))
		_expect(free > 66, "the path round lake %d is open: %d of 72" % [i, free])
	var lake := CityData.shore_of(CityData.LAKES[0])
	for i in CityData.LAKES.size():
		if CityData.shore_of(CityData.LAKES[i]).length() > lake.length():
			lake = CityData.shore_of(CityData.LAKES[i])
	var best := [0.0, 0.0]
	for j in 72: # where the streets are furthest off
		var on := lake.at(TAU * j / 72.0)
		var off: float = g.locate(on[0] + on[1] * 2.0).dist
		if off > best[0]:
			best = [off, TAU * j / 72.0]
	var on := lake.at(best[1])
	await _across(on[0] + on[1] * 2.0, on[1].orthogonal(), 40, "lake")
	_expect(pl.pos.distance_to(on[0]) > 3.0, "you ride along the lake, %d m from a street" % best[0])
	# the edge of the map and the water hold you, without a crash
	var w := CityData.WORLD
	for y in range(-300, 700, 20):
		var p := Vector2(w.end.x - 14.0, y)
		if clear.call(p, Vector2.RIGHT, 12.0) and g.locate(p).dist > 34.0:
			await _across(p, Vector2(1, 0.5).normalized(), 150, "edge")
			_expect(w.has_point(pl.pos) and pl.pos.x > w.end.x - 3.0 and pl.pos.y > p.y + 4.0, "the fence at the edge holds, and you slide along it: %s" % pl.pos.round())
			break
	for x in range(380, 700, 20): # and the one in the north, 300 m further out than it was
		var p := Vector2(x, w.position.y + 14.0)
		if clear.call(p, Vector2.UP, 12.0):
			await _across(p, Vector2(0.5, -1).normalized(), 150, "north")
			_expect(w.has_point(pl.pos) and pl.pos.y < w.position.y + 3.0, "you ride up to the northern edge: %s" % pl.pos.round())
			break
	for e in g.decks:
		if not e.bridge:
			continue
		for end: float in [1.0, -1.0]:
			for side: float in [-1.0, 1.0]:
				var from := e.at(0.0 if end > 0.0 else e.length, (e.half + 2.2) * side) - e.dir * end * 4.0
				if not PlayerBike._ground_at(from, g.locate(from).dist):
					continue
				await _across(from, e.dir * end, 170)
				_expect(not CityData.in_river(pl.pos) or pl.deck >= 0, "no riding onto the water beside %s" % e.name)
	pl.place(g.streets[0].at(5.0), g.streets[0].dir)

## Someone gets on at the nearest address and turns out to have a secret.
func _secret(kind: String, near: Vector2) -> Dictionary:
	var g := GS.graph
	GS.cargo.clear()
	GS.route.clear()
	game.trouble.clear()
	game.intrigue.clear()
	GS.fuel = 1.0
	GS.condition = 1.0
	GS.energy = 1.0
	var some: Array = GS.city.addresses.filter(func(a): return g.edges[a.edge].type > 0 and not g.edges[a.edge].shut)
	some.sort_custom(func(a, b): return a.stop.distance_squared_to(near) < b.stop.distance_squared_to(near))
	var to: Dictionary = some.filter(func(a): return a.stop.distance_to(near) > 380.0)[0]
	var w: Fares.Waiting = game.fares.add(some[0], to, "hurry")
	w.twist = kind
	game.player.place(some[0].stop, g.edges[some[0].edge].dir * some[0].side)
	game._cam_pos = Vector3.INF
	await _ticks(5)
	game.fares.board(w)
	return GS.passenger()

## The auto-player tries both kinds of surprise ride, over and over.
func _plots() -> void:
	_busy = true
	GS.weather.force("sunny", 0.0)
	var x: Intrigue = game.intrigue
	x.rng.seed = int(opt("seed", "1"))
	for i in int(opt("rounds", "6")):
		GS.minute = 620.0
		var kind := "tail" if i % 2 == 0 else "flee"
		var p := await _secret(kind, [Vector2(-225, 320), Vector2(60, -60), Vector2(-420, 60), Vector2(130, 250), Vector2(-100, 100), Vector2(-300, 200)][(i / 2 + int(opt("seed", "1"))) % 6])
		var fee: int = p.fee
		var t := 0.0
		while t < 25.0 and not x.on():
			await _ticks(6)
			t += 0.1
		var ran := 0.0
		var least := 999.0
		var most := 0.0
		var home: Vector2 = game.player.pos
		while x.on() and ran < 200.0:
			await _ticks(6)
			ran += 0.1
			if x.on():
				least = minf(least, x.rider.pos.distance_to(game.player.pos))
				most = maxf(most, x.rider.pos.distance_to(game.player.pos))
		print("PLOT %s: said after %.0f s, %s after %.0f s, %.0f to %.0f m apart, ended %.0f m from the start" % [kind, t, ("won" if p.fee > fee else "caught" if not p in GS.cargo else "lost") if ran < 200.0 else "STILL GOING", ran, least, most, home.distance_to(game.player.pos)])
	get_tree().quit()

## Passengers with a secret: somebody to follow, or somebody to get away from.
func _secrets() -> void:
	game.bot = null
	var x: Intrigue = game.intrigue
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	GS.minute = 620.0
	var calm := func():
		game.traffic.agents.clear()
		game.trouble.clear()
		GS.energy = 1.0
	# somebody to follow
	var p: Dictionary = await _secret("tail", Vector2(-225, 320))
	var fee: int = p.fee
	var asked: String = p.label
	_expect(not x.on() and game._markers.has(p.id) and p.fee > 0, "at first it is a ride like any other")
	x._tell = 0.0
	await _ticks(2)
	_expect(x.on() and x.kind == "tail" and x.rider != null and not game._markers.has(p.id), "then they want you to follow somebody")
	_expect(x.rider.pos.distance_to(pl.pos) > 20.0 and x.rider.pos.distance_to(pl.pos) < 45.0, "just ahead (%.0f m)" % x.rider.pos.distance_to(pl.pos))
	await _ticks(20)
	await _snap("tail")
	var t := 0
	while x.on() and t < 9000:
		calm.call()
		if t % 5 == 0 and x.rider.pos.distance_to(pl.pos) > 30.0: # drop in behind
			pl.place(x.rider.pos - x.rider.dir * 24.0, x.rider.dir)
		await _ticks(1)
		t += 1
		if t == 400:
			game._cam_pos = Vector3.INF
			await _ticks(3)
			await _snap("tail_ride")
			_expect(x.on(), "they are still on their way")
			var near_end := x._to.stop as Vector2 # the last stretch is enough
			x.rider.path = PackedVector2Array([near_end])
			x.rider.pos = near_end - g.edges[x._to.edge].dir * 25.0
	_expect(not x.on() and p.fee > fee * 1.7 and p.label != asked and game._markers.has(p.id) and GS.route.has({"pkg": p.id}), "followed to %s, and it pays %s instead of %s" % [p.label, GS.cash(p.fee), GS.cash(fee)])
	pl.place(p.stop, g.edges[p.edge].dir)
	var purse := GS.money
	for i in 160:
		calm.call()
		await _ticks(1)
	_expect(GS.passenger().is_empty() and GS.money > purse + fee * 1.5, "they get off there")
	# hanging back too long, and sitting on their wheel
	for how in ["far", "near"]:
		p = await _secret("tail", Vector2(-225, 320))
		asked = p.label
		fee = p.fee
		x._tell = 0.0
		await _ticks(2)
		t = 0
		while x.on() and t < 4000: # they may wait at two red lights
			calm.call()
			if how == "near":
				pl.place(x.rider.pos - x.rider.dir * 4.0, x.rider.dir)
				pl.vel = x.rider.dir * 6.0
			else:
				x.strain.far = maxf(x.strain.far, 10.0)
				pl.place(x.rider.pos - x.rider.dir * 100.0, x.rider.dir)
			await _ticks(1)
			t += 1
		_expect(not x.on() and p in GS.cargo and p.label == asked and p.fee == fee and p.due > GS.minute, "too %s: it is an ordinary ride again" % how)
	# somebody after your passenger
	p = await _secret("flee", Vector2(60, 322))
	fee = p.fee
	x._tell = 0.0
	await _ticks(2)
	_expect(x.on() and x.kind == "flee" and x.rider.pos.distance_to(pl.pos) > 30.0, "or somebody is after them (%.0f m)" % x.rider.pos.distance_to(pl.pos))
	var from := x.rider.pos.distance_to(pl.pos)
	for i in 240:
		calm.call()
		await _ticks(1)
		if not x.on():
			break
	_expect(x.on() and x.rider.pos.distance_to(pl.pos) < from - 8.0, "they come closer")
	await _snap("flee")
	pl.place(p.stop, g.edges[p.edge].dir)
	await _ticks(30)
	pl.place(pl.pos + Vector2(1, 0), g.edges[p.edge].dir)
	_expect(p in GS.cargo, "nobody gets off while they are being chased")
	t = 0
	while x.on() and t < 900:
		calm.call()
		await _ticks(1)
		t += 1
	_expect(not x.on() and p in GS.cargo and p.fee > fee * 1.6, "far enough away you are rid of them")
	p = await _secret("flee", Vector2(-225, 320))
	x._tell = 0.0
	purse = GS.money
	var stars := GS.rating
	t = 0
	await _ticks(2)
	while x.on() and t < 1800:
		calm.call()
		await _ticks(1)
		t += 1
	_expect(GS.passenger().is_empty() and GS.money > purse and GS.rating == stars and game.state == game.RIDE, "stand still and they are caught: a part of the fare, and no hard feelings")
	GS.route.clear()

const THROWN := 3.0                ## metres a hit may send you, on top of what you were doing anyway

## Hits of every sort, and how far each throws the bike: --bounce
func _bounce() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	var tar: RoadGraph.Edge = g.streets[0]
	for e in g.streets:
		if e.type == CityData.AVENUE and e.inner == 0.0 and not e.high and e.length > tar.length:
			tar = e
	var names := {Traffic.BIKE: "bike", Traffic.CAR: "car", Traffic.TRUCK: "truck", Traffic.BUS: "bus"}
	var worst := [0.0, ""]
	for kind: int in names.keys().slice(1) if opt("part", "0") == "0" else []:
		for way in ["head on", "from the side", "from behind"]:
			for mine in [0.0, 6.0, 12.0]:
				if way == "from behind" and mine > 6.0:
					continue
				for fresh in [false, true]: # just up from a fall, when nothing knocks you off
					var a := Traffic.Agent.new()
					a.kind = kind
					a.edge = tar
					a.fwd = true
					a.lat = 2.5
					a.want_lat = 2.5
					a.s = tar.length * 0.4
					a.bold = 1.0
					a.speed = 12.0
					a.pos = tar.at(a.s, a.lat)
					a.dir = tar.dir
					var dir: Vector2 = {"head on": -tar.dir, "from the side": tar.right, "from behind": tar.dir}[way]
					var meet: Vector2 = tar.at(a.s + 9.0, 2.5)
					pl.place(meet - dir * mine * 0.5, dir)
					GS.condition = 1.0
					GS.fuel = 1.0
					GS.energy = 1.0
					var hit := -1
					var from := Vector2.ZERO
					var far := 0.0
					var top := 0.0
					for i in 150:
						game.traffic.agents.clear()
						game.traffic.agents.append(a)
						game.traffic.walkers.clear()
						if hit < 0:
							a.speed = 12.0
							pl.vel = dir * mine
							pl.grace = 1.0 if fresh else 0.0
						var was := pl.vel
						await _ticks(1)
						if hit < 0 and (pl.vel - was).length() > 1.0:
							hit = i
							from = pl.pos
						if hit >= 0 and pl.vel.dot(dir) < 0.0 or hit >= 0 and way != "head on":
							top = maxf(top, pl.vel.length())
							far = maxf(far, (pl.pos - from).dot(tar.dir) if way == "from the side" else pl.pos.distance_to(from))
					var what := "%s at 43 km/h %s, you at %d km/h%s" % [names[kind], way, roundi(mine * 3.6), ", just up" if fresh else ""]
					print("B %5.1f m  %5.1f km/h  %s%s" % [far, top * 3.6, what, "" if hit >= 0 else " (missed)"])
					if way != "from behind" and far > worst[0]:
						worst = [far, what]
	_expect(worst[0] < THROWN, "nothing throws you far: at most %.1f m, by a %s" % worst)
	# and into walls, posts and corners all over the city, bare and with a wardrobe
	var dice := RandomNumberGenerator.new()
	dice.seed = int(opt("part", "0"))
	worst = [0.0, ""]
	var leap := [0.0, ""]
	for run in 110 if opt("part", "0") != "0" else 0:
		var e: RoadGraph.Edge = g.streets[dice.randi() % g.streets.size()]
		if e.closed or e.length < 16.0:
			continue
		var wide := run % 2 == 1
		GS.cargo = [{"id": 900, "edge": 0, "s": 1.0, "stop": Vector2(9999, 9999), "kind": "bulky", "slots": 9, "kg": 48.0, "frag": 0.0, "cond": 1.0, "name": "Wardrobe"}] if wide else []
		pl.refresh_look()
		var dir := Vector2.RIGHT.rotated(dice.randf() * TAU)
		var spot := e.at(dice.randf_range(6.0, e.length - 6.0), e.half * 0.5)
		if game.city.solid.push_out(spot, 1.0)[1] != Vector2.ZERO: # not from inside something
			continue
		pl.place(spot, dir)
		GS.condition = 1.0
		GS.fuel = 1.0
		GS.energy = 1.0
		pl.vel = dir * dice.randf_range(4.0, 14.0)
		Input.action_press("throttle", 0.6)
		var hit := false
		if run % 3 > 0:
			Input.action_press(["left", "right"][run % 3 - 1], 0.7)
		var from := Vector2.ZERO
		var went := Vector2.ZERO
		for i in 90:
			game.traffic.agents.clear()
			game.traffic.walkers.clear()
			pl.grace = 0.0 if run % 4 < 2 else 1.0
			var was := pl.vel
			var at := pl.pos
			await _ticks(1)
			var jump: float = pl.pos.distance_to(at) - maxf(was.length(), pl.vel.length()) / 60.0
			if jump > 0.4:
				print("J %.2f m tick %d at %s to %s going %s now %s deck %d wide %s down %.1f" % [jump, i, at, pl.pos, was, pl.vel, pl.deck, wide, pl.down])
			if jump > leap[0]:
				leap = [jump, "at %s going %s%s" % [at, was, ", wide" if wide else ""]]
			if (pl.vel - was).length() > 2.0 and was.length() > 2.0:
				hit = true
				from = pl.pos
				went = was.normalized()
			if hit and -(pl.pos - from).dot(went) > worst[0] and pl.vel.dot(pl.forward()) < 0.0:
				worst = [-(pl.pos - from).dot(went), "at %s going %s, vel now %s%s" % [at, went, pl.vel, ", wide" if wide else ""]]
		Input.action_release("left")
		Input.action_release("right")
		Input.action_release("throttle")
	GS.cargo = []
	pl.refresh_look()
	_expect(worst[0] < THROWN, "walls do not either: back %.1f m, %s" % worst)
	_expect(leap[0] < 0.8, "and nothing moves the bike in one go: %.2f m, %s" % leap)
	get_tree().quit()

## The sky before, in and after rain, by day and at night; and the ends of every bridge over the river.
func _skies() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var g := GS.graph
	var w: Weather = GS.weather
	var decks := g.decks.filter(func(e): return e.bridge)
	for e in decks:
		for far in [false, true]:
			var s: float = e.length - 4.0 if far else 4.0
			w.force("sunny", 0.0)
			GS.minute = 600.0
			game.traffic.agents.clear()
			pl.place(e.at(s, e.half * 0.5 * (-1.0 if far else 1.0)), -e.dir if far else e.dir)
			pl.deck = e.id
			await _ticks(30)
			await _snap("%s_%d" % [e.name.validate_filename().replace(" ", ""), int(far)])
	var up: RoadGraph.Edge = decks[0]
	w.force("sunny", 0.0)
	w.plan = [[0.0, "sunny"], [780.0, "cloudy"], [840.0, "storm"], [930.0, "cloudy"], [1200.0, "rain"]]
	w._fill(0.0)
	_expect(w.gloom(700.0) == 0.0 and w.gloom(810.0) > 0.2 and w.gloom(839.0) > 0.9 and w.rain(839.0) == 0.0, "it is dark before the first drop")
	_expect(w.gloom(929.0) == 1.0 and w.gloom(945.0) < 1.0 and w.gloom(1000.0) == 0.0, "and clears slowly afterwards")
	var last := -1.0
	for m in [700.0, 795.0, 815.0, 838.0, 870.0, 950.0, 1190.0]:
		for view in 2:
			GS.minute = m
			game.iso = view == 1
			game._apply_view()
			game._cam_pos = Vector3.INF
			game._iso_focus = Vector2.INF
			game.traffic.agents.clear()
			pl.place(up.at(up.length * 0.5, 2.5), up.dir)
			pl.deck = up.id
			await _ticks(40)
			if view == 0 or m in [700.0, 838.0]:
				await _snap("sky_%d_%d" % [m, view])
			if view == 0 and m == 838.0:
				_expect(game.sky.get_shader_parameter("storm") == 0.0, "no clouds before the storm, only the dark")
			if view == 0 and m == 870.0:
				_expect(game.sky.get_shader_parameter("storm") > 0.9, "and its own clouds when it is here")
		if m <= 838.0:
			var now: float = game.sun.light_energy
			_expect(last < 0.0 or now < last, "the light goes: %.2f" % now)
			last = now
	get_tree().quit()

## Someone stuck at the roadside, from finding them to seeing them off; and too much of the horn.
func _errands() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var g := GS.graph
	var x: Errand = game.errand
	var mini: Control = game.hud._mini
	GS.weather.force("sunny", 0.0)
	await _ticks(60)
	if opt("height", "") != "":
		Touch.mode = 1
		get_window().size = Vector2i(412, int(opt("height", "")))
		await _frames(20)
	var clear_road := func():
		game.traffic.agents.clear()
		game.traffic.walkers.clear()
		game.trouble.clear()
	var ride_to := func(at: Dictionary, back: float) -> void:
		var e := g.edges[at.edge]
		pl.place(at.stop - e.dir * signf((at.stop - e.at(at.s)).dot(e.right)) * back, e.dir * signf((at.stop - e.at(at.s)).dot(e.right)))
	var get_stuck := func(sort: String) -> bool:
		x.clear()
		for i in 60:
			if x.appear(sort):
				return true
		return false
	GS.cargo.clear()
	GS.route.clear()
	for sort in ["fuel", "tool"]:
		GS.money = 0 # it can be done with nothing
		_expect(get_stuck.call(sort), "somebody gets stuck: %s" % sort)
		var w: Errand.Stuck = x.job
		var e := g.edges[w.spot.edge]
		_expect(e.type != CityData.ALLEY and absf(g.locate(w.bike).lat) > e.half - 0.3 and w.metres > 400.0 and w.metres < 1600.0, "at the kerb, %d m there and back" % w.metres)
		ride_to.call(w.spot, 11.0)
		clear_road.call()
		await _ticks(20)
		_expect(game.trouble.shouts.any(func(q): return q[0] == w and q[1] in Errand.LINES[sort]), "they say what is wrong")
		await _snap("stuck_" + sort)
		ride_to.call(w.spot, 0.0)
		clear_road.call()
		await _ticks(4)
		_expect(game.hud.prompt.begins_with("[F] Fetch"), game.hud.prompt)
		await _snap("ask_" + sort)
		await _tap(KEY_TAB)
		game.planner.map.fit([w.spot.stop, w.shop.stop])
		await _frames(3)
		await _mouse(game.planner.map.to_map(w.spot.stop))
		await _frames(3)
		_expect(game.planner.stuck and game.planner.needy and not x.booked, "pointing at them on the map shows the job")
		await _snap("map_" + sort)
		await _mouse(game.planner.map.to_map(w.spot.stop), true, true)
		await _frames(3)
		_expect(x.booked and GS.route.size() == 2 and GS.route[0] == {"poi": w.shop.id} and GS.route[1] == Errand.STOP, "a click takes it: the shop, then back")
		var limit := w.until
		await _snap("map_taken_" + sort)
		_expect(game.planner.labels.has("Cancel job"), "with an x to call it off")
		await _later()
		await _mouse(game.planner.labels["Cancel job"].get_center(), true, true)
		await _frames(3)
		_expect(not x.booked and GS.route.is_empty() and GS.pickups.is_empty() and x.job == w, "the x drops it, and they still wait")
		await _mouse(game.planner.map.to_map(w.spot.stop), true, true)
		await _frames(3)
		_expect(x.booked and w.until == limit, "taken again, with no time won")
		await _later()
		await _mouse(game.planner.map.to_map(w.spot.stop), true, true)
		await _frames(3)
		_expect(not x.booked and GS.route.is_empty() and not game.planner.needy, "another click drops it")
		await _tap(KEY_TAB)
		await _ticks(4)
		game.hud.folded = false
		await _ticks(40)
		clear_road.call()
		if opt("height", "") == "":
			ride_to.call(w.spot, 40.0)
			await _ticks(3)
			await _mouse(mini.position + mini.spot(w.spot.stop), true, true)
			await _ticks(3)
			_expect(x.booked and GS.route.size() == 2, "a click on the phone takes it too")
			await _later()
			await _mouse(mini.position + mini.spot(w.spot.stop), true, true)
			await _ticks(3)
			_expect(not x.booked and GS.route.is_empty(), "and another drops it")
		ride_to.call(w.spot, 0.0)
		clear_road.call()
		await _ticks(4)
		await _tap(KEY_F)
		await _ticks(4)
		_expect(x.booked and GS.route.size() == 2, "F beside them takes it")
		_expect(game.fares.on_offer().is_empty() and not game.fares.people[0].node.visible if not game.fares.people.is_empty() else true, "nobody asks for a ride meanwhile")
		_expect(GS.can_load({"slots": 1, "kind": "doc"}), "parcels may come along")
		await _ticks(30)
		await _snap("phone_" + sort)
		var other: Dictionary = x.shops(sort).filter(func(q): return q.id != w.shop.id)[0] if sort == "tool" else w.shop
		ride_to.call(other, 0.0)
		clear_road.call()
		await _ticks(4)
		_expect(game.hud.prompt.begins_with("[F] Get"), game.hud.prompt)
		await _snap("get_" + sort)
		await _tap(KEY_F)
		await _ticks(100)
		_expect(w.have and GS.route == [Errand.STOP] and game.state == game.RIDE, "got it, at %s" % ("any garage" if sort == "tool" else "the pump"))
		_expect(not game.hud.prompt.begins_with("[F] Get"), "and the place is itself again: " + game.hud.prompt)
		GS.money = 0
		w.quick = GS.minute + (30.0 if sort == "fuel" else -1.0)
		w.until = GS.minute + 60.0
		ride_to.call(w.spot, 0.0)
		clear_road.call()
		await _ticks(6)
		_expect(game.hud.prompt.begins_with("[F] Give"), game.hud.prompt)
		await _snap("give_" + sort)
		await _tap(KEY_F)
		await _ticks(60)
		await _snap("doing_" + sort)
		await _ticks(110)
		_expect(x.job == null and not x.booked and GS.route.is_empty() and GS.pickups.is_empty(), "done")
		_expect(GS.money == w.fee + (roundi(w.fee * Errand.TIP) if sort == "fuel" else 0), "paid %d%s" % [GS.money, " with a tip for being quick" if sort == "fuel" else ""])
		_expect(x.leaving != null and game.trouble.shouts.any(func(q): return q[0] == x.leaving), "they thank you and ride off")
		await _snap("off_" + sort)
		var was: Vector2 = x.leaving.pos if x.leaving != null else Vector2.ZERO
		await _ticks(120)
		_expect(x.leaving == null or x.leaving.pos.distance_to(was) > 5.0, "really off")
	# too late: nothing, and a little of your good name
	get_stuck.call("fuel")
	x.take()
	GS.money = 0
	GS.rating = 4.5
	x.job.until = GS.minute - 1.0
	await _ticks(3)
	_expect(x.job == null and GS.route.is_empty() and GS.money == 0 and is_equal_approx(GS.rating, 4.45), "too late: no pay, and %.2f stars" % GS.rating)
	# not with a passenger, nor with one waiting
	get_stuck.call("tool")
	await _ticks(60)
	if not game.fares.people.is_empty():
		game.fares.book(game.fares.people[0])
		_expect(not x.on_offer(), "not with a passenger waiting for you")
		x.ask()
		_expect(not x.booked, "so it cannot be taken either")
		game.fares._unbook()
	_expect(x.on_offer(), "and then again")
	# a parcel already going to the same shop keeps its stop
	GS.route = [{"poi": x.job.shop.id}]
	x._added = ""
	x.job.asked = false
	x.take()
	if x._added == "":
		x.drop()
		_expect(GS.route == [{"poi": x.job.shop.id}], "a stop of your own stays when you drop them")
	GS.route.clear()
	x.clear()
	# a passenger who has had enough: an alert that cannot be missed, gone after a while
	x.clear()
	game.hud.folded = true
	for way in ["off", "waiting"]:
		GS.cargo.clear()
		GS.route.clear()
		game.fares.clear()
		game.hud.toasts.clear()
		var home: Dictionary = GS.city.addresses[0]
		var far_off: Dictionary = GS.city.addresses[GS.city.addresses.size() / 2]
		pl.place(g.edges[home.edge].at(home.s, 1.5), g.edges[home.edge].dir)
		clear_road.call()
		var who: Fares.Waiting = game.fares.add(home, far_off, "careful")
		if way == "off":
			game.fares.board(who)
			await _ticks(5)
			GS.passenger().cond = 0.01
		else:
			game.fares.book(who)
			who.until = GS.minute - 1.0
		await _ticks(30)
		_expect(GS.passenger().is_empty() and GS.route.is_empty() and game.hud.lost.size() == 3, "they leave, with an alert: %s" % [game.hud.lost])
		await _snap("lost_" + way)
		await _ticks(60 * 3)
		_expect(not game.hud.lost.is_empty(), "it stays long enough to read")
		await _ticks(60 * 4)
		_expect(game.hud.lost.is_empty(), "and then goes")
	# the horn: two hoots pass, a string of them does not
	var av := g.edges[g.locate(Vector2(-225, 320)).edge]
	pl.place(av.at(av.length * 0.4, 3.0), av.dir)
	game.trouble.clear()
	await _ticks(240)
	var lines: Array = Trouble.HORN + Trouble.HORN_JAM + Trouble.HORN_NIGHT
	var heard := func() -> int: return game.trouble.shouts.filter(func(q): return q[1] in lines).size()
	var near: Traffic.Walker = null
	if game.traffic.walkers.is_empty():
		game.traffic._spawn_walker(0.0)
	near = game.traffic.walkers[0]
	var there := near.pos
	pl.place(there + Vector2(3.0, 0.0), av.dir)
	game.trouble.clear()
	pl.honk()
	pl.honk()
	_expect(heard.call() == 0, "nobody minds a hoot or two")
	for i in 4:
		pl.honk()
		await _ticks(12)
	_expect(heard.call() == 1, "hoot on and somebody close by has had enough")
	await _ticks(10)
	await _snap("horn")
	var most := 0
	var said := 1
	for i in 60: # with somebody always at hand
		if game.traffic.walkers.is_empty():
			game.traffic._spawn_walker(0.0)
		else:
			pl.pos = game.traffic.walkers[0].pos + Vector2(3.0, 0.0)
		var quiet: float = game.trouble._hushed
		pl.honk()
		if game.trouble._hushed > quiet: # each complaint starts a pause
			said += 1
		most = maxi(most, heard.call())
		await _ticks(10)
	_expect(most >= 1 and most <= 3 and said >= 2, "one after another, not all at once (%d, at most %d together)" % [said, most])
	game.trouble.clear()
	game.traffic.agents.clear()
	game.traffic.walkers.clear()
	for i in 8:
		pl.honk()
	_expect(heard.call() == 0, "an empty street does not care")
	get_tree().quit()

func _people() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var fares: Fares = game.fares
	var mates: Mates = game.mates
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	await _ticks(400)
	_expect(fares.people.size() >= 4, "people wait at the kerb (%d)" % fares.people.size())
	var av := g.edges[g.locate(Vector2(-225, 320)).edge]
	var clear_road := func():
		game.traffic.agents.clear()
		game.trouble.clear()
	# with nothing to do, somebody near by rings
	GS.cargo.clear()
	GS.route.clear()
	game.hud.folded = true
	pl.place(fares.people[0].spot.stop + (g.edges[fares.people[0].spot.edge].dir * 30.0), g.edges[fares.people[0].spot.edge].dir)
	fares._next_call = 0.1
	clear_road.call()
	await _ticks(50)
	_expect(fares.request != null and game.hud._fold < 0.5, "a ride request brings the phone up")
	await _snap("request")
	var first: Fares.Waiting = fares.request
	fares.ringing = 14.0
	await _mouse(game.hud.fold_tab().get_center(), true, true)
	await _ticks(30)
	_expect(fares.request == first and game.hud._fold == 1.0, "and it can be put away while it rings")
	await _snap("request_folded")
	await _tap(KEY_P)
	await _ticks(30)
	_expect(fares.request == first and game.hud._fold == 0.0, "and brought back to answer")
	await _tap(KEY_P)
	await _ticks(3)
	await _tap(KEY_X)
	await _ticks(2)
	_expect(fares.request == null and first in fares._refused, "X turns it down")
	# the bell: no more calls until it is on again
	fares._refused.clear()
	fares._next_call = 0.1
	await _ticks(20)
	_expect(fares.request != null, "it rings again")
	await _mouse(game.hud.bell_tab().get_center(), true, true)
	await _ticks(2)
	_expect(not GS.alerts and fares.request == null and fares._refused.is_empty(), "the bell silences it")
	fares._next_call = 0.1
	await _ticks(60)
	_expect(fares.request == null, "and nobody rings while it is off")
	await _snap("alerts_off")
	fares.ask(fares.people[0])
	await _ticks(3)
	_expect(fares.is_booked(fares.people[0]), "a face on the map can still be asked")
	GS.toggle_poi(GS.route[0].poi)
	await _ticks(3)
	game.hud.toasts.clear()
	await _ticks(40) # the phone goes down again
	await _mouse(game.hud.bell_tab().get_center(), true, true)
	await _ticks(2)
	_expect(GS.alerts, "the bell brings them back")
	await _mouse(game.hud.way_tab().get_center(), true, true)
	await _ticks(2)
	_expect(not game.arrows_on() and GS.alerts, "the button beside it hides the green arrows")
	await _snap("arrows_off")
	await _mouse(game.hud.way_tab().get_center(), true, true)
	await _ticks(2)
	_expect(game.arrows_on(), "and shows them again")
	fares._next_call = 0.1
	fares._refused.clear()
	await _ticks(20)
	first = fares.request
	await _tap(KEY_G)
	await _ticks(30)
	_expect(fares.booked == first and GS.route.size() == 1 and game.path_points.size() > 1, "G takes it, and the way there is shown")
	game.hud.folded = false
	await _ticks(20)
	await _snap("booked")
	await _tap(KEY_TAB)
	await _snap("planner_booked")
	await _tap(KEY_TAB)
	GS.toggle_poi(GS.route[0].poi)
	await _ticks(4)
	_expect(fares.booked == null and GS.pickups.is_empty(), "taking the stop off cancels it")
	await _start_company()
	# or choose them on the planner's map
	await _tap(KEY_TAB)
	var pick: Fares.Waiting = fares.people[0]
	game.planner.map.fit([pl.pos, pick.spot.stop])
	await _frames(3)
	await _mouse(game.planner.map.to_map(pick.spot.stop))
	await _frames(3)
	_expect(game.planner.caller != null, "pointing at a face on the map says who it is")
	_expect(game.planner.who == game.planner.caller and fares.booked == null, "and shows the job, before you take it")
	await _snap("planner_caller")
	pick = game.planner.caller
	_expect(game.planner._route_card.size.y > 90.0 and game.planner._right_rect().encloses(game.planner._route_card), "their details are in the route panel")
	await _mouse(game.planner.map.to_map(pick.spot.stop), true, true)
	await _frames(3)
	_expect(fares.is_booked(pick) and GS.route.size() == 1 and game.planner.who == pick, "one click takes the job")
	await _snap("planner_job_taken")
	await _mouse(game.planner.map.to_map(pick.spot.stop), true, true)
	await _frames(3)
	await _later()
	await _mouse(game.planner.map.to_map(pick.spot.stop), true, true)
	await _frames(3)
	_expect(not fares.is_booked(pick) and fares.booked == null and GS.route.is_empty() and GS.pickups.is_empty(), "another click drops it, and it is off the route")
	_expect(game.planner.chosen == null and pick in fares.on_offer(), "they still wait there")
	await _snap("planner_job_dropped")
	await _mouse(game.planner.map.to_map(pick.spot.stop), true, true)
	_expect(fares.is_booked(pick) and GS.route.size() == 1, "and can be taken again")
	fares._asked_at = Time.get_ticks_msec()
	await _mouse(game.planner.map.to_map(pick.spot.stop), true, true)
	_expect(fares.is_booked(pick) and GS.route.size() == 1, "a double click does no harm")
	await _frames(3)
	await _later()
	await _mouse(game.planner.labels["Cancel job"].get_center())
	await _frames(3)
	_expect(game.planner.who == pick, "their details stay when the pointer leaves the face")
	await _snap("planner_cancel")
	await _mouse(game.planner.labels["Cancel job"].get_center(), true, true)
	await _frames(3)
	_expect(not fares.is_booked(pick) and GS.route.is_empty() and game.planner.who == null and not game.planner.labels.has("Cancel job"), "the x in their details calls it off")
	await _tap(KEY_TAB)
	await _ticks(3)
	_expect(not fares.is_booked(pick) and GS.route.is_empty(), "off the route, off the job")
	# or tap a face on the phone's little map
	var stood := pl.pos
	pl.place(pick.spot.stop - g.edges[pick.spot.edge].dir * 40.0, g.edges[pick.spot.edge].dir)
	await _frames(6)
	await _mouse(game.hud._mini.position + game.hud._mini.spot(pick.spot.stop), true, true)
	await _ticks(4)
	_expect(fares.is_booked(pick) and fares.request == null and GS.route.size() == 1, "tapping a face on the phone takes the job")
	await _snap("phone_asked")
	await _later()
	await _mouse(game.hud._mini.position + game.hud._mini.spot(pick.spot.stop), true, true)
	await _ticks(4)
	_expect(not fares.is_booked(pick) and GS.route.is_empty() and GS.pickups.is_empty(), "tapping it again drops the job")
	# or anywhere at all on it
	var mini: Control = game.hud._mini
	var free := Vector2.ZERO
	for i in 200: # a patch with nothing on it, close to a street
		free = Vector2(12 + (i * 37) % int(mini.size.x - 24), 12 + (i * 23) % int(mini.size.y - 24))
		if g.locate(pl.pos + (free - (mini.size * 0.5).floor()) / mini.k).dist < 25.0 and game.hud.face_at(mini.position + free) == null and free.distance_to(mini.size * 0.5) > 25.0 and GS.city.pois.all(func(q): return mini.spot(q.stop).distance_to(free) > 12.0):
			break
	await _mouse(mini.position + free, true, true)
	await _ticks(30)
	_expect(GS.route == [GS.MARK] and game.path_points.size() > 1 and mini.spot(GS.poi("mark").stop).distance_to(free) < 30.0, "a click on the phone's map sets off for that spot")
	await _snap("phone_mark")
	await _tap(KEY_TAB)
	await _snap("planner_mark")
	await _tap(KEY_TAB)
	await _ticks(3)
	await _mouse(mini.position + mini.spot(GS.poi("mark").stop).clamp(Vector2(4, 10), mini.size - Vector2(8, 2)), true, true)
	await _ticks(2)
	_expect(GS.route.is_empty(), "a click on the flag takes it away")
	GS.set_mark(pl.pos + pl.forward() * 60.0)
	pl.place(GS.poi("mark").stop, pl.forward())
	await _ticks(3)
	_expect(GS.route.is_empty() and GS.pickups.is_empty(), "and it goes when you get there")
	var shop: Dictionary = GS.city.pois.filter(func(q): return q.kind == "warehouse")[0]
	pl.place(shop.stop + shop.out * 2.0 + shop.out.orthogonal() * 45.0, pl.forward())
	await _ticks(3)
	# the wheel over it zooms it, and nothing else; the pointer still finds the right spot
	var cams: Array = game.zoom.duplicate()
	var over: Vector2 = game.get_viewport().get_screen_transform() * (mini.position + mini.size * 0.5)
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 14, over)
	_expect(is_equal_approx(mini.zoom, mini.NEAR) and absf(mini.k - mini.NEAR) < 0.02 and game.zoom == cams, "the wheel zooms the phone's map in, up to a limit")
	await _snap("phone_near")
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN, 24, over)
	_expect(is_equal_approx(mini.zoom, mini.FAR) and game.zoom == cams, "and out, up to another")
	await _snap("phone_far")
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 3, over)
	print("nearest face to the shop: ", game.fares.on_offer().map(func(w): return snappedf(mini.spot(w.spot.stop).distance_to(mini.spot(shop.stop)), 0.1)).min())
	await _mouse(mini.position + mini.spot(shop.stop), true, true)
	mini.zoom = mini.ZOOM
	await _ticks(2)
	_expect(GS.route.size() == 1 and GS.route[0].has("poi") and GS.route[0] != GS.MARK, "a click on a shop makes it the next stop")
	GS.route.clear()
	GS.route_changed.emit()
	pl.place(stood, pl.forward())
	# a depot's parcels too
	var depot: Dictionary = GS.city.pois.filter(func(q): return q.kind == "warehouse")[0]
	game.open_planner(depot.id)
	await _frames(4)
	var parcel: Dictionary = GS.offers[depot.id].filter(func(q): return GS.can_load(q))[0]
	game.planner.map.fit([parcel.stop, parcel.stop + Vector2(60, 60)])
	await _frames(3)
	await _mouse(game.planner.map.to_map(parcel.stop))
	await _frames(3)
	_expect(is_same(game.planner.spot, parcel), "pointing at a parcel's dot")
	await _snap("planner_dot")
	await _mouse(game.planner.map.to_map(parcel.stop), true, true)
	await _frames(3)
	_expect(GS.cargo.any(func(q): return is_same(q, parcel)), "a click loads it")
	_expect(fares.on_offer().is_empty() and fares.near() == null and not fares.board(fares.people[0]), "nobody asks for a ride while there is a parcel on the bike")
	await _mouse(game.planner.map.to_map(parcel.stop), true, true)
	await _frames(3)
	_expect(GS.cargo.is_empty() and GS.route.is_empty(), "and another takes it off")
	game.planner.close()
	await _ticks(4)
	# take someone, and scare them
	var w: Fares.Waiting = fares.people.filter(func(o): return o.trip == "")[0]
	w.temper = "careful"
	w.twist = ""
	pl.place(w.spot.stop, g.edges[w.spot.edge].dir)
	game._cam_pos = Vector3.INF
	await _ticks(20)
	_expect("Take %s" % w.name in game.hud.prompt, "a prompt offers the ride: " + game.hud.prompt)
	await _snap("hail")
	await _tap(KEY_F)
	await _ticks(4)
	var fare := GS.passenger()
	_expect(fares.request == null and GS.route.size() == 1, "no more calls with someone on board")
	_expect(not fare.is_empty() and pl._pillion.mesh != null and not w in fares.people, "they get on behind you")
	await _ticks(3)
	_expect(fares.on_offer().is_empty() and fares.near() == null and fares.people.all(func(o): return not o.node.visible), "and nobody else asks for a ride meanwhile")
	var here := pl.pos
	pl.place(depot.stop, pl.forward())
	await _ticks(4)
	_expect("no parcels" in game.hud.prompt and not GS.can_load(parcel), "nor does a warehouse have work: " + game.hud.prompt)
	await _snap("no_parcels")
	await _tap(KEY_F)
	_expect(game.state == game.RIDE, "its door stays shut")
	pl.place(here, pl.forward())
	await _ticks(2)
	await _snap("pillion")
	pl.place(av.at(av.length * 0.1, 4.0), av.dir)
	for i in 200:
		game.traffic.agents.clear()
		pl.vel = av.dir * (8.0 if i < 100 else 12.0)
		if i == 99:
			_expect(fare.cond > 0.99 and fare.fun > 0.0, "a calm ride pleases (%.2f, tip %.2f)" % [fare.cond, fare.fun])
			game.trouble.shouts.clear()
			fares._hush = 0.0
		await _ticks(1)
		if i == 130:
			_expect(game.trouble.shouts.size() > 0, "too fast and they complain")
			await _snap("complaint")
	_expect(fare.cond < 0.99, "and like you less (%.2f)" % fare.cond)
	game.trouble.shouts.clear()
	fares._next_talk = 0.0
	pl.place(av.at(av.length * 0.3, 4.0), av.dir)
	var heard := {}
	for i in 60 * 100: # they do not talk often
		if heard.size() >= 3:
			break
		game.traffic.agents.clear()
		pl.vel = Vector2.ZERO
		await _ticks(1)
		for q in game.trouble.shouts:
			if not heard.has(q[1]):
				heard[q[1]] = true
				if heard.size() == 2:
					game._cam_pos = Vector3.INF
					await _frames(2)
					_expect(game.hud.said.has_area() and game.hud.said.end.x < game.hud.size.x * 0.4, "they talk in a bubble over their panel (%s)" % game.hud.said)
					await _snap("chat")
					game.iso = true
					game._apply_view()
					await _frames(4)
					_expect(game.hud.said.has_area() and game.hud.said.end.x < game.hud.size.x * 0.4, "in the isometric view as well")
					await _snap("chat_iso")
					game.iso = false
					game._apply_view()
	_expect(heard.size() >= 3 and heard.keys().all(func(q): return q.begins_with(fare.name + ": ")), "only the passenger talks: " + " | ".join(heard.keys()))
	await _tap(KEY_TAB)
	await _snap("planner_people")
	await _tap(KEY_TAB)
	pl.place(fare.stop, g.edges[fare.edge].dir)
	await _ticks(20)
	await _snap("dropping")
	await _ticks(160)
	_expect(GS.passenger().is_empty() and pl._pillion.mesh == null and GS.day_log.drops == 1, "they get off and pay")
	# loads that mind how you ride
	for kind in GS.JOBS:
		var p := GS.make_parcel(kind, CityData.WAREHOUSES[0])
		GS.cargo = [p]
		pl.refresh_look()
		pl.place(av.at(av.length * 0.3, 4.0), av.dir)
		clear_road.call()
		await _ticks(12)
		game._cam_pos = Vector3.INF
		await _frames(3)
		await _snap("job_" + kind)
		if kind == "fish":
			p.name = "Fish bowl" if p.name == "Live carp" else "Live carp"
			pl.refresh_look()
			await _frames(3)
			await _snap("job_fish_other")
		if kind == "vase": # and a fall that breaks it
			var on_card := [GS.make_parcel("fish", CityData.WAREHOUSES[0]), GS.make_parcel("ceramic", CityData.WAREHOUSES[0])]
			GS.cargo.append_array(on_card)
			await _tap(KEY_TAB)
			await _snap("planner_fragile")
			await _tap(KEY_TAB)
			for q in on_card:
				GS.cargo.erase(q)
			GS.route = [{"pkg": p.id}]
			pl.grace = 0.0
			pl._crash(4.0)
			await _frames(4)
			_expect(GS.cargo.is_empty() and GS.route.is_empty() and game.hud.lost.size() == 3, "a fall breaks the vase, with an alert: %s" % [game.hud.lost])
			await _snap("vase_smashed")
			game.hud.lost = []
			pl.down = 0.0
			GS.condition = 1.0
		if kind == "cake":
			for bend in [0.35, 0.9]:
				p.cond = 1.0
				for i in 60:
					clear_road.call()
					pl.down = 0.0
					pl.pos = av.at(av.length * 0.3, 0.0)
					pl.vel = pl.forward() * 9.0
					Input.action_press("right", bend)
					await _ticks(1)
				Input.action_release("right")
				_expect((p.cond > 0.985) == (bend < 0.5), "the cake after a %s bend: %.3f" % ["gentle" if bend < 0.5 else "hard", p.cond])
	GS.cargo = []
	pl.refresh_look()
	await _long_rides()
	await _racers()
	await _secrets()
	# now and then one of the riders' club catches up and hands you something, without stopping you
	if Mates.HELP:
		GS.gear.merge({"vest": true, "club": true, "sos": true, "rider": true})
		var before_gifts: Dictionary = GS.worn.duplicate()
		GS.worn = {"hat": "club", "watch": "sos", "phone": "rider", "clothes": "vest", "mask": ""}
		for want in ["fuel", "bike", "full"]:
			GS.fuel = 0.5 if want == "fuel" else 1.0
			GS.condition = 0.5 if want == "bike" else 1.0
			GS.perks = {"full": 0.0 if want == "full" else GS.minute + 900.0, "awake": GS.minute + 900.0}
			_expect(mates.wants() == [want], "only what you lack: %s" % [mates.wants()])
			pl.place(av.at(av.length * 0.1, 4.0), av.dir)
			mates._gift = 0.0
			var t := 0
			while t < 60 * 45 and (mates.wants() == [want] and (GS.fuel <= 0.5 and GS.condition <= 0.5 or want == "full" or want == "bike" and GS.condition <= 0.5 or want == "fuel" and GS.fuel <= 0.5)):
				clear_road.call()
				var s := (pl.pos - av.pa).dot(av.dir)
				pl.vel = av.dir * (6.0 if s < av.length * 0.8 else 0.0)
				await _ticks(1)
				t += 1
			_expect(mates.giver != null and (mates.giver.pos - pl.pos).dot(pl.forward()) > 0.0, "they are in view as they hand it over")
			await _ticks(12)
			await _snap("gift_" + want)
			_expect(GS.fuel > 0.55 if want == "fuel" else (GS.condition > 0.55 if want == "bike" else GS.has_perk("full")), "a gift of %s after %d s" % [want, t / 60])
			mates.clear()
		GS.worn = before_gifts
	GS.perks = {"full": 0.0, "awake": 0.0}
	GS.fuel = 1.0
	GS.condition = 1.0
	# deep water gets into the engine, and then the bike suffers; waders keep half of it out
	var sky: Array = GS.weather.plan.duplicate(true)
	var hurt := []
	for top in ["", "waders"]:
		GS.worn.clothes = top
		GS.condition = 1.0
		GS.weather.force("storm", 1.0)
		var low: Array = CityData.BASINS.filter(func(b): return b[0] == 150.0)[0]
		pl.soaked = 0.0
		pl.place(Vector2(low[0], low[1]), Vector2.RIGHT)
		for i in 60 * 14:
			clear_road.call()
			pl.pos = Vector2(low[0], low[1])
			pl.vel = Vector2.RIGHT * 6.0
			pl.grace = 1.0
			await _ticks(1)
			if i == 60 * 3:
				_expect(pl.soaked > 0.1 and pl.soaked < 1.0 and GS.condition == 1.0, "a little water does no harm (%.2f)" % pl.soaked)
			if i == 60 * 12 and top == "":
				await _snap("flooded")
		hurt.append(1.0 - GS.condition)
	_expect(hurt[0] > 0.05 and hurt[1] < hurt[0] * 0.55, "too much of it wrecks the bike: %s" % [hurt])
	GS.weather.force("sunny", 0.0)
	pl.soaked = 0.5
	await _ticks(60 * 8)
	_expect(pl.soaked == 0.0, "and it dries out")
	# a typhoon shoves far harder than a storm
	var shoved := []
	for sort in ["storm", "typhoon"]:
		GS.weather.force(sort, 0.0)
		GS.weather.from = Vector2(-av.dir.y, av.dir.x)
		pl.place(av.at(av.length * 0.2, 0.0), av.dir)
		pl._age = 0.0
		var most := 0.0
		for i in 150:
			clear_road.call()
			pl.vel = av.dir * 8.0 + av.right * pl.vel.dot(av.right)
			pl.grace = 1.0
			await _ticks(1)
			most = maxf(most, absf(pl.vel.dot(av.right)))
		if sort == "typhoon":
			await _snap("typhoon")
		shoved.append(most)
	_expect(shoved[1] > shoved[0] * 1.8 and shoved[1] > 1.5, "a typhoon shoves you hard: %s m/s" % [shoved])
	GS.weather.force("sunny", 0.0)
	GS.weather.plan = sky
	GS.condition = 1.0
	# riders come when you are stuck, if you wear something of their club
	GS.worn.clothes = ""
	GS.fuel = 0.0
	await _ticks(30)
	_expect(mates.need() == "fuel" and mates.status().is_empty() and mates._since == 0.0, "nobody comes without the club's gear")
	if Mates.HELP:
		GS.gear["vest"] = true
		GS.worn.clothes = "vest"
		for what in ["fuel", "bike"]:
			clear_road.call()
			pl.place(av.at(av.length * 0.5, 6.0), av.dir)
			mates.rng.seed = 3
			mates._ask = 0.0
			mates._since = 0.0
			GS.fuel = 0.0 if what == "fuel" else 1.0
			GS.condition = 1.0 if what == "fuel" else 0.05
			if what == "fuel":
				GS.fuel = 0.03
			_expect(mates.need() == "" and mates.status().is_empty(), "low on %s is not enough to call them" % what)
			GS.fuel = 0.0 if what == "fuel" else 1.0
			GS.condition = 1.0 if what == "fuel" else 0.0
			await _ticks(30)
			await _snap("calling_" + what)
			var snapped := false
			var t := 0
			var waited := 0
			while t < 60 * 60 and mates.need() != "":
				clear_road.call()
				pl.vel *= 0.9
				await _ticks(1)
				t += 1
				if t % 60 == 0 and mates.saviour == null and mates._since > 8.0:
					mates._ask = 0.0
				if t % 60 == 30 and mates.saviour != null and mates.saviour.pos.distance_to(pl.pos) > 25.0 and waited == 0:
					waited = -1
					await _snap("coming_" + what)
				if mates.ready_to_help() and not game.busy():
					if not snapped:
						snapped = true
						game._cam_pos = Vector3.INF
						await _ticks(50)
						_expect("[F] Let " in game.hud.prompt, "they pull up and offer: " + game.hud.prompt)
						await _snap("helper_" + what)
						pl.vel = Vector2.ZERO
						await _tap(KEY_F)
			_expect(GS.fuel > 0.2 and GS.condition > 0.19, "a rider turns up for the %s after %d s" % [what, t / 60])
			t = 0
			while mates.saviour != null and t < 1200:
				await _ticks(1)
				t += 1
			_expect(mates.saviour == null, "and rides off again")
		GS.condition = 1.0
		GS.wear("vest")
	else:
		await _ticks(60 * 12)
		_expect(mates.saviour == null and mates.giver == null and not "Let " in game.hud.prompt, "nobody comes while the riders' club is switched off")
		GS.fuel = 1.0
		GS.condition = 1.0
	# police by day and by night
	var clock := GS.minute
	GS.minute = 700.0
	game.trouble.new_day()
	var by_day: int = game.trouble.cops.size()
	GS.minute = 1300.0
	game.trouble.new_day()
	_expect(by_day > 20 and game.trouble.cops.size() <= 4 and GS.graph.manned.size() <= 3, "police: %d by day, %d at night" % [by_day, game.trouble.cops.size()])
	GS.minute = clock
	game.trouble.new_day()
	# the events
	for d in [[6, "Đinh Tiên Hoàng", 840.0], [15, "Hàng Mã", 1125.0], [4, "", 1130.0], [25, "Tràng Thi", 700.0]]:
		GS.day = d[0]
		game.begin_day()
		GS.weather.force("sunny", 0.0)
		GS.minute = d[2]
		var choice := g.edges.filter(func(q): return q.name == d[1] or d[1] == "" and q.party and q.type == CityData.AVENUE)
		choice.sort_custom(func(p, q): return p.length > q.length)
		var e: RoadGraph.Edge = choice[0]
		game.hud.toasts.clear()
		pl.place(e.at(e.length * (0.2 if d[0] != 6 else 0.02), e.half * 0.4), e.dir)
		game.traffic.player_pos = pl.pos
		game.traffic.refill()
		game._cam_dir = pl.forward()
		game._cam_pos = Vector3.INF
		await _ticks(40)
		await _snap("event_%d" % d[0])
		if d[0] == 6:
			_expect(game.traffic.agents.all(func(a): return not a.edge.shut) and game.traffic.walkers.size() > 60, "no traffic on the walking street, %d people" % game.traffic.walkers.size())
			law_watch(e)
			await _ticks(2)
			await _tap(KEY_TAB)
			await _snap("event_plan")
			await _tap(KEY_TAB)
			pl.place(e.at(e.length * 0.45, 0.0), e.dir)
			await _ticks(40)
			await _snap("event_6_inside")
			var seen := ""
			for i in 60:
				pl.pos = e.at(e.length * 0.4, 0.0)
				pl.vel = e.dir * 5.0
				pl.grace = 1.0
				await _ticks(1)
				seen = game.trouble.warning if game.trouble.warning != "" else seen
			_expect(seen == "walk", "riding there draws a warning (%s)" % seen)
			await _ticks(200)
			_expect(game.festive.pieces.get("barrier", 0) >= 4, "barriers stand at its ends")
		elif d[0] == 4:
			_expect(game.traffic._flags.visible_instance_count > 5, "%d fans wave flags" % game.traffic._flags.visible_instance_count)
		else:
			_expect(game.festive.pieces.size() >= 1, "the streets are dressed: %s" % [game.festive.pieces])
	# worn out, then a late start
	GS.cargo.clear()
	var dropped := pl.pos
	GS.energy = -0.01
	await _frames(6)
	await _snap("summary_night")
	_expect(game.state == game.SUMMARY and game.menus.labels.has("Sleep in, start 12:00") and GS.day_log.passed_out, "out of stamina: you pass out, and the day is over")
	_expect(not game.menus.labels.has("Homes"), "places are only let at their door")
	await _mouse(game.menus.labels["Sleep in, start 12:00"].get_center(), true, true)
	await _ticks(30)
	_expect(game.state == game.RIDE and absf(GS.energy - GS.GROGGY) < 0.01 and absf(GS.minute - 720.0) < 5.0, "it starts at noon, still groggy (%.2f)" % GS.energy)
	_expect(pl.pos.distance_to(dropped) < 25.0, "right where you dropped off (%.1f m)" % pl.pos.distance_to(dropped))
	await _snap("woke_outside")
	var own: Dictionary = GS.poi(CityData.FIRST_HOME)
	pl.place(own.stop, g.edges[own.edge].dir * own.side)
	game._cam_pos = Vector3.INF
	await _ticks(20)
	await _snap("at_home")
	await _tap(KEY_F)
	await _frames(3)
	_expect(game.homes.labels.has("phoco") and game.homes.labels.has("Sleep here, end the day") and game.homes.labels.has("Sleep"), "your own room is for sleeping")
	await _snap("home_places")
	await _tap(KEY_F)
	# a gym trains you, and it takes time
	var club: Dictionary = GS.poi("gym_langha")
	GS.money = 500
	GS.up.stamina = 0
	for q in [club, GS.poi("sh_caugiay"), GS.poi("sh_non"), GS.poi("club_tayho")]:
		pl.place(q.stop + q.out * 3.0, -q.out)
		game._cam_pos = Vector3.INF
		await _ticks(4)
		await _snap("front_" + q.id)
	pl.place(club.stop, g.edges[club.edge].dir * club.side)
	game._cam_pos = Vector3.INF
	await _ticks(30)
	_expect("train" in game.hud.prompt, "a gym: " + game.hud.prompt)
	await _snap("gym_door")
	await _tap(KEY_F)
	await _frames(3)
	var began := GS.minute
	var saved_up := GS.money
	GS.energy = 0.9
	game.market.queue_redraw()
	await _frames(3)
	await _mouse(game.market.labels["node strength"].get_center(), true, true)
	await _frames(3)
	_expect(game.market.chosen == "strength" and not GS.can_train("strength"), "the next ones are shut")
	await _snap("gym_shut")
	await _mouse(game.market.labels["node stamina"].get_center(), true, true)
	await _frames(3)
	await _mouse(game.market.labels["train stamina"].get_center(), true, true)
	await _frames(3)
	_expect(GS.up.stamina == 1 and GS.money == saved_up - 100 and GS.energy == 0.9 and GS.minute == began, "training costs money and nothing else")
	await _snap("gym")
	await _tap(KEY_F)
	_expect(game.state == game.RIDE and not game.market.visible, "F leaves the gym")
	# a bank takes your savings and lends you money
	var till: Dictionary = GS.poi("bk_dongda")
	var bank_time := GS.minute
	game.hud.folded = true
	for b in Bank.BRANCHES: # by day, with nothing in the way
		var q: Dictionary = GS.poi(b.id)
		GS.minute = 600.0
		pl.place(q.stop + q.out * 6.0, -q.out)
		game._cam_pos = Vector3.INF
		await _ticks(30)
		game.hud.toasts.clear()
		await _snap("front_" + q.id)
	game.hud.folded = false
	GS.minute = bank_time
	var had := GS.money
	pl.place(till.stop, g.edges[till.edge].dir * till.side)
	game._cam_pos = Vector3.INF
	await _ticks(30)
	_expect("savings and loans" in game.hud.prompt, "a bank: " + game.hud.prompt)
	await _tap(KEY_F)
	await _frames(3)
	await _snap("bank_new")
	await _mouse(game.market.labels["Borrow 0"].get_center(), true, true)
	await _mouse(game.market.labels["Put in 0"].get_center(), true, true)
	await _mouse(game.market.labels["Put in 0"].get_center(), true, true)
	await _frames(3)
	_expect(GS.bank.loan == 100 and GS.bank.savings == 200 and GS.money == had - 100, "borrowed and saved")
	await _snap("bank")
	await _mouse(game.market.labels["Take out 2"].get_center(), true, true)
	await _mouse(game.market.labels["Pay back 2"].get_center(), true, true)
	await _frames(3)
	_expect(GS.bank.loan == 0 and GS.bank.savings == 0 and GS.money == had, "and all paid back")
	await _tap(KEY_F)
	_expect(game.state == game.RIDE and not game.market.visible, "F leaves the bank")
	# a gear shop sells things to wear, and the You tab changes them
	var stall: Dictionary = GS.poi("sh_caugiay")
	pl.place(stall.stop, g.edges[stall.edge].dir * stall.side)
	game._cam_pos = Vector3.INF
	await _ticks(30)
	await _snap("gear_door")
	GS.money = 300
	await _tap(KEY_F)
	await _frames(3)
	await _mouse(game.market.labels["non_la"].get_center(), true, true)
	await _frames(3)
	await _snap("gear_shop")
	await _mouse(game.market.labels["Clothes"].get_center(), true, true)
	await _frames(3)
	_expect(game.market.labels.has("flag") and not game.market.labels.has("cap"), "a click turns to the clothes")
	await _tap(KEY_F)
	game._show_only(game.market)
	game.market.open(GS.poi("sh_phone"))
	await _frames(3)
	await _mouse(game.market.labels["Phones"].get_center(), true, true)
	await _frames(3)
	await _mouse(game.market.labels["smart"].get_center(), true, true)
	await _frames(3)
	_expect(GS.money == 10 and GS.worn.hat == "non_la" and GS.live_traffic() and GS.spot_range() == 32.0, "a hat and a phone")
	await _snap("tech_shop")
	game.market.close()
	await _frames(3)
	for id in ["club_lb"] + Gear.SHOPS.map(func(s): return s.id):
		game._show_only(game.market)
		game.market.open(GS.poi(id))
		await _within(game.market, "stock_" + id)
		if id != "club_lb":
			var seen := {}
			for i in game.market.shelves(game.market.size.y - 100).size():
				game.market.leaf = i
				game.market.queue_redraw()
				await _within(game.market, "stock_%s_%d" % [id, i])
				for q in Gear.ITEMS:
					if game.market.labels.has(q):
						seen[q] = true
			var fashion: bool = game.market.place.kind == "gear"
			_expect(Gear.ITEMS.keys().all(func(i): return seen.has(i) == ((Gear.ITEMS[i].slot in Gear.FASHION) == fashion)), "%s has every %s" % [id, "hat and piece of clothing" if fashion else "watch and phone"])
		game.market.close()
		await _frames(3)
	for id in Gear.ITEMS: # try everything on
		if Gear.ITEMS[id].slot != "phone":
			GS.gear[id] = true
	pl.place(av.at(av.length * 0.4, 3.0), av.dir)
	game._cam_pos = Vector3.INF
	var hour := GS.minute
	var hats := ["cap", "mu_coi", "beanie", "non_la", "helmet", "fullface", "visor", "cat", "", "non_la", "cap", "beanie", "chef", "bowl", "snorkel", "retro", "racing", "porter"]
	var tops := ["denim", "flag", "denim", "denim", "poncho", "sun", "belt", "", "armour", "suit", "aodai", "flag", "apron", "trada", "waders", "overalls", "denim", "belt"]
	for i in tops.size():
		GS.worn.hat = hats[i]
		GS.worn.clothes = ""
		GS.wear(tops[i])
		await _ticks(12)
		GS.minute = 660.0
		await _ticks(3)
		await _snap("look_" + tops[i] + ("" if i < 15 else "_" + hats[i]))
	pl.pushing = true
	await _snap("look_walk")
	pl.pushing = false
	GS.minute = hour
	GS.worn.hat = "non_la"
	GS.wear("suit")
	GS.wear("suit")
	await _tap(KEY_TAB)
	await _frames(3)
	await _mouse(game.planner.labels["You"].get_center(), true, true)
	await _frames(4)
	_expect(game.planner.you.visible, "the map has a You tab")
	for leaf in 4:
		if not game.planner.you.labels.has("wear helmet"):
			await _mouse(game.planner.you.labels["more hat"].get_center(), true, true)
			await _frames(4)
	await _mouse(game.planner.you.labels["wear helmet"].get_center(), true, true)
	await _frames(4)
	_expect(GS.worn.hat == "helmet", "and there you change what you wear")
	await _snap("you")
	for leaf in 4:
		if not game.planner.you.labels.has("wear aodai"):
			await _mouse(game.planner.you.labels["more clothes"].get_center(), true, true)
			await _frames(4)
	_expect(game.planner.you.labels.has("wear aodai"), "the arrow turns to the rest of your clothes")
	await _mouse(game.planner.you.labels["wear aodai"].get_center(), true, true)
	await _frames(4)
	_expect(GS.worn.clothes == "aodai", "and they go on too")
	await _snap("you_more")
	game.planner.you._wear("elastic")
	await _frames(4)
	await _snap("you_watch")
	GS.worn.clothes = ""
	await _mouse(game.planner.you.labels["Route"].get_center(), true, true)
	await _frames(3)
	_expect(not game.planner.you.visible and game.planner.visible, "back to the route")
	await _tap(KEY_TAB)
	GS.gear.clear()
	GS.up.stamina = 0
	GS.worn.hat = ""
	GS.worn.phone = ""
	# another place, and to bed in it
	GS.money = 2000
	var there: Dictionary = GS.poi("vuon")
	pl.place(there.stop, g.edges[there.edge].dir * there.side)
	game._cam_pos = Vector3.INF
	await _ticks(20)
	_expect(game.hud.prompt.begins_with("[F] ") and not "rent" in game.hud.prompt, "a house to let: " + game.hud.prompt)
	await _snap("house_vuon")
	await _tap(KEY_F)
	await _snap("homes_door")
	await _mouse(game.homes.labels["phoco"].get_center(), true, true)
	await _frames(4)
	_expect(game.homes.labels.has("Show me the way") and not game.homes.labels.keys().any(func(l): return l.begins_with("Buy  ")), "other places can be looked at, not taken")
	await _snap("homes_other")
	await _mouse(game.homes.labels["Show me the way"].get_center(), true, true)
	await _frames(4)
	_expect(game.state == game.RIDE and GS.route[0] == {"poi": "phoco"}, "and it shows the way there")
	GS.toggle_poi("phoco")
	await _tap(KEY_F)
	await _frames(4)
	await _mouse(game.homes.labels["Buy  " + GS.cash(1700)].get_center(), true, true)
	await _frames(4)
	_expect(GS.mine("vuon") and GS.money == 300 and game.homes.labels.has("Sleep here, end the day"), "bought, and there is your bed")
	await _snap("homes_bought")
	await _mouse(game.homes.labels["Sleep"].get_center(), true, true)
	await _frames(4)
	_expect(game.state == game.SUMMARY and not GS.day_log.passed_out and not GS.groggy and GS.day_log.rent == 0, "asleep in your own bed, no rent")
	game._menu("noon")
	await _ticks(20)
	_expect(GS.bed == "vuon" and pl.pos.distance_to(there.stop) < 5.0 and GS.energy > 0.99, "and that is where the next day starts, rested")
	# one night in a rented place
	var let: Dictionary = GS.poi("phoco")
	GS.money = 200
	pl.place(let.stop, g.edges[let.edge].dir * let.side)
	game._cam_pos = Vector3.INF
	await _ticks(20)
	await _tap(KEY_F)
	await _frames(4)
	await _snap("homes_rent")
	await _mouse(game.homes.labels["Sleep"].get_center(), true, true)
	await _frames(4)
	_expect(game.state == game.SUMMARY and GS.day_log.rent == CityData.home("phoco").rent and GS.money == 200 - GS.day_log.rent and not GS.mine("phoco"), "renting a place for the night ends the day")
	await _snap("summary_rent")
	game._menu("noon")
	await _ticks(20)
	_expect(pl.pos.distance_to(let.stop) < 5.0, "and you wake up there")
	pl.place(av.at(av.length * 0.5, 4.0), av.dir)
	GS.energy = 0.2
	GS.money = 0 # no rented bed for that: only your own count
	game._bed_wait = 0.0
	await _ticks(20)
	_expect(GS.should_sleep() and GS.bed_dist > 400.0, "far from bed: %.0f m, needs %.2f" % [GS.bed_dist, GS.bed_need()])
	await _snap("find_bed")
	GS.minute = 1500.0
	GS.energy = 0.05
	await _frames(3)
	game.traffic.agents.clear()
	game.traffic.refill()
	pl.place(av.at(av.length * 0.5, 4.0), av.dir)
	game._cam_pos = Vector3.INF
	await _ticks(60)
	_expect(game.traffic.agents.size() < 90, "few vehicles about: %d" % game.traffic.agents.size())
	game.hud.queue_redraw()
	await _snap("tired")
	mates.start_race()
	_expect(mates.racers.size() >= 3 and mates.racers.size() <= 8, "%d racers line up" % mates.racers.size())
	var near := INF
	for i in 1500:
		await _ticks(1)
		for h in mates.racers:
			var d: float = h.pos.distance_to(pl.pos)
			if d < 14.0 and near > 14.0:
				await _snap("racers")
			near = minf(near, d)
		if mates.racers.is_empty():
			break
	_expect(near < 14.0 and mates.racers.is_empty(), "they come past and are gone")
	GS.energy = 0.6
	GS.minute = 1799.5
	await _ticks(90)
	_expect(game.state == game.RIDE and GS.minute < 400.0, "riding on past dawn")
	await _snap("dawn")
	await _tap(KEY_ESCAPE)
	await _mouse(game.menus.labels["Sleep"].get_center(), true, true)
	await _snap("sleep_page")
	await _mouse(game.menus.labels["Show the way"].get_center(), true, true)
	await _ticks(40)
	_expect(game.state == game.RIDE and GS.route[0] == {"poi": GS.near_bed} and game.path_points.size() > 1, "the way to a bed is shown")
	await _snap("way_bed")
	await _tap(KEY_ESCAPE)
	await _mouse(game.menus.labels["Sleep"].get_center(), true, true)
	await _mouse(game.menus.labels["Sleep in the street"].get_center(), true, true)
	await _frames(4)
	_expect(game.state == game.SUMMARY, "or you give up on the spot")
	await _snap("summary_after_night")
	get_tree().quit()

func law_watch(_e: RoadGraph.Edge) -> void:
	game.trouble._calm = 0.0

## The morning paper: after the guide in a new career, at once on any other day; and its offers.
func _papers() -> void:
	var up: bool = game.upright
	game.papers = true
	if not up:
		game._menu("new_yes")
		game._greet = 1.0
		await _frames(80)
		_expect(game.menus.page == "guide", "how to play comes before the paper")
		game.menus._close_guide()
		await _frames(4)
		_expect(game.menus.page == "news" and game.state == game.PAUSE, "then the paper")
		await _tap(KEY_ESCAPE)
		_expect(game.state == game.RIDE and not game.menus.visible, "Esc puts it away")
	var blown := 1
	while not Weather.super_on(blown):
		blown += 1
	for d in [2, 4, 6, 9, 13, 15, 20, 26, 30, blown - 3, blown - 2, blown - 1, blown]:
		GS.day = d
		GS.condition = 0.5
		game.begin_day()
		await _frames(4)
		_expect(game.menus.visible and game.menus.page == "news" and game.state == game.PAUSE, "day %d begins with the paper" % d)
		if up:
			await _within(game.menus, "paper_%d" % d)
		else:
			await _snap("paper_%d" % d)
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		var corner: Vector2 = get_viewport().get_screen_transform() * (((game.menus.size - (Vector2(284, 522) if up else Vector2(600, 344))) * 0.5).floor() + Vector2(24, 24))
		var tone := shot.get_pixelv(Vector2i(corner))
		_expect(tone.r - tone.b > 0.12 and tone.r > 0.5, "on yellowed paper (%s)" % tone.to_html(false))
		var was: float = GS.minute
		await _frames(10)
		_expect(GS.minute == was, "the clock waits")
		for i in GS.news.offers.size():
			var o: Dictionary = GS.news.offers[i]
			await _mouse(game.menus.labels["Go %d" % i].get_center(), true, true)
			await _frames(2)
			_expect(GS.news.heading_for(o), "%s goes on the route" % o.title)
		if d == 9:
			await _snap("paper_going")
		await _mouse(game.menus.labels["Close paper"].get_center(), true, true)
		await _frames(4)
		_expect(game.state == game.RIDE and not game.menus.visible, "and off you go")
	for o in GS.news.offers: # visit what is on offer
		game.player.place(o.at if o.what != "food" else GS.poi("mark").stop, game.player.forward())
		await _frames(5)
		if o.has("id"):
			_expect(GS.here == o.id, "at %s" % o.where)
			await _snap("offer_" + o.what)
			if o.what != "fuel":
				await _tap(KEY_F)
				await _snap("offer_in_" + o.what)
				await _tap(KEY_F)
	game.open_planner()
	await _frames(5)
	await _snap("offers_map")
	game.planner.close()
	await _frames(3)
	await _tap(KEY_ESCAPE)
	await _frames(3)
	if up:
		await _within(game.menus, "pause_paper")
	else:
		await _snap("pause_paper")
	await _mouse(game.menus.labels["Read today's paper"].get_center(), true, true)
	await _frames(3)
	_expect(game.menus.page == "news", "it can be read again")
	await _tap(KEY_F)
	_expect(game.menus.visible and game.menus.page == "" and game.state == game.PAUSE, "and folds back to the pause menu")
	await _tap(KEY_ESCAPE)
	await _frames(3)
	game.papers = false
	GS.condition = 1.0

func _ui() -> void:
	game.bot = null # hand the controls back to the keyboard
	# three careers: begin two, carry on with the first, start the second over
	var own_slots: Array = GS.slots
	GS.slots = ["user://test_a.json", "user://test_b.json", "user://test_c.json"]
	var wipe := func(): for f in GS.slots: if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	wipe.call()
	GS.saving = true
	var pl0: PlayerBike = game.player
	for step in [["New game", "Career 1", 0], ["New game", "Career 2", 1], ["New game", "Career 1", 0]]:
		game._title()
		await _frames(3)
		await _mouse(game.menus.labels[step[0]].get_center(), true, true)
		await _frames(3)
		await _snap("careers")
		var fresh_one: bool = GS.peek(step[2]).is_empty()
		await _mouse(game.menus.labels[step[1]].get_center(), true, true)
		await _frames(4)
		_expect(game.state == game.RIDE and pl0.is_visible_in_tree() and not game.menus.visible, "%s: first you see yourself on the street" % step[1])
		await _frames(90)
		_expect((game.menus.visible and game.menus.page == "guide" and game.state == game.PAUSE) == fresh_one, "%s: the guide opens for a new one only" % step[1])
		if fresh_one:
			var was: float = GS.minute
			await _frames(30)
			_expect(GS.minute == was, "the clock waits for it")
			if step[1] == "Career 1":
				for i in Menus.GUIDE.size():
					await _snap("guide_%d" % (i + 1))
					var go: String = "Next" if i < Menus.GUIDE.size() - 1 else "Ride!"
					await _mouse(game.menus.labels[go].get_center(), true, true)
					await _frames(3)
			else: # by keys: on, back, and out
				await _tap(KEY_F)
				_expect(game.menus.leaf == 1, "F turns the page")
				await _tap(KEY_A)
				_expect(game.menus.leaf == 0, "A turns it back")
				await _tap(KEY_ESCAPE)
			await _frames(3)
		_expect(game.state == game.RIDE and GS.slot == step[2] and GS.has_save(), "%s is being played" % step[1])
		if step[1] == "Career 2":
			_expect(GS.money == GS.START_MONEY, "an empty one starts from nothing")
		else:
			GS.money += 420
			GS.save_game()
	_expect(GS.money == GS.START_MONEY + 840 and GS.peek(1).money == GS.START_MONEY, "each keeps its own money")
	_expect(GS.last_slot() == 0, "the last one played is the one to continue")
	for i in [1, 0]: # opened and left again, without finishing a day
		await _frames(2)
		game._menu("career_%d" % i)
		_expect(GS.last_slot() == i, "even when it was only opened for a moment")
	game._title()
	await _frames(3)
	_expect(game.menus.labels.has("Continue"), "and the title offers it")
	await _snap("title_continue")
	await _mouse(game.menus.labels["New game"].get_center(), true, true)
	await _frames(3)
	await _snap("careers_two")
	await _mouse(game.menus.labels["Start over 1"].get_center(), true, true)
	await _frames(3)
	await _snap("career_wipe")
	_expect(game.menus.page == "wipe" and int(GS.peek(0).money) == GS.START_MONEY + 840, "starting over asks first")
	await _mouse(game.menus.labels["Start over"].get_center(), true, true)
	await _frames(4)
	_expect(GS.slot == 0 and GS.money == GS.START_MONEY and int(GS.peek(0).money) == GS.START_MONEY and GS.peek(2).is_empty(), "then only that one begins again")
	await _frames(90)
	await _mouse(game.menus.labels["Skip"].get_center(), true, true)
	await _frames(3)
	_expect(game.state == game.RIDE and not game.menus.visible, "Skip leaves the guide")
	wipe.call()
	GS.saving = false
	GS.slots = own_slots
	GS.use_slot(0)
	await _papers()
	# a new game starts at once, in the free first room
	game._menu("new_yes")
	await _frames(5)
	var pl: PlayerBike = game.player
	_expect(game.state == game.RIDE and GS.bed == CityData.FIRST_HOME and GS.mine(GS.bed) and GS.money == 80 and pl.pos.distance_to(GS.poi(GS.bed).stop) < 5.0, "a new game starts at the door of the free room")
	for p in game.city.pois:
		if p.kind != "office":
			_expect(game._signs.any(func(m): return m.is_visible_in_tree() and m.global_position.y > 8.0 and Vector2(m.global_position.x, m.global_position.z).distance_to(p.stop) < 0.1), "a sign floats over %s" % p.name)
	var start := pl.pos
	await _ticks(90) # losing window focus at launch would let go of held keys
	_key(KEY_W, true)
	await _ticks(70)
	_key(KEY_D, true)
	await _ticks(12)
	print("riding: focus ", get_window().has_focus(), ", throttle ", pl.in_throttle, ", steer ", pl.in_steer, ", moved ", snappedf(pl.pos.distance_to(start), 0.1), " m")
	_expect(pl._lean > 0.02 and pl.in_steer > 0.9, "D steers right")
	_key(KEY_D, false)
	_key(KEY_W, false)
	_expect(pl.pos.distance_to(start) > 3.0, "W moves the bike")
	_key(KEY_S, true)
	await _frames(60)
	_key(KEY_S, false)
	var w := GS.poi("ga")
	pl.place(w.stop, pl.forward())
	await _frames(5)
	await _tap(KEY_F)
	_expect(game.planner.visible, "F opens the warehouse")
	var P: Planner = game.planner
	for i in 4:
		await _mouse(Vector2(80, 81 + i * 34), true, true)
	_expect(GS.cargo.size() >= 2, "clicking rows loads parcels (%d)" % GS.cargo.size())
	_expect(GS.route.size() == GS.cargo.size(), "loaded parcels join the route")
	var second = GS.route[1]
	await _mouse(P._route_rects[1].get_center(), true)
	await _mouse(P._route_rects[0].get_center(), false, true)
	_expect(GS.route[0] == second, "dragging reorders stops")
	_expect(P.aim == null, "and points nothing out")
	var picked := GS.route.map(func(s): return s.pkg)
	var firsts := P._jobs().slice(0, picked.size()).map(func(q): return q[0].id)
	_expect(firsts == picked and P._jobs().slice(picked.size()).all(func(q): return not q[1]), "picked parcels are at the top of the list, in order")
	await _snap("planner_list")
	var grip_at: Vector2 = P._route_rects[picked.size() - 1].get_center()
	await _mouse(grip_at, true)
	await _mouse(P._route_rects[0].get_center() + Vector2(0, 6))
	await _frames(14)
	await _snap("planner_drag")
	await _mouse(grip_at)
	await _mouse(grip_at, false, true)
	_expect(GS.route.map(func(s): return s.pkg) == picked, "back where it came from nothing changes")
	var put_back: Dictionary = GS.parcel(picked[0])
	await _mouse(P._route_rects[0].get_center(), true)
	await _mouse(P._route_rects[0].get_center(), false, true)
	_expect(GS.route.map(func(s): return s.pkg) == picked.slice(1) and GS.offers[P.wid].any(func(q): return is_same(q, put_back)), "a click puts one back and the rest move up")
	P.take(put_back)
	_expect(GS.route[-1].pkg == put_back.id, "picked again it comes last")
	GS.move_stop(GS.route.size() - 1, 0)
	var depot_id := P.wid
	P.wid = ""
	P.replan()
	await _frames(3)
	for i in [1, 0]:
		P.map.focus = Vector2(-600, -1100)
		await _mouse(P._route_rects[i].get_center(), true)
		await _mouse(P._route_rects[i].get_center(), false, true)
		await _frames(30)
		var there := GS.stop_pos(GS.route[i])
		_expect(P.aim == GS.route[i] and GS.route[0] == second and P.map.shows(there), "a click on stop %d shows it on the map" % (i + 1))
		var mid := P._map_rect().get_center()
		var half: Vector2 = P._map_rect().size * 0.5 / P.map.scale
		var want := there.clamp(CityData.WORLD.position + half, CityData.WORLD.end - half) # near the edge the map stops there
		_expect(P.map.to_map(want).distance_to(mid) < 4.0, "in the middle of it: %s is at %s, not %s" % [there, P.map.to_map(there), mid])
		await _snap("planner_stop")
	var f := GS.poi("f2")
	P.map.fit([f.stop + Vector2(40, 40), f.stop - Vector2(40, 40)])
	await _frames(2)
	await _mouse(P.map.to_map(f.stop), true, true)
	_expect(GS.route.has({"poi": "f2"}), "clicking F on the map adds a stop")
	P.wid = depot_id
	P.replan()
	await _frames(12)
	await _mouse(Vector2(80, 80))
	await _snap("planner_load")
	_expect(P._left_rect().position.y > 30.0, "the bar at the top is taller")
	await _tap(KEY_F)
	_expect(game.state == game.RIDE, "F rides off")
	var first := GS.stop_loc(GS.route[0])
	var p: Dictionary = first if first.has("fee") else GS.cargo[0]
	pl.place(p.stop, pl.forward())
	var had := GS.money
	await _frames(45)
	await _snap("handover")
	await _frames(120)
	_expect(GS.money > had and not GS.cargo.has(p), "stopping in the ring delivers and pays")
	await _snap("paid")
	GS.worn.phone = "pro"
	await _tap(KEY_TAB)
	_expect(P.visible, "Tab opens the planner")
	_expect(game.planner.map.zoom >= 3.7 and game.planner.map.shows(game.player.pos), "the map opens close in on you (%.1f)" % game.planner.map.zoom)
	await _snap("planner_road")
	await _tap(KEY_TAB)
	_expect(not P.visible, "Tab closes it")
	await _tap(KEY_ESCAPE)
	_expect(game.state == game.PAUSE, "Esc pauses")
	await _snap("pause")
	await _tap(KEY_ESCAPE)
	var m := GS.minute
	await _frames(30)
	_expect(GS.minute > m, "clock runs again")
	var part: Array = game.city._b.house.owned[0]
	await _tap(KEY_V)
	_expect(game.cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "V switches to the isometric camera")
	var t0 := Time.get_ticks_msec()
	print("turning the view took ", Time.get_ticks_msec() - t0, " ms")
	await _frames(60)
	var spot: Vector2 = game.cam.unproject_position(pl.position) / Vector2(game.world.size)
	_expect(Rect2(0.25, 0.25, 0.5, 0.5).has_point(spot) and _iso_off() < 0.1, "from behind the bike, which stays in the middle")
	_key(KEY_C, true)
	await _frames(10)
	_expect(absf(_iso_off() - PI) < 0.1, "holding C looks back")
	_key(KEY_C, false)
	await _frames(10)
	_expect(_iso_off() < 0.1, "and letting go looks ahead again")
	await _snap("iso")
	var yaw: float = game._swing
	_key(KEY_E, true)
	await _frames(12)
	var part_way: float = game._swing - yaw
	await _frames(40)
	_key(KEY_E, false)
	await _frames(90)
	_expect(part_way > 0.02 and game._swing - yaw > part_way + 0.2, "holding E turns the view little by little (%.2f, then %.2f)" % [part_way, game._swing - yaw])
	await _snap("iso_turned")
	yaw = game._swing
	_key(KEY_Q, true)
	await _frames(40)
	_key(KEY_Q, false)
	await _frames(20)
	_expect(game._swing < yaw - 0.2, "Q turns it back")
	game._swing = 0.0
	pl.place(pl.pos, pl.forward().orthogonal())
	await _frames(90)
	_expect(_iso_off() < 0.1, "and it follows the bike round a corner (%.2f)" % _iso_off())
	# the radio: R goes round the stations and then off, and music really plays
	Sfx.radio.tune_to(-1)
	var heard := {}
	for i in Lofi.STATIONS.size():
		await _tap(KEY_R)
		heard[Sfx.radio.station_name()] = true
	_expect(heard.size() == Lofi.STATIONS.size() and not heard.has("off"), "R tunes through %d stations" % heard.size())
	await _snap("radio_tuning")
	await _tap(KEY_R)
	_expect(Sfx.radio.station == -1, "and then switches the radio off")
	await _tap(KEY_R)
	var loudest := -200.0
	for i in 1500:
		await _frames(1)
		loudest = maxf(loudest, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Radio"), 0))
		if Sfx.radio.tune != "" and loudest > -30.0:
			break
	_expect(Sfx.radio.tune != "" and loudest > -30.0, "music plays: %s, %s (%.0f dB)" % [Sfx.radio.station_name(), Sfx.radio.tune, loudest])
	await _snap("radio")
	# the phone folds down to its clock and comes back, by mouse and by key
	await _mouse(game.hud.fold_tab().get_center(), true, true)
	await _frames(30)
	_expect(game.hud.folded and not game.hud._mini.visible and game.hud.phone_rect().position.y > game.hud.size.y - 40.0, "the arrow folds the phone down to its clock")
	await _snap("phone_folded")
	await _mouse(game.hud.fold_tab().get_center(), true, true)
	await _frames(30)
	_expect(not game.hud.folded and game.hud._mini.visible and game.hud.phone_rect().position.y < game.hud.size.y - 200.0, "and brings it back")
	await _tap(KEY_PAGEDOWN)
	_expect(game.hud.folded, "Page Down folds it")
	await _tap(KEY_PAGEUP)
	_expect(not game.hud.folded, "Page Up opens it")
	await _tap(KEY_P)
	await _tap(KEY_P)
	_expect(not game.hud.folded, "P does both")
	await _tap(KEY_ESCAPE)
	await _snap("pause")
	await _press_on("Controls")
	await _snap("controls")
	await _tap(KEY_ESCAPE)
	_expect(game.state == game.PAUSE and game.menus.page == "", "Esc leaves an app for the home screen")
	await _press_on("Settings")
	_expect(game.menus.labels.has("Camera") and not game.menus.labels.has("See-through circle"), "Settings has no choice for the circle")
	await _snap("settings")
	await _press_on("Back")
	await _tap(KEY_ESCAPE)
	_expect(game.state == game.RIDE, "and Esc again rides on")
	var line: Array = GS.route.duplicate()
	GS.route.clear()
	game.turn_hint = {}
	game.hud._process(0.0)
	_expect(game.hud._mini.size.y > 130.0 and game.hud._mini.position.y < game.hud.phone_rect().position.y + 40.0, "with nowhere to go the phone shows more map instead of a banner")
	GS.route.append_array(line)
	pl.place(Vector2(-225, 320), Vector2(0.1, 1)) # a street with a wall some way behind
	await _frames(60)
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN, 12)
	_expect(is_equal_approx(game.zoom[1], game.ZOOM_MAX[1]) and game.cam.size > 50.0, "wheel zooms the isometric view out, up to a limit")
	var wide: Vector3 = game.rain.emission_box_extents * 2.0
	_expect(wide.y >= game.cam.size and wide.x >= game.cam.size * game.world.size.x / game.world.size.y, "rain falls over all of the widest view")
	var sky_was: Array = GS.weather.plan
	GS.weather.force("storm")
	await _frames(120)
	_expect(game._mist.visible and game._blind > 0.9 * GS.blinded() and GS.blinded() > 0.0, "a storm closes the view in (%.2f)" % game._blind)
	await _snap("iso_storm")
	GS.weather.plan = sky_was
	GS.weather._fill(0.0)
	await _frames(120)
	_expect(game._mist.visible == (GS.blinded() > 0.01), "and it clears again")
	await _snap("iso_out")
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 20)
	_expect(is_equal_approx(game.zoom[1], game.ZOOM_MIN[1]) and game.cam.size < 18.0, "and in again")
	await _snap("iso_in")
	_expect(game.zoom[0] == 1.0, "the chase view keeps its own zoom")
	await _tap(KEY_V)
	_expect(game.still and game.cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "V goes on to the isometric view")
	await _frames(60)
	var held: float = game._iso_yaw
	pl.place(pl.pos, pl.forward().orthogonal())
	await _frames(60)
	_expect(absf(angle_difference(game._iso_yaw, held)) < 0.02, "it stays put when the bike turns (%.2f)" % angle_difference(game._iso_yaw, held))
	_key(KEY_E, true)
	await _frames(40)
	_key(KEY_E, false)
	await _frames(40)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.relative = Vector2(-80, 0)
	game._unhandled_input(drag)
	game.swing(60.0)
	await _tap(KEY_C)
	await _frames(40)
	_expect(absf(angle_difference(game._iso_yaw, PI / 4)) < 0.02 and game._swing == 0.0, "and nothing turns it: not E, C, the mouse or a finger")
	await _snap("iso_still")
	await _tap(KEY_V)
	_expect(game.cam.projection == Camera3D.PROJECTION_PERSPECTIVE and part[0].get_instance_transform(part[1]).is_equal_approx(part[2]), "V goes back and houses regrow")
	_key(KEY_Q, true)
	await _frames(50)
	_key(KEY_Q, false)
	_expect(absf(game._swing) > 0.5, "Q swings the chase camera round the bike (%.2f)" % game._swing)
	await _snap("chase_swing")
	game._swing = 0.0
	var spot3 := pl.position
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 20)
	var near_by: float = game.cam.position.distance_to(spot3)
	await _snap("chase_in")
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN, 20)
	_expect(game.cam.position.distance_to(spot3) > near_by + 2.0, "wheel zooms the chase view with a wall behind")
	await _snap("chase_wall")
	var alley := [pl.pos, pl.forward()]
	pl.place(Vector2(-40, 325), Vector2.RIGHT)
	game._cam_dir = Vector2.RIGHT
	await _frames(200) # it backs off gently
	var gap: float = game.cam.position.distance_to(pl.position)
	_expect(gap > 10.0 and gap < 18.0, "and pulls right back on an open avenue (%.1f m)" % gap)
	await _snap("chase_out")
	pl.place(alley[0], alley[1])
	await _tap(KEY_TAB)
	await _wheel(MOUSE_BUTTON_WHEEL_UP, 3)
	_expect(is_equal_approx(game.zoom[0], game.ZOOM_MAX[0]), "the wheel in the planner leaves the camera alone")
	await _tap(KEY_TAB)
	var g := GS.poi("g1")
	pl.place(g.stop, pl.forward())
	GS.money = 900
	GS.condition = 0.6
	await _frames(5)
	await _tap(KEY_F)
	_expect(game.shop.visible, "F opens the garage")
	_expect(not game.shop.labels.has(GS.cash(150)) and game.shop.labels.has(GS.cash(100)), "it sells parts, not your own upgrades")
	await _snap("garage")
	_expect(game.shop.labels.has("Repair " + GS.tag(44)), "the repair stands with the upgrades, with its price")
	GS.money = 22
	await _frames(3)
	await _mouse(game.shop.labels["Repair " + GS.tag(22)].get_center(), true, true)
	_expect(is_equal_approx(GS.condition, 0.8) and GS.money == 0, "short of cash it mends what you can pay for (%.2f)" % GS.condition)
	await _frames(3)
	await _snap("garage_broke")
	GS.money = 900
	var was := GS.minute
	await _frames(3)
	await _mouse(game.shop.labels["Repair " + GS.tag(22)].get_center(), true, true)
	_expect(is_equal_approx(GS.condition, 1.0) and GS.money == 878 and GS.minute - was < 0.5, "one tap and it is as good as new, at once")
	game.shop.labels.clear()
	await _frames(3)
	_expect(not game.shop.labels.keys().any(func(l): return l.begins_with("Repair")), "nothing to repair, nothing to press")
	await _snap("garage_mended")
	GS.condition = 0.6
	GS.money = 5000
	for id in ["trau150", "lua125"]:
		for h in game.shop.hot.duplicate():
			if h[2] == id:
				await _mouse(h[0].get_center(), true, true)
		await _snap("garage_" + id)
	await _frames(3)
	await _mouse(game.shop.labels["Buy " + GS.cash(1500)].get_center(), true, true)
	_expect(GS.bike == "lua125" and GS.money == 3500 and is_equal_approx(GS.condition, 1.0), "buying a bike puts you on it")
	await _frames(3)
	await _mouse(game.shop.labels[GS.cash(300)].get_center(), true, true)
	_expect(GS.owned.lua125.lv[0] == 1, "and its own parts can be fitted")
	await _snap("garage_owned")
	for h in game.shop.hot.duplicate():
		if h[2] == "co50":
			await _mouse(h[0].get_center(), true, true)
	await _frames(3)
	await _mouse(game.shop.labels["Ride"].get_center(), true, true)
	_expect(GS.bike == "co50" and is_equal_approx(GS.condition, 0.6), "the old one is as you left it")
	await _tap(KEY_F)
	# over a flyover, then along the street below it
	var over: RoadGraph.Edge = GS.graph.decks.filter(func(d): return not d.bridge)[0]
	pl.place(over.at(-6.0, 1.6), over.dir)
	var peak := 0.0
	for i in 900:
		game.traffic.agents.clear()
		Input.action_press("throttle")
		await _ticks(1)
		peak = maxf(peak, pl.height)
		if (pl.pos - over.pa).dot(over.dir) > over.length + 3.0:
			break
	Input.action_release("throttle")
	_expect(peak > 4.8 and pl.deck == -1 and pl.height < 0.1, "a flyover carries you over the junction (%.1f m)" % peak)
	pl.place(over.at(over.length * 0.5) - over.right * 9.0, over.right)
	for i in 240:
		game.traffic.agents.clear()
		pl.vel = over.right * 5.0
		await _ticks(1)
	_expect((pl.pos - over.pa).dot(over.right) > 8.0 and pl.height < 0.1 and pl.down <= 0.0, "and the street below runs underneath")
	# a bent one, both ways: it holds you on, and the camera stays above it
	var bent: RoadGraph.Edge = GS.graph.decks.filter(func(d): return d.bow != 0.0)[0]
	for back in [false, true]:
		var way := -1.0 if back else 1.0
		var foot := bent.length + 6.0 if back else -6.0
		pl.place(bent.at(foot, 1.6 * way), bent.way(foot) * way)
		var most := 0.0
		var dip := INF
		var fell := false
		for i in 900:
			game.traffic.agents.clear()
			var on := (pl.pos - bent.pa).dot(bent.dir)
			pl.heading = atan2(bent.way(on).x * way, -bent.way(on).y * way)
			pl.vel = pl.forward() * 9.0
			await _ticks(1)
			most = maxf(most, pl.height - bent.base)
			fell = fell or pl.down > 0.0 or pl.deck < 0 and on > 8.0 and on < bent.length - 8.0
			dip = minf(dip, game.cam.global_position.y - pl.height)
			if absf(on - bent.length * 0.5) < 0.08 or absf(on - 20.0) < 0.08:
				await _snap("bent_flyover")
			if on < -3.0 if back else on > bent.length + 3.0:
				break
		_expect(most > 4.8 and not fell and pl.deck == -1 and absf(pl.height - bent.base) < 0.1, "a bent flyover carries you round and down again (%.1f m)" % most)
		_expect(dip > 0.5, "with the camera above the rider (%.1f m)" % dip)
	pl.place(bent.at(bent.length * 0.5) + bent.right * 6.0, -bent.dir)
	for i in 240:
		game.traffic.agents.clear()
		pl.vel = -bent.dir * 5.0
		await _ticks(1)
	_expect(pl.deck == -1 and pl.down <= 0.0 and pl.height < bent.base + 0.1, "and you can ride below it")
	await _snap("below_bent_flyover")
	var riders := {}
	var stray := 0
	pl.place(bent.at(bent.length * 0.5) + bent.right * 13.0, bent.right) # on the pavement, watching
	for i in 1800:
		pl.vel = Vector2.ZERO
		pl.grace = 9.0
		await _ticks(1)
		for a in game.traffic.agents:
			if a.edge == bent and not a.turning:
				riders[a] = true
				stray += int(absf(bent.lat_of(a.pos)) > bent.half or a.dir.dot(bent.way(a.s) * (1.0 if a.fwd else -1.0)) < 0.99)
		if i == 1500:
			await _snap("traffic_on_bent_flyover")
	_expect(riders.size() > 3 and stray == 0, "traffic rides over it round the bend (%d of them)" % riders.size())
	# a heavy, wide load: over in a sharp bend, fine in a gentle one, and it catches on things
	var was_cargo := GS.cargo
	var was_route := GS.route
	GS.route = []
	GS.fuel = 1.0
	GS.condition = 1.0
	var tar: RoadGraph.Edge = null
	for e in GS.graph.streets:
		if e.type == CityData.AVENUE and e.inner == 0.0 and not e.high and (tar == null or e.length > tar.length):
			tar = e
	for load_case in [[0, 1.0, false, 11.0], [1, 1.0, false, 5.0], [1, 1.0, true, 11.0], [3, 0.25, false, 11.0], [3, 1.0, true, 11.0]]: # sacks, steering, falls, m/s
		GS.cargo = []
		for i in load_case[0]:
			GS.cargo.append({"id": 900 + i, "edge": 0, "s": 1.0, "stop": Vector2(9999, 9999), "kind": "bulky", "slots": 6, "kg": 34.0, "frag": 0.0, "cond": 1.0})
		pl.refresh_look()
		pl.place(tar.at(tar.length * 0.5, 0.0), tar.dir)
		pl.grace = 0.0
		pl.vel = pl.forward() * load_case[3]
		var fell := false
		var from: float = pl.heading
		for i in 70:
			game.traffic.agents.clear()
			var h0: Vector2 = tar.at(tar.length * 0.5, 0.0)
			pl.pos = h0 # turning on the spot, so that only the bend can bring it down
			pl.vel = pl.forward() * load_case[3] if pl.down <= 0.0 else Vector2.ZERO
			Input.action_press("right", load_case[1])
			await _ticks(1)
			fell = fell or pl.down > 0.0
			if absf(angle_difference(from, pl.heading)) > PI * 0.5: # round the corner
				break
		Input.action_release("right")
		_expect(fell == load_case[2], "%d kg round a corner at %d km/h, steering %d%%: %s" % [load_case[0] * 34, roundi(load_case[3] * 3.6), load_case[1] * 100, "over it goes" if load_case[2] else "stays up"])
		if load_case[0] == 3 and load_case[2]:
			_expect(pl.wide > 0.85, "a big load is wide: %.2f m" % (pl.wide * 2.0))
			await _snap("heavy")
	pl.down = 0.0
	var thin: int = game.city.solid.add(tar.at(tar.length * 0.5, 0.78), tar.dir, Vector2(0.1, 0.1), 2.0)
	for loaded in [false, true]:
		if not loaded:
			GS.cargo = []
		else:
			GS.cargo = [{"id": 900, "edge": 0, "s": 1.0, "stop": Vector2(9999, 9999), "kind": "bulky", "slots": 6, "kg": 20.0, "frag": 0.0, "cond": 1.0}]
		pl.refresh_look()
		pl.place(tar.at(tar.length * 0.5 - 4.0, 0.0), tar.dir)
		for i in 60:
			game.traffic.agents.clear()
			pl.vel = pl.forward() * 6.0
			await _ticks(1)
		var off: float = absf((pl.pos - tar.pa).dot(tar.right))
		_expect((off > 0.03) == loaded, "a post %s: pushed %.2f m" % ["catches the wide load" if loaded else "that the bare bike clears", off])
	game.city.solid.h[thin] = Vector2.ZERO
	GS.cargo = was_cargo
	GS.route = was_route
	pl.refresh_look()
	GS.condition = 1.0
	# red light in front of an officer
	var law: Trouble = game.trouble
	var cop: int = GS.graph.manned.keys()[0]
	GS.money = 900
	var cash := GS.money
	game._red_node = cop
	pl.place(GS.graph.nodes[cop], Vector2.UP)
	game._cam_pos = Vector3.INF
	pl.vel = Vector2(0, -6)
	await _ticks(6)
	_expect(law.hunted() != null and GS.money == cash, "running a red in front of an officer starts a chase")
	await _snap("police_chase")
	for i in 400:
		await _ticks(1)
		if law.stopped > 0.0:
			break
	_expect(law.stopped > 0.0 and pl.frozen, "let them get close and they stop you")
	await _ticks(30)
	await _snap("police_stop")
	await _ticks(160)
	_expect(GS.money == cash - Trouble.FINES.red and not pl.frozen and law.hunted() == null, "and fine you (%d)" % (cash - GS.money))
	# far from any officer nothing happens
	GS.worn.phone = ""
	law._calm = 0.0
	var post: Trouble.Hunter = law.cops[1]
	pl.place(post.pos + Vector2(100, 0), Vector2.UP)
	await _ticks(2)
	law.cops = law.cops.filter(func(h): return h == post or h.pos.distance_to(pl.pos) > 200.0)
	law.offence("red")
	_expect(law.hunted() == null and law.spotted().is_empty(), "an officer 100 m away sees nothing, and you do not see them: %s, %d in sight" % [law.hunted() != null, law.spotted().size()])
	GS.worn.phone = "pro"
	_expect(law.spotted().is_empty(), "nor with the hacker's phone")
	GS.worn.phone = ""
	# outrun them
	law._begin(post, "red")
	pl.place(post.pos + Vector2(130, 0), Vector2.UP)
	await _ticks(120)
	_expect(law.hunted() == null and GS.money == cash - Trouble.FINES.red, "get far enough and they give up")
	# wrong side of the road, then the pavement
	for h in law.cops:
		h.pos = Vector2(5000, 5000)
	law._calm = 0.0
	var av := GS.graph.edges[GS.graph.locate(Vector2(-20, 322)).edge]
	for bad in ["wrong", "pavement"]:
		pl.place(av.at(av.length * 0.3, -4.0 if bad == "wrong" else av.half + 1.6), av.dir)
		var seen := ""
		for i in 100:
			pl.vel = av.dir * 5.0
			pl.grace = 1.0
			await _ticks(1)
			seen = law.warning if law.warning != "" else seen
			game.traffic.agents.clear()
		_expect(seen == bad, "riding there counts as '%s' (%s)" % [bad, seen])
	pl.place(av.at(av.length * 0.3, 4.0), av.dir)
	pl.vel = av.dir * 5.0
	law._wrong = {"wrong": 0.0, "pavement": 0.0}
	await _ticks(60)
	_expect(law.warning == "", "riding on the right is fine")
	# standing in the middle of the road brings the police
	pl.place(av.at(av.length * 0.5, 3.0), av.dir)
	pl.vel = Vector2.ZERO
	game.traffic.player_pos = pl.pos
	game.traffic.refill()
	Engine.time_scale = 4.0
	var waited := 0
	while law.hunted() == null and waited < 5400:
		await _ticks(1)
		waited += 1
		if law._held == 0 and waited % 240 == 1: # bikes ride round and a quiet street holds nobody up: send a car
			var car: Traffic.Agent = game.traffic.make(Traffic.CAR)
			car.edge = av
			car.fwd = true
			car.s = av.length * 0.5 - 9.0
			car.lat = 3.0
			car.want_lat = 3.0
			car.dir = av.dir
			car.pos = av.at(car.s, car.lat)
			game.traffic.agents.append(car)
		if waited == 600:
			await _snap("blocking")
	Engine.time_scale = 1.0
	_expect(law.hunted() != null and law.hunted().why == "block", "blocking the traffic brings the police (after %d s)" % (waited / 60))
	law.clear()
	# an empty tank: off the bike and push
	var road: RoadGraph.Edge = av
	pl.place(road.at(road.length * 0.3, 4.0), road.dir)
	game.traffic.agents.clear()
	pl.vel = road.dir * 10.0
	GS.fuel = 0.0
	game._cam_pos = Vector3.INF
	await _ticks(3)
	_expect(not pl.pushing and pl._rider.visible, "the bike rolls on when the tank runs dry (%.1f m/s, down %.1f, pushing %s, energy %.2f)" % [pl.vel.length(), pl.down, pl.pushing, GS.energy])
	Input.action_press("throttle")
	for i in 200:
		game.traffic.agents.clear()
		await _ticks(1)
	_expect(pl.pushing and pl._walker.visible and not pl._rider.visible and absf(pl.vel.length() - 3.2) < 0.3, "then the rider walks it at the old speed (%.1f m/s)" % pl.vel.length())
	await _snap("pushing")
	cash = GS.money
	law._calm = 0.0
	var onlooker: Trouble.Hunter = law._officer(pl.pos + road.dir * 9.0, -road.dir)
	law.offence("red")
	_expect(law.hunted() == null, "an officer looks on and lets you push")
	law._begin(onlooker, "red")
	await _ticks(90)
	_expect(law.hunted() == null and law.stopped == 0.0 and GS.money == cash, "and one already after you gives up")
	GS.fuel = 0.08
	var fit_as: float = GS.energy
	GS.energy = 0.08
	law._calm = 0.0
	await _ticks(3)
	onlooker.pos = pl.pos + road.dir * 9.0
	onlooker.state = Trouble.POST
	law.offence("red")
	_expect(law.hunted() != null, "riding again, it counts again")
	law.clear()
	for i in 5: # the icons go on and off
		await _frames(9)
		await _snap("low_%d" % i)
	GS.fuel = 0.0
	GS.energy = fit_as
	Input.action_press("throttle")
	await _ticks(60)
	pl.place(road.at(road.length * 0.3, 4.0), -road.dir.rotated(0.9))
	for i in 25:
		game.traffic.agents.clear()
		await _ticks(1)
	await _snap("pushing_side")
	GS.fuel = 1.0
	Input.action_release("throttle")
	await _ticks(2)
	_expect(not pl.pushing and pl._rider.visible, "and gets back on after filling up")
	# bikes and cars come in to fill up, and go again
	var fc: Forecourt = game.forecourt
	_expect(fc.stations.size() == game.city.pois.filter(func(q): return q.kind == "fuel").size() and fc.stations.all(func(q): return q.bikes) and fc.stations.filter(func(q): return q.cars).size() >= 7, "the pumps can be reached, but for %s (cars: %d of %d)" % [fc.stations.filter(func(q): return not q.bikes).map(func(q): return [q.edge.name, q.c]), fc.stations.filter(func(q): return q.cars).size(), fc.stations.size()])
	var pumps: Forecourt.Station = fc.stations[2]
	pl.place(pumps.at(-3.0, pumps.kerb + 6.5), pumps.f)
	pl.frozen = true
	game.traffic.player_pos = pl.pos
	game.traffic.refill()
	fc.served = 0
	Engine.time_scale = 4.0
	for i in 90:
		await _ticks(60)
		if fc.served >= 2:
			break
	Engine.time_scale = 1.0
	pl.frozen = false
	_expect(fc.served >= 2, "vehicles from the traffic fill up and leave (%d)" % fc.served)
	law.clear()
	await _on_foot()
	# hit someone on foot, then have them, and a rider, come after you
	var ped: Traffic.Walker = game.traffic.walkers[0]
	ped.alert = false
	var bruised: float = GS.condition
	var fines: int = GS.day_log.fines
	var watcher = law._officer(av.at(av.length * 0.5 + 12.0, 7.0), -av.dir)
	law._calm = 0.0
	law._tutted = 0.0
	law._nudge = 0.0
	var calm_state = watcher.state
	for pace in [5.0, 10.0]: # out on the open road, gently first
		ped.edge = av
		ped.s = av.length * 0.5
		ped.lat = 4.0
		ped.cross = 0.0
		ped.hop = Vector2.ZERO
		ped.aside = Vector2.ZERO # still stepping out of someone's way
		ped.pos = av.at(ped.s, ped.lat)
		pl.place(ped.pos - av.dir * 5.0, av.dir)
		pl.grace = 0.0
		for i in 90:
			game.traffic.agents.clear()
			pl.vel = av.dir * pace
			await _ticks(1)
			if ped.fallen > 0.0:
				break
		if pace == 5.0:
			_expect(ped.fallen <= 0.0 and law.shouts.size() == 1 and GS.condition == bruised, "nudging a pedestrian gets a yell and does no harm (fallen %.1f, shouts %s, bike %.2f of %.2f)" % [ped.fallen, law.shouts.map(func(x): return x[1]), GS.condition, bruised])
			_expect(watcher in law.cops and watcher.state == calm_state and GS.day_log.fines == fines, "an officer looking on lets a light knock go (there %s, for %s, state %s of %s, warning %s, off by %.1f m, fines %d)" % [watcher in law.cops, watcher.why, watcher.state, calm_state, law.warning, pl.pos.distance_to(ped.pos), GS.day_log.fines - fines])
			for h in law.angry.duplicate():
				law._let_go(h)
			law.angry.clear()
	_expect(ped.fallen > 0.0 and law.shouts.size() > 0, "a pedestrian you hit goes down and yells")
	_expect(watcher.state != calm_state, "but the same officer comes after you for a hard hit")
	await _ticks(12)
	game._cam_pos = Vector3.INF
	await _frames(4)
	_expect(game.hud.heard.size() > 0 and game.hud.heard.all(func(r): return Rect2(Vector2.ZERO, game.hud.size).encloses(r)), "what people shout is in bubbles on the screen %s" % [game.hud.heard])
	await _snap("pedestrian")
	law.clear()
	# the same with a car: a nudge and a brush are nothing, riding straight into it is
	var hurts := []
	var felt := []
	var feel := func(_a, _f, _m): felt[-1] += 1
	pl.nudged.connect(feel)
	for way in [[5.0, 0.0], [11.0, 1.05], [11.0, 0.0]]: # speed, how far off centre
		felt.append(0)
		GS.condition = 1.0
		pl.place(av.at(av.length * 0.5, 4.0), av.dir)
		pl.down = 0.0
		pl.grace = 0.0
		game.traffic.player_pos = pl.pos
		game.traffic.refill()
		await _ticks(2)
		var car: Traffic.Agent = null
		for a in game.traffic.agents:
			if a.kind == Traffic.CAR and not a.edge.deck: # one up on a flyover would pass over us
				car = a
				break
		if car == null:
			continue
		game.traffic.agents.assign([car])
		for i in 90:
			car.ghost = 0.0
			car.speed = 0.0
			car.dir = av.dir
			car.pos = av.at(av.length * 0.5 + 9.0, 4.0)
			if i == 0:
				pl.place(av.at(av.length * 0.5, 4.0 + way[1]), av.dir)
				pl.grace = 0.0
			if pl.down <= 0.0 and i < 60:
				pl.vel = av.dir * way[0]
			await _ticks(1)
		hurts.append(1.0 - GS.condition)
	pl.nudged.disconnect(feel)
	print("car hits: ", hurts, " felt ", felt)
	_expect(felt[0] > 0 and felt[1] > 0, "a nudge and a brush are felt")
	_expect(hurts.size() == 3 and hurts[0] == 0.0 and hurts[1] == 0.0 and hurts[2] > 0.1, "only riding hard and straight into a car hurts")
	GS.condition = 1.0
	law.clear()
	for sort in ["rider", "pedestrian"]:
		pl.place(av.at(av.length * 0.5, 4.0), av.dir)
		pl.down = 0.0
		pl.grace = 0.0
		GS.condition = 1.0
		game.traffic.player_pos = pl.pos
		var foe: Object = null
		for again in 40: # until one of those who would is near
			if foe != null:
				break
			game.traffic.refill()
			await _ticks(3)
			for a in (game.traffic.agents if sort == "rider" else game.traffic.walkers):
				if Traffic.tough(a) and a.pos.distance_to(pl.pos) < 45.0 and (foe == null or a.pos.distance_to(pl.pos) < foe.pos.distance_to(pl.pos)):
					foe = a
		law.enrage(foe)
		var stood: Vector2 = foe.pos
		await _ticks(100)
		_expect(foe.hunted and foe.fuming and foe.pos.distance_to(stood) < 0.05, "an angry %s glares before coming after you" % sort)
		await _snap("fuming_" + sort)
		if sort == "pedestrian":
			law.angry[-1].pos = pl.pos + av.right * 9.0
		pl.vel = Vector2.ZERO
		for i in 900:
			pl.grace = 0.0
			await _ticks(1)
			if GS.condition < 1.0:
				break
			if i == 60:
				await _snap("angry_" + sort)
				_expect(game.hud.warned.is_empty(), "no mark over an angry %s" % sort)
		_expect(pl.down > 0.0 and GS.condition < 0.85 and not foe.hunted, "an angry %s catches up, knocks you over and leaves (bike %.2f)" % [sort, GS.condition])
	law.clear()
	# a battered bike smokes, weaves and is slower to answer
	var drift := []
	for shape in [1.0, 0.3, 0.0]:
		GS.condition = shape
		pl.place(av.at(12.0, 4.0), av.dir)
		pl.grace = 30.0
		pl._age = 0.0
		var off := 0.0
		_key(KEY_W, true)
		for i in 150:
			game.traffic.agents.clear()
			game.traffic.walkers.clear()
			await _ticks(1)
			off = maxf(off, absf(av.dir.angle_to(pl.forward())))
		_key(KEY_W, false)
		drift.append(off)
		_expect(pl._smoke.emitting == (shape < 0.5), "smoke at %d%%: %s" % [shape * 100, pl._smoke.emitting])
	await _snap("wreck")
	_expect(drift[1] < drift[0] + 0.02, "a damaged bike still holds its line (%.2f rad, sound bike %.2f)" % [drift[1], drift[0]])
	_expect(drift[2] > drift[0] + 0.08, "a wreck wanders off line by itself (%.2f rad)" % drift[2])
	GS.condition = 1.0
	pl.grace = 0.0
	law._calm = 9999.0 # the rest of the test is not about the police
	# a level crossing: each kind of train shuts it, and the arm stops the bike
	for row in [0, 1, 4]:
		pl.place(Vector2(-196, 325), Vector2.RIGHT)
		_call_train(row, Vector2(-154, 321.4), 100.0)
		await _frames(150)
		pl.place(Vector2(-174, 325), Vector2.RIGHT)
		pl.grace = 5.0
		pl.vel = Vector2(9, 0)
		await _frames(90)
		_expect(game.train.closed.size() > 0 and pl.pos.x < -158.0 and pl.pos.x > -176.0, "the barrier holds the bike (%s, x %.1f)" % [Train.TIMETABLE[row][2], pl.pos.x])
		game._cam_pos = Vector3.INF
		_call_train(row, Vector2(-154, 321.4), -28.0)
		await _frames(20)
		await _snap("crossing_" + Train.TIMETABLE[row][2])
	_call_train(0, Vector2(-154, 321.4), -140.0)
	await _frames(200)
	_expect(game.train.block(pl.pos + Vector2(1, 0), 0.6)[1] == Vector2.ZERO, "and opens when the train has gone")
	# the train
	pl.place(Vector2(-158, 100), Vector2.UP)
	pl.grace = 0.0
	_call_train(0, pl.pos, 28.0)
	cash = GS.money
	await _frames(130)
	_expect(GS.money == cash - 80 and pl.pos.distance_to(Vector2(-158, 100)) > 15.0, "the train knocks you clear")
	# a flooded street: slow going, and fast riding drowns the engine
	GS.fuel = 1.0
	var metres := []
	for tide in [0.0, 1.0]:
		GS.condition = 1.0
		GS.weather.force("storm" if tide > 0.0 else "sunny", tide)
		pl.place(Vector2(-455, 312), Vector2.RIGHT)
		pl.grace = 20.0
		game.traffic.agents.clear()
		var from := pl.pos
		_key(KEY_W, true)
		for i in 170:
			game.traffic.agents.clear()
			await _ticks(1)
		_key(KEY_W, false)
		metres.append(pl.pos.distance_to(from))
		if tide > 0.0:
			pl.soaked = 0.99
			await _ticks(60)
			_expect(GS.condition < 0.995, "deep water hurts the bike once the engine is full (%.3f)" % GS.condition)
			_expect(game.hud.toasts.any(func(t): return t[0].begins_with("Warning: water in the engine!")), "and says so")
			await _snap("flood_ride")
			await _tap(KEY_TAB)
			await _snap("flood_plan")
			await _tap(KEY_TAB)
	_expect(metres[1] < metres[0] * 0.75, "flood water slows the bike (%.0f m, dry %.0f m)" % [metres[1], metres[0]])
	GS.weather.force("sunny", 0.0)
	# pull up for phở, then coffee
	GS.money = 100
	GS.condition = 0.3
	for kind in ["pho", "cafe", "sua_xe"]:
		for s in game.city.stall_spots:
			var out: Vector2 = s[1].orthogonal()
			if game.city._off_road(s[0] + out * 2.6, 0.0):
				out = -out
			if s[2] == kind and game.city.solid.push_out(s[0] + out * 2.6, 0.7)[1] == Vector2.ZERO:
				pl.place(s[0] + out * 2.6, s[1])
				break
		game.traffic.player_pos = pl.pos
		game.traffic.refill()
		game._cam_pos = Vector3.INF
		game._cam_dir = pl.forward()
		await _ticks(20)
		_expect(game.hud.prompt.begins_with("[F] "), "a prompt offers %s: %s" % [kind, game.hud.prompt])
		await _snap("order_" + kind)
		var before: float = GS.minute
		await _tap(KEY_F)
		await _ticks(40)
		await _snap("eating_" + kind)
		await _ticks(100)
		var perk: String = GS.MENU[kind].gives
		if perk == "fix":
			_expect(is_equal_approx(GS.condition, 0.5) and GS.minute - before > 10.0 and not pl.frozen, "a pavement mechanic patches the bike (%.2f)" % GS.condition)
			continue
		_expect(GS.has_perk(perk) and GS.minute - before > GS.MENU[kind].takes and not pl.frozen, "%s takes time and leaves you %s" % [kind, perk])
	_expect(GS.money == 30, "and costs money (%d left)" % GS.money)
	await _snap("perks")
	GS.minute = GS.perks.awake - 9.0
	await _frames(4)
	await _snap("perks_ending")
	GS.cargo.clear()
	GS.energy = 0.0
	await _frames(5)
	_expect(game.state == game.SUMMARY, "the shift ends")
	await _snap("summary")
	print("fps ", Engine.get_frames_per_second())
	get_tree().quit()

func _lamps() -> void:
	var wrong := 0
	for t in range(0, 90, 3): # one lamp lit on each signal, and the right one
		game.city.update_signals(t)
		for i in game.city.lamps.size():
			var st: int = game.city.graph.signal_state(game.city.lamps[i][0], game.city.lamps[i][1], t)
			for j in 3:
				var c: Color = game.city.lamp_mm.get_instance_custom_data(i * 6 + j)
				if (maxf(c.r, c.g) > 0.7) != (j == 2 - st):
					wrong += 1
	_expect(game.city.lamps.size() > 0 and wrong == 0, "every traffic light shows its own signal (%d wrong)" % wrong)

func _fields() -> void:
	var odd := 0
	var sum := 0.0
	for f: PackedVector2Array in game.city.fields:
		sum += FarBank.area(f)
		var turns := 0
		for i in f.size():
			turns += int(signf((f[i] - f[i - 1]).cross(f[(i + 1) % f.size()] - f[i])))
		if f.size() > FarBank.CORNERS or absi(turns) != f.size() or FarBank.area(f) < FarBank.FIELD_LEAST or FarBank.breadth(f) < FarBank.FIELD_WIDTH:
			odd += 1
	print("%d rice fields, %d square metres each" % [game.city.fields.size(), sum / game.city.fields.size()])
	_expect(game.city.fields.size() > 25 and odd == 0, "fields are large and plain (%d of %d are not)" % [odd, game.city.fields.size()])
	var stray := 0
	var total := 0
	for mi: MultiMeshInstance3D in game.city._b.rice.nodes:
		for i in mi.multimesh.instance_count:
			var xf := mi.multimesh.get_instance_transform(i)
			total += 1
			for j in range(-4, 5): # all along the row
				var o := mi.position + xf * Vector3(j / 8.0, 0, 0)
				if not game.city._off_road(Vector2(o.x, o.z), 0.4):
					stray += 1
					break
	_expect(total > 1000 and stray == 0, "no rice grows on a road (%d of %d)" % [stray, total])
	var most := 0.0
	var rolled := 0.0
	for i in 120:
		var was: float = game._rice
		await get_tree().process_frame
		var by := fposmod(game._rice - was, TAU * 10.0)
		most = maxf(most, by)
		rolled += by
	_expect(rolled > 0.0 and most < 0.2, "waves roll slowly over the rice (%.3f at most in a frame)" % most)

func _on_foot() -> void:
	var pl: PlayerBike = game.player
	var law: Trouble = game.trouble
	# people never jump from one place to another: past them, horn, falls and chases included
	game.traffic.refill()
	await _ticks(2)
	var jump := 0.0
	var spin := 0.0
	var dodged := 0
	for i in 900:
		var before := {}
		for w in game.traffic.walkers:
			before[w] = [w.pos, w.face]
		if i % 30 == 0 and not game.traffic.walkers.is_empty(): # ride straight at somebody
			var one: Traffic.Walker = game.traffic.walkers[i / 30 % game.traffic.walkers.size()]
			pl.place(one.pos - one.dir * 4.0, one.dir)
			pl.vel = one.dir * (4.0 if i % 60 else 9.0)
			game.traffic.horn(pl.pos, one.dir)
		if i % 200 == 100 and law.angry.is_empty():
			law.enrage(game.traffic.walkers[0])
		pl.down = 0.0
		await _ticks(1)
		for w in game.traffic.walkers:
			if before.has(w):
				jump = maxf(jump, w.pos.distance_to(before[w][0]))
				spin = maxf(spin, absf(angle_difference(w.face, before[w][1])))
				dodged += int(w.hop != Vector2.ZERO)
	_expect(dodged > 100 and jump < 0.35 and spin < 0.9, "people on foot never jump (%.2f m, %.2f rad in a step)" % [jump, spin])
	law.clear()

## How far the isometric camera is from looking along with the bike, in radians.
func _iso_off() -> float:
	return absf(Vector2(-sin(game._iso_yaw), -cos(game._iso_yaw)).angle_to(game.player.forward()))

## Both ends of every river bridge, from above: --ends
func _ends() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 50.0
	game.world.add_child(eye)
	for at in opt("spots", "").split(";", false): # or any places you name: --ends "--spots=165,-17;26,-278"
		var p := Vector2(float(at.get_slice(",", 0)), float(at.get_slice(",", 1)))
		await _pose(p, Vector2.UP, 0.0)
		game.hud.visible = false
		game.traffic.agents.clear()
		game.city.far_sight(true)
		var far := float(at.get_slice(",", 2)) if at.count(",") > 1 else 1.0 # x,y,times as far away
		var from := Vector2.DOWN.rotated(deg_to_rad(float(at.get_slice(",", 3)))) if at.count(",") > 2 else Vector2.DOWN # and from which side
		eye.position = Vector3(p.x + from.x * 17.0 * far, Terrain.h(p) + 24.0 * far, p.y + from.y * 17.0 * far)
		eye.look_at(Vector3(p.x, Terrain.h(p), p.y))
		eye.make_current()
		await _frames(4)
		await _snap("spot")
	if opt("maps", "") != "": # and the drawn map round some, as x,y,zoom: --maps=355,-400,3
		game.hud.visible = true
		game.open_planner()
		for at in opt("maps", "").split(";", false):
			await _frames(4)
			game.planner.map.zoom = float(at.get_slice(",", 2))
			game.planner.map.focus = Vector2(float(at.get_slice(",", 0)), float(at.get_slice(",", 1)))
			game.planner.queue_redraw()
			await _frames(4)
			await _snap("map")
	for at in opt("rides", "").split(";", false): # as a rider sees it, x,y,heading in degrees: --rides=161,380,180
		var q := at.split_floats(",")
		game.cam.make_current()
		game.city.far_sight(false)
		game.hud.visible = true
		await _pose(Vector2(q[0], q[1]), Vector2.UP.rotated(deg_to_rad(q[2])), 0.0)
		await _frames(30)
		await _snap("ride")
	if opt("spots", "") != "":
		get_tree().quit()
		return
	for e in GS.graph.decks.filter(func(d): return d.bridge):
		for far in [false, true]:
			var foot: Vector2 = e.pb if far else e.pa
			var d: Vector2 = -e.dir if far else e.dir
			await _pose(foot - d * 6.0, d, 0.0)
			game.hud.visible = false
			game.traffic.agents.clear()
			var up := Terrain.h(foot)
			eye.position = Vector3(foot.x - d.x * 24.0, up + 20.0, foot.y - d.y * 24.0)
			eye.look_at(Vector3(foot.x, up, foot.y))
			eye.make_current()
			await _frames(4)
			await _snap("end_%s_%d" % [e.name.validate_node_name().replace(" ", "_"), int(far)])
	get_tree().quit()

## Parks, squares and temples from above their front, and the avenues with tall trees: --greens [--only=park]
func _greens() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 55.0
	game.world.add_child(eye)
	var only := opt("only", "")
	for b in CityData.BUILDINGS:
		if not b.kind in ["park", "flower_garden", "square", "chua", "temple_of_literature", "quan_thanh", "two_sisters", "tran_quoc", "tay_ho_temple", "one_pillar"] or only != "" and b.kind != only:
			continue
		var q := Landmarks.plot(b)
		var d := Vector2.DOWN.rotated(deg_to_rad(b.get("turn", 0.0)))
		var at := Vector2(b.at[0], b.at[1])
		await _pose(at + d * (q[2].y + 4.0), -d, 0.0)
		game.hud.visible = false
		game.traffic.agents.clear()
		var far: float = maxf(q[2].x * 0.8, q[2].y) * 1.5 * float(opt("near", "1")) + 8.0
		var p := at + d * far + d.orthogonal() * far * 0.35
		eye.position = Vector3(p.x, Terrain.h(at) + far * 0.8, p.y)
		eye.look_at(Vector3(at.x, Terrain.h(at), at.y))
		eye.make_current()
		await _frames(4)
		await _snap("green_" + b.kind)
	eye.clear_current()
	for n in ["Phan Đình Phùng", "Hoàng Diệu", "Trần Hưng Đạo", "Kim Mã"] if only in ["", "road"] else []:
		var e: RoadGraph.Edge = null
		for x in GS.graph.streets:
			if x.name == n and (e == null or x.length > e.length):
				e = x
		await _pose(e.at(e.length * 0.25, e.half * 0.5), e.dir, 0.0)
		eye.position = Vector3(e.at(e.length * 0.2).x, 3.2, e.at(e.length * 0.2).y)
		eye.look_at(Vector3(e.at(e.length * 0.8).x, 4.0, e.at(e.length * 0.8).y))
		eye.make_current()
		await _frames(4)
		await _snap("green_road")
	get_tree().quit()

## Collective housing from the air in front and behind, from the street, and at night: --flats [--each=2]
func _flats() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 55.0
	game.world.add_child(eye)
	for e in game.world.find_children("*", "WorldEnvironment", true, false):
		e.environment.fog_enabled = false
	var seen := {}
	for b in CityData.BUILDINGS:
		if not Landmarks.KINDS[b.kind].has("flats") or seen.get(b.kind, 0) >= int(opt("each", "2")):
			continue
		seen[b.kind] = seen.get(b.kind, 0) + 1
		var q := Landmarks.plot(b)
		var d := Vector2.DOWN.rotated(deg_to_rad(b.get("turn", 0.0)))
		var at := Vector2(b.at[0], b.at[1])
		await _pose(at + d * (q[2].y + 5.0), d.orthogonal(), 0.0)
		game.hud.visible = false
		game.traffic.agents.clear()
		var far: float = q[2].x * 0.9 + 14.0
		for view in [[d * 1.0 + d.orthogonal() * 0.75, 0.75, 4.0], [-d * 1.0 - d.orthogonal() * 0.75, 0.75, 4.0], [d * 0.55 + d.orthogonal() * 0.9, 0.06, 7.0]]:
			var p: Vector2 = at + view[0] * far
			eye.position = Vector3(p.x, Terrain.h(at) + maxf(2.2, far * view[1] * 1.3), p.y)
			eye.look_at(Vector3(at.x, Terrain.h(at) + view[2], at.y))
			eye.make_current()
			await _frames(4)
			await _snap(b.kind)
		if seen[b.kind] == 1:
			GS.minute = 1200.0
			await _ticks(5)
			await _snap(b.kind + "_night")
	eye.clear_current()
	get_tree().quit()

## Rides down through the tunnels with each camera, and looks at them from the street: --pits [--first=N] [--each=N]
func _pits() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 60.0
	game.world.add_child(eye)
	var pl = game.player
	var most := int(opt("each", "9"))
	for e in GS.graph.decks.filter(func(d): return d.under).slice(int(opt("first", "0")), int(opt("first", "0")) + most):
		print("PIT %s %s, %.0f m long, roof %.0f m" % [e.name, e.at(e.length * 0.5).round(), e.length, e.cover * 2.0])
		for view in [0, 1, 2]:
			game.iso = view > 0
			game.still = view == 2
			game._apply_view()
			pl.place(e.at(-14.0, 2.0), e.dir)
			pl.grace = 0.0
			var marks := [2.0, e.length * 0.25, e.length * 0.5 - e.cover - 5.0, e.length * 0.5, e.length * 0.5 + e.cover + 4.0, e.length * 0.8]
			var deep := 0.0
			var worst := 9.0
			var jolt := 0.0
			var was := INF
			for i in 1500:
				game.traffic.agents = game.traffic.agents.filter(func(a): return a.pos.distance_to(pl.pos) > 14.0)
				Input.action_press("throttle", 0.6)
				await _ticks(1)
				deep = minf(deep, pl.height)
				var s: float = (pl.pos - e.pa).dot(e.dir)
				if view == 0 and i > 40:
					var c: Vector3 = game.cam.position
					var at := Vector2(c.x, c.z)
					var q: float = (at - e.pa).dot(e.dir)
					if q > 0.0 and q < e.length:
						worst = minf(worst, c.y - e.lift(q))
						if absf(q - e.length * 0.5) < e.cover:
							worst = minf(worst, -Tunnel.SOFFIT - c.y)
						worst = minf(worst, e.half - absf((at - e.pa).dot(e.right)))
					if was < INF and i > 40:
						jolt = maxf(jolt, absf(c.y - was))
					was = c.y
				if not marks.is_empty() and s > marks[0]:
					marks.pop_front()
					await _snap("ride%d" % view)
				if s > e.length + 5.0:
					break
			Input.action_release("throttle")
			_expect(deep < -4.8 and pl.deck == -1 and absf(pl.height) < 0.1, "%s takes you under the junction (%.1f m), view %d" % [e.name, deep, view])
			if view == 0:
				_expect(worst > 0.25, "the street camera stays inside: %.2f m to spare, at most %.2f m a step" % [worst, jolt])
		# across the top
		pl.place(e.at(e.length * 0.5) - e.right * 9.0, e.right)
		for i in 240:
			game.traffic.agents.clear()
			pl.vel = e.right * 5.0
			await _ticks(1)
		_expect((pl.pos - e.pa).dot(e.right) > 8.0 and absf(pl.height) < 0.1 and pl.down <= 0.0, "the street above runs across it")
		# and nobody falls in from the side
		pl.place(e.at(e.length * 0.5 - e.cover - 6.0, e.half + 2.5), -e.right)
		for i in 60:
			game.traffic.agents.clear()
			pl.vel = -e.right * 3.0
			await _ticks(1)
		_expect((pl.pos - e.pa).dot(e.right) > e.half and pl.deck == -1, "the parapet keeps you out of the opening")
		await _pose(e.at(-30.0, e.half + 6.0), e.dir, 0.0)
		game.hud.visible = false
		for view in [[e.at(-14.0, 1.5), 4.0, e.at(e.length * 0.5), -3.0], [e.at(e.length * 0.5 - e.cover - 22.0, 9.0), 9.0, e.at(e.length * 0.5 - e.cover, 0.0), -2.0], [e.at(-10.0, 30.0), 38.0, e.at(e.length * 0.5), 0.0]]:
			eye.position = Vector3(view[0].x, view[1], view[0].y)
			eye.look_at(Vector3(view[2].x, view[3], view[2].y))
			eye.make_current()
			await _frames(6)
			await _snap("pit")
		eye.clear_current()
		game.cam.make_current()
		game.hud.visible = true

## Schools before, at and after the bell, hospitals by day and at night, and the villa streets: --civic [--only=school|hospital|stadium|bus_garage|villas]
func _civic() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 55.0
	game.world.add_child(eye)
	for e in game.world.find_children("*", "WorldEnvironment", true, false):
		e.environment.fog_enabled = false
	var only := opt("only", "")
	var most := int(opt("each", "9"))
	for b in CityData.BUILDINGS:
		if not Landmarks.KINDS[b.kind].has("civic") or only != "" and b.kind != only or most <= 0:
			continue
		most -= 1
		var q := Landmarks.plot(b)
		var d := Vector2.DOWN.rotated(deg_to_rad(b.get("turn", 0.0)))
		var at := Vector2(b.at[0], b.at[1])
		for hour in [[560.0, "class"], [692.0, "bell"], [700.0, "out"]] if b.kind == "school" else [[600.0, "day"], [1330.0, "night"]]:
			await _pose(at + d * (q[2].y + 5.0), d.orthogonal(), 0.0)
			GS.minute = hour[0]
			game.city.school_run(GS.minute, Vector2.INF, Vector2.UP, true)
			game.leisure.groups.map(func(g): g.near = false)
			game.hud.visible = false
			for view in [[d * 1.0 + d.orthogonal() * 0.55, 0.8, 1.0], [d * 0.72 + d.orthogonal() * 0.45, 0.12, 3.0]]:
				if view[1] < 0.5 and hour[1] in ["class", "night"]:
					continue
				var p: Vector2 = at + view[0] * 34.0
				eye.position = Vector3(p.x, Terrain.h(at) + 34.0 * view[1], p.y)
				eye.look_at(Vector3(at.x, Terrain.h(at) + view[2], at.y))
				eye.make_current()
				await _frames(6)
				await _snap("%s_%s" % [b.kind, hour[1]])
	for what in ["stadium", "bus_garage"]:
		for b in CityData.BUILDINGS.filter(func(q): return q.kind == what and only in ["", what]):
			var k := 1.0 if what == "stadium" else 0.56
			var at := Vector2(b.at[0], b.at[1])
			var d := Vector2.DOWN.rotated(deg_to_rad(b.turn))
			var r := d.orthogonal()
			await _pose(at + d * 33.0 * k, r, 0.0)
			game.hud.visible = false
			for view in [[d * 58 + r * 34, 34.0, 4.0, 560.0], [-d * 50 - r * 40, 42.0, 2.0, 560.0], [d * 36 + r * 34, 2.6, 6.0, 560.0], [d * 40, 3.0, 6.0, 560.0], [-d * 34 + r * 36, 2.6, 6.0, 560.0], [d * 3 + r * 10, 2.2, 3.0, 560.0], [d * 58 + r * 34, 34.0, 4.0, 1200.0], [d * 36 + r * 34, 2.6, 6.0, 1200.0]]:
				GS.minute = view[3]
				eye.position = Vector3(at.x + view[0].x * k, view[1] * (k if view[1] > 9.0 else 1.0), at.y + view[0].y * k)
				eye.look_at(Vector3(at.x, view[2] * k, at.y) if view[1] > 2.3 else Vector3((at + d * 16.0 - r * 6.0).x, 5.0, (at + d * 16.0 - r * 6.0).y))
				eye.make_current()
				await _frames(8)
				await _snap(what)
			game.hud.visible = true
			eye.clear_current()
			game.cam.make_current()
			GS.minute = 560.0
			for view in [0, 1, 2]:
				game.iso = view > 0
				game.still = view == 2
				game._apply_view()
				await _pose(at + d * 30.0 * k - r * 10.0, r, 0.0)
				await _frames(40)
				await _snap("ride%d" % view)
	if only in ["", "villas"]:
		for n in ["Điện Biên Phủ", "Hoàng Diệu", "Độc Lập", "Hùng Vương", "Nguyễn Tri Phương", "Phan Đình Phùng", "Lê Hồng Phong"]:
			var e: RoadGraph.Edge = null
			for x in GS.graph.streets:
				if x.name == n and Villas.QUARTER.has_point((x.pa + x.pb) * 0.5) and (e == null or x.length > e.length):
					e = x
			await _pose(e.at(e.length * 0.5, e.half * 0.5), e.dir, 0.0)
			game.hud.visible = false
			game.traffic.agents.clear()
			for view in [[0.1, 20.0, 0.6], [0.25, 2.6, 0.75]]:
				eye.position = Vector3(e.at(e.length * view[0]).x, view[1], e.at(e.length * view[0]).y)
				eye.look_at(Vector3(e.at(e.length * view[2], 9.0).x, 3.0, e.at(e.length * view[2], 9.0).y))
				eye.make_current()
				await _frames(4)
				await _snap("villas")
		var seen := 0
		for i in GS.city._houses.size(): # and a few from close by
			var h: Array = GS.city._houses[i]
			if h.size() == 6 and Villas.QUARTER.has_point(h[0]) and absf(h[4] - 6.6) < 0.1 and i % 5 == 0 and seen < 6:
				seen += 1
				var p: Vector2 = h[0] + h[1] * (h[3] + 15.0) + h[1].orthogonal() * 7.0
				await _pose(p, h[1], 0.0)
				game.hud.visible = false
				game.traffic.agents.clear()
				eye.position = Vector3(p.x, 6.0, p.y)
				eye.look_at(Vector3(h[0].x, 3.6, h[0].y))
				eye.make_current()
				await _frames(4)
				await _snap("villa")
	eye.clear_current()
	get_tree().quit()

## Corner houses, seen from across the corner: --corners
func _corners() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 60.0
	game.world.add_child(eye)
	var seen := {}
	for i in GS.city.corners:
		var h: Array = GS.city._houses[i]
		var sides: Array = GS.city.corners[i]
		var kind := ("style%d_" % h[6] if h.size() > 6 else "inner_") + "".join(sides)
		if h.size() > 6 and h[9] or seen.get(kind, 0) > 0 or seen.size() > 15:
			continue
		var d: Vector2 = Backs.way(h, sides[0] if sides[0] % 2 else 1)
		var p: Vector2 = h[0] + h[1] * (h[3] + 9.0) + d * (h[2] + 6.0)
		if GS.city.solid.ray(p, h[0] + h[1] * (h[3] + 0.3) + d * (h[2] + 0.3), 1.8) < 0.99:
			continue
		seen[kind] = 1
		await _pose(h[0] + h[1] * (h[3] + 2.5), h[1], 0.0)
		game.hud.visible = false
		game.traffic.agents.clear()
		eye.position = Vector3(p.x, h[5] + 6.5, p.y)
		eye.look_at(Vector3(h[0].x, h[5] + 5.0, h[0].y))
		eye.make_current()
		await _frames(4)
		await _snap("corner_" + kind)
		if seen.size() % 5 == 1:
			GS.minute = 1230.0
			await _frames(8)
			await _snap("corner_night_" + kind)
			GS.minute = 600.0
	get_tree().quit()

## Tin roofs over terraces, from a corner behind, in front and from the street: --terraces [--each=N]
func _terraces() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 50.0
	game.world.add_child(eye)
	var city: CityBuilder = GS.city
	var most := int(opt("each", "3"))
	var n := 0
	print("%d terraces under tin" % city.terraces.size())
	for i in city.terraces:
		var h: Array = city._houses[i]
		if n >= most or hash(i) % 5 or city._away.has(i):
			continue
		n += 1
		await _pose(h[1] + (h[1] - h[0]).normalized() * 3.0, (h[1] - h[0]).orthogonal().normalized(), 0.0)
		game.hud.visible = false
		var out: Vector2 = (h[1] - h[0]).normalized() if h[1].length() > 2.0 else h[1]
		var foot := Vector3(h[0].x, h[5] + h[4] + 1.2, h[0].y)
		for v in [[-out + out.orthogonal() * 0.8, 9.0, 2.0], [out + out.orthogonal() * 0.8, 9.0, 1.0], [out * 1.0 + out.orthogonal() * 0.3, 14.0, -5.0]]:
			var p: Vector2 = h[0] + v[0].normalized() * v[1]
			eye.position = Vector3(p.x, foot.y + v[2], p.y)
			eye.look_at(foot)
			eye.make_current()
			await _frames(4)
			await _snap("terrace")
	for kind in ["tap_the", "tap_the_great"]: # and the rooms on the roofs of the big blocks
		for b in CityData.BUILDINGS:
			if b.kind != kind:
				continue
			var at := Vector2(b.at[0], b.at[1])
			var d := Vector2.DOWN.rotated(deg_to_rad(b.get("turn", 0.0)))
			await _pose(at + d * (Landmarks.plot(b)[2].y + 5.0), d.orthogonal(), 0.0)
			game.hud.visible = false
			var tall := 0.0
			for h in city._houses:
				if h[0].distance_to(at) < 12.0:
					tall = maxf(tall, h[5] + h[4])
			for v in [-d * 11.0 + d.orthogonal() * 6.0, -d * 4.0 + d.orthogonal() * 13.0, d * 11.0 - d.orthogonal() * 6.0]:
				eye.position = Vector3(at.x + v.x, tall + 4.5, at.y + v.y)
				eye.look_at(Vector3(at.x, tall + 1.5, at.y))
				eye.make_current()
				await _frames(4)
				await _snap("roof_" + kind)
			break
	get_tree().quit()

## Houses with a second front, seen from behind: --backs
func _backs() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	var eye := Camera3D.new()
	eye.fov = 60.0
	game.world.add_child(eye)
	var seen := {}
	for i in GS.city.two_fronts:
		var h: Array = GS.city._houses[i]
		var kind: String = GS.city.two_fronts[i] + ("_village" if GS.city.villas.has(i) else "_plain" if h.size() < 8 else "")
		if hash(i) % 7 or seen.get(kind, 0) > (3 if kind in ["lake", "road", "open"] else 1):
			continue
		seen[kind] = seen.get(kind, 0) + 1
		var foot: Vector2 = h[0] - h[1] * h[3]
		var far := 9.0 if GS.city.solid.ray(foot - h[1] * 0.1, foot - h[1] * 12.0, 1.8) > 0.8 else 4.5
		var p: Vector2 = foot - h[1] * far + h[1].orthogonal() * far * 0.5
		await _pose(foot - h[1] * 2.0, h[1], 0.0)
		game.hud.visible = false
		game.traffic.agents.clear()
		eye.position = Vector3(p.x, h[5] + 4.5, p.y)
		eye.look_at(Vector3(foot.x, h[5] + 4.5, foot.y))
		eye.make_current()
		await _frames(4)
		await _snap("back_" + kind)
		if seen[kind] == 1:
			GS.minute = 1230.0
			await _frames(8)
			await _snap("back_night_" + kind)
			GS.minute = 600.0
	get_tree().quit()

## Every kind of bike and car, parked on an avenue, from in front, behind and at night: --cars
func _cars() -> void:
	game.bot = null
	GS.weather.force("sunny", 0.0)
	await _ticks(30)
	var at: Dictionary = GS.poi("sh_caugiay")
	var d: Vector2 = GS.graph.edges[at.edge].dir * at.side
	var side := Vector2(-d.y, d.x)
	await _pose(at.stop - side * 2.5, d, 30.0)
	var eye := Camera3D.new()
	eye.fov = 45.0
	game.world.add_child(eye)
	var all: Array = Traffic.BODIES[Traffic.CAR] + Traffic.BODIES[Traffic.TAXI]
	var mid: Vector2 = at.stop - side * 5.0 - d * 50.0
	for shot in ["front", "back", "night"]:
		if shot == "night":
			GS.minute = 1290.0
		var over := mid + d * 12.0
		eye.position = Vector3(over.x, 6.5, over.y)
		eye.look_at(Vector3(mid.x, 0.0, mid.y))
		eye.make_current()
		for f in 60:
			game.traffic.agents.clear()
			for i in all.size():
				var a: Traffic.Agent = game.traffic.make(Traffic.CAR)
				a.look = all[i][0]
				a.paint = Color(Traffic.CAR_PAINTS[i % 9] if all[i].size() < 3 else all[i][2][0], 0.5)
				if i >= 8:
					a.paint = Color("1f9b56", 0.5)
				a.edge = GS.graph.edges[at.edge]
				a.pos = mid + side * ((i % 4) * 2.7 - 4.0) - d * ((i / 4) * 5.4 - 4.0)
				a.dir = d.rotated(0.35) if shot != "back" else -d.rotated(-0.35)
				a.visiting = true
				game.traffic.agents.append(a)
			game.traffic.draw_all()
			await RenderingServer.frame_post_draw
		game.hud.visible = false
		game.traffic.draw_all()
		await _snap("cars_" + shot)
	# their indicators, half of them left and half right
	GS.minute = 600.0
	for shot in ["blink_front", "blink_back", "blink_night"]:
		GS.minute = 1290.0 if shot == "blink_night" else 600.0
		for f in 60:
			game.traffic.agents.clear()
			for i in all.size() + 2:
				var a: Traffic.Agent = game.traffic.make(Traffic.CAR if i < 8 else Traffic.TAXI if i < all.size() else Traffic.TRUCK if i == all.size() else Traffic.BUS)
				a.look = all[i][0] if i < all.size() else ""
				a.paint.a = 0.0
				a.edge = GS.graph.edges[at.edge]
				a.pos = mid + side * ((i % 4) * 2.9 - 4.0) - d * ((i / 4) * 5.6 - 4.0) if i < all.size() else mid + side * (2.0 + 3.6 * (i - all.size())) - d * 9.0
				a.dir = d.rotated(0.35) if shot != "blink_back" else -d.rotated(-0.35)
				a.signals = 2
				a.after = 1.0
				a.bend = 1 if i % 2 else -1
				game.traffic.agents.append(a)
			game.traffic.clock = 0.1
			game.traffic.draw_all()
			await RenderingServer.frame_post_draw
		game.hud.visible = false
		game.traffic.clock = 0.1
		game.traffic.draw_all()
		await _snap(shot)
	# the arrows on the island send you to your right
	for n in GS.graph.rings:
		for ei in GS.graph.node_edges[n]:
			var e := GS.graph.edges[ei]
			var out := e.dir if e.a == n else -e.dir
			var c: Vector2 = GS.graph.nodes[n] + out * 17.0
			var to: Vector2 = GS.graph.nodes[n]
			GS.minute = 600.0
			await _pose(c, -out, 5.0)
			game.traffic.agents.clear()
			eye.position = Vector3(c.x, 2.6, c.y)
			eye.look_at(Vector3(to.x, 1.4, to.y))
			eye.make_current()
			await _snap("ring_%d" % ei)
	all = Traffic.BODIES[Traffic.BIKE] + Traffic.BODIES[Traffic.BIKE_LOAD]
	await _pose(at.stop - side * 2.5, d, 30.0)
	eye.make_current()
	var high := mid + d * 12.0
	eye.position = Vector3(high.x, 6.5, high.y)
	eye.look_at(Vector3(mid.x, 0.0, mid.y))
	eye.fov = 34.0
	for shot in ["front", "back", "night"]:
		GS.minute = 1290.0 if shot == "night" else 600.0
		for f in 60:
			game.traffic.agents.clear()
			for i in all.size():
				var a: Traffic.Agent = game.traffic.make(Traffic.BIKE if i < Traffic.BODIES[Traffic.BIKE].size() else Traffic.BIKE_LOAD)
				a.look = all[i][0]
				a.paint = Color(a.paint if all[i].size() < 3 else Color(all[i][2][0]), 0.5)
				a.edge = GS.graph.edges[at.edge]
				a.pos = mid + side * ((i % 5) * 1.7 - 3.4) - d * ((i / 5) * 3.0 - 4.0)
				a.dir = d.rotated(0.6) if shot != "back" else -d.rotated(-0.6)
				a.visiting = true
				game.traffic.agents.append(a)
			game.traffic.draw_all()
			await RenderingServer.frame_post_draw
		game.traffic.draw_all()
		await _snap("bikes_" + shot)
	# the ones with a temper, close up, beside somebody without
	var close := mid + d * 7.0
	eye.position = Vector3(close.x, 2.4, close.y)
	eye.look_at(Vector3(mid.x, 0.9, mid.y))
	GS.minute = 600.0
	for shot in ["front", "back", "2_front", "2_back", "foot_front", "foot_back"]:
		var afoot: bool = shot.begins_with("foot")
		for f in 30:
			game.traffic.agents.clear()
			game.traffic.walkers.clear()
			for i in 8:
				if not afoot and i % 2:
					continue
				var to := d.rotated(0.5) if shot.ends_with("front") else -d.rotated(-0.5)
				var p := mid + side * (i * 0.95 - 3.3)
				if not afoot:
					var a: Traffic.Agent = game.traffic.make(Traffic.BIKE)
					a.look = ["tough", "bald", "mohawk", "outlaw"][i / 2] + ("_2" if "2" in shot else "")
					a.paint = Color(Color("7a1f2a") if i == 0 else Color("23262e"), 0.5)
					a.edge = GS.graph.edges[at.edge]
					a.pos = p
					a.dir = to
					a.visiting = true
					game.traffic.agents.append(a)
				else:
					var w := Traffic.Walker.new()
					w.edge = GS.graph.edges[at.edge]
					w.pos = p
					w.dir = to
					w.face = atan2(-to.x, -to.y)
					w.look = 3 + i
					w.cloth = 0.4
					w.s = (p - w.edge.pa).dot(w.edge.dir)
					w.lat = p.distance_to(w.edge.at(w.s, 0.0))
					if w.edge.at(w.s, w.lat).distance_to(p) > 0.1:
						w.lat = -w.lat
					w.way = 0.0
					game.traffic.walkers.append(w)
			game.traffic.draw_all()
			await RenderingServer.frame_post_draw
		for w: Traffic.Walker in game.traffic.walkers:
			w.face = atan2(-d.x, -d.y) + (0.5 if shot == "foot_front" else PI - 0.5)
		game.traffic.draw_all()
		await _snap("tough_" + shot)
	get_tree().quit()

## Takes the pictures for the how-to-play pages anew and saves them in assets/guide: --pages
func _pages() -> void:
	game.bot = null
	get_window().size = Vector2i(1280, 720)
	GS.weather.force("sunny", 0.0)
	game.pixels = 2
	game.iso = false
	game._fit_view()
	game._apply_view()
	DirAccess.make_dir_recursive_absolute("res://assets/guide")
	await _ticks(60)
	await _rider_pages()
	if args.has("--riders"):
		get_tree().quit()
		return
	var street := Rect2i(400, 20, 880, 587)
	for q in [["pick_up", "badinh"], ["fuel", "f3"], ["garage", "g2"], ["sleep", CityData.FIRST_HOME], ["train", "gym_langha"], ["shop", "sh_caugiay"], ["bank", "bk_hoankiem"], ["office", "of_haiba"]]:
		var at: Dictionary = GS.poi(q[1])
		await _pose(at.stop, GS.graph.edges[at.edge].dir * at.side, 4.0)
		await _page(q[0], street)
	var depot: Dictionary = GS.poi("longbien")
	await _pose(depot.stop, GS.graph.edges[depot.edge].dir * depot.side, 4.0)
	var near: Array = GS.offers.longbien.filter(func(o): return o.kind != "peach" and o.stop.distance_to(depot.stop) > 90.0)
	near.sort_custom(func(x, y): return x.stop.distance_to(depot.stop) < y.stop.distance_to(depot.stop))
	for p in near.slice(0, 3):
		GS.load_parcel("longbien", p)
	game.open_planner("longbien")
	var map: MapView = game.planner.map
	var box := Rect2(depot.stop, Vector2.ZERO)
	for q in GS.route:
		box = box.expand(GS.stop_pos(q))
	map.zoom *= minf(120.0 / box.size.x, 72.0 / box.size.y) / map.scale # the route fills a picture of 144 by 96
	map.focus = box.get_center()
	map.layout(map.rect)
	await _frames(20)
	await _snap("pages_plan")
	await _page("plan", Rect2i(Vector2i(map.to_map(box.get_center()) * 2.0) - Vector2i(144, 96), Vector2i(288, 192)))
	game._ride()
	var to: Dictionary = GS.stop_loc(GS.route[1])
	await _pose(to.stop, GS.graph.edges[to.edge].dir, 9.0)
	await _page("deliver", Rect2i(200, 60, 880, 587))
	await _smoking()
	GS.money = 5000
	await _tap(KEY_TAB)
	await _desk("Company", game.planner)
	for step in ["Register for 1.500k", "Rent  60k/day", "Hire"]:
		await _desk(step)
	for i in 2:
		await _desk("Hire " + GS.company.applicants[0].name)
	await _desk("Team")
	await _frames(5)
	await _page("team", Rect2i(22, 146, 288, 192))
	get_tree().quit()

## Someone waving at the kerb, on the seat behind you, and where they get off.
func _rider_pages() -> void:
	var eye := Camera3D.new()
	eye.fov = 50.0
	game.world.add_child(eye)
	var part := Rect2i(200, 60, 880, 587)
	var near: Vector2 = GS.poi("sh_caugiay").stop
	var g: RoadGraph = GS.graph
	var some: Array = GS.city.addresses.filter(func(a): return g.edges[a.edge].type > 1 and not g.edges[a.edge].shut and a.s > 40.0 and a.s < g.edges[a.edge].length - 40.0)
	some.sort_custom(func(a, b): return a.stop.distance_squared_to(near) < b.stop.distance_squared_to(near))
	var from: Dictionary = some[0]
	var to: Dictionary = some.filter(func(a): return a.stop.distance_to(near) > 380.0)[0]
	var fares: Fares = game.fares
	var d: Vector2 = g.edges[from.edge].dir * from.side
	var side := Vector2(-d.y, d.x)
	await _pose(from.stop, d, 5.0)
	fares.clear() # after the clock and the rider have jumped, or they would be gone
	var w: Fares.Waiting = fares.add(from, to, "careful")
	await _ticks(10)
	var p: Vector3 = game.player.position
	eye.position = p - Vector3(d.x, 0, d.y) * 4.5 - Vector3(side.x, 0, side.y) * 2.6 + Vector3.UP * 2.6
	eye.look_at(w.node.position + Vector3.UP * 1.3)
	eye.make_current()
	await _page("hail", part)
	fares.board(w)
	fares.clear()
	d = g.edges[to.edge].dir * to.side
	side = Vector2(-d.y, d.x)
	await _pose(to.stop - side * 2.0, d, 60.0)
	_key(KEY_W, true)
	await _ticks(70)
	p = game.player.position
	eye.position = p + Vector3(d.x, 0, d.y) * 1.7 - Vector3(side.x, 0, side.y) * 3.2 + Vector3.UP * 1.7
	eye.look_at(p + Vector3.UP * 1.0)
	await _page("seat", part)
	_key(KEY_W, false)
	await _pose(to.stop, d, 6.0)
	p = game.player.position
	eye.position = p - Vector3(d.x, 0, d.y) * 4.0 - Vector3(side.x, 0, side.y) * 1.6 + Vector3.UP * 2.6
	eye.look_at(p + Vector3(d.x, 0, d.y) * 3.0 + Vector3.UP * 1.0)
	await _page("drop", part)
	GS.drop_passenger(GS.passenger(), "")
	game.cam.make_current()
	eye.queue_free()

## A worn-out bike blowing smoke and veering off its lane.
func _smoking() -> void:
	var eye := Camera3D.new()
	eye.fov = 50.0
	game.world.add_child(eye)
	var at: Dictionary = GS.poi("sh_caugiay")
	var d: Vector2 = GS.graph.edges[at.edge].dir * at.side
	var side := Vector2(-d.y, d.x)
	await _pose(at.stop - side * 2.5, d, 30.0)
	GS.condition = 0.0
	var puffs: CPUParticles3D = game.player._smoke # thicker than on the road, to be seen in a small picture
	puffs.amount = 60
	puffs.gravity.y = 3.0
	puffs.mesh.material.vertex_color_is_srgb = true
	game.player.vel = d * 7.0
	_key(KEY_W, true)
	for i in 90:
		game.player.down = 0.0
		if i < 50: # straight on, then off to the left
			game.player.heading = atan2(d.x, -d.y)
		elif i == 50:
			_key(KEY_A, true)
		await _ticks(1)
	var p: Vector3 = game.player.position
	eye.position = p - Vector3(d.x, 0, d.y) * 5.0 - Vector3(side.x, 0, side.y) * 1.5 + Vector3.UP * 2.4
	eye.look_at(p + Vector3(side.x, 0, side.y) * 0.5 + Vector3.UP * 0.8)
	eye.make_current()
	await _page("smoke", Rect2i(200, 60, 880, 587))
	_key(KEY_A, false)
	_key(KEY_W, false)
	game.cam.make_current()
	eye.queue_free()
	GS.condition = 1.0

func _pose(p: Vector2, d: Vector2, back: float) -> void:
	game.player.place(p - d * back, d)
	GS.minute = 560.0
	game._cam_pos = Vector3.INF
	await _ticks(40)

func _page(tag: String, part: Rect2i) -> void:
	game.hud.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image().get_region(part)
	img.convert(Image.FORMAT_RGB8)
	if part.size != Vector2i(288, 192):
		img.resize(288, 192, Image.INTERPOLATE_LANCZOS)
	img.save_png("res://assets/guide/%s.png" % tag)
	game.hud.visible = game.state == game.RIDE

## How each load rides: the fastest a street corner can be taken with the bars hard over, how long the
## bike is late into it, how far it carries on when they are let go, and the metres to stop from 40 km/h.
func _loads() -> void:
	_busy = true
	game.bot = null # so that the keys count
	var pl: PlayerBike = game.player
	GS.weather.force("sunny")
	var tar: RoadGraph.Edge = GS.graph.streets[0]
	for e in GS.graph.streets:
		if e.type == CityData.AVENUE and e.inner == 0.0 and not e.high and e.length > tar.length:
			tar = e
	var spot: Vector2 = tar.at(tar.length * 0.5, 0.0)
	for id in opt("bikes", "co50,song110").split(","):
		if not GS.owned.has(id):
			GS.owned[id] = GS._new_bike(id)
		GS.bike = id
		for l in [["empty", "", 0, 0.0], ["peach tree", "peach", 5, 13.0], ["Sack of rice", "bulky", 4, 27.0], ["Bicycle", "bulky", 5, 15.0], ["Flat-screen TV", "bulky", 5, 18.0], ["Mini fridge", "bulky", 5, 26.0], ["Sofa chair", "bulky", 6, 24.0], ["Washing machine", "bulky", 8, 48.0], ["Wardrobe", "bulky", 9, 48.0]]:
			if opt("load", l[0]) != l[0]:
				continue
			GS.cargo = []
			if l[1] != "":
				GS.cargo = [GS.make_parcel(l[1], CityData.WAREHOUSES[0])]
				GS.cargo[0].merge({"slots": l[2], "kg": l[3], "frag": 0.0}, true)
				if l[1] == "bulky":
					GS.cargo[0].name = l[0]
			pl.refresh_look()
			var most := 0
			for kmh in range(12, 60, 4):
				if (await _bend(pl, spot, tar.dir, kmh / 3.6))[0]:
					break
				most = kmh
			var out := await _bend(pl, spot, tar.dir, 6.5)
			pl.place(spot, tar.dir)
			Input.action_press("throttle")
			var away := 0
			while pl.vel.length() < 8.33 and away < 1200:
				game.traffic.agents.clear()
				pl.pos = spot
				await _ticks(1)
				away += 1
			Input.action_release("throttle")
			pl.place(spot, tar.dir)
			pl.vel = tar.dir * 11.1
			Input.action_press("brake")
			var n := 0
			while pl.vel.length() > 0.5 and n < 400:
				game.traffic.agents.clear()
				await _ticks(1)
				n += 1
			Input.action_release("brake")
			print("%s, %s: heavy %.2f, corner up to %d km/h, 90 degrees in %.2f s, carries on %.0f degrees, 30 km/h in %.1f s, stops in %.1f m" % [id, l[0], GS.top_heavy(), most, out[1], out[2], away / 60.0, pl.pos.distance_to(spot)])
	get_tree().quit()

## Roadworks, the flyover on Đại Cồ Việt and wet roads. --works --part=0: how they look; 1: traffic past
## them; 2: traffic at the flyover; 3: how far each bike runs on and slides in the rain.
## Special guests: how it looks, what happens to whoever rides through, and whether the traffic copes.
func _convoy() -> void:
	_busy = true
	game.bot = null
	GS.weather.force("sunny", 0.0)
	match int(opt("part", "0")):
		0: await _convoy_seen()
		1: await _convoy_guard()
		8: await _convoy_talk()
		9: _convoy_where()
		_: await _convoy_traffic(int(opt("part", "2")) - 2)
	print("done convoy")
	get_tree().quit()

## Puts you 60 m up a side street from a junction that a convoy will pass: the junction's place along its way, or -1.
func _convoy_at(k: int) -> int:
	var c: Convoy = game.convoy
	var g := GS.graph
	var pl: PlayerBike = game.player
	var left := k
	for n in g.nodes.size():
		if g.node_edges[n].size() < 3:
			continue
		for i in g.node_edges[n]:
			var e := g.edges[i]
			if e.type != CityData.STREET or e.deck or e.length < 45.0 or e.dug or e.inner > 0.0:
				continue
			var out := (g.nodes[e.other(n)] - g.nodes[n]).normalized()
			pl.place(g.nodes[n] + out * 190.0, -out)
			c.clear()
			if not c.plan() or c.way_n[Array(c.way_s).find(c.meet)] != n:
				continue
			if left > 0:
				left -= 1
				break
			var d := minf(e.length - 6.0, 60.0)
			pl.place(g.nodes[n] + out * d - out.orthogonal() * -1.6, -out)
			game._cam_pos = Vector3.INF
			game._iso_focus = Vector2.INF
			GS.minute = 1000.0
			game.traffic.refill()
			await _ticks(2)
			return Array(c.way_s).find(c.meet)
	return -1

## A passenger has something to say about every kind of weather, and about the escort.
func _convoy_talk() -> void:
	var f: Fares = game.fares
	GS.minute = 800.0
	for i in 600:
		if not f.people.is_empty():
			break
		await _ticks(1)
	var w: Fares.Waiting = f.people[0]
	_expect(f.board(w), "somebody gets on")
	var p := GS.passenger()
	p.stop = game.player.pos + Vector2(900, 0)
	for k in ["sunny", "cloudy", "fog", "drizzle", "rain", "thunder", "storm", "typhoon", "sunny"]:
		var was: String = f._sky()
		GS.minute = 800.0
		GS.weather.force(k, 0.0)
		var said := []
		for i in 60 * 5:
			GS.energy = 1.0
			await _ticks(1)
			for s in game.trouble.shouts:
				if not s[1] in said and s[1].begins_with(p.name):
					said.append(s[1])
		_expect(k in f._about(p, 0.0), "%s is on their mind" % k)
		_expect(not said.is_empty(), "%s -> %s: %s" % [was, k, said])
	GS.weather.plan = [[0.0, "cloudy"], [830.0, "storm"]]
	GS.minute = 815.0
	_expect(f._sky() == "brewing", "dark clouds are noticed: " + f._sky())

## How often one can come from wherever you are, and along which avenues.
func _convoy_where() -> void:
	var c: Convoy = game.convoy
	var g := GS.graph
	var got := 0
	var names := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 400:
		var e := g.edges[rng.randi() % g.edges.size()]
		game.player.place(e.at(e.length * 0.5, 1.0), e.dir)
		if c.plan():
			got += 1
			var n: String = g.edges[c.way_e[0]].name
			names[n] = names.get(n, 0) + 1
	_expect(got > 40, "from %d of 400 places: %s" % [got, names])
	c.clear()

func _convoy_seen() -> void:
	var c: Convoy = game.convoy
	var pl: PlayerBike = game.player
	for view in 3:
		game.iso = view == 1
		game._apply_view()
		var k := await _convoy_at(view * 2)
		_expect(k > 0 and c.on(), "a convoy sets out (%s)" % GS.graph.edges[c.way_e[0]].name)
		if k < 0:
			return
		var out := (pl.pos - c.way[k]).normalized()
		game.traffic.agents = game.traffic.agents.filter(func(a): return a.pos.distance_to(pl.pos) > 45.0 or absf(c.locate(a.pos).y) < 9.0)
		pl.place(c.way[k] + out * (GS.graph.node_trim[c.way_n[k]] + 7.0) + out.orthogonal() * 1.6, -out)
		game._cam_pos = Vector3.INF
		if view == 2:
			GS.minute = 1230.0
		var wait := 0.0
		var shot := 0
		var worst := 0.0
		while c.on() and wait < 90.0:
			await _ticks(1)
			wait += 1.0 / 60.0
			GS.energy = 1.0
			for q in c.cars:
				if q.out:
					for a: Traffic.Agent in game.traffic.agents:
						var r: Vector2 = a.pos - q.pos
						var h: Vector2 = Convoy.HALF[q.what] + Vector2(Traffic.HALF_LEN[a.kind], Traffic.HALF_WID[a.kind])
						if absf(r.dot(q.dir)) < h.x - 0.4 and absf(r.dot(q.dir.orthogonal())) < h.y - 0.25 and absf(a.lift - q.lift) < 2.0:
							worst += 1.0 / 60.0
			if shot == 0 and wait > 4.0 or shot == 1 and c.front > c.meet + 6.0 or shot == 2 and c.front > c.meet + 34.0 or shot == 3 and c.front > c.meet + 72.0:
				await _snap("%d_%d" % [view, shot])
				shot += 1
				if shot == 2:
					print("  waited %.0f s" % wait)
		_expect(shot == 4, "it went by")
		_expect(worst < 1.5, "through nobody (%.1f s)" % worst)
		_expect(game.traffic.holds.is_empty() and game.traffic.cleared.is_empty() and not c.on(), "and the road is open again after %.0f s" % wait)
	game.iso = false
	game._apply_view()

func _convoy_guard() -> void:
	var c: Convoy = game.convoy
	var pl: PlayerBike = game.player
	for how in ["ride", "push", "wait", "broke"]:
		var k := await _convoy_at(0)
		if k < 0:
			_expect(false, "a convoy sets out")
			return
		var out := (pl.pos - c.way[k]).normalized()
		await _ticks(200)
		var had := 0 if how == "broke" else 500
		GS.money = had
		GS.bank.savings = 0
		GS.fuel = 0.0 if how == "push" else 1.0
		var fined := c.caught
		pl.place(c.way[k] + out * 22.0 + out.orthogonal() * 1.6, -out)
		if how != "wait":
			Input.action_press("throttle")
		var snap := false
		for i in 60 * 9:
			GS.energy = 1.0
			game.traffic.agents = game.traffic.agents.filter(func(a): return a.pos.distance_to(pl.pos) > 14.0)
			await _ticks(1)
			if c.caught > fined and not snap:
				snap = true
				await _ticks(20)
				await _snap("caught_" + how)
			if snap and c._held <= 0.0:
				break
		Input.action_release("throttle")
		pl.vel = Vector2.ZERO
		await _ticks(4)
		var y := absf(c.locate(pl.pos).y)
		if how == "wait":
			_expect(game.trouble._block < 0.1 and game.trouble.warning != "block", "and is not blocking the road")
			_expect(c.caught == fined and GS.money == had, "whoever waits is left alone")
		else:
			_expect(snap and y > RoadGraph.HALF[2] + 1.0 and not pl.frozen, "%s: sent back to %.1f m from the middle" % [how, y])
			_expect(GS.money == had, "%s: no fine, %d left" % [how, GS.money])
		c.clear()
	GS.fuel = 1.0
	# already on the avenue, right in its way
	var k := await _convoy_at(0)
	var was := c.caught
	c._mine = true
	pl.place(c.at(c.meet - 25.0, 2.2), c.heading(c.meet - 25.0))
	await _ticks(4)
	_expect(c.caught == was, "nobody is moved for having been there")
	for i in 60 * 40:
		GS.energy = 1.0
		await _ticks(1)
		if c.caught > was and c._held <= 0.0:
			break
	_expect(c.caught == was + 1 and c.locate(pl.pos).y > 5.0, "but blocking its lane is, and moved aside")
	for i in 60 * 100:
		GS.energy = 1.0
		await _ticks(1)
		if not c.on():
			break
	_expect(not c.on() and c.caught == was + 1, "then it goes on")
	c.enabled = true
	c._next = 0.0
	GS.minute = 100.0
	await _ticks(30)
	_expect(c.state == Convoy.NONE, "nobody travels at night")
	c.enabled = false

func _convoy_traffic(part: int) -> void:
	var c: Convoy = game.convoy
	for i in 1:
		var k := await _convoy_at(part)
		if k < 0:
			break
		var out: Vector2 = (game.player.pos - c.way[k]).normalized()
		game.player.place(c.way[k] + out * (GS.graph.node_trim[c.way_n[k]] + 5.0) + out.orthogonal() * -9.0, -out)
		var t := 0.0
		var slow := 0.0
		var thru := 0.0
		var jump := 0
		var late := 0.0
		var pinned := {} # --pin: a few in the middle of a turn that cannot move by themselves
		while c.on() and t < 100.0:
			GS.energy = 1.0
			if OS.get_cmdline_user_args().has("--pin"):
				for a: Traffic.Agent in game.traffic.agents:
					var l := c.locate(a.pos)
					if a.turning and pinned.size() < 4 and l.y > 0.8 and l.y < 3.2 and l.x > c.front + 24.0 and absf(a.lift - Terrain.h(a.pos)) < 1.0:
						pinned[a] = a.pos
					if pinned.has(a) and a.flee <= 0.0:
						a.speed = 0.0
						a.back = 0.0
						a.want = 0.0
						a.want_dir = Vector2.ZERO
						a.stuck = 3.0
						a.pos = pinned[a]
					elif pinned.has(a):
						pinned[a] = a.pos
			await _ticks(1)
			t += 1.0 / 60.0
			if c.speed < 3.0:
				slow += 1.0 / 60.0
			for a: Traffic.Agent in game.traffic.agents:
				for q in c.cars:
					if q.out:
						var r: Vector2 = a.pos - q.pos
						var h: Vector2 = Convoy.HALF[q.what] + Vector2(Traffic.HALF_LEN[a.kind], Traffic.HALF_WID[a.kind])
						if absf(r.dot(q.dir)) < h.x - 0.4 and absf(r.dot(q.dir.orthogonal())) < h.y - 0.25 and absf(a.lift - q.lift) < 2.0:
							thru += 1.0 / 60.0
							if fmod(thru, 0.5) < 1.0 / 60.0:
								var le: RoadGraph.Edge = a.edge
								print("  touching: kind %d on %s dug %d, s %.1f of %.1f, lat %.2f half %.1f fwd %s, turning %s, speed %.1f stuck %.1f; car %s at %.1f, lat %.2f, along %.1f, speed %.1f, comes %s" % [a.kind, le.name, le.dug, a.s, le.length, a.lat, le.half, a.fwd, a.turning, a.speed, a.stuck, q.what, t, r.dot(q.dir.orthogonal()), r.dot(q.dir), c.speed, game.traffic.cleared.get(le.id)])
		for w in 60 * 25:
			await _ticks(1)
		for a: Traffic.Agent in game.traffic.agents:
			late = maxf(late, a.stuck)
		if pinned.size():
			_expect(t < 100.0 and thru < 0.5, "%d stuck in a turn: %.0f s, through them %.1f s" % [pinned.size(), t, thru])
			continue
		_expect(t < 95.0 and slow < 12.0 and thru < 1.5, "%s: %.0f s, slow for %.0f s, through others %.1f s, longest wait after %.0f s" % [GS.graph.edges[c.way_e[maxi(k - 1, 0)]].name if c.way_e.size() else "?", t, slow, thru, late])

func _works() -> void:
	_busy = true
	game.bot = null
	match int(opt("part", "0")):
		0: await _works_seen()
		1: await _works_jams()
		2: await _works_deck()
		3: await _works_wet()
	print("done works")
	get_tree().quit()

func _works_seen() -> void:
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	_expect(GS.works.size() >= 5 and GS.works.any(func(w): return w.whole), "%d roadworks today" % GS.works.size())
	_expect(game.roadworks.get_child_count() > GS.works.size(), "and they stand there")
	for i in GS.works.size():
		var w: Dictionary = GS.works[i]
		var e := g.edges[w.edge]
		for view in 2:
			GS.minute = 640.0
			game.iso = view == 1
			game._apply_view()
			game._cam_pos = Vector3.INF
			game._iso_focus = Vector2.INF
			var from := -1.0 if w.whole else -e.pit_side
			var s := 1.0 if w.whole else (e.pit.x - 9.0 if from < 0.0 else e.pit.y + 9.0)
			game.traffic.agents.clear()
			pl.place(e.at(s, -from * 1.6), e.dir * -from)
			await _ticks(40)
			await _snap("%d_%s_%d" % [i, "closed" if w.whole else ["lane", "half", "middle"][w.kind], view])
	var e: RoadGraph.Edge = g.edges[GS.works.filter(func(w): return w.whole)[0].edge]
	game.iso = false
	game._apply_view()
	GS.minute = 1290.0
	pl.place(e.at(0.5, 1.5), e.dir)
	game._cam_pos = Vector3.INF
	await _ticks(60)
	await _snap("closed_night")
	GS.minute = 640.0
	pl.place(e.at(1.0, 1.5), e.dir)
	Input.action_press("throttle")
	await _ticks(150)
	Input.action_release("throttle")
	_expect((pl.pos - e.pa).dot(e.dir) < g.node_trim[e.a] + 2.5, "the boards hold a rider")
	var x := g.explore({"edge": Array(g.node_edges[e.a]).filter(func(i): return i != e.id)[0], "s": 5.0}, 720.0)
	_expect(not Array(x.via).has(e.id), "routes go round")
	pl.place(e.at(1.0, 1.5), -e.dir)
	await _tap(KEY_TAB)
	await _frames(4)
	await _snap("planner")
	await _tap(KEY_TAB)
	game.menus.open("news") if game.menus.has_method("open") else null
	await _frames(4)
	await _snap("paper")

## Counts who gets past, and looks for anyone among the cones or stuck.
func _works_jams() -> void:
	var g := GS.graph
	var pl: PlayerBike = game.player
	for q in [[1, 0], [2, 0], [1, 1], [2, 1], [1, 2], [2, 2]].slice(int(opt("from", "0")), int(opt("to", "6"))):
		var type: int = q[0]
		var kind: int = q[1]
		for d in 14:
			GS.day = 2 + d
			GS.start_day()
			game.roadworks.dress()
			var some := GS.works.filter(func(w): return not w.whole and w.kind == kind and g.edges[w.edge].type == type)
			if some.is_empty():
				continue
			var e: RoadGraph.Edge = g.edges[some[0].edge]
			GS.minute = 1050.0
			GS.weather.force("sunny", 0.0)
			pl.place(e.at(e.pit.x if e.pit_side < 0.0 else e.pit.y, e.pit_side * (e.half + 1.5)), e.dir)
			game.traffic.refill()
			var before := {}
			var passed := 0
			var inside := 0
			var worst := 0.0
			for i in 60 * 50:
				GS.energy = 1.0
				await _ticks(1)
				if i % 6:
					continue
				for a: Traffic.Agent in game.traffic.agents:
					if a.edge != e or a.turning or kind == Roadworks.LANE and a.fwd != (e.pit_side > 0.0):
						continue
					var past := a.s > e.pit.y if a.fwd else a.s < e.pit.x
					if past and before.get(a, true) == false:
						passed += 1
					before[a] = past
					var out: float = a.lat * e.pit_side
					var hw: float = Traffic.HALF_WID[a.kind]
					if a.s > e.pit.x and a.s < e.pit.y and (absf(a.lat) + hw > Roadworks.PIT[type] + 0.05 if kind == 0 else out + hw > -0.25 if kind == 1 else absf(a.lat) - hw < Roadworks.MID[type] + 0.05):
						inside += 1
					worst = maxf(worst, a.stuck)
			_expect(passed >= 5 and inside == 0 and worst < 30.0, ["lane", "half", "middle"][kind] + ", %s (%s): %d get past in 50 s, %d among the cones, longest wait %.0f s, %d%% full" % [e.name, ["", "street", "avenue"][type], passed, inside, worst, roundi(g.congestion(e, 1050.0) * 100)])
			await _snap("jam_%d_%d" % [type, kind])
			break

func _works_deck() -> void:
	var g := GS.graph
	var pl: PlayerBike = game.player
	Roadworks.enabled = false
	GS.start_day()
	GS.weather.force("sunny", 0.0)
	var up: RoadGraph.Edge = g.decks.filter(func(e): return e.name == "Cầu vượt Phố Huế")[0]
	for way in 2: # over it, both ways
		var d := up.dir if way == 0 else -up.dir
		GS.minute = 660.0
		pl.place((up.pa if way == 0 else up.pb) - d * 3.0 + d.orthogonal() * 1.6, d)
		game._cam_pos = Vector3.INF
		Input.action_press("throttle")
		var top := 0.0
		for i in 60 * 14:
			game.traffic.agents.clear()
			await _ticks(1)
			top = maxf(top, pl.lift)
			if i == 130:
				await _snap("ride_%d" % way)
			if (pl.pos - up.pa).dot(d) > (up.length if way == 0 else 0.0) + 3.0:
				break
		Input.action_release("throttle")
		_expect(top > 4.9 and pl.deck < 0 and pl.down <= 0.0, "over the flyover, %.1f m up" % top)
	for x: float in [48.5, 78.0, 110.0]: # and under it, from side to side
		pl.place(Vector2(x, 309.0), Vector2.DOWN)
		pl.vel = Vector2.DOWN * 5.0
		Input.action_press("throttle")
		for i in 260:
			game.traffic.agents.clear()
			await _ticks(1)
			if pl.pos.y > 331.0:
				break
		Input.action_release("throttle")
		_expect(pl.pos.y > 330.0, "there is a way across under it at %.0f" % x)
	GS.minute = 1050.0
	pl.place(Vector2(92, 312), Vector2.LEFT)
	game.traffic.refill()
	var on := {}
	var under := {}
	var crossed := {}
	var worst := 0.0
	for i in 60 * 60:
		GS.energy = 1.0
		await _ticks(1)
		if i % 10:
			continue
		for a: Traffic.Agent in game.traffic.agents:
			if a.edge == up:
				on[a] = true
			elif a.edge.name == "Đại Cồ Việt" and a.pos.x > 40.0 and a.pos.x < 120.0:
				under[a] = true
			elif a.edge.name in ["Phố Huế", "Bạch Mai"] and a.pos.distance_to(Vector2(78, 322)) < 30.0:
				crossed[a] = true
			if a.pos.distance_to(Vector2(80, 322)) < 70.0:
				if a.stuck > worst + 2.0 and a.stuck > 24.0:
					var n: int = a.edge.b if a.fwd else a.edge.a
					print("waits %.0f s at minute %.0f: %s on %s at %s, turning %s, light %d" % [a.stuck, GS.minute, str(a.kind), a.edge.name, a.pos.round(), a.turning, g.signal_state(n, a.edge, game.traffic.clock)])
				worst = maxf(worst, a.stuck)
	_expect(on.size() > 8 and under.size() > 8 and crossed.size() > 8, "in a minute %d ride over it, %d along below and %d across; longest wait %.0f s" % [on.size(), under.size(), crossed.size(), worst])
	await _snap("traffic")
	game.iso = true
	game._apply_view()
	pl.place(Vector2(60, 314), Vector2.RIGHT)
	await _ticks(60)
	await _snap("iso")

func _works_wet() -> void:
	var pl: PlayerBike = game.player
	Roadworks.enabled = false
	GS.start_day()
	var tar: RoadGraph.Edge = GS.graph.edges[GS.graph.locate(Vector2(-20, 322)).edge]
	var spot: Vector2 = tar.at(8.0, 5.0)
	var runs := {}
	for id in ["co50", "song110", "lua125", "gio155"]:
		if not GS.owned.has(id):
			GS.owned[id] = GS._new_bike(id)
		GS.bike = id
		for sky in ["sunny", "rain"]:
			GS.weather.force(sky, 0.0)
			GS.minute = 700.0
			await _ticks(5)
			pl.place(spot, tar.dir)
			pl.vel = tar.dir * 11.1
			Input.action_press("brake")
			for i in 400:
				game.traffic.agents.clear()
				await _ticks(1)
				if pl.vel.length() < 0.5:
					break
			Input.action_release("brake")
			var far := pl.pos.distance_to(spot)
			pl.place(tar.at(tar.length * 0.5), tar.dir)
			var wide := 0.0
			Input.action_press("right")
			for i in 40:
				game.traffic.agents.clear()
				pl.pos = tar.at(tar.length * 0.5)
				var f := pl.forward()
				pl.vel += f * (11.1 - pl.vel.dot(f))
				await _ticks(1)
				wide = maxf(wide, absf(pl.vel.dot(pl.forward().orthogonal())))
			Input.action_release("right")
			runs[id + sky] = [far, wide]
			print("%s, grip %.0f, %s: stops from 40 km/h in %.1f m, slides sideways at %.1f km/h in a bend" % [id, GS.stat("grip"), sky, far, wide * 3.6])
	_expect(runs.co50rain[0] > runs.co50sunny[0] * 1.8 and runs.co50rain[1] > runs.co50sunny[1] * 2.0, "poor tyres slip in the rain")
	_expect(runs.gio155rain[0] < runs.gio155sunny[0] * 1.35 and runs.gio155rain[1] < runs.gio155sunny[1] * 1.6, "good ones hardly")

## A picture of every big thing on the bike: --hauls
func _hauls() -> void:
	_busy = true
	var pl: PlayerBike = game.player
	GS.weather.force("sunny")
	GS.minute = 660.0
	GS.bike = "co50"
	var av := GS.graph.edges[GS.graph.locate(Vector2(-225, 320)).edge]
	pl.place(av.at(av.length * 0.4, 3.0), av.dir)
	for what in GS.HEAVY:
		GS.cargo = [GS.make_parcel("bulky", CityData.WAREHOUSES[0])]
		GS.cargo[0].name = what
		GS.cargo[0].slots = GS.HEAVY[what].slots
		pl.refresh_look()
		pl.place(av.at(av.length * 0.4, 3.0), av.dir)
		game._cam_pos = Vector3.INF
		GS.minute = 660.0
		await _ticks(12)
		await _snap(what.to_lower().replace(" ", "_"))
	# the meter: near nothing straight on, past its mark before the bike goes over, and gone without a load
	_expect(pl.tipping >= 0.0 and pl.tipping < 0.15, "the tip meter is low when riding straight: %.2f" % pl.tipping)
	game.bot = null
	var most := 0.0
	var shown := false
	pl.place(av.at(av.length * 0.4, 0.0), av.dir)
	pl.down = 0.0
	Input.action_press("right")
	for i in 240:
		game.traffic.agents.clear()
		pl.grace = 0.0
		pl.pos = av.at(av.length * 0.4, 0.0)
		pl.vel = pl.forward() * 11.0
		await _ticks(1)
		if pl.down > 0.0:
			break
		most = maxf(most, pl.tipping)
		if most > 0.75 and not shown:
			shown = true
			await _snap("tip_meter")
	Input.action_release("right")
	_expect(pl.down > 0.0 and most > PlayerBike.TIPS_FROM + 0.2, "it fills up before the bike tips over: %.2f" % most)
	GS.cargo.clear()
	pl.down = 0.0
	await _ticks(4)
	_expect(pl.tipping < 0.0, "without a load there is no meter")
	get_tree().quit()

func _bend(pl: PlayerBike, spot: Vector2, dir: Vector2, speed: float) -> Array:
	pl.place(spot, dir)
	pl.down = 0.0
	pl.sway = 0.0
	pl._steer = 0.0
	pl._swing = 0.0
	pl._swung = 0.0
	GS.condition = 1.0
	GS.fuel = 1.0
	GS.energy = 1.0
	var from := pl.heading
	var at := 0.0
	Input.action_press("right")
	for i in 200:
		game.traffic.agents.clear()
		pl.grace = 0.0
		pl.pos = spot
		pl.vel = pl.forward() * speed
		await _ticks(1)
		if pl.down > 0.0:
			break
		if at == 0.0 and angle_difference(from, pl.heading) > PI * 0.5:
			at = i / 60.0
			from = pl.heading
			Input.action_release("right")
		elif at > 0.0 and i / 60.0 > at + 1.2:
			break
	Input.action_release("right")
	return [pl.down > 0.0, at, rad_to_deg(angle_difference(from, pl.heading))]

## Rails and hacked lights, the dark before the rain and lightning, heavy things: --extras, --part=0, 1 or 2
func _extras() -> void:
	match opt("part", "0"):
		"0": await _rails_and_lights()
		"1": await _dark_and_lightning()
		"2": await _heavy_things()
		"3": await _building_sites()
		"4": await _phones_and_bolts()
		"5": await _in_the_barn()
		"6": await _at_the_desk()
		"7": await _hot_and_dusty()
	get_tree().quit()

## Extreme heat and bad air: how they look, the meters, shade, a glass of trà đá and the masks.
func _hot_and_dusty() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	Roadworks.enabled = false
	var pl: PlayerBike = game.player
	var g := GS.graph
	var x := GS.exposure
	var sunny: RoadGraph.Edge
	var leafy := Vector2.INF
	var under: RoadGraph.Edge
	for e in g.streets:
		if e.type == 0 or e.deck or e.length < 60.0:
			continue
		for s in range(20, int(e.length) - 20, 4):
			var p := e.at(s, e.half - 1.6)
			if not leafy.is_finite() and e.type == 2 and GS.city.under_leaves(p):
				leafy = p
				under = e
		if sunny == null and e.type == 2 and not GS.city.under_leaves(e.at(e.length * 0.5, 2.5)):
			sunny = e
	GS.weather.force("heat", 0.0)
	GS.minute = 720.0
	x.clear()
	await _pose(sunny.at(sunny.length * 0.5, 2.5), sunny.dir, 0.0)
	await _ticks(240)
	_expect(x.heat > 0.01 and not x.shaded, "in the sun it gets hot (%.3f)" % x.heat)
	x.heat = 0.6
	await _ticks(30)
	await _snap("sun")
	await _pose(leafy, under.dir, 0.0)
	await _ticks(60)
	_expect(x.shaded, "under a tree is shade")
	var was := x.heat
	await _ticks(120)
	_expect(x.heat < was, "and there you cool down")
	await _snap("shade")
	var alley: RoadGraph.Edge = g.streets.filter(func(e): return e.type == 0 and e.length > 40.0 and not GS.city.in_the_open(e.at(e.length * 0.5)) and not GS.city.under_leaves(e.at(e.length * 0.5)))[0]
	await _pose(alley.at(alley.length * 0.5), alley.dir, 0.0)
	await _ticks(60)
	_expect(x.shaded, "and so is an alley")
	var below := 0
	for d in g.decks:
		if not d.under and not d.bridge:
			for e in g.streets:
				if not e.deck and e.type > 0:
					var mid := (d.pa + d.pb) * 0.5
					if Geometry2D.get_closest_point_to_segment(mid, e.pa, e.pb).distance_to(mid) < 1.0:
						pl.place(mid, e.dir)
						await _ticks(3)
						below += int(Exposure.in_shade(pl))
						break
	_expect(below > 0, "and below %d flyovers" % below)
	x.heat = 1.0
	GS.money = 500
	var tea: Array = GS.city.stall_spots.filter(func(q): return q[2] == "tra_da" and g.edges[q[3]].type > 0 and not GS.city.shut.has(q[0]))[0]
	var e2 := g.edges[tea[3]]
	var side := signf((tea[0] - e2.pa).dot(e2.right))
	await _pose(e2.at((tea[0] - e2.pa).dot(e2.dir), (tea[0] - e2.pa).dot(e2.right) - 2.4 * side), e2.dir * side, 0.0)
	await _ticks(20)
	x.heat = 1.0
	_expect(x.shaded, "a tea stall's parasol gives shade")
	await _snap("full")
	await _tap(KEY_F)
	await _ticks(150)
	_expect(x.heat < 0.55, "trà đá cools you down (%.2f)" % x.heat)
	await _snap("tea")
	# who pays what for the same ride
	var ride: Fares.Waiting = game.fares.on_offer()[0]
	var nervous: int = game.fares.add(ride.spot, ride.to, "careful").fee
	var hurried: int = game.fares.add(ride.spot, ride.to, "hurry").fee
	_expect(absi(nervous - roundi(hurried * 1.15)) <= 1, "nervous passengers pay more: %d, others %d" % [nervous, hurried])
	# rain
	GS.weather.force("storm", 0.0)
	x.clear()
	x.soak = 0.5
	await _ticks(120)
	_expect(x.sheltered and x.soak < 0.5, "the parasol keeps the rain off as well")
	await _pose(sunny.at(sunny.length * 0.5, 2.5), sunny.dir, 0.0)
	await _ticks(20)
	var damp := x.soak
	await _ticks(120)
	_expect(x.soak > damp, "out in it you get wet (%.3f, %.3f)" % [damp, x.soak])
	x.soak = 0.7
	await _ticks(20)
	await _snap("wet")
	x.soak = 0.995
	await _ticks(60)
	_expect(game.hud.toasts.any(func(t): return t[0].begins_with("Soaked!")), "and it says when you are wet through")
	await _snap("soaked")
	var bare: String = GS.worn.clothes
	GS.worn.clothes = "poncho"
	pl.refresh_look()
	await _ticks(120)
	_expect(x.soak < 1.0, "a poncho keeps it off")
	await _snap("poncho")
	GS.worn.clothes = bare
	pl.refresh_look()
	GS.weather.force("smog", 0.0)
	x.clear()
	await _pose(sunny.at(sunny.length * 0.5, 2.5), sunny.dir, 0.0)
	await _ticks(240)
	_expect(x.smog > 0.01 and x.heat == 0.0, "bad air adds up (%.3f)" % x.smog)
	x.smog = 0.7
	await _snap("smog")
	x.smog = 1.0
	x.heat = 0.4
	await _snap("both")
	for view in 2:
		for sky in ["heat", "smog"]:
			for hour in [720.0, 1010.0, 1320.0]:
				if sky == "heat" and hour > 1200.0:
					continue
				GS.weather.force(sky, 0.0)
				GS.minute = hour
				game.iso = view == 1
				game._apply_view()
				await _pose(Vector2(22, -40), Vector2(0, -1), 0.0)
				GS.minute = hour
				await _ticks(20)
				await _snap("%s_%d_%d" % [sky, hour, view])
	game.iso = false
	game._apply_view()
	GS.weather.force("sunny", 0.0)
	GS.minute = 660.0
	for id in ["", "cloth", "ninja", "carbon", "gas"]:
		GS.worn.mask = id
		GS.worn.hat = "non_la" if id == "ninja" else "helmet" if id == "carbon" else ""
		pl.refresh_look()
		pl.pushing = id == "gas"
		await _pose(Vector2(22, -40), Vector2(0, -1), 0.0)
		await _ticks(4)
		var at: Vector3 = pl.position
		for a in [0.5, 2.5]:
			game.set_process(false)
			game.cam.position = at + Vector3(sin(a) * 2.4, 2.1, -cos(a) * 2.4)
			game.cam.look_at(at + Vector3(0, 1.35, 0))
			await _frames(2)
			await _snap("mask_%s_%d" % [id, int(a)])
			game.set_process(true)
	pl.pushing = false
	var shown := {}
	for d in range(3, 60):
		if shown.size() < 2 and (Weather.heat_on(d) or Weather.smog_on(d)):
			GS.day = d
			GS.start_day()
			print("day %d: %s" % [d, GS.news.lead()])
			if Weather.breaks(d) and not shown.has(Weather.heat_on(d)): # rain puts an end to it
				shown[Weather.heat_on(d)] = true
				var ends: float = GS.weather.plan.filter(func(q): return q[1] in ["thunder", "rain"])[0][0]
				for when in [-90.0, -15.0, 20.0]:
					await _pose(sunny.at(sunny.length * 0.5, 2.5), sunny.dir, 0.0)
					GS.minute = ends + when
					await _ticks(2)
					x.clear()
					x.smog = 0.8
					x.heat = 0.8
					await _ticks(150)
					await _snap("day%d_%d" % [d, int(when)])
				_expect(x.smog < 0.78 and x.heat < 0.78, "rain on day %d washes it away (%.2f, %.2f)" % [d, x.smog, x.heat])
	for id in ["cloth", "ninja", "carbon", "gas"]:
		GS.gear[id] = true

func _rails_and_lights() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	Roadworks.enabled = false
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	GS.minute = 660.0
	# the railway
	var road: RoadGraph.Edge = g.edges[g.locate(Vector2(-190, 322)).edge]
	var most := [0.0, 0.0]
	for on in 2:
		pl.place(Vector2(-158 if on else -230, 60 if on else 322), Vector2.UP if on else road.dir)
		for i in 90:
			game.traffic.agents.clear()
			pl.pos = Train.at(700.0 + i * 0.1) if on else road.at(road.length * 0.3 + i * 0.1, 2.0)
			pl.vel = pl.forward() * 6.0
			await _ticks(1)
			most[on] = maxf(most[on], pl._hop)
	_expect(most[1] > 0.025 and most[0] < 0.002, "bumpy on the rails, smooth beside them: %s" % [most])
	pl.vel = Vector2.ZERO
	await _ticks(60)
	_expect(absf(pl._hop) < 0.004 and pl.down <= 0.0, "and it settles again")
	# on a smooth street nothing shakes, whatever has hit you and however damaged the bike
	for shape in [1.0, 0.4, 0.22, 0.05]:
		GS.condition = shape
		for from in ["racer", "rails"]:
			pl.place(road.at(road.length * 0.3, 2.0), road.dir)
			if from == "rails":
				pl._hop_v = 1.4
			else:
				pl.struck(road.right)
			var span := [INF, -INF, INF, -INF]
			for i in 120:
				game.traffic.agents.clear()
				pl.pos = road.at(road.length * 0.3 + i * 0.1, 2.0)
				pl.heading = atan2(road.dir.x, -road.dir.y)
				pl.vel = pl.forward() * 9.0
				await _ticks(1)
				if i > 45:
					var t := pl._tilt.position.y
					span = [minf(span[0], t), maxf(span[1], t), minf(span[2], pl._tilt.rotation.x), maxf(span[3], pl._tilt.rotation.x)]
			_expect(span[1] - span[0] < 0.006 and span[3] - span[2] < 0.012, "no shaking left after the %s at %d%% (%.4f m, %.4f)" % [from, shape * 100, span[1] - span[0], span[3] - span[2]])
	GS.condition = 1.0
	# lights
	GS.gear["pro"] = true
	var tries := [0, 0]
	var beeps := [0, 0, 0] # heard without the phone, heard with it, and how many lights were not green yet
	for phone in 2:
		GS.worn.phone = "pro" if phone else ""
		var seen := 0
		for n: int in g.signals:
			var e: RoadGraph.Edge = null
			for i in g.node_edges[n]:
				if g.edges[i].type == CityData.AVENUE and g.edges[i].length > 70.0 and not g.edges[i].deck and not g.edges[i].shut and g.edges[i].inner == 0.0:
					e = g.edges[i]
			if e == null or seen >= 12:
				continue
			seen += 1
			var fwd := e.b == n
			pl.place(e.at(e.length - 50.0 if fwd else 50.0, 3.0 if fwd else -3.0), e.dir if fwd else -e.dir)
			var beep := false
			for i in 150:
				game.traffic.agents.clear()
				await _ticks(1)
				if i == 1 and phone and g.signal_state(n, e, game.traffic.clock) != 0:
					beeps[2] += 1
				beep = beep or Sfx._pool.any(func(p): return p.playing and p.stream == Sfx._bank.get("hack"))
			beeps[phone] += int(beep)
			if g.signal_state(n, e, game.traffic.clock) == 0:
				tries[phone] += 1
			if phone:
				var clash := Array(g.node_edges[n]).any(func(i): return absf(g.edges[i].dir.dot(g.signals[n])) > 0.7 != (absf(e.dir.dot(g.signals[n])) > 0.7) and g.signal_state(n, g.edges[i], game.traffic.clock) != 2)
				_expect(not clash, "and the other roads wait at %s" % e.name)
				if seen == 3:
					game._cam_pos = Vector3.INF
					await _snap("green")
	_expect(tries[1] == 12 and tries[0] < 11, "green for the hacker's phone %d of 12 times, without it %d" % [tries[1], tries[0]])
	_expect(beeps[0] == 0 and beeps[2] > 2 and absi(beeps[1] - beeps[2]) <= 1, "it beeps when a light turns: %d without the phone, %d with it, %d lights were not green" % beeps)
	GS.worn.phone = ""
	pl.place(road.at(road.length * 0.3, 2.0), road.dir)
	await _ticks(240)
	_expect(g.hacked.is_empty(), "the lights go back to normal")

func _building_sites() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	GS.weather.force("sunny", 0.0)
	var pl: PlayerBike = game.player
	var big: Array = game.city.sites.filter(func(q): return q.big)
	var small: Array = game.city.sites.filter(func(q): return not q.big)
	for i in 8:
		var q: Dictionary = big[(i * big.size()) / 4] if i < 4 else small[(i - 4) * small.size() / 4]
		var at: Vector2 = q.c + q.out * (q.depth * 0.5 + (7.0 if q.big else 4.0)) - q.along * (24.0 if q.big else 9.0)
		pl.place(at, (q.along - q.out * 0.12).normalized())
		game._cam_pos = Vector3.INF
		GS.minute = 1230.0 if i == 1 else 640.0
		await _ticks(14)
		if q.big:
			var eye: Camera3D = game.cam
			game.set_process(false)
			eye.global_position = Vector3(at.x, 9.0, at.y) + Vector3(q.out.x, 0, q.out.y) * 20.0
			eye.look_at(Vector3(q.c.x, 16.0, q.c.y))
			await _ticks(3)
		await _snap("site_%d" % i)
		game.set_process(true)
	game.iso = true
	game._apply_view()
	for q in [big[0], small[0]]:
		pl.place(q.c + q.out * (q.depth * 0.5 + 5.0), q.along)
		game._cam_pos = Vector3.INF
		await _ticks(30)
		await _snap("site_iso")

## Every page of the Company tab, clicked.
func _at_the_desk() -> void:
	_busy = true
	game.bot = null
	if opt("height", "") != "":
		Touch.mode = 1
		get_window().size = Vector2i(412, int(opt("height", "")))
		await _frames(20)
	GS.money = 60000
	GS.company.register("Hanoi Rush", Color("4a8fd8"))
	GS.minute = 840.0
	await _fill_company()
	var c := GS.company
	game.open_planner()
	game.planner.show_tab(1)
	await _frames(5)
	var desk: CompanyScreen = game.planner.desk
	for p in CompanyScreen.PAGES:
		await _desk(p)
		await _frames(3)
		await _snap("desk_" + p)
	await _desk("Today")
	_expect(desk._now, "today's report")
	await _snap("desk_today")
	await _desk("Contracts")
	var n := c.contracts.size()
	await _desk("Sign")
	_expect(c.contracts.size() == n + 1, "a click signs")
	await _desk("End")
	await _desk("End")
	_expect(c.contracts.size() == n, "two clicks end one")
	for p in c.riders().slice(0, 4):
		await _desk("Team")
		await _desk("Card " + p.name)
		await _snap("desk_card")
	var out: Array = c.riders().filter(func(p): return c.idle(p) == "" and desk._where(p).is_finite())
	_expect(out.size() >= 3, "%d riders on the map" % out.size())
	desk.who = null
	desk.map.focus = desk._where(out[0])
	desk.queue_redraw()
	await _frames(3)
	var at: Vector2 = desk.map.to_map(desk._where(out[0])).floor()
	await _mouse(at, true, true)
	await _frames(10)
	_expect(desk.who != null and desk.page == CompanyScreen.TEAM, "a click on the map opens their card")
	await _snap("desk_map")
	var was := GS.minute
	var from: Vector2 = desk._where(out[0])
	for i in 60:
		GS.advance(1.0)
	_expect(desk._where(out[0]).distance_to(from) > 5.0, "they get about: %.0f m in an hour" % desk._where(out[0]).distance_to(from))
	await _snap("desk_later")
	await _desk("Back")
	await _desk("Hire")
	for p in c.applicants.slice(0, 3):
		await _desk("Card " + p.name)
		await _snap("desk_new")
		await _desk("Back")

## The farmhouse that keeps every bike, across the river.
func _in_the_barn() -> void:
	_busy = true
	game.bot = null
	var pl: PlayerBike = game.player
	GS.weather.force("sunny", 0.0)
	GS.minute = 640.0
	GS.condition = 0.7
	if opt("height", "") != "":
		Touch.mode = 1
		get_window().size = Vector2i(412, int(opt("height", "")))
		await _frames(20)
	var gate: Dictionary = GS.city.addresses.filter(func(a): return a.label == "1 Ngõ Vườn Ổi")[0]
	pl.place(gate.stop, -gate.out)
	await _ticks(20)
	_expect(not game.at_barn(), "nothing to see from the lane")
	Input.action_press("throttle", 0.5)
	for i in 400:
		await _ticks(1)
		if game.at_barn() and pl.pos.distance_to(game.BARN.yard) < 3.5:
			break
	Input.action_release("throttle")
	Input.action_press("brake")
	for i in 90:
		await _ticks(1)
		if pl.vel.length() < 0.5:
			break
	Input.action_release("brake")
	await _ticks(10)
	_expect(game.at_barn() and game.hud.prompt == "[F] Go in", "you can ride into the yard: %s" % game.hud.prompt)
	_expect(not game.city.pois.any(func(p): return p.stop.distance_to(game.BARN.yard) < 15.0), "and it is on no map")
	await _snap("barn_yard")
	var dents: float = GS.condition
	await _tap(KEY_F)
	await _ticks(20)
	_expect(game.shop.visible and game.shop.barn, "the barn opens")
	game.shop._look_at("gio155")
	await _ticks(5)
	await _snap("barn")
	var purse: int = GS.money
	game.shop._try()
	await _ticks(5)
	_expect(GS.bike == "gio155" and GS.trial == "gio155" and GS.money == purse, "a free ride on the best of them")
	await _snap("barn_riding")
	game.shop.close()
	await _ticks(20)
	await _snap("barn_out")
	game.open_shop()
	await _ticks(5)
	await _snap("garage_trial")
	game.shop._look_at("co50")
	await _ticks(3)
	game.shop._ride()
	_expect(GS.bike == "co50" and GS.trial == "" and is_equal_approx(GS.condition, dents), "back on your own in a garage")
	game.shop.close()
	game.open_shop(true)
	game.shop._look_at("trau150")
	game.shop._try()
	game.shop.close()
	await _ticks(5)
	game._shift_over()
	await _ticks(5)
	_expect(GS.bike == "co50" and GS.owned.size() == 1, "or after the night")

func _phones_and_bolts() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	var av: RoadGraph.Edge = g.edges[g.locate(Vector2(-20, 322)).edge]
	pl.place(av.at(av.length * 0.4, 3.0), av.dir)
	for id in PixelUI.CASES:
		if id != "" and not Gear.ITEMS.has(id): # out of the shops
			continue
		if id != "":
			GS.gear[id] = true
		GS.worn.phone = id
		GS.minute = 640.0
		await _ticks(20)
		await _snap("phone_" + (id if id != "" else "old"))
	GS.worn.phone = ""
	GS.test_ride("dien") # a bolt on the dashboard instead of a pump
	await _ticks(20)
	_expect(GS.electric(), "on the electric bike")
	await _snap("electric")
	GS.end_trial()
	GS.weather.force("thunder", 0.0)
	var field: Vector2 = game.city.fields.filter(func(f): return game.city.in_the_open(f[0]))[0][0]
	for i in 2:
		pl.place(field if i else av.at(av.length * 0.4, 3.0), Vector2.UP)
		game._cam_pos = Vector3.INF
		GS.condition = 1.0
		GS.minute = 700.0
		await _ticks(110)
		_expect(game._in_reach(), "lightning can find the rider here")
		game.strike()
		await _ticks(3)
		_expect(GS.condition < 0.65 and GS.condition > 0.25 and pl.down > 0.0, "struck: %.2f of the bike left" % GS.condition)
		_expect(not game._in_reach(), "never twice in a row")
		await _snap("struck_%d" % i)
		await _ticks(240)

func _dark_and_lightning() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	var pl: PlayerBike = game.player
	var g := GS.graph
	var av: RoadGraph.Edge = g.edges[g.locate(Vector2(-20, 322)).edge]
	pl.place(av.at(av.length * 0.4, 3.0), av.dir)
	for t in [0.0, 0.5, 1.0]:
		for m in [760.0, 800.0, 826.0]:
			GS.weather.plan = [[0.0, "cloudy"], [830.0, "thunder"], [1000.0, "cloudy"]]
			GS.weather.tone = t
			for i in 20:
				GS.minute = m
				await _ticks(1)
			await _snap("dark_%d_%d" % [roundi(t * 10), int(m)])
	GS.weather.force("thunder", 0.0)
	for iso in [false, true]:
		game.iso = iso
		game._apply_view()
		game._cam_pos = Vector3.INF
		for i in 60:
			GS.minute = 700.0
			await _ticks(1)
		game._bolt = 0.0
		await _ticks(6)
		_expect(game._strike.visible, "lightning strikes")
		await _snap("lightning_%s" % ("iso" if iso else "street"))
	await _ticks(60)
	_expect(not game._strike.visible, "and is gone")
	GS.toast.emit("How long can this be read?", GS.INFO)
	await _ticks(300)
	_expect(game.hud.toasts.any(func(t): return "How long" in t[0]), "messages stay for five seconds and more")
	await _ticks(120)
	_expect(not game.hud.toasts.any(func(t): return "How long" in t[0]), "but not for ever")

func _heavy_things() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	var pl: PlayerBike = game.player
	var g := GS.graph
	var av: RoadGraph.Edge = g.edges[g.locate(Vector2(-20, 322)).edge]
	game.iso = false
	game._apply_view()
	GS.weather.force("sunny", 0.0)
	GS.owned["trau150"] = GS._new_bike("trau150")
	GS.bike = "trau150"
	for what in ["Cement bags", "Family altar", "Double fridge", "Stone lions", "Upright piano", "Steel safe", "Truck engine"]:
		GS.cargo = [GS.make_parcel("bulky", CityData.WAREHOUSES[0])]
		GS.cargo[0].name = what
		GS.cargo[0].slots = GS.HEAVY[what].slots
		pl.refresh_look()
		pl.place(av.at(av.length * 0.4, 3.0), av.dir)
		game._cam_pos = Vector3.INF
		GS.minute = 660.0
		await _ticks(12)
		await _snap(what.to_lower().replace(" ", "_"))

## The same places in the standard look and cel-shaded: --looks
func _looks() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	var pl: PlayerBike = game.player
	var plain: Shader = load("res://shaders/prop.gdshader")
	var code := plain.code
	if OS.get_cmdline_user_args().has("--flip") or OS.get_cmdline_user_args().has("--noflip"): # over and over, in a storm: does it hold?
		var flip := OS.get_cmdline_user_args().has("--flip")
		var from := Time.get_ticks_msec()
		var times := 0
		GS.weather.force("storm", 0.0)
		while Time.get_ticks_msec() - from < 60000:
			var at: RoadGraph.Edge = GS.graph.edges[(times * 37) % GS.graph.edges.size()]
			if times % 6 == 0:
				pl.place(at.at(at.length * 0.4, at.half * 0.5), at.dir)
				pl.grace = 99.0
				game.traffic.refill()
			times += 1
			if flip:
				Cel.turn(not Cel.on, game.env)
			await _frames(4)
		_expect(true, "%s %d times in a storm" % ["switched" if flip else "moved on", times])
		Cel.turn(false, game.env)
		get_tree().quit()
		return
	for q in [["street", Vector2(-20, 322), false, 620.0, "sunny"], ["lake", Vector2(22, -40), false, 1000.0, "sunny"], ["above", Vector2(-20, 322), true, 660.0, "sunny"],
			["night", Vector2(-20, 322), false, 1260.0, "sunny"], ["rain", Vector2(22, -40), false, 700.0, "storm"], ["alley", Vector2(60, -150), true, 960.0, "sunny"],
			["causeway", Vector2(-287, -448), true, 600.0, "sunny"], ["causeway_low", Vector2(-287, -448), false, 600.0, "sunny"]]:
		GS.weather.force(q[4], 0.0)
		GS.minute = q[3]
		game.iso = q[2]
		game.still = false
		game._apply_view()
		var e: RoadGraph.Edge = GS.graph.edges[GS.graph.locate(q[1]).edge]
		pl.place(e.at(e.length * 0.4, e.half * 0.5), e.dir)
		pl.frozen = true
		pl.grace = 99.0
		game.traffic.refill()
		await _ticks(70)
		for cel in [false, true]:
			Cel.turn(cel, game.env)
			await _frames(3)
			await _snap("%s_%s" % [q[0], "cel" if cel else "standard"])
		_expect(Models.prop_material().shader != plain and Cel._dressed.size() > 8 and Cel._dressed.all(func(d): return d[0].get_ref() == null or "#define CEL" in d[0].get_ref().shader.code), "%s: everything wears the other shaders" % q[0])
		Cel.turn(false, game.env)
		_expect(Models.prop_material().shader == plain and plain.code == code and Cel._dressed.all(func(d): return d[0].get_ref() == null or not "#define CEL" in d[0].get_ref().shader.code) and not game.env.adjustment_enabled, "and put back exactly as they were")
	pl.frozen = false
	await _tap(KEY_ESCAPE)
	game.menus.turn_to("settings")
	await _within(game.menus, "settings")
	await _press_on("Graphics")
	_expect(Cel.on, "Settings turns it on")
	await _snap("settings_cel")
	await _press_on("Graphics")
	_expect(not Cel.on, "and off")
	get_tree().quit()

## How each bike turns, bare and loaded, and who is out in which weather: --handling, --part=0 the bikes, 1 the street
## The taxi and the mini truck: bought, looked at, driven, squeezed into the alleys.
func _drive() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	Roadworks.enabled = false
	GS.weather.force("sunny", 0.0)
	var pl: PlayerBike = game.player
	GS.money = 30000
	GS.minute = 660.0
	game.open_shop()
	await _frames(4)
	for id in ["taxi", "truck"]:
		game.shop._look_at(id)
		await _frames(4)
		await _snap("sale_" + id)
		await _mouse(game.shop.labels["Buy " + GS.cash(GS.BIKES[id].price)].get_center(), true, true)
		_expect(GS.bike == id and GS.has_bike(id), "bought the " + id)
		await _frames(4)
		await _snap("mine_" + id)
	game.shop.close()
	_expect(GS.money == 30000 - 12500, "for the price on the button")
	# how many of the alleys' front doors a car can be driven to
	var tight := {}
	for ways in [1.0, 2.6]: # as wide as a car, and with the metre a bike leaves on each side
		tight[ways] = 0
	var all := 0
	var shut := {}
	var names := {}
	for e in GS.graph.edges:
		if e.type != 0 or e.deck or e.length < 4.0:
			continue
		all += 1
		var s := 0.0
		while s < e.length:
			var open := false
			for lat in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2]:
				if not GS.city.solid.overlaps(e.at(s, lat), e.way(s) if e.has_method("way") else e.dir, Vector2(1.85, 0.8)):
					open = true
					break
			if not open:
				shut[e.id] = s
				names[e.name] = names.get(e.name, 0) + 1
				break
			s += 0.7
	print("alleys a car does not fit through: %d of %d: %s" % [shut.size(), all, names])
	var far := 0
	var doors := 0
	for a in GS.city.addresses:
		if GS.graph.edges[a.edge].type == 0:
			doors += 1
			far += int(shut.has(a.edge))
	print("front doors on those: %d of %d" % [far, doors])
	# from where a car can get to, every door is near enough to walk
	var been := {}
	var todo: Array = []
	for w in GS.graph.edges:
		if w.type > 0:
			for n in [w.a, w.b]:
				if not been.has(n):
					been[n] = true
					todo.append(n)
	while not todo.is_empty():
		var n: int = todo.pop_back()
		for ei in GS.graph.node_edges[n]:
			var w: RoadGraph.Edge = GS.graph.edges[ei]
			if not shut.has(ei) and not been.has(w.other(n)):
				been[w.other(n)] = true
				todo.append(w.other(n))
	var worst := 0.0
	var lost := 0
	for a in GS.city.addresses:
		var w: RoadGraph.Edge = GS.graph.edges[a.edge]
		if w.type > 0 or not shut.has(w.id) and (been.has(w.a) or been.has(w.b)):
			continue
		var walk := INF
		for end in [w.a, w.b]:
			if not been.has(end):
				continue
			var from: Vector2 = GS.graph.nodes[end]
			walk = minf(walk, a.stop.distance_to(from))
			var s := 0.0
			while s < w.length: # as far in as it fits
				var p := w.at(s if end == w.a else w.length - s, 0.0)
				var fits := false
				for lat in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2]:
					fits = fits or not GS.city.solid.overlaps(p + w.right * lat, w.dir, Vector2(1.85, 0.8))
				if not fits:
					break
				walk = minf(walk, a.stop.distance_to(p))
				s += 0.7
		worst = maxf(worst, walk)
		if walk > PlayerBike.ON_FOOT:
			lost += 1
			print("  too far: %s, %.0f m (%s)" % [a.label, walk, w.name])
	_expect(lost == 0, "every door can be reached from a car, on foot for %.0f m at most" % worst)
	var e: RoadGraph.Edge = GS.graph.edges[GS.graph.locate(Vector2(-20, 322)).edge]
	for id in ["taxi", "truck"]:
		GS.ride_bike(id)
		GS.cargo = []
		pl.refresh_look()
		pl.place(e.at(20.0, 3.0), e.dir)
		pl.grace = 0.0
		_expect(pl.four and not pl._rider.visible and pl._wheels[3].visible and not pl._front.visible, id + ": four wheels, and nobody on the roof")
		await _frames(50)
		await _snap(id)
		GS.exposure.soak = 0.5
		GS.exposure.heat = 0.5
		GS.weather.force("storm", 0.0)
		GS.exposure.step(pl, 0.1)
		GS.minute += 1.0
		GS.exposure.step(pl, 0.3)
		_expect(GS.exposure.soak < 0.5 and GS.exposure.heat < 0.5, id + ": dry and cool inside")
		GS.weather.force("sunny", 0.0)
		# round and round at 25 km/h on open ground, without tipping over
		var open := CollisionGrid.new()
		var solid := pl.solid
		pl.solid = open
		pl.set_physics_process(false)
		var flock: Array = game.traffic.agents.duplicate()
		game.traffic.agents.clear()
		game.traffic._hash.clear()
		game.process_mode = Node.PROCESS_MODE_DISABLED
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for i in 400:
			pl.in_steer = 1.0
			pl.in_throttle = 1.0 if pl.vel.length() < 7.0 else 0.0
			pl.in_brake = 0.0
			pl.step(1.0 / 60.0)
			if i > 120:
				lo = lo.min(pl.pos)
				hi = hi.max(pl.pos)
		_expect(pl.down <= 0.0 and pl.sway == 0.0, "%s: never tips over" % id)
		print("%s: turns in a circle %.1f m across" % [id, maxf(hi.x - lo.x, hi.y - lo.y)])
		# into a wall
		open.add(Vector2(0, -30), Vector2.RIGHT, Vector2(30, 1))
		for q in [[6.0, false], [16.0, true]]:
			pl.place(Vector2(0, -20), Vector2.UP)
			pl.vel = Vector2.UP * q[0]
			pl.grace = 0.0
			GS.condition = 1.0
			pl.in_steer = 0.0
			pl.in_throttle = 0.0
			pl.in_brake = 0.0
			var hurt := false
			var nose := INF
			for i in 200:
				pl.step(1.0 / 60.0)
				hurt = hurt or pl.down > 0.0
				nose = minf(nose, pl.pos.y)
			_expect(hurt == q[1] and GS.condition < 1.0 and nose > -27.5, "%s: %d km/h into a wall, %s (bike at %d%%, nose %.2f m off)" % [id, roundi(q[0] * 3.6), "a crash" if q[1] else "a dent", roundi(GS.condition * 100.0), nose + 29.0 - 1.83])
		# slantwise: it scrapes along and straightens up
		pl.place(Vector2(-15, -26.5), Vector2(1, -0.35).normalized())
		pl.vel = pl.forward() * 6.0
		for i in 90:
			pl.in_throttle = 0.6
			pl.step(1.0 / 60.0)
		_expect(pl.pos.x > -9.0 and absf(pl.forward().y) < 0.3, "%s: scrapes along a wall, %.1f m on, nose %.2f" % [id, pl.pos.x + 15.0, pl.forward().y])
		GS.condition = 1.0
		pl.solid = solid
		game.traffic.agents = flock
		game.process_mode = Node.PROCESS_MODE_INHERIT
		pl.set_physics_process(true)
		pl.place(e.at(20.0, 3.0), e.dir)
		# kicked by someone angry: a dent, but you drive on
		pl.grace = 0.0
		pl.struck(Vector2.RIGHT)
		_expect(pl.down <= 0.0 and GS.condition < 1.0, id + ": a kick dents the door")
		GS.condition = 1.0
		# loaded
		for i in 3:
			GS.cargo.append(GS.make_parcel("bulky", CityData.WAREHOUSES[0]))
		GS.cargo_changed.emit()
		pl.refresh_look()
		await _frames(50)
		await _snap(id + "_loaded")
		GS.cargo = []
		for i in 10:
			GS.cargo.append(GS.make_parcel("parcel", CityData.WAREHOUSES[0]))
		while GS.used() > GS.capacity():
			GS.cargo.pop_back()
		GS.cargo_changed.emit()
		pl.refresh_look()
		game.set_view(true) if game.has_method("set_view") else null
		await _frames(40)
		await _snap(id + "_parcels")
		GS.cargo = []
		GS.cargo_changed.emit()
	_squeeze()
	# what a passenger pays
	var pays := {}
	for id in ["co50", "taxi"]:
		GS.ride_bike(id)
		GS.take_passenger("An", "careful", 0, GS.city.addresses[5], 100, 30.0, 1.0, "", [], "")
		var m := GS.money
		var p := GS.passenger()
		p.fun = 0.0
		GS.streak = 0
		GS.deliver(p)
		pays[id] = GS.money - m
	_expect(pays.taxi >= pays.co50 * 1.38 and pays.taxi <= pays.co50 * 1.42, "a passenger pays 40%% more in a taxi: %s" % pays)
	# an alley, if it fits
	GS.ride_bike("truck")
	var lane: RoadGraph.Edge = null
	for q in GS.graph.edges:
		if q.type == 0 and not shut.has(q.id) and not q.rail and not q.deck and q.length > 40.0 and q.name.begins_with("Ngõ"):
			lane = q
			break
	pl.place(lane.at(12.0, 0.0), lane.dir)
	pl.refresh_look()
	await _frames(40)
	await _snap("truck_alley")
	# lent in the village, and out of fuel
	GS.fuel = 0.0
	await _frames(90)
	await _snap("truck_empty")
	GS.fuel = 1.0
	game.hud.queue_redraw()
	await _tap(KEY_TAB)
	await _frames(10)
	await _snap("plan")
	await _tap(KEY_TAB)
	_finish()

## From the street to doors in the alleys, round every corner on the way, with nobody else about.
func _squeeze() -> void:
	var pl: PlayerBike = game.player
	pl.set_physics_process(false)
	var flock: Array = game.traffic.agents.duplicate()
	game.traffic.agents.clear()
	game.traffic._hash.clear()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var doors: Array = GS.city.addresses.filter(func(a): return GS.graph.edges[a.edge].type == 0)
	for id in ["co50", "taxi", "truck"]:
		GS.ride_bike(id)
		GS.cargo = []
		pl.refresh_look()
		dice.seed = 5
		var near := 0
		var close := 0
		var tries := 0
		var bent := 0
		var failed := []
		while tries < 60:
			var a: Dictionary = doors[dice.randi() % doors.size()]
			# back from the door to a street
			var x: Dictionary = GS.graph.explore({"edge": a.edge, "s": a.s}, 700.0, 1.0, true)
			var from := {}
			var d := INF
			for w in GS.graph.edges:
				if w.type == 1 and not w.deck and w.length > 30.0:
					var l: float = w.at(w.length * 0.5).distance_to(a.stop)
					if l < d:
						d = l
						from = {"edge": w.id, "s": w.length * 0.5, "stop": w.at(w.length * 0.5)}
			if d > 160.0:
				continue
			tries += 1
			var go: Dictionary = GS.graph.explore({"edge": from.edge, "s": from.s}, 700.0, 1.0, true)
			var way: PackedVector2Array = PackedVector2Array(GS.graph.path_to(go, a).points)
			var line := PackedVector2Array() # a point every metre
			for i in way.size() - 1:
				var l := way[i].distance_to(way[i + 1])
				for j in int(l):
					line.append(way[i].lerp(way[i + 1], j / l))
			line.append(a.stop)
			if line.size() < 4:
				near += 1
				close += 1
				continue
			pl.place(line[0], (line[3] - line[0]).normalized())
			GS.condition = 1.0
			GS.fuel = 1.0
			GS.energy = 1.0
			var at := 0
			var back := 0.0
			var still := 0.0
			var least := INF
			for i in 60 * 90:
				while at < line.size() - 1 and line[at].distance_to(pl.pos) < 4.0:
					at += 1
				var turn: float = pl.forward().angle_to(line[at] - pl.pos)
				var v := pl.vel.dot(pl.forward())
				if back > 0.0:
					back -= 1.0 / 60.0
					pl.in_throttle = 0.0
					pl.in_brake = 1.0
					pl.in_steer = -signf(turn)
				else:
					pl.in_steer = clampf(turn * 2.5, -1.0, 1.0)
					var want := 5.0 if absf(turn) < 0.4 else 3.0
					pl.in_throttle = 0.7 if v < want else 0.0
					pl.in_brake = 0.6 if v > want + 1.0 else 0.0
				pl.step(1.0 / 60.0)
				still = still + 1.0 / 60.0 if pl.vel.length() < 0.4 else 0.0
				if still > 0.7 and back <= 0.0:
					back = 1.6
					still = 0.0
				least = minf(least, pl.pos.distance_to(a.stop))
				if least < 4.0:
					break
			near += int(least < pl.reach(a.edge, 2.6))
			close += int(least < 4.0)
			bent += int(GS.condition < 0.9)
			if least >= pl.reach(a.edge, 2.6):
				failed.append("%s %.0f m" % [a.label, least])
		print("%s: near enough at %d of %d alley doors, right up to %d, %d times with more than 10%% damage %s" % [id, near, tries, close, bent, failed])
		if id != "co50":
			_expect(near >= tries - 1, id + ": gets near enough to the doors in the alleys")
	game.traffic.agents = flock
	GS.condition = 1.0
	game.process_mode = Node.PROCESS_MODE_INHERIT
	pl.set_physics_process(true)

func _handling() -> void:
	_busy = true
	game.bot = null # so that the keys count
	Convoy.enabled = false
	Emergency.enabled = false
	Roadworks.enabled = false
	var pl: PlayerBike = game.player
	var e: RoadGraph.Edge = GS.graph.edges[GS.graph.locate(Vector2(-20, 322)).edge]
	if opt("part", "0") == "0":
		GS.weather.force("sunny", 0.0)
		var t := {}
		for id in GS.BIKES:
			GS.owned[id] = GS._new_bike(id)
			GS.bike = id
			for kg in [0.0, 60.0]:
				for better in [false, true]:
					GS.up.control = 5 if better else 0
					GS.owned[id].lv[3] = 2 if better else 0
					GS.cargo = []
					if kg > 0.0:
						GS.cargo = [GS.make_parcel("parcel", CityData.WAREHOUSES[0])]
						GS.cargo[0].kg = kg
					GS.minute = 700.0
					pl.refresh_look()
					var r: Array = await _bend(pl, e.at(e.length * 0.5), e.dir, 6.0)
					t["%s%d%s" % [id, int(kg), better]] = r[1]
					_expect(not r[0] and r[1] > 0.0, "%s, %d kg%s: a right angle in %.2f s, handling %.2f" % [id, int(kg), ", trained and fitted" if better else "", r[1], GS.handling()])
			_expect(t[id + "60true"] < t[id + "60false"] * 0.9, "%s: practice and wide bars tell under a load (%.2f to %.2f s)" % [id, t[id + "60false"], t[id + "60true"]])
			_expect(t[id + "60false"] - t[id + "60true"] > t[id + "0false"] - t[id + "0true"], "%s: more than without one" % id)
		GS.money = 9000
		GS.up.control = 1
		GS.energy = 1.0
		for id in ["gym_langha", "club_tayho"]:
			game._show_only(game.market)
			game.market.open(GS.poi(id))
			await _within(game.market, id)
			_expect(GymTree.NODES.keys().all(func(k): return game.market.labels.has("node " + k)), "%s offers every training (%d buttons)" % [id, game.market.hot.size()])
			game.market.close()
			await _frames(3)
		var learned := {"stamina": 4, "strength": 5, "hands": 3, "control": 5, "stamina_p": 3, "stack": 4, "stamina2": 2, "calm": 3, "chat": 1}
		GS.up.merge(learned, true)
		game._show_only(game.market)
		game.market.open(GS.poi("gym_langha"))
		game.market.chosen = "stack"
		await _within(game.market, "gym_half_way")
		game.market.close()
		await _frames(3)
		for k in learned:
			GS.up[k] = 0
		GS.up.control = 2
		GS.owned[GS.bike].lv = [1, 1, 1, 2]
		game.open_planner()
		game.planner.show_tab(2)
		await _within(game.planner.you, "you_wide")
		_expect(PixelUI.BIKE_BARS.all(func(s): return game.planner.you.labels.has("bar " + s[0])), "every attribute of the bike is shown")
		game.planner.close()
		_expect(t["trau1500false"] > t["gio1550false"] * 1.2 and t["co5060false"] > t["gio15560false"] * 1.2, "bikes differ")
	else:
		var tr: Traffic = game.traffic
		var seen := {}
		for sky in ["sunny", "drizzle", "rain", "thunder", "storm", "typhoon"]:
			GS.weather.force(sky, 0.0)
			var n := [0, 0, 0]
			for i in 4:
				GS.minute = 660.0
				pl.place(e.at(e.length * 0.5, 3.0), e.dir)
				await _ticks(3)
				tr.refill()
				await _ticks(80)
				for a in tr.agents:
					n[0 if Traffic.LIGHT[a.kind] else 1] += 1
				n[2] += tr.walkers.size()
			seen[sky] = n
			print("%s: %d on two wheels, %d cars and bigger, %d on foot" % [sky, n[0] / 4, n[1] / 4, n[2] / 4])
			await _snap("out_" + sky)
		_expect(seen.drizzle[0] > seen.sunny[0] * 0.8, "drizzle keeps nobody in")
		_expect(seen.storm[0] < seen.sunny[0] * 0.5 and seen.typhoon[0] < seen.sunny[0] * 0.2, "most motorbikes sit out a storm, nearly all a typhoon")
		_expect(seen.storm[1] > seen.sunny[1] * 0.55, "cars still drive in a storm")
		_expect(seen.storm[2] < seen.sunny[2] * 0.6, "few people on foot")
		# and it empties by itself when a storm comes while you ride
		GS.weather.force("sunny", 0.0)
		GS.minute = 660.0
		await _ticks(5)
		tr.refill()
		await _ticks(20)
		var before := tr.agents.filter(func(a): return Traffic.LIGHT[a.kind]).size()
		GS.weather.force("storm", 0.0)
		for i in 60 * 25:
			GS.minute = 661.0
			pl.pos = e.at(e.length * 0.5, 3.0)
			pl.vel = Vector2.ZERO
			await _ticks(1)
		var after := tr.agents.filter(func(a): return Traffic.LIGHT[a.kind]).size()
		_expect(after < before * 0.65, "the street empties once it starts (%d to %d)" % [before, after])
	get_tree().quit()

## Where the time goes: milliseconds a frame and what is drawn, at a few places. For comparing two versions.
func _perf() -> void:
	_busy = true
	game.bot = null
	if game.menus.visible:
		game.menus.close() if game.menus.has_method("close") else null
	game.state = game.RIDE
	game.menus.visible = false
	get_tree().paused = false
	GS.weather.force("sunny", 0.0)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var here: Vector2 = game.player.pos
	for spot in [here, Vector2(0, 0), Vector2(78, 200)]:
		for n in 4 if OS.get_cmdline_user_args().has("--both") else 2: # --both: each view again, cel-shaded
			var iso := n % 2 == 0
			Cel.turn(n > 1 or OS.get_cmdline_user_args().has("--cel"), game.env)
			GS.minute = 445.0
			var l: Dictionary = GS.graph.locate(spot)
			var e: RoadGraph.Edge = GS.graph.edges[l.edge]
			game.player.place(e.at(l.s, e.half - 1.5), e.dir)
			game.iso = iso
			game._apply_view()
			game._cam_pos = Vector3.INF
			if "_iso_focus" in game:
				game._iso_focus = Vector2.INF
			game.traffic.refill()
			await _frames(90)
			var a := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			var t0 := Time.get_ticks_usec()
			for i in 200:
				await get_tree().process_frame
				GS.energy = 1.0
				a[0] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
				a[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
				a[2] += RenderingServer.viewport_get_measured_render_time_cpu(vp)
				a[3] += RenderingServer.viewport_get_measured_render_time_gpu(vp)
				a[4] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				a[5] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			var ms := (Time.get_ticks_usec() - t0) / 200000.0
			print("PERF %s cel %s iso %s: frame %.2f | process %.2f physics %.2f traffic %.2f | render cpu %.2f gpu %.2f | draws %d tris %dk | agents %d walkers %d" % [e.name, Cel.on, iso, ms, a[0] / 200, a[1] / 200, game.traffic_us / 1000.0, a[2] / 200, a[3] / 200, a[4] / 200, a[5] / 200000, game.traffic.agents.size(), game.traffic.walkers.size()])
	get_tree().quit()

## Emergency vehicles, one trip a time: --sirens, --run=N, --part=0 pictures, 1 across the city, 5 with you in the way
func _sirens() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	Roadworks.enabled = false
	GS.weather.force("sunny", 0.0)
	var part := int(opt("part", "0"))
	var em: Emergency = game.emergency
	var pl: PlayerBike = game.player
	var t: Traffic = game.traffic
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + part * 10 + int(opt("run", "0"))
	em.rng.seed = 7 + part * 10 + int(opt("run", "0"))
	var kinds := ["ambulance", "fire", "police"]
	var sum := {"runs": 0, "time": 0.0, "dist": 0.0, "through": 0.0, "wrong": 0.0, "pave": 0.0, "red": 0, "slow": 0.0, "worst": 0.0}
	for run in [int(opt("run", "0"))]:
		var what: String = kinds[(run + part) % 3]
		var ok := false
		for i in 200:
			var e: RoadGraph.Edge = GS.graph.edges[rng.randi() % GS.graph.edges.size()]
			if e.type == CityData.ALLEY or e.deck or e.shut or e.length < 40.0 or part in [0, 5] and e.inner > 0.0:
				continue
			GS.minute = 1000.0 if run < 2 or part else 1230.0
			var spot := e.half - 1.0 if part != 5 else 1.9
			pl.place(e.at(e.length * 0.5, spot), e.dir)
			if not em.plan(what):
				continue
			if part in [0, 5] and not em.roads.has(e.id):
				em.clear()
				continue
			if em.roads.has(e.id) and em.roads[e.id][1] < 0.0:
				pl.place(e.at(e.length * 0.5, -spot), -e.dir)
			ok = true
			break
		_expect(ok, "a %s sets out" % what)
		if not ok:
			continue
		game.iso = part == 0 and run == 1
		game._apply_view()
		game._cam_pos = Vector3.INF
		game._iso_focus = Vector2.INF
		t.refill()
		var runs_of := em.runs
		var began := em.s
		var last := em.s
		var secs := 0.0
		var reds := {}
		var shot := 0
		var stood := 0.0
		var yielded := 0
		while em.on() and em.runs == runs_of and secs < 90.0:
			await _ticks(1)
			GS.energy = 1.0
			if part == 5: # sit in its lane
				pl.vel = Vector2.ZERO
			if not em.on():
				break
			secs += 1.0 / 60.0
			last = em.s
			var u := em.unit
			var h: Vector2 = Convoy.HALF[u.what]
			var side := u.dir.orthogonal()
			if stood > 3.0 and int(stood * 60.0) % 60 == 1: # who is in its way, straight on and to the side
				for to: Vector2 in [Vector2(0.3, 0.0), Vector2(0.0, signf(u.want_lat - u.lat) * 0.1)]:
					var there := em.at(em.s + to.x, u.lat + to.y)
					for a in t.agents:
						if a.pos.distance_squared_to(there) < 70.0:
							var deep := em._touch(there, h, a, a.pos, a.dir)
							if deep > 0.1 and deep > em._touch(u.pos, h, a, a.pos, a.dir) + 0.0005:
								print("  barred: s %.1f of %d lat %.1f want %.1f free %.1f back %.1f tries %d going %s | kind %d at %.1f, %.1f facing %.2f on %s lat %.1f of %.1f turning %s yielding %s speed %.1f ghost %.1f" % [em.s, em.way.size(), u.lat, u.want_lat, u.free, u.rev, u.tries, to, a.kind, (a.pos - u.pos).dot(u.dir), (a.pos - u.pos).dot(side), a.dir.dot(u.dir), a.edge.name, a.lat, a.edge.half, a.turning, a.yielding, a.speed, a.ghost])
			for a in t.agents:
				var r: Vector2 = a.pos - u.pos
				if stood > 3.0 and int(stood * 60.0) % 300 == 1 and r.length() < 8.0:
					print("  stuck: %s s %.0f lat %.1f want %.1f free %.1f back %.1f tries %d on %s | kind %d at %.1f, %.1f turning %s lat %.1f" % [what, em.s, u.lat, u.want_lat, u.free, u.rev, u.tries, em.edge(em.s).name, a.kind, r.dot(u.dir), r.dot(side), a.turning, a.lat])
				if a.yielding and a.speed < 0.1:
					yielded += 1
				if absf(a.lift - u.lift) < 2.0 and r.length() < 9.0:
					var c := absf(a.dir.dot(u.dir))
					var k := absf(a.dir.cross(u.dir))
					var hl: float = Traffic.HALF_LEN[a.kind]
					var hw: float = Traffic.HALF_WID[a.kind]
					if absf(r.dot(u.dir)) < h.x + hl * c + hw * k - 0.4 and absf(r.dot(side)) < h.y + hl * k + hw * c - 0.25:
						sum.through += 1.0 / 60.0
						if int(sum.through * 60.0) % 20 == 1:
							print("  touching: s %.0f lat %.1f want %.1f free %.1f v %.1f jam %.1f | kind %d at %.1f, %.1f facing %.2f v %.1f want %.1f lat %.1f of %.1f turning %s loose %s yielding %s ghost %.1f flee %.1f stuck %.1f" % [em.s, u.lat, u.want_lat, u.free, u.speed, u.jam, a.kind, r.dot(u.dir), r.dot(side), a.dir.dot(u.dir), a.speed, a.want, a.lat, a.edge.half, a.turning, a.loose, a.yielding, a.ghost, a.flee, a.stuck])
			var e := em.edge(em.s)
			if u.lat < -0.5:
				sum.wrong += 1.0 / 60.0
			if absf(u.lat) + h.y > e.half + 0.1:
				sum.pave += 1.0 / 60.0
			for n in em.stops:
				if absf(em.stops[n][0] - em.s) < 3.0 and not reds.has(n):
					reds[n] = true
					sum.red += int(GS.graph.signal_state(n, GS.graph.edges[em.stops[n][1]], t.clock) == 2)
			stood = stood + 1.0 / 60.0 if u.speed < 0.5 else 0.0
			sum.worst = maxf(sum.worst, stood)
			sum.slow += 1.0 / 60.0 if u.speed < 3.0 else 0.0
			var far := (u.pos - pl.pos).dot(pl.forward())
			if part == 0 and u.pos.distance_to(pl.pos) < 60.0 and (shot == 0 and far > -9.0 or shot == 1 and far > 7.0 or shot == 2 and far > 20.0):
				await _snap("%s_%d" % [what, shot])
				shot += 1
		_expect(secs < 89.0 and not em.on(), "%s: %.0f m in %.0f s, %.1f m/s, %d stood aside" % [what, last - began, secs, (last - began) / maxf(1.0, secs), yielded / 60])
		_expect(t.holds.is_empty() and t.urgent == null, "and the junctions are free again")
		if part == 0:
			_expect(shot > 1, "it came past you")
		sum.runs += 1
		sum.time += secs
		sum.dist += last - began
		em.clear()
	print("SIRENS ", JSON.stringify(sum))
	if part == 5: # and by itself, now and then
		Emergency.enabled = true
		em._next = 0.0
		for i in 60 * 20:
			GS.energy = 1.0
			await _ticks(1)
			if em.on():
				break
		_expect(em.on() and em._next > Emergency.GAP[0] - 1.0, "the next one comes by itself, in %.0f s another" % em._next)
		var us := 0
		for i in 120:
			await _ticks(1)
			if em.on():
				var t0 := Time.get_ticks_usec()
				em._choose(Convoy.HALF[em.unit.what])
				us += Time.get_ticks_usec() - t0
		_expect(us / 120 < 1500, "picking its line takes %d us, one tick in four" % (us / 120))
		em.new_day()
		_expect(not em.on() and t.urgent == null and t.holds.is_empty(), "a new day starts without")
		Emergency.enabled = false
	_expect(sum.dist / maxf(1.0, sum.time) > (5.0 if part != 5 else 3.0), "they get through: %.1f m/s" % (sum.dist / maxf(1.0, sum.time)))
	_expect(sum.through < 2.0, "without driving through anybody: %.1f s in %.0f" % [sum.through, sum.time])
	get_tree().quit()

## Every temple can be ridden to and prayed at, once a day, for nothing.
## Trees and roofs come down in a super typhoon: they block roads, hit you, and are cleared away.
func _super() -> void:
	_busy = true
	game.bot = null
	Convoy.enabled = false
	Emergency.enabled = false
	var pl: PlayerBike = game.player
	var hv: Havoc = game.havoc
	var g := GS.graph
	GS.weather.force("super", 0.4)
	GS.minute = 700.0
	hv.rng.seed = 5
	var seen := {}
	var whole := 0
	var felt := {}
	for spot in [Vector2(-150, -230), Vector2(-20, 322), Vector2(-420, 120), Vector2(60, -60), Vector2(-250, -20)]:
		var l := g.locate(spot)
		var e := g.edges[l.edge]
		pl.place(e.at(clampf(l.s, 5.0, e.length - 5.0), 1.5), e.dir)
		game._cam_pos = Vector3.INF
		game.traffic.player_pos = pl.pos
		game.traffic.refill()
		await _ticks(10)
		for make in ["fell_tree", "blow_roof", "fell_tree"]:
			if not hv.call(make):
				continue
			var w: Havoc.Wreck = hv.wrecks[-1]
			GS.condition = 1.0
			pl.down = 0.0
			pl.grace = 0.0
			var at := hv._spot(w)
			var ride: bool = not seen.has(w.kind)
			var good := w.edge.dir # watch the first of each from close by, then stand under the next
			pl.place(w.edge.at(w.s + (0.0 if felt.get(w.kind, 0) == 0 and seen.has(w.kind) else -11.0), w.side * maxf(0.8, w.inner + 1.2)), good)
			pl.grace = 0.0
			game._cam_pos = Vector3.INF
			for i in 200:
				pl.vel = Vector2.ZERO
				await _ticks(1)
				if i == (100 if w.kind == "tree" else 90) and ride:
					await _snap("coming_" + w.kind)
					_expect(game.hud.warned.size() > 0, "an arrow warns of the %s" % w.kind)
				if w.down:
					break
			_expect(w.down and GS.works.has(w.work) and w.edge.dug == (2 if w.whole else 1), "a %s blocks %s of %s, from %.1f m" % [w.kind, "all" if w.whole else "a side", w.edge.name, w.inner])
			if ride:
				await _ticks(20)
				await _snap("down_" + w.kind)
			elif pl.down > 0.0:
				felt[w.kind] = 1
				_expect(GS.condition < 1.0, "the %s hit you (bike %.2f)" % [w.kind, GS.condition])
			_expect(game.city.solid.push_out(at, 0.5)[1] != Vector2.ZERO, "and it is solid")
			seen[w.kind] = true
			whole += int(w.whole)
	print("came down: ", seen, ", whole roads: ", whole, ", hit by: ", felt)
	_expect(seen.has("tree") and seen.has("roof") and felt.has("tree"), "trees and roofs come down, and hit you")
	var sheets := 0
	for i in 30:
		for w in hv.wrecks:
			if w.kind == "sheet" and w.down:
				w.time = 99.0
		sheets += int(range(6).any(func(_n): return hv.throw_sheet()))
		if i == 0:
			await _ticks(85)
			await _snap("sheet")
	await _ticks(1000)
	_expect(sheets > 10, "%d loose sheets fly about" % sheets)
	# left to itself for five minutes of riding about
	var most := 0
	pl.grace = 0.0
	for i in 60:
		var e: RoadGraph.Edge = g.streets[(i * 137) % g.streets.size()]
		if e.shut or e.rail or e.length < 30.0:
			continue
		pl.place(e.at(e.length * 0.5, 1.2), e.dir)
		pl.vel = e.dir * 5.0
		GS.energy = 1.0
		await _ticks(300)
		most = maxi(most, hv.wrecks.size())
	_expect(most <= Havoc.MOST + 6, "never more than %d lie about" % most)
	print("wrecks after five minutes: ", hv.wrecks.size(), ", fps ", Engine.get_frames_per_second())
	await _tap(KEY_TAB)
	await _frames(4)
	await _snap("storm_map")
	await _tap(KEY_TAB)
	GS.weather.force("cloudy", 0.0)
	var n := hv.wrecks.size()
	pl.place(GS.poi(GS.bed).stop, Vector2.RIGHT)
	for i in 260:
		GS.minute += 1.0
		await _ticks(2)
	_expect(hv.wrecks.size() < n - 3, "the crews clear them away: %d of %d left" % [hv.wrecks.size(), n])
	hv.clear()
	await _ticks(2)
	_expect(hv.get_child_count() == 0, "and all is gone the next day")
	print("super done")
	get_tree().quit()

## Too much coffee, too much food, the warning over angry people, and the map in a flood.
func _queasy() -> void:
	_busy = true
	game.bot = null
	GS.weather.force("sunny", 0.0)
	await _ticks(30)
	var pl: PlayerBike = game.player
	var e: RoadGraph.Edge = GS.graph.edges[GS.graph.locate(Vector2(-20, 322)).edge]
	var spot := e.at(e.length * 0.5)
	var seen := {}
	for how in ["", "full", "awake"]:
		GS.minute = 700.0
		for k in GS.perks:
			GS.perks[k] = 0.0
			GS.settles[k] = 0.0
		for i in 3 if how != "" else 0:
			GS.finish_meal("pho" if how == "full" else "cafe")
		var r: Array = await _bend(pl, spot, e.dir, 6.0)
		GS.minute = 705.0
		pl.place(e.at(12.0, 1.5), e.dir)
		pl.grace = 60.0
		pl._age = 0.0
		pl.vel = e.dir * 10.0
		var off := 0.0
		for i in 150: # hands off the bars
			game.traffic.agents.clear()
			await _ticks(1)
			off = maxf(off, absf(angle_difference(Vector2(pl.forward()).angle(), e.dir.angle())))
			if i == 60 and how != "":
				await _snap("sick_" + how)
		pl.place(e.at(12.0, 1.5), e.dir)
		pl.vel = e.dir * 10.0
		await _ticks(2)
		var from := pl.pos
		Input.action_press("brake")
		while pl.vel.length() > 0.5:
			await _ticks(1)
		Input.action_release("brake")
		seen[how] = [r[1], off, pl.pos.distance_to(from)]
	print("a right angle in s, drift in rad, metres to stop: ", seen)
	_expect(seen.full[0] > seen[""][0] * 1.15 and seen.full[2] > seen[""][2] * 1.2, "a full belly turns and brakes late")
	_expect(seen.awake[1] > seen[""][1] + 0.1, "too much coffee pulls you about")
	GS.minute = 705.0
	game.traffic.refill()
	await _ticks(5)
	var law: Trouble = game.trouble
	for w in game.traffic.walkers:
		if law.angry.is_empty() and w.pos.distance_to(pl.pos) > 12.0:
			law.enrage(w)
	law.angry[0].who.pos = pl.pos - pl.forward() * 22.0
	law.angry[0].pos = law.angry[0].who.pos
	await _ticks(20)
	_expect(game.hud.warned.is_empty(), "nothing points to someone angry out of sight")
	await _snap("behind")
	law.clear()
	var av := GS.graph.edges[GS.graph.locate(Vector2(-225, 320)).edge]
	pl.place(av.at(av.length * 0.5, av.half - 0.6), av.dir)
	game._cam_pos = Vector3.INF
	GS.minute = 1440.0
	await _ticks(5)
	game.mates.start_race()
	print("racers: ", game.mates.racers.size(), " from ", game.mates.racers.map(func(r): return roundi(r.pos.distance_to(pl.pos))))
	var far_off := false
	var shown := 0
	var stays := 0
	for i in 2400:
		pl.grace = 5.0
		await _ticks(1)
		if game.mates.racers.is_empty():
			break
		var h: Mates.Racer = game.mates.charging()
		if h != null and game.hud.warned.size() == 1:
			shown += 1
			if not far_off and h.spot().distance_to(pl.pos) < 70.0:
				far_off = true
				await _snap("racers_behind")
			if shown > 0 and stays == 0 and h.spot().distance_to(pl.pos) < 9.0:
				stays = 1
				await _snap("racers_here")
		if game.mates.racers.all(func(r): return r.past):
			_expect(h == null, "no arrow once they are past")
			stays = 2
			break
	_expect(far_off and shown > 60 and stays == 2, "the arrow shows where racers come from (%d frames, %s, %d)" % [shown, far_off, stays])
	game.mates.clear()
	# the planner, by a flood, at large and at a warehouse
	GS.weather.force("typhoon", 1.0)
	GS.minute = 900.0
	pl.place(GS.poi("dongda").stop if not GS.poi("dongda").is_empty() else pl.pos, e.dir)
	await _ticks(120)
	var fares: Fares = game.fares
	print("waiting: ", fares.on_offer().size())
	await _tap(KEY_TAB)
	await _frames(4)
	await _snap("big_map")
	if fares.on_offer().size():
		var pick: Fares.Waiting = fares.on_offer()[0]
		game.planner.map.fit([pl.pos, pick.spot.stop] + fares.stops(pick).map(func(t): return t.stop))
		await _frames(3)
		await _mouse(game.planner.map.to_map(pick.spot.stop))
		await _frames(3)
		await _snap("big_trip")
	await _tap(KEY_TAB)
	var w: Dictionary = CityData.WAREHOUSES[0]
	game.open_planner(w.id)
	await _frames(4)
	_expect(game.planner.caller == null and game.planner.who == null, "no passengers at a warehouse")
	for q in fares.on_offer():
		await _mouse(game.planner.map.to_map(q.spot.stop))
		await _frames(2)
		_expect(game.planner.caller == null, "%s cannot be picked there" % q.name)
	await _snap("big_depot")
	get_tree().quit()

func _praying() -> void:
	_busy = true
	game.bot = null
	GS.weather.force("sunny", 0.0)
	await _ticks(30)
	var pl: PlayerBike = game.player
	print("temples: %s" % [GS.shrines.map(func(p): return p.name)])
	for i in GS.shrines.size():
		var p: Dictionary = GS.shrines[i]
		var e := GS.graph.edges[p.edge]
		GS.prayed_on = 0
		GS.blessing = ""
		await _pose(p.stop, e.dir, 0.0)
		pl.vel = Vector2.ZERO
		game._measure_beds()
		game.traffic.agents.clear()
		game.fares.people.clear()
		await _ticks(3)
		_expect("Pray at " + p.name in game.hud.prompt, "you can pray at %s: %s" % [p.name, game.hud.prompt])
		if i % 5 == 0:
			await _snap("pray_%d" % i)
		if i > 0:
			continue
		var had := GS.money
		await _tap(KEY_F)
		await _ticks(40)
		await _snap("praying")
		await _ticks(130)
		_expect(GS.blessing != "" and GS.money == had and not pl.frozen, "praying is free and good for something: %s" % GS.blessing)
		await _snap("blessed")
		var was := GS.blessing
		await _tap(KEY_F)
		await _ticks(20)
		_expect(GS.blessing == was and game._task.is_empty() and "have prayed" in game.hud.prompt, "once a day: %s" % game.hud.prompt)
	for b in Blessing.ALL: # every icon beside the ones for food
		GS.blessing = b
		GS.prayed_at = GS.minute - 200.0
		GS.perks = {"full": GS.minute + 100.0, "awake": GS.minute + 200.0}
		await _ticks(3)
		await _snap("boon_" + b)
	GS.prayed_on = 0
	game.open_planner()
	await _frames(6)
	await _snap("temples_map")
	print("praying done")
	get_tree().quit()

## The flower markets before Tết.
func _flowers() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var fest: Festive = game.festive
	GS.day = 22
	game.begin_day()
	_expect(fest.pieces.get("market_gate", 0) == 0 and fest.pieces.get("blossom_tree", 0) == 0, "no flower market on day 22")
	GS.day = 26
	var t := Time.get_ticks_msec()
	game.begin_day()
	print("the day is dressed in %d ms: %s" % [Time.get_ticks_msec() - t, fest.pieces])
	GS.weather.force("sunny", 0.0)
	_expect(fest.lots().size() >= 4, "flower markets in the suburbs: %s" % [fest.lots().map(func(l): return l[2])])
	_expect(fest.pieces.get("blossom_tree", 0) > 40 and fest.pieces.get("flower_row", 0) > 15, "trees and cut flowers")
	_expect(GS.news.crowds().any(func(q): return Calendar.BLOSSOM_ROADS[0] in q[0]), "the paper names the blossom streets")
	for l in fest.lots():
		var at: Vector2 = l[0]
		var out: Vector2 = l[1]
		await _pose(at - out * 13.0 + out.orthogonal() * 5.0, out.rotated(0.2), 0.0)
		await _snap("market_" + l[2].to_lower().replace(" ", "_"))
	var l: Array = fest.lots()[0]
	await _pose(l[0], l[1].orthogonal(), 6.0)
	await _snap("market_inside")
	for n in Calendar.BLOSSOM_ROADS:
		var on := GS.graph.edges.filter(func(e): return e.name == n)
		_expect(not on.is_empty(), n + " is on the map")
		on.sort_custom(func(a, b): return a.length > b.length)
		await _pose(on[0].at(on[0].length * 0.35, on[0].half * 0.4), on[0].dir, 0.0)
		await _snap("blossom_" + n.to_lower().replace(" ", "_"))
	var stands := fest._stands.duplicate()
	_expect(stands.size() > 60 and Array(stands).all(func(i): return not game.city.solid.off.has(i)), "%d stands are solid" % stands.size())
	GS.day = 30
	game.begin_day()
	_expect(fest.pieces.get("market_gate", 0) == 0 and Array(stands).all(func(i): return game.city.solid.off.has(i)), "over by New Year's day, and nothing left in the way")
	GS.day = 56
	game.begin_day()
	_expect(fest._stands == stands and Array(stands).all(func(i): return not game.city.solid.off.has(i)), "and back next year")
	get_tree().quit()

## The mountains: 0 pictures, 1 up the main road, 2 up the old track, 3 down again on the brakes.
func _hills() -> void:
	game.bot = null
	var pl: PlayerBike = game.player
	var g := GS.graph
	GS.weather.force("sunny", 0.0)
	GS.minute = 600.0
	var part := int(opt("part", "0"))
	if part == 0:
		_expect(TamDao.on and g.hills.size() > 80, "the mountain roads are there, %d pieces" % g.hills.size())
		_expect(GS.city.hills.size() > 25, "and houses up there, %d" % GS.city.hills.size())
		for id in ["td_kho", "td_sua", "td_xang", "td_xang2"]:
			_expect(not GS.poi(id).is_empty(), "%s found its place" % id)
		_expect(TamDao.spans().size() > 0, "a bridge crosses the river on the plain, %d" % TamDao.spans().size())
		# what there is to do
		for i in 20:
			var w: Dictionary = CityData.WAREHOUSES.filter(func(d): return d.id == "td_kho")[0]
			var p: Dictionary = GS.make_parcel("hill", w)
			if i == 0:
				_expect(p.stop.y < TamDao.FOOT and p.fee > 100, "a mountain parcel goes up there for %d, in %d min, %d by the quickest way" % [p.fee, p.due - GS.minute, p.direct])
			var x := g.explore(g.locate(GS.poi("td_kho").stop), 600.0, 9.0, true)
			if not g.path_to(x, {"edge": p.edge, "s": p.s, "stop": p.stop}).points.size() > 3:
				_expect(false, "no way to " + p.label)
		var found := 0
		for i in 60:
			GS.weather.force("storm", 0.0)
			for e in g.hills:
				e.dug = 0
			if not TamDao.slide(g, i, GS.weather).is_empty():
				found += 1
		_expect(found == 60, "rocks come down when it pours, %d of 60" % found)
		GS.weather.force("storm", 0.0)
		for e in g.hills:
			e.dug = 0
		var rocks := TamDao.slide(g, 3, GS.weather)
		GS.works.append(rocks)
		game.roadworks.dress()
		GS.weather.force("sunny", 0.0)
		var re := g.edges[rocks.edge]
		game.fares.people.clear()
		pl.place(TamDao.town + Vector2(-62, -14), Vector2.RIGHT)
		for i in 40:
			game.fares._appear()
		_expect(game.fares.people.any(func(w): return w.trip == "hills") and game.fares.people.any(func(w): return w.trip == ""), "people up there want rides, %d" % game.fares.people.size())
		game.hud.visible = false
		for q in [["rocks", re.at(re.length * 0.5 - 16.0, -re.pit_side * re.half * 0.5), re.dir], ["village", Vector2(-4, -1190), Vector2(0.2, -1)], ["foot", Vector2(16, -1267), Vector2(0.3, -1)], ["lookout", TamDao.yards[0][0], TamDao.yards[0][2]], ["cau_may", TamDao.yards[1][0], TamDao.yards[1][2]],
			["gate", Vector2(33, -2120), Vector2(0, -1)], ["square", TamDao.town + Vector2(-66, -14), Vector2.RIGHT], ["church", TamDao.town + Vector2(4, -20), Vector2.RIGHT], ["waterfall", Vector2(-50, -2178), TamDao.fall - Vector2(-50, -2178)],
			["mast", Vector2(200, -2350), Vector2(0.5, -0.9)], ["bridge", TamDao.spans()[0][0] - TamDao.spans()[0][1] * 14.0, TamDao.spans()[0][1]], ["mouth", Vector2(-520, -850), Vector2(-1, 0.1)]]:
			pl.place(q[1], q[2].normalized())
			pl.grace = 9.0
			game._cam_pos = Vector3.INF
			await _ticks(50)
			await _frames(3)
			await _snap(q[0])
		# from above, in the cold air, and on the maps
		var cam := Camera3D.new()
		game.cam.get_parent().add_child(cam)
		cam.far = 3000.0
		cam.make_current()
		for q in [["valley", Vector3(40, 190, -1060), Vector3(10, 60, -1900)], ["town", Vector3(40, 290, -2010), Vector3(66, 150, -2235)], ["river", Vector3(-330, 190, -760), Vector3(-330, 0, -1090)], ["mouth_above", Vector3(-440, 90, -760), Vector3(-560, 0, -860)], ["bend", Vector3(-90, 120, -1180), Vector3(-60, 0, -1340)]]:
			pl.place(TamDao.START, Vector2.UP)
			cam.look_at_from_position(q[1], q[2])
			cam.make_current()
			await _ticks(3)
			cam.make_current()
			await _frames(3)
			await _snap(q[0])
		cam.queue_free()
		game.cam.make_current()
		game.hud.visible = true
		GS.minute = 420.0
		pl.place(TamDao.START, Vector2.UP)
		await _ticks(40)
		game.open_planner()
		await _frames(6)
		await _snap("map")
		get_tree().quit()
		return
	if part == 5: # how long a picture takes up there, next to the busiest streets
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		for q in [["old quarter", Vector2(0, 0), Vector2.UP], ["foot", Vector2(-4, -1190), Vector2(0.2, -1)], ["on the way", Vector2(16, -1267), Vector2(0.3, -1)], ["lookout", TamDao.yards[0][0], TamDao.yards[0][2]], ["town", TamDao.town + Vector2(-66, -14), Vector2.RIGHT], ["looking down", TamDao.yards[1][0], Vector2(-0.2, 1)]]:
			pl.place(q[1], q[2].normalized())
			game._cam_pos = Vector3.INF
			game.traffic.refill()
			await _frames(60)
			var t1 := Time.get_ticks_usec()
			await _frames(200)
			print("ok   %s: %.2f ms a picture, %d draws, %dk triangles" % [q[0], (Time.get_ticks_usec() - t1) / 200000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
		get_tree().quit()
		return
	var line: Array = []
	for r in TamDao.roads:
		if part == 2 and r[0] == TamDao.TRACK or part != 2 and r[0] == "Quốc lộ 2B" and line.is_empty():
			line = Array(r[2])
	if part >= 6: # over the railway bridge, 6 east and 7 back
		line.clear()
		for way in LongBien.ways()[part - 6]:
			for p in way:
				if line.is_empty() or line[-1].distance_to(p) > 1.0:
					line.append(p)
		game.train.reset()
	elif part >= 3:
		line.reverse()
	pl.place(line[0], (line[1] - line[0]).normalized())
	var at := 1
	var top := 0.0
	var falls := 0
	var was_down := 0.0
	var hottest := 0.0
	var outside := 0
	var seen_deck := 0
	var t0 := 0
	for i in 60 * 400:
		game.traffic.agents.clear()
		while at < line.size() - 1 and pl.pos.distance_to(line[at]) < 7.0:
			at += 1
		var a: Vector2 = line[at - 1]
		var b: Vector2 = line[at]
		var on_ := Geometry2D.get_closest_point_to_segment(pl.pos, a, b)
		var aim := on_.move_toward(b, 7.0)
		if on_.distance_to(b) < 7.0 and at < line.size() - 1:
			aim = b.move_toward(line[at + 1], 7.0 - on_.distance_to(b))
		var turn := wrapf(atan2((aim - pl.pos).x, -(aim - pl.pos).y) - pl.heading, -PI, PI)
		var v := pl.vel.length()
		var want := (6.0 if absf(turn) > 0.3 else 18.0) if part == 4 else 5.0 if absf(turn) > 0.35 else 11.0 # 4 in a hurry
		for k in [["left", -turn * 2.2], ["right", turn * 2.2], ["throttle", float(v < want)], ["brake", float(v > want + (0.0 if part >= 3 else 1.5))]]:
			if k[1] > 0.02:
				Input.action_press(k[0], minf(k[1], 1.0))
			else:
				Input.action_release(k[0])
		await _ticks(1)
		seen_deck += int(pl.deck >= 0)
		top = maxf(top, v)
		hottest = maxf(hottest, pl.hot)
		if pl.down > 0.0 and was_down <= 0.0:
			falls += 1
		was_down = pl.down
		if TamDao.up(pl.pos) and not TamDao.open(pl.pos, 0.4):
			outside += 1
		if i % (260 if part >= 6 else 1500) == (20 if part >= 6 else 750):
			await _snap("ride%d" % part)
		t0 = i
		if pl.pos.distance_to(line[-1]) < 9.0:
			break
	_expect(pl.pos.distance_to(line[-1]) < 9.0, "part %d ridden in %.0f s, top %.1f m/s, %d falls, brakes up to %.2f" % [part, t0 / 60.0, top, falls, hottest])
	if part >= 6:
		_expect(pl.deck < 0 and seen_deck > 200, "on the lane for %d steps and off it again" % seen_deck)
		var there := g.locate(line[-1])
		var on_ := g.locate(line[0])
		_expect(g.path_to(g.explore(on_, 600.0, 9.0, true), {"edge": there.edge, "s": there.s, "stop": line[-1]}).edges.any(func(x): return g.edges[x].lane), "the quickest way over the river is the lane")
		_expect(not g.path_to(g.explore(there, 600.0, 9.0, true), {"edge": on_.edge, "s": on_.s, "stop": line[0]}).edges.any(func(x): return g.edges[x].lane and g.edges[x].pa.distance_to(line[1]) < 9.0), "and never back along the same one")
		g.cars = true
		_expect(not g.path_to(g.explore(on_, 600.0, 9.0, true), {"edge": there.edge, "s": there.s, "stop": line[-1]}).edges.any(func(x): return g.edges[x].lane), "a car is sent round")
		pl.four = true
		pl.place(line[0], (line[1] - line[0]).normalized())
		for i in 240:
			pl.vel = pl.forward() * 6.0
			pl.down = 0.0
			await _ticks(1)
		_expect(pl.deck < 0 and absf(pl.pos.x - line[1].x) < 14.0, "and stopped by the bar")
	_expect(outside == 0, "never off the road, %d" % outside)
	get_tree().quit()
