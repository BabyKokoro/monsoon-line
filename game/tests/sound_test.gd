extends "res://tests/test_base.gd"
## Listens to the mixed sound: a step on the left must be louder in the left ear, and a far one softer.
## Run: godot --headless --path game -s res://tests/sound_test.gd

var capture: AudioEffectCapture = AudioEffectCapture.new()
var bank: SoundBank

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
	await _balance()
	await _small_speaker()
	done()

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

## Shots stand out, cries stay below them, and the voices are heard through both.
func _balance() -> void:
	var shot: Dictionary = {}
	for id: String in SoundBank.SHOT:
		shot[id] = await _peak(func() -> void: bank.own("shot_" + id, SoundBank.SHOT[id], 0.0))
	var body: float = await _peak(func() -> void: bank.own("own_hit", SoundBank.LANDED, 0.0))
	var head: float = await _peak(func() -> void: bank.own("own_head", SoundBank.LANDED_HEAD, 0.0))
	var hit: float = await _peak(func() -> void: bank.own("hurt", SoundBank.OWN_HIT))
	var cry: float = await _peak(func() -> void: bank.own("grunt_hurt", SoundBank.OWN_CRY))
	var fall: float = await _peak(func() -> void: bank.at("grunt_fall", Vector3(0, 0, -5), SoundBank.CRY_FALL, 5.0, 38.0))
	var near: float = await _peak(func() -> void: bank.at("shot_swiftlet", Vector3(0, 0, -10), SoundBank.SHOT_NEAR, 9.0, 120.0))
	var far: float = await _peak(func() -> void: bank.at("far_ironhorn", Vector3(0, 0, -30), SoundBank.SHOT_FAR, 13.0, 120.0))
	var voices: Voices = Voices.new()
	root.add_child(voices)
	voices.volume = 0.9
	var host: float = await _peak(func() -> void: voices.announce("double_kill"))
	var rare: float = await _peak(func() -> void: voices.announce("monsoon"))
	var mass: float = await _peak(func() -> void: voices.announce("mass_kill"))
	var firm: float = await _peak(func() -> void: voices.announce("piercing_shot"))
	var radio: float = await _peak(func() -> void: voices.over_radio("george", "kill", 0, true))
	print("  shots %s  own hit %.1f  own cry %.1f  a fall at 5 m %.1f  MP5 at 10 m %.1f  AKM at 30 m %.1f  commentator %.1f, %.1f, %.1f and %.1f  radio %.1f" % [shot, hit, cry, fall, near, far, host, firm, mass, rare, radio])
	var least: float = shot.values().min()
	print("  a round that lands: body %.1f, head %.1f" % [body, head])
	check("the shooter hears a round that lands: softer than any shot of his, louder than the cry", maxf(body, head) < least - 0.5 and minf(body, head) > cry + 1.5)
	check("every shot of the player is at least 5 dB louder than any cry", least > maxf(maxf(hit, cry), fall) + 5.0)
	check("a shot at 10 m is louder than somebody who falls at 5 m", near > fall)
	check("a rifle can be heard over 30 m", far > -32.0)
	check("the commentator stands between the shots and the cries, and the rare words are firmer", host > fall + 2.0 and host < shot["heron"] + 1.0 and rare > host + 1.5)
	check("the radio is clearly above the cries, and no louder than the commentator", radio > fall + 3.0 and radio < host + 1.0)
	check("mass kill and monsoon are the mightiest words", mass > firm + 0.5 and rare > firm + 0.5)

## The loudest tenth of a second, in dB, of both ears together. The loudest of three tries, since pieces are chosen at random.
func _peak(play: Callable, tries: int = 3) -> float:
	var best: float = -99.0
	for i: int in tries:
		await create_timer(0.25).timeout
		capture.clear_buffer()
		play.call()
		await create_timer(1.1).timeout
		var got: PackedVector2Array = capture.get_buffer(capture.get_frames_available())
		var n: int = int(AudioServer.get_mix_rate() * 0.1)
		for k: int in range(0, got.size() - n, n / 2):
			var sum: float = 0.0
			for j: int in range(k, k + n):
				sum += (got[j].x * got[j].x + got[j].y * got[j].y) * 0.5
			best = maxf(best, 10.0 * log(sum / n + 1e-10) / log(10.0))
	return best

## The speakers of a laptop or a phone play next to nothing below 300 Hz. The player's own running feet have to be heard there as well: well
## above the sea, and below his shots. Walking quietly stays quiet.
func _small_speaker() -> void:
	var small: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
	small.cutoff_hz = 300.0
	small.db = AudioEffectFilter.FILTER_24DB
	AudioServer.add_bus_effect(0, small, 0)
	var loud: Dictionary = {}
	for ground: String in ["stone", "wood"]:
		loud[ground] = await _peak(func() -> void: bank.own("step_" + ground, Practice.OWN_STEP, 0.0), 7)   # five recordings of each, chosen at random, and not all are as loud
	var quiet: float = await _peak(func() -> void: bank.own("step_stone", Practice.OWN_WALK + linear_to_db(0.22), 0.0))
	var shot: float = await _peak(func() -> void: bank.own("shot_tern", SoundBank.SHOT["tern"], 0.0))
	bank._streams["harbour"] = [load("res://assets/sounds/harbour.wav")]
	var sea: float = await _peak(func() -> void: bank.own("harbour", -24.0, 0.0))
	print("  on a small speaker: sea %.1f, running on stone %.1f and on wood %.1f, walking quietly %.1f, a shot with the Glock %.1f" % [sea, loud["stone"], loud["wood"], quiet, shot])
	check("running feet are heard on a small speaker, at least 9 dB above the sea and below a shot", loud.values().min() > sea + 9.0 and loud.values().max() < shot - 2.0)
	check("walking quietly is at least 20 dB softer", quiet < loud["stone"] - 20.0)
	AudioServer.remove_bus_effect(0, 0)
