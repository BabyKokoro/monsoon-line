extends SceneTree
## Listens to the mixed sound: a step on the left must be louder in the left ear, and a far one softer.
## Run: godot --headless --path game -s res://tests/sound_test.gd

var failed: int = 0
var capture: AudioEffectCapture = AudioEffectCapture.new()
var bank: SoundBank

func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func _initialize() -> void:
	_run()

func _run() -> void:
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	var camera: Camera3D = Camera3D.new()
	root.add_child(camera)
	bank = SoundBank.new()
	root.add_child(bank)
	await process_frame
	camera.make_current()
	for sea: Node in bank.get_children():
		if sea is AudioStreamPlayer and (sea as AudioStreamPlayer).playing:
			(sea as AudioStreamPlayer).stop()
	# Pieces are chosen at random, so several steps are added up for each place.
	var left: Vector2 = await _hear(Vector3(-8, 0, 0), 2.0)
	var right: Vector2 = await _hear(Vector3(8, 0, 0), 2.0)
	var ahead: Vector2 = await _hear(Vector3(0, 0, -8), 2.0)
	var far: Vector2 = await _hear(Vector3(0, 0, -26), 2.0)
	var out: Vector2 = await _hear(Vector3(0, 0, -40), 2.0)
	print("  left ", left, "  right ", right, "  ahead ", ahead, "  far ", far, "  out of reach ", out)
	check("a step on the left is clearly louder in the left ear", left.x > left.y * 1.8)
	check("a step on the right is clearly louder in the right ear", right.y > right.x * 1.8)
	check("a step straight ahead is even in both ears", absf(ahead.x - ahead.y) < ahead.x * 0.15)
	check("a step at 26 m is softer than at 8 m, but can be heard", far.x < ahead.x * 0.5 and far.x > 0.002)
	check("a step at 40 m cannot be heard", out.x < 0.0005)
	quit(1 if failed > 0 else 0)

func _hear(where: Vector3, db: float) -> Vector2:
	capture.clear_buffer()
	var sum: Vector2 = Vector2.ZERO
	var count: int = 0
	for i: int in 5:
		bank.at("step_stone", where, db, 5.5, 36.0)
		await create_timer(0.35).timeout
		var got: PackedVector2Array = capture.get_buffer(capture.get_frames_available())
		for s: Vector2 in got:
			sum += Vector2(s.x * s.x, s.y * s.y)
		count += got.size()
	return Vector2(sqrt(sum.x / maxi(1, count)), sqrt(sum.y / maxi(1, count)))
