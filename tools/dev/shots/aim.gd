extends SceneTree
## What the player holds, from the hip and while aiming. what: ids with commas, all guns when empty.
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 3: await process_frame
	root.scaling_3d_scale = 1.0
	root.msaa_3d = Viewport.MSAA_4X
	for i: int in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + n + ".png")
	print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
func go() -> void:
	seed(5)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	for t: PracticeTarget in s.targets: t.visible = false
	s.player.global_position = Vector3(-12.0, 0.05, 1.0)
	s.player.heading = 80
	s.hud.visible = false
	s.weapons.refill(Weapons.ALL)
	var only: String = OS.get_environment("ONLY")
	for id: String in (Array(only.split(",")) if only else ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]):
		s.weapons.carried[0] = id
		s.weapons.select(id, true)
		for i: int in 60: await process_frame
		await snap("aim_%s_0" % id)
		s.weapons.want_aim = true
		for i: int in 45: await process_frame
		await snap("aim_%s_1" % id)
		s.weapons.want_aim = false
		for i: int in 40: await process_frame
	quit()
