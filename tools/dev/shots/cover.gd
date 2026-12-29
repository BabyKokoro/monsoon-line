extends SceneTree
## How much of the screen the arms and the weapon cover, in percent: all of it, and the middle third where the player looks.
## what: ids with commas, all when empty. PLACE_BY=x,y,z moves the pistol for a try.
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func shot() -> Image:
	RenderingServer.render_loop_enabled = true
	for i: int in 3: await process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var i: Image = root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i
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
	for id: String in (Array(only.split(",")) if only else Weapons.ALL):
		s.weapons.carried[0] = id
		s.weapons.select(id, true)
		for aimed: bool in [false, true]:
			if aimed and not s.weapons.is_gun(): continue
			s.weapons.want_aim = aimed
			for i: int in 60: await process_frame
			root.scaling_3d_scale = 1.0
			root.msaa_3d = Viewport.MSAA_DISABLED
			s.process_mode = Node.PROCESS_MODE_DISABLED
			var a: Image = await shot()
			s.weapons.visible = false
			var b: Image = await shot()
			s.weapons.visible = true
			s.process_mode = Node.PROCESS_MODE_INHERIT
			var all: int = 0
			var mid: int = 0
			var w: int = a.get_width()
			var h: int = a.get_height()
			for y: int in range(0, h, 3):
				for x: int in range(0, w, 3):
					if a.get_pixel(x, y).is_equal_approx(b.get_pixel(x, y)): continue
					all += 1
					if x > w / 3 and x < w * 2 / 3 and y > h / 3 and y < h * 2 / 3: mid += 1
			var n: float = ceilf(w / 3.0) * ceilf(h / 3.0)
			print("SHOT %s %s covers %.1f %% of the screen, %.1f %% of the middle" % [id, "aiming" if aimed else "hip", 100.0 * all / n, 900.0 * mid / n])
			a.save_png(out + "cover_%s_%d.png" % [id, int(aimed)])
		s.weapons.want_aim = false
		for i: int in 40: await process_frame
	quit()
