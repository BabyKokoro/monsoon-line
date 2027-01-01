class_name BotDuel
extends BotRounds
## What a fighter does with an enemy in sight: when he takes the sights and when not, how he steps from side to side, when he works from a
## corner, how a shotgun gets near and a marksman out of the line. How well he does it follows his wits, and so his rank.

## Metres up to which nobody needs the sights. What is not in the list is always aimed. Everybody has his own idea of it, see _use_sights().
const HIP: Dictionary = {"Rifle": 10.0, "SMG": 12.0, "Pistol": 8.0, "Shotgun": 10.0, "LMG": 10.0, "Machine pistol": 12.0, "Revolver": 8.0}
## How restless the feet are with each kind of gun: 1 for short steps and many turns.
const LIVELY: Dictionary = {"SMG": 1.0, "Pistol": 1.0, "Machine pistol": 1.0, "Shotgun": 0.9, "Rifle": 0.65, "Sniper": 0.4}

var storms: int = 0              # how often he has gone in like that
var _storms_until: float = -9.0
var _storm_asked: float = -9.0
var _rush: float = 0.0
var _ran_at: float = -9.0        # when he last ran at somebody
var _leap_asked: float = -9.0
var leaps: int = 0
var _near_from: float = -99.0    # when he last got out of a duel that was too far for him
var _back: Vector3 = Vector3.INF
var _side: float = 1.0
var _side_left: float = 0.0
var _still_until: float = -9.0
var _legs: int = 0               # steps to the same side in a row
# the sights
var _by_sights: bool = false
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
	if _by_sights:
		_by_sights = far > 2.5
	elif seen:
		_by_sights = _clock > _first and (far > _limit or (far > _limit * 0.6 and _on_target > 1.3))
	else:
		_by_sights = far > _limit * 1.2 and doing in [Doing.HOLD, Doing.WATCH, Doing.COVER, Doing.FIGHT]
	return _by_sights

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
	if Items.weapon(main)["class"] == "Shotgun" and far > 13.0 and not body.frozen and _clock - _covers_asked > 1.5 and left_in(main)[0] > 0 and rng.randf() < 0.25 + 0.6 * wits() and _go_behind(m["at"], 0.0, 3.5):
		_near_from = _clock   # across the yard he can only lose: one step out of their sight, and nearer from there. A longer way would only show his back
		return
	if Items.weapon(main)["class"] == "Shotgun" and far > 12.0 and _clock - _hurt_at < 1.5 and rng.randf() < 0.1 * wits() and _smoke_out(m["at"]):
		return
	if _swapped_at < 0.0 and _choose_weapon(m, far):
		return
	var hurt: bool = not (_is("Shotgun") and far < 10.0 and rounds > 0) and _clock - _hurt_at < 1.2 and body.health < 30.0 + 45.0 * float(temper["care"])
	if (_loading > 0.0 or (has_gun() and rounds <= 0) or hurt) and _clock - _covers_asked > 1.0 and not body.frozen:
		if _go_behind(m["at"], 0.0):
			return
	if has_gun() and rounds <= 0 and _loading <= 0.0:
		_reload()
	if body.frozen:
		return
	if _is("Shotgun") and _close_in(m["at"], far):
		return
	_maybe_leap(far)
	if _is("Sniper") and far > 9.0 and not _fast and _duck_away(m["at"]):
		return
	if _find_nook(m["at"], far):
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
	if _clock < _nook_asked or far < 7.0 or not has_gun() or data["class"] in ["Shotgun", "Sniper"] or _loading > 0.0:
		return false
	_nook_asked = _clock + rng.randf_range(1.0, 2.2)
	if rng.randf() > 0.15 + 0.60 * wits():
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
	if _target < 0 or not known.has(_target) or not has_gun() or blind > 0.0 or body.frozen or _far_to(_spot if _spot.is_finite() else _nook) < 5.0 or not doing in [Doing.FIGHT, Doing.HOLD, Doing.HUNT]:
		return _leave_corner()
	if doing != Doing.FIGHT:
		_do(Doing.FIGHT, 0.0)
	body.arms.want_aim = _loading <= 0.0
	_pace = Player.RUN
	if _inside:
		if rounds < int(data["magazine"]) * 0.35 and spare > 0 and _loading <= 0.0:
			_reload()   # in here nobody shoots at him meanwhile
		if _loading > 0.0 and seen and _arrived():
			return _leave_corner()   # in here he can be seen after all
		if _loading > 0.0 or _clock < _phase_until:
			return true
		_peeks -= 1
		if _peeks <= 0:
			return _leave_corner()
		_inside = false
		var along: Vector3 = (_out - _nook).normalized()
		var there: Vector3 = _out + along * rng.randf_range(-0.10, 0.45)   # never quite the same place
		_go_step(there if squad.nav.free_way(body.global_position, there) else _out)
		# Now and then only the shoulder shows, to draw a shot.
		_phase_until = _clock + (rng.randf_range(0.20, 0.30) if wits() > 0.6 and rng.randf() < 0.22 else rng.randf_range(0.45, 0.95))
		return true
	if _clock < _phase_until or (seen and _burst > 0):
		if _arrived():   # not a post to shoot at: he keeps shifting out there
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
	_phase_until = _clock + rng.randf_range(0.45, 1.10) + 0.5 * (1.0 - wits())
	_go_step(_nook)
	return true

func _go_step(to: Vector3) -> void:
	_way = PackedVector3Array([to])
	_step = 0

func _leave_corner() -> bool:
	_nook = Vector3.INF
	_nook_asked = _clock + rng.randf_range(1.5, 4.0)
	_side_left = 0.0
	return false

## The other thing to do with a shotgun: in through the narrow ways before they expect it. Rather with a mate at his side, best after a flash,
## and not over open ground. How well he picks the moment follows his wits. Returns true while he storms.
func _storm() -> bool:
	var far: float = _far_to(_spot)
	if _clock < _storms_until:
		if _loading > 0.0 or rounds <= 1 or body.health < 30.0:
			_storms_until = -9.0
			return false
		_hunt()
		_pace = Player.RUN
		_ran_at = _clock
		return true
	if _clock < _storm_asked or _loading > 0.0 or rounds < 3 or body.health < 45.0 or body.frozen or far < 4.0 or far > 21.0:
		return false
	_storm_asked = _clock + rng.randf_range(2.0, 4.0)
	var line: PackedVector3Array = squad.nav.way(body.global_position, _spot, true)
	if line.is_empty() or BotNav.length_of(line, body.global_position) > 30.0:
		return false
	var open: float = 0.0
	for p: Vector3 in line:
		open += float(squad.nav.openness(p)) / line.size()
	var mate: Bot = null
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.body.fights and b.body.down < 0.0 and b.blind <= 0.0 and b._loading <= 0.0 and not b.sees(b._target) and not b._is("Sniper") and b.body.global_position.distance_to(body.global_position) < 9.0:
			mate = b
	var will: float = 0.08 + 0.34 * wits() + (0.30 if mate else 0.0) - 0.25 * float(temper["patience"]) - 0.12 * maxf(0.0, open - 3.0) * wits()
	if rng.randf() > will:
		return false
	_storms_until = _clock + far / 4.0 + 1.5
	_hurry = _storms_until - _clock
	storms += 1
	if mate:
		mate.called(_spot)   # come with me
	if grenades.has("whiteout") and far > 8.0 and far < 17.0 and squad.may_throw(body.team) and rng.randf() < wits() and _throw("whiteout", _spot):
		_storms_until += 2.0
		return true
	_hunt()
	_pace = Player.RUN
	return true

func _hunt() -> void:
	pass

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
		var bold: bool = (_clock < _storms_until and far < 18.0) or far < 10.5 + 2.5 * (1.0 - float(temper["care"])) or _clock < _open_until or (far < 17.0 and squad.faces(_target).dot(to_me) < 0.3)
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
	if not _is("Shotgun") or far > 5.0 or far < 1.8 or _clock - maxf(_ran_at, minf(_storms_until, _clock)) > 1.2 or _clock < _leap_asked or rounds <= 0 or _loading > 0.0 or body.velocity.length() < 2.0:
		return
	_leap_asked = _clock + 2.5
	var here: Vector3 = body.global_position
	if rng.randf() < 0.5 * pow(wits(), 1.3) and here.y < 0.1 and not (absf(here.x) < 12.0 and here.z < -13.5) and body.get_world_3d().direct_space_state.intersect_ray(Ray.make(here + Vector3.UP * 1.5, here + Vector3.UP * 2.9)).is_empty():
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
