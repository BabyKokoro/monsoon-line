class_name Wounds
extends RefCounted
## Cuts, bullet wounds and scratches of one person. They are kept in the resting pose, so they stay put on a moving body.

const MOST: int = 16

var _material: ShaderMaterial
var _skeleton: Skeleton3D
var _node: MeshInstance3D
var _from: PackedVector4Array = []
var _to: PackedVector4Array = []
var _next: int = 0
## Per mesh: which points belong to which bone. Shared by everybody with the same model.
static var _points: Dictionary = {}

## The look of cloth, skin and helmets, made from the plain material that names the pictures.
static func look(plain: StandardMaterial3D, skinned: bool, solid: bool = false) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/body.gdshader" if skinned or solid else "res://shaders/helmet.gdshader")
	m.set_shader_parameter("colour_map", plain.albedo_texture)
	m.set_shader_parameter("surface_map", plain.roughness_texture)
	m.set_shader_parameter("normal_map", plain.normal_texture)
	m.set_shader_parameter("skinned", 1.0 if skinned else 0.0)
	return m

func _init(node: MeshInstance3D, skeleton: Skeleton3D) -> void:
	_node = node
	_skeleton = skeleton
	_material = look(node.material_override, skeleton != null)
	node.material_override = _material
	if not _points.has(node.mesh):
		_points[node.mesh] = _sort_points()

## Bone, its points at rest, their middle, and how far they reach.
func _sort_points() -> Array:
	var a: Array = _node.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if _skeleton == null:
		return [[-1, at, Vector3.ZERO, 1.0]]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each: int = bones.size() / at.size()
	var lists: Dictionary = {}
	for i: int in at.size():
		var best: int = i * each
		for k: int in range(1, each):
			if weights[i * each + k] > weights[best]:
				best = i * each + k
		var b: int = bones[best]
		if not lists.has(b):
			lists[b] = PackedVector3Array()
		lists[b].append(at[i])
	var out: Array = []
	for b: int in lists:
		var p: PackedVector3Array = lists[b]
		if p.size() < 40:
			continue
		var middle: Vector3 = Vector3.ZERO
		for v: Vector3 in p:
			middle += v / p.size()
		var wide: float = 0.0
		for v: Vector3 in p:
			wide += v.distance_to(middle) / p.size()
		var bone: int = _node.skin.get_bind_bone(b) if _node.skin else b
		if bone < 0:
			bone = _skeleton.find_bone(_node.skin.get_bind_name(b))
		out.append([bone, p, middle, wide])
	return out

func on_body(from: Vector3, dir: Vector3, point: Vector3, half: Vector3, radius: float, kind: float) -> void:
	var into: Transform3D = _skeleton.global_transform.affine_inverse()
	var here: Vector3 = into * point
	var best: Array = []
	var way_back: Transform3D
	var close: float = INF
	for e: Array in _points[_node.mesh]:
		var moved: Transform3D = _skeleton.get_bone_global_pose(e[0]) * _skeleton.get_bone_global_rest(e[0]).affine_inverse()
		var far: float = (moved * (e[2] as Vector3)).distance_to(here) - float(e[3])
		if far < close:
			close = far
			best = e
			way_back = moved.affine_inverse()
	if not best.is_empty():
		_line(best[1], way_back * into, from, dir, point, half, radius, kind)

func on_shell(from: Vector3, dir: Vector3, point: Vector3, half: Vector3, radius: float) -> void:
	_line(_points[_node.mesh][0][1], _node.global_transform.affine_inverse(), from, dir, point, half, radius, 2.0)

## Lays a short line over the surface: every corner is moved along the ray until it meets the model.
func _line(points: PackedVector3Array, into: Transform3D, from: Vector3, dir: Vector3, point: Vector3, half: Vector3, radius: float, kind: float) -> void:
	var way: Vector3 = (into.basis * dir).normalized()
	var corners: PackedVector3Array = []
	var pieces: int = 1 if half == Vector3.ZERO else 4
	for i: int in pieces + 1:
		var start: Vector3 = into * (point + (half * (2.0 * i / pieces - 1.0) if half != Vector3.ZERO else Vector3.ZERO) - dir * 0.35)
		var depth: float = 0.35
		var score: float = INF
		for v: Vector3 in points:
			var along: float = (v - start).dot(way)
			var s: float = (v - start - way * along).length_squared() + along * 0.0016
			if s < score:
				score = s
				depth = along
		corners.append(start + way * depth)
		if half == Vector3.ZERO:
			corners.append(start + way * depth)
			break
	for i: int in corners.size() - 1:
		var thin: float = 0.72 if pieces > 1 and i in [0, pieces - 1] else 1.0
		var a: Vector4 = Vector4(corners[i].x, corners[i].y, corners[i].z, radius * thin)
		var b: Vector4 = Vector4(corners[i + 1].x, corners[i + 1].y, corners[i + 1].z, kind)
		if _from.size() < MOST:
			_from.append(a)
			_to.append(b)
		else:
			_from[_next] = a
			_to[_next] = b
			_next = (_next + 1) % MOST
	_show()

func heal() -> void:
	if _from.is_empty():
		return
	_from.clear()
	_to.clear()
	_next = 0
	_show()

func count() -> int:
	return _from.size()

func _show() -> void:
	var a: PackedVector4Array = _from.duplicate()
	var b: PackedVector4Array = _to.duplicate()
	a.resize(MOST)
	b.resize(MOST)
	_material.set_shader_parameter("from_radius", a)
	_material.set_shader_parameter("to_kind", b)
	_material.set_shader_parameter("count", _from.size())
