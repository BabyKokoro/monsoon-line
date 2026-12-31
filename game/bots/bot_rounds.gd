class_name BotRounds
extends BotThrows
## What a fighter does while nobody is there: he walks his part of the map, or watches from a good place.

const THINK: float = 0.1

var astray: bool = false         # off the route, on the way back to it
var _watch_next: float = 0.0
var _posts_left: Array = []      # places it has just been to
var _roams: float = 0.0          # until then he goes looking instead of waiting in a corner
var _mile: float = 0.0
var _going: float = 1.0
var _ground_until: float = 0.0   # until then this part of the map is his
var _guards: bool = false        # he keeps watch from a good place for a while, whatever gun he has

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
