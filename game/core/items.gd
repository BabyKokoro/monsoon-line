class_name Items
extends RefCounted
## Read-only access to data/items.json.

static var _weapons: Dictionary = {}

static func weapon(id: String) -> Dictionary:
	if _weapons.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
		for w: Dictionary in data["weapons"]:
			_weapons[w["id"]] = w
	return _weapons[id]

static func is_automatic(w: Dictionary) -> bool:
	return w["class"] in ["Rifle", "SMG", "LMG", "Machine pistol"]
