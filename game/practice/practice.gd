class_name Practice
extends Node3D
## Stage 2: move and shoot on Spice Depot.

const NAMES: Array[String] = ["Marlow", "Pike_22", "Old Bram", "Juniper", "Dax", "Sable_Jo", "Wren", "Halyard", "Tamsin", "Corrie"]
const MARKS: int = 40

var map: SpiceDepot
var player: Player
var weapons: Weapons
var camera: Camera3D
var hud: Hud
var menu: Menu
var targets: Array[PracticeTarget] = []
var playing: bool = false
var _capture_wait: float = 0.0
var _marks: Array[MeshInstance3D] = []
var _next_mark: int = 0
var _players: Dictionary = {}

func _ready() -> void:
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
	_add_targets()
	weapons = Weapons.new()
	weapons.player = player
	weapons.camera = camera
	weapons.targets = targets
	camera.add_child(weapons)
	_add_marks()
	_add_sounds()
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
	weapons.fired.connect(func(id: String) -> void: _play(id))
	weapons.hit.connect(func(part: String, down: bool) -> void:
		hud.show_hit(part, down)
		_play("head" if part == "head" else "hit"))
	weapons.impact.connect(_mark)
	weapons.reload_started.connect(func(_id: String) -> void: _play("reload"))
	weapons.reload_ended.connect(func() -> void: _play("ready"))
	weapons.dry.connect(func() -> void: _play("dry"))
	player.stepped.connect(func() -> void: _play("step"))
	player.landed.connect(func() -> void: _play("step"))
	player.position = Vector3(-17.0, 0.1, -4.6)
	player.heading = 88.0
	hud.visible = false
	_apply_settings()
	if OS.get_cmdline_user_args().has("--play"):
		start()

func start() -> void:
	playing = true
	_capture_wait = 0.6
	player.enabled = true
	menu.visible = false
	hud.visible = true
	menu.paused()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func pause() -> void:
	playing = false
	player.enabled = false
	weapons.trigger = false
	weapons.want_aim = false
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Lets the browser test read the numbers. Used only when the address ends in ?test.
func _report() -> void:
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")) == "?test":
		JavaScriptBridge.eval("window.game=" + JSON.stringify({"x": player.position.x, "z": player.position.z, "heading": player.heading, "shots": weapons.shots, "weapon": weapons.current, "playing": playing, "ammo": weapons.ammo[weapons.current]}))

func _apply_settings() -> void:
	player.sensitivity = menu.sensitivity
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, menu.volume)))
	var view: Viewport = get_viewport()
	view.scaling_3d_scale = [0.75, 1.0, 1.0][menu.quality]
	view.msaa_3d = Viewport.MSAA_2X if menu.quality == 2 else Viewport.MSAA_DISABLED
	map.set_shine(0.0 if menu.quality == 0 else 1.0)

func _process(delta: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		_report()
	for t: PracticeTarget in targets:
		t.tick(delta)
	if not playing:
		return
	hud.seconds += delta
	# The browser releases the mouse on Esc without telling the game, so watch for it.
	_capture_wait -= delta
	if _capture_wait <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not player.remote and not OS.get_cmdline_user_args().has("--play"):
		pause()

func _unhandled_input(event: InputEvent) -> void:
	if not playing or player.remote:
		return
	if event is InputEventMouseMotion:
		player.look((event as InputEventMouseMotion).relative, weapons.look_zoom())
	elif event is InputEventMouseButton:
		var b: InputEventMouseButton = event
		if b.button_index == MOUSE_BUTTON_LEFT:
			weapons.trigger = b.pressed
		elif b.button_index == MOUSE_BUTTON_RIGHT:
			weapons.want_aim = b.pressed
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var i: int = Weapons.SLOTS.find(weapons.current) + (1 if b.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			weapons.select(Weapons.SLOTS[posmod(i, Weapons.SLOTS.size())])
			_play("ready")
	elif event is InputEventKey and event.pressed and not event.echo:
		var code: Key = (event as InputEventKey).physical_keycode
		if code == KEY_ESCAPE:
			pause()
		elif code == KEY_R:
			weapons.reload()
		elif code >= KEY_1 and code < KEY_1 + Weapons.SLOTS.size():
			weapons.select(Weapons.SLOTS[code - KEY_1])
			_play("ready")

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
		t.went_down.connect(func(who: PracticeTarget, head: bool) -> void:
			hud.downs += 1
			hud.add_feed(who.nickname + (" down, headshot" if head else " down"))
			_play("down"))
		targets.append(t)

func _add_marks() -> void:
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(0.02, 0.015, 0.01, 0.95))
	g.set_color(1, Color(0.05, 0.04, 0.03, 0.0))
	g.add_point(0.35, Color(0.04, 0.03, 0.02, 0.8))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.045, 0.045)
	for i: int in MARKS:
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = quad
		m.material_override = mat
		m.position = Vector3(0, -40, 0)
		add_child(m)
		_marks.append(m)

func _mark(point: Vector3, normal: Vector3) -> void:
	var m: MeshInstance3D = _marks[_next_mark]
	_next_mark = (_next_mark + 1) % MARKS
	var up: Vector3 = Vector3.RIGHT if absf(normal.y) > 0.9 else Vector3.UP
	m.global_transform = Transform3D(Basis.looking_at(-normal, up), point + normal * 0.006)

func _add_sounds() -> void:
	var list: Dictionary = {
		"ironhorn": [Sounds.shot(0.42, 120.0, 26.0, 9.0, 1), -5.0], "swiftlet": [Sounds.shot(0.28, 165.0, 36.0, 14.0, 2), -8.0],
		"bulkhead": [Sounds.shot(0.62, 82.0, 17.0, 6.5, 3), -2.0], "heron": [Sounds.shot(0.95, 68.0, 13.0, 4.0, 4), -1.0], "tern": [Sounds.shot(0.30, 190.0, 34.0, 13.0, 5), -7.0],
		"hit": [Sounds.click(1500.0, 0.05, 6), -13.0], "head": [Sounds.click(2600.0, 0.09, 7), -9.0], "down": [Sounds.tone(620.0, 930.0, 0.16), -12.0],
		"reload": [Sounds.click(420.0, 0.12, 8), -9.0], "ready": [Sounds.click(640.0, 0.10, 9), -9.0], "dry": [Sounds.click(980.0, 0.05, 10), -12.0], "step": [Sounds.thud(11), -15.0],
	}
	for key: String in list:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.stream = list[key][0]
		p.volume_db = list[key][1]
		p.max_polyphony = 5
		add_child(p)
		_players[key] = p

func _play(key: String) -> void:
	var p: AudioStreamPlayer = _players[key]
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()
