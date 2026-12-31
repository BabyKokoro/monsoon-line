class_name FxBase
extends Node3D
## Effects are built in layers, one file for each task: FxBase, FxGlass, FxMarks, FxFire, Effects. Each layer uses the ones below it and never one above.
## This one has the pools, the small bits that fly, and the marks on a surface.

const MARKS: int = 260
const BITS: int = 260

var _marks: MultiMesh = MultiMesh.new()
var _next_mark: int = 0
var last_cell: int = -1         # which picture was stamped last; the tests ask
var _bit: Array = []
var _next_bit: int = 0
var _busy: float = 0.0          # seconds until the last small thing is gone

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
