class_name BotFeet
extends BotBase
## How a fighter gets from place to place: the way he walks, round other people, behind cover, and away from danger.

var rumours: Array[Dictionary] = []   # {at, sure}
var blind: float = 0.0
var wish: Vector3 = Vector3.ZERO
var _hidden: bool = false        # out of the line for as long as the bolt takes
var _clock: float = 0.0
var _think: float = 0.0
var _glance: float = 0.0         # where the eyes go, from straight ahead
var _glance_left: float = 0.0
var _haunts: Array[Vector3] = [] # where enemies have fired from, the last ones
var _hurt_at: float = -99.0
var _ran_at: float = -9.0        # when he last ran at somebody
var _by_sights: bool = false     # the sights are wanted
var _news_at: float = -99.0      # when he last learned of a new place
var _way: PackedVector3Array = []
var _step: int = 0
var _pace: float = 0.0
var _target: int = -1
var _spot: Vector3 = Vector3.INF      # the place of interest: where the enemy is, was, or may be
var _low_cover: bool = false
var _covered_at: float = -99.0
var _covers_asked: float = -99.0
var _stuck: float = 0.0
var _mark: Vector3 = Vector3.ZERO
var _on_target: float = 0.0
var _track: Vector3 = Vector3.ZERO
var _burst: int = 0              # shots left in this burst
var _since_shot: float = 9.0
var _loading: float = 0.0
var _guard_way: float = INF      # the way from which somebody would come to his cover
var _edges: Array[int] = []      # steps of his way after which he comes out into the open
var _peek_until: float = -9.0    # until then he stands at such an edge and looks to both sides
var _peek_long: float = 1.0
var _peek_side: float = 1.0
var _fast: bool = false          # the pause after this shot is cut short with Q Q, see BotAim

## Everybody he knows of or suspects near by, not only the one he is busy with.
func _threats() -> Array[Vector3]:
	var all: Array[Vector3] = []
	for n: int in known:
		var at: Vector3 = known[n]["at"]
		if at.is_finite() and float(known[n]["sure"]) > 0.3 and squad.alive(n) and _far_to(at) < 45.0:
			all.append(at)
	for r: Dictionary in rumours:
		if float(r["sure"]) > 0.3 and _far_to(r["at"]) < 30.0 and all.all(func(a: Vector3) -> bool: return a.distance_to(r["at"]) > 4.0):
			all.append(r["at"])
	return all

const HEAD_OUT: float = 0.18      # metres
func _in_view_of(threats: Array[Vector3], at: Vector3, height: float) -> int:
	var n: int = 0
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for t: Vector3 in threats.slice(0, 4):
		var out: Vector3 = ((t - at) * Vector3(1, 0, 1)).limit_length(1.0) * HEAD_OUT   # the head is ahead of the feet
		n += 1 if space.intersect_ray(Ray.make(t + Vector3.UP * 1.62, at + Vector3.UP * height)).is_empty() or space.intersect_ray(Ray.make(t + Vector3.UP * 1.62, at + out + Vector3.UP * height)).is_empty() else 0
	return n

## To a place near by where something stands between this one and the danger, and rather one that the others he knows of cannot see either.
## wrong: metres that memory may be off by.
func _go_behind(danger: Vector3, wrong: float, most: float = 13.0) -> bool:
	if body.frozen:
		return false
	_covers_asked = _clock
	var others: Array[Vector3] = _threats().filter(func(t: Vector3) -> bool: return t.distance_to(danger) > 4.0)
	var found: Array = []
	for c: Array in squad.nav.covers(body.global_position, danger, 8.0).slice(0, 6):
		var height: float = 1.62 - CROUCH + 0.05 if c[1] else 1.66
		if _in_view_of([danger], c[0], height) == 0:
			found.append([found.size() * 1.0 + 2.5 * _in_view_of(others, c[0], height) + 0.3 * squad.nav.openness(c[0]) + (2.0 if _mate_at(c[0]) else 0.0), c[0], c[1]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for c: Array in found.slice(0, 3):
		var at: Vector3 = c[1]
		var line: PackedVector3Array = squad.nav.way(body.global_position, at)
		if line.is_empty() or BotNav.length_of(line, body.global_position) > most:
			continue
		if wrong > 0.0:
			_walk_to(at + Vector3(rng.randfn(0.0, wrong), 0.0, rng.randfn(0.0, wrong)))
		else:
			_take_way(line)
		_settle_in(c[2], rng.randf_range(1.6, 2.8) + 1.5 * float(temper["patience"]) + _loading)
		return true
	return false

## To a corner or a wall where as few ways as possible lead to him, and where nobody he knows of can see him. That is where one loads.
func _go_to_den(within: float) -> bool:
	if body.frozen or squad.nav.is_up(body.global_position):
		return false
	_covers_asked = _clock
	var threats: Array[Vector3] = _threats()
	for at: Vector3 in squad.nav.dens_near(body.global_position, within):
		if threats.any(func(t: Vector3) -> bool: return t.distance_to(at) < 5.0) or _in_view_of(threats, at, 1.5) > 0 or _mate_at(at):
			continue
		var line: PackedVector3Array = squad.nav.way(body.global_position, at, true)
		var far: float = BotNav.length_of(line, body.global_position)
		if line.is_empty() or far > within * 1.5:
			continue
		var past: bool = false   # not past the one he wants to get away from
		for p: Vector3 in line:
			for t: Vector3 in threats:
				past = past or p.distance_to(t) < 4.0
		if past:
			continue
		_take_way(line)
		_settle_in(false, far / Player.RUN + 3.0 + rng.randf() * float(temper["patience"]))
		return true
	return false

## Is a mate there already, or on his way to it? Two in one corner are one target.
func _mate_at(at: Vector3) -> bool:
	for b: BotFeet in squad.bots:
		if b != self and b.body.down < 0.0 and b.body.team == body.team:
			if b.body.global_position.distance_to(at) < 3.2 or (b.doing == Doing.COVER and not b._way.is_empty() and b._way[-1].distance_to(at) < 3.2):
				return true
	return false

func _take_way(line: PackedVector3Array) -> void:
	_way = line
	_step = 0
	_edges.clear()

func _settle_in(low: bool, seconds: float) -> void:
	_low_cover = low
	_covered_at = _clock
	_guard_until = -9.0
	_do(Doing.COVER, seconds)
	_pace = Player.RUN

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

func _doubt(by: float) -> void:
	for n: int in known:
		if (known[n]["at"] as Vector3).distance_to(_spot) < 3.0:
			known[n]["sure"] = maxf(0.0, float(known[n]["sure"]) - by)
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(_spot) < 3.0:
			r["sure"] = float(r["sure"]) - by

## With a short gun one keeps along the walls and through the buildings: out in the open everybody else reaches further.
func _shy() -> bool:
	return Items.weapon(main)["class"] == "Shotgun" and body.fights

## The clever ones rather take a way on which few can see them, as long as it is not much longer, and look before they step out into the open.
func _walk_to(at: Vector3) -> void:
	_way = squad.nav.way(body.global_position, at, _shy())
	_step = 0
	_edges.clear()
	if not body.fights or _way.is_empty():
		return
	var far: float = BotNav.length_of(_way, body.global_position)
	if not _shy() and far > 10.0 and _clock - _hurt_at > 2.0 and rng.randf() < 0.15 + 0.75 * wits():
		var hidden: PackedVector3Array = squad.nav.way(body.global_position, at, true)
		if not hidden.is_empty() and BotNav.length_of(hidden, body.global_position) < far * 1.35 + 2.0:
			_way = hidden
	_find_edges()

## Where he would step out into the open: there he stops for a look to both sides.
func _find_edges() -> void:
	for i: int in _way.size() - 1:
		var on: Vector3 = _way[i + 1] - _way[i]
		if on.length() > 2.5 and _way[i].y < 0.1 and squad.nav.openness(_way[i]) <= 3 and squad.nav.openness(_way[i] + on.normalized() * 3.0) >= 6 and rng.randf() < 0.15 + 0.65 * wits():
			_edges.append(i)

## How far beside the middle of his view he still sees somebody, as a cosine. With the sights at the eye the picture is narrow, as it is for the player.
func view_edge() -> float:
	return cos(deg_to_rad(Weapons.width_of_view(data["class"], body.arms.scope) * 0.5))

## In the air the keys still count a little: this is the way that is held down meanwhile. ZERO: no jump of that kind.
var _fly: Vector3 = Vector3.ZERO

func _arrived() -> bool:
	return _step >= _way.size()

func _walk(delta: float) -> void:
	var was: Vector3 = wish
	wish = Vector3.ZERO
	if body.frozen and body.fights:
		return
	if body.air > 0.0 and _fly != Vector3.ZERO:
		wish = pressed(_fly, Player.RUN)
		return
	var here: Vector3 = body.global_position
	while _step < _way.size() and Vector2(_way[_step].x - here.x, _way[_step].z - here.z).length() < (0.45 if _step < _way.size() - 1 else 0.22):
		if _edges.has(_step) and _clock - _peek_until > 4.0 and doing in [Doing.MOVE, Doing.HUNT, Doing.WATCH] and not sees(_target):
			_peek_long = rng.randf_range(0.45, 0.9)
			_peek_until = _clock + _peek_long
			_peek_side = 1.0 if rng.randf() < 0.5 else -1.0
		_step += 1
	if _clock < _peek_until and not sees(_target) and doing in [Doing.MOVE, Doing.HUNT, Doing.WATCH] and _clock - _hurt_at > 1.0:
		return
	if _step >= _way.size():
		var arrives: bool = not _way.is_empty()   # only now, not for as long as he stands there
		_way = []
		_step = 0
		_stuck = 0.0
		if arrives and doing in [Doing.MOVE, Doing.HUNT, Doing.WATCH]:
			_think = minf(_think, 0.02)
		elif doing == Doing.FIGHT:
			_think = 0.0   # the next step comes at once, and nobody lets go of the keys in between
			wish = was if arrives else Vector3.ZERO
		return
	if doing == Doing.THROW or _steady():
		return
	var to: Vector3 = (_way[_step] - here) * Vector3(1, 0, 1)
	wish = pressed(_around_others(to.normalized()), _gait())
	# Getting nowhere: another way, and in the end another plan.
	_stuck += delta
	if _stuck > 0.9:
		_stuck = 0.0
		var got: float = _mark.distance_to(here)
		_mark = here
		if got < 0.25 and body.hold_back > 0.5:
			_give_up_way()

## Running, quietly as with Shift, or crouched: nobody has any other pace. Without the sights a run scatters the rounds, so whoever shoots
## from the hip at somebody further off goes quietly.
func _gait() -> float:
	if crouched:
		return Player.CROUCH
	if blind > 0.0:
		return Player.WALK
	if doing == Doing.FIGHT:
		var from_hip: bool = body.arms.want_aim and not body.arms.scoped and sees(_target) and _loading <= 0.0 and eyes().distance_to(_track) > 5.0
		return Player.WALK if from_hip else Player.RUN
	return Player.WALK if _pace <= Player.WALK else Player.RUN

## The same as the keys of the player: a way and a pace go in, and the same rules make a speed of them.
func pressed(dir: Vector3, pace: float) -> Vector3:
	var turn: Basis = Basis(Vector3.UP, heading() + PI)
	var to: Vector3 = turn.inverse() * dir
	return Player.wanted(Vector2(to.x / Player.SIDEWAYS, to.z).normalized(), turn, pace, float(data["move_speed"]), body.arms.scope > 0.4)

func _give_up_way() -> void:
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

## Those who know better stand still for the shot: a running gun scatters.
func _steady() -> bool:
	if doing != Doing.FIGHT or not has_gun() or not sees(_target) or _loading > 0.0 or rounds <= 0:
		return false
	var far: float = eyes().distance_to(_track)
	if data["class"] == "Sniper":
		return far > 5.0 and _since_shot > (0.30 if _fast else 1.15) and _on_target < 3.5 and not _hidden
	# A step at the pace of somebody who aims hardly scatters, so only a long shot is worth a stop, and only for the burst itself.
	if craft() < 0.3:
		return far > 17.0 and wits() > 0.35 and _burst > 0
	# The better ones know it of the rifle from nearer on, and never stand for a whole burst: a step, a blink on the spot, a step.
	if far < (lerpf(17.0, 10.5, craft()) if _is("Rifle") else 17.0) or _burst <= 0:
		return false
	if _clock > _stands_until and _clock > _steps_until:
		_stands_until = _clock + rng.randf_range(0.20, 0.42)
		_steps_until = _stands_until + rng.randf_range(0.30, 0.70)
	return _clock < _stands_until

var _stands_until: float = -9.0
var _steps_until: float = -9.0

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

## Not the way the others take. With a mate who is at the same enemy already he comes from another side, so that whoever turns to one shows his
## back to the other.
func _go_round() -> void:
	var lanes: Dictionary = squad.scene.map.paths
	var straight: float = BotNav.length_of(_way, body.global_position)
	var middle: Vector3 = (body.global_position + _spot) * 0.5
	var mate: Vector3 = _mate_on(_spot)
	var most: float = -1e9
	var best: Vector3 = Vector3.INF
	for name: String in lanes:
		var line: PackedVector3Array = lanes[name]
		var point: Vector3 = Vector3.INF
		var score: float = 1e9
		for i: int in range(0, line.size(), 2):
			var far: float = line[i].distance_to(middle)
			if far < score and far > 5.0:
				score = far
				point = line[i]
		if not point.is_finite():
			continue
		var value: float = rng.randf()
		if mate.is_finite():
			value += 1.5 * absf(((mate - _spot) * Vector3(1, 0, 1)).normalized().angle_to(((point - _spot) * Vector3(1, 0, 1)).normalized()))
		if value > most:
			most = value
			best = point
	if not best.is_finite():
		return
	var first: PackedVector3Array = squad.nav.way(body.global_position, best, _shy())
	var then: PackedVector3Array = squad.nav.way(best, _spot, _shy())
	if first.is_empty() or then.is_empty() or BotNav.length_of(first, body.global_position) + BotNav.length_of(then, best) > straight * 1.7 + 4.0:
		return
	first.append_array(then)
	_take_way(first)

## Where a mate is who already fights somebody at that place. INF: nobody does.
func _mate_on(at: Vector3) -> Vector3:
	for b: BotFeet in squad.bots:
		if b != self and b.body.team == body.team and b.body.down < 0.0 and b.body.fights and b.doing in [Doing.FIGHT, Doing.HUNT] and b._spot.is_finite() and b._spot.distance_to(at) < 6.0 and b.body.global_position.distance_to(at) < 30.0:
			return b.body.global_position
	return Vector3.INF

## How far that way there is ground in view on which somebody could stand. Out to sea that is nothing, however far the eye reaches.
func _ground_that_way(a: float) -> float:
	var way: Vector3 = Vector3(sin(a), 0, cos(a))
	var hit: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes(), eyes() + way * 40.0))
	var end: float = 40.0 if hit.is_empty() else eyes().distance_to(hit["position"])
	var far: float = 0.0
	var d: float = 2.0
	while d < end:
		if squad.nav.can_stand(body.global_position + way * d):
			far = d
		d += 2.0
	return far

## Who waits somewhere does not stare at the wall in front of his nose because the enemy is behind it. He looks where that one would come round:
## the open way nearest to where he is thought to be. INF: nothing in the way, or he is not waiting.
var _guard_until: float = -9.0
var _caught: Vector3 = Vector3.ZERO   # what has just caught his eye
var _caught_until: float = -9.0
func _way_in() -> float:
	if not doing in [Doing.COVER, Doing.HOLD] or not _arrived():
		_guard_until = -9.0
		return INF
	if _clock < _guard_until:
		return _guard_way
	var held: float = _guard_way if _guard_until > 0.0 and _guard_way != INF else heading()   # he does not look to and fro without a reason
	_guard_until = _clock + rng.randf_range(0.8, 1.4)
	var to: float = atan2(_spot.x - body.global_position.x, _spot.z - body.global_position.z) if _spot.is_finite() else heading()
	var hit: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes(), eyes() + Vector3(sin(to), 0, cos(to)) * 4.0))
	if hit.is_empty() and _spot.is_finite():
		_guard_way = INF
		return INF
	var best: float = heading()
	var most: float = -1e9
	for i: int in 16:
		var a: float = to + TAU * i / 16.0
		var far: float = _ground_that_way(a)
		var value: float = minf(far, 12.0) / 12.0 - 0.55 * absf(angle_difference(a, to)) / PI - 0.45 * absf(angle_difference(a, held)) / PI
		if far < 3.0:   # in a tight place at least the longest view
			var wall: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes(), eyes() + Vector3(sin(a), 0, cos(a)) * 9.0))
			value = -3.0 + (1.0 if wall.is_empty() else eyes().distance_to(wall["position"]) / 9.0)
		if value > most:
			most = value
			best = a
	_guard_way = wrapf(best, -PI, PI)
	return _guard_way

## The way from which somebody may come: the longest view over ground where people can stand. Rather not right behind him, and rather where
## they have fired from before.
func _long_view() -> float:
	var best: float = heading()
	var most: float = 0.0
	for i: int in 12:
		var a: float = TAU * i / 12.0
		var far: float = _ground_that_way(a) * rng.randf_range(0.75, 1.2) * (1.0 - 0.45 * absf(angle_difference(heading(), a)) / PI)
		for h: Vector3 in _haunts:
			if absf(angle_difference(a, atan2(h.x - body.global_position.x, h.z - body.global_position.z))) < 0.3:
				far += 6.0 * wits()
		if far > most:
			most = far
			best = a
	return best

## Where the eyes go while he walks or waits: ahead, to one side, ahead again, each look held for a moment. They follow a place where somebody
## may be, but nobody walks along with his face to his back for something he heard a while ago.
func _look_about(delta: float) -> void:
	_glance_left -= delta
	var goal: float = _glance
	var guard: float = _way_in()
	if _clock < _caught_until and not sees(_target):
		# Something has caught his eye, and he does not know yet who it is: the look stays on it until he does.
		goal = clampf(angle_difference(heading(), atan2(_caught.x - body.global_position.x, _caught.z - body.global_position.z)), -1.9, 1.9)
	elif guard != INF:
		goal = clampf(angle_difference(heading(), guard), -1.2, 1.2) + 0.3 * _glance
	elif _spot.is_finite() and _far_to(_spot) < 26.0:
		var to: Vector3 = _spot - body.global_position
		var off: float = angle_difference(heading(), atan2(to.x, to.z))
		if absf(off) < 1.75 or _clock - _hurt_at < 2.0 or _clock - _news_at < 1.5:
			goal = clampf(off, -1.2, 1.2)
	if _glance_left <= 0.0:
		var moves: bool = body.velocity.length() > 0.5
		_glance_left = rng.randf_range(0.5, 1.3) if moves else rng.randf_range(0.8, 1.9)
		var ahead: bool = absf(_glance) > 0.2
		_glance = rng.randf_range(-0.12, 0.12)
		if not ahead or rng.randf() < 0.3:
			var side: float = rng.randf_range(0.35, 0.90 if moves else 0.60) * (1.0 if rng.randf() < 0.5 else -1.0)
			for way: float in [side, -side]:
				if _ground_that_way(heading() + way) >= 4.0:
					_glance = way
					break
	if _clock < _peek_until:
		goal = 0.85 * _peek_side * (1.0 if _peek_until - _clock > _peek_long * 0.5 else -1.0)
	_look_way = lerpf(_look_way, goal, 1.0 - exp(-delta * (6.0 if _clock >= _peek_until and _clock >= _caught_until else 12.0)))
