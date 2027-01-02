class_name BotDuel
extends BotPlan
## What a fighter does with an enemy in sight: when he takes the sights and when not, how he steps from side to side, when he works from a
## corner, how a shotgun gets near and a marksman out of the line. How well he does it follows his wits, and so his rank.

## Metres up to which nobody needs the sights. What is not in the list is always aimed. Everybody has his own idea of it, see _use_sights().
const HIP: Dictionary = {"Rifle": 10.0, "SMG": 12.0, "Pistol": 8.0, "Shotgun": 13.0, "LMG": 10.0, "Machine pistol": 12.0, "Revolver": 8.0}
## How restless the feet are with each kind of gun: 1 for short steps and many turns.
const LIVELY: Dictionary = {"SMG": 1.0, "Pistol": 1.0, "Machine pistol": 1.0, "Shotgun": 0.9, "Rifle": 0.65, "Sniper": 0.4}

var storms: int = 0              # how often he has gone in like that
var _storms_until: float = -9.0
var _storm_asked: float = -9.0
var _rush: float = 0.0
var _leap_asked: float = -9.0
var leaps: int = 0
var _near_from: float = -99.0    # when he last got out of a duel that was too far for him
var _back: Vector3 = Vector3.INF
var _side: float = 1.0
var _side_left: float = 0.0
var _still_until: float = -9.0
var _legs: int = 0               # steps to the same side in a row
# the sights
var _judged: int = -1            # the enemy for whom it has been decided
var _limit: float = 10.0
var _first: float = 0.0          # until then the gun fires as it is: he was surprised
# working from a corner
var _nook: Vector3 = Vector3.INF # out of the line of the enemy
var _out: Vector3 = Vector3.INF  # and the place to shoot from
var _inside: bool = false
var _phase_until: float = 0.0
var _peeks: int = 0
var _nook_asked: float = -9.0

func _calm() -> void:
	_rush = 0.0
	_side_left = 0.0
	_still_until = -9.0
	_by_sights = false
	_judged = -1
	_nook = Vector3.INF
	_nook_asked = -9.0

## Not every shot needs the sights. From close by the gun is only at the shoulder, and whoever is surprised shoots first and aims then.
func _use_sights() -> bool:
	if (body.air > 0.0 or not _jump.is_empty()) and not _is("Sniper"):
		return false
	if _is("Sniper"):
		if sees(_target):
			# First the gun goes to him and then the eye to the glass: what is beside that narrow picture would be out of sight.
			return eyes().distance_to(_aim_point()) > 4.0 and _off_target() < (0.19 if body.arms.scope > 0.5 else 0.15)
		return (doing == Doing.FIGHT and _gone_for() < 1.5 and _far_to(known[_target]["at"]) > 18.0) or _keeps_looking(3.0, 6.0)
	if not has_gun() or not HIP.has(data["class"]):
		return true
	if not body.arms.want_aim:
		_by_sights = false
		_judged = -1
		return false
	var seen: bool = sees(_target)
	var far: float = eyes().distance_to(_aim_point())
	if _judged != (_target if seen else _judged) or _judged == -1:
		_judged = _target if seen else -2
		_limit = float(HIP[data["class"]]) * rng.randf_range(0.7, 1.3)
		_first = _clock + (rng.randf_range(0.35, 0.80) if seen and body.arms.aim < 0.4 and far < _limit else 0.0)
	if seen:
		_by_sights = far > 2.5 if _by_sights else _clock > _first and (far > _limit or (far > _limit * 0.6 and _on_target > 1.3 and not _is("Shotgun")))
	elif doing != Doing.FIGHT or _gone_for() > 1.4:   # for a moment more on the edge behind which he went
		_by_sights = not _is("Shotgun") and far > _limit * 1.1 and (_clock - _news_at < 8.0 or _sure_there() > 0.3) and _keeps_looking(2.2, 4.5)
	return _by_sights

func _gone_for() -> float:
	return _clock - float(known.get(_target, {}).get("last", -9.0))

## Behind the sights one sees only a little of what is in front, so nobody stands like that for long with nobody there: on a corner from his post,
## for some seconds, and then a look beside it. Whoever walks, or hears something beside him, has the whole picture.
var _keeps_until: float = -9.0
var _keeps: bool = false
func _keeps_looking(least: float, most: float) -> bool:
	if not _arrived() or body.velocity.length() > 1.0 or not doing in [Doing.HOLD, Doing.WATCH, Doing.COVER] or _beside_him():
		_keeps = false
		_keeps_until = -9.0
		return false
	if not _keeps and _clock < _caught_until:
		return false      # something moves there: first he wants to know what it is
	if _clock > _keeps_until:
		_keeps = not _keeps
		_keeps_until = _clock + (rng.randf_range(least, most) if _keeps else rng.randf_range(0.5, 1.0))
	return _keeps

## A noise close by that the sights would not show.
func _beside_him() -> bool:
	if _clock - _pricked > 1.2 or not _noise.is_finite():
		return false
	var to: Vector3 = (_noise - eyes()) * Vector3(1, 0, 1)
	return to.normalized().dot(gaze_way()) < cos(deg_to_rad(Weapons.width_of_view(data["class"], 1.0) * 0.5))

func _fight() -> void:
	var m: Dictionary = known[_target]
	var far: float = body.global_position.distance_to(m["at"])
	if doing != Doing.FIGHT:
		_do(Doing.FIGHT, 0.0)
		_way = []
		_side_left = 0.0
		_still_until = -9.0
		if rng.randf() < 0.5:
			_side = -_side
	body.arms.want_aim = has_gun()   # while he loads the gun stays down, but he does not turn his back
	if Items.weapon(main)["class"] == "Shotgun" and far > lerpf(13.0, 10.0, craft()) and not body.frozen and _clock > _storms_until and _clock - _covers_asked > lerpf(1.5, 0.8, craft()) and left_in(main)[0] > 0 and rng.randf() < 0.25 + 0.6 * wits() and (_go_behind(m["at"], 0.0, lerpf(3.5, 6.0, craft())) or (rng.randf() < craft() and _leap_into_cover(m["at"]))):
		_near_from = _clock   # across the yard he can only lose: one step out of their sight, and nearer from there. A longer way would only show his back
		return
	if Items.weapon(main)["class"] == "Shotgun" and far > 12.0 and _clock - _hurt_at < 1.5 and rng.randf() < 0.1 * wits() and _smoke_out(m["at"]):
		return
	if _swapped_at < 0.0 and _choose_weapon(m, far):
		return
	var hurt: bool = not (_is("Shotgun") and far < 10.0 and rounds > 0) and _clock - _hurt_at < 1.2 and body.health < 30.0 + 45.0 * float(temper["care"])
	if (_loading > 0.0 or (has_gun() and rounds <= 0) or hurt) and _clock - _covers_asked > 1.0 and not body.frozen:
		# With a round in the gun he shows nobody his back for a long way: a step or two, or he fights it out.
		if _go_behind(m["at"], 0.0, 4.0 if rounds > 0 and _loading <= 0.0 else 9.0):
			return
	if has_gun() and rounds <= 0 and _loading <= 0.0:
		_reload()
	if body.frozen:
		return
	if _clock > _storms_until and (_hit_from_beside() or _one_at_a_time(far)):
		return
	if _is("Shotgun") and _close_in(m["at"], far):
		return
	_maybe_leap(far)
	if _jump_to_cover(m["at"], far):
		return
	if _find_nook(m["at"], far):
		return
	if _is("Sniper") and far > 9.0 and not _fast and _duck_away(m["at"]):
		return
	_dance(m["at"], far)

## They shoot while they step aside, come closer or give way. One step follows the other, of uneven length, and not always to the other side.
## Whoever knows less stops more often to think about it.
func _dance(at: Vector3, far: float) -> void:
	_side_left -= THINK
	var loads: bool = _loading > 0.0
	if (_clock < _still_until and not loads) or (not _arrived() and _side_left > 0.0):
		return
	crouched = false
	var marksman: bool = _is("Sniper") and far > 9.0
	if not loads and _arrived() and _clock - _still_until > 0.6 and rng.randf() < (0.35 if marksman else lerpf(0.55, 0.05, wits())):
		_still_until = _clock + (rng.randf_range(0.4, 0.9) if marksman else rng.randf_range(0.10, 0.72) * lerpf(1.0, 0.45, wits()))   # feet stop at once
		_way = []
		crouched = far > 9.0 and rng.randf() < 0.35 and _free_line(1.62 - CROUCH, at)
		return
	var to: Vector3 = ((at - body.global_position) * Vector3(1, 0, 1)).normalized()
	var across: Vector3 = Vector3.UP.cross(to)
	_legs += 1
	if rng.randf() < 0.42 + 0.18 * _legs:
		_side = -_side
		_legs = 0
	var mate: Vector3 = _nearest_mate()
	if mate.is_finite() and mate.distance_to(body.global_position) < 4.0:
		_side = -1.0 if (mate - body.global_position).dot(across) > 0.0 else 1.0   # away from each other: two in one place are one target
	var best: float = near()
	var dice: float = rng.randf()
	var long: float = lerpf(0.7, 3.4, dice * dice) * lerpf(1.25, 0.85, float(LIVELY.get(data["class"], 0.7)))   # mostly short, now and then a long one
	var go: Vector3 = across * _side * long
	if far > best * 1.5:
		go += to * rng.randf_range(0.5, 2.0)
	elif far < best * 0.5:
		go -= to * rng.randf_range(0.4, 1.6)
	else:
		go += to * rng.randf_range(-0.4, 0.4)
	for way: Vector3 in [go, go - across * 2.0 * go.dot(across), go * 0.5, across * -_side * 0.8]:
		var there: Vector3 = body.global_position + way
		if squad.nav.free_way(body.global_position, there):
			_way = PackedVector3Array([there])
			_step = 0
			_side_left = way.length() / Player.WALK + 0.15
			return
	_way = []
	_side_left = 0.2

## Peek and shot: is there a place one step away where the enemy cannot see him? Then he works from there: out, a burst, and in again.
func _find_nook(at: Vector3, far: float) -> bool:
	if _clock < _nook_asked or far < lerpf(7.0, 5.5, craft()) or not has_gun() or _is("Shotgun") or (_is("Sniper") and rng.randf() > craft()) or _loading > 0.0:
		return false
	_nook_asked = _clock + rng.randf_range(1.0, 2.2) * lerpf(1.0, 0.5, craft())
	if rng.randf() > 0.15 + 0.60 * wits() + 0.20 * craft():
		return false
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var from: Vector3 = at + Vector3.UP * 1.62
	var start: float = rng.randf() * TAU
	for far_off: float in [0.9, 1.5]:
		for i: int in 8:
			var to: Vector3 = body.global_position + Vector3(cos(start + TAU * i / 8.0), 0, sin(start + TAU * i / 8.0)) * far_off
			if not squad.nav.free_way(body.global_position, to):
				continue
			var hidden: bool = true
			for part: Vector3 in [to + Vector3.UP * 1.60, to + Vector3.UP * 0.9, to + eyes() - body.global_position]:   # the head reaches out over the gun
				hidden = hidden and not space.intersect_ray(Ray.make(from, part)).is_empty()
			if hidden:
				_nook = to
				_out = body.global_position
				_last_out = _out
				_shots_out = fired
				_peeks = rng.randi_range(2, 5)
				_inside = false
				_phase_until = _clock + rng.randf_range(0.25, 0.7)
				_way = []
				crouched = false
				return true
	return false

## Goes on with it, also in the moments in which nobody is to be seen. Returns false when it is over.
func _work_the_corner() -> bool:
	if not _nook.is_finite():
		return false
	var seen: bool = sees(_target)
	if _target < 0 or not known.has(_target) or not has_gun() or blind > 0.0 or body.frozen or _far_to(_spot if _spot.is_finite() else _nook) < lerpf(5.0, 3.5, craft()) or not doing in [Doing.FIGHT, Doing.HOLD, Doing.HUNT]:
		return _leave_corner()
	if doing != Doing.FIGHT:
		_do(Doing.FIGHT, 0.0)
	body.arms.want_aim = _loading <= 0.0
	_pace = Player.RUN
	var at: Vector3 = known[_target]["at"]
	_pre_aim = at + Vector3.UP * HEAD_AT if rng.randf() < 0.5 + craft() and not seen else Vector3.INF
	if _inside:
		if _drew_at > _baited_at and _baited_at > _clock - 1.3 and _loading <= 0.0:
			_phase_until = _clock      # he has fired at the shoulder: out, before his next one
			_baited_at = -9.0
			drew += 1
		if rounds < int(data["magazine"]) * 0.35 and spare > 0 and _loading <= 0.0:
			_reload()   # in here nobody shoots at him meanwhile
		if _loading > 0.0 and seen and _arrived():
			return _leave_corner()   # in here he can be seen after all
		if _loading > 0.0 or _clock < _phase_until:
			return true
		_peeks -= 1
		if _peeks <= 0:
			return _leave_corner()
		# Where he was seen the last time they are waiting for him: another side of the same thing, the same side but low, or in the air.
		if _peeks_done > 0 and rng.randf() < 0.35 * craft() and _jump_for_a_look(at):
			return true
		if rng.randf() < craft() * (0.35 if not _is("Sniper") else 0.0) and _far_to(at) < 20.0 and _leap_into_cover(at):
			return true      # past the opening and behind the next thing, with the gun on him all the way
		if rng.randf() < 0.20 + 0.80 * craft():
			var other: Vector3 = _another_out(at)
			if other.is_finite():
				_out = other
				crouched = false
			elif not crouched and rng.randf() < craft() and _free_from(_out + Vector3.UP * (1.62 - CROUCH), at):
				crouched = true
			elif _peeks_done > 0 and rng.randf() < 0.7 * craft():
				return _leave_corner()       # there is only this one way out of here: he comes from somewhere else
			else:
				crouched = false
		_inside = false
		_peeks_done += 1
		looks_out += 1
		same_corner += 1 if _peeks_done > 1 and _out.distance_to(_last_out) < 0.9 and crouched == _was_low else 0
		_last_out = _out
		_was_low = crouched
		_shots_out = fired
		var along: Vector3 = (_out - _nook).normalized()
		var there: Vector3 = _out + along * rng.randf_range(-0.10, 0.45)   # never quite the same place
		_go_step(there if squad.nav.free_way(body.global_position, there) else _out)
		# Now and then only the shoulder shows, to draw a shot. Most of all when the other one has a slow gun, as far as he has heard it.
		var draws: bool = wits() > 0.6 and rng.randf() < 0.18 + 0.22 * craft()
		_phase_until = _clock + (rng.randf_range(0.18, 0.28) if draws else rng.randf_range(0.45, 0.95))
		if draws:
			baits += 1
			_baited_at = _clock
		return true
	if fired > _shots_out and not Items.is_automatic(data) and (_is("Sniper") or fired - _shots_out >= 3):
		_phase_until = minf(_phase_until, _clock)       # a slow gun has said what it had to say
	elif _is("Sniper") and seen and _since_shot > 1.3 and _clock < _phase_until + 1.2:
		return true      # and it needs a still hand first
	if _clock < _phase_until or (seen and _burst > 0):
		if _arrived() and not _is("Sniper"):   # not a post to shoot at: he keeps shifting out there
			var along: Vector3 = (_out - _nook).normalized()
			var across: Vector3 = Vector3.UP.cross(along) * (1.0 if rng.randf() < 0.5 else -1.0)
			for to: Vector3 in [along * rng.randf_range(-0.35, 0.80), along * 0.75, along * -0.35, across * 0.5, across * -0.5]:   # never on the spot
				if (_out + to).distance_to(body.global_position) > 0.3 and squad.nav.free_way(body.global_position, _out + to):
					_go_step(_out + to)
					break
		return true
	if not seen and _clock - float(known[_target]["last"]) > 1.6:
		return _leave_corner()   # they are gone
	_inside = true
	crouched = false
	_phase_until = _clock + (rng.randf_range(0.45, 1.10) + 0.5 * (1.0 - wits())) * lerpf(1.0, 0.7, craft()) + (1.43 - minf(1.43, _since_shot) if _is("Sniper") else 0.0)
	_go_step(_nook)
	return true

## Another side of what hides him, from which he sees the same place: as far as he can get from the one he used last, and out of their line on the
## way there. INF: there is none.
func _another_out(at: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	var most: float = 0.9
	for far_off: float in [0.9, 1.4, 2.0, 2.7]:
		for i: int in 12:
			var to: Vector3 = _nook + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * far_off
			var value: float = minf(to.distance_to(_last_out), 2.5) - 0.3 * far_off
			if value > most and to.distance_to(_last_out) > 0.95 and squad.nav.free_way(_nook, to) and _free_from(to + Vector3.UP * 1.62, at):
				most = value
				best = to
	return best

## From an eye there to the chest of somebody who stands at that place.
func _free_from(eye: Vector3, at: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, at + Vector3.UP * CHEST)).is_empty()

func _out_of_sight(at: Vector3, from: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var eye: Vector3 = from + Vector3.UP * 1.62
	return not space.intersect_ray(Ray.make(eye, at + Vector3.UP * 1.6)).is_empty() and not space.intersect_ray(Ray.make(eye, at + Vector3.UP * 0.9)).is_empty()

## Nobody jumps far from a quiet walk.
func _gait() -> float:
	return Player.RUN if not _jump.is_empty() else super()

## On his way in, or about to jump, he does not stop for a shot.
func _steady() -> bool:
	return _jump.is_empty() and not (_nook.is_finite() and _inside) and super()

var _last_out: Vector3 = Vector3.INF
var _was_low: bool = false
var _shots_out: int = 0
var _peeks_done: int = 0
var _baited_at: float = -9.0
# for the tests and the measurements
var looks_out: int = 0           # how often he has come out of a corner
var same_corner: int = 0         # and how often where he had been seen the time before
var baits: int = 0               # only a shoulder
var drew: int = 0                # and the other one has fired at it

func _go_step(to: Vector3) -> void:
	_way = PackedVector3Array([to])
	_step = 0

func _leave_corner() -> bool:
	_nook = Vector3.INF
	_pre_aim = Vector3.INF
	_peeks_done = 0
	_nook_asked = _clock + rng.randf_range(1.5, 4.0)
	_side_left = 0.0
	return false

## The other thing to do with a shotgun: in through the narrow ways before they expect it. Mostly behind something that he throws: a flash or an
## M67, and then at once in, or smoke, into the cloud himself, and out of it at whoever is near. Rather with a mate at his side, and not over open
## ground without any of that. How well he picks the moment follows his wits. Returns true while he storms.
func _storm() -> bool:
	var far: float = _far_to(_spot)
	if _clock < _storms_until:
		if _loading > 0.0 or rounds <= 1 or body.health < 25.0:
			_storms_until = -9.0
			return false
		if _opened_at > _clock and (_eye_line(_spot) or far < 7.0):
			# It has not gone off yet: not a step further, behind the last corner.
			_way = []
			return true
		_hunt()
		_pace = Player.RUN
		_ran_at = _clock
		return true
	if _clock < _storm_asked or _loading > 0.0 or rounds < 3 or body.health < 40.0 or body.frozen or far < 4.0 or far > 23.0 + 6.0 * craft() or not order.is_empty():
		return false
	_storm_asked = _clock + rng.randf_range(1.5, 3.0) * lerpf(1.0, 0.5, craft())
	var line_in: PackedVector3Array = squad.nav.way(body.global_position, _spot, true)
	if line_in.is_empty() or BotNav.length_of(line_in, body.global_position) > 32.0 + 8.0 * craft():
		return false
	var open: float = 0.0
	for p: Vector3 in line_in:
		open += float(squad.nav.openness(p)) / line_in.size()
	var mate: Bot = null
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.body.fights and b.body.down < 0.0 and b.blind <= 0.0 and b._loading <= 0.0 and not b.sees(b._target) and not b._is("Sniper") and b.body.global_position.distance_to(body.global_position) < 9.0:
			mate = b
	var opener: String = _opener(far)
	var will: float = 0.10 + 0.42 * wits() + 0.14 * craft() + (0.25 if mate else 0.0) + (0.35 + 0.25 * wits() if opener != "" else 0.0) - 0.20 * float(temper["patience"]) - (0.12 * maxf(0.0, open - 3.0) * wits() if opener == "" else 0.0)
	if rng.randf() > will:
		return false
	_storms_until = _clock + far / 4.0 + 1.5
	_hurry = _storms_until - _clock
	storms += 1
	if mate:
		mate.called(_spot)   # come with me
	if opener != "":
		var goal: Vector3 = _opens_at[opener]
		_opens_until = _clock + 1.0
		if squad.plays.is_free(body.team, opener, goal) and _throw(opener, goal):
			openers[opener] = int(openers.get(opener, 0)) + 1
			var out: float = BotArms.RELEASE + Thrown.fuse_of(opener)
			_opened_at = _clock + out if opener != "fogbank" else -9.0
			_storms_until = _clock + out + far / 4.0 + 1.5
			_hurry = _storms_until - _clock
			if opener == "fogbank":
				_cloud = {"at": goal, "from": _clock + out + 0.8, "until": _clock + out + rng.randf_range(6.0, 9.5), "step": 0.0, "out": false}
			return true
		_opens_until = -9.0
	_hunt()
	_pace = Player.RUN
	return true

var openers: Dictionary = {}     # what he has gone in behind -> how often, for the tests
var _opened_at: float = -9.0     # when the thing goes off behind which he goes in
var _cloud: Dictionary = {}      # his own smoke: {at, from, until, step, out}

var _opens_at: Dictionary = {}
func _opener(far: float) -> String:
	_opens_at.clear()
	if not _can_throw() or rng.randf() > 0.45 + 0.55 * wits():
		return ""
	for what: String in grenades:
		var goal: Vector3 = Vector3.INF
		if what in ["whiteout", "squall"]:
			goal = goal_for(what, _spot)
		elif what == "fogbank" and far > 10.0:   # a few steps in front of them: from its edge he reaches them
			goal = goal_for(what, body.global_position.lerp(_spot, clampf((far - 6.0) / far, 0.35, 0.85)))
		if goal.is_finite():
			_opens_at[what] = goal
	return _opens_at.keys()[rng.randi() % _opens_at.size()] if not _opens_at.is_empty() else ""

func _rush_in(seconds: float) -> void:
	if Items.weapon(main)["class"] == "Shotgun":
		_storms_until = _clock + seconds
		storms += 1

## In his own smoke nobody sees him, and he sees nobody. So he stands a step behind its edge, comes out for a moment on the side where they are,
## and goes at whoever is near then. Returns true while he does that.
func _lurk() -> bool:
	if _cloud.is_empty():
		return false
	var at: Vector3 = _cloud["at"]
	if _clock > float(_cloud["until"]) or not _is("Shotgun") or rounds <= 0 and spare <= 0 or body.frozen or _far_to(at) > 26.0:
		_cloud = {}
		return false
	if _clock < float(_cloud["from"]) - 0.6:
		return false              # it has to grow first: until then the way in goes on
	var seen: bool = sees(_target)
	if seen and _far_to(_spot) < 10.0 and _loading <= 0.0 and rounds > 0:
		return false              # now
	if doing != Doing.HUNT:
		_do(Doing.HUNT, 0.0)
	crouched = false
	_pace = Player.RUN
	if _far_to(at) > 3.4:
		if _way.is_empty() or _way[-1].distance_to(at) > 1.5:
			_walk_to(at)
			if _way.is_empty():
				_cloud = {}
				return false
		return true
	if rounds < 3 and spare > 0 and _loading <= 0.0:
		_reload()                 # nobody sees it in here
	var goal: Vector3 = _spot if _spot.is_finite() else squad.ground.at[squad.guess[body.team].hot[0][0]] if not squad.guess[body.team].hot.is_empty() else at + gaze_way() * 5.0
	var to: Vector3 = ((goal - at) * Vector3(1, 0, 1)).normalized()
	if _clock > float(_cloud["step"]) and (_arrived() or _clock > float(_cloud["step"]) + 0.5):
		_cloud["out"] = not _cloud["out"] and _loading <= 0.0
		_cloud["step"] = _clock + (rng.randf_range(0.5, 0.9) if _cloud["out"] else rng.randf_range(0.5, 1.3))
		var side: Vector3 = Vector3.UP.cross(to) * rng.randf_range(-2.2, 2.2)   # never at the same place
		var there: Vector3 = at + (to * 4.9 if _cloud["out"] else to * 2.2) + side
		if not squad.nav.free_way(body.global_position, there):
			there = at + to * (3.6 if _cloud["out"] else 1.0)
		if squad.nav.can_stand(there):
			_walk_to(there)
	return true

## The pump takes its time, and nobody has to stand in front of the enemy meanwhile: a step behind something near, or else away to the side, and
## when the next shell is in, out again on the other side. Returns true while that decides about the feet.
var _pump: Dictionary = {}       # {hide, came, until, out}
var _pumped: int = -1            # the shot after which he did it last
var strides: int = 0             # and how often he ran a long step aside instead
var hides: int = 0               # how often he was out of sight while he pumped
var steps_out: int = 0           # how often he came out on another side, for the tests
func _work_the_pump() -> bool:
	if not _is("Shotgun") or body.frozen or _target < 0 or not known.has(_target) or blind > 0.0 or rounds <= 0 or _loading > 0.0 or not _spot.is_finite():
		_pump = {}
		return false
	var far: float = _far_to(_spot)
	if _pump.is_empty():
		if _clock - float(known[_target]["last"]) > 0.4 or _since_shot > 0.3 or _pumped == fired or far < 3.0 or far > SHOT_REACH:
			return false
		_pumped = fired
		if rng.randf() > 0.25 + 0.70 * wits():
			return false
		var hide: Vector3 = _step_behind(known[_target]["at"], 1.6 if _fast else 3.0)
		if not hide.is_finite():
			return _step_wide(known[_target]["at"])   # nothing near, or no time for it: then out of the line of their sights
		hides += 1
		_pump = {"hide": hide, "came": body.global_position, "until": _clock + 2.2, "out": false}
		_go_step(hide)
	var ready: float = QUICK if _fast else 60.0 / float(data["rpm"])
	if _clock > float(_pump["until"]) or (_pump["out"] and (_pumped != fired or _arrived() and _since_shot > ready + 0.5)):
		_pump = {}
		return false
	if doing != Doing.FIGHT:
		_do(Doing.FIGHT, 0.0)
	_pace = Player.RUN
	crouched = false
	if not _pump["out"] and _since_shot > ready - 0.32:
		_pump["out"] = true
		_pump["until"] = _clock + 1.3
		var there: Vector3 = _other_side(known[_target]["at"], _pump["came"])
		steps_out += 1 if there.distance_to(_pump["came"]) > 1.2 else 0
		_go_step(there)
	return true

## A long step to the side while the gun is not ready, the next one mostly to the other side.
func _step_wide(at: Vector3) -> bool:
	var to: Vector3 = ((at - body.global_position) * Vector3(1, 0, 1)).normalized()
	var across: Vector3 = Vector3.UP.cross(to)
	var long: float = (QUICK if _fast else 60.0 / minf(100.0, float(data.get("rpm", 100.0)))) * rng.randf_range(2.6, 3.4)   # for the quick guns about two metres
	_side = -_side if rng.randf() < 0.75 else _side
	for side: float in [_side, -_side]:
		for share: float in [1.0, 0.6]:
			var there: Vector3 = body.global_position + (across * side + to * rng.randf_range(-0.15, 0.25)) * long * share
			if squad.nav.free_way(body.global_position, there):
				_side = side
				_side_left = long * share / Player.RUN + 0.05
				strides += 1
				if doing != Doing.FIGHT:
					_do(Doing.FIGHT, 0.0)
				_pace = Player.RUN
				crouched = false
				_go_step(there)
				return true
	return false

## One or two steps from here to where that one cannot see him.
func _step_behind(at: Vector3, most: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var from: Vector3 = at + Vector3.UP * 1.62
	var start: int = rng.randi() % 12
	for far_off: float in [0.9, 1.6, 2.3, 3.0]:
		if far_off > most:
			break
		for i: int in 12:
			var a: float = TAU * (i + start) / 12.0
			var to: Vector3 = body.global_position + Vector3(cos(a), 0, sin(a)) * far_off
			if squad.nav.free_way(body.global_position, to) and not space.intersect_ray(Ray.make(from, to + Vector3.UP * 1.6)).is_empty() and not space.intersect_ray(Ray.make(from, to + Vector3.UP * 0.9)).is_empty():
				return to
	return Vector3.INF

## From behind his cover the place to shoot from that is furthest from the one he came from.
func _other_side(at: Vector3, came: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var best: Vector3 = came
	var most: float = 0.8
	for far_off: float in [1.2, 1.9, 2.6]:
		for i: int in 12:
			var to: Vector3 = body.global_position + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * far_off
			var value: float = to.distance_to(came) - 0.35 * far_off
			if value > most and squad.nav.free_way(body.global_position, to) and space.intersect_ray(Ray.make(to + Vector3.UP * 1.62, at + Vector3.UP * CHEST)).is_empty():
				most = value
				best = to
	return best

func _hunt() -> void:
	pass

func _fresh_start() -> void:
	_pre_aim = Vector3.INF
	_peeks_done = 0
	_baited_at = -9.0
	_drew_at = -9.0
	_jump = {}
	_fly = Vector3.ZERO
	keen = -1
	_jump_asked = -9.0
	_alone_asked = -9.0

# ---------- hit, and nobody to be seen
var _dodged: float = -99.0       # the hit that he has answered already
## The head goes round to where it came from, and meanwhile the feet do not stay in that line: behind something that is a step or two away, or else to
## the side, as fast as he can. Returns true while that decides about them.
func _out_of_the_line() -> bool:
	if _clock - _hurt_at > 0.7 or body.frozen or not _spot.is_finite():
		return false
	if _dodged != _hurt_at:
		if _clock - _dodged < 0.7:
			return doing == Doing.FIGHT and not _arrived()
		_dodged = _hurt_at
		if rng.randf() > craft():
			return false
		if body.health < 75.0 and _go_behind(_spot, 0.0, 5.0):
			return true
		_do(Doing.FIGHT, 0.0)
		_pace = Player.RUN
		_side_left = 0.0
		_still_until = -9.0
		return _step_wide(_spot)
	return doing == Doing.FIGHT and not _arrived()

# ---------- after a shot that told everybody where he is
var _killed_at: float = -99.0
var moves_on: int = 0            # for the tests
func scored(with: String) -> void:
	super(with)
	_killed_at = _clock

## Somebody is down, and everybody has heard from where. Nobody stays there: a few metres on, out of sight of those he knows of, and the magazine
## filled on the way. Returns true when he goes.
func _move_on() -> bool:
	if _clock - _killed_at > 0.8 or body.frozen or doing == Doing.COVER or _clock < _storms_until:
		return false
	_killed_at = -99.0
	if rng.randf() > 0.95 * craft():
		return false
	var from: Vector3 = _spot if _spot.is_finite() else body.global_position + gaze_way() * 9.0
	if not (_go_behind(from, 0.0, 4.5) or _go_to_den(5.0)) or _way.is_empty() or _way[-1].distance_to(body.global_position) < 1.5:
		return _step_wide(from)      # nothing near to get behind: at least not on the same spot
	_for = minf(_for, BotNav.length_of(_way, body.global_position) / Player.RUN + rng.randf_range(0.3, 0.8))
	moves_on += 1
	return true

# ---------- more than one
## With two in front of him he goes to where only one of them can see him, a step or two away, and then it is one against one, twice. With three, or
## with two and little left, he gets out of there. Returns true when that decides about his feet.
## Busy with one, and another one hits him from the side: out of sight of both. If there is nothing near, he turns to the new one, unless the one in
## front of him is looking at him as well.
func _hit_from_beside() -> bool:
	if _clock - _beside_at > 0.5 or body.frozen:
		return false
	_beside_at = -9.0
	if rng.randf() > craft():
		return false
	var his: Vector3 = known[_target]["at"]
	if _go_behind(his, 0.0, 6.0) and _out_of_sight(_way[-1], _beside):
		backed += 1
		return true
	if doing == Doing.COVER:
		_do(Doing.FIGHT, 0.0)
	return _leap_into_cover(_beside) or _step_wide(_beside)

var _alone_asked: float = -9.0
var singled: int = 0             # how often he has done the one
var backed: int = 0              # and the other, for the tests
func _one_at_a_time(far: float) -> bool:
	if _clock < _alone_asked:
		return false
	var all: Array[Vector3] = []
	for n: int in known:
		if known[n]["visible"] and squad.alive(n) and n != _target:
			all.append(known[n]["at"])
	if all.is_empty():
		return false
	_alone_asked = _clock + 0.5
	if rng.randf() > 0.10 * wits() + 0.90 * craft():
		return false
	if (all.size() >= 2 or body.health < 45.0) and not (_is("Shotgun") and far < 5.0) and _go_behind(known[_target]["at"], 0.0, 8.0) and _in_view_of(all, _way[-1], 1.62 - CROUCH if _low_cover else 1.62) == 0:
		backed += 1
		return true
	var his: Vector3 = known[_target]["at"]
	var best: float = 1e9
	var found: Vector3 = Vector3.INF
	var start: float = rng.randf() * TAU
	for far_off: float in [0.8, 1.6, 2.6, 3.6]:
		for i: int in 10:
			var to: Vector3 = body.global_position + Vector3(cos(start + TAU * i / 10.0), 0, sin(start + TAU * i / 10.0)) * far_off
			if far_off >= best or not squad.nav.free_way(body.global_position, to):
				continue
			var eye: Vector3 = to + Vector3.UP * 1.62
			var seen_by: int = 0 if _out_of_sight(to, his) else (1 if _free_from(eye, his) else 2)   # 2: only the top of a head
			for a: Vector3 in all:
				seen_by += 1 if seen_by < 2 and not _out_of_sight(to, a) else 0
			if seen_by == 1:
				best = far_off
				found = to
	if not found.is_finite():
		return false
	singled += 1
	_way = PackedVector3Array([found])
	_step = 0
	_side_left = best / Player.RUN + 0.1
	crouched = false
	return true

# ---------- in the air
const FLIES: float = 2.0 * Player.JUMP / Player.GRAVITY     # seconds from the floor to the floor
var _jump: Dictionary = {}       # {kind, dir, land, speed, until, off, from}
var _jump_asked: float = -9.0
var jumps: Dictionary = {}       # kind -> how often, for the tests
var landed_safe: int = 0         # how often he came down where the one he jumped away from could not see him

## Room over his head, and a flat floor: not on the ramps, not in the loft.
func _may_leap(here: Vector3) -> bool:
	return here.y < 0.1 and body.air <= 0.0 and not (absf(here.x) < 12.0 and here.z < -13.5) and body.get_world_3d().direct_space_state.intersect_ray(Ray.make(here + Vector3.UP * 1.5, here + Vector3.UP * 2.9)).is_empty()

## Forward, jump, shoot, and down behind something: where he lands is worked out before his feet leave the floor. Only where that place is out of
## sight of the one he fights, the way through the air is free, and he sees him from up there.
func _jump_to_cover(at: Vector3, far: float) -> bool:
	if _clock < _jump_asked or not has_gun() or _loading > 0.0 or rounds <= 0 or far < 3.0 or far > 22.0 or body.frozen or body.air > 0.0:
		return false
	_jump_asked = _clock + rng.randf_range(1.2, 2.4)
	# To get away from a fight that lasts, or while the gun is busy. Short guns like it from near, the long ones hardly.
	var likes: float = {"Shotgun": 0.85, "SMG": 0.85, "Pistol": 0.75, "Rifle": 0.50, "Sniper": 0.30}.get(data["class"], 0.3)
	if rng.randf() > craft() * (likes + (0.25 if _clock - _hurt_at < 0.8 else 0.0)):
		return false
	return _leap_into_cover(at)

func _leap_into_cover(at: Vector3) -> bool:
	var here: Vector3 = body.global_position
	if not _may_leap(here) or here.distance_to(at) > float(IN_AIR.get(data["class"], 6.0)) + (4.0 if not _is("Sniper") else 12.0):
		return false         # where he cannot hit anything from up there he would only be a target
	var start: int = rng.randi() % 16
	for i: int in 16:
		var a: float = TAU * (i + start) / 16.0
		var dir: Vector3 = Vector3(cos(a), 0, sin(a))
		var speed: float = pressed(dir, Player.RUN).length() / (Player.AIMING if body.arms.scope > 0.4 else 1.0)
		var land: Vector3 = here + dir * (speed * FLIES + 0.25)
		if dir.dot((at - here).normalized()) > 0.75 or not squad.nav.free_way(here, land) or not _out_of_sight(land, at):
			continue
		var over: Vector3 = here + dir * (speed * FLIES * 0.45)
		if not _free_from(over + Vector3.UP * 2.3, at) or not body.get_world_3d().direct_space_state.intersect_ray(Ray.make(here + Vector3.UP * 2.6, over + Vector3.UP * 2.6)).is_empty():
			continue
		_jump = {"kind": "cover", "dir": dir, "land": land, "speed": speed * 0.85, "until": _clock + 0.5, "off": false, "from": at}
		_way = PackedVector3Array([land])
		_step = 0
		_pace = Player.RUN
		crouched = false
		keen = _target
		return true
	return false

## From behind his corner: up, half a metre out, and back in the air, to see where the other one is or to make him fire. Nobody hits that easily,
## and he comes down where he was.
const HOP: float = 2.9           # metres per second with which he leaves the floor: the keys bring him back in the time that he flies
var _look_asked: float = -9.0
## Behind something, and somebody is known to be about there but not to be seen: now and then a jump to see whether he still is.
func _wonders() -> bool:
	if _clock < _look_asked or _target < 0 or not _spot.is_finite() or _loading > 0.0 or body.frozen or not _arrived() or not has_gun() or _clock - _hurt_at < 1.0:
		return false
	_look_asked = _clock + rng.randf_range(1.0, 2.5)
	var far: float = _far_to(_spot)
	return far > 7.0 and far < 36.0 and rng.randf() < 0.40 * craft() and _jump_for_a_look(_spot)

func _jump_for_a_look(at: Vector3) -> bool:
	var here: Vector3 = body.global_position
	if not _may_leap(here) or not _arrived():
		return false
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for i: int in 9:
		var dir: Vector3 = Vector3.ZERO if i == 0 else Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))   # first straight up: over a low thing that is enough
		var out: Vector3 = here + dir * 0.55
		if (i > 0 and not squad.nav.can_stand(out)) or not space.intersect_ray(Ray.make(out + Vector3.UP * 2.35, at + Vector3.UP * HEAD_AT)).is_empty():
			continue
		_jump = {"kind": "look", "dir": dir, "land": here, "speed": 1.5 if i > 0 else 0.0, "until": _clock + 0.4, "off": false, "from": at}
		_go_step(out) if i > 0 else _go_step(here)
		crouched = false
		keen = _target
		return true
	return false

## Goes on with a jump once it is decided. Returns true while nothing else counts.
func _jumping() -> bool:
	if _jump.is_empty():
		return false
	if not _jump["off"]:
		if _clock > float(_jump["until"]):
			_end_jump()
			return false
		if doing != Doing.FIGHT:
			_do(Doing.FIGHT, 0.0)
		return true
	if body.air > 0.0 or body._rise > 0.0:
		return true
	# Down again.
	var kind: String = _jump["kind"]
	var from: Vector3 = _jump["from"]
	if _out_of_sight(body.global_position, from):
		landed_safe += 1
	_end_jump()
	_way = []
	if kind == "cover":
		_settle_in(false, rng.randf_range(0.4, 0.9) + (1.0 if _needs_load(0.4) else 0.0))
		_jump_asked = _clock + rng.randf_range(2.5, 5.0)
	else:
		_baited_at = _clock - 0.3
		if not _nook.is_finite():
			_do(Doing.HOLD, rng.randf_range(0.5, 1.2))
		_phase_until = _clock + rng.randf_range(0.15, 0.5)
	return true

func _end_jump() -> void:
	_jump = {}
	_fly = Vector3.ZERO
	keen = -1

## Every picture, for the moment to leave the floor lies between two thoughts.
func _take_off() -> void:
	if _jump.is_empty() and _fly != Vector3.ZERO and body.air <= 0.0 and body._rise <= 0.0:
		_fly = Vector3.ZERO      # down again
	if _jump.is_empty() or _jump["off"] or body.air > 0.0:
		return
	var dir: Vector3 = _jump["dir"]
	if body.velocity.dot(dir) < float(_jump["speed"]) and dir != Vector3.ZERO:
		return
	_jump["off"] = true
	jumps[_jump["kind"]] = int(jumps.get(_jump["kind"], 0)) + 1
	_fly = dir if _jump["kind"] == "cover" else -dir
	if _jump["kind"] == "look":
		wish = dir * HOP         # the key is only tapped, and then the other one is down
		body.velocity = body.velocity.limit_length(HOP)
	body.leap()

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
		var bold: bool = (_clock < _storms_until and far < 18.0) or far < 10.5 + 2.5 * (1.0 - float(temper["care"])) + 3.0 * craft() or _clock < _open_until or (far < 17.0 and squad.faces(_target).dot(to_me) < 0.3)
		if not bold and _clock - _covers_asked > 0.8 and _go_behind(at, 0.0):
			return true
		_rush = rng.randf_range(0.45, 0.75)
		_side = -_side
		var to: Vector3 = ((at - body.global_position) * Vector3(1, 0, 1)).normalized()
		var step: Vector3 = body.global_position + to * 2.6 + Vector3.UP.cross(to) * _side * 1.5
		_way = PackedVector3Array([step]) if squad.nav.free_way(body.global_position, step) else squad.nav.way(body.global_position, at, true)
		_step = 0
	_pace = Player.RUN
	_ran_at = _clock
	crouched = false
	return true

## Who comes running with a shotgun sometimes jumps for the last steps and shoots in the air: hard to follow with the sights. The better he is,
## the more often he tries. It costs him what it costs everybody: in the air the shot scatters, and the landing can be heard.
func _maybe_leap(far: float) -> void:
	if data["class"] in ["SMG", "Pistol"] and far > 1.8 and far < 7.5 and _clock > _leap_asked and rounds > 0 and _loading <= 0.0 and body.velocity.length() > 1.8 and not body.frozen:
		_leap_asked = _clock + rng.randf_range(2.0, 3.5)   # from near, on his way to the side: hard to follow
		if rng.randf() < 0.75 * craft() and _may_leap(body.global_position):
			leaps += 1
			_fly = body.velocity.normalized()
			body.leap()
		return
	if not _is("Shotgun") or far > 5.0 or far < 1.8 or _clock - maxf(_ran_at, minf(_storms_until, _clock)) > 1.2 or _clock < _leap_asked or rounds <= 0 or _loading > 0.0 or body.velocity.length() < 2.0:
		return
	_leap_asked = _clock + 2.5
	if rng.randf() < 0.5 * pow(wits(), 1.3) and _may_leap(body.global_position):
		leaps += 1
		body.leap()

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
