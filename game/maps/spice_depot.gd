class_name SpiceDepot
extends Node3D
## The map: surfaces with baked light, collision, sky, and walking routes.

const SURFACES: Array[String] = ["concrete", "cobble", "planks", "brick", "plaster", "metal", "roof", "rust_teal", "wood", "sack", "tarp", "rust_yellow", "rust_red"]
const FLOORS: Array[String] = ["concrete", "cobble", "planks"]

## Which texture gives a surface its fine grain up close, how small, and how strong.
const GRAIN: Dictionary = {"brick": ["plaster", 2.9, 0.42], "plaster": ["plaster", 4.6, 0.55], "concrete": ["concrete", 5.3, 0.6], "cobble": ["concrete", 6.1, 0.35], "planks": ["concrete", 5.2, 0.3], "wood": ["plaster", 3.4, 0.25], "metal": ["metal", 4.1, 0.5], "roof": ["metal", 3.6, 0.4], "rust_teal": ["rust_teal", 4.1, 0.45], "rust_red": ["rust_red", 4.1, 0.45], "rust_yellow": ["rust_yellow", 4.1, 0.45], "sack": ["sack", 2.7, 0.4], "tarp": ["tarp", 2.7, 0.4]}
## What a bullet or a boot finds there.
const KIND: Dictionary = {"brick": "brick", "plaster": "stone", "concrete": "stone", "cobble": "stone", "planks": "wood", "wood": "wood", "metal": "metal", "roof": "metal", "rust_teal": "metal", "rust_red": "metal", "rust_yellow": "metal", "sack": "soft", "tarp": "soft", "window": "glass", "lamp": "glass", "dark": "metal"}

var world_materials: Array[ShaderMaterial] = []
var paths: Dictionary = {}

var _faces: Dictionary = {}
var _light: Image
var _glass: ShaderMaterial
var _holes: PackedVector4Array = []
var _afloat: Array[Array] = []
var _clock: float = 0.0
const HOLES: int = 24
const SEA: float = -1.45     # height of the water

func set_flash(at: Vector3, power: float) -> void:
	for m: ShaderMaterial in world_materials:
		m.set_shader_parameter("flash", Vector4(at.x, at.y, at.z, power))

## What people call the place where someone stands.
static func zone_at(at: Vector3) -> String:
	if at.y > 2.4:
		return "Loft"
	if at.z >= 6.5:
		return "Pier"
	if at.x < -23.4:
		return "CT Base"
	if at.x > 23.4:
		return "T Base"
	if at.z < -8.0:
		return "Warehouse"
	return "Yard"

## Kind of surface at a ray hit: stone, brick, wood, metal, glass or soft.
func kind_of(hit: Dictionary) -> String:
	var body: Object = hit.get("collider")
	return body.get_meta("kind", "stone") if body else "stone"

## Brightness baked at a ray hit, so a mark in a dark corner is dark too.
func light_at(hit: Dictionary) -> Color:
	var body: Object = hit.get("collider")
	var i: int = hit.get("face_index", -1)
	var plain: Color = Color(0.6, 0.55, 0.52)
	if body == null or i < 0 or not _faces.has(body.get_meta("surface", "")):
		return plain
	var f: Array = _faces[body.get_meta("surface")]
	var points: PackedVector3Array = f[0]
	var uv: PackedVector2Array = f[1]
	if i * 3 + 2 >= points.size():
		return plain
	var w: Vector3 = Geometry3D.get_triangle_barycentric_coords(hit["position"], points[i * 3], points[i * 3 + 1], points[i * 3 + 2])
	var at: Vector2 = uv[i * 3] * w.x + uv[i * 3 + 1] * w.y + uv[i * 3 + 2] * w.z
	var c: Color = _light.get_pixel(clampi(int(at.x * _light.get_width()), 0, _light.get_width() - 1), clampi(int(at.y * _light.get_height()), 0, _light.get_height() - 1))
	# The same sum as in world.gdshader.
	var l: Vector3 = Vector3(c.r * c.r, c.g * c.g, c.b * c.b) * 14.4
	var level: float = l.dot(Vector3(0.3, 0.5, 0.2))
	l = l / (1.0 + maxf(level - 0.9, 0.0) * 0.42) + Vector3(0.33, 0.32, 0.34) * lerpf(1.8, 1.0, smoothstep(0.0, 0.9, level))
	return Color(l.x, l.y, l.z)

func _add_surface(mesh: ArrayMesh, index: int, key: String, place: Transform3D) -> void:
	var a: Array = mesh.surface_get_arrays(index)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = []
	var light: PackedVector2Array = []
	points.resize(ids.size())
	light.resize(ids.size())
	for i: int in ids.size():
		points[i] = place * v[ids[i]]
		light[i] = uv[ids[i]]
	_faces[key] = [points, light]
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var faces: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	faces.set_faces(points)
	shape.shape = faces
	body.add_child(shape)
	body.set_meta("surface", key)
	body.set_meta("kind", KIND.get(key, "stone"))
	add_child(body)

## A shot breaks a hole in the pane. A second one close by makes most of the pane fall out. Returns the size of the hole.
func break_glass(point: Vector3) -> float:
	var size: float = randf_range(0.10, 0.16)
	var i: int = -1
	for k: int in _holes.size():
		if Vector3(_holes[k].x, _holes[k].y, _holes[k].z).distance_to(point) < _holes[k].w + 0.22:
			i = k
	if i >= 0:
		size = minf(0.62, _holes[i].w + randf_range(0.16, 0.30))
		_holes[i].w = size
	else:
		if _holes.size() >= HOLES:
			_holes.remove_at(0)
		_holes.append(Vector4(point.x, point.y, point.z, size))
	_show_holes()
	return size

func mend_glass() -> void:
	_holes.clear()
	_show_holes()

func _show_holes() -> void:
	if _glass == null:
		return
	var full: PackedVector4Array = _holes.duplicate()
	full.resize(HOLES)
	_glass.set_shader_parameter("holes", full)
	_glass.set_shader_parameter("hole_count", _holes.size())

func surface_of(hit: Dictionary) -> String:
	var body: Object = hit.get("collider")
	return body.get_meta("surface", "") if body else ""

## The quay under the pier and the moored boats. Their light is baked into their own pictures.
func _add_quay() -> void:
	var scene: Node3D = (load("res://assets/quay.glb") as PackedScene).instantiate()
	add_child(scene)
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var key: String = String(m.name)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = load("res://assets/%s_colour.png" % key)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.material_override = mat
		if key != "quay":
			_afloat.append([m, m.transform, 1.0 if key == "boat" else 1.9])

## Boats rise and roll a little on the water.
func _process(delta: float) -> void:
	_clock += delta
	for b: Array in _afloat:
		var t: float = _clock * (0.75 + 0.2 * b[2])
		var roll: Basis = Basis(Vector3.RIGHT, 0.014 * b[2] * sin(t * 0.9)) * Basis(Vector3.BACK, 0.007 * b[2] * sin(t * 0.63 + 1.0))
		(b[0] as Node3D).transform = (b[1] as Transform3D) * Transform3D(roll, Vector3(0, 0.030 * b[2] * sin(t), 0))

func set_shine(amount: float) -> void:
	for m: ShaderMaterial in world_materials:
		m.set_shader_parameter("shine", amount)

func _ready() -> void:
	var map: Node3D = (load("res://assets/map_spice_depot.glb") as PackedScene).instantiate()
	add_child(map)
	var lamps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lamps.json"))
	var lamp_points: PackedVector3Array = []
	for l: Array in lamps:
		lamp_points.append(Vector3(l[0], l[1], l[2]))
	var light_map: Texture2D = load("res://assets/map_light.png")
	_light = light_map.get_image()
	if _light.is_compressed():
		_light.decompress()
	var sky_map: Texture2D = load("res://assets/sky.jpg")
	var world_shader: Shader = load("res://shaders/world.gdshader")
	for mesh_node: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		for i: int in mesh_node.mesh.get_surface_count():
			var key: String = mesh_node.mesh.surface_get_material(i).resource_name
			_add_surface(mesh_node.mesh, i, key, mesh_node.transform)
			if SURFACES.has(key):
				var m: ShaderMaterial = ShaderMaterial.new()
				m.shader = world_shader
				m.set_shader_parameter("colour_map", load("res://assets/tex_%s_colour.png" % key))
				m.set_shader_parameter("detail_map", load("res://assets/tex_%s_detail.png" % key))
				m.set_shader_parameter("light_map", light_map)
				m.set_shader_parameter("sky_map", sky_map)
				m.set_shader_parameter("grain_map", load("res://assets/tex_%s_colour.png" % GRAIN[key][0]))
				m.set_shader_parameter("grain_scale", GRAIN[key][1])
				m.set_shader_parameter("grain_amount", GRAIN[key][2])
				m.set_shader_parameter("floor_surface", FLOORS.has(key))
				m.set_shader_parameter("lamps", lamp_points)
				world_materials.append(m)
				mesh_node.set_surface_override_material(i, m)
			elif key == "window":
				var glass: ShaderMaterial = ShaderMaterial.new()
				glass.shader = load("res://shaders/window.gdshader")
				glass.set_shader_parameter("sky_map", sky_map)
				glass.set_shader_parameter("smudge", load("res://assets/tex_plaster_colour.png"))
				glass.set_shader_parameter("hole_count", 0)
				_glass = glass
				mesh_node.set_surface_override_material(i, glass)
			else:
				var plain: StandardMaterial3D = StandardMaterial3D.new()
				plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				plain.albedo_color = {"lamp": Color(1.0, 0.86, 0.6), "window": Color(1.0, 0.68, 0.36)}.get(key, Color(0.02, 0.02, 0.02))
				mesh_node.set_surface_override_material(i, plain)
	var sea: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	sea.mesh = plane
	sea.position.y = SEA
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = load("res://shaders/sea.gdshader")
	water.set_shader_parameter("sky_map", sky_map)
	water.set_shader_parameter("waves", load("res://assets/sea_waves.png"))
	sea.material_override = water
	add_child(sea)
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_material: ShaderMaterial = ShaderMaterial.new()
	sky_material.shader = load("res://shaders/dusk_sky.gdshader")
	sky_material.set_shader_parameter("sky_map", sky_map)
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.50, 0.50)
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.tonemap_white = 1.6
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 52, 0)
	sun.light_color = Color(1.0, 0.76, 0.56)
	sun.light_energy = 1.0
	add_child(sun)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/paths.json"))
	for key: String in data:
		var line: PackedVector3Array = []
		for p: Array in data[key]:
			line.append(Vector3(p[0], p[1], p[2]))
		paths[key] = line
	_add_ramps()
	_add_quay()

## Smooth ramps over the loft stairs, and a wall that keeps people out of the sea. Bullets, grenades and dropped guns fly through it.
func _add_ramps() -> void:
	for side: float in [-1.0, 1.0]:
		var run: float = 5.0
		var rise: float = 3.2
		_block(Vector3(side * 7.92, 1.474, -20.7), Vector3(sqrt(run * run + rise * rise) + 0.05, 0.3, 1.8), Vector3(0, 0, -side * atan2(rise, run)))
	_block(Vector3(0, 3, 22.3), Vector3(64, 8, 0.4), Vector3.ZERO, Ray.EDGE)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(side * 30.4, 3, 0), Vector3(0.4, 8, 46), Vector3.ZERO, Ray.EDGE)

func _block(at: Vector3, size: Vector3, turn: Vector3, layer: int = Ray.MAP) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	if layer == Ray.MAP:
		body.set_meta("kind", "wood")
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation = turn
	add_child(body)
