class_name PracticeTarget
extends PerfWalker
## A fighter that can be hit. With a brain (game/bots) it fights; without one it walks along its route.

signal went_down(target: PracticeTarget, head: bool)
signal footstep(where: Vector3, loudness: float)
signal hit_ground(where: Vector3)
signal gun_dropped(place: Transform3D, speed: Vector3)
signal helmet_landed(where: Vector3)
signal harmed(target: PracticeTarget, amount: float)
signal groaned(target: PracticeTarget, fell: bool)

const SWAY: float = 0.17        # radians the upper body leans at most when a blast is very close
const BACK_AFTER: float = 5.0   # the same wait as the player
## Rods of the lying body that stop a bullet: two points and a radius.
const FLESH: Array[Array] = [[Ragdoll.PELVIS, Ragdoll.CHEST, 0.17], [Ragdoll.HEAD, Ragdoll.HEAD, 0.125], [Ragdoll.HIP_L, Ragdoll.KNEE_L, 0.095], [Ragdoll.HIP_R, Ragdoll.KNEE_R, 0.095], [Ragdoll.KNEE_L, Ragdoll.FOOT_L, 0.075], [Ragdoll.KNEE_R, Ragdoll.FOOT_R, 0.075], [Ragdoll.SHOULDER_L, Ragdoll.ELBOW_L, 0.065], [Ragdoll.SHOULDER_R, Ragdoll.ELBOW_R, 0.065], [Ragdoll.ELBOW_L, Ragdoll.HAND_L, 0.055], [Ragdoll.ELBOW_R, Ragdoll.HAND_R, 0.055]]

var nickname: String = ""
var character: String = ""      # which fighter of People this is
var health: float = 100.0
var down: float = -1.0
var frozen: bool = false
var last_dir: Vector3 = Vector3.FORWARD
var _doll: Ragdoll
var _hips_rest: Transform3D
var _chest_turn: Basis
var _thud: bool = false
var _ground: float = 0.0
var _speed: Vector3 = Vector3.ZERO
var _before: Vector3 = Vector3.ZERO
var team: String = "ember"
var stunned: float = 0.0
var has_helmet: bool = true
var _solid: AnimatableBody3D
var _helmet_home: Node
var _helmet_place: Transform3D
## Things flying off: node, speed, spin, kind.
var _loose: Array[Dictionary] = []
var voice: float = 1.0          # everyone groans a little higher or lower
var _quiet: float = 0.0
var _jolt: float = 0.0          # how hard the last hit still shakes the body
var _jolt_dir: Vector3 = Vector3.FORWARD
var _cover: float = 0.0         # how far the arm is before the eyes
var number: int = -1            # the line in the score book
var sway: float = 0.0           # how far a blast still rocks the body, 0 to 1
var _sway_way: Vector3 = Vector3.FORWARD
var _sway_age: float = 0.0
var shaken: float = 0.0         # seconds until the aim is steady again after a blast
var fresh: float = 0.0          # seconds the sign of his weapon still stays over his head
var seen: float = 0.0           # seconds this one stays on the small map of the other side
var safe: float = 0.0           # seconds in which this one cannot be hurt, after coming back
var last_by: int = -1           # who hurt them last, and with what
var last_with: String = "ironhorn"
var dents: int = 0              # cuts the helmet has taken
var stays: bool = false         # lies there until someone else clears it away
var look_at_point: Vector3 = Vector3.INF   # what the eyes follow; INF: they look around
var weapon_id: String = ""      # what is in the hands
var arms: BotArms
var brain: Bot                  # given: it sees, thinks and shoots
var fights: bool = false        # the brain is in charge, not the route
var velocity: Vector3 = Vector3.ZERO
var _skin: Wounds
var _shell: Wounds

func prepare(which_team: String) -> void:
	team = which_team
	for m: MeshInstance3D in skeleton.find_children("char_*", "MeshInstance3D", true, false):
		_skin = Wounds.new(m, skeleton)
	if helmet:
		_helmet_home = helmet.get_parent()
		_helmet_place = helmet.transform
		_shell = Wounds.new(helmet, null)
	_solid = AnimatableBody3D.new()
	_solid.sync_to_physics = false
	_solid.collision_layer = 2
	_solid.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	_solid.add_child(shape)
	add_child(_solid)
	# The gun of the model itself is only a stand-in. In the hands is the real one.
	if gun:
		gun.visible = false
	arms = BotArms.new(self)
	hold("ironhorn" if team == "ember" else "swiftlet")

## pace: how fast this one goes without a gun; what is in the hands slows everybody alike.
var pace: float = 0.0
func hold(id: String) -> void:
	weapon_id = id
	if pace > 0.0:
		speed = pace * float(Items.weapon(id)["move_speed"])
	arms.take(id)

func tick(delta: float) -> void:
	_tumble(delta)
	_quiet = maxf(0.0, _quiet - delta)
	seen = maxf(0.0, seen - delta)
	fresh = maxf(0.0, fresh - delta)
	if safe > 0.0:
		safe -= delta
		if safe <= 0.0:
			Fading.take_off(self)
	shaken = maxf(0.0, shaken - delta)
	_sway_age += delta
	if _sway_age > 0.95:
		sway = 0.0
	if down >= 0.0:
		down += delta
		_fall(delta)
		if down > BACK_AFTER and not stays:
			_stand_up()
		return
	_speed = _speed.lerp((global_position - _before) / maxf(delta, 0.001), 0.3) if global_position.distance_to(_before) < 1.0 else Vector3.ZERO
	_before = global_position
	stunned = maxf(0.0, stunned - delta)
	arms.tick(delta)
	if brain and (fights or brain.astray):
		brain.tick(delta)
		_go(delta)
		if stunned > 0.0 and not _owed:
			bend("head", Vector3.RIGHT, 0.40 * minf(1.0, stunned))
			bend("spine_02", Vector3.RIGHT, 0.22 * minf(1.0, stunned))
	elif frozen or stunned > 0.0:
		stride(Vector3.ZERO, delta)
		if stunned > 0.0:
			# Blinded: the head goes down and the body curls up a little.
			pose("head", Vector3.RIGHT, 0.45 * minf(1.0, stunned))
			pose("spine_02", Vector3.RIGHT, 0.32 * minf(1.0, stunned))
	else:
		step(delta)
	if not (brain and (fights or brain.astray)):
		_stood = arms.turned()
	if not _owed:
		arms.lean()
	_react(delta)
	if _distant == null or not _distant.visible:
		gaze.free_head = _jolt <= 0.01 and stunned <= 0.0 and sway <= 0.0 and arms.scope < 0.3   # on the sights only the eyes move
		gaze.tick(delta, look_at_point, minf(1.0, stunned * 3.0))
	if not _owed:
		_find_eyes()

## Where the brain wants to go, on its own feet: no route, but the same body that never enters a thing.
const TURNS: float = 6.5       # radians per second the body turns at most while he aims at nothing
const DUCKS: float = Player.DUCKS * Bot.CROUCH / (Player.TALL - Player.LOW)   # the eyes go down as quickly as those of the player
var _stood: float = 0.0         # arms.turned() a frame ago
var _ducked: float = 0.0        # metres the knees give way to crouch, and for the swing of a throw
var _dipped: float = 0.0
var air: float = 0.0            # metres the feet are above the floor in a jump, and how fast they rise
var _rise: float = 0.0
func leap() -> void:
	if air <= 0.0:
		_rise = Player.JUMP

func _go(delta: float) -> void:
	aside = Vector3.ZERO
	drift = Vector3.ZERO
	position.y -= air
	if air > 0.0 or _rise > 0.0:
		air = maxf(0.0, air + _rise * delta - 0.5 * Player.GRAVITY * delta * delta)
		_rise -= Player.GRAVITY * delta
		if air <= 0.0:
			_rise = 0.0
			footstep.emit(global_position, 1.0)
	velocity = Player.driven(velocity, brain.wish * hold_back, air <= 0.0, delta)
	var throws: bool = arms.throwing >= 0.0 or arms.slashing >= 0.0
	_ducked = move_toward(_ducked, brain.crouch_by(), delta * DUCKS)
	_dipped = move_toward(_dipped, 0.07 if throws else 0.0, delta * 1.9)
	sink = maxf(_ducked, _dipped)
	# Whoever throws steps into it: the left foot goes ahead, the weight first back and then over it.
	split = move_toward(split, 0.24 if throws else 0.17 * arms.aim + 0.32 * sink, delta * (0.8 if arms.slashing < 0.0 else 1.6))
	lunge = arms.weight()
	var before: Vector3 = position
	nav = brain.squad.nav
	glide(Vector3(velocity.x, 0.0, velocity.z) * delta)
	nav = null
	var floor: float = brain.squad.nav.floor_at(position)
	position.y = move_toward(position.y, floor, delta * (6.0 if floor > 0.0 or position.y > 0.3 else 1.5))
	slope = Basis(Vector3.UP, rotation.y).inverse() * Vector3(brain.squad.nav.grade_at(position), 0.0, 0.0)
	# The body stands turned to the right of where the gun points.
	rotation.y -= arms.turned() - _stood       # what the feet turn, the gun does not
	_stood = arms.turned()
	var want: float = brain.facing() - _stood
	var swing: float = angle_difference(rotation.y, want) * (1.0 - exp(-delta * (11.0 if arms.aim > 0.3 else 8.0)))
	rotation.y += clampf(swing, -TURNS * delta, TURNS * delta) if arms.aim <= 0.3 else swing   # nobody spins round on the spot
	stride((position - before).limit_length(velocity.length() * delta * 1.6) * (1.0 if air <= 0.0 else 0.15), delta)
	position.y += air
	if air > 0.0 and not _owed:
		# The legs come up under the body.
		var k: float = smoothstep(0.0, 0.35, air)
		for s: Array in [["_l", 0.10], ["_r", -0.10]]:
			aim_bone("thigh" + s[0], "calf" + s[0], Vector3(s[1], -0.72, 0.68 if s[0] == "_l" else 0.45), k)
			aim_bone("calf" + s[0], "foot" + s[0], Vector3(0.0, -0.80, -0.60), k)

## Where the eyes and the middle of the head really are, as the model shows them. He looks and shoots from there, and there he can be hit.
var _eye: Vector3 = EYE          # seen from the feet and the way the body stands
var _skull: Vector3 = SKULL
const EYE: Vector3 = Vector3(0.0, 1.69, 0.10)
const SKULL: Vector3 = Vector3(0.0, 1.70, 0.02)

func _find_eyes() -> void:
	var into: Transform3D = global_transform.affine_inverse() * skeleton.global_transform
	_eye = into * skeleton.get_bone_global_pose(_right_eye()).origin
	_skull = into * (skeleton.get_bone_global_pose(_bones["head"][0]) * Vector3(0, 0.085, 0))
	# Close to a wall the face may reach a little further than the body does. Nobody looks through a wall.
	if nav_near and nav_near.room(global_position) < 1.0:
		var middle: Vector3 = Vector3(0.0, _eye.y, 0.0)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(global_transform * middle, global_transform * (_eye + (_eye - middle) * 0.1)))
		if not hit.is_empty():
			_eye = middle.lerp(_eye, 0.9 * clampf(global_position.distance_to(Vector3(hit["position"].x, global_position.y, hit["position"].z)) / maxf(0.01, (_eye - middle).length()), 0.0, 1.0))

var nav_near: BotNav = null      # the map of the floor, for whoever has a brain
var _eye_bone: int = -1
func _right_eye() -> int:
	if _eye_bone < 0:
		_eye_bone = skeleton.find_bone("eye_r")
	return _eye_bone

func eye_now() -> Vector3:
	return global_transform * _eye

func head_now() -> Vector3:
	return global_transform * _skull

## Turns him so that his gun and his face point there; the body itself stands turned to the right of that.
func face(way: float) -> void:
	_stood = arms.turned()
	rotation.y = way - _stood

## The way he faces, level with the ground.
func front() -> Vector3:
	var a: float = rotation.y + (arms.turned() if arms else 0.0)
	return Vector3(sin(a), 0.0, cos(a))

func gun_turn() -> float:
	return arms.turned() if arms else 0.0

func may_skip() -> bool:
	if arms.aim > 0.0 or arms.loading >= 0.0 or arms.throwing >= 0.0 or arms.slashing >= 0.0:
		return false
	return _jolt <= 0.01 and _cover <= 0.0 and stunned <= 0.0 and shaken <= 0.0 and sway <= 0.0 and down < 0.0

## What the body does by itself: it jerks when it is hit, and an arm goes up when a flash blinds the eyes.
func _react(delta: float) -> void:
	if _jolt > 0.01:
		var local: Vector3 = global_basis.inverse() * _jolt_dir
		var axis: Vector3 = Vector3.UP.cross(local).normalized()
		bend("spine_02", axis, 0.30 * _jolt)
		bend("spine_01", axis, 0.10 * _jolt)
		bend("head", axis, -0.20 * _jolt)
		_jolt *= exp(-delta * 6.5)
	if sway > 0.0:
		# Pushed away from the blast, back again, and still: like someone on a boat for half a second.
		var local: Vector3 = global_basis.inverse() * _sway_way
		var axis: Vector3 = Vector3.UP.cross(local).normalized()
		var lean: float = sway * SWAY * exp(-_sway_age * 3.0) * sin(_sway_age * 10.0)
		bend("spine_01", axis, lean * 0.45)
		bend("spine_02", axis, lean * 0.55)
		bend("head", axis, -lean * 0.5)
	var hide: bool = stunned > 0.4
	var was: float = _cover
	_cover = move_toward(_cover, 1.0 if hide else 0.0, delta * (6.0 if hide else 2.6))
	if _cover > 0.0:
		var k: float = smoothstep(0.0, 1.0, _cover)
		aim_bone("upperarm_l", "lowerarm_l", Vector3(0.10, 0.34, 0.93), k)
		aim_bone("lowerarm_l", "hand_l", Vector3(-0.92, 0.36, -0.10), k)
		arms.forget()
	elif was > 0.0:
		arms.forget()

## Can this one see that one? In front of the eyes, near enough, nothing in between.
func sees_person(who: PracticeTarget) -> bool:
	if down >= 0.0 or who.down >= 0.0 or stunned > 0.0:
		return false
	var eyes: Vector3 = global_position + Vector3.UP * 1.62
	var to: Vector3 = who.global_position + Vector3.UP * 1.3 - eyes
	if to.length() > brain.squad.EYES or Vector3(to.x, 0, to.z).normalized().dot(front()) < brain.squad.ANGLE:
		return false
	return get_world_3d().direct_space_state.intersect_ray(Ray.make(eyes, eyes + to)).is_empty()

## Where the barrel of the gun in the hands ends, and which way it points: the end of the model that is further from the hand.
static var _ends: Dictionary = {}
func muzzle() -> Array[Vector3]:
	if gun == null or gun.mesh == null:
		return [global_position + Vector3.UP * 1.3, front()]
	if not _ends.has(gun.mesh):
		var points: PackedVector3Array = gun.mesh.get_faces()
		var axis: int = gun.mesh.get_aabb().get_longest_axis_index()
		var low: float = gun.mesh.get_aabb().position[axis]
		var high: float = gun.mesh.get_aabb().end[axis]
		var tips: Array[Vector3] = []
		for end: float in [low, high]:
			var sum: Vector3 = Vector3.ZERO
			var n: int = 0
			for p: Vector3 in points:
				if absf(p[axis] - end) < (high - low) * 0.015:
					sum += p
					n += 1
			tips.append(sum / maxf(n, 1.0))
		_ends[gun.mesh] = tips
	var hand: Vector3 = skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")).origin)
	var a: Vector3 = gun.global_transform * (_ends[gun.mesh][0] as Vector3)
	var b: Vector3 = gun.global_transform * (_ends[gun.mesh][1] as Vector3)
	if String(gun.name).begins_with("held_"):
		# The stock lies lower than the barrel, so the line from end to end is not the way of the barrel. These models look along -z.
		return [a if a.distance_to(hand) > b.distance_to(hand) else b, (gun.global_basis * Vector3.FORWARD).normalized()]
	if a.distance_to(hand) > b.distance_to(hand):
		return [a, (a - b).normalized()]
	return [b, (b - a).normalized()]

## A shot of this one, as others see it.
func show_shot(effects: Effects) -> void:
	var end: Array[Vector3] = muzzle()
	effects.muzzle(end[0], end[1], Items.weapon(weapon_id)["class"])

## Who is to blame for what comes next.
func blame(by: int, with: String) -> void:
	last_by = by
	last_with = with

func flinch(dir: Vector3, power: float) -> void:
	if down < 0.0:
		_jolt = minf(1.3, _jolt * 0.5 + power)
		_jolt_dir = Vector3(dir.x, 0.0, dir.z).normalized()

## Leaves a wound on the body where the shot or the blade went in.
func mark(from: Vector3, dir: Vector3, point: Vector3, across: Vector3, cut: bool) -> void:
	if _skin:
		_skin.on_body(from, dir, point, across * 0.055 if cut else Vector3.ZERO, 0.0135 if cut else 0.020, 1.0 if cut else 0.0)

func scratch_helmet(from: Vector3, dir: Vector3, point: Vector3, across: Vector3) -> void:
	dents += 1
	if _shell:
		_shell.on_shell(from, dir, point, across * 0.065, 0.0026)

func _touch(_side: int) -> void:
	footstep.emit(global_position, 1.0 if _v > Player.LOUD else 0.22)   # as loud as a step of the player

## Someone stands in the way: go round them on the side with more room. If that fails, try the other side, then turn back.
const CLEAR: float = 0.98       # metres between the middles of the two while passing
var _round: float = 0.0         # -1 or 1 while going round, 0 otherwise
var _stuck: float = 0.0
var _tried: bool = false
var _mark: Vector3 = Vector3.ZERO
func go_round(at: Vector3, delta: float) -> void:
	var here: Vector3 = point_at(progress)
	var ahead: Vector3 = (point_at(clampf(progress + going, 0.0, route.size() - 1.0)) - here) * Vector3(1, 0, 1)
	if ahead.length_squared() < 0.0001:
		return
	ahead = ahead.normalized()
	var to: Vector3 = Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)
	var side: Vector3 = Vector3.UP.cross(ahead)
	var off: float = to.dot(side)
	var along: float = to.dot(ahead)
	var see: float = maxf(3.2, speed * 1.15)   # who runs has to turn aside earlier
	if along > see or along < -0.55 or absf(off) > CLEAR + 0.15:
		if along < -0.55 or along > see:
			_round = 0.0
			_tried = false
		_stuck = 0.0
		_mark = global_position
		drift = drift.lerp(Vector3.ZERO, minf(1.0, delta * 8.0))
		return
	if _round == 0.0:
		var left: float = _room_beside(side)
		var right: float = _room_beside(-side)
		var liked: float = -1.0 if off > 0.0 else 1.0   # the side where the other one is not
		_round = liked if (left if liked > 0.0 else right) > CLEAR - absf(off) + 0.35 else (1.0 if left > right else -1.0)
	var need: float = CLEAR + off * _round
	if need > 0.0:
		var pace: float = minf(speed * 0.8, need * 4.0)
		drift = side * _round * pace
		if (aside + drift * delta).length() < 1.25:
			aside += drift * delta
		aside += aside * 0.9 * delta   # what fades by itself is given back while still beside them
		if along < 1.2 and along > 0.0:
			hold_back = minf(hold_back, clampf(1.0 - need * 1.1, 0.15, 1.0))
	else:
		drift = drift.lerp(Vector3.ZERO, minf(1.0, delta * 8.0))
		aside += aside * 0.9 * delta
	# Getting nowhere for a moment: stepping on the spot counts as standing.
	_stuck += delta
	if _stuck > 0.8:
		_stuck = 0.0
		var got: float = _mark.distance_to(global_position)
		_mark = global_position
		if got > 0.4:
			return
		if not _tried:
			_tried = true
			_round = -_round
		else:
			_tried = false
			_round = 0.0
			going = -going

func _room_beside(way: Vector3) -> float:
	var from: Vector3 = global_position + Vector3.UP * 0.9
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(from, from + way * 1.6))
	return 1.6 if hit.is_empty() else from.distance_to(hit["position"])

## Moves out of someone's way, but never into a wall. Returns how far it got.
func shove(by: Vector3) -> float:
	var far: float = by.length()
	if far < 0.0001:
		return 0.0
	var before: Vector3 = position
	if map:
		glide(by)
	else:
		position += by
	aside += position - before
	return position.distance_to(before)

func sidestep(way: Vector3, amount: float) -> void:
	if aside.length() < 0.9:
		shove(way * amount)

## An explosion close by: no harm, but the body jerks and the hands need a moment.
func shake(at: Vector3, strength: float) -> void:
	if strength > 0.03 and down < 0.0:
		var away: Vector3 = (global_position + Vector3.UP - at).normalized()
		flinch(away, strength * 0.35)
		shaken = maxf(shaken, strength * 1.6)
		if strength > 0.12:
			sway = strength
			_sway_age = 0.0
			_sway_way = Vector3(away.x, 0.0, away.z).normalized()

## A new life begins with a moment in which nothing can hurt. Everybody sees it: the body is see-through and blinks.
func spare() -> void:
	safe = Items.rule("safe")
	fresh = Hud.BADGE_STAYS
	Fading.put_on(self)

func stun(seconds: float) -> void:
	if safe > 0.0:
		return
	if brain and fights and down < 0.0:
		brain.blinded(seconds)
	stunned = maxf(stunned, seconds)

## The helmet flies off, away from the shot.
func lose_helmet(dir: Vector3) -> void:
	if not has_helmet or helmet == null:
		return
	has_helmet = false
	_throw_off(helmet, dir * randf_range(1.2, 2.2) + Vector3(randf_range(-0.7, 0.7), randf_range(2.2, 3.2), randf_range(-0.7, 0.7)), "helmet")

func _stand_up() -> void:
	air = 0.0
	_rise = 0.0
	down = -1.0
	health = 100.0
	body.transform = Transform3D.IDENTITY
	shadow.visible = true
	relax()
	_loose.clear()
	if helmet:
		helmet.reparent(_helmet_home, false)
		helmet.transform = _helmet_place
	arms.reset()
	gun.visible = true
	sink = 0.0
	_ducked = 0.0
	_dipped = 0.0
	_eye = EYE
	_skull = SKULL
	split = 0.0
	lunge = 0.0
	velocity = Vector3.ZERO
	_doll = null
	has_helmet = true
	dents = 0
	stunned = 0.0
	_jolt = 0.0
	_cover = 0.0
	if _skin:
		_skin.heal()
	if _shell:
		_shell.heal()
	aside = Vector3.ZERO
	(_solid.get_child(0) as CollisionShape3D).disabled = false
	for s: MeshInstance3D in _soles:
		s.visible = true
	progress = fposmod(progress + route.size() * 0.45, route.size() - 2.0) + 0.5
	position = point_at(progress)
	if brain:
		if fights:
			position = brain.squad.birthplace(team)
			face(atan2(BotSquad.way_out(position).x, BotSquad.way_out(position).z))
		brain.reborn()
		fresh = Hud.BADGE_STAYS
		if fights:
			spare()

## Distance along the ray and the part that was hit. Same body proportions as the reference model.
func trace(from: Vector3, dir: Vector3) -> Dictionary:
	if down >= 0.0 or safe > 0.0:
		return {}
	var p: Vector3 = global_position
	if (p + Vector3.UP - from - dir * (p + Vector3.UP - from).dot(dir)).length() > 1.4:
		return {}
	var best: Dictionary = {}
	# The head is where the model's head really is, also while running.
	var head: Vector3 = skeleton.global_transform * (skeleton.get_bone_global_pose(_bones["head"][0]) * Vector3(0, 0.085, 0))
	for part: Array in [["head", head, head, 0.13], ["body", p + Vector3.UP * (1.10 - sink), p.lerp(head, 0.35) + Vector3.UP * (0.80 - sink * 0.65), 0.23], ["legs", p + Vector3.UP * 0.18, p + Vector3.UP * (0.86 - sink * 0.75), 0.20]]:
		var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, part[1], part[2] + Vector3.UP * 0.001)
		if points[0].distance_to(points[1]) <= part[3]:
			var d: float = from.distance_to(points[0])
			if best.is_empty() or part[0] == "head":
				best = {"distance": d, "part": part[0], "point": points[0]}
				if part[0] == "head":
					break
	return best

## A body on the ground can still be hit: a rod between two points of the falling body.
func trace_down(from: Vector3, dir: Vector3) -> Dictionary:
	var best: Dictionary = trace_loose(from, dir)
	if _doll == null:
		return best
	var p: PackedVector3Array = _doll.at
	if (p[0] - from - dir * (p[0] - from).dot(dir)).length() > 1.4:
		return best
	for rod: Array in FLESH:
		var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, p[rod[0]], p[rod[1]] + Vector3.UP * 0.001)
		if points[0].distance_to(points[1]) <= rod[2]:
			var d: float = from.distance_to(points[0]) - float(rod[2]) * 0.5
			if best.is_empty() or d < best["distance"]:
				best = {"distance": d, "part": "corpse", "head": rod[0] == Ragdoll.HEAD, "point": from + dir * d}
	return best

## The helmet that came off.
func trace_loose(from: Vector3, dir: Vector3) -> Dictionary:
	for i: int in _loose.size():
		var n: MeshInstance3D = _loose[i]["node"]
		var middle: Vector3 = n.global_transform * n.get_aabb().get_center()
		var along: float = (middle - from).dot(dir)
		if along > 0.0 and (from + dir * along).distance_to(middle) < 0.13:
			return {"distance": along - 0.1, "part": "helmet_off", "point": from + dir * (along - 0.1), "which": i}
	return {}

func strike(found: Dictionary, push: Vector3) -> void:
	if found["part"] == "corpse":
		_doll.push(found["point"], push * 6.0)
		return
	var l: Dictionary = _loose[found["which"]]
	var node: MeshInstance3D = l["node"]
	var middle: Vector3 = node.global_transform * node.get_aabb().get_center()
	l["v"] = push * randf_range(3.8, 4.5) + (middle - (found["point"] as Vector3)) * 9.0 + Vector3.UP * randf_range(1.8, 2.5)
	l["spin"] = Vector3(randf_range(-9, 9), randf_range(-7, 7), randf_range(-9, 9))
	l["bounced"] = 0

## An explosion moves bodies and helmets that lie near it.
func blow(at: Vector3, strength: float) -> void:
	if down >= 0.0 and _doll:
		var way: Vector3 = _doll.at[Ragdoll.CHEST] + Vector3.UP * 0.5 - at
		_doll.push(_doll.at[Ragdoll.CHEST], way.normalized() * 5.0 * strength, 0.8)
	for i: int in _loose.size():
		var n: MeshInstance3D = _loose[i]["node"]
		var way: Vector3 = n.global_transform * n.get_aabb().get_center() - at
		if way.length() < 4.5:
			strike({"part": "helmet_off", "which": i, "point": n.global_transform * n.get_aabb().get_center() - way.normalized() * 0.1}, way.normalized() * 1.6 * strength)

func hurt(amount: float, head: bool, dir: Vector3 = Vector3.FORWARD, where: Vector3 = Vector3.INF, power: float = 1.0) -> void:
	if down >= 0.0 or safe > 0.0:
		return
	harmed.emit(self, minf(amount, maxf(health, 0.0)))
	health -= amount
	last_dir = dir
	flinch(dir, clampf(amount / 45.0, 0.35, 1.1))
	if brain and fights:
		brain.struck(dir, amount)
	if health <= 0.0:
		groaned.emit(self, true)
		_begin_fall(dir, where, power)
		went_down.emit(self, head)
	elif _quiet <= 0.0:
		_quiet = 0.65
		groaned.emit(self, false)

func _begin_fall(dir: Vector3, where: Vector3, power: float) -> void:
	down = 0.0
	_thud = false
	shadow.visible = false
	(_solid.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
	for s: MeshInstance3D in _soles:
		s.visible = false
	var places: PackedVector3Array = []
	for b: String in Ragdoll.BONES:
		places.append(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(b)).origin))
	places[Ragdoll.HEAD] = skeleton.global_transform * (skeleton.get_bone_global_pose(_bones["head"][0]) * Vector3(0, 0.085, 0))
	# How the hips and the chest sit in the model while it stands, to turn points back into bones.
	pose_by("pelvis", Basis.IDENTITY)   # from here on the fall turns the whole body instead
	var rest: PackedVector3Array = []
	for b: String in Ragdoll.BONES:
		rest.append(skeleton.get_bone_global_rest(skeleton.find_bone(b)).origin)
	var h: Basis = Ragdoll._frame(rest[Ragdoll.HIP_L] - rest[Ragdoll.HIP_R], rest[Ragdoll.CHEST] - rest[Ragdoll.PELVIS])
	_hips_rest = Transform3D(h, (rest[Ragdoll.HIP_L] + rest[Ragdoll.HIP_R]) * 0.5)
	_chest_turn = Ragdoll._frame(rest[Ragdoll.SHOULDER_L] - rest[Ragdoll.SHOULDER_R], rest[Ragdoll.CHEST] - rest[Ragdoll.PELVIS])
	if not where.is_finite():
		where = global_position + Vector3.UP * 1.25
	var flat: Vector3 = Vector3(dir.x, dir.y * 0.35, dir.z)
	# The push grows with the weapon. A shot off the middle spins the body.
	var side: float = (where - global_position).cross(flat).y
	_doll = Ragdoll.new()
	_doll.start(places, _speed, where, flat * 3.0 * power, clampf(side * 5.0, -2.2, 2.2) + randf_range(-0.5, 0.5))
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 2.0))
	_ground = ground["position"].y if not ground.is_empty() else global_position.y
	if gun:
		gun.visible = false
		gun_dropped.emit(gun.global_transform, _speed * 0.7 + flat * 0.9 + Vector3(randf_range(-0.6, 0.6), 1.3, randf_range(-0.6, 0.6)))

## The points fall; the model follows them, bone by bone.
func _fall(delta: float) -> void:
	if _doll == null or _doll.asleep:
		return
	_doll.advance(delta, get_world_3d().direct_space_state)
	var p: PackedVector3Array = _doll.at
	var h: Basis = _doll.hips()
	var turn: Basis = h * _hips_rest.basis.inverse()
	var hips_at: Vector3 = (p[Ragdoll.HIP_L] + p[Ragdoll.HIP_R]) * 0.5
	body.global_transform = Transform3D(turn, hips_at - turn * _hips_rest.origin)
	var back: Basis = turn.inverse()
	turn_bone("spine_01", Basis.IDENTITY)
	turn_bone("spine_02", (back * _doll.shoulders() * _chest_turn.inverse()).orthonormalized())
	aim_bone("neck_01", "head", back * (p[Ragdoll.HEAD] - p[Ragdoll.CHEST]), 1.0)
	turn_bone("head", Basis.IDENTITY)
	# Each joint is aimed from where the model really has it, so hands and feet end up where the points are.
	var into: Transform3D = body.global_transform.affine_inverse()
	for s: Array in [["_l", Ragdoll.SHOULDER_L, Ragdoll.ELBOW_L, Ragdoll.HAND_L, Ragdoll.HIP_L, Ragdoll.KNEE_L, Ragdoll.FOOT_L], ["_r", Ragdoll.SHOULDER_R, Ragdoll.ELBOW_R, Ragdoll.HAND_R, Ragdoll.HIP_R, Ragdoll.KNEE_R, Ragdoll.FOOT_R]]:
		for limb: Array in [["upperarm", "lowerarm", 2], ["lowerarm", "hand", 3], ["thigh", "calf", 5], ["calf", "foot", 6]]:
			var from: Vector3 = skeleton.get_bone_global_pose(_bones[limb[0] + s[0]][0]).origin
			aim_bone(limb[0] + s[0], limb[1] + s[0], into * p[s[limb[2]]] - from, 1.0)
	if _doll.landed and not _thud:
		_thud = true
		hit_ground.emit(hips_at)

func _throw_off(thing: MeshInstance3D, speed_now: Vector3, kind: String) -> void:
	var place: Transform3D = thing.global_transform
	thing.reparent(get_parent(), false)
	thing.global_transform = place
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(place.origin + Vector3.UP * 0.2, place.origin + Vector3.DOWN * 4.0))
	_loose.append({"node": thing, "v": speed_now, "spin": Vector3(randf_range(-4, 4), randf_range(-5, 5), randf_range(-6, 6)), "kind": kind, "bounced": 0, "floor": ground["position"].y if not ground.is_empty() else global_position.y})

## Loose things fly, bounce off walls and come to rest on the ground.
func _tumble(delta: float) -> void:
	for l: Dictionary in _loose:
		if l["bounced"] > 2:
			continue
		var n: MeshInstance3D = l["node"]
		var middle: Vector3 = n.get_aabb().get_center()
		var pivot: Vector3 = n.global_transform * middle
		var v: Vector3 = l["v"]
		v.y -= 11.0 * delta
		var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.inside(pivot, pivot + Vector3(v.x, 0, v.z) * delta + Vector3(v.x, 0, v.z).normalized() * 0.12))
		if not wall.is_empty():
			v = v.bounce(wall["normal"]) * 0.4
		var spin: Vector3 = l["spin"]
		n.global_basis = Basis(spin.normalized(), spin.length() * delta) * n.global_basis
		pivot += v * delta
		var rest: float = 0.11
		if pivot.y < l["floor"] + rest and v.y < 0.0:
			pivot.y = l["floor"] + rest
			l["bounced"] += 1
			if l["bounced"] == 1:
				helmet_landed.emit(pivot)
			v = Vector3(v.x * 0.55, -v.y * 0.42, v.z * 0.55)
			l["spin"] = spin * 0.55
		l["v"] = v
		n.global_position += pivot - n.global_transform * middle
