extends SceneTree
## One whole step of a fighter with his gun up, from the side: eight pictures of a run ahead, and of a run to the side with "aside".
## Prints how far the feet are apart.  Usage: sh tools/dev/shoot.sh run heron   or   heron:aside
var s: Practice
func _initialize() -> void: go()
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 8: await process_frame
	s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
	for t: PracticeTarget in s.targets: s._let_fight(t, false); t.frozen = true; t.position = Vector3(0, -30, 0)
	s.set_process(false); s.weapons.set_process(false)
	var ask: PackedStringArray = OS.get_environment("ONLY").split(":")
	var t: PracticeTarget = s.targets[5]
	t.map = null   # nothing is in the way out there
	t.hold(ask[0]); t.brain.data = Items.weapon(ask[0]); t.arms.reset()
	var ground: MeshInstance3D = MeshInstance3D.new(); var plane: PlaneMesh = PlaneMesh.new(); plane.size = Vector2(60, 60); ground.mesh = plane
	var grey: StandardMaterial3D = StandardMaterial3D.new(); grey.albedo_color = Color(0.35, 0.36, 0.38); ground.material_override = grey; s.add_child(ground); ground.position = Vector3(0, 60, 0)
	t.position = Vector3(0, 60, 0); t.face(0.0); t.show_for(3.0)
	var way: Vector3 = Vector3(1, 0, 0) if ask.size() > 1 else Vector3(0, 0, 1)
	var v: Vector3 = Player.wanted(Vector2(-1 if ask.size() > 1 else 0, -1 if ask.size() == 1 else 0), Basis(Vector3.UP, PI), Player.RUN, float(t.brain.data["move_speed"]), false)
	var apart: float = 0.0; var wide: float = 0.0; var k: int = 0; var last: float = -1.0
	s.camera.fov = 34
	for i: int in 300:
		t.arms.want_aim = false
		t.arms.tick(1.0 / 60.0)
		t.position += v / 60.0; t.rotation.y = -t.arms.turned()
		t.stride(v / 60.0, 1.0 / 60.0); t.arms.lean()
		await process_frame
		if i < 120: continue
		var l: Vector3 = (t.skeleton.global_transform * t.skeleton.get_bone_global_pose(t.skeleton.find_bone("foot_l"))).origin
		var r: Vector3 = (t.skeleton.global_transform * t.skeleton.get_bone_global_pose(t.skeleton.find_bone("foot_r"))).origin
		apart = maxf(apart, absf((l - r).dot(v.normalized()))); wide = maxf(wide, absf((l - r).dot(Vector3.UP.cross(v.normalized()))))
		if k < 8 and int(t._phase * 8.0) != int(last * 8.0) and (k > 0 or int(t._phase * 8.0) == 0):
			s.camera.global_position = t.position + Vector3(-3.6, 1.25, 0.3); s.camera.look_at(t.position + Vector3(0, 0.95, 0.1))
			if ask.size() > 1: s.camera.global_position = t.position + Vector3(0.4, 1.25, 3.7); s.camera.look_at(t.position + Vector3(0, 0.95, 0))
			RenderingServer.render_loop_enabled = true
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("OUT") + "run_%s%s_%d.png" % [ask[0], "_aside" if ask.size() > 1 else "", k])
			RenderingServer.render_loop_enabled = false
			if ask.size() == 1 and k % 2 == 0:
				s.camera.global_position = t.position + Vector3(0.9, 1.3, 3.7); s.camera.look_at(t.position + Vector3(0, 0.95, 0))
				RenderingServer.render_loop_enabled = true
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_environment("OUT") + "run_%s_front_%d.png" % [ask[0], k])
				RenderingServer.render_loop_enabled = false
			k += 1
		last = t._phase
	print("SHOT %s at %.1f m/s: feet %.2f m apart along the way at most, %.2f m across it; hips turned %.0f degrees from the chest" % [OS.get_environment("ONLY"), v.length(), apart, wide, rad_to_deg(t._hip_turn)])
	quit()
