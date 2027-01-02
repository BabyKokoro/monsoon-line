class_name BotPlan
extends BotThrows
## What a fighter does while nobody is in front of him. There are no rounds to walk: he asks where the others probably are, see BotGuess, and does
## what helps his side most there. He goes for them, comes from the side where no mate is, or waits a moment at a good corner. What counts for his
## side is told by the rules of the match, see MatchRules.orders().

const THINK: float = 0.1

var astray: bool = false         # off the route, on the way back to it
var _watch_next: float = 0.0
var _posts_left: Array = []      # places it has just been to
var _left_for: float = -99.0     # the hit for which he has left his place already
var _roams: float = 0.0          # until then he goes looking instead of waiting in a corner
var _mile: float = 0.0
var _quiet: float = 0.0          # seconds without a sign of anybody, in his corner
var _bored: float = 4.0          # and after how many he has had enough
var _guards: bool = false        # he keeps watch from a good place for a while, whatever gun he has

## what: "attack", "round", "wait" or "place". at: where he goes. after: the place where he expects somebody. much: how many were believed to be
## there. until: then it is worth a new thought.
var plan: Dictionary = {}
var grudge: Dictionary = {}      # {who, at, place, until}: from where he was shot in his last life
var _stands: float = 0.0         # how long he stays at the end of his way
const ABOVE: float = 1.1         # what a place in the loft is worth more
const CROWD: float = 7.0         # metres that mates leave between the places they go to

func _guess() -> BotGuess:
	return squad.guess[body.team]

func _carry_on() -> void:
	crouched = false
	if body.frozen:
		_way = []
		return
	if doing != Doing.MOVE:
		_do(Doing.MOVE, 0.0)
		_way = []
		plan = {}
	_back_to_main()
	if _needs_load(0.7) and _load_safely(_spot):
		return
	var g: BotGuess = _guess()
	if not plan.is_empty() and (_clock > float(plan["until"]) or (plan["what"] != "wait" and plan["what"] != "place" and g.near(plan["after"], 9.0) < 0.35 * float(plan["much"]))):
		plan = {}        # they are not there any more, or it has taken too long
		_way = []
	if not _way.is_empty():
		_pace = Player.WALK if _sneaks and g.near(squad.ground.of(body.global_position), 13.0) > 0.45 else Player.RUN
		return
	if not plan.is_empty() and _far_to(plan["at"]) < 1.5:
		# Here he is. A moment to look, and on.
		_do(Doing.HOLD, _stands)
		plan = {}
		return
	_make_plan()

## On how many sides one of them can come at somebody who stays there, without those that a mate looks after. Two can be watched in turn, more
## cannot.
const WATCHES: int = 2
func bare_sides(place: int) -> int:
	var many: int = 0
	for o: Array in _open_now(place):
		if float(o[1]) > 0.10 and not _kept_by_mate(o[0], place):
			many += 1
	return many

## What it costs to stay there, the more the better he knows what it means.
func _bareness(place: int) -> float:
	return craft() * maxf(0.0, bare_sides(place) - 1.5) if craft() > 0.0 else 0.0

## Before he stops somewhere: open on too many sides, he goes on to a place close by where there are two at most, and from where he still has an eye
## on what he is waiting for. INF: here is good enough, or there is nothing better.
var moved_in: int = 0            # how often, for the tests
func _better_corner() -> Vector3:
	var ground: BotMap = squad.ground
	var here: int = ground.of(body.global_position)
	var bare: int = bare_sides(here)
	if body.frozen or bare <= WATCHES or rng.randf() > 0.15 + 0.85 * craft() or craft() <= 0.0:
		return Vector3.INF
	var goal: int = ground.of(_spot) if _spot.is_finite() else -1
	var best: float = 1e9
	var found: int = -1
	for v: int in ground.size():
		var walk: float = ground.walk(here, v)
		if v == here or walk > 9.0 or _taken(v) or (_spot.is_finite() and ground.at[v].distance_to(_spot) < 5.0):
			continue
		var many: int = bare_sides(v)
		if many > WATCHES and many >= bare:
			continue
		var value: float = walk * 0.35 + 3.0 * maxf(0.0, many - 1.0) + 0.15 * squad.nav.openness(ground.at[v])
		if goal >= 0 and ground.seen(v, goal) < 0.5 and ground.edge(goal, v)[1] < 0:
			value += 2.0
		if value < best:
			best = value
			found = v
	if found < 0:
		return Vector3.INF
	moved_in += 1
	return ground.at[found]

## The ways that they probably watch cost more, for the clever ones most of all. Short guns keep off open ground. What mates have taken is left
## to them, so that they come from several sides.
func _costs() -> PackedFloat32Array:
	var g: BotGuess = _guess()
	var ground: BotMap = squad.ground
	var out: PackedFloat32Array = []
	out.resize(ground.size())
	var fear: float = (0.25 + 1.6 * wits()) * (0.6 + 0.8 * float(temper["care"]))
	var hides: float = 0.16 if _shy() else 0.03 * wits() + 0.10 * craft()   # nobody good crosses the yard when there is a way beside it
	for i: int in ground.size():
		out[i] = 1.0 + fear * g.risk[i] + hides * squad.nav.openness(ground.at[i])
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.body.down < 0.0 and not b.plan.is_empty():
			for i: int in b.line:
				out[i] += 0.5 + 0.8 * wits()
	if not grudge.is_empty():
		for i: int in ground.size():
			out[i] += 2.5 * ground.seen(grudge["place"], i)
	return out

var line: PackedInt32Array = []  # the places he passes

## The way to a place, past as few eyes as possible.
func _go_by(goal: int, exact: Vector3, weigh: PackedFloat32Array = []) -> bool:
	var ground: BotMap = squad.ground
	line = ground.route(ground.of(body.global_position), goal, _costs() if weigh.is_empty() else weigh)
	if line.is_empty():
		return false
	var all: PackedVector3Array = []
	var from: Vector3 = body.global_position
	var i: int = 0
	while i < line.size():
		i = mini(i + 3, line.size() - 1)
		var to: Vector3 = exact if i == line.size() - 1 else ground.at[line[i]]
		all.append_array(squad.nav.way(from, to, _shy()))
		from = to
		if i == line.size() - 1:
			break
	if all.is_empty():
		return false
	_take_way(all)
	_find_edges()
	return true

## With a short gun to somebody who is known to be there: on a way on which he shows himself as little as he can until he is near enough.
func _creep_to(at: Vector3) -> bool:
	var ground: BotMap = squad.ground
	var there: int = ground.of(at)
	var weigh: PackedFloat32Array = []
	weigh.resize(ground.size())
	for i: int in ground.size():
		weigh[i] = 1.0 + 5.0 * ground.seen(there, i) * smoothstep(5.0, 10.0, ground.at[i].distance_to(at))
	return _go_by(there, at, weigh) and BotNav.length_of(_way, body.global_position) < 45.0

func _make_plan() -> void:
	var g: BotGuess = _guess()
	var ground: BotMap = squad.ground
	var here: int = ground.of(body.global_position)
	var orders: Dictionary = squad.scene.rules.orders(body.team)
	var bold: float = clampf(float(orders["bold"]) + 0.35 * (0.5 - float(temper["care"])), 0.05, 1.0)
	var marks: Array[Array] = []     # [place, worth, why]
	for h: Array in g.hot:
		if marks.size() >= 7:
			break
		if marks.all(func(m: Array) -> bool: return ground.walk(m[0], h[0]) > 8.0):
			marks.append([h[0], minf(1.5, g.near(h[0], 8.0)), "them"])
	for p: Dictionary in orders["places"]:
		marks.append([ground.of(p["at"]), float(p["worth"]), "place"])
	if rng.randf() < 0.45 and marks.all(func(m: Array) -> bool: return m[2] == "them") and _go_up(here, marks):
		return
	# Badly hurt, nobody good goes looking for more: a corner with few ways to it, and whoever comes round it meets a gun that is up already.
	if _is_weak() and rng.randf() < craft() and _wait_near(here, marks):
		return
	# A moment of patience instead: where he can see the ways they would come, and only few can see him.
	if rng.randf() < (0.10 + 0.55 * float(temper["patience"])) * (1.25 - bold) and marks.all(func(m: Array) -> bool: return m[2] == "them") and _wait_near(here, marks):
		return
	if Items.weapon(main)["class"] in ["Rifle", "SMG"] and rng.randf() < 0.03 + 0.17 * float(temper["patience"]) * (1.2 - bold):
		_guards = true       # for a while he does what a marksman does
		return
	var best: float = -1e9
	var found: Dictionary = {}
	var reach: float = near()
	for m: Array in marks:
		var mark: int = m[0]
		var busy: int = 0
		for b: Bot in squad.bots:
			if b != self and b.body.team == body.team and b.body.down < 0.0 and not b.plan.is_empty() and ground.walk(b.plan["after"], mark) < 9.0:
				busy += 1
		# One mate at the same people is good, three are two too many.
		var worth: float = 5.0 * float(m[1]) * (0.5 + bold) + [0.0, 0.9, -1.0, -3.0, -5.0][mini(busy, 4)] - 0.045 * ground.walk(here, mark)
		if not grudge.is_empty() and ground.walk(grudge["place"], mark) < 9.0:
			worth += 0.8
		if m[2] == "place":
			if worth > best:
				best = worth
				found = {"what": "place", "at": ground.at[mark], "node": mark, "after": mark, "much": m[1]}
			continue
		for k: int in 14:
			# From where he can look at them over the distance that suits his gun. Not in the middle of them.
			var v: int = rng.randi() % ground.size()
			if k < 4:
				v = ground.links[mark][rng.randi() % ground.links[mark].size()]
			elif k < 7:
				v = ground.lofts[rng.randi() % ground.lofts.size()]   # from above one sees most of the yard
			var far: float = ground.at[v].distance_to(ground.at[mark])
			if ground.seen(v, mark) < 0.5 and k >= 4 or far > reach * 1.7 + 3.0 or _taken(v):
				continue
			var value: float = worth - 0.10 * absf(far - reach) - 0.9 * g.risk[v] * wits() - (0.05 + 0.10 * craft()) * squad.nav.openness(ground.at[v]) - 0.02 * ground.walk(here, v) + rng.randf() * (1.3 - wits()) - 0.5 * _bareness(v) + (ABOVE if ground.at[v].y > 2.0 else 0.0)
			if value > best:
				best = value
				found = {"what": "attack", "at": ground.at[v], "node": v, "after": mark, "much": m[1]}
	if found.is_empty():
		# Nobody knows anything: to the middle of the map, and look.
		var v: int = ground.of(Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-16.0, 15.0)))
		found = {"what": "attack", "at": ground.at[v], "node": v, "after": v, "much": 0.0}
	if not _go_by(found["node"], found["at"]):
		return
	if found["what"] == "attack" and BotNav.length_of(_way, body.global_position) > ground.walk(here, found["node"]) * 1.25 + 5.0:
		found["what"] = "round"
	found["until"] = _clock + BotNav.length_of(_way, body.global_position) / 3.2 + 4.0
	plan = found
	_sneaks = rng.randf() < 0.05 + 0.55 * float(temper["quiet"]) + 0.25 * wits() * (1.0 - bold)
	_stands = (rng.randf_range(0.2, 0.6) + 1.2 * float(temper["patience"]) * rng.randf() * (1.3 - bold)) * (0.5 if bare_sides(found["node"]) > WATCHES else 1.0)

const WEAK: float = 55.0         # health below which the good ones let the others come
func _is_weak() -> bool:
	return body.health < WEAK and craft() > 0.0

## How much he dares now: what the match asks for, what he is like, how he feels, and whether they are more here than the others.
func _bold() -> float:
	var g: BotGuess = _guess()
	var mates: int = 0
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.body.down < 0.0 and b.body.global_position.distance_to(body.global_position) < 12.0:
			mates += 1
	if squad.scene.weapons.team == body.team and squad.scene.away < 0.0 and squad.scene.player.global_position.distance_to(body.global_position) < 12.0:
		mates += 1
	var theirs: float = g.near(squad.ground.of(_spot if _spot.is_finite() else body.global_position), 10.0)
	return clampf(float(squad.scene.rules.orders(body.team)["bold"]) + 0.35 * (0.5 - float(temper["care"])) + 0.12 * (1.0 + mates - maxf(1.0, theirs)) - (0.30 * wits() if body.health < 45.0 else 0.0) - (0.25 * craft() if _is_weak() else 0.0), 0.05, 1.0)

## Is a mate there, or on his way to it?
func _taken(place: int) -> bool:
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.body.down < 0.0:
			var at: Vector3 = b.plan["at"] if not b.plan.is_empty() else b.body.global_position
			if at.distance_to(squad.ground.at[place]) < CROWD:
				return true
	return false

## Up to the loft, when none of them is there but perhaps the marksman: from its windows and ramps one sees them from above, and it is a way round as well.
func _go_up(here: int, marks: Array[Array]) -> bool:
	var ground: BotMap = squad.ground
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.body.down < 0.0 and not b._is("Sniper") and (squad.nav.is_up(b.body.global_position) or (not b.plan.is_empty() and b.plan["at"].y > 2.4)):
			return false
	var best: float = -1e9
	var found: int = -1
	for k: int in 10:
		var v: int = ground.lofts[rng.randi() % ground.lofts.size()]
		var value: float = rng.randf() * 0.3 - 0.02 * ground.walk(here, v) - 0.5 * _guess().risk[v]
		for m: Array in marks:
			value += float(m[1]) * ground.seen(v, m[0])
		if value > best:
			best = value
			found = v
	if found < 0 or ground.walk(here, found) > 55.0 or not _go_by(found, ground.at[found]):
		return false
	plan = {"what": "round", "at": ground.at[found], "node": found, "after": marks[0][0] if not marks.is_empty() else found, "much": 0.0, "until": _clock + BotNav.length_of(_way, body.global_position) / 3.2 + 6.0}
	_sneaks = rng.randf() < 0.5 * wits()
	_stands = rng.randf_range(1.2, 3.5)
	return true

func _wait_near(here: int, marks: Array[Array]) -> bool:
	var g: BotGuess = _guess()
	var ground: BotMap = squad.ground
	var best: float = 0.25
	var found: int = -1
	for k: int in 40:
		var v: int = rng.randi() % ground.size()
		if ground.walk(here, v) > 15.0 or _taken(v) or absf(ground.at[v].x) > BotSquad.HOME.position.x - 1.5:
			continue
		var value: float = -0.10 * squad.nav.openness(ground.at[v]) - 0.02 * ground.walk(here, v) - 0.6 * g.risk[v]
		for m: Array in marks:
			if ground.walk(v, m[0]) > 34.0 or ground.walk(v, m[0]) < 7.0:
				continue
			var e: Array[int] = ground.edge(m[0], v)
			if e[1] >= 0 and ground.at[e[1]].distance_to(ground.at[v]) > 5.0:
				value += float(m[1]) * 0.9     # they would step out in front of him
		if value > best and (craft() <= 0.0 or bare_sides(v) <= WATCHES or rng.randf() > craft()):
			best = value
			found = v
	if found < 0 or not _go_by(found, ground.at[found]):
		return false
	plan = {"what": "wait", "at": ground.at[found], "node": found, "after": marks[0][0], "much": 0.0, "until": _clock + 12.0}
	_stands = rng.randf_range(2.0, 4.0) + 4.0 * float(temper["patience"]) * rng.randf()
	return true

## Put somewhere else, or everything begins again: what he looked at and where he was going counts no more.
func look_anew() -> void:
	plan = {}
	line = PackedInt32Array()
	_face = Vector3.INF
	_face_until = -9.0
	_faced.clear()

## Shot down: he remembers from where, until that one is down himself or until he has looked and nobody is there. He does not know it when the
## other one has moved on.
func remember(who: int, at: Vector3) -> void:
	grudge = {"who": who, "at": at, "place": squad.ground.of(at), "until": _clock + 60.0}

func _think_back() -> void:
	if grudge.is_empty() or body.down >= 0.0:
		return
	var to: Vector3 = (grudge["at"] as Vector3) + Vector3.UP * 1.3 - eyes()
	if _clock > float(grudge["until"]) or (to.length() < 30.0 and blind <= 0.0 and (to * Vector3(1, 0, 1)).normalized().dot(gaze_way()) > 0.75 and not sees(grudge["who"]) and _eye_line(grudge["at"])):
		grudge = {}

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
	if short and doing != Doing.WATCH and ((_spot.is_finite() and _far_to(_spot) < 7.0) or _clock < _roams):
		return false   # already after somebody, or on the way through the warehouses
	if short and doing != Doing.WATCH and rng.randf() > (float(temper["patience"]) * 0.45 + 0.20) * lerpf(1.0, 0.4, craft()):
		_roams = _clock + rng.randf_range(8.0, 16.0)   # a shotgun goes to them more often than it waits for them
		return false
	if short and not _guards_quietly():
		return false
	_back_to_main()
	if _guards and doing == Doing.WATCH and _since > _for:
		_guards = false   # long enough
		_post = {}
		return false
	if _post.is_empty() or (doing == Doing.WATCH and (_since > _for or (_clock - _hurt_at < 0.5 and _left_for != _hurt_at) or row_kills > int(_post["kills"]) and rng.randf() < 0.06)):
		_left_for = _hurt_at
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
		if _way.is_empty() or _way[_way.size() - 1].distance_to(_post["at"]) > 1.0:
			_walk_to(_post["at"])
			if _way.is_empty():
				_post = {}
		return true
	if _arrived():
		_step_to_see()
	if has_gun() and _loading <= 0.0 and rounds <= (1 if not short else 4) and spare > 0 and _load_safely(_spot if _spot.is_finite() else _watch_at):
		return true
	body.arms.want_aim = _loading <= 0.0
	_watch_next -= THINK
	if _spot.is_finite() and (short and _far_to(_spot) < 13.0 or _eye_line(_spot)):
		_watch_at = _spot + Vector3.UP * 1.35      # somebody must be there
		_watch_next = 0.8
	elif _watch_next <= 0.0 or not _watch_at.is_finite():
		var spots: Array = _post["spots"]
		_watch_at = (_next_spot(spots) if short else _spot_in_turn(spots)) + Vector3.UP * 1.35
		_watch_next = rng.randf_range(1.8, 4.2 if spots.size() < 4 else 3.0) if not short else rng.randf_range(0.9, 2.0)
		crouched = rng.randf() < 0.4 and body.global_position.y < 1.0 and _free_line(1.62 - CROUCH, _watch_at - Vector3.UP * CHEST)
	return true

## A window or a gap is narrow, and behind his gun his eye is not over the middle of his feet: half a step, until he sees the place he watches.
var _shifted: float = -9.0
func _step_to_see() -> void:
	if not _watch_at.is_finite() or body.arms.aim < 0.95 or _clock - _shifted < 0.7 or _eye_line(_watch_at - Vector3.UP * CHEST):
		return
	_shifted = _clock
	var eye: Vector3 = eyes() - body.global_position
	var flat: Vector3 = eye * Vector3(1, 0, 1)
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for from: Vector3 in [_post["at"] - flat, _post["at"] - flat * 0.5, _post["at"], _post["at"] - flat * 1.5, _post["at"] + Vector3(0.3, 0, 0), _post["at"] - Vector3(0.3, 0, 0), _post["at"] + Vector3(0, 0, 0.3), _post["at"] - Vector3(0, 0, 0.3)]:
		if from.distance_to(body.global_position) > 0.05 and squad.nav.can_stand(from) and space.intersect_ray(Ray.make(from + eye, _watch_at)).is_empty():
			_take_way(PackedVector3Array([from]))
			_pace = Player.WALK
			return

## A corner is worth waiting in only while somebody may come: heard, seen, or told of by a mate. After a few quiet seconds he goes on.
func _guards_quietly() -> bool:
	if _spot.is_finite() and _far_to(_spot) < 30.0:
		_quiet = 0.0
		return true
	_quiet += THINK
	if doing == Doing.WATCH and _quiet < _bored:
		return true
	_bored = rng.randf_range(3.5, 6.0)
	_quiet = 0.0
	_post = {}
	_roams = _clock + rng.randf_range(8.0, 16.0)
	return false

func _new_post() -> void:
	var best: float = -1e9
	var old: Vector3 = _post["at"] if not _post.is_empty() else Vector3.INF
	_post = {}
	for p: Dictionary in (squad.nav.nooks if Items.weapon(main)["class"] == "Shotgun" else squad.nav.posts):
		var at: Vector3 = p["at"]
		var short: bool = Items.weapon(main)["class"] == "Shotgun"
		var value: float = rng.randf() * 7.0 - (0.22 if not short else 0.45) * _far_to(at) + ((7.5 if not _guards and not short else 11.0) if at.y > 1.0 else 0.0)
		if short and _spot.is_finite():
			value -= 0.35 * at.distance_to(_spot)   # where they come by, not at the other end of the map
		if at == old or _posts_left.has(at):
			value -= 14.0
		for b: Bot in squad.bots:
			if b != self and b.body.team == body.team and not b._post.is_empty() and (b._post["at"] as Vector3).distance_to(at) < 6.0:
				value -= 20.0
		for h: Vector3 in _haunts:   # where they have fired from before, the clever ones look again
			for s: Vector3 in p["spots"]:
				value += 2.5 * wits() if s.distance_to(h) < 6.0 else 0.0
		for s: Vector3 in p["spots"]:   # and where they probably come by
			value += (2.0 + 5.0 * wits()) * _guess().near(squad.ground.of(s), 9.0) / (p["spots"] as Array).size()
		if value > best:
			value -= 2.5 * _bareness(squad.ground.of(at))   # asked last, for it takes the longest
		if value > best:
			best = value
			_post = {"at": at, "spots": p["spots"], "kills": row_kills}
	_posts_left.append(_post["at"])
	if _posts_left.size() > 3:
		_posts_left.pop_front()
	_watch_at = Vector3.INF

## Every place that he watches from there gets its turn, the one he has left alone for the longest first: picked by luck alone, one of them could go
## without a look for a quarter of a minute.
var _last_look: Dictionary = {}
func _spot_in_turn(spots: Array) -> Vector3:
	var best: Vector3 = spots[0]
	var oldest: float = 1e9
	for s: Vector3 in spots:
		var when: float = float(_last_look.get(s, -60.0)) + rng.randf_range(0.0, 3.0)
		if when < oldest:
			oldest = when
			best = s
	if _last_look.size() > 20:
		_last_look.clear()
	_last_look[best] = _clock
	return best

## From one place to the next one beside it, and only now and then to one behind him.
func _next_spot(spots: Array) -> Vector3:
	var beside: Array = spots.filter(func(s: Vector3) -> bool: return absf(angle_difference(yaw, atan2(s.x - body.global_position.x, s.z - body.global_position.z))) < 1.6)
	var from: Array = beside if beside.size() > 1 or (not beside.is_empty() and rng.randf() < 0.7) else spots
	return from[rng.randi() % from.size()]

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
	if _arrived() or body.global_position.distance_to(body.route[int(_mile)]) < 0.7:   # his feet stop half a metre before the end of a way
		if body.sink < 0.01:
			body.progress = _mile
			body.split = 0.0
			body.lunge = 0.0
			body.sink = 0.0
			body.aside = Vector3.ZERO
			astray = false
			_way = []
