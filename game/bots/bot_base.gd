class_name BotBase
extends RefCounted
## The mind of a fighter is built in layers, one file for each task: BotBase, BotFeet, BotSenses, BotAim, BotHands, BotThrows, BotPlan, BotDuel, Bot.
## Each layer uses the ones below it and never one above. This one holds who he is, what he carries, and small questions about it.

enum Doing {MOVE, FIGHT, COVER, HUNT, HOLD, THROW, FLEE, TAKE, WATCH}

const CROUCH: float = 0.44       # metres the knees give way: the eyes are then as high as those of the player
const CHEST: float = 1.25
const MAINS: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron"]
## Metres at which each kind of gun is at its best.
const BEST: Dictionary = {"Shotgun": 4.5, "SMG": 9.0, "Rifle": 14.0, "Sniper": 28.0, "Pistol": 8.0, "Knife": 1.0}

var body: PracticeTarget
var squad: BotSquad
var temper: Dictionary
var data: Dictionary
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# what it knows
var known: Dictionary = {}       # number -> {at, sure, since, needs, visible, chest, last, told}

# what it does
var doing: Doing = Doing.MOVE
var crouched: bool = false
var landed: int = 0
var rounds: int = 0
var spare: int = 0
var fixed: String = ""           # always this gun, for the tests
var row_kills: int = 0           # kills in this life
var record: Dictionary = {}      # gun -> lives and kills with it, the latest counting most
var main: String = ""            # the big gun, in the hands or not
var bag: Dictionary = {}         # gun -> rounds and spare rounds, of those that are not in the hands
var _since: float = 0.0          # seconds in what it does now
var _for: float = 0.0            # and how long it means to go on
var _look_way: float = 0.0

# aim
var yaw: float = 0.0

## No side has a sniper or a shotgun by rule. Everybody takes what suits him and what has worked for him lately, and a little of what the
## team lacks. Whoever knows better learns quicker.
func _choose_main() -> String:
	if not fixed.is_empty():
		return fixed
	if not body.fights:
		return "ironhorn" if body.team == "ember" else "swiftlet"
	var best: String = MAINS[0]
	var most: float = -1e9
	for id: String in MAINS:
		var value: float = worth(id) + rng.randf() * (0.75 - 0.45 * wits())
		for b: Bot in squad.bots:
			if b != self and b.body.team == body.team and b.main == id and b.body.fights:
				value -= 0.22
		if value > most:
			most = value
			best = id
	return best

## Kills that this one expects from a life with this gun.
func worth(id: String) -> float:
	var r: Array = record.get(id, [0.0, 0.0])
	return ((1.45 if id == temper["likes"] else 0.95) * 2.0 + float(r[1])) / (2.0 + float(r[0]))

func scored(with: String) -> void:
	row_kills += 1
	if MAINS.has(with):
		var r: Array = record.get_or_add(with, [0.0, 0.0])
		r[1] = float(r[1]) + 1.0

## This life is over: what was the gun worth?
func fell() -> void:
	for id: String in record:
		record[id] = [float(record[id][0]) * 0.86, float(record[id][1]) * 0.86]
	var r: Array = record.get_or_add(main, [0.0, 0.0])
	r[0] = float(r[0]) + 1.0
	row_kills = 0

func near() -> float:
	return lerpf(float(BEST[Items.weapon(main)["class"]]), float(temper["near"]), 0.3)

func _is(kind: String) -> bool:
	return data["class"] == kind

## Metres to a place, with a floor in between counting extra.
func _far_to(at: Vector3) -> float:
	return Vector2(body.global_position.x - at.x, body.global_position.z - at.z).length() + (7.0 if absf(at.y - body.global_position.y) > 1.5 else 0.0)

func wits() -> float:
	return skill()["wits"]

## How often he does what long practice teaches, see BOTS in data/build_items.py.
func craft() -> float:
	return skill()["craft"]

func has_gun() -> bool:
	return data.has("rpm")

func left_in(id: String) -> Array:
	return [rounds, spare] if id == body.weapon_id else bag.get(id, [0, 0])

func skill() -> Dictionary:
	return Items.skill(squad.level)

func eyes() -> Vector3:
	return body.eye_now()

## Straight ahead for him. With a gun at the shoulder the body itself stands turned to the right of that.
func heading() -> float:
	return body.rotation.y + body.arms.turned()

## The way the face looks, level with the ground.
func gaze_way() -> Vector3:
	var a: float = yaw if body.arms.aim > 0.3 else heading() + _look_way
	return Vector3(sin(a), 0.0, cos(a))

static func way_of(a: float, up: float) -> Vector3:
	return Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))

func sees(n: int) -> bool:
	return known.has(n) and known[n]["visible"]

func has_scope() -> bool:
	return data["class"] == "Sniper"

func crouch_by() -> float:
	return CROUCH if crouched else 0.0

func _do(what: Doing, seconds: float) -> void:
	if what != doing:
		_since = 0.0
	doing = what
	_for = seconds

func _nearest_mate() -> Vector3:
	var best: Vector3 = Vector3.INF
	var close: float = 1e9
	for t: PracticeTarget in squad.scene.targets:
		if t != body and t.team == body.team and t.down < 0.0 and t.position.distance_to(body.position) < close:
			close = t.position.distance_to(body.position)
			best = t.position
	return best

## Can he see a man's chest at that place from where his eyes are now?
func _eye_line(feet: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes(), feet + Vector3.UP * CHEST)).is_empty()

func _free_line(height: float, feet: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(body.global_position + Vector3.UP * height, feet + Vector3.UP * CHEST)).is_empty()
