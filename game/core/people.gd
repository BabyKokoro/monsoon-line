class_name People
extends RefCounted
## Every fighter of the game. All of them are invented; no real unit and no real person is meant.
## Characters differ only in looks and story: same size, same speed, same health.

const PARTS: Array[String] = ["Head", "Uniform", "Trousers", "Boots", "Gloves", "Belt", "Holster", "Knee pads", "Vest", "Badges", "Rank band", "Scarf", "Mask", "Helmet", "Headset", "Goggles"]   # the order of tools/blender/export_people.py
const SIDES: Dictionary = {"reef": "Counter Terrorist", "ember": "Terrorist"}
const ALL: Dictionary = {
	"reid_hollis": {"team": "reef", "folder": "res://assets/", "name": "Reid Hollis", "unit": "Reef Strike Regiment", "born": "Darwin, Australia", "badge": "res://assets/badge_reef.png", "vest": "Plate carrier",
		"story": "Grew up on his father's fishing boat, where he learned that a saltwater crocodile shows itself only when it is too late. The regiment works the same way: it takes back ships, harbours and platforms from the water."},
	"wei_zhentao": {"team": "ember", "folder": "res://assets/", "name": "Wei Zhentao", "unit": "Ember Syndicate", "born": "a port city on the coast of China", "badge": "res://assets/badge_ember.png", "vest": "Chest rig",
		"story": "Loaded freight by night until he knew every lock of the harbour. The Syndicate, a smuggling ring that serves no country, gave him a crew and a price list. The scar is from the first man who did not want to pay."},
	"reef_balaclava": {"team": "reef", "folder": "res://trial/people/", "name": "Green Balaclava", "unit": "First character", "born": "", "badge": "", "vest": "Plate carrier",
		"story": "One of the two characters that everyone will own from the start. Name, story and sharper details come in the next update."},
	"ember_balaclava": {"team": "ember", "folder": "res://trial/people/", "name": "Red Balaclava", "unit": "First character", "born": "", "badge": "", "vest": "Chest rig",
		"story": "One of the two characters that everyone will own from the start. Name, story and sharper details come in the next update."},
}
const FILE: String = "user://people.cfg"

static var mine: String = "reid_hollis"       # who the player is
static var walking: Array[String] = []        # who else is seen in training

## The characters that this version of the game may use.
static func open(team: String = "") -> Array[String]:
	var out: Array[String] = []
	for id: String in ALL:
		if (team.is_empty() or ALL[id]["team"] == team) and (Trial.on() or not (ALL[id]["folder"] as String).contains("trial")):
			out.append(id)
	return out

static func ready() -> void:
	var file: ConfigFile = ConfigFile.new()
	var known: bool = file.load(FILE) == OK
	mine = str(file.get_value("training", "mine", "reid_hollis")) if known else "reid_hollis"
	if not open("reef").has(mine):
		mine = "reid_hollis"
	walking.clear()
	for id: String in (file.get_value("training", "walking", []) if known else open()):
		if open().has(id):
			walking.append(id)
	for team: String in SIDES:
		if not walking.any(func(id: String) -> bool: return ALL[id]["team"] == team):
			walking.append(open(team)[0])

static func keep() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("training", "mine", mine)
	file.set_value("training", "walking", walking)
	file.save(FILE)

## Everyone of one side who walks around in training.
static func cast(team: String) -> Array[String]:
	return walking.filter(func(id: String) -> bool: return ALL[id]["team"] == team)

static func model(id: String, distant: bool = false) -> PackedScene:
	return load("%schar_%s%s.glb" % [ALL[id]["folder"], ALL[id]["team"], "_far" if distant else ""])

## The cloth on the player's own arms.
static func sleeves(id: String) -> String:
	return "res://trial/people/hands_colour.png" if id == "reef_balaclava" else "res://assets/hands_colour.png"
