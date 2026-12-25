class_name Skies
## Larger weather pictures for the day's forecast: soft shaded clouds, sun and
## drops, worked out pixel by pixel the first time each is needed.

const SIZE := Vector2i(40, 34)
const GREY := [Color("ededee"), Color("9c9ea3")]
const WHITE := [Color("ffffff"), Color("cfd4da")]
const DARK := [Color("a3a8b3"), Color("4d5261")]
const SUN := [Color("ffd23f"), Color("ff8a1f")]
const MOON := [Color("fff6d0"), Color("d9c27a")]
const DROP := Color("2f7df0")
const BOLT := Color("ffd23f")
const CLOUD := [Vector3(9, 16, 6), Vector3(18, 11, 9), Vector3(28, 14, 7.5), Vector3(33, 17, 5), Vector3(14, 17, 5), Vector3(22, 17, 5)]

static var _made := {}

static func tex(id: String) -> ImageTexture:
	if not _made.has(id):
		_made[id] = ImageTexture.create_from_image(_paint(id))
	return _made[id]

static func _paint(id: String) -> Image:
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	match id:
		"sunny":
			_sun(img, Vector2(20, 17), 10.0)
		"moon":
			_moon(img, Vector2(20, 17), 11.0)
		"part":
			_sun(img, Vector2(16, 11), 8.0)
			_cloud(img, Vector2(4, 10), WHITE, 0.85)
		"part_night":
			_moon(img, Vector2(14, 11), 9.0)
			_cloud(img, Vector2(4, 10), GREY, 0.85)
		"cloudy":
			_cloud(img, Vector2(0, 5), GREY)
		"fog":
			_cloud(img, Vector2(0, -1), GREY)
			for i in 3:
				var x: int = [4, 8, 2][i]
				img.fill_rect(Rect2i(x, 23 + i * 4, [30, 28, 26][i], 2), GREY[0].lerp(GREY[1], i * 0.3))
		"drizzle":
			_cloud(img, Vector2(0, -1), GREY)
			_drop(img, Vector2(20, 28), 3.0)
		"rain":
			_cloud(img, Vector2(0, -1), GREY)
			for x in [10, 20, 30]:
				_drop(img, Vector2(x, 29 if x == 20 else 27), 2.6)
		"storm":
			_cloud(img, Vector2(0, -1), DARK)
			_drop(img, Vector2(9, 28), 2.6)
			_drop(img, Vector2(32, 28), 2.6)
			for y in 12: # a bolt in two slanting halves
				img.fill_rect(Rect2i(21 - y / 2 + (4 if y > 5 else 0), 21 + y, 4 if y < 9 else 2, 1), BOLT)
		"typhoon":
			_cloud(img, Vector2(0, -1), DARK)
			for i in 3: # driven sideways
				for x in range(4 + i * 3, 34 - i * 2):
					img.fill_rect(Rect2i(x, 24 + i * 4 + roundi(sin(x * 0.45 + i) * 1.2), 1, 2), DROP if i == 1 else WHITE[1])
	return img

static func _dot(img: Image, x: int, y: int, tones: Array, t: float) -> void:
	if x >= 0 and y >= 0 and x < SIZE.x and y < SIZE.y:
		img.set_pixel(x, y, tones[0].lerp(tones[1], snappedf(clampf(t, 0.0, 1.0), 0.2)))

static func _cloud(img: Image, at: Vector2, tones: Array, scale := 1.0) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			var p := (Vector2(x, y) - at) / scale
			for c: Vector3 in CLOUD:
				if p.distance_to(Vector2(c.x, c.y)) <= c.z - 0.2 and p.y <= 21.0:
					_dot(img, x, y, tones, (p.y - 3.0) / 19.0 * 0.75 + p.x / 38.0 * 0.25)
					break

static func _sun(img: Image, c: Vector2, r: float) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			var d := Vector2(x, y) - c
			if d.length() <= r - 0.2 + 1.4 * cos(d.angle() * 10.0):
				_dot(img, x, y, SUN, d.length() / r)

static func _moon(img: Image, c: Vector2, r: float) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			var p := Vector2(x, y)
			if p.distance_to(c) <= r - 0.2 and p.distance_to(c + Vector2(r * 0.5, -r * 0.35)) > r * 0.85:
				_dot(img, x, y, MOON, (y - c.y + r) / (2.0 * r))

static func _drop(img: Image, c: Vector2, r: float) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			var d := Vector2(x, y) - c
			if d.length() <= r - 0.2 or d.y < 0.0 and d.y > -r * 2.0 and absf(d.x) <= r * (1.0 + d.y / (r * 2.0)):
				img.set_pixel(x, y, DROP.lightened(0.35) if d.x < -r * 0.3 and d.y > -1.0 else DROP)
