class_name Pickup
extends Node3D
## A gun on the ground: dropped by hand or by someone who went down. It keeps the rounds that were left in it.
## The C4 as well: it lies flat instead of on its side, and never disappears.

signal sank(where: Vector3)
signal landed(where: Vector3)
signal smashed(pane: Dictionary, dir: Vector3)

const KEEP: float = 45.0        # seconds before it disappears
const REACH: float = 2.6         # metres from the eyes

var map: SpiceDepot
var id: String = ""
var ammo: int = 0
var reserve: int = 0
var age: float = 0.0
var resting: bool = false
var speed: Vector3 = Vector3.ZERO
var _spin: Vector3 = Vector3.ZERO
var _model: MeshInstance3D = MeshInstance3D.new()
var _shade: MeshInstance3D = MeshInstance3D.new()
var _lying: Basis
var _flat: bool = false
var _above: float = 0.036       # of its middle, over the ground
var _bounces: int = 0
static var _joined: Dictionary = {}

## One mesh for each gun, lying along -Z with its middle at the origin.
static func shape_of(item: String, parts: Dictionary, forward: Vector3, up: Vector3) -> ArrayMesh:
	if not _joined.has(item):
		var middle: Vector3 = (parts["body"] as MeshInstance3D).get_aabb().get_center()
		# The files look backwards, so the camera-space directions are turned around once.
		var half: Basis = Basis(Vector3.UP, PI)
		var turn: Basis = Basis.looking_at(half * forward, half * up).inverse()
		var tool: SurfaceTool = SurfaceTool.new()
		for part: String in ["body", "bolt", "mag"]:
			if parts.has(part) and not (part == "mag" and Weapons.HANDLING[item]["kind"] == "shells"):
				tool.append_from((parts[part] as MeshInstance3D).mesh, 0, Transform3D(turn, turn * -middle))
		_joined[item] = tool.commit()
	return _joined[item]

func setup(item: String, mesh: ArrayMesh, look: Material, place: Transform3D, velocity: Vector3) -> void:
	id = item
	speed = velocity
	_flat = Weapons.HANDLING[item]["kind"] == "plant"
	if _flat:
		_above = Charge.LIFT - mesh.get_aabb().position.y
	_model.mesh = mesh
	_model.material_override = look
	_model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_model)
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(0.42 if _flat else 0.34, mesh.get_aabb().size.z * (1.5 if _flat else 1.1))
	_shade.mesh = quad
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = PerfWalker._blob()
	_shade.material_override = dark
	_shade.visible = false
	add_child(_shade)
	global_position = place.origin
	_model.basis = place.basis.orthonormalized()
	_spin = Vector3(randf_range(-2.5, 2.5), randf_range(-3.5, 3.5), randf_range(-6.0, 6.0)) * (0.3 if _flat else 1.0)
	_aim_to_lie(Vector3.UP)

## Something that goes along with the model: the display of the C4.
func wear(mesh: ArrayMesh) -> void:
	var on: MeshInstance3D = MeshInstance3D.new()
	on.mesh = mesh
	on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(on)

## On its side, along the way it points now.
func _aim_to_lie(ground: Vector3) -> void:
	var along: Vector3 = _model.basis.z
	along = (along - ground * along.dot(ground))
	along = along.normalized() if along.length() > 0.1 else ground.cross(Vector3.RIGHT).normalized()
	var side: Vector3 = ground if _model.basis.x.dot(ground) >= 0.0 else -ground
	_lying = Basis(ground.cross(along), ground, along) if _flat else Basis(side, along.cross(side), along)
	_shade.basis = Basis(ground.cross(along), ground, along)

func _physics_process(delta: float) -> void:
	age += delta
	if resting:
		if _bounces >= 0:
			_model.basis = Basis(_model.basis.get_rotation_quaternion().slerp(_lying.get_rotation_quaternion(), 1.0 - exp(-delta * 16.0)))
			if _model.basis.x.dot(_lying.x) > 0.9999 and _model.basis.y.dot(_lying.y) > 0.9999:
				_model.basis = _lying
				_bounces = -1
		return
	speed.y -= 12.5 * delta
	if map and speed.length() > 1.5:
		var pane: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.glass(global_position, global_position + speed * delta))
		if not pane.is_empty() and not map.is_open(pane["position"]):
			smashed.emit(pane, speed.normalized())
			speed *= 0.6
	var to: Vector3 = global_position + speed * delta
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(global_position, to + speed.normalized() * 0.05))
	if hit.is_empty():
		global_position = to
		_model.basis = Basis(_spin.normalized(), _spin.length() * delta) * _model.basis
		if global_position.y < SpiceDepot.SEA:
			sank.emit(Vector3(global_position.x, SpiceDepot.SEA, global_position.z))
			set_physics_process(false)
			visible = false
			age = KEEP + 1.0   # gone for good
		return
	var normal: Vector3 = hit["normal"]
	var into: float = -speed.dot(normal)
	global_position = (hit["position"] as Vector3) + normal * _above
	speed = (speed + normal * into) * 0.55 + normal * into * 0.22
	if normal.y > 0.6:
		_bounces += 1
		if _bounces == 1:
			landed.emit(global_position)
		_spin *= 0.35
		if _bounces > 2 or into < 1.0:
			resting = true
			speed = Vector3.ZERO
			_aim_to_lie(normal)
			_shade.position = -normal * (_above - 0.010)
			_shade.visible = true
