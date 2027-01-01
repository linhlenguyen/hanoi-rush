class_name Havoc extends Node3D
## What a super typhoon does to the city: trees come down across the road and tin roofs fly off. They
## block it, wholly or on one side, until the crews have been, and hit whoever is underneath.

const EVERY := [13.0, 26.0]        ## seconds between two that come down for good, near you
const LOOSE := [7.0, 16.0]         ## and between two sheets of tin that only fly by
const MOST := 14                   ## as many lie about at a time
const NEAR := [16.0, 110.0]        ## metres from you
const CREAK := 1.5                 ## seconds a tree leans and creaks before it goes,
const FALLS := 0.9                 ## and how long it takes to come down
const FLIES := 2.1                 ## the same for a roof
const TALL := {"tree": 6.8, "sau": 12.0} ## how far each reaches when it lies
const MESSY := 75.0                ## game minutes after the storm until the first is cleared,
const CREW := 14.0                 ## and between one and the next
const TIN := [Color("8f4a3a"), Color("5f7f96"), Color("9aa0a2"), Color("4f8a6a")]

## Something on its way down, or lying there.
class Wreck:
	var kind := ""                 ## "tree", "roof", or "sheet", which blocks nothing
	var node: Node3D
	var edge: RoadGraph.Edge
	var s := 0.0
	var side := 1.0                ## the side of the road it comes from
	var inner := 0.0               ## how far across it reaches: metres right (or left) of the middle
	var whole := false
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var axis := Vector3.RIGHT
	var turn := 0.0
	var time := 0.0
	var down := false
	var box := -1
	var stump := []                ## the tree it was: [multimesh, index, transform, solid]
	var work := {}

var game: Node
var wrecks: Array[Wreck] = []
var rng := RandomNumberGenerator.new()
var _wait := 6.0
var _loose := 4.0
var _over := 0.0                   ## game minutes since the storm has passed
var _was := -1.0

func setup(g: Node) -> void:
	game = g
	rng.randomize()

## A new day, or a new date: all is as it was.
func clear() -> void:
	for w in wrecks:
		_away(w)
	wrecks.clear()
	_wait = 6.0
	_loose = 4.0
	_over = 0.0
	_was = -1.0

func _away(w: Wreck) -> void:
	w.node.queue_free()
	if w.box >= 0:
		game.city.solid.off[w.box] = true
	if not w.stump.is_empty():
		w.stump[0].set_instance_transform(w.stump[1], w.stump[2])
		if w.stump[3] >= 0:
			game.city.solid.off.erase(w.stump[3])

func raging() -> bool:
	return GS.weather.kind(GS.minute) == "super"

func step(dt: float) -> void:
	for i in range(wrecks.size() - 1, -1, -1):
		var w := wrecks[i]
		w.time += dt
		if not w.down:
			_fall(w)
		elif w.kind == "sheet" and w.time > 14.0:
			_away(w)
			wrecks.remove_at(i)
	if _was < 0.0:
		_was = GS.minute
	if raging():
		_over = 0.0
		_wait -= dt
		if _wait <= 0.0:
			_wait = rng.randf_range(EVERY[0], EVERY[1])
			if wrecks.filter(func(w): return w.kind != "sheet").size() < MOST and not (fell_tree() if rng.randf() < 0.65 else blow_roof()):
				if not blow_roof():
					_wait = 4.0
		_loose -= dt
		if _loose <= 0.0:
			_loose = rng.randf_range(LOOSE[0], LOOSE[1])
			for i in 6:
				if throw_sheet():
					break
	elif not wrecks.is_empty():
		_over += maxf(0.0, GS.minute - _was)
		if _over > MESSY + CREW:
			for w in wrecks:
				if w.down and w.kind != "sheet" and w.node.position.distance_to(Vector3(game.player.pos.x, w.node.position.y, game.player.pos.y)) > 70.0:
					_open(w)
					_over = MESSY
					break
	_was = GS.minute

## The road is clear again.
func _open(w: Wreck) -> void:
	_away(w)
	wrecks.erase(w)
	GS.works.erase(w.work)
	w.edge.dug = 0
	w.edge.shut = false
	for e in game.graph.edges:
		e.detour = 0.0
	for o in GS.works:
		Roadworks._spill(game.graph, game.graph.edges[o.edge])

## What is about to come down close to you, for the red arrow: where, and how high.
func threats() -> Array:
	return wrecks.filter(func(w): return not w.down and _spot(w).distance_to(game.player.pos) < 26.0).map(func(w): return [_spot(w), 4.5 if w.kind == "tree" else 2.0])

## The middle of where it will lie.
func _spot(w: Wreck) -> Vector2:
	if w.kind != "tree":
		return Vector2(w.to.x, w.to.z)
	return w.edge.at(w.s, w.side * maxf(w.inner, -w.edge.half) * 0.5 + w.side * w.edge.half * 0.5)

# ------------------------------------------------------------- how they come down
func _fall(w: Wreck) -> void:
	if w.kind == "tree":
		var t := clampf((w.time - CREAK) / FALLS, 0.0, 1.0)
		var lean := 0.09 * minf(1.0, w.time / CREAK) + 0.02 * sin(w.time * 23.0) if t <= 0.0 else lerpf(0.09, w.turn, t * t)
		w.node.basis = Basis(w.axis, lean)
		if t >= 1.0:
			_land(w)
		return
	var t := clampf(w.time / FLIES, 0.0, 1.0)
	w.node.position = w.from.lerp(w.to, t) + Vector3.UP * sin(t * PI) * 2.6
	var spin := (1.0 - t) * (1.0 - t)
	w.node.basis = Basis(Vector3.UP, w.turn) * Basis(w.axis, spin * 7.0)
	if t >= 1.0:
		_land(w)

func _land(w: Wreck) -> void:
	w.down = true
	w.time = 0.0
	var me: PlayerBike = game.player
	var far := _spot(w).distance_to(me.pos)
	Sfx.play("crack" if w.kind == "tree" else "tin", clampf(2.0 - far * 0.14, -16.0, 2.0), rng.randf_range(0.85, 1.1))
	if w.kind != "sheet":
		_block(w)
	if _under(w, me.pos) and me.deck < 0 and me.down <= 0.0 and me.grace <= 0.0 and not me.frozen:
		GS.toast.emit("Hit by a falling tree!" if w.kind == "tree" else "Hit by a flying roof!", GS.BAD)
		me.floored((me.pos - _spot(w)).normalized() if far > 0.1 else -me.forward(), 11.0 if w.kind == "tree" else 7.0)

## Whether someone at p gets it on the head.
func _under(w: Wreck, p: Vector2) -> bool:
	if w.kind == "sheet":
		return p.distance_to(Vector2(w.to.x, w.to.z)) < 1.35
	var q := p - w.edge.pa
	var lat := q.dot(w.edge.right) * w.side
	return absf(q.dot(w.edge.dir) - w.s) < (1.7 if w.kind == "tree" else 2.3) and lat > w.inner - 0.6 and lat < w.edge.half + 1.2

func _block(w: Wreck) -> void:
	var e := w.edge
	var a := maxf(w.inner, -e.half + 0.9)
	var b := e.half + (0.8 if w.kind == "tree" else -0.2)
	w.box = game.city.solid.add(e.at(w.s, w.side * (a + b) * 0.5), e.right, Vector2((b - a) * 0.5, 1.2 if w.kind == "tree" else 1.7), 1.2)
	if w.whole:
		e.dug = 2
		e.shut = true
	else:
		e.dug = 1
		e.pit_kind = Roadworks.HALF if w.inner < 1.0 else Roadworks.LANE
		e.pit = Vector2(w.s - 2.6, w.s + 2.6)
		e.pit_side = w.side
	w.work = {"edge": e.id, "whole": w.whole, "kind": -1 if w.whole else e.pit_kind, "street": e.name, "at": e.at(w.s), "fallen": w.kind}
	GS.works.append(w.work)
	Roadworks._spill(game.graph, e)
	game.reroute()

# ------------------------------------------------------------- where they come down
## Roads that stay open: you have business there, or somebody waits for you.
func _kept() -> Dictionary:
	var out: Dictionary = GS.needed_roads(true)
	for p in game.fares.people:
		out[p.spot.edge] = true
	if game.errand.job != null:
		out[game.errand.job.spot.edge] = true
	return out

## Whether something can block this road there: how far across, or INF.
func _reach(e: RoadGraph.Edge, s: float, inner: float, kept: Dictionary) -> float:
	if kept.has(e.id) or e.dug > 0 or not Roadworks._fits(game.graph, e):
		return INF
	if game.convoy.on() or game.emergency.on():
		return INF
	var whole := inner < -1.6
	var g: RoadGraph = game.graph
	var room := 5.0 if whole else Roadworks.LONG if inner < 1.0 else Roadworks.APPROACH
	if s < g.node_trim[e.a] + room or s > e.length - g.node_trim[e.b] - room:
		return INF
	for a: Traffic.Agent in game.traffic.agents:
		if a.edge == e and (whole or absf(a.s - s) < 12.0):
			return INF
	if whole and Roadworks.way_round(g, e) > Roadworks.ROUND:
		return INF
	return inner

## One of the trees that stand by the road, preferably where you are heading.
func fell_tree() -> bool:
	var me: PlayerBike = game.player
	var kept := _kept()
	var best := []
	var least := INF
	for kind: String in TALL:
		for q in game.city.standing(kind, me.pos, NEAR[1]):
			var p: Vector2 = Vector2(q[2].origin.x, q[2].origin.z) + q[3]
			var away: float = p.distance_to(me.pos)
			if away < NEAR[0] or away > NEAR[1]:
				continue
			var l: Dictionary = game.graph.locate(p)
			var e: RoadGraph.Edge = game.graph.edges[l.edge]
			var off := absf(l.lat) - e.half
			if off < 0.0 or off > 2.0:
				continue
			var score: float = away * (1.5 - (p - me.pos).normalized().dot(me.forward())) * rng.randf_range(0.7, 1.4)
			if score > least:
				continue
			var size: float = q[2].basis.y.length()
			var inner := _reach(e, l.s, absf(l.lat) - TALL[kind] * size, kept)
			if inner < INF:
				least = score
				best = [q, e, l.s, signf(l.lat), inner, kind, p]
	if best.is_empty():
		return false
	var q: Array = best[0]
	var w := Wreck.new()
	w.kind = "tree"
	w.edge = best[1]
	w.s = best[2]
	w.side = best[3]
	w.whole = best[4] < -1.6
	w.inner = best[4] if w.whole else maxf(0.35, best[4])
	var p: Vector2 = best[6]
	var d := -w.edge.right * w.side
	w.axis = Vector3(d.y, 0, -d.x).normalized()
	w.turn = 1.36
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = Models.plain_colours()
	mm.use_custom_data = true
	mm.mesh = Models.get_mesh(best[5])
	mm.instance_count = 1
	Models.whiten(mm)
	mm.set_instance_transform(0, Transform3D(q[2].basis, Vector3.ZERO))
	mm.set_instance_custom_data(0, q[0].get_instance_custom_data(q[1]))
	mi.multimesh = mm
	mi.material_override = Models.leaf_material()
	w.node = mi
	add_child(mi)
	mi.position = Vector3(p.x, q[2].origin.y, p.y)
	var trunk: int = game.city.solid.first_hit(p, Vector2.RIGHT, Vector2(0.1, 0.1))
	w.stump = [q[0], q[1], q[2], trunk]
	q[0].set_instance_transform(q[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), q[2].origin - Vector3.UP * 9.0))
	if trunk >= 0:
		game.city.solid.off[trunk] = true
	wrecks.append(w)
	Sfx.play("creak", clampf(1.0 - p.distance_to(me.pos) * 0.15, -16.0, 1.0), rng.randf_range(0.8, 1.1))
	return true

## A roof comes over the houses and lands on one side of the road.
func blow_roof() -> bool:
	var me: PlayerBike = game.player
	var kept := _kept()
	for i in 60:
		var p := me.pos + (me.forward() * rng.randf_range(0.2, 1.0) + Vector2.from_angle(rng.randf() * TAU) * 0.6) * NEAR[1] * rng.randf_range(0.4, 0.9)
		var l: Dictionary = game.graph.locate(p)
		var e: RoadGraph.Edge = game.graph.edges[l.edge]
		if e.at(l.s).distance_to(me.pos) < NEAR[0]:
			continue
		var inner := _reach(e, l.s, 0.35 if e.type == CityData.STREET else Roadworks.PIT[e.type], kept)
		if inner == INF:
			continue
		var w := Wreck.new()
		w.kind = "roof"
		w.edge = e
		w.s = l.s
		w.inner = inner
		w.side = 1.0 if e.right.dot(GS.weather.from) < 0.0 else -1.0 # from upwind
		var at := e.at(l.s, w.side * (inner + e.half) * 0.5)
		_launch(w, at, _roof(e.half - inner - 0.3), atan2(e.dir.x, e.dir.y))
		return true
	return false

## A single sheet, thrown at about where you will be when it gets there.
func throw_sheet() -> bool:
	var me: PlayerBike = game.player
	if me.deck >= 0 or me.frozen:
		return false
	var p := me.pos + me.vel * FLIES * rng.randf_range(0.6, 1.15) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 6.0)
	var l: Dictionary = game.graph.locate(p)
	var e: RoadGraph.Edge = game.graph.edges[l.edge]
	if l.dist > e.half or e.deck:
		return false
	var w := Wreck.new()
	w.kind = "sheet"
	w.edge = e
	w.s = l.s
	_launch(w, p, _tin(Vector2(1.1, 2.0)), rng.randf() * TAU)
	return true

func _launch(w: Wreck, at: Vector2, k: MeshKit, turn: float) -> void:
	var y := Terrain.h(at)
	w.to = Vector3(at.x, y + 0.06, at.y)
	var back: Vector2 = -GS.weather.from * rng.randf_range(11.0, 16.0)
	w.from = Vector3(at.x + back.x, y + rng.randf_range(8.0, 11.0), at.y + back.y)
	w.axis = Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1)).normalized()
	w.turn = turn
	var mi := MeshInstance3D.new()
	mi.mesh = k.build()
	mi.material_override = Models.prop_material()
	mi.position = w.from
	w.node = mi
	add_child(mi)
	wrecks.append(w)
	Sfx.play("rattle", clampf(-Vector2(at - game.player.pos).length() * 0.15, -16.0, 0.0), rng.randf_range(0.85, 1.15))

func _tin(size: Vector2) -> MeshKit:
	var k := MeshKit.new()
	_plate(k, Vector3.ZERO, size, Basis.IDENTITY, TIN[rng.randi() % TIN.size()])
	return k

## Corrugated iron, rusty at one end.
func _plate(k: MeshKit, at: Vector3, size: Vector2, b: Basis, col: Color) -> void:
	k.box(at, Vector3(size.x, 0.04, size.y), col, MeshKit.PLAIN, b)
	var n := maxi(3, int(size.x / 0.3))
	for i in n:
		k.box(at + b * Vector3((float(i) / (n - 1) - 0.5) * size.x * 0.92, 0.035, 0), Vector3(0.07, 0.04, size.y), col.lightened(0.16), MeshKit.PLAIN, b)
	k.box(at + b * Vector3(size.x * 0.18, 0.05, size.y * 0.4), Vector3(size.x * 0.5, 0.02, size.y * 0.2), Color("7a4a34"), MeshKit.PLAIN, b)

## A heap of it with the rafters still on, `wide` metres across the road.
func _roof(wide: float) -> MeshKit:
	var k := MeshKit.new()
	var col: Color = TIN[rng.randi() % TIN.size()]
	_plate(k, Vector3(0, 0.55, -0.5), Vector2(wide, 2.4), Basis(Vector3.RIGHT, 0.32) * Basis(Vector3.BACK, 0.1), col)
	_plate(k, Vector3(wide * 0.12, 0.3, 0.9), Vector2(wide * 0.8, 1.9), Basis(Vector3.RIGHT, -0.22) * Basis(Vector3.BACK, -0.14), col.darkened(0.12))
	_plate(k, Vector3(-wide * 0.2, 0.95, 0.2), Vector2(wide * 0.45, 1.5), Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, 0.35), col.lightened(0.08))
	for i in 4:
		k.box(Vector3((i - 1.5) * wide * 0.24, 0.35 + 0.12 * (i % 2), 0.2), Vector3(0.11, 0.11, 3.6), Color("7b5a3c"), MeshKit.PLAIN, Basis(Vector3.UP, 0.25 * (i - 1.5)) * Basis(Vector3.RIGHT, 0.14 * (1 - i % 3)))
	return k
