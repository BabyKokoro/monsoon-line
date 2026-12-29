extends SceneTree
## Twelve pictures of a reload in one strip, and how far both wrists are bent in each.
## what: ids with commas, all guns when empty. Add ":shot" for what the hands do after a shot, ":bend" for the numbers alone.
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func go() -> void:
	seed(5)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	for t: PracticeTarget in s.targets: t.visible = false
	s.player.global_position = Vector3(-12.0, 0.05, 1.0)
	s.player.heading = 80
	s.hud.visible = false
	var what: PackedStringArray = OS.get_environment("ONLY").split(":")
	var ids: Array = Array(what[0].split(",")) if what[0] else ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]
	var w: Weapons = s.weapons
	for id: String in ids:
		w.refill(Weapons.ALL)
		w.carried[0] = id
		w.select(id, true)
		for i: int in 60: await process_frame
		var rest: Vector2 = Vector2(w.hands.bent["l"], w.hands.bent["r"])
		var frames: int
		if what.size() > 1 and what[1] == "shot":
			w.trigger = true
			for i: int in 2: await physics_frame
			w.trigger = false
			frames = 90
		else:
			w.ammo[id] = int(w.ammo[id]) - (2 if id == "bulkhead" else 3)
			w.reload()
			frames = int(w.reloading * 60.0) + 6
		var strip: Image = null
		var said: String = ""
		var most: Vector2 = Vector2.ZERO
		for i: int in frames:
			await process_frame
			var now: Vector2 = Vector2(w.hands.bent["l"], w.hands.bent["r"])
			most = most.max(now)
			if i % maxi(1, frames / 12) == 0 and i / maxi(1, frames / 12) < 12:
				var n: int = i / maxi(1, frames / 12)
				said += " %d/%d" % [now.x, now.y]
				if what.size() < 2 or what[1] != "bend":
					RenderingServer.render_loop_enabled = true
					root.msaa_3d = Viewport.MSAA_4X
					await process_frame
					await RenderingServer.frame_post_draw
					RenderingServer.render_loop_enabled = false
					var p: Image = root.get_texture().get_image()
					p.convert(Image.FORMAT_RGB8)
					p.resize(480, 270, Image.INTERPOLATE_LANCZOS)
					if strip == null: strip = Image.create(480 * 4, 270 * 3, false, Image.FORMAT_RGB8)
					strip.blit_rect(p, Rect2i(0, 0, 480, 270), Vector2i(n % 4 * 480, n / 4 * 270))
		if strip: strip.save_png(out + "reload_%s.png" % id)
		print("SHOT %s left/right at rest %d/%d, most %d/%d:%s" % [id, rest.x, rest.y, most.x, most.y, said])
		for i: int in 90: await process_frame
	quit()
