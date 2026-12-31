extends SceneTree
## The menu with the side, the start as a Terrorist, the ghost with the weapon of the player, and a bot that loads behind something.
func _initialize() -> void: go()
func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "sense_" + name + ".png")
func go() -> void:
	var file: ConfigFile = ConfigFile.new(); file.load(Menu.FILE); file.set_value("training", "side", 1); file.save(Menu.FILE)
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	await snap("menu")
	s.player.remote = true
	s.start(); s.respawn()
	for t: PracticeTarget in s.targets: t.frozen = true; t.position = Vector3(0, -30, 0)
	for i: int in 110: await physics_frame
	await snap("terrorist")
	for id: String in ["heron", "bulkhead"]:
		s.weapons.refill(Weapons.ALL); s.weapons.select(id)
		for i: int in 50: await physics_frame
		s.haunt(Ghost.REAR)
		for i: int in 40: await physics_frame
		var side: Camera3D = Camera3D.new(); s.add_child(side); side.fov = 45.0
		var body: Node3D = s.ghost.body
		side.global_position = body.global_position + body.global_basis * Vector3(1.9, 1.5, 2.1); side.look_at(body.global_position + Vector3.UP * 1.05); side.make_current()
		await process_frame
		side.make_current()
		await snap("ghost_" + id)
		side.queue_free()
		s.haunt(Ghost.OFF)
	var b: PracticeTarget = s.targets[0]
	s.player.position = Vector3(0, -60, 0); s.hud.visible = false; s.weapons.visible = false
	s.squad.level = "expert"; s.menu.enemies_shoot = true; s.menu.enemies_walk = true; s._apply_settings()
	for t: PracticeTarget in s.targets: t.frozen = t != b
	b.brain.fixed = "ironhorn"; b.brain.reborn()
	b.position = Vector3(-6, 0, 2); b.brain.rounds = 3; b.brain._suspect(Vector3(8, 0, 2), 0.95)
	var cam: Camera3D = Camera3D.new(); s.add_child(cam); cam.fov = 60.0
	for f: int in 600:
		s.player.position = Vector3(0, -60, 0); s.safe = 5.0; s.health = 100.0
		await physics_frame
		if b.brain._loading > 0.0 and b.arms.loading > 0.3 and b.velocity.length() < 0.2: break
	print("SHOT bot at ", b.position, " doing ", Bot.Doing.keys()[b.brain.doing], " loading ", b.arms.loading)
	for k: int in [4, 5]:
		var a: float = TAU * k / 6.0
		cam.position = b.position + Vector3(sin(a) * 3.6, 2.1, cos(a) * 3.6); cam.look_at(b.position + Vector3.UP * 0.9); cam.make_current()
		await process_frame
		await snap("load_%d" % k)
	quit()
