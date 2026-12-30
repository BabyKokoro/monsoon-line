extends SceneTree
## Fighters with a mind, on the map, in the poses they fight in. what: a part of the name of a pose, or nothing for all.
var out: String = OS.get_environment("OUT")
var s: Practice
func _initialize() -> void:
	go()
## Somewhere with free floor all around, so that nothing hides the fighter.
func _open_place(wide: float) -> Vector3:
	for x: int in range(-26, 27):
		for z: int in range(-19, 18):
			var free: bool = true
			for i: int in 16:
				for far: float in [wide * 0.4, wide * 0.7, wide]:
					free = free and s.squad.nav.can_stand(Vector3(x + cos(TAU * i / 16.0) * far, 0, z + sin(TAU * i / 16.0) * far))
			if free:
				return Vector3(x, 0, z)
	return _open_place(wide - 0.3)
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + n + ".png")
	print("SHOT ", n)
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
	var at: Vector3 = _open_place(4.0)
	for who: int in [0, 5, 3] if OS.get_environment("ONLY") != "new" else [0, 5]:
		var t: PracticeTarget = s.targets[who]
		for pose: Array in [["carry", 0], ["aim", 0], ["crouch", 0], ["up", 0], ["load", 0.42], ["load_mag", 0.14], ["pull", 0.56], ["swing", 0.67], ["let_go", 0.735], ["follow", 0.84], ["after", 0.93], ["low", 0.56], ["low_go", 0.735], ["low_after", 0.9], ["pistol", 0], ["cut_from", 0.09], ["cut_to", 0.26], ["stab_from", 0.09], ["stab_to", 0.26], ["bolt", 0.35], ["bolt_back", 0.54], ["safe", 0]]:
			var ask: String = OS.get_environment("ONLY")
			if ask and not String(pose[0]).contains(ask) and not (ask == "throw" and float(pose[1]) > 0.5) and not (ask == "new" and pose[0] in ["pistol", "cut_from", "cut_to", "stab_from", "stab_to", "bolt", "bolt_back", "safe", "load", "load_mag"]): continue
			t._stand_up(); t.fights = true
			t.position = at; t.rotation.y = 0.0
			var b: Bot = t.brain
			b.reborn()
			var n: int = 90
			var way: String = pose[0]
			t.hold("tern" if way == "pistol" else ("kelp_knife" if way.begins_with("cut") or way.begins_with("stab") else ("heron" if way.begins_with("bolt") else ["ironhorn", "heron", "ironhorn", "bulkhead", "ironhorn", "swiftlet"][who])))
			t.arms.stabs = way.begins_with("stab")
			if way == "safe": Fading.put_on(t)
			t.arms.start_throw("squall", String(pose[0]).begins_with("low")) if float(pose[1]) > 0.5 and not String(pose[0]).begins_with("bolt") else null
			for i: int in n:
				b.crouched = pose[0] == "crouch"
				t.arms.want_aim = pose[0] in ["aim", "crouch", "up", "pistol", "bolt", "bolt_back", "safe", "load", "load_mag"]
				b.yaw = 0.0; b.pitch = 0.35 if pose[0] == "up" else 0.0
				t.arms.pitch = b.pitch
				if way.begins_with("load"): t.arms.loading = pose[1]
				if t.arms.throwing >= 0.0: t.arms.throwing = pose[1]
				if way.begins_with("cut") or way.begins_with("stab"): t.arms.slashing = pose[1]
				if way.begins_with("bolt"): t.arms.bolting = pose[1]
				t.arms.tick(1.0 / 60.0)
				t._go(1.0 / 60.0)
				t.arms.lean()
				await process_frame
			var cam: Camera3D = s.camera
			cam.fov = 40
			for side: Array in [["front", Vector3(1.0, 1.3, 3.2)], ["side", Vector3(3.3, 1.3, 0.3)]]:
				cam.global_position = at + side[1]
				cam.look_at(at + Vector3(0, 1.0, 0))
				await snap("bots_%d_%s_%s" % [who, pose[0], side[0]])
			Fading.take_off(t)
			t.fights = false; t.position = Vector3(0, -30, 0)
	quit()
