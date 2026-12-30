class_name SpiceDepot
extends Node3D
## The map: surfaces with baked light, collision, sky, and walking routes.

const SURFACES: Array[String] = ["concrete", "cobble", "planks", "brick", "plaster", "metal", "roof", "rust_teal", "wood", "sack", "tarp", "rust_yellow", "rust_red"]
const FLOORS: Array[String] = ["concrete", "cobble", "planks"]

## Which texture gives a surface its fine grain up close, how small, and how strong.
const GRAIN: Dictionary = {"brick": ["plaster", 2.9, 0.42], "plaster": ["plaster", 4.6, 0.55], "concrete": ["concrete", 5.3, 0.6], "cobble": ["concrete", 6.1, 0.35], "planks": ["concrete", 5.2, 0.3], "wood": ["plaster", 3.4, 0.25], "metal": ["metal", 4.1, 0.5], "roof": ["metal", 3.6, 0.4], "rust_teal": ["rust_teal", 4.1, 0.45], "rust_red": ["rust_red", 4.1, 0.45], "rust_yellow": ["rust_yellow", 4.1, 0.45], "sack": ["sack", 2.7, 0.4], "tarp": ["tarp", 2.7, 0.4]}
## Average brightness of each grain texture, so the shader does not have to look it up for every pixel.
const GRAIN_MEAN: Dictionary = {"concrete": 0.0378, "metal": 0.0388, "plaster": 0.1337, "rust_red": 0.0342, "rust_teal": 0.0402, "rust_yellow": 0.1182, "sack": 0.1191, "tarp": 0.0935}
## What a bullet or a boot finds there.
const KIND: Dictionary = {"brick": "brick", "plaster": "stone", "concrete": "stone", "cobble": "stone", "planks": "wood", "wood": "wood", "metal": "metal", "roof": "metal", "rust_teal": "metal", "rust_red": "metal", "rust_yellow": "metal", "sack": "soft", "tarp": "soft", "lamp": "glass", "dark": "metal"}

var world_materials: Array[ShaderMaterial] = []
var paths: Dictionary = {}

var _faces: Dictionary = {}
var _light: Image
var _glass: ShaderMaterial
var _holes: PackedVector4Array = []
var _afloat: Array[Array] = []
var _clock: float = 0.0
const HOLES: int = 40
var panes: Array = []        # each pane of glass: middle x, y, z, width, height
var _pane_body: StaticBody3D
var bulbs: PackedVector3Array = []          # every lamp; the first nine also shine in the wet floor
var dark: Dictionary = {}                   # broken lamps and the seconds until they burn again
const LAMP_BACK: float = 60.0               # in training; a new round mends them all at once
var _halos: MultiMesh
var _soot: MultiMesh                        # the dark inside of the shade of a broken lamp
var _bulb_glass: ShaderMaterial
var _light_map: Texture2D
var _relight: SubViewport                   # draws the baked light once more without the broken lamps
var _relight_look: ShaderMaterial
var _room: Dictionary = {}                  # free space around the walking routes, measured when it is first needed
## Rows of barrels: middle x and z, length and depth.
const BARRELS: Array[Vector4] = [Vector4(-13.005, 19.62, 2.46, 0.64), Vector4(12.995, 15.62, 2.46, 0.64), Vector4(-6.505, 14.32, 2.46, 0.64), Vector4(6.495, 19.52, 2.46, 0.64), Vector4(-1.74, 20.06, 0.64, 3.62)]
const SEA: float = -1.45     # height of the water

func set_flash(at: Vector3, power: float) -> void:
	for m: ShaderMaterial in world_materials:
		m.set_shader_parameter("flash", Vector4(at.x, at.y, at.z, power))

## The two places for the C4: middle and half its length and depth. Both are a little nearer to the base of the Counter Terrorists, who guard them.
const SITES: Dictionary = {"A": Rect2(-17.0, -17.0, 6.0, 4.0), "B": Rect2(-9.1, 16.9, 4.6, 4.3)}

## Sprayed on the walls where a way parts: about where on the wall, the way out of the wall, the letter, and the side that the arrow points to for
## somebody who looks at it (-1 left, 1 right).
const SIGNS: Array = [
	[Vector3(23.2, 1.65, -1.3), Vector3.RIGHT, "A", 1], [Vector3(23.2, 1.65, 1.0), Vector3.RIGHT, "B", -1], [Vector3(22.6, 1.65, -15.0), Vector3.RIGHT, "A", -1],
	[Vector3(-23.2, 1.65, -1.3), Vector3.LEFT, "A", -1], [Vector3(-23.2, 1.65, 1.0), Vector3.LEFT, "B", 1], [Vector3(-22.6, 1.65, -15.0), Vector3.LEFT, "A", 1],
	[Vector3(-4.5, 1.65, -7.7), Vector3.BACK, "A", -1], [Vector3(4.5, 1.65, -7.7), Vector3.BACK, "A", -1], [Vector3(-19.0, 1.65, -7.7), Vector3.BACK, "A", -1],
	[Vector3(16.6, 1.65, -8.3), Vector3.FORWARD, "A", 1], [Vector3(-14.0, 1.65, -8.3), Vector3.FORWARD, "B", -1],
	[Vector3(-3.0, 1.65, 5.6), Vector3.FORWARD, "B", 1], [Vector3(0.0, 1.65, -1.8), Vector3.FORWARD, "B", 1],
	[Vector3(-20.0, 1.65, 13.0), Vector3.RIGHT, "A", 1], [Vector3(20.0, 1.65, 13.0), Vector3.LEFT, "A", -1], [Vector3(10.4, 1.65, 12.1), Vector3.RIGHT, "B", -1]]
const SIGN_SIZE: Vector2 = Vector2(1.75, 1.05)

static func site_at(at: Vector3) -> String:
	for name: String in SITES:
		if at.y < 1.0 and (SITES[name] as Rect2).has_point(Vector2(at.x, at.z)):
			return name
	return ""

## The letters on the floor. The paint takes the light of the floor under it, point by point.
func _paint_sites() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for name: String in SITES:
		var middle: Vector2 = (SITES[name] as Rect2).get_center()
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n: int = 12
		var wide: float = 3.4
		for r: int in n + 1:
			for c: int in n + 1:
				var k: Vector2 = Vector2(c, r) / n
				var at: Vector3 = Vector3(middle.x + (k.x - 0.5) * wide, 0.0, middle.y + (k.y - 0.5) * wide)
				var hit: Dictionary = space.intersect_ray(Ray.make(at + Vector3.UP * 0.8, at + Vector3.DOWN * 0.5))
				at.y = (hit["position"] as Vector3).y + 0.012 if not hit.is_empty() else 0.012
				tool.set_color(light_at(hit) * 0.5)   # up to twice as bright as a colour can say
				tool.set_uv(Vector2(1.0 - k.y, k.x))   # to be read by those who come from the east
				tool.add_vertex(at)
		for r: int in n:
			for c: int in n:
				var i: int = r * (n + 1) + c
				for v: int in [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1]:
					tool.add_index(v)
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = load("res://shaders/paint.gdshader")
		look.set_shader_parameter("paint", load("res://assets/site_%s.png" % name.to_lower()))
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

## All signs are one mesh with one picture, and each point has the light of the wall behind it.
func _paint_signs() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide: int = 6
	var high: int = 4
	var first: int = 0
	for s: Array in SIGNS:
		var out: Vector3 = s[1]
		var right: Vector3 = Vector3.UP.cross(out)
		var cell: Vector2 = Vector2(0.0 if s[3] < 0 else 0.5, 0.0 if s[2] == "A" else 0.5)
		for r: int in high + 1:
			for c: int in wide + 1:
				var k: Vector2 = Vector2(float(c) / wide, float(r) / high)
				var at: Vector3 = (s[0] as Vector3) + right * (k.x - 0.5) * SIGN_SIZE.x + Vector3.UP * (0.5 - k.y) * SIGN_SIZE.y
				var hit: Dictionary = space.intersect_ray(Ray.make(at + out * 0.9, at - out * 0.5))
				if not hit.is_empty():
					at = (hit["position"] as Vector3) + out * 0.012
				tool.set_color(light_at(hit) * 0.5)
				tool.set_uv(cell + k * 0.5)
				tool.add_vertex(at)
		for r: int in high:
			for c: int in wide:
				var i: int = first + r * (wide + 1) + c
				for v: int in [i, i + 1, i + wide + 1, i + 1, i + wide + 2, i + wide + 1]:
					tool.add_index(v)
		first += (wide + 1) * (high + 1)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = load("res://shaders/paint.gdshader")
	look.set_shader_parameter("paint", load("res://assets/signs.png"))
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name = "Signs"
	add_child(node)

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

## A soft glow around every bulb. The shade hides it from above.
func _add_halos() -> void:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.4, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.80, 0.50), Color(0.62, 0.38, 0.17), Color(0.16, 0.085, 0.032), Color.BLACK])
	var round_glow: GradientTexture2D = GradientTexture2D.new()
	round_glow.gradient = fade
	round_glow.fill = GradientTexture2D.FILL_RADIAL
	round_glow.fill_from = Vector2(0.5, 0.5)
	round_glow.fill_to = Vector2(0.5, 0.0)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = round_glow
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.95, 0.95)
	quad.material = m
	for b: Array in JSON.parse_string(FileAccess.get_file_as_string("res://assets/bulbs.json")):
		bulbs.append(Vector3(b[0], b[1], b[2]))
	var all: MultiMesh = MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = quad
	all.instance_count = bulbs.size()
	for i: int in bulbs.size():
		all.set_instance_transform(i, Transform3D(Basis.IDENTITY, bulbs[i] + Vector3.DOWN * 0.02))
	_halos = all
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = all
	add_child(node)
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.062
	cone.bottom_radius = 0.186
	cone.height = 0.104
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 14
	cone.rings = 1
	var black: StandardMaterial3D = StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	black.albedo_color = Color(0.13, 0.12, 0.11)
	cone.material = black
	_soot = MultiMesh.new()
	_soot.transform_format = MultiMesh.TRANSFORM_3D
	_soot.mesh = cone
	_soot.instance_count = bulbs.size()
	_soot.visible_instance_count = 0
	var inner: MultiMeshInstance3D = MultiMeshInstance3D.new()
	inner.multimesh = _soot
	add_child(inner)

## The lamp whose bulb or shade is at this place, or -1. A broken one no longer counts.
func bulb_at(point: Vector3) -> int:
	for i: int in bulbs.size():
		if not dark.has(i) and bulbs[i].distance_to(point) < 0.25:
			return i
	return -1

func break_lamp(i: int) -> bool:
	if dark.has(i):
		return false
	dark[i] = LAMP_BACK
	_show_lamps()
	return true

func mend_lamps() -> void:
	if not dark.is_empty():
		dark.clear()
		_show_lamps()

## Takes the light of the broken lamps out of the baked picture. It is drawn once per change and costs nothing afterwards.
func _show_lamps() -> void:
	var points: PackedVector3Array = bulbs.slice(0, 9)
	var out: PackedVector4Array = []
	for i: int in bulbs.size():
		var gone: bool = dark.has(i)
		_halos.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.0001 if gone else 1.0)), bulbs[i] + Vector3.DOWN * 0.02))
		out.append(Vector4(bulbs[i].x, bulbs[i].y, bulbs[i].z, 1.0 if gone else 0.0))
		if gone and i < 9:
			points[i] = Vector3(0, -900, 0)
	_bulb_glass.set_shader_parameter("bulbs", out)
	var n: int = 0
	for i: int in dark:
		_soot.set_instance_transform(n, Transform3D(Basis.IDENTITY, bulbs[i] + Vector3.UP * 0.052))
		n += 1
	_soot.visible_instance_count = n
	var light: Texture2D = _light_map
	if not dark.is_empty():
		if _relight == null:
			_add_relight()
		var off: PackedFloat32Array = []
		for i: int in bulbs.size():
			off.append(1.0 if dark.has(i) else 0.0)
		_relight_look.set_shader_parameter("off", off)
		_relight.render_target_update_mode = SubViewport.UPDATE_ONCE
		light = _relight.get_texture()
	for m: ShaderMaterial in world_materials:
		m.set_shader_parameter("light_map", light)
		m.set_shader_parameter("lamps", points)

func _add_relight() -> void:
	_relight = SubViewport.new()
	_relight.size = Vector2i(_light_map.get_width(), _light_map.get_height())
	_relight.disable_3d = true
	_relight.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var sheet: ColorRect = ColorRect.new()
	sheet.size = Vector2(_relight.size)
	_relight_look = ShaderMaterial.new()
	_relight_look.shader = load("res://shaders/relight.gdshader")
	_relight_look.set_shader_parameter("all", _light_map)
	_relight_look.set_shader_parameter("rest", load("res://assets/map_light_rest.png"))
	for i: int in 6:
		_relight_look.set_shader_parameter("part%d" % i, load("res://assets/lamp_light_%d.png" % i))
	var tint: PackedVector3Array = []
	for t: Array in JSON.parse_string(FileAccess.get_file_as_string("res://assets/lamp_tint.json")):
		tint.append(Vector3(t[0], t[1], t[2]))
	_relight_look.set_shader_parameter("tint", tint)
	sheet.material = _relight_look
	_relight.add_child(sheet)
	add_child(_relight)

## Free space around a place on a walking route, up to 1.3 m. Bodies only have to feel their way where it is narrow.
func room_at(key: Vector3) -> float:
	if not _room.has(key):
		var ball: CylinderShape3D = CylinderShape3D.new()
		ball.height = 1.2
		var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.collision_mask = Ray.MAP | Ray.EDGE
		q.transform.origin = key + Vector3.UP * 1.0
		var free: float = 0.0
		for r: float in [0.3, 0.45, 0.55, 0.65, 0.8, 1.0, 1.3]:
			ball.radius = r
			if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				break
			free = r
		_room[key] = free
	return _room[key]

## All panes as one thin mesh, and a flat box for each, so that shots and blades can find them. Looking through is free.
func _add_glass(sky_map: Texture2D) -> void:
	panes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/panes.json"))
	_pane_body = StaticBody3D.new()
	_pane_body.collision_layer = Ray.GLASS
	_pane_body.collision_mask = 0
	_pane_body.set_meta("kind", "glass")
	_pane_body.set_meta("surface", "window")
	add_child(_pane_body)
	var points: PackedVector3Array = []
	var sizes: PackedVector2Array = []
	var middles: PackedVector2Array = []
	for p: Array in panes:
		var c: Vector3 = Vector3(p[0], p[1], p[2])
		for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			points.append(c + Vector3(k.x * p[3] * 0.5, k.y * p[4] * 0.5, 0.0))
			sizes.append(Vector2(p[3], p[4]))
			middles.append(Vector2(c.x, c.y))
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(p[3], p[4], 0.012)
		shape.shape = box
		shape.position = c
		_pane_body.add_child(shape)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_TEX_UV] = sizes
	a[Mesh.ARRAY_TEX_UV2] = middles
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://shaders/window.gdshader")
	_glass.set_shader_parameter("sky_map", sky_map)
	_glass.set_shader_parameter("smudge", load("res://assets/tex_plaster_colour.png"))
	_glass.set_shader_parameter("hole_count", 0)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _glass
	add_child(node)

## The pane this place lies in. A crack never runs on into the next one.
func pane_at(point: Vector3) -> int:
	for i: int in panes.size():
		var p: Array = panes[i]
		if absf(point.z - p[2]) < 0.05 and absf(point.x - p[0]) < p[3] * 0.5 + 0.004 and absf(point.y - p[1]) < p[4] * 0.5 + 0.004:
			return i
	return -1

## Where a pane is already broken away, nothing is left to hit.
func is_open(point: Vector3) -> bool:
	for h: Vector4 in _holes:
		var at: Vector3 = Vector3(h.x, h.y, h.z)
		if at.distance_to(point) < h.w * 0.6 and pane_at(at) == pane_at(point):
			return true
	return false

## A pane near this place, as if a ray had met it. Empty when it is out of reach, behind a wall, or already gone.
func pane_near(i: int, from: Vector3, reach: float) -> Dictionary:
	var p: Array = panes[i]
	var c: Vector3 = Vector3(p[0], p[1], p[2])
	if c.distance_to(from) > reach or is_open(c):
		return {}
	var side: float = signf(from.z - c.z)
	if not get_world_3d().direct_space_state.intersect_ray(Ray.make(from, c + Vector3(0, 0, side * 0.05))).is_empty():
		return {}
	return {"position": c + Vector3(randf_range(-0.2, 0.2) * p[3], randf_range(-0.2, 0.2) * p[4], 0.0), "normal": Vector3(0, 0, side), "collider": _pane_body}

## A shot breaks a hole in the pane. A second one close by makes most of the pane fall out. Returns the size of the hole.
func break_glass(point: Vector3, size: float = 0.0) -> float:
	if size <= 0.0:
		size = randf_range(0.10, 0.16)
	var i: int = -1
	for k: int in _holes.size():
		if Vector3(_holes[k].x, _holes[k].y, _holes[k].z).distance_to(point) < _holes[k].w + 0.22 and pane_at(Vector3(_holes[k].x, _holes[k].y, _holes[k].z)) == pane_at(point):
			i = k
	if i >= 0:
		size = minf(0.62, _holes[i].w + maxf(size, randf_range(0.16, 0.30)))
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
	if not dark.is_empty():
		var back: bool = false
		for i: int in dark.keys():
			dark[i] -= delta
			if dark[i] <= 0.0:
				dark.erase(i)
				back = true
		if back:
			_show_lamps()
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
	_light_map = light_map
	_light = light_map.get_image()
	if _light.is_compressed():
		_light.decompress()
	var sky_map: Texture2D = load("res://assets/sky.jpg")
	for mesh_node: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		for i: int in mesh_node.mesh.get_surface_count():
			var key: String = mesh_node.mesh.surface_get_material(i).resource_name
			_add_surface(mesh_node.mesh, i, key, mesh_node.transform)
			if SURFACES.has(key):
				var m: ShaderMaterial = ShaderMaterial.new()
				m.shader = load("res://shaders/world_%s.gdshader" % ("floor" if FLOORS.has(key) else ("metal" if KIND[key] == "metal" else "dry")))
				m.set_shader_parameter("colour_map", load("res://assets/tex_%s_colour.png" % key))
				m.set_shader_parameter("detail_map", load("res://assets/tex_%s_detail.png" % key))
				m.set_shader_parameter("light_map", light_map)
				if FLOORS.has(key) or KIND[key] == "metal":
					m.set_shader_parameter("sky_map", sky_map)
				m.set_shader_parameter("grain_map", load("res://assets/tex_%s_colour.png" % GRAIN[key][0]))
				m.set_shader_parameter("grain_mean", GRAIN_MEAN[GRAIN[key][0]])
				m.set_shader_parameter("grain_scale", GRAIN[key][1])
				m.set_shader_parameter("grain_amount", GRAIN[key][2])
				m.set_shader_parameter("lamps", lamp_points)
				world_materials.append(m)
				mesh_node.set_surface_override_material(i, m)
			else:
				var plain: ShaderMaterial = ShaderMaterial.new()
				plain.shader = load("res://shaders/bulb.gdshader")
				plain.set_shader_parameter("tone", Color(1.0, 0.90, 0.68) if key == "lamp" else Color(0.02, 0.02, 0.02))
				if key == "lamp":
					_bulb_glass = plain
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
	_add_glass(sky_map)
	_add_halos()
	_add_ramps()
	get_tree().physics_frame.connect(_paint_signs, CONNECT_ONE_SHOT)
	get_tree().physics_frame.connect(_paint_sites, CONNECT_ONE_SHOT)   # the floor can be asked from the next step on
	_add_quay()

## Smooth ramps over the loft stairs, and a wall that keeps people out of the sea. Bullets, grenades and dropped guns fly through it.
func _add_ramps() -> void:
	for side: float in [-1.0, 1.0]:
		var run: float = 5.0
		var rise: float = 3.2
		_block(Vector3(side * 7.92, 1.474, -20.7), Vector3(sqrt(run * run + rise * rise) + 0.05, 0.3, 1.8), Vector3(0, 0, -side * atan2(rise, run)))
	_block(Vector3(0, 3, 22.3), Vector3(64, 8, 0.4), Vector3.ZERO, Ray.EDGE)
	# Door frames, handles and window sills stick out a little. A flat skin over them lets people slide along the wall
	# without being caught. Rounds go through it and meet the real wood and steel.
	for shed: Vector2 in [Vector2(-15, 10), Vector2(0, 12), Vector2(15, 10)]:
		_block(Vector3(shed.x, 1.5, 8.635), Vector3(shed.y, 3.0, 0.07), Vector3.ZERO, Ray.EDGE)
	for leaf: Vector2 in [Vector2(-5.65, 3.6), Vector2(5.65, 3.6), Vector2(-2.5, 1.8), Vector2(2.5, 1.8)]:
		_block(Vector3(leaf.x, 1.5, -8.38), Vector3(leaf.y, 3.0, 0.16), Vector3.ZERO, Ray.EDGE)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(side * 2.28, 1.2, -0.1), Vector3(0.18, 2.4, 1.45), Vector3.ZERO, Ray.EDGE)
	# A row of barrels has notches and rims that can hold a foot. People feel a plain box around each row.
	for row: Vector4 in BARRELS:
		_block(Vector3(row.x, 0.446, row.y), Vector3(row.z, 0.892, row.w), Vector3.ZERO, Ray.EDGE)
	_block(Vector3(0, 1.2, 18.42), Vector3(1.45, 2.4, 0.18), Vector3.ZERO, Ray.EDGE)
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
