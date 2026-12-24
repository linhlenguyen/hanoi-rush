class_name Weather extends RefCounted
## One day of weather, worked out in advance: everything is a function of the
## clock, so the forecast and the route planner can look ahead.

## How hard it rains, how grey the sky is, how thick the haze and how strong the wind.
const KINDS := {
	"sunny":   {"name": "Sunny", "rain": 0.0, "grey": 0.0, "fog": 0.0, "wind": 0.06},
	"cloudy":  {"name": "Cloudy", "rain": 0.0, "grey": 0.55, "fog": 0.1, "wind": 0.14},
	"fog":     {"name": "Fog", "rain": 0.0, "grey": 0.6, "fog": 1.0, "wind": 0.0},
	"drizzle": {"name": "Drizzle", "rain": 0.25, "grey": 0.6, "fog": 0.35, "wind": 0.12},
	"rain":    {"name": "Rain", "rain": 0.65, "grey": 0.8, "fog": 0.2, "wind": 0.28},
	"storm":   {"name": "Storm", "rain": 1.0, "grey": 1.0, "fog": 0.3, "wind": 0.65},
	"typhoon": {"name": "Typhoon", "rain": 1.0, "grey": 1.0, "fog": 0.45, "wind": 1.0},
}
const STEP := 5.0                  ## game minutes between table entries
const FROM := 300.0
const COUNT := 290
const FILL := 0.0125               ## how fast streets fill in the hardest rain, per minute
const DRAIN := 0.0035              ## how fast they empty once it eases
const EASE := 12.0                 ## minutes one kind takes to turn into the next
const DEPTH := 0.42                ## metres of water in the lowest spot when fully flooded

var from := Vector2.RIGHT          ## where the wind blows to
var plan: Array = []               ## [[start minute, kind], ...]
var _water := PackedFloat32Array()
var _wet := PackedFloat32Array()

func _init() -> void:
	force("sunny")

func roll(day: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sky%d" % day)
	from = Vector2.from_angle(float(hash("wind%d" % day) % 628) * 0.01)
	var r := rng.randf()
	var t := snappedf(rng.randf_range(540.0, 860.0), 5.0)
	if day == 1: # an easy first day: one light shower
		plan = [[0.0, "sunny"], [780.0, "cloudy"], [840.0, "drizzle"], [900.0, "cloudy"], [960.0, "sunny"]]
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
		plan = [[0.0, "sunny"], [t - 60.0, "cloudy"], [t, "typhoon" if r > 0.88 else "storm"], [t + hard, "rain"], [t + hard + 60.0, "drizzle"], [t + hard + 120.0, "cloudy"]]
	_fill(0.0)

## Holds one kind all day, for the title screen and the tests.
func force(what: String, water_now := -1.0) -> void:
	plan = [[0.0, what]]
	_fill(maxf(0.0, water_now))
	if water_now >= 0.0:
		_water.fill(water_now)

## Lets the sky of the night before turn into the new day's instead of jumping.
func carry_on(was: String, minute: float) -> void:
	plan[0][0] = minute
	plan.push_front([0.0, was])
	_fill(0.0)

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
	var now: float = KINDS[plan[i][1]][what]
	if i == 0:
		return now
	return lerpf(KINDS[plan[i - 1][1]][what], now, clampf((minute - plan[i][0]) / EASE, 0.0, 1.0))

func kind(minute: float) -> String:
	return plan[_spell(minute)][1]

func rain(minute: float) -> float:
	return _mix(minute, "rain")

func grey(minute: float) -> float:
	return _mix(minute, "grey")

func fog(minute: float) -> float:
	return _mix(minute, "fog")

func wind(minute: float) -> float:
	return _mix(minute, "wind")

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
	return lerpf(1.0, 0.35, minf(1.0, d / DEPTH))
