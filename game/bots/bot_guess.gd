class_name BotGuess
extends RefCounted
## Where a team believes the others to be. For every enemy there is a handful of guesses that walk about the map as a person would: from his base,
## or from where somebody has last seen him, as fast as he can run. A guess on a place that a mate looks at, and where nobody is, was wrong and
## goes. What is heard draws guesses to it. Where an enemy really is never comes in here, only what was seen and heard.

const MANY: int = 18             # guesses for each enemy
const QUICK: float = 4.5         # metres per second of somebody who runs with a rifle
const SHOWN: int = 12            # of the places where somebody is most likely

var squad: BotSquad
var team: String
var map: BotMap
var heat: PackedFloat32Array = []     # how many of them are at each place, as far as anybody knows
var around: PackedFloat32Array = []   # the same with the places next to it
var risk: PackedFloat32Array = []     # how many of them probably see each place
var hot: Array[Array] = []            # [place, how many], the likeliest first
var _clouds: Dictionary = {}          # enemy -> [places, goals, metres to the next place, seconds he stays]
var _back: Dictionary = {}            # enemy -> when he comes back to his base
var _last: Dictionary = {}            # enemy -> when he was last seen
var _from: Dictionary = {}            # enemy -> [place, when]: where he was for certain the last time. Place -1: at his base
var _noises: Array[Dictionary] = []
var _turn: int = 0
var _waited: Dictionary = {}
var _risk_next: PackedFloat32Array = []
var _risk_at: int = 0
var _sum_in: float = 0.0
var _home: PackedInt32Array = []      # their base
var _ours: float = 1.0                # the side of the map on which this team begins: -1 west, 1 east

func _init(group: BotSquad, side: String) -> void:
	squad = group
	team = side
	map = group.ground
	heat.resize(map.size())
	around.resize(map.size())
	risk.resize(map.size())
	_risk_next.resize(map.size())
	_ours = -BotSquad.end_of(team)
	for at: Vector3 in squad.places_at_home("reef" if team == "ember" else "ember"):
		var i: int = map.of(at)
		if not _home.has(i):
			_home.append(i)

## Everybody begins anew, at home.
func start(enemies: Array) -> void:
	_clouds.clear()
	_from.clear()
	_back.clear()
	_last.clear()
	_noises.clear()
	for n: int in enemies:
		_scatter(n, _home)
		_from[n] = [-1, squad.clock]
	_add_up()

## The own base, as one place.
var _own_base: int = -1
func start_place() -> int:
	if _own_base < 0:
		_own_base = map.of(squad.places_at_home(team)[0])
	return _own_base

func knows(n: int) -> bool:
	return _clouds.has(n)

func _scatter(n: int, places: PackedInt32Array) -> void:
	var c: Array = [PackedInt32Array(), PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for i: int in MANY:
		var at: int = places[squad.rng.randi() % places.size()]
		c[0].append(at)
		c[1].append(_goal(at))
		c[2].append(0.0)
		c[3].append(0.0)
	_clouds[n] = c

## Where somebody may be going: mostly to the others, sometimes only a little further, and sometimes he stays.
func _goal(at: int) -> int:
	var dice: float = squad.rng.randf()
	var best: int = at
	if dice < 0.55:
		for i: int in 3:
			var g: int = squad.rng.randi() % map.size()
			if best == at or map.at[g].x * _ours > map.at[best].x * _ours:
				best = g
		if absf(map.at[best].x) > BotSquad.HOME.position.x - 1.0:
			best = at   # nobody runs into the base of the others
	elif dice < 0.85:
		for i: int in 6:
			var g: int = squad.rng.randi() % map.size()
			if map.walk(at, g) < 22.0:
				return g
	return best

## Somebody of the team sees him now.
func saw(n: int, where: Vector3) -> void:
	var was: float = float(_last.get(n, -9.0))
	_last[n] = squad.clock
	_back.erase(n)
	_from[n] = [map.of(where), squad.clock]
	if squad.clock - was < 0.2 and _clouds.has(n):
		return
	_scatter(n, PackedInt32Array([map.of(where)]))

## Something was heard, or came from there. Nobody knows who it was: most likely the one who was thought to be nearest.
func heard(where: Vector3, sure: float) -> void:
	for m: Dictionary in _noises:
		if squad.clock - float(m["when"]) < 0.5 and (m["at"] as Vector3).distance_to(where) < 7.0:
			return   # the same one, told by another ear
	_noises.append({"at": where, "when": squad.clock})
	if _noises.size() > 12:
		_noises.pop_front()
	var place: int = map.of(where)
	var who: int = -1
	var best: float = -1.0
	for n: int in _clouds:
		if squad.clock - float(_last.get(n, -9.0)) < 0.7:
			if map.walk((_clouds[n][0] as PackedInt32Array)[0], place) < 9.0:
				return   # that is the one they see anyway
			continue
		var near: float = squad.rng.randf() * 0.5
		for at: int in _clouds[n][0]:
			near += 1.0 / (1.0 + map.walk(at, place) * 0.15)
		if near > best:
			best = near
			who = n
	if who < 0:
		return
	var c: Array = _clouds[who]
	for i: int in MANY:
		if squad.rng.randf() < sure:
			c[0][i] = place if squad.rng.randf() < 0.6 else map.links[place][squad.rng.randi() % map.links[place].size()]
			c[1][i] = _goal(c[0][i])
			c[2][i] = 0.0
			c[3][i] = 0.0

## Seconds until the first of them can be at a place, when he has run there by the shortest way since somebody last knew for certain where he was.
## Below 0: he may be there already, that long. INF: nobody is left who could come.
func soonest(place: int) -> float:
	var best: float = INF
	for n: int in _from:
		best = minf(best, _needs(n, place))
	return best

## How many of them can be there by now.
func due(place: int) -> int:
	var many: int = 0
	for n: int in _from:
		many += 1 if _needs(n, place) <= 0.0 else 0
	return many

func _needs(n: int, place: int) -> float:
	var metres: float = 1e9
	if _from[n][0] >= 0:
		metres = map.walk(_from[n][0], place)
	else:
		for h: int in _home:
			metres = minf(metres, map.walk(h, place))
	return metres / QUICK - (squad.clock - float(_from[n][1]))

## He is down: nobody has to look for him until he comes back.
func gone(n: int) -> void:
	_clouds.erase(n)
	_from.erase(n)
	_last.erase(n)
	_back[n] = squad.clock + squad.scene.rules.respawn_after()

## He is back at his base.
func home(n: int) -> void:
	_back.erase(n)
	_last.erase(n)
	_from[n] = [-1, squad.clock]
	_scatter(n, _home)

func tick(delta: float) -> void:
	for n: int in _back.keys():
		if squad.clock >= float(_back[n]):
			home(n)
	for n: int in _clouds:
		_waited[n] = float(_waited.get(n, 0.0)) + delta
	if not _clouds.is_empty():
		_turn = (_turn + 1) % _clouds.size()
		var n: int = _clouds.keys()[_turn]
		_walk(n, float(_waited[n]))
		_waited[n] = 0.0
	_sum_in -= delta
	if _sum_in <= 0.0:
		_sum_in = 0.2
		_add_up()
	_weigh(2)

func _walk(n: int, time: float) -> void:
	if squad.clock - float(_last.get(n, -9.0)) < 0.35:
		return   # he is in sight
	var c: Array = _clouds[n]
	var at: PackedInt32Array = c[0]
	var goal: PackedInt32Array = c[1]
	var left: PackedFloat32Array = c[2]
	var stays: PackedFloat32Array = c[3]
	var eyes: Array = squad.lookouts(team)
	var wrong: PackedInt32Array = []
	var right: PackedInt32Array = []
	for i: int in MANY:
		if stays[i] > 0.0:
			stays[i] -= time
		elif at[i] == goal[i]:
			goal[i] = _goal(at[i])
			stays[i] = squad.rng.randf_range(0.4, 4.5)
		else:
			left[i] -= time * QUICK * (0.45 + 0.55 * float(i) / MANY)   # not everybody is in the same hurry
			while left[i] <= 0.0 and at[i] != goal[i]:
				at[i] = map.step(at[i], goal[i])
				left[i] += map.walk(at[i], map.step(at[i], goal[i])) if at[i] != goal[i] else 0.0
			left[i] = maxf(left[i], 0.0)
		if _looked_at(eyes, at[i]):
			wrong.append(i)
		else:
			right.append(i)
	for i: int in wrong:
		var k: int = right[squad.rng.randi() % right.size()] if not right.is_empty() else i
		if at[k] == at[i]:      # one that was only overlooked there is no better
			at[i] = _elsewhere(eyes, at[i])
		else:
			at[i] = at[k]
			left[i] = left[k]
		goal[i] = _goal(at[i])
		stays[i] = squad.rng.randf_range(0.0, 2.0)
	_clouds[n] = [at, goal, left, stays]

## Does somebody of the team look there now, so that he would have seen him? A quick look into the distance may miss one.
func _looked_at(eyes: Array, place: int) -> bool:
	for e: Array in eyes:
		if map.seen(e[0], place) < 0.5:
			continue
		var to: Vector3 = (map.at[place] - (e[1] as Vector3)) * Vector3(1, 0, 1)
		var far: float = to.length()
		if (far < 2.0 or to.dot(e[2]) > far * float(e[3])) and squad.rng.randf() < (0.75 if far < 20.0 else 0.35) and squad.scene.effects.smoke_between(e[1], map.at[place] + Vector3.UP * 1.5) < Effects.HIDES:
			return true
	return false

## All guesses were wrong. Then he is somewhere near by where nobody looks.
func _elsewhere(eyes: Array, was: int) -> int:
	var best: int = was
	var close: float = 1e9
	for i: int in 14:
		var g: int = squad.rng.randi() % map.size()
		var far: float = map.walk(was, g) + squad.rng.randf() * 12.0
		if far < close and absf(map.at[g].x - 24.0 * _ours) > 4.0 and not eyes.any(func(e: Array) -> bool: return map.seen(e[0], g) >= 0.5):
			close = far
			best = g
	return best

func _add_up() -> void:
	heat.fill(0.0)
	for n: int in _clouds:
		for at: int in _clouds[n][0]:
			heat[at] += 1.0 / MANY
	hot.clear()
	for i: int in map.size():
		var sum: float = heat[i]
		for k: int in map.links[i]:
			sum += heat[k]
		around[i] = sum
		if heat[i] > 0.04:
			hot.append([i, heat[i]])
	hot.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])

## From where one is probably seen. A few places in every picture, and then it counts.
func _weigh(places: int) -> void:
	for k: int in places:
		if _risk_at >= mini(hot.size(), 40):
			risk = _risk_next.duplicate()
			_risk_next.fill(0.0)
			_risk_at = 0
			return
		var h: int = hot[_risk_at][0]
		var much: float = float(hot[_risk_at][1]) * 0.25
		var row: int = h * map.size()
		for i: int in map.size():
			var s: int = map._sees[row + i]
			if s > 0:
				_risk_next[i] += much * s
		_risk_at += 1

## How many of them there are within some metres on foot.
func near(place: int, metres: float) -> float:
	var sum: float = 0.0
	for h: Array in hot:
		if map.walk(place, h[0]) < metres:
			sum += h[1]
	return sum
