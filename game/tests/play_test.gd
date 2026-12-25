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
	t.down = -1.0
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
