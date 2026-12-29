extends SceneTree
## Characters from the front, side, back and face. what: ids with commas (all when empty), or "menu" for the whole Fighters screen.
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
	var only: String = OS.get_environment("ONLY")
	var v: ModelViewer = ModelViewer.new()
	root.add_child(v)
	for i: int in 3: await process_frame
	var ids: Array = Array(only.split(",")) if only != "" and only != "menu" else People.ALL.keys()
	for id: String in ids:
		v.show_person(id)
		if only == "menu":
			for i: int in 60: await process_frame
			await snap("menu_" + id)
			continue
		for c: Node in v.get_children():
			if c is PanelContainer: (c as Control).visible = false
		for s: Array in [["front", 0.0, 4.1, 0.93], ["side", PI * 0.5, 4.1, 0.93], ["back", PI, 4.1, 0.93], ["face", 0.15, 1.05, 1.66]]:
			v.turn = s[1]; v.tilt = 0.0; v.far = s[2]; v._aim = Vector3(0, s[3], 0)
			for i: int in 70: await process_frame
			await snap("%s_%s" % [id, s[0]])
	quit()
