extends SceneTree
## What the player sees while everybody fights: a picture now and then, with the screen info. what: seconds between pictures (2).
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	seed(7)
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 8: await process_frame
	s.player.remote = true
	s.start()
	s.menu.enemies_walk = true; s.menu.friends_walk = true; s.menu.enemies_shoot = true; s.menu.friends_shoot = true
	s._apply_settings()
	var n: int = 0
	var i: int = 0
	var yaw: float = 0.0
	while n < 14 and i < 60 * 240:
		i += 1
		await process_frame
		s.health = 100.0
		s.hud.health = 100.0
		# Follow the fight: stand where a friend is and look at the enemy he sees.
		var best: PracticeTarget = null
		var foe: PracticeTarget = null
		for t: PracticeTarget in s.targets:
			if t.team == "ember" and t.down < 0.0 and (t.brain._burst > 0 or t.arms.throwing > 0.5 or t.arms.kick > 0.5):
				foe = t
		if foe == null: continue
		var from: Vector3 = Vector3.INF
		for k: int in 24:
			var at: Vector3 = foe.position + Vector3(sin(TAU * k / 24.0), 0, cos(TAU * k / 24.0)) * 5.5
			var way: Vector3 = Bot.way_of(foe.brain.yaw, 0.0)
			if s.squad.nav.can_stand(at) and way.dot((at - foe.position).normalized()) > 0.45 and way.dot((at - foe.position).normalized()) < 0.93 and s.blasts.clear(at + Vector3.UP * 1.6, foe.position + Vector3.UP * 1.2):
				from = at
		if not from.is_finite(): continue
		s.player.global_position = from + Vector3.UP * 0.05
		var to: Vector3 = foe.position - from
		s.player.heading = rad_to_deg(atan2(to.x, -to.z)) + 4.0
		s.player.elevation = -3.0
		s.squad.spared = 1.0
		await process_frame
		RenderingServer.render_loop_enabled = true
		for k: int in 2: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "fight_%02d.png" % n)
		print("SHOT %d %s %s" % [n, foe.nickname, Bot.Doing.keys()[foe.brain.doing]])
		RenderingServer.render_loop_enabled = false
		n += 1
		for k: int in 150: await process_frame
	quit()
