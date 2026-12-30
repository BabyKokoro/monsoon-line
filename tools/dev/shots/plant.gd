extends SceneTree
## Somebody sets the C4, as the others see it: from the side and from the front. Prints how far the hands are off and how far the wrists bend.
var out: String = OS.get_environment("OUT")
func _initialize() -> void:
	go()
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "plant_" + n + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	root.msaa_3d = Viewport.MSAA_4X
	var v: ModelViewer = ModelViewer.new()
	root.add_child(v)
	for i: int in 3: await process_frame
	v.show_person(OS.get_environment("ONLY") if OS.get_environment("ONLY") != "" else People.mine)
	for c: Node in v.get_children():
		if c is PanelContainer: (c as Control).visible = false
	for side: Array in [["side", 1.15], ["front", -0.45]]:
		v.turn = side[1]
		for i: int in 60: await process_frame
		v.plant()
		v.turn = side[1]; v.tilt = 0.10; v.far = 4.2; v._aim = Vector3(0, 0.72, 0.1)
		var most: Dictionary = {"r": [0.0, 0.0], "l": [0.0, 0.0]}
		var marks: Array = [0.05, 0.22, 0.42, 0.62, 0.80, 0.915, 0.985, 1.12, 1.27]
		var i: int = 0
		while v.planting and v.planting.time < 4.6:
			var s: float = v.planting.time / v.planting.needs
			if i % 6 == 0:
				print("SHOT %s %.2f  right %.0f left %.0f  off %.1f cm" % [side[0], s, Hold.wrist_bend(v.who.skeleton, "r"), Hold.wrist_bend(v.who.skeleton, "l"), v.planting.worst * 100])
			i += 1
			for w: String in most:
				var b: float = Hold.wrist_bend(v.who.skeleton, w)
				if b > most[w][0]: most[w] = [b, s]
			if not marks.is_empty() and s >= marks[0]:
				await snap("%s_%d" % [side[0], 9 - marks.size()]); marks.pop_front()
			await process_frame
		print("SHOT %s hands off by %.1f cm at most, wrists right %.0f at %.2f, left %.0f at %.2f" % [side[0], (v.planting.worst if v.planting else -0.01) * 100, most["r"][0], most["r"][1], most["l"][0], most["l"][1]])
		v.hold("c4")
	quit()
