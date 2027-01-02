class_name BotPlays
extends RefCounted
## Grenades of a team as one thing: who has thrown what where, so that nobody throws a second one on top of it without a reason, and throws that
## belong together. Somebody calls one out, everybody who can takes a part in it, all know when the flash goes off, and then they go in together.
## Nobody waits for his turn: two who have nothing to do with each other may throw at the same moment.

const SMOKE: String = "fogbank"
const FLASH: String = "whiteout"
const EYES_BACK: float = 0.4      # seconds: a flash also dazzles the one behind whom it goes off, a little. They go in when they see again
const BOMB: String = "squall"
const LEAVES: float = BotArms.RELEASE     # seconds from the decision until the grenade is out of the hand

var squad: BotSquad
var made: Dictionary = {}        # kind of play -> how often, for the tests
var _thrown: Array[Dictionary] = []   # {team, what, at, when, play}
var _count: int = 0

func _init(group: BotSquad) -> void:
	squad = group

func forget() -> void:
	_thrown.clear()

func tick() -> void:
	while not _thrown.is_empty() and squad.clock - float(_thrown[0]["when"]) > 14.0:
		_thrown.pop_front()

## Would this one be wasted, because a mate has just done the same?
func is_free(team: String, what: String, at: Vector3, play: int = 0) -> bool:
	for t: Dictionary in _thrown:
		if t["team"] != team or t["what"] != what or (play > 0 and t["play"] == play):
			continue
		var far: float = (t["at"] as Vector3).distance_to(at)
		var ago: float = absf(squad.clock - float(t["when"]))
		if what == SMOKE and far < 9.0 and ago < 12.0 or what == FLASH and far < 14.0 and ago < 2.5 or what == BOMB and far < 7.0 and ago < 2.8 or what == "parrot" and far < 16.0 and ago < 8.0:
			return false
	return true

func note(team: String, what: String, at: Vector3, play: int = 0, when: float = squad.clock) -> void:
	_thrown.append({"team": team, "what": what, "at": at, "when": when, "play": play})

## Somebody wants to get at people who are probably at that place. Who is near enough to help, and with what? Returns false when it is his alone.
func call_out(by: Bot, place: Vector3) -> bool:
	var all: Array[Bot] = []
	for b: Bot in squad.bots:
		var far: float = b.body.global_position.distance_to(place)
		if b.body.team == by.body.team and b.body.fights and not b.body.frozen and b.body.down < 0.0 and b.blind <= 0.0 and b.order.is_empty() and squad.clock > b.goes_in and not b.sees(b._target) and b.doing not in [Bot.Doing.THROW, Bot.Doing.FLEE] and b.has_gun() and far < 27.0 and far > 6.0:
			all.append(b)
	if all.size() < 2 or not all.has(by):
		return false
	all.erase(by)
	all.sort_custom(func(a: Bot, b: Bot) -> bool: return a.body.global_position.distance_squared_to(place) < b.body.global_position.distance_squared_to(place))
	all.push_front(by)
	all = all.slice(0, 4)
	var to: Dictionary = {}         # who -> where his goes
	var smoke: Bot = _who(all, SMOKE, place, null, to)
	var flash: Bot = _who(all, FLASH, place, smoke, to)
	var drop: Dictionary = {}       # the same for an M67, which the one with the flash or the smoke may have as well
	var bombs: Array[Bot] = []
	for b: Bot in all:
		if b.grenades.has(BOMB) and bombs.size() < 3:
			var goal: Vector3 = b.goal_for(BOMB, place)
			if goal.is_finite():
				drop[b] = goal
				bombs.append(b)
	var second: Bot = null          # with an M67 while another one throws the flash
	for b: Bot in bombs:
		if b != flash and second == null:
			second = b
	var ways: Array[String] = []
	if smoke and flash:
		ways.append_array(["smoke and flash", "smoke and flash"])
	if bombs.size() >= 2 and _apart(bombs[0], bombs[1], place) > 0.5:
		ways.append_array(["from two sides", "from two sides"])
	if flash and second:
		ways.append_array(["flash and bomb", "flash and bomb"])
	if bombs.size() >= 2:
		ways.append("one after the other")
	if flash:
		ways.append("flash and in")
	if ways.is_empty():
		return false
	var what: String = ways[by.rng.randi() % ways.size()]
	_count += 1
	made[what] = int(made.get(what, 0)) + 1
	var fuse: float = Thrown.fuse_of(FLASH)
	var boom: float = Thrown.fuse_of(BOMB)
	var go: float = LEAVES + 1.0
	var parts: Dictionary = {}     # who -> [what, where, seconds from now]
	match what:
		"smoke and flash":
			parts[smoke] = [SMOKE, to[smoke], 0.0]
			parts[flash] = [FLASH, to[flash], 1.5]
			go = 1.5 + LEAVES + fuse + EYES_BACK
		"from two sides":
			for b: Bot in bombs.slice(0, 3):
				parts[b] = [BOMB, drop[b] + ((b.body.global_position - place) * Vector3(1, 0, 1)).normalized() * 0.8, 0.0]   # each on his own side
			go = LEAVES + boom
		"flash and bomb":
			parts[flash] = [FLASH, to[flash], 0.0]
			parts[second] = [BOMB, drop[second], fuse * 0.55]
			go = fuse * 0.55 + LEAVES + boom
		"one after the other":
			for i: int in mini(3, bombs.size()):
				parts[bombs[i]] = [BOMB, drop[bombs[i]] + Vector3(by.rng.randf_range(-1.0, 1.0), 0, by.rng.randf_range(-1.0, 1.0)), 1.1 * i]
				go = 1.1 * i + LEAVES + boom
		"flash and in":
			parts[flash] = [FLASH, to[flash], 0.0]
			go = LEAVES + fuse + EYES_BACK
	for b: Bot in all:
		var part: Array = parts.get(b, ["", place, 0.0])
		b.order = {"what": part[0], "at": part[1], "when": squad.clock + float(part[2]), "go": squad.clock + go + 0.05, "place": place, "play": _count, "kind": what}
		b._think = 0.0
	return true

func _who(all: Array[Bot], what: String, place: Vector3, not_him: Bot, to: Dictionary) -> Bot:
	for b: Bot in all:
		if b == not_him or not b.grenades.has(what):
			continue
		var goal: Vector3 = b.goal_for(what, place) if what != SMOKE else _before_them(b, place)
		if goal.is_finite():
			to[b] = goal
			return b
	return null

## Smoke goes some steps in front of them, so that they cannot see who comes.
func _before_them(b: Bot, place: Vector3) -> Vector3:
	var from: Vector3 = b.body.global_position
	var far: float = from.distance_to(place)
	return b.goal_for(SMOKE, from.lerp(place, (far - 5.0) / far)) if far > 12.5 else Vector3.INF

## From how different sides two of them come at a place, in radians.
func _apart(a: Bot, b: Bot, place: Vector3) -> float:
	return ((a.body.global_position - place) * Vector3(1, 0, 1)).angle_to((b.body.global_position - place) * Vector3(1, 0, 1))
