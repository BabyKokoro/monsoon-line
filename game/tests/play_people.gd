extends "res://tests/play_walk.gd"
## Tests of bodies: how they walk, look, fall and come back. Run by play_test.gd.

## Someone who goes down must lie flat on the ground, let go of the gun, and get up again.
func _bodies(t: PracticeTarget) -> void:
	seed(2026)   # eight falls are few: without this, now and then they happened to look alike
	var worst: float = 0.0
	var which: String = ""
	var sunk: float = 9.0
	var dropped: bool = true
	var heads: Array[Vector3] = []
	var stretch: float = 0.0
	for i: int in 8:
		while t.down >= 0.0:
			await physics_frame
		_open_line(t, 25.0)
		t.face(i * PI / 4.0)
		await frames(2)
		t.hurt(500.0, false, Vector3(1, 0, 0.3).normalized())
		await frames(130)
		for bone: String in ["head", "spine_02", "thigh_l", "thigh_r", "hand_l", "hand_r", "calf_l", "calf_r"]:
			var y: float = t.skeleton.to_global(t.skeleton.get_bone_global_pose(t.skeleton.find_bone(bone)).origin).y - t._ground
			sunk = minf(sunk, y)
			# A bent knee may stay up, nothing else.
			if not bone.begins_with("calf") and y > worst:
				worst = y
				which = bone
		var left: Pickup = scene.drops.guns[-1] if not scene.drops.guns.is_empty() else null
		dropped = dropped and left != null and left.id == "ironhorn" and left.resting and left.global_position.distance_to(t.global_position) < 4.0 and absf(left.global_position.y - t._ground) < 0.12 and not t.gun.visible
		heads.append(t.skeleton.to_global(t.skeleton.get_bone_global_pose(t.skeleton.find_bone("head")).origin) - t.global_position)
		for limb: Array in [["thigh_l", "calf_l"], ["calf_r", "foot_r"], ["upperarm_l", "lowerarm_l"]]:
			var a: int = t.skeleton.find_bone(limb[0])
			var b: int = t.skeleton.find_bone(limb[1])
			stretch = maxf(stretch, absf(t._doll.at[Ragdoll.BONES.find(limb[0])].distance_to(t._doll.at[Ragdoll.BONES.find(limb[1])]) - t.skeleton.get_bone_global_rest(a).origin.distance_to(t.skeleton.get_bone_global_rest(b).origin)))
	check("fallen bodies lie flat (highest %.2f m: %s, lowest %.2f m)" % [worst, which, sunk], worst < 0.42 and sunk > -0.06)
	check("the gun leaves the hand and lands on the ground", dropped)
	var apart: float = 0.0
	for a: Vector3 in heads:
		for b: Vector3 in heads:
			apart = maxf(apart, a.distance_to(b))
	check("no two falls are the same (heads up to %.2f m apart), and limbs keep their length (%.3f m off)" % [apart, stretch], apart > 0.5 and stretch < 0.04)
	while t.down >= 0.0:
		await physics_frame
	check("the gun is back in the hand afterwards", t.gun.visible and t.gun.get_parent() is BoneAttachment3D)

## Going down: the camera leaves the head, the body falls away from the harm, and the panel says who did it.
func _going_down() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var hud: Hud = scene.hud
	var foe: PracticeTarget = scene.targets[1]
	var falls: Array[String] = []
	var ways: Array[bool] = []
	var free: bool = true
	var seen: bool = true
	for c: Array in [["ironhorn", Vector3(9, 1.5, 0), false], ["heron", Vector3(-12, 1.6, 0), true], ["squall", Vector3(0, 0.1, 1.2), false], ["kelp_knife", Vector3(0, 1.3, -0.9), false]]:
		scene.respawn()
		scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
		p.global_position = Vector3(-17.0, 0.05, -4.6)
		p.heading = 88.0   # a life begins with any direction
		await frames(20)
		var start: Vector3 = p.global_position
		scene.hurt_player(30.0, false, start + Vector3(5, 1, 5), scene.targets[2].number, "swiftlet")
		scene.hurt_player(150.0, false, start + c[1], scene.me if c[0] == "squall" else foe.number, c[0], c[2])
		for i: int in 110:
			await process_frame
			var eye: Vector3 = scene.camera.global_position
			free = free and scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(scene.death._focus + Vector3.UP * 0.35, eye)).is_empty()
		var chest: Vector3 = scene.death.body._doll.at[Ragdoll.CHEST]
		seen = seen and scene.camera.is_position_in_frustum(chest) and scene.camera.global_position.distance_to(chest) > 1.2
		var moved: Vector3 = chest - start
		var from: Vector3 = c[1]
		ways.append(Vector3(moved.x, 0, moved.z).dot(Vector3(from.x, 0, from.z).normalized()) < 0.05 and moved.y < 0.7)
		falls.append("%s %.2f m" % [c[0], Vector2(moved.x, moved.z).length()])
	check("the body falls away from what hit it (%s)" % ", ".join(falls), ways == [true, true, true, true])
	check("the camera sees the body and is never inside a wall", seen and free and not w.visible)
	check("the panel names the killer, the weapon and all damage", hud.fallen["by"] == foe.number and hud.fallen["with"] == "kelp_knife" and scene.taken.size() == 2 and scene.taken[0]["amount"] == 70.0 and scene.taken[1]["amount"] == 30.0 and scene.taken[1]["with"] == "swiftlet")
	# T while waiting: only what was confirmed is in the hands after five seconds.
	var before: String = Loadout.chosen["main"]
	scene.open_inventory()
	Loadout.step(0, 1)
	var picked: String = Loadout.chosen["main"]
	scene.inventory.accept()
	check("a choice while down waits for the new life", scene.away >= 0.0 and w.locked and not scene.inventory.visible)
	scene.open_inventory()
	Loadout.step(0, 1)
	var waited: float = scene.away
	for i: int in 400:
		if scene.away >= 0.0:
			waited = scene.away
			await process_frame
	check("the next life comes after five seconds (%.2f), closes the inventory and keeps only what was confirmed" % waited, absf(waited - 5.0) < 0.05 and not scene.inventory.visible and Loadout.chosen["main"] == picked and w.carried[0] == picked)
	check("the view is back in the head", not scene.death.on and w.visible and scene.taken.is_empty() and hud.fallen.is_empty() and scene.camera.global_position.distance_to(p.global_position + Vector3.UP * p.eye) < 0.2)
	while Loadout.chosen["main"] != before:
		Loadout.step(0, 1)
	Loadout.store()

## A grenade does not hurt friends, but it shakes them. A flash blinds them like everybody else. Far people are drawn from the light copy.
func _friends_and_blasts() -> void:
	var friend: PracticeTarget = scene.targets[5]
	var foe: PracticeTarget = scene.targets[0]
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.stunned = 0.0
		if t.down >= 0.0:
			t._stand_up()
		t.position = Vector3(0, 400.0 + t.number * 4.0, 0)
	_open_line(foe, 12.0)
	friend.position = foe.position + Vector3(-2.0, 0, 0)
	friend.health = 100.0
	friend.shaken = 0.0
	foe.health = 100.0
	scene.player.global_position = Vector3(-26, 0.1, 4.0)
	await frames(3)
	var g: Thrown = Thrown.new()
	scene.add_child(g)
	g.setup("squall", scene.weapons.item_look("squall"), foe.position + Vector3(-1.0, 0.3, 0), Vector3.ZERO)
	scene.blasts.go_off(g)
	check("a grenade between a friend and an enemy hurts only the enemy, and shakes the friend (%.0f, %.0f)" % [friend.health, foe.health], friend.health == 100.0 and foe.health < 60.0 and friend.shaken > 0.5)
	if foe.down >= 0.0:
		foe._stand_up()
		_open_line(foe, 12.0)
	friend.position = foe.position + Vector3(-2.0, 0, 0)
	await frames(3)
	g = Thrown.new()
	scene.add_child(g)
	g.setup("whiteout", scene.weapons.item_look("whiteout"), foe.position + Vector3(-1.0, 0.6, 0), Vector3.ZERO)
	scene.blasts.go_off(g)
	check("a flash blinds friends as well", friend.stunned > 1.0 and foe.stunned > 1.0)
	friend.show_for(20.0)
	var far: bool = friend._distant.visible and not friend._close.visible
	friend.show_for(6.0)
	check("people far away are drawn from the light copy", far and friend._close.visible and not friend._distant.visible and friend._distant.mesh.surface_get_array_len(0) * 3 < friend._close.mesh.surface_get_array_len(0))

## Nobody overlaps, and planted feet do not slide.
func _people() -> void:
	scene.crowd.every_frame = true   # feet are measured in each frame, also of people outside the picture
	PerfWalker.easy_from = 999.0   # and as they are drawn close by; far away the legs move in every second frame
	for t: PracticeTarget in scene.targets:
		t.frozen = false
		t.health = 100.0
		t.position = t.point_at(t.progress)
	scene.player.global_position = scene.map.paths["yard"][20] + Vector3.UP * 0.05
	var closest: float = 9.0
	var slides: Array[float] = []
	var last: Dictionary = {}
	await frames(120)
	for i: int in 1500:
		await process_frame
		for a: int in scene.targets.size():
			var t: PracticeTarget = scene.targets[a]
			var to_player: Vector3 = t.position - scene.player.position
			closest = minf(closest, Vector2(to_player.x, to_player.z).length())
			for b: int in range(a + 1, scene.targets.size()):
				var gap: Vector3 = t.position - scene.targets[b].position
				closest = minf(closest, Vector2(gap.x, gap.z).length())
		for w: PracticeTarget in scene.targets:   # all of them: one alone may just have much dodging to do
			for s: String in ["_l", "_r"]:
				var u: float = fposmod(w._phase + (0.0 if s == "_l" else 0.5), 1.0)
				var f: Vector3 = w.skeleton.to_global(w.skeleton.get_bone_global_pose(w.skeleton.find_bone("ball" + s)).origin)
				var key: String = str(w.number) + s
				if last.has(key) and u > 0.10 and u < PerfWalker.planted(w._v) - 0.02 and last[key][1] < u and last[key][1] > 0.09:
					slides.append(Vector2(f.x - last[key][0].x, f.z - last[key][0].z).length() * 60.0)
				last[key] = [f, u]
	check("nobody walks into anybody in 25 s (closest %.2f m)" % closest, closest > 0.58)
	slides.sort()
	var usual: float = slides[slides.size() / 2]
	PerfWalker.easy_from = PerfWalker.FULL
	# Bots run as fast as the player since December 2026 (3 m/s before), so the limit is a share of the speed: 23 percent, as it was.
	var pace: float = scene.targets[1].speed
	var ninth: float = slides[int(slides.size() * 0.9)]
	check("a planted foot stays put (usually %.2f m/s, 90%% below %.2f m/s, body %.1f m/s)" % [usual, ninth, pace], usual < 0.15 and ninth < pace * 0.23)

## The walk itself: no limp, no jerk, no legs that touch. Straight ahead, and for a body that steps back or to the side.
func _gait() -> void:
	scene.crowd.every_frame = true
	PerfWalker.easy_from = 999.0
	var paces: Array[float] = []
	var all: int = 0
	var leaps: int = 0
	for t: PracticeTarget in scene.targets:
		t.frozen = false
		t.position = t.point_at(t.progress)
	await frames(120)
	var before: Dictionary = {}
	for i: int in 900:
		await process_frame
		for t: PracticeTarget in scene.targets:
			if before.has(t.nickname):
				all += 1
				leaps += 1 if Vector2(t.position.x - before[t.nickname].x, t.position.z - before[t.nickname].z).length() * 60.0 > t.speed * 1.3 else 0
			if before.has(t.nickname) and t.hold_back > 0.99 and t.aside.length() < 0.02 and t._round == 0.0:
				paces.append(Vector2(t.position.x - before[t.nickname].x, t.position.z - before[t.nickname].z).length() * 60.0 / t.speed)
			before[t.nickname] = t.position
	paces.sort()
	var low: float = paces[paces.size() / 20]
	var high: float = paces[paces.size() * 19 / 20]
	check("the pace is even, also on slanted pieces of the way (%.2f to %.2f of what it should be)" % [low, high], low > 0.85 and high < 1.12)
	check("nobody leaps ahead (%d of %d pictures)" % [leaps, all], leaps < all / 200)
	for t: PracticeTarget in scene.targets:
		t.frozen = true
	var who: PracticeTarget = scene.targets[0]
	who.process_mode = Node.PROCESS_MODE_DISABLED
	scene.targets.erase(who)   # moved by hand from here on
	for way: Array in [["ahead", 0.0, 2.65, "tern"], ["ahead with a rifle", 0.0, 2.65], ["ahead, slowly", 0.0, 1.3], ["ahead, running", 0.0, 5.4], ["to the left", 90.0, 2.65], ["to the right", -90.0, 2.65], ["ahead and to the side", 45.0, 2.65], ["back", 180.0, 2.65], ["back and to the side", -135.0, 2.65], ["to the left with a rifle, running", 90.0, 4.0], ["to the right, running", -90.0, 4.32], ["ahead and to the side, running", 45.0, 4.5], ["back, running", 180.0, 4.8]]:
		who.global_position = Vector3(0, 0, 60)
		who.rotation.y = 0.0
		who._phase = 0.0
		who.hold(way[3] if way.size() > 3 else "ironhorn")   # a long gun turns the chest away from the feet, which is harder on the legs
		who.arms._turn = Shoulder.turned(who.weapon_id, 1.0)
		# Seen from where he points his gun.
		var go: Vector3 = Basis(Vector3.UP, deg_to_rad(way[1]) + who.gun_turn()) * Vector3.BACK * float(way[2]) / 60.0
		var at: Dictionary = {}
		var speed: Dictionary = {}
		var closest: float = 9.0
		var jerk: float = 0.0
		var slide: float = 0.0
		var longest: float = 0.0
		var turns: int = 0
		var hip: float = 0.0
		var hip_speed: float = 0.0
		var cycles: float = 0.0
		var high_of: Dictionary = {"_l": 0.0, "_r": 0.0}
		for i: int in 300:
			var last_phase: float = who._phase
			who.position += go
			who.stride(go, 1.0 / 60.0)
			if i < 60:
				at.clear()
				continue
			cycles += fposmod(who._phase - last_phase, 1.0)
			var bones: Skeleton3D = who.skeleton
			var foot: Dictionary = {}
			for s: String in ["_l", "_r"]:
				var ankle: Vector3 = bones.to_global(bones.get_bone_global_pose(bones.find_bone("foot" + s)).origin)
				var ball: Vector3 = bones.to_global(bones.get_bone_global_pose(bones.find_bone("ball" + s)).origin)
				var top: Vector3 = bones.to_global(bones.get_bone_global_pose(bones.find_bone("thigh" + s)).origin)
				foot[s] = ankle
				high_of[s] = maxf(high_of[s], ankle.y)
				longest = maxf(longest, ankle.distance_to(top) / (who._bone_length["thigh" + s] + who._bone_length["calf" + s]))
				var u: float = fposmod(who._phase + (0.0 if s == "_l" else 0.5), 1.0)
				if at.has(s):
					var now: Vector3 = ankle - at[s][0]
					if speed.has(s):
						jerk = maxf(jerk, now.distance_to(speed[s]))
					speed[s] = now
					if u > 0.08 and u < PerfWalker.planted(who._v) - 0.03:
						slide = maxf(slide, Vector2(ball.x - at[s][1].x, ball.z - at[s][1].z).length() * 60.0)
				at[s] = [ankle, ball]
			closest = minf(closest, Vector2(foot["_l"].x - foot["_r"].x, foot["_l"].z - foot["_r"].z).length() if absf(way[1]) > 1.0 and absf(way[1]) < 179.0 else (Basis(Vector3.UP, -who.gun_turn()) * (foot["_l"] - foot["_r"])).x)   # seen from the way he walks
			var rises: float = who.body.position.y - hip
			if signf(rises) != signf(hip_speed) and absf(rises) > 0.0002:
				turns += 1
				hip_speed = rises
			hip = who.body.position.y
		var beats: float = turns / cycles
		var limp: float = absf(high_of["_l"] - high_of["_r"])
		check("walking %s: feet %.0f cm apart or more, hips turn %.1f times a cycle, planted foot slides %.2f m/s, legs reach %.3f, both feet lift alike (%.1f cm), no jerk (%.1f cm)" % [way[0], closest * 100.0, beats, slide, longest, limp * 100.0, jerk * 100.0], closest > 0.14 and beats < 4.6 and slide < 0.25 and longest < 0.9995 and limp < 0.012 and jerk < 0.012 + 0.012 * float(way[2]))
	who.process_mode = Node.PROCESS_MODE_INHERIT
	scene.targets.push_front(who)
	PerfWalker.easy_from = PerfWalker.FULL

func _next_life() -> void:
	var w: Weapons = scene.weapons
	var kept: Dictionary = Loadout.chosen.duplicate()
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	var before: String = w.carried[0]
	scene.open_inventory()
	check("no shots while the inventory is open", w.locked)
	Loadout.step(0, 1)
	check("the inventory has one button", scene.inventory.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.contains("Confirm") or b.text.contains("life") or b.text.contains("now")).size() == 1)
	scene.inventory.cancel()
	check("closing without Enter drops the choice", not scene.inventory.visible and Loadout.chosen["main"] == before and w.carried[0] == before)
	# In a match the choice waits, and says so.
	scene.rules.swap_when = "life"
	scene.open_inventory()
	Loadout.step(0, 1)
	scene.inventory.accept()
	check("in a match Enter keeps the choice for the next life", w.carried[0] == before and Loadout.chosen["main"] != before and scene.hud._word.contains("next life"))
	scene.hurt_player(500.0)
	await frames(30)
	check("the player can go down", scene.away >= 0.0)
	await frames(300)   # five seconds since the seventh play test, three before
	check("and comes back with the new weapon and full health", scene.away < 0.0 and scene.health == 100.0 and w.carried[0] == Loadout.chosen["main"] and w.carried[0] != before)
	scene.rules.swap_when = "now"
	# In training Enter puts the choice into the hands at once, where the player stands.
	var stood: Vector3 = scene.player.global_position
	before = w.carried[0]
	scene.open_inventory()
	Loadout.step(0, 1)
	var enter: InputEventKey = InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	scene.inventory._input(enter)
	await frames(2)
	check("Enter takes the chosen weapons at once", not scene.inventory.visible and not w.locked and w.carried[0] == Loadout.chosen["main"] and w.carried[0] != before and w.current == w.carried[0] and scene.player.global_position.distance_to(stood) < 0.2)
	while Loadout.chosen["main"] != kept["main"]:
		Loadout.step(0, 1)
	await _near_blast()

## An explosion shakes the view, less from further away. A flash brings the arm up, and it goes down again.
func _near_blast() -> void:
	var w: Weapons = scene.weapons
	var p: Player = scene.player
	var most: Array[float] = []
	for far: float in [4.5, 14.0, 40.0]:
		var g: Thrown = Thrown.new()
		scene.add_child(g)
		g.setup("squall", w.item_look("squall"), p.global_position + Vector3(0, 0.1, far), Vector3.ZERO)
		g.set_physics_process(false)
		scene.blasts.go_off(g)
		var top: float = 0.0
		var plain: Basis = Basis(Vector3.UP, -deg_to_rad(w.aim_heading())) * Basis(Vector3.RIGHT, deg_to_rad(w.aim_elevation()))
		for i: int in 100:
			await process_frame
			top = maxf(top, rad_to_deg(plain.get_rotation_quaternion().angle_to(scene.camera.global_basis.get_rotation_quaternion())))
		most.append(top)
	check("a grenade shakes the view: %.1f degrees at 4.5 m, %.1f at 14 m, %.1f at 40 m" % most, most[0] > 2.0 and most[0] > most[1] and most[1] > 0.2 and most[2] < 0.05)
	check("and it is still again after it", w.shake == Vector3.ZERO)
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	await frames(60)
	var foe: PracticeTarget = scene.targets[0]
	foe.frozen = true
	foe.position = Vector3(-10, 0, 8)
	foe.stun(1.5)
	await frames(30)
	var eyes: float = foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("hand_l")).origin.distance_to(foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")).origin)
	check("others hold an arm before their eyes in a flash (hand %.2f m from the head)" % eyes, eyes < 0.36)
	await _over_the_edge()

## Living eyes, the shock of a blast, and the viewer that takes a fighter apart.
func _living_people() -> void:
	var foe: PracticeTarget = scene.targets.filter(func(t: PracticeTarget) -> bool: return t.character == "wei_zhentao")[0]   # the first characters have no living eyes yet
	foe._stand_up()
	foe.frozen = true
	_open_line(foe, 6.0)
	scene.player.heading = 90.0
	foe.face(-PI * 0.5)
	foe.show_for(5.0)
	foe.look_at_point = Vector3.INF
	var blinks: int = 0
	var shut: bool = false
	for i: int in 900:
		await process_frame
		if foe.gaze.closed > 0.8 and not shut:
			blinks += 1
		shut = foe.gaze.closed > 0.8
	check("someone blinks %d times in fifteen seconds" % blinks, blinks >= 3 and blinks <= 16)
	# The eyes reach a point at the side first, then the head comes after them.
	scene.set_process(false)
	var side: Vector3 = foe.global_position + Basis(Vector3.UP, foe.rotation.y + foe.gun_turn()) * Vector3(3.0, 1.6, 3.0)
	foe.look_at_point = side
	foe.gaze.head_turn = Vector2.ZERO
	for i: int in 6:
		foe.tick(1.0 / 60.0)
	var early: Vector2 = Vector2(foe.gaze.turn.x, foe.gaze.head_turn.x)
	for i: int in 90:
		foe.tick(1.0 / 60.0)
	var eye: int = foe.skeleton.find_bone("eye_l")
	var at: Transform3D = foe.skeleton.global_transform * foe.skeleton.get_bone_global_pose(eye)
	var miss: float = rad_to_deg(at.basis.y.normalized().angle_to((side - at.origin).normalized()))
	check("eyes go first (%.0f against %.0f degrees), then the head" % [rad_to_deg(absf(early.x)), rad_to_deg(absf(early.y))], absf(early.x) > absf(early.y) * 1.3)
	check("in the end the eyes really point there (%.1f degrees off)" % miss, miss < 5.0)
	scene.set_process(true)
	foe.look_at_point = Vector3.INF
	# A blast close to a friend: he ducks, covers his face and stumbles away, without harm.
	var friend: PracticeTarget = scene.targets[6]
	foe.position = Vector3(0, -30, 0)
	friend._stand_up()
	_open_line(friend, 6.0)
	friend.frozen = true
	await frames(40)
	var before: Vector3 = friend.position
	var head: int = friend.skeleton.find_bone("head")
	await frames(10)
	var rest_head: Vector3 = (friend.skeleton.global_transform * friend.skeleton.get_bone_global_pose(head)).origin
	friend.shake(before - Vector3(3.0, 0, 0), 0.9)
	var lean: float = 0.0
	var longest: int = 0
	for i: int in 70:
		await process_frame
		var at_head: Vector3 = (friend.skeleton.global_transform * friend.skeleton.get_bone_global_pose(head)).origin
		var off: float = Vector2(at_head.x - rest_head.x, at_head.z - rest_head.z).length()
		lean = maxf(lean, off)
		if off > 0.02:
			longest = i
	check("a blast rocks a friend: the head moves %.0f cm for %.1f s" % [lean * 100.0, longest / 60.0], lean > 0.05 and lean < 0.13 and longest > 15 and longest < 50)
	check("he stays on his feet, where he was, without harm and without covering his face", friend.position.distance_to(before) < 0.03 and friend.sink == 0.0 and friend._cover == 0.0 and friend.health == 100.0)
	friend.position = Vector3(0, -30, 0)
	# The viewer.
	scene.menu.open_viewer()
	var v: ModelViewer = scene.menu.viewer
	await frames(4)
	for team: String in ["wei_zhentao", "reid_hollis"]:
		v.show_person(team)
		await frames(3)
		var total: int = 0
		for n: String in v.pieces:
			if v.pieces[n] != null:   # the body is not one node
				total += (v.pieces[n] as MeshInstance3D).mesh.surface_get_array_index_len(0)
		v._slider.value = 1.0
		await frames(90)
		var spots: Dictionary = {}
		for n: String in ["Helmet", "Uniform", "Vest", "Boots", "Trousers"]:
			spots[n] = (v.pieces[n] as Node3D).global_position
		check("%s comes apart into %d pieces" % [team, v.pieces.size()], v.pieces.size() >= 13 and total > 30000 and v._shown_spread > 0.95)
		v.show_piece("Boots")
		var seen: int = 0
		for n: String in v.pieces:
			seen += 1 if v.pieces[n] != null and (v.pieces[n] as Node3D).visible else 0
		check("%s can show one piece alone" % team, seen == 1)
		v.whole()
	v.taken_off["Goggles"] = true
	v._refresh()
	check("without goggles the eyes of the Counter Terrorist can be seen", v.who.eyes.visible)
	# Every weapon in the hands of every character, and the body under the clothes.
	v.whole()
	await frames(120)   # the pieces are still on their way back
	var wrong: Array[String] = []
	var broken: Array[String] = []
	var most: float = 0.0
	for person: String in People.open():
		v.show_person(person)
		for item: String in Weapons.ALL + [Hold.NOTHING]:
			v.hold(item)
			for i: int in 6:
				await process_frame
			var bones: Skeleton3D = v.who.skeleton
			for arm: String in ["l", "r"]:
				var bend: float = Hold.wrist_bend(bones, arm)
				most = maxf(most, bend)
				if bend > 30.0:
					broken.append("%s %s %s %.0f" % [person, item, arm, bend])
			if item == Hold.NOTHING:
				var wrist: float = bones.get_bone_global_pose(bones.find_bone("hand_l")).origin.y
				if v.held != null or wrist > 1.0:
					wrong.append("%s empty %.2f" % [person, wrist])
				continue
			var spot: Transform3D = Hold.frame(item)
			var is_at: Transform3D = v.held.global_transform
			var off: float = (v.who.global_transform * spot).origin.distance_to(is_at.origin)
			if off > 0.03:
				wrong.append("%s %s %.2f m" % [person, item, off])
	check("all characters hold all weapons where they belong %s" % [wrong], wrong.is_empty())
	check("no wrist is bent more than 30 degrees, the most is %.0f %s" % [most, broken], broken.is_empty() and most > 1.0)
	v.show_person("reid_hollis")
	check("the body stays hidden under the clothes", v._under.size() == 4 and not v._under.values().any(func(n: Node3D) -> bool: return n.visible))
	v.taken_off["Uniform"] = true
	v._refresh()
	check("without the uniform the shirt and the arms are seen", v._under["Uniform"].visible and not v._under["Trousers"].visible and not v.pieces["Uniform"].visible)
	v.show_piece("Body")
	check("the body alone, with its head", v._under["Boots"].visible and v.pieces["Head"].visible and not v.pieces["Vest"].visible)
	# The C4 is set, as the others see it.
	v.plant()
	var bent: float = 0.0
	var lowest: float = 9.0
	var bowed: float = 0.0
	var jump: float = 0.0
	var last: Vector3 = Vector3.INF
	var flat: Transform3D
	while v.planting and v.planting.time < v.planting.needs + Planting.RISE:
		await process_frame
		var bones: Skeleton3D = v.who.skeleton
		for arm: String in ["l", "r"]:
			bent = maxf(bent, Hold.wrist_bend(bones, arm))
		var hand: Vector3 = v.who.global_transform.affine_inverse() * bones.global_transform * bones.get_bone_global_pose(bones.find_bone("hand_r")).origin
		if last.is_finite():
			jump = maxf(jump, hand.distance_to(last))
		last = hand
		var skull: Vector3 = v.who.global_transform.affine_inverse() * bones.global_transform * bones.get_bone_global_pose(bones.find_bone("head")).origin
		lowest = minf(lowest, skull.y)
		bowed = maxf(bowed, skull.z)
		flat = v.planting.case.transform
	check("in the viewer somebody kneels to set the C4 (head at %.2f m, %.2f m ahead), the wrists bend %.0f degrees at most and the hands stay on it (%.1f cm)" % [lowest, bowed, bent, v.planting.worst * 100.0], lowest < 0.95 and bowed > 0.25 and bent < 30.0 and v.planting.worst < 0.015)
	check("no hand jumps: %.1f cm in one picture at most" % (jump * 100.0), jump < 0.05)
	check("the case stands flat on the floor", absf((flat * v.planting.case.mesh.get_aabb()).position.y) < 0.01 and flat.basis.y.normalized().dot(v.planting.lies().basis.y.normalized()) > 0.9999)
	await frames(90)
	check("then the body stands with the C4 in its hands again", v.planting == null and v.holds == "c4" and v.held.visible and v.who.sink == 0.0)
	await _viewer_aims(v)
	v.closed.emit()
	check("the viewer closes", not v.visible)

## Aiming, seen from all sides.
func _viewer_aims(v: ModelViewer) -> void:
	var worst: float = 0.0
	var wrists: float = 0.0
	for gun: String in Shoulder.AIM:
		v.hold(gun)
		v.take_aim(true)
		for i: int in 70:
			await process_frame
			for side: String in ["l", "r"]:
				wrists = maxf(wrists, Hold.wrist_bend(v.who.skeleton, side))
		var sight: Vector3 = v.held.global_transform * Weapons._vec(Hold.meta(gun)["sight"])
		var along: Vector3 = (v.held.global_basis * Weapons._vec(Hold.meta(gun)["forward"])).normalized()
		var eye: Vector3 = v.who.skeleton.global_transform * v.who.skeleton.get_bone_global_pose(v.who.skeleton.find_bone("eye_r")).origin - sight
		worst = maxf(worst, (eye - along * eye.dot(along)).length())
	check("the Aim button brings the eye behind the sights of all five guns (%.1f cm off, wrists bend %.0f degrees at most)" % [worst * 100.0, wrists], worst < 0.01 and wrists <= 30.0)
	v.hold("squall")
	await frames(5)
	check("a grenade cannot be aimed, and the head is straight again", not v.aims and v.seat == 0.0 and v._aim_button.disabled and v.who.skeleton.get_bone_pose_rotation(v.who.skeleton.find_bone("neck_01")).is_equal_approx(v.who.skeleton.get_bone_rest(v.who.skeleton.find_bone("neck_01")).basis.get_rotation_quaternion()))
