class_name BotSenses
extends BotFeet
## What a fighter knows about others. All of it comes in through saw(), heard(), told() and saw_fire(), and it fades.

var _open_until: float = -1.0    # until when somebody near is known to be loading
var _hurry: float = 0.0          # seconds in which it runs, because somebody called
var _duck: bool = false          # sinks down when blinded, once there
const STAYS: float = 14.0        # metres by which another place has to be better before he drops what he is after
var _after: Dictionary = {}      # the rumour he is after
var _felt: Dictionary = {}       # who has come close behind him, and whether he has felt it has been decided

## murk: more than 1 where there is little light.
## clear: how much of him the smoke leaves to be seen.
func saw(n: int, chest: bool, far: float, ahead: float, murk: float = 1.0, clear: float = 1.0) -> void:
	var m: Dictionary = known.get_or_add(n, {"at": Vector3.INF, "sure": 0.0, "since": -1.0, "needs": 0.0, "pure": 0.0, "visible": false, "chest": true, "clear": 1.0, "last": -99.0, "told": -99.0})
	m["chest"] = chest
	m["clear"] = clear
	if m["since"] < 0.0:
		m["since"] = _clock
		# At the edge of the eye, or far away, it takes longer to be sure. Whoever was expected there is known sooner.
		var needs: float = float(skill()["reaction"]) * rng.randf_range(0.88, 1.18) * murk
		if m["sure"] > 0.3 and m["at"].distance_to(squad.feet(n)) < 6.0:
			needs *= 0.6
		elif ahead > 0.9 and _expects(squad.feet(n)):
			needs *= lerpf(0.9, 0.6, smoothstep(0.0, 0.6, wits()))   # a beginner is hardly ever ready
		if _is("Sniper") and body.arms.scope > 0.9:
			needs *= 0.6 if ahead > 0.985 else (1.5 if ahead < 0.9 else 1.0)   # the scope shows little, but that at once
		m["pure"] = needs
		m["needs"] = 9.0
	if not m["visible"]:   # and once he looks straight at him the edge of the eye no longer counts
		m["needs"] = minf(float(m["needs"]), float(m["pure"]) * (1.0 + lerpf(0.8, 0.35, maxf(0.0, craft() - 0.5) * 2.0) * (1.0 - smoothstep(0.6, 0.95, ahead)) + far / 90.0))
	if not m["visible"] and _clock - float(m["since"]) >= float(m["needs"]):
		m["visible"] = true
	if not m["visible"]:
		waking = n
		_caught = squad.feet(n)
		_caught_until = _clock + 0.35
		_something_there(_caught, (_clock - float(m["since"])) / maxf(0.01, float(m["needs"])))
	if m["visible"]:
		waking = -1 if waking == n else waking
		m["at"] = squad.feet(n)
		m["sure"] = 1.0
		squad.guess[body.team].saw(n, m["at"])
		m["last"] = _clock
		if _clock - float(m["told"]) > 1.6:
			m["told"] = _clock
			squad.report(self, n, m["at"])

## His team believes that somebody is about there, or he has just heard one there, and he looks that way: then he is ready for him.
func _expects(at: Vector3) -> bool:
	for r: Dictionary in rumours:
		if r["sure"] > 0.3 and (r["at"] as Vector3).distance_to(at) < 6.0:
			return true
	return squad.guess[body.team].near(squad.ground.of(at), 7.0) > 0.45

## Somebody is right behind him, without a sound. Mostly nobody notices. One roll for each time somebody comes near, and it is only a feeling:
## he turns round and looks.
func felt(n: int) -> bool:
	return _felt.has(n)

func feel(n: int, at: Vector3) -> void:
	_felt[n] = true
	if rng.randf() < float(skill()["hunch"]):
		_news_at = _clock
		_suspect(at + Vector3(rng.randfn(0.0, 0.4), 0.0, rng.randfn(0.0, 0.4)), 0.6)

func left_alone(n: int) -> void:
	_felt.erase(n)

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

var keen: int = -1               # whom his eyes are on in a moment that is too short to look about, see BotSquad.tick()
var waking: int = -1             # whom he is just making out: eyes do not let go of somebody in the middle of that
var _drew_at: float = -9.0       # when somebody near his enemy last fired
func heard(at: Vector3, far: float, by: int, kind: String) -> void:
	if kind == "shot" and _spot.is_finite() and at.distance_to(_spot) < 6.0 + far * 0.1:
		_drew_at = _clock
	# Whoever is loading cannot shoot: the clever ones know what that is worth.
	if kind == "reload" and rng.randf() < 0.25 + 0.75 * wits():
		_open_until = _clock + 2.2
	if sees(by):
		return
	var wrong: float = 0.7 + far * (0.10 if kind != "shot" else 0.06)
	var guess: Vector3 = at + Vector3(rng.randfn(0.0, wrong), 0.0, rng.randfn(0.0, wrong))
	var sure: float = 0.75 * (1.0 - 0.5 * smoothstep(25.0, 60.0, far)) if kind == "shot" else 0.55
	squad.guess[body.team].heard(squad.nav.settle(guess), sure)
	_suspect(guess, sure)
	if far < 14.0 and not sees(_target):
		_prick_up(guess)

func saw_fire(at: Vector3) -> void:
	# The direction is clear, the distance is a guess.
	var to: Vector3 = at - eyes()
	var guess: Vector3 = eyes() + to * rng.randf_range(0.85, 1.15)
	squad.guess[body.team].heard(squad.nav.settle(guess), 0.8)
	_suspect(guess, 0.8)
	_haunts.append(squad.nav.settle(at))
	if _haunts.size() > 5:
		_haunts.pop_front()

func told(n: int, at: Vector3) -> void:
	if sees(n):
		return
	var m: Dictionary = known.get_or_add(n, {"at": at, "sure": 0.0, "since": -1.0, "needs": 0.0, "pure": 0.0, "visible": false, "chest": true, "clear": 1.0, "last": -99.0, "told": -99.0})
	if m["sure"] < 0.9:
		m["at"] = at
		m["sure"] = 0.7

func _suspect(at: Vector3, sure: float) -> void:
	at = squad.nav.settle(at)
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(at) < 6.0:
			r["at"] = (r["at"] as Vector3).lerp(at, 0.5)
			r["sure"] = maxf(r["sure"], sure)
			r["when"] = _clock
			return
	_news_at = _clock
	rumours.append({"at": at, "sure": sure, "when": _clock})
	if rumours.size() > 3:
		rumours.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sure"] > b["sure"])
		rumours.pop_back()

## A mate needs help: no more waiting and watching.
func called(at: Vector3) -> void:
	_suspect(at, 0.95)
	if doing in [Doing.HOLD, Doing.MOVE, Doing.HUNT, Doing.WATCH]:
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

var _beside_at: float = -9.0     # when somebody else has hit him from the side while he was busy with one
var _beside: Vector3 = Vector3.INF
func struck(dir: Vector3, _amount: float) -> void:
	_hurt_at = _clock
	if sees(_target) and ((squad.feet(_target) - body.global_position) * Vector3(1, 0, 1)).angle_to(-dir * Vector3(1, 0, 1)) > 0.6:
		_beside_at = _clock
		_beside = body.global_position - Vector3(dir.x, 0, dir.z).normalized() * rng.randf_range(8.0, 15.0)
		_suspect(_beside, 0.85)
	if _target < 0 or not sees(_target):
		_turn_to(-dir)
		_suspect(body.global_position - Vector3(dir.x, 0, dir.z).normalized() * rng.randf_range(7.0, 14.0), 0.85)
		_think = 0.0

## Something moves there, and he does not know yet what it is. done: 0 to 1, how near he is to knowing.
func _something_there(_at: Vector3, _done: float) -> void:
	pass

## A noise close by: a new thought about where to look.
func _prick_up(_at: Vector3) -> void:
	pass

## To where the shot came from: the line is free, it has just come along it.
func _turn_to(_way_in: Vector3) -> void:
	pass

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

## Somebody who looks at him, gun up, comes before somebody as near who has his back to him. The better he is, the more that counts.
func _danger_of(n: int) -> float:
	if craft() <= 0.0:
		return 1.0
	var to_me: Vector3 = ((body.global_position - squad.feet(n)) * Vector3(1, 0, 1)).normalized()
	return lerpf(1.0, 0.55 if squad.faces(n).dot(to_me) > 0.94 else 1.15, craft())

## Who matters most: whoever is in sight and near, or else the memory that is most worth a look.
func _choose() -> void:
	var best: float = 1e9
	var here: Vector3 = body.global_position
	var now: int = -1
	var now_after: Dictionary = {}
	_spot = Vector3.INF
	for n: int in known:
		var m: Dictionary = known[n]
		if not squad.alive(n) or not (m["at"] as Vector3).is_finite():
			continue
		var far: float = here.distance_to(m["at"])
		var score: float = far * (0.75 if n == _target else 1.0) * _danger_of(n) if m["visible"] else 100.0 + far - 60.0 * float(m["sure"]) - (STAYS if n == _target else 0.0)
		if not m["visible"] and m["sure"] < 0.12:
			continue
		if score < best:
			best = score
			now = n
			_spot = m["at"]
	for r: Dictionary in rumours:
		var far: float = here.distance_to(r["at"])
		var score: float = 108.0 + far - 60.0 * float(r["sure"]) - (STAYS if is_same(r, _after) else 0.0)
		if score < best and r["sure"] > 0.15 and (far < 26.0 or temper["patience"] < 0.5):
			best = score
			now = -1
			now_after = r
			_spot = r["at"]
	_after = now_after if now < 0 else {}
	if now != _target:
		_on_target = 0.0
	_target = now

## Is there somebody to deal with now, before anything else?
func _urgent() -> bool:
	if not _spot.is_finite():
		return false
	if _hurry > 0.0 or _clock - _hurt_at < 2.0 or _clock < _open_until:
		return true
	var far: float = _far_to(_spot) + (7.0 if absf(_spot.y - body.global_position.y) > 2.0 else 0.0)
	# Once he is after somebody he does not drop it for a metre more or less.
	return far < 24.0 - 8.0 * float(temper["patience"]) + (6.0 if doing in [Doing.HUNT, Doing.HOLD, Doing.COVER] and not _is("Sniper") else 0.0)
