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
	for t: PracticeTarget in scene.targets:
		t.frozen = true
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
		dropped = dropped and t._gun.global_position.distance_to(t.global_position) < 4.0 and absf(t._gun.global_position.y - t._ground) < 0.5 and t._gun.get_parent() == t.get_parent()
	check("fallen bodies lie flat (highest %.2f m, lowest %.2f m)" % [worst, sunk], worst < 0.42 and sunk > -0.06)
	check("the gun leaves the hand and lands on the ground", dropped)
	while t.down >= 0.0:
		await physics_frame
	check("the gun is back in the hand afterwards", t._gun.get_parent() == t._gun_home)

func _handling(w: Weapons) -> void:
	var heard: Array[String] = []
	w.sound.connect(func(id: String, _db: float) -> void: heard.append(id))
	for id: String in Weapons.SLOTS:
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
		check("%s reload: the hand moves, the sounds follow, the magazine fills late (%.2f s)" % [id, full], moved > 0.05 and early == 1 and w.ammo[id] == int(w.data["magazine"]) and wanted.all(func(s: String) -> bool: return heard.has(s)))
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
						open = space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3(0, 1.69, 0), to + Vector3(0, height, offset))).is_empty()
			if open:
				scene.player.global_position = from + Vector3.UP * 0.05
				t.position = to
				return
	check("an open line of %d m exists" % length, false)
