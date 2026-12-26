class_name Touch
## Whether the game is played with fingers, and the words that go with it.

const MODES := ["auto", "on", "off"]
static var mode := 0                  ## one of MODES, from the settings
static var seen := false              ## a finger has touched the screen since a key was last pressed

static var sideways := false          ## the game lies on its side however the phone is held (web only)

## Lays the game on its side, or lets it follow the phone. The page does the turning, see export_presets.cfg.
static func lay(side: bool) -> void:
	sideways = side
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.hanoiSideways && window.hanoiSideways(%s)" % ("true" if side else "false"))

static func phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

static func on() -> bool:
	return mode == 1 or mode == 0 and (seen or phone())

const SWAPS := [["Point at a parcel, or at a", "Tap a parcel, or a"], ["Tab: plan a route", "Map: plan a route"], ["R: turn it on", "Turn it on: pause"],
	["Press F at the door to sleep.", "Tap the button at the door."], ["Stop and press F to let them help.", "Stop, then tap the button."],
	["Wheel: ", "Drag: "], ["wheel ", "drag "], ["Click", "Tap"], ["click", "tap"]]
static var _keys: RegEx = null
static var _said := {}

## A line without the keys it names, when there are no keys.
static func words(s: String) -> String:
	if not on():
		return s
	if _said.has(s):
		return _said[s]
	if _keys == null:
		_keys = RegEx.create_from_string("\\s*\\[(F|G|X|Tab|Esc)\\]\\s*")
	var out := _keys.sub(s, "", true)
	for q in SWAPS:
		out = out.replace(q[0], q[1])
	if _said.size() > 500:
		_said.clear()
	_said[s] = out
	return out
