class_name Lofi
## Writes and plays lo-fi tunes: give it a station and a seed, get a finished
## recording. Slow (a few seconds a tune), so Radio calls it from a thread.

const RATE := 22050
## chords: [semitones above the key, kind]. One per bar, each line is a loop of four.
const STATIONS := [
	{"name": "Cà Phê Sữa Đá FM", "about": "jazzy beats", "bpm": 76.0, "key": 53, "chord": "rhodes", "lead": "rhodes", "beat": "boom", "scale": [0, 2, 4, 7, 9], "crackle": 0.5, "busy": 0.42,
		"loops": [[[5, "maj9"], [4, "min9"], [2, "min9"], [0, "maj9"]], [[2, "min9"], [7, "dom"], [0, "maj9"], [9, "min9"]], [[5, "maj9"], [5, "min9"], [4, "min9"], [9, "dom"]]],
		"tunes": ["Nâu đá, ít đường", "Góc quán quen", "Sáng thứ Hai", "Ghế nhựa đỏ", "Giọt đắng", "Bạc xỉu"]},
	{"name": "Mưa Hà Nội", "about": "piano and rain", "bpm": 62.0, "key": 50, "chord": "piano", "lead": "piano", "beat": "", "scale": [0, 2, 3, 7, 10], "crackle": 0.35, "busy": 0.34, "rain": 0.055,
		"loops": [[[0, "min9"], [8, "maj9"], [3, "maj9"], [10, "add9"]], [[0, "min9"], [5, "min9"], [8, "maj9"], [7, "min9"]], [[8, "maj9"], [10, "add9"], [0, "min9"], [0, "min9"]]],
		"tunes": ["Mưa đầu hạ", "Hiên nhà cũ", "Áo mưa giấy", "Phố ngập", "Chờ tạnh", "Tháng Sáu"]},
	{"name": "Phố Cổ Radio", "about": "zither and monochord beats", "bpm": 80.0, "key": 55, "chord": "tranh", "lead": "bau", "beat": "soft", "scale": [0, 2, 5, 7, 9], "crackle": 0.45, "busy": 0.4,
		"loops": [[[0, "sus"], [5, "add9"], [2, "min9"], [7, "sus"]], [[9, "min9"], [5, "add9"], [0, "add9"], [7, "sus"]], [[2, "min9"], [7, "sus"], [0, "add9"], [0, "sus"]]],
		"tunes": ["Ba mươi sáu phố", "Mái ngói nâu", "Hàng Bạc về khuya", "Gánh hàng hoa", "Ô Quan Chưởng", "Rêu phong"]},
	{"name": "Trà Đá Vỉa Hè", "about": "lazy guitar bossa", "bpm": 68.0, "key": 52, "chord": "guitar", "lead": "guitar", "beat": "bossa", "scale": [0, 2, 4, 7, 9], "crackle": 0.3, "busy": 0.45,
		"loops": [[[0, "maj9"], [9, "min9"], [2, "min9"], [7, "dom"]], [[5, "maj9"], [4, "min9"], [2, "min9"], [7, "dom"]], [[0, "maj9"], [5, "maj9"], [0, "maj9"], [7, "dom"]]],
		"tunes": ["Hướng dương", "Kẹo lạc", "Chuyện vỉa hè", "Trưa vắng", "Quạt mo", "Một nghìn một cốc"]},
	{"name": "Đêm Hồ Tây", "about": "late night synths", "bpm": 84.0, "key": 48, "chord": "pad", "lead": "rhodes", "beat": "half", "scale": [0, 3, 5, 7, 10], "crackle": 0.25, "busy": 0.3,
		"loops": [[[0, "min9"], [8, "maj9"], [5, "min9"], [10, "add9"]], [[8, "maj9"], [10, "add9"], [0, "min9"], [3, "maj9"]], [[5, "min9"], [0, "min9"], [8, "maj9"], [10, "add9"]]],
		"tunes": ["Đèn vàng Thanh Niên", "Gió hồ", "Chuyến cuối ngày", "Hai giờ sáng", "Sương Quảng Bá", "Cầu Nhật Tân"]},
]
const CHORDS := {"maj9": [4, 7, 11, 14], "min9": [3, 7, 10, 14], "dom": [4, 10, 14, 21], "add9": [0, 4, 7, 14], "sus": [0, 5, 7, 14]}
const BARS := 28              ## intro 4, verse 8, bridge 4, verse 8, outro 4
## Sixteenths on which the drums fall.
const BEATS := {
	"boom": {"kick": [0, 7, 10], "snare": [4, 12], "hat": [0, 2, 4, 6, 8, 10, 12, 14]},
	"soft": {"kick": [0, 10], "rim": [4, 12], "hat": [2, 6, 10, 14]},
	"bossa": {"kick": [0, 6, 8, 14], "rim": [0, 3, 6, 10, 13], "hat": [0, 2, 4, 6, 8, 10, 12, 14]},
	"half": {"kick": [0, 3, 10], "snare": [8], "hat": [0, 2, 4, 6, 8, 10, 11, 12, 14]},
}

var stop := false              ## set from outside to give up early
var _rng := RandomNumberGenerator.new()
var _out := PackedFloat32Array()
var _notes := {}               ## every note is worked out once, then laid down where needed

## 16-bit mono samples, or nothing if stopped.
func record(station: int, seed_: int) -> PackedByteArray:
	var st: Dictionary = STATIONS[station]
	_rng.seed = hash([station, seed_])
	_notes.clear()
	var step: float = 60.0 / (st.bpm * _rng.randf_range(0.97, 1.03)) / 4.0
	var bar := step * 16.0
	_out = PackedFloat32Array()
	_out.resize(int((BARS * bar + 3.5) * RATE))
	var key: int = st.key + _rng.randi_range(-2, 3)
	var verse: Array = st.loops[_rng.randi() % st.loops.size()]
	var bridge: Array = st.loops[_rng.randi() % st.loops.size()]
	var swing: float = step * (0.0 if st.beat == "bossa" else 0.32)
	var motifs := [_motif(st), _motif(st)]
	for b in BARS:
		if stop:
			return PackedByteArray()
		var part := 0 if b < 4 else (1 if b < 12 else (2 if b < 16 else (3 if b < 24 else 4)))
		var chord: Array = (bridge if part == 2 else verse)[b % 4]
		var at := b * bar
		_chords(st, key, chord, at, step, part)
		if part > 0 and part < 4 or st.beat == "" and part != 4:
			_bass(st, key + int(chord[0]), at, step, swing)
		if st.beat != "" and part > 0 and part < 4:
			_drums(BEATS[st.beat], at, step, swing, part == 2, b % 8 == 7)
		if part == 1 or part == 3 or part == 2 and b % 2 == 1:
			_lead(st, key, chord, motifs[1 if b % 4 > 1 and part != 1 else 0], b % 2, at, step, swing)
	return _master(st, BARS * bar)

# ---------------------------------------------------------------- arranging

func _near(midi: int, low: int) -> int:
	return low + posmod(midi - low, 12)

func _chords(st: Dictionary, key: int, chord: Array, at: float, step: float, part: int) -> void:
	var notes := []
	for n in CHORDS[chord[1]]:
		notes.append(_near(key + int(chord[0]) + n, 54))
	notes.sort()
	var kind: String = st.chord
	match kind:
		"pad":
			for n in notes:
				_put("pad", n, step * 17.0, at, 0.2)
		"tranh": # rolled upwards, answered higher up
			for i in notes.size():
				_put("tranh", notes[i], 2.2, at + i * 0.055, 0.62)
			if part > 0:
				for i in 3:
					_put("tranh", notes[(i * 2 + 1) % 4] + 12, 1.4, at + step * (9 + i * 2), 0.3)
		"guitar":
			_put("guitar", _near(key + int(chord[0]), 40), 1.8, at, 0.5)
			_put("guitar", _near(key + int(chord[0]) + 7, 40), 1.8, at + step * 8.0, 0.4)
			for s in ([3, 6, 10, 13] if part > 0 else [3, 10]):
				for i in notes.size():
					_put("guitar", notes[i], 0.9, at + step * s + i * 0.009, 0.24)
		"piano": # broken chords, both hands
			_put("piano", _near(key + int(chord[0]), 38), 3.5, at, 0.42)
			for i in 8:
				if i == 0 or _rng.randf() < 0.82:
					_put("piano", notes[[0, 2, 1, 3, 2, 1, 3, 2][i]] + (12 if i == 3 and _rng.randf() < 0.4 else 0), 2.4, at + step * 2.0 * i + _loose(), 0.24 if i % 4 else 0.32)
		_:
			for n in notes:
				_put(kind, n, 2.4, at + _loose(), 0.26)
				if part > 0:
					_put(kind, n, 1.2, at + step * (10.0 if part != 2 else 8.0) + _loose(), 0.17)

func _bass(st: Dictionary, root: int, at: float, step: float, swing: float) -> void:
	if st.chord in ["piano", "guitar"]:
		return # they play their own
	var n := _near(root, 31)
	_put("bass", n, step * 6.5, at, 0.55)
	_put("bass", n, step * 3.0, at + step * 7.0 + swing, 0.36)
	_put("bass", n + (7 if _rng.randf() < 0.5 else 12), step * 4.0, at + step * 10.0, 0.42)

func _drums(beat: Dictionary, at: float, step: float, swing: float, thin: bool, fill: bool) -> void:
	for part in beat:
		if thin and part in ["snare", "kick"]:
			continue
		for s in beat[part]:
			var t: float = at + step * s + (swing if s % 2 == 1 else 0.0) + _loose() * 0.5
			var loud: float = {"kick": 0.62, "snare": 0.36, "rim": 0.2, "hat": 0.085}[part]
			if part == "hat":
				loud *= (1.0 if s % 4 == 2 else 0.6) * _rng.randf_range(0.7, 1.15)
			_put(part, 0, 0.4, t, loud)
	if fill and beat.has("snare"):
		_put("snare", 0, 0.4, at + step * 14.0, 0.18)
		_put("snare", 0, 0.4, at + step * 15.0 + swing, 0.24)

## Two bars of tune: [sixteenth, step in the scale, length]
func _motif(st: Dictionary) -> Array:
	var m := []
	var d := _rng.randi_range(2, 5)
	var s := 0
	while s < 32:
		if _rng.randf() < st.busy or s == 0:
			var length: int = [2, 4, 4, 6, 8][_rng.randi() % 5]
			m.append([s, d, length])
			d = clampi(d + [-2, -1, -1, 1, 1, 2, 0][_rng.randi() % 7], 0, 9)
			s += length
		else:
			s += 2
	return m

func _lead(st: Dictionary, key: int, chord: Array, motif: Array, half: int, at: float, step: float, swing: float) -> void:
	var scale: Array = st.scale
	var tones := []
	for n in CHORDS[chord[1]]:
		tones.append(posmod(int(chord[0]) + n, 12))
	var before := -1
	for m in motif:
		if int(m[0]) / 16 != half or _rng.randf() < 0.12:
			continue
		var s: int = m[0] % 16
		var deg: int = m[1]
		var n: int = scale[deg % scale.size()] + 12 * (deg / scale.size())
		if s % 8 == 0 or m[2] >= 6: # long and strong notes belong to the chord
			for shift in [0, -1, 1, -2, 2, 3]:
				if posmod(n + shift, 12) in tones:
					n += shift
					break
		n = _near(key, 60) + n
		var t: float = at + step * s + (swing if s % 4 == 2 else 0.0) + _loose()
		var dur: float = step * m[2]
		if st.lead == "bau":
			_put("bau", n, dur + 0.5, t, 0.2, before)
			before = n
		else:
			_put(st.lead, n, dur + 0.9, t, 0.3)

func _loose() -> float:
	return _rng.randf_range(0.0, 0.016)

# ------------------------------------------------------------- instruments

func _put(kind: String, midi: int, length: float, at: float, loud: float, from := -1) -> void:
	var id := [kind, midi, int(length * 50.0), from]
	if not _notes.has(id):
		_notes[id] = _play(kind, 440.0 * pow(2.0, (midi - 69) / 12.0), int(length * RATE), 440.0 * pow(2.0, (from - 69) / 12.0) if from > 0 else 0.0)
	var w: PackedFloat32Array = _notes[id]
	var o := int(at * RATE)
	for i in mini(w.size(), _out.size() - o):
		_out[o + i] += w[i] * loud

func _play(kind: String, f: float, n: int, from: float) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(n)
	var k := TAU * f / RATE
	var dt := 1.0 / RATE
	match kind:
		"rhodes":
			for i in n:
				var t := i * dt
				w[i] = sin(k * i + (1.3 * exp(-t * 5.0) + 0.25) * sin(k * i)) * exp(-t * 1.5) + 0.12 * sin(k * i * 7.0) * exp(-t * 14.0)
		"piano":
			for i in n:
				var t := i * dt
				w[i] = (sin(k * i) + 0.42 * sin(k * i * 2.003) * exp(-t * 1.5) + 0.16 * sin(k * i * 3.01) * exp(-t * 3.5) + 0.06 * sin(k * i * 4.02) * exp(-t * 6.0)) * exp(-t * 1.6) * 0.85
		"pad":
			var y := 0.0
			var z := 0.0
			for i in n:
				var a := i * dt * f
				var saw := fposmod(a, 1.0) + fposmod(a * 1.006, 1.0) + fposmod(a * 0.994, 1.0) - 1.5
				y += (saw - y) * 0.09
				z += (y - z) * 0.09
				w[i] = z * minf(1.0, i * dt * 2.2)
		"tranh", "guitar": # a plucked string: noise going round and round, losing its edge
			var bright := kind == "tranh"
			var period := RATE / f - 0.5
			var size := int(period) + 1
			var frac := size - period
			var line := PackedFloat32Array()
			line.resize(size)
			var soft := 0.0
			for i in size:
				soft += (_rng.randf_range(-1.0, 1.0) - soft) * (0.75 if bright else 0.28)
				line[i] = soft * (1.0 if bright else 1.9)
			var keep := 0.9965 if bright else 0.991
			var last := 0.0
			var p := 0
			for i in n:
				var q := p + 1 if p + 1 < size else 0
				var v := line[p] * (1.0 - frac) + line[q] * frac
				w[i] = v
				line[p] = (v + last) * 0.5 * keep
				last = v
				p = q
		"bau": # one string, bent into each note
			var ph := 0.0
			for i in n:
				var t := i * dt
				var g := f
				if from > 0.0:
					g = lerpf(from, f, smoothstep(0.0, 0.11, t))
				else:
					g = f * (1.0 - 0.055 * exp(-t * 16.0))
				ph += TAU * g * (1.0 + 0.011 * sin(TAU * 5.2 * t) * smoothstep(0.18, 0.5, t)) * dt
				w[i] = (sin(ph) + 0.3 * sin(ph * 2.0) + 0.12 * sin(ph * 3.0)) * minf(1.0, t * 40.0) * exp(-t * 1.1)
		"bass":
			for i in n:
				var t := i * dt
				w[i] = (sin(k * i) + 0.22 * sin(k * i * 2.0) + 0.06 * sin(k * i * 3.0)) * minf(1.0, t * 90.0) * exp(-t * 1.2)
		"kick":
			for i in n:
				var t := i * dt
				w[i] = sin(TAU * (48.0 * t + 3.4 * (1.0 - exp(-t * 28.0)))) * exp(-t * 11.0)
		"snare":
			var y := 0.0
			for i in n:
				var t := i * dt
				y += (_rng.randf_range(-1.0, 1.0) - y) * 0.5
				w[i] = y * exp(-t * 17.0) + 0.5 * sin(TAU * 185.0 * t) * exp(-t * 24.0)
		"rim":
			for i in n:
				var t := i * dt
				w[i] = (sin(TAU * 820.0 * t) + 0.6 * sin(TAU * 1310.0 * t)) * exp(-t * 75.0)
		"hat":
			var last := 0.0
			for i in n:
				var v := _rng.randf_range(-1.0, 1.0)
				w[i] = (v - last) * exp(-i * dt * 42.0)
				last = v
	var tail := mini(n, int(0.06 * RATE)) # no clicks at the end
	for i in tail:
		w[n - 1 - i] *= float(i) / tail
	return w

# --------------------------------------------------------------- the record

## Rain, dust in the groove, tape warmth, one loudness for every station.
func _master(st: Dictionary, music: float) -> PackedByteArray:
	var n := _out.size()
	var sum := 0.0
	for i in range(0, n, 7):
		sum += _out[i] * _out[i]
	var gain := 0.15 / maxf(0.001, sqrt(sum / (n / 7.0)))
	var rain: float = st.get("rain", 0.0)
	var dust: float = st.crackle
	var data := PackedByteArray()
	data.resize(n * 2)
	var wet := 0.0
	var pop := 0.0
	var fade_from := music - 2.0
	for i in n:
		if i % 65536 == 0 and stop:
			return PackedByteArray()
		var t := float(i) / RATE
		var r := randf()
		wet += ((r * 2.0 - 1.0) - wet) * 0.35
		pop *= 0.72
		if r < 0.00045 * dust:
			pop = 0.16 * (0.3 + r / (0.00045 * dust))
		var v := tanh(_out[i] * gain * 1.1) + wet * (rain + 0.006) + pop
		v *= minf(1.0, t * 2.0) * clampf((music + 3.4 - t) / (music + 3.4 - fade_from), 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return data
