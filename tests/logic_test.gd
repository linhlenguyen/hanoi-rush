extends Node
## godot --headless --path . res://tests/logic_test.tscn
var fails := 0
var checks := 0

var own := "user://%d_" % OS.get_process_id()   ## two runs side by side must not share files

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL ", what)

func _ready() -> void:
	GS.save_path = (own + "test_save.json")
	CityData.use_base()
	var g := RoadGraph.new()
	g.build()
	var city := CityBuilder.new()
	add_child(city)
	var t_build := Time.get_ticks_msec()
	city.build(g)
	print("city built in %d ms" % (Time.get_ticks_msec() - t_build))
	GS.attach(g, city)
	if "--faces" in OS.get_cmdline_user_args():
		_faces()
		print("%d checks, %d failed" % [checks, fails])
		get_tree().quit(1 if fails else 0)
		return
	if "--pray" in OS.get_cmdline_user_args():
		_blessings()
		print("%d checks, %d failed" % [checks, fails])
		get_tree().quit(1 if fails else 0)
		return
	if "--blink" in OS.get_cmdline_user_args():
		_indicators(100.0)
		print("%d checks, %d failed" % [checks, fails])
		get_tree().quit(1 if fails else 0)
		return
	if "--lines" in OS.get_cmdline_user_args():
		_road_lines(g)
		print("%d checks, %d failed" % [checks, fails])
		get_tree().quit(1 if fails else 0)
		return
	if "--company" in OS.get_cmdline_user_args(): # only that, in a hurry
		_company()
		print("%d checks, %d failed" % [checks, fails])
		get_tree().quit(1 if fails else 0)
		return
	ok(g.reachable_count() == g.nodes.size(), "road network is one piece: %d of %d" % [g.reachable_count(), g.nodes.size()])
	var zebras := 0
	for n in g.signals:
		if g.big.has(n):
			zebras += 1
			ok(Array(g.node_edges[n]).any(func(ei): return g.stop_back(n, g.edges[ei]) >= RoadGraph.ZEBRA), "traffic waits behind the zebra")
		else:
			ok(Array(g.node_edges[n]).all(func(ei): return g.stop_back(n, g.edges[ei]) == g.free_of(n, g.edges[ei])), "no zebra at a small junction")
	print("junctions with lights %d, with zebra crossings %d; %d lines from passengers" % [g.signals.size(), zebras, Chatter.count()])
	ok(zebras > 3 and zebras < g.signals.size() * 0.6, "zebra crossings only at the big ones")
	_road_lines(g)
	_faces()
	_indicators()
	_blessings()
	_new_places(g, city)
	_west_side(g, city)
	ok(Chatter.count() > 280, "passengers have plenty to say")
	var once := {}
	for l in Chatter.TALK.values():
		for line in l:
			ok(not once.has(line) and line.length() <= 56, "said once, and short: " + line)
			once[line] = true
	for t in Fares.TEMPERS.values():
		ok(Chatter.TALK.has(t.tag), "lines for " + t.tag)
	print("nodes %d edges %d signals %d addresses %d solids %d" % [g.nodes.size(), g.edges.size(), g.signals.size(), city.addresses.size(), city.solid.c.size()])
	ok(city.pois.size() == CityData.WAREHOUSES.size() + CityData.GARAGES.size() + CityData.FUELS.size() + int(TamDao.on) + CityData.HOMES.size() + Company.OFFICES.size() + Gear.SHOPS.size() + Gear.GYMS.size() + Bank.BRANCHES.size(), "all lots placed: %d" % city.pois.size())
	_junctions(city.graph)
	_bridge_ends(g, city)
	_civic(g, city)
	_posts(g, city)
	var flats := CityData.BUILDINGS.filter(func(b): return b.kind == "tap_the" or b.kind == "tap_the_long" and TapThe.ESTATES.any(func(e): return Vector2(b.at[0], b.at[1]).distance_to(Vector2(e[1], e[2])) < 3.0))
	ok(flats.size() == TapThe.ESTATES.size() - 1 and city.left_out.buildings.is_empty(), "%d housing blocks stand, %s left out" % [flats.size(), city.left_out.buildings]) # one made way for the university
	var newer := CityData.estates()
	ok(newer.all(func(n): return CityData.BUILDINGS.any(func(b): return b.kind == n.kind and Vector2(b.at[0] - n.at[0], b.at[1] - n.at[1]).length() < 7.0)), "and %d newer ones" % newer.size())
	for n in newer:
		var many := city.addresses.filter(func(a): return "TT " in a.label and a.door.distance_to(Vector2(n.at[0], n.at[1])) < 16.0).size()
		ok(many >= 1, "parcels go to %s (%d doors)" % [TapThe.estate(Vector2(n.at[0], n.at[1])), many])
	for n in CityData.nam_dong(): # the estate round the park in Nam Đồng
		var c := Vector2(n.at[0], n.at[1])
		ok(CityData.BUILDINGS.any(func(b): return b.kind == n.kind and c.distance_to(Vector2(b.at[0], b.at[1])) < 0.5), "%s stands in Nam Đồng" % n.kind)
		ok(TapThe.estate(c) == "NAM ĐỒNG" and city.addresses.any(func(a): return "TT Nam Đồng" in a.label and a.door.distance_to(c) < 16.0), "and parcels go to %s" % c)
	for b in flats:
		var doors := city.addresses.filter(func(a): return "TT " in a.label and a.door.distance_to(Vector2(b.at[0], b.at[1])) < 16.0)
		ok(doors.size() == 3, "parcels go to %s (%d doors)" % [TapThe.estate(Vector2(b.at[0], b.at[1])), doors.size()])
	for p in city.pois:
		var want := Vector2(p.data.at[0], p.data.at[1])
		ok(p.stop.distance_to(want) < 60.0, "%s is near its authored spot (%d m, at %s)" % [p.name, p.stop.distance_to(want), p.stop])
		ok(city.solid.push_out(p.stop, 1.0)[1] == Vector2.ZERO, "%s stop is clear" % p.name)
	var blocked := 0
	for a in city.addresses:
		if city.solid.push_out(a.stop, 0.5)[1] != Vector2.ZERO:
			blocked += 1
	ok(blocked == 0, "%d drop points sit inside obstacles" % blocked)
	# every road can be ridden end to end down the middle
	for e in g.streets:
		if e.closed:
			continue
		var lat := e.inner + 1.5 if e.inner > 0.0 else 0.0 # beside the ramp of a flyover
		var from := RoadGraph.RING if g.rings.has(e.a) else 0.5 # not over the island of a roundabout
		var till := e.length - (RoadGraph.RING if g.rings.has(e.b) else 0.5)
		var f := city.solid.ray(e.at(from, lat), e.at(till, lat), 0.0)
		var hit := e.at(lerpf(from, till, f), lat)
		if f < 1.0:
			for i in city.solid._near(hit - Vector2.ONE, hit + Vector2.ONE):
				if city.solid.c[i].distance_to(hit) < city.solid.h[i].length() + 1.0:
					print("  box ", city.solid.c[i], city.solid.h[i], city.solid.height[i])
		ok(f >= 1.0, "%s blocked at %s" % [e.name, hit])
	# landmarks stay off the roads and every new district has customers
	for p in CityData.problems(g):
		ok(false, "%s at %s" % [p[2], p[3].round()])
	ok(g.islands.is_empty() and city.left_out.buildings.is_empty(), "nothing is left off the built-in map")
	_heights(g, city)
	_sandbank(g)
	_canal(g, city)
	_south_side(g, city)
	_balanced(g, city)
	_soaked()
	_exposed(g, city)
	_airport_side(g, city)
	_closed(g, city)
	_works(g, city)
	_sites(g, city)
	var told := {}
	for d in range(1, Facts.ALL.size() + 1):
		told[Facts.of(d)] = true
	ok(told.size() == Facts.ALL.size(), "each fun fact once before any comes back")
	var orders := {}
	for luck in 20:
		orders[str(range(1, 6).map(func(d): return Facts.of(d, luck)))] = true
	ok(orders.size() == 20, "every career tells them in another order")
	for d in 40:
		ok(range(d + 1, d + Facts.ALL.size()).all(func(o): return Facts.of(o) != Facts.of(d)), "none comes back soon after day %d" % d)
	for l in Facts.ALL:
		ok(l.length() <= 128, "short enough for the paper: " + l)
		ok(Paper.in_lines(l, 318.0).size() <= 3, "three lines at most, laid wide: " + l)
	for k in Weather.KINDS:
		ok(Chatter.TALK.has(k), "something to say about " + k)
	for k in ["brewing", "cleared", "convoy"]:
		ok(Chatter.TALK.has(k), "something to say about " + k)
	_west_lake(g, city)
	_far_bank(g, city)
	_edges(g, city)
	_dead_ends(g, city)
	_ba_dinh(g, city)
	_editing()
	_lakes(g, city)
	var homes := {}
	for a in city.addresses:
		homes[a.district] = homes.get(a.district, 0) + 1
	var gates := 0
	for n in g.nodes.size():
		if Riverside.gate_road(g, n):
			gates += 1
			for ei in g.node_edges[n]:
				var lane := g.edges[ei]
				if not Riverside.here(lane):
					continue
				var free := true
				for i in 60 if lane.name != LongBien.ROAD else 20: # a bike must fit through the wall
					var at := lane.at(8.0 + i * 0.25 if lane.a == n else lane.length - 8.0 - i * 0.25)
					free = free and not city.solid.overlaps(at, lane.dir, Vector2(0.5, 0.5))
				ok(free, "gate open: " + lane.name)
	ok(gates == 11, "eleven gates through the dyke: %d" % gates)
	_under_bridges(g, city)
	var wet := 0
	for a in city.addresses:
		if a.district == Riverside.DISTRICT and a.stop.x > Riverside.shore(a.stop.y) - 3.0:
			wet += 1
	ok(wet == 0 and homes.get(Riverside.DISTRICT, 0) > 100, "riverside customers on dry land: %d of %d wet" % [wet, homes.get(Riverside.DISTRICT, 0)])
	ok(homes.size() == CityData.DISTRICTS.size(), "customers in every district: %s" % homes)
	print("customers per district ", homes)
	# street trade: every kind of stall exists, and none reaches into a road
	ok(city.stalls.size() == CityBuilder.STALLS.size(), "all stalls present: %s" % city.stalls)
	print("stalls ", city.stalls)
	var fixers := city.stall_spots.filter(func(s): return s[2] == "sua_xe")
	var alone := 0
	for e in g.edges:
		if not e.hill and fixers.all(func(s): return s[0].distance_to((e.pa + e.pb) * 0.5) > 200.0):
			alone += 1
	print("mechanics: %d, roads further than 200 m from one: %d" % [fixers.size(), alone])
	ok(fixers.size() > 20 and alone < g.edges.size() / 20, "%d mechanics, %d roads far from one" % [fixers.size(), alone])
	var in_road := 0
	var in_alley := 0
	for s in city.stall_spots:
		var size: Array = CityBuilder.STALLS[s[2]]
		var by := g.edges[s[3]]
		if by.type == CityData.ALLEY and Geometry2D.get_closest_point_to_segment(s[0], by.pa, by.pb).distance_to(s[0]) < 6.0: # these stand in the alley, but must leave a lane and stay out of other roads
			in_alley += 1
			var own := g.edges[s[3]]
			var bad: bool = absf((s[0] - own.pa).dot(own.right)) - size[1] < Traffic.ALLEY_LANE
			for c in [-1.0, 1.0]:
				var corner: Vector2 = s[0] + s[1] * size[0] * c
				for ei in g.near(corner):
					var o := g.edges[ei]
					if ei != own.id and Geometry2D.get_closest_point_to_segment(corner, o.pa, o.pb).distance_to(corner) < o.half - 0.4:
						bad = true
			in_road += int(bad)
			continue
		for c in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			if not city._off_road(s[0] + s[1] * size[0] * c.x + s[1].orthogonal() * size[1] * c.y, 0.0):
				in_road += 1
				break
	print("stalls in alleys ", in_alley)
	ok(in_alley > 800 and in_alley < 1700, "alleys are lively, not packed: %d" % in_alley)
	ok(in_road == 0, "%d stalls stick out into a road" % in_road)
	for kind in ["cafe", "pho", "banh_mi_stand"]:
		ok(city.stalls.get(kind, 0) >= 40, "plenty of %s: %d" % [kind, city.stalls.get(kind, 0)])
	var poked := 0 # power poles standing in someone's soup
	for e in g.streets:
		for at in city._poles(e):
			if e.type == CityData.ALLEY:
				continue
			var pole := e.at(at, (e.half + 0.45) * city._pole_side(e))
			for s in city.stall_spots:
				var size: Array = CityBuilder.STALLS[s[2]]
				var d: Vector2 = pole - s[0]
				if absf(d.dot(s[1])) < size[0] and absf(d.dot(s[1].orthogonal())) < size[1]:
					poked += 1
	ok(poked == 0, "%d poles stand in a stall" % poked)
	# two minutes of Old Quarter traffic with bicycles and xích lô in the mix
	var tr := Traffic.new()
	add_child(tr)
	tr.setup(g)
	tr.rng.seed = 5
	tr.player_pos = Vector2(48, -100)
	tr.refill()
	var seen := {}
	var still := 0.0
	var astray := 0
	for i in 3600:
		tr.step(1.0 / 30.0, 600.0)
		if i % 60 == 0:
			still += tr.standing() / 60.0
			for a in tr.agents:
				seen[Traffic.MODEL[a.kind]] = seen.get(Traffic.MODEL[a.kind], 0) + 1
				if not a.turning and absf(a.lat) > a.edge.half + 0.5:
					astray += 1
	for k in ["bicycle", "bicycle_load", "xich_lo"]:
		ok(seen.get(k, 0) > 20, "%s rides the Old Quarter" % k)
	ok(astray == 0, "%d vehicles strayed off the road" % astray)
	ok(still < 0.4, "traffic keeps moving: %.2f standing" % still)
	var looks := {}
	for i in 2400:
		for kind in Traffic.BODIES:
			var a := tr.make(kind)
			looks[a.look] = looks.get(a.look, 0) + 1
	var calm := Traffic.Walker.new()
	var rough := Traffic.Walker.new()
	rough.look = 3
	var on_foot := {}
	for i in 1500:
		tr.walkers.clear()
		tr._spawn_walker(0.0)
		for q in tr.walkers:
			on_foot[q.look] = true
	tr.walkers.clear()
	ok(on_foot.size() == Traffic.WALKERS.size(), "every look is seen on foot: %s" % [on_foot.keys()])
	ok(not Traffic.tough(calm) and Traffic.tough(rough) and Traffic.TOUGHS.all(func(k): return Traffic.BODIES[Traffic.BIKE].any(func(q): return q[0] == k)), "you can tell who has a temper")
	for kind in Traffic.BODIES:
		ok(absf(Traffic.BODIES[kind].reduce(func(n, q): return n + q[1], 0.0) - 1.0) < 0.001, "shares of kind %d add up" % kind)
		for q in Traffic.BODIES[kind]:
			ok(looks.get(q[0], 0) > 5, "%s is in the traffic (%d)" % [q[0], looks.get(q[0], 0)])
			var box := Models.get_mesh(q[0]).get_aabb()
			ok(maxf(-box.position.z, box.end.z) <= Traffic.HALF_LEN[kind] + 0.1 and box.end.x <= Traffic.HALF_WID[kind] + 0.05 and box.position.y > -0.05, "%s fits the room its kind has" % q[0])
	print("traffic mix ", seen, " standing %.2f" % still)
	tr.queue_free()
	_railway(g, city)
	# alley houses are tall
	var tall := 0.0
	var many := 0
	for h in city._houses:
		var near: RoadGraph.Edge = g.edges[g.locate(h[0] + h[1] * (h[3] + 1.5)).edge]
		if near.type == CityData.ALLEY and not Riverside.here(near) and not FarBank.here(near): # the shacks by the river and the villages are low
			tall += h[4] / 3.3
			many += 1
	ok(tall / many > 4.5, "alley houses average %.1f floors" % (tall / many))
	print("alley houses: %d, %.1f floors on average" % [many, tall / many])
	# parks, squares and temples, and the avenues with tall trees
	var greens := CityData.BUILDINGS.filter(func(b): return b.has("label") and b.kind != "lake_hotel" and not Landmarks.KINDS[b.kind].has("civic"))
	ok(greens.size() == CityData.GREENS.size() - 2 + CityData.BLOCK_THINGS.filter(func(b): return b.has("label")).size(), "%d parks, squares and temples" % greens.size())
	for b in greens:
		var q := Landmarks.plot(b)
		ok(not CityData.BUILDINGS.any(func(o):
			var p := Landmarks.plot(o)
			var one := CollisionGrid.new()
			one.add(p[0], p[1], p[2])
			return o != b and one.overlaps(q[0], q[1], q[2])), "%s has its ground to itself" % b.label)
		var level := Terrain.h(q[0])
		for x: float in [-1.0, 0.0, 1.0]:
			for y: float in [-1.0, 0.0, 1.0]:
				var p: Vector2 = q[0] + q[1] * q[2].x * x + q[1].orthogonal() * q[2].y * y
				ok(absf(Terrain.h(p) - level) < 0.1, "%s lies flat" % b.label)
				ok(g.streets.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > e.half), "%s is off the road" % b.label)
		# you can ride in at the front
		var front: Vector2 = Vector2.DOWN.rotated(deg_to_rad(b.turn))
		ok(city.solid.ray(q[0] + front * (q[2].y + 1.0), q[0] + front * (q[2].y - minf(2.4, q[2].y * 0.3)), 0.0) >= 1.0, "%s is open at the front" % b.label)
	print("tall street trees: ", city.tall_trees)
	ok(city.tall_trees > 500, "the avenues are lined with tall trees")
	for n in ["Phan Đình Phùng", "Hoàng Diệu", "Trần Hưng Đạo"]:
		for side in [-1, 1]:
			var many_t := 0
			var road := 0.0
			for e in g.streets:
				if e.name == n:
					road += e.length
					for i in int(e.length):
						many_t += int(city.solid.overlaps(e.at(i + 0.5, (e.half + 0.8) * side), e.dir, Vector2(0.1, 0.1)))
			ok(many_t > road / 30.0, "%s has them on both sides" % n)
	var bare_map := CityData.built_in() # a map from before there were any
	_unblock(bare_map)
	bare_map.buildings = bare_map.buildings.filter(func(b): return not b.has("label"))
	bare_map.buildings.append({"kind": "statue", "at": [-284, -269], "turn": 0, "scale": 1})
	CityData._plant(bare_map)
	ok(bare_map.buildings.filter(func(b): return b.has("label")).size() == CityData.GREENS.size() - 1, "a saved map gets them, but never on top of what somebody built")
	var older := CityData.built_in() # and one from before the newer housing
	older.version = 7
	_unblock(older)
	older.buildings = older.buildings.filter(func(b): return not b in CityData.estates() and not b in CityData.nam_dong())
	for b in older.buildings:
		if b.kind == "tap_the_long":
			b.kind = "tap_the"
	var first: Array = CityData.ESTATES[0]
	older.buildings.append({"kind": "tap_the", "at": [first[2], first[3]], "turn": first[4], "scale": 1})
	CityData._settle(older)
	ok(older.buildings.filter(func(b): return b.kind == "tap_the_long").size() == 3 + 4 and older.buildings.filter(func(b): return b.kind == "tap_the_great").size() == 6, "a saved map gets the newer blocks, but not on top of its own")
	ok(older.buildings.any(func(b): return b.kind == "tap_the" and b.at == [first[2], first[3]]), "and what somebody put down stays what it was")
	# where a back looks out on something, the house has two fronts
	var views := {}
	var bare := 0
	for i in city._houses.size():
		var view: String = city.two_fronts.get(i, "")
		views[view] = views.get(view, 0) + 1
		var h: Array = city._houses[i]
		if view != "":
			var foot: Vector2 = h[0] - h[1] * (h[3] + 0.55)
			for hit in city.solid.all_hits(foot, h[1].orthogonal(), Vector2(h[2] - 0.2, 0.45)): # a tree or a pole may stand there, as in any street
				if city.solid.height[hit] > 2.5 and minf(city.solid.h[hit].x, city.solid.h[hit].y) > 0.6:
					bare += 1
					print("in the way of a second front: ", h[0], " ", city.solid.c[hit], " ", city.solid.h[hit], " ", city.solid.height[hit])
	print("second fronts: ", views)
	ok(views.get("lake", 0) > 10 and views.get("road", 0) > 10 and views.get("open", 0) > 10, "houses have a second front on water, roads and open ground")
	var turns := {}
	var askew := 0
	for i in city.corners:
		var sides: Array = city.corners[i]
		turns[sides.size()] = turns.get(sides.size(), 0) + 1
		for f in sides: # a street or water within reach of every one of them
			var foot := Backs._mid(city._houses[i], f)
			var far: float = Backs.REACH if f == 2 else Backs.NEAR
			var way := Backs.way(city._houses[i], f)
			askew += int(not range(0, int(far * 2.0) + 1).any(func(n):
				var p: Vector2 = foot + way * n * 0.5
				return g.streets.any(func(e): return absf((p - e.pa).dot(e.right)) < 30.0 and Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < e.half + RoadGraph.WALK[e.type] + 0.5) or CityData.LAKES.any(func(l): return CityData.in_lake(l, p, 0.5))))
	print("corner houses by extra fronts: ", turns)
	ok(turns.get(1, 0) > 100 and turns.get(2, 0) > 5, "houses turn the corner in an L, and some in a U")
	ok(askew == 0, "their extra fronts are on a street or a lake (%d are not)" % askew)
	ok(bare == 0, "a second front has room for its balconies (%d have not)" % bare)
	# a flyover hides whoever is underneath, and nobody else
	var toward := Vector2(sin(PI / 4), cos(PI / 4))
	var rise := tan(0.6155)
	for o in city.overhead:
		var under := o.edge.at(o.length * 0.5) if o.edge != null else o.a + o.dir * o.length * 0.5
		if o.edge != null and o.edge.bridge:
			under = o.a + o.dir * 40.0
			if o.edge.lane: # too narrow to hide somebody who is not right behind it
				continue
		var spot := under - toward * 3.0
		if o.edge == null:
			if o.bottom < 2.0: # a wall or a bank, too low to hide anybody
				continue
			spot = under - toward * ((o.bottom + o.top) * 0.5 - 0.85) / rise
		ok(city.covered(spot, o.edge.base if o.edge != null else 0.0, toward, rise), "a deck hides the rider below")
		if o.edge != null:
			ok(not city.covered(under, o.edge.top(o.length * 0.5), toward, rise, o.edge.id), "but not whoever rides on it")
	# vehicles are solid, even the ones edging out of a knot
	var jam := Traffic.new()
	jam.setup(g)
	var lane: RoadGraph.Edge = g.edges[g.locate(Vector2(-225, 320)).edge]
	var car := jam.make(Traffic.CAR)
	car.edge = lane
	car.fwd = true
	car.dir = lane.dir
	car.s = lane.length * 0.5
	car.lat = 3.0
	car.pos = lane.at(car.s, car.lat)
	car.ghost = 1.8
	jam._hash[Vector2i(floori(car.pos.x / Traffic.HASH), floori(car.pos.y / Traffic.HASH))] = [car]
	ok(not jam.contact(car.pos - lane.dir * 2.2, 0.35).is_empty(), "a car edging out of a jam is solid")
	jam.agents.append(car)
	jam.make_way(car.pos - lane.dir * 2.6)
	ok(not jam.contact(car.pos - lane.dir * 2.2, 0.35).is_empty(), "and still is when you push at it")
	ok(jam.contact(car.pos + lane.dir * 1.9, 0.35)[1].dot(lane.dir) > 0.9, "out of its front you come out in front")
	# a car does not wait for ever behind something that stands in its lane, and never goes through it
	jam.agents.clear()
	jam.density = 0.0
	jam.player_pos = car.pos - lane.right * 40.0
	car.lat = 1.9
	car.want_lat = 1.9
	car.s = lane.length * 0.5 - 9.0
	car.pos = lane.at(car.s, car.lat)
	car.speed = 4.0
	car.ghost = 0.0
	var parked := jam.make(Traffic.BIKE)
	parked.edge = lane
	parked.fwd = true
	parked.visiting = true
	parked.dir = lane.dir
	parked.s = lane.length * 0.5
	parked.lat = 1.7
	parked.pos = lane.at(parked.s, parked.lat)
	jam.agents.append_array([car, parked])
	var through := 0.0
	var waited := 0.0
	while waited < 25.0 and not car.turning and car.edge == lane and car.s < parked.s + 4.0:
		jam.step(1.0 / 60.0, 600.0)
		waited += 1.0 / 60.0
		through = maxf(through, Traffic._touching(car, car.pos, car.dir, parked))
	ok(waited < 20.0, "a car goes round a bike that stands in its lane (%.0f s)" % waited)
	ok(through < 0.05, "without touching it (%.2f)" % through)
	jam.free()
	# food: every seller has a price, and each perk does what the prompt says
	GS.start_day()
	GS.money = 100
	for kind in GS.MENU:
		ok(CityBuilder.STALLS.has(kind) and city.stalls.get(kind, 0) > 0, "%s is sold somewhere" % kind)
	var slow := [GS.top_speed(), GS.pace(), GS.balance()]
	var tiring := GS.effort(1000.0)
	GS.pay_meal("cafe")
	GS.finish_meal("cafe")
	GS.pay_meal("pho")
	GS.finish_meal("pho")
	ok(GS.money == 55 and GS.day_log.food == 45, "meals are paid for")
	ok(GS.top_speed() > slow[0] * 1.09 and GS.pace() > slow[1] and GS.balance() > slow[2], "coffee is faster, phở steadier")
	ok(is_equal_approx(GS.effort(1000.0), tiring * 0.85) and is_equal_approx(GS.effort(1000.0, false), tiring), "coffee tires you 15% less")
	GS.bed_dist = 1000.0
	ok(GS.bed_need() > tiring and GS.energy == 1.0, "the way to bed does not count on it, and food itself gives no stamina")
	ok(GS.pace(GS.perks.awake + 1.0) == slow[1], "the planner knows when coffee wears off")
	ok(GS.sick("full") == 0.0 and GS.sick("awake") == 0.0, "one of each does no harm")
	ok(not GS.one_too_many("tra_da") and GS.one_too_many("cafe") and GS.one_too_many("pho") and GS.no_sale("pho") == "", "a second is sold, with a warning")
	GS.finish_meal("banh_mi")
	ok(GS.sick("full") == 0.0, "a snack on top is fine")
	var till: float = GS.perks.awake
	GS.finish_meal("cafe")
	var second := GS.sick("awake")
	GS.finish_meal("cafe")
	ok(second > 0.4 and GS.sick("awake") > second and GS.sick("full") == 0.0 and GS.perks.awake >= till and GS.has_perk("awake"), "too much coffee makes you dizzy, and more makes it worse")
	GS.finish_meal("pho")
	ok(GS.sick("full") > 0.4, "too much food makes you sluggish")
	var now := GS.minute
	GS.minute = GS.sick_until("full") + 1.0
	ok(GS.sick("full") == 0.0 and GS.sick_until("full") - now < 300.0, "until it has gone down, after %d minutes" % int(GS.sick_until("full") - now))
	GS.minute = now
	GS.settles = {"full": 0.0, "awake": 0.0}
	GS.perks.full = now + 480.0
	GS.perks.awake = now + 360.0
	GS.bites.full = ["pho", 480.0]
	ok(GS.bites.full == ["pho", 480.0], "a snack does not cut a long meal short")
	GS.minute += 75.0
	ok(GS.has_perk("full") and GS.has_perk("awake"), "both last a good while")
	GS.minute = GS.perks.full - 1.0
	ok(GS.no_sale("pho") == "" and not GS.has_perk("awake"), "perks wear off")
	var had_on: Dictionary = GS.worn.duplicate()
	GS.perks = {"full": 0.0, "awake": 0.0}
	GS.finish_meal("pho")
	GS.finish_meal("cafe")
	var usual := [GS.perks.full - GS.minute, GS.balance(), GS.top_speed(), GS.effort(1000.0)]
	GS.worn.hat = "chef"
	ok(is_equal_approx(GS.balance(), usual[1] + 0.4) and GS.top_speed() == usual[2] and GS.effort(1000.0) == usual[3], "a chef's hat makes food work 20% better, not drinks")
	GS.worn.hat = "bowl"
	ok(is_equal_approx(GS.balance(), usual[1] + 0.4) and is_equal_approx(GS.meal_lasts("pho"), 576.0) and GS.meal_lasts("banh_mi") == 180.0 and GS.meal_lasts("tra_da") == 120.0, "a phở bowl hat is for phở")
	GS.finish_meal("pho")
	ok(is_equal_approx(GS.perks.full - GS.minute, 576.0) and is_equal_approx(GS.bites.full[1], 576.0), "which lasts 20% longer")
	GS.bites.full[0] = "banh_mi"
	ok(GS.balance() == usual[1], "and bánh mì works as ever")
	GS.worn = {"hat": "", "watch": "", "clothes": "trada", "phone": "", "mask": ""}
	ok(is_equal_approx(GS.meal_lasts("tra_da"), 144.0) and is_equal_approx(GS.meal_lasts("cafe"), 432.0) and GS.meal_lasts("pho") == 480.0, "a trà đá T-shirt is for drinks")
	GS.worn.clothes = "apron"
	ok(GS.meal_lasts("tra_da") == 120.0 and is_equal_approx(GS.meal_lasts("alley_food"), 432.0) and is_equal_approx(GS.meal_lasts("pho"), 576.0), "a cook's apron is for food")
	GS.worn = had_on
	GS.money = 3
	ok(GS.no_sale("cafe") != "", "no credit")
	var unreachable := 0
	for ei in city.stalls_on:
		for s in city.stalls_on[ei]:
			var e := g.edges[ei]
			var at: float = (s[0] - e.pa).dot(e.dir)
			var lat: float = (s[0] - e.pa).dot(e.right)
			var spot := e.at(at, signf(lat) * (e.half - 0.9))
			if city.stall_near(spot, ei).is_empty() or g.locate(spot).edge != ei:
				unreachable += 1
	ok(unreachable == 0, "%d stalls cannot be ordered from at the kerb" % unreachable)
	# after ten most sellers go home, with their stalls, and come back at dawn
	var early: Array = city.stall_spots.filter(func(s): return city._going.has(s[0]))
	print("stalls %d, home after 22:00: %d" % [city.stall_spots.size(), early.size()])
	ok(early.size() > city.stall_spots.size() * 0.6 and early.size() < city.stall_spots.size() * 0.9, "most sellers go home at night")
	var marks := city.seller_marks().size()
	var cleared := city.solid.off.size() # the walls of houses that made way for something
	city.keep_hours(1319.0, Vector2.INF, true)
	ok(city.shut.is_empty(), "all open until 22:00")
	var shop: Array = early.filter(func(s): return GS.MENU.has(s[2]) and g.edges[s[3]].type > 0)[0]
	for i in 600:
		city.keep_hours(1330.0, shop[0])
	ok(not city.shut.has(shop[0]) and city.shut.size() > 100, "nobody vanishes in front of you")
	city.keep_hours(1330.0, Vector2.INF, true)
	ok(city.shut.size() == city._going.size() and city.seller_marks().size() < marks, "then they are gone, also from the map")
	ok(city.solid.first_hit(shop[0], shop[1], Vector2(0.2, 0.2)) < 0, "and out of the way")
	ok(city.stall_near(shop[0], shop[3]).is_empty() or city.stall_near(shop[0], shop[3])[0] != shop[0], "and sell nothing")
	city.keep_hours(301.0, Vector2.INF, true)
	ok(city.shut.is_empty() and city.solid.off.size() == cleared and city.solid.first_hit(shop[0], shop[1], Vector2(0.2, 0.2)) >= 0, "open again at five")
	GS.start_day()
	ok(GS.perks.full == 0.0, "a new day starts hungry")
	# weather: a mix of days, and water only where the ground is low
	var seen_sky := {}
	var worst := 0.0
	var wet_days := 0
	for d in range(1, 61):
		GS.weather.roll(d)
		var peak := 0.0
		for i in 73:
			seen_sky[GS.weather.kind(420.0 + i * 10.0)] = true
			peak = maxf(peak, GS.weather.water(420.0 + i * 10.0))
		worst = maxf(worst, peak)
		wet_days += int(peak > 0.3)
	ok(seen_sky.size() == Weather.KINDS.size(), "every kind of weather turns up: %s" % [seen_sky.keys()])
	ok(worst > 0.85 and wet_days >= 15 and wet_days <= 40, "%d of 60 days flood, the worst to %.2f" % [wet_days, worst])
	print("flood days %d of 60, worst %.2f" % [wet_days, worst])
	var wet_nights := 0
	var bad_nights := 0
	for d in range(1, 101):
		GS.weather.roll(d)
		var hardest := 0.0
		for m in range(1170, 1800, 10):
			hardest = maxf(hardest, GS.weather.rain(m))
		wet_nights += int(hardest > 0.1)
		bad_nights += int(hardest > 0.85)
		var starts: Array = GS.weather.plan.map(func(q): return q[0])
		var sorted_ := starts.duplicate()
		sorted_.sort()
		if starts != sorted_ or GS.weather.rain(1799.0) > 0.0:
			ok(false, "day %d keeps its order and is dry by dawn: %s" % [d, GS.weather.plan])
	ok(wet_nights >= 25 and wet_nights <= 55 and bad_nights >= 6, "%d of 100 nights are wet, %d of them stormy" % [wet_nights, bad_nights])
	print("wet nights %d of 100, stormy %d" % [wet_nights, bad_nights])
	GS.weather.force("sunny", 0.0)
	GS.weather.carry_on("cloudy", 360.0, 0.6)
	ok(GS.weather.water(360.0) > 0.3 and GS.weather.water(700.0) == 0.0, "water left by the night drains in the morning")
	for d in range(1, 40): # the forecast at the start of the day
		GS.weather.roll(d)
		var whole := GS.weather.blocks(420.0, GS.DAWN)
		var wet_told := whole.any(func(o): return o[2] in ["drizzle", "rain", "thunder", "storm", "typhoon", "super"])
		if whole.size() != 6 or whole[0][0] != 420.0 or whole[0][1] != 660.0 or whole[-1][1] != GS.DAWN or wet_told != GS.weather.plan.any(func(q): return Weather.KINDS[q[1]].rain > 0.0):
			ok(false, "forecast for day %d: %s" % [d, whole])
	ok(GS.weather.blocks(1080.0, GS.DAWN).size() == 3 and GS.weather.blocks(GS.NOON, GS.DAWN)[0][0] == GS.NOON, "a shorter forecast for those who start late")
	GS.weather.roll(1)
	ok(GS.weather.flood_from(420.0) < 0.0, "the first day stays above water")
	var low := 0
	var rails_low := 0
	for e in g.edges:
		low += int(e.lowest > 0.0)
		rails_low += int(e.rail and e.lowest > 0.0)
	ok(low > g.edges.size() / 10 and low < g.edges.size() / 2 and rails_low == 0, "%d of %d roads can flood" % [low, g.edges.size()])
	var here := {"edge": g.locate(Vector2(-350, 316)).edge, "s": 5.0}
	var there := {"edge": g.locate(Vector2(-520, 314)).edge, "s": 5.0}
	GS.weather.force("storm", 0.0)
	var dry: Dictionary = g.path_to(g.explore(here, 640.0), there)
	GS.weather.force("storm", 1.0)
	var flooded: Dictionary = g.path_to(g.explore(here, 640.0), there)
	ok(flooded.time > dry.time * 1.1, "the planner allows for floods: %d s, was %d s" % [flooded.time, dry.time])
	print("across Thái Hà: %d s dry, %d s flooded, %s" % [dry.time, flooded.time, "same way" if flooded.edges == dry.edges else "goes round"])
	ok(Weather.depth(Weather.bowl(Vector2(-425, 320)), 1.0) > 0.4 and Weather.depth(Weather.bowl(Vector2(245, 90)), 1.0) == 0.0, "deep in Thái Hà, dry on the dyke")
	var sheet := FileAccess.get_file_as_string("res://shaders/flood.gdshader")
	ok("deep = %s *" % Weather.DEPTH in sheet, "the water you see is as deep as the water you ride through")
	GS.weather.force("sunny")
	# falls: a bad one costs far more than a knock, and repairs work when broke
	var was := [GS.condition, GS.money, GS.cargo]
	GS.condition = 1.0
	GS.day_log = {"repair": 0}
	GS.cargo = [{"frag": 1.0, "cond": 1.0, "kg": 1, "slots": 1}, {"frag": 0.0, "cond": 1.0, "kg": 1, "slots": 1}]
	GS.hurt(10.0)
	var knock := 1.0 - GS.condition
	GS.condition = 1.0
	GS.fall(10.0)
	ok(1.0 - GS.condition > knock * 4.0, "a fall takes %.0f%% of the bike" % ((1.0 - GS.condition) * 100))
	ok(GS.cargo[0].cond < 0.3 and GS.cargo[1].cond < 0.9 and GS.cargo[1].cond > 0.7, "and damages all the cargo")
	GS.money = 10
	var worn := GS.condition
	ok(GS.repair() and GS.money == 0 and GS.condition > worn and GS.condition < 1.0, "a part repair for what you can afford")
	for i in 5:
		GS.fall(16.0)
	ok(GS.condition == 0.0 and GS.top_speed() > 5.0, "a wreck still rolls")
	GS.condition = was[0]
	GS.money = was[1]
	GS.cargo = was[2]
	var kinds := {}
	for t in 5:
		GS.reset()
		GS.delivered_total = GS.LEVELS[t][0]
		GS.owned.trau150 = GS._new_bike("trau150")
		GS.owned.trau150.lv[0] = 2
		ok(GS.ride_bike("trau150") and GS.capacity() == 26, "the workhorse carries most")
		GS.start_day()
		for w in GS.offers:
			ok(GS.offers[w].size() == 6 + t, "stock size")
			for p in GS.offers[w]:
				kinds[p.kind] = true
				ok(p.fee > 0 and p.due > GS.minute + p.direct, "parcel is feasible: %s" % p.name)
	ok(kinds.size() == GS.KINDS.values().filter(func(k): return not k.has("special")).size(), "every kind shows up: %s" % [kinds.keys()])
	# loading, planning, optimising
	var home := GS.poi("ga")
	var from := {"edge": home.edge, "s": home.s}
	for w in ["ga", "chohom"]:
		for p in GS.offers[w].duplicate():
			GS.load_parcel(w, p)
	ok(GS.used() <= GS.capacity(), "capacity respected")
	ok(GS.route.size() == GS.cargo.size(), "one stop per parcel")
	var cost := func() -> float:
		var late := 0.0
		var sim := GS.simulate(from, GS.route)
		for i in sim.size():
			late += maxf(0.0, sim[i].eta - GS.parcel(GS.route[i].pkg).due)
		return sim[-1].eta - GS.minute + late * 6.0
	var before: float = cost.call()
	var t0 := Time.get_ticks_msec()
	GS.optimise(from)
	print("optimise %d stops: %d ms, cost %.0f -> %.0f" % [GS.route.size(), Time.get_ticks_msec() - t0, before, cost.call()])
	ok(cost.call() <= before * 1.02, "optimiser does not make things worse")
	GS.toggle_poi("f1")
	GS.move_stop(GS.route.size() - 1, 0)
	ok(GS.route[0] == {"poi": "f1"}, "stops can be reordered")
	GS.toggle_poi("f1")
	# paying out
	var p0: Dictionary = GS.cargo[0]
	var m0 := GS.money
	var r := GS.deliver(p0)
	ok(GS.money == m0 + r.gain and r.gain >= p0.fee - 1, "on-time pay")
	var p1: Dictionary = GS.cargo[0]
	p1.due = GS.minute - 60.0
	r = GS.deliver(p1)
	ok(r.gain < p1.fee and GS.streak == 0, "late pay is cut and breaks the streak")
	var back: Dictionary = GS.cargo[0]
	var stock: int = GS.offers[back.from].size()
	GS.unload_parcel(back)
	ok(GS.offers[back.from].size() == stock + 1 and not GS.route.has({"pkg": back.id}), "parcels can be put back")
	# shopping, failing and saving
	GS.money = 1000
	_gym()
	_gear()
	_bank()
	_bikes()
	GS.fuel = 0.5
	GS.money = 5
	ok(GS.refuel() and GS.money == 0 and GS.fuel < 1.0, "partial refuel when short of cash")
	# pavement mechanics: a little back, never a full repair, and never far away
	GS.money = 100
	GS.condition = 0.5
	ok(GS.no_sale("sua_xe") == "", "a worn bike can be patched")
	var spent: int = GS.day_log.repair
	GS.pay_meal("sua_xe")
	GS.finish_meal("sua_xe")
	ok(is_equal_approx(GS.condition, 0.6) and GS.money == 75 and GS.day_log.repair == spent + 25, "patched up to 60%% for 25k (%.2f)" % GS.condition)
	ok(GS.no_sale("sua_xe") != "", "but no further")
	GS.condition = 0.9
	GS.finish_meal("sua_xe")
	ok(GS.condition == 0.9, "and a sound bike is never made worse")
	GS.condition = 1.0
	# nothing ever takes more than you have
	GS.money = 30
	var fined: int = GS.day_log.fines
	GS.fine(80, "test")
	ok(GS.money == 0 and GS.day_log.fines == fined + 30, "a fine takes what you have and no more: %d" % GS.money)
	GS.fine(150, "test")
	ok(GS.money == 0 and GS.day_log.fines == fined + 30, "and nothing from an empty purse")
	GS.fuel = 0.05
	ok(GS.refuel() and is_equal_approx(GS.fuel, 0.3) and GS.money == 0, "a little fuel for free when broke and empty")
	ok(not GS.repair() and not GS.refuel() and not GS.train("stamina") and not GS.buy_bike("gio155") and not GS.buy_part("co50", 0), "without money nothing else is sold")
	for t in CityData.SHOP_SIGNS:
		ok(Glyphs.trade(t) != "", "an icon for " + t)
	var parts := Menus.version().split(".")
	ok(parts.size() == 3 and Array(parts).all(func(n): return n.is_valid_int()), "a version number: " + Menus.version())
	_calendar()
	_paper()
	_bottles_and_wind()
	for k in GS.MENU:
		ok(Glyphs.ART.has(Glyphs.STALL.get(k, "")), "an icon for " + k)
	for k in Weather.KINDS:
		ok(Glyphs.ART.has(k), "an icon for " + k)
	for t in Glyphs.ART:
		Glyphs.tex(t)
	# the radio: every station records a tune that is neither silent nor distorted
	var jobs := []
	var makers := []
	for i in Lofi.STATIONS.size():
		var job := Thread.new()
		makers.append(Lofi.new()) # a thread does not keep it alive
		job.start(makers[i].record.bind(i, 7))
		jobs.append(job)
	for i in jobs.size():
		var tape: PackedByteArray = jobs[i].wait_to_finish()
		var samples := tape.size() / 2
		var clipped := 0
		var power := 0.0
		for j in range(0, samples, 5):
			var v := tape.decode_s16(j * 2) / 32768.0
			power += v * v
			clipped += 1 if absf(v) > 0.97 else 0
		var loud := sqrt(power * 5.0 / maxi(1, samples))
		ok(samples > 60 * Lofi.RATE and loud > 0.08 and loud < 0.25 and clipped < samples / 2000, "radio %s: %d s, loudness %.2f, %d clipped" % [Lofi.STATIONS[i].name, samples / Lofi.RATE, loud, clipped])
	GS.money = 500
	var lost := GS.make_parcel("parcel", CityData.WAREHOUSES[0])
	GS.cargo = [lost]
	GS.close_day()
	ok(GS.money == 500 - int(lost.fee * 0.4) and GS.money < 500 and GS.cargo.is_empty(), "failed parcels cost money")
	GS.up.core = 4
	GS.up.hands = 1
	GS.save_game()
	var snap := [GS.money, GS.day, GS.up.duplicate(), GS.bike, GS.owned.duplicate(true)]
	GS.reset()
	ok(GS.load_game() and [GS.money, GS.day, GS.up] == snap.slice(0, 3) and GS.bike == snap[3] and GS.owned.has_all(snap[4].keys()) and GS.owned[GS.bike].lv == snap[4][GS.bike].lv, "save round trip")
	ok(GS.up.core == 4 and GS.refund == 0, "training is saved")
	var old := FileAccess.open(GS.save_path, FileAccess.WRITE) # a save from before the bikes
	old.store_string('{"v":1,"money":100,"day":5,"rating":4.2,"total":20,"up":{"hands":2,"engine":2,"box":1,"phone":3,"tumble":2,"core":1},"fuel":0.7,"condition":0.8,"won":false}')
	old.close()
	ok(GS.load_game() and GS.money == 100 + 150 + 340 + 160 + 600 + 420 + 410 and GS.up.hands == 0 and GS.up.core == 0 and GS.worn.phone == "pro" and GS.boon("lights") > 0.0 and GS.bike == GS.FIRST_BIKE and not GS.up.has("engine"), "old upgrades are paid back")
	old = FileAccess.open(GS.save_path, FileAccess.WRITE) # one from when training took stamina alone
	old.store_string('{"v":2,"money":100,"day":5,"rating":4.2,"total":20,"up":{"hands":2,"stamina":3},"fades":{"hands":7},"member":true,"gym_day":5,"fuel":0.7,"condition":0.8,"won":false}')
	old.close()
	ok(GS.load_game() and GS.money == 100 and GS.up.hands == 2 and GS.up.stamina == 3, "training is carried over to the tree")
	old = FileAccess.open(GS.save_path, FileAccess.WRITE) # and one with watches that are no longer sold
	old.store_string('{"v":1,"money":100,"day":5,"rating":4.2,"total":20,"up":{},"fuel":0.7,"condition":0.8,"won":false,"gear":["pocket","clever","courier","egg","sos","tee","football"],"worn":{"watch":"pocket","clothes":"football"}}')
	old.close()
	ok(GS.load_game() and GS.money == 915 and GS.worn.clothes == "" and GS.gear.has_all(["rubber", "sport"]) and GS.gear.size() == 2 and GS.worn.watch == "rubber", "old watches turn into new ones: %s %s %d" % [GS.gear, GS.worn, GS.money])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GS.save_path))
	_northern()
	_redrawn()
	print("%d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails else 0)

## Everything sold does something, can be bought somewhere, and is saved.
func _bank() -> void:
	GS.reset()
	var b := GS.bank
	GS.money = 1000
	ok(b.put_in(400) == 400 and GS.money == 600 and b.savings == 400 and b.put_in(5000) == 600 and GS.money == 0, "you can save what you have, and no more")
	ok(b.take_out(300) == 300 and GS.money == 300 and b.savings == 700, "and take it out")
	ok(b.settle() == 7 and b.savings == 707 and GS.money == 300, "savings earn interest")
	GS.money = 0
	GS.start_day()
	GS.fine(50, "test")
	ok(GS.money == 0 and b.savings == 657 and GS.day_log.fines == 50, "bills reach into the savings when your pocket is empty")
	b.savings = 0
	ok(b.borrow(9999) == Bank.limit() and GS.money == 500 and b.loan == 500 and b.borrow(1) == 0, "a beginner can borrow %d" % Bank.limit())
	ok(b.settle() == -15 and GS.money == 485 and b.loan == 500, "a loan costs interest")
	GS.money = 5
	b.settle()
	ok(GS.money == 0 and b.loan == 510, "what you cannot pay is added to it")
	for i in 30:
		b.settle()
	ok(GS.money == 0 and b.loan > Bank.limit() * 2 and b.room() == 0, "and so a debt grows: %d after a month" % b.loan)
	GS.save_game()
	var owed := b.loan
	ok(GS.load_game() and GS.bank.loan == owed and GS.bank.savings == 0, "the bank does not forget")
	GS.money = 100000
	ok(GS.bank.pay_back(1000000) == owed and GS.bank.loan == 0 and GS.money == 100000 - owed, "paid off")
	GS.delivered_total = GS.LEVELS[2][0]
	ok(Bank.limit() == 1500, "a better rank can borrow more")
	GS.reset()
	GS.bank.borrow(200)
	GS.start_day()
	GS.close_day()
	ok(GS.day_log.bank == -6 and GS.money == GS.START_MONEY + 194 - GS.day_log.rent, "interest is paid when the day is over")
	GS.reset()
	ok(GS.bank.loan == 0, "a new career owes nothing")

func _gear() -> void:
	var sky_was: Array = GS.weather.plan
	var worn_was: Dictionary = GS.worn.duplicate()
	var see := {}
	for hat in ["", "visor"]:
		for top in ["", "poncho"]:
			GS.worn.hat = hat
			GS.worn.clothes = top
			GS.weather.force("storm")
			see[hat + top] = GS.blinded()
	ok(see[""] > 0.99 and see.poncho < see[""] and see.visor < see.poncho and see.visorponcho < see.visor and see.visorponcho > 0.0, "a visor and a poncho clear the view in a storm: %s" % see)
	GS.worn.hat = ""
	GS.worn.clothes = ""
	GS.weather.force("rain")
	ok(GS.blinded() > 0.1 and GS.blinded() < see[""], "plain rain blinds less than a storm")
	GS.weather.force("drizzle")
	ok(GS.blinded() == 0.0, "drizzle does not blind")
	GS.weather.plan = sky_was
	GS.weather._fill(0.0)
	GS.worn = worn_was
	for id in Gear.ITEMS:
		var it: Dictionary = Gear.ITEMS[id]
		ok(it.gives.is_empty() == (it.desc == Gear.PLAIN) and Gear.SHOPS.all(func(s): return (id in Gear.stock(s)) == (s.sells == (Gear.FASHION if it.slot in Gear.FASHION else Gear.ELECTRONICS))) and ResourceLoader.exists("res://assets/icons/gear_%s.png" % id), "%s is for sale" % id)
	for s in Gear.SHOPS:
		ok(GS.poi(s.id).is_empty() or GS.poi(s.id).kind == ("gear" if s.sells == Gear.FASHION else "tech"), "%s looks like what it is" % s.name)
	for slot in ["hat", "watch", "clothes"]:
		ok(Gear.ITEMS.values().filter(func(it): return it.slot == slot and it.gives.is_empty()).size() > 1, "plain things to wear: " + slot)
	_tree()
	for u in GymTree.NODES:
		ok(ResourceLoader.exists("res://assets/icons/%s.png" % u), "%s can be trained" % u)
	for s in Gear.SHOPS + Gear.GYMS + Bank.BRANCHES:
		var p := GS.poi(s.id)
		print("%s: %s, %s" % [s.name, p.stop.round(), GS.graph.edges[p.edge].name])
		ok(not p.is_empty() and p.stop.distance_to(Vector2(s.at[0], s.at[1])) < 130.0, "%s has a place (%s)" % [s.name, p.get("stop")])
	GS.money = 159
	ok(not GS.buy_gear("non_la") and GS.money == 159 and GS.gear.is_empty(), "no hat without the money")
	GS.money = 1000
	var far := GS.effort(1000.0)
	var knock := GS.balance()
	ok(GS.buy_gear("non_la") and GS.effort(1000.0) < far and not GS.buy_gear("non_la"), "a hat in the sun tires you less")
	ok(GS.buy_gear("helmet") and GS.balance() > knock and is_equal_approx(GS.effort(1000.0), far), "a helmet instead: one hat at a time")
	GS.wear("non_la")
	ok(GS.worn.hat == "non_la" and is_equal_approx(GS.balance(), knock), "swapped back")
	GS.wear("suit")
	ok(GS.worn.clothes == "", "you cannot wear what is not yours")
	ok(GS.spot_range() == 32.0 and not GS.live_traffic(), "an old phone shows nothing special")
	GS.save_game()
	GS.gear = {}
	GS.worn.hat = ""
	ok(GS.load_game() and GS.gear.size() == 2 and GS.worn.hat == "non_la", "gear is saved")
	GS.wear("non_la")
	ok(GS.worn.hat == "", "and comes off")
	GS.gear = {}
	_styles()
	GS.up.strength = 5
	GS.cargo = [GS.make_parcel("parcel", CityData.WAREHOUSES[0])]
	GS.cargo[0].kg = 60.0
	var strong := GS.load_drag()
	GS.up.strength = 0
	ok(is_equal_approx(strong, GS.load_drag() * 0.8), "strength makes a load feel lighter")
	var was: Dictionary = GS.cargo[0]
	var riding := GS.bike
	var parcel := {"id": 1, "kind": "parcel", "kg": 2.0, "slots": 1, "name": "Box"}
	var closet := {"id": 2, "kind": "bulky", "kg": 48.0, "slots": 9, "name": "Wardrobe"}
	GS.bike = "co50"
	GS.cargo[0] = parcel
	ok(GS.burden() == 0.0 and GS.bulk() == 0.0 and GS.handover_time(parcel) == GS.handover_time(), "a small parcel is no trouble")
	GS.cargo[0] = closet
	var weak := GS.burden()
	ok(weak > 0.9 and GS.bulk() == 1.0 and GS.handover_time(closet) > GS.handover_time() * 3.0, "a wardrobe is, on a moped")
	GS.owned["trau150"] = GS._new_bike("trau150")
	GS.bike = "trau150"
	ok(GS.BIKES.keys().all(func(b): return b == "trau150" or GS.on_four(b) or GS.strength("trau150") > GS.strength(b) * 1.2 and GS.strength(b) >= GS.strength("co50")), "it is the strongest bike, and the first one the weakest")
	ok(GS.burden() < weak * 0.5, "a workhorse feels it much less: %.2f" % GS.burden())
	GS.owned.erase("trau150")
	GS.bike = riding
	GS.cargo[0] = was
	GS.gear = {"belt": true, "flag": true}
	var plain := GS.felt_kg()
	GS.wear("flag")
	ok(GS.worn.clothes == "flag" and GS.felt_kg() == plain, "a plain shirt changes nothing")
	GS.wear("belt")
	ok(is_equal_approx(GS.felt_kg(), plain * 0.85), "a lifting belt takes some of the weight")
	GS.wear("belt")
	GS.gear = {}
	GS.cargo.clear()
	var state := [GS.condition, GS.energy, GS.perks.duplicate()]
	GS.perks = {"full": 0.0, "awake": 0.0}
	GS.condition = 1.0
	GS.fall(8.0)
	var broke := 1.0 - GS.condition
	GS.condition = 1.0
	GS.perks.full = GS.minute + 60.0
	GS.fall(8.0)
	ok(is_equal_approx(1.0 - GS.condition, broke * 0.8), "a meal reduces fall damage")
	GS.perks.full = 0.0
	GS.condition = 1.0
	GS.up.core = 5
	GS.fall(8.0)
	ok(is_equal_approx(1.0 - GS.condition, broke * 0.8), "balance training reduces fall damage")
	GS.up.core = 0
	var wore: String = GS.worn.clothes
	GS.worn.clothes = "armour"
	GS.condition = 1.0
	GS.fall(8.0)
	ok(is_equal_approx(1.0 - GS.condition, broke * 0.6), "and so does an armoured jacket")
	GS.worn.clothes = wore
	GS.energy = 0.0
	var sleepy := GS.tired()
	GS.up.rest = 5
	ok(sleepy > 0.0 and is_equal_approx(GS.tired(), sleepy * 0.75), "yoga steadies you when tired")
	GS.condition = 0.02
	ok(GS.unruly() > 0.5 and is_equal_approx(GS.shaky(), GS.unruly() * 0.75), "and on a damaged bike")
	GS.up.rest = 0
	ok(GS.shaky() == GS.unruly(), "which shakes without it")
	var hard := {}
	var rode: String = GS.bike
	GS.owned["co50"] = GS.owned.get("co50", GS._new_bike("co50"))
	GS.bike = "co50"
	for l in [["small", "parcel", 1, 4.0, 5], ["rider", "fare", 0, 28.0, 1], ["peach", "peach", 5, 14.0, 1], ["sack", "bulky", 5, 26.0, 1], ["big", "bulky", 6, 34.0, 1]]:
		GS.cargo = []
		for i in l[4]:
			GS.cargo.append({"kind": l[1], "slots": l[2], "kg": l[3]})
		hard[l[0]] = snappedf(GS.top_heavy(), 0.01)
	GS.up.strength = 3
	hard.strong = snappedf(GS.top_heavy(), 0.01)
	GS.up.strength = 0
	GS.cargo = []
	GS.bike = rode
	var sizes := [GS.HEAVY.values().map(func(b): return b.slots).min(), GS.HEAVY.values().map(func(b): return b.slots).max()]
	ok(sizes == GS.KINDS.bulky.slots and GS.HEAVY.values().all(func(b): return b.half <= 0.92 and b.kg[0] >= GS.KINDS.bulky.kg[0] and b.kg[1] <= GS.KINDS.bulky.kg[1]), "big things are within bounds")
	var got := {}
	for i in 400:
		var q := GS.make_parcel("bulky", CityData.WAREHOUSES[i % CityData.WAREHOUSES.size()])
		got[q.name] = true
		if q.slots > maxi(GS.capacity(), 6) or q.slots != GS.HEAVY[q.name].slots:
			got["wrong"] = q
	ok(not got.has("wrong") and got.size() == GS.HEAVY.values().filter(GS.can_haul).size(), "every big thing that fits turns up: %d" % got.size())
	var last := 0.0
	var ridden := GS.bike
	for id in ["co50", "song110", "trau150"]: # the stronger the bike the heavier the jobs
		GS.owned[id] = GS._new_bike(id)
		GS.bike = id
		var kilos := 0.0
		var top := 0.0
		for i in 200:
			var q := GS.make_parcel("bulky", CityData.WAREHOUSES[i % CityData.WAREHOUSES.size()])
			kilos += q.kg / 200.0
			top = maxf(top, q.kg)
		print("big things for %s: %.0f kg on average, up to %.0f" % [id, kilos, top])
		ok(kilos > last * 1.1, "%s is asked to carry more" % id)
		last = kilos
	GS.owned.trau150.lv = [2, 1, 2, 0]
	ok(GS.can_haul(GS.HEAVY["Truck engine"]) and not GS.can_haul({"slots": 4, "kg": [400, 400]}), "and the workhorse with every part carries the heaviest (%.0f)" % GS.strength())
	GS.bike = ridden
	print("how hard to keep upright: %s" % hard)
	ok(hard.small < 0.3 and hard.rider < 0.2 and hard.peach > 0.1 and hard.sack > 0.6 and hard.big > 0.9 and hard.strong < hard.big, "the bigger the load the harder to balance: %s" % hard)
	GS.condition = state[0]
	GS.energy = state[1]
	GS.perks = state[2]
	GS.money = 10

## Every perk that gear can have does what its line says, on its own.
func _styles() -> void:
	var was := [GS.worn.duplicate(), GS.condition, GS.fuel, GS.cargo, GS.up.duplicate(), GS.minute, GS.bites.duplicate(), GS.perks.duplicate()]
	GS.cargo = [GS.make_parcel("parcel", CityData.WAREHOUSES[0])]
	GS.cargo[0].kg = 60.0
	GS.condition = 0.5
	var read := func() -> Dictionary:
		GS.fuel = 1.0
		GS.burn(400.0)
		var used := 1.0 - GS.fuel
		GS.hurt(2.0)
		var knocked := 0.5 - GS.condition
		GS.condition = 0.5
		GS.bites.awake = ["cafe"]
		return {"fuel": used, "knock": knocked, "top": GS.top_speed(), "far": 1.0 / GS.effort(1000.0, false), "fix": GS.repair_price(), "patch": GS.price_of("sua_xe"),
			"pho": GS.price_of("pho"), "bend": GS.unwieldy(), "hand": GS.handover_time(GS.cargo[0]), "coffee": GS.taste("awake"), "felt": GS.felt_kg()}
	for s in GS.worn:
		GS.worn[s] = ""
	var bare: Dictionary = read.call()
	for w in [["retro", {"fuel": 0.9}], ["racing", {"fuel": 1.05, "top": 1.05}], ["porter", {"bend": 0.75}], ["stop", {"hand": 0.75}], ["mechanic", {"fix": 0.8, "patch": 0.8}],
			["thermos", {"coffee": 1.2}], ["health", {"far": 1.06}], ["eco", {"fuel": 0.85}], ["depot", {}], ["foodie", {"pho": 0.8}], ["overalls", {"knock": 0.7}],
			["belt", {"bend": 0.88, "felt": 0.85, "far": 1.016}], ["non_la", {"far": 1.08}], ["sport", {"far": 1.08}], ["sun", {"far": 1.1}]]:
		GS.worn[Gear.ITEMS[w[0]].slot] = w[0]
		var now: Dictionary = read.call()
		for k in bare:
			var by: float = now[k] / float(bare[k])
			if w[1].has(k) or k in ["fuel", "knock", "far", "fix", "patch", "pho", "hand", "coffee"]:
				ok(absf(by - w[1].get(k, 1.0)) < 0.012, "%s: %s x%.3f" % [w[0], k, by])
		GS.worn[Gear.ITEMS[w[0]].slot] = ""
	var far: float = bare.far
	for id in ["stamina", "stamina2", "stamina3", "stamina_p", "stamina_t", "stamina_s"]: # and training the same
		GS.up[id] = GymTree.peak(id)
	ok(absf(read.call().far / far - 1.24) < 0.005, "all the stamina training: +24%")
	var fields := ["", "depot"].map(func(id):
		GS.worn.phone = id
		GS._job_at = GS.minute
		GS.advance(0.01)
		return GS._job_at - GS.minute)
	ok(absf(fields[1] / fields[0] - 0.6) < 0.01, "special jobs come in sooner with the depot's phone: %s" % [fields])
	GS.worn = was[0]
	GS.condition = was[1]
	GS.fuel = was[2]
	GS.cargo = was[3]
	GS.up = was[4]
	GS.minute = was[5]
	GS.bites = was[6]
	GS.perks = was[7]

## Six bikes, each with its own strengths and parts, none better than the rest at everything.
func _bikes() -> void:
	var was := [GS.bike, GS.owned.duplicate(true), GS.money, GS.fuel, GS.condition, GS.cargo]
	GS.cargo = []
	GS.owned = {"co50": GS._new_bike("co50")}
	GS.bike = "co50"
	GS.money = 899
	ok(not GS.buy_bike("song110"), "a bike costs its full price")
	GS.money = 90000
	for id in GS.BIKES:
		var b: Dictionary = GS.BIKES[id]
		ok(b.parts.size() in [4, 5], id + " has parts of its own")
		ok(id == "co50" or not GS.buy_part(id, 0), "no parts for a bike you do not own")
		ok(id == "co50" or GS.buy_bike(id), "buy " + id)
		ok(not GS.buy_bike(id), "but only once")
		ok(id == "co50" or GS.ride_bike(id), "ride " + id)
		var before := [GS.top_speed(), GS.capacity(), GS.stat("pull")]
		for i in b.parts.size():
			while GS.part_cost(id, i) > 0:
				ok(GS.buy_part(id, i), "fit " + b.parts[i].name)
			ok(ResourceLoader.exists("res://assets/icons/%s.png" % b.parts[i].icon), "icon for " + b.parts[i].name)
		ok(GS.handling() > b.nimble + 0.19 and GS.unwieldy() < 1.05, id + " turns more easily with wide bars")
		ok(GS.top_speed() > before[0] and GS.capacity() > before[1] or id in ["trau150", "co50"], id + " gets better")
		ok(GS.top_speed() < 23.5 and GS.capacity() <= (46 if GS.on_four() else 26) and GS.stat("soft") > 0.1, id + " stays within bounds")
		ok(Models.hero_body(id).get_surface_count() == 1, "a model of " + id)
	GS.up.control = 0
	var clumsy := GS.unwieldy("trau150")
	GS.up.control = 5
	ok(GS.unwieldy("trau150") < clumsy - 0.1, "practice makes a load less unwieldy")
	ok(GS.stiff("gio155") == 0.0, "a nimble bike with wide bars and practice answers at once")
	GS.up.control = 0
	ok(GS.weather.has_method("out"), "weather keeps people in")
	for w in [["sunny", 1.0, 1.0], ["drizzle", 1.0, 1.0], ["storm", 0.36, 0.86], ["typhoon", 0.1, 0.45]]:
		var sky_then: Array = GS.weather.plan
		GS.weather.plan = [[0.0, w[0]]]
		var out := GS.weather.out(700.0)
		GS.weather.plan = sky_then
		ok(out[0] <= w[1] and out[1] <= w[2] and out[0] <= out[1] and (w[1] < 1.0 or out[0] > 0.9), "%s: %d%% of the riders and %d%% of the cars are out" % [w[0], roundi(out[0] * 100.0), roundi(out[1] * 100.0)])
	for what in ["speed", "slots", "soft", "fill"]:
		var top := ""
		for id in GS.BIKES:
			if top == "" or (GS.stat(what, id) > GS.stat(what, top)) == (what in ["speed", "slots"]) and GS.stat(what, id) != GS.stat(what, top):
				top = id
		ok(top == {"speed": "gio155", "slots": "truck", "soft": "lua125", "fill": "dien"}[what], "best %s: %s" % [what, top])
	GS.ride_bike("gio155")
	GS.condition = 0.4
	GS.fuel = 0.3
	GS.ride_bike("co50")
	ok(GS.condition == 1.0 and GS.owned.gio155.condition == 0.4, "each bike keeps its own dents")
	GS.ride_bike("gio155")
	ok(is_equal_approx(GS.fuel, 0.3), "and its own fuel")
	GS.ride_bike("trau150")
	GS.cargo = [{"slots": 20, "kg": 10}]
	ok(not GS.ride_bike("gio155"), "you cannot change to a bike the load does not fit on")
	# lent, not bought: the barn in the village
	GS.cargo = []
	GS.owned = {"co50": GS._new_bike("co50")}
	GS.bike = "co50"
	GS.trial = ""
	GS.condition = 0.6
	GS.fuel = 0.4
	GS.money = 50
	for id in GS.BIKES:
		ok(id == "co50" or GS.test_ride(id) and GS.bike == id and GS.condition == 1.0, "any bike can be tried: " + id)
	ok(GS.owned.size() == 2 and not GS.has_bike(GS.bike) and GS.money == 50, "one at a time, for nothing")
	ok(not GS.buy_part(GS.bike, 0), "no parts for a bike that is lent")
	ok(GS.ride_bike("co50") and GS.trial == "" and GS.owned.size() == 1 and is_equal_approx(GS.condition, 0.6) and is_equal_approx(GS.fuel, 0.4), "changing in a garage ends it, and yours is as you left it")
	GS.test_ride("gio155")
	GS.end_trial()
	ok(GS.bike == "co50" and GS.owned.size() == 1, "and so does the night")
	GS.test_ride("gio155")
	GS.money = 40000
	ok(GS.buy_bike("gio155") and GS.trial == "" and GS.bike == "gio155" and GS.owned.size() == 2, "you can buy the one you are trying")
	GS.ride_bike("co50")
	GS.test_ride("song110")
	var path := GS.save_path
	var may := GS.saving
	GS.save_path = own + "trial_save.json"
	GS.saving = true
	GS.save_game()
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GS.save_path))
	ok(kept.bike == "co50" and not kept.owned.has("song110") and is_equal_approx(kept.condition, 0.6), "a lent bike is never saved as yours")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GS.save_path))
	GS.save_path = path
	GS.saving = may
	GS.end_trial()
	GS.bike = was[0]
	GS.owned = was[1]
	GS.money = was[2]
	GS.fuel = was[3]
	GS.condition = was[4]
	GS.cargo = was[5]

## Wide roads must not run into each other on their way into a junction.
func _junctions(g: RoadGraph) -> void:
	var worst := 0.0
	for n in g.nodes.size():
		var arms: Array = Array(g.node_edges[n]).map(func(i): return g.edges[i]).filter(func(e): return e.type > 0 and not e.deck and not e.hill)
		for a in arms:
			for b in arms:
				var t: float = absf((a.dir if a.a == n else -a.dir).angle_to(b.dir if b.a == n else -b.dir))
				if a != b and t < PI * 0.5:
					worst = maxf(worst, (b.half + a.half * cos(t)) / sin(t) - g.node_trim[n])
	ok(worst < 5.0, "roads part soon after a junction (%.1f m)" % worst)

## Street names and traffic lights stand beside every road, not on one.
func _posts(g: RoadGraph, city: CityBuilder) -> void:
	var on := []
	for p in city.posts:
		for e in g.streets:
			if Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) < e.half + 0.1:
				on.append([e.name, p])
				break
	ok(city.posts.size() > 400 and on.is_empty(), "%d signs and lights, on a road: %s" % [city.posts.size(), on])

## Schools, hospitals, villas and tunnels.
func _civic(g: RoadGraph, city: CityBuilder) -> void:
	var up := CityData.BUILDINGS.filter(func(b): return b.kind == "school")
	var sick := CityData.BUILDINGS.filter(func(b): return b.kind == "hospital")
	ok(up.size() == 5 and sick.size() == 3, "%d schools and %d hospitals" % [up.size(), sick.size()])
	for b in up + sick:
		var q := Landmarks.plot(b)
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
			var p: Vector2 = q[0] + q[1] * q[2].x * c.x + q[1].orthogonal() * q[2].y * c.y
			ok(Terrain.h(p) < 0.5, "%s lies flat at %s (%.2f)" % [b.label, p.round(), Terrain.h(p)])
			ok(g.streets.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > e.half), "%s is off the road" % b.label)
	for t in [[600.0, false], [692.0, true], [840.0, false], [992.0, true], [1260.0, false]]:
		ok((Civic.waiting(t[0]) > 0.5) == t[1], "parents at the gate at %d:%02d: %s" % [int(t[0]) / 60, int(t[0]) % 60, t[1]])
	var gates := g.streets.filter(func(e): return e.school)
	var wards := g.streets.filter(func(e): return e.clinic)
	ok(gates.size() >= 5 and wards.size() >= 3, "%d streets with a school, %d with a hospital" % [gates.size(), wards.size()])
	for e in gates:
		g.ordinary = true
		ok(g.congestion(e, 692.0, false) > g.congestion(e, 600.0, false), "%s fills up at the bell (%.2f, %.2f, hot %.2f, more %.2f)" % [e.name, g.congestion(e, 692.0), g.congestion(e, 600.0), e.hot, e.extra])
		g.ordinary = false
	var old := CityData.built_in() # a map saved before there were any
	old.version = 8
	_unblock(old)
	old.buildings = old.buildings.filter(func(b): return not b.kind in ["school", "hospital"])
	var spot: Dictionary = Civic.places()[0]
	old.buildings.append({"kind": "statue", "at": spot.at.duplicate(), "turn": 0, "scale": 1})
	CityData._plant(old, Civic.places())
	ok(old.buildings.filter(func(b): return b.kind in ["school", "hospital"]).size() == 7, "a saved map gets them, but not on top of its own")
	var villas := city._houses.filter(func(h): return h.size() == 6 and Villas.QUARTER.has_point(h[0]) and h[4] < 12.0)
	ok(villas.size() > 15, "%d villas with a garden round Ba Đình" % villas.size())
	# the stadium, where a skyscraper stood
	var ground := CityData.BUILDINGS.filter(func(b): return b.kind == "stadium")
	ok(ground.size() == 1 and not CityData.BUILDINGS.any(func(b): return b.kind == "glass_tower"), "Hàng Đẫy instead of the skyscraper")
	var lot := Landmarks.plot(ground[0])
	for i in 9:
		for j in 9:
			var p: Vector2 = lot[0] + lot[1] * lot[2].x * (i / 4.0 - 1.0) + lot[1].orthogonal() * lot[2].y * (j / 4.0 - 1.0)
			ok(g.streets.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > e.half + 1.0), "the stadium is off the road")
	ok(city._houses.all(func(h): return city._away.has(h) or absf((h[0] - lot[0]).dot(lot[1])) > lot[2].x or absf((h[0] - lot[0]).dot(lot[1].orthogonal())) > lot[2].y), "and no house stands in it")
	ok(city.addresses.any(func(a): return a.label.contains("Hàng Đẫy")), "parcels can go to it")
	for moved in [false, true]:
		var was := {"buildings": [{"kind": "glass_tower", "at": [-440.0, -31.0] if not moved else [-430.0, 80.0], "turn": 0.0, "scale": 1.0}], "lakes": []}
		CityData._kick_off(was)
		ok(was.buildings.size() == 1 and was.buildings[0].kind == ("glass_tower" if moved else "stadium"), "a saved map gets it, unless its skyscraper was moved")
	# the bus garage
	var depots := CityData.BUILDINGS.filter(func(b): return b.kind == "bus_garage")
	ok(depots.size() == 1, "one bus garage")
	var yard := Landmarks.plot(depots[0])
	var gate := Vector2.DOWN.rotated(deg_to_rad(depots[0].turn))
	ok(g.edges[g.locate(yard[0] + gate * (yard[2].y + 3.0)).edge].name == "Giảng Võ", "on Giảng Võ, which took over that end of Giang Văn Minh")
	ok(city.solid.ray(yard[0] + gate * (yard[2].y + 2.0), yard[0] + gate * 1.0, 0.0) >= 1.0, "with its gate open")
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = yard[0] + yard[1] * yard[2].x * c.x + yard[1].orthogonal() * yard[2].y * c.y
		ok(g.streets.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > e.half + 0.8), "and off the road")
	ok(city._houses.all(func(h): return absf((h[0] - yard[0]).dot(yard[1])) > yard[2].x or absf((h[0] - yard[0]).dot(yard[1].orthogonal())) > yard[2].y), "no house stands in it")
	var pits := g.decks.filter(func(d): return d.under)
	ok(pits.size() == 1 and pits[0].name == "Hầm chui Kim Liên", "one tunnel, on Đại Cồ Việt")
	var temple: Dictionary = CityData.BUILDINGS.filter(func(b): return b.kind == "temple_of_literature")[0]
	var ring := PackedVector2Array(Gardens.BLOCK.map(func(c): return c + Vector2(temple.at[0], temple.at[1])))
	var inside := city._houses.filter(func(h): return h[4] > 0.0 and Geometry2D.is_point_in_polygon(h[0], ring))
	ok(inside.is_empty(), "no house in Văn Miếu's block: %s" % [inside.map(func(h): return [h[0], h[2], h[3], h[4]])])
	for c in ring:
		ok(g.streets.all(func(e): return Geometry2D.get_closest_point_to_segment(c, e.pa, e.pb).distance_to(c) > e.half + RoadGraph.WALK[e.type]), "its wall leaves the pavement free")
	for e in pits:
		var in_way := 0
		for n in 100: # the street above its roof is open, the ramps are fenced off
			var s := lerpf(3.0, e.length - 3.0, n / 99.0)
			var shut: bool = city.solid.push_out(e.at(s), 0.3)[1] != Vector2.ZERO
			if shut == (absf(s - e.length * 0.5) < e.cover) and absf(absf(s - e.length * 0.5) - e.cover) > 1.0:
				in_way += 1
		ok(in_way == 0, "%s is closed at the ramps and open over the roof (%d)" % [e.name, in_way])
		for o in g.streets: # no opening reaches into a side street
			if o.inner == 0.0 and absf(o.dir.dot(e.dir)) < 0.9:
				for i in ceili(o.length):
					var q: Vector2 = o.at(i) - e.pa
					if absf(q.dot(e.right)) < e.half and q.dot(e.dir) > 6.0 and q.dot(e.dir) < e.length - 6.0:
						ok(absf(q.dot(e.dir) - e.length * 0.5) < e.cover - o.half + 0.5, "%s crosses %s on its roof" % [o.name, e.name])

## No wall beside a river bridge stands on a road.
func _bridge_ends(g: RoadGraph, city: CityBuilder) -> void:
	for d in g.decks:
		if not d.bridge:
			continue
		for foot: Vector2 in [d.pa, d.pb]:
			var hits := 0
			for e in g.streets:
				if Geometry2D.get_closest_point_to_segment(foot, e.pa, e.pb).distance_to(foot) > 30.0:
					continue
				for i in ceili(e.length / 0.5):
					var lat := 0.6 - e.half
					while lat < e.half - 0.5:
						var p := e.at(i * 0.5, lat)
						if d.lane and absf(lat) > LongBien.HALF - 0.4: # its gate is only as wide as the lane
							lat += 0.5
							continue
						if p.distance_to(foot) < 16.0 and city.solid.push_out(p, 0.3)[1] != Vector2.ZERO:
							hits += 1
							if hits == 1:
								print("in the way at ", p, ": ", range(city.solid.c.size()).filter(func(q): return not city.solid.off.has(q) and city.solid.c[q].distance_to(p) < 5.0).map(func(q): return city.solid.c[q]))
						lat += 0.5
			ok(hits == 0, "the road is clear at the foot of %s %s (%d)" % [d.name, foot, hits])
	ok(Array(g.decks).any(func(d): return Array(d.gaps).any(func(v): return v > 0.0)), "the wall makes room on the inside of a bend")

## Sleeping in your own places and in rented ones, buying, and passing out.
func _homes() -> void:
	GS.reset()
	GS.money = 10000
	GS.start_day()
	var first := CityData.FIRST_HOME
	ok(GS.mine(first) and GS.rent(first) == 0 and GS.bed == first, "the first room is yours")
	for h in CityData.HOMES:
		ok(not GS.poi(h.id).is_empty() and Vector2(h.at[0], h.at[1]).distance_to(GS.poi(h.id).stop) < 60.0, "%s stands in its own district" % h.name)
	var far := GS.effort(1000.0)
	GS.money = GS.rent("hotay") - 1
	ok(not GS.sleep_at("hotay") and GS.running and GS.bed == first, "no bed without the money for it")
	GS.money = GS.rent("hotay")
	ok(GS.sleep_at("hotay") and not GS.running and GS.money == 0 and GS.day_log.rent == CityData.home("hotay").rent, "rent for the night, and the day is over")
	GS.close_day()
	ok(GS.money == 0 and GS.bed == "hotay" and not GS.mine("hotay"), "paid once, for one night")
	GS.start_day()
	ok(GS.effort(1000.0) < far, "a better bed takes you further")
	GS.money = 10000
	ok(GS.buy_home("vuon") and GS.running and GS.money == 10000 - CityData.home("vuon").price and GS.rent("vuon") == 0, "bought: no more rent, and the day goes on")
	ok(not GS.buy_home("vuon") and not GS.can_buy(first), "once is enough")
	var before := GS.money
	ok(GS.sleep_at("vuon") and GS.money == before and GS.day_log.rent == 0, "your own bed is free")
	GS.close_day()
	GS.start_day()
	GS.rider = Vector2(12.0, 34.0)
	GS.energy = -0.01
	GS.advance(0.1)
	ok(GS.groggy and GS.rough == GS.rider, "pass out, and you wake up right there")
	GS.save_game()
	var luck := GS.luck
	GS.reset()
	ok(GS.load_game() and GS.rough == Vector2(12.0, 34.0) and GS.luck == luck, "also from a saved game")
	GS.start_day()
	ok(GS.sleep_at("vuon") and not GS.rough.is_finite() and GS.bed == "vuon", "until you sleep in a bed again")
	GS.homes = {}
	GS.start_day()
	GS.energy = -0.01
	GS.advance(0.1)
	ok(GS.rough == GS.rider, "wherever that is")
	GS.bed = first
	GS.groggy = false
	GS.homes = {}
	GS.money = 0
	GS.start_day()
	var p := GS.make_parcel("parcel", CityData.WAREHOUSES[0])
	GS.cargo = [p]
	GS.bed_dist = 1000.0
	GS.energy = GS.bed_need() + 0.2
	ok(not GS.should_sleep(), "still time to work")
	GS.energy = GS.bed_need()
	ok(GS.should_sleep(), "time to look for a bed")
	GS.tire(9000.0)
	GS.advance(0.1)
	ok(not GS.running and GS.groggy and GS.day_log.passed_out, "out of stamina, you pass out, parcels or not")
	GS.close_day()
	ok(GS.day_log.failed == 1 and is_equal_approx(GS.energy, GS.GROGGY), "the parcel is lost and tomorrow is short")
	GS.homes = {"lang": true}
	GS.save_game()
	GS.reset()
	ok(GS.load_game() and GS.mine("lang") and GS.bed == CityData.FIRST_HOME and GS.groggy, "all of it is saved")
	GS.start_day()
	ok(is_equal_approx(GS.energy, GS.GROGGY), "you start the next day short of stamina")
	GS.end_day()
	GS.close_day()
	GS.start_day()
	ok(GS.energy == 1.0, "and a night in bed puts it right")

## A morning at the desk: contracts, and everybody on work that suits them, pays and is there.
func _run_well(c: Company) -> void:
	var asks := c.asks.duplicate()
	asks.sort_custom(func(a, b): return a.bonus > b.bonus)
	for q in asks:
		if q.need / Company.JOBS[q.job].n <= c.riders().size() * 2 and c.riders().any(func(r): return Company.marks(r, q.job) >= 2):
			c.sign_up(q)
	var room := {}
	for j in Company.JOBS:
		room[j] = c.orders[j] / 7.0
	for r in c.riders():
		var best := ""
		var most := -INF
		for j in Company.JOBS:
			var worth: float = Company.suit(r, j) * c.price(j) * clampf(room[j], 0.3, 1.0)
			if c.contracts.any(func(q): return q.job == j):
				worth *= 1.15
			if worth > most:
				most = worth
				best = j
		room[best] -= 1.0
		c.order(r, best, c.hot.keys()[0] if best != "long" else -1)

## Registering, hiring, a working day, the bills, going broke and saving.
func _company() -> void:
	GS.reset()
	GS.start_day()
	var c := GS.company
	ok(not c.register("X", Color.RED) and not c.registered, "no money, no company")
	GS.money = 20000
	ok(not c.take_office("of_giangvo"), "nothing before you register")
	ok(c.register("Rồng Vàng", Color.RED) and GS.money == 20000 - Company.FEE, "registered")
	ok(c.applicants.size() == 6 and c.applicants[0].grade == 0, "six ask for work, somebody cheap among them")
	ok(not c.hire(c.applicants[0]), "an office comes first")
	for o in Company.OFFICES:
		ok(not GS.poi(o.id).is_empty() and Vector2(o.at[0], o.at[1]).distance_to(GS.poi(o.id).stop) < 60.0, "%s stands where it should" % o.name)
	ok(c.take_office("of_giangvo") and c.desks() == 4, "rented an office")
	var first: Dictionary = c.applicants[0]
	var had := GS.money
	ok(c.hire(first) and GS.money == had - Company.sign_on(first) and c.at_work() == 1, "hired, and ready to go without a warehouse or a bike of yours")
	while c.applicants.size() > 0 and c.staff.size() < 4:
		c.hire(c.applicants[0])
	c.applicants.append(c._person("rider"))
	ok(c.staff.size() == 4 and not c.hire(c.applicants[-1]), "no desk, no job")
	# who there is
	var seen := {"bikes": {}, "traits": {}, "forte": {}, "grades": {}}
	var wages := [[], [], [], []]
	for i in 400:
		var p := c._person("rider")
		seen.bikes[p.bike] = true
		seen.forte[Company.best_job(p)] = true
		seen.grades[p.grade] = true
		ok(p.state in [1, 2], "a bike in order")
		wages[p.grade].append(p.wage)
		for t in p.traits:
			seen.traits[t] = true
			ok(not p.traits.any(func(q): return Company.TRAITS[q]["not"] == t), "no traits against each other: %s" % [p.traits])
		ok(p.skill.values().all(func(n): return n >= 1 and n <= 5) and Faces.is_face(p.face) and Faces.parts(p.face).size() > 0, "a face and skills")
	ok(seen.bikes.size() == Company.RIDES.size() and seen.traits.size() == Company.TRAITS.size() and seen.forte.size() == Company.JOBS.size() and seen.grades.size() == 4, "all sorts: %d bikes, %d traits, good at %d jobs" % [seen.bikes.size(), seen.traits.size(), seen.forte.size()])
	for g in 4:
		print("%s: %d to %d a day" % [Company.GRADES[g].name, wages[g].min(), wages[g].max()])
	for t in Company.TRAITS:
		ok(Company.TRAITS[t].name.length() <= 16 and Company.TRAITS[t].does != "", "a trait says what it does: " + t)
	# a day
	var purse := GS.money
	GS.advance(200.0)
	ok(c.today > 0 and GS.money == purse + c.today and c.riders().any(func(r): return not r.trip.is_empty()), "what they earn is yours at once: %d" % c.today)
	for r in c.riders():
		ok(c.doing(r, GS.minute) != "", "%s: %s" % [r.name, c.doing(r, GS.minute)])
	var r0: Dictionary = c.riders()[0]
	c.order(r0, "food", 2)
	r0.trip = {}
	r0.free = 0.0
	var before: Dictionary = r0.done.duplicate()
	for i in 200:
		GS.advance(1.0)
		if not r0.trip.is_empty():
			ok(r0.trip.job == "food" or c.orders.food == 0, "they do as they are told")
			ok(r0.trip.to.get("district", 2) == 2 or c.orders.food == 0, "and where")
	ok(r0.done.get("food", 0) > before.get("food", 0) or r0.off, "and get it done")
	var hours := c.hours
	ok(absf(hours - 400.0) < 1.0, "they work while you do: %.0f" % hours)
	GS.end_day()
	GS.close_day()
	ok(c.hours == 0.0 and c.riders().all(func(r): return r.trip.is_empty()), "and stop when you do")
	ok(GS.day_log.company == c.last and GS.money == purse + c.last - GS.day_log.rent and c.today == 0, "less the bills: %d" % c.last)
	ok(c.report.size() >= c.riders().size() + 1 and c.report.any(func(o): return o.kind == "rider" and o.n > 0), "yesterday's report: %s" % [c.report[0]])
	# pay goes by the hour, for a short day
	GS.start_day()
	GS.advance(120.0)
	ok(c._pay_of(r0) == roundi(r0.wage * 0.2), "two hours cost a fifth of a day")
	ok(c.opened == GS.day and c.orders.size() == Company.JOBS.size() and c.hot.size() == 2, "there is work of every kind: %s" % [c.orders])
	# out all night: the clock goes back, nobody loses a job
	GS.advance(GS.DAWN - GS.minute + 5.0)
	ok(c.worked == GS.minute and c.riders().all(func(r): return r.trip.is_empty() or r.trip.a <= GS.minute and r.trip.b > GS.minute), "out past dawn, and so are they")
	# contracts
	c.contracts = []
	c.opened = 0
	c.open_day()
	ok(c.asks.size() == 3 and c.most_contracts() == 1, "and clients ask")
	var ask: Dictionary = c.asks[0]
	ask.need = 2
	ok(c.sign_up(ask) and not c.sign_up(c.asks[0]) and c.contracts.size() == 1, "one contract at a time in a small office")
	var cash := GS.money
	c.did("light" if ask.job != "light" else "heavy", 5)
	c.did(ask.job, 1)
	ok(GS.money == cash and ask.done == 1, "it counts work of its own kind")
	c.did(ask.job, 1)
	c.did(ask.job, 1)
	ok(GS.money == cash + ask.bonus and ask.paid, "the bonus comes once a day")
	var days: int = ask.left
	GS.advance(600.0)
	GS.end_day()
	GS.close_day()
	ok(ask.left == days - 1 and ask.done == 0 and not ask.paid, "a day less, and a new count")
	ok(Company.sort_of({"kind": "bulky"}) == "heavy" and Company.sort_of({"kind": "vase"}) == "fragile" and Company.sort_of({"kind": "fare", "trip": "airport"}) == "long" and Company.sort_of({"kind": "document"}) == "light", "your own work counts for what it is")
	# getting better
	var p0 := c._person("rider", "", 0)
	p0.skill = {"speed": 1, "care": 1, "strength": 1, "charm": 1, "sense": 1, "stamina": 1}
	p0.at = GS.poi(c.hq)
	p0.traits = []
	for i in Company.GROWS:
		p0.trip = {"job": "light", "b": 500.0, "to": p0.at, "pay": 10, "who": ""}
		c._back(p0)
	ok(p0.skill.speed == 2 and p0.skill.sense == 2 and p0.skill.care == 1, "they get better at what they do")
	# saved and back
	var see := func() -> Array:
		var q: Dictionary = GS.company.staff[1]
		return [GS.company.contracts.size(), GS.company.asks.size(), q.skill, q.xp, q.traits, q.bike, q.face, q.work, q.area, q.name, q.wage, GS.company.report.size(), GS.company.name, GS.company.hq, GS.company.staff.size(), GS.company.last, GS.company.orders, GS.company.hot]
	var want: Array = see.call()
	GS.save_game()
	GS.reset()
	ok(not GS.company.registered and GS.load_game(), "saved")
	ok(see.call().slice(0, 16) == want.slice(0, 16), "the company is all there again: %s %s" % [see.call(), want])
	# the same day, played minute by minute or in big steps
	var sums := []
	for how in 2:
		GS.load_game()
		GS.start_day()
		GS.company.rng.seed = 5
		for i in (600 if how == 0 else 10):
			GS.advance(1.0 if how == 0 else 60.0)
		sums.append(GS.company.jobs)
	ok(absi(sums[0] - sums[1]) <= sums[0] * 0.35, "it makes little odds how: %s" % [sums])
	# most of the day they are on a job
	GS.load_game()
	GS.start_day()
	var busy := 0
	var seen_ := 0
	for i in 600:
		GS.advance(1.0)
		for r in GS.company.riders():
			if GS.company.idle(r) == "":
				seen_ += 1
				busy += int(not r.trip.is_empty())
	ok(busy > seen_ * 0.75, "on a job %d%% of the time" % (busy * 100 / maxi(1, seen_)))
	print("on a job %d%% of the time" % (busy * 100 / maxi(1, seen_)))
	# broke: nobody leaves, but they stay home, and there is no debt
	c = GS.company
	for r in c.riders():
		r.trip = {}
	c.today = 0
	c.hours = Company.FULL_DAY
	var team := c.staff.size()
	GS.money = 10
	GS.bank.savings = 50000
	c.settle(GS.day + 1)
	ok(team > 0 and c.staff.size() == team and c.hq != "" and c.last < -10 and GS.money == 0 and GS.bank.savings == 50010 + c.last, "company bills reach into the savings too: %d" % c.last)
	c.today = 0
	c.hours = Company.FULL_DAY
	GS.bank.savings = 0
	GS.money = 0
	c.settle(GS.day + 1)
	ok(GS.money == 0 and GS.bank.savings == 0 and c.staff.size() == team and c.hq == "" and c.at_work() == 0, "broke: the office is gone, the people stay")
	c.hq = "of_giangvo"
	ok(c.at_work() == 0, "but nobody works a day without the last one's pay")
	c.hours = Company.FULL_DAY
	c.hq_paid = true
	c.settle(GS.day + 1)
	ok(GS.money == 0 and c.at_work() == c.riders().size(), "and the day after they are back")
	# a company from when it had warehouses and bikes of its own
	GS.reset()
	GS.start_day()
	GS.money = 500
	c = GS.company
	c.unpack({"registered": true, "name": "Cũ", "color": "3a8fe0", "hq": "of_phoco", "hq_owned": ["of_phoco"], "hq_paid": true, "depots": {"ga": true}, "fleet": [{"model": "trau150", "own": true, "paid": true}, {"model": "song110", "own": false, "paid": true}],
		"staff": [{"name": "Lan", "role": "rider", "pace": 1.15, "care": 0.9, "wage": 90.0, "depot": "ga", "bike": "trau150", "know": {"heavy": 200.0}, "days": 8.0, "paid": true}, {"name": "Hùng", "role": "rider", "pace": 0.9, "care": 0.5, "wage": 70.0, "depot": "ga", "bike": "", "know": {}, "days": 1.0},
			{"name": "Oanh", "role": "dispatcher", "pace": 1.0, "care": 0.5, "wage": 160.0, "days": 3.0}],
		"today": 40.0, "drops": 9.0, "last": 100.0, "earned": 900.0, "worked": 480.0, "news": [], "orders": {"ga": 5.0}, "opened": 1.0, "contracts": [{"who": "X", "depot": "ga"}], "asks": [], "takings": {}, "report": [{"kind": "depot", "id": "ga"}], "till": 300.0, "spent": 120.0})
	ok(GS.money == 680 and GS.refund == 2200, "the till and the bikes you bought are paid back: %d" % GS.money)
	ok(c.staff.size() == 3 and c.staff[0].name == "Lan" and c.staff[0].bike == "trau150" and c.staff[0].skill.strength >= 3 and Faces.parts(c.staff[0].face).f and c.at_work() == 2 and c.contracts.is_empty() and c.report.is_empty(), "everybody stays, on a bike of their own")
	GS.refund = 0
	GS.advance(360.0)
	ok(c.jobs > 0, "and they go to work")
	# what a company earns, small and large: left alone, and run with care
	for plan in [["of_giangvo", 3, 0], ["of_giangvo", 4, 1], ["of_giangvo", 4, 2], ["of_giangvo", 4, 3], ["of_longbien", 7, 1], ["of_haiba", 12, 1], ["of_haiba", 16, 2]]:
		var made := []
		for cared in [false, true]:
			GS.reset()
			GS.start_day()
			GS.money = 90000
			c = GS.company
			c.found("X", Color.RED)
			c.take_office(plan[0])
			for i in plan[1]:
				c.rng.seed = 100 + i # the same people either way
				c.hire(c._person("rider", "R%d" % i, plan[2]))
			c.rng.seed = 11
			var sum := 0
			var bonus := 0
			var done := 0
			var least := INF
			for i in 15:
				GS.start_day()
				if cared:
					_run_well(c)
				GS.advance(720.0)
				bonus += c.bonus
				done += c.jobs
				GS.end_day()
				GS.close_day()
				if i > 0:
					sum += c.last
					least = minf(least, c.last)
			made.append(sum / 14)
			print("%d %ss, %s: %d a day (worst %d), bills %d, bonuses %d, %.1f jobs each" % [plan[1], Company.GRADES[plan[2]].name, "run well" if cared else "left alone", sum / 14, least, c.daily(), bonus / 15, done / 15.0 / plan[1]])
			ok(sum > 0 and c.staff.size() == plan[1], "it pays")
		ok(made[1] > made[0] * 1.15 and made[1] < made[0] * 2.0, "and more when you see to it: %s" % [made])
	ok(GS.won, "twelve riders make you the biggest")
	# a save from when a company was only a button
	GS.reset()
	GS.won = true
	GS.save_game()
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GS.save_path))
	old.erase("company")
	var f := FileAccess.open(GS.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	ok(GS.load_game() and GS.company.registered and GS.money == 80 + 4500, "whoever bought the old one has it, and the difference")

## The dyke is up, the rest is flat, and the flyovers can be ridden over and under.
func _heights(g: RoadGraph, city: CityBuilder) -> void:
	ok(is_equal_approx(Terrain.h(Vector2(245, 60)), Terrain.TALL), "the dyke road is raised")
	ok(Terrain.h(Vector2(48, -100)) == 0.0 and Terrain.h(Vector2(256, 556)) < 0.6, "the city is flat and the dyke comes down at its end")
	var steepest := 0.0
	for e in g.streets:
		var s := 1.0
		while s < e.length:
			steepest = maxf(steepest, absf(Terrain.h(e.at(s)) - Terrain.h(e.at(s - 1.0))))
			s += 1.0
	ok(steepest < 0.22, "no street is steeper than a bike can take: %.2f" % steepest)
	for l in CityData.LAKES:
		for i in 24:
			ok(Terrain.h(CityData.shore_of(l).at(TAU * i / 24)[0]) == 0.0, "lakes lie level")
	ok(g.decks.size() == CityData.FLYOVERS.size() + CityData.TUNNELS.size() + CityData.BRIDGES.size() + 2 and g.feet.size() == g.decks.size() * 2, "%d flyovers and bridges" % g.decks.size())
	for e in g.decks:
		print("flyover %s: %d m" % [e.name, e.length])
		var climb := 0.0
		for i in int(e.length) - 1:
			climb = maxf(climb, absf(e.lift(i + 1.0) - e.lift(i)))
		ok(climb < 0.235, "%s climbs gently: %.2f" % [e.name, climb])
		var crossed := false
		for o in g.streets:
			var x = Geometry2D.segment_intersects_segment(e.pa, e.pb, o.pa, o.pb)
			if x != null and absf(o.dir.dot(e.dir)) < 0.9:
				crossed = true
				for side in [-1.0, 1.0]:
					var up := e.lift((x + o.dir * side - e.pa).dot(e.dir))
					if e.under:
						ok(-Tunnel.SOFFIT - up > 3.2 and e.cover > o.half + 1.0, "there is headroom in " + e.name)
					else:
						ok(up - Flyover.THICK > (3.2 if o.type > 0 else 2.1), "a bus fits under " + e.name)
		ok(e.bridge or crossed or g.signals.keys().any(func(n): return g.nodes[n].distance_to(e.at(e.length * 0.5)) < 6.5), e.name + " crosses something")
		var deck := -1 # ride over it
		var top := 0.0
		for i in int(e.length * 2.0) + 8:
			var p := e.at(i * 0.5 - 2.0, minf(1.5, e.half * 0.5))
			deck = g.deck_at(p, deck)
			top = maxf(top, absf(g.height(p, deck)))
		if e.bow != 0.0: # its ramps keep to the middle of the road, the rest is high enough, and it turns gently
			for i in int(e.length):
				var l := g.locate(e.at(i))
				ok(e.lift(i) > Flyover.CLEAR or l.dist < 0.6, "%s: a ramp in the middle of the road at %d m (%.1f)" % [e.name, i, l.dist])
				ok(absf(Terrain.h(e.at(i)) - e.base) < 0.05, "the ground is level below it")
				ok(absf(e.way(i).angle_to(e.way(i + 1.0))) < 0.03 and e.at(i).distance_to(e.at(i + 1.0)) < 1.05, "and it bends smoothly")
			ok(e.lift(e.length * 0.5) - Flyover.THICK > 3.2, "a bus fits under it")
			for t in city.solid.c.size(): # nothing tall grows through it
				var s := (city.solid.c[t] - e.pa).dot(e.dir)
				if s > 0.0 and s < e.length and absf(e.lat_of(city.solid.c[t])) < e.half + 0.3:
					ok(city.solid.height[t] < 4.0, "something stands through it at %s" % city.solid.c[t])
		ok(deck == -1 and top > 4.9, "over %s and down again (%.1f m)" % [e.name, top])
		deck = -1
		for i in 60: # and under it
			deck = maxi(deck, g.deck_at(e.at(e.length * 0.5) + e.right * (i - 30) * 0.5, deck))
		ok(deck == -1, "riding beneath keeps you on the ground")
		ok(g.near(e.at(e.length * 0.5)).find(e.id) < 0 and not g.signals.has(e.a), "flyovers are not mistaken for streets")
	var over := 0
	g.ordinary = true
	for i in g.decks.size(): # the quickest way straight through uses it
		var e := g.decks[i]
		var ends := []
		for n in [e.a, e.b]:
			for ei in g.node_edges[n]:
				if not g.edges[ei].deck and g.edges[ei].inner == 0.0:
					ends.append({"edge": ei, "s": g.edges[ei].length * 0.5})
		var used: bool = g.path_to(g.explore(ends[0], 600.0, 1.0, false), ends[1]).edges.has(e.id)
		over += int(used)
		if not used:
			print("not used: ", e.name, e.pa, ends)
	g.ordinary = false
	ok(over == g.decks.size(), "routes use the flyovers: %d" % over)

## The airport can be reached by both its bridges, and the ways out of town are shut.
func _edges(g: RoadGraph, city: CityBuilder) -> void:
	var doors := city.addresses.filter(func(a): return a.label.contains("Sân bay Nội Bài"))
	var bends := CityData.shoreline(CityData.FAR)
	var sharp := 0.0
	for line in [bends, CityData.shoreline(CityData.FAR_NORTH)]:
		for i in range(1, line.size() - 1):
			sharp = maxf(sharp, absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])))
	ok(sharp < 0.5, "the river has no corners (%.2f)" % sharp)
	for h in city._houses:
		if CityData.across(h[0]) and not TamDao.up(h[0]):
			ok(FarBank.dry(h[0]), "a house on dry land at %s" % h[0])
	for z in range(-330, 740, 5): # riding west from the villages ends at the wall, or on a bridge
		var bank := Vector2(FarBank.shore(z), z)
		if not g.decks.any(func(e): return e.bridge and Geometry2D.get_closest_point_to_segment(bank, e.pa, e.pb).distance_to(bank) < 12.0):
			ok(city.solid.ray(bank + Vector2(6, 0), bank - Vector2(3, 0), 0.0) < 1.0, "a wall along the water at %d" % z)
	for x in range(-660, 430, 20): # and riding south off the road along the north bank
		var shore := Vector2(x, Outskirts.north(x))
		if not g.decks.any(func(e): return e.bridge and Geometry2D.get_closest_point_to_segment(shore, e.pa, e.pb).distance_to(shore) < 12.0) and absf(x + 545.0) > 18.0: # but for where the river from the hills comes in
			ok(city.solid.ray(shore - Vector2(0, 6), shore + Vector2(0, 3), 0.0) < 1.0, "a wall along the north shore at %d" % x)
	ok(doors.size() == 4, "%d addresses at the airport" % doors.size())
	var quiet := g.edges.filter(func(e): return Traffic._nobody(e))
	ok(quiet.size() >= 1 and quiet.all(func(e): return city.stalls_on.get(e.id, []).all(func(q): return q[2] in ["sua_xe", "xang_le"])), "no food stalls and their guests on the %d roads by the airport" % quiet.size())
	for from in ["longbien", "battrang"]:
		var x := g.explore({"edge": GS.poi(from).edge, "s": GS.poi(from).s}, 600.0)
		for a in doors:
			ok(g.time_to(x, a) < 400.0, "%s from %s" % [a.label, from])
	for name in ["Cầu Nhật Tân", "Cầu Tứ Liên", "Cầu Đông Trù", "Cầu Vĩnh Tuy", "Cầu Trần Hưng Đạo"]:
		var bridge := g.decks.filter(func(e): return e.name == name)
		ok(bridge.size() == 1, name + " stands")
		ok(city.solid.ray(g.nodes[bridge[0].b] + bridge[0].dir * 0.5, g.nodes[bridge[0].b] + bridge[0].dir * 9.0, 0.0) >= 1.0, name + " is open at its far end")
	ok(city.exits.size() == Outskirts.EXITS.size() - 4, "%d closed roads" % city.exits.size())
	for e: Outskirts.Exit in city.exits:
		for side: float in [-0.95, -0.5, 0.0, 0.5, 0.95]:
			var p := e.at + e.dir.orthogonal() * side * (e.half + e.walk)
			ok(city.solid.ray(p - e.dir * 1.0, p + e.dir * 3.0, 0.0) < 1.0, "the road to %s is shut" % e.to)
		ok(city.addresses.all(func(a): return (a.stop - e.at).dot(e.dir) < 0.0 or absf((a.stop - e.at).dot(e.dir.orthogonal())) > e.half or a.stop.distance_to(e.at) > 40.0), "nobody lives behind it")
	var old := CityData.built_in() # a map saved before there was an airport
	old.version = 1
	# a map from before the railway moved
	var before := {"version": 2, "roads": CityData.BASE_ROADS.duplicate(true), "warehouses": [{"id": "ga", "at": [-160, 70]}], "garages": [], "fuels": [{"id": "f2", "at": [-140, 111]}]}
	before.roads.filter(func(q): return q[0] == "Phố Đường Tàu")[0][2] = CityData.MOVED_ROADS["Phố Đường Tàu"][0].duplicate()
	CityData._move_railway(before)
	ok(before.roads == CityData.BASE_ROADS, "an older map gets the railway behind the station")
	ok(before.warehouses[0].at == [-106, 70] and before.fuels[0].at == [-140, 111], "and what stood in the way moves, unless somebody had moved it")
	old.roads = CityData.BASE_ROADS.duplicate(true)
	old.lakes = CityData.BASE_LAKES.duplicate(true)
	var f := FileAccess.open((own + "old_map.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var m := CityData.read((own + "old_map.json"))
	ok(m.roads.size() == CityData.built_in().roads.size(), "older maps get the airport roads: %d, %d" % [m.roads.size(), CityData.built_in().roads.size()])
	f = FileAccess.open((own + "old_map.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	f.close()
	ok(CityData.read((own + "old_map.json")).roads.size() == m.roads.size(), "once only")
	var third := {"version": 3, "roads": CityData.BASE_ROADS.duplicate(true) + [["Cầu Nhật Tân", 1, [150, -430, 166, -436]], ["Võ Nguyên Giáp", 1, [505, -500, 740, -456]], ["Đê Sông Đuống", 1, [740, -364, 521, -290]]]}
	for k in ["lakes", "basins", "buildings", "warehouses", "garages", "fuels"]:
		third[k] = old[k]
	f = FileAccess.open((own + "old_map.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(third))
	f.close()
	ok(CityData.read((own + "old_map.json")).roads.size() == m.roads.size(), "and a map with the first airport gets the new roads in place of its own")
	var narrow := CityData.built_in() # a map from before the airport road was widened
	narrow.version = 5
	narrow.roads = narrow.roads.filter(func(r): return not CityData.NARROW_ROADS.any(func(q): return q[0] == r[0])) + CityData.NARROW_ROADS.duplicate(true)
	f = FileAccess.open((own + "old_map.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(narrow))
	f.close()
	var wide: Array = CityData.read((own + "old_map.json")).roads
	ok(wide.any(func(r): return r[0] == "Võ Nguyên Giáp" and r[1] == 2) and wide.all(func(r): return not CityData.NARROW_ROADS.any(func(q): return CityData._same(q[2], r[2]))), "a saved map gets the wide airport road")
	DirAccess.remove_absolute(ProjectSettings.globalize_path((own + "old_map.json")))
	var big := g.edges.filter(func(e): return e.name == "Võ Nguyên Giáp" and e.type == CityData.AVENUE)
	ok(big.size() > 8, "%d stretches of avenue along the north bank" % big.size())
	var link := g.streets.filter(func(e): return e.type == CityData.AVENUE and (e.name in ["Đường Hoàng Sa", "Đường Nhật Tân - Nội Bài", "Võ Chí Công", "Đường Âu Cơ", "Đường Vân Trì", "Quốc lộ 3", "Đường Hải Bối"]))
	ok(link.size() > 30, "and %d between the new bridge, the airport and the old road" % link.size())
	big += link
	for e in big:
		for i in 9: # room to ride from kerb to kerb, all the way along
			var s: float = lerpf(9.0, e.length - 9.0, i / 8.0) if e.length > 18.0 else e.length * 0.5
			ok(city.solid.push_out(e.at(s, e.half - 0.6), 0.4)[1] == Vector2.ZERO and city.solid.push_out(e.at(s, 0.6 - e.half), 0.4)[1] == Vector2.ZERO, "%s is clear at %s" % [e.name, e.at(s)])

## The land in the middle of the river: clear of both banks, green, and low under the bridge.
## Kim Ngưu: water between the lanes, a bridge at every crossing, and routes that keep to their own side.
func _canal(g: RoadGraph, city: CityBuilder) -> void:
	var on := g.streets.filter(func(e): return e.canal)
	ok(on.size() == g.streets.filter(func(e): return e.name == "Kim Ngưu").size() and Canal.all(g).size() == on.size() and on.size() >= 5, "%d stretches of canal" % on.size())
	var open := 0
	for e in on:
		var r := Canal.reach(g, e)
		for i in ceili(e.length):
			ok(city.solid.push_out(e.at(i, e.inner + 1.2), 0.5)[1] == Vector2.ZERO and city.solid.push_out(e.at(i, -e.inner - 1.2), 0.5)[1] == Vector2.ZERO, "the lanes beside it are free at %s" % e.at(i))
			if i > r[0] + 1.0 and i < r[1] - 1.0:
				ok(city.solid.push_out(e.at(i), 0.5)[1] != Vector2.ZERO, "nobody rides into the water at %s" % e.at(i))
	for o in g.streets: # what crosses does so on dry land
		for e in on:
			var x = Geometry2D.segment_intersects_segment(o.pa - o.dir, o.pb + o.dir, e.pa, e.pb)
			if o.canal or x == null:
				continue
			open += 1
			for i in range(-12, 13):
				for side: float in [-o.half + 0.7, 0.0, o.half - 0.7]:
					var p: Vector2 = x + o.dir * i * 0.5 + o.right * side
					ok(city.solid.push_out(p, 0.4)[1] == Vector2.ZERO, "%s crosses at %s" % [o.name, p])
	ok(open >= 6, "%d streets reach it" % open)
	for a in city.addresses:
		var e: RoadGraph.Edge = g.edges[a.edge]
		if not e.canal:
			continue
		for from in [{"edge": g.locate(Vector2(118, 440)).edge, "s": 5.0}, {"edge": e.id, "s": e.length * 0.5, "lat": 6.0}, {"edge": e.id, "s": e.length * 0.5, "lat": -6.0}]:
			var x := g.explore(from, 600.0)
			var way := g.path_to(x, a)
			var pts: PackedVector2Array = way.points
			ok(is_finite(g.time_to(x, a)) and pts.size() > 1, "a way to %s" % a.label)
			if pts.size() > 1 and pts[-2].distance_to(pts[-1]) > 2.0:
				ok((pts[-1] - pts[-2]).dot(e.dir) * a.side > 0.0 or pts.size() == 2 and pts[0].distance_to(pts[1]) < 8.5, "it comes in on the right side at %s" % a.label)

## What came with version 20.
func _south_side(g: RoadGraph, city: CityBuilder) -> void:
	ok(not g.streets.any(func(e): return e.name == "Huỳnh Thúc Kháng") and g.streets.any(func(e): return e.name == "Ngõ 165 Giảng Võ" and e.type == CityData.ALLEY), "Huỳnh Thúc Kháng is an alley")
	var dive: RoadGraph.Edge = g.decks.filter(func(e): return e.name == "Hầm chui Kim Liên")[0]
	for at in [Vector2(-154, 321.4), Vector2(-125, 322)]:
		ok(absf((at - dive.pa).dot(dive.dir) - dive.length * 0.5) < dive.cover - 9.0, "it runs under the roof at %s" % at)
		ok(-Tunnel.SOFFIT - dive.lift((at - dive.pa).dot(dive.dir)) > 3.2, "with headroom")
	ok(not g.decks.any(func(e): return e.name.contains("Cầu vượt Kim Liên")), "and the flyover is gone")
	for r in Villas.ROWS:
		var n := 0
		for h in city._houses:
			if r.has_point(h[0]):
				n += 1
				ok(h[2] * 2.0 > 7.0, "only large villas at %s" % h[0])
		ok(n >= 2, "%d villas in %s" % [n, r])
	ok(city._houses.filter(func(h): return Villas.TOWN.has_point(h[0])).size() >= 8, "town houses beside them")
	for l in CityData.SOUTH_SIDE_LANDS:
		var p := CityBuilder.points(l[1])
		ok(not city.addresses.any(func(a): return Geometry2D.is_point_in_polygon(a.door, p)), "nobody lives on the new green")
	for name in ["Vườn hoa Lê Nin", "Công viên Trại Găng"]:
		ok(CityData.BUILDINGS.filter(func(b): return b.get("label", "") == name).size() == 1, name)
	ok(CityData.in_lake(CityData.TRAI_GANG_LAKE, Vector2(146, 361)) and CityData.LAKES.has(CityData.TRAI_GANG_LAKE), "with its lake")
	ok(Sandbank.shoals().size() == CityData.SHOALS.size() and Sandbank.silt.size() > 800, "%d plants on the silt" % Sandbank.silt.size())
	for q in Sandbank.silt:
		ok(CityData.in_river(q[1] + Vector2(0, 3.2)) or q[0] == "reeds" or not city._inside(q[1]), "%s grows outside the bank at %s" % [q[0], q[1]])
		ok(Train.near_any(q[1]) > 5.0, "clear of the railway")

## The wide roads across the river, the two bridges that changed, and where the map ends.
func _balanced(g: RoadGraph, city: CityBuilder) -> void:
	var names := {}
	for e in g.streets:
		names[e.name] = maxi(names.get(e.name, 0), e.type)
		ok(CityData.WORLD.has_point(e.pa) and CityData.WORLD.has_point(e.pb), "%s stays on the map" % e.name)
	for name in ["Võ Văn Kiệt", "Quốc lộ 3", "Đường Tiên Dương", "Đường Nguyễn Văn Cừ", "Đường Cổ Linh", "Đường Thạch Bàn"]:
		ok(names.get(name, 0) == CityData.AVENUE, "%s is wide" % name)
	ok(not names.has("Đường Cánh Đồng") and not names.has("Cầu Thanh Trì"), "what they replace is gone")
	var over := g.decks.filter(func(e): return e.bridge)
	ok(over.size() == 8 and absf(over.filter(func(e): return e.name == "Cầu Vĩnh Tuy")[0].pa.y - 557.0) < 1.0, "Cầu Vĩnh Tuy is where Cầu Thanh Trì was")
	for e in g.streets:
		if e.name in ["Đường Nguyễn Văn Cừ", "Đường Cổ Linh", "Đường Thạch Bàn", "Võ Văn Kiệt", "Đường Tiên Dương"]:
			for i in 9:
				var s: float = lerpf(9.0, e.length - 9.0, i / 8.0) if e.length > 18.0 else e.length * 0.5
				ok(city.solid.push_out(e.at(s, e.half - 0.6), 0.4)[1] == Vector2.ZERO and city.solid.push_out(e.at(s, 0.6 - e.half), 0.4)[1] == Vector2.ZERO, "%s is clear at %s" % [e.name, e.at(s)])
	for a in city.addresses:
		ok(CityData.WORLD.has_point(a.stop), "%s is on the map" % a.label)
	var fort: Dictionary = CityData.BUILDINGS.filter(func(b): return b.kind == "co_loa")[0]
	var by: RoadGraph.Edge = g.edges[g.locate(Vector2(570, -649)).edge]
	ok(by.name == "Võ Nguyên Giáp" and absf(sin(by.dir.angle() - deg_to_rad(fort.turn))) < 0.02, "Cổ Loa lies along the road")
	var view := MapView.new()
	for shape in [Vector2(200, 180), Vector2(400, 180), Vector2(180, 400)]: # however far out and wherever you drag it
		view.zoom = 0.0
		for to in [Vector2(-9999, -9999), Vector2(9999, 9999)]:
			view.focus = to
			view.layout(Rect2(Vector2.ZERO, shape))
			ok(CityData.WORLD.grow(1.0).encloses(Rect2(view.to_world(Vector2.ZERO), view.to_world(shape) - view.to_world(Vector2.ZERO))), "nothing beyond the map in a view of %s" % shape)
	var low := [0, 0]
	for b in CityData.BASINS:
		low[0] += int(b[0] > 100.0 and b[0] < 345.0)
		low[1] += int(b[1] < -300.0 and b[1] > -600.0 and b[0] < 345.0)
	ok(low[0] >= 10 and low[1] >= 7, "%d low spots in the east, %d in the north" % low)

## Extreme heat and bad air: the days, the two meters, and what helps.
func _exposed(g: RoadGraph, city: CityBuilder) -> void:
	var had := [GS.worn.duplicate(), GS.up.duplicate(), GS.day, GS.minute, GS.perks.duplicate(), GS.settles.duplicate(), GS.bites.duplicate()]
	GS.worn = {"hat": "", "watch": "", "phone": "", "clothes": "", "mask": ""}
	var w := Weather.new()
	var days := [0, 0]
	for d in range(1, 201):
		w.roll(d)
		var hot := w.plan.any(func(q): return q[1] == "heat")
		var bad := w.plan.any(func(q): return q[1] == "smog")
		days[0] += int(hot)
		days[1] += int(bad)
		if (hot or bad) and (d < Weather.HARSH_FROM or hot and bad or w.water(800.0) > 0.0 or hot and (w.heat(780.0) < 1.0 or w.heat(1300.0) > 0.0) or bad and w.smog(600.0) < 1.0):
			ok(false, "day %d: %s" % [d, w.plan])
		if hot or bad:
			GS.day = d
			GS.weather.roll(d)
			var told: Array = GS.news.lead()
			ok(Glyphs.ART.has(told[2]) and Paper.in_lines(told[1], 253.0).size() <= 3, "the paper of day %d: %s" % [d, told])
			ok(w.blocks(420.0, GS.DAWN).any(func(b): return b[2] == ("heat" if hot else "smog")), "and its forecast shows it")
	ok(days.min() >= 12 and days.max() <= 40, "%d days of extreme heat and %d of bad air in 200" % days)
	print("extreme heat on %d of 200 days, bad air on %d" % days)
	var ends := {"heat": [0, 0], "smog": [0, 0]}
	for d in range(3, 201):
		w.roll(d)
		for what in ends:
			for i in w.plan.size():
				if w.plan[i][1] == what:
					var next: String = w.plan[i + 1][1]
					var wet_: bool = next in ["thunder", "rain"]
					ends[what][int(wet_)] += 1
					ok(wet_ == Weather.breaks(d) and (not wet_ or next == ("thunder" if what == "heat" else "rain")) and w.get(what).call(w.plan[i + 1][0] + 15.0) == 0.0, "day %d: %s" % [d, w.plan])
					for j in range(1, w.plan.size()):
						ok(w.plan[j][0] >= w.plan[j - 1][0] + 20.0, "one after the other on day %d: %s" % [d, w.plan])
	ok(ends.heat.min() >= 5 and ends.smog.min() >= 5, "some end dry, some in rain: %s" % ends)
	print("dry or wet ends: %s" % ends)
	var x := Exposure.new()
	GS.exposure = x
	x.smog = 1.0
	x.heat = 1.0
	x.pass_time(20.0, 0.0, 0.0, 1.0, 0.0)
	var dry_ := [x.smog, x.heat]
	x.smog = 1.0
	x.heat = 1.0
	x.pass_time(20.0, 0.0, 0.0, 1.0, 0.65)
	ok(1.0 - x.smog > (1.0 - dry_[0]) * 2.5 and x.heat < dry_[1], "rain clears the air and cools you down")
	x.clear()
	var plain := GS.effort(1000.0)
	var till := func(what: String, sun: float, dust: float, thick := 1.0) -> int:
		x.clear()
		for i in 5000:
			if x.get(what) >= 1.0:
				return i
			x.pass_time(1.0, sun, dust, thick)
		return 5000
	var heat: int = till.call("heat", 1.0, 0.0)
	ok(heat >= 74 and heat <= 77 and is_equal_approx(GS.effort(1000.0), plain * 1.6), "overheated after %d minutes, and riding takes more" % heat)
	x.heat = 0.99
	ok(is_equal_approx(GS.effort(1000.0), plain), "but not before the meter is full")
	GS.finish_meal("tra_da")
	ok(is_equal_approx(x.heat, 0.49), "a glass of trà đá takes half of it away")
	x.shaded = true
	x.pass_time(14.0, 1.0, 0.0)
	ok(x.heat == 0.0, "and the shade the rest")
	x.shaded = false
	var air: int = till.call("smog", 0.0, 1.0)
	ok(air >= 199 and air <= 202 and is_equal_approx(GS.effort(1000.0), plain * 1.5 * (1.0 - GS.AWAKE_SAVES)), "bad air after %d minutes" % air) # the tea still works
	ok(till.call("smog", 0.0, 1.0, Exposure.DUSTY[0]) > air and till.call("smog", 0.0, 1.0, Exposure.DUSTY[2]) < air, "alleys are cleaner than avenues")
	var last := air
	for m in ["cloth", "carbon", "gas"]:
		GS.worn.mask = m
		var now: int = till.call("smog", 0.0, 1.0)
		ok(now > last * 1.2, "a %s keeps it off for %d minutes" % [Gear.ITEMS[m].name, now])
		last = now
	GS.worn.mask = ""
	GS.up.sauna = 5
	GS.up.lungs = 5
	ok(till.call("heat", 1.0, 0.0) > heat * 1.3 and till.call("smog", 0.0, 1.0) > air * 1.3, "and so does training")
	x.clear()
	var wet := [0, 0]
	for k in 2: # a storm, and plain rain
		x.clear()
		while x.soak < 1.0 and wet[k] < 500:
			x.pass_time(1.0, 0.0, 0.0, 1.0, [1.0, 0.65][k])
			wet[k] += 1
	ok(wet[0] >= 29 and wet[0] <= 31 and wet[1] > 40 and wet[1] < 50 and is_equal_approx(GS.effort(1000.0), plain * 1.5 * (1.0 - GS.AWAKE_SAVES)), "wet through after %d minutes of storm, %d of rain" % wet)
	GS.worn.clothes = "poncho"
	x.pass_time(10.0, 0.0, 0.0, 1.0, 1.0)
	ok(x.soak < 0.8, "in a poncho you dry, even in a storm")
	x.clear()
	x.pass_time(300.0, 0.0, 0.0, 1.0, 1.0)
	ok(x.soak == 0.0, "and never get wet")
	GS.worn.clothes = ""
	GS.worn.mask = "ninja"
	ok(till.call("heat", 1.0, 0.0) > heat * 1.7, "a sun mask helps against the heat as well")
	x.clear()
	var leafy := 0
	var long := 0
	for e in g.streets:
		if e.type > 0 and not e.deck:
			for s in range(5, int(e.length) - 5, 5):
				leafy += int(city.under_leaves(e.at(s, e.half - 1.5)))
				long += 1
	ok(leafy > long * 0.05 and leafy < long * 0.7, "%d%% of the kerbs are in the shade of a tree" % (100 * leafy / long))
	print("%d%% of the kerbs are in the shade of a tree" % (100 * leafy / long))
	GS.worn = had[0]
	GS.up = had[1]
	GS.day = had[2]
	GS.minute = had[3]
	GS.perks = had[4]
	GS.settles = had[5]
	GS.bites = had[6]
	GS.weather.roll(GS.day)

## Floods, the gear against them, typhoons, and what an old save gets for a watch that is gone.
func _soaked() -> void:
	var had := [GS.condition, GS.worn.duplicate(), GS.gear.duplicate(), GS.money]
	GS.worn = {"hat": "", "watch": "", "phone": "", "clothes": "", "mask": ""}
	var lost := []
	for on in [["", ""], ["snorkel", ""], ["", "waders"], ["snorkel", "waders"]]:
		GS.worn.hat = on[0]
		GS.worn.clothes = on[1]
		GS.condition = 1.0
		GS.drown(1.0, 5.0)
		lost.append(1.0 - GS.condition)
	ok(lost[0] > 0.05 and is_equal_approx(lost[1], lost[0] * 0.7) and is_equal_approx(lost[2], lost[0] * 0.5) and is_equal_approx(lost[3], lost[0] * 0.2), "gear keeps the flood out: %s" % [lost])
	var w := Weather.new()
	var days := 0
	var supers := []
	for d in range(2, 200):
		w.roll(d)
		if Weather.super_on(d):
			var hit := w.typhoon()
			supers.append(d)
			ok(w.plan.any(func(q): return q[1] == "super") and hit[1] - hit[0] >= 480.0 and hit[1] < 1800.0 and w.wind(hit[0] + 60.0) > 2.0, "a super typhoon on day %d for %d hours" % [d, int((hit[1] - hit[0]) / 60.0)])
		var blow := w.typhoon()
		if not blow.is_empty() and blow[0] < 1170.0 and not Weather.super_on(d):
			days += 1
			ok(blow[1] - blow[0] >= 180.0 and w.gale(blow[0] + 30.0) == 1.0 and w.water(blow[1]) > 0.8, "a typhoon on day %d blows for hours and floods the streets" % d)
	ok(days > 10 and days < 45, "%d typhoons in 200 days" % days)
	print("super typhoons on days ", supers)
	var day_was := GS.day
	for d in supers:
		for n in [3, 2, 1, 0]:
			GS.day = d - n
			GS.weather.roll(GS.day)
			var told: Array = GS.news.lead()
			ok("uper typhoon" in told[0] + told[1], "the paper of day %d warns of day %d: %s" % [d - n, d, told])
			ok(Paper.in_lines(told[1], 253.0).size() <= 3, "and it fits: %s" % told[1])
	GS.day = 1
	ok(Weather.super_in(1) == 0, "nothing to warn of on the first day")
	GS.day = day_was
	GS.weather.roll(day_was)
	ok(supers.size() > 6 and supers.size() < 24 and supers[0] >= Weather.SUPER_FROM, "%d super typhoons in 200 days" % supers.size())
	w.force("storm")
	ok(w.gale(700.0) == 0.0, "a storm is not one")
	GS.worn = had[1]
	GS.gear = had[2]
	GS.condition = had[0]
	GS.money = had[3]

func _sandbank(g: RoadGraph) -> void:
	var p := Sandbank.shape()
	ok(Lands.sound(p) and FarBank.area(p) > 5000.0, "a sandbank of %d square metres" % FarBank.area(p))
	for q in p:
		ok(not CityData.far_lands().any(func(l): return Geometry2D.is_point_in_polygon(q, l)) and Geometry2D.is_point_in_polygon(q, MapView.river()), "water all round it at %s" % q.round())
	var bridge: RoadGraph.Edge = g.decks.filter(func(e): return e.name == "Cầu Chương Dương")[0]
	var kinds := {}
	for q in Sandbank.plants:
		kinds[q[0]] = kinds.get(q[0], 0) + 1
		ok(q[0] == "reeds" or Geometry2D.is_point_in_polygon(q[1], p) and Geometry2D.get_closest_point_to_segment(q[1], bridge.pa, bridge.pb).distance_to(q[1]) > 9.0, "%s stands on land, clear of the bridge" % q[0])
	print("sandbank: ", kinds)
	ok(kinds.size() == 8 and kinds.banana > 100 and Sandbank.plants.size() > 400, "%d plants on it" % Sandbank.plants.size())

## The green bank under Cầu Tứ Liên, the village road to Cầu Đông Trù and the places by the airport.
func _airport_side(g: RoadGraph, city: CityBuilder) -> void:
	var kinds := {}
	for q in Sandbank.grown:
		kinds[q[0]] = kinds.get(q[0], 0) + 1
		ok((FarBank.dry(q[1]) or FarBank.dry(q[1] + Vector2(0.03, 0.05))) and Train.near_any(q[1]) > 5.0 and city._off_road(q[1], 0.0), "%s stands clear at %s (%s, rail %.1f, road %s)" % [q[0], q[1], FarBank.dry(q[1]), Train.near_any(q[1]), city._off_road(q[1], 0.0)])
	print("north bank: ", kinds)
	ok(kinds.size() == 8 and Sandbank.grown.size() > 500, "%d plants on the north bank" % Sandbank.grown.size())
	ok(not city.fields.any(func(f): return Array(f).any(func(p): return Sandbank.in_woods(p, -1.0))), "and no rice among them")
	for id in ["g_port", "f_port", "sanbay"]:
		var p := GS.poi(id)
		ok(not p.is_empty() and p.stop.distance_to(Airport.PLACE) < 130.0, "%s is near the airport" % id)
	for kind in ["airport_parking", "air_cargo", "co_loa"]:
		var there := CityData.BUILDINGS.filter(func(b): return b.kind == kind)
		ok(there.size() == 1, "one %s" % kind)
		for b in there:
			ok(Vector2(b.at[0], b.at[1]).distance_to(Airport.PLACE) < 130.0 if kind != "co_loa" else Vector2(b.at[0], b.at[1]).distance_to(Vector2(606, -752)) < 1.0, "%s is where it belongs" % kind)
	var fort := func(p: Vector2) -> Vector2: return Vector2(606, -752) + p.rotated(deg_to_rad(CityData.CO_LOA_TURN))
	for q in [[fort.call(Vector2(0, 70)), fort.call(Vector2(0, 10))], [fort.call(Vector2(0, 47)), fort.call(Vector2(-6, 47))]]: # up through the gates of Cổ Loa to the temple's yard
		ok(city.solid.ray(q[0], q[1], 0.0) >= 1.0, "the way into Cổ Loa is open to %s" % q[1])
	for a in 24: # and its walls stand
		var d := Vector2.from_angle(TAU * a / 24.0)
		if absf(d.x) > 0.3 and CoLoa._open(CoLoa.WALLS[1], (d * Vector2(33, 46)).angle()) > 6.0:
			ok(city.solid.ray(fort.call(CoLoa._on(CoLoa.WALLS[1], (d * Vector2(33, 46)).angle()) * 0.8), fort.call(CoLoa._on(CoLoa.WALLS[1], (d * Vector2(33, 46)).angle()) * 1.2), 0.0) < 1.0, "a wall at %d" % (a * 15))
	# a map of the last version, with the airport and the first bridge as they were, and one with an airport of its own
	for moved in [false, true]:
		var was := CityData.built_in()
		was.version = 14
		was.bridges = CityData.BASE_BRIDGES.slice(0, 5).duplicate(true)
		was.bridges[2][0] = "Cầu Nhật Tân"
		was.airport = {"at": [143.0, -804.0], "turn": 0.0} if moved else CityData.FIRST_AIRPORT.duplicate(true)
		was.buildings = was.buildings.filter(func(b): return not b.kind in ["airport_parking", "air_cargo", "co_loa"])
		was.roads = was.roads.filter(func(r): return not CityData.LINK_ROADS.any(func(q): return q[0] == r[0]))
		was.roads.filter(func(r): return r[0] == "Cầu Tứ Liên")[0][0] = "Cầu Nhật Tân"
		var file := FileAccess.open(own + "link.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(was))
		file.close()
		var now := CityData.read(own + "link.json")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(own + "link.json"))
		ok(now.bridges.size() == 6 and CityData.built_in().bridges.all(func(r): return now.bridges.any(func(q): return q[0] == r[0])) and not now.roads.any(func(r): return r[0] == "Cầu Nhật Tân"), "an older map gets the new bridge and the old one's new name")
		ok(now.airport.at == ([143.0, -804.0] if moved else CityData.BASE_AIRPORT.at) and now.buildings.any(func(b): return b.kind == "co_loa") != moved, "and the airport, unless somebody had moved it")

## The country north of the airport: roads, homes, fields and the railway, up to the new edge.
func _northern() -> void:
	var old := CityData.built_in()
	old.version = 14
	old.roads = old.roads.filter(func(r): return not CityData.NORTH_ROADS.any(func(q): return q[0] == r[0]))
	old.roads = old.roads.filter(func(r): return not CityData.LONGER.has(r[0]))
	for n in CityData.LONGER:
		old.roads.append([n, 1 if n == "Quốc lộ 3" else 0, CityData.LONGER[n][0].duplicate()])
	old.roads.filter(func(r): return r[0] == "Đường Hải Bối")[0][2][7] = -850.0 # somebody's own course
	var f := FileAccess.open(own + "north.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var m := CityData.read(own + "north.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(own + "north.json"))
	var ends := func(n: String): return m.roads.filter(func(r): return r[0] == n)[-1][2][-1]
	ok(ends.call("Đường Vĩnh Ngọc") == -1182.0 and ends.call("Đường Hải Bối") == -850.0 and m.roads.any(func(r): return r[0] == "Đường Vân Trì"), "a map from before gets the north, but a road that was changed stays")
	CityData.use_base()
	var g := RoadGraph.new()
	g.build()
	ok(CityData.problems(g).is_empty() and g.reachable_count() == g.nodes.size(), "the north fits and can be reached")
	var city := CityBuilder.new()
	add_child(city)
	city.build(g)
	var homes := city.addresses.filter(func(a): return a.stop.y < -880.0)
	ok(homes.size() > 200, "%d addresses up there" % homes.size())
	ok(city.fields.filter(func(q): return q[0].y < -880.0).size() > 100, "and rice between them")
	for q in city.fields:
		if q[0].y < -700.0:
			ok(Array(q).all(func(p): return Train.near_any(p) > 4.5 and FarBank.dry(p)), "a field off the railway and out of the river at %s" % q[0])
	for h in city._houses:
		if h[0].y < -700.0:
			ok(Train.near_any(h[0]) > 7.0, "a house off the railway at %s" % h[0])
	ok(not city.exits.any(func(e): return e.to == "THÁI NGUYÊN"), "the road to the mountains is open")
	for to in ["SÓC SƠN", "PHÙ LỖ", "YÊN VIÊN", "MÊ LINH"]:
		ok(city.exits.filter(func(e): return e.to == to).size() == 1, "one closed road to %s" % to)
	ok(not city.exits.any(func(e): return absf(e.from.y + 862.0) < 1.0), "none in the middle of a road")
	var train := Train.new()
	add_child(train)
	train.setup(g)
	var over := train.crossings.filter(func(c): return c.at.y < -700.0)
	ok(over.size() == 2 and over.all(func(c): return c.arms.size() == 2 and Train.level(c.d, 0) < 0.05), "two level crossings with two barriers each")
	ok(train.crossings.filter(func(c): return c.gate != null and c.way == 0).all(func(c): return c.at.y > -520.0), "the gate to the railway bridge goes with the crossing beside it")
	var step := 0.0
	for y in range(-1255, -520):
		step = maxf(step, absf(Train.height(Vector2(-82, y)) - Train.height(Vector2(-82, y + 1))))
	ok(step < 0.05, "the line comes down gently: %.3f" % step)
	ok(CityData.open_land(Vector2(-400, -1150)) and CityData.open_land(Vector2(700, -1150)) and CityData.open_land(Vector2(-4, -1196)) and not CityData.open_land(Vector2(-300, -1400)), "the land can be ridden to the edge")
	for p in [Vector2(-600, -1100), Vector2(0, -1150), Vector2(780, -1180), Vector2(420, -900)]:
		ok(MapEditor.inside(p), "and built on at %s" % p)
	ok(not MapEditor.inside(Vector2(0, -1230)) and not MapEditor.inside(Vector2(-400, -700)), "but not beyond, nor in the river")
	CityData.ROADS.append(["Đường Sai", 1, [-160, -740, -20, -738]])
	var g2 := RoadGraph.new()
	g2.build()
	ok(CityData.problems(g2).any(func(p): return "railway bank" in p[2]), "a road through the railway bank is reported")
	train.free()
	city.free()
	CityData.use_base()

## A map with a bridge drawn in the editor and the airport somewhere else.
func _redrawn() -> void:
	var old := CityData.built_in()
	old.erase("bridges")
	old.erase("airport")
	old.version = 13
	var f := FileAccess.open(own + "redrawn.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var m := CityData.read(own + "redrawn.json")
	ok(m.bridges.size() == CityData.BASE_BRIDGES.size() and m.airport == CityData.BASE_AIRPORT, "an older map gets the bridges and the airport where they were")
	var at := CityData.BASE_BRIDGES.size()
	m.bridges.append(["Cầu Thử", 240.0, -100.0, 525.6, -99.7, CityData.ARCH])
	m.airport = CityData.FIRST_AIRPORT.duplicate(true)
	m.buildings = m.buildings.filter(func(b): return b.kind != "co_loa")
	m.roads = m.roads.filter(func(r): return not r[0] in ["Đường Cổ Loa", "Đường Tiên Dương"])
	ok(CityData.write(m, own + "redrawn.json"), "written")
	m = CityData.read(own + "redrawn.json")
	CityData.apply(m)
	for q in [own + "redrawn.json", own + "redrawn.json.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(q))
	ok(CityData.BRIDGES.size() == at + 1 and CityData.BRIDGES[at][5] == CityData.ARCH and Airport.PLACE.distance_to(Vector2(582.6, -677.7)) < 0.01, "a new bridge and a moved airport are saved with the map")
	var g := RoadGraph.new()
	g.build()
	ok(CityData.problems(g).is_empty(), "and fit: %s" % [CityData.problems(g)])
	var city := CityBuilder.new()
	add_child(city)
	city.build(g)
	var e: RoadGraph.Edge = g.spans.get(at)
	ok(e != null and e.bridge and e.style == CityData.ARCH and g.reachable_count() == g.nodes.size(), "the bridge stands and everything can be reached")
	var way := g.streets.filter(func(r): return r.name == "Cầu Thử")
	ok(way.size() >= 2, "%d stretches lead up to it" % way.size())
	for r in way:
		for lat: float in [-3.0, 0.0, 3.0]:
			ok(city.solid.ray(r.at(0.5, lat), r.at(r.length - 0.5, lat), 0.0) >= 1.0, "the way up to it is open at %s, %.0f m to the side" % [r.pa, lat])
	var x := g.explore({"edge": g.locate(Vector2(238, -90)).edge, "s": 1.0}, 600.0)
	var over := city.addresses.filter(func(a): return a.district == FarBank.DISTRICT and absf(a.stop.y + 100.0) < 60.0)
	ok(over.size() > 3 and over.all(func(a): return g.path_to(x, a).edges.has(e.id)), "it is the way to %d homes" % over.size())
	var climb := 0.0
	for i in int(e.length):
		climb = maxf(climb, absf(e.lift(i + 1.0) - e.lift(i)))
	ok(climb < 0.21, "it climbs gently: %.2f" % climb)
	var doors := city.addresses.filter(func(a): return a.label.contains("Sân bay Nội Bài"))
	ok(doors.size() >= 3 and doors.all(func(a): return a.stop.distance_to(Airport.PLACE) < 120.0), "%d doors at the airport's new place" % doors.size())
	for h in city._houses:
		ok(h[4] == 0.0 or not Airport.holds(h[0]), "a house on the runway at %s" % h[0])
	ok(not city.fields.any(func(r): return Array(r).any(func(p): return Airport.holds(p, -1.0))), "no rice on the runway")
	for r in g.streets:
		for i in 5:
			ok(not Airport.holds(r.at(r.length * i / 4.0)), "%s keeps off it" % r.name)
	ok(not city.exits.any(func(q): return Airport.holds(q.at, 5.0)), "nor a closed road")
	ok(city._houses.any(func(h): return h[0].distance_to(Vector2(-262, -1060)) < 70.0), "people live where it was")
	for w in [[["Cầu Dở", 238, 0, 400, 0, 0], "does not reach a road"], [["Cầu Dở", 238, 0, 238, 60, 0], "sharply"], [["Cầu Dở", 254, -230, 526.4, -230.5, 0], "railway"], [["Cầu Dở", 255.7, -310, 522.8, -270.2, 0], "runs into Cầu Chương Dương"], [["Cầu Dở", 261.3, -285, 521.5, -285, 0], "runs into Cầu Chương Dương"], [["Cầu Dở", 261.3, -285, 522.8, -270.2, 0], "runs into Cầu Chương Dương"]]:
		CityData.BRIDGES[at] = w[0]
		var g2 := RoadGraph.new()
		g2.build()
		var why := CityData.problems(g2).filter(func(t): return t[0] == "bridges" and t[1] == at)
		ok(why.size() == 1 and w[1] in why[0][2], "a bridge that cannot be is reported: %s" % [why])
	city.free()
	CityData.use_base()
	ok(CityData.airport_trouble().is_empty() and Airport.PLACE.distance_to(Vector2(-262, -1042.8)) < 0.01, "and back again")

## A new set of roadworks every day: never in front of somewhere you have to be, always with a way round.
func _sites(g: RoadGraph, city: CityBuilder) -> void:
	var big := city.sites.filter(func(q): return q.big)
	print("building sites: %d small, %d with a crane" % [city.sites.size() - big.size(), big.size()])
	ok(city.sites.size() - big.size() > 40 and big.size() > 9 and big.size() < 30, "houses going up all over town")
	for q in city.sites:
		var plot := Vector2(q.w * 0.5, q.depth * 0.5)
		ok(not city.addresses.any(func(a): return absf((a.door - q.c).dot(q.along)) < plot.x - 0.3 and absf((a.door - q.c).dot(q.out)) < plot.y + 0.9), "nobody lives in one yet")
		var near: Dictionary = g.locate(q.c + q.out * plot.y)
		ok(near.dist > g.edges[near.edge].half, "none stands in the road: %s, %.1f m from the middle of %s, half %.1f, deck %s, gone %s" % [q.c, near.dist, g.edges[near.edge].name, g.edges[near.edge].half, g.edges[near.edge].deck, not city.site_nodes.has(q.id)])
	ok(city.terraces.size() > 50, "terraces under tin: %d" % city.terraces.size())
	for i in city.terraces:
		var deep: float = city._houses[i][3] * 2.0
		var posts := CityBuilder.shed_posts(deep)
		ok(posts[0] < -0.3 and posts[-1] >= 0.3, "their tin stands on posts at both ends")
		for j in posts.size() - 1:
			ok((posts[j + 1] - posts[j]) * deep < 5.5, "and never spans too far: %.1f m" % ((posts[j + 1] - posts[j]) * deep))
	ok(not city.in_the_open(Vector2(48, -124)), "among houses")
	ok(city.fields.any(func(f): return city.in_the_open(f[0])), "and out in the fields")
	GS.condition = 1.0
	GS.scorch()
	ok(GS.condition < 0.75 and GS.condition > 0.5, "lightning costs a good part of the bike: %.2f left" % GS.condition)
	GS.condition = 1.0
	var said := []
	var hear := func(m, _k): said.append(m)
	GS.toast.connect(hear)
	GS.special_job("cake")
	GS.toast.disconnect(hear)
	ok(said.is_empty(), "special jobs come in quietly: %s" % [said])
	ok(Gear.ITEMS.keys().filter(func(i): return Gear.ITEMS[i].slot == "phone").all(func(i): return PixelUI.CASES.has(i)), "every phone has its own look")

func _works(g: RoadGraph, city: CityBuilder) -> void:
	var seen := {}
	var kinds := {}
	for d in range(1, 31):
		GS.reset()
		GS.day = d
		GS.start_day()
		GS.works = GS.works.filter(func(w): return w.get("fallen", "") != "rock") # those have a rule of their own
		var whole := GS.works.filter(func(w): return w.whole)
		ok(whole.size() >= 1 and GS.works.size() - whole.size() >= 2 and GS.works.size() <= 9, "day %d: %d closed, %d narrow" % [d, whole.size(), GS.works.size() - whole.size()])
		seen[str(GS.works.map(func(w): return w.street))] = true
		for w in GS.works:
			var e := g.edges[w.edge]
			ok(e.type > 0 and not e.closed and not e.deck and not e.rail, "%s is a road like any other" % e.name)
			ok(city.pois.all(func(p): return p.edge != e.id), "nothing to visit on it")
			ok(e.dug == (2 if w.whole else 1) and e.shut == w.whole, "it is marked")
			if w.whole:
				ok(Roadworks.way_round(g, e) < Roadworks.ROUND, "there is a way round %s" % e.name)
				var near := Array(g.node_edges[e.a]).map(func(i): return g.edges[i]).filter(func(o): return o != e and o.type > 0 and not o.shut)
				ok("tet" in GS.events or near.any(func(o): return o.detour > 0.3 and g.congestion(o, 720.0, false) > 0.5), "it is busy round %s on day %d" % [e.name, d])
			else:
				ok(e.pit.x > g.node_trim[e.a] + 20.0 and e.pit.y < e.length - g.node_trim[e.b] - 20.0, "room to move over in %s" % e.name)
				kinds[w.kind] = true
				if w.kind == Roadworks.MIDDLE:
					ok(e.core(e.pit.x + 2.0) > 1.0 and e.core(2.0) == 0.0 and e.half - Roadworks.MID[e.type] > 3.0, "room on both sides of it")
					continue
				ok(e.shared(e.pit.x) == (w.kind == Roadworks.HALF) and not e.shared(1.0), "only then is the other half for everyone")
				ok(e.room(e.pit.x + 2.0, e.pit_side) < e.half and e.room(e.pit.x + 2.0, -e.pit_side) == e.half and e.room(2.0, e.pit_side) == e.half, "one side is dug up")
		for w in GS.offers:
			for p in GS.offers[w]:
				ok(not g.edges[p.edge].barred(), "no parcel to roadworks")
		var x := g.explore(g.locate(GS.poi(GS.bed).stop), 600.0)
		ok(g.nodes.size() == Array(x.cost).filter(func(c): return is_finite(c)).size(), "everywhere can be reached")
		if not "tet" in GS.events:
			ok(GS.news.crowds().any(func(q): return "Roadworks: closed" in q[1]), "the paper says so")
	ok(seen.size() > 25, "other streets every day")
	ok(kinds.size() == 3, "a lane, a half or the middle: %s" % [kinds.keys()])
	GS.reset()
	g.set_events([])
	ok(g.edges.all(func(e): return e.dug == 0 and e.detour == 0.0), "and they are gone again")
	ok(PlayerBike.slick(1.0, 0.0) == 1.0 and PlayerBike.slick(1.0, 4.0) < 0.15 and PlayerBike.slick(0.0, 0.0) == 0.0, "wet roads are for good tyres")

## The street before the mausoleum has a barrier at both ends, and everything goes round it.
func _closed(g: RoadGraph, city: CityBuilder) -> void:
	var there := g.edges.filter(func(e): return e.closed)
	ok(there.size() == 1 and there[0].name == "Hùng Vương" and there[0].shut, "one closed stretch")
	var e: RoadGraph.Edge = there[0]
	for lat in range(-11, 12, 2): # kerb to kerb and over the pavements
		ok(city.solid.ray(e.at(4.0, lat), e.at(16.0, lat), 0.0) < 1.0 and city.solid.ray(e.at(e.length - 4.0, lat), e.at(e.length - 16.0, lat), 0.0) < 1.0, "no way in at %d" % lat)
	for n in [e.a, e.b]: # and the junctions stay open
		ok(city.solid.push_out(g.nodes[n], 2.0)[1] == Vector2.ZERO, "the junction is clear")
	ok(city.addresses.all(func(a): return a.edge != e.id), "nobody is called there")
	g.set_events([])
	ok(e.shut, "on any day")
	var x := g.explore({"edge": Array(g.node_edges[e.a]).filter(func(i): return i != e.id)[0], "s": 5.0}, 720.0)
	ok(is_finite(x.cost[e.b]) and not Array(x.via).has(e.id), "routes go round")

## Version 12: the northern bridges, the isle of the Tây Hồ temple, the old lanes and the names of alleys.
func _west_lake(g: RoadGraph, city: CityBuilder) -> void:
	var nhat_tan: RoadGraph.Edge = g.decks.filter(func(e): return e.name == "Cầu Tứ Liên")[0]
	var rail := (Train.LINE[-1] - Train.LINE[-2]).normalized()
	ok(absf(nhat_tan.dir.cross(rail)) < 0.002, "the two northern bridges are parallel")
	var lake: Array = CityData.LAKES.filter(func(l): return CityData.in_lake(l, Vector2(-478, -350)))[0]
	ok(Lands.sound(CityData.lake_shape(lake)), "West Lake's shore does not cross itself")
	ok(not CityData.in_lake(lake, Vector2(-478, -471)) and CityData.in_lake(lake, Vector2(-540, -471)) and CityData.in_lake(lake, Vector2(-416, -471)), "the temple stands on land with water either side")
	ok(CityData.problems(g).is_empty(), "and nothing is in anything's way: %s" % [CityData.problems(g)])
	for e in g.streets:
		if CityData.old_lane(e.name):
			for i in 5:
				ok(not CityData.in_lake(lake, e.at(e.length * i / 4.0), 4.0) , "%s stays dry" % e.name)
	ok(city.solid.ray(Vector2(-478, -494), Vector2(-478, -483), 0.0) >= 1.0, "nothing stands before the temple's gate")
	var from := g.explore({"edge": GS.poi("quangan").edge, "s": GS.poi("quangan").s}, 600.0)
	var homes := city.addresses.filter(func(a): return CityData.old_lane(g.edges[a.edge].name))
	ok(homes.size() > 20 and homes.all(func(a): return g.time_to(from, a) < 300.0), "%d homes in the old lanes, all within reach" % homes.size())
	ok(CityData.BUILDINGS.filter(func(b): return b.kind == "lake_hotel").size() == 3, "two hotels, and one by the airport")
	# ponds inside parks and temples lie where those are, and none in the middle of town
	ok(city.pools._v.size() > 0, "there are ponds")
	for i in range(0, city.pools._v.size(), 6):
		var p := Vector2(city.pools._v[i].x, city.pools._v[i].z)
		ok(g.streets.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > e.half), "no pond lies on a street: %s" % p)
	# names
	var roads := [["Phố A", 1, [0, 0, 100, 0]], ["Ngõ Mới 1", 0, [40, 0, 40, 30]], ["Ngõ Mới 2", 0, [40, 30, 80, 30]], ["Ngõ Mới 3", 0, [40, 0, 40, -30]], ["Ngõ Mới 4", 0, [500, 500, 520, 500]], ["Ngõ Mới Lạ", 0, [80, 0, 80, 20]], ["Phố Mới 1", 1, [0, 0, 0, 50]]]
	CityData.name_alleys(roads)
	var names := roads.map(func(r): return r[0])
	for i in [1, 2, 3]:
		ok(names[i].begins_with("Ngõ ") and names[i].ends_with(" Phố A") and names.count(names[i]) == 1, names[i])
	ok(names[4] == "Ngõ Mới 4" and names[5] == "Ngõ Mới Lạ" and names[6] == "Phố Mới 1", "one that leads nowhere, and names people gave, stay")
	var mine := CityData.built_in() # a lake somebody reshaped is left alone, and gets no road into the water
	mine.lakes = CityData.BASE_LAKES.duplicate(true)
	mine.roads = mine.roads.filter(func(r): return not CityData.old_lane(r[0]))
	for l in mine.lakes:
		if CityData._same(l.slice(0, 4), CityData.WEST_LAKE):
			CityData.reshape_lake(l, CityData.lake_corners(l))
	var was := str(mine.lakes)
	CityData._lakeside(mine)
	ok(str(mine.lakes) == was and not mine.roads.any(func(r): return "Đặng Thai Mai" in r[0]) and mine.roads.any(func(r): return r[0] == "Xuân Diệu"), "a lake reshaped by hand stays as it is")

## Everything beyond the river can be reached, over either bridge.
func _far_bank(g: RoadGraph, city: CityBuilder) -> void:
	var homes := city.addresses.filter(func(a): return a.district == FarBank.DISTRICT)
	ok(homes.size() > 90, "%d homes across the river" % homes.size())
	var depot: Dictionary = GS.poi("battrang")
	ok(not depot.is_empty() and CityData.across(depot.stop), "a depot over there")
	var x := g.explore({"edge": GS.poi("longbien").edge, "s": GS.poi("longbien").s}, 600.0)
	var used := {}
	for a in homes:
		var path := g.path_to(x, a)
		for ei in path.edges:
			if g.edges[ei].bridge:
				used[ei] = true
		ok(g.time_to(x, a) < 400.0 and FarBank.dry(a.stop, 3.0), "%s can be reached" % a.label)
	ok(used.size() >= 1, "over a bridge")
	var south := homes.filter(func(a): return a.stop.y > 340.0)
	ok(south.size() > 60, "%d homes in the southern villages" % south.size())
	var market := g.explore({"edge": GS.poi("bachmai").edge, "s": GS.poi("bachmai").s}, 600.0)
	var via := south.filter(func(a): return g.path_to(market, a).edges.any(func(ei): return g.edges[ei].name == "Cầu Vĩnh Tuy"))
	ok(via.size() > south.size() / 2, "%d of them over the new bridge" % via.size())
	ok(city.fields.any(func(f): return f[0].y > 460.0), "rice in the south")
	ok(FarBank.GROWN.size() == FarBank.RICE.size() and range(1, 6).all(func(i): return FarBank.GROWN[i] > FarBank.GROWN[i - 1]) and FarBank.SEEDLINGS < FarBank.GROWN[0], "the riper the rice, the taller")
	var out := city.field_spots()
	ok(out.size() > 40 and out.all(func(a): return city.rice_at(a.stop) == Vector2.ZERO and a.off < 90.0), "%d places to deliver to on the banks" % out.size())
	ok(CityBuilder.mire(0.3) == 0.0 and CityBuilder.mire(5.0) > 0.4, "fields are dry at the edge and deep in the middle")
	for e in g.decks:
		if e.bridge:
			ok(absf(e.lift(0.0) - Terrain.h(e.pa)) < 0.06 and absf(e.lift(e.length) - Terrain.h(e.pb)) < 0.06, "%s meets the road at both ends" % e.name)
			for ei in g.node_edges[e.a]:
				if ei != e.id:
					var by := g.edges[ei]
					ok(city.solid.ray(by.at(0.5), by.at(by.length - 0.5), 0.0) >= 1.0, "the way onto %s is open" % e.name)
	var gas := city.stall_spots.filter(func(s): return s[2] == "xang_le")
	ok(gas.size() > 15, "%d petrol sellers" % gas.size())
	print("across the river: %d homes; petrol sellers: %d" % [homes.size(), gas.size()])

## The lanes on the river bank run under all three bridges, and people live there.
func _under_bridges(g: RoadGraph, city: CityBuilder) -> void:
	for z in [-290.0, Riverside.LONG_BIEN, 322.0]:
		var lanes := g.streets.filter(func(e): return Riverside.here(e) and minf(e.pa.y, e.pb.y) < z - 3.0 and maxf(e.pa.y, e.pb.y) > z + 3.0 or Riverside.here(e) and (absf(e.pa.y - z) < 1.0 or absf(e.pb.y - z) < 1.0))
		ok(lanes.size() >= 2, "%d stretches of lane under the bridge at %d" % [lanes.size(), z])
		for e in lanes:
			var p: Vector2 = e.at(clampf((z - e.pa.y) / e.dir.y, 1.0, e.length - 1.0))
			ok(Riverside.room(city, p, 2.0) > 2.8 and not city.solid.overlaps(p, e.dir, Vector2(1.0, 1.0)), "%s passes under at %s, %.1f m" % [e.name, p.round(), Riverside.room(city, p, 2.0)])
	var north := city.addresses.filter(func(a): return a.district == Riverside.DISTRICT and a.stop.y < -216.0).size()
	var south := city.addresses.filter(func(a): return a.district == Riverside.DISTRICT and a.stop.y > 304.0).size()
	ok(north > 30 and south > 60, "homes past the old ends: %d north, %d south" % [north, south])
	print("riverside homes: %d north of the old quarter, %d south" % [north, south])

## Dead ends stay dead, can be turned round in, and people live there.
func _dead_ends(g: RoadGraph, city: CityBuilder) -> void:
	var tips := range(g.nodes.size()).filter(func(n): return g.blind(n) and not Riverside.here(g.edges[g.node_edges[n][0]]) and not FarBank.here(g.edges[g.node_edges[n][0]]))
	ok(tips.size() == 50, "%d dead ends" % tips.size())
	var there := {}
	for n in tips:
		var e := g.edges[g.node_edges[n][0]]
		there[e.name] = true
		var on := e.dir if e.b == n else -e.dir
		ok(city.solid.ray(g.nodes[n] - on, g.nodes[n] + on * 2.0, 0.0) < 1.0, "%s is closed at the end" % e.name)
		ok(city.solid.push_out(g.nodes[n] - on * 2.2, 1.35)[1] == Vector2.ZERO, "room to turn round in %s" % e.name)
	var homes := city.addresses.filter(func(a): return there.has(g.edges[a.edge].name))
	ok(homes.size() >= 115, "%d homes up dead ends" % homes.size())
	var tight := 0
	for e in g.streets:
		if e.narrow():
			for i in int(e.length): # the widest load must get through
				tight += int(city.solid.push_out(e.at(i + 0.5), 1.0)[1] != Vector2.ZERO)
	ok(tight == 0, "narrow lanes are clear: %d" % tight)
	print("dead ends: %d, homes there: %d" % [tips.size(), homes.size()])

## Petrol by the bottle, and a gale.
func _bottles_and_wind() -> void:
	var was := [GS.money, GS.fuel, GS.bike]
	GS.money = 200
	GS.fuel = 0.0
	ok(GS.no_sale("xang_le") == "", "a dry tank can be topped up at the kerb")
	var price := GS.price_of("xang_le")
	ok(price > ceili(GS.stat("fill") * GS.BOTTLE), "dearer than at the pump: %d" % price)
	GS.pay_meal("xang_le")
	GS.finish_meal("xang_le")
	ok(is_equal_approx(GS.fuel, GS.BOTTLE) and GS.money == 200 - price, "some petrol for some money")
	GS.fuel = 0.95
	ok(GS.no_sale("xang_le") != "", "no room in a full tank")
	GS.money = was[0]
	GS.fuel = was[1]
	var w := Weather.new()
	w.force("typhoon")
	var most := 0.0
	for i in 200:
		most = maxf(most, w.gust(720.0, i * 0.3).length())
	w.force("sunny")
	ok(most > 0.8 and w.gust(720.0, 3.0).length() < 0.1, "a typhoon blows, a sunny day does not: %.2f" % most)

## A map survives being written and read, and one bad edit does not spoil the rest.
func _editing() -> void:
	var path := (own + "logic_test_map.json")
	ok(CityData.write(CityData.current(), path), "the map can be written")
	var m := CityData.read(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	ok(JSON.stringify(JSON.parse_string(JSON.stringify(m))) == JSON.stringify(JSON.parse_string(JSON.stringify(CityData.current()))), "and read back unchanged")
	CityData.apply(m)
	var g := RoadGraph.new()
	g.build()
	ok(CityData.problems(g).is_empty(), "the map from disk has no problems")
	CityData.ROADS.append(["Phố Lạc", 1, [-500, -390, -460, -390]])
	CityData.BUILDINGS.append({"kind": "cathedral", "at": [-365, -150], "turn": 30.0, "scale": 1.0})
	CityData.BUILDINGS.append({"kind": "nonsense", "at": [0, 0]})
	CityData.LAKES.append([-535, -100, 12.0, 12.0, false])
	g = RoadGraph.new()
	g.build()
	var told := CityData.problems(g).map(func(p): return p[0])
	told.sort()
	ok(told == ["buildings", "buildings", "lakes", "roads"], "misfits are found: %s" % [told])
	ok(not g.edges.any(func(e): return e.name == "Phố Lạc"), "a road that joins nothing is left out")
	CityData.use_base()

## The state quarter is laid out as it is in life, and none of it overlaps.
func _ba_dinh(g: RoadGraph, city: CityBuilder) -> void:
	var at := {}
	var plots := CollisionGrid.new()
	for b in CityData.BUILDINGS:
		at[b.kind] = Vector2(b.at[0], b.at[1])
		if not Landmarks.KINDS[b.kind].get("water", false):
			var q := Landmarks.plot(b, true)
			var hit := plots.first_hit(q[0], q[1], q[2])
			ok(hit < 0, "%s overlaps another building" % b.kind)
			plots.add(q[0], q[1], q[2])
	ok(at.mausoleum.x < at.ba_dinh_square.x and absf(at.mausoleum.y - at.ba_dinh_square.y) < 3.0, "the mausoleum faces the square")
	ok(at.national_assembly.x > at.ba_dinh_square.x, "the assembly stands across the square")
	var houses := 0
	for h in city._houses:
		if Rect2(-523, -232, 298, 120).has_point(h[0]):
			houses += 1
			if OS.has_environment("HR_LIST"):
				print(h[0])
	ok(houses < 45, "%d ordinary houses in the state quarter" % houses)

func _lakes(g: RoadGraph, city: CityBuilder) -> void:
	var kinds := {}
	var bad := 0
	for a in city.activities:
		kinds[a[0]] = kinds.get(a[0], 0) + 1
		if not city._off_road(a[1], 0.5) and a[0] != "photos": # they may be on the closed street
			bad += 1
	print("lakeside: ", kinds, ", %d sellers, %d trees, %d joggers" % [city.park_stalls.size(), city.lake_trees, city.loops.reduce(func(n, l): return n + l[2], 0)])
	ok(bad == 0, "%d activities are in a road" % bad)
	for k in {"tennis": 6, "pickleball": 7, "pavement_badminton": 12}:
		ok(kinds.get(k, 0) >= {"tennis": 5, "pickleball": 7, "pavement_badminton": 12}[k], "enough %s: %d" % [k, kinds.get(k, 0)])
	var tight := 0
	for e in g.streets: # room for the widest load along every lane
		if e.closed:
			continue
		var lat := e.inner + 1.5 if e.inner > 0.0 else 0.0
		for i in int(e.length) - 6:
			if g.rings.has(e.a) and i + 3.0 < RoadGraph.RING or g.rings.has(e.b) and i + 3.0 > e.length - RoadGraph.RING:
				continue
			if city.solid.overlaps(e.at(i + 3.0, lat), e.dir, Vector2(0.4, 0.92)):
				tight += 1
	ok(tight == 0, "%d metres of road too tight for a wide load" % tight)
	for k in ["aerobics", "badminton", "da_cau", "tai_chi", "chess", "gym"]:
		ok(kinds.get(k, 0) >= 4, "plenty of %s: %d" % [k, kinds.get(k, 0)])
	ok(city.lake_trees > 400, "leafy shores: %d trees" % city.lake_trees)
	for l in CityData.LAKES: # each lake has its own life
		var c := Vector2(l[0], l[1])
		var by := func(p: Vector2) -> bool: return CityData.in_lake(l, p, 24.0)
		var n := city.activities.filter(func(a): return by.call(a[1])).size()
		var s := city.stall_spots.filter(func(a): return by.call(a[0])).size()
		ok(n >= 2 and s >= 4, "lake at %s: %d activities, %d sellers" % [c, n, s])
	# a lake pulled into another shape
	var lake: Array = [10.0, 20.0, 30.0, 20.0, false]
	var ring := CityData.lake_corners(lake)
	ring[0] = Vector2(80, 20)
	CityData.reshape_lake(lake, ring)
	ok(CityData.lake_corners(lake)[0].distance_to(Vector2(80, 20)) < 0.05 and CityData.lake_corners(lake)[4].distance_to(Vector2(-20, 20)) < 0.05, "a pulled corner stays where it was let go, and so do the others")
	ok(CityData.in_lake(lake, Vector2(70, 20)) and not CityData.in_lake(lake, Vector2(70, 32)) and CityData.in_lake(lake, Vector2(70, 32), 20.0), "the water follows it")
	var way := CityData.shore_of(lake)
	ok(range(60).all(func(i): return not CityData.in_lake(lake, way.at(TAU * i / 60.0)[0] + way.at(TAU * i / 60.0)[1] * 0.5) and CityData.in_lake(lake, way.at(TAU * i / 60.0)[0] - way.at(TAU * i / 60.0)[1] * 0.5)), "the path runs outside its shore")
	for l in CityData.LAKES: # the dyke's slope stops short of the water, its edge and the path
		var high := 0.0
		for out: float in [-8.0, 0.0, 1.0, 3.1, 4.5]:
			for q in CityData.shore_of(l).rim(out):
				high = maxf(high, Terrain.h(q))
		ok(high < 0.01, "level all round the lake at %s (%.2f)" % [Vector2(l[0], l[1]), high])
	ok(Terrain.h(Vector2(-340, -545)) > 2.9, "while the dyke road stays up")
	var shape := CityData.shore_of(lake)
	var walk := shape.rim(2.0)
	ok(walk.size() == shape.pts.size() and range(walk.size()).all(func(i): return walk[i].distance_to(shape.pts[i]) < 3.4 and not Geometry2D.is_point_in_polygon(walk[i], shape.pts)), "the path has a bend wherever the shore has one")
	var shut := 0
	for s in city.park_stalls:
		if city.stall_near(s[0] + s[1].orthogonal() * 1.8, -1).is_empty():
			shut += 1
	ok(shut == 0, "%d lakeside sellers cannot be reached" % shut)

## Events, the late shift, special jobs, passengers and the night.
func _paper() -> void:
	var g := GS.graph
	var kinds := {}
	var gathered := 0
	GS.reset()
	for d in range(1, 31):
		GS.day = d
		GS.start_day()
		var n := GS.news
		var first := str(n.offers) + str(n.gather)
		n.roll(d, GS.events)
		ok(first == str(n.offers) + str(n.gather), "day %d always has the same paper" % d)
		ok(n.offers.size() in [2, 3] and Glyphs.ART.has(n.lead()[2]) and n.lead()[1] != "", "day %d: %s, %d offers" % [d, n.lead()[0], n.offers.size()])
		for o in n.offers:
			kinds[o.what] = true
			ok(Glyphs.ART.has(o.icon) and (GS.city.stall_spots.any(func(s): return s[0] == o.at) if o.what == "food" else not GS.poi(o.id).is_empty()), "%s at %s is a real place" % [o.title, o.where])
		if not n.gather.is_empty():
			gathered += 1
			var e := g.edges[g.locate(n.gather.at).edge]
			ok(e.name == n.gather.street and g.congestion(e, n.gather.from + 5.0) > minf(0.94, g.congestion(e, n.gather.from - 5.0) + 0.1), "%s fills %s (%s, %.2f, %.2f)" % [n.gather.title, e.name, n.gather.street, g.congestion(e, n.gather.from - 5.0), g.congestion(e, n.gather.from + 5.0)])
	ok(kinds.size() == 5 and gathered > 3, "every kind of offer comes round %s, %d gatherings" % [kinds.keys(), gathered])
	GS.reset()
	GS.news.offers = [{"what": "repair", "id": "x1", "at": Vector2.ZERO, "cut": 1.0}, {"what": "gear", "id": "x2", "at": Vector2.ZERO, "cut": 0.3}, {"what": "food", "at": Vector2(5, 5), "cut": 0.5}, {"what": "gym", "id": "x3", "at": Vector2.ZERO, "cut": 0.25}]
	GS.condition = 0.5
	GS.money = 0
	GS.here = "x2"
	ok(GS.repair_price() == 55 and not GS.repair(), "no free repair at any other place")
	GS.here = "x1"
	ok(GS.repair_price() == 0 and GS.repair() and GS.condition == 1.0 and GS.money == 0 and not GS.repair(), "a free repair, once")
	GS.money = 1000
	var full: int = Gear.ITEMS.helmet.price
	ok(GS.gear_price("helmet") == full, "full price elsewhere")
	GS.here = "x2"
	ok(GS.gear_price("helmet") < full and GS.buy_gear("helmet") and GS.money == 1000 - ceili(full * 0.7 - 0.001), "30% off is what you pay")
	var lesson := GS.lesson("stamina")
	GS.here = "x3"
	ok(GS.lesson("stamina") == ceili(lesson * 0.75), "cheaper training")
	ok(GS.price_of("pho") == 30 and GS.price_of("pho", Vector2(5, 5)) == 15 and GS.price_of("pho", Vector2(9, 9)) == 30, "half price at that one stall")
	GS.here = ""

## The gyms: each level is paid for once, with money alone, and you keep it.
func _gym() -> void:
	var was := [GS.money, GS.energy, GS.minute, GS.day_log.duplicate()]
	GS.here = ""
	GS.money = 99
	ok(not GS.train("stamina") and GS.up.stamina == 0 and GS.money == 99, "a level costs money, never more than you have")
	GS.money = 1000
	GS.energy = 0.01
	ok(GS.train("stamina") and GS.up.stamina == 1 and GS.money == 900 and GS.day_log.gym == was[3].gym + 100 and GS.energy == 0.01 and GS.minute == was[2], "and nothing else, however tired you are")
	ok(not GS.can_train("hands") and not GS.can_train("strength"), "the paths are shut at first")
	ok(GS.train("stamina") and GS.train("stamina") and GS.money == 900 - 150 - 200 and GS.can_train("strength") and not GS.can_train("hands"), "three levels open all four")
	GS.money = 20000
	for id in GymTree.NODES:
		while GS.lesson(id) > 0:
			ok(GS.train(id), "%s can be trained to the top" % id)
	ok(GymTree.levels(GS.up) == GymTree.most() and GymTree.most() == 109 and not GS.can_train("iron"), "the whole tree, and no more")
	GS.money = was[0]
	GS.energy = was[1]
	GS.day_log = was[3]
	for id in GS.up:
		GS.up[id] = 0

## The gyms' skill tree: every part can be reached, does something, and has room on the screen.
func _tree() -> void:
	for id in GymTree.NODES:
		var n: Dictionary = GymTree.NODES[id]
		ok(n.from.all(func(k): return GymTree.NODES.has(k)) and (n.from.is_empty() == (id == "stamina")) and GymTree.PATHS.has(n.path) and GS.up.has(id), id + " hangs on the tree")
		ok(_dearer(n.cost) and not n.gives.is_empty() and not "%" in GymTree.says(id, 3).replace("3%", "").replace("6%", "").replace("15%", "").replace("12%", "").replace("9%", "").replace("30%", "").replace("20%", ""), "%s: %s" % [id, GymTree.says(id, 3)])
	for r in [Rect2(6, 77, 628, 200), Rect2(6, 120, 348, 400)]:
		var at := GymTree.spots(r)
		for a in at:
			ok(r.grow(-13.0).has_point(at[a]), "%s is on the page" % a)
			for b in at:
				ok(a >= b or maxf(absf(at[a].x - at[b].x), absf(at[a].y - at[b].y)) >= 28.0, "%s and %s keep apart in %s" % [a, b, r.size])
	for what in [["capacity", "mule", 2.0], ["balance", "reflex", 1.45]]:
		var before := float(GS.call(what[0]))
		GS.up[what[1]] = GymTree.peak(what[1])
		ok(is_equal_approx(float(GS.call(what[0])) - before, what[2]), "%s tells" % what[1])
		GS.up[what[1]] = 0
	ok(not GymTree.is_open("calm", {"stamina": 2}) and GymTree.is_open("calm", {"stamina": 3}) and GymTree.is_open("iron", {"wet": 3}) and GymTree.is_open("stamina_t", {"tuck": 3}), "three levels open the next")

func _dearer(a: Array) -> bool:
	for i in range(1, a.size()):
		if a[i] <= a[i - 1]:
			return false
	return a[0] > 0

func _calendar() -> void:
	var g := GS.graph
	for e in Calendar.EVENTS:
		ok(Glyphs.ART.has(Calendar.EVENTS[e].icon), "an icon for " + e)
	var seen := {}
	for d in range(1, 31):
		for e in Calendar.on(d):
			seen[e] = true
		ok(not Calendar.next(d).is_empty(), "something to look forward to on day %d" % d)
	ok(seen.size() == Calendar.EVENTS.size(), "every event happens")
	ok(Calendar.on(1).is_empty() and Calendar.on(36) == Calendar.on(6), "a quiet first day, and the months repeat")
	GS.reset()
	GS.start_day()
	var plain: float = g.congestion(g.edges[g.locate(Vector2(-225, 320)).edge], 720.0, false)
	GS.day = 6 # walking streets
	GS.start_day()
	var closed := g.edges.filter(func(e): return e.shut)
	ok(closed.size() >= 2, "%d stretches closed to traffic" % closed.size())
	for w in GS.offers:
		for p in GS.offers[w]:
			ok(not g.edges[p.edge].shut, "no parcel to a closed street")
	var cut := 0
	for w in CityData.WAREHOUSES: # everywhere can still be reached, round the closed roads
		var reach := g.explore(g.locate(GS.poi(w.id).stop), 600.0, 0.95, false)
		for a in GS.city.addresses.filter(func(q): return not g.edges[q.edge].shut and q.no % 17 == 0):
			if not is_finite(g.path_to(reach, a).time):
				cut += 1
	ok(cut == 0, "%d addresses cut off by the walking streets" % cut)
	var fees := []
	for d in [1, 25]:
		GS.day = d
		GS.start_day()
		fees.append(GS.fee_factor())
		if d == 25:
			ok(GS.offers.values()[0].size() == 6 + GS.level() + 3, "more to deliver before Tết")
			ok(g.congestion(g.edges[g.locate(Vector2(-225, 320)).edge], 720.0, false) > plain, "and more traffic")
			ok(GS.special_job().kind == "peach", "peach trees above all")
	GS.day = 4
	GS.start_day()
	var road: RoadGraph.Edge = g.edges.filter(func(e): return e.party and e.type == CityData.AVENUE)[0]
	ok(g.congestion(road, 1040.0, false) < g.congestion(road, 1140.0, false) - 0.3, "empty during the match, packed after it")
	# special jobs and a passenger
	for k in GS.JOBS:
		var p := GS.special_job(k)
		ok(p.kind == k and p.fee > 80 and p.due > GS.minute + p.direct and GS.has_job(p.from), "a %s to move for %d" % [k, p.fee])
	# one fall is the end of anything fragile, and only of that
	for k in ["vase", "fish", "ceramic", "cake"]:
		GS.reset()
		GS.start_day()
		var odd := GS.make_parcel(k, CityData.WAREHOUSES[0])
		var plain_one := GS.make_parcel("document", CityData.WAREHOUSES[0])
		GS.cargo = [odd, plain_one]
		GS.route = [{"pkg": odd.id}, {"pkg": plain_one.id}]
		GS.streak = 3
		var heard := []
		var hear := func(what, _why): heard.append(what)
		GS.broke.connect(hear)
		var purse := GS.money
		GS.hurt(4.0)
		ok(GS.cargo.size() == 2, "a knock alone does not break the %s" % odd.name)
		GS.fall(3.0)
		GS.broke.disconnect(hear)
		var gone: bool = k in ["vase", "fish"]
		ok(GS.breaks(odd) == gone and GS.cargo.has(odd) != gone and GS.cargo.has(plain_one), "a fall with the %s" % odd.name)
		ok(GS.route.size() == (1 if gone else 2) and GS.day_log.failed == int(gone) and heard.size() == int(gone) and (GS.streak == 0) == gone and GS.money == purse, "and what comes of it: %s" % [heard])
	GS.reset()
	GS.start_day()
	var a: Dictionary = GS.city.addresses[40]
	GS.take_passenger("Lan", "careful", 0, a, 30, 5.0, 1.9)
	var fare: Dictionary = GS.passenger()
	ok(GS.used() == 0 and GS.route.size() == 1 and not GS.can_load(fare), "a passenger takes the seat, not the box")
	ok(GS.has_rider() and GS.offers.values().all(func(l): return l.all(func(p): return not GS.can_load(p))), "no parcels with a passenger")
	ok(is_equal_approx(GS.drain(0.5, 0.2), 0.3) and is_equal_approx(GS.drain(0.1, 0.1), 0.04) and is_equal_approx(GS.drain(0.2, 0.2), 0.04) and is_equal_approx(GS.drain(0.1, 0.1, 0.3), 0.07) and GS.drain(1.0, 3.0) == 0.0, "the last bar lasts longer")
	fare.fun = 1.0
	var money := GS.money
	GS.deliver(fare)
	var good := GS.money - money
	GS.take_passenger("Lan", "careful", 0, a, 30, 5.0, 1.9)
	GS.passenger().cond = 0.3
	money = GS.money
	GS.deliver(GS.passenger())
	ok(good > 40 and GS.money - money < good, "a happy passenger tips (%d, shaken %d)" % [good, GS.money - money])
	# no closing time: the day lasts as long as your stamina
	var ended := [0]
	var bell := func(): ended[0] += 1
	GS.shift_over.connect(bell)
	GS.reset()
	GS.start_day()
	GS.advance(900.0) # 22:00
	ok(ended[0] == 0 and GS.night and GS.fee_factor() >= GS.NIGHT_PAY, "still open at 22:00, and better paid")
	var open_at := func(m: float) -> int: return CityData.WAREHOUSES.filter(func(w): return GS.depot_open(w.id, m)).size()
	ok(open_at.call(1259.0) == 11 and open_at.call(1261.0) == 3 and open_at.call(1439.0) == 3 and open_at.call(1441.0) == 0 and open_at.call(1799.0) == 0 and open_at.call(360.0) == 11, "three warehouses open after 21:00, none after midnight")
	for i in 20:
		var odd := GS.special_job("cake")
		ok(not odd.is_empty() and GS.depot_open(odd.from), "special jobs wait where it is open")
		GS.offers[odd.from].erase(odd)
	var late := GS.minute
	GS.minute = 1500.0
	ok(GS.special_job("cake").is_empty(), "and none come in after midnight")
	GS.minute = late
	for w in GS.offers:
		ok(GS.offers[w].size() > 0, "%s has stock at night" % w)
		for p in GS.offers[w]:
			ok(p.due > GS.minute + p.direct, "feasible at night: %s" % p.name)
	var hold := GS.make_parcel("parcel", CityData.WAREHOUSES[0])
	hold.due = GS.minute + 600.0
	GS.cargo = [hold]
	var left: float = hold.due - GS.minute
	money = GS.money
	GS.advance(500.0) # 06:20
	ok(ended[0] == 0 and GS.day == 2 and GS.minute < 420.0 and not GS.night, "the date changes under way (day %d, %s)" % [GS.day, GS.clock_text(GS.minute)])
	ok(absf(hold.due - GS.minute - left + 500.0) < 0.01, "deadlines carry over midnight")
	ok(GS.money == money and GS.day_log.rent == 0, "a night without a bed costs no rent")
	GS.tire(GS.STAMINA_RANGE * 0.5)
	var half := GS.energy
	ok(half < 0.5 and half > 0.4 and GS.tired() == 0.0, "riding tires you (%.2f)" % half)
	for kind in GS.MENU:
		GS.finish_meal(kind)
	ok(GS.energy == half, "food and drink leave your stamina alone")
	GS.energy = 0.05
	GS.perks.awake = 0.0
	var weary := GS.tired()
	GS.perks.awake = GS.minute + 60.0
	ok(weary > 0.5 and GS.tired() < weary * 0.51, "coffee keeps you steady (%.2f, %.2f)" % [weary, GS.tired()])
	GS.cargo.clear()
	GS.end_day()
	ok(ended[0] == 1 and not GS.groggy, "in bed, the day is over")
	GS.close_day()
	ok(GS.day == 2 and absf(GS.minute + GS.SLEEP - GS.wake) < 3.0 and GS.energy == 1.0, "home in the morning: up again the same day, rested")
	_homes()
	_company()
	GS.reset()
	GS.day = 2
	GS.bed = "lang"
	GS.wake = 900.0
	GS.save_game()
	GS.reset()
	ok(GS.load_game() and GS.wake > 800.0 and GS.bed == "lang", "where you slept and the short night are saved")
	GS.start_day()
	ok(GS.minute > 800.0, "and the day starts late")
	GS.minute = 1100.0
	GS.close_day()
	GS.start_day(true)
	ok(GS.day == 3 and GS.minute == 720.0, "or sleep in and start at noon")
	GS.up.stamina = 5
	GS.up.stamina2 = 5
	ok(GS.effort(1000.0) < 1000.0 / GS.STAMINA_RANGE * 0.92, "the stamina upgrade makes a difference")
	GS.shift_over.disconnect(bell)
	GS.reset()
	GS.start_day()

func _railway(g: RoadGraph, city: CityBuilder) -> void:
	var rail := Train.new()
	add_child(rail)
	rail.setup(g)
	ok(rail.crossings.size() >= 14, "%d level crossings" % rail.crossings.size())
	for c in rail.crossings:
		for a in c.arms:
			for i in 9:
				ok(Train.near_track(a[1].lerp(a[2], i / 8.0)) > 2.0, "barrier at node %d clears the train" % c.node)
	for k in rail.gate_dist:
		var e := g.edges[k.y]
		ok(rail.gate_dist[k] < e.length - g.node_trim[e.other(k.x)], "room for the barrier on %s" % e.name)
	# nothing solid stands in the way of a train
	var d := 8.0
	while d < Train.length():
		if Train.at(d).y < Train.LINE[-2].y and Train.at(d).y > Train.DOWN: # the bridge and the bank behind it
			d += 2.0
			continue
		ok(city.solid.push_out(Train.at(d), 1.3)[1] == Vector2.ZERO, "track is clear at %s" % Train.at(d).round())
		d += 2.0
	# over the dyke road and out on the bridge: level, through the wall, and shut to riders
	var out := Train.river_gate(g)
	ok(absf(Train.height(out) - 3.0) < 0.05 and is_equal_approx(Train.height(out - Vector2(0, 100)), Train.height(out)), "the bridge is level with the dyke (%.2f)" % Train.height(out))
	var joined := city.track_gaps().any(func(e): return e.pa.distance_to(Train.LINE[-2]) < 1.0 and e.pb.distance_to(out) < 0.1)
	ok(joined, "the track crosses the dyke road to the bridge")
	ok(city.solid.push_out(out + Vector2(0, 1.2), 0.6)[1] == Vector2.ZERO and city.solid.push_out(out, 0.6)[1] != Vector2.ZERO, "a gate keeps riders off the bridge")
	var jolt := 0.0
	var q := 5.0
	while q < Train.length() - 5.0:
		jolt = maxf(jolt, absf(Train.height(Train.at(q)) - Train.height(Train.at(q + 1.0))))
		q += 1.0
	ok(jolt < 0.25, "the rails have no steps in them (%.2f)" % jolt)
	for side: float in [-3.0, 0.0, 3.0]:
		ok(city.solid.push_out(out + Vector2(side, -6), 1.0)[1] == Vector2.ZERO, "nothing is built in the mouth of the bridge")
	# a whole day of trains: they never meet, and crossings are shut in time
	var clash := 0
	var open := 0
	var m := 420.0
	while m < 1720.0:
		rail.step(0.25, m, Vector2(900, 900))
		var spans := []
		for r in rail.runs:
			var tail := r.head - r.span - 7.0
			var s := Vector2(tail, r.head + 7.0) if r.row[1] else Vector2(Train.length(r.row[4]) - r.head - 7.0, Train.length(r.row[4]) - tail)
			for o in spans: # past the fork they are on lines of their own
				if s.x < o[0].y + 20.0 and o[0].x < s.y + 20.0 and (o[1] == r.row[4] or (s.x < Train.fork() + 5.0 and o[0].x < Train.fork() + 5.0)):
					clash += 1
			spans.append([s, r.row[4]])
		for c in rail.crossings:
			if c.drop < 0.99 and rail.touches(c.at, 4.0):
				open += 1
		m += 0.25
	# the branch: on from the city's line, up without a step, and over Long Biên to the east
	var jump := 0.0
	var steep := 0.0
	var along := Train.fork() - 10.0
	while along < Train.length(1) - 1.0:
		jump = maxf(jump, Train.at(along, 1).distance_to(Train.at(along + 0.5, 1)))
		steep = maxf(steep, absf(Train.level(along + 0.5, 1) - Train.level(along, 1)) / 0.5)
		along += 0.5
	ok(jump < 0.51 and steep < 0.1, "the branch has no gap or step (%.2f m, %.2f)" % [jump, steep])
	ok(Train.locate(Train.EAST[0])[1] < 0.1 and Train.at(9999.0, 1).x > 1000.0, "it leaves the city's line and goes on out east")
	var low := 0
	for e in g.streets:
		for i in Train.EAST.size() - 1:
			var hit = Geometry2D.segment_intersects_segment(Train.EAST[i], Train.EAST[i + 1], e.pa, e.pb)
			if hit != null and not Train.far_side(hit) and Train.level(Train.locate(hit, 1)[0], 1) - Rails.THICK - Terrain.h(hit) < (3.6 if e.type > 0 else 2.8):
				low += 1
				print("low over ", e.name, " ", hit)
	# down on the ground across the river, with a barrier on every road there
	var east := rail.crossings.filter(func(c): return c.way == 1)
	ok(east.size() >= 3 and east.all(func(c): return Train.level(c.d, 1) == 0.0 and c.arms.size() == 2), "%d level crossings on the east bank" % east.size())
	var bare := 0
	for e in g.streets:
		var hit = Geometry2D.segment_intersects_segment(Vector2(Train.LAND, Train.EAST[-1].y), Train.EAST[-1], e.pa, e.pb)
		if hit != null and not east.any(func(c): return c.at.distance_to(hit) < 1.0):
			bare += 1
	ok(bare == 0, "no road there crosses without one (%d)" % bare)
	for x in range(502, 1070, 4):
		ok(city.solid.push_out(Vector2(x, Train.EAST[-1].y), 1.3)[1] == Vector2.ZERO, "the east track is clear at %d" % x)
	ok(city.solid.ray(Vector2(506, Train.EAST[-1].y), Vector2(490, Train.EAST[-1].y), 0.0) < 1.0, "nobody rides onto the bridge from the east")
	ok(low == 0, "a truck passes under it everywhere (%d)" % low)
	ok(Train.LINE[4].x < -160.0 and Train.near_track(Vector2(-168, 271)) < 2.0, "the line passes behind the station")
	ok(clash == 0, "trains never meet on the single track (%d)" % clash)
	ok(open == 0, "barriers are down whenever a train passes (%d)" % open)
	# traffic at Đại Cồ Việt over several trains: nobody is driven through
	var tr := Traffic.new()
	add_child(tr)
	tr.setup(g)
	tr.rng.seed = 9
	tr.train = rail
	rail.reset()
	tr.player_pos = Vector2(-190, 310)
	tr.refill()
	var struck := {}
	var waiting := 0
	var on_rails := 0
	for row in [0, 2, 5]:
		var t: Array = Train.TIMETABLE[row]
		var at_road: float = Train.locate(Vector2(-154, 321.4), t[4])[0]
		m = t[0] + ((at_road if t[1] else Train.length(t[4]) - at_road) - 220.0) / Train.KINDS[t[2]].speed
		for i in 1500:
			tr.step(1.0 / 30.0, m)
			rail.step(1.0 / 30.0, m, tr.player_pos)
			m += 1.0 / 30.0
			for a in tr.agents:
				if a.edge.rail:
					on_rails += 1
				if rail.touches(a.pos, 1.5) and not a.edge.deck: # not down in the tunnel
					if not struck.has(a):
						print("struck ", Traffic.MODEL[a.kind], " ", a.pos.round(), " ", a.edge.name, " turning ", a.turning, " speed %.1f ghost %.1f" % [a.speed, a.ghost])
					struck[a] = true
			if i % 30 == 0:
				for a in tr.agents:
					if a.speed < 0.5 and Train.near_track(a.pos) < 25.0 and not rail.closed.is_empty():
						waiting += 1
	print("railway: %d struck, %d waits" % [struck.size(), waiting])
	ok(struck.size() == 0, "%d vehicles were hit by a train" % struck.size())
	ok(waiting > 20, "traffic queues at the barriers (%d)" % waiting)
	ok(on_rails == 0, "no traffic rides along the track")
	tr.queue_free()
	rail.queue_free()

## Takes what came with version 17 off a map again.
func _unblock(m: Dictionary) -> void:
	var with := CityData.BLOCK_THINGS.map(func(b): return b.at)
	m.buildings = m.buildings.filter(func(b): return not b.at in with and not b.kind in ["thong_nhat", "foreign_ministry", "station"] and not (b.kind == "hospital" and b.at == [-152, 268]))
	m.lands = m.lands.filter(func(l): return not l in CityData.BLOCK_LANDS and l != CityData.BA_DINH_LAWN)
	m.roads = m.roads.filter(func(r): return r[0] != "Chu Văn An") # version 18
	m.lakes = m.lakes.filter(func(l): return l != CityData.THIEN_QUANG and l != CityData.THONG_NHAT_LAKE)

## Giảng Võ, Tôn Đức Thắng and the streets round them, and their junctions.
func _west_side(g: RoadGraph, city: CityBuilder) -> void:
	var where := {"Tôn Đức Thắng": Vector2(-323, 20), "Giảng Võ": Vector2(-411, 165), "Cát Linh": Vector2(-360, 57), "Ngọc Khánh": Vector2(-560, 62), "Đê La Thành": Vector2(-420, 267), "Khâm Thiên": Vector2(-250, 240), "Ngõ 148 Giảng Võ": Vector2(-342, 123)}
	for n in where:
		var l := g.locate(where[n])
		ok(g.edges[l.edge].name == n and l.dist < 4.0, "%s is where it was drawn" % n)
	ok(g.edges[g.locate(Vector2(-342, 123)).edge].type == CityData.ALLEY, "the old Đê La Thành is a lane")
	for p in [Vector2(-324.6, 290), Vector2(-325, 304), Vector2(-325, 318)]:
		ok(g.decks.all(func(e): return Geometry2D.get_closest_point_to_segment(p, e.pa, e.pb).distance_to(p) > 20.0), "Tôn Đức Thắng crosses Thái Hà on the ground at %s" % p)
		ok(city.solid.push_out(p, 1.0)[1] == Vector2.ZERO, "and the road is free")
	var m := CityData.current()
	for r in m.roads: # somebody's own streets stay as they are
		if r[0] == "Khâm Thiên":
			r[2][0] += 9.0
	var before := JSON.stringify(m)
	CityData._giang_vo(m)
	ok(JSON.stringify(m) == before, "streets laid differently are left alone")

## The roundabout, the rebuilt blocks, and work for every part of the map.
func _new_places(g: RoadGraph, city: CityBuilder) -> void:
	ok(g.rings.size() == 1, "one roundabout")
	for r in CityData.ROADS:
		if r[0] == "Điện Biên Phủ":
			ok(r[2][0] == -282.5 and r[2][-2] == -130, "Điện Biên Phủ runs from the roundabout to Cửa Nam")
		if r[0] == "Nguyễn Thái Học":
			ok(r[2].size() == 6, "Nguyễn Thái Học is straight")
	for b in CityData.BUILDINGS:
		if b.kind == "foreign_ministry":
			ok(Vector2(b.at[0], b.at[1]).distance_to(Vector2(-239.5, -104.1)) < 1.0, "the ministry is south of the National Assembly")
	for n in g.rings:
		ok(g.node_edges[n].size() >= 4 and not g.signals.has(n), "%d streets meet there, without lights" % g.node_edges[n].size())
		var arms := Array(g.node_edges[n])
		var over := 0
		for i in arms:
			for j in arms:
				if i == j:
					continue
				var a: RoadGraph.Edge = g.edges[i]
				var b: RoadGraph.Edge = g.edges[j]
				var way := g.ring_way(n, g.nodes[n] + (a.dir if a.a == n else -a.dir) * RoadGraph.RING, g.nodes[n] + (b.dir if b.a == n else -b.dir) * RoadGraph.RING, 11.8, -a.dir if a.a == n else a.dir, b.dir if b.a == n else -b.dir)
				for p in way:
					if p.distance_to(g.nodes[n]) < RoadGraph.ISLAND + 0.6:
						over += 1
		ok(over == 0, "nobody is led over the island (%d)" % over)
		ok(city.solid.push_out(g.nodes[n], 0.6)[1] != Vector2.ZERO and city.solid.push_out(g.nodes[n] + Vector2(0, 12), 1.0)[1] == Vector2.ZERO, "the island is solid, the road round it is free")
	for q in [Vector2(-50, 265), Vector2(-10, 192)]:
		ok(CityData.LAKES.any(func(l): return CityData.in_lake(l, q)), "a lake at %s" % q)
	for r in [Rect2(-108, 236, 116, 56), Rect2(-52, -314, 62, 46), Rect2(-33, 176, 46, 32)]:
		ok(not city.addresses.any(func(a): return r.has_point(a.door)), "no houses in %s" % r)
	var places := Places.all(g)
	var trips := {}
	for a in places:
		trips[a.trip] = true
		ok(city.solid.push_out(a.stop, 0.5)[1] == Vector2.ZERO, "you can stop at %s" % a.label)
	for t in Fares.TRIPS:
		ok(t in ["airport", "village", "tour", "hills"] or trips.has(t), "somewhere to go for %s" % t)
	for b in CityData.BUILDINGS:
		if Landmarks.KINDS[b.kind].group in ["Sights", "Temples", "Ba Đình"]:
			ok(Places.LIST.has(b.kind) or city.addresses.any(func(a): return a.stop.distance_to(Vector2(b.at[0], b.at[1])) < 60.0), "work takes you to %s" % b.kind)
	var were := GS.delivered_total
	for total in [0, 200]:
		GS.delivered_total = total
		var seen := {}
		var at := {}
		for w in CityData.WAREHOUSES:
			for i in 260:
				var p := GS.make_parcel("parcel", w)
				at[p.label] = true
				seen[p.district] = seen.get(p.district, 0) + 1
		var been := places.filter(func(a): return at.has(a.label)).size()
		print("level %d: parcels per district %s, %d of %d landmarks" % [GS.level(), seen, been, places.size()])
		ok(seen.size() == CityData.DISTRICTS.size(), "parcels go to every district")
		ok(been > places.size() * (0.9 if total else 0.75), "and to %d of %d landmarks" % [been, places.size()])
	GS.delivered_total = were

## Road lines run on past a side street, and stop only where big roads cross, at zebras and at roundabouts.
func _road_lines(g: RoadGraph) -> void:
	var seen := {}
	for n in g.nodes.size():
		var arms: Array = Array(g.node_edges[n]).map(func(i): return g.edges[i]).filter(func(e): return e.type > 0 and not e.deck)
		var on := arms.filter(func(e): return g.through(n, e))
		ok(on.size() in [0, 2], "a road goes on with another, or not at all")
		if arms.size() > 3 or g.rings.has(n):
			ok(on.is_empty(), "lines stop where big roads cross")
		for e: RoadGraph.Edge in on:
			var ends: Array = g.lines(e).map(func(q): return q.x if e.a == n else e.length - q.y)
			ok(0.0 in ends or ends.is_empty(), "the lines of %s run through the junction" % e.name)
		var kind := "%d arms, %s, %s%s%s" % [arms.size(), "on" if on.size() else "stop", "lights" if g.signals.has(n) else "free", ", zebra" if g.big.has(n) else "", ", avenue" if on.any(func(e): return e.type == CityData.AVENUE) else ""]
		if arms.size() > 1:
			seen[kind] = seen.get(kind, []) + [g.nodes[n].round()]
	for e in g.streets:
		for q: Vector2 in g.lines(e):
			ok(q.x >= 0.0 and q.y <= e.length + 0.01 and q.y > q.x, "a line stays on its road")
	if "--lines" in OS.get_cmdline_user_args():
		for k in seen:
			print("%s: %d, %s" % [k, seen[k].size(), seen[k].slice(0, 4)])

## Every passenger has a face of their own that suits them, their name and their ride.
func _faces() -> void:
	for trip in Fares.TRIPS.keys() + [""]:
		ok(trip == "" or Faces.CAST.has(trip), "somebody to go on every trip: " + trip)
		for temper in Fares.TEMPERS:
			var seen := {}
			for i in 40:
				var c := Faces.cast(trip, temper, Models.SHIRTS[i % 4], i * 7919 + 5)
				var p := Faces.parts(c.face)
				var name_: String = c.name
				ok(p.old or not name_.begins_with("Bà ") and not name_.begins_with("Ông "), "only the old are called Bà or Ông: %s" % name_)
				if name_.begins_with("Bà ") or name_.begins_with("Cô ") or name_.begins_with("Chị "):
					ok(p.f and not p.young, "%s is a woman" % name_)
				if name_.begins_with("Ông ") or name_.begins_with("Chú ") or name_.begins_with("Anh "):
					ok(not p.f and not p.young, "%s is a man" % name_)
				ok(not p.f or p.beard == "", "no beards on women")
				if trip == "study":
					ok(p.young, "students are young")
				if trip in ["market", "village", "temple"]:
					ok(p.hair == p.fuzz, "nobody dyes their hair for %s" % trip)
				var small := Faces.draw(c.face)
				var big := Faces.draw(Faces.big(c.face))
				ok(small.get_size() == Vector2i(11, 11) and big.get_size() == Vector2i(Faces.WIDE, Faces.HIGH), "drawn at both sizes")
				ok(Faces.draw(Faces.big(c.face)).get_data() == big.get_data(), "the same person looks the same again")
				ok(Faces.draw(Faces.big(c.face, 1)).get_data() != Faces.draw(Faces.big(c.face, -1)).get_data() or p.mask and p.eyes == "shades", "you can tell when they are glad")
				seen[big.get_data()] = true
			ok(seen.size() == 40, "forty different people for %s, %s: %d" % [trip, temper, seen.size()])

## Cars indicate, but not always, and always to the side they then turn to. how: seconds at each place.
func _indicators(how := 60.0) -> void:
	var tr := Traffic.new()
	add_child(tr)
	tr.setup(GS.graph)
	var turns := {}
	var wrong := 0
	var lit := 0
	var early := 0
	var straight := 0
	var still := []
	for place in [[Vector2(48, -100), 600.0], [Vector2(-225, 320), 1020.0], [Vector2(130, 210), 480.0], [Vector2(-300, 40), 840.0]]:
		tr.rng.seed = 11
		tr.player_pos = place[0]
		tr.refill()
		var sum := 0.0
		var was := {}
		for i in int(how * 30.0):
			tr.step(1.0 / 30.0, place[1])
			sum += tr.standing()
			for a in tr.agents:
				if Traffic.LIGHT[a.kind] or a.visiting:
					continue
				var now := Traffic.indicating(a)
				if a.turning:
					if not was.has(a):
						was[a] = [a.dir, now, a.arc.is_empty(), a.next]
					elif now != 0:
						was[a][1] = now
				elif was.has(a):
					var q: Array = was[a]
					was.erase(a)
					if not q[2] or a.edge != q[3]:
						continue
					var by: float = q[0].angle_to(a.dir)
					if absf(by) < 0.3:
						straight += int(q[1] != 0)
					elif absf(by) > 0.7 and absf(by) < 2.6:
						turns[a.signals] = turns.get(a.signals, 0) + 1
						lit += int(q[1] != 0)
						wrong += int(q[1] != 0 and q[1] != int(signf(by)))
				elif now != 0 and a.after <= 0.0:
					early += 1
		still.append(snappedf(sum / (how * 30.0), 0.01))
	var all: int = turns.values().reduce(func(x, y): return x + y, 0)
	print("indicators: %d turns %s, %d lit, %d the wrong way, %d straight on with one; standing %s" % [all, turns, lit, wrong, straight, still])
	ok(all > 20 and lit > all * 0.45 and lit < all * 0.92, "most cars indicate a turn, not all: %d of %d" % [lit, all])
	ok(wrong == 0 and straight == 0, "nobody indicates the wrong way (%d) or for going straight on (%d)" % [wrong, straight])
	ok(early > 0, "some indicate before the junction")
	tr.queue_free()

## Praying: where, how often, and that each boost does something and ends with the day.
func _blessings() -> void:
	GS.reset()
	GS.start_day()
	ok(GS.shrines.size() >= 12, "%d places to pray at" % GS.shrines.size())
	for p in GS.shrines:
		var e := GS.graph.edges[p.edge]
		ok(not e.closed and e.type != CityData.ALLEY and not GS.city.pois.any(func(q): return q.stop.distance_to(p.stop) < Blessing.REACH * 2.0), "%s has a spot of its own" % p.name)
		ok(not GS.city.stall_spots.any(func(q): return q[0].distance_to(p.stop) < 4.0), "no stall in the ring of %s" % p.name)
	for p in GS.shrines: # and any of them can be where you are going
		GS.toggle_poi(p.id)
		ok(GS.route.size() == 1 and GS.stop_loc(GS.route[0]).name == p.name and GS.simulate({"edge": p.edge, "s": 0.0}, GS.route)[0].path.time >= 0.0, "%s can be a stop" % p.name)
		GS.toggle_poi(p.id)
		ok(GS.route.is_empty(), "and off again")
	var got := {}
	for d in 60:
		for p in GS.shrines:
			got[Blessing.draw(d, p.name, 3)] = true
	ok(got.size() == Blessing.ALL.size(), "every boost comes up: %d" % got.size())
	for b in Blessing.ALL:
		ok(Glyphs.ART.has(Blessing.ALL[b].icon), "%s has a picture" % b)
		for k in Blessing.ALL[b].gives:
			GS.blessing = ""
			var plain := GS.boon(k)
			GS.blessing = b
			ok(is_equal_approx(GS.boon(k) - plain, Blessing.ALL[b].gives[k]), "%s counts" % b)
	var hurt := []
	for b in ["", "pad"]:
		GS.blessing = b
		GS.condition = 1.0
		GS.fall(8.0)
		hurt.append(1.0 - GS.condition)
	ok(hurt[1] < hurt[0] * 0.8, "a fall costs less: %s" % [hurt])
	GS.reset()
	GS.start_day()
	var money := GS.money
	ok(GS.pray("A") and GS.blessing != "" and GS.money == money, "praying is free")
	var was := GS.blessing
	ok(not GS.pray("B") and GS.blessing == was, "once a day")
	GS.advance(GS.DAWN - GS.minute + 1.0)
	ok(GS.blessing == "" and GS.pray("A"), "again on the next date")
	GS.reset()
	ok(GS.blessing == "" and GS.prayed_on == 0, "a new career starts without")
	GS.start_day()
