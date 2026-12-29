extends SceneTree
## Muzzle flash, bullet marks on each kind of surface, and blood along a shot. Prints nothing but the names of the pictures.
var out: String = OS.get_environment("OUT")
var s: Practice
func _initialize() -> void:
	go()
func snap(n: String, still: bool = false) -> void:
	RenderingServer.render_loop_enabled = true
	root.scaling_3d_scale = 1.0
	root.msaa_3d = Viewport.MSAA_4X
	if still:   # nothing moves on while the picture is drawn
		s.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + n + ".png")
	print("SHOT ", n)
	s.process_mode = Node.PROCESS_MODE_INHERIT
	RenderingServer.render_loop_enabled = false
func go() -> void:
	seed(5)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	for t: PracticeTarget in s.targets: t.frozen = true
	s.hud.visible = false
	s.weapons.refill(Weapons.ALL)
	s.player.global_position = Vector3(-12.0, 0.05, 1.0)
	s.player.heading = 80
	for id: String in ["ironhorn", "tern", "bulkhead"]:
		s.weapons.carried[0] = id
		s.weapons.select(id, true)
		for i: int in 60: await process_frame
		s.weapons.trigger = true
		var waited: int = 0
		while s.weapons._fire.life < 0.5 and waited < 20:
			await process_frame
			waited += 1
		s.weapons.trigger = false
		for i: int in 2:
			await snap("effects_flash_%s_%d" % [id, i], true)
			for k: int in 2: await process_frame
		s.weapons.want_aim = true
		for i: int in 60: await process_frame
		s.weapons.trigger = true
		waited = 0
		while s.weapons._fire.life < 0.5 and waited < 20:
			await process_frame
			waited += 1
		s.weapons.trigger = false
		await snap("effects_flash_%s_aim" % id, true)
		s.weapons.want_aim = false
	# Two others shoot, seen from the side and from the front.
	var other: Camera3D = Camera3D.new()
	other.fov = 45.0
	s.add_child(other)
	for n: int in 2:
		var who: PracticeTarget = s.targets[0 if n == 0 else 6]
		who.visible = true
		who.global_position = Vector3(-12.0, 0.0, -1.5)
		who.rotation.y = 0.0
		for i: int in 5: await process_frame
		var end: Array[Vector3] = who.muzzle()
		other.global_position = end[0] + (Vector3(2.6, 0.25, 0.6) if n == 0 else Vector3(0.9, 0.2, 3.4))
		other.look_at(end[0] - Vector3(0, 0.1, 0.25))
		other.current = true
		who.show_shot(s.effects)
		await process_frame
		await snap("effects_others_%d" % n, true)
		who.global_position = Vector3(20.0, 0.0, 20.0)
	# Seven shots into whatever is ahead, seen from near by.
	s.weapons.visible = false
	var cam: Camera3D = Camera3D.new()
	cam.fov = 50.0
	s.add_child(cam)
	var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	var found: Dictionary = {}
	for i: int in 4000:
		var from: Vector3 = Vector3(randf_range(-28, 28), randf_range(1.0, 1.8), randf_range(-20, 20))
		var way: Vector3 = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var hit: Dictionary = space.intersect_ray(Ray.make(from, from + way * 6.0))
		if hit.is_empty() or s.effects._is_air(hit) or absf((hit["normal"] as Vector3).y) > 0.1 or from.distance_to(hit["position"]) < 2.5 or way.dot(hit["normal"]) > -0.9: continue
		var kind: String = s.map.kind_of(hit)
		if found.has(kind) or kind in ["glass", "soft"] or s.effects._fit(hit["position"], hit["normal"], 1.6) < 1.5: continue
		found[kind] = hit
		var n: Vector3 = hit["normal"]
		var side: Vector3 = n.cross(Vector3.UP)
		for c: Vector2 in [Vector2(-0.4, 0.2), Vector2(0.0, 0.25), Vector2(0.4, 0.1), Vector2(-0.2, -0.2), Vector2(0.25, -0.25)]:
			var at: Vector3 = hit["position"] + side * c.x + Vector3.UP * c.y
			var h: Dictionary = space.intersect_ray(Ray.make(at + n * 0.3, at - n * 0.3))
			if not h.is_empty(): s.effects.bullet(h, -n, false)
		cam.global_position = hit["position"] + n * 1.9
		cam.look_at(hit["position"])
		cam.current = true
		for k: int in 90: await process_frame
		await snap("effects_marks_" + kind, true)
	# A shot from the left through a standing body. The wall behind it is to the right.
	var t: PracticeTarget = s.targets[0]
	t.global_position = Vector3(-12.0, 0.0, -1.5)
	for i: int in 5: await process_frame
	var hit_at: Vector3 = t.global_position + Vector3(0, 1.25, 0)
	cam.global_position = hit_at + Vector3(0.8, 0.3, 2.6)
	cam.look_at(hit_at + Vector3(0.8, -0.35, 0))
	s.effects.wound(hit_at, Vector3.RIGHT, false)
	for i: int in 2: await process_frame
	for k: int in [1, 3, 6, 12, 40]:
		await snap("effects_blood_%02d" % k, true)
		for i: int in k: await process_frame
	quit()
