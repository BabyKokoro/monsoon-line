class_name Thrown
extends Node3D
## A grenade in the air: flies, bounces, rolls to a stop, and goes off after its fuse.

signal went_off(thrown: Thrown)
signal bounced(where: Vector3, hard: float)
signal sank(thrown: Thrown)
signal smashed(pane: Dictionary, dir: Vector3)
signal met(who: PracticeTarget, dir: Vector3, hard: float)

var id: String = ""
var data: Dictionary = {}
var speed: Vector3 = Vector3.ZERO
var fuse: float = 2.0
var life: float = 0.0
var resting: bool = false
var by: int = -1                # who threw it: the line in the score book
var team: String = ""
var map: SpiceDepot
var _spin: Vector3 = Vector3.ZERO
var _model: Node3D = Node3D.new()
const RADIUS: float = 0.05

## Seconds from the hand until it goes off.
static func fuse_of(item: String) -> float:
	var w: Dictionary = Items.weapon(item)
	return w.get("fuse", 1.5 if w["class"] == "Flashbang" else 1.7)

## The model is the one from the hand, centred and at its real size.
func setup(item: String, look: MeshInstance3D, at: Vector3, velocity: Vector3) -> void:
	id = item
	data = Items.weapon(item)
	fuse = fuse_of(item)
	speed = velocity
	global_position = at
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = look.mesh
	m.material_override = Fading.solid(look)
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
	# A pane does not stop it, but takes some of its speed.
	if speed.length() > 3.0 and map:
		var pane: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.glass(global_position, global_position + speed * delta))
		if not pane.is_empty() and not map.is_open(pane["position"]):
			smashed.emit(pane, speed.normalized())
			speed *= 0.72
	var left: float = delta
	for i: int in 3:
		var to: Vector3 = global_position + speed * left
		var q: PhysicsRayQueryParameters3D = Ray.make(global_position, to + speed.normalized() * RADIUS)
		q.collision_mask = 3   # the map and everybody who stands in it
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			global_position = to
			break
		var normal: Vector3 = hit["normal"]
		var into: float = -speed.dot(normal)
		global_position = (hit["position"] as Vector3) + normal * RADIUS
		var who: PracticeTarget = (hit["collider"] as Node).get_parent() as PracticeTarget
		if who:
			# A body gives way: the grenade loses most of its speed and never stays on top of anyone.
			met.emit(who, speed.normalized(), clampf(into / 9.0, 0.15, 1.0))
			speed = (speed + normal * into) * 0.55 + normal * maxf(into * 0.26, 0.5)
			if normal.y > 0.5:
				speed += (Vector3(normal.x, 0.0, normal.z) + Vector3(speed.x, 0.0, speed.z).normalized() * 0.4 + Vector3(0.1, 0.0, 0.0)).normalized() * 1.2
			_spin *= 0.7
			left *= 0.3
			continue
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
	if global_position.y < SpiceDepot.SEA:
		global_position.y = SpiceDepot.SEA
		set_physics_process(false)
		sank.emit(self)
		return
	_model.basis = Basis(_spin.normalized(), _spin.length() * delta) * _model.basis
