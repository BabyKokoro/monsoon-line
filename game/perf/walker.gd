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
var hold_back: float = 1.0
var drift: Vector3 = Vector3.ZERO    # metres per second to the side, while going round someone
var sink: float = 0.0            # metres the knees give way
var aside: Vector3 = Vector3.ZERO
var map: SpiceDepot             # given: this one has a solid body and never enters a thing
static var easy_from: float = 17.0
var easy: bool = false          # far from the eye
var _owed: bool = false
var _saved_way: float = 0.0
var _saved_time: float = 0.0
var _girth: PhysicsShapeQueryParameters3D
var _blocked: float = 0.0
var gun: MeshInstance3D
var helmet: MeshInstance3D
var eyes: MeshInstance3D
var _behind_glass: bool = false
var gaze: Gaze
var _phase: float = 0.0
var _v: float = 0.0
var _rest: Dictionary = {}
var _bone_length: Dictionary = {}
var _soles: Array[MeshInstance3D] = []
var _bones: Dictionary = {}     # name -> index, axis to the right, rest turn, way from the body into the bone, place in the parent
var _hips: Basis                 # the hips never turn, so both legs start from here

var folder: String = "res://assets/"   # where the pictures of this character are
func setup(model: PackedScene, path: PackedVector3Array, start: float, direction: float, pictures: String = "res://assets/") -> void:
	folder = pictures
	route = path
	progress = start
	going = direction
	body = Node3D.new()
	add_child(body)
	body.add_child(model.instantiate())
	_dress()
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for bone_name: String in ["thigh_l", "thigh_r", "calf_l", "calf_r", "spine_02", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "spine_01", "foot_l", "foot_r", "ball_l", "ball_r", "neck_01"]:
		var index: int = skeleton.find_bone(bone_name)
		if index < 0:
			push_error("Missing bone " + bone_name)
			continue
		var axis: Vector3 = skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse() * Vector3.RIGHT
		_bones[bone_name] = [index, axis.normalized(), skeleton.get_bone_rest(index).basis.get_rotation_quaternion(), skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse(), skeleton.get_bone_rest(index).origin]
	_hips = skeleton.get_bone_global_rest(skeleton.get_bone_parent(skeleton.find_bone("thigh_l"))).basis.orthonormalized()
	for n: String in ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"]:
		_rest[n] = skeleton.get_bone_global_rest(skeleton.find_bone(n)).origin
	for s: String in ["_l", "_r"]:
		_bone_length["thigh" + s] = (_rest["calf" + s] as Vector3).distance_to(_rest["thigh" + s])
		_bone_length["calf" + s] = (_rest["foot" + s] as Vector3).distance_to(_rest["calf" + s])
	_phase = fposmod(start * 0.37, 1.0)
	gun = attach("gun_", "hand_r")
	if gun:
		var key: String = "lit_" + String(gun.name)
		if not _cloth.has(key):
			_cloth[key] = Wounds.look(gun.material_override, false, true)
		gun.material_override = _cloth[key]
	helmet = attach("helmet_", "head")
	gaze = Gaze.new(skeleton)
	_behind_glass = eyes != null and People.of(folder, String(eyes.name).trim_prefix("eyes_")).get("goggles", false)
	if _behind_glass:
		eyes.visible = false   # behind black goggles nobody sees them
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
	for i: int in 2:
		var sole: MeshInstance3D = MeshInstance3D.new()
		var small: PlaneMesh = PlaneMesh.new()
		small.size = Vector2(0.22, 0.42)
		sole.mesh = small
		var dark: StandardMaterial3D = mat.duplicate()
		sole.material_override = dark
		add_child(sole)
		_soles.append(sole)

## The light copy for the distance hangs on the same bones.
var _close: MeshInstance3D
var _distant: MeshInstance3D
func add_distant(model: PackedScene) -> void:
	for m: MeshInstance3D in skeleton.find_children("char_*", "MeshInstance3D", true, false):
		_close = m
	var copy: Node = model.instantiate()
	for m: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
		_distant = m
	_distant.owner = null
	_distant.get_parent().remove_child(_distant)
	copy.free()
	_close.get_parent().add_child(_distant)
	_distant.transform = _close.transform
	_distant.skin = _close.skin   # the same bones in the same order: they are sent to the graphics card once for both
	_distant.skeleton = _close.skeleton
	_distant.material_override = _close.material_override
	_distant.visible = false

## far: metres to the eye, already divided by the zoom of a scope.
func show_for(far: float) -> void:
	easy = far > easy_from
	if _distant == null:
		return
	var light: bool = far > (9.5 if _distant.visible else 11.0)
	if light != _distant.visible:
		if eyes and not _behind_glass:
			eyes.visible = not light
		_distant.visible = light
		_close.visible = not light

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

## One full cycle, left and right, covers this distance at the given speed.
const PLANTED: float = 0.42   # share of the cycle that a foot spends on the ground
func cycle_length(v: float) -> float:
	return 1.15 + 0.27 * v

func step(delta: float) -> void:
	var pace: float = speed * hold_back
	progress += pace * delta * going
	if progress > route.size() - 1.5 or progress < 0.5:
		going = -going
		progress = clampf(progress, 0.5, route.size() - 1.5)
	var here: Vector3 = point_at(progress)
	var ahead: Vector3 = point_at(clampf(progress + going, 0.0, route.size() - 1.0))
	aside *= exp(-delta * 0.9)
	var before: Vector3 = position
	var to: Vector3 = position.lerp(here + aside, minf(1.0, delta * 9.0))
	if map:
		glide(to - position)
		_wait_if_blocked(here, delta)
	else:
		position = to
	var dir: Vector3 = ahead - here + drift / maxf(speed, 0.1)
	if dir.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 7.0))
	var moved: float = Vector2(position.x - before.x, position.z - before.z).length()
	stride(minf(moved, speed * delta * 1.6), delta)

const GIRTH: float = 0.29
## Moves like a solid body: up to the first thing in the way, then along it. Where the route is wide nothing has to be asked.
func glide(by: Vector3) -> float:
	if by.length_squared() < 0.0000001:
		return 0.0
	# The body trails a little behind the place on the route it follows.
	var after: Vector3 = position + by
	var lead: Vector3 = point_at(progress)
	var half: float = roundf((progress - going * minf(1.0, Vector2(lead.x - after.x, lead.z - after.z).length())) * 2.0) * 0.5
	var near: Vector3 = point_at(clampf(half, 0.0, route.size() - 1.0))
	if Vector2(after.x - near.x, after.z - near.z).length() + GIRTH < map.room_at(near):
		position += by
		return by.length()
	if _girth == null:
		var shape: CapsuleShape3D = CapsuleShape3D.new()
		shape.radius = GIRTH
		shape.height = 1.35
		_girth = PhysicsShapeQueryParameters3D.new()
		_girth.shape = shape
		_girth.collision_mask = Ray.MAP | Ray.EDGE
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var before: Vector3 = position
	for turn: int in 3:
		# From the knee up, so that steps and sills do not stop anyone.
		_girth.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * 1.1)
		_girth.margin = 0.0
		_girth.motion = Vector3.ZERO
		var touching: Dictionary = space.get_rest_info(_girth)
		if not touching.is_empty():
			# Already in something: out of it first.
			var out: Vector3 = Vector3(touching["normal"].x, 0.0, touching["normal"].z)
			var away: Vector3 = _girth.transform.origin - (touching["point"] as Vector3)
			away.y = 0.0
			if out.length() > 0.2:
				position += out.normalized() * maxf(0.01, GIRTH - away.length() + 0.004)
				continue
		_girth.motion = by
		var free: float = space.cast_motion(_girth)[0]
		position += by * free
		by *= 1.0 - free
		if free > 0.999 or by.length() < 0.0005:
			break
		_girth.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * 1.1)
		_girth.motion = Vector3.ZERO
		_girth.margin = 0.03
		var wall: Dictionary = space.get_rest_info(_girth)
		if wall.is_empty():
			break
		var n: Vector3 = Vector3(wall["normal"].x, 0.0, wall["normal"].z).normalized()
		by -= n * minf(0.0, by.dot(n))
	return position.distance_to(before)

## The route does not run on without its walker.
func _wait_if_blocked(here: Vector3, delta: float) -> void:
	var off: float = Vector2(position.x - here.x, position.z - here.z).length()
	if off > 1.3:
		hold_back = 0.0
		_blocked += delta
		aside *= 0.9
		if _blocked > 2.5:
			# Shut in: turn round and go back the way that is known to be free.
			going = -going
			_blocked = 0.0
	else:
		_blocked = 0.0

## Legs follow the ground that was really covered, so a planted foot stays where it is.
func stride(moved: float, delta: float) -> void:
	# Far away the legs are worked out in every second frame. The body itself still glides in every frame.
	if easy and may_skip():
		_owed = not _owed
		if _owed:
			_saved_way = moved
			_saved_time = delta
			return
	moved += _saved_way
	delta += _saved_time
	_owed = false
	_saved_way = 0.0
	_saved_time = 0.0
	var v: float = moved / maxf(delta, 0.0001)
	_v = lerpf(_v, v, minf(1.0, delta * 8.0))
	var length: float = cycle_length(_v)
	var last: float = _phase
	_phase = fposmod(_phase + moved / length, 1.0)
	var go: float = smoothstep(0.15, 1.1, _v)
	var reach: float = PLANTED * length * 0.5
	# The hips sink a little and rise twice in each cycle.
	var dip: float = go * (0.058 + 0.020 * cos(_phase * TAU * 2.0 - 0.9)) + sink
	body.position.y = -dip
	pose("spine_02", Vector3.RIGHT, 0.10 * go)
	pose("spine_01", Vector3.UP, 0.10 * sin(_phase * TAU) * go)
	pose("head", Vector3.RIGHT, -0.07 * go)
	for side: int in 2:
		var u: float = fposmod(_phase + 0.5 * side, 1.0)
		var was: float = fposmod(last + 0.5 * side, 1.0)
		if u < was and moved > 0.0 and go > 0.3:
			_touch(side)
		var z: float
		var lift: float = 0.0
		var tip: float
		if u < PLANTED:
			var k: float = u / PLANTED
			z = lerpf(reach, -reach, k)
			# Heel first, flat, then up on the toes.
			var toes: float = smoothstep(0.62, 1.0, k)
			tip = -0.26 * (1.0 - smoothstep(0.0, 0.20, k)) + 0.72 * toes
		else:
			var k: float = (u - PLANTED) / (1.0 - PLANTED)
			z = lerpf(-reach, reach, k * k * (3.0 - 2.0 * k)) - 0.06 * sin(k * PI)
			lift = 0.16 * sin(k * PI) * (1.0 - 0.35 * k)
			tip = lerpf(0.72, -0.26, smoothstep(0.0, 0.85, k))
		var roll: Vector3 = _roll(side, tip * go)
		var shift: Vector3 = _hold_foot(side, u, z * go, go)
		_leg(side, Vector3(shift.x, lift * go + dip + roll.y, z * go + roll.z + shift.z), tip * go, go)

## A foot on the ground stays on its spot in the world, also while the body turns or steps aside. In the air it finds its way back.
const LEASH: float = 0.15       # metres a foot may be away from where the walk wants it
var _spot: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _pull: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
func _hold_foot(side: int, u: float, z: float, go: float) -> Vector3:
	if easy or go < 0.3:
		_spot[side] = Vector3.INF
		_pull[side] = Vector3.ZERO
		return Vector3.ZERO
	var s: String = "_l" if side == 0 else "_r"
	var turned: Basis = Basis(Vector3.UP, rotation.y)
	if u < PLANTED:
		var wanted: Vector3 = position + turned * Vector3((_rest["foot" + s] as Vector3).x * lerpf(1.0, 0.55, go), 0.0, (_rest["foot" + s] as Vector3).z + z)
		if not _spot[side].is_finite():
			_spot[side] = wanted + _pull[side]
		var off: Vector3 = (_spot[side] - wanted) * Vector3(1, 0, 1)
		if off.length() > LEASH:
			off = off.limit_length(LEASH)
			_spot[side] = wanted + off
		_pull[side] = off
		return turned.inverse() * off
	_spot[side] = Vector3.INF
	return turned.inverse() * (_pull[side] * (1.0 - smoothstep(PLANTED, 0.92, u)))

## A foot rolls over its heel when it lands and over its toes when it leaves: how far the ankle moves then.
func _roll(side: int, tip: float) -> Vector3:
	var s: String = "_l" if side == 0 else "_r"
	var ankle: Vector3 = _rest["foot" + s]
	var pivot: Vector3 = (_rest["ball" + s] as Vector3) - ankle if tip > 0.0 else Vector3(0, -ankle.y, -0.07)
	return pivot - Basis(Vector3.RIGHT, tip) * pivot

## Nothing else moves this body right now, so a frame may be left out.
func may_skip() -> bool:
	return true

## Places one ankle, bends the knee forward to suit, and tips the foot.
func _leg(side: int, offset: Vector3, tip: float, go: float) -> void:
	var s: String = "_l" if side == 0 else "_r"
	var rest: Vector3 = _rest["foot" + s]
	var hip: Vector3 = _rest["thigh" + s]
	var ankle: Vector3 = Vector3(rest.x * lerpf(1.0, 0.55, go), rest.y, rest.z) + offset
	var a: float = _bone_length["thigh" + s]
	var b: float = _bone_length["calf" + s]
	var line: Vector3 = ankle - hip
	var far: float = minf(line.length(), (a + b) * 0.999)
	var along: Vector3 = line.normalized()
	var bend: float = acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var knee_side: Vector3 = (Vector3.BACK - along * along.z).normalized()
	var knee: Vector3 = hip + (along * cos(bend) + knee_side * sin(bend)) * a
	var thigh: Basis = _swing("thigh" + s, "calf" + s, knee - hip, _hips)
	var calf: Basis = _swing("calf" + s, "foot" + s, hip + along * far - knee, thigh)
	_swing("foot" + s, "ball" + s, Basis(Vector3.RIGHT, tip) * (_rest["ball" + s] - rest), calf)
	var shade: MeshInstance3D = _soles[side]
	shade.position = Vector3(ankle.x, 0.012, ankle.z + 0.06)
	shade.transparency = clampf((offset.y - 0.05) * 5.0, 0.0, 1.0)

## A foot has just met the ground.
func _touch(_side: int) -> void:
	pass

## Hangs a loose object of the model, such as the gun or the helmet, on a bone.
func attach(prefix: String, bone_name: String) -> MeshInstance3D:
	var thing: MeshInstance3D = null
	for n: Node in find_children(prefix + "*", "MeshInstance3D", true, false):
		thing = n
	if thing == null:
		return null
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.bone_name = bone_name
	skeleton.add_child(holder)
	var place: Transform3D = (skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(bone_name))).affine_inverse() * thing.global_transform
	thing.reparent(holder, false)
	thing.transform = place
	return thing

func look(space: PhysicsDirectSpaceState3D, others: Array[PerfWalker]) -> void:
	sees = 0
	for other: PerfWalker in others:
		if other == self:
			continue
		var q: PhysicsRayQueryParameters3D = Ray.make(global_position + Vector3.UP * 1.65, other.global_position + Vector3.UP * 1.3)
		if space.intersect_ray(q).is_empty():
			sees += 1

## Textures baked in Blender, named after the mesh.
static var _cloth: Dictionary = {}
func _dress() -> void:
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var from: String = folder if not String(m.name).begins_with("gun_") else "res://assets/"
		var key: String = String(m.name)
		if key.begins_with("eyes_"):
			eyes = m
			var iris: Array = People.of(folder, key.trim_prefix("eyes_")).get("iris", ["35200f", "5a3516"])
			key = folder + key
			if not _cloth.has(key):
				var look: ShaderMaterial = ShaderMaterial.new()
				look.shader = load("res://shaders/eye.gdshader")
				look.set_shader_parameter("iris", Color(iris[0]))
				look.set_shader_parameter("inner", Color(iris[1]))
				_cloth[key] = look
			m.material_override = _cloth[key]
			continue
		key = from + key
		if not _cloth.has(key):
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			mat.albedo_texture = load("%s_colour.png" % key)
			var surface: Texture2D = load("%s_surface.png" % key)
			mat.roughness_texture = surface
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			mat.metallic_specular = 0.4
			mat.normal_enabled = true
			mat.normal_texture = load("%s_normal.png" % key)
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
	if b.size() == 5:
		var axis: Vector3 = ((b[3] as Basis) * around).normalized()
		skeleton.set_bone_pose_rotation(b[0], (b[2] as Quaternion) * Quaternion(axis, angle))

## Turns a bone a little further than it already is.
func bend(bone_name: String, around: Vector3, angle: float) -> void:
	var b: Array = _bones[bone_name]
	var axis: Vector3 = ((b[3] as Basis) * around).normalized()
	skeleton.set_bone_pose_rotation(b[0], skeleton.get_bone_pose_rotation(b[0]) * Quaternion(axis, angle))

## Swings a bone until it points along a direction of the body: x left, y up, z forward.
func aim_bone(bone_name: String, child: String, along: Vector3, amount: float) -> void:
	var b: Array = _bones[bone_name]
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(b[0])).basis.orthonormalized()
	var rest: Basis = parent * Basis(b[2] as Quaternion)
	var now: Vector3 = (rest * skeleton.get_bone_rest(_bones[child][0]).origin).normalized()
	var swing: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(now, along.normalized()), amount)
	skeleton.set_bone_pose_rotation(b[0], (parent.inverse() * Basis(swing) * rest).orthonormalized().get_rotation_quaternion())

## The same for a chain that starts at the hips. Asking the skeleton where the parent is would work out every bone again.
func _swing(bone_name: String, child: String, along: Vector3, parent: Basis) -> Basis:
	var b: Array = _bones[bone_name]
	var rest: Basis = parent * Basis(b[2] as Quaternion)
	var now: Vector3 = (rest * (_bones[child][4] as Vector3)).normalized()
	var turned: Basis = Basis(Quaternion(now, along.normalized())) * rest
	skeleton.set_bone_pose_rotation(b[0], (parent.transposed() * turned).orthonormalized().get_rotation_quaternion())
	return turned

## Turns a bone, and all that hangs on it, by a rotation given in the space of the body.
func turn_bone(bone_name: String, by: Basis) -> void:
	var b: Array = _bones[bone_name]
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(b[0])).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(b[0], (parent.inverse() * by * parent * Basis(b[2] as Quaternion)).orthonormalized().get_rotation_quaternion())

func relax() -> void:
	for n: String in _bones:
		skeleton.set_bone_pose_rotation(_bones[n][0], _bones[n][2])
