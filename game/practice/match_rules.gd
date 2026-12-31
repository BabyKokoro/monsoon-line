class_name MatchRules
extends RefCounted
## What kind of game is played. This one is training: no end, everybody comes back, and a choice from the inventory is in the hands at once.
## Another mode is another class that builds on this one. Practice asks it and does not know which one it has.

var scene: Practice
## When a choice from the inventory reaches the hands: "now" in training, "life" in Deathmatch and Team Deathmatch, "round" in Bomb.
var swap_when: String = "now"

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
	var nav: BotNav = scene.squad.nav
	player.position = Vector3(-17.0, 0.1, -4.6) if scene.squad.end_of(scene.weapons.team) > 0.0 else nav.place(nav.nearest(Vector3(17.0, 0.0, -4.6))) + Vector3.UP * 0.1
	player.heading = 88.0 * scene.squad.end_of(scene.weapons.team)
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
	scene.spare()
	for t: PracticeTarget in scene.targets:
		if t.fights and not t.frozen and t.down < 0.0:
			t.position = scene.squad.birthplace(t.team)
			t.rotation.y = PI * 0.5 * scene.squad.end_of(t.team)
			t.brain.reborn()
			t.spare()

func tick(delta: float) -> void:
	scene.score.seconds += delta
