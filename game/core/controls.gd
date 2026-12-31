class_name Controls
extends RefCounted
## Key and mouse bindings the player can change. Stored in user://controls.cfg.

const FILE: String = "user://controls.cfg"
const ACTIONS: Array[Array] = [
	["forward", "Move forward", "K87"], ["back", "Move back", "K83"], ["left", "Move left", "K65"], ["right", "Move right", "K68"],
	["jump", "Jump", "K32"], ["crouch", "Crouch", "K4194326"], ["walk", "Walk quietly", "K4194325"],
	["fire", "Fire", "M1"], ["aim", "Aim", "M2"], ["reload", "Reload", "K82"], ["inspect", "Inspect weapon", "K4194328"], ["last", "Previous weapon", "K81"], ["drop", "Drop weapon", "K71"], ["take", "Pick up weapon", "K69"],
	["slot1", "Main weapon", "K49"], ["slot2", "Secondary weapon", "K50"], ["slot3", "Knife", "K51"], ["slot4", "Grenade", "K52"], ["slot5", "Utility", "K53"], ["slot6", "C4", "K54"],
	["inventory", "Inventory", "K84"], ["scores", "Score board", "K4194306"], ["zoom_in", "Minimap closer", "K61"], ["zoom_out", "Minimap wider", "K45"],
	["ghost", "Ghost mode (trial version)", "K78"],
]

## A second key for the same thing, as long as nothing else has it. In a browser tab Ctrl is dangerous: Ctrl+W closes the tab.
const ALSO: Dictionary = {"crouch": "K67"}

static var _bound: Dictionary = {}

## The keys that this version of the game uses.
static func shown() -> Array[Array]:
	return ACTIONS.filter(func(a: Array) -> bool: return a[0] != "ghost" or Trial.on())

static func ready() -> void:
	reset(false)
	var file: ConfigFile = ConfigFile.new()
	if file.load(FILE) == OK:
		for a: Array in ACTIONS:
			var code: String = str(file.get_value("keys", a[0], a[2]))
			if code.length() > 1 and code[0] in ["K", "M"] and code.substr(1).is_valid_int():
				_bound[a[0]] = code

static func reset(store: bool = true) -> void:
	for a: Array in ACTIONS:
		_bound[a[0]] = a[2]
	if store:
		_store()

static func code_of(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event
		return "K%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton:
		return "M%d" % (event as InputEventMouseButton).button_index
	return ""

static func matches(event: InputEvent, action: String) -> bool:
	var code: String = code_of(event)
	return not code.is_empty() and (code == _bound.get(action, "") or code == second(action))

## The second key of an action, or nothing.
static func second(action: String) -> String:
	var code: String = ALSO.get(action, "")
	return "" if _bound.values().has(code) else code

static func held(action: String) -> bool:
	return _down(_bound.get(action, "")) or _down(second(action))

static func _down(code: String) -> bool:
	if code.is_empty():
		return false
	var number: int = code.substr(1).to_int()
	return Input.is_physical_key_pressed(number as Key) if code[0] == "K" else Input.is_mouse_button_pressed(number as MouseButton)

## Gives the key to this action. If another action had it, the two swap.
static func bind(action: String, code: String) -> void:
	var before: String = _bound.get(action, "")
	for other: String in _bound:
		if other != action and _bound[other] == code:
			_bound[other] = before
	_bound[action] = code
	_store()

static func label(action: String) -> String:
	var code: String = _bound.get(action, "")
	if code.is_empty():
		return "Not set"
	var number: int = code.substr(1).to_int()
	if code[0] == "M":
		return {1: "Left mouse", 2: "Right mouse", 3: "Middle mouse", 8: "Mouse 4", 9: "Mouse 5"}.get(number, "Mouse %d" % number)
	return {KEY_EQUAL: "+ =", KEY_MINUS: "-"}.get(number, OS.get_keycode_string(number as Key))

## Both keys, for the list in the menu.
static func both(action: String) -> String:
	var more: String = second(action)
	return label(action) + ("" if more.is_empty() else " or " + OS.get_keycode_string(more.substr(1).to_int() as Key))

static func _store() -> void:
	var file: ConfigFile = ConfigFile.new()
	for a: String in _bound:
		file.set_value("keys", a, _bound[a])
	file.save(FILE)
