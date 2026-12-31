extends SceneTree
## Pictures of everything in the game from all sides, for tools/dev/catalog.sh. ONLY: people, weapons or map, or an id.
var out: String = OS.get_environment("OUT")
var only: String = OS.get_environment("ONLY")
const TURNS: Array[String] = ["front", "front_left", "left", "back_left", "back", "back_right", "right", "front_right"]   # the side that is seen, as the character or the shooter would call it
func _initialize() -> void:
	go()
func snap(what: Viewport, n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 3: await process_frame
	await RenderingServer.frame_post_draw
	what.get_texture().get_image().save_png(out + "catalog_" + n + ".png")
	RenderingServer.render_loop_enabled = false
func wants(id: String, kind: String) -> bool:
	return only in ["", kind, id]
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	var v: ModelViewer = ModelViewer.new()
	root.add_child(v)
	for i: int in 3: await process_frame
	for c: Node in v.get_children():
		if c is PanelContainer: (c as Control).visible = false
	v._view.transparent_bg = true
	v._view.msaa_3d = Viewport.MSAA_8X
	((v._view.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment).background_mode = Environment.BG_CLEAR_COLOR
	for id: String in People.ALL:
		if not wants(id, "people"): continue
		v.show_person(id)
		for carries: String in [Hold.NOTHING, "own"]:
			v.hold(carries if carries == Hold.NOTHING else ("ironhorn" if People.ALL[id]["team"] == "ember" else "swiftlet"))
			for k: int in 8:
				v.turn = -TAU * k / 8.0; v.tilt = 0.03; v.far = 3.75; v._aim = Vector3(0, 0.93, 0)
				for i: int in 80: await process_frame
				await snap(v._view, "%s_%s_%s" % [id, "hands" if carries == Hold.NOTHING else "armed", TURNS[k]])
		print("SHOT ", id)
	# Weapons turn round their own middle, on nothing.
	v.set_process(false)
	v.who.visible = false
	var stand: Node3D = Node3D.new()
	v._view.add_child(stand)
	var cam: Camera3D = v._camera
	cam.fov = 14.0
	(v._view.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment.tonemap_exposure = 2.7   # dark metal has to be read from every side
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/viewmodels.json"))
	for id: String in Weapons.ALL:
		if not wants(id, "weapons"): continue
		var thing: MeshInstance3D = MeshInstance3D.new()
		thing.mesh = Hold.mesh_of(id)
		thing.material_override = Weapons.look_of("view_" + str(Items.VIEW[id]), 0.12)
		var box: AABB = thing.get_aabb()
		thing.position = -box.get_center()
		stand.add_child(thing)
		var reach: float = box.size.length() * 0.5
		var away: float = reach / tan(deg_to_rad(cam.fov * 0.5)) / 0.96
		for k: int in 10:
			var a: float = PI + TAU * k / 8.0
			cam.position = Vector3(sin(a), 0.10, cos(a)).normalized() * away if k < 8 else Vector3(0, away if k == 8 else -away, 0)
			cam.look_at(Vector3.ZERO, Vector3.UP if k < 8 else Vector3.LEFT)
			await snap(v._view, "%s_%s" % [id, TURNS[k] if k < 8 else ("top" if k == 8 else "bottom")])
		print("SHOT ", id, " ", box.size)
		thing.queue_free()
	if only in ["", "map"]:
		v.queue_free()
		var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
		root.add_child(s)
		for i: int in 20: await process_frame
		s.player.remote = true; s.start(); s.hud.visible = false; s.weapons.visible = false
		for t: PracticeTarget in s.targets: t.frozen = true; t.position = Vector3(0, -40, 0)
		s.player.position = Vector3(0, -60, 0)
		var eye: Camera3D = Camera3D.new(); s.add_child(eye); eye.fov = 75.0
		for lane: String in s.map.paths:
			var line: PackedVector3Array = s.map.paths[lane]
			for k: int in 4:
				var i: int = int(line.size() * [0.03, 0.30, 0.55, 0.97][k])
				var on: int = clampi(i + (12 if k < 3 else -12), 0, line.size() - 1)
				eye.position = line[clampi(i, 0, line.size() - 1)] + Vector3.UP * 1.7
				eye.look_at(line[on] + Vector3.UP * 1.6); eye.make_current()
				await snap(root, "map_%s_%d" % [lane, k + 1])
		print("SHOT map")
	quit()
