class_name StreetNoise extends Node
## What the city sounds like around the rider: engines passing on either side,
## horns from whoever is nearest, and under it all the roar of a Hanoi street.
## Lives inside Sfx as Sfx.street.

const VOICES := 7                  ## engines heard one by one; the rest are in the roar
const HEARD := 32.0                ## metres
const HONKS := [0.12, 2.6]         ## horns a second on an empty street, and in a crush
const AWAY := -7.0                 ## dB while a menu or the planner is open: quieter, never gone

var _roar: AudioStreamPlayer
var _voices: Array = []            ## [player, the vehicle it follows, loudness now]
var _putter: AudioStreamWAV
var _motor: AudioStreamWAV
var _thread: Thread
var _wait := 0.0
var _look := 0.0
var _pending: Array = []           ## second beeps: [when, sound, loudness, pitch, bus]
var _t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# left, middle and right, all into one bus
	for b in [["City", "Master", 0.0], ["CityL", "City", -0.75], ["CityR", "City", 0.75]]:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, b[1])
		if b[2] != 0.0:
			var pan := AudioEffectPanner.new()
			pan.pan = b[2]
			AudioServer.add_bus_effect(i, pan)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new()) # a chorus of horns must not crackle
	var sfx = get_parent()
	# a small bike fires in separate thumps, a car or truck hums
	_putter = sfx._make(0.5, func(t):
		var ph := fmod(t * 32.0, 1.0)
		return (sin(TAU * ph * 3.0) * exp(-ph * 4.5) * 0.75 + (sfx._saw(t * 64.0) * 0.16 + sfx._sq(t * 128.0) * 0.07) * (1.0 - 0.5 * ph)) * 0.8, true)
	_motor = sfx._make(0.5, func(t): return (sin(TAU * t * 44.0) * 0.5 + sfx._saw(t * 88.0) * 0.2 + sin(TAU * t * 22.0) * 0.25) * 0.7, true)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_voices.append([p, null, -80.0])
	_roar = AudioStreamPlayer.new()
	_roar.bus = "City"
	_roar.volume_db = -80.0
	add_child(_roar)
	_thread = Thread.new()
	_thread.start(_record_roar)

func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()

## Eleven seconds of street heard from round the corner, joined end to end:
## a dozen bikes coming and going, far horns, voices, a workshop hammer.
func _record_roar() -> PackedByteArray:
	var rate: int = Sfx.RATE
	var secs := 11.0
	var n := int(secs * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for k in 12: # bikes: whole numbers of turns, so the loop has no seam
		var f := roundf(rng.randf_range(58.0, 125.0) * secs) / secs
		var from := rng.randf() * secs
		var wide := rng.randf_range(1.6, 3.4)
		var loud := rng.randf_range(0.05, 0.12)
		for i in int(wide * 2.0 * rate):
			var t := float(i) / rate - wide
			var swell := 0.5 + 0.5 * cos(PI * t / wide)
			var ph := fposmod(f * t * (1.0 - 0.012 * t), 1.0) # dropping as it goes by
			out[int((from + t + secs) * rate) % n] += (exp(-ph * 4.0) - 0.25) * swell * swell * loud
	for k in 9: # horns streets away
		var f: float = [392.0, 440.0, 494.0, 587.0, 660.0][rng.randi() % 5] * rng.randf_range(0.95, 1.05)
		var from := rng.randf() * secs
		for beep in rng.randi_range(1, 3):
			var long := rng.randf_range(0.09, 0.32)
			for i in int(long * rate):
				var t := float(i) / rate
				var edge := minf(1.0, minf(t, long - t) * 60.0)
				out[int((from + beep * 0.27 + t) * rate) % n] += (sin(TAU * f * t) + 0.5 * sin(TAU * f * 1.26 * t) + 0.3 * sin(TAU * f * 3.0 * t)) * edge * 0.035
	for k in 26: # chatter: short vowels at speaking pitch
		var f := rng.randf_range(130.0, 290.0)
		var from := rng.randf() * secs
		var form := rng.randf_range(500.0, 1100.0)
		var long := rng.randf_range(0.1, 0.26)
		var bend := rng.randf_range(-0.7, 0.9) # tones of voice
		for i in int(long * rate):
			var t := float(i) / rate
			var ph := fposmod(f * t * (1.0 + bend * t), 1.0)
			out[int((from + t) * rate) % n] += sin(TAU * form * ph / f) * exp(-ph * 5.0) * sin(PI * t / long) * 0.06
	for k in 7: # someone beating metal
		for i in int(0.2 * rate):
			var t := float(i) / rate
			out[int((3.1 + k * 0.41 + t) * rate) % n] += (sin(TAU * 1870.0 * t) + sin(TAU * 2790.0 * t)) * exp(-t * 32.0) * 0.022
	var y := 0.0
	var data := PackedByteArray()
	data.resize(n * 2)
	var hiss := PackedFloat32Array()
	hiss.resize(n)
	for i in n + 2000: # tyres and air, run in so that the ends meet
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.06
		hiss[i % n] = y if i < n else lerpf(y, hiss[i - n], (i - n) / 2000.0)
	for i in n:
		data.encode_s16(i * 2, int(clampf(tanh(out[i] * 1.6) + hiss[i] * 0.45, -1.0, 1.0) * 32000.0))
	return data

## Once a frame. `right` is the right-hand side of the picture; `crowd` 0 to 1.
func step(dt: float, traffic: Traffic, at: Vector2, right: Vector2, on: bool, riding: bool) -> void:
	_t += dt
	if _thread != null and not _thread.is_alive():
		var data: PackedByteArray = _thread.wait_to_finish()
		_thread = null
		_roar.stream = get_parent()._wav(data, data.size() / 2, true)
		_roar.play()
	var crowd := clampf(traffic.crowd, 0.0, 1.0)
	var cut := 0.0 if riding else AWAY
	var want := lerpf(-19.0, -6.0, sqrt(crowd)) + cut if on else -80.0
	_roar.volume_db = move_toward(_roar.volume_db, want, dt * (30.0 if _roar.volume_db > -40.0 and on else 200.0))
	_look -= dt
	if _look <= 0.0:
		_look = 0.2
		_choose(traffic, at, right)
	for v in _voices:
		var a: Traffic.Agent = v[1]
		var loud := -80.0
		if on and a != null:
			var gap := a.pos.distance_to(at)
			if gap < HEARD:
				loud = (-15.0 if Traffic.LIGHT[a.kind] else -12.0) - 17.0 * log(maxf(gap, 2.5) / 2.5) / log(10.0) + cut + (0.0 if a.speed > 1.0 else -7.0)
				var pitch := (0.62 if a.kind >= Traffic.TRUCK else 0.8) + a.speed * 0.062 + absf(a.sway) * 0.02
				v[0].pitch_scale = lerpf(v[0].pitch_scale, pitch, 1.0 - exp(-7.0 * dt))
		v[2] = move_toward(v[2], maxf(loud, -60.0), dt * 90.0)
		v[0].volume_db = v[2] if v[2] > -59.0 else -80.0
	# horns: the thicker the traffic the more there are
	for i in range(_pending.size() - 1, -1, -1):
		if _pending[i][0] <= _t:
			var q: Array = _pending.pop_at(i)
			if on:
				get_parent().play(q[1], q[2], q[3], q[4])
	_wait -= dt
	if on and _wait <= 0.0:
		_wait = -log(maxf(randf(), 0.02)) / lerpf(HONKS[0], HONKS[1], crowd * crowd) * (1.0 if riding else 1.8)
		_honk(traffic, at, right, cut)

## The nearest engines get a voice each; one keeps its voice while it stays near.
func _choose(traffic: Traffic, at: Vector2, right: Vector2) -> void:
	var near := []
	for a in traffic.agents:
		if a.kind < Traffic.BICYCLE:
			var d := a.pos.distance_squared_to(at)
			if d < HEARD * HEARD:
				near.append([d, a])
	near.sort_custom(func(p, q): return p[0] < q[0])
	near.resize(mini(near.size(), VOICES))
	var fresh := near.map(func(p): return p[1])
	for v in _voices:
		if v[1] in fresh:
			fresh.erase(v[1])
		else:
			v[1] = null
	for v in _voices:
		if v[1] == null and not fresh.is_empty() and v[2] < -40.0:
			var a: Traffic.Agent = fresh.pop_front()
			v[1] = a
			v[0].stream = _putter if Traffic.LIGHT[a.kind] else _motor
			v[0].bus = _side(a.pos - at, right)
			v[0].play(randf() * 0.4)

func _side(d: Vector2, right: Vector2) -> String:
	var s := d.normalized().dot(right)
	return "CityL" if s < -0.35 else ("CityR" if s > 0.35 else "City")

func _honk(traffic: Traffic, at: Vector2, right: Vector2, cut: float) -> void:
	var who: Traffic.Agent = null
	var best := 0.0
	for i in 12: # someone held up or in a hurry, sooner than someone gliding along
		if traffic.agents.is_empty():
			return
		var a: Traffic.Agent = traffic.agents[randi() % traffic.agents.size()]
		var d := a.pos.distance_to(at)
		if d > 70.0:
			continue
		var worth := randf() * (2.0 if a.speed < 2.0 else 1.0) * (1.0 - d / 90.0)
		if worth > best:
			best = worth
			who = a
	if who == null:
		return
	var id: String = "bell" if who.kind >= Traffic.BICYCLE else ("truck" if who.kind >= Traffic.TRUCK else ("horn" if not Traffic.LIGHT[who.kind] else "horn2"))
	var loud := -5.0 - 14.0 * log(maxf(who.pos.distance_to(at), 4.0) / 4.0) / log(10.0) + cut
	var pitch := randf_range(0.82, 1.2)
	var bus := _side(who.pos - at, right)
	get_parent().play(id, loud, pitch, bus)
	if id != "bell" and randf() < 0.55: # nobody in Hanoi beeps once
		for i in randi_range(1, 3):
			_pending.append([_t + 0.24 * (i + 1) / pitch, id, loud - 1.0, pitch, bus])
