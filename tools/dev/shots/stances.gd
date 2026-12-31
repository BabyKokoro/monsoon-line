extends SceneTree
## The Aim button of the Fighters page: a character with a gun at the shoulder, from four sides. what: character:weapons, as elias_marlow:swiftlet,bulkhead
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
	var v: ModelViewer = ModelViewer.new()
	root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person(what[0])
	for c: Node in v.get_children():
		if c is PanelContainer: (c as Control).visible = false
	for id: String in what[1].split(","):
		v.hold(id)
		for i: int in 5: await process_frame
		v.set_process(true)
		v.take_aim(true)
		for s: Array in [["front", 0.0, 3.6], ["left", -PI * 0.5, 3.6], ["right", PI * 0.5, 3.6], ["back", PI * 0.85, 3.6]]:
			v.turn = s[1]; v.tilt = 0.05; v.far = s[2]; v._aim = Vector3(0, 1.15, 0)
			for i: int in 70:
				await process_frame
			await snap("stances_%s_%s" % [id, s[0]])
	quit()
