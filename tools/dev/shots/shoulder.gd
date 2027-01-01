extends SceneTree
## A fighter with every gun as others see him: level without the sights, on them, running, kneeling, stepping aside, loading, and at the bolt.
## ONLY: a part of the name of a weapon, and behind a colon the poses, as "tern:run,loads".
## Prints how far the eye is from the line of the sights, where the gun points, and how far the wrists bend.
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
	var ask: PackedStringArray = OS.get_environment("ONLY").split(":")
	var at: Vector3 = Vector3(-17.0, 0, -4.6)   # open ground to the east
	var east: Basis = Basis(Vector3.UP, PI * 0.5)
	var who: int = -1
	for id: String in Shoulder.AIM:
		who += 1
		if not id.contains(ask[0]): continue
		var t: PracticeTarget = s.targets[[0, 5, 3, 6, 1][who]]
		t._stand_up(); t.fights = true
		var b: Bot = t.brain
		b.reborn()
		t.hold(id)
		b.data = Items.weapon(id)
		for pose: String in ["level", "sights", "low", "run", "strafe", "loads", "bolt", "pump"]:
			if pose == "bolt" and id != "heron" or pose == "pump" and id != "bulkhead" or (ask.size() > 1 and not ask[1].split(",").has(pose)): continue
			t.position = at; t.velocity = Vector3.ZERO
			t.arms.reset(); t.arms._swapped = 1.0
			t.face(PI * 0.5)
			for i: int in 62:
				b.yaw = PI * 0.5; b.pitch = 0.0
				b.crouched = pose == "low"
				t.arms.want_aim = pose in ["sights", "low", "strafe", "bolt"]
				t.arms.scoped = true
				t.arms.loading = 0.34 if pose == "loads" else -1.0
				t.arms.bolting = 0.55 if pose == "bolt" else 0.34 if pose == "pump" else -1.0
				b.wish = b.pressed(east * (Vector3(0, 0, 1) if pose == "run" else Vector3(1, 0, 0)), Player.RUN) if pose in ["run", "strafe"] else Vector3.ZERO
				t.arms.tick(1.0 / 60.0)
				t._go(1.0 / 60.0)
				t.arms.lean()
				t._find_eyes()
				t.show_for(3.0)   # the full model, as anyone this near sees it
				await process_frame
			var here: Vector3 = t.position
			var bones: Skeleton3D = t.skeleton
			var m: Dictionary = Hold.meta(id)
			var from: Vector3 = t.gun.global_transform * Weapons._vec(m["sight"])
			var along: Vector3 = (t.gun.global_basis * Weapons._vec(m["forward"])).normalized()
			var off: Vector3 = (t.eye_now() - from) - along * (t.eye_now() - from).dot(along)
			print("SHOT %-9s %-7s eye %.1f cm off the line, %.0f cm behind the sight; gun points %.1f degrees up, %.1f aside; wrists %.0f %.0f" % [id, pose, off.length() * 100.0, -(t.eye_now() - from).dot(along) * 100.0, rad_to_deg(asin(along.y)), rad_to_deg(angle_difference(b.heading(), atan2(along.x, along.z))), Hold.wrist_bend(bones, "r"), Hold.wrist_bend(bones, "l")])
			s.camera.fov = 34
			for side: Array in [["left", Vector3(3.3, 1.45, 0.35)], ["right", Vector3(-3.0, 1.55, 1.3)], ["front", Vector3(0.9, 1.5, 3.2)]]:
				s.camera.global_position = here + east * side[1]
				s.camera.look_at(here + Vector3(0.1, 0.98, 0))
				await snap("%s_%s_%s" % [id, pose, side[0]])
		t.fights = false; t.position = Vector3(0, -30, 0)
	quit()
