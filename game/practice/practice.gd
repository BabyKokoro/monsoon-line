class_name Practice
extends Node3D
## Stage 2: move and shoot on Spice Depot.

const NAMES: Array[String] = ["Marlow", "Pike_22", "Old Bram", "Juniper", "Dax", "Sable_Jo", "Wren", "Halyard", "Tamsin", "Corrie"]

var map: SpiceDepot
var player: Player
var weapons: Weapons
var camera: Camera3D
var hud: Hud
var menu: Menu
var targets: Array[PracticeTarget] = []
var playing: bool = false
var _capture_wait: float = 0.0
var sounds: SoundBank
var effects: Effects
var _flash_left: float = 0.0
var _flash_shown: bool = false
var _scale_top: float = 1.0
var _slow: float = 0.0
var _quick: float = 0.0

func _ready() -> void:
	Controls.ready()
	map = SpiceDepot.new()
	add_child(map)
	camera = Camera3D.new()
	camera.near = 0.02
	camera.far = 260.0
	camera.fov = 60.0
	add_child(camera)
	camera.make_current()
	player = Player.new()
	add_child(player)
	sounds = SoundBank.new()
	add_child(sounds)
	effects = Effects.new()
	effects.map = map
	effects.sounds = sounds
	add_child(effects)
	_add_targets()
	weapons = Weapons.new()
	weapons.effects = effects
	weapons.player = player
	weapons.camera = camera
	weapons.targets = targets
	camera.add_child(weapons)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.weapons = weapons
	hud.player = player
	layer.add_child(hud)
	menu = Menu.new()
	layer.add_child(menu)
	menu.play.connect(start)
	menu.changed.connect(_apply_settings)
	menu.performance_test.connect(func() -> void: get_tree().change_scene_to_file("res://perf/perf_test.tscn"))
	weapons.fired.connect(_on_fired)
	weapons.hit.connect(func(part: String, down: bool) -> void:
		hud.show_hit(part, down)
		if down:
			sounds.own("confirm", -7.0))
	weapons.impact.connect(func(hit: Dictionary, dir: Vector3, loud: bool) -> void:
		effects.bullet(hit, dir, loud)
		if loud and randf() < 0.5:
			effects.tracer(weapons.muzzle_place(), hit["position"]))
	weapons.wounded.connect(effects.wound)
	weapons.sound.connect(func(id: String, db: float) -> void: sounds.own(id, db))
	weapons.dry.connect(func() -> void: sounds.own("dry", -8.0))
	player.stepped.connect(func(loudness: float) -> void: sounds.own("step_" + _ground(player.global_position), -9.0 + linear_to_db(loudness), 0.06))
	player.landed.connect(func() -> void: sounds.own("land", -8.0))
	player.position = Vector3(-17.0, 0.1, -4.6)
	player.heading = 88.0
	hud.visible = false
	_apply_settings()
	await _warm_up()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.ready()")
	if OS.get_cmdline_user_args().has("--play"):
		start()

## Draws everything once behind the loading screen, so the first shot does not stutter.
func _warm_up() -> void:
	weapons.show_all(true)
	var before: Transform3D = camera.global_transform
	for i: int in 3:
		var ahead: Vector3 = camera.global_position - camera.global_basis.z * 1.5
		effects.warm(ahead, camera.global_basis.z)
		map.set_flash(ahead, 0.01)
		await get_tree().process_frame
	map.set_flash(Vector3.ZERO, 0.0)
	weapons.show_all(false)
	effects.clear()
	camera.global_transform = before

func _on_fired(id: String) -> void:
	sounds.own("shot_" + id, {"ironhorn": -5.0, "swiftlet": -7.0, "bulkhead": -3.0, "heron": -2.0, "tern": -7.0}[id], 0.025)
	map.set_flash(weapons.muzzle_place(), 5.5 if id in ["bulkhead", "heron"] else 3.4)
	_flash_left = 0.05
	_flash_shown = true

## Wood or stone under the feet.
func _ground(at: Vector3) -> String:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.8, 1, [player.get_rid()]))
	return "wood" if not hit.is_empty() and map.kind_of(hit) == "wood" else "stone"

func _swap(id: String) -> void:
	if id == weapons.current:
		return
	weapons.select(id)
	sounds.own(weapons.draw_sound(), -7.0)

func start() -> void:
	playing = true
	_capture_wait = 1.2
	if menu.full_screen and not player.remote and OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.play(true)")
	player.enabled = true
	menu.visible = false
	hud.visible = true
	menu.paused()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func pause() -> void:
	playing = false
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.pause()")
	player.enabled = false
	weapons.trigger = false
	weapons.want_aim = false
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Lets the browser test read the numbers. Used only when the address ends in ?test.
func _report() -> void:
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")) == "?test":
		JavaScriptBridge.eval("window.game=" + JSON.stringify({"x": player.position.x, "z": player.position.z, "heading": player.heading, "shots": weapons.shots, "weapon": weapons.current, "playing": playing, "crouched": player.want_crouch, "eye": player.eye, "ammo": weapons.ammo[weapons.current]}))
		# The browser test asks for a step at a place seen from the camera, and listens to which ear gets it.
		var ask: String = str(JavaScriptBridge.eval("var p=window.probe||'';window.probe='';p"))
		if ask.contains(","):
			var at: PackedStringArray = ask.split(",")
			sounds.at("step_stone", camera.global_transform * Vector3(at[0].to_float(), 0.0, at[1].to_float()), 2.0, 5.5, 36.0)

func _apply_settings() -> void:
	player.sensitivity = menu.sensitivity
	effects.blood = menu.blood
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, menu.volume)))
	var view: Viewport = get_viewport()
	view.scaling_3d_scale = [0.75, 1.0, 1.0, 1.0][menu.quality]
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][menu.quality]
	_scale_top = view.scaling_3d_scale
	map.set_shine(0.0 if menu.quality == 0 else 1.0)

func _process(delta: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		_report()
	for t: PracticeTarget in targets:
		t.tick(delta)
	if _flash_shown:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash_shown = false
			map.set_flash(Vector3.ZERO, 0.0)
	if not playing:
		return
	_keep_smooth(delta)
	hud.seconds += delta
	# The browser releases the mouse on Esc without telling the game, so watch for it.
	_capture_wait -= delta
	if _capture_wait <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not player.remote and not OS.get_cmdline_user_args().has("--play"):
		pause()

## Lowers the drawing resolution a little when the laptop cannot keep up, and raises it again later.
func _keep_smooth(delta: float) -> void:
	if player.remote or delta > 0.25:
		return
	_slow = maxf(0.0, _slow + (delta if delta > 1.0 / 50.0 else -delta * 0.5))
	_quick = _quick + delta if delta < 1.0 / 57.0 else maxf(0.0, _quick - delta * 4.0)
	var view: Viewport = get_viewport()
	if _slow > 1.2:
		_slow = 0.0
		_quick = 0.0
		view.scaling_3d_scale = maxf(0.6, view.scaling_3d_scale - 0.1)
	elif _quick > 12.0:
		_quick = 0.0
		view.scaling_3d_scale = minf(_scale_top, view.scaling_3d_scale + 0.05)

func _unhandled_input(event: InputEvent) -> void:
	if not playing or player.remote:
		return
	if event is InputEventMouseMotion:
		player.look((event as InputEventMouseMotion).relative, weapons.look_zoom())
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var i: int = Weapons.SLOTS.find(weapons.current) + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		_swap(Weapons.SLOTS[posmod(i, Weapons.SLOTS.size())])
		return
	if not (event is InputEventKey or event is InputEventMouseButton) or event.is_echo():
		return
	if Controls.matches(event, "fire"):
		weapons.trigger = event.pressed
	elif Controls.matches(event, "aim"):
		weapons.want_aim = event.pressed
		if event.pressed:
			sounds.own("aim", -12.0)
	elif event.pressed:
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			pause()
		elif Controls.matches(event, "reload"):
			weapons.reload()
		elif Controls.matches(event, "last"):
			weapons.previous()
			sounds.own(weapons.draw_sound(), -7.0)
		else:
			for i: int in Weapons.SLOTS.size():
				if Controls.matches(event, "slot%d" % (i + 1)):
					_swap(Weapons.SLOTS[i])

func _add_targets() -> void:
	var ember: PackedScene = load("res://assets/char_ember.glb")
	var reef: PackedScene = load("res://assets/char_reef.glb")
	var lanes: Array = map.paths.keys()
	for i: int in 10:
		var t: PracticeTarget = PracticeTarget.new()
		add_child(t)
		var line: PackedVector3Array = map.paths[lanes[i % 3]]
		t.nickname = NAMES[i]
		t.speed = 2.4 + 0.25 * (i % 4)
		t.setup(ember if i < 5 else reef, line, (0.14 + 0.085 * i) * line.size(), 1.0 if i % 2 == 0 else -1.0)
		t.position = t.point_at(t.progress)
		t.arm()
		t.footstep.connect(_heard_step)
		t.hit_ground.connect(func(where: Vector3) -> void:
			sounds.at("fall", where, -3.0, 5.0, 36.0)
			effects.pool(t.skeleton.to_global(t.skeleton.get_bone_global_pose(t.skeleton.find_bone("spine_02")).origin)))
		t.gun_landed.connect(func(where: Vector3) -> void: sounds.at("gun_drop", where, -8.0, 4.0, 30.0))
		t.went_down.connect(func(who: PracticeTarget, head: bool) -> void:
			hud.downs += 1
			hud.add_feed(who.nickname + (" down, headshot" if head else " down")))
		targets.append(t)

## Other people's footsteps come from where they are. Walls between make them quieter.
func _heard_step(where: Vector3) -> void:
	var far: float = where.distance_to(camera.global_position)
	if far > 36.0:
		return
	var walled: bool = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, where + Vector3.UP * 0.9, 1, [player.get_rid()])).is_empty()
	sounds.at("step_" + _ground(where), where, 2.0 - (6.0 if walled else 0.0), 5.5, 36.0)
