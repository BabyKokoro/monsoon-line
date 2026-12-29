extends SceneTree
## How a whole body holds things, in Fighters. what: a character, or a character and things: elias_marlow:heron,tern,-   ("-": empty hands)
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + n + ".png")
	print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	var what: PackedStringArray = OS.get_environment("ONLY").split(":")
	var things: PackedStringArray = what[1].split(",") if what.size() > 1 else PackedStringArray(["-", "heron", "tern", "squall", "whiteout"])
	var v: ModelViewer = ModelViewer.new()
	root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person(what[0] if what[0] else "elias_marlow")
	for c: Node in v.get_children():
		if c is PanelContainer: (c as Control).visible = false
	for id: String in things:
		v.hold(Hold.NOTHING if id == "-" else id)
		for s: Array in [["front", 0.0, 2.3], ["left", -1.0, 1.7], ["right", 1.0, 1.7]]:
			v.turn = s[1]; v.tilt = 0.12; v.far = s[2]; v._aim = Vector3(0, 1.0 if id == "-" else 1.15, 0)
			for i: int in 70: await process_frame
			await snap("holds_%s_%s_%s" % [what[0], "empty" if id == "-" else id, s[0]])
	quit()
