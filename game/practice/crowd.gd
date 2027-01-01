class_name Crowd
extends RefCounted
## Everybody else on the map: who they are, that nobody walks through anybody, and whom they look at.

const BODY: float = 0.68   # closest distance between the middles of two people
## What kind of person each of them is. What they carry they choose themselves (Bot._choose_main).
const KINDS: Array[String] = ["flanker", "marksman", "support", "rusher", "anchor", "support", "marksman", "flanker", "rusher"]
const NAMES: Array[String] = ["Marlow", "Pike_22", "Old Bram", "Juniper", "Dax", "Sable_Jo", "Wren", "Halyard", "Tamsin", "Corrie"]

var scene: Practice
var _gazer: int = 0
var _look: int = 0              # which friend looks for which enemy in this frame
var _turn: int = 0
var _mine: int = 0              # and which enemy the player is asked about
var _told: Dictionary = {}       # enemy -> when the player last gave him away to his friends
const SPOTTED: float = 1.6      # seconds an enemy stays on the small map after he was seen or has fired
var _waited: Dictionary = {}    # time not yet given to someone out of sight
var every_frame: bool = false   # tests measure feet in each frame

func _init(practice: Practice) -> void:
	scene = practice

## Nobody walks through anybody. Those who meet step aside; whoever comes from behind slows down.
func keep_apart(delta: float) -> void:
	for t: PracticeTarget in scene.targets:
		t.hold_back = move_toward(t.hold_back, 1.0, delta * 2.0)
	for i: int in scene.targets.size():
		var a: PracticeTarget = scene.targets[i]
		if a.down >= 0.0:
			continue
		for j: int in range(i + 1, scene.targets.size()):
			var b: PracticeTarget = scene.targets[j]
			if b.down >= 0.0:
				continue
			var gap: Vector3 = b.position - a.position
			gap.y = 0.0
			var far: float = gap.length()
			if far > 2.4 or absf(a.position.y - b.position.y) > 1.5:
				continue
			var way: Vector3 = gap / far if far > 0.01 else Vector3.RIGHT
			var fa: Vector3 = a.global_basis.z
			var fb: Vector3 = b.global_basis.z
			if a.fights and b.fights:
				pass   # they go round each other by themselves
			elif fa.dot(fb) > 0.3:
				# Same direction: the one behind waits a little.
				var behind: PracticeTarget = a if fa.dot(way) > 0.0 else b
				behind.hold_back = minf(behind.hold_back, smoothstep(0.75, 1.9, far))
			elif far < 2.2 and fa.dot(way) > 0.2:
				# Face to face: both keep to their right.
				a.sidestep(fa.cross(Vector3.UP).normalized(), delta * 1.6)
				b.sidestep(fb.cross(Vector3.UP).normalized(), delta * 1.6)
			if far < BODY:
				var push: Vector3 = way * (BODY - far) * 0.5
				var moved: float = a.shove(-push)
				b.shove(way * (BODY - far - moved))
	for t: PracticeTarget in scene.targets:
		if t.down >= 0.0 or scene.away >= 0.0 or absf(t.position.y - scene.player.position.y) > 1.6:
			continue
		var gap: Vector3 = t.position - scene.player.position
		gap.y = 0.0
		if not t.frozen and t.stunned <= 0.0 and not t.fights:
			t.go_round(scene.player.position, delta)
		if gap.length() < BODY and gap.length() > 0.01:
			t.shove(gap.normalized() * (BODY - gap.length()))

func in_picture(at: Vector3) -> bool:
	return at.distance_to(scene.camera.global_position) < 4.0 or scene.camera.is_position_in_frustum(at + Vector3.UP * 1.7) or scene.camera.is_position_in_frustum(at + Vector3.UP * 0.3)

## What the eyes of one person after the other are drawn to: an enemy in front of them, else the player when he is close, else nothing special.
func _choose_looks() -> void:
	_gazer = (_gazer + 1) % scene.targets.size()
	var who: PracticeTarget = scene.targets[_gazer]
	if who.down >= 0.0 or not who.eyes:
		return
	var here: Vector3 = who.global_position + Vector3.UP * 1.65
	var best: float = 16.0
	var point: Vector3 = Vector3.INF
	for other: PracticeTarget in scene.targets:
		var far: float = other.global_position.distance_to(who.global_position) * (1.0 if other.team != who.team else 2.4)
		if other != who and other.down < 0.0 and far < best and _ahead_of(who, other.global_position):
			best = far
			point = other.global_position + Vector3.UP * 1.6
	if scene.away < 0.0 and scene.camera.global_position.distance_to(here) * (1.0 if who.team != scene.weapons.team else 1.6) < best and _ahead_of(who, scene.camera.global_position):
		point = scene.camera.global_position
	if point.is_finite() and not scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(here, point)).is_empty():
		point = Vector3.INF
	who.look_at_point = point

func _ahead_of(who: PracticeTarget, at: Vector3) -> bool:
	var to: Vector3 = at - who.global_position
	return Vector3(to.x, 0.0, to.z).normalized().dot(who.global_basis.z) > 0.25

## What the player sees himself, anywhere in the picture. One enemy is checked in each frame.
func _own_eyes() -> void:
	_mine = (_mine + 1) % scene.targets.size()
	var foe: PracticeTarget = scene.targets[_mine]
	if foe.team == scene.weapons.team or foe.down >= 0.0 or scene.away >= 0.0 or scene.ghost.state != Ghost.OFF:
		return
	var from: Vector3 = scene.camera.global_position
	for high: float in [1.3, 1.6]:
		var at: Vector3 = foe.global_position + Vector3.UP * high
		if scene.camera.is_position_in_frustum(at) and scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(from, at)).is_empty() and scene.effects.smoke_between(from, at) < 0.5:
			foe.seen = maxf(foe.seen, SPOTTED)
			if scene.squad.clock - float(_told.get(foe.number, -9.0)) > SPOTTED:
				_told[foe.number] = scene.squad.clock
				scene.squad.share(scene.weapons.team, foe.number, foe.global_position)
			return

## Friends look around. One pair is checked in each frame, so each friend knows after a third of a second at most.
func watch() -> void:
	_choose_looks()
	_own_eyes()
	_look = (_look + 1) % (scene.targets.size() * scene.targets.size())
	var who: PracticeTarget = scene.targets[_look / scene.targets.size()]
	var foe: PracticeTarget = scene.targets[_look % scene.targets.size()]
	if who.team == scene.weapons.team and foe.team != scene.weapons.team and (who.brain.sees(foe.number) if who.fights and who.down < 0.0 else who.sees_person(foe)) and scene.effects.smoke_between(who.global_position + Vector3.UP * 1.6, foe.global_position + Vector3.UP * 1.3) < 0.5:
		foe.seen = maxf(foe.seen, SPOTTED)

func gather() -> void:
	var lanes: Array = scene.map.paths.keys()
	# Up to five against the player and up to four friends.
	var foes: int = scene.rules.sizes().x
	var friends: int = scene.rules.sizes().y
	for i: int in 9:
		if (i < 5 and i >= foes) or (i >= 5 and i - 5 >= friends):
			continue
		var t: PracticeTarget = PracticeTarget.new()
		t.map = scene.map
		scene.add_child(t)
		var line: PackedVector3Array = scene.map.paths[lanes[i % 3]]
		t.nickname = NAMES[i]
		# As fast as the player with the same gun. Every fourth one goes quietly, as with Shift.
		var side: String = People.side if i >= 5 else ("ember" if People.side == "reef" else "reef")
		t.pace = Player.WALK if i % 4 == 3 else Player.RUN
		var who: String = People.cast(side)[i % People.cast(side).size()]
		t.character = who
		t.setup(People.model(who), line, (0.14 + 0.085 * i) * line.size(), 1.0 if i % 2 == 0 else -1.0, People.ALL[who]["folder"])
		t.position = t.point_at(t.progress)
		t.prepare(side)
		t.add_distant(People.model(who, true))
		t.voice = 0.92 + 0.035 * (i % 5)
		t.number = scene.score.add(t.nickname, t.team)
		scene.squad.add(t, KINDS[i])
		scene.ears.listen_to(t)
		t.gun_dropped.connect(func(place: Transform3D, speed: Vector3) -> void:
			# Whatever is in the hands, the big gun is what stays behind.
			var id: String = t.brain.main if t.fights else t.weapon_id
			var left: Array = t.brain.left_in(id)
			var full: int = int(Items.weapon(id)["magazine"])
			# The model of the character points its gun along the arm; on the ground only the place matters.
			scene.drops.put_down(id, left[0] if t.fights else randi_range(full / 3, full), left[1] if t.fights else full, Transform3D(Basis.looking_at(t.global_basis.z, Vector3.UP), place * t.gun.get_aabb().get_center()), speed))
		t.harmed.connect(func(who: PracticeTarget, amount: float) -> void:
			scene.score.harm(who.last_by, who.number, amount)
			if who.fights:
				scene.radio.hurt(who.number, who.health - amount, who.last_by))
		t.went_down.connect(func(who: PracticeTarget, head: bool) -> void:
			if who.last_by == scene.me:
				var gun: Dictionary = Items.weapon(who.last_with)
				scene._my_kills.append({"victim": who.number, "head": head, "with": who.last_with, "far": who.global_position.distance_to(scene.player.global_position), "row": scene.score.people[who.number]["row"],
					"last": gun.has("rpm") and scene.weapons.current == who.last_with and int(scene.weapons.ammo[who.last_with]) == 0})
			elif who.last_by >= 0:
				scene.radio.say(who.last_by, "kill", "", 0.55)
			scene.score.down(who.last_by, who.number, head)
			scene.squad.gone(who.number, who.last_by, who.last_with)
			scene.hud.add_feed(who.last_by, who.last_with, head, who.number))
		scene.targets.append(t)
