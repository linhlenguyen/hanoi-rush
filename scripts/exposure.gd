class_name Exposure extends RefCounted
## What a day of extreme heat, of bad air or of rain does to you. Three meters that fill while you are out
## in it; once one is full your stamina drains faster. Heat goes down in the shade and with a glass of trà đá;
## bad air only once it clears, so that a face mask is the thing to have; and in a rain poncho you stay dry.

const HEATS := 75.0                ## game minutes in the sun until the heat meter is full,
const COOLS := 28.0                ## and in the shade until it is empty again
const AIRS := 62.0                 ## the same wherever you are, once it is no longer so hot
const CHOKES := 200.0              ## minutes of bad air in an ordinary street until that meter is full
const DUSTY := [0.5, 1.0, 1.35]    ## how fast in an alley, a street and an avenue
const CLEARS := 70.0               ## and until it is empty once the air is clean,
const WASHED := 3.0                ## so many times faster in rain, which cools you down as the shade does too
const SOAKS := 30.0                ## minutes in the heaviest rain until you are wet through: longer in less of it,
const DRIES := 45.0                ## and out of it until you are dry again
const TOLL := {"heat": 0.6, "smog": 0.5, "soak": 0.5} ## how much more stamina riding takes with that meter full
const TEA := 0.5                   ## share of the heat meter a glass of trà đá takes away
const LEAST := 0.1                 ## some always gets through

var heat := 0.0
var smog := 0.0
var soak := 0.0
var shaded := false
var sheltered := false             ## from the rain
var _last := -1.0
var _look := 0.0

func clear() -> void:
	heat = 0.0
	smog = 0.0
	soak = 0.0
	shaded = false
	sheltered = false
	_last = -1.0

func step(you: PlayerBike, dt: float) -> void:
	var minute := GS.minute
	var gone := clampf(minute - _last, 0.0, 3.0) if _last >= 0.0 else 0.0 # what goes by indoors does not count
	_last = minute
	var sun := GS.weather.heat(minute)
	var dust := GS.weather.smog(minute)
	var rain := GS.weather.rain(minute)
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		shaded = (sun > 0.0 or heat > 0.0) and in_shade(you)
		sheltered = rain > 0.0 and under_roof(you)
	if you.four: # windows up and the cold air on
		shaded = true
		sheltered = true
		dust *= 0.3
	pass_time(gone, sun, dust, DUSTY[GS.graph.edges[you.loc.edge].type] if not you.loc.is_empty() else 1.0, rain)

func pass_time(gone: float, sun: float, dust: float, thick := 1.0, rain := 0.0) -> void:
	var was := [heat, smog, soak]
	if sun > 0.0 and not shaded:
		heat = minf(1.0, heat + gone / HEATS * sun * maxf(LEAST, 1.0 - GS.boon("cool")))
	else:
		heat = maxf(0.0, heat - gone / (COOLS if shaded or rain > 0.0 else AIRS))
	if dust > 0.0:
		smog = minf(1.0, smog + gone / CHOKES * dust * thick * maxf(LEAST, 1.0 - GS.boon("filter")))
	else:
		smog = maxf(0.0, smog - gone / CLEARS * (1.0 + (WASHED - 1.0) * minf(1.0, rain * 1.6)))
	if rain > 0.0 and not sheltered and GS.boon("cover") < 1.0:
		soak = minf(1.0, soak + gone / SOAKS * rain * (1.0 - GS.boon("cover")))
	else:
		soak = maxf(0.0, soak - gone / DRIES)
	if soak >= 1.0 and was[2] < 1.0:
		GS.toast.emit("Soaked! Stamina drains faster. Wear a rain poncho", GS.BAD)
	if heat >= 1.0 and was[0] < 1.0:
		GS.toast.emit("Overheated! Stamina drains faster. Get in the shade or drink trà đá", GS.BAD)
	if smog >= 1.0 and was[1] < 1.0:
		GS.toast.emit("Too much bad air! Stamina drains faster%s" % (". Wear a face mask" if GS.worn.get("mask", "") == "" else ""), GS.BAD)

func drink() -> void:
	heat = maxf(0.0, heat - TEA * (1.0 + GS.boon("zest_drink")))

## How many times the usual stamina riding takes.
func toll() -> float:
	return (1.0 + TOLL.heat if heat >= 1.0 else 1.0) * (1.0 + TOLL.smog if smog >= 1.0 else 1.0) * (1.0 + TOLL.soak if soak >= 1.0 else 1.0)

## Under a tree, a flyover or a stall's parasol, in a tunnel, or between the walls of an alley.
static func in_shade(you: PlayerBike) -> bool:
	var g := GS.graph
	if you.deck < 0 and GS.city.under_leaves(you.pos):
		return true
	if you.deck < 0 and not you.loc.is_empty():
		var e := g.edges[you.loc.edge]
		if e.type == CityData.ALLEY and you.loc.dist < e.half + 1.0 and not GS.city.in_the_open(you.pos):
			return true
	return under_roof(you)

## Where no rain gets to you: in a tunnel, under a flyover or a stall's parasol.
static func under_roof(you: PlayerBike) -> bool:
	var g := GS.graph
	if you.deck >= 0:
		return g.edges[you.deck].under
	if not you.loc.is_empty() and not GS.city.stall_near(you.pos, you.loc.edge).is_empty():
		return true
	for d in g.decks:
		if not d.under and Geometry2D.get_closest_point_to_segment(you.pos, d.pa, d.pb).distance_to(you.pos) < d.half and d.lift((you.pos - d.pa).dot(d.dir)) > 2.5:
			return true
	return false
