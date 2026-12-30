class_name Bot
extends RefCounted
## The mind of one fighter. It keeps what it has seen and heard, decides ten times a second what to do, and moves the aim like a hand does.
## The rules are in docs/AI_Behavior.md. All it knows about others comes in through saw(), heard(), told() and saw_fire().

enum Doing {PATROL, FIGHT, COVER, HUNT, HOLD, THROW, FLEE, TAKE, WATCH}
const THINK: float = 0.1
const CROUCH: float = 0.44       # metres the knees give way
const FADE: float = 11.0         # seconds until a sure memory is gone
const CHEST: float = 1.25
const DRAW: float = 0.46         # seconds to change what is in the hands, as for the player
const SECOND: String = "tern"
const KNIFE: String = "kelp_knife"
const MAINS: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron"]
## Metres at which each kind of gun is at its best.
const BEST: Dictionary = {"Shotgun": 4.5, "SMG": 9.0, "Rifle": 14.0, "Sniper": 28.0, "Pistol": 8.0, "Knife": 1.0}
const TURN_AWAY: float = 0.55    # seconds before a flash goes off in which the face turns away
const SLASH: float = 0.52
const STAB: float = 0.62

var body: PracticeTarget
var squad: BotSquad
var temper: Dictionary
var data: Dictionary
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# what it knows
var known: Dictionary = {}       # number -> {at, sure, since, needs, visible, chest, last, told}
var rumours: Array[Dictionary] = []   # {at, sure}
var blind: float = 0.0

# what it does
var doing: Doing = Doing.PATROL
var wish: Vector3 = Vector3.ZERO
var crouched: bool = false
var astray: bool = false         # off the route, on the way back to it
var landed: int = 0
var fired: int = 0
var rounds: int = 0
var spare: int = 0
var grenades: Array[String] = []
var fixed: String = ""           # always this gun, for the tests
var row_kills: int = 0           # kills in this life
var record: Dictionary = {}      # gun -> lives and kills with it, the latest counting most
var _post: Dictionary = {}       # the place a marksman watches from: {at, spots}
var _watch_at: Vector3 = Vector3.INF
var _watch_next: float = 0.0
var _posts_left: Array = []      # places it has just been to
var _rush: float = 0.0
var _fool_side: Vector3 = Vector3.ZERO   # where his decoy lies, seen from the enemy
var _roams: float = 0.0          # until then he goes looking instead of waiting in a corner
var _hidden: bool = false        # out of the line for as long as the bolt takes
var _back: Vector3 = Vector3.INF
var main: String = ""            # the big gun, in the hands or not
var bag: Dictionary = {}         # gun -> rounds and spare rounds, of those that are not in the hands
var _drawing: float = 0.0
var _slash: float = -1.0         # seconds since the knife began to move
var _slash_done: bool = false
var _stab: bool = false
var _rest: float = 0.0
var _gun: Pickup = null          # the gun on the ground it is on its way to
var _took: bool = false          # one better gun in a life is enough
var _open_until: float = -1.0    # until when somebody near is known to be loading
var _haunts: Array[Vector3] = [] # where enemies have fired from, the last ones
var _hurry: float = 0.0          # seconds in which it runs, because somebody called
var _watch: float = 0.0          # the way to look while waiting for nobody in particular
var _clock: float = 0.0
var _think: float = 0.0
var _since: float = 0.0          # seconds in what it does now
var _for: float = 0.0            # and how long it means to go on
var _way: PackedVector3Array = []
var _step: int = 0
var _pace: float = 0.0
var _target: int = -1
var _spot: Vector3 = Vector3.INF      # the place of interest: where the enemy is, was, or may be
var _low_cover: bool = false
var _duck: bool = false          # sinks down when blinded, once there
var _hurt_at: float = -99.0
var _covered_at: float = -99.0
var _covers_asked: float = -99.0
var _lane: String = ""
var _mile: float = 0.0
var _going: float = 1.0
var _look_way: float = 0.0
var _glimpsed: float = -9.0
var _ground_until: float = 0.0   # until then this part of the map is his
var _guards: bool = false        # he keeps watch from a good place for a while, whatever gun he has
var _side: float = 1.0
var _side_left: float = 0.0
var _stuck: float = 0.0
var _mark: Vector3 = Vector3.ZERO

# aim
var yaw: float = 0.0
var pitch: float = 0.0
var recoil: Vector2 = Vector2.ZERO   # degrees, as for the player
var _turning: Vector2 = Vector2.ZERO
var _off: Vector2 = Vector2.ZERO
var _off_to: Vector2 = Vector2.ZERO
var _off_left: float = 0.0
var _on_target: float = 0.0
var _track: Vector3 = Vector3.ZERO
var _run: Vector3 = Vector3.ZERO     # how the target moves, as far as the eye has understood it
var _head: bool = false
var _heat: float = 0.0
var _burst: int = 0              # shots left in this burst
var _in_a_row: int = 0
var _pause: float = 0.0
var _since_shot: float = 9.0
var _loading: float = 0.0
var _load_time: float = 1.0

# throwing
var _throw_speed: Vector3 = Vector3.ZERO
var _thrown: bool = false
var _look_off: float = 0.0       # seconds to keep the eyes away from a flash
var _look_off_from: Vector3 = Vector3.ZERO
var _own_flash: float = -1.0     # seconds until the own flash goes off, then it goes in
var _fled: int = 0               # the flash it is already running from

func _init(who: PracticeTarget, group: BotSquad, kind: String) -> void:
	body = who
	squad = group
	temper = Items.temper(kind)
	rng.seed = hash(who.nickname)
	_think = rng.randf() * THINK
	_arm()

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

func has_gun() -> bool:
	return data.has("rpm")

func left_in(id: String) -> Array:
	return [rounds, spare] if id == body.weapon_id else bag.get(id, [0, 0])

func skill() -> Dictionary:
	return Items.skill(squad.level)

func _arm() -> void:
	main = _choose_main()
	bag = {KNIFE: [0, 0]}
	for id: String in [main, SECOND]:
		bag[id] = [int(Items.weapon(id)["magazine"]), int(Items.weapon(id)["reserve"])]
	if body.weapon_id != main:
		body.hold(main)
	data = Items.weapon(main)
	rounds = bag[main][0]
	spare = bag[main][1]
	_loading = 0.0
	_drawing = 0.0
	_slash = -1.0
	_gun = null
	_took = false
	_open_until = -1.0
	grenades = []
	if rng.randf() < 0.35 + float(temper["throws"]) * 0.6:
		grenades.append("squall")
	if rng.randf() < 0.45 + float(temper["throws"]) * 0.5:
		# The bold ones like to dazzle, the careful ones like to hide.
		var dice: float = rng.randf() + 0.35 * (0.5 - float(temper["care"]))
		grenades.append("fogbank" if dice < 0.36 else ("parrot" if dice < 0.62 else "whiteout"))

## Back in the game after a fall, or switched on: a clean head.
func reborn() -> void:
	known.clear()
	rumours.clear()
	blind = 0.0
	_look_off = 0.0
	_own_flash = -1.0
	_covered_at = -99.0
	_covers_asked = -99.0
	recoil = Vector2.ZERO
	_heat = 0.0
	_burst = 0
	_pause = 0.0
	_since_shot = 9.0
	_rest = 0.0
	crouched = false
	wish = Vector3.ZERO
	yaw = body.rotation.y
	pitch = 0.0
	_turning = Vector2.ZERO
	_target = -1
	_way = []
	_lane = ""
	_hurt_at = -99.0
	astray = false
	_post = {}
	_watch_at = Vector3.INF
	_rush = 0.0
	_roams = 0.0
	_guards = false
	_ground_until = 0.0
	_glimpsed = -9.0
	_look_way = 0.0
	_hidden = false
	_arm()
	_do(Doing.PATROL, 0.0)

## The brain has been switched off away from the route.
func dismiss() -> void:
	_drawing = 0.0
	main = _choose_main()
	bag[main] = left_in(main) if bag.has(main) or body.weapon_id == main else [int(Items.weapon(main)["magazine"]), int(Items.weapon(main)["reserve"])]
	_switch(main)
	_drawing = 0.0
	_slash = -1.0
	body.arms.slashing = -1.0
	known.clear()
	rumours.clear()
	blind = 0.0
	_look_off = 0.0
	crouched = false
	body.arms.want_aim = false
	body.arms.loading = -1.0
	_loading = 0.0
	_burst = 0
	_do(Doing.PATROL, 0.0)
	_way = []
	astray = Vector2(body.position.x - body.point_at(body.progress).x, body.position.z - body.point_at(body.progress).z).length() > 0.6 or body.sink > 0.0

# ---------- senses ----------
func eyes() -> Vector3:
	return body.global_position + Vector3.UP * body.eye_height()

## The way the face looks, level with the ground.
func gaze_way() -> Vector3:
	var a: float = yaw if body.arms.aim > 0.3 else body.rotation.y + _look_way
	return Vector3(sin(a), 0.0, cos(a))

static func way_of(a: float, up: float) -> Vector3:
	return Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))

func sees(n: int) -> bool:
	return known.has(n) and known[n]["visible"]

func saw(n: int, chest: bool, far: float, ahead: float) -> void:
	var m: Dictionary = known.get_or_add(n, {"at": Vector3.INF, "sure": 0.0, "since": -1.0, "needs": 0.0, "visible": false, "chest": true, "last": -99.0, "told": -99.0})
	m["chest"] = chest
	if m["since"] < 0.0:
		m["since"] = _clock
		# At the edge of the eye, or far away, it takes longer to be sure. Whoever was expected there is known sooner.
		var needs: float = float(skill()["reaction"]) * rng.randf_range(0.88, 1.18) * (1.0 + 0.8 * (1.0 - smoothstep(0.6, 0.95, ahead)) + far / 90.0)
		if m["sure"] > 0.3 and m["at"].distance_to(squad.feet(n)) < 6.0:
			needs *= 0.6
		if _is("Sniper") and body.arms.aim > 0.9:
			needs *= 0.6 if ahead > 0.985 else (1.5 if ahead < 0.9 else 1.0)   # the scope shows little, but that at once
		m["needs"] = needs
	if not m["visible"] and _clock - float(m["since"]) >= float(m["needs"]):
		m["visible"] = true
	if m["visible"]:
		m["at"] = squad.feet(n)
		m["sure"] = 1.0
		m["last"] = _clock
		if _clock - float(m["told"]) > 1.6:
			m["told"] = _clock
			squad.report(self, n, m["at"])

func has_scope() -> bool:
	return data["class"] == "Sniper"

func may_glimpse() -> bool:
	return _clock - _glimpsed > 0.7

func glimpse(at: Vector3) -> void:
	_glimpsed = _clock
	_suspect(at + Vector3(rng.randfn(0.0, 0.7), 0.0, rng.randfn(0.0, 0.7)), 0.7)

func not_seen(n: int) -> void:
	if not known.has(n):
		return
	var m: Dictionary = known[n]
	m["since"] = -1.0
	if m["visible"]:
		m["visible"] = false
		# Whoever ran out of sight has gone on a little.
		if squad.alive(n):
			m["at"] = m["at"] + (squad.speed_of(n) * Vector3(1, 0, 1)).limit_length(4.0) * 0.35

func heard(at: Vector3, far: float, by: int, kind: String) -> void:
	# Whoever is loading cannot shoot: the clever ones know what that is worth.
	if kind == "reload" and rng.randf() < 0.25 + 0.75 * wits():
		_open_until = _clock + 2.2
	if sees(by):
		return
	var wrong: float = 0.7 + far * 0.10
	var guess: Vector3 = at + Vector3(rng.randfn(0.0, wrong), 0.0, rng.randfn(0.0, wrong))
	_suspect(guess, 0.75 if kind == "shot" else 0.55)

func saw_fire(at: Vector3) -> void:
	# The direction is clear, the distance is a guess.
	var to: Vector3 = at - eyes()
	_suspect(eyes() + to * rng.randf_range(0.85, 1.15), 0.8)
	_haunts.append(squad.nav.settle(at))
	if _haunts.size() > 5:
		_haunts.pop_front()

func told(n: int, at: Vector3) -> void:
	if sees(n):
		return
	var m: Dictionary = known.get_or_add(n, {"at": at, "sure": 0.0, "since": -1.0, "needs": 0.0, "visible": false, "chest": true, "last": -99.0, "told": -99.0})
	if m["sure"] < 0.9:
		m["at"] = at
		m["sure"] = 0.7

func _suspect(at: Vector3, sure: float) -> void:
	at = squad.nav.settle(at)
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(at) < 6.0:
			r["at"] = (r["at"] as Vector3).lerp(at, 0.5)
			r["sure"] = maxf(r["sure"], sure)
			return
	rumours.append({"at": at, "sure": sure})
	if rumours.size() > 3:
		rumours.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sure"] > b["sure"])
		rumours.pop_back()

## A mate needs help: no more waiting and watching.
func called(at: Vector3) -> void:
	_suspect(at, 0.95)
	if doing in [Doing.HOLD, Doing.PATROL, Doing.HUNT, Doing.WATCH]:
		_do(Doing.HUNT, 0.0)
		_way = []
		_think = 0.0
	_hurry = 5.0

func forget(n: int) -> void:
	if known.has(n):
		var at: Vector3 = known[n]["at"]
		known.erase(n)
		if at.is_finite():
			rumours = rumours.filter(func(r: Dictionary) -> bool: return (r["at"] as Vector3).distance_to(at) > 5.0)
	if _target == n:
		_target = -1

func struck(dir: Vector3, _amount: float) -> void:
	_hurt_at = _clock
	if _target < 0 or not sees(_target):
		_suspect(body.global_position - Vector3(dir.x, 0, dir.z).normalized() * rng.randf_range(7.0, 14.0), 0.85)
		_think = 0.0

func blinded(seconds: float) -> void:
	if blind <= 0.0:
		_duck = rng.randf() < 0.5
	blind = maxf(blind, seconds)
	for n: int in known:
		not_seen(n)
	_burst = 0
	_think = 0.0
	# From memory to the next cover, and sometimes to the wrong side of it.
	var from: Vector3 = _spot if _spot.is_finite() else body.global_position + gaze_way() * 8.0
	if doing != Doing.THROW and not _go_behind(from, float(skill()["error"]) * 0.16):
		_walk_to(body.global_position - gaze_way() * 3.0 + Vector3(rng.randfn(0.0, 1.2), 0, rng.randfn(0.0, 1.2)))
		_do(Doing.COVER, seconds)
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.blind <= 0.0 and b.body.global_position.distance_to(body.global_position) < 14.0:
			b._suspect(from, 0.6)

# ---------- every frame ----------
func tick(delta: float) -> void:
	_clock += delta
	_since += delta
	blind = maxf(0.0, blind - delta)
	_look_off = maxf(0.0, _look_off - delta)
	_rush = maxf(0.0, _rush - delta)
	if _own_flash >= 0.0:
		_own_flash -= delta
		if _own_flash < 0.0 and blind <= 0.0:
			_way = []            # it has gone off: in, while they see nothing
			_do(Doing.HUNT, 0.0)
			_hurry = 3.0
	# Who walks about looks to both sides, and keeps an eye on where somebody might be.
	var sweep: float = (0.95 if body.velocity.length() > 0.5 else 0.55) * sin(_clock * 1.7 + body.number)
	if _spot.is_finite() and _far_to(_spot) < 26.0:
		var to: Vector3 = _spot - body.global_position
		sweep = clampf(angle_difference(body.rotation.y, atan2(to.x, to.z)), -1.3, 1.3) + sweep * 0.35
	_look_way = lerpf(_look_way, sweep, 1.0 - exp(-delta * 7.0))
	_since_shot += delta
	if not squad.awake or not body.fights:
		if not known.is_empty() or not rumours.is_empty():
			known.clear()
			rumours.clear()
	for n: int in known:
		if not known[n]["visible"]:
			known[n]["sure"] = maxf(0.0, float(known[n]["sure"]) - delta / FADE)
	for r: Dictionary in rumours:
		r["sure"] = float(r["sure"]) - delta / FADE
	rumours = rumours.filter(func(r: Dictionary) -> bool: return r["sure"] > 0.05)
	_drawing = maxf(0.0, _drawing - delta)
	_rest = maxf(0.0, _rest - delta)
	_hurry = maxf(0.0, _hurry - delta)
	_load(delta)
	_think -= delta
	if _think <= 0.0:
		_think = THINK * rng.randf_range(0.85, 1.15)
		_decide()
	_walk(delta)
	_throwing()
	var left: float = delta
	while left > 0.0:
		_point(minf(left, 1.0 / 60.0))
		left -= 1.0 / 60.0
	if has_gun():
		_shoot(delta)
	else:
		_cut(delta)
	body.arms.pitch = pitch
	body.look_at_point = _track + Vector3.UP * 0.2 if sees(_target) else Vector3.INF
	if not body.look_at_point.is_finite() and body.fights and squad.awake and body.arms.aim < 0.3 and blind <= 0.0 and _look_off <= 0.0:
		body.look_at_point = eyes() + gaze_way() * 7.0   # the head shows where he looks

func crouch_by() -> float:
	return CROUCH if crouched else 0.0

## Where the gun (or, with the gun down, the body) turns to.
func facing() -> float:
	if body.arms.aim > 0.05 or body.arms.want_aim or doing == Doing.THROW or (not has_gun() and sees(_target)):
		return yaw
	if _look_off > 0.0:
		return atan2(body.global_position.x - _look_off_from.x, body.global_position.z - _look_off_from.z)
	if wish.length() > 0.3:
		return atan2(wish.x, wish.z)
	return body.rotation.y

# ---------- decisions ----------
func _do(what: Doing, seconds: float) -> void:
	if what != doing:
		_since = 0.0
	doing = what
	_for = seconds

## Who matters most: whoever is in sight and near, or else the memory that is most worth a look.
func _choose() -> void:
	var best: float = 1e9
	var here: Vector3 = body.global_position
	var now: int = -1
	_spot = Vector3.INF
	for n: int in known:
		var m: Dictionary = known[n]
		if not squad.alive(n) or not (m["at"] as Vector3).is_finite():
			continue
		var far: float = here.distance_to(m["at"])
		var score: float = far * (0.75 if n == _target else 1.0) if m["visible"] else 100.0 + far - 60.0 * float(m["sure"])
		if not m["visible"] and m["sure"] < 0.12:
			continue
		if score < best:
			best = score
			now = n
			_spot = m["at"]
	for r: Dictionary in rumours:
		var far: float = here.distance_to(r["at"])
		var score: float = 108.0 + far - 60.0 * float(r["sure"])
		if score < best and r["sure"] > 0.15 and (far < 26.0 or temper["patience"] < 0.5):
			best = score
			now = -1
			_spot = r["at"]
	if now != _target:
		_on_target = 0.0
	_target = now

func _decide() -> void:
	if not body.fights:
		_go_home()
		return
	_choose()
	var seen: bool = sees(_target)
	if doing == Doing.THROW:
		if body.arms.throwing >= 0.0:
			return
		_do(Doing.HUNT, 3.0)
	var bomb: Thrown = squad.danger(self) if squad.awake else null
	if bomb and doing != Doing.FLEE and _clock - _covered_at > 0.1 and bomb.life > 0.35 + float(skill()["reaction"]):
		if _run_from(bomb.global_position):
			return
	if doing == Doing.FLEE and _since < _for:
		body.arms.want_aim = false
		return
	if blind <= 0.0 and squad.awake:
		var bright: Thrown = squad.flash_near(self)
		if bright and bright.life > 0.20 + float(skill()["reaction"]):
			# The feet go at once, behind something. The face turns away only for the moment of the flash itself.
			if _fled != bright.get_instance_id():
				_fled = bright.get_instance_id()
				_away_from(bright.global_position)
			var rest: float = bright.fuse - bright.life
			if _look_off <= 0.0 and rest < TURN_AWAY and rng.randf() < 0.80 + 0.20 * wits():
				_look_off = maxf(0.05, rest + 0.06)
				_look_off_from = bright.global_position
				_burst = 0
	if _look_off > 0.0:
		body.arms.want_aim = false
		return
	if blind > 0.0:
		body.arms.want_aim = false
		if _arrived():
			crouched = _low_cover or _duck
		return
	var in_reach: bool = seen and _is("Shotgun") and rounds > 0 and _loading <= 0.0 and _far_to(_spot) < 9.5   # nobody turns his back on somebody he can hit now
	if doing == Doing.COVER and _arrived() and not seen and body.health < 45.0 and _spot.is_finite() and rng.randf() < 0.25 * wits() and _smoke_out(_spot):
		return
	if doing == Doing.COVER and _since < _for and not (seen and _arrived() and _loading <= 0.0) and not in_reach:
		_in_cover(seen)
		return
	if seen:
		_fight()
		return
	if _wants_gun():
		return
	# Whoever goes somewhere drops it for an enemy who may be near. What is far away has to wait: somebody else is there, and the map is to be held.
	var here: bool = doing == Doing.WATCH and not _post.is_empty() and _far_to(_post["at"]) < 1.0
	if (Items.weapon(main)["class"] in ["Sniper", "Shotgun"] or _guards) and not body.frozen and (here or not _urgent()) and _watch_over():
		return
	if not _spot.is_finite() or (not _urgent() and not body.frozen):
		if doing == Doing.HOLD and _since < _for:
			_stand_watch()
			return
		_patrol()
		return
	# Something is there, but not to be seen.
	_back_to_main()
	if has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * 0.45 and spare > 0:
		_reload()
	if _clock < _open_until and body.global_position.distance_to(_spot) < 14.0:
		# Now, before the magazine is in.
		_hunt()
		_pace = Player.RUN
		return
	if _may_throw():
		return
	if doing == Doing.HOLD and _since < _for:
		_stand_watch()
		return
	if _is("Shotgun") and doing == Doing.COVER and _far_to(_spot) < 22.0:
		_do(Doing.HOLD, rng.randf_range(2.5, 5.0))   # behind the corner, until they come
		_stand_watch()
		return
	if _is("Sniper") and doing != Doing.HOLD and doing != Doing.HUNT and rng.randf() < 0.75:
		_do(Doing.HOLD, rng.randf_range(1.5, 3.0))   # the long gun up, and let them come
		_stand_watch()
		return
	if doing == Doing.FIGHT and rng.randf() < float(temper["patience"]) or doing == Doing.COVER and rng.randf() < 0.5:
		_do(Doing.HOLD, rng.randf_range(0.8, 1.6) + 2.4 * float(temper["patience"]))
		_stand_watch()
		return
	_hunt()

## Is there somebody to deal with now, before anything else?
func _urgent() -> bool:
	if not _spot.is_finite():
		return false
	if _hurry > 0.0 or _clock - _hurt_at < 2.0 or _clock < _open_until:
		return true
	var far: float = _far_to(_spot) + (7.0 if absf(_spot.y - body.global_position.y) > 2.0 else 0.0)
	return far < 24.0 - 8.0 * float(temper["patience"])

func _stand_watch() -> void:
	_way = []
	crouched = crouched or (_since < 0.2 and rng.randf() < 0.25)
	body.arms.want_aim = _loading <= 0.0 and has_gun()

func _fight() -> void:
	var m: Dictionary = known[_target]
	var far: float = body.global_position.distance_to(m["at"])
	if doing != Doing.FIGHT:
		_do(Doing.FIGHT, 0.0)
		_way = []
		_side_left = 0.0
		if rng.randf() < 0.5:
			_side = -_side
	body.arms.want_aim = _loading <= 0.0 and has_gun()
	if _choose_weapon(m, far):
		return
	var hurt: bool = _clock - _hurt_at < 1.2 and body.health < 30.0 + 45.0 * float(temper["care"])
	if (_loading > 0.0 or (has_gun() and rounds <= 0) or hurt) and _clock - _covers_asked > 1.0 and not body.frozen:
		if _go_behind(m["at"], 0.0):
			return
	if has_gun() and rounds <= 0 and _loading <= 0.0:
		_reload()
	if body.frozen:
		return
	if _is("Shotgun") and _close_in(m["at"], far):
		return
	if _is("Sniper") and far > 9.0 and _duck_away(m["at"]):
		return
	# They shoot while they step aside, come closer or give way. Few stand still, and nobody for long.
	_side_left -= THINK
	if _side_left > 0.0:
		return
	_side_left = rng.randf_range(0.40, 1.05)
	if _is("Sniper") and far > 9.0:
		_side_left += 1.2   # one good shot, then another place
	var to: Vector3 = ((m["at"] as Vector3) - body.global_position) * Vector3(1, 0, 1)
	to = to.normalized()
	var across: Vector3 = Vector3.UP.cross(to)
	var dice: float = rng.randf()
	crouched = dice > 0.80 and far > 7.0 and _free_line(1.62 - CROUCH, m["at"])
	if crouched or dice > (0.70 if _is("Sniper") else 0.78 + 0.14 * wits()):
		_way = []
		return
	_side = -_side if rng.randf() < 0.65 else _side
	var mate: Vector3 = _nearest_mate()
	if mate.is_finite() and mate.distance_to(body.global_position) < 4.0:
		_side = -1.0 if (mate - body.global_position).dot(across) > 0.0 else 1.0   # away from each other: two in one place are one target
	var near: float = near()
	var go: Vector3 = across * _side * rng.randf_range(1.0, 2.4)
	if far > near * 1.5:
		go += to * rng.randf_range(0.6, 2.4)
	elif far < near * 0.5:
		go -= to * rng.randf_range(0.4, 1.6)
	for way: Vector3 in [go, go - across * 2.0 * go.dot(across)]:
		var at: Vector3 = body.global_position + way
		if squad.nav.free_way(body.global_position, at):
			_way = PackedVector3Array([at])
			_step = 0
			return
	_way = []

func _nearest_mate() -> Vector3:
	var best: Vector3 = Vector3.INF
	var close: float = 1e9
	for t: PracticeTarget in squad.scene.targets:
		if t != body and t.team == body.team and t.down < 0.0 and t.position.distance_to(body.position) < close:
			close = t.position.distance_to(body.position)
			best = t.position
	return best

## A shotgun is worth nothing from afar. Across open ground they do not stand and shoot: they run at the enemy from side to side,
## or get out of sight and let him come. Returns true when that decides about the feet.
func _close_in(at: Vector3, far: float) -> bool:
	if far < 8.0:
		_rush = 0.0
		return false
	body.arms.want_aim = far < 10.0 and _loading <= 0.0
	if _rush <= 0.0:
		# Only when it is a few steps, or when they look elsewhere or cannot shoot.
		var to_me: Vector3 = ((body.global_position - at) * Vector3(1, 0, 1)).normalized()
		var bold: bool = far < 10.5 + 2.5 * (1.0 - float(temper["care"])) or _clock < _open_until or (far < 17.0 and squad.faces(_target).dot(to_me) < 0.3)
		if not bold and _clock - _covers_asked > 0.8 and _go_behind(at, 0.0):
			return true
		_rush = rng.randf_range(0.45, 0.75)
		_side = -_side
		var to: Vector3 = ((at - body.global_position) * Vector3(1, 0, 1)).normalized()
		var step: Vector3 = body.global_position + to * 2.6 + Vector3.UP.cross(to) * _side * 1.5
		_way = PackedVector3Array([step]) if squad.nav.free_way(body.global_position, step) else squad.nav.way(body.global_position, at, true)
		_step = 0
	_pace = Player.RUN
	crouched = false
	return true

## While the bolt is worked nobody has to stand in the open: a step out of the line, and back when the next round is in.
func _duck_away(at: Vector3) -> bool:
	if _since_shot > 0.95:
		if _hidden:
			_hidden = false
			if _back.is_finite():
				_way = PackedVector3Array([_back])
				_step = 0
		return not _way.is_empty()
	if _hidden:
		return true
	_hidden = true
	_back = body.global_position
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for i: int in 8:
		var to: Vector3 = body.global_position + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.5
		if squad.nav.free_way(body.global_position, to) and not space.intersect_ray(Ray.make(at + Vector3.UP * 1.62, to + Vector3.UP * 1.55)).is_empty():
			_way = PackedVector3Array([to])
			_step = 0
			crouched = false
			return true
	crouched = _free_line(1.62 - CROUCH, at) or rng.randf() < 0.5
	return true

func _free_line(height: float, feet: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(body.global_position + Vector3.UP * height, feet + Vector3.UP * CHEST)).is_empty()

func _in_cover(seen: bool) -> void:
	if _arrived():
		crouched = _low_cover
		_back_to_main()
		if has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * 0.7 and spare > 0:
			_reload()
		body.arms.want_aim = _loading <= 0.0 and has_gun()
	else:
		crouched = false
		body.arms.want_aim = seen and _loading <= 0.0 and has_gun()

## To the nearest place where something stands between this one and the danger. wrong: metres that memory may be off by.
func _go_behind(danger: Vector3, wrong: float) -> bool:
	if body.frozen:
		return false
	_covers_asked = _clock
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var tries: int = 0
	for c: Array in squad.nav.covers(body.global_position, danger, 8.0):
		var at: Vector3 = c[0]
		tries += 1
		if tries > 5:
			break
		var height: float = 1.62 - CROUCH + 0.05 if c[1] else 1.66
		if space.intersect_ray(Ray.make(danger + Vector3.UP * 1.62, at + Vector3.UP * height)).is_empty():
			continue
		var line: PackedVector3Array = squad.nav.way(body.global_position, at)
		if line.is_empty() or BotNav.length_of(line, body.global_position) > 13.0:
			continue
		if wrong > 0.0:
			_walk_to(at + Vector3(rng.randfn(0.0, wrong), 0.0, rng.randfn(0.0, wrong)))
		else:
			_way = line
			_step = 0
		_low_cover = c[1]
		_covered_at = _clock
		_do(Doing.COVER, rng.randf_range(1.6, 2.8) + 1.5 * float(temper["patience"]) + _loading)
		_pace = Player.RUN
		return true
	return false

func _run_from(at: Vector3) -> bool:
	if body.frozen:
		return false
	var best: Vector3 = Vector3.INF
	var score: float = body.global_position.distance_to(at) + 1.0
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for i: int in 10:
		var to: Vector3 = body.global_position + Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0)) * 5.0
		if not squad.nav.free_way(body.global_position, to):
			continue
		var s: float = to.distance_to(at)
		if not space.intersect_ray(Ray.make(at + Vector3.UP * 0.2, to + Vector3.UP)).is_empty():
			s += 5.0
		if s > score:
			score = s
			best = to
	if not best.is_finite():
		return false
	_way = PackedVector3Array([best])
	_step = 0
	_pace = Player.RUN
	crouched = false
	_covered_at = _clock
	_do(Doing.FLEE, 1.5)
	return true

func _hunt() -> void:
	var far: float = _far_to(_spot)
	crouched = false
	body.arms.want_aim = far < (17.0 if not _is("Shotgun") else 9.0) and _loading <= 0.0 and has_gun()
	_pace = Player.RUN if far > (15.0 if _hurry <= 0.0 else 8.0) or (_is("Shotgun") and far > 6.0) else Player.WALK
	if body.frozen:
		return
	if doing != Doing.HUNT:
		_do(Doing.HUNT, 0.0)
		_way = []
	# The place can be seen, and nobody is there: that was wrong, or they have left.
	if far < 3.0 or (far < 13.0 and _off_target() < 0.12 and _free_line(1.62, _spot)):
		_doubt(0.45 if far < 3.0 else 0.10)
		if far < 3.0:
			_way = []
			return
	if _way.is_empty() or _way[_way.size() - 1].distance_to(_spot) > 3.0:
		_walk_to(_spot)
		# One in front is enough. The others wait a moment and cover, or come from another side.
		var mate: Vector3 = _nearest_mate()
		var follows: bool = mate.is_finite() and mate.distance_to(body.global_position) < 5.0 and mate.distance_to(_spot) < far
		if far > 10.0 and _hurry <= 0.0 and rng.randf() < (0.35 + 0.5 * wits() if follows else 0.5 * wits()):
			_go_round()
		elif follows and rng.randf() < 0.4:
			_do(Doing.HOLD, rng.randf_range(0.6, 1.3))

func _doubt(by: float) -> void:
	for n: int in known:
		if (known[n]["at"] as Vector3).distance_to(_spot) < 3.0:
			known[n]["sure"] = maxf(0.0, float(known[n]["sure"]) - by)
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(_spot) < 3.0:
			r["sure"] = float(r["sure"]) - by

func _patrol() -> void:
	body.arms.want_aim = false
	crouched = false
	_climb()
	if body.frozen:
		_way = []
		return
	if doing != Doing.PATROL:
		_do(Doing.PATROL, 0.0)
		_way = []
		if _clock > _ground_until or not squad.lanes.has(_lane):
			_lane = ""
		else:
			_mile = _nearest_mile()   # back to what he was doing
			_pace = Player.WALK if rng.randf() < float(temper["quiet"]) else Player.RUN
	_back_to_main()
	if has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * 0.7 and spare > 0:
		_reload()
	if not _way.is_empty():
		return
	var lanes: Dictionary = squad.lanes
	# The patient ones stay a while and watch, the marksman most of all.
	var above: bool = body.global_position.y > 2.8
	if not _lane.is_empty() and doing == Doing.PATROL and rng.randf() < float(temper["patience"]) * 0.45 - 0.12 + (0.40 if above else 0.0):
		_watch = _long_view() if not above else _window_view()
		_do(Doing.HOLD, 2.0 + 4.0 * float(temper["patience"]) * rng.randf())
		return
	# Who remembers from where the others like to shoot looks there again.
	if not _haunts.is_empty() and rng.randf() < 0.3 * wits():
		var place: Vector3 = _haunts.pop_at(rng.randi() % _haunts.size())
		_pace = Player.WALK if body.global_position.distance_to(place) < 14.0 else Player.RUN
		_walk_to(place)
		return
	if _lane.is_empty():
		_claim()
		if _guards:
			return
		_mile = _nearest_mile()
		_going = 1.0 if rng.randf() < 0.5 else -1.0
		if _lane == "loft":
			_going = 1.0 if _mile < squad.lanes[_lane].size() * 0.5 else -1.0   # over it, not away from it
		_pace = Player.WALK if rng.randf() < float(temper["quiet"]) else Player.RUN
	var route: PackedVector3Array = lanes[_lane]
	_mile += _going * rng.randf_range(6.0, 11.0)
	if _mile < 1.0 or _mile > route.size() - 2.0:
		_mile = clampf(_mile, 1.0, route.size() - 2.0)
		_going = -_going
		_claim()
		route = lanes[_lane]
		_mile = 1.0 if _going > 0.0 else route.size() - 2.0
	_walk_to(route[int(_mile)] + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)))

## Nobody storms up a ramp without a thought: the gun comes up and the steps get short, for somebody may be waiting at the top.
func _climb() -> void:
	var ends: bool = not _way.is_empty() and _way[_way.size() - 1].y > 2.8
	var here: Vector3 = body.global_position
	if ends and here.y < 3.0 and absf(here.x) < 13.0 and here.z < -18.5 and has_gun() and _loading <= 0.0:
		body.arms.want_aim = not _is("Sniper")
		_pace = Player.WALK * 1.35
	elif _pace > Player.WALK and _pace < Player.RUN:
		_pace = Player.RUN

## Which part of the map is his for the next while: rather one where no mate is, so that together they hold all of it. The loft is a part like any other.
func _claim() -> void:
	var kind: String = Items.weapon(main)["class"]
	var best: float = -1e9
	for name: String in squad.lanes:
		var value: float = rng.randf() * 1.6
		if name in ["warehouse", "loft"]:
			value += {"Shotgun": 0.7, "SMG": 0.25}.get(kind, 0.0)
		for b: Bot in squad.bots:
			if b != self and b.body.team == body.team and b.body.fights and b.body.down < 0.0 and b._lane == name:
				value -= 0.75
		for h: Vector3 in _haunts:   # that is where they are
			value += 0.12 if (squad.lanes[name] as PackedVector3Array)[_nearest_mile(name, h)].distance_to(h) < 6.0 else 0.0
		if name == _lane:
			value -= 0.6
		if value > best:
			best = value
			_lane = name
	_ground_until = _clock + rng.randf_range(18.0, 34.0)
	_guards = kind in ["Rifle", "SMG"] and rng.randf() < 0.08 + 0.38 * float(temper["patience"])

## The place on a lane that is nearest to somebody.
func _nearest_mile(name: String = _lane, to: Vector3 = body.global_position) -> float:
	var line: PackedVector3Array = squad.lanes[name]
	var best: float = 1e9
	var mile: int = 0
	for i: int in range(0, line.size(), 3):
		var far: float = line[i].distance_to(to)
		if far < best:
			best = far
			mile = i
	return mile

## Up in the loft one looks out of the windows and down the ramps.
func _window_view() -> float:
	var best: Vector3 = Vector3.INF
	for p: Dictionary in squad.nav.posts:
		var at: Vector3 = p["at"]
		if at.y > 2.8 and _far_to(at) < 5.0 and (not best.is_finite() or rng.randf() < 0.5):
			best = (p["spots"] as Array)[rng.randi() % (p["spots"] as Array).size()]
	return _long_view() if not best.is_finite() else atan2(best.x - body.global_position.x, best.z - body.global_position.z)

## The marksman does not go looking for people. He picks a place from where he sees where they step out, puts his eye to the scope and waits there,
## going from one spot to the other. After a while, or when he has given himself away, he moves. Whoever has a shotgun does the same in a corner
## that people pass at arm's length, and lets them come. Returns true while that is what he does.
func _watch_over() -> bool:
	if left_in(main)[0] + left_in(main)[1] <= 0:
		return false
	var short: bool = Items.weapon(main)["class"] == "Shotgun"
	var close: bool = _spot.is_finite() and _far_to(_spot) < (9.0 if not short else 4.5)
	if close or _hurry > 0.0 or _clock < _open_until:
		return false   # somebody is near, or needs help, or is loading: that comes first
	if short and doing != Doing.WATCH and ((_spot.is_finite() and _far_to(_spot) < 14.0) or _clock < _roams):
		return false   # already after somebody, or on the way through the warehouses
	if short and doing != Doing.WATCH and rng.randf() > float(temper["patience"]) + 0.25:
		_roams = _clock + rng.randf_range(8.0, 16.0)
		return false
	_back_to_main()
	if _guards and doing == Doing.WATCH and _since > _for:
		_guards = false   # long enough: on through his part of the map
		_post = {}
		return false
	if _post.is_empty() or (doing == Doing.WATCH and (_since > _for or _clock - _hurt_at < 0.5 or row_kills > int(_post["kills"]) and rng.randf() < 0.06)):
		_new_post()
		if _post.is_empty():
			return false
	if doing != Doing.WATCH:
		_do(Doing.WATCH, rng.randf_range(12.0, 24.0) if not short and not _guards else rng.randf_range(7.0, 15.0))
	if _far_to(_post["at"]) > 0.9:
		_since = 0.0
		crouched = false
		body.arms.want_aim = false
		_pace = Player.RUN
		_climb()
		if _way.is_empty() or _way[_way.size() - 1].distance_to(_post["at"]) > 1.0:
			_walk_to(_post["at"])
			if _way.is_empty():
				_post = {}
		return true
	_way = []
	if has_gun() and _loading <= 0.0 and rounds <= (1 if not short else 4) and spare > 0:
		_reload()
	body.arms.want_aim = _loading <= 0.0
	_watch_next -= THINK
	if _spot.is_finite() and (short and _far_to(_spot) < 13.0 or _free_line(eyes().y - body.global_position.y, _spot)):
		_watch_at = _spot + Vector3.UP * 1.35      # somebody must be there
		_watch_next = 0.8
	elif _watch_next <= 0.0 or not _watch_at.is_finite():
		var spots: Array = _post["spots"]
		_watch_at = (spots[rng.randi() % spots.size()] as Vector3) + Vector3.UP * 1.35
		_watch_next = rng.randf_range(1.8, 4.2) if not short else rng.randf_range(0.9, 2.0)
		crouched = rng.randf() < 0.4 and body.global_position.y < 1.0 and _free_line(1.62 - CROUCH, _watch_at - Vector3.UP * CHEST)
	return true

func _new_post() -> void:
	var best: float = -1e9
	var old: Vector3 = _post["at"] if not _post.is_empty() else Vector3.INF
	_post = {}
	for p: Dictionary in (squad.nav.nooks if Items.weapon(main)["class"] == "Shotgun" else squad.nav.posts):
		var at: Vector3 = p["at"]
		var short: bool = Items.weapon(main)["class"] == "Shotgun"
		var value: float = rng.randf() * 7.0 - (0.22 if not short else 0.45) * _far_to(at) + ((7.5 if not _guards and not short else 11.0) if at.y > 1.0 else 0.0)
		if at == old or _posts_left.has(at):
			value -= 14.0
		for b: Bot in squad.bots:
			if b != self and b.body.team == body.team and not b._post.is_empty() and (b._post["at"] as Vector3).distance_to(at) < 6.0:
				value -= 20.0
		for h: Vector3 in _haunts:   # where they have fired from before, the clever ones look again
			for s: Vector3 in p["spots"]:
				value += 2.5 * wits() if s.distance_to(h) < 6.0 else 0.0
		if value > best:
			best = value
			_post = {"at": at, "spots": p["spots"], "kills": row_kills}
	_posts_left.append(_post["at"])
	if _posts_left.size() > 3:
		_posts_left.pop_front()
	_watch_at = Vector3.INF

## Back to the route, where the walk without a brain goes on.
func _go_home() -> void:
	body.arms.want_aim = false
	crouched = false
	if _way.is_empty():
		var best: float = 1e9
		for i: int in range(1, body.route.size() - 1):
			var far: float = body.route[i].distance_to(body.global_position)
			if far < best:
				best = far
				_mile = i
		_pace = Player.RUN
		_walk_to(body.route[int(_mile)])
	if _arrived() or body.global_position.distance_to(body.route[int(_mile)]) < 0.5:
		if body.sink < 0.01:
			body.progress = _mile
			body.split = 0.0
			body.lunge = 0.0
			body.sink = 0.0
			body.aside = Vector3.ZERO
			astray = false
			_way = []

# ---------- feet ----------
## With a short gun one keeps along the walls and through the buildings: out in the open everybody else reaches further.
func _shy() -> bool:
	return Items.weapon(main)["class"] == "Shotgun" and body.fights

func _walk_to(at: Vector3) -> void:
	_way = squad.nav.way(body.global_position, at, _shy())
	_step = 0

func _arrived() -> bool:
	return _step >= _way.size()

func _walk(delta: float) -> void:
	wish = Vector3.ZERO
	if body.frozen and body.fights:
		return
	var here: Vector3 = body.global_position
	while _step < _way.size() and Vector2(_way[_step].x - here.x, _way[_step].z - here.z).length() < (0.45 if _step < _way.size() - 1 else 0.22):
		_step += 1
	if _step >= _way.size():
		_way = []
		_step = 0
		_stuck = 0.0
		if doing in [Doing.PATROL, Doing.HUNT, Doing.WATCH]:
			_think = minf(_think, 0.02)
		return
	if doing == Doing.THROW or _steady():
		return
	var to: Vector3 = (_way[_step] - here) * Vector3(1, 0, 1)
	var aiming: bool = body.arms.aim > 0.4
	var pace: float = Player.CROUCH if crouched else (_pace if doing != Doing.FIGHT else Player.RUN)
	pace *= float(data["move_speed"]) * (Player.AIMING if aiming and pace > Player.CROUCH else 1.0)
	if blind > 0.0:
		pace = minf(pace, Player.WALK)
	var dir: Vector3 = to.normalized()
	# Sideways is a little slower for everybody.
	pace *= lerpf(1.0, Player.SIDEWAYS, absf(dir.cross(Vector3(sin(body.rotation.y), 0, cos(body.rotation.y))).y) if aiming else 0.0)
	wish = _around_others(dir) * pace
	# Getting nowhere: another way, and in the end another plan.
	_stuck += delta
	if _stuck > 0.9:
		_stuck = 0.0
		var got: float = _mark.distance_to(here)
		_mark = here
		if got < 0.25 and body.hold_back > 0.5:
			_give_up_way()

func _give_up_way() -> void:
	_lane = ""
	var turn: float = rng.randf() * TAU
	_walk_to(body.global_position + Vector3(cos(turn), 0, sin(turn)) * 2.5)
	if doing == Doing.HUNT:
		_doubt(0.3)

## People in the way are passed on the side where they are not.
func _around_others(dir: Vector3) -> Vector3:
	var out: Vector3 = dir
	for n: int in squad.scene.targets.size() + 1:
		var at: Vector3
		if n < squad.scene.targets.size():
			var t: PracticeTarget = squad.scene.targets[n]
			if t == body or t.down >= 0.0 or (t.number == _target and not has_gun()):
				continue
			at = t.global_position
		else:
			if not squad.alive(squad.scene.me) or (squad.scene.me == _target and not has_gun()):
				continue
			at = squad.scene.player.global_position
		var to: Vector3 = (at - body.global_position) * Vector3(1, 0, 1)
		var far: float = to.length()
		if far < 3.2 and far > 0.01 and n < squad.scene.targets.size() and squad.scene.targets[n].team == body.team:
			out -= to / far * (3.2 - far) * 0.22   # mates keep a little apart, wherever they go
		if far > 2.2 or far < 0.01:
			continue
		var ahead: float = to.dot(dir)
		if ahead < 0.0:
			continue
		var side: Vector3 = Vector3.UP.cross(dir)
		var off: float = to.dot(side)
		if absf(off) < 0.95:
			var way: float = -1.0 if off > 0.05 else (1.0 if off < -0.05 else (1.0 if body.number % 2 == 0 else -1.0))
			if not squad.nav.can_stand(body.global_position + side * way * 0.7):
				way = -way
			out += side * way * (0.95 - absf(off)) * (2.4 - far)
	return out.normalized()

# ---------- hands ----------
func _reload() -> void:
	if not has_gun() or _loading > 0.0 or _drawing > 0.0 or rounds >= int(data["magazine"]) or spare <= 0:
		return
	_burst = 0
	_load_time = float(data["reload"])
	body.arms.shells = 0
	if Weapons.HANDLING[body.weapon_id]["kind"] == "shells":
		body.arms.shells = mini(int(data["magazine"]) - rounds, spare)
		_load_time = (float(data["reload"]) + 0.6) / float(data["magazine"]) * 0.86 * body.arms.shells + 0.95
	_loading = _load_time
	squad.scene.bot_loads(body)
	squad.noise(body.global_position, 9.0, body.number, body.team, "reload")

func _load(delta: float) -> void:
	if _loading <= 0.0:
		body.arms.loading = -1.0
		return
	_loading -= delta
	body.arms.loading = clampf(1.0 - _loading / _load_time, 0.0, 1.0)
	if _loading <= 0.0:
		var more: int = mini(int(data["magazine"]) - rounds, spare)
		rounds += more
		spare -= more
		body.arms.loading = -1.0

func _off_target() -> float:
	var to: Vector3 = _aim_point() - eyes()
	return Vector2(angle_difference(yaw, atan2(to.x, to.z)), asin(clampf(to.normalized().y, -1, 1)) - pitch).length()

func _aim_point() -> Vector3:
	if sees(_target):
		return _track
	if doing == Doing.WATCH and _watch_at.is_finite() and _way.is_empty():
		return _watch_at
	var ahead: float = _watch if doing == Doing.HOLD else (yaw if wish.length() < 0.5 else atan2(wish.x, wish.z))
	return _spot + Vector3.UP * CHEST if _spot.is_finite() else eyes() + Vector3(sin(ahead), 0, cos(ahead)) * 5.0

## The aim swings to its goal, goes a little too far, and comes back, as a hand on a mouse does. It never quite rests.
func _point(delta: float) -> void:
	var seen: bool = sees(_target)
	var k: Dictionary = skill()
	if seen:
		var goal: Vector3 = squad.head_of(_target) - Vector3.UP * 0.03 if _head or not known[_target]["chest"] else squad.chest_of(_target)
		if _on_target <= 0.0:
			_track = goal
			_run = Vector3.ZERO
			_head = rng.randf() < (0.05 + 0.30 * float(k["control"]) if not _is("Sniper") else 0.25 + 0.65 * wits()) and not _is("Shotgun")   # one round to the head is enough
			_off_left = 0.0
		_on_target = _on_target + delta if not squad.is_safe(_target) else 0.01   # no taking aim at somebody who blinks
		# The hand goes along with whoever runs, and is fooled for a moment by every change of direction.
		_run = _run.lerp(squad.speed_of(_target), 1.0 - exp(-delta * 1.6 / float(k["reaction"])))
		_track += _run * delta * (0.55 + 0.5 * float(k["control"]))
		_track = _track.lerp(goal, 1.0 - exp(-delta * float(k["turn"]) * 1.1))
	else:
		_on_target = 0.0
	_off_left -= delta
	if _off_left <= 0.0:
		_off_left = rng.randf_range(0.26, 0.50)
		var wide: float = float(k["error"]) * lerpf(1.35, 0.62, smoothstep(0.0, 1.3, _on_target))
		if data["class"] == "Sniper" and body.arms.aim > 0.9:
			wide *= 0.42   # through the scope
		wide *= 1.0 + 0.45 * minf(1.0, body.velocity.length() / Player.RUN) + minf(1.0, body.shaken)
		if seen:
			var to: Vector3 = (_track - eyes()).normalized()
			wide *= 1.0 + 0.95 * minf(1.0, (squad.speed_of(_target) - to * squad.speed_of(_target).dot(to)).length() / Player.RUN)
			if body.stunned > 0.0:
				wide *= 2.0
		_off_to = Vector2(rng.randfn(0.0, wide), rng.randfn(0.0, wide * 0.7))
	_off = _off.lerp(_off_to, 1.0 - exp(-delta * 7.0))
	var want: Vector3 = _aim_point() - eyes()
	var goal_yaw: float = atan2(want.x, want.z)
	var goal_pitch: float = asin(clampf(want.normalized().y, -1.0, 1.0))
	if _look_off > 0.0:
		goal_yaw = atan2(body.global_position.x - _look_off_from.x, body.global_position.z - _look_off_from.z)
		goal_pitch = 0.0
	elif doing == Doing.THROW:
		goal_yaw = atan2(_throw_speed.x, _throw_speed.z)
		goal_pitch = 0.0
	elif not body.arms.want_aim and has_gun():
		# With the gun down the aim goes where the body goes.
		goal_yaw = body.rotation.y
		goal_pitch = 0.0
	var w: float = float(k["turn"])
	var off: Vector2 = Vector2(angle_difference(yaw, goal_yaw + deg_to_rad(_off.x)), goal_pitch + deg_to_rad(_off.y) - pitch)
	var along: Vector2 = Vector2.ZERO
	if seen and _look_off <= 0.0:
		var flat: Vector2 = Vector2(want.x, want.z)
		along.x = (_run.x * flat.y - _run.z * flat.x) / maxf(flat.length_squared(), 1.0) * (0.55 + 0.5 * float(k["control"]))
	_turning += (off * w * w - (_turning - along) * 2.0 * 0.74 * w) * delta
	_turning = _turning.limit_length(9.0)
	yaw = wrapf(yaw + _turning.x * delta, -PI, PI)
	pitch = clampf(pitch + _turning.y * delta, -1.2, 1.2)

## Those who know better stand still for the shot: a running gun scatters.
func _steady() -> bool:
	if doing != Doing.FIGHT or not has_gun() or not sees(_target) or _loading > 0.0 or rounds <= 0:
		return false
	var far: float = eyes().distance_to(_track)
	if data["class"] == "Sniper":
		return far > 9.0 and _since_shot > 1.15 and _on_target < 3.5 and not _hidden
	# A step at the pace of somebody who aims hardly scatters, so only a long shot is worth a stop, and only for the burst itself.
	return far > 19.0 and wits() > 0.5 and _burst > 0

func _stance() -> String:
	var v: float = body.velocity.length()
	return "crouch" if crouched and v < 0.6 else ("stand" if v < 0.6 else ("walk" if v < Player.LOUD else "run"))

func _shoot(delta: float) -> void:
	if _since_shot > minf(60.0 / float(data["rpm"]), Ballistics.SETTLE_DELAY):
		recoil *= exp(-float(data["recovery"]) * delta)
		_heat *= exp(-float(data["recovery"]) * delta * 1.4)
	if _since_shot > 60.0 / float(data["rpm"]) + 0.24:
		_in_a_row = 0
	_pause -= delta
	if not body.fights or not squad.awake or rounds <= 0 or _loading > 0.0 or _drawing > 0.0 or body.arms.throwing >= 0.0 or _look_off > 0.0:
		_burst = 0
		return
	var gap: float = 60.0 / float(data["rpm"])
	var single: bool = not Items.is_automatic(data)
	var seen: bool = sees(_target)
	var far: float = eyes().distance_to(_aim_point())
	# Right after somebody has gone behind a corner the burst still goes on for a moment.
	var just_gone: bool = not seen and _target >= 0 and known.has(_target) and _clock - float(known[_target]["last"]) < 0.35 + 0.35 * wits()
	if blind > 0.0 or (seen and squad.is_safe(_target)):
		seen = false   # nobody wastes a round on somebody who blinks
	var scoped: bool = data["class"] == "Sniper"
	if scoped and (body.velocity.length() > 0.6 or _on_target < (0.85 - 0.45 * wits()) * (0.45 if _since_seen_from_watch() else 1.0)) and far > 5.0:
		return   # a rifle like this is only true from a still hand
	if _is("Shotgun") and far > 15.5:
		return   # it would only tell where one is
	if _burst <= 0:
		if not seen or _pause > 0.0 or body.arms.aim < (0.85 if far > (5.0 if not _is("Shotgun") else 9.0) else 0.35):
			return
		# One shell has to do it: whoever has a shotgun waits until the middle of the pattern is on the body.
		var wide: float = 0.45 if not _is("Shotgun") else 0.30 - 0.14 * wits()
		if _off_target() > maxf(atan(wide / maxf(far, 0.5)), deg_to_rad(float(skill()["error"]) * (1.2 if _run.length() < 1.0 else 1.8))) * (1.0 + maxf(0.0, _on_target - 1.2) if scoped else 1.0):
			return
		if single:
			_burst = 1
		elif far < 7.0:
			_burst = rng.randi_range(6, 12)
		elif far < 17.0:
			_burst = rng.randi_range(3, 6)
		else:
			_burst = rng.randi_range(2, 4)
		_since_shot = minf(_since_shot, gap)
	var n: int = 0
	while _burst > 0 and _since_shot >= gap and rounds > 0 and n < 3:
		var dir: Vector3 = way_of(yaw, pitch)
		if not (seen or just_gone) or squad.mate_in_line(self, dir, far):
			_burst = 0
			_pause = 0.15
			return
		_one_shot()
		n += 1
		_since_shot -= gap
	if _burst <= 0:
		_pause = float(skill()["pause"]) * rng.randf_range(0.7, 1.5) * (0.6 if far < 7.0 else 1.0) * (0.5 if single else 1.0)

## Somebody stepped into the scope while it was already on the spot.
func _since_seen_from_watch() -> bool:
	return not _post.is_empty() and _far_to(_post["at"]) < 1.2

func _one_shot() -> void:
	var cone: float = Ballistics.spread(data, _stance(), body.arms.aim > 0.6, _heat)
	squad.fire(self, yaw - deg_to_rad(recoil.x), pitch + deg_to_rad(recoil.y), cone)
	recoil += Ballistics.recoil_step(data, _in_a_row) * (1.0 - float(skill()["control"]))
	_heat += float(data["bloom"])
	_in_a_row += 1
	_burst -= 1
	rounds -= 1
	fired += 1
	if data["class"] == "Sniper":
		body.arms.bolting = 0.0
	body.arms.kick = minf(1.6, body.arms.kick + (1.0 if data["class"] != "Shotgun" else 1.6))

# ---------- throwing ----------
## Is it worth a grenade, and does the arc reach the place?
func _may_throw() -> bool:
	if grenades.is_empty() or _loading > 0.0 or _drawing > 0.0 or not has_gun() or body.frozen or not squad.may_throw(body.team) or _clock - _hurt_at < 0.8:
		return false
	var far: float = Vector2(body.global_position.x - _spot.x, body.global_position.z - _spot.z).length()
	if far < 7.0 or far > 34.0 or rng.randf() > 0.24 * float(temper["throws"]):
		return false
	var sure: float = 0.0
	for n: int in known:
		if (known[n]["at"] as Vector3).distance_to(_spot) < 0.1:
			sure = known[n]["sure"]
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(_spot) < 0.1:
			sure = maxf(sure, r["sure"])
	if sure < 0.35:
		return false
	var what: String = grenades[rng.randi() % grenades.size()]
	var goal: Vector3 = _spot
	match what:
		"fogbank":
			goal = _where_to_hide(far)
		"parrot":
			goal = _where_to_fool(far)
		_:
			goal = _spot if far < 17.0 else Vector3.INF
	return goal.is_finite() and _throw(what, goal)

## Smoke goes between him and where they are, so that they do not see him come, or go. Never in front of a mate who is shooting.
func _where_to_hide(far: float) -> Vector3:
	if far < 12.0 or not (_free_line(1.62, _spot) or squad.nav.openness(body.global_position.lerp(_spot, 0.4)) >= 5):
		return Vector3.INF   # nothing to hide from
	var goal: Vector3 = body.global_position.lerp(_spot, clampf(minf(far * 0.6, 13.0) / far, 0.0, 1.0))
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.doing == Doing.FIGHT and b.body.down < 0.0 and Geometry3D.get_closest_point_to_segment(goal, b.body.global_position, b._spot if b._spot.is_finite() else _spot).distance_to(goal) < 5.5:
			return Vector3.INF
	return goal

## A decoy goes to one side of them. He comes from the other.
func _where_to_fool(far: float) -> Vector3:
	var to: Vector3 = ((_spot - body.global_position) * Vector3(1, 0, 1)).normalized()
	var across: Vector3 = Vector3.UP.cross(to) * (1.0 if rng.randf() < 0.5 else -1.0)
	for side: float in [1.0, -1.0]:
		var at: Vector3 = body.global_position + to * minf(far * 0.75, 13.0) + across * side * 7.0
		if squad.nav.can_stand(at) and at.distance_to(body.global_position) > 7.0 and at.distance_to(body.global_position) < 17.5:
			_fool_side = across * side
			return at
	return Vector3.INF

## In trouble behind cover, with the way out in the open: a cloud between him and them.
func _smoke_out(danger: Vector3) -> bool:
	if not grenades.has("fogbank") or _loading > 0.0 or _drawing > 0.0 or body.frozen or body.arms.throwing >= 0.0 or not has_gun() or not squad.may_throw(body.team):
		return false
	var far: float = _far_to(danger)
	return far > 7.0 and _throw("fogbank", body.global_position.lerp(danger, clampf(6.5 / far, 0.0, 1.0)))

func _throw(what: String, goal: Vector3) -> bool:
	var from: Vector3 = eyes() + Vector3.UP * 0.05
	var miss: float = deg_to_rad(float(skill()["throw"]))
	for low: bool in ([true, false] if _far_to(goal) < 7.4 else [false]):
		var speed: Vector3 = arc(from, goal + Vector3.UP * 0.1, 7.0 if low else 14.0)
		if speed == Vector3.ZERO or not _arc_free(from, speed, goal):
			continue
		_throw_speed = Basis(Vector3.UP, rng.randfn(0.0, miss)) * speed * (1.0 + rng.randfn(0.0, miss * 0.6))
		grenades.erase(what)
		_thrown = false
		_way = []
		crouched = false
		squad.thrown(body.team)
		body.arms.start_throw(what, low)
		squad.scene.bot_pulls(body)
		_do(Doing.THROW, BotArms.THROW)
		return true
	return false

## The speed that takes a grenade from one place to the other: the flat arc if there is one. ZERO: out of reach.
static func arc(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var flat: Vector3 = (to - from) * Vector3(1, 0, 1)
	var x: float = flat.length() - (4.4 if speed > 10.0 else 2.2)   # it bounces and rolls that much further
	var y: float = to.y - from.y
	var g: float = 13.0
	var s2: float = speed * speed
	var root: float = s2 * s2 - g * (g * x * x + 2.0 * y * s2)
	if root < 0.0 or x < 1.0:
		return Vector3.ZERO
	var angle: float = atan((s2 - sqrt(root)) / (g * x))
	return flat.normalized() * speed * cos(angle) + Vector3.UP * speed * sin(angle)

func _arc_free(from: Vector3, speed: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var at: Vector3 = from
	for i: int in 16:
		var next: Vector3 = at + speed * 0.1
		speed.y -= 1.3
		var hit: Dictionary = space.intersect_ray(Ray.make(at, next))
		if not hit.is_empty():
			# On the floor, and with only the last roll left to go.
			return (hit["normal"] as Vector3).y > 0.7 and (hit["position"] as Vector3).distance_to(to) < 5.4 and _clear_roll(hit["position"], to)
		at = next
	return true

func _clear_roll(from: Vector3, to: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(from + Vector3.UP * 0.12, to.lerp(from, 0.3) + Vector3.UP * 0.12)).is_empty()

func _throwing() -> void:
	if doing != Doing.THROW or _thrown or body.arms.throwing < BotArms.RELEASE:
		return
	_thrown = true
	var ahead: Vector3 = _throw_speed.normalized()
	squad.scene.bot_throws(body, body.arms.item, eyes() + ahead * 0.35 - Vector3.UP.cross(ahead).normalized() * 0.18, _throw_speed)
	if body.arms.item == "parrot" and _spot.is_finite():
		# While they turn to the noise, he comes from the other side.
		_hurry = 5.0
		var beside: Vector3 = _spot - _fool_side * 6.0
		var first: PackedVector3Array = squad.nav.way(body.global_position, beside, _shy())
		var then: PackedVector3Array = squad.nav.way(beside, _spot, _shy())
		if squad.nav.can_stand(beside) and not first.is_empty() and not then.is_empty():
			first.append_array(then)
			_way = first
			_step = 0
	elif body.arms.item == "fogbank" and _spot.is_finite():
		if body.health > 45.0:
			_hurry = 4.5     # across while they see nothing
		else:
			_away_from(_spot)
	if body.arms.item == "whiteout":
		_own_flash = 1.55
		_away_from(_spot)
		if wits() > 0.6:   # the others go in with it
			for b: Bot in squad.bots:
				if b != self and b.body.team == body.team and b.body.fights and b.body.down < 0.0 and b.body.global_position.distance_to(body.global_position) < 16.0:
					b._suspect(_spot, 0.9)
					b._hurry = 3.5

# ---------- what is in the hands ----------
func _switch(id: String) -> void:
	if id == body.weapon_id or _drawing > 0.0:
		return
	bag[body.weapon_id] = [rounds, spare]
	_loading = 0.0
	_burst = 0
	_slash = -1.0
	recoil = Vector2.ZERO
	_heat = 0.0
	body.arms.loading = -1.0
	body.hold(id)
	data = Items.weapon(id)
	rounds = bag[id][0]
	spare = bag[id][1]
	_drawing = DRAW
	body.arms.aim = 0.0
	squad.scene.bot_draws(body)

func _back_to_main() -> void:
	var second: Array = left_in(SECOND)
	if left_in(main)[0] + left_in(main)[1] > 0:
		_switch(main)
	else:
		_switch(SECOND if second[0] + second[1] > 0 else KNIFE)   # nobody walks about with an empty rifle

## With an enemy in sight: is this the right thing to hold? Returns true when the knife decides about the feet.
func _choose_weapon(m: Dictionary, far: float) -> bool:
	if _drawing > 0.0:
		return false
	var second: Array = left_in(SECOND)
	if body.weapon_id == main:
		# An empty magazine and somebody near: the pistol is quicker than a new one.
		if rounds <= 0 and far < 24.0 and second[0] > 0 and (_loading <= 0.0 or _loading > _load_time * 0.35):
			_switch(SECOND)
		elif _is("Sniper") and far < 9.0 and second[0] > 0 and _loading <= 0.0 and _since_shot < 1.3:
			_switch(SECOND)      # the bolt is too slow for this
		elif _is("Sniper") and far < 5.0 and second[0] > 0 and _loading <= 0.0:
			_switch(SECOND)
		elif _is("Shotgun") and far > 14.5 and far < 34.0 and second[0] > 0 and _loading <= 0.0 and rng.randf() < 0.25 + 0.65 * wits():
			_switch(SECOND)      # too far for shot, not too far for a pistol
		elif rounds + spare <= 0:
			_switch(SECOND if second[0] + second[1] > 0 else KNIFE)
		elif _behind(far) and not body.frozen and _since < 0.3 and rng.randf() < 0.85 - near() * 0.02:
			_switch(KNIFE)   # they have not noticed anything
	elif body.weapon_id == SECOND:
		if rounds <= 0:
			if far < 2.6 and not body.frozen:
				_switch(KNIFE)
			elif left_in(main)[0] > 0:
				_switch(main)
			elif second[1] <= 0 and left_in(main)[1] <= 0:
				_switch(KNIFE)
		elif Items.weapon(main)["class"] == "Sniper" and far > 13.0 and left_in(main)[0] > 0:
			_switch(main)
		elif Items.weapon(main)["class"] == "Shotgun" and far < 7.0 and left_in(main)[0] > 0 and _since_shot > 0.35:
			_switch(main)
	if body.weapon_id != KNIFE:
		return false
	# With the knife there is only one way: to them. Unless they are too far and there is something to shoot with.
	if (far > 8.5 or (far > 3.0 and not _behind(far))) and left_in(main)[0] + left_in(main)[1] + second[0] > 0:
		_switch(main if left_in(main)[0] > 0 or second[0] <= 0 else SECOND)
		return false
	crouched = false
	_pace = Player.RUN
	_way = PackedVector3Array([m["at"]]) if squad.nav.free_way(body.global_position, m["at"]) else squad.nav.way(body.global_position, m["at"])
	_step = 0
	if far < 1.15:
		_way = []   # near enough: not past them
	return true

func _behind(far: float) -> bool:
	var to: Vector3 = ((known[_target]["at"] as Vector3) - body.global_position) * Vector3(1, 0, 1)
	return far < 8.0 and squad.faces(_target).dot(to.normalized()) > 0.6

func _cut(delta: float) -> void:
	if _slash >= 0.0:
		_slash += delta
		body.arms.slashing = _slash
		if _slash > (0.20 if _stab else 0.17) and not _slash_done:
			_slash_done = true
			squad.cut(self, _stab)
		if _slash > (STAB if _stab else SLASH):
			_slash = -1.0
			body.arms.slashing = -1.0
		return
	if not body.fights or not squad.awake or _drawing > 0.0 or _rest > 0.0 or blind > 0.0 or not sees(_target) or squad.is_safe(_target):
		return
	var far: float = Vector2(squad.feet(_target).x - body.global_position.x, squad.feet(_target).z - body.global_position.z).length()
	if far < float(data["reach"]) + 0.15 and _off_target() < 0.6:
		_slash = 0.0
		_slash_done = false
		_stab = _behind(far) or rng.randf() < 0.3
		_rest = float(data["stab_delay"]) if _stab else 0.0
		body.arms.stabs = _stab

## A gun on the ground, seen on the way: worth it when nothing is left to shoot, or when it is the kind this one likes.
func _wants_gun() -> bool:
	if body.frozen:
		return false
	if doing == Doing.TAKE:
		if not is_instance_valid(_gun) or not squad.scene.guns_on_ground().has(_gun) or _since > 6.0:
			_gun = null
			_do(Doing.PATROL, 0.0)
			return false
		if Vector2(_gun.global_position.x - body.global_position.x, _gun.global_position.z - body.global_position.z).length() < 0.9:
			_take_gun()
		elif _way.is_empty():
			_walk_to(_gun.global_position)
		return doing == Doing.TAKE
	var empty: bool = left_in(main)[0] + left_in(main)[1] <= 0
	if not empty and (_took or _spot.is_finite() or not fixed.is_empty()):
		return false
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for p: Pickup in squad.scene.guns_on_ground():
		var far: float = p.global_position.distance_to(body.global_position)
		if not p.resting or far > 12.0 or absf(p.global_position.y - body.global_position.y) > 0.6 or p.ammo + p.reserve <= 0 or p.id == SECOND or p.id == main or not (empty or worth(p.id) > worth(main) + 0.30):
			continue
		if not space.intersect_ray(Ray.make(eyes(), p.global_position + Vector3.UP * 0.25)).is_empty():
			continue
		_gun = p
		_do(Doing.TAKE, 6.0)
		_pace = Player.RUN
		crouched = false
		body.arms.want_aim = false
		_walk_to(p.global_position)
		return true
	return false

func _take_gun() -> void:
	var old: String = main
	var left: Array = left_in(old)
	bag.erase(old)
	squad.scene.bot_takes(body, _gun, old, left[0], left[1])
	main = _gun.id
	bag[main] = [_gun.ammo, _gun.reserve]
	_gun = null
	_took = true
	if body.weapon_id == old:
		bag[old] = [0, 0]
	if body.weapon_id == main:
		rounds = bag[main][0]
		spare = bag[main][1]
	else:
		_drawing = 0.0
		_loading = 0.0
		var kept: Dictionary = {main: bag[main], SECOND: left_in(SECOND)}
		_switch(main)
		bag = {KNIFE: [0, 0], SECOND: kept[SECOND], main: kept[main]}
	_do(Doing.PATROL, 0.0)

# ---------- cleverness ----------
## Behind something, away from a bright light. With nothing near, a few steps to the side.
func _away_from(at: Vector3) -> void:
	if body.frozen or _go_behind(at, 0.0):
		return
	var out: Vector3 = ((body.global_position - at) * Vector3(1, 0, 1)).normalized()
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var to: Vector3 = body.global_position + Basis(Vector3.UP, turn) * out * 3.0
		if squad.nav.can_stand(to):
			_pace = Player.RUN
			_walk_to(to)
			return

## Not the way the others take: over another lane, so that the enemy is reached from the side.
func _go_round() -> void:
	var lanes: Dictionary = squad.scene.map.paths
	var straight: float = BotNav.length_of(_way, body.global_position)
	var name: String = lanes.keys()[rng.randi() % lanes.size()]
	var line: PackedVector3Array = lanes[name]
	var middle: Vector3 = (body.global_position + _spot) * 0.5
	var best: Vector3 = Vector3.INF
	var score: float = 1e9
	for i: int in range(0, line.size(), 2):
		var far: float = line[i].distance_to(middle)
		if far < score and far > 5.0:
			score = far
			best = line[i]
	if not best.is_finite():
		return
	var first: PackedVector3Array = squad.nav.way(body.global_position, best, _shy())
	var then: PackedVector3Array = squad.nav.way(best, _spot, _shy())
	if first.is_empty() or then.is_empty() or BotNav.length_of(first, body.global_position) + BotNav.length_of(then, best) > straight * 1.7 + 4.0:
		return
	first.append_array(then)
	_way = first
	_step = 0

## Of eight ways, the one with the longest free view: that is where somebody who waits looks.
func _long_view() -> float:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var best: float = body.rotation.y
	var most: float = 0.0
	for i: int in 8:
		var a: float = TAU * i / 8.0
		var hit: Dictionary = space.intersect_ray(Ray.make(eyes(), eyes() + Vector3(sin(a), 0, cos(a)) * 60.0))
		var far: float = (60.0 if hit.is_empty() else eyes().distance_to(hit["position"])) * rng.randf_range(0.8, 1.2)
		if far > most:
			most = far
			best = a
	return best
