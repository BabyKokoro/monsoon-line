class_name PracticeTarget
extends PerfWalker
## A walking character that can be hit. It does not shoot back yet; that is stage 4.

signal went_down(target: PracticeTarget, head: bool)
signal footstep(where: Vector3)
signal hit_ground(where: Vector3)
signal gun_landed(where: Vector3)
signal helmet_landed(where: Vector3)

const BACK_AFTER: float = 5.5
const HIP: float = 0.96
const LYING: float = 0.15

var nickname: String = ""
var health: float = 100.0
var down: float = -1.0
var frozen: bool = false
var last_dir: Vector3 = Vector3.FORWARD
var _fall_dir: Vector3 = Vector3.FORWARD
var _fall_from: Vector3 = Vector3.ZERO
var _fall_yaw: float = 0.0
var _yaw_to: float = 0.0
var _on_back: bool = true
var _side: float = 1.0
var _thud: bool = false
var _ground: float = 0.0
var team: String = "ember"
var stunned: float = 0.0
var has_helmet: bool = true
var _solid: AnimatableBody3D
var _gun_home: Node
var _gun_place: Transform3D
var _helmet_home: Node
var _helmet_place: Transform3D
## Things flying off: node, speed, spin, kind.
var _loose: Array[Dictionary] = []

func prepare(which_team: String) -> void:
	team = which_team
	if gun:
		_gun_home = gun.get_parent()
		_gun_place = gun.transform
	if helmet:
		_helmet_home = helmet.get_parent()
		_helmet_place = helmet.transform
	_solid = AnimatableBody3D.new()
	_solid.sync_to_physics = false
	_solid.collision_layer = 2
	_solid.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	_solid.add_child(shape)
	add_child(_solid)

func tick(delta: float) -> void:
	_tumble(delta)
	if down >= 0.0:
		down += delta
		_fall()
		if down > BACK_AFTER:
			_stand_up()
		return
	stunned = maxf(0.0, stunned - delta)
	if frozen or stunned > 0.0:
		stride(0.0, delta)
		if stunned > 0.0:
			# Blinded: the head goes down and the body curls up a little.
			pose("head", Vector3.RIGHT, 0.45 * minf(1.0, stunned))
			pose("spine_02", Vector3.RIGHT, 0.32 * minf(1.0, stunned))
	else:
		step(delta)

func _touch(_side: int) -> void:
	footstep.emit(global_position)

## Moves out of someone's way, but never into a wall. Returns how far it got.
func shove(by: Vector3) -> float:
	var far: float = by.length()
	if far < 0.0001:
		return 0.0
	var way: Vector3 = by / far
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(global_position + Vector3.UP * 0.8, global_position + Vector3.UP * 0.8 + way * (far + 0.34)))
	if not wall.is_empty():
		far = maxf(0.0, global_position.distance_to(Vector3(wall["position"].x, global_position.y, wall["position"].z)) - 0.34)
	position += way * far
	aside += way * far
	return far

func sidestep(way: Vector3, amount: float) -> void:
	if aside.length() < 0.9:
		shove(way * amount)

func stun(seconds: float) -> void:
	stunned = maxf(stunned, seconds)

## The helmet flies off, away from the shot.
func lose_helmet(dir: Vector3) -> void:
	if not has_helmet or helmet == null:
		return
	has_helmet = false
	_throw_off(helmet, dir * randf_range(1.2, 2.2) + Vector3(randf_range(-0.7, 0.7), randf_range(2.2, 3.2), randf_range(-0.7, 0.7)), "helmet")

func _stand_up() -> void:
	down = -1.0
	health = 100.0
	body.transform = Transform3D.IDENTITY
	shadow.visible = true
	relax()
	_loose.clear()
	for back: Array in [[gun, _gun_home, _gun_place], [helmet, _helmet_home, _helmet_place]]:
		if back[0]:
			(back[0] as Node3D).reparent(back[1], false)
			(back[0] as Node3D).transform = back[2]
	has_helmet = true
	stunned = 0.0
	aside = Vector3.ZERO
	(_solid.get_child(0) as CollisionShape3D).disabled = false
	for s: MeshInstance3D in _soles:
		s.visible = true
	progress = fposmod(progress + route.size() * 0.45, route.size() - 2.0) + 0.5
	position = point_at(progress)

## Distance along the ray and the part that was hit. Same body proportions as the reference model.
func trace(from: Vector3, dir: Vector3) -> Dictionary:
	if down >= 0.0:
		return {}
	var p: Vector3 = global_position
	if (p + Vector3.UP - from - dir * (p + Vector3.UP - from).dot(dir)).length() > 1.4:
		return {}
	var best: Dictionary = {}
	# The head is where the model's head really is, also while running.
	var head: Vector3 = skeleton.global_transform * (skeleton.get_bone_global_pose(_bones["head"][0]) * Vector3(0, 0.085, 0))
	for part: Array in [["head", head, head, 0.13], ["body", p + Vector3.UP * 1.10, p.lerp(head, 0.35) + Vector3.UP * 0.80, 0.23], ["legs", p + Vector3.UP * 0.18, p + Vector3.UP * 0.86, 0.20]]:
		var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, part[1], part[2] + Vector3.UP * 0.001)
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
	(_solid.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
	for s: MeshInstance3D in _soles:
		s.visible = false
	# Fall the way the bullet pushes, unless a wall is there; then take the nearest free direction.
	var want: Vector3 = Vector3(dir.x, 0, dir.z).normalized()
	if want.length_squared() < 0.5:
		want = Vector3.FORWARD
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_fall_dir = want
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var way: Vector3 = want.rotated(Vector3.UP, turn)
		var from: Vector3 = global_position + Vector3.UP * 0.35
		if space.intersect_ray(Ray.make(from, from + way * 1.9)).is_empty():
			_fall_dir = way
			break
	var ground: Dictionary = space.intersect_ray(Ray.make(global_position + _fall_dir * 0.7 + Vector3.UP * 0.5, global_position + _fall_dir * 0.7 + Vector3.DOWN * 2.0))
	_ground = ground["position"].y if not ground.is_empty() else global_position.y
	var facing: Vector3 = global_basis.z
	_on_back = facing.dot(_fall_dir) < 0.25
	var end: Vector3 = -_fall_dir if _on_back else _fall_dir
	_yaw_to = atan2(end.x, end.z)
	if gun:
		_throw_off(gun, _fall_dir * 1.1 + Vector3(randf_range(-0.8, 0.8), 1.4, randf_range(-0.8, 0.8)), "gun")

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

func _throw_off(thing: MeshInstance3D, speed_now: Vector3, kind: String) -> void:
	var place: Transform3D = thing.global_transform
	thing.reparent(get_parent(), false)
	thing.global_transform = place
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(place.origin + Vector3.UP * 0.2, place.origin + Vector3.DOWN * 4.0))
	_loose.append({"node": thing, "v": speed_now, "spin": Vector3(randf_range(-4, 4), randf_range(-5, 5), randf_range(-6, 6)), "kind": kind, "bounced": 0, "floor": ground["position"].y if not ground.is_empty() else global_position.y})

## Loose things fly, bounce off walls and come to rest on the ground.
func _tumble(delta: float) -> void:
	for l: Dictionary in _loose:
		if l["bounced"] > 2:
			continue
		var n: MeshInstance3D = l["node"]
		var middle: Vector3 = n.get_aabb().get_center()
		var pivot: Vector3 = n.global_transform * middle
		var v: Vector3 = l["v"]
		v.y -= 11.0 * delta
		var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(pivot, pivot + Vector3(v.x, 0, v.z) * delta + Vector3(v.x, 0, v.z).normalized() * 0.12))
		if not wall.is_empty():
			v = v.bounce(wall["normal"]) * 0.4
		var spin: Vector3 = l["spin"]
		n.global_basis = Basis(spin.normalized(), spin.length() * delta) * n.global_basis
		pivot += v * delta
		var rest: float = 0.05 if l["kind"] == "gun" else 0.11
		if pivot.y < l["floor"] + rest and v.y < 0.0:
			pivot.y = l["floor"] + rest
			l["bounced"] += 1
			if l["bounced"] == 1:
				if l["kind"] == "gun":
					gun_landed.emit(pivot)
				else:
					helmet_landed.emit(pivot)
			if l["kind"] == "gun":
				l["bounced"] = 9
				var along: Vector3 = n.global_basis.z
				along.y = 0.0
				if along.length_squared() < 0.01:
					along = Vector3.FORWARD
				n.global_basis = Basis.looking_at(-along.normalized(), Vector3.UP) * Basis(Vector3.BACK, PI * 0.5 * _side)
			v = Vector3(v.x * 0.55, -v.y * 0.42, v.z * 0.55)
			l["spin"] = spin * 0.55
		l["v"] = v
		n.global_position += pivot - n.global_transform * middle
