extends SceneTree
## A crouched body from four sides, with the knees and the boots in the middle of the picture. what: a character
var out: String = OS.get_environment("OUT")
func _initialize() -> void: go()
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
	var who: PackedStringArray = OS.get_environment("ONLY").split(",")
	var cam: Camera3D = Camera3D.new(); s.add_child(cam); cam.fov = 40.0
	for t: PracticeTarget in s.targets: t.frozen = true
	for id: String in who:
		var b: PracticeTarget = null
		for t: PracticeTarget in s.targets:
			t.position = Vector3(0, -30, 0)
			if t.character == id: b = t
		if b == null:
			print("SHOT nobody is ", id); continue
		b.safe = 0.0; Fading.take_off(b)
		s.player.position = Vector3(0, -60, 0)
		b.brain.fixed = "heron"; b.brain.reborn(); b.fights = true
		b.position = Vector3(-6, 0, 2); b.rotation.y = 0.6; b.brain.yaw = 0.6
		for i: int in 120:
			b.brain.crouched = true; b.arms.want_aim = true
			b.arms.tick(1.0 / 60.0); b._go(1.0 / 60.0); b.arms.lean()
			await process_frame
		for k: int in 4:
			var a: float = b.rotation.y + [PI * 0.5, -PI * 0.5, 0.35, PI * 0.8][k]
			cam.position = b.position + Vector3(sin(a) * 1.5, 0.55, cos(a) * 1.5); cam.look_at(b.position + Vector3.UP * 0.33); cam.make_current()
			RenderingServer.render_loop_enabled = true
			for i: int in 3: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out + "kneel_%s_%d.png" % [id, k])
			RenderingServer.render_loop_enabled = false
		print("SHOT ", id, " sink ", b.sink, " split ", b.split)
	quit()
