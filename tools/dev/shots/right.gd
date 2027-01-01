extends SceneTree
## The right hand of a body from close by, as others see it in the game: on the grip of every gun, and on the bolt of the long rifle from the moment it
## leaves the grip until it is back.  Usage: sh tools/dev/shoot.sh right heron
var s: Practice
func _initialize() -> void: go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true   # needs --fixed-fps
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "right_" + n + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false
	root.msaa_3d = Viewport.MSAA_4X
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 8: await process_frame
	s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
	for t: PracticeTarget in s.targets: s._let_fight(t, false); t.frozen = true; t.position = Vector3(0, -30, 0)
	s.set_process(false); s.weapons.set_process(false)
	var light: DirectionalLight3D = DirectionalLight3D.new(); light.light_energy = 0.8; s.add_child(light)
	s.camera.near = 0.02; s.camera.fov = 44
	var t: PracticeTarget = s.targets[1]
	t.position = Vector3(-17.0, 0, -4.6); t.fights = true
	for id: String in Shoulder.AIM:
		if OS.get_environment("ONLY") != "" and not id.contains(OS.get_environment("ONLY")): continue
		t.hold(id); t.brain.data = Items.weapon(id)
		var all: Array = [["level", -1.0], ["sights", -1.0]]
		if id == "heron":
			for b: float in [0.12, 0.18, 0.24, 0.35, 0.46, 0.68, 0.84, 1.02, 1.15, 1.22]: all.append(["bolt%.2f" % b, b])
		for pose: Array in all:
			for i: int in 60:
				t.brain.yaw = 0.0; t.brain.pitch = 0.0; t.brain.wish = Vector3.ZERO
				t.arms.want_aim = pose[0] != "level"; t.arms.scoped = true; t.arms.bolting = pose[1]
				if i == 0: t.arms.reset(); t.arms._swapped = 1.0; t.face(0.0); t.arms.bolting = pose[1]
				t.arms.tick(0.0 if pose[1] >= 0.0 and i > 50 else 1.0 / 60.0)
				if pose[1] >= 0.0: t.arms.bolting = pose[1]
				t._go(1.0 / 60.0); t.arms.lean()
				await process_frame
			t.arms.tick(0.0); t.arms.lean()
			var k: Skeleton3D = t.skeleton
			var hand: Vector3 = k.global_transform * k.get_bone_global_pose(k.find_bone("middle_01_r")).origin
			var f: Vector3 = (t.gun.global_basis * Weapons._vec(Hold.meta(id)["forward"])).normalized()
			var up: Vector3 = (t.gun.global_basis * Weapons._vec(Hold.meta(id)["up"])).normalized()
			var right: Vector3 = f.cross(up).normalized()
			print("SHOT %-9s %-9s wrist %.0f" % [id, pose[0], Hold.wrist_bend(k, "r")])
			for a: Array in [["right", right + up * 0.15], ["front", right * 0.8 + f * 0.8 + up * 0.2], ["above", right * 0.5 - f * 0.25 + up]]:
				s.camera.global_position = hand + (a[1] as Vector3).normalized() * 0.62; s.camera.look_at(hand, Vector3.UP)
				light.global_basis = s.camera.global_basis
				await snap("%s_%s_%s" % [id, pose[0], a[0]])
	quit()
