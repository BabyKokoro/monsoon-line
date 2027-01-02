extends "res://tests/test_base.gd"
## What bots may know, how well they shoot, and how they get about. The rules are in docs/AI_Behavior.md.
## Run: godot --headless --fixed-fps 60 --path game -s res://tests/bot_test.gd

var squad: BotSquad
## Who has which gun in the tests that need a certain one. In a fight everybody chooses for himself.
const GUNS: Array[String] = ["ironhorn", "heron", "ironhorn", "bulkhead", "ironhorn", "swiftlet", "heron", "swiftlet", "bulkhead"]
var spot: Vector3              # open ground, free to the east for 15 metres

func _initialize() -> void:
	_run()

func _run() -> void:
	await open_scene()
	squad = scene.squad
	seed(luck)
	squad.rng.seed = luck   # the same luck in every run
	scene.menu.enemies_walk = true
	scene.menu.friends_walk = true
	scene.menu.enemies_shoot = true
	scene.menu.friends_shoot = true
	scene.menu.skill = 1
	scene._apply_settings()
	_hand_out(GUNS)
	_paths()
	spot = _open_line(15.0)
	await _like_the_player()
	await _hands()
	await _eyes()
	await _ears()
	await _aim()
	await _friends()
	await _grenades()
	await _blind()
	await _first_second()
	await _other_weapons()
	await _tactics()
	await _calls()
	await _switch()
	await _duels()
	await _no_waiting()
	await _sense()
	await _minds()
	await _battle()
	await _numbers()
	done()

## The same wishes give a bot and the player the same speed in every step of the physics, and a round leaves from the eye that aims it.
func _like_the_player() -> void:
	var b: PracticeTarget = scene.targets[0]
	var p: Player = scene.player
	scene.crowd.every_frame = true
	var worst: Dictionary = {}
	var tops: Dictionary = {}
	for id: String in ["ironhorn", "swiftlet", "heron"]:
		for what: String in ["runs", "walks quietly", "crouches", "aims", "steps aside", "goes back"]:
			_alone([])
			squad.awake = false
			b.fights = true
			b.frozen = false
			b.hold(id)
			b.brain.data = Items.weapon(id)
			scene.respawn()
			scene.weapons.select(id, true)
			scene.weapons.want_aim = what == "aims"
			# One after the other, for two in one place push each other away. Start, pace, halt and a second start.
			var low: bool = what == "crouches"
			var at: Vector3 = spot + Vector3(6.0, 0, 0)
			var way: Vector3 = {"steps aside": Vector3(0, 0, 1 if _clear(at, at + Vector3(0, 0, 4), 0.9) else -1), "goes back": Vector3(-1, 0, 0)}.get(what, Vector3(1, 0, 0))
			var mine: PackedFloat32Array = []
			for i: int in 106:
				var go: bool = (i >= 50 and i < 70) or i >= 90
				if i < 40:   # and then he stands on the floor
					p.global_position = at + Vector3.UP * 0.02
					p.velocity = Vector3.ZERO
				p.heading = 90.0
				p.want_crouch = low
				p.want_walk = what == "walks quietly"
				p.move = (Vector2(way.z, 0) if what == "steps aside" else Vector2(0, -way.x)) if go else Vector2.ZERO
				await physics_frame
				mine.append(Vector2(p.velocity.x, p.velocity.z).length())
			p.move = Vector2.ZERO
			p.want_walk = false
			p.want_crouch = false
			p.global_position = Vector3(0, -40, 0)
			scene.away = 0.1
			if b.weapon_id != id:
				b.hold(id)   # while he waited for his turn he may have chosen his knife, which is lighter
				b.brain.data = Items.weapon(id)
			_put(b, at, at + Vector3(5, 0, 0))
			var his: PackedFloat32Array = []
			for i: int in 106:
				var go: bool = (i >= 50 and i < 70) or i >= 90
				scene.away = 0.1
				if i < 50:
					b.position = at
				_mindless(b)
				b.brain.crouched = low
				b.brain._way = PackedVector3Array([b.position + way * 5.0]) if go else PackedVector3Array()
				b.brain._step = 0
				b.brain._stuck = 0.0
				b.brain._pace = Player.WALK if what == "walks quietly" else Player.RUN
				b.arms.want_aim = what in ["aims", "steps aside", "goes back"]   # who looks where he shoots does not turn to where he walks
				b.arms.scoped = what == "aims"
				b.brain.yaw = PI * 0.5   # his eyes ahead like those of the player, for who looks aside while he runs is slower, both of them
				_looks_at(b, b.position + Vector3(4, 0, 0))
				if b.arms.want_aim:
					b.arms.aim = 1.0
				await physics_frame
				his.append(Vector2(b.velocity.x, b.velocity.z).length())
			var off: float = 0.0
			var fast: float = 0.0
			for i: int in range(40, 104):   # he answers one picture later than the keys at most
				var near: float = 9.0
				for k: int in range(-1, 2):
					near = minf(near, absf(his[i] - mine[i + k]))
				off = maxf(off, near)
				fast = maxf(fast, his[i])
			worst["%s %s" % [id, what]] = snappedf(off, 0.01)
			tops["%s %s" % [id, what]] = snappedf(fast, 0.01)
	scene.weapons.want_aim = false
	scene.crowd.every_frame = false
	if worst.values().max() >= 0.05:
		print(worst)
	check("the same wishes give a bot the speed of the player in every step, also while starting and stopping (off by %.2f m/s at most; top speeds %s)" % [worst.values().max(), tops], worst.values().max() < 0.05)
	# As low as the player when he crouches, and as quickly.
	_alone([])
	squad.awake = false
	b.fights = true
	b.hold("ironhorn")
	_put(b, spot, spot + Vector3(9, 0, 0))
	for i: int in 60:
		_mindless(b)
		b.arms.want_aim = false
		await physics_frame
	var high: float = b.eye_now().y
	var took: Array[int] = [0, 0]
	p.global_position = spot + Vector3(0, 0.02, 1.5)
	await frames(30)
	var tall: float = p.eye
	p.want_crouch = true
	b.brain.crouched = true
	for i: int in 60:
		_mindless(b)
		b.brain.crouched = true
		b.arms.want_aim = true
		b.arms.scoped = true
		await physics_frame
		took[0] += 1 if b._ducked < Bot.CROUCH - 0.01 else 0
		took[1] += 1 if p.eye > Player.LOW - 0.11 + 0.01 else 0
	check("eyes as high as those of the player, %.2f and %.2f m, crouched %.2f and %.2f m, and down after %d and %d pictures" % [high, tall, b.eye_now().y, p.eye, took[0], took[1]], absf(high - tall) < 0.05 and absf(b.eye_now().y - p.eye) < 0.06 and absi(took[0] - took[1]) <= 2)
	p.want_crouch = false
	b.brain.crouched = false
	# Rounds start at the right eye, and fly where the sights point.
	var from_eye: float = 0.0
	var beside: float = 0.0
	for id: String in Shoulder.AIM:
		for low: bool in [false, true]:
			_alone([])
			b.fights = true
			b.hold(id)
			b.brain.data = Items.weapon(id)
			_put(b, spot, spot + Vector3(9, 0, 0))
			for i: int in 70:
				_mindless(b)
				b.brain.crouched = low
				b.arms.want_aim = true
				b.arms.scoped = true
				await physics_frame
			var eye: Vector3 = b.skeleton.global_transform * b.skeleton.get_bone_global_pose(b.skeleton.find_bone("eye_r")).origin
			from_eye = maxf(from_eye, eye.distance_to(b.brain.eyes()))
			var sight: Vector3 = b.gun.global_transform * Weapons._vec(Hold.meta(id)["sight"]) - b.brain.eyes()
			var flies: Vector3 = Bot.way_of(b.brain.yaw, b.brain.pitch)
			beside = maxf(beside, (sight - flies * sight.dot(flies)).length())
	b.brain.crouched = false
	squad.awake = true
	check("a round of a bot leaves from his right eye (%.1f cm off at most) and passes the sights (%.1f cm beside them)" % [from_eye * 100.0, beside * 100.0], from_eye < 0.01 and beside < 0.03)

## Nothing on his mind: he does only what the test tells him.
func _mindless(b: PracticeTarget) -> void:
	b.brain._think = 9.0
	b.brain._spot = Vector3.INF
	b.brain._target = -1

func _hand_out(guns: Array[String]) -> void:
	for i: int in scene.targets.size():
		scene.targets[i].brain.fixed = guns[i] if not guns.is_empty() else ""
		scene.targets[i].brain.reborn()

## Everybody away, except those who are needed.
func _alone(who: Array) -> void:
	for t: PracticeTarget in scene.targets:
		if t.down >= 0.0:
			t._stand_up()
		t.health = 100.0
		t.frozen = true
		t.fights = who.has(t)
		if not who.has(t):
			t.position = Vector3(0, -30, 0)
		t.brain.reborn()
		t.brain.grenades.clear()
	for p: Pickup in scene.drops.guns.duplicate():
		scene.drops.guns.erase(p)
		p.queue_free()
	for g: Thrown in scene.blasts.in_the_air().duplicate():
		scene.blasts.in_the_air().erase(g)
		g.queue_free()
	scene.effects.clear()
	squad._tales.clear()
	squad.begin()   # nobody believes anything yet, and no grenade is in the air

func _put(t: PracticeTarget, at: Vector3, towards: Vector3) -> void:
	t.position = at
	t.face(atan2(towards.x - at.x, towards.z - at.z))
	t.velocity = Vector3.ZERO
	t.brain.yaw = t.brain.heading()

## His eyes go where he expects somebody, and that may be elsewhere. Where a test asks how soon he knows somebody in front of him, he looks there.
func _looks_at(t: PracticeTarget, at: Vector3, seconds: float = 4.0) -> void:
	t.brain._face = at + Vector3.UP * 1.5
	t.brain._face_until = t.brain._clock + seconds
	t.brain._stopped_until = t.brain._clock + seconds   # also when somebody stands exactly there

func _player(at: Vector3) -> void:
	scene.respawn()
	scene.safe = 0.0
	Fading.take_off(scene.weapons)
	scene.player.global_position = at + Vector3.UP * 0.05
	scene.player.velocity = Vector3.ZERO

func _clear(a: Vector3, b: Vector3, up: float) -> bool:
	return scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(a + Vector3.UP * up, b + Vector3.UP * up)).is_empty()

func _open_line(far: float) -> Vector3:
	for x: int in range(-26, 12):
		for z: int in range(-18, 17):
			var at: Vector3 = Vector3(x, 0, z)
			var free: bool = true
			for i: int in int(far) * 2:
				free = free and squad.nav.room(at + Vector3(i * 0.5, 0, 0)) >= 1.0
			if free and _clear(at, at + Vector3(far, 0, 0), 0.6) and _clear(at, at + Vector3(far, 0, 0), 1.6):
				return at
	push_error("No open line")
	return Vector3.ZERO

## A place from where something can be thrown to the side of an enemy 15 metres to the east.
func _wide_place(who: PracticeTarget) -> Vector3:
	for x: int in range(-26, 10):
		for z: int in range(-18, 17):
			var at: Vector3 = Vector3(x, 0, z)
			if squad.nav.room(at) < 1.0 or squad.nav.room(at + Vector3(15, 0, 0)) < 1.0:
				continue
			var free: bool = true
			for side: float in [-7.0, 7.0]:
				var goal: Vector3 = at + Vector3(11.25, 0, side)
				var from: Vector3 = at + Vector3.UP * 1.67
				who.position = at
				free = free and squad.nav.can_stand(goal) and who.brain._arc_free(from, Bot.arc(from, goal + Vector3.UP * 0.1, 14.0), goal)
			if free:
				return at
	push_error("No wide place")
	return spot

func _paths() -> void:
	var found: bool = true
	var free: bool = true
	var worst: float = 0.0
	var lanes: Dictionary = scene.map.paths
	for a: String in lanes:
		for b: String in lanes:
			var from: Vector3 = lanes[a][2]
			var to: Vector3 = lanes[b][lanes[b].size() - 3]
			var line: PackedVector3Array = squad.nav.way(from, to)
			found = found and not line.is_empty() and line[line.size() - 1].distance_to(to) < 0.6
			worst = maxf(worst, BotNav.length_of(line, from) / from.distance_to(to))
			for p: Vector3 in line:
				free = free and scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(from + Vector3.UP * 0.9, p + Vector3.UP * 0.9)).is_empty()
				from = p
	check("every lane can be reached from every other, at most %.2f times the straight way" % worst, found and worst < 1.7)
	check("no way goes through a wall or a crate", free)
	# Every cell of the grid has room for a body.
	var thin: CapsuleShape3D = CapsuleShape3D.new()
	thin.radius = 0.25
	thin.height = 1.35
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = thin
	q.collision_mask = Ray.MAP | Ray.EDGE
	var cells: int = 0
	var blocked: int = 0
	for r: int in squad.nav._deep:
		for c: int in squad.nav._wide:
			if squad.nav.can_stand(squad.nav.place(Vector2i(c, r))):
				cells += 1
				q.transform = Transform3D(Basis.IDENTITY, squad.nav.place(Vector2i(c, r)) + Vector3.UP * (1.1 + squad.nav.floor_at(squad.nav.place(Vector2i(c, r)))))   # the feet of the ramps belong to the upper floor
				blocked += scene.get_world_3d().direct_space_state.intersect_shape(q, 1).size()
	check("a body fits on all %d cells of the grid (%d do not)" % [cells, blocked], blocked == 0 and cells > 6000)
	var danger: Vector3 = Vector3(0, 0, -4)
	var asked: int = 0
	var hidden: int = 0
	for lane: String in lanes:
		for i: int in range(6, lanes[lane].size() - 6, 8):
			var at: Vector3 = lanes[lane][i]
			for c: Array in squad.nav.covers(at, danger, 8.0).slice(0, 3):
				asked += 1
				if not _clear(danger, c[0], 1.1):
					hidden += 1
	check("%d of %d places that the grid calls cover really hide someone who crouches" % [hidden, asked], asked > 20 and hidden >= asked * 0.75)

func _hands() -> void:
	var bent: float = 0.0
	var off: float = 0.0
	var eye: float = 0.0
	var jump: float = 0.0
	var at: int = 0
	scene.crowd.every_frame = true
	for id: String in Shoulder.AIM:
		var t: PracticeTarget = scene.targets[[0, 3, 5, 6, 1][at]]
		at += 1
		_alone([])
		_put(t, spot, spot + Vector3(5, 0, 0))
		t.hold(id)
		await frames(30)
		var way: Vector3 = Weapons._vec(Hold.meta(id)["forward"])
		var was: Vector3 = Vector3.INF
		for state: Array in [[false, true], [true, false], [true, true], [false, true]]:   # nothing in mind, shooting without the sights, on the sights, and back
			for i: int in 70:
				t.arms.want_aim = state[0]
				t.arms.scoped = state[1]
				await physics_frame
				for side: String in ["l", "r"]:
					bent = maxf(bent, Hold.wrist_bend(t.skeleton, side))
				var hand: Vector3 = t.skeleton.get_bone_global_pose(t.skeleton.find_bone("hand_r")).origin
				if was.is_finite():
					jump = maxf(jump, hand.distance_to(was))
				was = hand
			t.arms.lean()
			var points: Vector3 = (t.gun.global_basis * way).normalized()
			off = maxf(off, rad_to_deg(points.angle_to(Vector3(sin(t.brain.heading()), 0, cos(t.brain.heading())))))
			if state[0] and state[1]:
				var line: Vector3 = t.skeleton.global_transform * t.skeleton.get_bone_global_pose(t.skeleton.find_bone("eye_r")).origin - t.gun.global_transform * Weapons._vec(Hold.meta(id)["sight"])
				eye = maxf(eye, (line - points * line.dot(points)).length())
		t.arms.reset()
	scene.crowd.every_frame = false
	check("on the sights of all five guns the right eye is in line with them (%.1f cm off at most)" % (eye * 100.0), eye < 0.01)
	check("on the way to the sights and back the hands never jump (%.1f cm in a frame at most)" % (jump * 100.0), jump < 0.09)
	await _always_up()
	await _fingers()
	await _swap_hands()
	# Through a whole throw the hands go on in the line of the arms.
	var drooped: float = 0.0
	for low: bool in [false, true]:
		var t: PracticeTarget = scene.targets[1]
		_put(t, spot, spot + Vector3(5, 0, 0))
		await frames(5)
		t.arms.start_throw("squall", low)
		while t.arms.throwing >= 0.0:
			await physics_frame
			if t.arms.throwing > BotArms.PIN * 0.9 and t.arms.throwing < BotArms.RELEASE + 0.2:
				drooped = maxf(drooped, maxf(Hold.wrist_bend(t.skeleton, "l"), Hold.wrist_bend(t.skeleton, "r")))
	check("no hand droops while throwing (%.0f degrees at most)" % drooped, drooped < 12.0)
	check("at the shoulder no wrist bends more than 30 degrees (%.0f), and with and without the sights the barrel points where the bot aims (%.1f degrees off)" % [bent, off], bent <= 30.0 and off < 4.0)

## The gun is never carried or held low: not while he stands, runs, goes quietly, crouches or loads. Only a throw takes it away.
func _always_up() -> void:
	var t: PracticeTarget = scene.targets[0]
	scene.crowd.every_frame = true
	var lowest: Dictionary = {}
	for id: String in Shoulder.AIM:
		_alone([])
		t.fights = true
		squad.awake = false
		t.hold(id)
		t.brain.data = Items.weapon(id)
		var way: Vector3 = Weapons._vec(Hold.meta(id)["forward"])
		for what: String in ["stands", "runs", "walks", "crouches", "loads"]:
			_put(t, spot, spot + Vector3(9, 0, 0))
			t.frozen = not what in ["runs", "walks"]
			for i: int in 90:
				_mindless(t)
				t.brain.crouched = what == "crouches"
				t.brain._way = PackedVector3Array([spot + Vector3(14, 0, 0)])
				t.brain._step = 0
				t.brain._pace = Player.RUN if what == "runs" else Player.WALK
				if what == "loads" and i == 20:
					t.brain.rounds = 0
					t.brain.spare = 30
					t.brain._reload()
				await physics_frame
				if i > 20:
					var up: float = rad_to_deg(asin((t.gun.global_basis * way).normalized().y))
					lowest[what] = minf(float(lowest.get(what, 90.0)), snappedf(up, 0.1))
			t.brain._loading = 0.0
		t.brain.crouched = false
	squad.awake = true
	t.brain.reborn()
	scene.crowd.every_frame = false
	check("the gun is always up, whatever he does; degrees that the muzzle hangs at most: %s" % lowest, lowest.values().min() > -9.0)

## The right index finger is on the trigger of every gun, and no finger is inside a gun: without the sights and on them.
func _fingers() -> void:
	var far: Dictionary = {}
	var seen: bool = true
	var between: float = 9.0        # the bones of two fingers of different hands on the pistol
	var inside: Array[String] = []
	var t: PracticeTarget = scene.targets[0]
	var s: Skeleton3D = t.skeleton
	scene.crowd.every_frame = true
	_alone([])
	_put(t, spot, spot + Vector3(5, 0, 0))
	for id: String in Shoulder.AIM:
		t.hold(id)
		var solid: TriangleMesh = Hold.mesh_of(id).generate_triangle_mesh()
		var trigger: Vector3 = ViewHands._point(Hold._grips[Hold._name_of(id)]["body"]["trigger"])
		seen = seen and _within(solid, trigger + Weapons._vec(Hold.meta(id)["up"]) * 0.030)   # the receiver right above it
		var near: float = 0.0
		for state: bool in [false, true]:
			for i: int in 60:
				t.arms.want_aim = state
				t.arms.scoped = true
				await physics_frame
			var into: Transform3D = t.gun.global_transform.affine_inverse() * s.global_transform
			for side: String in ["l", "r"]:
				for f: String in ["index", "middle", "ring", "pinky", "thumb"]:
					var joints: Array[Vector3] = []
					for n: int in 3:
						joints.append(into * s.get_bone_global_pose(s.find_bone("%s_0%d_%s" % [f, n + 1, side])).origin)
					joints.append(joints[2] + (joints[2] - joints[1]) * 0.7)
					if f == "index" and side == "r":
						near = maxf(near, minf(Geometry3D.get_closest_point_to_segment(trigger, joints[1], joints[2]).distance_to(trigger), Geometry3D.get_closest_point_to_segment(trigger, joints[2], joints[3]).distance_to(trigger)))
					for n: int in 3:
						if _within(solid, joints[n].lerp(joints[n + 1], 0.5)) or (n < 2 and _within(solid, joints[n + 1])):
							inside.append("%s %s_%s" % [id, f, side])
			if id == "tern":
				for a: String in ["index", "middle", "ring", "pinky"]:
					for b: String in ["index", "middle", "ring", "pinky"]:
						for n: int in 2:
							for m: int in 2:
								var p: PackedVector3Array = []
								for who: Array in [[a, n, "l"], [a, n + 1, "l"], [b, m, "r"], [b, m + 1, "r"]]:
									p.append(s.get_bone_global_pose(s.find_bone("%s_0%d_%s" % [who[0], who[1] + 1, who[2]])).origin)
								var c: PackedVector3Array = Geometry3D.get_closest_points_between_segments(p[0], p[1], p[2], p[3])
								between = minf(between, c[0].distance_to(c[1]))
		t.arms.reset()
		far[id] = snappedf(near * 100.0, 0.1)
	scene.crowd.every_frame = false
	check("the index finger is on the trigger of all five guns, its bone this many cm from the middle: %s" % far, far.values().max() < 2.6)
	check("the fingers of both hands on the pistol lie on one another, not in one another (%.1f cm from bone to bone at least)" % (between * 100.0), between > 0.015 and between < 0.028)
	check("no finger is inside a gun %s, and the test does see what is inside" % [inside], inside.is_empty() and seen)

## Whether a point is inside a solid thing: from most sides the first face that a ray meets is seen from behind.
func _within(solid: TriangleMesh, at: Vector3) -> bool:
	var behind: int = 0
	var faces: PackedVector3Array = solid.get_faces()
	for way: Vector3 in [Vector3(1, 0.1, 0.05), Vector3(-1, 0.07, 0.1), Vector3(0.06, 1, 0.1), Vector3(0.1, -1, 0.04), Vector3(0.05, 0.1, 1), Vector3(0.1, 0.04, -1)]:
		var hit: Dictionary = solid.intersect_ray(at, way.normalized())
		if hit.is_empty():
			continue
		var i: int = int(hit["face_index"]) * 3   # the normal in the answer always looks at whoever asks, so the face itself is taken
		behind += 1 if Plane(faces[i], faces[i + 1], faces[i + 2]).normal.dot(way) > 0.0 else 0
	return behind >= 4

## From the sights of one gun to the next one, and to the knife: arms, head and heading glide.
func _swap_hands() -> void:
	var t: PracticeTarget = scene.targets[0]
	scene.crowd.every_frame = true
	_alone([])
	_put(t, spot, spot + Vector3(5, 0, 0))
	t.hold("ironhorn")
	var hand: int = t.skeleton.find_bone("hand_r")
	var head: int = t.skeleton.find_bone("head")
	var jump: float = 0.0
	var turn: float = 0.0
	var swing: float = 0.0
	for id: String in ["ironhorn", "tern", "kelp_knife", "heron"]:
		var was: Transform3D = t.skeleton.get_bone_global_pose(hand)
		var face: Quaternion = t.skeleton.get_bone_global_pose(head).basis.get_rotation_quaternion()
		var way: float = t.brain.heading()
		if id != "ironhorn":
			t.hold(id)
		for i: int in 60:
			t.arms.want_aim = id != "kelp_knife"
			t.arms.scoped = true
			await physics_frame
			if id != "ironhorn":
				jump = maxf(jump, t.skeleton.get_bone_global_pose(hand).origin.distance_to(was.origin))
				turn = maxf(turn, rad_to_deg(t.skeleton.get_bone_global_pose(head).basis.get_rotation_quaternion().angle_to(face)))
				swing = maxf(swing, rad_to_deg(absf(angle_difference(way, t.brain.heading()))))
			was = t.skeleton.get_bone_global_pose(hand)
			face = t.skeleton.get_bone_global_pose(head).basis.get_rotation_quaternion()
			way = t.brain.heading()
	t.arms.reset()
	scene.crowd.every_frame = false
	check("from one weapon to the next nothing jumps in a frame (hand %.1f cm, head %.0f and heading %.0f degrees at most)" % [jump * 100.0, turn, swing], jump < 0.07 and turn < 8.0 and swing < 6.0)

func _eyes() -> void:
	var b: PracticeTarget = scene.targets[0]
	# Behind something, or behind the back, the player is not there.
	var wall: Vector3 = Vector3.INF
	for x: int in range(-20, 20):
		for z: int in range(-14, 14):
			var a: Vector3 = Vector3(x, 0, z)
			var c: Vector3 = Vector3(x + 6, 0, z)
			if not wall.is_finite() and squad.nav.room(a) >= 1.0 and squad.nav.room(c) >= 1.0 and not _clear(a, c, 1.1) and not _clear(a, c, 1.75):
				wall = a
	_alone([b])
	_player(wall + Vector3(6, 0, 0))
	_put(b, wall, wall + Vector3(6, 0, 0))
	b.brain.fired = 0
	await frames(240)
	check("nobody is seen or shot at through a wall", not b.brain.sees(scene.me) and b.brain.fired == 0)
	_alone([b])
	_player(spot + Vector3(10, 0, 0))
	_put(b, spot, spot - Vector3(5, 0, 0))
	await frames(180)
	check("nobody is seen behind the back", not b.brain.known.has(scene.me) or not b.brain.sees(scene.me))
	# The time until somebody in plain view is known.
	for level: Array in [["easy", 0.42], ["normal", 0.30], ["hard", 0.22], ["expert", 0.18], ["legend", 0.155]]:
		squad.level = level[0]
		var sum: float = 0.0
		for i: int in 8:
			_alone([b])
			_player(spot + Vector3(10, 0, 0))
			_put(b, spot, spot + Vector3(5, 0, 0))
			_looks_at(b, spot + Vector3(10, 0, 0))
			var t: float = 0.0
			while not b.brain.sees(scene.me) and t < 3.0:
				t += 1.0 / 60.0
				await physics_frame
			sum += t / 8.0
		check("%s: known after %.0f ms on average, 10 metres away (reaction %.0f)" % [level[0], sum * 1000.0, level[1] * 1000.0], sum > level[1] * 0.95 and sum < level[1] * 1.5 + 0.06)
	squad.level = "normal"
	# Smoke.
	_alone([b])
	_player(spot + Vector3(12, 0, 0))
	scene.effects.smoke_cloud(spot + Vector3(6, 0, 0), 4.0, 12.0)
	await frames(130)
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.brain.known.clear()
	b.brain.fired = 0
	await frames(120)
	check("smoke hides the player", not b.brain.sees(scene.me))

func _ears() -> void:
	var b: PracticeTarget = scene.targets[0]
	var mate: PracticeTarget = scene.targets[1]
	var off: Array[float] = []
	for i: int in 12:
		_alone([b])
		_player(Vector3(0, -40, 0))
		scene.away = 0.1
		_put(b, spot, spot - Vector3(5, 0, 0))
		squad.noise(spot + Vector3(12, 0, 0), 15.0, scene.me, "reef", "step")
		off.append((b.brain.rumours[0]["at"] as Vector3).distance_to(spot + Vector3(12, 0, 0)) if b.brain.rumours.size() == 1 else 99.0)
	off.sort()
	check("a step is heard, but only roughly where (%.1f m off in the middle)" % off[6], off[6] > 0.5 and off[6] < 5.0 and off[11] < 12.0)
	_alone([b])
	squad.noise(spot + Vector3(16, 0, 0), 15.0, scene.me, "reef", "step")
	squad.noise(spot + Vector3(4, 0, 0), 15.0, 1, "ember", "step")
	check("steps that are too far away, or of friends, mean nothing", b.brain.rumours.is_empty())
	# A flash at a muzzle in view.
	_alone([b])
	_put(b, spot, spot + Vector3(5, 0, 0))
	squad._seen_fire.clear()
	squad.fire_seen(spot + Vector3(12, 1.4, 0), scene.me, "reef")
	var known: bool = b.brain.rumours.size() == 1 and (b.brain.rumours[0]["at"] as Vector3).distance_to(spot + Vector3(12, 0, 0)) < 2.5
	_put(b, spot, spot - Vector3(5, 0, 0))
	b.brain.rumours.clear()
	squad._seen_fire.clear()
	squad.fire_seen(spot + Vector3(12, 1.4, 0), scene.me, "reef")
	check("the fire at a muzzle gives the shooter away, but not behind the back (%s)" % [[known, b.brain.rumours]], known and b.brain.rumours.is_empty())
	# Friends tell each other, after a moment.
	_alone([b, mate])
	_player(spot + Vector3(10, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	_put(mate, spot, spot - Vector3(5, 0, 0))
	mate.position = spot + Vector3(0, 0, 0.9)
	_looks_at(b, spot + Vector3(10, 0, 0))
	_looks_at(mate, spot - Vector3(1.5, 0, 0))
	var saw: float = -1.0
	var told: float = -1.0
	for i: int in 180:
		scene.health = 9000.0        # he has to live until the news is there: one lucky round to the head, and there is nothing to tell
		b.brain._head = false
		await physics_frame
		if saw < 0.0 and b.brain.sees(scene.me):
			saw = i / 60.0
		if told < 0.0 and mate.brain.known.has(scene.me):
			told = i / 60.0
	scene.health = 100.0
	check("a mate hears of the enemy %.2f s later" % (told - saw), saw >= 0.0 and told - saw >= 0.27 and told - saw <= 0.9)

## One bot against a player who stands or runs from side to side.
func _duel(b: PracticeTarget, far: float, moves: bool, turns: int) -> float:
	var times: Array[float] = []
	for i: int in turns:
		_alone([b])
		_player(spot + Vector3(far, 0, 0))
		scene.player.heading = 0.0
		_put(b, spot, spot + Vector3(5, 0, 0))
		var t: float = 0.0
		while scene.away < 0.0 and t < 15.0:
			t += 1.0 / 60.0
			scene.player.move = Vector2(0, (1.0 if fmod(t, 1.4) < 0.7 else -1.0) if moves else 0.0)
			await physics_frame
		times.append(t)
	scene.player.move = Vector2.ZERO
	times.sort()
	return times[turns / 2]

func _aim() -> void:
	var b: PracticeTarget = scene.targets[0]
	var got: Array[float] = []
	for level: String in ["easy", "normal", "hard", "expert"]:
		squad.level = level
		got.append(await _duel(b, 14.0, false, 50))   # enough turns that luck does not decide
	check("a player who stands still 14 m away lives %.1f s on easy, %.1f s on normal, %.1f s on hard and %.1f s on expert" % got, got[0] > got[1] and got[1] > got[2] and got[2] > got[3] and got[0] > 2.0 and got[0] < 6.0 and got[1] > 1.1 and got[1] < 3.4 and got[2] > 0.7)
	squad.level = "normal"
	got[1] = await _duel(b, 14.0, false, 120)
	var running: float = await _duel(b, 14.0, true, 120)
	check("who runs from side to side lives longer (%.1f s)" % running, running > got[1] * 1.4)
	# Friends in between are not shot at.
	var mate: PracticeTarget = scene.targets[1]
	_alone([b])
	_player(spot + Vector3(12, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	mate.position = spot + Vector3(5, 0, 0)
	b.brain.fired = 0
	await frames(180)
	# A round goes on through a friend, so a friend in the line does not hold back a rifle. Right in front of the muzzle he does, and a sniper
	# always waits, because his round loses power in everybody.
	check("a rifle shoots past a friend in the line, who is not hurt (%d shots)" % b.brain.fired, b.brain.fired > 0 and mate.health == 100.0)
	_player(spot + Vector3(12, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.brain.fired = 0
	for i: int in 120:
		# He walks along in front, wherever the shooter steps.
		mate.position = b.position + ((scene.player.global_position - b.position) * Vector3(1, 0, 1)).normalized()
		await physics_frame
	check("but not into a back right in front of him (%d shots)" % b.brain.fired, b.brain.fired == 0)
	var gun: String = b.brain.fixed
	b.brain.fixed = "heron"
	b.brain._arm()
	_player(spot + Vector3(12, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.brain.fired = 0
	for i: int in 180:
		mate.position = b.position + ((scene.player.global_position - b.position) * Vector3(1, 0, 1)).normalized() * 5.0
		await physics_frame
	check("and a sniper waits until the line is free (%d shots)" % b.brain.fired, b.brain.fired == 0 and b.brain._is("Sniper"))
	b.brain.fixed = gun
	b.brain._arm()
	b.brain.fired = 0

func _friends() -> void:
	var friend: PracticeTarget = scene.targets[5]
	var foe: PracticeTarget = scene.targets[0]
	_alone([friend])
	_player(Vector3(spot.x, 0, spot.z))
	scene.player.global_position = spot + Vector3(-1.0, 0.05, 0.0)
	_put(friend, spot, spot + Vector3(5, 0, 0))
	foe.position = spot + Vector3(10, 0, 0)
	foe.has_helmet = false
	var kills: int = scene.score.people[friend.number]["kills"]
	var t: float = 0.0
	while foe.down < 0.0 and t < 12.0:
		t += 1.0 / 60.0
		await physics_frame
	check("a friend shoots an enemy (%.1f s) and gets the point" % t, foe.down >= 0.0 and scene.score.people[friend.number]["kills"] == kills + 1)
	check("a friend's bullets leave the player alone", scene.health == 100.0)
	# A fallen bot leaves its gun with the rounds that were left in it.
	var left: int = friend.brain.rounds
	friend.hurt(500.0, false)
	await frames(3)
	var gun: Pickup = scene.drops.guns.back()
	check("a fallen bot drops its gun with the %d rounds that were left" % left, gun.id == friend.weapon_id and gun.ammo == left and left < int(Items.weapon(friend.weapon_id)["magazine"]))

func _grenades() -> void:
	var b: PracticeTarget = scene.targets[0]
	# The arc of a throw ends where it was meant to.
	var worst: float = 0.0
	for far: float in [8.0, 11.0, 14.0]:
		_alone([])
		_player(Vector3(0, -40, 0))
		scene.away = 0.1
		var to: Vector3 = spot + Vector3(far, 0, 0)
		var from: Vector3 = spot + Vector3.UP * 1.67
		var g: Thrown = scene.blasts.let_fly("squall", from, Bot.arc(from, to, 14.0), from, b.number, "ember")
		g.fuse = 9.0
		for i: int in 150:
			await physics_frame
		worst = maxf(worst, Vector2(g.global_position.x - to.x, g.global_position.z - to.z).length())
	check("a grenade comes to rest %.1f m from its goal at most" % worst, worst < 3.0)
	# Whose grenade it is decides who is hurt.
	var hurt: Dictionary = {}
	for team: String in ["ember", "reef"]:
		_alone([])
		_player(spot + Vector3(3, 0, 0))
		scene.targets[1].position = spot + Vector3(3, 0, 1)
		scene.targets[6].position = spot + Vector3(3, 0, -1)
		await frames(3)
		var g: Thrown = scene.blasts.let_fly("squall", spot + Vector3.UP * 0.3, Vector3.ZERO, spot + Vector3.UP * 0.3, scene.targets[0].number if team == "ember" else scene.targets[5].number, team)
		g.fuse = 0.3
		await frames(30)
		hurt[team] = [scene.health < 100.0, scene.targets[1].health < 100.0, scene.targets[6].health < 100.0]
	check("an enemy grenade hurts the player and his friend, a friendly one only the enemy %s" % hurt, hurt["ember"] == [true, false, true] and hurt["reef"] == [false, true, false])
	# Running from one.
	var got_away: int = 0
	for i: int in 12:
		_alone([b])
		b.frozen = false
		_player(Vector3(0, -40, 0))
		scene.away = 0.1
		_put(b, spot + Vector3(5, 0, 0), spot + Vector3(8, 0, 0))
		var g: Thrown = scene.blasts.let_fly("squall", spot + Vector3(7, 1.0, 0), Vector3.ZERO, spot + Vector3(7, 1.0, 0), scene.me, "reef")
		g.fuse = 1.8
		await frames(105)
		got_away += 1 if scene.blasts._harm(g.global_position + Vector3.UP * 0.05, b.position, g.data) < 100.0 else 0
	check("bots run from a grenade at their feet (%d of 12 would live)" % got_away, got_away >= 8)
	# And they throw themselves when somebody is known to be behind something.
	var thrown: int = 0
	for i: int in 12:
		_alone([b])
		_player(Vector3(0, -40, 0))
		scene.away = 0.1
		_put(b, spot, spot + Vector3(5, 0, 0))
		b.frozen = false
		b.brain.grenades = ["squall", "whiteout"]
		for k: int in 360:
			b.brain.rumours = [{"at": spot + Vector3(12, 0, 0), "sure": 0.8, "when": b.brain._clock}]
			b.position = spot
			await physics_frame
			if not scene.blasts.in_the_air().is_empty():
				thrown += 1
				break
	check("bots throw at a place where somebody must be (%d of 12 in six seconds)" % thrown, thrown >= 6)

func _blind() -> void:
	var b: PracticeTarget = scene.targets[1]
	var moved: Array[float] = []
	var hidden: int = 0
	var shots: int = 0
	for i: int in 16:
		_alone([b])
		b.frozen = false
		var lane: PackedVector3Array = scene.map.paths["yard" if i < 8 else "warehouse"]
		var at: Vector3 = lane[18 + i % 8 * 3]
		var foe: Vector3 = lane[8 + i % 8 * 3]
		_player(foe)
		_put(b, at, foe)
		b.brain._spot = foe
		b.brain._suspect(foe, 0.9)
		b.stun(2.6)
		var fired: int = b.brain.fired
		await frames(145)
		shots += b.brain.fired - fired
		moved.append(b.position.distance_to(at))
		# From the eyes of the enemy to the head of the one who hides.
		hidden += 1 if not scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(foe + Vector3.UP * 1.62, b.brain.eyes())).is_empty() else 0
	moved.sort()
	check("a blinded bot does not stand still (%.1f m in the middle) and is behind something in %d of 16" % [moved[8], hidden], moved[8] > 0.8 and hidden >= 10)
	check("and it hits nobody it cannot see (%d shots)" % shots, shots <= 24)
	# Looking away spares the eyes.
	_alone([b])
	_put(b, spot, spot + Vector3(5, 0, 0))
	var facing: float = scene.blasts._dazzled(b, spot + Vector3(4, 1, 0), 9.0)
	var away: float = scene.blasts._dazzled(b, spot + Vector3(-4, 1, 0), 9.0)
	check("a flash in the face blinds, one behind the back hardly does (%.2f, %.2f)" % [facing, away], facing > 0.9 and away < 0.31)   # the rule of the player, see _dazzle() in eyes_test.gd

## Nothing hurts in the first second of a life, whatever one does, and everybody can see it.
func _first_second() -> void:
	squad.level = "hard"
	var b: PracticeTarget = scene.targets[0]
	_alone([b])
	scene.respawn()
	scene.player.global_position = spot + Vector3(7, 0.05, 0)
	_put(b, spot, spot + Vector3(5, 0, 0))
	var body: MeshInstance3D = scene.weapons.parts_of(scene.weapons.current)["body"]
	var blinks: bool = body.has_meta("solid")
	scene.weapons._shoot()
	var wasted: int = 0
	var seconds: float = 0.0
	while scene.safe > 0.0 and seconds < 3.0:
		scene.hurt_player(60.0, false, spot, b.number, "ironhorn", true)
		await physics_frame
		seconds += 1.0 / 60.0
		wasted = b.brain.fired
	check("the first second and a half of a life hurts nobody, also after a shot (%.2f s, %d rounds wasted on it)" % [seconds, wasted], scene.health == 100.0 and absf(seconds - 1.5) < 0.05 and wasted == 0 and blinks and not body.has_meta("solid"))
	var t: float = 0.0
	while scene.away < 0.0 and t < 8.0:
		t += 1.0 / 60.0
		await physics_frame
	check("and then it is over (down after %.1f s)" % t, t < 8.0)
	_alone([b])
	b.spare()
	var skin: bool = not b.find_children("char_*", "MeshInstance3D", true, false).is_empty() and (b.find_children("char_*", "MeshInstance3D", true, false)[0] as Node).has_meta("solid")
	b.hurt(80.0, true)
	b.stun(2.0)
	var through: bool = b.trace(b.position + Vector3(3, 1.2, 0), Vector3.LEFT).is_empty()
	var kept: bool = b.health == 100.0 and b.stunned == 0.0
	await frames(96)
	b.hurt(20.0, false)
	check("the same for bots: see-through, unhurt, and solid again afterwards", skin and through and kept and b.health == 80.0 and not (b.find_children("char_*", "MeshInstance3D", true, false)[0] as Node).has_meta("solid"))
	squad.level = "normal"

func _other_weapons() -> void:
	var b: PracticeTarget = scene.targets[2]
	var foe: PracticeTarget = scene.targets[5]
	# An empty rifle, and somebody near.
	var quick: Array[float] = []
	for i: int in 5:
		_alone([b])
		_player(Vector3(0, -40, 0))
		scene.away = 0.1
		_put(b, spot, spot + Vector3(5, 0, 0))
		foe.position = spot + Vector3(8, 0, 0)
		b.brain.rounds = 0
		b.brain.fired = 0
		var t: float = 0.0
		while b.brain.fired == 0 and t < 5.0:
			scene.away = 0.1
			t += 1.0 / 60.0
			await physics_frame
		quick.append(t if b.weapon_id == "tern" else 9.0)
	quick.sort()
	check("with an empty rifle the pistol speaks after %.1f s, sooner than a new magazine (%.1f s)" % [quick[2], Items.weapon("ironhorn")["reload"]], quick[2] < 2.0)
	# Nothing left at all: the knife.
	_alone([b])
	scene.away = 0.1
	b.frozen = false
	_put(b, spot, spot + Vector3(5, 0, 0))
	foe.position = spot + Vector3(4, 0, 0)
	foe.face(-PI * 0.5)
	b.brain.rounds = 0
	b.brain.spare = 0
	b.brain.bag[Bot.SECOND] = [0, 0]
	b.brain.told(foe.number, foe.position)
	var time: float = 0.0
	var bent: float = 0.0
	while foe.down < 0.0 and time < 9.0:
		scene.away = 0.1
		foe.position = spot + Vector3(4, 0, 0)
		time += 1.0 / 60.0
		await physics_frame
		if b.arms.slashing > 0.05:
			bent = maxf(bent, Hold.wrist_bend(b.skeleton, "r"))
	check("without a round left it comes with the knife (%.1f s)" % time, foe.down >= 0.0 and foe.last_with == Bot.KNIFE)
	check("the wrist stays straight while cutting (%.0f degrees)" % bent, bent > 0.0 and bent < 32.0)
	# A gun on the ground.
	_alone([b])
	scene.away = 0.1
	b.frozen = false
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.brain.rounds = 0
	b.brain.spare = 0
	scene.drops.put_down("swiftlet", 17, 40, Transform3D(Basis.IDENTITY, spot + Vector3(6, 0.4, 0)), Vector3.ZERO)
	time = 0.0
	while b.weapon_id != "swiftlet" and time < 8.0:
		scene.away = 0.1
		time += 1.0 / 60.0
		await physics_frame
	check("a bot without rounds takes the gun it sees on the ground (%.1f s), with what was in it" % time, b.weapon_id == "swiftlet" and b.brain.rounds == 17 and b.brain.spare == 40 and scene.drops.guns.is_empty())
	b.health = 1.0
	b.hurt(50.0, false)
	b._stand_up()
	check("and comes back with its own", b.weapon_id == "ironhorn" and b.brain.rounds == 30)
	# The marksman.
	var m: PracticeTarget = scene.targets[1]
	_alone([m])
	_player(spot + Vector3(14, 0, 0))
	_put(m, spot, spot + Vector3(5, 0, 0))
	m.brain.fired = 0
	m.brain.landed = 0
	time = 0.0
	while scene.away < 0.0 and time < 12.0:
		time += 1.0 / 60.0
		await physics_frame
	check("the sniper needs few rounds (%d) and some time (%.1f s)" % [m.brain.fired, time], m.weapon_id == "heron" and scene.away >= 0.0 and m.brain.fired <= 4 and time > 0.7)
	# Out of the way of a flash: the face away, and the feet moving.
	var went: Array[float] = []
	var turned: int = 0
	for i: int in 6:
		_alone([b])
		scene.away = 0.1
		b.frozen = false
		_put(b, spot + Vector3(2, 0, 0), spot + Vector3(9, 0, 0))
		await frames(2)
		b.position = spot + Vector3(2, 0, 0)
		b.velocity = Vector3.ZERO
		b.brain._way = PackedVector3Array()
		var from: Vector3 = b.position
		var g: Thrown = scene.blasts.let_fly("whiteout", spot + Vector3(8, 1.0, 0), Vector3.ZERO, spot + Vector3(8, 1.0, 0), scene.me, "reef")
		var walked: float = 0.0   # all the way, for some turn round and pass the place where they were
		for f: int in int(g.fuse * 60.0) - 2:
			await physics_frame
			walked += b.position.distance_to(from)
			from = b.position
		var to: Vector3 = (g.global_position - b.position) * Vector3(1, 0, 1)
		turned += 1 if to.normalized().dot(b.front()) < 0.2 or not _clear(g.global_position, b.position, 0.0) else 0
		went.append(walked)
	went.sort()
	check("bots leave a flash with their back to it (%d of 6), and do not stand there (%.1f m)" % [turned, went[2]], turned >= 5 and went[2] > 1.0)
	# The player's own magazine can be heard.
	_alone([b])
	_player(spot + Vector3(7, 0, 0))
	scene.player.global_position = spot + Vector3(7, 0.05, 0)
	_put(b, spot, spot - Vector3(5, 0, 0))
	scene.weapons.select("ironhorn", true)
	await frames(40)
	scene.weapons.ammo["ironhorn"] = 3
	b.brain.rumours.clear()
	scene.weapons.reload()
	var heard: bool = false
	for i: int in 150:
		await physics_frame
		heard = heard or not b.brain.rumours.is_empty()
	check("a bot with its back turned hears the player change the magazine 7 m away", heard)

## Each gun wants to be used in its own way, and nobody has to keep one that does not serve him.
func _tactics() -> void:
	# The loft: a way there over a ramp, in steps that somebody can walk.
	var from: Vector3 = squad.nav.place(squad.nav.nearest(Vector3(16, 0, -10)))
	var line: PackedVector3Array = squad.nav.way(from, Vector3(0, BotNav.LOFT, -20))
	var steep: float = 0.0
	var rises: bool = false
	var last: Vector3 = from
	for p: Vector3 in line:
		var flat: float = Vector2(p.x - last.x, p.z - last.z).length()
		steep = maxf(steep, absf(p.y - last.y) / maxf(flat, 0.1))
		rises = rises or p.y > 3.0
		last = p
	check("there is a way up to the loft, nowhere steeper than its ramp (%.2f)" % steep, rises and steep < 0.75)
	# The marksman looks for a place with a view, waits with the eye to the scope, and shoots at who comes past.
	squad.level = "expert"
	var m: PracticeTarget = scene.targets[1]
	_alone([m])
	scene.away = 0.1
	m.frozen = false
	_put(m, spot, spot + Vector3(5, 0, 0))
	var t: float = 0.0
	while t < 25.0 and not (m.brain.doing == Bot.Doing.WATCH and m.arms.aim > 0.95 and m.position.distance_to(m.brain._post["at"]) < 1.2 and m.brain._off_target() < 0.03):
		t += 1.0 / 60.0
		scene.away = 0.1
		scene.player.global_position = Vector3(0, -40, 0)
		await physics_frame
	check("the marksman picks a place and waits there with the scope up (after %.1f s)" % t, t < 25.0)
	# Twelve of his places, not one picked by luck: from a few of them one corner is hard to see.
	var hits: int = 0
	for i: int in 12:
		var p: Dictionary = squad.nav.posts[i * squad.nav.posts.size() / 12]
		_alone([m])
		m.frozen = false
		m.brain._post = {"at": p["at"], "spots": p["spots"], "kills": 99}
		_put(m, p["at"], p["spots"][0])
		_player(p["spots"][0])
		m.brain.fired = 0
		t = 0.0
		while t < 14.0 and m.brain.fired == 0 and scene.away < 0.0:
			t += 1.0 / 60.0
			await physics_frame
		hits += 1 if m.brain.fired > 0 else 0
	check("and shoots at whoever steps out where he watches (%d of 12 places)" % hits, hits >= 10)
	# The shotgun comes close before it speaks, and then one shell is enough most of the time.
	var b: PracticeTarget = scene.targets[3]
	var first: Array[float] = []
	var down: int = 0
	for i: int in 12:
		_alone([b])
		_player(spot + Vector3(11, 0, 0))
		scene.player.heading = 180.0
		b.frozen = false
		_put(b, spot + Vector3(1, 0, 0), spot + Vector3(9, 0, 0))
		b.brain.fired = 0
		t = 0.0
		while t < 10.0 and scene.away < 0.0 and not (b.weapon_id == "bulkhead" and b.brain.fired > 0):
			t += 1.0 / 60.0
			await physics_frame
		if b.weapon_id == "bulkhead" and b.brain.fired > 0:
			first.append(b.position.distance_to(scene.player.global_position))
	first.sort()
	check("the shotgun comes near before it fires %s" % [first.map(func(f: float) -> float: return snappedf(f, 0.1))], first.size() >= 6 and first[first.size() / 2] < 9.5)
	for i: int in 12:
		_alone([b])
		_player(spot + Vector3(4, 0, 0))
		_put(b, spot, spot + Vector3(9, 0, 0))
		b.brain.fired = 0
		t = 0.0
		while t < 4.0 and scene.away < 0.0 and b.brain.fired == 0:
			t += 1.0 / 60.0
			await physics_frame
		await frames(2)
		down += 1 if scene.away >= 0.0 else 0
	check("and four metres away one shell is enough (%d of 12)" % down, down >= 8)
	# A gun that brings nothing is left behind. One that works is kept.
	var other: int = 0
	var same: int = 0
	b.brain.fixed = ""
	for i: int in 20:
		b.brain.record = {}
		b.brain.main = "bulkhead"
		for life: int in 4:
			b.brain.fell()
		other += 1 if b.brain._choose_main() != "bulkhead" else 0
		b.brain.record = {}
		for life: int in 4:
			for k: int in 4:
				b.brain.scored("bulkhead")
			b.brain.fell()
		same += 1 if b.brain._choose_main() == "bulkhead" else 0
	b.brain.record = {}
	b.brain.fixed = "bulkhead"
	check("four lives without a kill, and he takes another gun (%d of 20); with kills he keeps it (%d of 20)" % [other, same], other >= 15 and same >= 17)
	# On the way to the loft he drops everything for somebody who runs past beside him, also when he has a rifle.
	var noticed: Array[float] = []
	var r: PracticeTarget = scene.targets[0]
	var open: Vector3 = _wide_place(r)
	for i: int in 8:
		_alone([r])
		r.frozen = false
		_put(r, open, open + Vector3(9, 0, 0))
		r.brain._do(Bot.Doing.MOVE, 0.0)   # the way to the loft begins now
		var loft: int = scene.squad.ground.of(Vector3(0.0, 3.1, 0.0))
		r.brain.plan = {"what": "place", "at": scene.squad.ground.at[loft], "node": loft, "after": loft, "much": 1.0, "until": 1e9}
		r.brain._go_by(loft, scene.squad.ground.at[loft])
		_player(open + Vector3(3.0, 0, 0))
		var beside: Vector3 = Vector3(0, 0, 1) if _clear(r.position, r.position + Vector3(0, 0, 6), 1.8) else Vector3(0, 0, -1)
		t = 0.0
		for f: int in 900:
			if t >= 5.0 or r.brain.sees(scene.me):
				break
			if _clear(r.position, scene.player.global_position, 1.5):
				t += 1.0 / 60.0   # the runner is carried along, now and then behind something: that time does not count
			scene.safe = 1.0
			# Beside him, also when he walks off the other way: who runs silently behind his back is not to be noticed.
			var goes: Vector3 = (r.velocity * Vector3(1, 0, 1)).normalized()
			if r.velocity.length() > 1.0 and goes.dot(beside) < -0.5:
				beside = Vector3.UP.cross(goes) * (1.0 if _clear(r.position, r.position + Vector3.UP.cross(goes) * 6.0, 1.8) else -1.0)
			scene.player.global_position = r.position + beside * 6.0 + Vector3.UP * 0.05
			scene.player.velocity = Vector3(Player.RUN, 0, 0)
			if int(t * 60.0) % 22 == 0:
				scene.player.stepped.emit(1.0)   # he is carried along here, and his feet would be heard
			await physics_frame
		scene.safe = 0.0
		noticed.append(t)
	noticed.sort()
	check("on his way he notices who runs beside him, after %.1f s in the middle, %.1f s at most" % [noticed[4], noticed[7]], noticed[4] < 1.6 and noticed[7] < 4.0)
	# Smoke in front of open ground, a decoy beside them.
	var before: Dictionary = r.brain.temper
	var clouds: int = 0
	var fooled: int = 0
	for what: String in ["fogbank", "parrot"]:
		var place: Vector3 = spot if what == "fogbank" else _wide_place(r)
		for i: int in 10:
			_alone([r])
			scene.away = 0.1
			r.frozen = false
			_put(r, place, place + Vector3(9, 0, 0))
			r.brain.grenades.assign([what])
			r.brain.temper = r.brain.temper.duplicate()
			r.brain.temper["throws"] = 3.0
			t = 0.0
			var seen_it: Thrown = null
			while t < 4.0 and seen_it == null:
				t += 1.0 / 60.0
				scene.away = 0.1
				r.brain._suspect(place + Vector3(15, 0, 0), 1.0)
				await physics_frame
				seen_it = scene.blasts.in_the_air()[0] if not scene.blasts.in_the_air().is_empty() else null
			if seen_it:
				await frames(200)   # the fuse, and the cloud grows
				if what == "fogbank":
					clouds += 1 if scene.effects.smoke_between(spot + Vector3.UP * 1.5, spot + Vector3(15, 1.5, 0)) > 0.4 else 0
				else:
					fooled += 1 if not scene.blasts.decoys.is_empty() and absf((scene.blasts.decoys[0]["at"] as Vector3).z - place.z) > 2.5 else 0
			for d: Dictionary in scene.blasts.decoys:
				(d["node"] as Node).queue_free()
			scene.blasts.decoys.clear()
	r.brain.temper = before
	check("bots put smoke between themselves and open ground (%d of 10), and a decoy to one side (%d of 10)" % [clouds, fooled], clouds >= 6 and fooled >= 4)
	# A decoy of theirs is heard by the others, not by their own side.
	_alone([r, scene.targets[8]])
	scene.away = 0.1
	r.position = spot
	scene.targets[8].position = spot + Vector3(4, 0, 0)
	scene.blasts.let_fly("parrot", spot + Vector3(8, 0.3, 0), Vector3.ZERO, spot + Vector3(8, 0.3, 0), r.number, r.team).fuse = 0.1
	await frames(90)
	check("their decoy fools the other side only", r.brain.rumours.is_empty() and (r.team == scene.targets[8].team or not scene.targets[8].brain.rumours.is_empty()))
	for d: Dictionary in scene.blasts.decoys:
		(d["node"] as Node).queue_free()
	scene.blasts.decoys.clear()
	# Away from the flash only for as long as it matters.
	var a: PracticeTarget = scene.targets[0]
	var longest: float = 0.0
	for i: int in 6:
		_alone([a])
		scene.away = 0.1   # held in the open: whoever can run is behind something before it goes off
		_put(a, spot + Vector3(2, 0, 0), spot + Vector3(9, 0, 0))
		_looks_at(a, spot + Vector3(8, 0, 0))
		scene.blasts.let_fly("whiteout", spot + Vector3(8, 1.0, 0), Vector3.ZERO, spot + Vector3(8, 1.0, 0), scene.me, "reef")
		var off: float = 0.0
		for f: int in 180:
			scene.away = 0.1
			await physics_frame
			off += 1.0 / 60.0 if a.brain._look_off > 0.0 else 0.0
		longest = maxf(longest, off)
	check("they look away from a flash for %.2f s at most" % longest, longest > 0.2 and longest < 0.8)
	squad.level = "normal"

## The commentator, the radio, and what a call for help does.
func _calls() -> void:
	var foe: PracticeTarget = scene.targets[0]
	var friend: PracticeTarget = scene.targets[5]
	scene.voices.commentator = true
	scene.voices.volume = 0.9
	_alone([])
	_player(spot)
	scene.praise = Praise.new()
	scene.voices.said.clear()
	var before: int = scene.score.people[scene.me]["kills"]
	for i: int in 3:
		if foe.down >= 0.0:
			foe._stand_up()
		foe.position = spot + Vector3(5, 0, 0)
		foe.blame(scene.me, "ironhorn")
		foe.hurt(500.0, i == 0)
		await frames(80)
	check("the commentator says headshot, double kill and triple kill %s" % [scene.voices.said], scene.score.people[scene.me]["kills"] == before + 3 and scene.voices.said.has("announcer_headshot") and scene.voices.said.has("announcer_triple_kill") and scene.voices.said.has("announcer_double_kill") and scene.hud.praises[0] == "TRIPLE KILL")
	# Two with one grenade.
	_alone([])
	_player(spot + Vector3(12, 0, 0))
	scene.praise = Praise.new()
	await frames(150)
	scene.voices.said.clear()
	scene.targets[0].position = spot + Vector3(1.0, 0, 0)
	scene.targets[1].position = spot + Vector3(-1.0, 0, 0)
	await frames(3)
	var g: Thrown = scene.blasts.let_fly("squall", spot + Vector3.UP * 0.3, Vector3.ZERO, spot + Vector3.UP * 0.3, scene.me, "reef")
	g.fuse = 0.2
	await frames(30)
	check("a grenade that takes two is a mass kill %s" % [scene.voices.said], scene.voices.said.has("announcer_mass_kill"))
	# A friend in trouble, far from everybody, and one who has nothing to do.
	var helper: PracticeTarget = scene.targets[7]
	_alone([friend, helper])
	_player(Vector3(0, -40, 0))
	scene.away = 0.1
	helper.frozen = false
	friend.position = spot
	helper.position = squad.nav.place(squad.nav.nearest(spot + Vector3(0, 0, 14))) if squad.nav.nearest(spot + Vector3(0, 0, 14)).x >= 0 else spot + Vector3(12, 0, 0)
	foe.position = spot + Vector3(9, 0, 0)
	scene.radio._last.clear()
	scene.voices.said.clear()
	scene.hud.radio.clear()
	var start: float = BotNav.length_of(squad.nav.way(helper.position, foe.position), helper.position)
	friend.blame(foe.number, "ironhorn")
	friend.hurt(65.0, false)
	var place: String = SpiceDepot.zone_at(friend.position)
	for i: int in 200:
		scene.away = 0.1
		await physics_frame
	var called: bool = scene.voices.said.any(func(f: String) -> bool: return f.contains("help_" + place.to_lower().replace(" ", "_")))
	check("whoever is hurt and alone calls for help and says where %s" % [scene.voices.said], called)
	var left: float = BotNav.length_of(squad.nav.way(helper.position, foe.position), helper.position)
	check("and a mate answers and comes (%.0f m to walk, then %.0f m)" % [start, left], scene.voices.said.any(func(f: String) -> bool: return f.contains("_coming_")) and (left < start - 3.0 or helper.brain.fired > 0))
	# The other side is not heard.
	_alone([scene.targets[2], scene.targets[4]])
	scene.away = 0.1
	scene.radio._last.clear()
	scene.voices.said.clear()
	var calls: int = scene.radio.calls
	scene.targets[2].position = spot
	scene.targets[4].position = spot + Vector3(13, 0, 0)
	scene.targets[2].blame(friend.number, "swiftlet")
	scene.targets[2].hurt(65.0, false)
	await frames(30)
	check("the other side calls as well, but the player does not hear it", scene.radio.calls == calls + 1 and scene.voices.said.is_empty())

func _switch() -> void:
	# Behind the menu nobody is shot at.
	var b: PracticeTarget = scene.targets[0]
	_alone([b])
	_player(spot + Vector3(8, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	scene.player.remote = false
	scene.playing = false
	b.brain.fired = 0
	await frames(120)
	check("nobody shoots while the menu is open", b.brain.fired == 0 and scene.health == 100.0)
	scene.player.remote = true
	scene.playing = true
	# Switched off, they find back to their route and walk on.
	_player(Vector3(0, -40, 0))
	scene.away = 0.1
	for t: PracticeTarget in scene.targets:
		t.frozen = false
		t.fights = true
		t.position = squad.nav.place(squad.nav.nearest(Vector3(-20 + t.number * 4, 0, 2)))
		t.brain.reborn()
	await frames(240)
	scene.targets[2].arms.start_throw("squall", false)   # switched off in the middle of a throw
	scene.targets[2].brain._do(Bot.Doing.THROW, 1.0)
	scene.menu.enemies_shoot = false
	scene.menu.friends_shoot = false
	scene._apply_settings()
	for i: int in 1500:   # the way back may begin at the other end of the map
		scene.away = 0.1
		await physics_frame
	var home: Dictionary = {}
	for i: int in 180:   # who walks round somebody is off it for a moment
		scene.away = 0.1
		await physics_frame
		for t: PracticeTarget in scene.targets:
			var near: Vector3 = t.point_at(t.progress)
			if not t.brain.astray and Vector2(near.x - t.position.x, near.z - t.position.z).length() < 1.5:
				home[t] = true
	check("without shooting everybody is back on the route (%d of 9)" % home.size(), home.size() == 9)

## When the sights are used, how quick a quick shot is, and that nobody stands or repeats himself in front of an enemy.
func _duels() -> void:
	var b: PracticeTarget = scene.targets[0]
	squad.level = "legend"
	var scoped: Dictionary = {}
	for what: Array in [["ironhorn", 5.0], ["ironhorn", 14.5], ["heron", 6.0]]:
		b.brain.fixed = what[0]
		var n: int = 0
		for i: int in 14:
			_alone([b])
			_player(spot + Vector3(what[1], 0, 0))
			_put(b, spot, spot + Vector3(5, 0, 0))
			for f: int in 150:
				scene.health = 9000.0
				var before: int = b.brain.fired
				await physics_frame
				if b.brain.fired > before:
					n += 1 if b.arms.scope > 0.6 else 0
					break
		scoped["%s at %.1f m" % what] = n
	check("the first shot is scoped from afar and not from close by, and with the long rifle always (of 14: %s)" % scoped, scoped["ironhorn at 5.0 m"] <= 2 and scoped["ironhorn at 14.5 m"] >= 9 and scoped["heron at 6.0 m"] >= 12)
	var gaps: Dictionary = {}
	for level: String in ["legend", "normal"]:
		squad.level = level
		b.brain.fixed = "heron"
		_alone([b])
		_player(spot + Vector3(14.0, 0, 0))
		_put(b, spot, spot + Vector3(5, 0, 0))
		var last: int = -1
		gaps[level] = []
		for f: int in 3600:
			b.health = 100.0
			b.brain.spare = 20
			b.brain._head = false   # one round to the chest leaves the player alive for the next one
			scene.hud.helmet = true
			if scene.away >= 0.0:
				_player(spot + Vector3(14.0, 0, 0))
				last = -1
			scene.health = 100.0 if scene.health > 0.0 else scene.health
			var before: int = b.brain.fired
			await physics_frame
			if b.brain.fired > before and b.weapon_id == "heron":
				if last >= 0:
					gaps[level].append(snappedf((f - last) / 60.0, 0.01))
				last = f
		gaps[level].sort()
	check("a legend works the quick shot, never quicker than the player can (%s), and somebody ordinary does not (%s)" % [gaps["legend"], gaps["normal"]], gaps["legend"].size() >= 3 and gaps["legend"][0] >= 0.58 and gaps["legend"][2] <= 0.80 and gaps["normal"].size() > 2 and gaps["normal"][0] >= 1.3)
	# Fifty seconds in front of somebody who does not fall.
	squad.level = "legend"
	b.brain.fixed = "swiftlet"
	_alone([b])
	_player(spot + Vector3(12.0, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.frozen = false
	var legs: Array[float] = []
	var side: float = 0.0
	var since: int = 0
	var stood: int = 0
	var all: int = 0
	for f: int in 3000:
		b.brain._head = false
		if scene.away >= 0.0:
			_player(spot + Vector3(12.0, 0, 0))
			side = 0.0
		scene.health = 100.0
		b.health = 100.0
		b.brain.spare = 90
		await physics_frame
		if not b.brain.sees(scene.me):
			continue
		all += 1
		stood += 1 if b.velocity.length() < 0.5 else 0
		var now: float = signf(b.velocity.z) if absf(b.velocity.z) > 1.0 else side
		if now != side:
			if side != 0.0:
				legs.append((f - since) / 60.0)
			side = now
			since = f
	var middle: float = legs.reduce(func(a: float, x: float) -> float: return a + x, 0.0) / maxf(legs.size(), 1.0)
	var wide: float = sqrt(legs.reduce(func(a: float, x: float) -> float: return a + (x - middle) * (x - middle), 0.0) / maxf(legs.size(), 1.0))
	check("in front of an enemy he keeps moving (still %.0f%% of %.0f s), and no two steps are alike (%d changes of side, %.2f s apart, give or take %.2f)" % [100.0 * stood / maxi(all, 1), all / 60.0, legs.size(), middle, wide], all > 300 and stood < all * 0.25 and legs.size() >= 6 and wide > middle * 0.35)
	scene.health = 100.0
	b.brain.fixed = ""
	scene.menu.skill = 1
	scene._apply_settings()

## Whoever has an enemy in his sights shoots. Nobody waits for his mate, and no gun makes its owner stand there and look on.
func _no_waiting() -> void:
	var b: PracticeTarget = scene.targets[0]
	var mate: PracticeTarget = scene.targets[1]
	var late: Dictionary = {}
	for level: String in ["normal", "expert"]:
		squad.level = level
		for id: String in ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]:
			for far: float in [6.0, 14.0]:
				var all: Array[float] = []
				for i: int in 14:
					b.brain.fixed = id if id != "tern" else "ironhorn"
					_alone([b])
					_player(spot + Vector3(far, 0, 0))
					_put(b, spot, spot + Vector3(5, 0, 0))
					if id == "tern":
						b.brain._switch("tern")
					var t: float = 0.0
					var way: float = 1.0
					b.brain.fired = 0
					for f: int in 400:
						scene.health = 9000.0
						scene.player.move = Vector2(0, 1.0 if f / 42 % 2 == 0 else -1.0)
						await physics_frame
						if b.brain.fired > 0:
							break
						if b.brain.sees(scene.me) and b.arms.aim > 0.95:
							t += 1.0 / 60.0
						elif not _clear(b.position, scene.player.global_position, 1.55):
							t = 0.0   # he has run behind something: when he comes out again it begins anew
					all.append(t)
				all.sort()
				late["%s %s %.0f m" % [level, id, far]] = snappedf(all[10], 0.01)
	scene.player.move = Vector2.ZERO
	scene.health = 100.0
	print("  seconds from the gun on a running enemy to the shot, three times of four at most: ", late)
	var slow: Array = late.keys().filter(func(k: String) -> bool: return float(late[k]) > (1.6 if k.contains("heron") else 0.75))
	check("with an enemy in front of the gun they shoot at once, also at one who runs %s" % [slow], slow.is_empty())
	# A shotgun beyond its reach, with nothing else to shoot and nowhere to go.
	squad.level = "expert"
	var line: Vector3 = _open_line(19.0)
	b.brain.fixed = "bulkhead"
	var waits: Array[float] = []
	for bare: bool in [false, true]:
		_alone([b])
		_player(line + Vector3(18.5, 0, 0))
		_put(b, line, line + Vector3(5, 0, 0))
		if bare:
			b.brain.bag[Bot.SECOND] = [0, 0]
		b.brain.fired = 0
		var t: float = 0.0
		while b.brain.fired == 0 and t < 5.0:
			scene.health = 9000.0
			t += 1.0 / 60.0
			await physics_frame
		waits.append(t)
	check("a shotgun 18 m away takes the pistol (%.1f s), and without rounds in it shoots all the same (%.1f s)" % waits, waits[0] < 2.2 and waits[1] < 2.2)
	# The sniper on a target that stands, near and far.
	b.brain.fixed = "heron"
	var calm: Array[float] = []
	for far: float in [7.0, 18.0]:
		_alone([b])
		_player(line + Vector3(far, 0, 0))
		_put(b, line, line + Vector3(5, 0, 0))
		b.frozen = false
		b.brain.fired = 0
		var t: float = 0.0
		while b.brain.fired == 0 and t < 5.0:
			scene.health = 9000.0
			t += 1.0 / 60.0
			await physics_frame
		calm.append(t)
	check("a sniper shoots after %.1f s at 7 m and %.1f s at 18 m" % calm, calm.max() < 2.2)
	# Two against one: how often does one fire in the half second around a shot of the other?
	_alone([b, mate])
	for t: PracticeTarget in [b, mate]:
		t.brain.fixed = "ironhorn"
		t.brain.reborn()
	_player(spot + Vector3(13.0, 0, 0))
	_put(b, spot, spot + Vector3(9, 0, 0))
	_put(mate, spot + Vector3(0, 0, 1.6) if squad.nav.can_stand(spot + Vector3(0, 0, 1.6)) else spot - Vector3(0, 0, 1.6), spot + Vector3(9, 0, 0))
	var windows: Array[int] = [0, 0, 0, 0]   # one, the other, both, all
	var had: Array[int] = [b.brain.fired, mate.brain.fired]
	for w: int in 60:
		for f: int in 30:
			scene.health = 9000.0
			for t: PracticeTarget in [b, mate]:
				t.brain.spare = 90
				t.brain._head = false
			if scene.away >= 0.0:
				_player(spot + Vector3(13.0, 0, 0))
			await physics_frame
		var one: bool = b.brain.fired > had[0]
		var two: bool = mate.brain.fired > had[1]
		had = [b.brain.fired, mate.brain.fired]
		windows[0] += 1 if one else 0
		windows[1] += 1 if two else 0
		windows[2] += 1 if one and two else 0
		windows[3] += 1
	var by_chance: float = float(windows[0]) * windows[1] / windows[3]
	check("two bots shoot at the same time, not in turn: both in %d of %d half seconds, by chance it would be %.0f" % [windows[2], windows[3], by_chance], windows[2] > by_chance * 0.85 and windows[2] > 20)
	scene.health = 100.0
	# Whoever falls in the middle of a quick shot has his own gun again in the next life.
	_alone([b])
	b.brain.fixed = "bulkhead"
	b.brain.reborn()
	b.brain._swapped_at = b.brain._clock
	await frames(8)
	var between: String = b.arms.id
	b.hurt(500.0, false)
	await frames(5)
	b._stand_up()
	await frames(5)
	check("whoever falls in the middle of a quick shot, with the %s in his hands, comes back with the gun he fires" % Items.weapon(between)["name"], between == Bot.SECOND and b.arms.id == "bulkhead" and b.weapon_id == "bulkhead")
	# Without the quick shot the pump of the shotgun goes back and home again, and the left hand with it.
	scene.crowd.every_frame = true
	_alone([])
	_put(b, spot, spot + Vector3(5, 0, 0))
	await frames(40)
	var pump: Node3D = b.gun.get_node("moves")
	var left: int = b.skeleton.find_bone("hand_l")
	var rest: Vector3 = pump.global_position
	var hand: Vector3 = (b.skeleton.global_transform * b.skeleton.get_bone_global_pose(left)).origin
	b.arms.bolting = 0.0
	var slid: Array[float] = [0.0, 0.0]
	for f: int in 70:
		await physics_frame
		slid[0] = maxf(slid[0], pump.global_position.distance_to(rest))
		slid[1] = maxf(slid[1], (b.skeleton.global_transform * b.skeleton.get_bone_global_pose(left)).origin.distance_to(hand))
	scene.crowd.every_frame = false
	check("the pump goes back %.1f cm, the hand on it %.1f cm, and both come home" % [slid[0] * 100.0, slid[1] * 100.0], absf(slid[0] - BotArms.PUMP) < 0.015 and absf(slid[1] - BotArms.PUMP) < 0.03 and pump.position.length() < 0.001)
	# The bolt: off the scope, and back by himself.
	squad.level = "normal"
	b.brain.fixed = "heron"
	_alone([b])
	_player(spot + Vector3(14.0, 0, 0))
	_put(b, spot, spot + Vector3(5, 0, 0))
	var low: float = 1.0
	var back: bool = false
	b.brain.fired = 0
	for f: int in 900:
		scene.health = 9000.0
		b.brain.spare = 20
		b.brain._head = false   # a round to the head would end it
		var before: int = b.brain.fired
		await physics_frame
		if b.brain.fired > before and before > 0:
			back = b.arms.scope > 0.9
			break
		if b.brain.fired > 0 and b.arms.bolting > 0.4 and b.arms.bolting < 1.0:
			low = minf(low, b.arms.scope)
	check("a bot takes his eye off the scope to work the bolt (%.2f), and has it there again for the next shot" % low, low < 0.05 and back)
	scene.health = 100.0
	b.brain.fixed = ""
	mate.brain.fixed = ""
	scene.menu.skill = 1
	scene._apply_settings()

## Everybody against everybody for a minute and a half.
func _battle() -> void:
	_hand_out([])
	scene.menu.enemies_shoot = true
	scene.menu.friends_shoot = true
	scene._apply_settings()
	_alone(scene.targets.duplicate())
	var i: int = 0
	for t: PracticeTarget in scene.targets:
		t.frozen = false
		t.position = squad.nav.place(squad.nav.nearest(Vector3(-24.0 if t.team == "reef" else 24.0, 0, -9 + (i % 5) * 4)))
		t.brain.reborn()
		i += 1
	scene.rules.line_up()
	var apart: bool = true
	for a: PracticeTarget in scene.targets:
		for b: PracticeTarget in scene.targets:
			apart = apart and (a.team == b.team or a.position.distance_to(b.position) > 22.0)
	check("both sides begin at their own end", apart)
	var before: Array[int] = []
	for p: Dictionary in scene.score.people:
		before.append(p["kills"])
	var last: Dictionary = {}
	var still: Dictionary = {}
	var fallen: Dictionary = {}
	var born: Array[int] = [0, 0]   # how often somebody came back, and how often in sight
	var longest: float = 0.0
	var outside: int = 0
	var inside: int = 0
	var times: Array[float] = []
	var yard: Array[float] = []
	var looks: int = 0
	var up: int = 0            # frames in the loft
	var climbers: Dictionary = {}   # and who goes there
	var close: Array[int] = [0, 0]   # frames with a mate within three metres, and all
	var stands: Array[int] = [0, 0]  # frames in a fight without a step, and all
	var corners: int = 0             # frames behind the corner of a peek and shot
	var guns: Dictionary = {}
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.2
	shape.height = 1.2
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Ray.MAP
	for f: int in 15000:   # in less than two and a half minutes the shares below are mostly luck, and sometimes nobody has had a reason to go up yet
		if f >= 9000 and climbers.size() >= 2:
			break
		scene.away = 0.1
		scene.player.global_position = Vector3(0, -40, 0)
		await physics_frame
		looks = maxi(looks, squad.looks)
		if f % 20 == 0:
			var from: int = Time.get_ticks_usec()
			squad.tick(1.0 / 60.0)
			for t: PracticeTarget in scene.targets:
				if t.down < 0.0:
					t.brain.tick(1.0 / 60.0)
			times.append((Time.get_ticks_usec() - from) / 1000.0)
			# How busy is this computer with other things? The same small sum, timed at the same moment.
			from = Time.get_ticks_usec()
			var sum: float = 0.0
			for k: int in 12000:
				sum += sqrt(k)
			yard.append((Time.get_ticks_usec() - from) / 1000.0)
		for t: PracticeTarget in scene.targets:
			if t.down >= 0.0:
				last.erase(t)
				fallen[t] = true
				continue
			if fallen.has(t):
				fallen.erase(t)
				born[0] += 1
				for other: PracticeTarget in scene.targets:
					if other.team != t.team and other.down < 0.0 and other.position.distance_to(t.position) < 30.0 and _clear(other.position, t.position, 1.55):
						born[1] += 1
						break
			if not last.has(t) or t.position.distance_to(last[t]) > 0.4:
				last[t] = t.position
				still[t] = 0.0
			still[t] += 1.0 / 60.0
			if t.brain.doing == Bot.Doing.WATCH:
				still[t] = 0.0   # he waits there on purpose
			longest = maxf(longest, still[t])
			if t.position.y > 2.8:
				up += 1
				climbers[Items.weapon(t.brain.main)["class"]] = true
			guns[t.brain.main] = true
			if absf(t.position.x) < 23.0:   # at home they all begin in one room
				close[1] += 1
				for m: PracticeTarget in scene.targets:
					if m != t and m.team == t.team and m.down < 0.0 and m.position.distance_to(t.position) < 3.0:
						close[0] += 1
						break
			if t.brain.doing == Bot.Doing.FIGHT and not t.brain._is("Sniper"):
				stands[1] += 1
				stands[0] += 1 if t.velocity.length() < 0.3 else 0
				corners += 1 if t.brain._inside else 0
			if f % 15 == 0:
				outside += 0 if squad.nav.can_stand(t.position) or ((squad.nav.place(squad.nav.nearest(t.position)) - t.position) * Vector3(1, 0, 1)).length() < 0.9 else 1
				q.transform = Transform3D(Basis.IDENTITY, t.position + Vector3.UP * 1.1)
				inside += scene.get_world_3d().direct_space_state.intersect_shape(q, 1).size()
	var kills: Dictionary = {"ember": 0, "reef": 0}
	for n: int in before.size():
		kills[scene.score.people[n]["team"]] += scene.score.people[n]["kills"] - before[n]
	times.sort()
	yard.sort()
	var busy: float = maxf(1.0, yard[int(yard.size() * 0.95)] / (yard[int(yard.size() * 0.05)] * 1.15))   # 1 on a quiet one
	check("both sides win fights in two and a half minutes or a little more %s" % kills, kills["ember"] >= 4 and kills["reef"] >= 4)
	check("nobody gets stuck (%.1f s on one spot at most)" % longest, longest < 14.0)
	check("they use the loft too (%.0f s of all together), not only one kind of gun %s, and choose their guns themselves %s" % [up / 60.0, climbers.keys(), guns.keys()], up > 180 and climbers.size() >= 2 and guns.size() >= 3)
	check("mates keep apart (within three metres %.0f%% of the time), and few stand still in a fight (%.0f%%)" % [100.0 * close[0] / close[1], 100.0 * stands[0] / stands[1]], close[0] < close[1] * 0.20 and stands[0] < stands[1] * 0.35)
	check("they work from corners: out, a burst, and in again (%.1f s behind them)" % (corners / 60.0), corners > 60)
	check("nobody comes back in front of an enemy (%d of %d births in sight)" % [born[1], born[0]], born[0] > 8 and born[1] <= born[0] * 0.15)
	check("nobody leaves the floor or stands in a thing (%d, %d)" % [outside, inside], outside == 0 and inside <= 1)   # one of five thousand looks: a shoulder that brushed a corner
	check("at most %d looks in one frame, and all thinking takes %.2f ms (%.2f at 95 percent, on a computer %.2f times as slow as it can be)" % [looks, times[times.size() / 2], times[int(times.size() * 0.95)], busy], looks <= BotSquad.LOOKS and times[int(times.size() * 0.95)] / busy < 3.0)

## The numbers chosen in the menu are the ones that take part.
## Bots look where somebody can come from, load behind something, and know when a corner is worth waiting in.
func _sense() -> void:
	var b: PracticeTarget = scene.targets[3]
	var foe: PracticeTarget = scene.targets[6]
	var mate: PracticeTarget = scene.targets[4]
	scene.player.global_position = Vector3(0, -60, 0)
	_alone([b])
	# Along the edge of the map, where most ways lead out to sea.
	var out: int = 0
	var asked: int = 0
	for lane: String in scene.map.paths:
		var line: PackedVector3Array = scene.map.paths[lane]
		for k: int in [2, 6, line.size() - 7, line.size() - 3]:
			_put(b, squad.nav.place(squad.nav.nearest(line[k])), Vector3(line[k].x * 2.0, 0, line[k].z))
			await frames(1)
			for i: int in 5:
				var a: float = b.brain._long_view()
				asked += 1
				out += 1 if b.brain._ground_that_way(a) < 4.0 else 0
	check("whoever waits looks where somebody can come from, never out to sea (%d of %d)" % [out, asked], out == 0)
	# Loading with somebody near in mind: how long does he stand still where that one could see him?
	squad.level = "expert"
	var stood: int = 0
	var loaded: int = 0
	for turn: int in 12:
		_alone([b])
		b.brain.fixed = "ironhorn"
		b.brain.reborn()
		var danger: Vector3 = spot + Vector3(14.0, 0, 0)
		_put(b, spot, danger)
		b.frozen = false
		b.brain.rounds = 3
		b.brain._suspect(danger, 0.95)
		for i: int in 360:
			await physics_frame
			if b.brain._loading > 0.0:
				loaded += 1
				stood += 1 if b.velocity.length() < 0.3 and b.brain._free_line(1.25, danger) else 0
	check("bots load behind something or on the move: %d of %d frames standing in view" % [stood, loaded], loaded > 600 and stood < loaded * 0.12)
	# A corner without any sign of anybody is left again. With somebody told of again and again he stays, or goes in.
	var stays: Array[float] = []
	for signs: bool in [false, true]:
		var waited: int = 0
		for turn: int in 8:
			_alone([b])
			b.brain.fixed = "bulkhead"
			b.brain.reborn()
			var nook: Dictionary = squad.nav.nooks[turn % squad.nav.nooks.size()]
			_put(b, nook["at"], nook["spots"][0])
			b.frozen = false
			b.brain._post = {"at": nook["at"], "spots": nook["spots"], "kills": 0}
			b.brain._do(Bot.Doing.WATCH, 30.0)
			b.brain._storm_asked = 1e9
			for i: int in 900:
				if signs and i % 60 == 0:
					b.brain._suspect(nook["at"] + ((nook["spots"][0] as Vector3) - nook["at"]).normalized() * 15.0, 0.9)
				await physics_frame
				waited += 1 if b.brain.doing == Bot.Doing.WATCH else 0
		stays.append(waited / 60.0 / 8.0)
	check("a shotgun leaves a quiet corner after %.1f s, and waits %.1f of 15 s where somebody is about" % stays, stays[0] < 8.0 and stays[1] > stays[0] + 2.0)
	# Going in: the clever ones more often, and rather with a mate.
	var rushes: Array[int] = []
	for case: Array in [["easy", false], ["legend", false], ["legend", true]]:
		squad.level = case[0]
		var went: int = 0
		for turn: int in 200:
			if turn == 0:
				_alone([b, mate] if case[1] else [b])
				b.brain.fixed = "bulkhead"
				mate.brain.fixed = "swiftlet"
				b.brain.reborn()
				mate.brain.reborn()
				_put(b, scene.map.paths["warehouse"][20], scene.map.paths["warehouse"][30])
				if case[1]:
					_put(mate, scene.map.paths["warehouse"][16], scene.map.paths["warehouse"][30])
				b.frozen = false
				await frames(2)
			b.brain._storm_asked = -9.0
			b.brain._storms_until = -9.0
			b.brain._spot = scene.map.paths["warehouse"][32]
			went += 1 if b.brain._storm() else 0
		rushes.append(went)
	check("a shotgun goes in %d, %d and with a mate %d times of 200 (Easy, Legend, Legend)" % rushes, rushes[0] < rushes[1] * 0.7 and rushes[2] > rushes[1] * 1.2)
	squad.level = "normal"
	b.brain.fixed = GUNS[3]
	mate.brain.fixed = GUNS[4]
	_alone([])

func _numbers() -> void:
	var file: ConfigFile = ConfigFile.new()
	var had: bool = file.load(Menu.FILE) == OK
	var before: String = file.encode_to_text()
	file.set_value("training", "enemies", 2)
	file.set_value("training", "friends", 0)
	file.save(Menu.FILE)
	scene.queue_free()
	await frames(3)
	await open_scene()
	await frames(300)
	var teams: Array = scene.targets.map(func(t: PracticeTarget) -> String: return t.team)
	check("two enemies and no friend take part when the menu says so", teams == ["ember", "ember"] and scene.score.people.size() == 3)
	if had:
		file.parse(before)
		file.save(Menu.FILE)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Menu.FILE))

## Hearing and sight are the same for the player and for bots, and what bots do with them: where they load, that they keep to a plan, the
## quick shot and the jump with the shotgun, and that the death of a mate is answered.
func _minds() -> void:
	var b: PracticeTarget = scene.targets[0]
	var side: String = scene.weapons.team
	await frames(5)
	_alone([b])
	_player(Vector3(0, -40, 0))
	scene.away = 0.1
	# As far as the player: the same place is heard by both, or by neither.
	var same: int = 0
	var heard: int = 0
	var asked: int = 0
	for i: int in 160:
		var at: Vector3 = Vector3(squad.rng.randf_range(-26, 26), 0, squad.rng.randf_range(-13, 20))
		if not squad.nav.can_stand(at) or at.distance_to(spot) < 2.0:
			continue
		_put(b, spot, spot + Vector3(5, 0, 0))
		b.brain.rumours.clear()
		scene.camera.global_position = b.brain.eyes()
		squad.noise(at, Items.rule("hear_run"), scene.me, side, "step")
		var bot_hears: bool = not b.brain.rumours.is_empty()
		asked += 1
		heard += 1 if bot_hears else 0
		same += 1 if bot_hears == scene.ears._hears(at + Vector3.UP * 0.9, Items.rule("hear_run")) else 0
	check("a bot hears running feet where the player hears them, and nowhere else (%d of %d places, %d of them heard)" % [same, asked, heard], asked > 50 and same >= asked * 0.97 and heard > 5 and heard < asked * 0.85)
	# As wide as the screen.
	var seen: Array[bool] = []
	for angle: float in [38.0, 52.0]:
		_alone([b])
		_player(spot + Vector3(9, 0, 0))
		_put(b, spot, spot + Vector3(cos(deg_to_rad(angle)), 0, sin(deg_to_rad(angle))) * 5.0)
		b.arms.reset()
		b.frozen = true
		b.brain._glance_left = 99.0
		b.brain._glance = 0.0
		b.brain._look_way = 0.0
		for i: int in 90:
			b.brain.yaw = b.brain.heading()
			squad._look(b.brain, scene.me)
			b.brain._clock += 1.0 / 60.0
		seen.append(b.brain.sees(scene.me))
	check("a bot sees 46 degrees to each side, as the player does %s" % [seen], seen == [true, false])
	# Somebody who stands right behind without a sound.
	var felt: Array[int] = []
	for level: String in ["easy", "legend"]:
		squad.level = level
		var n: int = 0
		for i: int in 400:
			b.brain.rumours.clear()
			b.brain._felt.clear()
			for k: int in 5:
				if not b.brain.felt(scene.me):
					b.brain.feel(scene.me, b.global_position)
			n += 1 if not b.brain.rumours.is_empty() else 0
		felt.append(n)
	squad.level = "normal"
	check("who stands behind a bot without a sound is felt by easy %d and by legend %d times of 400" % felt, felt[0] > 5 and felt[0] < 40 and felt[1] > 50 and felt[1] < 115)
	b.brain.rumours.clear()
	# What the player sees, his friends know a moment later.
	var friend: PracticeTarget = null
	for t: PracticeTarget in scene.targets:
		friend = t if t.team == side else friend
	_alone([friend, b])
	_player(spot)
	scene.safe = 9.0
	_put(b, spot + Vector3(9, 0, 0), spot + Vector3(20, 0, 0))
	friend.position = Vector3(0, 90, 0)
	friend.brain.known.clear()
	scene.crowd._told.clear()
	scene.player.heading = 90.0
	scene.player.elevation = 0.0
	await frames(100)
	check("a friend knows of an enemy whom only the player sees", friend.brain.known.has(b.number))
	# Loading: out of sight of everybody he knows of, and with little open round him.
	squad.level = "expert"
	var tried: int = 0
	var found: int = 0
	var open: int = 0
	var bare: float = 0.0
	for i: int in 60:
		var at: Vector3 = squad.nav.place(squad.nav.nearest(Vector3(squad.rng.randf_range(-20, 20), 0, squad.rng.randf_range(-8, 18))))
		_alone([b])
		_put(b, at, at + Vector3(5, 0, 0))
		b.frozen = false
		b.brain._asked_at = Vector3.INF
		if not b.brain._exposed():
			continue
		tried += 1
		var others: Array[Vector3] = []
		for k: int in 2:
			others.append(squad.nav.place(squad.nav.nearest(at + Vector3(squad.rng.randf_range(-16, 16), 0, squad.rng.randf_range(-16, 16)))))
			b.brain._suspect(others[k], 0.8)
		b.brain._spot = others[0]
		b.brain.rounds = 3
		if b.brain._load_safely(others[0]):
			found += 1
			var goal: Vector3 = b.brain._way[-1]
			open += b.brain._in_view_of(b.brain._threats(), goal, 0.95)
			bare += squad.nav.openness(goal)
	check("to load they go where neither of two enemies sees them: %d ways of %d in the open, %d times still in view, openness %.1f of 9" % [found, tried, open, bare / maxi(found, 1)], tried > 25 and found > tried * 0.6 and open <= found * 0.15 and bare / maxi(found, 1) < 4.5)
	# Behind a wall he does not stare at the wall, but where the other one would come round.
	var ahead: Array[float] = []
	for i: int in 80:
		var at: Vector3 = squad.nav.place(squad.nav.nearest(Vector3(squad.rng.randf_range(-20, 20), 0, squad.rng.randf_range(-8, 18))))
		_alone([b])
		_put(b, at, at + Vector3(5, 0, 0))
		b.brain._suspect(at + Vector3(squad.rng.randf_range(-14, 14), 0, squad.rng.randf_range(-14, 14)), 0.9)
		b.brain._spot = b.brain.rumours[0]["at"]
		b.brain._way = []
		b.brain._do(Bot.Doing.COVER, 9.0)
		b.brain._guard_until = -9.0
		if _clear(at + Vector3.UP * 0.0, b.brain._spot, 1.62) or b.brain._way_in() == INF:
			continue
		if range(16).all(func(k: int) -> bool: return b.brain._ground_that_way(TAU * k / 16.0) < 3.0):
			continue   # shut in on all sides
		var way: Vector3 = Vector3(sin(b.brain._guard_way), 0, cos(b.brain._guard_way))
		var hit: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.brain.eyes(), b.brain.eyes() + way * 30.0))
		ahead.append(30.0 if hit.is_empty() else b.brain.eyes().distance_to(hit["position"]))
	ahead.sort()
	check("with a wall before him he watches the open way round it (%d cases, %.1f m free at least, %.1f in the middle)" % [ahead.size(), ahead[0], ahead[ahead.size() / 2]], ahead.size() > 6 and ahead[1] > 2.5 and ahead[ahead.size() / 2] > 5.0)
	# One plan after the other: two places of the same worth, and he does not run to and fro.
	_alone([b])
	_player(Vector3(0, -40, 0))
	scene.away = 0.1
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.brain._suspect(spot + Vector3(9, 0, 0), 0.7)
	b.brain._suspect(spot + Vector3(-9, 0, 0), 0.7)
	var turns: int = 0
	var last: Vector3 = Vector3.INF
	for i: int in 200:
		for r: Dictionary in b.brain.rumours:
			r["sure"] = 0.7 + squad.rng.randf_range(-0.08, 0.08)
		b.brain._choose()
		turns += 1 if last.is_finite() and last.distance_to(b.brain._spot) > 5.0 else 0
		last = b.brain._spot
	check("between two places of the same worth he makes up his mind once (%d changes)" % turns, turns == 0)
	b.brain.rumours.clear()
	# The quick shot of the pump from Normal on, the one of the bolt only for a good hand.
	var share: Dictionary = {}
	for id: String in ["bulkhead", "heron"]:
		b.brain.data = Items.weapon(id)
		for level: String in ["easy", "normal", "hard", "expert", "legend"]:
			squad.level = level
			share.get_or_add(id, []).append(snappedf(b.brain.quick_share(), 0.01))
	check("quick shots: shotgun %s, sniper %s" % [share["bulkhead"], share["heron"]], share["bulkhead"][0] < 0.05 and share["bulkhead"][1] > 0.12 and share["bulkhead"][2] > 0.45 and share["bulkhead"][4] > 0.9 and share["heron"][1] == 0.0 and share["heron"][4] > 0.9)
	# The jump with the shotgun.
	squad.level = "legend"
	b.brain.fixed = "bulkhead"
	_alone([b])
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.velocity = Vector3(4, 0, 0)
	var times: int = 0
	for i: int in 60:
		b.brain._leap_asked = -9.0
		b.brain._ran_at = b.brain._clock
		b._rise = 0.0
		b.brain._maybe_leap(7.0)
		times += 100 if b._rise > 0.0 else 0
		b.brain._maybe_leap(3.5)
		times += 1 if b._rise > 0.0 else 0
	b._rise = 0.0
	b.leap()
	var high: float = 0.0
	var length: int = 0
	for i: int in 90:
		await physics_frame
		high = maxf(high, b.air)
		length += 1 if b.air > 0.0 else 0
	check("a legend with a shotgun jumps in the last metres (%d of 60), as high and as long as the player can (%.2f m, %.2f s)" % [times, high, length / 60.0], times > 15 and times < 50 and absf(high - 0.84) < 0.06 and absf(length / 60.0 - 0.66) < 0.06 and b.air == 0.0 and absf(b.position.y) < 0.02)
	b.brain.fixed = ""
	# The death of a mate is answered.
	var foe: PracticeTarget = friend
	var mates: Array[PracticeTarget] = []
	for t: PracticeTarget in scene.targets:
		if t.team == b.team:
			mates.append(t)
	_alone(mates)
	_player(Vector3(0, -40, 0))
	scene.away = 0.1
	foe.position = spot + Vector3(14, 0, 0)
	for i: int in mates.size():
		_put(mates[i], spot + Vector3(-1.2 * i, 0, 0), spot + Vector3(-9, 0, 0))
		mates[i].frozen = false
		if mates[i].brain.main == "heron":
			mates[i].brain.fixed = "ironhorn"
			mates[i].brain._arm()
			mates[i].brain.fixed = ""
	var before: int = squad.trades
	squad.gone(mates[0].number, foe.number, "ironhorn")
	var after: int = mates.slice(1).filter(func(t: PracticeTarget) -> bool: return t.brain.known.has(foe.number) and t.brain.doing == Bot.Doing.HUNT).size()
	check("when a mate falls the two nearest go for the one who did it (%d)" % after, squad.trades - before >= 1 and after >= 1 and after <= 2)
	squad.level = "normal"
	_alone([])
	scene.respawn()
