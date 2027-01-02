class_name BotSquad
extends RefCounted
## What all bots share: who can be seen, what can be heard, what mates tell each other, and where their bullets go.
## A bot only learns about others through saw(), heard() and told(). Nothing else may give away where the player is.

const LOOKS: int = 3             # bots that may look at somebody in one frame
const THINKERS: int = 2          # and that may decide anew in one step: nine of them ten times a second need one or two
var thinkers: int = 0
var _thought: int = -1
var EYES: float = Items.rule("view_reach")                                  # metres
const BESIDE: float = 1.7        # so near somebody behind the back may be felt

var scene: Practice
var nav: BotNav = BotNav.new()
var bots: Array[Bot] = []
var level: String = "normal"
var awake: bool = true           # false: they walk about and notice nobody, as behind the menu
var clock: float = 0.0
var looks: int = 0               # rays used in the last frame, for the tests
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pairs: Array[Array] = []    # bot, number of the other
var _next: int = 0
var _awake: int = 0
var _tales: Array[Dictionary] = []
var _seen_fire: Dictionary = {}
var ground: BotMap               # the same map, as somebody thinks of it who knows it
var guess: Dictionary = {}       # team -> where it believes the others to be
var plays: BotPlays              # grenades that are thrown together

func _init(practice: Practice) -> void:
	scene = practice
	rng.seed = randi()   # the luck of a match is one chain: a test that sets its beginning gets the same match again

func add(body: PracticeTarget, kind: String) -> Bot:
	var b: Bot = Bot.new(body, self, kind)
	bots.append(b)
	body.brain = b
	body.nav_near = nav
	return b

func ready() -> void:
	nav.dens_near(Vector3.ZERO, 0.0)   # worked out now, not in the middle of a fight
	_pairs.clear()
	var teams: Dictionary = {scene.me: scene.weapons.team}
	for t: PracticeTarget in scene.targets:
		teams[t.number] = t.team
	if ground == null:
		ground = BotMap.new(nav)
		ground.learn()
		for team: String in ["reef", "ember"]:
			ground.learn_sides(team, _base(team))
		plays = BotPlays.new(self)
	guess = {"reef": BotGuess.new(self, "reef"), "ember": BotGuess.new(self, "ember")}
	begin()
	for b: Bot in bots:
		for n: int in teams:
			if teams[n] != b.body.team:
				_pairs.append([b, n])
	# One after the other, so that nobody is looked at by all in the same frame.
	_pairs.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] * 7 + (a[0] as Bot).body.number * 3) % 11 < (b[1] * 7 + (b[0] as Bot).body.number * 3) % 11)

## The places of their base, as the map in the head has them.
func _base(team: String) -> PackedInt32Array:
	var out: PackedInt32Array = []
	for at: Vector3 in places_at_home(team):
		if not out.has(ground.of(at)):
			out.append(ground.of(at))
	return out

## Everybody at home: nobody has moved yet, and both sides know that much.
func begin() -> void:
	for team: String in guess:
		var others: Array[int] = []
		for n: int in scene.score.people.size():
			if not team_of(n).is_empty() and team_of(n) != team:
				others.append(n)
		guess[team].start(others)
	for b: Bot in bots:
		b.look_anew()
	if plays:
		plays.forget()

## Who of a team looks where, now: [place, eyes, which way]. Once in a picture.
var _side_turn: bool = false
var _lookouts: Dictionary = {}
var _asked: float = -1.0
func lookouts(team: String) -> Array:
	if _asked != clock:
		_asked = clock
		_lookouts = {"reef": [], "ember": []}
		for b: Bot in bots:
			if b.body.fights and b.body.down < 0.0 and b.blind <= 0.0:
				_lookouts[b.body.team].append([ground.of(b.body.global_position), b.eyes(), b.gaze_way(), b.view_edge()])
		if alive(scene.me):
			_lookouts[scene.weapons.team].append([ground.of(scene.player.global_position), head_of(scene.me), faces(scene.me), cos(deg_to_rad(Weapons.width_of_view(scene.weapons.data["class"], scene.weapons.aim) * 0.5))])
	return _lookouts[team]

# ---------- people ----------
func body_of(n: int) -> PracticeTarget:
	for t: PracticeTarget in scene.targets:
		if t.number == n:
			return t
	return null

func name_of(n: int) -> String:
	return scene.score.people[n]["name"]

func team_of(n: int) -> String:
	return scene.weapons.team if n == scene.me else (body_of(n).team if body_of(n) else "")

func alive(n: int) -> bool:
	if n == scene.me:
		return scene.away < 0.0 and scene.ghost.state == Ghost.OFF
	var t: PracticeTarget = body_of(n)
	return t != null and t.down < 0.0

## In the first second of a life: everybody can see it, and nobody wastes a round on it.
func is_safe(n: int) -> bool:
	return scene.safe > 0.0 if n == scene.me else body_of(n) != null and body_of(n).safe > 0.0

func faces(n: int) -> Vector3:
	if n == scene.me:
		return Basis(Vector3.UP, -deg_to_rad(scene.player.heading)) * Vector3.FORWARD
	return body_of(n).brain.gaze_way()

func feet(n: int) -> Vector3:
	return scene.player.global_position if n == scene.me else body_of(n).global_position

func head_of(n: int) -> Vector3:
	if n == scene.me:
		return scene.player.global_position + Vector3.UP * scene.player.eye
	var t: PracticeTarget = body_of(n)
	return t.head_now()

func chest_of(n: int) -> Vector3:
	return feet(n) + Vector3.UP * (head_of(n).y - feet(n).y) * 0.74

func speed_of(n: int) -> Vector3:
	return scene.player.velocity if n == scene.me else body_of(n).velocity

# ---------- every frame ----------
## May one more bot decide now, or is it enough for this step of the physics? Then he follows in the next one.
func may_think() -> bool:
	if _thought != Engine.get_physics_frames():
		_thought = Engine.get_physics_frames()
		thinkers = 0
	thinkers += 1
	return thinkers <= THINKERS

func tick(delta: float) -> void:
	clock += delta
	looks = 0
	thinkers = 0
	if not awake:
		return
	_tell()
	# One side in one picture, the other in the next.
	_side_turn = not _side_turn
	guess["ember" if _side_turn else "reef"].tick(delta * 2.0)
	plays.tick()
	# Whoever is in the air or just out of his corner for a blink keeps his eyes on the one he came out for.
	for b: Bot in bots:
		if b.keen >= 0 and looks < LOOKS - 1:
			_look(b, b.keen)
	_awake = (_awake + 1) % maxi(1, bots.size())
	var wakes: Bot = null
	for i: int in bots.size():
		var b: Bot = bots[(_awake + i) % bots.size()]
		if b.waking >= 0 and looks < LOOKS:
			wakes = b
			break
	if wakes:
		var who: int = wakes.waking
		wakes.waking = -1            # and if he is still there, saw() says so again
		_look(wakes, who)
	var tried: int = 0
	while looks < LOOKS and tried < _pairs.size():
		_next = (_next + 1) % _pairs.size()
		tried += 1
		_look(_pairs[_next][0], _pairs[_next][1])

func _look(b: Bot, n: int) -> void:
	if not b.body.fights or b.body.down >= 0.0:
		return
	if b.blind > 0.6 or not alive(n):
		b.not_seen(n)
		return
	var eyes: Vector3 = b.eyes()
	var head: Vector3 = head_of(n)
	var to: Vector3 = head - eyes
	var far: float = to.length()
	var ahead: float = Vector3(to.x, 0, to.z).normalized().dot(b.gaze_way())
	# A blinded eye first gets back what is close.
	# Chest to chest the other fills the view, also a little beside the eye that looks past him.
	var close: bool = far < 1.5 and b.blind <= 0.0 and (feet(n) - b.body.global_position).normalized().dot(b.gaze_way()) > 0.3
	if far > (EYES if b.blind <= 0.0 else 7.0) or (ahead < b.view_edge() and not close):
		if far < BESIDE and b.blind <= 0.0 and not b.felt(n):
			looks += 1
			if scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes, head)).is_empty():
				b.feel(n, feet(n))
		elif far > 4.0:
			b.left_alone(n)
		b.not_seen(n)
		return
	looks += 1
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var head_free: bool = space.intersect_ray(Ray.make(eyes, head)).is_empty()
	var chest_free: bool = space.intersect_ray(Ray.make(eyes, chest_of(n))).is_empty()
	if not (head_free or chest_free):
		b.not_seen(n)
		return
	var clear: float = scene.effects.clear_of(eyes, feet(n), head)   # what the smoke leaves of him
	if clear < 1.0 - Effects.HIDES:
		b.not_seen(n)
		return
	var murk: float = 1.0 + 0.5 * smoothstep(5.0, 14.0, far) if in_the_dark(feet(n)) else 1.0
	b.saw(n, chest_free, far, ahead, murk * lerpf(2.5, 1.0, smoothstep(1.0 - Effects.HIDES, 0.85, clear)), clear)

## Under a roof and away from every lamp: there somebody is made out later, by the player as well.
var _lamps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bulbs.json"))
var _dark: Dictionary = {}
func in_the_dark(at: Vector3) -> bool:
	var cell: Vector3i = Vector3i((at / 2.0).round())
	if not _dark.has(cell):
		var lit: bool = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 2.0, at + Vector3.UP * 14.0)).is_empty()
		for l: Array in _lamps:
			lit = lit or (Vector3(l[0], l[1], l[2]).distance_to(at + Vector3.UP * 1.2) < 5.0 and l[1] > at.y)
		_dark[cell] = not lit
	return _dark[cell]

# ---------- ears ----------
## at: where it was, reach: metres at which it can still be heard, by: who made it (-1: nobody can say), team: whose side makes it.
func noise(at: Vector3, reach: float, by: int, team: String, kind: String) -> void:
	if not awake:
		return
	for b: Bot in bots:
		if b.body.fights and b.body.down < 0.0 and b.body.team != team:
			var far: float = b.body.global_position.distance_to(at)
			if far >= reach:
				continue
			if kind in ["step", "reload", "hands"]:
				if far > reach * Items.rule("hear_walled") and not scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.eyes(), at + Vector3.UP * 0.9)).is_empty():
					continue
				# A quiet step is easily missed, by anybody.
				if reach <= Items.rule("hear_quiet") and rng.randf() > (0.15 + 0.25 * b.wits()) * (1.3 - far / reach):
					continue
			b.heard(at, far, by, kind)

## The fire at a muzzle can be seen by whoever looks that way, also when the shooter himself is not recognised.
func fire_seen(at: Vector3, by: int, team: String) -> void:
	if not awake or clock - float(_seen_fire.get(by, -9.0)) < 0.35:
		return
	_seen_fire[by] = clock
	for b: Bot in bots:
		if not b.body.fights or b.body.down >= 0.0 or b.body.team == team or b.blind > 0.0 or b.sees(by):
			continue
		var to: Vector3 = at - b.eyes()
		if to.length() < EYES and Vector3(to.x, 0, to.z).normalized().dot(b.gaze_way()) > b.view_edge() and scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.eyes(), at)).is_empty() and scene.effects.smoke_between(b.eyes(), at) < Effects.HIDES:
			b.saw_fire(at)

# ---------- what mates say ----------
func report(from: Bot, n: int, at: Vector3) -> void:
	share(from.body.team, n, at, from)

## Somebody of a team has seen an enemy and says where. The player does it as well, without a key.
func share(team: String, n: int, at: Vector3, from: Bot = null) -> void:
	if from == null:
		guess[team].saw(n, at)
	for b: Bot in bots:
		if b != from and b.body.team == team and b.body.fights and b.body.down < 0.0:
			_tales.append({"when": clock + rng.randf_range(0.3, 0.8), "to": b, "who": n, "at": at})

func _tell() -> void:
	while not _tales.is_empty() and _tales[0]["when"] <= clock:
		var tale: Dictionary = _tales.pop_front()
		(tale["to"] as Bot).told(tale["who"], tale["at"])
	if _tales.size() > 60:
		_tales = _tales.slice(-60)

## The player is back at his start, and nobody knows where he is.
func forget_player() -> void:
	gone(scene.me)
	for team: String in guess:
		if team != scene.weapons.team:
			guess[team].home(scene.me)

## 1 for the team that starts in the west, the Counter Terrorists, and -1 for the one in the east.
static func end_of(team: String) -> float:
	return 1.0 if team == "reef" else -1.0

## The bases: behind the long wall at each end of the map, numbers 26 (Counter Terrorists) and 27 (Terrorists) on the plan.
const HOME: Rect2 = Rect2(23.9, -5.0, 5.2, 8.4)   # in the east; the west is its mirror
const APART: float = 1.5
var _homes: Dictionary = {}

func places_at_home(team: String) -> PackedVector3Array:
	if not _homes.has(team):
		var list: PackedVector3Array = []
		var x: float = HOME.position.x
		while x <= HOME.end.x:
			var z: float = HOME.position.y
			while z <= HOME.end.y:
				var at: Vector3 = Vector3(-x * end_of(team), 0.0, z)
				if nav.can_stand(at):
					list.append(at)
				z += 0.8
			x += 0.8
		_homes[team] = list
	return _homes[team]

## From a place at home round the nearer end of the wall and out.
static func way_out(from: Vector3) -> Vector3:
	var end: Vector3 = Vector3(22.9 * signf(from.x), 0.0, 5.6 if from.z > -0.8 else -7.2)
	return ((end - from) * Vector3(1, 0, 1)).normalized()

## Where a life begins, for the player and for bots alike: anywhere in the own base, never the same place by habit, not on top of a mate, and
## out of sight of an enemy who has come in.
func birthplace(team: String) -> Vector3:
	var foes: Array[int] = []
	var mates: Array[int] = []
	for n: int in bots.size() + 1:
		var who: int = scene.me if n == bots.size() else bots[n].body.number
		if alive(who):
			(mates if team_of(who) == team else foes).append(who)
	var best: Vector3 = Vector3.ZERO
	var most: float = -1e9
	var places: PackedVector3Array = places_at_home(team)
	var first: int = rng.randi_range(0, places.size() - 1)
	for i: int in places.size():
		# In an order without a pattern. The first place where nobody is near and nobody looks is good enough.
		var at: Vector3 = places[(first + i * 31) % places.size()]
		var score: float = 0.0
		for who: int in mates:
			score -= maxf(0.0, APART - feet(who).distance_to(at)) * 20.0
		for who: int in foes:
			var far: float = feet(who).distance_to(at)
			if far > 60.0:
				continue
			score -= maxf(0.0, 9.0 - far) * 2.0
			if scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(head_of(who), at + Vector3.UP * 1.5)).is_empty():
				score -= 60.0 if _faces(who, at) else 35.0   # behind his back is better than in front of him
		if score > most:
			most = score
			best = at
			if score >= 0.0:
				break
	return best

func _faces(who: int, at: Vector3) -> bool:
	return ((at - feet(who)) * Vector3(1, 0, 1)).normalized().dot(faces(who) if who == scene.me else body_of(who).front()) > 0.6

## A mate is in trouble and says where. The two nearest who have nothing better to do run there. Returns who answers, or -1.
func help(who: int, team: String, at: Vector3, by: int) -> int:
	var free: Array[Bot] = []
	for b: Bot in bots:
		if b.body.team == team and b.body.number != who and b.body.fights and not b.body.frozen and b.body.down < 0.0 and b.blind <= 0.0 and not b.sees(b._target) and b.body.global_position.distance_to(at) < 42.0:
			free.append(b)
	free.sort_custom(func(a: Bot, b: Bot) -> bool: return a.body.global_position.distance_squared_to(at) < b.body.global_position.distance_squared_to(at))
	# Whoever is shot at knows roughly where it comes from, and says so.
	var from: Vector3 = feet(by) + Vector3(rng.randfn(0.0, 1.8), 0.0, rng.randfn(0.0, 1.8))
	for b: Bot in free.slice(0, 2):
		b.called(from)
	return free[0].body.number if not free.is_empty() else -1

## Somebody has fallen: the list of kills tells everybody.
func gone(n: int, by: int = -1, with: String = "") -> void:
	_avenge(n, by)
	for team: String in guess:
		if team != team_of(n):
			guess[team].gone(n)
	for b: Bot in bots:
		if b.grudge.get("who", -1) == n:
			b.grudge = {}
		if b.body.number == n:
			if by >= 0 and by != n and team_of(by) != b.body.team and (Items.weapon(with) if not with.is_empty() else {}).has("rpm"):
				b.remember(by, feet(by))
			b.fell()
		elif b.body.number == by:
			b.scored(with)
	for b: Bot in bots:
		b.forget(n)

## Whoever has just shot a mate has given his place away and is still busy: the two nearest go for him at once, the clever ones more surely.
func _avenge(n: int, by: int) -> void:
	var team: String = team_of(n)
	if by < 0 or team.is_empty() or team_of(by) == team or not alive(by):
		return
	var near: Array[Bot] = []
	for b: Bot in bots:
		if b.body.team == team and b.body.number != n and b.body.fights and not b.body.frozen and b.body.down < 0.0 and b.blind <= 0.0 and not b.sees(b._target) and not b.data["class"] == "Sniper" and b.body.global_position.distance_to(feet(n)) < 15.0 + 8.0 * b.craft() and rng.randf() < 0.2 + 0.75 * b.wits():
			near.append(b)
	near.sort_custom(func(a: Bot, b: Bot) -> bool: return a.body.global_position.distance_squared_to(feet(n)) < b.body.global_position.distance_squared_to(feet(n)))
	for b: Bot in near.slice(0, 2):
		trades += 1
		b.told(by, feet(by) + Vector3(rng.randfn(0.0, 0.8), 0.0, rng.randfn(0.0, 0.8)))
		b.called(feet(by) + Vector3(rng.randfn(0.0, 0.8), 0.0, rng.randfn(0.0, 0.8)))

var trades: int = 0

# ---------- grenades ----------
## The nearest live grenade that this one can know about.
func danger(b: Bot) -> Thrown:
	for g: Thrown in scene.blasts.in_the_air():
		if g.data["class"] == "Grenade" and g.life > 0.35 and (g.team != b.body.team or g.by == b.body.number) and g.global_position.distance_to(b.body.global_position) < 6.5 and absf(g.global_position.y - b.body.global_position.y) < 2.6:
			return g
	return null

func flash_near(b: Bot) -> Thrown:
	for g: Thrown in scene.blasts.in_the_air():
		var to: Vector3 = g.global_position - b.eyes()
		if g.data["class"] == "Flashbang" and g.life > 0.3 and to.length() < 18.0 and (g.team == b.body.team or Vector3(to.x, 0, to.z).normalized().dot(b.gaze_way()) > b.view_edge()):
			return g
	return null

# ---------- bullets ----------
## Is a friend on the line, nearer than what is aimed at?
func mate_in_line(b: Bot, dir: Vector3, far: float) -> bool:
	var from: Vector3 = b.eyes()
	for t: PracticeTarget in scene.targets:
		if t != b.body and t.team == b.body.team and t.down < 0.0 and _on_line(from, dir, t.global_position + Vector3.UP * 1.2, far):
			return true
	return b.body.team == scene.weapons.team and alive(scene.me) and _on_line(from, dir, scene.player.global_position + Vector3.UP * 1.2, far)

func _on_line(from: Vector3, dir: Vector3, at: Vector3, far: float) -> bool:
	var along: float = (at - from).dot(dir)
	return along > 0.2 and along < far and ((at - from - dir * along) * Vector3(1, 0.4, 1)).length() < 0.55

## The same shape as everybody else, seen from a shooter.
func trace_player(from: Vector3, dir: Vector3) -> Dictionary:
	var p: Vector3 = scene.player.global_position
	var eye: float = scene.player.eye
	var head: Vector3 = p + Vector3.UP * (eye + 0.02)
	var best: Dictionary = {}
	for part: Array in [["head", head, head, 0.13], ["body", p + Vector3.UP * eye * 0.65, p + Vector3.UP * eye * 0.84, 0.23], ["legs", p + Vector3.UP * 0.18, p + Vector3.UP * eye * 0.51, 0.20]]:
		var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, part[1], part[2] + Vector3.UP * 0.001)
		if points[0].distance_to(points[1]) <= part[3] and best.is_empty():
			best = {"distance": from.distance_to(points[0]), "part": part[0], "point": points[0]}
	return best

## One shot of a bot. The same rules as for the player: the map stops it, glass breaks, friends are never hurt, a helmet may save the head.
func fire(b: Bot, yaw: float, pitch: float, cone: float) -> void:
	var me: PracticeTarget = b.body
	var data: Dictionary = b.data
	var from: Vector3 = b.eyes()
	var muzzle: Array[Vector3] = me.muzzle()
	var eye: Vector3 = scene.camera.global_position
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var stopped: Dictionary = {}   # one roll for each helmet and shot
	var marks: int = 0
	for i: int in int(data["pellets"]):
		var angle: float = rng.randf() * TAU
		var off: float = deg_to_rad(cone * sqrt(rng.randf()))
		var dir: Vector3 = Bot.way_of(yaw + off * cos(angle), pitch + off * sin(angle))
		var wall: Dictionary = space.intersect_ray(Ray.make(from, from + dir * 120.0))
		var limit: float = from.distance_to(wall["position"]) if not wall.is_empty() else 120.0
		var struck: Array[Array] = []   # everybody on the way, nearest first
		for t: PracticeTarget in scene.targets:
			if t == me or t.down >= 0.0:
				continue
			var r: Dictionary = t.trace(from, dir)
			if not r.is_empty() and r["distance"] < limit:
				struck.append([r["distance"], t.number, r])
		if alive(scene.me) and scene.safe <= 0.0:
			var r: Dictionary = trace_player(from, dir)
			if not r.is_empty() and r["distance"] < limit:
				struck.append([r["distance"], scene.me, r])
		struck.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		# A sniper round loses power in everybody on its way. Of the other weapons a round goes on through a mate, who only jerks.
		var most: int = int(data.get("pierce_most", 1))   # how many people one round can go through
		if data["class"] != "Sniper":
			var ahead: int = 0
			while ahead < struck.size() and team_of(struck[ahead][1]) == me.team:
				ahead += 1
			most += ahead
		var end: float = struck[most - 1][0] if struck.size() >= most else limit
		scene.weapons._through_glass(from, dir, end, i < 2)
		if i == 0 and (rng.randf() < 0.5 or data["class"] == "Sniper"):
			scene.effects.tracer(muzzle[0], from + dir * end)
		if struck.size() < most and not wall.is_empty() and (eye.distance_to(wall["position"]) < 30.0 or i < 2):
			scene.effects.bullet(wall, dir, i < 1 and eye.distance_to(wall["position"]) < 30.0)
		for k: int in mini(most, struck.size()):
			marks += _hit(b, from, dir, struck[k], pow(float(data.get("pierce", 1.0)), k), stopped, marks)
	scene.ears.bot_fired(me, muzzle[0])
	noise(from, Items.rule("hear_shot"), me.number, me.team, "shot")
	fire_seen(muzzle[0], me.number, me.team)

## What one round does to one person. share: how much of its power is left. Returns 1 if it left a mark.
func _hit(b: Bot, from: Vector3, dir: Vector3, what: Array, share: float, stopped: Dictionary, marks: int) -> int:
	var me: PracticeTarget = b.body
	var data: Dictionary = b.data
	var who: int = what[1]
	var found: Dictionary = what[2]
	var target: PracticeTarget = body_of(who)
	if team_of(who) == me.team:
		if target and marks < 2:
			scene.effects.tap(found["point"], dir)
			target.flinch(dir, 0.55)
			return 1
		return 0
	var head: bool = found["part"] == "head"
	var amount: float = Ballistics.damage(data, what[0], head) * share
	var saved: bool = false
	if head and (target.has_helmet if target else scene.hud.helmet):
		if not stopped.has(who):
			stopped[who] = rng.randf() < float(data["helmet_stops"])
		if stopped[who]:
			saved = true
			head = false
			amount = Ballistics.damage(data, what[0], false) * share * Items.helmet_share
	if head and int(data["pellets"]) == 1:
		amount = maxf(amount, target.health if target else scene.health)
	b.landed += 1
	if target == null:
		scene.hurt_player(amount, saved, from, me.number, me.weapon_id, head)
		return 0
	var left: int = 0
	if saved:
		scene.effects.glance(found["point"], dir)
		target.lose_helmet(dir)
	elif marks < 3:
		target.mark(from, dir, found["point"], Vector3.ZERO, false)
		scene.effects.wound(found["point"], dir, head)
		left = 1
	target.blame(me.number, me.weapon_id)
	target.hurt(amount, head, dir, found["point"], Weapons.PUSH.get(data["class"], 1.0) * share)
	return left

## A cut or a stab with the knife. The same reach and the same harm as for the player.
func cut(b: Bot, stab: bool) -> bool:
	var me: PracticeTarget = b.body
	var data: Dictionary = b.data
	var from: Vector3 = b.eyes()
	var dir: Vector3 = Bot.way_of(b.yaw, 0.0)
	var close: float = float(data["reach"]) + 0.25
	var who: int = -1
	for n: int in b.known:
		if not alive(n) or is_safe(n):
			continue
		var to: Vector3 = (feet(n) - me.global_position) * Vector3(1, 0, 1)
		if to.length() - 0.25 < close and to.normalized().dot(dir) > 0.80 and scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(from, chest_of(n))).is_empty():
			close = to.length() - 0.25
			who = n
	scene.ears.bot_slashes(me, who >= 0, stab)
	if who < 0:
		return false
	var behind: bool = faces(who).dot(dir) > 0.45
	var amount: float = data["stab_behind" if behind else "stab"] if stab else data["from_behind" if behind else "damage"]
	b.landed += 1
	var target: PracticeTarget = body_of(who)
	if target == null:
		scene.hurt_player(amount, false, from, me.number, me.weapon_id, false)
		return true
	var at: Vector3 = chest_of(who) - dir * 0.2
	var across: Vector3 = (dir.cross(Vector3.UP) + Vector3.UP * 0.4).normalized()
	target.mark(from, dir, at, across * (0.5 if stab else 1.0), true)
	scene.effects.gash(at, dir, across, stab, false)
	target.blame(me.number, me.weapon_id)
	target.hurt(amount, false, dir, at, 0.8 if stab else 0.55)
	return true
