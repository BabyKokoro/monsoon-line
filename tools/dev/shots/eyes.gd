extends SceneTree
## Pictures of what a bot sees: somebody at the edge of a smoke, and the view of a bot without sights, with sights and with a scope.
## Usage: sh tools/dev/shoot.sh eyes "" 640x360
var s: Practice
var cam: Camera3D
func _initialize() -> void: go()
func snap(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "eyes_" + name + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false
	seed(3)
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
	for t: PracticeTarget in s.targets: t.frozen = true; t.fights = false; t.position = Vector3(0, -30, 0)
	s.player.global_position = Vector3(0, -60, 0)
	cam = Camera3D.new(); s.add_child(cam); cam.fov = 24.0; cam.make_current()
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
	s.effects.smoke_cloud(centre, 5.0, 14.0)
	for i: int in 240: await physics_frame
	t.face(atan2(-d.x, -d.z))
	for i: int in 3: await physics_frame
	s.process_mode = Node.PROCESS_MODE_DISABLED
	# From wholly covered to wholly free.
	var want: Array = [0.05, 0.35, 0.65, 0.97]
	var got: int = 0
	for deep: float in [-1.5, -3.0]:
		for z: int in 60:
			if got >= want.size(): break
			var at: Vector3 = centre + side * (z * 0.12) + d * deep
			t.position = at; t.global_position = at; t.face(atan2(-d.x, -d.z))
			var c: float = s.effects.clear_of(eye, at, t.head_now())
			if c >= want[got] and (got > 0 or c < 0.15) and c < want[got] + 0.25:
				cam.global_position = eye; cam.look_at(at + Vector3.UP * 1.0)
				for i: int in 2: await physics_frame
				await snap("smoke_%d" % got)
				var old: float = 1.0 - smoothstep(5.0 * 0.55, 5.0 * 0.95, Geometry3D.get_closest_point_to_segment(centre + Vector3.UP * 0.9, eye, at + Vector3.UP * 1.66).distance_to(centre + Vector3.UP * 0.9))
				print("SHOT smoke_%d: %.0f%% can be seen; the old rule: %s, the new one: %s" % [got, c * 100.0, "hidden" if old > 0.5 else "seen", "hidden" if c < 1.0 - Effects.HIDES else "seen"])
				got += 1
	s.process_mode = Node.PROCESS_MODE_INHERIT
	s.effects.clear()
	await physics_frame
	# The same place without the sights, with them, and through a scope.
	t.position = a + d * 12.0; t.global_position = t.position
	s.targets[1].position = a + d * 12.0 + side * 4.0
	s.targets[2].position = a + d * 9.0 - side * 7.0
	for i: int in 3: await physics_frame
	for k: int in 3:
		var kind: String = "Sniper" if k == 2 else "Rifle"
		cam.fov = Weapons.height_of_view(kind, 0.0 if k == 0 else 1.0)
		cam.global_position = eye; cam.look_at(a + d * 12.0 + Vector3.UP * 1.2)
		await snap("wide_%d" % k)
		print("SHOT wide_%d: %.0f degrees" % [k, Weapons.width_of_view(kind, 0.0 if k == 0 else 1.0)])
	quit()
