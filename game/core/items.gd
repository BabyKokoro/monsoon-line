class_name Items
extends RefCounted
## Read-only access to data/items.json. Ids never change; names are only what the player reads.

## Item id to the first-person model that shows it.
const VIEW: Dictionary = {"ironhorn": "ironhorn", "swiftlet": "swiftlet", "bulkhead": "bulkhead", "heron": "heron", "tern": "tern", "kelp_knife": "knife", "squall": "grenade", "fogbank": "smoke", "whiteout": "flash", "parrot": "decoy", "c4": "charge"}

static var _weapons: Dictionary = {}
static var helmet_share: float = 0.5
static var _move: Dictionary = {}
static var _bots: Dictionary = {}
static var _tempers: Dictionary = {}
static var _rules: Dictionary = {}

static func weapon(id: String) -> Dictionary:
	if _weapons.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
		helmet_share = data["helmet"]["damage_share"]
		_move = data["move"]
		_bots = data["bots"]
		_tempers = data["tempers"]
		_rules = data["rules"]
		for w: Dictionary in data["weapons"]:
			_weapons[w["id"]] = w
	return _weapons[id]

## How fast everybody moves: run, walk, crouch, sideways, aiming, loud_from.
static func pace(what: String) -> float:
	if _weapons.is_empty():
		weapon("ironhorn")
	return _move[what]

## How good bots of this level are: easy, normal or hard.
static func skill(level: String) -> Dictionary:
	if _weapons.is_empty():
		weapon("ironhorn")
	return _bots[level]

## respawn and safe, in seconds.
static func rule(what: String) -> float:
	if _weapons.is_empty():
		weapon("ironhorn")
	return _rules[what]

## What kind of person a bot is: rusher, flanker, anchor or support.
static func temper(kind: String) -> Dictionary:
	if _weapons.is_empty():
		weapon("ironhorn")
	return _tempers[kind]

static func is_gun(w: Dictionary) -> bool:
	return w.has("rpm")

static func is_automatic(w: Dictionary) -> bool:
	return w["class"] in ["Rifle", "SMG", "LMG", "Machine pistol"]

static func picture(id: String) -> Texture2D:
	return load("res://assets/items/%s.png" % id)
