extends Node3D
## Stage 1: measures Monsoon Line's map and ten characters on the target laptop.

const SURFACES: Array[String] = ["concrete", "cobble", "planks", "brick", "plaster", "metal", "roof", "rust_teal", "wood", "sack", "tarp", "rust_yellow", "rust_red"]
const FLOORS: Array[String] = ["concrete", "cobble", "planks"]
const PASSES: Array[Dictionary] = [
	{"name": "Low, 720p at 75%", "scale": 0.75, "shine": 0.0, "msaa": 0, "seconds": 14.0},
	{"name": "Medium, 720p", "scale": 1.0, "shine": 1.0, "msaa": 0, "seconds": 14.0},
	{"name": "High, 720p with smooth edges", "scale": 1.0, "shine": 1.0, "msaa": 1, "seconds": 14.0},
	{"name": "1080p detail", "scale": 1.5, "shine": 1.0, "msaa": 0, "seconds": 14.0},
]
const WARM_UP: float = 2.0

var walkers: Array[PerfWalker] = []
var world_materials: Array[ShaderMaterial] = []
var paths: Dictionary = {}
var camera: Camera3D
var label: Label
var panel: PanelContainer
var results: Array[Dictionary] = []
var frames: PackedFloat32Array = []
var pass_index: int = -1
var clock: float = 0.0
var tick: int = 0
var script_us: int = 0
var look_us: int = 0
var look_ticks: int = 0
var walking: bool = false
var player: CharacterBody3D
var yaw: float = 0.0
var pitch: float = 0.0
var time_scale: float = 1.0
var shots: bool = false

func _ready() -> void:
	shots = OS.get_cmdline_user_args().has("--shots")
	time_scale = 0.12 if OS.get_cmdline_user_args().has("--quick") else 1.0
	_build_world()
	_build_characters()
	_build_ui()
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.05
	camera.far = 260.0
	add_child(camera)
	camera.make_current()
	_next_pass()

func _build_world() -> void:
	var map: Node3D = (load("res://assets/map_spice_depot.glb") as PackedScene).instantiate()
	add_child(map)
	var lamps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lamps.json"))
	var lamp_points: PackedVector3Array = []
	for l: Array in lamps:
		lamp_points.append(Vector3(l[0], l[1], l[2]))
	var light_map: Texture2D = load("res://assets/map_light.png")
	var world_shader: Shader = load("res://shaders/world.gdshader")
	for mesh_node: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		for i: int in mesh_node.mesh.get_surface_count():
			var key: String = mesh_node.mesh.surface_get_material(i).resource_name
			if SURFACES.has(key):
				var m: ShaderMaterial = ShaderMaterial.new()
				m.shader = world_shader
				m.set_shader_parameter("colour_map", load("res://assets/tex_%s_colour.png" % key))
				m.set_shader_parameter("detail_map", load("res://assets/tex_%s_detail.png" % key))
				m.set_shader_parameter("light_map", light_map)
				m.set_shader_parameter("floor_surface", FLOORS.has(key))
				m.set_shader_parameter("lamps", lamp_points)
				world_materials.append(m)
				mesh_node.set_surface_override_material(i, m)
			else:
				var plain: StandardMaterial3D = StandardMaterial3D.new()
				plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				plain.albedo_color = {"lamp": Color(1.0, 0.86, 0.6), "window": Color(1.0, 0.68, 0.36)}.get(key, Color(0.02, 0.02, 0.02))
				mesh_node.set_surface_override_material(i, plain)
		mesh_node.create_trimesh_collision()
	var sea: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(500, 500)
	sea.mesh = plane
	sea.position.y = -1.45
	var water: StandardMaterial3D = StandardMaterial3D.new()
	water.albedo_color = Color(0.02, 0.07, 0.07)
	water.roughness = 0.12
	water.metallic = 0.6
	sea.material_override = water
	add_child(sea)
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_material: ShaderMaterial = ShaderMaterial.new()
	sky_material.shader = load("res://shaders/dusk_sky.gdshader")
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.50, 0.50)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.tonemap_white = 1.6
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 52, 0)
	sun.light_color = Color(1.0, 0.66, 0.40)
	sun.light_energy = 1.25
	add_child(sun)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/paths.json"))
	for key: String in data:
		var line: PackedVector3Array = []
		for p: Array in data[key]:
			line.append(Vector3(p[0], p[1], p[2]))
		paths[key] = line

func _build_characters() -> void:
	var ember: PackedScene = load("res://assets/char_ember.glb")
	var reef: PackedScene = load("res://assets/char_reef.glb")
	var names: Array = paths.keys()
	for i: int in 10:
		var w: PerfWalker = PerfWalker.new()
		add_child(w)
		var line: PackedVector3Array = paths[names[i % 3]]
		w.speed = 2.8 + 0.2 * (i % 4)
		w.setup(ember if i < 5 else reef, line, (0.12 + 0.085 * i) * line.size(), 1.0 if i < 5 else -1.0)
		w.position = w.point_at(w.progress)
		walkers.append(w)

func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var font: Font = load("res://perf/saira-latin-600-normal.woff2")
	panel = PanelContainer.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.06, 0.07, 0.86)
	box.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = Vector2(24, 24)
	layer.add_child(panel)
	label = Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("ece7da"))
	panel.add_child(label)

func _next_pass() -> void:
	pass_index += 1
	clock = 0.0
	frames.clear()
	script_us = 0
	look_us = 0
	look_ticks = 0
	if pass_index >= PASSES.size():
		_finish()
		return
	var p: Dictionary = PASSES[pass_index]
	get_viewport().scaling_3d_scale = p["scale"]
	get_viewport().msaa_3d = Viewport.MSAA_2X if p["msaa"] == 1 else Viewport.MSAA_DISABLED
	for m: ShaderMaterial in world_materials:
		m.set_shader_parameter("shine", p["shine"])

func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	for w: PerfWalker in walkers:
		w.step(delta)
	script_us += Time.get_ticks_usec() - started
	if walking:
		return
	if pass_index >= PASSES.size():
		_fly(fmod(Time.get_ticks_msec() / 14000.0, 1.0))
		return
	clock += delta
	var seconds: float = PASSES[pass_index]["seconds"] * time_scale
	var warm: float = WARM_UP * time_scale
	_fly(clampf((clock - warm) / seconds, 0.0, 1.0))
	if clock > warm:
		frames.append(delta)
	if shots and pass_index == 1:
		_shoot_views((clock - warm) / seconds)
	label.text = "Performance test %d of %d\n%s\n%d fps" % [pass_index + 1, PASSES.size(), PASSES[pass_index]["name"], Engine.get_frames_per_second()]
	if clock > warm + seconds:
		_record()
		_next_pass()

func _physics_process(delta: float) -> void:
	tick += 1
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var started: int = Time.get_ticks_usec()
	for i: int in 3:
		walkers[(tick * 3 + i) % walkers.size()].look(space, walkers)
	look_us += Time.get_ticks_usec() - started
	look_ticks += 1
	if walking:
		_walk(delta)

var _taken: int = 0
func _shoot_views(t: float) -> void:
	var at: Array[float] = [0.10, 0.24, 0.43, 0.56, 0.74, 0.90]
	if _taken < at.size() and t > at[_taken]:
		_taken += 1
		get_viewport().get_texture().get_image().save_png("user://view_%d.png" % _taken)

## The camera runs each lane once, so every pass shows the same views.
func _fly(t: float) -> void:
	var names: Array = paths.keys()
	var lane: int = mini(int(t * 3.0), 2)
	var line: PackedVector3Array = paths[names[lane]]
	var at: float = fmod(t * 3.0, 1.0) * (line.size() - 6.0) if t < 1.0 else line.size() - 6.0
	var i: int = int(at)
	var here: Vector3 = line[i].lerp(line[i + 1], at - i) + Vector3.UP * 1.68
	var target: Vector3 = (line[mini(i + 4, line.size() - 1)] + line[mini(i + 5, line.size() - 1)]) * 0.5 + Vector3.UP * 1.45
	camera.global_position = here
	if here.distance_squared_to(target) > 0.01:
		var want: Basis = Basis.looking_at(target - here)
		camera.global_basis = want if at < 0.2 else camera.global_basis.slerp(want, 0.12).orthonormalized()

func _record() -> void:
	var sorted: PackedFloat32Array = frames.duplicate()
	sorted.sort()
	var total: float = 0.0
	for f: float in sorted:
		total += f
	var slow: int = maxi(1, int(sorted.size() * 0.01))
	var slow_total: float = 0.0
	for i: int in slow:
		slow_total += sorted[sorted.size() - 1 - i]
	results.append({
		"name": PASSES[pass_index]["name"], "average": sorted.size() / total, "low": slow / slow_total,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"process": script_us / 1000.0 / maxi(1, sorted.size()),
		"physics": look_us / 1000.0 / maxi(1, look_ticks),
		"video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
	})

func _finish() -> void:
	var method: String = RenderingServer.get_current_rendering_method()
	var text: String = "Monsoon Line performance test\nRenderer: %s\nGraphics: %s\nProcessor: %s\n\n" % [method, RenderingServer.get_video_adapter_name(), OS.get_processor_name()]
	for r: Dictionary in results:
		text += "%s\n    average %d fps, slowest 1%% %d fps\n" % [r["name"], roundi(r["average"]), roundi(r["low"])]
	var last: Dictionary = results[1]
	text += "\nDraw calls %d, animation %.2f ms, bot sight %.2f ms, video memory %d MB\n" % [last["draws"], last["process"], last["physics"], last["video"]]
	var file_name: String = "result_%s.txt" % method
	var path: String = OS.get_executable_path().get_base_dir().path_join(file_name)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		path = OS.get_user_data_dir().path_join(file_name)
		file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(text)
		file.close()
	print(text)
	var web: bool = OS.has_feature("web")
	label.text = text + ("\nTake a screenshot of this result.\nEnter: walk around the map" if web else "\nSaved as %s\nEnter: walk around the map     Esc: quit" % file_name)
	get_viewport().scaling_3d_scale = 1.0
	if OS.get_cmdline_user_args().has("--quit"):
		if shots:
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://result.png")
			_start_walking()
			await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://walk.png")
			print("WALK floor ", player.is_on_floor(), " y ", snappedf(player.position.y, 0.01))
		get_tree().quit()

func _start_walking() -> void:
	walking = true
	label.text = "WASD move, mouse look, Space jump, " + ("Esc frees the mouse, click to return" if OS.has_feature("web") else "Esc quit")
	player = CharacterBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	player.add_child(shape)
	add_child(player)
	player.position = (paths["pier"] as PackedVector3Array)[6] + Vector3.UP * 0.3
	yaw = -PI / 2.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _walk(delta: float) -> void:
	var move: Vector2 = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length(1.0)
	var dir: Vector3 = Basis(Vector3.UP, yaw) * Vector3(move.x, 0, move.y)
	player.velocity.x = move_toward(player.velocity.x, dir.x * 5.2, delta * 45.0)
	player.velocity.z = move_toward(player.velocity.z, dir.z * 5.2, delta * 45.0)
	player.velocity.y -= 15.0 * delta
	if player.is_on_floor() and Input.is_physical_key_pressed(KEY_SPACE):
		player.velocity.y = 5.0
	player.move_and_slide()
	camera.global_position = player.global_position + Vector3.UP * 1.68
	camera.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and walking:
		yaw -= (event as InputEventMouseMotion).relative.x * 0.0022
		pitch = clampf(pitch - (event as InputEventMouseMotion).relative.y * 0.0022, -1.5, 1.5)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if not OS.has_feature("web"):
				get_tree().quit()
		elif event.keycode == KEY_ENTER and pass_index >= PASSES.size() and not walking:
			_start_walking()
	elif event is InputEventMouseButton and event.pressed and walking:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
