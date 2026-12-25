class_name Items
extends RefCounted
## Read-only access to data/items.json. Ids never change; names are only what the player reads.

## Item id to the first-person model that shows it.
const VIEW: Dictionary = {"ironhorn": "ironhorn", "swiftlet": "swiftlet", "bulkhead": "bulkhead", "heron": "heron", "tern": "tern", "kelp_knife": "knife", "squall": "grenade", "fogbank": "smoke", "whiteout": "flash", "parrot": "decoy"}

static var _weapons: Dictionary = {}
static var helmet_share: float = 0.5

static func weapon(id: String) -> Dictionary:
	if _weapons.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
		helmet_share = data["helmet"]["damage_share"]
		for w: Dictionary in data["weapons"]:
			_weapons[w["id"]] = w
	return _weapons[id]

static func is_gun(w: Dictionary) -> bool:
	return w.has("rpm")

static func is_automatic(w: Dictionary) -> bool:
	return w["class"] in ["Rifle", "SMG", "LMG", "Machine pistol"]

static func picture(id: String) -> Texture2D:
	return load("res://assets/items/%s.png" % id)
