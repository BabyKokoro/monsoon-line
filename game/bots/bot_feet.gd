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
var _news_at: float = -99.0      # when he last learned of a new place
var _way: PackedVector3Array = []
var _step: int = 0
var _pace: float = 0.0
var _target: int = -1
var _spot: Vector3 = Vector3.INF      # the place of interest: where the enemy is, was, or may be
var _low_cover: bool = false
var _covered_at: float = -99.0
var _covers_asked: float = -99.0
var _lane: String = ""
var _stuck: float = 0.0
var _mark: Vector3 = Vector3.ZERO
var _on_target: float = 0.0
var _track: Vector3 = Vector3.ZERO
var _burst: int = 0              # shots left in this burst
var _since_shot: float = 9.0
var _loading: float = 0.0
var _fast: bool = false          # the pause after this shot is cut short with Q Q, see BotAim

## To the nearest place where something stands between this one and the danger. wrong: metres that memory may be off by.
func _go_behind(danger: Vector3, wrong: float, most: float = 13.0) -> bool:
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
		if line.is_empty() or BotNav.length_of(line, body.global_position) > most:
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

func _doubt(by: float) -> void:
	for n: int in known:
		if (known[n]["at"] as Vector3).distance_to(_spot) < 3.0:
			known[n]["sure"] = maxf(0.0, float(known[n]["sure"]) - by)
	for r: Dictionary in rumours:
		if (r["at"] as Vector3).distance_to(_spot) < 3.0:
			r["sure"] = float(r["sure"]) - by

## Nobody storms up a ramp without a thought: the gun comes up and the steps get short, for somebody may be waiting at the top.
func _climb() -> void:
	var ends: bool = not _way.is_empty() and _way[_way.size() - 1].y > 2.8
	var here: Vector3 = body.global_position
	if ends and here.y < 3.0 and absf(here.x) < 13.0 and here.z < -18.5 and has_gun() and _loading <= 0.0:
		body.arms.want_aim = not _is("Sniper")
		_pace = Player.WALK * 1.35
	elif _pace > Player.WALK and _pace < Player.RUN:
		_pace = Player.RUN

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
		var arrives: bool = not _way.is_empty()   # only now, not for as long as he stands there
		_way = []
		_step = 0
		_stuck = 0.0
		if arrives and doing in [Doing.PATROL, Doing.HUNT, Doing.WATCH]:
			_think = minf(_think, 0.02)
		elif doing == Doing.FIGHT:
			_think = 0.0   # the next step comes at once
		return
	if doing == Doing.THROW or _steady():
		return
	var to: Vector3 = (_way[_step] - here) * Vector3(1, 0, 1)
	var aiming: bool = body.arms.aim > 0.4 and (body.arms.scoped or not sees(_target) or eyes().distance_to(_track) > 5.0)   # close by nobody holds back
	var pace: float = Player.CROUCH if crouched else (_pace if doing != Doing.FIGHT else Player.RUN)
	pace *= float(data["move_speed"]) * (Player.AIMING if aiming and pace > Player.CROUCH else 1.0)
	if blind > 0.0:
		pace = minf(pace, Player.WALK)
	var dir: Vector3 = to.normalized()
	# Sideways is a little slower for everybody.
	pace *= lerpf(1.0, Player.SIDEWAYS, absf(dir.cross(Vector3(sin(heading()), 0, cos(heading()))).y) if aiming else 0.0)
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

## Those who know better stand still for the shot: a running gun scatters.
func _steady() -> bool:
	if doing != Doing.FIGHT or not has_gun() or not sees(_target) or _loading > 0.0 or rounds <= 0:
		return false
	var far: float = eyes().distance_to(_track)
	if data["class"] == "Sniper":
		return far > 9.0 and _since_shot > (0.30 if _fast else 1.15) and _on_target < 3.5 and not _hidden
	# A step at the pace of somebody who aims hardly scatters, so only a long shot is worth a stop, and only for the burst itself.
	return far > 17.0 and wits() > 0.35 and _burst > 0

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
	if _spot.is_finite() and _far_to(_spot) < 26.0:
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
	_look_way = lerpf(_look_way, goal, 1.0 - exp(-delta * 6.0))
