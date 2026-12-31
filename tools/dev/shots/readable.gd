extends SceneTree
## Names and signs over friends, the name in the crosshair, the crosshair settings, a birth at home, and the key for the C4.
## Usage: sh tools/dev/shoot.sh readable "" 1280x720
func _initialize() -> void: go()
func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "readable_" + name + ".png")
func go() -> void:
	Crosshair.reset()
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	await snap("menu")
	s.menu.cross = CrosshairPanel.new(); s.menu.add_child(s.menu.cross)
	Crosshair.shape = 3; Crosshair.colour = 1; s.menu.cross._fill()
	for i: int in 30: await process_frame
	await snap("panel")
	Crosshair.reset(); s.menu.cross.visible = false
	s.player.remote = true
	s.start(); s.respawn()
	for i: int in 100: await physics_frame
	await snap("born")
	for t: PracticeTarget in s.targets: t.frozen = true; t.position = Vector3(0, -30, 0); t.safe = 0.0
	var mates: Array = s.targets.filter(func(t: PracticeTarget) -> bool: return t.team == s.weapons.team)
	var foes: Array = s.targets.filter(func(t: PracticeTarget) -> bool: return t.team != s.weapons.team)
	var guns: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron"]
	var at: Array[Vector3] = [Vector3(-12.6, 0, -3.4), Vector3(-9.4, 0, -6.2), Vector3(-8.6, 0, -3.0), Vector3(10.0, 0, -9.0)]
	for i: int in 4:
		mates[i].brain.fixed = guns[i]; mates[i].brain.reborn(); mates[i].position = at[i]; mates[i].rotation.y = PI * 0.5
	s.player.position = Vector3(-17, 0.1, -4.6); s.player.heading = 92.0; s.player.elevation = -2.0
	for t: PracticeTarget in mates: Fading.take_off(t)
	for i: int in 60:
		for t: PracticeTarget in mates: t.fresh = 3.0
		await physics_frame
	await snap("signs")
	for t: PracticeTarget in mates: t.fresh = 0.0
	for who: PracticeTarget in [mates[0], foes[0]]:
		who.position = Vector3(-12.2, 0, -3.6); who.rotation.y = -PI * 0.5
		if who != mates[0]: mates[0].position = Vector3(-7.0, 0, 6.0)
		for i: int in 40: await physics_frame
		var to: Vector3 = who.global_position + Vector3.UP * 1.25 - s.camera.global_position
		s.player.heading = rad_to_deg(atan2(to.x, -to.z)); s.player.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		for i: int in 20: await physics_frame
		await snap("friend" if who == mates[0] else "enemy")
	foes[0].position = Vector3(0, -30, 0)
	var c: Vector2 = (SpiceDepot.SITES["A"] as Rect2).get_center()
	s.player.position = Vector3(c.x, 0.1, c.y); s.player.elevation = -8.0
	s.weapons.refill(Weapons.ALL)
	for i: int in 40: await physics_frame
	await snap("plant")
	quit()
