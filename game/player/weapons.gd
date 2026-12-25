class_name Weapons
extends Node3D
## Holds the owned weapons, fires them, and moves the first-person view.

signal fired(id: String)
signal hit(part: String, down: bool)
signal impact(point: Vector3, normal: Vector3)
signal reload_started(id: String)
signal reload_ended
signal dry

const SLOTS: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]
const VIEW_SCALE: float = 0.4   # drawn small and close, so it does not poke through walls

var player: Player
var camera: Camera3D
var targets: Array[PracticeTarget] = []
var current: String = "ironhorn"
var data: Dictionary = {}
var ammo: Dictionary = {}
var trigger: bool = false
var want_aim: bool = false
var shots: int = 0
var hits: int = 0
var headshots: int = 0
var reloading: float = 0.0
var aim: float = 0.0
var recoil: Vector2 = Vector2.ZERO
var shown_recoil: Vector2 = Vector2.ZERO
var heat: float = 0.0
var burst: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _since_shot: float = 9.0
var _pulled: bool = false
var _swap: float = 0.0
var _kick: float = 0.0
var _roll: float = 0.0
var _flash: float = 0.0
var _sway: Vector2 = Vector2.ZERO
var _views: Dictionary = {}
var _meta: Dictionary = {}
var _flash_mesh: MeshInstance3D = MeshInstance3D.new()
var _flash_material: StandardMaterial3D = StandardMaterial3D.new()
var _clock: float = 0.0

func _ready() -> void:
	rng.randomize()
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/viewmodels.json"))
	for id: String in SLOTS:
		var holder: Node3D = Node3D.new()
		var model: Node3D = (load("res://assets/view_%s.glb" % id) as PackedScene).instantiate()
		model.rotation.y = PI
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/view_%s_colour.png" % id)
		var surface: Texture2D = load("res://assets/view_%s_surface.png" % id)
		mat.roughness_texture = surface
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic_texture = surface
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.metallic = 0.12
		mat.metallic_specular = 0.45
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(model)
		holder.visible = false
		add_child(holder)
		_views[id] = holder
		ammo[id] = int(Items.weapon(id)["magazine"])
	scale = Vector3.ONE * VIEW_SCALE
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	_flash_mesh.mesh = quad
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.78, 1.0))
	g.set_color(1, Color(1.0, 0.42, 0.10, 0.0))
	g.add_point(0.28, Color(1.0, 0.70, 0.30, 0.75))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	_flash_material.albedo_texture = tex
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mesh.material_override = _flash_material
	add_child(_flash_mesh)
	select(current)

func select(id: String) -> void:
	if id == current and not data.is_empty():
		return
	(_views[current] as Node3D).visible = false
	current = id
	data = Items.weapon(id)
	(_views[id] as Node3D).visible = true
	_flash_mesh.reparent(_views[id], false)
	_flash_mesh.position = _vec(_meta[id]["muzzle"])
	reloading = 0.0
	_swap = 0.32
	recoil = Vector2.ZERO
	heat = 0.0
	burst = 0
	_since_shot = 9.0
	if player:
		player.speed_factor = data["move_speed"]

func reload() -> void:
	if reloading > 0.0 or ammo[current] >= int(data["magazine"]) or _swap > 0.0:
		return
	reloading = data["reload"]
	reload_started.emit(current)

func scoped() -> bool:
	return data["class"] in ["Sniper", "Marksman rifle"] and aim > 0.92

func spread_now() -> float:
	return Ballistics.spread(data, player.stance, aim > 0.6, heat)

func look_zoom() -> float:
	return camera.fov / 60.0

func _process(delta: float) -> void:
	_clock += delta
	_since_shot += delta
	_swap = maxf(0.0, _swap - delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			ammo[current] = int(data["magazine"])
			reload_ended.emit()
	aim = move_toward(aim, 1.0 if want_aim and reloading <= 0.0 and _swap <= 0.0 else 0.0, delta * (4.2 if data["class"] == "Sniper" else 6.5))
	player.aiming = aim > 0.4
	var gap: float = 60.0 / data["rpm"]
	if trigger and _swap <= 0.0 and reloading <= 0.0 and _since_shot >= gap and (Items.is_automatic(data) or not _pulled):
		if ammo[current] > 0:
			_shoot()
		elif not _pulled:
			dry.emit()
			reload()
		_pulled = true
	if not trigger:
		_pulled = false
	# A slow action settles while the next round is loaded, so its next shot is true again.
	if _since_shot > minf(gap, Ballistics.SETTLE_DELAY):
		var settle: float = exp(-float(data["recovery"]) * delta)
		recoil *= settle
		heat *= exp(-float(data["recovery"]) * delta * 1.4)
	if _since_shot > gap + 0.24:
		burst = 0
	shown_recoil = shown_recoil.lerp(recoil, 1.0 - exp(-delta * 34.0))
	_place_camera(delta)
	_place_view(delta)

func aim_heading() -> float:
	return player.heading + shown_recoil.x

func aim_elevation() -> float:
	return clampf(player.elevation + shown_recoil.y, -89.0, 89.0)

func _place_camera(delta: float) -> void:
	camera.global_position = player.global_position + Vector3.UP * player.eye
	camera.global_basis = Basis(Vector3.UP, -deg_to_rad(aim_heading())) * Basis(Vector3.RIGHT, deg_to_rad(aim_elevation()))
	var closest: float = 13.0 if data["class"] == "Sniper" else 44.0
	camera.fov = lerpf(60.0, closest, smoothstep(0.0, 1.0, aim))

func _shoot() -> void:
	var cone: float = spread_now()
	var from: Vector3 = camera.global_position
	shots += 1
	ammo[current] = int(ammo[current]) - 1
	var landed: bool = false
	var best_part: String = ""
	var downed: bool = false
	for i: int in int(data["pellets"]):
		var angle: float = rng.randf() * TAU
		var away: float = cone * sqrt(rng.randf())
		var dir: Vector3 = Ballistics.direction(aim_heading() + away * cos(angle), aim_elevation() + away * sin(angle))
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + dir * 120.0)
		q.exclude = [player.get_rid()]
		var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		var limit: float = from.distance_to(wall["position"]) if not wall.is_empty() else 120.0
		var who: PracticeTarget = null
		var found: Dictionary = {}
		for t: PracticeTarget in targets:
			var r: Dictionary = t.trace(from, dir)
			if not r.is_empty() and r["distance"] < limit:
				limit = r["distance"]
				who = t
				found = r
		if who:
			landed = true
			var head: bool = found["part"] == "head"
			if best_part != "head":
				best_part = found["part"]
			who.hurt(Ballistics.damage(data, limit, head), head)
			downed = downed or who.down >= 0.0
		elif not wall.is_empty():
			impact.emit(wall["position"], wall["normal"])
	if landed:
		hits += 1
		if best_part == "head":
			headshots += 1
		hit.emit(best_part, downed)
	var step: Vector2 = Ballistics.recoil_step(data, burst)
	recoil += Vector2(step.x * rng.randf_range(0.82, 1.18), step.y * rng.randf_range(0.82, 1.18))
	heat = minf(heat + data["bloom"], data["bloom"] * 12.0)
	burst += 1
	_since_shot = 0.0
	_kick = 1.0
	_flash = 1.0
	_roll = rng.randf_range(-1.0, 1.0)
	_flash_mesh.rotation.z = rng.randf() * TAU
	fired.emit(current)

func _place_view(delta: float) -> void:
	var heavy: bool = data["class"] in ["Sniper", "Shotgun"]
	_kick *= exp(-delta * (6.5 if heavy else 14.0))
	_flash = maxf(0.0, _flash - delta * 20.0)
	_flash_mesh.visible = _flash > 0.0
	_flash_material.albedo_color = Color(1, 1, 1, _flash)
	var view: Node3D = _views[current]
	view.visible = not scoped()
	var turn: Quaternion = Quaternion(_vec(_meta[current]["forward"]).normalized(), Vector3.FORWARD)
	var sight: Vector3 = turn * _vec(_meta[current]["sight"])
	var k: float = smoothstep(0.0, 1.0, aim)
	var hip: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.012, 0.0))
	var ads: Transform3D = Transform3D(Basis(turn), Vector3(-sight.x, -sight.y, 0.05))
	var pose: Transform3D = hip.interpolate_with(ads, k)
	var flat: float = Vector2(player.velocity.x, player.velocity.z).length()
	var bob: float = (0.0 if player.stance == "air" else flat / Player.RUN) * lerpf(1.0, 0.12, k)
	var phase: float = _clock * 9.5
	pose.origin += Vector3(cos(phase) * 0.006, -absf(sin(phase)) * 0.009, 0.0) * bob
	pose.origin += Vector3(sin(_clock * 1.1) * 0.0012, sin(_clock * 1.7) * 0.0015, 0.0) * (1.0 - k)
	var tilt: float = 0.0
	if reloading > 0.0:
		var t: float = 1.0 - reloading / data["reload"]
		var down: float = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.80, 1.0, t))
		pose.origin.y -= 0.11 * down + 0.012 * sin(t * 24.0) * down
		tilt = -0.42 * down
	pose.origin.y -= 0.34 * smoothstep(0.0, 0.32, _swap)
	var power: float = (2.1 if heavy else 1.0) * lerpf(1.0, 0.45, k)
	pose.origin += Vector3(0.0, 0.004, 0.026) * _kick * power
	pose.basis = pose.basis * Basis(Vector3.RIGHT, 0.030 * _kick * power + tilt * 0.6) * Basis(Vector3.BACK, 0.022 * _kick * _roll * power + tilt)
	view.transform = pose

func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
