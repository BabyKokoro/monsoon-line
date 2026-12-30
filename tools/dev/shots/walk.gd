extends SceneTree
## A strip of somebody walking: front, side and back, 12 pictures of one cycle. what: straight, turn, or a way in degrees and a speed for a body moved by hand: 90,2.65 (left), 180,2.65 (back), 0,5.4 (running).
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func go() -> void:
	seed(5)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	var what: String = OS.get_environment("ONLY") if OS.get_environment("ONLY") else "straight"
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	s.crowd.every_frame = true
	s.hud.visible = false
	s.weapons.visible = false
	var eye: Camera3D = Camera3D.new()
	root.add_child(eye)
	eye.fov = 34.0
	s.player.global_position = Vector3(0, 0.05, 40)
	var t: PracticeTarget = s.targets[2]
	for o: PracticeTarget in s.targets: o.frozen = o != t
	var best: float = 0.0
	var at: float = 0.0
	for k: int in range(6, t.route.size() - 14):   # the straightest or the most winding piece of its way
		var turn: float = 0.0
		for j: int in 8: turn += absf((t.point_at(k + j + 1) - t.point_at(k + j)).signed_angle_to(t.point_at(k + j + 2) - t.point_at(k + j + 1), Vector3.UP))
		if what == "turn" and turn > best or what != "turn" and 9.0 - turn > best:
			best = turn if what == "turn" else 9.0 - turn
			at = k
	t.going = 1.0
	t.progress = at - 2.0
	t.position = t.point_at(t.progress)
	var by: Vector3 = Vector3.ZERO
	if what.contains(","):   # out on the open pier, turned towards the sea
		by = Basis(Vector3.UP, deg_to_rad(what.split(",")[0].to_float())) * Vector3.BACK * what.split(",")[1].to_float() / 60.0
		s.targets.erase(t)
		t.rotation.y = 0.0
		t.position = Vector3(0, 0, 60)
	for i: int in 55:
		await process_frame
		if by != Vector3.ZERO: t.stride(by, 1.0 / 60.0)
	var sheet: Image = Image.create(12 * 160, 3 * 300, false, Image.FORMAT_RGB8)
	for i: int in 12:
		for k: int in 3:
			await process_frame
			if by != Vector3.ZERO:
				t.position += by
				t.stride(by, 1.0 / 60.0)
		for v: int in 3:
			var way: Vector3 = [t.global_basis.z, t.global_basis.x, -t.global_basis.z][v]
			eye.global_position = t.global_position + way * 3.6 + Vector3.UP * 0.9
			eye.look_at(t.global_position + Vector3.UP * 0.9)
			eye.make_current()
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			var p: Image = root.get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			var high: int = p.get_height()
			p = p.get_region(Rect2i((p.get_width() - high * 8 / 15) / 2, 0, high * 8 / 15, high))
			p.resize(160, 300, Image.INTERPOLATE_LANCZOS)
			p.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(p, Rect2i(0, 0, 160, 300), Vector2i(i * 160, v * 300))
	sheet.save_png(out + "walk_%s.png" % what.replace(",", "_"))
	print("SHOT walk_", what)
	quit()
