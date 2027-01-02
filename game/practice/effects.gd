class_name Effects
extends FxFire
## Bullet holes, cracks, dust, sparks, blood, casings and tracers. Everything is pooled; nothing is created while playing.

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

func _process(delta: float) -> void:
	_process_clouds(delta)
	_run_fires(delta)
	if _busy > 0.0:
		_run_bits(delta)
	if _shards_busy > 0.0:
		_run_shards(delta)
	_run_marks(delta)
	_run_cases(delta)

## Shows one of everything, before the player can see it.
func warm(at: Vector3, normal: Vector3) -> void:
	_stamp(0, at, normal, 0.1, 0.0, Color.WHITE)
	_puff(at, normal, Color(1, 1, 1, 0.1), 0.05, 0.3)
	_burst(at, normal, 1, "spark", Color.WHITE)
	casing(at, Vector3.UP, false)
	casing(at, Vector3.UP, true)
	tracer(at, at + normal * 5.0)
	muzzle(at, normal.cross(Vector3.UP).normalized(), "Rifle")   # from the side, so that the jet shows as well
	_shards.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.05), at))
	for i: int in PUFFS:
		(_clouds[0]["mesh"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.1), at))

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
