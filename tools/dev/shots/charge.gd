extends SceneTree
## The C4: in the hands, each moment of setting it, and on the floor of both sites. Prints how far the wrists bend.
var out: String = OS.get_environment("OUT")
var s: Practice
func _initialize() -> void:
	go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "charge_" + n + ".png")
	print("SHOT %s wrists right %.0f left %.0f degrees" % [n, s.weapons.hands.bent["r"], s.weapons.hands.bent["l"]])
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 25: await process_frame
	s.player.remote = true
	s.start(); s.respawn(); s.safe = 0.0; Fading.take_off(s.weapons)
	s.menu.enemies_shoot = false; s.menu.friends_shoot = false; s._apply_settings()
	for t: PracticeTarget in s.targets: t.frozen = true; t.position = Vector3(0, -30, 0)
	for site: String in ["A", "B"]:
		var c: Vector2 = (SpiceDepot.SITES[site] as Rect2).get_center()
		s.player.position = Vector3(c.x + 4.2, 0.1, c.y + 0.4)
		s.player.heading = -92.0; s.player.elevation = -16.0
		if s.drops.charge: s.drops.charge.queue_free(); s.drops.charge = null
		s.weapons.ammo["c4"] = 1
		s.weapons.select("c4", true)
		for i: int in 70: await process_frame
		await snap(site + "_0_hold")
		s.player.position = Vector3(c.x + 1.2, 0.1, c.y + 0.2)
		for i: int in 10: await process_frame
		if site == "A":
			# Given up half way: the hands go straight back.
			s.weapons.trigger = true
			for i: int in 110: await process_frame
			s.weapons.trigger = false
			for i: int in 9: await process_frame
			await snap("A_8_back")
			for i: int in 60: await process_frame
		s.weapons.trigger = true
		var bent: float = 0.0
		var last: int = 0
		for i: int in 240:
			await process_frame
			if s.weapons._plant > 0.0:
				bent = maxf(bent, s.weapons.hands.bent["r"])
			for k: int in 7:
				var at: float = [0.12, 0.42, 0.74, 0.80, 0.86, 0.91, 0.96][k]
				if site == "A" and last == k and s.weapons._plant / 3.2 > at:
					last += 1
					await snap("A_%d" % (k + 1))
			if s.drops.charge: break
		s.weapons.trigger = false
		print("SHOT set on ", s.drops.charge.site if s.drops.charge else "NOTHING", ", the right wrist bends %.0f degrees at most" % bent)
		s.player.position += Vector3(1.1, 0, 0.5); s.player.elevation = -33.0; s.player.heading = -105.0
		for i: int in 130: await process_frame
		s.drops.charge._next = 0.0
		await snap(site + "_9_set")
		# From close by: the code on the display.
		s.hud.visible = false; s.weapons.visible = false
		s.player.global_position = s.drops.charge.global_position + s.drops.charge.global_basis.z * -0.75 + Vector3.UP * 0.05
		s.player.want_crouch = true
		var way: Vector3 = s.drops.charge.global_basis.z
		s.player.heading = rad_to_deg(atan2(way.x, -way.z)); s.player.elevation = -56.0
		s.camera.fov = 35
		for i: int in 40: await process_frame
		await snap(site + "_9_code")
		s.player.want_crouch = false; s.hud.visible = true; s.weapons.visible = true
	quit()
