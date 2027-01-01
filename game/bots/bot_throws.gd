class_name BotThrows
extends BotHands
## When a fighter throws a grenade, which one, and where to.

var _fool_side: Vector3 = Vector3.ZERO   # where his decoy lies, seen from the enemy
var _thrown: bool = false
var _throws_for: int = 0         # the play this throw belongs to, 0 for his own
var _sneaks: bool = false        # this time he goes after them without a sound
var _own_flash: float = -1.0     # seconds until the own flash goes off, then it goes in

var goes_in: float = -9.0        # until then he goes in with the others and thinks of no other throw
var order: Dictionary = {}       # his part of a throw with others: {what, at, when, go, place, play, kind}, see BotPlays

func _can_throw() -> bool:
	return not (grenades.is_empty() or _loading > 0.0 or _drawing > 0.0 or body.frozen or body.arms.throwing >= 0.0) and has_gun() and _clock - _hurt_at > 0.8

## Is it worth a grenade, and does the arc reach the place? He need not have seen anybody: that somebody is probably there is reason enough.
func _may_throw() -> bool:
	if not order.is_empty() or squad.clock < goes_in or not _can_throw():
		return false
	var far: float = Vector2(body.global_position.x - _spot.x, body.global_position.z - _spot.z).length()
	if far < 7.0 or far > 34.0 or rng.randf() > 0.30 * float(temper["throws"]) + 0.10 * wits():
		return false
	if _sure_there() < 0.35:
		return false
	# With others, when they are near: the better they are, the more often.
	if rng.randf() < 0.10 + 0.75 * wits() and squad.plays.call_out(self, _spot):
		return _obey()
	var what: String = grenades[rng.randi() % grenades.size()]
	var goal: Vector3 = _spot
	match what:
		"fogbank":
			goal = _where_to_hide(far)
		"parrot":
			goal = _where_to_fool(far)
		_:
			goal = goal_for(what, _spot)
	return goal.is_finite() and squad.plays.is_free(body.team, what, goal) and _throw(what, goal)

## Where to throw it so that it gets them at that place: there, or in the opening through which one comes to them. INF: it cannot be done from here.
func goal_for(what: String, at: Vector3) -> Vector3:
	var reach: float = 4.2 if what == "squall" else 7.0
	var ground: BotMap = squad.ground
	var place: int = ground.of(at)
	var e: Array[int] = ground.edge(place, ground.of(body.global_position))
	var goals: Array[Vector3] = [at]
	for i: int in [e[0], e[1]]:
		if i >= 0 and ground.at[i].distance_to(at) < reach and (what == "squall" or ground.seen(i, place) > 0.3):
			goals.append(ground.at[i])
	var from: Vector3 = eyes() + Vector3.UP * 0.05
	for goal: Vector3 in goals:
		var far: float = Vector2(goal.x - from.x, goal.z - from.z).length()
		if far < 7.0 or far > 18.0:
			continue
		var speed: Vector3 = arc(from, goal + Vector3.UP * 0.1, Items.rule("throw"))
		if speed != Vector3.ZERO and _arc_free(from, speed, goal):
			return goal
	return Vector3.INF

## His part of a throw with others: he throws when it is time, keeps out of sight until the last one has gone off, and then goes in with them.
## Returns true while that decides what he does.
func _obey() -> bool:
	if order.is_empty():
		return false
	if squad.clock > float(order["go"]) + 0.5 or blind > 0.0 or (sees(_target) and _far_to(_spot) < 13.0 and _clock - _hurt_at < 1.5):
		order = {}           # something else has come up
		return false
	if squad.clock >= float(order["go"]):
		var place: Vector3 = order["place"]
		order = {}
		if Items.weapon(main)["class"] != "Sniper":
			_suspect(place, 0.9)
			_hurry = 5.0     # in, all together
			_sneaks = false
			_rush_in(5.0)
			goes_in = squad.clock + 3.5
			_do(Doing.HUNT, 0.0)
			_way = []
		return false
	if order["what"] != "" and squad.clock >= float(order["when"]):
		var what: String = order["what"]
		order["what"] = ""
		if grenades.has(what) and _can_throw() and _throw(what, order["at"], order["play"]):
			return true
	if order["what"] == "" and squad.clock < float(order["go"]) - 0.4 and body.global_position.distance_to(order["place"]) > 9.0:
		return false         # nothing to throw, or thrown already: he gets nearer meanwhile
	if doing != Doing.THROW:
		if doing != Doing.HOLD:
			_do(Doing.HOLD, 6.0)
			_way = []
		crouched = false
	return true

func _rush_in(_seconds: float) -> void:
	pass

## Smoke goes between him and where they are, so that they do not see him come, or go. Never in front of a mate who is shooting.
func _where_to_hide(far: float) -> Vector3:
	if far < 12.0 or not (_eye_line(_spot) or squad.nav.openness(body.global_position.lerp(_spot, 0.4)) >= 5):
		return Vector3.INF   # nothing to hide from
	var goal: Vector3 = body.global_position.lerp(_spot, clampf(minf(far * 0.6, 13.0) / far, 0.0, 1.0))
	for b: Bot in squad.bots:
		if b != self and b.body.team == body.team and b.doing == Doing.FIGHT and b.body.down < 0.0 and Geometry3D.get_closest_point_to_segment(goal, b.body.global_position, b._spot if b._spot.is_finite() else _spot).distance_to(goal) < 5.5:
			return Vector3.INF
	return goal

## A decoy goes to one side of them. He comes from the other.
func _where_to_fool(far: float) -> Vector3:
	var to: Vector3 = ((_spot - body.global_position) * Vector3(1, 0, 1)).normalized()
	var across: Vector3 = Vector3.UP.cross(to) * (1.0 if rng.randf() < 0.5 else -1.0)
	for side: float in [1.0, -1.0]:
		var at: Vector3 = body.global_position + to * minf(far * 0.75, 13.0) + across * side * 7.0
		if squad.nav.can_stand(at) and at.distance_to(body.global_position) > 7.0 and at.distance_to(body.global_position) < 17.5:
			_fool_side = across * side
			return at
	return Vector3.INF

## In trouble behind cover, with the way out in the open: a cloud between him and them.
func _smoke_out(danger: Vector3) -> bool:
	if not grenades.has("fogbank") or _loading > 0.0 or _drawing > 0.0 or body.frozen or body.arms.throwing >= 0.0 or not has_gun():
		return false
	var far: float = _far_to(danger)
	var goal: Vector3 = body.global_position.lerp(danger, clampf(6.5 / maxf(far, 0.1), 0.0, 1.0))
	return far > 7.0 and squad.plays.is_free(body.team, "fogbank", goal) and _throw("fogbank", goal)

func _throw(what: String, goal: Vector3, play: int = 0) -> bool:
	var from: Vector3 = eyes() + Vector3.UP * 0.05
	var miss: float = deg_to_rad(float(skill()["throw"]))
	for low: bool in ([true, false] if _far_to(goal) < 7.4 else [false]):
		var speed: Vector3 = arc(from, goal + Vector3.UP * 0.1, Items.rule("lob" if low else "throw"))
		if speed == Vector3.ZERO or not _arc_free(from, speed, goal):
			continue
		_throw_speed = Basis(Vector3.UP, rng.randfn(0.0, miss)) * speed * (1.0 + rng.randfn(0.0, miss * 0.6))
		grenades.erase(what)
		_thrown = false
		_way = []
		crouched = false
		squad.plays.note(body.team, what, goal, play)
		_throws_for = play
		body.arms.start_throw(what, low)
		squad.scene.ears.bot_pulls(body)
		_do(Doing.THROW, BotArms.THROW)
		return true
	return false

## The speed that takes a grenade from one place to the other: the flat arc if there is one. ZERO: out of reach.
static func arc(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var flat: Vector3 = (to - from) * Vector3(1, 0, 1)
	var x: float = flat.length() - (4.4 if speed > 10.0 else 2.2)   # it bounces and rolls that much further
	var y: float = to.y - from.y
	var g: float = 13.0
	var s2: float = speed * speed
	var root: float = s2 * s2 - g * (g * x * x + 2.0 * y * s2)
	if root < 0.0 or x < 1.0:
		return Vector3.ZERO
	var angle: float = atan((s2 - sqrt(root)) / (g * x))
	return flat.normalized() * speed * cos(angle) + Vector3.UP * speed * sin(angle)

func _arc_free(from: Vector3, speed: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var at: Vector3 = from
	for i: int in 16:
		var next: Vector3 = at + speed * 0.1
		speed.y -= 1.3
		var hit: Dictionary = space.intersect_ray(Ray.make(at, next))
		if not hit.is_empty():
			# On the floor, and with only the last roll left to go.
			return (hit["normal"] as Vector3).y > 0.7 and (hit["position"] as Vector3).distance_to(to) < 5.4 and _clear_roll(hit["position"], to)
		at = next
	return true

func _clear_roll(from: Vector3, to: Vector3) -> bool:
	return body.get_world_3d().direct_space_state.intersect_ray(Ray.make(from + Vector3.UP * 0.12, to.lerp(from, 0.3) + Vector3.UP * 0.12)).is_empty()

func _throwing() -> void:
	if doing != Doing.THROW or _thrown or body.arms.throwing < BotArms.RELEASE:
		return
	_thrown = true
	var ahead: Vector3 = _throw_speed.normalized()
	squad.scene.ears.bot_throws(body, body.arms.item, eyes() + ahead * 0.35 - Vector3.UP.cross(ahead).normalized() * 0.18, _throw_speed)
	if body.arms.item == "parrot" and _spot.is_finite():
		# While they turn to the noise, he comes from the other side.
		_hurry = 5.0
		var beside: Vector3 = _spot - _fool_side * 6.0
		var first: PackedVector3Array = squad.nav.way(body.global_position, beside, _shy())
		var then: PackedVector3Array = squad.nav.way(beside, _spot, _shy())
		if squad.nav.can_stand(beside) and not first.is_empty() and not then.is_empty():
			first.append_array(then)
			_way = first
			_step = 0
	elif body.arms.item == "fogbank" and _spot.is_finite():
		if body.health > 45.0:
			_hurry = 4.5     # across while they see nothing
		else:
			_away_from(_spot)
	if body.arms.item == "whiteout":
		_own_flash = Thrown.fuse_of("whiteout") + 0.05
		if _clock > _opens_until:
			_away_from(_spot if _spot.is_finite() else body.global_position + ahead * 8.0)

var _opens_until: float = -9.0   # he throws in order to go in right behind it, see BotDuel._storm()
