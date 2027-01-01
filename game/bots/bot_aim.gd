class_name BotAim
extends BotSenses
## Where a fighter points and when he shoots. The aim moves like a hand does.

var fired: int = 0
var _post: Dictionary = {}       # the place a marksman watches from: {at, spots}
var _watch_at: Vector3 = Vector3.INF
var _drawing: float = 0.0
var _watch: float = 0.0          # the way to look while waiting for nobody in particular
var pitch: float = 0.0
var recoil: Vector2 = Vector2.ZERO   # degrees, as for the player
var _turning: Vector2 = Vector2.ZERO
var _off: Vector2 = Vector2.ZERO
var _off_to: Vector2 = Vector2.ZERO
var _off_left: float = 0.0
var _run: Vector3 = Vector3.ZERO     # how the target moves, as far as the eye has understood it
var _head: bool = false
var _heat: float = 0.0
var _in_a_row: int = 0
var _pause: float = 0.0

# the quick shot
const QUICK: float = 0.60        # seconds from one shot to the next with Q Q, as measured for the player
var _swapped_at: float = -1.0    # when he began to change to the pistol and back

# throwing
var _throw_speed: Vector3 = Vector3.ZERO
var _look_off: float = 0.0       # seconds to keep the eyes away from a flash
var _look_off_from: Vector3 = Vector3.ZERO

## Where the gun (or, with the gun down, the body) turns to.
func facing() -> float:
	if body.arms.aim > 0.05 or body.arms.want_aim or doing == Doing.THROW or (not has_gun() and sees(_target)):
		return yaw
	if _look_off > 0.0:
		return atan2(body.global_position.x - _look_off_from.x, body.global_position.z - _look_off_from.z)
	if wish.length() > 0.3:
		return atan2(wish.x, wish.z)
	# His back to the wall and his face to where somebody would come from.
	return _guard_way if _clock < _guard_until and _guard_way != INF else heading()

func _off_target() -> float:
	var to: Vector3 = _aim_point() - eyes()
	return Vector2(angle_difference(yaw, atan2(to.x, to.z)), asin(clampf(to.normalized().y, -1, 1)) - pitch).length()

func _aim_point() -> Vector3:
	if sees(_target):
		return _track
	if doing == Doing.WATCH and _watch_at.is_finite() and _way.is_empty():
		return _watch_at
	if _clock < _guard_until and _guard_way != INF:
		return eyes() + Vector3(sin(_guard_way), -0.04, cos(_guard_way)) * 6.0
	var ahead: float = _watch if doing == Doing.HOLD else (yaw if wish.length() < 0.5 else atan2(wish.x, wish.z))
	if _spot.is_finite():
		_watch = atan2(_spot.x - body.global_position.x, _spot.z - body.global_position.z)   # and there he goes on looking when it is forgotten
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
		goal_yaw = heading()
		goal_pitch = 0.0
	var w: float = float(k["turn"])
	var calm: bool = not seen and not _spot.is_finite() and _clock - _hurt_at > 2.0 and not _is("Sniper")
	if calm:
		w *= 0.55
	var off: Vector2 = Vector2(angle_difference(yaw, goal_yaw + deg_to_rad(_off.x)), goal_pitch + deg_to_rad(_off.y) - pitch)
	var along: Vector2 = Vector2.ZERO
	if seen and _look_off <= 0.0:
		var flat: Vector2 = Vector2(want.x, want.z)
		along.x = (_run.x * flat.y - _run.z * flat.x) / maxf(flat.length_squared(), 1.0) * (0.55 + 0.5 * float(k["control"]))
	_turning += (off * w * w - (_turning - along) * 2.0 * 0.74 * w) * delta
	_turning = _turning.limit_length(9.0 if not calm else 3.6)
	yaw = wrapf(yaw + _turning.x * delta, -PI, PI)
	pitch = clampf(pitch + _turning.y * delta, -1.2, 1.2)

func _stance() -> String:
	var v: float = body.velocity.length()
	if body.air > 0.0:
		return "air"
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
	if body.arms.id != body.weapon_id:
		waits_for = "hands"
		return   # the pistol of a quick shot is in the hands
	var gap: float = QUICK if _fast else 60.0 / float(data["rpm"])
	var single: bool = not Items.is_automatic(data)
	var seen: bool = sees(_target)
	var far: float = eyes().distance_to(_aim_point())
	# Right after somebody has gone behind a corner the burst still goes on for a moment.
	var just_gone: bool = not seen and _target >= 0 and known.has(_target) and _clock - float(known[_target]["last"]) < 0.35 + 0.35 * wits()
	if blind > 0.0 or (seen and squad.is_safe(_target)):
		seen = false   # nobody wastes a round on somebody who blinks
	if _burst <= 0:
		waits_for = _holds_fire(seen, far)
		_eager = _eager + delta if waits_for == "aim" else 0.0
		if not waits_for.is_empty():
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
		if not (seen or just_gone) or squad.mate_in_line(self, dir, far if _is("Sniper") else 1.4):
			_burst = 0
			_pause = 0.15
			return
		_one_shot()
		n += 1
		_since_shot -= gap
	if _burst <= 0:
		_pause = float(skill()["pause"]) * rng.randf_range(0.7, 1.5) * (0.6 if far < 7.0 else 1.0) * (0.5 if single else 1.0)

## Why there is no shot yet with an enemy in front of him, or nothing. None of it may last: whoever has an enemy in his sights shoots.
var waits_for: String = ""
var _eager: float = 0.0          # seconds in which he only tries to get his aim on them: soon he shoots all the same, and misses
func _holds_fire(seen: bool, far: float) -> String:
	if not seen:
		return "sight"
	if body.arms.aim < (0.85 if far > (5.0 if not _is("Shotgun") else 9.0) else 0.35):
		return "gun"
	if _pause > 0.0:
		return "pause"
	if _is("Sniper") and far > 5.0:
		if body.arms.scope < 0.95:
			return "scope"
		if _on_target < (0.85 - 0.45 * wits()) * (0.45 if _since_seen_from_watch() else 1.0):
			return "calm"
		if body.velocity.length() > 0.6:
			return "feet"   # a rifle like this is only true from a still hand
	if _is("Shotgun") and far > SHOT_REACH and _on_target < 0.5:
		return "reach"   # time to take the pistol, to go nearer or to get behind something. Whoever still stands there then shoots all the same
	# One shell has to do it: whoever has a shotgun waits until the middle of the pattern is on the body.
	var wide: float = 0.45 if not _is("Shotgun") else 0.30 - 0.14 * wits()
	if _off_target() > maxf(atan(wide / maxf(far, 0.5)), deg_to_rad(float(skill()["error"]) * (1.2 if _run.length() < 1.0 else 1.8))) * (1.0 + (maxf(0.0, _on_target - 1.2) if _is("Sniper") else (5.0 if Items.is_automatic(data) else 2.5) * maxf(0.0, _eager - 0.1))):
		return "aim"
	return ""

const SHOT_REACH: float = 15.5   # metres from which on a shotgun hardly hurts

## Somebody stepped into the scope while it was already on the spot.
func _since_seen_from_watch() -> bool:
	return not _post.is_empty() and _far_to(_post["at"]) < 1.2

## How many of his shots he cuts short like that. With the bolt it takes a good hand, with the pump even somebody ordinary does it now and then.
func quick_share() -> float:
	return smoothstep(0.62, 1.05, wits()) if data["class"] == "Sniper" else (0.97 * pow(wits(), 1.5) if data["class"] == "Shotgun" else 0.0)

func _one_shot() -> void:
	var cone: float = Ballistics.spread(data, _stance(), body.arms.scope > 0.6, _heat)
	squad.fire(self, yaw - deg_to_rad(recoil.x), pitch + deg_to_rad(recoil.y), cone)
	recoil += Ballistics.recoil_step(data, _in_a_row) * (1.0 - float(skill()["control"]))
	_heat += float(data["bloom"])
	_in_a_row += 1
	_burst -= 1
	rounds -= 1
	fired += 1
	# Those who know how change to the pistol and back at once: that is quicker than the bolt or the pump.
	_fast = rounds > 0 and rng.randf() < quick_share()
	_swapped_at = _clock if _fast else -1.0
	if data["class"] in ["Sniper", "Shotgun"] and not _fast and rounds > 0:
		body.arms.bolting = 0.0
	body.arms.kick = minf(1.6, body.arms.kick + (1.0 if data["class"] != "Shotgun" else 1.6))
