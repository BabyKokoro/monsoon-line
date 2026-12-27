class_name People
extends RefCounted
## Who the fighters are. Everything here is invented; no real unit and no real person is meant.

const PARTS: Array[String] = ["Head", "Uniform", "Trousers", "Boots", "Gloves", "Belt", "Holster", "Knee pads", "Vest", "Badges", "Rank band", "Scarf", "Mask", "Helmet", "Headset", "Goggles"]   # the order of tools/blender/export_people.py
const WHO: Dictionary = {
	"reef": {"name": "Reid Hollis", "side": "Counter Terrorist", "unit": "Reef Strike Regiment", "born": "Darwin, Australia",
		"story": "Grew up on his father's fishing boat, where he learned that a saltwater crocodile shows itself only when it is too late. The regiment works the same way: it takes back ships, harbours and platforms from the water.", "vest": "Plate carrier"},
	"ember": {"name": "Wei Zhentao", "side": "Terrorist", "unit": "Ember Syndicate", "born": "A port city on the coast of China",
		"story": "Loaded freight by night until he knew every lock of the harbour. The Syndicate, a smuggling ring that serves no country, gave him a crew and a price list. The scar is from the first man who did not want to pay.", "vest": "Chest rig"},
}
