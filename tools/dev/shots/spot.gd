extends SceneTree
## Pictures of places on the map. what: x,y,z,heading,pitch;... seen from the eyes of someone who stands there.
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 4: await process_frame
	s.player.remote = true
	s.start()
	for t: PracticeTarget in s.targets:
		t.frozen = true
		t.visible = false
	s.hud.visible = false
	s.weapons.visible = false
	var cam: Camera3D = Camera3D.new()
	cam.fov = 75.0
	s.add_child(cam)
	cam.current = true
	var n: int = 0
	for place: String in OS.get_environment("ONLY").split(";"):
		var v: PackedStringArray = place.split(",")
		cam.position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		cam.rotation = Vector3(deg_to_rad(float(v[4])), -deg_to_rad(float(v[3])), 0)
		for i: int in 3: await process_frame
		RenderingServer.render_loop_enabled = true
		root.scaling_3d_scale = 1.0
		root.msaa_3d = Viewport.MSAA_4X
		for i: int in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "spot_%d.png" % n)
		print("SHOT spot_%d" % n)
		RenderingServer.render_loop_enabled = false
		n += 1
	quit()
