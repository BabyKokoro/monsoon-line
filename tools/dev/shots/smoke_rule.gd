extends SceneTree
## Is the rule of the smoke what the picture shows? A person is painted white and then black: what is left of the difference is what the smoke
## lets through on the screen. Usage: sh tools/dev/shoot.sh smoke_rule "" 640x480
var s: Practice
var cam: Camera3D
func _initialize() -> void: go()
func shot() -> Image:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	return root.get_texture().get_image()
func paint(t: Node, c: Color) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c
	for n: Node in t.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_override = m
func through(t: PracticeTarget) -> float:
	paint(t, Color.WHITE); var a: Image = await shot()
	paint(t, Color.BLACK); var b: Image = await shot()
	var sum: float = 0.0
	for y: int in range(0, a.get_height(), 2):
		for x: int in range(0, a.get_width(), 2):
			var d: float = a.get_pixel(x, y).srgb_to_linear().g - b.get_pixel(x, y).srgb_to_linear().g
			sum += d if d > 0.004 else 0.0
	return sum
func go() -> void:
	RenderingServer.render_loop_enabled = false
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
	for t: PracticeTarget in s.targets: t.frozen = true; t.fights = false; t.position = Vector3(0, -30, 0)
	s.player.global_position = Vector3(0, -60, 0)
	cam = Camera3D.new(); s.add_child(cam); cam.fov = 26.0; cam.make_current()
	var g: BotMap = s.squad.ground
	var a: Vector3; var d: Vector3; var found: bool = false
	for i: int in g.size():
		for k: int in g.size():
			if not found and g.at[i].y < 0.5 and g.at[k].y < 0.5 and g.at[i].distance_to(g.at[k]) > 19.0 and g.seen(i, k) >= 1.0 and s.squad.nav.openness(g.at[i].lerp(g.at[k], 0.5)) >= 6:
				a = g.at[i]; d = (g.at[k] - a).normalized(); found = true
	var t: PracticeTarget = s.targets[0]
	var eye: Vector3 = a + Vector3.UP * 1.6
	var centre: Vector3 = a + d * 11.0; centre.y = a.y
	var side: Vector3 = Vector3.UP.cross(d)
	var places: Array = []
	for off: float in [-3.0, 0.0, 2.0, 3.0, 4.0, 5.0]:
		for deep: float in [-4.5, -3.0, -1.5, 0.0, 3.0, 5.0]: places.append(centre + side * off + d * deep)
	var plain: Array = []; var wrong: float = 0.0; var worst: float = 0.0; var both: int = 0; var n: int = 0
	for age: int in [0, 70, 300, 600, 780]:
		if age > 0:
			if age == 70: s.effects.smoke_cloud(centre, 5.0, 14.0)
			while true:
				await physics_frame
				var old: float = -1.0
				for c: Dictionary in s.effects._clouds: old = maxf(old, c["age"])
				if old * 60.0 >= age: break
		s.process_mode = Node.PROCESS_MODE_DISABLED
		for i: int in places.size():
			t.position = places[i]; t.global_position = places[i]
			cam.global_position = eye; cam.look_at(places[i] + Vector3.UP * 1.0)
			if not s.get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, places[i] + Vector3.UP * 1.0)).is_empty() or not s.get_world_3d().direct_space_state.intersect_ray(Ray.make(places[i] + Vector3.UP * 1.0, eye)).is_empty():
				if age == 0: plain.append(0.0)
				continue        # a wall is in front of him
			var v: float = await through(t)
			if age == 0: plain.append(v); continue
			var middling: Array = plain.filter(func(x: float) -> bool: return x > 0.0); middling.sort()
			if plain[i] < middling[middling.size() / 2] * 0.4: continue        # something without a wall of its own stands in front of him
			var screen: float = clampf(v / maxf(plain[i], 0.001), 0.0, 1.0)
			var rule: float = s.effects.clear_of(eye, places[i], t.head_now())
			n += 1; wrong += absf(screen - rule); worst = maxf(worst, absf(screen - rule))
			both += 1 if (screen > 1.0 - Effects.HIDES) == (rule > 1.0 - Effects.HIDES) else 0
			if absf(screen - rule) > 0.2: print("SHOT   %.1f s, place %d: on the screen %.2f, the rule %.2f" % [age / 60.0, i, screen, rule])
		s.process_mode = Node.PROCESS_MODE_INHERIT
	print("SHOT of %d cases the rule and the picture agree on seen or not in %d, %.2f apart on average, %.2f at most" % [n, both, wrong / n, worst])
	quit()
