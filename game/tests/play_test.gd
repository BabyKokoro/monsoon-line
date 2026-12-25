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
	for lane: String in scene.map.paths:
		var line: PackedVector3Array = scene.map.paths[lane]
		check("player can run the whole %s lane" % lane, await _follow(line, 40.0))
	check("player can climb to the loft and come down the other side", await _follow(PackedVector3Array([Vector3(-24, 0, -9.5), Vector3(-21, 0, -9.6), Vector3(-21, 0, -14.5), Vector3(-9.2, 0, -14.8), Vector3(-9.2, 0, -19.1), Vector3(-11.4, 0, -19.3), Vector3(-11.4, 0, -20.7), Vector3(-6, 0, -20.7), Vector3(-3.6, 3.2, -20.4), Vector3(-3.4, 3.2, -17.0), Vector3(3.4, 3.2, -17.0), Vector3(3.6, 3.2, -20.4), Vector3(6, 0, -20.7), Vector3(11.6, 0, -20.7)]), 40.0))
	await _shooting()
	await _fists_and_grenades()
	await _people()
	await _next_life()
	quit(1 if failed > 0 else 0)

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
	while t.down < 0.0 and ticks < 120:
		await physics_frame
		ticks += 1
	w.trigger = false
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
	var worst: float = 0.0
	var sunk: float = 9.0
	var dropped: bool = true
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
			if not bone.begins_with("calf"):
				worst = maxf(worst, y)
		dropped = dropped and t.gun.global_position.distance_to(t.global_position) < 4.0 and absf(t.gun.global_position.y - t._ground) < 0.5 and t.gun.get_parent() == t.get_parent()
	check("fallen bodies lie flat (highest %.2f m, lowest %.2f m)" % [worst, sunk], worst < 0.42 and sunk > -0.06)
	check("the gun leaves the hand and lands on the ground", dropped)
	while t.down >= 0.0:
		await physics_frame
	check("the gun is back in the hand afterwards", t.gun.get_parent() == t._gun_home)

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
		var full: float = w.reloading
		for i: int in 900:
			await physics_frame
			moved = maxf(moved, (w._parts[id]["arm_l"] as Node3D).position.length())
			if i == 6:
				early = w.ammo[id]
			if w.reloading <= 0.0:
				break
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

## Footsteps: the player's own, quiet ones, and those of others.
func _steps(p: Player, t: PracticeTarget) -> void:
	var loud: Array[float] = []
	p.stepped.connect(func(l: float) -> void: loud.append(l))
	var line: PackedVector3Array = scene.map.paths["pier"]
	await _follow(line.slice(0, 14), 20.0)
	var run_steps: int = loud.size()
	check("running makes %d loud steps in 13 m" % run_steps, run_steps >= 5 and run_steps <= 8 and loud.min() == 1.0)
	loud.clear()
	p.want_walk = true
	await _follow(line.slice(0, 8), 20.0)
	p.want_walk = false
	check("walking quietly is much softer", loud.size() >= 2 and loud.max() < 0.4)
	var others: Array[Vector3] = []
	t.footstep.connect(func(where: Vector3) -> void: others.append(where))
	t.frozen = false
	t.progress = 6.0
	t.position = t.point_at(6.0)
	await frames(180)
	t.frozen = true
	check("others make steps where they walk (%d in 3 s)" % others.size(), others.size() >= 4 and others.all(func(o: Vector3) -> bool: return o.distance_to(t.global_position) < 12.0))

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
	check("a cut from the front takes half (%d left)" % int(foe.health), foe.health == 50.0)
	foe.health = 100.0
	foe.rotation.y = PI / 2.0
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(30)
	check("a cut from behind ends it", foe.down >= 0.0)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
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

## Nobody overlaps, and planted feet do not slide.
func _people() -> void:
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
			if last.has(s) and u > 0.10 and u < 0.40 and last[s][1] < u and last[s][1] > 0.09:
				slides.append(Vector2(f.x - last[s][0].x, f.z - last[s][0].z).length() * 60.0)
			last[s] = [f, u]
	check("nobody walks into anybody in 25 s (closest %.2f m)" % closest, closest > 0.58)
	slides.sort()
	var usual: float = slides[slides.size() / 2]
	check("a planted foot stays put (usually %.2f m/s, 90%% below %.2f m/s, body 3 m/s)" % [usual, slides[int(slides.size() * 0.9)]], usual < 0.15 and slides[int(slides.size() * 0.9)] < 0.7)

func _next_life() -> void:
	var w: Weapons = scene.weapons
	var kept: Dictionary = Loadout.chosen.duplicate()
	scene.respawn()
	var before: String = w.carried[0]
	scene.open_inventory()
	check("no shots while the inventory is open", w.locked)
	Loadout.step(0, 1)
	scene.close_inventory()
	check("a change in the inventory waits for the next life", w.carried[0] == before)
	scene.hurt_player(500.0)
	await frames(30)
	check("the player can go down", scene.away >= 0.0)
	await frames(180)
	check("and comes back with the new weapon and full health", scene.away < 0.0 and scene.health == 100.0 and w.carried[0] == Loadout.chosen["main"] and w.carried[0] != before)
	while Loadout.chosen["main"] != kept["main"]:
		Loadout.step(0, 1)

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
