class_name Effects
extends Node3D
## Bullet holes, cracks, dust, sparks, blood, casings and tracers. Everything is pooled; nothing is created while playing.

const MARKS: int = 260
const SHARDS: int = 96
const BITS: int = 260
const CASINGS: int = 18
const TRACERS: int = 6
const CELLS: Dictionary = {"stone": [0, 1], "brick": [2, 2], "wood": [4, 5], "metal": [6, 7], "glass": [8, 8], "soft": [9, 9]}
const SIZES: Dictionary = {"stone": 0.29, "brick": 0.28, "wood": 0.27, "metal": 0.21, "glass": 0.62, "soft": 0.13}

var map: SpiceDepot
var sounds: SoundBank
var blood: bool = true
var _marks: MultiMesh = MultiMesh.new()
var _next_mark: int = 0
var last_cell: int = -1         # which picture was stamped last; the tests ask
var _recent: Array = []
var _bits: MultiMesh = MultiMesh.new()
var _bit: Array = []
var _next_bit: int = 0
var _pools: Array = []
var _drips: Array = []
var _shards: MultiMesh
var _shard: Array[Dictionary] = []
var _next_shard: int = 0
var _busy: float = 0.0          # seconds until the last small thing is gone
var _shards_busy: float = 0.0
var _cases: Array = []
var _next_case: int = 0
var _tracers: Array = []
var _next_tracer: int = 0
var _clouds: Array[Dictionary] = []
var _glow: float = 0.0
var _glow_at: Vector3 = Vector3.ZERO
const PUFFS: int = 30
const CLOUDS: int = 2

func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	var mark_material: ShaderMaterial = ShaderMaterial.new()
	mark_material.shader = load("res://shaders/marks.gdshader")
	mark_material.set_shader_parameter("atlas", load("res://assets/marks.png"))
	mark_material.set_shader_parameter("scratches", load("res://assets/scratches.png"))
	mark_material.set_shader_parameter("sky_map", load("res://assets/sky.jpg"))
	mark_material.render_priority = 1
	_marks = _pool(quad, mark_material, MARKS)
	var bit_material: ShaderMaterial = ShaderMaterial.new()
	bit_material.shader = load("res://shaders/bits.gdshader")
	bit_material.set_shader_parameter("puff", load("res://assets/puff.png"))
	bit_material.render_priority = 2
	_bits = _pool(quad, bit_material, BITS)
	for i: int in BITS:
		_bit.append({"life": 0.0})
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = load("res://shaders/shards.gdshader")
	glass.set_shader_parameter("sky_map", load("res://assets/sky.jpg"))
	glass.render_priority = 2
	_shards = _pool(_splinter_mesh(), glass, SHARDS)
	for i: int in SHARDS:
		_shard.append({"life": 0.0})
	var brass: StandardMaterial3D = StandardMaterial3D.new()
	brass.albedo_color = Color(0.72, 0.50, 0.20)
	brass.roughness = 0.35
	brass.metallic = 0.3
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.albedo_color = Color(0.45, 0.10, 0.06)
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 0.5
	tube.bottom_radius = 0.5
	tube.height = 1.0
	tube.radial_segments = 8
	tube.rings = 1
	var smoke_material: ShaderMaterial = ShaderMaterial.new()
	smoke_material.shader = load("res://shaders/smoke.gdshader")
	smoke_material.set_shader_parameter("puff", load("res://assets/puff.png"))
	smoke_material.render_priority = 3
	for i: int in CLOUDS:
		_clouds.append({"mesh": _pool(quad, smoke_material, PUFFS), "age": -1.0, "at": Vector3.ZERO, "radius": 5.0, "seconds": 14.0, "spots": []})
	for i: int in FIRES:
		var f: MuzzleFire = MuzzleFire.new()
		add_child(f)
		fires.append(f)
		_fire_from.append([Vector3.ZERO, Vector3.FORWARD])
	for i: int in CASINGS:
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = tube
		m.visible = false
		add_child(m)
		_cases.append({"node": m, "life": 0.0, "brass": brass, "red": red})
	var streak: StandardMaterial3D = StandardMaterial3D.new()
	streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	streak.albedo_color = Color(1.0, 0.74, 0.36, 0.55)
	for i: int in TRACERS:
		var t: MeshInstance3D = MeshInstance3D.new()
		t.mesh = tube
		t.material_override = streak
		t.visible = false
		add_child(t)
		_tracers.append([t, 0.0])

## One uneven triangle. UV tells the shader how close an edge is.
func _splinter_mesh() -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.42, 0, -0.30), Vector3(0.58, 0, -0.14), Vector3(-0.16, 0, 0.44)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)])
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func _pool(mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i: int in count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))
	add_child(node)
	return mm

# ---------- marks ----------
func _stamp(cell: int, point: Vector3, normal: Vector3, size: float, turn: float, tint: Color, strength: float = 1.0, wet: float = 0.0) -> int:
	var up: Vector3 = Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
	var b: Basis = Basis.looking_at(-normal, up) * Basis(Vector3.BACK, turn)
	var i: int = _next_mark
	last_cell = cell
	_next_mark = (_next_mark + 1) % MARKS
	_marks.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(size, size, 1.0)), point + normal * (0.004 + 0.00004 * i)))
	_marks.set_instance_color(i, tint)
	_marks.set_instance_custom_data(i, Color(cell, strength, wet, 0))
	return i

## Shrinks a mark until all of it lies on the same surface, so nothing hangs over an edge.
func _fit(point: Vector3, normal: Vector3, size: float) -> float:
	var up: Vector3 = Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
	var b: Basis = Basis.looking_at(-normal, up)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for attempt: int in 4:
		var held: bool = true
		for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var at: Vector3 = point + (b.x * c.x + b.y * c.y) * size * 0.36
			var q: PhysicsRayQueryParameters3D = Ray.make(at + normal * 0.06, at - normal * 0.05)
			if space.intersect_ray(q).is_empty():
				held = false
		if held:
			return size
		size *= 0.62
	return size

## The edge of the map is an invisible wall. Nothing can be left on it.
func _is_air(hit: Dictionary) -> bool:
	return not (hit["collider"] as Object).has_meta("kind")

func bullet(hit: Dictionary, dir: Vector3, loud: bool = true) -> void:
	if _is_air(hit):
		return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var kind: String = map.kind_of(hit)
	var light: Color = map.light_at(hit)
	var cells: Array = CELLS[kind]
	var turn: float = randf_range(-0.12, 0.12) if kind == "wood" else randf() * TAU
	if kind == "wood" and absf(normal.y) < 0.9:
		turn += PI * 0.5
	var tint: Color = Color(0.9, 0.95, 1.0) if kind == "glass" else light
	# A round in the shade goes through the thin steel and finds the bulb.
	var bulb: int = map.bulb_at(point)
	if bulb >= 0:
		break_lamp(bulb, loud)
	if kind == "glass":
		if map.surface_of(hit) == "lamp":
			return
		if map.surface_of(hit) != "window" or not map.is_open(point):
			_shatter(hit, dir, loud)
		return
	_stamp(cells[randi() % 2], point, normal, _fit(point, normal, SIZES[kind] * randf_range(0.85, 1.2)), turn, tint)
	# A third hit close together breaks the surface open.
	if kind in ["stone", "brick"]:
		var close: int = 0
		for r: Array in _recent:
			if (r[0] as Vector3).distance_to(point) < 0.32:
				close += 1
		_recent.push_front([point])
		if _recent.size() > 24:
			_recent.pop_back()
		if close == 2 or close == 6:
			_stamp(3, point, normal, _fit(point, normal, randf_range(0.55, 0.75)), randf() * TAU, light * (Color(0.95, 0.62, 0.5) if kind == "brick" else Color.WHITE))
			_burst(point, normal, 9, "chip", light)
	match kind:
		"metal":
			_burst(point, normal, 8, "spark", Color.WHITE)
			_puff(point, normal, Color(0.42, 0.42, 0.42, 0.28), 0.10, 0.35)
		"wood":
			_burst(point, normal, 6, "splinter", light)
			_puff(point, normal, Color(0.46 * light.r, 0.33 * light.g, 0.22 * light.b, 0.45), 0.14, 0.5)
		"soft":
			_puff(point, normal, Color(0.55 * light.r, 0.42 * light.g, 0.24 * light.b, 0.5), 0.16, 0.5)
		_:
			var dust: Color = Color(0.50, 0.30, 0.22) if kind == "brick" else Color(0.56, 0.53, 0.48)
			dust = Color(dust.r * light.r, dust.g * light.g, dust.b * light.b, 0.62)
			_burst(point, normal, 6, "chip", light * Color(dust.r, dust.g, dust.b) * 2.0)
			for i: int in 3:
				_puff(point, (normal + _random() * 0.5).normalized(), dust, 0.12 + i * 0.05, 0.55 + i * 0.2)
	if loud:
		sounds.at("hit_" + ("stone" if kind == "brick" else kind), point, -7.0, 4.0, 34.0)

# ---------- blades ----------
## A blade leaves a scratch along its way, or a short cut where the point went in. It never leaves a bullet hole.
func blade(hit: Dictionary, dir: Vector3, across: Vector3, stab: bool) -> void:
	if _is_air(hit):
		return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var kind: String = map.kind_of(hit)
	var light: Color = map.light_at(hit)
	if kind == "glass" and stab:
		_shatter(hit, dir, true)
		return
	var row: int = {"stone": 0, "brick": 0, "wood": 1, "metal": 2, "glass": 2, "soft": 3}[kind]
	var up: Vector3 = Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
	var b: Basis = Basis.looking_at(-normal, up)
	var along: Vector3 = across - normal * across.dot(normal)
	var turn: float = atan2(along.dot(b.y), along.dot(b.x)) if along.length() > 0.05 else 0.0
	var size: float = randf_range(0.30, 0.36) if stab else randf_range(0.42, 0.56)
	var tint: Color = light
	if kind == "brick":
		tint = light * Color(1.0, 0.70, 0.58)
	elif kind == "glass":
		tint = Color(0.95, 0.98, 1.0)
	_stamp(16 + row + (4 if stab else 0), point, normal, size * 0.8 if kind == "glass" else _fit(point, normal, size), turn, tint, 0.6 if kind == "glass" else 1.0)
	var away: Vector3 = (normal + along.normalized() * (0.0 if stab else 0.9)).normalized()
	match kind:
		"metal":
			_burst(point, away, 7 if stab else 10, "spark", Color.WHITE)
		"wood":
			_burst(point, away, 5, "splinter", light)
		"soft":
			_puff(point, normal, Color(0.55 * light.r, 0.42 * light.g, 0.24 * light.b, 0.4), 0.08, 0.4)
		"glass":
			pass
		_:
			var dust: Color = Color(0.50, 0.30, 0.22) if kind == "brick" else Color(0.56, 0.53, 0.48)
			_burst(point, away, 4, "chip", light * Color(dust.r, dust.g, dust.b) * 2.0)
			_burst(point, away, 3, "spark", Color.WHITE)
			_puff(point, away, Color(dust.r * light.r, dust.g * light.g, dust.b * light.b, 0.40), 0.07, 0.4)
	var sort: String = "stone" if kind == "brick" else kind
	sounds.at("knife_" + sort + ("_stab" if stab and sort in ["stone", "wood", "metal"] else ""), point, -2.0, 4.0, 28.0)

## A blade in a body. A cut throws a thin line of drops along its way; a stab bleeds straight down when the blade comes out.
func gash(point: Vector3, dir: Vector3, across: Vector3, stab: bool, head: bool) -> void:
	sounds.at("knife_head" if head else ("knife_flesh_stab" if stab else "knife_flesh"), point, 1.0 if head else 0.0, 6.0, 34.0)
	if not blood:
		_puff(point, -dir, Color(0.5, 0.48, 0.45, 0.4), 0.10, 0.35)
		return
	var red: Color = Color(0.20, 0.006, 0.006)
	if stab:
		for i: int in 14:
			_emit(point - dir * 0.03, (-dir * randf_range(0.2, 1.3) + _random() * 0.35 + Vector3.DOWN * randf_range(0.0, 0.8)), randf_range(0.35, 0.8), randf_range(0.010, 0.024), 0.0, red, 9.8, true, 0.4)
		_puff(point, -dir, Color(0.26, 0.012, 0.012, 0.30), 0.03, 0.22)
	else:
		for i: int in 16:
			var k: float = i / 15.0
			_emit(point + across * lerpf(-0.09, 0.09, k), across * lerpf(1.2, 4.2, k) + _random() * 0.45 + Vector3.UP * randf_range(0.0, 0.7), randf_range(0.3, 0.7), randf_range(0.007, 0.018), 0.0, red, 9.8, true, 0.5)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in (4 if stab or head else 3):
		var way: Vector3 = (Vector3.DOWN + (_random() * 0.35 if stab else across * randf_range(0.2, 0.9) + _random() * 0.12)).normalized()
		var hit: Dictionary = space.intersect_ray(Ray.make(point, point + way * 2.6))
		if not hit.is_empty():
			_stain(hit, way, randf_range(0.14, 0.24) * (1.4 if i == 0 else 1.0), false)

## A blade over a steel helmet: sparks along the way and a scraping ring.
func scrape(point: Vector3, dir: Vector3, across: Vector3, stab: bool) -> void:
	sounds.at("knife_metal_stab" if stab else "knife_metal", point, 1.0, 7.0, 40.0)
	for i: int in 14:
		_emit(point, (across * randf_range(0.5, 5.5) if not stab else _random() * 3.0) - dir * randf_range(0.5, 2.0) + _random() * 0.9 + Vector3.UP * 0.6, randf_range(0.10, 0.30), randf_range(0.006, 0.013), 0.0, Color(1.0, randf_range(0.65, 0.9), 0.35), 9.0, true, 1.4)

## Something falls into the sea: a column of drops, and a ring of foam that spreads.
func splash(at: Vector3, size: float) -> void:
	sounds.at("splash" if size > 0.8 else "splash_small", at, 2.0 if size > 0.8 else -2.0, 7.0, 60.0)
	var foam: Color = Color(0.86, 0.80, 0.76, 0.75)
	for i: int in int(10 + 10 * size):
		_emit(at, (Vector3.UP * randf_range(1.6, 4.4) + _random() * 0.9) * sqrt(size), randf_range(0.45, 0.95), randf_range(0.02, 0.045) * size, 0.0, foam, 9.8, true, 0.4)
	for i: int in 5:
		_emit(at + Vector3.UP * 0.05, Vector3.UP * randf_range(0.6, 2.0) * size + _random() * 0.3, randf_range(0.35, 0.7), 0.10 * size, 0.45 * size, Color(foam, 0.5), 3.0, false, 2.0)
	for i: int in 9:
		var turn: float = TAU * i / 9.0
		_emit(at + Vector3.UP * 0.03, Vector3(cos(turn), 0.0, sin(turn)) * 0.9 * size, 1.1, 0.10 * size, 0.30 * size, Color(foam, 0.32), 0.0, false, 1.6)

## Someone on the same side was hit: dust from the cloth and a small spark, no blood.
func tap(point: Vector3, dir: Vector3) -> void:
	sounds.at("hit_soft", point, -5.0, 5.0, 34.0)
	for i: int in 3:
		_puff(point, (-dir + _random() * 0.6).normalized(), Color(0.55, 0.50, 0.43, 0.42), randf_range(0.05, 0.09), randf_range(0.25, 0.5))
	_burst(point, -dir, 5, "chip", Color(1.0, 0.9, 0.75))
	_burst(point, -dir, 3, "spark", Color.WHITE)

# ---------- lamps ----------
## The bulb bursts, and its light leaves the walls and the floor with it.
func break_lamp(i: int, loud: bool = true) -> void:
	if not map.break_lamp(i):
		return
	var at: Vector3 = map.bulbs[i]
	for k: int in 12:
		_emit(at, _random() * 1.6 + Vector3.DOWN * 0.4, randf_range(0.18, 0.5), randf_range(0.006, 0.012), 0.0, Color(1.0, randf_range(0.7, 0.95), 0.45), 8.0, true, 1.2)
	_burst(at, Vector3.DOWN, 9, "glass", Color.WHITE)
	_puff(at, Vector3.DOWN, Color(0.75, 0.72, 0.66, 0.30), 0.08, 0.4)
	for k: int in 9:
		var s: Dictionary = _shard[_next_shard]
		_next_shard = (_next_shard + 1) % SHARDS
		s["at"] = at + _random() * 0.03 + Vector3.DOWN * 0.05
		s["v"] = _random() * 0.9 + Vector3.DOWN * 0.3
		s["life"] = randf_range(9.0, 13.0)
		s["size"] = randf_range(0.014, 0.034)
		s["thin"] = randf_range(0.6, 1.0)
		s["basis"] = Basis(_random(), randf() * TAU)
		s["axis"] = _random()
		s["turn"] = randf_range(4.0, 15.0)
		s["lift"] = 0.006 + 0.0005 * k
		s["down"] = 0
		s["first"] = k == 0
	_shards_busy = 13.0
	if loud:
		sounds.at("hit_glass", at, -4.0, 5.0, 40.0)

# ---------- glass ----------
## Something heavy goes through a pane: most of it falls out.
func smash(hit: Dictionary, dir: Vector3, loud: bool = true) -> void:
	_shatter(hit, dir, loud, randf_range(0.40, 0.55))

## A pane breaks: a hole, pieces that fall, and the sound of them on the ground.
func _shatter(hit: Dictionary, dir: Vector3, loud: bool, wide: float = 0.0) -> void:
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var pane: bool = map.surface_of(hit) == "window" and absf(normal.y) < 0.5
	var size: float = map.break_glass(point, wide) if pane else 0.09
	var side: Vector3 = normal.cross(Vector3.UP).normalized() if pane else Vector3.RIGHT
	for i: int in (int(clampf(16.0 + size * 40.0, 18.0, 34.0) * (1.0 if loud else 0.3)) if pane else 7):
		var turn: float = randf() * TAU
		var from: Vector3 = point + (side * cos(turn) + Vector3.UP * sin(turn)) * size * sqrt(randf()) + normal * 0.02
		var s: Dictionary = _shard[_next_shard]
		_next_shard = (_next_shard + 1) % SHARDS
		s["at"] = from
		# Some pieces jump out towards the shooter, most of them simply drop.
		s["v"] = (normal if i % 3 > 0 else dir) * randf_range(0.2, 2.0) + _random() * 0.7 + Vector3.UP * randf_range(-0.3, 0.8)
		s["life"] = randf_range(9.0, 13.0)
		# Many crumbs, a few long blades.
		s["size"] = randf_range(0.10, 0.19) if pane and i % 6 == 0 else randf_range(0.018, 0.070)
		s["thin"] = randf_range(0.28, 0.6) if i % 3 == 0 else randf_range(0.6, 1.0)
		s["basis"] = Basis(_random(), randf() * TAU)
		s["axis"] = _random()
		s["turn"] = randf_range(4.0, 15.0)
		s["lift"] = 0.006 + 0.0005 * i
		s["down"] = 0
		s["first"] = i == 0
	_shards_busy = 13.0
	_burst(point, normal, 9, "glass", Color.WHITE)
	_puff(point, normal, Color(0.8, 0.8, 0.78, 0.22), 0.07, 0.3)
	if loud:
		sounds.at("glass_break", point, 3.0, 7.0, 60.0)

## Moves a small thing and stops it at the first surface. Returns the normal of that surface, or nothing.
func _land(s: Dictionary, by: Vector3, lift: float) -> Vector3:
	var at: Vector3 = s["at"]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(at, at + by + by.normalized() * lift))
	if hit.is_empty():
		s["at"] = at + by
		return Vector3.ZERO
	s["at"] = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * lift
	return hit["normal"]

func _run_shards(delta: float) -> void:
	_shards_busy -= delta
	for i: int in SHARDS:
		var s: Dictionary = _shard[i]
		if s["life"] <= 0.0:
			continue
		s["life"] -= delta
		if s["life"] <= 0.0:
			_shards.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
			continue
		if s["down"] < 2:
			var v: Vector3 = s["v"]
			v.y -= 9.8 * delta
			# Each piece feels its own way down: the floor, a crate, a shelf. What it meets sideways turns it back.
			var on: Vector3 = _land(s, v * delta, s["lift"])
			if on.y < 0.6 and on != Vector3.ZERO:
				v = v.bounce(on) * 0.35
			s["basis"] = Basis(s["axis"], s["turn"] * delta) * (s["basis"] as Basis)
			if s["at"].y < -20.0:
				s["life"] = 0.01
			if on.y >= 0.6 and v.y < 0.0:
				s["down"] += 1
				if s["down"] == 1 and s["first"]:
					sounds.at("glass_floor", s["at"], -5.0, 4.0, 30.0)
				v = Vector3(v.x * 0.45, -v.y * 0.22, v.z * 0.45)
				if s["down"] == 2:
					# It lies flat now.
					var flat: Vector3 = (s["basis"] as Basis).x
					flat.y = 0.0
					flat = flat.normalized() if flat.length() > 0.05 else Vector3.RIGHT
					s["basis"] = Basis(flat, Vector3.UP, flat.cross(Vector3.UP))
			s["v"] = v
		elif s["life"] > 1.0:
			if s["down"] == 3:
				continue
			s["down"] = 3
		_shards.set_instance_transform(i, Transform3D((s["basis"] as Basis).scaled_local(Vector3(s["size"], s["size"], s["size"] * s["thin"])), s["at"]))
		_shards.set_instance_color(i, Color(1, 1, 1, minf(1.0, s["life"])))

# ---------- blood ----------
func wound(point: Vector3, dir: Vector3, head: bool) -> void:
	sounds.at("head" if head else "hit_body", point, -1.0 if head else -4.0, 6.0, 45.0)
	if not blood:
		_puff(point, -dir, Color(0.5, 0.48, 0.45, 0.4), 0.12, 0.35)
		return
	# A fine mist that is gone at once, and drops that fly on with the bullet.
	var out: Vector3 = point + dir * 0.16   # it leaves on the far side of the body
	for i: int in (9 if head else 6):
		var way: Vector3 = (dir + _random() * 0.26).normalized()
		_emit(out + way * 0.05 * i, way * randf_range(2.2, 6.5), randf_range(0.16, 0.36), randf_range(0.04, 0.08), 0.20, Color(0.27, 0.010, 0.010, 0.55), 1.2, false, 5.0)
	for i: int in (22 if head else 13):
		var way: Vector3 = (dir + _random() * 0.30 + Vector3.UP * 0.08).normalized()
		_emit(out, way * randf_range(2.8, 8.5), randf_range(0.35, 0.70), randf_range(0.010, 0.028), 0.0, Color(0.20, 0.006, 0.006), 9.8, true, 1.1)
	# A little comes back out where the shot went in.
	_puff(point, -dir, Color(0.28, 0.012, 0.012, 0.36), 0.04, 0.2)
	_burst(point, -dir, 3, "drop", Color(0.20, 0.006, 0.006))
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# One larger stain where the shot comes out, small ones around it.
	for i: int in (6 if head else 4):
		var way: Vector3 = (dir + _random() * (0.05 if i == 0 else 0.34) + Vector3.DOWN * (0.10 if i == 0 else 0.28)).normalized()
		var hit: Dictionary = space.intersect_ray(Ray.make(point, point + way * (4.6 if i == 0 else 3.6)))
		if hit.is_empty() or (i == 0 and not head and randf() > 0.75):
			continue
		var far: float = point.distance_to(hit["position"])
		_stain(hit, way, (randf_range(0.42, 0.68) * (1.25 if head else 1.0) if i == 0 else randf_range(0.12, 0.26)) * clampf(1.15 - far * 0.10, 0.7, 1.1), i == 0)
	# And a trail on the floor behind the body, longer the further it flew.
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z).normalized()
	for i: int in (3 if head else 2):
		var over: Vector3 = flat * randf_range(0.7 + i * 0.8, 1.4 + i * 0.8) + flat.cross(Vector3.UP) * randf_range(-0.25, 0.25)
		if not space.intersect_ray(Ray.make(point, point + over)).is_empty():
			break   # a wall stopped it
		var floor_hit: Dictionary = space.intersect_ray(Ray.make(point + over, point + over + Vector3.DOWN * 2.6))
		if not floor_hit.is_empty():
			_stain(floor_hit, (flat + Vector3.DOWN * 0.55).normalized(), randf_range(0.24, 0.44) * (1.2 if head else 1.0), false)

## Head-on the drops make a round pattern; at a slant they stretch along their way.
func _stain(hit: Dictionary, way: Vector3, size: float, may_run: bool) -> void:
	if _is_air(hit):
		return
	var at: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var along: Vector3 = way - normal * way.dot(normal)
	var light: Color = _blood_light(hit)
	if along.length() > 0.62:
		var up: Vector3 = Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
		var b: Basis = Basis.looking_at(-normal, up)
		size = _fit(at, normal, size * 1.35)
		_stamp(10, at + along.normalized() * size * 0.34, normal, size, atan2(along.dot(b.y), along.dot(b.x)), light, 0.95, 0.6)
	else:
		_stamp(12 + randi() % 2, at, normal, _fit(at, normal, size), randf() * TAU, light, 0.95, 0.6)
	if may_run and absf(normal.y) < 0.4 and size > 0.3:
		# On a wall some of it runs down.
		var long: float = _fit(at + Vector3.DOWN * 0.2, normal, randf_range(0.45, 0.7))
		if long > 0.25:
			var i: int = _stamp(11, at, normal, long, 0.0, light, 0.95, 0.6)
			var base: Transform3D = _marks.get_instance_transform(i)
			_drips.append([i, 0.0, base])
			_marks.set_instance_transform(i, Transform3D(base.basis.scaled_local(Vector3(0.4, 0.02, 1)), base.origin))

func pool(where: Vector3) -> void:
	if not blood:
		return
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(where + Vector3.UP * 0.6, where + Vector3.DOWN * 1.5))
	if ground.is_empty():
		return
	var i: int = _stamp(14 + randi() % 2, ground["position"], ground["normal"], 0.05, randf() * TAU, _blood_light(ground), 0.97, 1.0)
	_pools.append([i, 0.0, _marks.get_instance_transform(i), _fit(ground["position"], ground["normal"], randf_range(1.0, 1.3)) / 0.05])

func _blood_light(hit: Dictionary) -> Color:
	var c: Color = map.light_at(hit)
	return Color(clampf(c.r, 0.6, 1.5), clampf(c.g, 0.6, 1.3), clampf(c.b, 0.6, 1.3))

# ---------- small things in the air ----------
func _random() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()

func _emit(at: Vector3, velocity: Vector3, life: float, size: float, grow: float, colour: Color, gravity: float, hard: bool, drag: float) -> void:
	_bit[_next_bit] = {"at": at, "v": velocity, "life": life, "full": life, "size": size, "grow": grow, "colour": colour, "g": gravity, "hard": hard, "drag": drag, "turn": randf() * TAU}
	_next_bit = (_next_bit + 1) % BITS
	_busy = maxf(_busy, life)

func _puff(at: Vector3, dir: Vector3, colour: Color, size: float, life: float) -> void:
	_emit(at + dir * 0.03, dir * randf_range(0.5, 1.5), life, size, size * 3.4, colour, -0.25, false, 3.2)

func _burst(at: Vector3, dir: Vector3, count: int, what: String, light: Color) -> void:
	for i: int in count:
		var way: Vector3 = (dir + _random() * 0.85).normalized()
		match what:
			"spark": _emit(at, way * randf_range(2.5, 7.5), randf_range(0.10, 0.32), randf_range(0.008, 0.016), 0.0, Color(1.0, randf_range(0.65, 0.9), 0.35), 9.0, true, 1.5)
			"glass": _emit(at, way * randf_range(1.0, 3.6), randf_range(0.35, 0.8), randf_range(0.010, 0.026), 0.0, Color(0.92, 0.86, 0.72, 0.85), 9.8, true, 0.6)
			"splinter": _emit(at, way * randf_range(1.2, 3.8), randf_range(0.35, 0.8), randf_range(0.012, 0.028), 0.0, Color(0.55 * light.r, 0.38 * light.g, 0.24 * light.b), 9.8, true, 1.2)
			"drop": _emit(at, way * randf_range(1.0, 3.6), randf_range(0.35, 0.75), randf_range(0.010, 0.026), 0.0, light, 9.8, true, 0.5)
			_: _emit(at, way * randf_range(1.2, 4.2), randf_range(0.35, 0.85), randf_range(0.012, 0.034), 0.0, Color(minf(1.0, light.r * 0.5), minf(1.0, light.g * 0.47), minf(1.0, light.b * 0.42)), 9.8, true, 0.8)

## The flash of someone else's shot, at its real size in the world: the same fire, smoke and light as the player's own.
const FIRES: int = 6
var fires: Array[MuzzleFire] = []
var _fire_from: Array = []
var _next_fire: int = 0
func muzzle(at: Vector3, ahead: Vector3, kind: String) -> void:
	var f: MuzzleFire = fires[_next_fire]
	_fire_from[_next_fire] = [at, ahead.normalized()]
	_next_fire = (_next_fire + 1) % FIRES
	f.light(kind)
	smoke(at, ahead, kind in ["Sniper", "Shotgun"])

func _run_fires(delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	for i: int in FIRES:
		var f: MuzzleFire = fires[i]
		if f.life <= 0.0 and not f.visible:
			continue
		f.place(_fire_from[i][0], _fire_from[i][1], eye.global_position if eye else Vector3.ZERO)
		map.set_flash(_fire_from[i][0], f.life * f.size * 5.5)   # the map knows one flash at a time: the newest
		f.fade(delta)

func smoke(at: Vector3, dir: Vector3, heavy: bool) -> void:
	for i: int in (3 if heavy else 1):
		_emit(at + dir * 0.05 * i, dir * randf_range(0.8, 2.0) + _random() * 0.25, randf_range(0.35, 0.7), 0.035, 0.42, Color(0.62, 0.58, 0.55, 0.20), -0.5, false, 3.0)

func casing(at: Vector3, velocity: Vector3, shell: bool) -> void:
	var c: Dictionary = _cases[_next_case]
	_next_case = (_next_case + 1) % CASINGS
	var n: MeshInstance3D = c["node"]
	n.visible = true
	n.material_override = c["red"] if shell else c["brass"]
	n.global_position = at
	# The weapon is drawn at 0.4 of its size right before the eye, so what leaves it is small too.
	n.scale = Vector3(0.012, 0.036, 0.012) if shell else Vector3(0.0055, 0.021, 0.0055)
	c["size"] = n.scale
	c["v"] = velocity
	c["life"] = 2.6
	c["spin"] = _random() * randf_range(9.0, 22.0)
	c["bounced"] = 0
	c["at"] = at

func tracer(from: Vector3, to: Vector3) -> void:
	var length: float = from.distance_to(to)
	if length < 3.0:
		return
	var t: Array = _tracers[_next_tracer]
	_next_tracer = (_next_tracer + 1) % TRACERS
	var n: MeshInstance3D = t[0]
	var dir: Vector3 = (to - from) / length
	var part: float = minf(length * 0.5, 7.0)
	var middle: Vector3 = from + dir * randf_range(1.2 + part * 0.5, maxf(1.3 + part * 0.5, length - part * 0.5))
	n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)).scaled_local(Vector3(0.011, part, 0.011)), middle)
	n.visible = true
	t[1] = 0.045

func _process(delta: float) -> void:
	_process_clouds(delta)
	_run_fires(delta)
	if _busy > 0.0:
		_run_bits(delta)
	if _shards_busy > 0.0:
		_run_shards(delta)
	_run_marks(delta)
	_run_cases(delta)

func _run_bits(delta: float) -> void:
	_busy -= delta
	for i: int in BITS:
		var b: Dictionary = _bit[i]
		if b["life"] <= 0.0:
			continue
		b["life"] -= delta
		if b["life"] <= 0.0:
			_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
			continue
		var v: Vector3 = b["v"]
		v.y -= b["g"] * delta
		v *= maxf(0.0, 1.0 - b["drag"] * delta)
		b["v"] = v
		b["at"] += v * delta
		var age: float = 1.0 - b["life"] / b["full"]
		var c: Color = b["colour"]
		c.a *= 1.0 - age * age if b["hard"] else (1.0 - age) * minf(1.0, age * 14.0 + 0.35)
		_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (b["size"] + b["grow"] * (1.0 - pow(1.0 - age, 2.0)))), b["at"]))
		_bits.set_instance_color(i, c)
		_bits.set_instance_custom_data(i, Color(1.0 if b["hard"] else 0.0, b["turn"], 0, 0))

## Pools spread and drips run, slower and slower.
func _run_marks(delta: float) -> void:
	for d: Array in _drips:
		d[1] += delta
		var down: float = 1.0 - exp(-d[1] * 0.75)
		var place: Transform3D = d[2]
		var top: Vector3 = place.basis.y * 0.42
		_marks.set_instance_transform(d[0], Transform3D(place.basis.scaled_local(Vector3(minf(1.0, 0.45 + down), maxf(0.02, down), 1.0)), place.origin - top * down))
	if not _drips.is_empty():
		_drips = _drips.filter(func(d: Array) -> bool: return d[1] < 7.0)
	if _pools.is_empty():
		return
	for p: Array in _pools:
		p[1] += delta
		var k: float = 1.0 - exp(-p[1] * 0.55)
		var base: Transform3D = p[2]
		_marks.set_instance_transform(p[0], Transform3D(base.basis.scaled_local(Vector3(1.0 + p[3] * k, 1.0 + p[3] * k, 1.0)), base.origin))
	_pools = _pools.filter(func(p: Array) -> bool: return p[1] < 8.0)

func _run_cases(delta: float) -> void:
	for c: Dictionary in _cases:
		if c["life"] <= 0.0:
			continue
		c["life"] -= delta
		var n: MeshInstance3D = c["node"]
		if c["life"] <= 0.0:
			n.visible = false
			continue
		if c["bounced"] < 3:
			c["v"] += Vector3.DOWN * 9.8 * delta
			var on: Vector3 = _land(c, c["v"] * delta, 0.008)
			n.global_position = c["at"]
			if on.y < 0.6 and on != Vector3.ZERO:
				c["v"] = (c["v"] as Vector3).bounce(on) * 0.4
			n.basis = (Basis(c["spin"].normalized(), c["spin"].length() * delta) * n.basis.orthonormalized()).scaled_local(c["size"])
			if on.y >= 0.6 and c["v"].y < 0.0:
				if c["bounced"] == 0:
					sounds.at("casing", n.global_position, -13.0, 2.0, 14.0)
				c["bounced"] += 1
				c["v"] = Vector3(c["v"].x * 0.5, -c["v"].y * 0.34, c["v"].z * 0.5)
				c["spin"] *= 0.5
	for t: Array in _tracers:
		if t[1] > 0.0:
			t[1] -= delta
			if t[1] <= 0.0:
				(t[0] as MeshInstance3D).visible = false

## Shows one of everything, before the player can see it.
func warm(at: Vector3, normal: Vector3) -> void:
	_stamp(0, at, normal, 0.1, 0.0, Color.WHITE)
	_puff(at, normal, Color(1, 1, 1, 0.1), 0.05, 0.3)
	_burst(at, normal, 1, "spark", Color.WHITE)
	casing(at, Vector3.UP, false)
	casing(at, Vector3.UP, true)
	tracer(at, at + normal * 5.0)
	_shards.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.05), at))
	for i: int in PUFFS:
		(_clouds[0]["mesh"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.1), at))

## A helmet stops a round. From outside it is a dull knock; only the one who wears it hears it ring.
func glance(at: Vector3, dir: Vector3) -> void:
	sounds.at("helmet_hit", at, 0.0, 8.0, 50.0)
	_burst(at, (-dir + Vector3.UP * 0.6).normalized(), 12, "spark", Color.WHITE)
	_puff(at, -dir, Color(0.5, 0.5, 0.5, 0.35), 0.08, 0.3)

func clear() -> void:
	for i: int in MARKS:
		_marks.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i: int in BITS:
		_bit[i]["life"] = 0.0
		_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	for c: Dictionary in _cases:
		c["life"] = 0.0
		(c["node"] as MeshInstance3D).visible = false
	_pools.clear()
	_drips.clear()
	for i: int in SHARDS:
		_shard[i]["life"] = 0.0
		_shards.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	map.mend_glass()
	map.mend_lamps()
	_recent.clear()
	for c: Dictionary in _clouds:
		if c["age"] >= 0.0:
			c["age"] = 999.0

# ---------- grenades ----------
## A fragmentation grenade: a short fire, a lot of dust, flying bits and a black mark.
func explosion(at: Vector3) -> void:
	sounds.at("explosion", at, 7.0, 16.0, 110.0)
	_light_up(at + Vector3.UP * 0.6, 42.0)
	# The blast takes the windows around it.
	var broken: int = 0
	for i: int in map.panes.size():
		var pane: Dictionary = map.pane_near(i, at + Vector3.UP * 0.3, 6.5)
		if not pane.is_empty() and broken < 14:
			smash(pane, ((pane["position"] as Vector3) - at).normalized(), broken == 0)
			broken += 1
	for i: int in map.bulbs.size():
		if map.bulbs[i].distance_to(at) < 5.0 and get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.3, map.bulbs[i] + Vector3.DOWN * 0.12)).is_empty():
			break_lamp(i, broken == 0)
	for i: int in 9:
		_emit(at + _random() * 0.25 + Vector3.UP * 0.25, _random() * randf_range(1.5, 4.5) + Vector3.UP * 1.5, randf_range(0.14, 0.32), 0.9, 3.2, Color(1.0, randf_range(0.50, 0.8), 0.22, 0.95), 0.0, false, 5.0)
	for i: int in 22:
		var way: Vector3 = _random()
		way.y = absf(way.y) * 0.8 + 0.15
		var shade: float = randf_range(0.10, 0.34)
		_emit(at + way * 0.3, way * randf_range(4.0, 12.0), randf_range(1.0, 2.8), 0.75, randf_range(2.2, 4.2), Color(shade * 1.15, shade, shade * 0.92, 0.62), -0.35, false, 3.4)
	for i: int in 34:
		var way: Vector3 = _random()
		way.y = absf(way.y) + 0.25
		_emit(at + Vector3.UP * 0.1, way.normalized() * randf_range(5.0, 15.0), randf_range(0.5, 1.3), randf_range(0.02, 0.06), 0.0, Color(0.16, 0.14, 0.12), 12.0, true, 0.7)
	for i: int in 16:
		_emit(at + Vector3.UP * 0.2, (_random() + Vector3.UP * 0.4).normalized() * randf_range(9.0, 20.0), randf_range(0.10, 0.34), randf_range(0.012, 0.024), 0.0, Color(1.0, 0.78, 0.4), 6.0, true, 1.0)
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.4, at + Vector3.DOWN * 1.5))
	if not ground.is_empty():
		var light: Color = map.light_at(ground)
		_stamp(3, ground["position"], ground["normal"], _fit(ground["position"], ground["normal"], 1.5), randf() * TAU, light * Color(0.42, 0.40, 0.38))
		_stamp(12, ground["position"], ground["normal"], _fit(ground["position"], ground["normal"], 2.2), randf() * TAU, Color(0.0, 0.0, 0.0), 0.75)

func flash(at: Vector3) -> void:
	sounds.at("flash_bang", at, 5.0, 14.0, 90.0)
	_light_up(at + Vector3.UP * 0.4, 90.0)
	for i: int in 8:
		_emit(at, _random() * randf_range(0.5, 2.5), randf_range(0.08, 0.2), 0.6, 2.2, Color(1, 1, 0.95, 0.9), 0.0, false, 4.0)
	for i: int in 7:
		_puff(at, _random(), Color(0.7, 0.7, 0.68, 0.4), 0.35, randf_range(0.7, 1.4))

func smoke_cloud(at: Vector3, radius: float, seconds: float) -> void:
	sounds.at("smoke_hiss", at, 2.0, 8.0, 50.0)
	var c: Dictionary = _clouds[0]
	for other: Dictionary in _clouds:
		if other["age"] < 0.0 or other["age"] > c["age"]:
			c = other
			if other["age"] < 0.0:
				break
	c["age"] = 0.0
	c["at"] = at
	c["radius"] = radius
	c["seconds"] = seconds
	c["spots"] = []
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in PUFFS:
		# Spread evenly in a flat dome, and stop at walls.
		var turn: float = i * 2.39996
		var out: float = radius * 0.82 * sqrt((i + 0.5) / PUFFS)
		var way: Vector3 = Vector3(cos(turn) * out, 0.55 + 1.5 * fposmod(i * 0.618, 1.0) * (1.0 - 0.45 * out / radius), sin(turn) * out)
		var hit: Dictionary = space.intersect_ray(Ray.make(at + Vector3.UP * 0.4, at + way))
		if not hit.is_empty():
			way = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.35 - at
		(c["spots"] as Array).append([way, randf() * TAU, randf_range(-0.18, 0.18), randf_range(0.85, 1.2)])

## How much smoke is between two points, 0 to 1. The screen uses it, and bots will too.
func smoke_between(from: Vector3, to: Vector3) -> float:
	var total: float = 0.0
	for c: Dictionary in _clouds:
		if c["age"] < 0.6 or c["age"] > c["seconds"]:
			continue
		var centre: Vector3 = (c["at"] as Vector3) + Vector3.UP * 0.9
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(centre, from, to)
		var full: float = smoothstep(0.6, 2.0, c["age"]) * (1.0 - smoothstep(c["seconds"] - 2.5, c["seconds"], c["age"]))
		total = maxf(total, full * (1.0 - smoothstep(c["radius"] * 0.55, c["radius"] * 0.95, near.distance_to(centre))))
	return total

func _light_up(at: Vector3, power: float) -> void:
	_glow_at = at
	_glow = power

func _process_clouds(delta: float) -> void:
	if _glow > 0.0:
		_glow *= exp(-delta * 9.0)
		if _glow < 0.3:
			_glow = 0.0
		map.set_flash(_glow_at, _glow)
	for c: Dictionary in _clouds:
		if c["age"] < 0.0:
			continue
		c["age"] += delta
		var mm: MultiMesh = c["mesh"]
		var grow: float = 1.0 - exp(-c["age"] * 1.7)
		var fade: float = 1.0 - smoothstep(c["seconds"] - 3.0, c["seconds"] + 0.5, c["age"])
		for i: int in PUFFS:
			var s: Array = c["spots"][i]
			var at: Vector3 = (c["at"] as Vector3) + (s[0] as Vector3) * grow + Vector3(sin(c["age"] * 0.3 + i), 0.4 * sin(c["age"] * 0.23 + i * 2.0), cos(c["age"] * 0.27 + i)) * 0.18
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.4, 3.3, grow) * s[3] * (1.0 + 0.25 * (1.0 - fade))), at))
			mm.set_instance_custom_data(i, Color(s[1] + s[2] * c["age"], 0.92 * fade * minf(1.0, c["age"] * 3.0), fposmod(i * 0.37, 1.0), 0))
		if c["age"] > c["seconds"] + 0.5:
			c["age"] = -1.0
			for i: int in PUFFS:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
