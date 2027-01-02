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
		return _off_the_flash()
	if wish.length() > 0.3:
		return atan2(wish.x, wish.z)
	# His back to the wall and his face to where somebody would come from.
	return _guard_way if _clock < _guard_until and _guard_way != INF else heading()

## As far away from a flash as it takes, on the side to which he looks already, and no further.
const AWAY: float = 2.1          # radians: from there on it does him the least harm, see Blasts.dazzle()
func _off_the_flash() -> float:
	var there: float = atan2(_look_off_from.x - body.global_position.x, _look_off_from.z - body.global_position.z)
	var off: float = angle_difference(there, yaw)
	return yaw if absf(off) > AWAY else there + (AWAY + 0.1) * (1.0 if off >= 0.0 else -1.0)

var side_looks: int = 0           # how often he has thought of an open side, for the tests
var _face: Vector3 = Vector3.INF  # the place at which he expects somebody to appear, at the height of a head
var _face_until: float = -9.0
var _faced: Dictionary = {}       # places he has just looked at -> when

## The sides of the place where he stands on which one of them can show by now, as [side, how likely]: he may have run there from his base or
## from where he was last seen, or somebody is believed to be near there. How soon that can be he works out like everybody who knows the map.
func _open_now(place: int) -> Array[Array]:
	var out: Array[Array] = []
	var g: BotGuess = squad.guess[body.team]
	var ground: BotMap = squad.ground
	for s: Dictionary in ground.sides(place, "ember" if body.team == "reef" else "reef"):
		var due: int = g.due(s["at"])
		if due == 0:
			continue
		var much: float = 1.2 * g.near(s["from"], 9.0) + (0.14 * mini(due, 3) if _comes_first(s, place) else 0.0)
		if much > 0.05:
			out.append([s, minf(1.0, much)])
	return out

## Are they sooner at that side than somebody of his own who runs there from his base? What lies behind him belongs to his mates.
func _comes_first(side: Dictionary, place: int) -> bool:
	return float(side["far"]) < squad.ground.walk(squad.guess[body.team].start_place(), side["at"]) * 1.25 + 4.0 or squad.ground.at[place].y > 2.4

## Is a mate looking after that side? He stands not too far off, sees the place and has his face that way.
func _kept_by_mate(side: Dictionary, place: int) -> bool:
	var ground: BotMap = squad.ground
	for e: Array in squad.lookouts(body.team):
		if e[0] == place or (e[1] as Vector3).distance_to(eyes()) < 0.6 or ground.at[e[0]].distance_to(ground.at[place]) > 20.0 or ground.seen(e[0], side["at"]) < 0.5:
			continue
		var to: Vector3 = (ground.at[side["at"]] - (e[1] as Vector3)) * Vector3(1, 0, 1)
		if to.normalized().dot(e[2]) > 0.64:
			return true
	return false

var _kept: Dictionary = {}       # side -> when his eyes were last on it
func _keep_sides() -> void:
	var here: int = squad.ground.of(body.global_position)
	var way: Vector3 = gaze_way()
	for s: Dictionary in squad.ground.sides(here, "ember" if body.team == "reef" else "reef"):
		if Vector3(sin(s["way"]), 0, cos(s["way"])).dot(way) > (0.93 if body.arms.scope < 0.5 else 0.97):
			_kept[s["at"]] = _clock
	if _kept.size() > 24:
		_kept.clear()

var _pre_aim: Vector3 = Vector3.INF   # behind his corner the gun is already on the place where he will see him

## With nobody in sight the gun points where the next one will probably come from: to the edge behind which somebody went, or behind which most of
## them are believed to be, and now and then to another one. Never at the wall that stands in front of them.
func _look_for_them() -> void:
	if squad.guess.is_empty() or (_clock < _face_until and _face.is_finite() and (_free_to(_face) or _clock < _stopped_until)):
		return
	var g: BotGuess = squad.guess[body.team]
	var ground: BotMap = squad.ground
	var here: int = ground.of(body.global_position)
	var moves: bool = not _way.is_empty() and _step < _way.size()
	var ahead: Vector3 = ((_way[_step] - body.global_position) * Vector3(1, 0, 1)).normalized() if moves else Vector3.ZERO
	if moves and _clock - _news_at > 2.0 and _clock - _hurt_at > 2.0 and rng.randf() < 0.22 * (1.0 - 0.8 * craft()):   # the better ones look at a side on which somebody can come, see below
		# A look to the side on his way, and near his own base to the side from which somebody can come.
		var turn: float = rng.randf_range(0.7, 1.3) * (1.0 if rng.randf() < 0.5 else -1.0)
		var end: float = -BotSquad.end_of(body.team)
		if body.global_position.x * end > 12.0 and sin(atan2(ahead.x, ahead.z) + turn) * end > 0.2:
			turn = -turn
		_face = _open_view(atan2(ahead.x, ahead.z) + turn)
		_face_until = _clock + rng.randf_range(0.35, 0.60)
		return
	var best: float = 0.10 if moves else 0.02
	var found: Vector3 = Vector3.INF
	var place: int = -1
	var several: int = 1             # ways out that he may take; below 0: this is not the nearest of them
	var marks: Array[Array] = []     # [place, worth, where exactly, how old the sign is]
	var fresh: bool = _spot.is_finite() and _clock - _news_at < 3.0 and _sure_there() > 0.4   # somebody is there: his eyes stay on it
	if _spot.is_finite():
		marks.append([ground.of(_spot), 0.5 + 0.9 * _sure_there() + ((1.8 if _far_to(_spot) < 8.0 else lerpf(1.8, 0.6, craft() * craft())) if fresh and _far_to(_spot) < 16.0 else 0.0), _spot, _age_of(_spot)])   # a fresh sign close by comes before every guess
	if _clock - _pricked < 0.6 and _noise.is_finite():
		marks.append([ground.of(_noise), 3.5, _noise, 0.0])      # the newest noise draws the eyes first
	# What he has heard or been told of elsewhere: somebody near beside him is worth a look, also when he is after another one.
	for r: Dictionary in rumours + known.values():
		if r["sure"] > 0.35 and not r.get("visible", false) and (r["at"] as Vector3).is_finite() and (not _spot.is_finite() or (r["at"] as Vector3).distance_to(_spot) > 4.0):
			marks.append([ground.of(r["at"]), 0.3 + 0.9 * float(r["sure"]), r["at"], _clock - maxf(float(r.get("when", -99.0)), float(r.get("last", -99.0)))])
	for h: Array in g.hot.slice(0, BotGuess.SHOWN):
		marks.append([h[0], h[1] * 2.0, ground.at[h[0]], 99.0])
	# And every side on which one of them can have come by now, the longer he has not looked there the more, also while he is after another one.
	# That is how one is not shot from the right with his sights on a door to the left.
	if craft() > 0.0 and not (moves and _hurry > 0.0) and _clock - _pricked > 1.0 and not (_spot.is_finite() and _age_of(_spot) < 0.2):   # not in the very moment of a sign
		for o: Array in _open_now(here):
			var s: Dictionary = o[0]
			var old: float = clampf((_clock - float(_kept.get(s["at"], -99.0)) - 0.4) / lerpf(4.0, 1.2, craft()), 0.0, 3.5)
			var to: Vector3 = (ground.at[s["at"]] - body.global_position) * Vector3(1, 0, 1)
			if old <= 0.0 or to.length() < 1.2 or absf(_wound + angle_difference(yaw, atan2(to.x, to.z))) > ONE_ROUND or _kept_by_mate(s, here):
				continue         # and never on round himself to get there: then the next one, on the other side
			var worth: float = craft() * old * lerpf(0.45, 1.25, float(o[1])) * (0.7 if moves else 1.0) * _turn_worth(atan2(to.x, to.z), false) * rng.randf_range(0.85, 1.15)
			if worth <= best:
				continue
			var at: Vector3 = _first_sight([s["from"] if s["from"] != s["at"] else -1, s["at"]], ground.at[s["at"]])
			if not at.is_finite():       # that very spot stands behind something, but the side is open
				at = eyes() + to.normalized() * minf(to.length(), 9.0)
				if not _free_to(eyes() + to.normalized() * 4.5):
					at = Vector3.INF
			if at.is_finite():
				best = worth
				found = at
				place = s["at"]
				several = -2
				side_looks += 1
	var tried: int = 0
	for m: Array in marks:
		var walk: float = ground.walk(m[0], here)
		if walk > 48.0:
			continue
		# He may come out on any side, and not only on the one that is nearest to me. Those he can have reached by now are looked at in turn.
		var outs: Array[Array] = []
		if float(m[3]) < 6.0:
			outs = ground.exits(m[0], here, 12.0)
		if outs.is_empty():
			var e: Array[int] = ground.edge(m[0], here)
			outs = [[e[0], e[1], 0.0]]
		for e: Array in outs:
			var key: int = e[1] if e[1] >= 0 else int(m[0])
			var worth: float = float(m[1]) / (1.0 + walk / 16.0) * rng.randf_range(0.75, 1.25)
			worth *= lerpf(1.0, 0.25, smoothstep(2.0, 6.0, float(e[2]) - float(m[3]) * 4.5)) if outs.size() > 1 else 1.0   # so far he cannot be yet
			var at_once: bool = float(m[3]) < 1.0 and _far_to(m[2]) < 8.0   # steps right beside him
			if _clock - float(_faced.get(key, -99.0)) < 2.2 and not (fresh and m == marks[0] and outs.size() < 2) and not (at_once and outs.size() < 2):
				worth *= 0.3 if outs.size() < 2 else 0.2     # he has just looked there
			elif outs.size() > 1:
				worth *= 1.0 + 0.8 * craft()     # first every way out of somebody who is known to hide there, then the open sides
			var to: Vector3 = (ground.at[key] - body.global_position) * Vector3(1, 0, 1)
			var turn: float = _turn_worth(atan2(to.x, to.z), at_once)
			if absf(_wound + angle_difference(yaw, atan2(to.x, to.z))) > 3.4 and turn < 0.14:
				continue         # once more about himself: not for that
			worth *= turn
			if worth <= best or tried >= 4:
				continue
			if moves and to.normalized().dot(ahead) < -0.3 and not (_spot.is_finite() and m == marks[0]) and worth < 0.3:
				continue         # nobody walks along with his face to his back for a mere guess
			tried += 1
			var at: Vector3 = _first_sight([e[0], e[1]], m[2])
			if at.is_finite():
				best = worth
				found = at
				place = key
				several = outs.size() if is_same(e, outs[0]) else -outs.size()
	if place < 0:
		# Nothing to look at: along the way, or to where they should be, but past what stands there.
		var to: Vector3 = ahead
		if moves and _step + 1 < _way.size() and _far_to(_way[_step]) < 2.5:
			to = ((_way[_step + 1] - body.global_position) * Vector3(1, 0, 1)).normalized()
		elif not moves and _spot.is_finite():
			to = ((_spot - body.global_position) * Vector3(1, 0, 1)).normalized()
		elif not moves and not g.hot.is_empty():
			to = ((ground.at[ground.edge(g.hot[0][0], here)[1]] if ground.edge(g.hot[0][0], here)[1] >= 0 else ground.at[g.hot[0][0]]) - body.global_position) * Vector3(1, 0, 1)
		var there: float = atan2(to.x, to.z) if to.length() > 0.1 else yaw
		found = _open_view(there if _turn_worth(there, false) > 0.12 else yaw)
	_face = found
	_face_until = _clock + (rng.randf_range(0.9, 1.7) if several > 1 else rng.randf_range(0.35, 0.65) if several < 0 else rng.randf_range(0.45, 1.1) * (1.0 if moves else lerpf(1.7, 0.8, craft() * craft())))
	if found.is_finite() and absf(angle_difference(yaw, atan2(found.x - eyes().x, found.z - eyes().z))) > WIDE_TURN:
		_swung_at = _clock
	if place >= 0:
		_faced[place] = _clock
		if _faced.size() > 12:
			_faced.clear()

## How gladly he turns to that side, 0 to 1. Rather to something beside it than behind him, not round and back and round again at every sound, and
## not once more the same way round. Only what is very near and new turns him at once.
const WIDE_TURN: float = 1.75    # radians
const ONE_ROUND: float = 3.0     # so far he goes on the same way round for a mere look at an open side
var _wound: float = 0.0          # radians he has lately turned the same way round
var _swung_at: float = -9.0      # when he last turned to something behind him
func _turn_worth(way: float, at_once: bool) -> float:
	var off: float = angle_difference(yaw, way)
	if at_once:
		return (1.0 - 0.45 * absf(off) / PI) * (0.15 if absf(off) > 0.5 and absf(_wound + off) > lerpf(4.5, 3.8, craft()) else 1.0)
	var worth: float = 1.0 - 0.65 * absf(off) / PI
	if absf(off) > WIDE_TURN and _clock - _swung_at < 1.8:
		worth *= 0.35
	if absf(off) > 0.5 and absf(_wound + off) > lerpf(3.4, 2.7, craft()):   # who looks about more often has to watch this more closely
		worth *= 0.15
	return worth

## Seconds since somebody was seen or heard there.
func _age_of(at: Vector3) -> float:
	var when: float = -99.0
	for n: int in known:
		if (known[n]["at"] as Vector3).distance_to(at) < 0.1:
			when = maxf(float(known[n]["last"]), float(known[n]["told"]))
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(at) < 0.1:
			when = maxf(when, float(r.get("when", -99.0)))
	return _clock - when

func _sure_there() -> float:
	var sure: float = 0.0
	for n: int in known:
		if (known[n]["at"] as Vector3).distance_to(_spot) < 0.1:
			sure = known[n]["sure"]
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(_spot) < 0.1:
			sure = maxf(sure, r["sure"])
	return sure

## The eyes stay on what has moved, and then the gun begins to come round to it. Shooting has to wait until he knows who it is.
func _something_there(at: Vector3, done: float) -> void:
	if sees(_target) or _clock - _hurt_at < 0.5:
		return
	if done > lerpf(0.5, 0.1, craft()):
		_turn_to(at + Vector3.UP * HEAD_AT - eyes())
	else:
		if _clock > _stopped_until:
			_face = eyes() + gaze_way() * 9.0   # the eyes stop where they are, whatever they were going to
		_stopped_until = _clock + 0.2
		_face_until = maxf(_face_until, _clock + 0.2)

func _prick_up(at: Vector3) -> void:
	_noise = at
	if _clock - _pricked > 0.5:
		_pricked = _clock
		_face_until = minf(_face_until, _clock)

var _stopped_until: float = -9.0
var _pricked: float = -9.0
var _noise: Vector3 = Vector3.INF # the last noise close by

func _turn_to(to: Vector3) -> void:
	_face = eyes() + Vector3(to.x, clampf(to.y, -0.3, 0.3), to.z).normalized() * 9.0
	_face_until = _clock + 0.8

func _free_to(at: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes(), at)).is_empty()

## To the place nearest to that direction at which somebody can appear. He knows the map: what ends at a wall is not worth a look.
func _open_view(way: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var ground: BotMap = squad.ground
	var g: BotGuess = squad.guess[body.team]
	var list: Array[Array] = []
	for v: int in ground.openings(ground.of(body.global_position)):
		var there: Vector3 = (ground.at[v] - body.global_position) * Vector3(1, 0, 1)
		var beside: float = absf(angle_difference(way, atan2(there.x, there.z)))
		if there.length() < 1.8 or beside > 1.6:
			continue
		var home: bool = body.global_position.x * -BotSquad.end_of(body.team) > 18.0 and there.normalized().x * -BotSquad.end_of(body.team) > 0.25
		list.append([0.15 * minf(there.length(), 12.0) / 12.0 - beside * 0.8 + 0.5 * minf(1.0, 2.0 * g.around[v]) - (0.8 if home else 0.0), ground.at[v] + Vector3.UP * HEAD_AT])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for l: Array in list.slice(0, 3):
		if space.intersect_ray(Ray.make(eyes(), l[1])).is_empty():
			return l[1]
	return _free_view(way)

## Into the open nearest to that direction, and not at the crate in front of his nose.
func _free_view(way: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var best: float = -1e9
	var found: Vector3 = Vector3.INF
	var end: float = -BotSquad.end_of(body.team)
	for i: int in 11:
		var off: float = ceilf(i * 0.5) * (0.24 if i % 2 == 0 else -0.24)
		var to: Vector3 = Vector3(sin(way + off), 0, cos(way + off))
		var hit: Dictionary = space.intersect_ray(Ray.make(eyes(), eyes() + to * 14.0))
		var far: float = 14.0 if hit.is_empty() else eyes().distance_to(hit["position"])
		var value: float = minf(far, 9.0) / 9.0 - 0.45 * absf(off)
		if body.global_position.x * end > 18.0 and to.x * end > 0.25:
			value -= 0.8      # behind him is only his own base
		if value > best:
			best = value
			found = eyes() + to * maxf(0.5, far - 0.3)
	return found

## The point at which somebody who comes round that edge is seen first. INF: nothing of it can be seen from here.
func _first_sight(e: Array[int], at: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var up: Vector3 = Vector3.UP * HEAD_AT
	if e[1] < 0:
		return at + up if space.intersect_ray(Ray.make(eyes(), at + up)).is_empty() else Vector3.INF
	var near: Vector3 = squad.ground.at[e[1]] + up
	if not space.intersect_ray(Ray.make(eyes(), near)).is_empty():
		return Vector3.INF
	if e[0] < 0:
		return near
	var far: Vector3 = squad.ground.at[e[0]] + up
	for i: int in 4:
		var middle: Vector3 = (near + far) * 0.5
		if space.intersect_ray(Ray.make(eyes(), middle)).is_empty():
			near = middle
		else:
			far = middle
	return near

const HEAD_AT: float = 1.5

func _off_target() -> float:
	var to: Vector3 = _aim_point() - eyes()
	return Vector2(angle_difference(yaw, atan2(to.x, to.z)), asin(clampf(to.normalized().y, -1, 1)) - pitch).length()

func _aim_point() -> Vector3:
	if sees(_target):
		return _track
	if _clock < _spray_until:
		return _spray
	if _pre_aim.is_finite():
		return _pre_aim
	if doing == Doing.WATCH and _watch_at.is_finite() and _way.is_empty():
		return _watch_at
	if _clock < _peek_until and not _way.is_empty():
		var on: Vector3 = (_way[mini(_step, _way.size() - 1)] - body.global_position) * Vector3(1, 0, 1)
		var side: float = atan2(on.x, on.z) + 0.85 * _peek_side * (1.0 if _peek_until - _clock > _peek_long * 0.5 else -1.0)
		return eyes() + Vector3(sin(side), 0, cos(side)) * 6.0
	if _face.is_finite():
		return _face
	if _clock < _guard_until and _guard_way != INF:
		return eyes() + Vector3(sin(_guard_way), -0.04, cos(_guard_way)) * 6.0
	var ahead: float = _watch if doing == Doing.HOLD else (yaw if wish.length() < 0.5 else atan2(wish.x, wish.z))
	if wish.length() > 0.5 and doing != Doing.FIGHT:
		return eyes() + Vector3(sin(ahead + _glance * 0.8), 0, cos(ahead + _glance * 0.8)) * 6.0   # on his way: ahead, and a look to the side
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
			_head = rng.randf() < (float(k["head"]) if not _is("Sniper") else 0.25 + 0.65 * wits()) and not _is("Shotgun")   # one round to the head is enough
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
		var used: float = smoothstep(0.6, 1.0, craft())   # to moving himself, and to somebody who runs across in front of him
		var wide: float = float(k["error"]) * lerpf(1.35 - 0.25 * used, 0.62, smoothstep(0.0, 1.3, _on_target))
		if data["class"] == "Sniper" and body.arms.aim > 0.9:
			wide *= 0.42   # through the scope
		wide *= 1.0 + 0.45 * (1.0 - 0.5 * used) * minf(1.0, body.velocity.length() / Player.RUN) + minf(1.0, body.shaken)
		if seen:
			var to: Vector3 = (_track - eyes()).normalized()
			wide *= 1.0 + 0.95 * (1.0 - 0.55 * used) * minf(1.0, (squad.speed_of(_target) - to * squad.speed_of(_target).dot(to)).length() / Player.RUN)
			if body.stunned > 0.0:
				wide *= 2.0
			wide *= lerpf(1.9, 1.0, smoothstep(1.0 - Effects.HIDES, 0.85, float(known[_target]["clear"])))   # a shape in the smoke
		_off_to = Vector2(rng.randfn(0.0, wide), rng.randfn(0.0, wide * 0.7))
	_off = _off.lerp(_off_to, 1.0 - exp(-delta * 7.0))
	var want: Vector3 = _aim_point() - eyes()
	var goal_yaw: float = atan2(want.x, want.z)
	var goal_pitch: float = asin(clampf(want.normalized().y, -1.0, 1.0))
	if _look_off > 0.0:
		goal_yaw = _off_the_flash()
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
	if absf(off.x) > 2.5 and off.x * _wound > 0.0 and absf(_wound) > 1.2:
		off.x -= signf(off.x) * TAU      # back the way he has come round, and not once about himself
	var along: Vector2 = Vector2.ZERO
	if seen and _look_off <= 0.0:
		var flat: Vector2 = Vector2(want.x, want.z)
		along.x = (_run.x * flat.y - _run.z * flat.x) / maxf(flat.length_squared(), 1.0) * (0.55 + 0.5 * float(k["control"]))
	_turning += (off * w * w - (_turning - along) * 2.0 * 0.74 * w) * delta
	_turning = _turning.limit_length(9.0 if not calm else 3.6)
	_wound = (_wound + _turning.x * delta) * exp(-delta / 2.5) if not seen else 0.0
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
	var sprays_now: bool = not seen and _clock < _spray_until and blind <= 0.0
	if _burst <= 0:
		waits_for = _holds_fire(seen, far) if not sprays_now else _holds_spray()
		_eager = _eager + delta if waits_for == "aim" else 0.0
		if not waits_for.is_empty():
			return
		if sprays_now:
			_bursts_left -= 1
			_burst = 1 if single else rng.randi_range(3, 5)
			sprays += 1
		elif single:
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
		if _too_wild(far) or not (seen or just_gone or sprays_now) or squad.mate_in_line(self, dir, far if _is("Sniper") else (far + 4.0 if sprays_now else 1.4)):
			_burst = 0
			_pause = 0.15
			return
		_one_shot()
		n += 1
		_since_shot -= gap
	if _burst <= 0:
		_pause = float(skill()["pause"]) * rng.randf_range(0.7, 1.5) * (0.6 if far < 7.0 else 1.0) * (0.5 if single else 1.0)

## A few rounds into the smoke, at the place where somebody must be: where he was last seen, or where something was heard. Without such a sign no
## shot, and where he really is nobody tells him. The better they are, the more often they think of it.
var sprays: int = 0              # bursts like that, for the tests
var _spray: Vector3 = Vector3.INF
var _spray_until: float = -9.0
var _spray_asked: float = -9.0
var _bursts_left: int = 0
const FRESH: float = 2.5         # seconds for which such a sign is good enough
func _think_of_smoke() -> void:
	if _clock < _spray_until or _clock < _spray_asked or _is("Sniper") or not has_gun() or _loading > 0.0 or rounds < 6 and not _is("Shotgun") or body.arms.throwing >= 0.0 or _clock < _stopped_until:
		return
	var best: float = 25.0 if not _is("Shotgun") else 9.0
	var found: Vector3 = Vector3.INF
	for n: int in known:
		if not known[n]["visible"] and _clock - float(known[n]["last"]) < FRESH and squad.alive(n) and _far_to(known[n]["at"]) < best:
			found = known[n]["at"]
			best = _far_to(found)
	for r: Dictionary in rumours:
		if float(r["sure"]) >= 0.5 and _clock - float(r["when"]) < FRESH and _far_to(r["at"]) < best:
			found = r["at"]
			best = _far_to(found)
	if not found.is_finite() or best < 2.0:
		return
	found += Vector3.UP * 1.15
	if squad.scene.effects.smoke_between(eyes(), found) < Effects.HIDES or not _free_to(found):
		return
	_spray_asked = _clock + rng.randf_range(1.5, 3.0)
	if rng.randf() > 0.15 + 0.55 * wits() or squad.mate_in_line(self, (found - eyes()).normalized(), best + 4.0):
		return
	_spray = found + Vector3(rng.randfn(0.0, 0.35), 0.0, rng.randfn(0.0, 0.35))
	_spray_until = _clock + 1.6
	_bursts_left = rng.randi_range(1, 2)

func _holds_spray() -> String:
	if _bursts_left <= 0:
		_spray_until = -9.0
		return "sight"
	if body.arms.aim < 0.6:
		return "gun"
	if _pause > 0.0:
		return "pause"
	return "aim" if _off_target() > 0.09 else ""

## Why there is no shot yet with an enemy in front of him, or nothing. None of it may last: whoever has an enemy in his sights shoots.
var waits_for: String = ""
var _eager: float = 0.0          # seconds in which he only tries to get his aim on them: soon he shoots all the same, and misses
func _holds_fire(seen: bool, far: float) -> String:
	if not seen:
		return "sight"
	if body.arms.aim < (0.85 if far > (5.0 if not _is("Shotgun") else 9.0) else 0.35):
		return "gun"
	if (_by_sights or _on_target < 0.16) and far > 11.0 + 14.0 * smoothstep(0.85, 1.0, craft()) and data["class"] in ["Rifle", "SMG", "LMG"] and body.arms.scope < 0.6 and _on_target < 0.26 and _clock - _hurt_at > 0.3:
		return "gun"     # from afar the sights come first, if nobody is shooting at him yet
	if _pause > 0.0:
		return "pause"
	if _too_wild(far):
		return "air"     # up there the rounds go anywhere: from here he only looks, or draws a shot
	if _is("Sniper") and far > 5.0:
		if body.arms.scope < 0.95:
			return "scope"
		if _on_target < (0.85 - 0.45 * wits() - 0.18 * smoothstep(0.85, 1.0, craft())) * (0.45 if _since_seen_from_watch() else 1.0):
			return "calm"
		if body.velocity.length() > 0.6:
			return "feet"   # a rifle like this is only true from a still hand
	if _is("Shotgun") and far > SHOT_REACH and _on_target < 0.5:
		return "reach"   # time to take the pistol, to go nearer or to get behind something. Whoever still stands there then shoots all the same
	if _is("Shotgun") and far > 9.0 and _on_target < 0.5 and _clock - _ran_at < 0.4 and _clock - _hurt_at > 0.5:
		return "reach"   # two steps more, he is running at him anyway
	# One shell has to do it: whoever has a shotgun waits until the middle of the pattern is on the body.
	var wide: float = 0.45 if not _is("Shotgun") else 0.30 - 0.14 * wits()
	if _off_target() > maxf(atan(wide / maxf(far, 0.5)), deg_to_rad(float(skill()["error"]) * (1.2 if _run.length() < 1.0 else 1.8))) * (1.0 + (maxf(0.0, _on_target - 1.2) if _is("Sniper") else (5.0 if Items.is_automatic(data) else 2.5) * maxf(0.0, _eager - 0.1))):
		return "aim"
	return ""

func _too_wild(far: float) -> bool:
	return body.air > 0.0 and far > float(IN_AIR.get(data["class"], 6.0))
const IN_AIR: Dictionary = {"Shotgun": 9.0, "SMG": 8.0, "Pistol": 8.0, "Rifle": 6.0, "Sniper": 2.0}   # metres up to which a shot in the air is worth it
const SHOT_REACH: float = 15.5   # metres from which on a shotgun hardly hurts

## Somebody stepped into the scope while it was already on the spot.
func _since_seen_from_watch() -> bool:
	return not _post.is_empty() and _far_to(_post["at"]) < 1.2

## How many of his shots he cuts short like that. With the bolt it takes a good hand, with the pump even somebody ordinary does it now and then.
func quick_share() -> float:
	return smoothstep(0.77, 1.03, wits()) if data["class"] == "Sniper" else (0.97 * pow(wits(), 3.0) if data["class"] == "Shotgun" else 0.0)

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
