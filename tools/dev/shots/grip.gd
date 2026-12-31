extends SceneTree
## Both hands of a body on every gun from close by, carried and on the sights. ONLY: a part of the name of a weapon.
var out: String = OS.get_environment("OUT")
func _initialize() -> void: go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "grip_" + n + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false
	root.msaa_3d = Viewport.MSAA_4X
	var v: ModelViewer = ModelViewer.new(); root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person("elias_marlow")
	for c: Node in v.get_children():
		if c is PanelContainer: (c as Control).visible = false
	var fill: DirectionalLight3D = DirectionalLight3D.new(); fill.light_energy = 0.9; v._view.add_child(fill)
	for id: String in Shoulder.AIM:
		if OS.get_environment("ONLY") != "" and not id.contains(OS.get_environment("ONLY")): continue
		for pose: String in ["carried", "sights"]:
			v.set_process(true); v.hold(id); v.take_aim(pose == "sights"); v.turn = 0.0
			if pose == "carried": v._alert = 0.0; v._raised = 0.0
			for i: int in 160: await process_frame
			v.set_process(false)
			var s: Skeleton3D = v.who.skeleton
			var f: Vector3 = (v.held.global_basis * Weapons._vec(Hold.meta(id)["forward"])).normalized()
			var up: Vector3 = (v.held.global_basis * Weapons._vec(Hold.meta(id)["up"])).normalized()
			var right: Vector3 = f.cross(up).normalized()
			var hr: Vector3 = s.global_transform * s.get_bone_global_pose(s.find_bone("middle_01_r")).origin
			var hl: Vector3 = s.global_transform * s.get_bone_global_pose(s.find_bone("middle_01_l")).origin
			v._camera.fov = 52; v._camera.near = 0.02
			for a: Array in [["r_right", hr, right], ["r_below", hr, right - up * 0.45 + f * 0.25], ["r_left", hr, -right + up * 0.1 + f * 0.15], ["l_left", hl, -right - up * 0.15], ["l_right", hl, right + up * 0.2], ["l_under", hl, -up + f * 0.2 - right * 0.25], ["l_front", hl, f - up * 0.2 + right * 0.35], ["l_low_right", hl, right - up * 0.6 + f * 0.5]]:
				v._camera.global_position = a[1] + (a[2] as Vector3).normalized() * 0.25; v._camera.look_at(a[1], up if a[0] != "l_under" else f)
				fill.global_basis = v._camera.global_basis
				await snap("%s_%s_%s" % [id, pose, a[0]])
	quit()
