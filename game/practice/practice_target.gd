class_name PracticeTarget
extends PerfWalker
## A walking character that can be hit. It does not shoot back yet; that is stage 4.

signal went_down(target: PracticeTarget, head: bool)
signal footstep(where: Vector3)
signal hit_ground(where: Vector3)
signal gun_landed(where: Vector3)

const BACK_AFTER: float = 5.5
const HIP: float = 0.96
const LYING: float = 0.15

var nickname: String = ""
var health: float = 100.0
var down: float = -1.0
var frozen: bool = false
var last_dir: Vector3 = Vector3.FORWARD
var _foot: int = 0
var _fall_dir: Vector3 = Vector3.FORWARD
var _fall_from: Vector3 = Vector3.ZERO
var _fall_yaw: float = 0.0
var _yaw_to: float = 0.0
var _on_back: bool = true
var _side: float = 1.0
var _thud: bool = false
var _ground: float = 0.0
var _gun: Node3D
var _gun_home: Node3D
var _gun_place: Transform3D
var _gun_v: Vector3 = Vector3.ZERO
var _gun_spin: Vector3 = Vector3.ZERO
var _gun_down: bool = false

## The gun hangs from the right hand as its own object, so it can be dropped.
func arm() -> void:
	for n: Node in find_children("gun_*", "MeshInstance3D", true, false):
		_gun = n
	if _gun == null:
		return
	var hand: BoneAttachment3D = BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	var rest: Transform3D = skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("hand_r"))
	_gun_place = rest.affine_inverse() * _gun.global_transform
	_gun.reparent(hand, false)
	_gun.transform = _gun_place
	_gun_home = hand

func tick(delta: float) -> void:
	if down >= 0.0:
		down += delta
		_fall()
		_drop_gun(delta)
		if down > BACK_AFTER:
			_stand_up()
	elif not frozen:
		step(delta)
		var foot: int = floori(progress * 2.3 / PI)
		if foot != _foot:
			_foot = foot
			footstep.emit(global_position)

func _stand_up() -> void:
	down = -1.0
	health = 100.0
	body.transform = Transform3D.IDENTITY
	shadow.visible = true
	relax()
	if _gun:
		_gun.reparent(_gun_home, false)
		_gun.transform = _gun_place
	progress = fposmod(progress + route.size() * 0.45, route.size() - 2.0) + 0.5
	position = point_at(progress)

## Distance along the ray and the part that was hit. Same body proportions as the reference model.
func trace(from: Vector3, dir: Vector3) -> Dictionary:
	if down >= 0.0:
		return {}
	var p: Vector3 = global_position
	var best: Dictionary = {}
	for part: Array in [["head", 1.66, 1.66, 0.13], ["body", 1.10, 1.32, 0.23], ["legs", 0.18, 0.86, 0.20]]:
		var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, p + Vector3.UP * part[1], p + Vector3.UP * (part[2] + 0.001))
		if points[0].distance_to(points[1]) <= part[3]:
			var d: float = from.distance_to(points[0])
			if best.is_empty() or part[0] == "head":
				best = {"distance": d, "part": part[0], "point": points[0]}
				if part[0] == "head":
					break
	return best

func hurt(amount: float, head: bool, dir: Vector3 = Vector3.FORWARD) -> void:
	if down >= 0.0:
		return
	health -= amount
	last_dir = dir
	if health <= 0.0:
		_begin_fall(dir)
		went_down.emit(self, head)

func _begin_fall(dir: Vector3) -> void:
	down = 0.0
	_thud = false
	_side = 1.0 if randf() < 0.5 else -1.0
	_fall_from = global_position
	_fall_yaw = rotation.y
	shadow.visible = false
	# Fall the way the bullet pushes, unless a wall is there; then take the nearest free direction.
	var want: Vector3 = Vector3(dir.x, 0, dir.z).normalized()
	if want.length_squared() < 0.5:
		want = Vector3.FORWARD
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_fall_dir = want
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var way: Vector3 = want.rotated(Vector3.UP, turn)
		var from: Vector3 = global_position + Vector3.UP * 0.35
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 1.9)).is_empty():
			_fall_dir = way
			break
	var ground: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + _fall_dir * 0.7 + Vector3.UP * 0.5, global_position + _fall_dir * 0.7 + Vector3.DOWN * 2.0))
	_ground = ground["position"].y if not ground.is_empty() else global_position.y
	var facing: Vector3 = global_basis.z
	_on_back = facing.dot(_fall_dir) < 0.25
	var end: Vector3 = -_fall_dir if _on_back else _fall_dir
	_yaw_to = atan2(end.x, end.z)
	if _gun:
		var place: Transform3D = _gun.global_transform
		_gun.reparent(get_parent(), false)
		_gun.global_transform = place
		_gun_v = _fall_dir * 1.1 + Vector3(randf_range(-0.8, 0.8), 1.4, randf_range(-0.8, 0.8))
		_gun_spin = Vector3(randf_range(-3, 3), randf_range(-4, 4), randf_range(-5, 5))
		_gun_down = false

## Knees give way, the body tips over the hips, lands, and the limbs settle on the ground.
func _fall() -> void:
	var t: float = down
	var buckle: float = smoothstep(0.0, 0.26, t)
	var tip: float = clampf((t - 0.10) / 0.56, 0.0, 1.0)
	tip = tip * tip * (1.6 - 0.6 * tip)
	var settle: float = smoothstep(0.55, 1.05, t)
	var bounce: float = sin(clampf((t - 0.66) / 0.30, 0.0, 1.0) * PI) * 0.035
	rotation.y = lerp_angle(_fall_yaw, _yaw_to, smoothstep(0.0, 0.45, t))
	var angle: float = tip * PI * 0.5 * (-1.0 if _on_back else 1.0)
	var lean: float = _side * 0.16 * settle
	var turn: Basis = Basis(Vector3.RIGHT, angle) * Basis(Vector3.UP, lean)
	var height: float = lerpf(HIP - 0.30 * buckle * (1.0 - tip), LYING, tip) + bounce
	var hips: Vector3 = Vector3(0, height, 0)
	body.transform = Transform3D(turn, hips - turn * Vector3(0, HIP, 0))
	var here: Vector3 = _fall_from + _fall_dir * (0.22 * buckle + 0.38 * tip)
	here.y = lerpf(_fall_from.y, _ground, tip)
	global_position = here
	var k: float = 1.0 - settle
	var bend: float = buckle * k
	var s: float = _side
	if _on_back:
		pose("thigh_l", Vector3.RIGHT, -0.75 * bend - (0.62 if s > 0.0 else 0.06) * settle)
		pose("calf_l", Vector3.RIGHT, 1.35 * bend + (1.12 if s > 0.0 else 0.10) * settle)
		pose("thigh_r", Vector3.RIGHT, -0.60 * bend - (0.62 if s < 0.0 else 0.04) * settle)
		pose("calf_r", Vector3.RIGHT, 1.20 * bend + (1.12 if s < 0.0 else 0.08) * settle)
		pose("spine_02", Vector3.RIGHT, 0.28 * buckle * (1.0 - tip))
		pose("head", Vector3.UP, 0.75 * s * settle)
	else:
		pose("thigh_l", Vector3.RIGHT, -0.55 * bend + 0.03 * settle)
		pose("calf_l", Vector3.RIGHT, 1.25 * bend + (0.55 if s > 0.0 else 0.05) * settle)
		pose("thigh_r", Vector3.RIGHT, -0.70 * bend + 0.03 * settle)
		pose("calf_r", Vector3.RIGHT, 1.30 * bend + (0.55 if s < 0.0 else 0.05) * settle)
		pose("spine_02", Vector3.RIGHT, 0.20 * buckle * (1.0 - tip) - 0.08 * settle)
		pose("head", Vector3.UP, 1.05 * s * settle)
	aim_bone("upperarm_r", "lowerarm_r", Vector3(-0.92, 0.18 if s > 0.0 else -0.55, -0.10 if _on_back else 0.10), smoothstep(0.05, 0.55, t))
	aim_bone("upperarm_l", "lowerarm_l", Vector3(0.90, -0.45 if s > 0.0 else 0.35, -0.10 if _on_back else 0.10), smoothstep(0.05, 0.55, t))
	aim_bone("lowerarm_r", "hand_r", Vector3(-0.70, 0.62 if s > 0.0 else -0.75, 0.0), smoothstep(0.10, 0.70, t))
	aim_bone("lowerarm_l", "hand_l", Vector3(0.72, -0.72 if s > 0.0 else 0.60, 0.0), smoothstep(0.10, 0.70, t))
	if not _thud and t > 0.62:
		_thud = true
		hit_ground.emit(global_position)

func _drop_gun(delta: float) -> void:
	if _gun == null or _gun_down:
		return
	_gun_v.y -= 11.0 * delta
	_gun.global_position += _gun_v * delta
	var centre: Vector3 = _gun.get_aabb().get_center()
	var pivot: Vector3 = _gun.global_transform * centre
	if _gun_spin.length() > 0.01:
		_gun.global_basis = Basis(_gun_spin.normalized(), _gun_spin.length() * delta) * _gun.global_basis
		_gun.global_position += pivot - _gun.global_transform * centre
	if pivot.y < _ground + 0.07 and _gun_v.y < 0.0:
		_gun_down = true
		# Lie flat on its side.
		var along: Vector3 = _gun.global_basis.z
		along.y = 0.0
		if along.length_squared() < 0.01:
			along = Vector3.FORWARD
		var flat: Basis = Basis.looking_at(-along.normalized(), Vector3.UP) * Basis(Vector3.BACK, PI * 0.5 * _side)
		_gun.global_basis = flat
		_gun.global_position += Vector3(pivot.x, _ground + 0.035, pivot.z) - _gun.global_transform * centre
		gun_landed.emit(pivot)
