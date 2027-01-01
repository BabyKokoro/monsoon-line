extends SceneTree
## Ghost mode through the eyes of fighters, and a jump with the shotgun.  Usage: sh tools/dev/shoot.sh minds "" 1280x720
func _initialize() -> void: go()
func snap(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "minds_" + name + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	seed(4)
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	RenderingServer.render_loop_enabled = false
	for i: int in 20: await process_frame
	s.player.remote = true
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings()
	s.start(); s.respawn(); s.squad.level = "expert"; s.haunt(Ghost.EYES); s.hud.visible = true
	var got: Dictionary = {}
	for f: int in 60 * 90:
		await physics_frame
		if f % 12 != 0 or f < 300: continue
		for i: int in s.squad.bots.size():
			var b: Bot = s.squad.bots[i]
			if b.body.down >= 0.0: continue
			var what: String = ""
			if b.sees(b._target) and b.body.arms.aim > 0.95 and not b.has_scope() and b.body.arms.scope > 0.95: what = "sights"
			elif b.sees(b._target) and b.body.arms.aim > 0.95 and not b.has_scope() and b.body.arms.scope < 0.1: what = "hip"
			elif b.sees(b._target) and b._on_target > 0.25 and b.has_scope() and b.body.arms.scope > 0.95: what = "scope"
			elif b.doing == Bot.Doing.HUNT and b.knowledge().size() > 1 and b.body.velocity.length() > 2.0: what = "hunt"
			elif b.doing == Bot.Doing.COVER and b._loading > 0.0 and b._arrived(): what = "loads"
			elif b.doing == Bot.Doing.PATROL and b.body.velocity.length() > 2.0: what = "patrol"
			if what.is_empty() or got.has(what): continue
			got[what] = true
			s.ghost.who = i; s.ghost.other(0)
			for k: int in 3: await physics_frame
			await snap(what)
			print("SHOT ", what, " ", b.body.nickname, " ", b.plan_words(), " ", b.knowledge().map(func(a: Array) -> String: return a[0]))
		if got.size() == 6: break
	s.haunt(Ghost.OFF)
	# The jump, from the side.
	var t: PracticeTarget = s.targets[0]
	for o: PracticeTarget in s.targets: o.frozen = true; o.fights = false; o.position = Vector3(0, -30, 0)
	s.hud.visible = false; s.weapons.visible = false
	var at: Vector3 = Vector3(-15, 0, -4.6)
	if t.down >= 0.0: t._stand_up()
	t.brain.fixed = "bulkhead"; t.fights = true; t.brain.reborn(); t.position = at; t.rotation.y = PI * 0.5; t.safe = 0.0; Fading.take_off(t)
	s.squad.awake = false
	var side: Camera3D = Camera3D.new(); s.add_child(side); side.fov = 40.0
	t.brain.fixed = "bulkhead"; t.velocity = Vector3(4, 0, 0); t.arms.want_aim = true
	for i: int in 30: await physics_frame
	t.leap()
	for i: int in 30:
		await physics_frame
		if i in [4, 12, 19, 28]:
			side.global_position = t.position * Vector3(1, 0, 1) + Vector3(0.4, 1.3, 4.2); side.look_at(t.position * Vector3(1, 0, 1) + Vector3.UP * 1.2); side.make_current()
			await snap("leap_%02d" % i)
	quit()
