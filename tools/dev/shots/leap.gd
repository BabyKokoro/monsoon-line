extends SceneTree
## A bot of the highest level jumps across an opening, shoots and lands in cover: eight moments in one sheet, seen from beside the one he fights.
## Usage: sh tools/dev/shoot.sh leap "" 1280x720
var s: Practice
func _initialize() -> void: go()

func go() -> void:
	seed(4)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 12: await process_frame
	s.player.remote = true; s.start(); s.squad.level = "unreal"; s.squad.rng.seed = 4; s.hud.visible = false; s.weapons.visible = false
	s.crowd.every_frame = true
	var b: PracticeTarget = s.targets[0]
	for t: PracticeTarget in s.targets:
		t.fights = t == b; t.frozen = true
		if t != b: t.position = Vector3(0, -30, 0)
	var g: BotMap = s.squad.ground
	var sheet: Image = Image.create(4 * 480, 2 * 360, false, Image.FORMAT_RGB8)
	for k: int in 4000:
		var here: int = s.squad.rng.randi() % g.size(); var there: int = s.squad.rng.randi() % g.size()
		if g.at[here].y > 1.0 or g.at[there].y > 1.0 or g.seen(here, there) < 1.0 or g.at[here].distance_to(g.at[there]) < 6.0 or g.at[here].distance_to(g.at[there]) > 8.5 or s.squad.nav.openness(g.at[there]) < 4: continue
		b.brain.fixed = "swiftlet"; b.brain.reborn(); b.brain.grenades.clear(); Fading.take_off(b)
		b.position = g.at[here]; b.velocity = Vector3.ZERO; b.air = 0.0
		var to: Vector3 = g.at[there] - g.at[here]
		b.face(atan2(to.x, to.z)); b.brain.yaw = b.brain.heading()
		s.respawn(); s.safe = 0.0; s.weapons.visible = false
		s.player.global_position = g.at[there] + Vector3.UP * 0.05
		s.player.heading = rad_to_deg(atan2(-to.x, to.z)); s.player.elevation = -3.0
		for i: int in 30: s.health = 9000.0; b.brain._head = false; await process_frame
		b.frozen = false
		if not b.brain.sees(s.me) or not b.brain._leap_into_cover(g.at[there]): b.frozen = true; continue
		print("SHOT he jumps from %s to %s, shot at from %s" % [b.position, b.brain._jump["land"], g.at[there]])
		for i: int in 56:
			s.health = 9000.0
			if i % 7 == 0:
				print("SHOT %2d at %s, %.2f m up, %s, %s" % [i, b.position, b.air, "in view" if s.get_world_3d().direct_space_state.intersect_ray(Ray.make(s.camera.global_position, s.squad.head_of(b.number))).is_empty() else "out of sight", b.brain.plan_words()])
				RenderingServer.render_loop_enabled = true
				await process_frame
				await RenderingServer.frame_post_draw
				RenderingServer.render_loop_enabled = false
				var p: Image = root.get_texture().get_image(); p.convert(Image.FORMAT_RGB8)
				p = p.get_region(Rect2i(160, 0, 960, 720)); p.resize(480, 360, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(p, Rect2i(0, 0, 480, 360), Vector2i(i / 7 % 4 * 480, i / 28 * 360))
			await process_frame
		break
	sheet.save_png(OS.get_environment("OUT") + "leap.png")
	quit()
