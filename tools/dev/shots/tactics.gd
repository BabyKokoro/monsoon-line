extends SceneTree
## The places bots choose: the marksman in the loft and what he sees, the shotgun in its corner, the menu, and a big word of the commentator.
var out: String = OS.get_environment("OUT")
var s: Practice
func _initialize() -> void:
	go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "tactics_" + n + ".png")
	print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
func wait(t: PracticeTarget, at: Vector3, to: Vector3, low: bool) -> void:
	t._stand_up(); t.fights = true; t.frozen = true
	t.position = at; t.rotation.y = atan2(to.x - at.x, to.z - at.z)
	t.brain.reborn()
	t.safe = 0.0
	Fading.take_off(t)
	t.brain.yaw = t.rotation.y
	for i: int in 80:
		t.brain.crouched = low
		t.arms.want_aim = true
		t.arms.pitch = atan2(to.y + 1.3 - at.y - t.eye_height(), Vector2(to.x - at.x, to.z - at.z).length())
		t.brain.pitch = t.arms.pitch
		t.arms.tick(1.0 / 60.0); t._go(1.0 / 60.0); t.arms.lean()
		await process_frame
## Beside and behind him, wherever there is room for the camera.
func look(t: PracticeTarget, to: Vector3, back: float, side: float, up: float) -> void:
	var f: Vector3 = ((to - t.position) * Vector3(1, 0, 1)).normalized()
	s.camera.fov = 62
	var eye: Vector3 = t.position + Vector3.UP * up
	var at: Vector3 = eye - f * back + Vector3.UP.cross(f) * side
	var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, at))
	s.camera.global_position = at if hit.is_empty() else eye.lerp(hit["position"], 0.85)
	s.camera.look_at(t.position + f * 3.0 + Vector3.UP * 1.1)
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 25: await process_frame
	s.menu.skill = 4
	s.menu.call("open") if s.menu.has_method("open") else null
	await snap("menu")
	s.player.remote = true
	s.start(); s.respawn(); s.safe = 0.0; Fading.take_off(s.weapons)
	for t: PracticeTarget in s.targets:
		t.brain.fixed = "heron" if t == s.targets[0] else "bulkhead"
		s._let_fight(t, false); t.frozen = true; t.position = Vector3(0, -30, 0)
	for i: int in 60: await process_frame
	s.hud.praise(["MASS KILL!", "DOUBLE KILL!"], 3)
	for i: int in 16: await process_frame
	await snap("word")
	s.hud.visible = false; s.weapons.visible = false
	s.set_process(false); s.weapons.set_process(false)
	var n: int = 0
	for p: Dictionary in s.squad.nav.posts.filter(func(q: Dictionary) -> bool: return q["at"].y > 1.0).slice(0, 3):
		await wait(s.targets[0], p["at"], p["spots"][0], false)
		look(s.targets[0], p["spots"][0], 1.9, 0.9, 1.9)
		await snap("loft_%d" % n)
		n += 1
	s.targets[0].position = Vector3(0, -30, 0)
	n = 0
	for p: Dictionary in s.squad.nav.nooks.slice(0, 5):
		await wait(s.targets[3], p["at"], p["spots"][0], false)
		look(s.targets[3], p["spots"][0], 1.7, 1.0, 1.9)
		await snap("nook_%d" % n)
		n += 1
	quit()
