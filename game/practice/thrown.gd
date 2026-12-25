class_name Thrown
extends Node3D
## A grenade in the air: flies, bounces, rolls to a stop, and goes off after its fuse.

signal went_off(thrown: Thrown)
signal bounced(where: Vector3, hard: float)

var id: String = ""
var data: Dictionary = {}
var speed: Vector3 = Vector3.ZERO
var fuse: float = 2.0
var life: float = 0.0
var resting: bool = false
var _spin: Vector3 = Vector3.ZERO
var _model: Node3D = Node3D.new()
const RADIUS: float = 0.05

## The model is the one from the hand, centred and at its real size.
func setup(item: String, look: MeshInstance3D, at: Vector3, velocity: Vector3) -> void:
	id = item
	data = Items.weapon(item)
	fuse = data.get("fuse", 1.5 if data["class"] == "Flashbang" else 1.7)
	speed = velocity
	global_position = at
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = look.mesh
	m.material_override = look.material_override
	m.position = -look.get_aabb().get_center()
	_model.add_child(m)
	add_child(_model)
	_spin = Vector3(randf_range(-12, -7), randf_range(-3, 3), randf_range(-4, 4))

func _physics_process(delta: float) -> void:
	life += delta
	if life >= fuse:
		went_off.emit(self)
		set_physics_process(false)
		return
	if resting:
		return
	speed.y -= 13.0 * delta
	var left: float = delta
	for i: int in 3:
		var to: Vector3 = global_position + speed * left
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(global_position, to + speed.normalized() * RADIUS))
		if hit.is_empty():
			global_position = to
			break
		var normal: Vector3 = hit["normal"]
		var into: float = -speed.dot(normal)
		global_position = (hit["position"] as Vector3) + normal * RADIUS
		if into > 1.0:
			bounced.emit(global_position, clampf(into / 9.0, 0.15, 1.0))
		var along: Vector3 = speed + normal * into
		speed = along * 0.60 + normal * into * 0.34
		_spin *= 0.6
		if normal.y > 0.7 and speed.length() < 0.9:
			resting = true
			speed = Vector3.ZERO
			break
		left *= 0.3
	_model.basis = Basis(_spin.normalized(), _spin.length() * delta) * _model.basis
