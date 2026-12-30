extends SceneTree
## Drives the real player through the map and fires the real weapons.
## Run: godot --headless --fixed-fps 60 --path game -s res://tests/play_test.gd

var failed: int = 0
var scene: Practice

func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run()

func frames(n: int) -> void:
	for i: int in n:
		await physics_frame

func _run() -> void:
	scene = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await frames(5)
	scene.player.remote = true
	scene.start()
	# These tests are about the player, the map and the bodies: the others stand or follow their route. How bots fight is in bot_test.gd.
	scene.menu.enemies_shoot = false
	scene.menu.friends_shoot = false
	scene._apply_settings()
	scene.weapons.refill(Weapons.ALL)
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.has_helmet = false   # helmets have their own test
	await frames(30)
	check("player stands on the ground", scene.player.is_on_floor())
	scene.player.want_crouch = true
	await frames(30)
	var low: float = scene.player.eye
	scene.player.want_crouch = false
	await frames(30)
	check("crouching lowers the eyes, and the player stands up again", low < 1.3 and scene.player.eye > 1.6)
	# Jumping and crouching together, in both orders.
	var p: Player = scene.player
	var peaks: Array[float] = []
	for way: int in 3:
		p.want_crouch = way == 2
		await frames(40)
		var start: float = p.global_position.y
		p.want_jump = true
		await frames(4)
		p.want_jump = false
		p.want_crouch = way > 0
		var top: float = 0.0
		for i: int in 50:
			await physics_frame
			top = maxf(top, p.global_position.y - start)
		peaks.append(top)
		p.want_crouch = false
		await frames(40)
		check("feet are back on the ground after the jump (%.2f m)" % absf(p.global_position.y - start), p.is_on_floor() and absf(p.global_position.y - start) < 0.03)
	check("a jump lifts the feet %.2f m; with crouching %.2f m, or %.2f m when already low" % peaks, peaks[0] > 0.7 and peaks[1] > peaks[0] + 0.25 and peaks[2] > peaks[0] + 0.25)
	await _crouch_in_air()
	await _speeds()
	await _others_fire()
	_layout()
	for lane: String in scene.map.paths:
		var line: PackedVector3Array = scene.map.paths[lane]
		check("player can run the whole %s lane" % lane, await _follow(line, 40.0))
	check("player can climb to the loft and come down the other side", await _follow(PackedVector3Array([Vector3(-24, 0, -9.5), Vector3(-21, 0, -9.6), Vector3(-21, 0, -14.5), Vector3(-9.2, 0, -14.8), Vector3(-9.2, 0, -19.1), Vector3(-11.4, 0, -19.3), Vector3(-11.4, 0, -20.7), Vector3(-6, 0, -20.7), Vector3(-3.6, 3.2, -20.4), Vector3(-3.4, 3.2, -17.0), Vector3(3.4, 3.2, -17.0), Vector3(3.6, 3.2, -20.4), Vector3(6, 0, -20.7), Vector3(11.6, 0, -20.7)]), 40.0))
	await _shooting()
	await _fists_and_grenades()
	await _drop_and_take()
	await _glass()
	await _people()
	await _gait()
	await _next_life()
	await _screen()
	await _going_down()
	await _solid_world()
	await _friends_and_blasts()
	await _living_people()
	_signs()
	await _charge()
	await _trial()
	quit(1 if failed > 0 else 0)

## Crouching after the jump keeps the speed of the run. Only a jump out of a crouch is slow.
func _crouch_in_air() -> void:
	var p: Player = scene.player
	var line: PackedVector3Array = scene.map.paths["pier"]
	var speeds: Array[float] = []
	for low_first: bool in [false, true]:
		p.global_position = line[0] + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		var way: Vector3 = (line[1] - line[0]) * Vector3(1, 0, 1)
		p.heading = rad_to_deg(atan2(way.x, -way.z))
		p.want_crouch = low_first
		p.move = Vector2(0, -1)
		await frames(45)
		p.want_jump = true
		await frames(3)
		p.want_jump = false
		p.want_crouch = true
		await frames(18)
		speeds.append(Vector2(p.velocity.x, p.velocity.z).length())
		p.want_crouch = false
		p.move = Vector2.ZERO
		await frames(60)
	check("run, jump, crouch keeps %.1f m/s; crouch, then jump stays at %.1f m/s" % speeds, speeds[0] > Player.RUN * 0.85 and speeds[1] < Player.RUN * 0.6)

## Everybody has the same three speeds, and the weapon in the hands slows them all alike.
func _speeds() -> void:
	var p: Player = scene.player
	var got: Dictionary = {}
	for id: String in ["swiftlet", "ironhorn"]:
		scene.weapons.carried[0] = id
		scene.weapons.refill([id])
		scene.weapons.select(id, true)
		for way: Array in [["ahead", Vector2(0, -1), false, false], ["aside", Vector2(1, 0), false, false], ["back", Vector2(0, 1), false, false], ["quiet", Vector2(0, -1), true, false], ["crouched", Vector2(0, -1), false, true]]:
			p.global_position = Vector3(-26.0, 0.1, -4.0) if way[0] == "aside" else Vector3(-27.0, 0.1, -10.0 if way[0] == "back" else 6.0)
			p.velocity = Vector3.ZERO
			p.heading = 0.0
			p.want_walk = way[2]
			p.want_crouch = way[3]
			await frames(20)
			p.move = way[1]
			await frames(28)
			got[id + " " + way[0]] = Vector2(p.velocity.x, p.velocity.z).length()
			p.move = Vector2.ZERO
			p.want_walk = false
			p.want_crouch = false
			await frames(20)
	var rifle: float = Items.weapon("ironhorn")["move_speed"]
	var right: bool = true
	for id: String in ["swiftlet", "ironhorn"]:
		var by: float = 1.0 if id == "swiftlet" else rifle
		for what: Array in [["ahead", 4.8], ["aside", 4.8 * 0.9], ["back", 4.8], ["quiet", 2.4], ["crouched", 2.0]]:
			right = right and absf(got[id + " " + what[0]] - what[1] * by) < 0.05
	check("the player moves at 4.8, 2.4 and 2.0 m/s, 90 percent to the side, less with a rifle %s" % got, right)
	var same: bool = true
	for t: PracticeTarget in scene.targets:
		var by: float = Items.weapon(t.weapon_id)["move_speed"]
		same = same and (is_equal_approx(t.speed, Player.RUN * by) or is_equal_approx(t.speed, Player.WALK * by))
	check("bots have the speeds of the player", same)

## The layout that was agreed on: no crates in the east of the yard, and the row of barrels beside the winch house, not in front of its door.
func _layout() -> void:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var top: Callable = func(x: float, z: float) -> float:
		var hit: Dictionary = space.intersect_ray(Ray.make(Vector3(x, 2.4, z), Vector3(x, -0.5, z)))
		return hit["position"].y if not hit.is_empty() else -9.0
	var yard: Array = [Vector2(10.4, 3.8), Vector2(11.5, 3.8), Vector2(10.4, 2.7), Vector2(11.5, 2.7)].map(func(p: Vector2) -> float: return top.call(p.x, p.y))
	var row: Array = range(6).map(func(i: int) -> float: return top.call(-1.74, 21.55 - i * 0.595))
	var old: Array = range(6).map(func(i: int) -> float: return top.call(-16.0 + i * 0.62, 21.25))
	var door: Array = [-0.5, 0.0, 0.5].map(func(x: float) -> float: return top.call(x, 17.6))
	var low: Callable = func(y: float) -> bool: return absf(y) < 0.08
	check("the crates in the east of the yard are gone, and the barrels stand beside the winch house with its door free", yard.all(low) and old.all(low) and door.all(low) and row.all(func(y: float) -> bool: return absf(y - 0.88) < 0.06))

## What others see of a shot: the same fire, at the end of the barrel, gone at once.
func _others_fire() -> void:
	for who: PracticeTarget in [scene.targets[0], scene.targets[6]]:
		var end: Array[Vector3] = who.muzzle()
		var hand: Vector3 = who.skeleton.to_global(who.skeleton.get_bone_global_pose(who.skeleton.find_bone("hand_r")).origin)
		var straight: float = end[1].dot((end[0] - hand).normalized())
		who.show_shot(scene.effects)
		await process_frame
		await process_frame
		var burning: Array[MuzzleFire] = scene.effects.fires.filter(func(f: MuzzleFire) -> bool: return f.visible)
		var near: bool = burning.size() == 1 and (burning[0].get_child(0) as Node3D).global_position.distance_to(end[0]) < 0.12
		await frames(8)
		check("the flash of %s is at the end of the barrel, %.2f m from the hand, and gone after 8 pictures" % [who.nickname, end[0].distance_to(hand)], near and straight > 0.85 and end[0].distance_to(hand) > 0.25 and scene.effects.fires.all(func(f: MuzzleFire) -> bool: return not f.visible))

func _follow(line: PackedVector3Array, limit: float) -> bool:
	var p: Player = scene.player
	p.global_position = line[0] + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var i: int = 1
	var ticks: int = 0
	while i < line.size():
		var to: Vector3 = line[i] - p.global_position
		to.y = 0
		if to.length() < 0.5:
			i += 1
			continue
		p.heading = rad_to_deg(atan2(to.x, -to.z))
		p.move = Vector2(0, -1)
		await physics_frame
		ticks += 1
		if ticks > limit * 60.0:
			print("  stopped at ", p.global_position, " before point ", i, " ", line[i])
			p.move = Vector2.ZERO
			return false
	p.move = Vector2.ZERO
	return p.global_position.y > -0.5

func _shooting() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var line: PackedVector3Array = scene.map.paths["pier"]
	for t: PracticeTarget in scene.targets:
		t.position = Vector3(0, -30, 0)
	var t: PracticeTarget = scene.targets[0]
	for d: Array in [[25.0, "ironhorn"], [38.0, "ironhorn"], [25.0, "swiftlet"], [10.0, "tern"], [38.0, "heron"]]:
		_open_line(t, d[0])
		p.velocity = Vector3.ZERO
		w.select(d[1])
		w.want_aim = d[1] == "heron"
		await frames(80)
		w.hits = 0
		w.shots = 0
		for i: int in 12:
			t.health = 100000.0
			w.ammo[w.current] = 5
			p.heading = rad_to_deg(atan2(t.position.x - p.global_position.x, -(t.position.z - p.global_position.z)))
			p.elevation = rad_to_deg(atan2(1.25 - p.eye, d[0]))
			w.trigger = true
			await frames(2)
			w.trigger = false
			await frames(100)
		var need: int = 11 if d[1] in ["swiftlet"] else 12
		check("%s, standing at %d m, crosshair on target: %d of %d hit" % [d[1], d[0], w.hits, w.shots], w.shots == 12 and w.hits >= need)
	w.want_aim = false
	w.select("ironhorn")
	_open_line(t, 25.0)
	await frames(60)
	t.health = 100.0
	# A full magazine and the crosshair on the chest: this checks a kill, not the end of the last test.
	w.ammo["ironhorn"] = int(w.data["magazine"])
	p.heading = rad_to_deg(atan2(t.position.x - p.global_position.x, -(t.position.z - p.global_position.z)))
	p.elevation = rad_to_deg(atan2(1.15 - p.eye, 25.0))
	w.trigger = true
	var ticks: int = 0
	scene.sounds._last.erase("own_hit")
	while t.down < 0.0 and ticks < 120:
		await physics_frame
		ticks += 1
	w.trigger = false
	await frames(8)
	check("the shooter hears his rounds go into the body", scene.sounds._last.has("own_hit"))
	check("a standing burst takes the target down (%.2f s)" % (ticks / 60.0), t.down >= 0.0)
	check("recoil lifted the aim while firing", w.recoil.y > 0.2)
	await frames(90)
	check("the aim settles after firing", w.recoil.length() < 0.05)
	var before: int = w.ammo["ironhorn"]
	w.reload()
	await frames(int(float(w.data["reload"]) * 60.0) + 10)
	check("reload fills the magazine", before < int(w.data["magazine"]) and w.ammo["ironhorn"] == int(w.data["magazine"]))
	await _bodies(t)
	await _handling(w)
	await _steps(p, t)
	w.select("ironhorn")
	await frames(40)
	t.health = 100.0
	t.position = Vector3(-3.0, 0, -9.6)
	p.global_position = Vector3(-3.0, 0.05, -5.5)
	p.heading = 0.0
	p.elevation = -4.0
	w.hits = 0
	await frames(20)
	w.trigger = true
	await frames(40)
	w.trigger = false
	check("walls stop bullets", w.hits == 0)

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
		t.rotation.y = i * PI / 4.0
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
		var left: Pickup = scene._pickups[-1] if not scene._pickups.is_empty() else null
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

## Where a wrist is, as the player sees it.
func _hand(w: Weapons, side: String) -> Vector3:
	var s: Skeleton3D = w.hands.skeleton
	return ViewHands.HALF * s.get_bone_global_pose(s.find_bone("hand_" + side)).origin

## No part of a weapon may stay behind, whatever it is interrupted by.
func _parts_stay(w: Weapons) -> void:
	w.refill(Weapons.ALL)
	var worst: float = 0.0
	for id: String in Weapons.ALL.slice(0, 5):
		for wait: int in [4, 14, 26, 40]:
			w.select(id)
			await frames(45)
			var home: Dictionary = {}
			for part: String in w._parts[id]:
				home[part] = (w._parts[id][part] as Node3D).transform.origin - (w._parts[id]["body"] as Node3D).transform.origin
			w.trigger = true
			await frames(3)
			w.trigger = false
			await frames(wait)
			w.reload()
			await frames(wait)
			w.select("kelp_knife")
			await frames(30)
			w.select(id)
			await frames(45)
			for part: String in home:
				var now: Vector3 = (w._parts[id][part] as Node3D).transform.origin - (w._parts[id]["body"] as Node3D).transform.origin
				worst = maxf(worst, now.distance_to(home[part]))
			w.refill(Weapons.ALL)
	check("after a shot, a broken-off reload and a change of weapon every part is back in place (%.1f mm off)" % (worst * 1000.0), worst < 0.004)

func _handling(w: Weapons) -> void:
	var heard: Array[String] = []
	w.sound.connect(func(id: String, _db: float) -> void: heard.append(id))
	for id: String in Weapons.ALL.slice(0, 5):
		w.refill([id])
		w.select(id)
		await frames(40)
		w.ammo[id] = 1
		heard.clear()
		w.reload()
		var early: int = -1
		var moved: float = 0.0
		var rest: Vector3 = _hand(w, "l")
		var full: float = w.reloading
		var most: float = maxf(w.hands.bent["l"], w.hands.bent["r"])
		for i: int in 900:
			await physics_frame
			most = maxf(most, maxf(w.hands.bent["l"], w.hands.bent["r"]))
			moved = maxf(moved, _hand(w, "l").distance_to(rest))
			if i == 6:
				early = w.ammo[id]
			if w.reloading <= 0.0:
				break
		check("%s: no wrist of the player bends further than a wrist can, at rest and while reloading (%.0f degrees)" % [id, most], most < 40.0)
		var h: Dictionary = Weapons.HANDLING[id]
		var wanted: Array = ["shell", "pump"] if h["kind"] == "shells" else [h["out"], h["in"]]
		check("%s reload: the hand moves, the sounds follow, the magazine fills late (%.2f s)" % [id, full], moved > 0.05 and early == 1 and w.ammo[id] == int(w.data["magazine"]) and w.reserve[id] == int(w.data["reserve"]) - int(w.data["magazine"]) + 1 and wanted.all(func(s: String) -> bool: return heard.has(s)))
	w.select("bulkhead")
	await frames(40)
	w.ammo["bulkhead"] = 1
	w.reload()
	await frames(90)
	var had: int = w.ammo["bulkhead"]
	w.shots = 0
	w.trigger = true
	await frames(3)
	w.trigger = false
	check("the shotgun can fire before the tube is full", w.shots == 1 and had > 1)
	w.select("ironhorn")
	await frames(40)
	w.ammo["ironhorn"] = 1
	w.reserve["ironhorn"] = 20
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(int(float(w.data["reload"]) * 60.0) + 40)
	check("an empty weapon reloads by itself, and only with the rounds that are left", w.ammo["ironhorn"] == 20 and w.reserve["ironhorn"] == 0)
	w.ammo["ironhorn"] = 0
	await frames(60)
	check("with no rounds left nothing is reloaded", w.reloading <= 0.0 and w.ammo["ironhorn"] == 0)
	w.refill(["ironhorn"])
	await _parts_stay(w)
	w.refill(["ironhorn"])
	w.select("ironhorn")

## Footsteps: the player's own, quiet ones, and those of others.
func _steps(p: Player, t: PracticeTarget) -> void:
	var loud: Array[float] = []
	p.stride = 0.0   # a rest of an earlier walk would end in a quiet step while the player still speeds up
	p.stepped.connect(func(l: float) -> void: loud.append(l))
	var line: PackedVector3Array = scene.map.paths["pier"]
	await _follow(line.slice(0, 14), 20.0)
	var run_steps: int = loud.size()
	check("running makes %d loud steps in 13 m (the softest %.2f)" % [run_steps, loud.min()], run_steps >= 5 and run_steps <= 8 and loud.min() == 1.0)
	loud.clear()
	p.want_walk = true
	await _follow(line.slice(0, 8), 20.0)
	p.want_walk = false
	check("walking quietly is much softer", loud.size() >= 2 and loud.max() < 0.4)
	var others: Array[Vector3] = []
	t.footstep.connect(func(where: Vector3, _loudness: float) -> void: others.append(where))
	t.frozen = false
	t.progress = 6.0
	t.position = t.point_at(6.0)
	await frames(180)
	t.frozen = true
	check("others make steps where they walk (%d in 3 s)" % others.size(), others.size() >= 4 and others.all(func(o: Vector3) -> bool: return o.distance_to(t.global_position) < t.speed * 3.0 + 3.0))

func _fists_and_grenades() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var foe: PracticeTarget = scene.targets[0]
	var friend: PracticeTarget = scene.targets[6]
	for t: PracticeTarget in scene.targets:
		t.position = Vector3(0, -30, 0)
	_open_line(foe, 25.0)
	# Friends stop bullets but are never hurt.
	friend.position = foe.position
	foe.position = Vector3(0, -30, 0)
	friend.health = 100.0
	w.refill(Weapons.ALL)
	w.select("ironhorn")
	await frames(60)
	p.heading = 90.0
	p.elevation = rad_to_deg(atan2(1.25 - p.eye, 25.0))
	w.hits = 0
	w.trigger = true
	await frames(30)
	w.trigger = false
	check("shooting a friend does no harm", friend.health == 100.0 and w.hits == 0)
	friend.position = Vector3(0, -30, 0)
	# Helmets: some stop the first round and come off; a bare head never survives.
	var saved: int = 0
	var fell: int = 0
	var gone: bool = true
	var bare: bool = true
	w.select("tern")
	await frames(40)
	for i: int in 60:
		while foe.down >= 0.0:
			foe.down = 99.0
			await physics_frame
		_open_line(foe, 25.0)
		p.global_position = foe.position - Vector3(8.0, -0.05, 0)
		foe.health = 100.0
		foe.has_helmet = i % 3 != 0
		await frames(2)
		var helmeted: bool = foe.has_helmet
		var head: Vector3 = foe.skeleton.global_transform * (foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")) * Vector3(0, 0.085, 0))
		var to: Vector3 = head - p.global_position - Vector3.UP * p.eye
		w.recoil = Vector2.ZERO
		w.shown_recoil = Vector2.ZERO
		w.heat = 0.0
		w.ammo["tern"] = 12
		p.heading = rad_to_deg(atan2(to.x, -to.z))
		p.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		await frames(40)
		w.trigger = true
		await frames(2)
		w.trigger = false
		if helmeted:
			gone = gone and not foe.has_helmet
			if foe.down < 0.0:
				saved += 1
			else:
				fell += 1
		else:
			bare = bare and foe.down >= 0.0
		await frames(3)
	check("a pistol round to the head: helmets saved %d of %d, and always came off" % [saved, saved + fell], saved >= 10 and saved <= 30 and gone)
	check("a bare head hit is always the end", bare)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	# Knife
	_open_line(foe, 25.0)
	foe.has_helmet = false
	foe.health = 100.0
	foe.rotation.y = -PI / 2.0
	p.global_position = foe.position - Vector3(1.3, -0.05, 0)
	p.heading = 90.0
	p.elevation = -8.0
	w.select("kelp_knife")
	await frames(40)
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(30)
	check("a cut from the front takes 25 (%d left)" % int(foe.health), foe.health == 75.0)
	foe.health = 100.0
	foe.rotation.y = PI / 2.0
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(30)
	check("a cut from behind takes 40 (%d left)" % int(foe.health), foe.health == 60.0)
	# Right button: a stab straight ahead, then a second of rest.
	foe.health = 100.0
	w.want_aim = true
	await frames(3)
	w.want_aim = false
	await frames(30)
	check("a stab from behind takes 100", foe.down >= 0.0)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	_open_line(foe, 25.0)
	foe.has_helmet = false
	foe.rotation.y = -PI / 2.0
	foe.health = 100000.0
	p.global_position = foe.position - Vector3(1.3, -0.05, 0)
	await frames(60)
	var left: Array[float] = []
	var when: Array[int] = []
	w.want_aim = true
	for i: int in 140:
		await physics_frame
		if left.is_empty() or foe.health < left[-1]:
			left.append(foe.health)
			when.append(i)
	w.want_aim = false
	check("a stab from the front does %d damage, and the next one comes %.2f s later" % [int(left[0] - left[1]), (when[2] - when[1]) / 60.0], left[0] - left[1] == 75.0 and absi(when[2] - when[1] - 60) <= 2)
	w.trigger = true
	await frames(30)
	var early: float = foe.health
	w.trigger = false
	check("no cut either while the arm rests", early == left[-1])
	await frames(70)
	# At the head: the steel takes everything, a bare head never survives. A cut leaves a scratch, a stab knocks the helmet off.
	var shells: Array[int] = [0, 0]
	var kills: Array[int] = [0, 0]
	var dents: Array[float] = []
	for open: int in 2:
		for n: int in 6:
			_open_line(foe, 25.0)
			foe.rotation.y = -PI / 2.0
			foe.health = 100.0
			foe.has_helmet = open == 0
			p.global_position = foe.position - Vector3(1.1, -0.05, 0)
			p.heading = 90.0
			await frames(70)
			var skull: Vector3 = foe.skeleton.global_transform * (foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")) * Vector3(0, 0.085, 0))
			var to: Vector3 = skull - scene.camera.global_position
			p.elevation = rad_to_deg(asin(to.normalized().y))
			p.heading = rad_to_deg(atan2(to.x, -to.z))
			w.want_aim = n % 2 == 1
			w.trigger = n % 2 == 0
			await frames(3)
			w.want_aim = false
			w.trigger = false
			await frames(30)
			if foe.down >= 0.0:
				kills[open] += 1
			elif open == 0:
				dents.append(100.0 - foe.health)
				if n % 2 == 0 and foe.has_helmet and foe._shell.count() > 0:
					shells[0] += 1
				elif n % 2 == 1 and not foe.has_helmet:
					shells[1] += 1
				foe._stand_up()
			while foe.down >= 0.0:
				foe.down = 99.0
				await physics_frame
	check("a blade to the head: %d of 6 die with a helmet on, %d of 6 without" % kills, kills[0] == 0 and kills[1] == 6)
	check("a helmet takes all the harm of a blade: %d of 3 cuts scratch it, %d of 3 stabs knock it off" % shells, dents.size() == 6 and dents.max() == 0.0 and shells[0] == 3 and shells[1] == 3)
	foe.has_helmet = false
	p.heading = 90.0
	# Two cuts on the same helmet: the first scratches it, the second takes it off, and health stays.
	_open_line(foe, 25.0)
	foe.rotation.y = -PI / 2.0
	foe.health = 100.0
	foe.has_helmet = true
	foe.dents = 0
	p.global_position = foe.position - Vector3(1.1, -0.05, 0)
	p.heading = 90.0
	await frames(70)
	var state: Array[bool] = []
	for n: int in 2:
		var skull: Vector3 = foe.skeleton.global_transform * (foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")) * Vector3(0, 0.085, 0))
		var to: Vector3 = skull - scene.camera.global_position
		p.elevation = rad_to_deg(asin(to.normalized().y))
		p.heading = rad_to_deg(atan2(to.x, -to.z))
		w.trigger = true
		await frames(3)
		w.trigger = false
		await frames(70)
		state.append(foe.has_helmet)
	check("the first cut leaves the helmet on, the second takes it off, health stays %.0f" % foe.health, state == [true, false] and foe.health == 100.0)
	foe._stand_up()
	foe.has_helmet = false
	p.heading = 90.0
	await _lying(foe)
	await _in_a_row()
	await _blades_on_walls()
	await _off_a_body()
	# Grenade
	_open_line(foe, 25.0)
	foe.health = 100.0
	friend.position = foe.position + Vector3(0.5, 0, 0.9)
	friend.health = 100.0
	p.global_position = foe.position - Vector3(12.5, -0.05, 0)
	p.elevation = 2.0
	w.select("squall")
	await frames(40)
	w.trigger = true
	await frames(40)
	w.trigger = false
	await frames(10)
	check("the grenade has left the hand", scene._air.size() == 1 and int(w.ammo["squall"]) == 0)
	await frames(60)
	check("after the throw the last weapon comes back", w.current != "squall")
	var landed: float = 99.0
	for i: int in 200:
		if scene._air.is_empty():
			break
		landed = scene._air[0].global_position.distance_to(foe.position)
		await physics_frame
	check("the grenade flew %.1f m, landed %.1f m from the enemy, and hurt only the enemy" % [12.5, landed], landed < 5.0 and (foe.health < 100.0 or foe.down >= 0.0) and friend.health == 100.0)
	friend.position = Vector3(0, -30, 0)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	scene.effects.smoke_cloud(foe.position, 5.0, 14.0)
	await frames(180)
	check("smoke hides what is behind it", scene.effects.smoke_between(foe.position + Vector3(-9, 1.6, 0), foe.position + Vector3(9, 1.6, 0)) > 0.9 and scene.effects.smoke_between(foe.position + Vector3(-9, 1.6, 12), foe.position + Vector3(9, 1.6, 12)) < 0.1)

## A sniper round goes through the first one. The second takes 70 percent, the third nothing. Strong rifles go through all.
func _in_a_row() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var row: Array[PracticeTarget] = [scene.targets[0], scene.targets[1], scene.targets[2]]
	_open_line(row[0], 26.0)
	var start: Vector3 = row[0].position
	for i: int in 3:
		row[i].position = start - Vector3(4.0 - 1.6 * i, 0, 0)
		row[i].rotation.y = 0.0
	p.global_position = start - Vector3(20.0, -0.05, 0)
	p.velocity = Vector3.ZERO
	w.select("heron")
	w.want_aim = true
	await frames(90)
	var lost: Array = []
	for strong: bool in [false, true]:
		for t: PracticeTarget in row:
			t.health = 100000.0
		var was: Dictionary = w.data
		if strong:
			w.data = w.data.duplicate()
			w.data["pierce"] = 1.0
			w.data["pierce_most"] = 9
		_look_at(row[0].position + Vector3.UP * 1.2)
		await frames(3)
		w.trigger = true
		await frames(2)
		w.trigger = false
		await frames(110)
		w.data = was
		lost.append(row.map(func(t: PracticeTarget) -> float: return snappedf(100000.0 - t.health, 0.1)))
	check("three in a row, basic sniper: %s; strong sniper: %s" % lost, lost[0][0] > 80.0 and absf(lost[0][1] / lost[0][0] - 0.7) < 0.02 and lost[0][2] == 0.0 and lost[1][2] > 80.0)
	check("a wound stays on the body", row[0]._skin.count() >= 1)
	# A friend jerks when hit, bleeds never.
	var friend: PracticeTarget = scene.targets[6]
	for t: PracticeTarget in row:
		t.position = Vector3(0, -30, 0)
	friend.position = start - Vector3(4.0, 0, 0)
	friend.health = 100.0
	var seen: Array[int] = [0, 0]
	var tap: Callable = func(_a: Vector3, _b: Vector3) -> void: seen[0] += 1
	var wound: Callable = func(_a: Vector3, _b: Vector3, _c: bool) -> void: seen[1] += 1
	w.tapped.connect(tap)
	w.wounded.connect(wound)
	_look_at(friend.position + Vector3.UP * 1.2)
	await frames(3)
	w.trigger = true
	await frames(2)
	w.trigger = false
	await frames(2)
	var jolt: float = friend._jolt
	w.tapped.disconnect(tap)
	w.wounded.disconnect(wound)
	check("a friend who is hit jerks (%.2f), without blood or harm" % jolt, jolt > 0.2 and seen[0] == 1 and seen[1] == 0 and friend.health == 100.0 and friend._skin.count() == 0)
	w.want_aim = false
	friend.position = Vector3(0, -30, 0)
	p.heading = 90.0
	p.elevation = 0.0
	await frames(30)

## A knife leaves scratches, never bullet holes, and sounds like what it hits.
func _blades_on_walls() -> void:
	var fx: Effects = scene.effects
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var found: Dictionary = {}
	for n: int in 4000:
		var from: Vector3 = Vector3(randf_range(-27, 27), 1.5, randf_range(-20, 22))
		var hit: Dictionary = space.intersect_ray(Ray.touch(from, from + Ballistics.direction(randf_range(0, 360), 0.0) * 5.0))
		if not hit.is_empty() and (hit["collider"] as Object).has_meta("kind"):
			found[scene.map.kind_of(hit)] = hit
	var wrong: Array[String] = []
	for kind: String in found:
		for stab: bool in [false, true]:
			if kind == "glass" and stab:
				continue
			fx.blade(found[kind], -(found[kind]["normal"] as Vector3), Vector3.RIGHT, stab)
			var cell: int = fx.last_cell
			if cell < 16 or (cell >= 20) != stab:
				wrong.append(kind)
	check("a blade scratches %s and never leaves a bullet hole" % ", ".join(found.keys()), wrong.is_empty() and found.size() >= 4)

## Grenades bounce off people and do not come to rest on top of them.
func _off_a_body() -> void:
	var friend: PracticeTarget = scene.targets[6]
	_open_line(friend, 12.0)
	await frames(3)
	var back: float = 0.0
	for drop: bool in [false, true]:
		var g: Thrown = Thrown.new()
		scene.add_child(g)
		var met: Array[int] = [0]
		g.met.connect(func(_who: PracticeTarget, _d: Vector3, _h: float) -> void: met[0] += 1)
		g.setup("fogbank", scene.weapons.item_look("fogbank"), friend.position + (Vector3(0, 3.5, 0.02) if drop else Vector3(-4.0, 1.4, 0)), Vector3(0, -1, 0) if drop else Vector3(13.0, 1.5, 0))
		g.fuse = 9.0
		for i: int in 200:
			await physics_frame
		var off: Vector3 = g.global_position - friend.position
		if not drop:
			back = off.x
		check("a grenade %s bounces off (%.1f m away, %.2f m high)" % ["dropped on a head" if drop else "thrown at a friend", Vector2(off.x, off.z).length(), off.y], met[0] >= 1 and off.y < 0.25 and (drop or back < 0.0))
		g.queue_free()
	friend.position = Vector3(0, -30, 0)

## Bullets and blades also reach what lies on the ground.
func _lying(foe: PracticeTarget) -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	_open_line(foe, 25.0)
	foe.health = 1.0
	p.global_position = foe.position - Vector3(5.0, -0.05, 0)
	foe.hurt(50.0, false, Vector3.RIGHT)
	await frames(170)
	var counted: int = w.hits
	var before: PackedVector3Array = foe._doll.at.duplicate()
	w.select("ironhorn")
	await frames(45)
	_look_at(foe._doll.at[Ragdoll.CHEST])
	await frames(2)
	var blood: Array[int] = [0]
	var count: Callable = func(_a: Vector3, _b: Vector3, _c: bool) -> void: blood[0] += 1
	w.wounded.connect(count)
	w.trigger = true
	await frames(2)
	w.trigger = false
	await frames(12)
	var jerk: float = 0.0
	for i: int in before.size():
		jerk = maxf(jerk, before[i].distance_to(foe._doll.at[i]))
	w.wounded.disconnect(count)
	check("a shot at a fallen body bleeds, moves it %.2f m and does not count as a hit" % jerk, blood[0] == 1 and jerk > 0.02 and jerk < 0.6 and w.hits == counted)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	# The helmet that came off jumps away.
	_open_line(foe, 25.0)
	foe.has_helmet = true
	foe.lose_helmet(Vector3.RIGHT)
	p.global_position = foe.position - Vector3(5.0, -0.05, 0)
	await frames(150)
	var shell: MeshInstance3D = foe._loose[0]["node"]
	foe.position = Vector3(0, -30, 0)
	var flew: Array[float] = []   # three shots: one of them may press it onto the floor
	for i: int in 3:
		var lay: Vector3 = shell.global_transform * shell.get_aabb().get_center()
		_look_at(lay)
		await frames(20)
		w.trigger = true
		await frames(2)
		w.trigger = false
		await frames(70)
		flew.append((shell.global_transform * shell.get_aabb().get_center()).distance_to(lay))
	flew.sort()
	check("a shot at a loose helmet kicks it %.2f m away, in the middle of three" % flew[1], flew[1] > 0.4)

func _look_at(at: Vector3) -> void:
	var to: Vector3 = at - scene.camera.global_position
	scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
	scene.player.elevation = rad_to_deg(asin(to.normalized().y))

## G drops the gun. It lies there with its rounds until someone looks at it and presses E.
func _drop_and_take() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	for q: Pickup in scene._pickups.duplicate():
		q.age = 99.0
	for t: PracticeTarget in scene.targets:
		t.position = Vector3(0, -30, 0)
	w.equip(["ironhorn", "tern", "kelp_knife", "squall", "fogbank"] as Array[String])
	_open_line(scene.targets[0], 12.0)
	scene.targets[0].position = Vector3(0, -30, 0)
	p.velocity = Vector3.ZERO
	p.heading = 90.0
	p.elevation = 0.0
	await frames(40)
	w.ammo["ironhorn"] = 17
	w.reserve["ironhorn"] = 44
	check("the gun can be dropped", w.drop())
	check("the slot is empty and the next gun is in the hands", w.carried[0] == "" and w.current == "tern" and not w.has(""))
	await frames(110)
	check("it lies on the ground", scene._pickups.size() == 1 and scene._pickups[0].resting and w.carried[0] == "")
	var there: Vector3 = scene._pickups[0].global_position
	var look: Basis = scene._pickups[0]._model.global_basis
	check("it lies flat (%.2f m in front)" % there.distance_to(p.global_position), absf(look.x.y) > 0.99)
	p.global_position = there + Vector3(0, 0.05, 0)
	p.elevation = 0.0
	await frames(20)
	check("walking over it does not take it", w.carried[0] == "" and scene.aimed == null and scene.hud.offer == "" and not scene.take_aimed())
	p.global_position = there + Vector3(-1.2, 0.05, 0)
	await frames(3)
	_look_at(there)
	await frames(3)
	check("looking at it offers it (%s)" % scene.hud.offer, scene.aimed != null and scene.hud.offer.begins_with("E ") and scene.hud.offer.contains("Take AKM"))
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_E
	key.keycode = KEY_E
	key.pressed = true
	var was: bool = scene.playing
	scene.playing = true
	p.remote = false
	scene._unhandled_input(key)
	p.remote = true
	scene.playing = was
	await frames(3)
	check("E takes it, with the same rounds", w.carried[0] == "ironhorn" and w.current == "ironhorn" and w.ammo["ironhorn"] == 17 and w.reserve["ironhorn"] == 44 and scene._pickups.is_empty())
	# From too far away there is no offer.
	scene.put_down("swiftlet", 9, 30, Transform3D(Basis.IDENTITY, p.global_position + Vector3(1.2, 0.4, 0)), Vector3.ZERO)
	await frames(60)
	var place: Vector3 = p.global_position
	p.global_position = place - Vector3(3.0, 0, 0)
	await frames(3)
	_look_at(scene._pickups[0].global_position)
	await frames(3)
	check("from 4 m away nothing is offered", scene.aimed == null)
	# With a gun in that slot the two change places.
	p.global_position = place
	await frames(3)
	_look_at(scene._pickups[0].global_position)
	await frames(3)
	check("with a gun in that slot the offer is a swap (%s)" % scene.hud.offer, scene.hud.offer.contains("Swap for MP5"))
	scene.take_aimed()
	await frames(5)
	check("the swap puts the old gun down with its rounds", w.carried[0] == "swiftlet" and w.current == "swiftlet" and w.ammo["swiftlet"] == 9 and scene._pickups.size() == 1 and scene._pickups[0].id == "ironhorn" and scene._pickups[0].ammo == 17)
	p.elevation = 0.0
	p.heading = 90.0
	for id: String in ["kelp_knife", "squall", "fogbank"]:
		w.select(id)
		await frames(35)
		check("%s cannot be dropped" % id, not w.drop() and w.carried.has(id))
	w.select("tern")
	await frames(35)
	w.drop()
	w.select("swiftlet")
	await frames(35)
	w.drop()
	check("without guns the knife is in the hands", w.current == "kelp_knife")
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	check("a new life brings the chosen weapons back", w.carried[0] == Loadout.chosen["main"] and w.carried[1] == Loadout.chosen["second"])

## Windows break where they are hit.
func _glass() -> void:
	var hit: Dictionary = {}
	var is_glass: bool = false
	# The windows moved into real openings, so the pane is taken from the list of the map and hit from the pier.
	for p: Array in scene.map.panes:
		if not is_glass and p[2] > 8.0:
			var from: Vector3 = Vector3(p[0], p[1], 12.0)
			hit = scene.get_world_3d().direct_space_state.intersect_ray(Ray.touch(from, from + Vector3(0, 0, -6)))
			is_glass = not hit.is_empty() and scene.map.surface_of(hit) == "window"
	if is_glass:
		scene.effects.bullet(hit, Vector3(0, 0, -1), true)
		await frames(2)
		var one: float = scene.map._holes[0].w
		hit["position"] += Vector3(0.13, 0.05, 0.0)   # beside the first hole; through the hole there is nothing to hit
		scene.effects.bullet(hit, Vector3(0, 0, -1), true)
		check("a shot breaks the pane (%.2f m), a second one opens it wide (%.2f m)" % [one, scene.map._holes[0].w], scene.map._holes.size() == 1 and scene.map._holes[0].w > one + 0.1)
		await frames(120)
		var low: int = 0
		var flying: int = 0
		for s: Dictionary in scene.effects._shard:
			if s["life"] > 0.0:
				flying += 1
				# Since the eighth play test a piece may also lie on a crate or a shelf, but something has to carry it.
				var under: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(s["at"] + Vector3.UP * 0.01, s["at"] + Vector3.DOWN * 0.04))
				low += 1 if s["down"] >= 2 and not under.is_empty() else 0
		check("every piece lies on something (%d of %d)" % [low, flying], flying > 10 and low == flying)
	else:
		check("found a window to shoot", false)
	await _windows()
	await _lamps()

## Windows are openings: eyes pass the glass, a round breaks it and flies on, grenades and blasts break it too.
func _windows() -> void:
	var w: Weapons = scene.weapons
	var p: Player = scene.player
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	scene.effects.clear()
	var foe: PracticeTarget = scene.targets[0]
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.position = Vector3(0, 60.0 + t.number * 4.0, 0)
	if foe.down >= 0.0:
		foe._stand_up()
	# From the loft through a window of the warehouse to someone in the yard.
	var line: Array[Vector3] = []
	for pane: Array in scene.map.panes:
		if pane[2] < 0.0 and line.is_empty():
			for back: float in [14.45, 14.9]:   # near the rail; further back the sill is in the way
				for x: float in [-4.4, -3.4, -2.6, -1.0, 1.0, 2.6, 3.4, 4.4]:
					var eye: Vector3 = Vector3(x, 3.2 + 1.69, -back)
					var middle: Vector3 = Vector3(pane[0], pane[1] - 0.17, pane[2])
					var way: Vector3 = (middle - eye).normalized()
					var end: Vector3 = eye + way * ((eye.y - 1.35) / -way.y) if way.y < -0.05 else eye
					if line.is_empty() and end.z > -6.5 and end.z < 5.0 and space.intersect_ray(Ray.make(eye, end + way * 0.4)).is_empty() and space.intersect_ray(Ray.make(end, end + Vector3.DOWN * 1.05)).is_empty():
						line = [eye, end, middle]
	check("the loft looks into the yard through a window", not line.is_empty())
	if line.is_empty():
		return
	foe.position = Vector3(line[1].x, 0.0, line[1].z)
	foe.has_helmet = false
	foe.health = 100.0
	p.global_position = line[0] - Vector3(0, 1.69, 0)
	p.velocity = Vector3.ZERO
	w.equip(["heron", "tern", "kelp_knife", "squall", "fogbank"] as Array[String])
	await frames(90)
	p.global_position = Vector3(line[0].x, p.global_position.y, line[0].z)
	await frames(2)
	var to: Vector3 = (foe.global_position + Vector3.UP * 1.35 - scene.camera.global_position).normalized()
	p.heading = rad_to_deg(atan2(to.x, -to.z))
	p.elevation = rad_to_deg(asin(to.y))
	w.want_aim = true
	await frames(50)
	w.trigger = true
	await frames(3)
	w.trigger = false
	w.want_aim = false
	check("a round breaks the window and hits the person behind it (%d holes, health %.0f)" % [scene.map._holes.size(), foe.health], scene.map._holes.size() == 1 and foe.health < 100.0)
	check("the broken place is open, the pane next to it is whole", scene.map.is_open(Vector3(scene.map._holes[0].x, scene.map._holes[0].y, scene.map._holes[0].z)) and not space.intersect_ray(Ray.glass(line[0], line[0] + (line[2] - line[0]) * 1.2)).is_empty())
	# A grenade through a shed window, then one that goes off in front of the others.
	scene.effects.clear()
	var target: Array = scene.map.panes.filter(func(q: Array) -> bool: return q[2] > 8.0)[0]
	var g: Thrown = Thrown.new()
	g.map = scene.map
	g.smashed.connect(scene.effects.smash)
	scene.add_child(g)
	g.setup("squall", w.item_look("squall"), Vector3(target[0], target[1] + 0.05, 10.0), Vector3(0, 1.0, -13.0))
	for i: int in 24:
		await physics_frame
	check("a grenade flies through a window into the shed (z %.2f)" % g.global_position.z, scene.map._holes.size() >= 1 and g.global_position.z < 8.3)
	g.queue_free()
	scene.effects.clear()
	scene.effects.explosion(Vector3(target[0], 0.3, 10.4))
	check("a blast breaks the windows around it (%d)" % scene.map._holes.size(), scene.map._holes.size() >= 4)
	scene.effects.clear()
	check("glass comes back whole", scene.map._holes.is_empty())
	foe._stand_up()
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd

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

## A lamp goes out when its bulb or shade is hit, takes its light along, and burns again later.
func _lamps() -> void:
	var map: SpiceDepot = scene.map
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	scene.effects.clear()
	var hits: int = 0
	for b: Vector3 in map.bulbs:
		for way: Vector3 in [Vector3(1.2, -1.6, 0.4), Vector3(-1.2, -1.6, 0.4), Vector3(0.4, -1.6, 1.2), Vector3(0.4, -1.6, -1.2)]:
			var hit: Dictionary = space.intersect_ray(Ray.make(b + way, b - way * 0.3))
			if not hit.is_empty() and map.bulb_at(hit["position"]) >= 0:
				hits += 1
				break
	check("every lamp can be hit from below (%d of %d)" % [hits, map.bulbs.size()], hits == map.bulbs.size())
	var at: Vector3 = map.bulbs[1]
	var shot: Dictionary = space.intersect_ray(Ray.make(at + Vector3(0.4, -1.6, 1.2), at - Vector3(0.1, -0.4, 0.3)))
	scene.effects.bullet(shot, Vector3.UP, true)
	var shine: PackedVector3Array = map.world_materials[0].get_shader_parameter("lamps")
	check("a shot puts out one lamp, its glow, its mirror in the floor and its baked light", map.dark.size() == 1 and map.dark.has(1) and shine[1].y < -100.0 and shine[0] == map.bulbs[0] and map.world_materials[0].get_shader_parameter("light_map") != map._light_map)
	map.dark[1] = 0.2
	await frames(30)
	check("after a while it burns again", map.dark.is_empty() and map.world_materials[0].get_shader_parameter("light_map") == map._light_map)
	scene.effects.explosion(map.bulbs[3] + Vector3.DOWN * 2.2)
	check("a blast puts out the lamp above it", map.dark.has(3))
	scene.effects.clear()
	check("a new round lights all lamps", map.dark.is_empty())

## Nothing holds the player for good, and nobody else walks into things.
func _solid_world() -> void:
	var p: Player = scene.player
	seed(4)
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	scene.away = -1.0
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.position = Vector3(0, 60.0 + t.number * 4.0, 0)
	# A place on a seam of the pier where the floor itself held the feet, found on 30 December 2026.
	p.want_crouch = true
	p.global_position = Vector3(5.2, 0.05, 20.8)
	p.move = Vector2.ZERO
	await frames(60)
	p.global_position = Vector3(5.2643, 0.000941, 20.164)
	p.velocity = Vector3.ZERO
	p.move = Vector2(0, -1)
	var got: Array[float] = []
	for d: int in 8:   # first into the barrel, then round once
		var at: Vector3 = p.global_position
		p.heading = d * 45.0
		await frames(28)
		got.append(snappedf(p.global_position.distance_to(at), 0.01))
	check("a seam in the floor does not hold the player: metres in 8 directions %s" % [got], got.filter(func(m: float) -> bool: return m > 0.4).size() >= 4)
	p.want_crouch = false
	var shut_in: Array[String] = []
	var tried: int = 0
	for c: Vector3 in [Vector3(-13, 0, 18.5), Vector3(13, 0, 14.5), Vector3(-6.5, 0, 13.2), Vector3(6.5, 0, 18.4), Vector3(-3.4, 0, 18.9)]:
		for n: int in 14:
			var turn: float = TAU * n / 14.0
			p.global_position = c + Vector3(cos(turn) * 2.6, 0.1, 0.9 + sin(turn) * 1.9)
			p.velocity = Vector3.ZERO
			await physics_frame
			if p.test_move(p.global_transform, Vector3(0.1, 0, 0)) and p.test_move(p.global_transform, Vector3(-0.1, 0, 0)):
				continue   # started inside something
			tried += 1
			for leg: int in 3:
				var to: Vector3 = c + Vector3(randf_range(-1.7, 1.7), 0, randf_range(0.6, 1.6)) - p.global_position
				p.heading = rad_to_deg(atan2(to.x, -to.z))
				p.move = Vector2(0, -1)
				p.want_jump = randf() < 0.5
				p.want_crouch = randf() < 0.3
				await frames(30)
			p.want_jump = false
			p.want_crouch = false
			var most: float = 0.0
			for d: int in 8:
				var at: Vector3 = p.global_position
				p.heading = d * 45.0
				await frames(28)
				most = maxf(most, p.global_position.distance_to(at))
			if most < 0.4:
				shut_in.append(str(p.global_position))
	p.move = Vector2.ZERO
	check("the player always gets away from the barrels (%d tries, set free %d times) %s" % [tried, p.freed, ", ".join(shut_in)], tried > 25 and shut_in.is_empty())
	# Walkers, with pushing in between: a body never enters the map.
	var girth: CapsuleShape3D = CapsuleShape3D.new()
	girth.radius = 0.22
	girth.height = 1.2
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = girth
	q.collision_mask = Ray.MAP
	p.global_position = Vector3(-17, 0.1, -4.6)
	for t: PracticeTarget in scene.targets:
		t.frozen = false
		t.position = t.point_at(t.progress)
	await frames(30)
	var inside: Dictionary = {}
	var walked: float = 0.0
	for i: int in 1500:
		await physics_frame
		if i % 90 == 0:
			for t: PracticeTarget in scene.targets:
				t.shove(Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))
		for t: PracticeTarget in scene.targets:
			walked += t._v / 60.0
			q.transform = Transform3D(Basis.IDENTITY, t.global_position + Vector3.UP * 1.05)
			if t.down < 0.0 and not scene.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				inside["%.0f,%.0f" % [t.global_position.x, t.global_position.z]] = int(inside.get("%.0f,%.0f" % [t.global_position.x, t.global_position.z], 0)) + 1
	check("nobody walks through a thing (%s), and they keep walking (%.0f m each)" % [str(inside), walked / 9.0], inside.is_empty() and walked / 9.0 > 40.0)

## A grenade does not hurt friends, but it shakes them. A flash blinds them like everybody else. Far people are drawn from the light copy.
func _friends_and_blasts() -> void:
	var friend: PracticeTarget = scene.targets[5]
	var foe: PracticeTarget = scene.targets[0]
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.stunned = 0.0
		if t.down >= 0.0:
			t._stand_up()
		t.position = Vector3(0, 60.0 + t.number * 4.0, 0)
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
	scene._go_off(g)
	check("a grenade between a friend and an enemy hurts only the enemy, and shakes the friend (%.0f, %.0f)" % [friend.health, foe.health], friend.health == 100.0 and foe.health < 60.0 and friend.shaken > 0.5)
	if foe.down >= 0.0:
		foe._stand_up()
		_open_line(foe, 12.0)
	friend.position = foe.position + Vector3(-2.0, 0, 0)
	await frames(3)
	g = Thrown.new()
	scene.add_child(g)
	g.setup("whiteout", scene.weapons.item_look("whiteout"), foe.position + Vector3(-1.0, 0.6, 0), Vector3.ZERO)
	scene._go_off(g)
	check("a flash blinds friends as well", friend.stunned > 1.0 and foe.stunned > 1.0)
	friend.show_for(20.0)
	var far: bool = friend._distant.visible and not friend._close.visible
	friend.show_for(6.0)
	check("people far away are drawn from the light copy", far and friend._close.visible and not friend._distant.visible and friend._distant.mesh.surface_get_array_len(0) * 3 < friend._close.mesh.surface_get_array_len(0))

## Nobody overlaps, and planted feet do not slide.
func _people() -> void:
	scene.every_frame = true   # feet are measured in each frame, also of people outside the picture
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
		var w: PracticeTarget = scene.targets[1]
		for s: String in ["_l", "_r"]:
			var u: float = fposmod(w._phase + (0.0 if s == "_l" else 0.5), 1.0)
			var f: Vector3 = w.skeleton.to_global(w.skeleton.get_bone_global_pose(w.skeleton.find_bone("ball" + s)).origin)
			if last.has(s) and u > 0.10 and u < PerfWalker.planted(w._v) - 0.02 and last[s][1] < u and last[s][1] > 0.09:
				slides.append(Vector2(f.x - last[s][0].x, f.z - last[s][0].z).length() * 60.0)
			last[s] = [f, u]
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
	scene.every_frame = true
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
	for way: Array in [["ahead", 0.0, 2.65], ["ahead, slowly", 0.0, 1.3], ["ahead, running", 0.0, 5.4], ["to the left", 90.0, 2.65], ["to the right", -90.0, 2.65], ["ahead and to the side", 45.0, 2.65], ["back", 180.0, 2.65], ["back and to the side", -135.0, 2.65], ["to the left with a rifle, running", 90.0, 4.0], ["to the right, running", -90.0, 4.32], ["ahead and to the side, running", 45.0, 4.5], ["back, running", 180.0, 4.8]]:
		who.global_position = Vector3(0, 0, 60)
		who.rotation.y = 0.0
		who._phase = 0.0
		var go: Vector3 = Basis(Vector3.UP, deg_to_rad(way[1])) * Vector3.BACK * float(way[2]) / 60.0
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
			closest = minf(closest, Vector2(foot["_l"].x - foot["_r"].x, foot["_l"].z - foot["_r"].z).length() if absf(way[1]) > 1.0 and absf(way[1]) < 179.0 else (foot["_l"] - foot["_r"]).x)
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
	scene.swap_when = "life"
	scene.open_inventory()
	Loadout.step(0, 1)
	scene.inventory.accept()
	check("in a match Enter keeps the choice for the next life", w.carried[0] == before and Loadout.chosen["main"] != before and scene.hud._word.contains("next life"))
	scene.hurt_player(500.0)
	await frames(30)
	check("the player can go down", scene.away >= 0.0)
	await frames(300)   # five seconds since the seventh play test, three before
	check("and comes back with the new weapon and full health", scene.away < 0.0 and scene.health == 100.0 and w.carried[0] == Loadout.chosen["main"] and w.carried[0] != before)
	scene.swap_when = "now"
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

## What the screen tells: score, list of kills, small map, helmet and where a shot came from.
func _screen() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var hud: Hud = scene.hud
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	await frames(5)
	var named: Dictionary = {Vector3(-26, 0, 0): "CT Base", Vector3(26, 0, 0): "T Base", Vector3(0, 0, -14): "Warehouse", Vector3(0, 0, 0): "Yard", Vector3(-24, 0, 12): "Pier", Vector3(0, 3.2, -17): "Loft"}
	check("every place has its name", named.keys().all(func(v: Vector3) -> bool: return SpiceDepot.zone_at(v) == named[v]))
	# A headshot by the player.
	var foe: PracticeTarget = scene.targets[0]
	var mine: Dictionary = scene.score.people[scene.me]
	var before: Array = [mine["kills"], mine["heads"], scene.score.totals["reef"], scene.score.people[foe.number]["deaths"]]
	if foe.down >= 0.0:
		foe._stand_up()
	foe.has_helmet = false
	hud.feed.clear()
	foe.blame(scene.me, "tern")
	foe.hurt(500.0, true, Vector3.RIGHT, foe.global_position + Vector3.UP * 1.6)
	check("a kill reaches the score, the team and the list", [mine["kills"], mine["heads"], scene.score.totals["reef"], scene.score.people[foe.number]["deaths"]] == [before[0] + 1, before[1] + 1, before[2] + 1, before[3] + 1] and hud.feed.size() == 1 and hud.feed[0]["by"] == scene.me and hud.feed[0]["with"] == "tern" and hud.feed[0]["head"] and hud.feed[0]["victim"] == foe.number)
	await frames(330)
	check("the line leaves the list after a while", hud.feed.is_empty())
	# A friend who sees an enemy shows them on the small map. Behind a back or a wall they stay hidden.
	var friend: PracticeTarget = scene.targets[5]
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		if t != friend and t != foe:
			t.position = Vector3(0, 60.0 + t.number * 4.0, 0)
	foe._stand_up()
	var found: Array[bool] = []
	for way: int in 3:
		_open_line(foe, 25.0)
		friend.position = foe.position - Vector3(8, 0, 0)
		friend.stunned = 0.0
		friend.rotation.y = PI / 2.0 if way != 1 else -PI / 2.0
		if way == 2:
			foe.position = Vector3(foe.position.x, 0, foe.position.z - 60.0)
		foe.seen = 0.0
		await frames(200)
		found.append(foe.seen > 0.0)
	check("an enemy is on the small map while a friend looks at them, not behind the back or out of reach (%s)" % str(found), found == [true, false, false])
	hud.minimap.zoom = 1
	for i: int in 4:
		hud.minimap.turn_zoom(-1)
	var near: int = hud.minimap.zoom
	for i: int in 5:
		hud.minimap.turn_zoom(1)
	check("the small map has three steps of zoom", near == 0 and hud.minimap.zoom == 2)
	hud.minimap.zoom = 1
	# The helmet stops one round: the plate shows it is gone, and a mark shows where the round came from.
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	check("a new life wears a helmet", hud.helmet and hud.hits_from.is_empty())
	var origin: Vector3 = p.global_position + Vector3(5, 1, 0)
	scene.hurt_player(0.0, true, origin, foe.number, "ironhorn")
	check("a round on the helmet costs the helmet, not health", not hud.helmet and scene.health == 100.0 and hud.hits_from.size() == 1 and hud.hits_from[0]["from"] == origin)
	scene.hurt_player(500.0, false, origin, foe.number, "ironhorn")
	check("whoever brings the player down gets the point", hud.feed.size() == 1 and hud.feed[0]["by"] == foe.number and hud.feed[0]["victim"] == scene.me and scene.score.people[foe.number]["kills"] == 1)
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	# Who walks in training is chosen in the menu.
	scene.menu.enemies_walk = false
	scene.menu.friends_walk = true
	scene._apply_settings()
	check("enemies can stand still while friends walk", scene.targets.all(func(t: PracticeTarget) -> bool: return t.frozen == (t.team != w.team)))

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
		scene._go_off(g)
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

## The edge of the map stops people. Bullets, grenades and dropped guns go through it, into the sea.
func _over_the_edge() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	p.global_position = Vector3(0.0, 0.1, 19.5)
	for step: int in 40:   # a place on the pier with nothing in the way
		p.global_position.x = -20.0 + step
		if scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(p.global_position + Vector3.UP * 1.3, p.global_position + Vector3(0, 2.4, 30.0))).is_empty():
			break
	p.heading = 180.0
	p.elevation = 10.0
	p.move = Vector2(0, -1)
	await frames(90)
	p.want_jump = true
	await frames(60)
	p.want_jump = false
	p.move = Vector2.ZERO
	check("the edge stops people (%.1f m)" % p.global_position.z, p.global_position.z < 22.2 and p.global_position.y > -0.5)
	var fell: Array[int] = [0, 0]
	w.select("squall")
	await frames(40)
	var g: Thrown = null
	scene._on_thrown("squall", scene.camera.global_position, Vector3(0, 3.0, 13.0))
	g = scene._air[-1]
	g.fuse = 9.0
	g.sank.connect(func(what: Thrown) -> void: fell[0] = int(what.global_position.z))
	w.select(w.carried[0])
	await frames(40)
	w.drop()
	var gun: Pickup = scene._pickups[-1]
	gun.speed = Vector3(0, 3.0, 7.0)
	gun.sank.connect(func(where: Vector3) -> void: fell[1] = int(where.z))
	p.elevation = -4.0
	w.select("tern")
	await frames(50)
	var wet: Array[int] = [0, 0]
	w.into_sea.connect(func(_a: Vector3, _b: Vector3) -> void: wet[0] += 1)
	w.impact.connect(func(_a: Dictionary, _b: Vector3, _c: bool) -> void: wet[1] += 1)
	p.elevation = -1.0
	w.trigger = true
	await frames(2)
	w.trigger = false
	await frames(120)
	check("a grenade (%d m) and a gun (%d m) fly over the edge and sink" % fell, fell[0] > 23 and fell[1] > 22 and not is_instance_valid(g))
	check("a bullet goes on into the sea", wet[0] == 1 and wet[1] == 0)
	p.elevation = 0.0

## Living eyes, the shock of a blast, and the viewer that takes a fighter apart.
func _living_people() -> void:
	var foe: PracticeTarget = scene.targets.filter(func(t: PracticeTarget) -> bool: return t.character == "wei_zhentao")[0]   # the first characters have no living eyes yet
	foe._stand_up()
	foe.frozen = true
	_open_line(foe, 6.0)
	scene.player.heading = 90.0
	foe.rotation.y = -PI * 0.5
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
	var side: Vector3 = foe.global_position + foe.global_basis * Vector3(3.0, 1.6, 3.0)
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
	v.closed.emit()
	check("the viewer closes", not v.visible)

## The C4: only on the two sites, only while the button is held, and only one of it.
func _charge() -> void:
	var w: Weapons = scene.weapons
	for t: PracticeTarget in scene.targets:
		scene._let_fight(t, false)
	if scene.loose:   # it still lies where the player went down in an earlier test
		scene._charge_back()
	scene.respawn()
	await frames(10)
	check("the C4 is the sixth thing in training", w.carried.size() == 6 and w.carried[5] == "c4" and w.has("c4"))
	scene._swap("c4")
	await frames(45)
	w.trigger = true
	await frames(30)
	check("away from the sites nothing happens, and a word says where to go", w._plant == 0.0 and scene.charge == null and scene.hud._word.contains("site A or B"))
	w.trigger = false
	for site: String in SpiceDepot.SITES:
		var c: Vector2 = (SpiceDepot.SITES[site] as Rect2).get_center()
		scene.player.position = Vector3(c.x, 0.1, c.y)
		scene.player.velocity = Vector3.ZERO
		scene.player.elevation = -30.0
		scene.player.move = Vector2.ZERO
		await frames(20)
		w.trigger = true
		await frames(90)
		var half: float = w.plant_progress()
		scene.player.move = Vector2(0, -1)
		var here: Vector3 = scene.player.position
		await frames(20)
		var kneels: bool = scene.player.eye < 1.3 and scene.player.position.distance_to(here) < 0.05
		w.trigger = false
		scene.player.move = Vector2.ZERO
		# The hands go back in one calm move: no turning round on the way, and nothing that jumps.
		var was: Vector3 = Vector3.ZERO
		var last: Vector3 = w._right_now.at.origin
		var turns: int = 0
		var most: float = 0.0
		for i: int in 60:
			await process_frame
			var step: Vector3 = w._right_now.at.origin - last
			last = w._right_now.at.origin
			most = maxf(most, step.length())
			if step.length() > 0.0006 and was.length() > 0.0006 and step.dot(was) < 0.0:
				turns += 1
			was = step
		check("the hand goes back without a tremor: it turns round %d times, and %.1f cm in one picture at most" % [turns, most * 100.0], turns == 0 and most < 0.03)
		check("site %s: half set (%.0f%%), kneeling on the spot, and letting go gives it up" % [site, half * 100.0], half > 0.3 and half < 0.7 and kneels and scene.charge == null and w._plant == 0.0 and w.has("c4") and not scene.player.kneeling)
		w.trigger = true
		var time: float = 0.0
		var bent: float = 0.0
		var shown: Array[String] = []
		while scene.charge == null and time < 6.0:
			time += 1.0 / 60.0
			await physics_frame
			await process_frame
			if w.current == "c4":   # not the rifle that comes up afterwards
				bent = maxf(bent, w.hands.bent["r"])
				if shown.is_empty() or shown[-1] != w._displayed:
					shown.append(w._displayed)
		w.trigger = false
		await frames(5)
		check("then it lies on the floor of site %s after %.1f s, and the bag is empty" % [site, time], scene.charge != null and scene.charge.site == site and absf(scene.charge.global_position.y) < 0.12 and absf(time - float(Items.weapon("c4")["plant"])) < 0.2 and not w.has("c4") and w.current != "c4")
		var digits: RegEx = RegEx.create_from_string("^[0-9]{4}$")
		check("the display showed one more digit with every key %s, those of the code %s" % [shown, w.code], shown == ["----", w.code.left(1) + "---", w.code.left(2) + "--", w.code.left(3) + "-", w.code] and digits.search(w.code) != null)
		check("the wrist that types bends %.0f degrees at most" % bent, bent > 1.0 and bent < 25.0)
		await frames(200)
		check("nothing else happens: no countdown and no harm", scene.charge != null and scene.health == 100.0)
		scene.respawn()
		check("a new life does not bring a second one", not w.has("c4"))
		# Walk up to it, look at it, take it back.
		scene.player.position = scene.charge.global_position + Vector3(1.0, 0.1, 0.0)
		scene.player.heading = -90.0
		await frames(3)
		var to: Vector3 = scene.charge.global_position - scene.camera.global_position
		scene.player.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
		await frames(5)
		var offered: bool = scene.hud.offer.contains("C4")
		check("E takes it back", offered and scene.take_aimed() and scene.charge == null and w.has("c4") and w.current == "c4")
		await frames(45)
	await _charge_dropped()
	scene.respawn()

## G drops the C4, it waits for ever, no bot wants it, E takes it, and it stays where its carrier goes down.
func _charge_dropped() -> void:
	var w: Weapons = scene.weapons
	scene.respawn()
	scene.player.position = Vector3(-17.0, 0.1, -4.6)
	scene.player.elevation = -20.0
	scene._swap("c4")
	await frames(45)
	var guns: int = scene._pickups.size()
	check("G drops the C4, and the gun comes up", w.drop() and not w.has("c4") and w.is_gun() and scene.loose != null)
	await frames(120)
	var box: Pickup = scene.loose
	check("it lies flat on the ground %.3f m high, and the small map shows where" % box.global_position.y, box.resting and box._model.global_basis.y.y > 0.999 and box.global_position.y > 0.02 and box.global_position.y < 0.12 and scene.hud.minimap.charge == box)
	check("it is not one of the guns that bots look for", scene.guns_on_ground().size() == guns and not scene.guns_on_ground().has(box))
	box.age = Pickup.KEEP * 3.0
	for i: int in Practice.ON_GROUND + 2:
		scene.put_down("tern", 1, 1, Transform3D(Basis.IDENTITY, Vector3(-14.0, 0.5, -4.0)), Vector3.ZERO)
	await frames(30)
	check("it does not disappear with time, and not under many guns", is_instance_valid(box) and scene.loose == box)
	for q: Pickup in scene._pickups.duplicate():
		scene._pickups.erase(q)
		q.queue_free()
	await _look_at_floor(box.global_position)
	var offered: bool = scene.hud.offer.contains("C4")
	check("E takes it, and it is in the hands", offered and scene.take_aimed() and scene.loose == null and w.current == "c4" and w.has("c4"))
	await frames(45)
	# Down with it in the bag.
	scene.player.position = Vector3(-17.0, 0.1, -4.6)
	scene._swap("ironhorn")
	await frames(30)
	scene.safe = 0.0
	scene.hurt_player(500.0)
	await frames(90)
	check("whoever goes down leaves it there", scene.loose != null and scene.loose.resting and scene.loose.global_position.distance_to(Vector3(-17.0, 0.0, -4.6)) < 1.6)
	scene.respawn()
	await frames(5)
	check("and has none in the next life", not w.has("c4") and scene.loose != null)
	# The sea gives it back.
	scene.loose.global_position = Vector3(0.0, SpiceDepot.SEA + 0.2, 60.0)
	scene.loose.resting = false
	scene.loose.speed = Vector3(0, -3, 0)
	await frames(30)
	check("the sea gives it back", scene.loose == null and w.has("c4") and scene.charge == null)

func _look_at_floor(what: Vector3) -> void:
	scene.player.position = what * Vector3(1, 0, 1) + Vector3(1.0, 0.1, 0.0)
	await frames(3)
	var to: Vector3 = what - scene.camera.global_position
	scene.player.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
	await frames(5)

## Every sprayed arrow points to the side where the shortest way to its letter goes, and lies on a wall from corner to corner.
func _signs() -> void:
	var nav: BotNav = scene.squad.nav
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var wrong: Array[String] = []
	var letters: Dictionary = {"A": 0, "B": 0}
	for s: Array in SpiceDepot.SIGNS:
		var out: Vector3 = s[1]
		var right: Vector3 = Vector3.UP.cross(out)
		letters[s[2]] += 1
		for x: float in [-0.5, 0.0, 0.5]:
			for y: float in [-0.5, 0.5]:
				var at: Vector3 = (s[0] as Vector3) + right * x * SpiceDepot.SIGN_SIZE.x * 0.96 + Vector3.UP * y * SpiceDepot.SIGN_SIZE.y * 0.96
				var hit: Dictionary = space.intersect_ray(Ray.make(at + out * 0.6, at - out * 0.3))
				if hit.is_empty() or absf(((hit["position"] as Vector3) - (s[0] as Vector3)).dot(out)) > 0.12:
					wrong.append("%s at %s hangs over" % [s[2], s[0]])
		var from: Vector3 = nav.place(nav.nearest((s[0] as Vector3) * Vector3(1, 0, 1) + out * 1.6))
		var c: Vector2 = (SpiceDepot.SITES[s[2]] as Rect2).get_center()
		var gone: float = 0.0
		var last: Vector3 = from
		var side: float = 0.0
		for p: Vector3 in nav.way(from, Vector3(c.x, 0, c.y)):
			var step: Vector3 = p - last
			var part: float = minf(step.length(), 5.0 - gone)
			if step.length() > 0.001:
				last += step.normalized() * part
			gone += part
			side = (last - from).dot(right)
			if gone >= 4.99:
				break
		if side * float(s[3]) < 1.0:
			wrong.append("%s at %s: the way goes %.1f m to the right" % [s[2], s[0], side])
	check("all %d sprayed signs lie on a wall and point the right way %s" % [SpiceDepot.SIGNS.size(), wrong], wrong.is_empty() and letters["A"] >= 5 and letters["B"] >= 5)

## The trial version: ghost mode, all characters, and people who walk round the player.
func _trial() -> void:
	var p: Player = scene.player
	var g: Ghost = scene.ghost
	p.global_position = Vector3(-17.0, 0.1, -4.6)
	p.heading = 88.0
	p.elevation = -5.0
	scene.haunt(Ghost.REAR)
	await frames(30)
	var back: Vector3 = scene.camera.global_position - p.global_position
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(p.heading)) * Vector3.FORWARD
	check("the ghost camera stands %.1f m behind the player, who can be seen" % -back.dot(ahead), back.dot(ahead) < -0.6 and g.body.visible and not scene.weapons.visible)
	var before: float = scene.health
	scene.hurt_player(60.0)
	check("a ghost cannot be hurt", scene.health == before)
	scene.haunt(Ghost.FREE)
	g._speed = Vector3(0, 6, 0)
	await frames(20)
	check("the free camera leaves the body behind", scene.camera.global_position.distance_to(p.global_position) > 2.0 and g.body.global_position.distance_to(p.global_position) < 0.05)
	scene.haunt(Ghost.FREE + 1)
	await frames(3)
	check("after that the player looks through their own eyes again", g.state == Ghost.OFF and scene.weapons.visible and not g.body.visible and scene.camera.global_position.distance_to(p.global_position + Vector3.UP * p.eye) < 0.1)
	var seen: Dictionary = {}
	for t: PracticeTarget in scene.targets:
		seen[t.character] = true
	check("training shows all %d characters" % seen.size(), seen.size() == People.open().size() and seen.size() >= 4)
	Trial.forced = 0
	check("the real game has %d characters and no ghost key" % People.open().size(), People.open().size() == 4 and not Controls.shown().any(func(a: Array) -> bool: return a[0] == "ghost"))
	scene.haunt(Ghost.REAR)
	check("the real game has no ghost mode", g.state == Ghost.OFF)
	Trial.forced = -1
	# Somebody walks towards the player, who does not move.
	var walker: PracticeTarget = scene.targets[2]
	for t: PracticeTarget in scene.targets:
		t.frozen = t != walker
		if t != walker:
			t.position = Vector3(0, -30, 0)
	walker._stand_up()
	var passed: int = 0
	var turned: int = 0
	var closest: float = 9.0
	var places: int = 0
	for lane: String in scene.map.paths:
		var line: PackedVector3Array = scene.map.paths[lane]
		walker.route = line
		for part: float in [0.25, 0.45, 0.65]:
			var at: float = floorf(line.size() * part)
			walker.going = 1.0
			walker.progress = at - 5.0
			walker.position = walker.point_at(walker.progress)
			walker.aside = Vector3.ZERO
			walker._stuck = 0.0
			p.global_position = walker.point_at(at) + Vector3.UP * 0.05
			p.velocity = Vector3.ZERO
			places += 1
			for i: int in 420:
				await process_frame
				closest = minf(closest, Vector2(walker.position.x - p.position.x, walker.position.z - p.position.z).length())
				if walker.progress > at + 1.5:
					passed += 1
					break
				if walker.going < 0.0 and walker.progress < at - 2.5:
					turned += 1
					break
				if i == 419:
					print("  stuck in ", lane, " at ", at, " walker ", walker.position, " player ", p.position, " going ", walker.going, " round ", walker._round, " stuck ", walker._stuck, " aside ", walker.aside, " progress ", walker.progress)
	check("a walker finds a way round the player: %d passed, %d turned back, of %d; never closer than %.2f m" % [passed, turned, places, closest], passed + turned == places and passed >= places / 2 and closest > 0.6)
	walker.frozen = true
	walker.position = Vector3(0, -30, 0)
	await scene.check.run(0.1)
	check("the graphics check measures %d things and puts everything back" % scene.check.results.size(), scene.check.results.size() == GraphicsCheck.STEPS.size() and scene.map.visible and is_equal_approx(scene.weapons.scale.x, Weapons.VIEW_SCALE) and scene.weapons.arms_drawn and scene.weapons.gun_drawn and p.remote)
	scene.menu.visible = false
	await _looking_over()
	# The menu.
	scene.menu.ask_to_leave()
	check("leaving asks first", scene.menu._leave.visible)
	scene.menu._leave.visible = false
	scene.menu.limit = 30
	scene.menu._store()
	check("the frame limit is kept and used", Engine.max_fps == 30)
	scene.menu.limit = 0
	scene.menu._store()

## Alt turns the weapon to both sides; anything else ends it.
func _looking_over() -> void:
	var w: Weapons = scene.weapons
	scene.menu.visible = false
	w.refill(Weapons.ALL)
	var bad: Array[String] = []
	for id: String in Weapons.ALL:
		w.carried[0] = id
		w.select(id, true)
		await frames(45)
		var home: Vector3 = w._views[id].transform.basis * Vector3.FORWARD
		w.inspect()
		var least: float = 0.0
		var most: float = 0.0
		for i: int in int(Weapons.INSPECT * 60.0) + 30:
			await physics_frame
			var now: Vector3 = w._views[id].transform.basis * Vector3.FORWARD
			var side: float = rad_to_deg(atan2(now.x, -now.z) - atan2(home.x, -home.z))
			least = minf(least, side)
			most = maxf(most, side)
		if least > -30.0 or most < 30.0 or w.inspecting >= 0.0 or (w._views[id].transform.basis * Vector3.FORWARD).distance_to(home) > 0.05:
			bad.append("%s %.0f %.0f" % [id, least, most])
	check("Alt shows both sides of all %d weapons, and they come back %s" % [Weapons.ALL.size(), bad], bad.is_empty())
	w.carried[0] = "ironhorn"
	w.select("ironhorn", true)
	await frames(45)
	var ended: Array[bool] = []
	for way: int in 3:
		w.inspect()
		await frames(40)
		var began: bool = w.inspecting > 0.4
		var before: int = w.shots
		if way == 0:
			w.trigger = true
		elif way == 1:
			w.want_aim = true
		else:
			w.reload()
		await frames(3)
		ended.append(began and w.inspecting < 0.0 and (way != 0 or w.shots > before))
		w.trigger = false
		w.want_aim = false
		await frames(60)
	check("shooting, aiming and reloading end the look at once %s" % [ended], ended == [true, true, true])
	w.inspect()
	check("no look while the magazine is out", w.inspecting < 0.0)
	await frames(200)

## Puts the player and the target on the first open line of this length along the map.
func _open_line(t: PracticeTarget, length: float) -> void:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var room: CapsuleShape3D = CapsuleShape3D.new()
	room.radius = 0.5
	room.height = 1.7
	for zi: int in 80:
		for xi: int in 60:
			var from: Vector3 = Vector3(-29.0 + xi * 0.5, 0, 21.0 - zi * 0.5)
			var to: Vector3 = from + Vector3(length, 0, 0)
			if to.x > 29.0:
				break
			var open: bool = true
			for spot: Vector3 in [from, to]:
				var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
				q.shape = room
				q.transform.origin = spot + Vector3.UP * 0.95
				open = open and space.intersect_shape(q, 1).is_empty()
			for offset: float in [-0.35, 0.0, 0.35]:
				for height: float in [0.6, 1.25, 1.8]:
					if open:
						open = space.intersect_ray(Ray.make(from + Vector3(0, 1.69, 0), to + Vector3(0, height, offset))).is_empty()
			if open:
				scene.player.global_position = from + Vector3.UP * 0.05
				t.position = to
				return
	check("an open line of %d m exists" % length, false)
