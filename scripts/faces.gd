class_name Faces
## The faces of passengers, put together pixel by pixel: head, ears, hair, brows, eyes, nose, mouth, beard, and
## what they wear, all to suit who rides where. A face is known by its id, which says everything about it, so
## the same person looks the same on every map and panel, and in a saved game. Glyphs draws them like any icon.

const HIGH := 22                   ## a portrait is 20 by 22, the face on a map 11 by 11
const WIDE := 20

## Who goes where, by trip or else by temper: how likely young, grown up and old, a woman, a visitor from abroad;
## what they may have on their head, over their eyes and round their neck, with how likely each is. A "f:" or "m:"
## in front is for women or men only.
const CAST := {
	"study":   {"age": [1.0, 0.0, 0.0], "f": 0.5, "abroad": 0.0, "head": {"phones": 0.25, "cap": 0.15}, "eyes": {"glasses": 0.45}, "neck": {"straps": 0.6}},
	"work":    {"age": [0.25, 0.75, 0.0], "f": 0.5, "abroad": 0.05, "head": {"headset": 0.12}, "eyes": {"glasses": 0.45}, "neck": {"m:tie": 0.65, "badge": 0.5}},
	"market":  {"age": [0.0, 0.5, 0.5], "f": 0.75, "abroad": 0.0, "head": {"f:non_la": 0.55, "f:scarf": 0.2, "m:cap": 0.35, "m:mu_coi": 0.25}, "eyes": {}, "neck": {"towel": 0.3}},
	"temple":  {"age": [0.15, 0.35, 0.5], "f": 0.6, "abroad": 0.1, "head": {"turban": 0.45}, "eyes": {"glasses": 0.2}, "neck": {"beads": 0.55}},
	"leisure": {"age": [0.5, 0.35, 0.15], "f": 0.5, "abroad": 0.05, "head": {"band": 0.4, "cap": 0.25, "f:sunhat": 0.15}, "eyes": {"shades": 0.25}, "neck": {"towel": 0.25}},
	"hills": {"age": [0.5, 0.35, 0.15], "f": 0.5, "abroad": 0.05, "head": {"band": 0.4, "cap": 0.25, "f:sunhat": 0.15}, "eyes": {"shades": 0.25}, "neck": {"towel": 0.25}},
	"clinic":  {"age": [0.15, 0.35, 0.5], "f": 0.5, "abroad": 0.0, "head": {"bandage": 0.35}, "eyes": {"glasses": 0.25, "patch": 0.1}, "neck": {}},
	"hotel":   {"age": [0.4, 0.5, 0.1], "f": 0.5, "abroad": 0.7, "head": {"sunhat": 0.3, "cap": 0.15}, "eyes": {"shades": 0.35, "glasses": 0.15}, "neck": {"straps": 0.4}},
	"airport": {"age": [0.35, 0.5, 0.15], "f": 0.5, "abroad": 0.4, "head": {"cap": 0.15, "beret": 0.15, "phones": 0.2}, "eyes": {"shades": 0.25, "glasses": 0.2}, "neck": {"pillow": 0.4}},
	"tour":    {"age": [0.4, 0.4, 0.2], "f": 0.5, "abroad": 0.65, "head": {"non_la": 0.3, "sunhat": 0.3, "cap": 0.15}, "eyes": {"shades": 0.35, "glasses": 0.15}, "neck": {"camera": 0.65}},
	"train":   {"age": [0.4, 0.4, 0.2], "f": 0.5, "abroad": 0.1, "head": {"cap": 0.15, "beanie": 0.2, "beret": 0.12}, "eyes": {"glasses": 0.2}, "neck": {"straps": 0.5}},
	"village": {"age": [0.1, 0.45, 0.45], "f": 0.5, "abroad": 0.0, "head": {"f:non_la": 0.55, "f:scarf": 0.2, "m:mu_coi": 0.4, "m:non_la": 0.25}, "eyes": {}, "neck": {"towel": 0.35}},
	"rider":   {"age": [0.6, 0.4, 0.0], "f": 0.4, "abroad": 0.0, "head": {"helmet": 0.6, "cap": 0.15, "band": 0.05}, "eyes": {"glasses": 0.15, "shades": 0.12}, "neck": {}},
	"careful": {"age": [0.15, 0.4, 0.45], "f": 0.6, "abroad": 0.05, "head": {"f:sunhat": 0.15, "beanie": 0.1}, "eyes": {"glasses": 0.35}, "neck": {}},
	"hurry":   {"age": [0.3, 0.7, 0.0], "f": 0.5, "abroad": 0.03, "head": {"headset": 0.2}, "eyes": {"glasses": 0.25}, "neck": {"m:tie": 0.5, "badge": 0.3}},
	"thrill":  {"age": [0.85, 0.15, 0.0], "f": 0.4, "abroad": 0.1, "head": {"phones": 0.2, "beanie": 0.2, "cap": 0.25, "band": 0.1}, "eyes": {"shades": 0.3}, "neck": {"chain": 0.4}},
	"tourist": {"age": [0.45, 0.35, 0.2], "f": 0.5, "abroad": 0.6, "head": {"non_la": 0.2, "sunhat": 0.3, "cap": 0.2}, "eyes": {"shades": 0.35, "glasses": 0.15}, "neck": {"camera": 0.55, "straps": 0.4}},
}
const AGES := ["young", "grown", "old"]
const MASKED := {"clinic": 0.45, "careful": 0.15, "market": 0.12, "hurry": 0.08} ## how likely a mask is; now and then anyone has one
const NAMES := {
	"f": {"young": ["Lan", "Hương", "Quỳnh", "Ngọc", "Mai", "Yến", "Linh", "Trang", "Vy", "Thảo"], "grown": ["Cô Thu", "Hương", "Chị Hoa", "Mai", "Cô Hạnh", "Yến", "Chị Oanh", "Lan"],
		"old": ["Bà Tâm", "Bà Lý", "Bà Nhàn", "Bà Sen", "Bà Cúc"]},
	"m": {"young": ["Minh", "Tùng", "Đức", "Hải", "Khánh", "Phúc", "Nam", "Kiên", "Huy", "Long"], "grown": ["Chú Bình", "Minh", "Anh Tuấn", "Đức", "Chú Sơn", "Hải", "Anh Dũng", "Phúc"],
		"old": ["Ông Lộc", "Ông Phú", "Ông Cẩn", "Ông Thọ", "Ông Vinh"]},
}
const ABROAD := {
	"fair": {"f": ["Emma", "Sophie", "Clara", "Olga"], "m": ["Jack", "Lucas", "Pierre", "Erik"], "skin": ["fbdcc4", "f3cbb0", "f7d3bd"], "hair": ["d9b25a", "a8683a", "6b4428", "c8622e", "e6cf8a"]},
	"east": {"f": ["Yuki", "Mina", "Mei"], "m": ["Kenji", "Jun", "Wei"], "skin": ["fbdcb4", "f5c890"], "hair": ["2e2a32", "4a3428", "7a5230"]},
	"south": {"f": ["Priya", "Leila", "Ana"], "m": ["Arjun", "Omar", "Diego"], "skin": ["c98f5e", "b47a4a"], "hair": ["2a2428", "3a2820"]},
	"dark": {"f": ["Grace", "Zola", "Ada"], "m": ["Samuel", "Kofi", "Marcus"], "skin": ["95623e", "7a4e32"], "hair": ["2a2226", "35262a"]},
}
const SKIN := ["f8d2a2", "f5c890", "eab880", "dca26a"]
const WEATHERED := ["dca26a", "cf9458", "c08448"] ## out in the fields and at the market all day
const HAIR := ["2f2b33", "37292a", "463229"]
const GREY := ["d4d6da", "aeb0b6", "ececea"]
const DYED := ["d8432e", "f08ab0", "4a8fd8", "d9a03a", "9a6fc0", "3fb08a"]
const BRIGHT := ["d8432e", "4a8fd8", "3fb062", "f08a3c", "9a6fc0", "f3efe2", "2f5fa8"]

## Half the width of each row of the head, from the top; the first row is number 4, or 3 for a long one.
const HEADS := {
	"oval": [4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 5, 5, 4, 3], "round": [4, 6, 7, 7, 7, 7, 7, 7, 7, 7, 7, 6, 5, 3], "square": [5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 5],
	"long": [4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 4, 3], "heart": [5, 6, 7, 7, 7, 7, 6, 6, 6, 5, 5, 4, 3, 2]}
const SMALL := {"oval": [3, 3, 3, 3, 3, 2, 1], "round": [3, 4, 4, 4, 4, 3, 2], "square": [3, 3, 3, 3, 3, 3, 2], "long": [2, 3, 3, 3, 3, 3, 1], "heart": [4, 4, 4, 3, 3, 2, 1]}

## Somebody new for this trip and temper, in a shirt of this colour. Returns their face and a name that goes with it.
static func cast(trip: String, temper: String, shirt: Color, seed_: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_)
	var c: Dictionary = CAST[trip if trip != "" else temper]
	var x := r.randf()
	var age: String = AGES[0] if x < c.age[0] else AGES[1] if x < c.age[0] + c.age[1] else AGES[2]
	var sex := "f" if r.randf() < c.f else "m"
	var home := "" if r.randf() >= c.abroad else str(["fair", "fair", "east", "south", "dark"][r.randi() % 5])
	var names: Array = NAMES[sex][age] if home == "" else ABROAD[home][sex]
	return {"name": names[r.randi() % names.size()], "face": "face|%s|%s|%s|%s|%s|%s|%d" % [sex, age, home, trip, temper, shirt.to_html(false), seed_ & 0xffffff]}

## The same person as a portrait for a panel; `mood` 1 is glad, -1 has had enough, 0 is how they set out.
static func big(id: String, mood := 0) -> String:
	return id + "|%d" % mood

## How a ride is going for somebody on the bike, as a mood.
static func mood(p: Dictionary) -> int:
	return -1 if p.cond < 0.45 else 1 if p.cond > 0.7 and p.fun > 0.4 else 0

## The same person in another shirt.
static func dressed(id: String, shirt: Color) -> String:
	var q := id.split("|")
	q[6] = shirt.to_html(false)
	return "|".join(q)

## Whether a name can be theirs.
static func suits(id: String, name_: String) -> bool:
	var q := id.split("|")
	var of := {"f": false, "m": false}
	for sex in NAMES:
		for age in NAMES[sex]:
			of[sex] = of[sex] or name_ in NAMES[sex][age]
	return of[q[1]] or not of.f and not of.m

static func is_face(id: String) -> bool:
	return id.begins_with("face|")

static func _any(r: RandomNumberGenerator, list: Array) -> Variant:
	return list[r.randi() % list.size()]

static func _one_of(r: RandomNumberGenerator, odds: Dictionary, sex: String) -> String:
	var x := r.randf()
	for k: String in odds:
		if ":" in k and not k.begins_with(sex):
			continue
		x -= odds[k]
		if x < 0.0:
			return k.get_slice(":", 1) if ":" in k else k
	return ""

## Every part of a face, from its id.
static func parts(id: String) -> Dictionary:
	var q := id.split("|")
	var r := RandomNumberGenerator.new()
	r.seed = hash("|".join(q.slice(0, 6) + q.slice(7, 8))) # clothes do not make the man
	var trip := q[4]
	var temper := q[5]
	var c: Dictionary = CAST[trip if trip != "" else temper]
	var f := q[1] == "f"
	var old := q[2] == "old"
	var young := q[2] == "young"
	var out := {"f": f, "old": old, "young": young, "temper": temper, "trip": trip, "shirt": Color(q[6]), "mood": int(q[8]) if q.size() > 8 else 0}
	out.head = _any(r, ["oval", "oval", "round", "heart", "long"] if f else ["oval", "round", "square", "square", "long"])
	if old and out.head == "heart":
		out.head = "round"
	var home: Dictionary = ABROAD.get(q[3], {})
	out.skin = Color(_any(r, home.skin if not home.is_empty() else WEATHERED if trip in ["market", "village"] else SKIN))
	var hair: String = _any(r, home.hair if not home.is_empty() else HAIR)
	if old:
		hair = _any(r, GREY)
	out.fuzz = Color(hair) # beards are never dyed
	if young and r.randf() < (0.5 if temper == "thrill" and trip == "" else 0.12) and not trip in ["market", "village", "temple"]:
		hair = _any(r, DYED)
	out.hair = Color(hair)
	if f:
		out.cut = _any(r, ["bun", "perm", "perm", "bob"] if old else ["long", "long", "bob", "tail", "fringe", "twin" if young else "bun", "wavy"])
	else:
		out.cut = _any(r, ["bald", "bald", "receding", "short"] if old else ["short", "side", "curtain", "spiky", "curly", "tall", "buzz"] if young else ["short", "side", "side", "receding", "buzz", "curly", "bald"])
		if temper == "thrill" and trip == "":
			out.cut = _any(r, ["spiky", "tall", "curtain", "mohawk"])
	out.ears = 0 if r.randf() < 0.5 else 1 # small ones, or ones that stick out
	out.brows = _any(r, ["thin", "arched"] if f else ["flat", "thick", "arched"])
	out.look = _any(r, ["lashes", "lashes", "wide", "narrow"] if f and not old else ["dots", "wide", "narrow", "dots"] if not old else ["narrow", "dots", "shut"])
	out.nose = _any(r, ["dot", "dot", "small", "long"] if f else ["small", "long", "wide", "hook"])
	out.beard = ""
	if not f and r.randf() < (0.6 if old else 0.0 if trip == "study" else 0.2 if young else 0.45):
		out.beard = _any(r, ["sage", "sage", "tache", "full"] if old else ["stubble", "goatee"] if young else ["tache", "goatee", "stubble", "full", "stubble"])
	out.lips = f and r.randf() < (0.25 if old else 0.55)
	out.blush = f and young or r.randf() < 0.12
	out.freckles = q[3] == "fair" and r.randf() < 0.35
	out.mole = r.randf() < 0.08
	out.on = _one_of(r, c.head, q[1])
	out.eyes = _one_of(r, c.eyes, q[1])
	if out.eyes == "" and old and r.randf() < 0.4:
		out.eyes = "glasses"
	out.rims = _any(r, ["round", "square"])
	out.neck = _one_of(r, c.neck, q[1])
	out.mask = r.randf() < MASKED.get(trip if trip != "" else temper, 0.04) and out.eyes != "shades"
	out.rings = f and r.randf() < 0.45 or temper == "thrill" and trip == "" and r.randf() < 0.4
	out.tint = Color(_any(r, BRIGHT))
	return out

static func draw(id: String) -> Image:
	var p := parts(id)
	return _portrait(p) if id.count("|") > 7 else _icon(p)

# ------------------------------------------------------------- pixels
## `d` counts outwards from the middle, on both sides at once.
class Pen:
	var img: Image
	var mid: int
	var odd: int
	func _init(w: int, h: int) -> void:
		img = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		mid = w / 2
		odd = w % 2
	func dot(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, c)
	func two(d: int, y: int, c: Color) -> void:
		dot(mid + d, y, c)
		dot(mid - d - 1 + odd, y, c)
	func span(y: int, d0: int, d1: int, c: Color) -> void:
		for d in range(d0, d1 + 1):
			two(d, y, c)
	func at(x: int, y: int) -> Color:
		return img.get_pixel(x, y)

const INK := Color("2a2228")

static func _portrait(p: Dictionary) -> Image:
	var k := Pen.new(WIDE, HIGH)
	var skin: Color = p.skin
	var shade := skin.darkened(0.16).lerp(Color("b0583a"), 0.12)
	var hair: Color = p.hair
	var dark := hair.darkened(0.25)
	var shine := hair.lightened(0.16)
	var rows: Array = HEADS[p.head]
	var top := 18 - rows.size()
	var covered: bool = p.on in ["scarf", "turban"]
	# behind the head
	if not covered:
		match p.cut:
			"long":
				for y in range(5, 21):
					k.span(y, 5, 8 if y < 18 else 7, dark)
			"wavy":
				for y in range(5, 20):
					k.span(y, 5, 8 + (y / 2) % 2, dark)
			"bob", "perm":
				for y in range(4, 15):
					k.span(y, 5, 8 if p.cut == "bob" else 8 + int(y % 3 > 0), dark)
			"tail":
				for y in range(6, 18):
					k.dot(17, y, dark)
					k.dot(18, y, dark)
			"twin":
				for y in range(9, 19):
					k.span(y, 8, 9 if y < 17 else 8, dark)
				k.two(8, 9, p.tint)
	# neck and clothes
	k.span(18, 0, 2, shade)
	k.span(19, 0, 2, shade)
	k.span(19, 3, 6, p.shirt)
	k.span(20, 0, 8, p.shirt)
	k.span(21, 0, 8, p.shirt)
	k.span(20, 0, 1, skin)
	k.span(20, 2, 2, p.shirt.darkened(0.25))
	k.span(21, 0, 0, p.shirt.darkened(0.25))
	# ears, then the head
	var ears: bool = covered or not p.cut in ["long", "wavy", "bob", "perm"]
	var side: int = rows[10 - top]
	if ears and not p.on in ["scarf"]:
		for y in range(10, 13):
			k.two(side, y, skin if y < 12 else shade)
		if p.ears == 1:
			k.two(side + 1, 10, skin)
			k.two(side + 1, 11, shade)
	for i in rows.size():
		k.span(top + i, 0, rows[i] - 1, skin)
		if i > rows.size() - 4:
			k.two(rows[i] - 1, top + i, shade)
	k.span(top + rows.size() - 1, 0, rows[-1] - 1, shade)
	_brows_and_eyes(k, p, shade)
	match p.nose:
		"dot":
			k.dot(10, 13, shade)
		"small":
			k.span(13, 0, 0, shade)
		"long":
			k.dot(10, 11, shade)
			k.dot(10, 12, shade)
			k.span(13, 0, 0, shade)
		"wide":
			k.span(13, 0, 1, shade)
			k.dot(10, 12, shade)
		"hook":
			k.dot(10, 11, shade)
			k.dot(11, 12, shade)
			k.dot(11, 13, shade)
			k.dot(10, 13, shade)
	if p.blush:
		k.span(13, 4, 4, skin.lerp(Color("e8604a"), 0.4))
	if p.freckles:
		k.two(3, 13, shade)
		k.two(5, 13, shade)
	if p.old: # lines beside the nose
		k.two(3, 14, shade)
	if p.mole:
		k.dot(13, 14, INK)
	_mouth(k, p, shade)
	_beard(k, p, rows, top)
	if not covered:
		_hair(k, p, hair, dark, shine, rows, top)
	if p.rings and ears:
		k.two(side, 13, Color("ffd35c"))
	elif p.rings:
		k.two(side, 14, Color("ffd35c"))
	_glasses(k, p, side)
	if p.mask:
		var cloth := Color("bfe0ee") if p.trip == "clinic" or p.tint.b > 0.6 else Color("e9e6df")
		for y in range(13, 17):
			k.span(y, 0, mini(rows[y - top] - 1, 5), cloth if y != 15 else cloth.darkened(0.1))
		k.two(rows[12 - top] - 1, 12, cloth)
	_worn(k, p, rows, top, side, hair)
	_round_the_neck(k, p)
	return k.img

static func _brows_and_eyes(k: Pen, p: Dictionary, shade: Color) -> void:
	var brow: Color = p.hair.darkened(0.2) if not p.old else p.hair.darkened(0.3)
	var worried: bool = p.temper == "careful" and p.mood == 0 or p.mood < 0
	var cross: bool = p.temper == "hurry" and p.mood == 0
	if p.brows == "thick":
		k.span(8, 2, 5, brow)
	else:
		k.span(8, 2, 4, brow)
	if worried: # up in the middle
		k.two(2, 8, p.skin)
		k.two(2, 7, brow)
	elif cross: # down in the middle
		k.two(2, 8, p.skin)
		k.two(2, 9, brow)
	elif p.brows == "arched":
		k.two(3, 7, brow)
		k.two(3, 8, p.skin)
	if p.brows == "thin":
		k.two(4, 8, p.skin)
	if p.mood > 0 and p.look != "wide" or p.look == "shut": # smiling with the eyes too
		k.two(2, 11, INK)
		k.two(3, 10, INK)
		k.two(4, 11, INK)
		return
	match p.look:
		"wide":
			k.span(10, 2, 4, Color.WHITE)
			k.span(11, 2, 4, Color.WHITE)
			k.two(3, 10, INK)
			k.two(3, 11, INK)
		"narrow":
			k.span(10, 2, 4, INK)
			k.two(3, 11, shade)
		"lashes":
			k.span(10, 2, 4, INK)
			k.two(5, 9, INK)
			k.two(3, 11, INK)
			k.two(2, 11, Color.WHITE)
		_:
			k.two(3, 10, INK)
			k.two(3, 11, INK)

static func _mouth(k: Pen, p: Dictionary, shade: Color) -> void:
	var red := Color("c83a44") if p.lips else Color("a8483c").lerp(shade, 0.35)
	var how: String = {"careful": "flat", "hurry": "open", "thrill": "grin", "tourist": "smile"}[p.temper]
	if p.mood > 0:
		how = "grin" if p.young or p.temper == "thrill" else "smile"
	elif p.mood < 0:
		how = "frown"
	match how:
		"smile":
			k.span(16, 0, 1, red)
			k.two(2, 15, red)
		"grin":
			k.span(15, 0, 2, Color.WHITE)
			k.span(16, 0, 1, red)
			k.two(3, 14, red)
		"open":
			k.span(15, 0, 1, Color("6e2226"))
			k.span(16, 0, 1, red)
		"frown":
			k.span(15, 0, 1, red)
			k.two(2, 16, red)
		_:
			k.span(15, 0, 1, red)
			if p.lips:
				k.span(16, 0, 0, red)

static func _beard(k: Pen, p: Dictionary, rows: Array, top: int) -> void:
	var col: Color = p.fuzz.darkened(0.0 if p.old else 0.25)
	match p.beard:
		"tache":
			k.span(14, 0, 2, col)
		"goatee":
			k.span(17, 0, 1, col)
			k.span(16, 2, 2, col)
			k.span(14, 1, 2, col)
		"stubble":
			for y in range(14, top + rows.size()):
				for d in range(0, rows[y - top]):
					if (d + y) % 2 == 0 and (y > 16 or d > 2):
						k.two(d, y, p.skin.lerp(col, 0.45))
		"full":
			for y in range(12, top + rows.size()):
				var w: int = rows[y - top]
				k.span(y, maxi(0, w - 2) if y < 14 else 3, w - 1, col)
			k.span(14, 0, 3, col)
			k.span(17, 0, 3, col)
			k.span(18, 0, 2, col)
		"sage": # long, white and thin
			k.span(14, 1, 2, col)
			for y in range(17, 21):
				k.span(y, 0, 1 if y < 19 else 0, col)

static func _hair(k: Pen, p: Dictionary, hair: Color, dark: Color, shine: Color, rows: Array, top: int) -> void:
	var cap := func(from: int, to: int, extra: int) -> void: # over the skull, from one row to another
		for y in range(from, to + 1):
			k.span(y, 0, clampi((rows[y - top] if y >= top else rows[0] - (top - y)) - 1 + extra, 0, 9), hair)
	var sides := func(to: int) -> void:
		for y in range(5, to + 1):
			k.two(rows[y - top] - 1, y, dark)
	match p.cut:
		"bald":
			for y in range(8, 12):
				k.two(rows[y - top] - 1, y, hair)
				k.two(rows[y - top], y, hair)
			k.dot(7, 5, p.skin.lightened(0.45))
			k.dot(8, 4 if top < 5 else 5, p.skin.lightened(0.45))
		"receding":
			cap.call(3, 4, 0)
			k.span(5, 4, 6, hair)
			for y in range(6, 10):
				k.two(rows[y - top] - 1, y, hair)
		"buzz":
			cap.call(3, 5, 0)
			sides.call(8)
			k.span(6, 3, rows[6 - top] - 1, p.skin.lerp(hair, 0.6))
		"short":
			cap.call(2, 5, 0)
			sides.call(9)
			k.span(6, 2, rows[6 - top] - 1, hair)
			k.dot(7, 3, shine)
			k.dot(8, 3, shine)
		"side":
			cap.call(2, 5, 1)
			sides.call(9)
			for x in range(4, 13):
				k.dot(x, 6, hair)
			for x in range(4, 8):
				k.dot(x, 7, hair)
			for y in range(2, 5):
				k.dot(12, y, dark)
			k.dot(8, 3, shine)
			k.dot(9, 3, shine)
		"curtain":
			cap.call(2, 5, 1)
			sides.call(10)
			k.span(6, 1, 6, hair)
			k.span(7, 3, 6, hair)
			k.span(8, 5, 6, hair)
			k.span(5, 0, 0, dark)
		"spiky":
			cap.call(3, 5, 1)
			sides.call(8)
			for x in range(3, 17, 2):
				k.dot(x, 1 + int(x % 4 == 1), hair)
				k.dot(x, 2, hair)
				k.dot(x, 6, hair)
			k.span(4, 2, 2, shine)
		"tall":
			cap.call(4, 5, 0)
			sides.call(7)
			for y in range(0, 5):
				k.span(y, 0, 5 if y > 0 else 4, hair)
			k.span(1, 1, 3, shine)
		"mohawk":
			for y in range(0, 7):
				k.span(y, 0, 1 if y > 0 else 0, hair)
			k.span(6, 3, 5, p.skin.lerp(dark, 0.4))
			sides.call(8)
		"curly":
			cap.call(3, 5, 1)
			for x in range(3, 17):
				k.dot(x, 1 + int(x % 3 == 0), hair)
				k.dot(x, 2, hair if x % 4 else shine)
				k.dot(x, 6, hair if x % 3 else p.skin)
			k.span(6, 6, 6, hair)
			sides.call(9)
		"long", "wavy":
			cap.call(2, 4, 1)
			k.span(5, 2, 7, hair)
			k.span(6, 4, 7, hair)
			for y in range(7, 17):
				k.span(y, rows[mini(y - top, 6)] - (1 if y < 14 else 0), 7, hair)
			k.span(3, 2, 4, shine)
		"fringe", "twin", "bob":
			cap.call(2, 6, 1)
			for x in range(4, 16):
				k.dot(x, 7, hair if x % 3 else p.skin)
			for y in range(7, 13 if p.cut != "twin" else 10):
				k.span(y, 6, 7, hair)
			k.span(3, 1, 4, shine)
		"tail":
			cap.call(2, 5, 0)
			sides.call(9)
			for x in range(4, 11):
				k.dot(x, 6, hair)
			k.dot(16, 5, p.tint)
			k.dot(17, 5, p.tint)
			k.dot(8, 3, shine)
		"bun":
			cap.call(3, 5, 0)
			sides.call(9)
			k.span(6, 4, 5, hair)
			k.span(0, 0, 1, hair)
			k.span(1, 0, 2, hair)
			k.span(2, 0, 2, dark)
		"perm":
			cap.call(3, 5, 1)
			for y in range(5, 13):
				k.span(y, 6 + y % 2, 8, hair)
			for x in range(3, 17):
				k.dot(x, 1 + x % 2, hair)
				k.dot(x, 2, hair if x % 3 else shine)
				k.dot(x, 6, hair if x % 2 else p.skin)

static func _glasses(k: Pen, p: Dictionary, side: int) -> void:
	match p.eyes:
		"glasses":
			var rim: Color = Color("3a3a44") if p.rims == "square" or p.skin.v < 0.6 else Color("a87a2c")
			k.span(9, 2, 4, rim)
			k.span(12, 2, 4, rim)
			for y in [10, 11]:
				k.two(1, y, rim)
				k.two(5, y, rim)
			if p.rims == "square":
				for y in [9, 12]:
					k.two(1, y, rim)
					k.two(5, y, rim)
			k.span(10, 0, 0, rim)
			k.span(10, 6, side - 1, rim)
		"shades":
			var glass := Color("1d2029")
			k.span(9, 0, side - 1, glass)
			k.span(10, 1, 5, glass)
			k.span(11, 1, 4, glass)
			if p.rims == "round":
				k.span(12, 2, 3, glass)
			k.dot(6, 10, Color("7f8aa8"))
			k.dot(13, 10, Color("7f8aa8"))
		"patch":
			for y in range(9, 13):
				k.span(y, 2, 4, p.skin)
				for x in range(12, 16):
					k.dot(x, y, Color("f6f3ea"))
			k.dot(6, 10, INK)
			k.dot(6, 11, INK)

## Hats and the like, over the hair.
static func _worn(k: Pen, p: Dictionary, rows: Array, top: int, side: int, hair: Color) -> void:
	var tint: Color = p.tint
	var bare := func(to: int) -> void: # no hair sticks out above a hat
		for y in range(0, to + 1):
			for x in WIDE:
				k.dot(x, y, Color.TRANSPARENT)
	match p.on:
		"non_la":
			bare.call(6)
			var straw := Color("ecd9a0")
			for y in range(0, 7):
				k.span(y, 0, mini(9, 1 + roundi(y * 1.45)), straw if y % 2 == 0 else straw.darkened(0.1))
			k.span(7, 6, 9, straw.darkened(0.25))
			for y in range(13, 18): # the band under the chin
				k.two(rows[y - top] - 1 if y - top < rows.size() else 2, y, tint)
		"cap":
			bare.call(4)
			for y in range(2, 6):
				k.span(y, 0, [4, 6, 7, 7][y - 2], tint)
			for x in range(2, 14) if p.temper != "thrill" else range(4, 16):
				k.dot(x, 6, tint.darkened(0.3))
			for x in range(0, 9) if p.temper != "thrill" else range(15, 19):
				k.dot(x, 7 if p.temper != "thrill" else 6, tint.darkened(0.3))
			k.span(3, 0, 1, Color("f6f3ea"))
		"mu_coi":
			bare.call(5)
			var green := Color("5f7046")
			for y in range(1, 6):
				k.span(y, 0, [3, 5, 6, 7, 7][y - 1], green)
			k.span(5, 0, 7, green.darkened(0.25))
			k.span(6, 0, 9, green.lightened(0.08))
			k.span(3, 0, 0, Color("e2472f"))
		"sunhat":
			bare.call(4)
			var straw := Color("e9cf94") if tint.v < 0.95 else Color("f3ead2")
			for y in range(1, 5):
				k.span(y, 0, [4, 5, 6, 6][y - 1], straw)
			k.span(5, 0, 6, tint)
			k.span(6, 0, 9, straw)
			k.span(7, 7, 9, straw.darkened(0.2))
		"helmet": # half a shell in the colours of the company, with a strap
			bare.call(5)
			for y in range(1, 7):
				k.span(y, 0, [4, 6, 7, 7, 7, 7][y - 1], p.shirt)
			k.span(6, 0, 7, p.shirt.darkened(0.3))
			k.span(2, 1, 3, p.shirt.lightened(0.3))
			k.span(4, 0, 0, Color("f6f3ea"))
			for y in range(7, 10):
				k.two(7, y, p.shirt.darkened(0.15))
			for y in range(13, 18):
				k.two(rows[y - top] - 1 if y - top < rows.size() else 2, y, Color("3a3d48"))
		"beanie":
			bare.call(4)
			for y in range(1, 6):
				k.span(y, 0, [3, 5, 6, 7, 7][y - 1], tint)
			for x in range(3, 17):
				k.dot(x, 6, tint.darkened(0.25 if x % 2 else 0.1))
			k.span(0, 0, 0, tint.lightened(0.3))
		"beret":
			bare.call(3)
			for x in range(3, 18):
				k.dot(x, 3, tint)
				k.dot(x, 4, tint)
			for x in range(5, 17):
				k.dot(x, 2, tint)
			k.dot(11, 1, tint.darkened(0.2))
			k.span(5, 0, 6, tint.darkened(0.25))
		"band":
			k.span(6, 0, rows[6 - top] - 1, tint)
			k.span(5, 0, rows[5 - top] - 1, tint)
			k.span(6, 0, 0, tint.lightened(0.4))
		"bandage":
			var gauze := Color("f6f3ea")
			k.span(5, 0, rows[5 - top], gauze)
			k.span(6, 0, rows[6 - top] - 1, gauze.darkened(0.08))
			k.span(4, 0, 3, gauze)
			k.dot(12, 5, Color("e2807a"))
			k.dot(13, 5, Color("d8432e"))
		"turban": # khăn đóng, khăn vấn
			bare.call(3)
			var silk := Color("23304f") if not p.f else Color("7a2f3a") if tint.r > 0.6 else Color("2f4a3f")
			for y in range(2, 7):
				k.span(y, 0, [4, 6, 7, 7, 6][y - 2], silk if y % 2 else silk.lightened(0.14))
			k.span(6, 0, 2, p.skin)
			k.span(6, 3, rows[6 - top] - 1, hair)
		"scarf": # khăn mỏ quạ, tied under the chin
			var cloth := Color("33343f") if p.old else tint.darkened(0.15)
			for y in range(1, 6):
				k.span(y, 0, [3, 5, 7, 7, 7][y - 1], cloth)
			k.span(6, 2, 7, cloth)
			for y in range(7, 18):
				k.span(y, 6 if y < 15 else 5, 7 if y < 16 else 6, cloth)
			k.span(18, 1, 4, cloth.darkened(0.2))
			k.span(4, 1, 5, cloth.lightened(0.12))
		"phones", "headset":
			var shell := tint if p.on == "phones" else Color("3a3d48")
			k.span(1 if p.cut != "tall" else 0, 0, 5, shell)
			k.span(2, 6, 6, shell)
			for y in range(3, 9):
				k.two(7, y, shell)
			if p.on == "phones":
				for y in range(9, 14):
					k.span(y, side, side + 1, shell.darkened(0.15))
			else:
				for y in range(9, 13):
					k.two(side, y, shell)
				k.dot(4, 14, shell)
				k.dot(5, 15, shell)
				k.dot(6, 15, Color("e2472f"))

static func _round_the_neck(k: Pen, p: Dictionary) -> void:
	var tint: Color = p.tint
	match p.neck:
		"tie":
			k.span(20, 0, 2, Color("f6f3ea"))
			k.span(21, 0, 1, Color("f6f3ea"))
			k.span(20, 0, 0, tint if tint.v < 0.93 or tint.s > 0.3 else Color("2f5fa8"))
			k.span(21, 0, 0, (tint if tint.v < 0.93 or tint.s > 0.3 else Color("2f5fa8")).darkened(0.2))
		"badge":
			k.two(3, 19, Color("4a8fd8"))
			k.two(2, 20, Color("4a8fd8"))
			k.two(1, 21, Color("4a8fd8"))
			k.span(21, 0, 0, Color("f6f3ea"))
		"straps":
			for y in range(19, 22):
				k.span(y, 5, 6, tint.darkened(0.3))
		"camera":
			k.two(4, 19, INK)
			k.two(3, 20, INK)
			k.span(20, 0, 2, Color("3a3d48"))
			k.span(21, 0, 2, Color("2a2c34"))
			k.span(21, 0, 0, Color("8fd8ee"))
			k.dot(8, 20, Color("e2472f"))
		"beads":
			for q in [[4, 19], [3, 20], [1, 21]]:
				k.two(q[0], q[1], Color("8a4a24"))
			k.two(2, 20, Color("b06a34"))
			k.two(0, 21, Color("ffd35c"))
		"pillow":
			for y in range(18, 21):
				k.span(y, 3 if y < 20 else 2, 7, tint.lightened(0.15) if y < 20 else tint.darkened(0.1))
		"towel":
			for x in range(3, 17):
				k.dot(x, 20, Color("f6f3ea") if x % 2 else Color("c8504a"))
				k.dot(x, 19, k.at(x, 19) if x > 6 and x < 13 else Color("f6f3ea") if x % 2 == 0 else Color("c8504a"))
		"chain":
			k.two(3, 20, Color("ffd35c"))
			k.two(2, 20, Color("ffd35c"))
			k.span(21, 0, 1, Color("ffd35c"))

## The same person in 11 by 11 pixels: what tells people apart from far off.
static func _icon(p: Dictionary) -> Image:
	var k := Pen.new(11, 11)
	var skin: Color = p.skin
	var shade := skin.darkened(0.2)
	var hair: Color = p.hair.lightened(0.12) if not p.old else p.hair
	var rows: Array = SMALL[p.head]
	var covered: bool = p.on in ["scarf", "turban"]
	if p.cut in ["long", "wavy", "twin", "bob", "perm"] and not covered:
		for y in range(3, 10 if p.cut in ["long", "wavy", "twin"] else 8):
			k.span(y, 4 if p.cut != "twin" or y < 5 else 5, 5 if p.cut in ["wavy", "perm", "twin"] else 4, hair)
		if p.cut in ["long", "bob"] and rows[0] > 3:
			for y in range(3, 8):
				k.two(5, y, hair)
	elif not covered:
		k.two(rows[2] + 1, 6, skin)
	for i in rows.size():
		k.span(3 + i, 0, rows[i], skin)
	k.span(9, 0, rows[-1], shade)
	k.two(2, 5, INK)
	k.two(2, 6, INK)
	if p.mood > 0 or p.temper in ["thrill", "tourist"]:
		k.span(8, 0, 1, Color("b8403c"))
		if p.temper == "thrill":
			k.span(8, 0, 1, Color.WHITE)
	else:
		k.span(8, 0, 0, Color("a8483c"))
	match p.beard:
		"full":
			k.span(7, 3, 3, p.fuzz)
			k.span(9, 0, 2, p.fuzz)
			k.span(8, 2, 3, p.fuzz)
		"sage":
			k.span(9, 0, 1, p.fuzz)
			k.span(10, 0, 0, p.fuzz)
		"tache":
			k.span(7, 0, 1, p.fuzz)
		"goatee":
			k.span(9, 0, 1, p.fuzz)
	if not covered:
		match p.cut:
			"bald":
				k.two(rows[1] + 1 if rows[1] < 4 else 4, 5, hair)
				k.two(rows[1] + 1 if rows[1] < 4 else 4, 4, hair)
			"bun":
				k.span(0, 0, 1, hair)
				k.span(1, 0, 1, hair)
				k.span(2, 0, 3, hair)
				k.span(3, 1, 3, hair)
			"spiky", "mohawk", "tall":
				k.span(2, 0, 3, hair)
				k.span(1, 0, 3 if p.cut == "tall" else 0, hair)
				k.span(0, 0, 2 if p.cut == "tall" else 0, hair)
				if p.cut == "spiky":
					k.two(2, 1, hair)
				k.two(3, 3, hair)
			"receding", "buzz":
				k.span(2, 0, 2, hair)
				k.two(3, 3, hair)
			_:
				k.span(1, 0, 2, hair)
				k.span(2, 0, 4 if p.f else 3, hair)
				k.span(3, 1 if p.cut in ["long", "wavy", "curtain"] else 0, 4 if p.f else 3, hair)
				k.two(4 if p.f else 3, 4, hair)
	match p.eyes:
		"shades":
			k.span(5, 0, 3, Color("1d2029"))
			k.span(6, 1, 2, Color("1d2029"))
		"glasses":
			k.span(4, 1, 3, Color("4a4038"))
			k.two(1, 5, Color("e8f2f6"))
			k.two(3, 5, Color("e8f2f6"))
		"patch":
			k.dot(7, 5, Color.WHITE)
			k.dot(7, 6, Color.WHITE)
	if p.mask:
		k.span(7, 0, rows[4], Color("d5eaf2"))
		k.span(8, 0, rows[5], Color("d5eaf2"))
	var tint: Color = p.tint
	match p.on:
		"non_la", "sunhat", "mu_coi", "cap", "beanie", "beret", "turban", "helmet":
			var col: Color = {"non_la": Color("ecd9a0"), "sunhat": Color("f0dca8"), "mu_coi": Color("6d8050"), "helmet": p.shirt, "turban": Color("7a2f3a") if p.f else Color("2f4270")}.get(p.on, tint)
			for y in 3:
				for x in 11:
					k.dot(x, y, Color.TRANSPARENT)
			if p.on == "non_la":
				k.span(0, 0, 0, col)
				k.span(1, 0, 2, col)
				k.span(2, 0, 4, col)
				k.span(3, 0, 5, col.darkened(0.15))
			else:
				k.span(1, 0, 2, col)
				k.span(2, 0, 3, col)
				k.span(3, 0, 5 if p.on in ["sunhat", "mu_coi"] else 3, col.darkened(0.2))
				if p.on == "sunhat":
					k.span(2, 0, 3, tint)
				elif p.on == "cap":
					for x in range(0, 5):
						k.dot(x if p.temper != "thrill" else 10 - x, 3, col.darkened(0.3))
		"scarf":
			k.span(1, 0, 2, tint.darkened(0.15) if not p.old else Color("4a4c5c"))
			k.span(2, 0, 4, tint.darkened(0.15) if not p.old else Color("4a4c5c"))
			for y in range(3, 9):
				k.two(4, y, tint.darkened(0.15) if not p.old else Color("4a4c5c"))
		"band", "bandage":
			k.span(3, 0, 3, tint if p.on == "band" else Color("f6f3ea"))
		"phones":
			k.span(0, 0, 2, tint)
			k.two(3, 1, tint)
			for y in range(4, 7):
				k.two(5 if rows[1] > 3 or p.f else 4, y, tint)
	return k.img
