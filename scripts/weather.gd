class_name Weather extends RefCounted
## One day of weather, worked out in advance: everything is a function of the
## clock, so the forecast and the route planner can look ahead.

## How hard it rains, how grey the sky is, how thick the haze and how strong the wind.
const KINDS := {
	"sunny":   {"name": "Sunny", "rain": 0.0, "grey": 0.0, "fog": 0.0, "wind": 0.06},
	"cloudy":  {"name": "Cloudy", "rain": 0.0, "grey": 0.55, "fog": 0.1, "wind": 0.14},
	"fog":     {"name": "Fog", "rain": 0.0, "grey": 0.6, "fog": 1.0, "wind": 0.0},
	"heat":    {"name": "Extreme heat", "rain": 0.0, "grey": 0.0, "fog": 0.08, "wind": 0.03, "heat": 1.0}, # see Exposure
	"smog":    {"name": "Heavy pollution", "rain": 0.0, "grey": 0.35, "fog": 0.55, "wind": 0.02, "smog": 1.0},
	"drizzle": {"name": "Drizzle", "rain": 0.25, "grey": 0.6, "fog": 0.35, "wind": 0.12},
	"rain":    {"name": "Rain", "rain": 0.65, "grey": 0.8, "fog": 0.2, "wind": 0.28},
	"thunder": {"name": "Thunderstorm", "rain": 0.9, "grey": 1.0, "fog": 0.2, "wind": 0.4},
	"storm":   {"name": "Storm", "rain": 1.0, "grey": 1.0, "fog": 0.3, "wind": 0.65},
	"typhoon": {"name": "Typhoon", "rain": 1.0, "grey": 1.0, "fog": 0.45, "wind": 1.8},
	"super":   {"name": "Super typhoon", "rain": 1.0, "grey": 1.0, "fog": 0.5, "wind": 2.4}, # and trees and roofs come down, see Havoc
}
const STEP := 5.0                  ## game minutes between table entries
const FROM := 300.0
const COUNT := 302                 ## up to six the next morning
const WET_NIGHTS := 0.4            ## share of nights with rain or worse
const FILL := 0.0155               ## how fast streets fill in the hardest rain, per minute
const DRAIN := 0.0035              ## how fast they empty once it eases
const EASE := 12.0                 ## minutes one kind takes to turn into the next
const BREW := 55.0                 ## minutes before rain in which the sky turns dark, more or less,
const LIFT := 40.0                 ## and how long it takes to clear once the rain eases
const DARK := {"drizzle": 0.45, "rain": 0.8, "thunder": 1.0, "storm": 1.0, "typhoon": 1.0, "super": 1.0}
const DEPTH := 0.62                ## metres of water in the lowest spot when fully flooded; shaders/flood.gdshader has it too

var brew := BREW                   ## how long it takes to turn dark today,
var tone := 0.5                    ## and to what: 0 deep blue, 0.5 slate, 1 a greenish grey
var from := Vector2.RIGHT          ## where the wind blows to
var plan: Array = []               ## [[start minute, kind], ...]
var _water := PackedFloat32Array()
var _wet := PackedFloat32Array()

func _init() -> void:
	force("sunny")

const SUPER_FROM := 6               ## no super typhoon in the first days,
const SUPER_ODDS := 14             ## and after that on one day in so many
const SUPER_LASTS := [48, 108]     ## tens of minutes: it can go on for most of a day

const HARSH_FROM := 3              ## no extreme heat or heavy pollution in the first days,
const HARSH_ODDS := 8              ## and after that each on one day in so many

const BREAKS := 0.45               ## share of those days that end in rain: heat in a thunderstorm, bad air washed away

static func breaks(day: int) -> bool:
	return hash("breaks %d" % day) % 100 < BREAKS * 100.0

static func heat_on(day: int) -> bool:
	return day >= HARSH_FROM and not super_on(day) and hash("scorching %d" % day) % HARSH_ODDS == 0

static func smog_on(day: int) -> bool:
	return day >= HARSH_FROM and not super_on(day) and not heat_on(day) and hash("bad air %d" % day) % HARSH_ODDS == 0

const SUPER_SEEN := 3               ## days ahead that the paper warns of one

static func super_on(day: int) -> bool:
	return day >= SUPER_FROM and hash("uprooted %d" % day) % SUPER_ODDS == 0

## How many days until the next one, or 0 when none is in sight yet.
static func super_in(day: int) -> int:
	for n in range(1, SUPER_SEEN + 1):
		if super_on(day + n):
			return n
	return 0

func roll(day: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sky%d" % day)
	from = Vector2.from_angle(float(hash("wind%d" % day) % 628) * 0.01)
	var r := rng.randf()
	var t := snappedf(rng.randf_range(540.0, 860.0), 5.0)
	if day == 1: # an easy first day: one light shower
		plan = [[0.0, "sunny"], [780.0, "cloudy"], [840.0, "drizzle"], [900.0, "cloudy"], [960.0, "sunny"]]
	elif super_on(day):
		t = snappedf(rng.randf_range(430.0, 640.0), 5.0)
		var hard := rng.randi_range(SUPER_LASTS[0], SUPER_LASTS[1]) * 10.0
		plan = [[0.0, "cloudy"], [t - 70.0, "rain"], [t, "super"], [t + hard, "storm"], [t + hard + 50.0, "rain"], [t + hard + 100.0, "cloudy"]]
	elif heat_on(day): # from the middle of the morning until late in the afternoon
		plan = [[0.0, "sunny"], [snappedf(rng.randf_range(555.0, 630.0), 5.0), "heat"], [snappedf(rng.randf_range(960.0, 1020.0), 5.0), "sunny"]]
		if breaks(day): # and then the sky comes down
			t = plan[2][0]
			plan = [plan[0], plan[1], [t, "thunder"], [t + 60.0 + hash("pours%d" % day) % 5 * 10.0, "rain"], [t + 150.0, "cloudy"]]
	elif smog_on(day): # until the wind gets up,
		plan = [[0.0, "smog"], [snappedf(rng.randf_range(870.0, 1140.0), 5.0), "cloudy"]]
		if breaks(day): # or rain washes it out of the air
			t = minf(plan[1][0], 1020.0)
			plan = [plan[0], [t, "rain"], [t + 90.0 + hash("pours%d" % day) % 7 * 10.0, "cloudy"]]
	elif r < 0.2:
		plan = [[0.0, "sunny"], [t, "cloudy"], [t + 120.0, "sunny"]]
	elif r < 0.32:
		plan = [[0.0, "fog"], [snappedf(rng.randf_range(530.0, 600.0), 5.0), "cloudy"], [t + 100.0, "sunny"]]
	elif r < 0.46:
		plan = [[0.0, "cloudy"], [t, "drizzle"], [t + rng.randi_range(12, 30) * 10.0, "cloudy"]]
	elif r < 0.72:
		plan = [[0.0, "cloudy"], [t, "rain"], [t + rng.randi_range(9, 16) * 10.0, "drizzle"], [t + 220.0, "cloudy"]]
	else:
		var hard := rng.randi_range(7, 12) * 10.0
		var big := r > 0.88
		if big: # blows for most of the afternoon
			t -= 90.0
			hard = rng.randi_range(18, 30) * 10.0
		plan = [[0.0, "sunny"], [t - 60.0, "cloudy"], [t, "typhoon" if big else "storm"], [t + hard, "rain"], [t + hard + 60.0, "drizzle"], [t + hard + 120.0, "cloudy"]]
	if day > 1 and not super_on(day) and rng.randf() < WET_NIGHTS:
		_wet_night(rng)
	brew = 40.0 + float(hash("brew%d" % day) % 36)
	tone = float(hash("tone%d" % day) % 101) * 0.01
	for i in plan.size(): # every other storm is a thunderstorm
		if plan[i][1] == "storm" and hash("thunder%d,%d" % [day, i]) % 2 == 0:
			plan[i][1] = "thunder"
	_fill(0.0)

## Something after dark as well, starting between half past seven and two, and over by dawn.
func _wet_night(rng: RandomNumberGenerator) -> void:
	var n := snappedf(rng.randf_range(maxf(1170.0, plan[-1][0] + 90.0), 1560.0), 5.0)
	var hard := rng.randi_range(6, 12) * 10.0
	var r := rng.randf()
	if plan[-1][1] != "cloudy":
		plan.append([n - 50.0, "cloudy"])
	if r < 0.3:
		plan.append([n, "drizzle"])
	elif r < 0.65:
		plan.append([n, "rain"])
	else:
		plan.append_array([[n, "typhoon" if r > 0.94 else "storm"], [n + hard, "rain"]])
	plan.append([n + hard + 60.0, "cloudy"])

## Holds one kind all day, for the title screen and the tests.
func force(what: String, water_now := -1.0) -> void:
	plan = [[0.0, what]]
	brew = BREW
	tone = 0.5
	_fill(maxf(0.0, water_now))
	if water_now >= 0.0:
		_water.fill(water_now)

## Lets the sky of the night before turn into the new day's instead of jumping,
## with the water that is still `standing` in the streets.
func carry_on(was: String, minute: float, standing := 0.0) -> void:
	plan[0][0] = minute
	plan.push_front([0.0, was])
	_fill(standing)

func _fill(start: float) -> void:
	_water.resize(COUNT)
	_wet.resize(COUNT)
	var water_now := start
	var damp := minf(1.0, rain(FROM) * 2.0)
	for i in COUNT:
		var hard := rain(FROM + i * STEP)
		water_now = clampf(water_now + STEP * (FILL * (hard - 0.58) / 0.42 if hard > 0.58 else -DRAIN), 0.0, 1.0)
		damp = maxf(minf(1.0, hard * 2.0), damp - STEP / 60.0)
		_water[i] = water_now
		_wet[i] = damp

func _at(table: PackedFloat32Array, minute: float) -> float:
	var x := clampf((minute - FROM) / STEP, 0.0, COUNT - 1.001)
	return lerpf(table[int(x)], table[int(x) + 1], x - int(x))

func _spell(minute: float) -> int:
	var k := 0
	for i in plan.size():
		if minute >= plan[i][0]:
			k = i
	return k

func _mix(minute: float, what: String) -> float:
	var i := _spell(minute)
	var now: float = KINDS[plan[i][1]].get(what, 0.0)
	if i == 0:
		return now
	return lerpf(KINDS[plan[i - 1][1]].get(what, 0.0), now, clampf((minute - plan[i][0]) / EASE, 0.0, 1.0))

func kind(minute: float) -> String:
	return plan[_spell(minute)][1]

func rain(minute: float) -> float:
	return _mix(minute, "rain")

func heat(minute: float) -> float:
	return _mix(minute, "heat")

func smog(minute: float) -> float:
	return _mix(minute, "smog")

func grey(minute: float) -> float:
	return _mix(minute, "grey")

## How dark and blue the clouds are: 0 none of it, 1 a storm. It comes on well before the rain.
func gloom(minute: float) -> float:
	var i := _spell(minute)
	var now: float = DARK.get(plan[i][1], 0.0)
	if i > 0:
		now = maxf(now, lerpf(DARK.get(plan[i - 1][1], 0.0), now, smoothstep(0.0, LIFT, minute - plan[i][0])))
	if i + 1 < plan.size():
		now = maxf(now, lerpf(now, DARK.get(plan[i + 1][1], 0.0), smoothstep(plan[i + 1][0] - brew, plan[i + 1][0], minute)))
	return now

## Whether the dark is that of heavy rain: what is falling, about to, or has just been.
func heavy(minute: float) -> bool:
	var i := _spell(minute)
	var some := [plan[i][1]]
	if i > 0 and minute - plan[i][0] < LIFT:
		some.append(plan[i - 1][1])
	if i + 1 < plan.size() and minute > plan[i + 1][0] - brew:
		some.append(plan[i + 1][1])
	return some.any(func(k): return DARK.get(k, 0.0) > 0.7)

## How much of that is still on its way: the front comes from one side.
func brewing(minute: float) -> float:
	return clampf(gloom(minute) - rain(minute) * 2.0, 0.0, 1.0)

func fog(minute: float) -> float:
	return _mix(minute, "fog")

## How far heavy rain closes the view in: 0 not at all (drizzle), 1 a storm.
func murk(minute: float) -> float:
	return smoothstep(0.35, 1.0, rain(minute))

func wind(minute: float) -> float:
	return _mix(minute, "wind")

## How many still go out: [on two wheels or on foot, by car]. Drizzle keeps nobody in, extreme heat a few.
func out(minute: float) -> Array:
	var hard := smoothstep(0.35, 1.0, rain(minute))
	var g := gale(minute)
	return [lerpf(lerpf(1.0, 0.35, hard), 0.08, g) * (1.0 - 0.25 * heat(minute)), lerpf(lerpf(1.0, 0.85, hard), 0.4, g)]

## How far it is past a storm: 0 up to one, 1 in a full typhoon.
func gale(minute: float) -> float:
	return clampf((wind(minute) - KINDS.storm.wind) / (KINDS.typhoon.wind - KINDS.storm.wind), 0.0, 1.0)

## When a typhoon blows today, as [from, to], or [].
func typhoon() -> Array:
	for i in plan.size():
		if plan[i][1] in ["typhoon", "super"]:
			return [plan[i][0], plan[i + 1][0] if i + 1 < plan.size() else 1800.0]
	return []

## The push of the wind this instant: it comes in gusts, and `clock` is real seconds.
func gust(minute: float, clock: float) -> Vector2:
	var beat := 0.6 + 0.3 * sin(clock * 0.8) + 0.25 * sin(clock * 2.1 + 1.0) * sin(clock * 0.37)
	return from.rotated(0.35 * sin(clock * 0.21)) * wind(minute) * maxf(0.1, beat)

## 0 dry road, 1 soaked.
func wet(minute: float) -> float:
	return _at(_wet, minute)

## 0 drained, 1 every low street under water.
func water(minute: float) -> float:
	return _at(_water, minute)

## The next change, as [minute, kind], or [].
func next(minute: float) -> Array:
	var i := _spell(minute) + 1
	return plan[i] if i < plan.size() else []

## The rest of the day in blocks of four hours, as [from, to, picture]: the worst
## each block brings, so that a shower is never left out.
const BLOCK := 240.0
const WORSE := ["sunny", "cloudy", "fog", "smog", "heat", "drizzle", "rain", "thunder", "storm", "typhoon", "super"]
func blocks(minute: float, until: float) -> Array:
	var out: Array = []
	var a := floorf(minute / 60.0) * 60.0
	while a < until - 30.0:
		var b := minf(a + BLOCK, until)
		var seen := {}
		for i in plan.size():
			var end: float = plan[i + 1][0] if i + 1 < plan.size() else INF
			if minf(end, b) - maxf(plan[i][0], a) >= 15.0:
				seen[plan[i][1]] = true
		var worst := "sunny"
		for k in WORSE:
			if seen.has(k):
				worst = k
		var dark := (a + b) * 0.5 > 1110.0 or (a + b) * 0.5 < 330.0
		if worst == "cloudy" and seen.has("sunny"):
			worst = "part_night" if dark else "part"
		elif worst == "sunny" and dark:
			worst = "moon"
		out.append([a, b, worst])
		a = b
	return out

## When low streets first go under after `minute`, or -1.
func flood_from(minute: float) -> float:
	var m := minute
	while m < FROM + COUNT * STEP:
		if water(m) > 0.3:
			return m
		m += STEP
	return -1.0

## How low the ground lies, 0..1. Hanoi floods in the same places every time.
static func bowl(p: Vector2) -> float:
	var low := 0.0
	if Terrain.h(p) > 0.4: # up on the dyke
		return 0.0
	for b in CityData.BASINS:
		var dx: float = p.x - b[0]
		var dy: float = p.y - b[1]
		low = maxf(low, 1.0 - (dx * dx + dy * dy) / (b[2] * b[2]))
	return low

static func depth(low: float, water_now: float) -> float:
	return DEPTH * maxf(0.0, low - 1.0 + water_now) if low > 0.0 else 0.0

## Share of normal speed left in water this deep.
static func wade(d: float) -> float:
	return lerpf(1.0, 0.25, minf(1.0, d / DEPTH))
