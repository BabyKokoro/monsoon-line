class_name People
extends RefCounted
## Every fighter of the game. All of them are invented; no real unit and no real person is meant.
## Characters differ only in looks and story: same size, same speed, same health.
## The starters belong to everybody from the first day, new players and living bots alike. The others will come from the Shop.

const PARTS: Array[String] = ["Head", "Uniform", "Trousers", "Boots", "Gloves", "Belt", "Holster", "Knee pads", "Vest", "Badges", "Rank band", "Scarf", "Mask", "Helmet", "Headset", "Goggles"]   # the order of tools/blender/export_people.py
const SIDES: Dictionary = {"reef": "Counter Terrorist", "ember": "Terrorist"}
## voice: who speaks for them over the radio (tools/audio/build_voices.py). A woman gets the voice of a woman.
const ALL: Dictionary = {
	"elias_marlow": {"voice": "george", "starter": true, "skin": "74492f", "iris": ["2e1a0b", "4f2f13"], "team": "reef", "folder": "res://assets/starters/", "name": "Elias Marlow", "unit": "Reef Strike Regiment", "born": "Broome, Australia", "badge": "res://assets/badge_reef.png", "vest": "Plate carrier", "mask": "Balaclava",
		"story": "Dived for pearls before he was old enough to drive, and learned to work by touch in water where nobody sees a hand. The regiment gave him the mines. He goes in first, and he is still counting on his fingers when he comes out."},
	"luo_tieshan": {"voice": "onyx", "starter": true, "skin": "b07e58", "iris": ["2a180e", "4a2b14"], "team": "ember", "folder": "res://assets/starters/", "name": "Luo Tieshan", "unit": "Ember Syndicate", "born": "a ship breaking town on the coast of China", "badge": "res://assets/badge_ember.png", "vest": "Chest rig", "mask": "Balaclava",
		"story": "Took dead ships apart with a cutting torch until the yard stopped paying. The Syndicate had doors that needed opening. He wore the balaclava against the smoke of the steel, and never got used to going without it."},
	"reid_hollis": {"voice": "lewis", "skin": "c08a6c", "goggles": true, "iris": ["55686b", "7d7048"], "team": "reef", "folder": "res://assets/", "name": "Reid Hollis", "unit": "Reef Strike Regiment", "born": "Darwin, Australia", "badge": "res://assets/badge_reef.png", "vest": "Plate carrier",
		"story": "Grew up on his father's fishing boat, where he learned that a saltwater crocodile shows itself only when it is too late. The regiment works the same way: it takes back ships, harbours and platforms from the water."},
	"wei_zhentao": {"voice": "fenrir", "skin": "bd8d66", "iris": ["35200f", "5a3516"], "team": "ember", "folder": "res://assets/", "name": "Wei Zhentao", "unit": "Ember Syndicate", "born": "a port city on the coast of China", "badge": "res://assets/badge_ember.png", "vest": "Chest rig",
		"story": "Loaded freight by night until he knew every lock of the harbour. The Syndicate, a smuggling ring that serves no country, gave him a crew and a price list. The scar is from the first man who did not want to pay."},
}
const FILE: String = "user://people.cfg"
const BEFORE: Dictionary = {"reef_balaclava": "elias_marlow", "ember_balaclava": "luo_tieshan"}   # names from before they had a name

static var side: String = "reef"              # the side the player is on
static var chosen: Dictionary = {"reef": "elias_marlow", "ember": "luo_tieshan"}   # who the player is on each side
static var mine: String:                      # and who he is now
	get:
		return chosen[side]
static var walking: Array[String] = []        # who else is seen in training

## The characters that this version of the game may use.
static func open(team: String = "") -> Array[String]:
	var out: Array[String] = []
	for id: String in ALL:
		if (team.is_empty() or ALL[id]["team"] == team) and (Trial.on() or not (ALL[id]["folder"] as String).contains("trial")):
			out.append(id)
	return out

## The character of one side that a new player and a new bot begin with.
static func starter(team: String) -> String:
	for id: String in ALL:
		if ALL[id]["team"] == team and ALL[id].get("starter", false):
			return id
	return ""

static func ready(which: String = side) -> void:
	side = which
	var file: ConfigFile = ConfigFile.new()
	var known: bool = file.load(FILE) == OK
	for team: String in SIDES:
		var who: String = str(file.get_value("training", "mine" if team == "reef" else "mine_" + team, starter(team))) if known else starter(team)
		who = BEFORE.get(who, who)
		chosen[team] = who if open(team).has(who) else starter(team)
	walking.clear()
	for id: String in (file.get_value("training", "walking", []) if known else open()):
		id = BEFORE.get(id, id)
		if open().has(id) and not walking.has(id):
			walking.append(id)
	for team: String in SIDES:
		if not walking.any(func(id: String) -> bool: return ALL[id]["team"] == team):
			walking.append(open(team)[0])

static func keep() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("training", "mine", chosen["reef"])
	file.set_value("training", "mine_ember", chosen["ember"])
	file.set_value("training", "walking", walking)
	file.save(FILE)

## Everyone of one side who walks around in training.
static func cast(team: String) -> Array[String]:
	return walking.filter(func(id: String) -> bool: return ALL[id]["team"] == team)

static func model(id: String, distant: bool = false) -> PackedScene:
	return load("%schar_%s%s.glb" % [ALL[id]["folder"], ALL[id]["team"], "_far" if distant else ""])

## Who a model belongs to: every folder has one of each side.
static func of(folder: String, team: String) -> Dictionary:
	for id: String in ALL:
		if ALL[id]["folder"] == folder and ALL[id]["team"] == team:
			return ALL[id]
	return {}

## The cloth on the player's own arms.
static func sleeves(id: String) -> String:
	return ALL[id]["folder"] + ("hands_colour.png" if ALL[id]["team"] == "reef" else "hands_ember_colour.png")
