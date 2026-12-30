extends SceneTree
## Every sprayed A and B from where a player sees it.
var out_to: String = OS.get_environment("OUT")
func _initialize() -> void: go()
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps; drawn again just before each picture
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 30: await process_frame
	s.player.remote = true; s.start(); s.respawn(); s.safe = 0.0
	s.menu.enemies_shoot = false; s.menu.friends_shoot = false; s._apply_settings()
	for q: PracticeTarget in s.targets: q.frozen = true; q.position = Vector3(0, -30, 0)
	s.hud.visible = false; s.weapons.visible = false
	var n: int = 0
	for g: Array in SpiceDepot.SIGNS:
		var at: Vector3 = g[0]; var out: Vector3 = g[1]
		s.player.position = Vector3(at.x, 0.1, at.z) + out * 4.6
		s.player.heading = rad_to_deg(atan2(-out.x, out.z)); s.player.elevation = -2.0
		for i: int in 12: await process_frame
		RenderingServer.render_loop_enabled = true
		for i: int in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_to + "sign_%02d.png" % n)
		print("SHOT ", n, " ", g[2])
		n += 1
		RenderingServer.render_loop_enabled = false
	quit()
