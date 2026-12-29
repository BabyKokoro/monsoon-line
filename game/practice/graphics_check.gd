class_name GraphicsCheck
extends CanvasLayer
## Trial version only: takes one thing after the other out of the picture and writes down how long the processor and the
## graphics card need. The slowest thing is what has to be made lighter next.

const ROUNDS: int = 2
const STEPS: Array[Array] = [["Everything (Ultra)", "all"], ["Edges 2x", "msaa2"], ["Edges off", "msaa0"], ["Picture 70%", "small"], ["Without people", "people"], ["Without arms and weapon", "weapon"], ["Without arms", "arms"], ["Without weapon", "gun"], ["Without map", "map"], ["Without screen info", "hud"], ["Only the sky", "sky"]]
var scene: Practice
var running: bool = false
var results: Array[Vector3] = []   # processor, graphics card, pictures per second
var _text: RichTextLabel = RichTextLabel.new()

func _ready() -> void:
	layer = 20
	_text.bbcode_enabled = false
	_text.position = Vector2(24, 90)
	_text.size = Vector2(560, 460)
	_text.add_theme_font_override("normal_font", load("res://ui/fonts/saira-latin-600-normal.woff2"))
	_text.add_theme_font_size_override("normal_font_size", 19)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.06, 0.07, 0.86)
	box.set_content_margin_all(20)
	_text.add_theme_stylebox_override("normal", box)
	add_child(_text)
	visible = false

func _work() -> Vector2:
	if not OS.has_feature("web"):
		return Vector2(0.0, -1.0)
	var two: PackedStringArray = str(JavaScriptBridge.eval("window.monsoon.work()")).split(",")
	return Vector2(two[0].to_float(), two[1].to_float())

func run(seconds: float = 1.3) -> void:
	if running:
		return
	running = true
	visible = true
	results.clear()
	var view: Viewport = get_viewport()
	var before: Array = [view.msaa_3d, view.scaling_3d_scale, scene.player.remote, scene.player.global_position, scene.player.heading, scene.player.elevation]
	scene.menu.visible = false
	scene.hud.visible = true
	scene.player.remote = true
	scene.player.global_position = Vector3(-12.0, 0.05, 1.0)
	scene.player.heading = 80.0
	scene.player.elevation = -3.0
	for n: int in STEPS.size() * ROUNDS:
		var i: int = n % STEPS.size()
		var step: Array = STEPS[i]
		var what: String = step[1]
		view.msaa_3d = Viewport.MSAA_2X if what == "msaa2" else (Viewport.MSAA_DISABLED if what == "msaa0" else Viewport.MSAA_4X)
		view.scaling_3d_scale = 0.7 if what == "small" else 1.0
		_show(what)
		_write(step[0])
		await get_tree().create_timer(0.4).timeout
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.monsoon.fresh()")
		var frames: int = Engine.get_process_frames()
		await get_tree().create_timer(seconds).timeout
		var w: Vector2 = _work()
		var now: Vector3 = Vector3(w.x, w.y, (Engine.get_process_frames() - frames) / seconds)
		if n < STEPS.size():
			results.append(now)
		else:
			# A laptop slows its graphics card down when there is little to do, so one reading can be too high. The lower one counts.
			var was: Vector3 = results[i]
			results[i] = Vector3(minf(was.x, now.x), now.y if was.y < 0.0 else (was.y if now.y < 0.0 else minf(was.y, now.y)), maxf(was.z, now.z))
	_show("all")
	view.msaa_3d = before[0]
	view.scaling_3d_scale = before[1]
	scene.player.remote = before[2]
	scene.player.global_position = before[3]
	scene.player.heading = before[4]
	scene.player.elevation = before[5]
	running = false
	_write("")
	scene.menu.visible = true
	scene.hud.visible = false

func _show(what: String) -> void:
	for t: PracticeTarget in scene.targets:
		t.visible = what not in ["people", "sky"]
	scene.weapons.scale = Vector3.ONE * (0.0001 if what in ["weapon", "sky"] else Weapons.VIEW_SCALE)
	scene.weapons.arms_drawn = what != "arms"
	scene.weapons.gun_drawn = what != "gun"
	scene.map.visible = what not in ["map", "sky"]
	scene.hud.visible = what not in ["hud", "sky"]

func _write(now: String) -> void:
	var size: Vector2i = DisplayServer.window_get_size()
	var lines: String = "GRAPHICS CHECK   %d x %d\n\n" % [size.x, size.y]
	for i: int in results.size():
		var r: Vector3 = results[i]
		lines += "%s:   CPU %.1f   GPU %s   %d FPS\n" % [STEPS[i][0], r.x, "%.1f ms" % r.y if r.y >= 0.0 else "not known", roundi(r.z)]
	lines += "\nMeasuring: %s" % now if not now.is_empty() else "\nDone. Please send a picture of this list.\nClick here to close it."
	_text.text = lines

func _input(event: InputEvent) -> void:
	if visible and not running and event is InputEventMouseButton and event.is_pressed() and _text.get_global_rect().has_point(event.position):
		visible = false
		get_viewport().set_input_as_handled()
