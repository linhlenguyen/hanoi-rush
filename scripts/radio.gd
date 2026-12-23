class_name Radio extends Node
## The bike's radio. Tunes are written and recorded while you ride, on another
## thread, so a station never runs out. Lives inside Sfx as Sfx.radio.

signal tuned(station: String, tune: String)
const LEVELS := [-20.0, -13.0, -6.0]   ## quiet, normal, loud, in dB
var station := 0                      ## -1 is off
var level := 1
var on_air := false                   ## set by the game: silent on the title screen and in the editor
var silent := false                   ## no sound card: keep track of the dial only
var tune := ""

var _ready_tunes := {}                ## station -> recordings waiting their turn: [stream, name]
var _now := {}                        ## station -> [stream, name, when it started]
var _player: AudioStreamPlayer
var _static: AudioStreamPlayer
var _thread: Thread
var _maker: Lofi
var _making := -1
var _count := 0
var _playing := -1
var _bus := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_count = randi() % 100000
	if silent:
		return
	# an old set: no deep bass or sparkle, a little tape flutter, a small room
	_bus = AudioServer.bus_count
	AudioServer.add_bus(_bus)
	AudioServer.set_bus_name(_bus, "Radio")
	var high := AudioEffectHighPassFilter.new()
	high.cutoff_hz = 70.0
	var low := AudioEffectLowPassFilter.new()
	low.cutoff_hz = 4200.0
	var flutter := AudioEffectChorus.new()
	flutter.voice_count = 2
	flutter.dry = 0.8
	flutter.wet = 0.3
	for v in 2:
		flutter.set_voice_rate_hz(v, 0.5 + 0.35 * v)
		flutter.set_voice_depth_ms(v, 2.2)
		flutter.set_voice_level_db(v, -3.0)
		flutter.set_voice_pan(v, -0.7 + 1.4 * v)
	var room := AudioEffectReverb.new()
	room.room_size = 0.45
	room.damping = 0.7
	room.wet = 0.14
	for e in [high, low, flutter, room]:
		AudioServer.add_bus_effect(_bus, e)
	_player = AudioStreamPlayer.new()
	_player.bus = "Radio"
	add_child(_player)
	_static = AudioStreamPlayer.new()
	_static.bus = "Radio"
	_static.stream = get_parent()._noise_loop(1.0, 0.7)
	_static.volume_db = -26.0
	add_child(_static)
	set_level(level)

func _exit_tree() -> void:
	if _thread != null:
		_maker.stop = true
		_thread.wait_to_finish()

func station_name() -> String:
	return "off" if station < 0 else Lofi.STATIONS[station].name

func next_station() -> void:
	tune_to(station + 1 if station + 1 < Lofi.STATIONS.size() else -1)

func tune_to(s: int) -> void:
	station = clampi(s, -1, Lofi.STATIONS.size() - 1)
	tune = ""
	if silent or station < 0 or not _now.has(station):
		tuned.emit(station_name(), "")

func set_level(l: int) -> void:
	level = posmod(l, LEVELS.size())
	if _bus >= 0:
		AudioServer.set_bus_volume_db(_bus, LEVELS[level])

func _clock() -> float:
	return Time.get_ticks_msec() / 1000.0

func _process(_dt: float) -> void:
	if silent:
		return
	_record_more()
	if not on_air or station < 0:
		_player.stop()
		_static.stop()
		_playing = -1
		return
	if _playing == station and _player.playing:
		return
	# a new station, or the tune is over. Stations play on while you listen to another.
	if _now.has(station) and _clock() - _now[station][2] > _now[station][0].get_length() - 0.5:
		_now.erase(station)
	if not _now.has(station) and not _ready_tunes.get(station, []).is_empty():
		_now[station] = _ready_tunes[station].pop_front() + [_clock()]
	if not _now.has(station): # still being recorded
		_player.stop()
		_playing = -1
		if not _static.playing:
			_static.play()
		return
	_static.stop()
	var t: Array = _now[station]
	_player.stream = t[0]
	_player.play(_clock() - t[2])
	_playing = station
	tune = t[1]
	tuned.emit(station_name(), tune)

## One recording waiting per station: the one you listen to first, then its neighbours.
func _record_more() -> void:
	if _thread != null:
		if _thread.is_alive():
			return
		var data: PackedByteArray = _thread.wait_to_finish()
		_thread = null
		if not data.is_empty():
			var w := AudioStreamWAV.new()
			w.format = AudioStreamWAV.FORMAT_16_BITS
			w.mix_rate = Lofi.RATE
			w.data = data
			var names: Array = Lofi.STATIONS[_making].tunes
			_ready_tunes[_making] = _ready_tunes.get(_making, []) + [[w, names[_count % names.size()]]]
	if station < 0:
		return
	var n := Lofi.STATIONS.size()
	for i in n:
		var s := (station + i) % n
		if _ready_tunes.get(s, []).is_empty() and (i == 0 or not _now.has(s)):
			_making = s
			_count += 1
			_maker = Lofi.new()
			_thread = Thread.new()
			_thread.start(_maker.record.bind(s, _count), Thread.PRIORITY_LOW)
			return
