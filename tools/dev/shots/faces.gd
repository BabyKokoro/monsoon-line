extends SceneTree
## Every fighter, head and whole body: the full model, and the light one that is shown from about 10 metres on.
## Usage: sh tools/dev/shoot.sh faces
var s: Practice
func _initialize() -> void: go()
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 8: await process_frame
	s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
	for t: PracticeTarget in s.targets: s._let_fight(t, false); t.frozen = true
	s.set_process(false); s.weapons.set_process(false)
	var done: Array[String] = []
	for t: PracticeTarget in s.targets:
		if done.has(t.character): continue
		done.append(t.character)
		t.map = null
		t.position = Vector3(0, 60, 0); t.face(0.0); t.relax()
		for light: bool in [false, true]:
			t.show_for(30.0 if light else 1.0)
			for side: String in ["front", "side", "body", "back"]:
				var head: Vector3 = (t.skeleton.global_transform * t.skeleton.get_bone_global_pose(t.skeleton.find_bone("head"))).origin + Vector3(0, 0.08, 0)
				s.camera.fov = 26
				s.camera.global_position = head + t.global_basis * (Vector3(0.35, 0.05, 1.3) if side == "front" else Vector3(-1.2, 0.05, 0.6)); s.camera.look_at(head)
				if side in ["body", "back"]:
					var mid: Vector3 = t.global_position + Vector3(0, 0.92, 0)
					s.camera.fov = 36
					s.camera.global_position = mid + t.global_basis * Vector3(0.9, 0.3, 3.0 if side == "body" else -3.0); s.camera.look_at(mid)
				RenderingServer.render_loop_enabled = true
				for i: int in 2: await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_environment("OUT") + "faces_%s_%s_%s.png" % [t.character, "far" if light else "near", side])
				RenderingServer.render_loop_enabled = false
		print("SHOT ", t.character)
		t.position = Vector3(0, -30, 0)
	quit()
