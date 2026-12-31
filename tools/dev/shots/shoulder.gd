extends SceneTree
## A fighter with every gun on its way to the sights: carried, ready, half way, on the sights, kneeling, and stepping aside. ONLY: a part of the name of a weapon.
## Prints how far the eye is from the line of the sights and how far the wrists bend.
var out: String = OS.get_environment("OUT")
var s: Practice
func _initialize() -> void:
	go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "shoulder_" + n + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 8: await process_frame
	s.player.remote = true
	s.start()
	s.hud.visible = false
	s.weapons.visible = false
	for t: PracticeTarget in s.targets:
		s._let_fight(t, false); t.frozen = true; t.position = Vector3(0, -30, 0)
	s.set_process(false)
	s.weapons.set_process(false)
	var at: Vector3 = Vector3(-17.0, 0, -4.6)
	var who: int = -1
	for id: String in Shoulder.AIM:
		who += 1
		if OS.get_environment("ONLY") != "" and not id.contains(OS.get_environment("ONLY")): continue
		var t: PracticeTarget = s.targets[[0, 5, 3, 6, 1][who]]
		t._stand_up(); t.fights = true
		t.position = at; t.rotation.y = 0.0
		var b: Bot = t.brain
		b.reborn()
		t.hold(id)
		for pose: Array in [["carried", 0.0, 0.0], ["ready", 1.0, 0.0], ["half", 1.0, 0.5], ["level", 1.0, Shoulder.half_up(id)], ["sights", 1.0, 1.0], ["low", 1.0, 1.0], ["bolt", 1.0, 1.0], ["strafe", 1.0, 1.0]]:
			if pose[0] == "bolt" and id != "heron": continue
			for i: int in 60:
				b.wish = Vector3(2.2, 0, 0) if pose[0] == "strafe" else Vector3.ZERO
				b.crouched = pose[0] == "low"
				b.yaw = 0.0; b.pitch = 0.0
				t.arms.want_aim = pose[2] > 0.0
				t.arms.scoped = pose[0] != "level"
				t.arms.level = 0.0 if t.arms.scoped else 1.0
				t.arms.wary = true
				t.arms.aim = pose[2]; t.arms._alert = pose[1]; t.arms._raised = pose[2]
				t.arms.bolting = 0.5 if pose[0] == "bolt" else -1.0
				t.arms._swapped = 1.0
				t.arms.tick(0.0)
				t.arms._turn = Shoulder.turned(id, t.arms.seat)
				t.gaze.free_head = pose[2] <= 0.0
				t._go(1.0 / 60.0)
				t.arms.lean()
				await process_frame
			var here: Vector3 = t.position
			var bones: Skeleton3D = t.skeleton
			var eye: Vector3 = bones.global_transform * bones.get_bone_global_pose(bones.find_bone("eye_r")).origin
			var m: Dictionary = Hold.meta(id)
			var from: Vector3 = t.gun.global_transform * Weapons._vec(m["sight"])
			var along: Vector3 = (t.gun.global_basis * Weapons._vec(m["forward"])).normalized()
			var off: Vector3 = (eye - from) - along * (eye - from).dot(along)
			print("SHOT %-9s %-8s eye %.1f cm off the line, %.0f cm behind the sight; gun points %.1f degrees up, %.1f aside; wrists %.0f %.0f" % [id, pose[0], off.length() * 100.0, -(eye - from).dot(along) * 100.0, rad_to_deg(asin(along.y)), rad_to_deg(atan2(along.x, along.z)), Hold.wrist_bend(bones, "r"), Hold.wrist_bend(bones, "l")])
			s.camera.fov = 34
			for side: Array in [["left", Vector3(3.3, 1.45, 0.35)], ["right", Vector3(-3.0, 1.55, 1.3)], ["front", Vector3(0.9, 1.5, 3.2)]]:
				s.camera.global_position = here + side[1]
				s.camera.look_at(here + Vector3(0, 0.98, 0.1))
				await snap("%s_%s_%s" % [id, pose[0], side[0]])
			if pose[0] in ["sights", "bolt"]:
				s.camera.fov = 14
				for side: Array in [["near_left", Vector3(2.6, 1.7, 0.9)], ["near_right", Vector3(-2.6, 1.65, 1.2)], ["near_front", Vector3(0.6, 1.62, 3.0)]]:
					s.camera.global_position = at + side[1]
					s.camera.look_at(at + Vector3(-0.02, 1.46, 0.27))
					await snap("%s_%s_%s" % [id, pose[0], side[0]])
		t.fights = false; t.position = Vector3(0, -30, 0)
	quit()
