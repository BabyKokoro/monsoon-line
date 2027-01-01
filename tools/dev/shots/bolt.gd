extends SceneTree
## A shot with the long rifle as the player sees it: in the scope, off it, the bolt back, the bolt home, and in the scope again. Then ghost mode
## through the eyes of a bot who does the same, with and without the plans that only training shows.  Usage: sh tools/dev/shoot.sh bolt "" 960x540
var s: Practice
func _initialize() -> void: go()
func snap(name: String) -> void:
	RenderingServer.render_loop_enabled = true   # needs --fixed-fps
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "bolt_" + name + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false
	seed(4)
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.respawn(); s.safe = 0.0; Fading.take_off(s.weapons)
	for t: PracticeTarget in s.targets: s._let_fight(t, false); t.frozen = true; t.position = Vector3(0, -30, 0)
	var w: Weapons = s.weapons
	s.player.global_position = Vector3(-17, 0.05, -4.6); s.player.heading = 90.0; s.player.elevation = -2.0
	w.carried[0] = "heron"; w.refill(["heron"]); w.select("heron", true)
	for i: int in 60: await physics_frame
	w.aim_key(true)
	for i: int in 40: await physics_frame
	await snap("0_scope")
	w.trigger = true
	for i: int in 2: await physics_frame
	w.trigger = false
	s.hud.visible = OS.get_environment("ONLY") != "hands"   # "hands": nothing in front of them, and no ghost
	for f: int in 90:
		await physics_frame
		if f in [14, 21, 27, 34, 41, 50, 58, 66, 80]: await snap("%d_%.2f" % [[14, 21, 27, 34, 41, 50, 58, 66, 80].find(f) + 1, w._since_shot])
	if OS.get_environment("ONLY") == "hands":
		quit()
		return
	# Through the eyes of a fighter.
	s.respawn()
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings(); s.squad.level = "normal"
	for t: PracticeTarget in s.targets: t.brain.fixed = "heron" if t.number % 3 == 0 else ""
	s.rules.line_up(); s.haunt(Ghost.EYES); s.hud.visible = true
	var got: int = 0
	for f: int in 60 * 60:
		await physics_frame
		if got >= 3 or f < 240: continue
		for i: int in s.ghost.fighters.size():
			var b: Bot = s.ghost.fighters[i]
			if b.body.down < 0.0 and (got == 0 and b.has_scope() and b.body.arms.bolting > 0.5 and b.body.arms.bolting < 0.7 or got > 0 and b.body.team != s.weapons.team and b._nearest_mate().is_finite() and (b._nearest_mate() - b.body.position).normalized().dot(b.gaze_way()) > 0.9 and b.body.position.distance_to(b._nearest_mate()) < 14.0):
				s.ghost.who = i; s.ghost.other(0)
				for k: int in 2: await physics_frame
				await snap("eyes_%d" % got)
				if got == 1:
					s.rules.training = false
					await physics_frame
					await physics_frame
					await snap("eyes_plain")
					s.rules.training = true
				print("SHOT ", got, " ", b.body.nickname, " ", b.plan_words())
				got += 1
				break
	quit()
