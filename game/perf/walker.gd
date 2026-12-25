class_name PerfWalker
extends Node3D
## A test character: follows a route, animates its skeleton, and checks sight lines like a bot will.

var route: PackedVector3Array
var progress: float = 0.0
var speed: float = 3.2
var going: float = 1.0
var skeleton: Skeleton3D
var sees: int = 0
var body: Node3D
var shadow: MeshInstance3D
var _bones: Dictionary = {}

func setup(model: PackedScene, path: PackedVector3Array, start: float, direction: float) -> void:
	route = path
	progress = start
	going = direction
	body = Node3D.new()
	add_child(body)
	body.add_child(model.instantiate())
	_dress()
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for bone_name: String in ["thigh_l", "thigh_r", "calf_l", "calf_r", "spine_02", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
		var index: int = skeleton.find_bone(bone_name)
		if index < 0:
			push_error("Missing bone " + bone_name)
			continue
		var axis: Vector3 = skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse() * Vector3.RIGHT
		_bones[bone_name] = [index, axis.normalized(), skeleton.get_bone_rest(index).basis.get_rotation_quaternion()]
	shadow = MeshInstance3D.new()
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(1.1, 1.1)
	shadow.mesh = quad
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _blob()
	shadow.material_override = mat
	shadow.position.y = 0.02
	add_child(shadow)

static var _blob_texture: GradientTexture2D
static func _blob() -> GradientTexture2D:
	if _blob_texture == null:
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.6))
		g.set_color(1, Color(0, 0, 0, 0))
		_blob_texture = GradientTexture2D.new()
		_blob_texture.gradient = g
		_blob_texture.fill = GradientTexture2D.FILL_RADIAL
		_blob_texture.fill_from = Vector2(0.5, 0.5)
		_blob_texture.fill_to = Vector2(0.5, 0.0)
	return _blob_texture

func point_at(metres: float) -> Vector3:
	var i: int = clampi(int(metres), 0, route.size() - 2)
	return route[i].lerp(route[i + 1], clampf(metres - i, 0.0, 1.0))

func step(delta: float) -> void:
	progress += speed * delta * going
	if progress > route.size() - 1.5 or progress < 0.5:
		going = -going
		progress = clampf(progress, 0.5, route.size() - 1.5)
	var here: Vector3 = point_at(progress)
	var ahead: Vector3 = point_at(clampf(progress + going, 0.0, route.size() - 1.0))
	position = position.lerp(here, minf(1.0, delta * 9.0))
	var dir: Vector3 = ahead - here
	if dir.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 7.0))
	var phase: float = progress * 2.3
	_turn("thigh_l", sin(phase) * 0.55)
	_turn("thigh_r", -sin(phase) * 0.55)
	_turn("calf_l", maxf(0.0, cos(phase)) * 0.75)
	_turn("calf_r", maxf(0.0, -cos(phase)) * 0.75)
	_turn("spine_02", sin(phase * 2.0) * 0.03)

func _turn(bone_name: String, angle: float) -> void:
	var b: Array = _bones.get(bone_name, [])
	if b.size() == 3:
		skeleton.set_bone_pose_rotation(b[0], (b[2] as Quaternion) * Quaternion(b[1], angle))

func look(space: PhysicsDirectSpaceState3D, others: Array[PerfWalker]) -> void:
	sees = 0
	for other: PerfWalker in others:
		if other == self:
			continue
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.65, other.global_position + Vector3.UP * 1.3)
		if space.intersect_ray(q).is_empty():
			sees += 1

## Textures baked in Blender, named after the mesh.
static var _cloth: Dictionary = {}
func _dress() -> void:
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var key: String = String(m.name)
		if not _cloth.has(key):
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			mat.albedo_texture = load("res://assets/%s_colour.png" % key)
			var surface: Texture2D = load("res://assets/%s_surface.png" % key)
			mat.roughness_texture = surface
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			mat.metallic_specular = 0.4
			mat.normal_enabled = true
			mat.normal_texture = load("res://assets/%s_normal.png" % key)
			mat.ao_enabled = true
			mat.ao_texture = surface
			mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			mat.ao_light_affect = 0.7
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_cloth[key] = mat
		m.material_override = _cloth[key]

## Turns a bone around an axis of the whole body.
func pose(bone_name: String, around: Vector3, angle: float) -> void:
	var b: Array = _bones.get(bone_name, [])
	if b.size() == 3:
		var axis: Vector3 = (skeleton.get_bone_global_rest(b[0]).basis.orthonormalized().inverse() * around).normalized()
		skeleton.set_bone_pose_rotation(b[0], (b[2] as Quaternion) * Quaternion(axis, angle))

## Swings a bone until it points along a direction of the body: x left, y up, z forward.
func aim_bone(bone_name: String, child: String, along: Vector3, amount: float) -> void:
	var b: Array = _bones[bone_name]
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(b[0])).basis.orthonormalized()
	var rest: Basis = parent * Basis(b[2] as Quaternion)
	var now: Vector3 = (rest * skeleton.get_bone_rest(_bones[child][0]).origin).normalized()
	var swing: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(now, along.normalized()), amount)
	skeleton.set_bone_pose_rotation(b[0], (parent.inverse() * Basis(swing) * rest).orthonormalized().get_rotation_quaternion())

func relax() -> void:
	for n: String in _bones:
		skeleton.set_bone_pose_rotation(_bones[n][0], _bones[n][2])
