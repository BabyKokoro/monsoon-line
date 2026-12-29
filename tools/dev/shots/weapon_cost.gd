extends SceneTree
## How long the held weapon takes to draw without a graphics card: all of it, the arms alone, the weapon alone. Only good for comparing.
func _initialize() -> void:
	go()
func cost(s: Practice, arms: bool, gun: bool, id: String) -> float:
	var took: Array[float] = []
	for on: bool in [true, false, true, false]:
		s.weapons.visible = on
		s.weapons.hands.scale = Vector3.ONE * (1.0 if arms else 0.0001)
		(s.weapons._views[id] as Node3D).scale = Vector3.ONE * (1.0 if gun else 0.0001)
		await RenderingServer.frame_post_draw
		var a: int = Time.get_ticks_usec()
		for i: int in 10: await RenderingServer.frame_post_draw
		took.append((Time.get_ticks_usec() - a) / 10000.0)
	return minf(took[0], took[2]) - minf(took[1], took[3])
func go() -> void:
	seed(5)
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	for t: PracticeTarget in s.targets: t.visible = false
	s.map.visible = false
	s.hud.visible = false
	var only: String = OS.get_environment("ONLY")
	for id: String in (Array(only.split(",")) if only else ["ironhorn"]):
		s.weapons.refill(Weapons.ALL)
		s.weapons.carried[0] = id
		s.weapons.select(id, true)
		for i: int in 40: await process_frame
		s.weapons.set_process(false)
		s.weapons.set_physics_process(false)
		root.scaling_3d_scale = 1.0
		root.msaa_3d = Viewport.MSAA_4X
		print("SHOT %s all %.0f ms, arms %.0f ms, weapon %.0f ms" % [id, await cost(s, true, true, id), await cost(s, true, false, id), await cost(s, false, true, id)])
		s.weapons.set_process(true)
		s.weapons.set_physics_process(true)
	quit()
