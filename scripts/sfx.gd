extends Node
## Autoload "Sfx": every sound is synthesised at start-up.

const RATE := 22050
var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _engine: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _wind: AudioStreamPlayer
var muted := false
var radio := Radio.new()
var street: StreetNoise

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		muted = true
		radio.silent = true
		add_child(radio)
		return
	street = StreetNoise.new()
	add_child(street)
	add_child(radio)
	_bank.horn = _make(0.28, func(t): return (_sq(t * 440.0) + _sq(t * 554.0)) * 0.22 * minf(1.0, (0.28 - t) * 30.0))
	_bank.horn2 = _make(0.2, func(t): return (_sq(t * 620.0) + _sq(t * 740.0)) * 0.13 * minf(1.0, (0.2 - t) * 30.0))
	_bank.bell = _make(0.45, func(t): return sin(TAU * fmod(t, 0.16) * 2350.0) * 0.3 * exp(-fmod(t, 0.16) * 22.0) * (1.0 if t < 0.32 else 0.0))
	_bank.ding = _make(0.5, func(t): return (sin(TAU * t * 1180.0) + sin(TAU * t * 1770.0) * 0.5) * 0.24 * exp(-t * 9.0))
	_bank.creak = _make(1.5, func(t): return (sin(TAU * (92.0 + 40.0 * sin(t * 9.0)) * t) * 0.3 + randf_range(-0.25, 0.25) * maxf(0.0, sin(t * 31.0))) * minf(1.0, t * 3.0) * (1.5 - t))
	_bank.crack = _make(1.1, func(t): return randf_range(-1, 1) * (exp(-t * 26.0) + 0.5 * exp(-absf(t - 0.12) * 40.0) + 0.55 * exp(-t * 4.5) * minf(1.0, t * 12.0)) * 0.8)
	_bank.tin = _make(0.9, func(t): return (sin(TAU * t * 610.0) * 0.3 + sin(TAU * t * 947.0) * 0.25 + sin(TAU * t * 1480.0) * 0.18 + randf_range(-0.5, 0.5)) * exp(-t * 6.5) * (0.7 + 0.3 * sin(t * 90.0)))
	_bank.rattle = _make(1.6, func(t): return (randf_range(-0.5, 0.5) + sin(TAU * t * 820.0) * 0.2) * maxf(0.0, sin(t * 60.0)) * minf(1.0, t * 2.0) * (1.6 - t) * 0.5)
	_bank.gong = _make(1.9, func(t): return (sin(TAU * t * 196.0) * 0.5 + sin(TAU * t * 311.0) * 0.28 * exp(-t * 1.5) + sin(TAU * t * 523.0) * 0.18 * exp(-t * 3.5)) * 0.5 * exp(-t * 2.0) * minf(1.0, t * 200.0))
	_bank.truck = _make(0.55, func(t): return (_sq(t * 220.0) + _sq(t * 277.0)) * 0.2 * minf(1.0, (0.55 - t) * 20.0))
	_bank.cash = _make(0.42, func(t): return sin(TAU * t * (988.0 if t < 0.09 else 1319.0)) * 0.4 * exp(-t * 6.0))
	_bank.late = _make(0.4, func(t): return _sq(t * (330.0 if t < 0.16 else 247.0)) * 0.16 * exp(-t * 4.0))
	_bank.ring = _make(0.7, func(t): return sin(TAU * t * (1175.0 if fmod(t, 0.16) < 0.08 else 880.0)) * 0.26 * (1.0 if fmod(t, 0.36) < 0.24 else 0.0) * minf(1.0, (0.7 - t) * 12.0))
	# the hacker's phone breaking into a light: a run of short computer tones, then two that say it worked
	_bank.hack = _make(0.52, func(t): return _sq(t * ([880.0, 1480.0, 1108.0, 1976.0, 740.0, 1661.0][int(t / 0.045)] if t < 0.27 else (1319.0 if t < 0.35 else 1760.0))) * 0.15 * (1.0 if t > 0.27 or fmod(t, 0.045) < 0.033 else 0.0) * minf(1.0, (0.52 - t) * 9.0))
	_bank.click = _make(0.05, func(t): return _sq(t * 900.0) * 0.16 * exp(-t * 70.0))
	_bank.load = _make(0.14, func(t): return sin(TAU * t * (190.0 - 500.0 * t)) * 0.6 * exp(-t * 22.0))
	_bank.deny = _make(0.16, func(t): return _sq(t * 150.0) * 0.18)
	_bank.crash = _make(0.55, func(t): return (randf() * 2.0 - 1.0) * 0.7 * exp(-t * 8.0) + sin(TAU * t * 85.0) * 0.4 * exp(-t * 9.0))
	_bank.bump = _make(0.16, func(t): return (randf() - 0.5) * 0.5 * exp(-t * 28.0) + sin(TAU * t * 120.0) * 0.4 * exp(-t * 26.0))
	_bank.whistle = _make(0.6, func(t): return sin(TAU * t * 2400.0 + sin(TAU * t * 38.0) * 5.0) * 0.28 * minf(1.0, (0.6 - t) * 12.0))
	_bank.siren = _make(0.62, func(t): return sin(TAU * t * (760.0 if t < 0.31 else 980.0)) * 0.24 * minf(1.0, (0.62 - t) * 14.0) * minf(1.0, t * 30.0))
	_bank.yell = _make(0.42, func(t): return _saw(t * (230.0 - 130.0 * t) + sin(t * 40.0) * 0.12) * (0.55 + 0.45 * sin(TAU * t * 760.0)) * 0.34 * minf(1.0, t * 25.0) * minf(1.0, (0.42 - t) * 9.0) * (0.35 if t > 0.17 and t < 0.21 else 1.0))
	_bank.cough = _make(0.2, func(t): return ((randf() - 0.5) * 0.6 + _saw(t * 48.0) * 0.4) * exp(-t * 16.0))
	_bank.rev = _make(1.1, func(t): return (_saw(t * (120.0 + 170.0 * sin(PI * t / 1.1))) * 0.4 + _sq(t * (60.0 + 85.0 * sin(PI * t / 1.1))) * 0.25 + (randf() - 0.5) * 0.15) * 0.6 * sin(PI * t / 1.1))
	_bank.train = _make(1.4, func(t): return (_sq(t * 311.0) + _sq(t * 370.0) + _sq(t * 466.0)) * 0.12 * minf(1.0, (1.4 - t) * 6.0) * minf(1.0, t * 12.0))
	_bank.thunder = _make(2.2, func(t): return (sin(TAU * t * (46.0 - 8.0 * t)) * 0.5 + (randf() - 0.5) * 0.35 * exp(-t * 3.0)) * minf(1.0, t * 14.0) * exp(-t * 1.7) * (0.75 + 0.25 * sin(t * 23.0)))
	_bank.rank = _make(0.8, func(t): return sin(TAU * t * [523.0, 659.0, 784.0, 1047.0][mini(3, int(t * 7.0))]) * 0.35 * minf(1.0, (0.8 - t) * 4.0))
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	# Loops: whole numbers of cycles so they join up cleanly.
	_engine = _loop(_make(0.5, func(t): return (_saw(t * 56.0) * 0.5 + _sq(t * 112.0) * 0.18 + sin(TAU * t * 28.0) * 0.4) * 0.5, true))
	_engine.bus = "City"
	_rain = _loop(_noise_loop(2.0, 0.55))
	_wind = _loop(_noise_loop(3.0, 0.06))

func _sq(p: float) -> float:
	return 1.0 if fposmod(p, 1.0) < 0.5 else -1.0

func _saw(p: float) -> float:
	return fposmod(p, 1.0) * 2.0 - 1.0

func _make(length: float, f: Callable, looped := false) -> AudioStreamWAV:
	var n := int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE), -1.0, 1.0) * 32000.0))
	return _wav(data, n, looped)

func _noise_loop(length: float, cut: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var fade := RATE / 4
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var y := 0.0
	for i in raw.size():
		y += ((randf() * 2.0 - 1.0) - y) * cut
		raw[i] = y
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := raw[i]
		if i < fade: # cross-fade the tail into the head
			v = lerpf(raw[n + i], raw[i], float(i) / fade)
		data.encode_s16(i * 2, int(clampf(v * (0.35 / cut) ** 0.5, -1.0, 1.0) * 30000.0))
	return _wav(data, n, true)

func _wav(data: PackedByteArray, n: int, looped: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func _loop(s: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	p.play()
	return p

func play(id: String, vol := 0.0, pitch := 1.0, bus := "Master") -> void:
	if muted or not _bank.has(id):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _bank[id]
			p.volume_db = vol - 6.0
			p.pitch_scale = pitch
			p.bus = bus
			p.play()
			return

func ride(speed: float, throttle: float, rain: float, active: bool, idling := false) -> void:
	if muted:
		return
	_engine.pitch_scale = 0.75 + speed * 0.075 + throttle * 0.2
	_engine.volume_db = lerpf(-19.0, -11.0, throttle) if active else (-27.0 if idling else -80.0)
	if GS.electric(): # a thin whine
		_engine.pitch_scale = 1.5 + speed * 0.12
		_engine.volume_db = lerpf(-34.0, -20.0, clampf(speed / 8.0, 0.0, 1.0)) if active else -80.0
	_rain.volume_db = lerpf(-30.0, -13.0, rain) if rain > 0.02 else -80.0

## Howls with every gust.
func blow(strength: float) -> void:
	if not muted:
		_wind.pitch_scale = 0.7 + strength * 0.5
		_wind.volume_db = lerpf(-26.0, -4.0, minf(1.0, strength)) if strength > 0.12 else -80.0

func toggle_mute() -> bool:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	return AudioServer.is_bus_mute(0)
