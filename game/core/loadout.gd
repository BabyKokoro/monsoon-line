class_name Loadout
extends RefCounted
## What the player carries: one item for each slot. A change counts once it is confirmed.

const FILE: String = "user://loadout.cfg"
## Slot key, title, and what can be chosen in this build. Shop items join the list once they have a model.
const SLOTS: Array[Array] = [
	["main", "Main weapon", ["ironhorn", "swiftlet", "bulkhead", "heron"]],
	["second", "Secondary weapon", ["tern"]],
	["knife", "Knife", ["kelp_knife"]],
	["grenade", "Grenade", ["squall"]],
	["utility", "Utility", ["fogbank", "whiteout", "parrot"]],
]

static var chosen: Dictionary = {}

static func ready() -> void:
	var file: ConfigFile = ConfigFile.new()
	var known: bool = file.load(FILE) == OK
	for s: Array in SLOTS:
		var id: String = str(file.get_value("carry", s[0], s[2][0])) if known else s[2][0]
		chosen[s[0]] = id if s[2].has(id) else s[2][0]

static func step(slot: int, by: int) -> void:
	var s: Array = SLOTS[slot]
	var i: int = (s[2] as Array).find(chosen[s[0]])
	chosen[s[0]] = s[2][posmod(i + by, s[2].size())]

## Keeps the choice for the next visit as well.
static func store() -> void:
	var file: ConfigFile = ConfigFile.new()
	for key: String in chosen:
		file.set_value("carry", key, chosen[key])
	file.save(FILE)

## Item ids in slot order, ready to be handed to the player.
static func carried() -> Array[String]:
	var list: Array[String] = []
	for s: Array in SLOTS:
		list.append(chosen[s[0]])
	return list
