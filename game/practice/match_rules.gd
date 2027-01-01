class_name MatchRules
extends RefCounted
## What kind of game is played. This one is training: no end, everybody comes back, and a choice from the inventory is in the hands at once.
## Another mode is another class that builds on this one. Practice asks it and does not know which one it has.

var scene: Practice
## When a choice from the inventory reaches the hands: "now" in training, "life" in Deathmatch and Team Deathmatch, "round" in Bomb.
var swap_when: String = "now"

## Training is open: ghost mode with all its views, through the eyes of both sides, with what a fighter means to do, what he knows and the way he
## takes. A real mode sets this to false: then one only looks through the eyes of mates, without any of that.
var training: bool = true

func _init(practice: Practice) -> void:
	scene = practice

## The name over the clock.
func title() -> String:
	return "TRAINING"

## Seconds until somebody who went down is back.
func respawn_after() -> float:
	return Items.rule("respawn")

## Where a new life of the player begins, and which way he looks.
func place_player(player: Player) -> void:
	player.position = scene.squad.birthplace(scene.weapons.team) + Vector3.UP * 0.1
	var out: Vector3 = BotSquad.way_out(player.position)
	player.heading = rad_to_deg(atan2(out.x, -out.z))
	player.elevation = 0.0

## Behind the menu: the yard, and not the wall of the base.
func place_for_menu(player: Player) -> void:
	player.position = Vector3(-17.0, 0.1, -4.6) if BotSquad.end_of(scene.weapons.team) > 0.0 else scene.squad.nav.place(scene.squad.nav.nearest(Vector3(17.0, 0.0, -4.6))) + Vector3.UP * 0.1
	player.heading = 88.0 * BotSquad.end_of(scene.weapons.team)
	player.elevation = 0.0

## What was chosen, and the C4 as the sixth thing. There is only one: while it lies somewhere the bag has none.
func kit() -> Array[String]:
	var list: Array[String] = Loadout.carried()
	list.append("c4")
	return list

## How many people the menu asked for: Terrorists against the player, and friends.
func sizes() -> Vector2i:
	return Vector2i(clampi(Menu.stored("enemies", 5), 1, 5), clampi(Menu.stored("friends", 4), 0, 4))

## Both sides begin at their own end of the map.
func line_up() -> void:
	scene.squad.forget_player()
	scene.squad.begin()
	scene.spare()
	for t: PracticeTarget in scene.targets:
		t.fresh = Hud.BADGE_STAYS   # also for those who only stand or walk
		if t.fights and not t.frozen and t.down < 0.0:
			t.position = scene.squad.birthplace(t.team)
			t.face(atan2(BotSquad.way_out(t.position).x, BotSquad.way_out(t.position).z))
			t.brain.reborn()
			t.spare()

## What counts for a side now, for the bots. bold: 0 waits for them, 1 runs at them. places: where it pays to be besides where the others are,
## each {at, worth, why}. In training only kills count. Bomb will name the two sites here, and for the Terrorists the C4 on the ground, for the
## Counter Terrorists the C4 that ticks.
func orders(team: String) -> Dictionary:
	var ours: int = 0
	var theirs: int = 0
	for p: Dictionary in scene.score.people:
		if p["team"] == team:
			ours += int(p["kills"])
		else:
			theirs += int(p["kills"])
	return {"bold": boldness(ours - theirs, INF), "places": []}

## Behind, they take more risks, and most of all when time runs out. Ahead near the end they let the others come. lead: kills more than the
## others. left: seconds, INF when there is no end.
static func boldness(lead: int, left: float) -> float:
	var hurry: float = 1.0 - clampf(left / 150.0, 0.0, 1.0)
	return clampf(0.60 - clampf(lead * 0.02, -0.15, 0.15) - clampf(lead * 0.10, -1.0, 1.0) * 0.35 * hurry, 0.1, 1.0)

## May the player leave his own body now? In training whenever he lives. A real mode says so itself, for whoever has gone down.
func may_haunt() -> bool:
	return training and scene.away < 0.0

## Through whose eyes one may look.
func hosts() -> Array[Bot]:
	return scene.squad.bots.filter(func(b: Bot) -> bool: return training or b.body.team == scene.weapons.team)

func tick(delta: float) -> void:
	scene.score.seconds += delta
