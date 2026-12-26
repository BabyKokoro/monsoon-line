class_name Ragdoll
extends RefCounted
## A falling body: fifteen points held together by rods, pulled down by gravity and stopped by the map.
## It starts in the pose the person had, with their own speed and the push of the shot, so no two falls are the same.

enum {PELVIS, CHEST, HEAD, SHOULDER_L, SHOULDER_R, ELBOW_L, ELBOW_R, HAND_L, HAND_R, HIP_L, HIP_R, KNEE_L, KNEE_R, FOOT_L, FOOT_R}
const BONES: Array[String] = ["pelvis", "neck_01", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]
const RADIUS: Array[float] = [0.15, 0.15, 0.115, 0.125, 0.125, 0.055, 0.055, 0.045, 0.045, 0.135, 0.135, 0.075, 0.075, 0.065, 0.065]
## a, b, stiffness
const RODS: Array[Array] = [
	[PELVIS, HIP_L, 1.0], [PELVIS, HIP_R, 1.0], [HIP_L, HIP_R, 1.0], [CHEST, SHOULDER_L, 1.0], [CHEST, SHOULDER_R, 1.0], [SHOULDER_L, SHOULDER_R, 1.0],
	[PELVIS, CHEST, 1.0], [HIP_L, SHOULDER_L, 0.35], [HIP_R, SHOULDER_R, 0.35], [HIP_L, SHOULDER_R, 0.35], [HIP_R, SHOULDER_L, 0.35],
	[CHEST, HEAD, 1.0], [SHOULDER_L, HEAD, 0.22], [SHOULDER_R, HEAD, 0.22], [PELVIS, HEAD, 0.05],
	[SHOULDER_L, ELBOW_L, 1.0], [ELBOW_L, HAND_L, 1.0], [SHOULDER_R, ELBOW_R, 1.0], [ELBOW_R, HAND_R, 1.0],
	[HIP_L, KNEE_L, 1.0], [KNEE_L, FOOT_L, 1.0], [HIP_R, KNEE_R, 1.0], [KNEE_R, FOOT_R, 1.0],
]
## a, b, smallest distance: joints do not fold flat and limbs do not pass through each other
const APART: Array[Array] = [[HIP_L, FOOT_L, 0.40], [HIP_R, FOOT_R, 0.40], [SHOULDER_L, HAND_L, 0.24], [SHOULDER_R, HAND_R, 0.24], [KNEE_L, KNEE_R, 0.17], [FOOT_L, FOOT_R, 0.15], [HAND_L, PELVIS, 0.20], [HAND_R, PELVIS, 0.20], [ELBOW_L, PELVIS, 0.24], [ELBOW_R, PELVIS, 0.24], [HAND_L, HEAD, 0.20], [HAND_R, HEAD, 0.20]]
const STEP: float = 1.0 / 60.0
const GRAVITY: float = 11.5

var at: PackedVector3Array = []
var asleep: bool = false
var landed: bool = false
var age: float = 0.0
var _was: PackedVector3Array = []
var _length: PackedFloat32Array = []
var _hold: PackedVector3Array = []   # the pose at the moment of the shot, seen from the hips
var _touch: PackedByteArray = []
var _left: float = 0.0
var _still: int = 0
var _until: float = 4.0
var _legs: float = 0.4          # seconds until the knees give way: some fall over stiffly, some fold up

## body_speed is how the person was moving; push goes to the points near the place that was hit.
func start(places: PackedVector3Array, body_speed: Vector3, where: Vector3, push: Vector3, twist: float) -> void:
	at = places
	_was.resize(at.size())
	_touch.resize(at.size())
	for i: int in at.size():
		var near: float = exp(-pow(at[i].distance_to(where) / 0.34, 2.0))
		var speed: Vector3 = body_speed * 0.8 + push * (0.24 + near) * (0.55 if i >= KNEE_L else 1.0)
		# A hit off the middle turns the body.
		speed += Vector3.UP.cross(at[i] - at[PELVIS]) * twist
		_was[i] = at[i] - speed * STEP
	_legs = randf_range(0.22, 0.75)
	for r: Array in RODS:
		_length.append(at[r[0]].distance_to(at[r[1]]))
	var f: Basis = hips()
	for p: Vector3 in at:
		_hold.append(f.inverse() * (p - at[PELVIS]))

## A push while it falls or lies still. It wakes up for a moment.
func push(where: Vector3, by: Vector3, wide: float = 0.22) -> void:
	for i: int in at.size():
		var near: float = exp(-pow(at[i].distance_to(where) / wide, 2.0))
		_was[i] -= (by + Vector3.UP * by.length() * 0.35) * near * STEP
	_still = 0
	asleep = false
	_until = age + 2.5

## Axes of the hips: x to the left side, y towards the chest, z to the front.
func hips() -> Basis:
	return _frame(at[HIP_L] - at[HIP_R], at[CHEST] - at[PELVIS])

func shoulders() -> Basis:
	return _frame(at[SHOULDER_L] - at[SHOULDER_R], at[CHEST] - at[PELVIS])

static func _frame(side: Vector3, up: Vector3) -> Basis:
	var y: Vector3 = up.normalized()
	var x: Vector3 = (side - y * side.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

func advance(delta: float, space: PhysicsDirectSpaceState3D) -> void:
	if asleep:
		return
	_left = minf(_left + delta, 0.1)
	while _left >= STEP and not asleep:
		_left -= STEP
		_tick(space)

func _tick(space: PhysicsDirectSpaceState3D) -> void:
	age += STEP
	var fastest: float = 0.0
	for i: int in at.size():
		var drag: float = 0.62 if _touch[i] else 0.992
		var move: Vector3 = (at[i] - _was[i]) * Vector3(drag, 0.992, drag)
		_was[i] = at[i]
		at[i] += move + Vector3.DOWN * GRAVITY * STEP * STEP
		fastest = maxf(fastest, move.length())
	# Muscles let go within a third of a second: first the arms, then the back and the legs.
	var grip: float = maxf(0.0, 1.0 - age / 0.34)
	var stand: float = 1.0 - smoothstep(_legs * 0.6, _legs, age)
	if grip > 0.0 or stand > 0.0:
		var f: Basis = hips()
		for i: int in at.size():
			if i not in [PELVIS, HIP_L, HIP_R]:
				at[i] = at[i].lerp(at[PELVIS] + f * _hold[i], 0.22 * stand if i >= KNEE_L else 0.20 * maxf(grip * grip, stand * (0.5 if i <= HEAD else 0.0)))
	for round: int in 7:
		for k: int in RODS.size():
			var r: Array = RODS[k]
			var d: Vector3 = at[r[1]] - at[r[0]]
			var far: float = maxf(d.length(), 0.001)
			var fix: Vector3 = d * ((far - _length[k]) / far * 0.5 * r[2])
			at[r[0]] += fix
			at[r[1]] -= fix
		for r: Array in APART:
			var d: Vector3 = at[r[1]] - at[r[0]]
			var far: float = maxf(d.length(), 0.001)
			if far < r[2]:
				var fix: Vector3 = d * ((far - r[2]) / far * 0.5)
				at[r[0]] += fix
				at[r[1]] -= fix
		if round % 2 == 0:
			_joints()
	_collide(space)
	if not landed and at[PELVIS].y - RADIUS[PELVIS] < _floor + 0.05:
		landed = true
	_still = _still + 1 if fastest < 0.0035 else 0
	if (_still > 14 and age > 0.8) or age > _until:
		asleep = true

## Knees only bend forward and elbows only backward.
func _joints() -> void:
	var front: Vector3 = hips().z
	for leg: Array in [[HIP_L, KNEE_L, FOOT_L], [HIP_R, KNEE_R, FOOT_R]]:
		var out: float = (at[leg[1]] - (at[leg[0]] + at[leg[2]]) * 0.5).dot(front)
		if out < 0.012:
			var fix: Vector3 = front * (0.012 - out) * 0.5
			at[leg[1]] += fix
			at[leg[0]] -= fix * 0.5
			at[leg[2]] -= fix * 0.5
	front = shoulders().z
	for arm: Array in [[SHOULDER_L, ELBOW_L, HAND_L], [SHOULDER_R, ELBOW_R, HAND_R]]:
		var out: float = (at[arm[1]] - (at[arm[0]] + at[arm[2]]) * 0.5).dot(front)
		if out > 0.03:
			var fix: Vector3 = front * (out - 0.03) * 0.5
			at[arm[1]] -= fix
			at[arm[2]] += fix * 0.5

var _floor: float = -100.0
func _collide(space: PhysicsDirectSpaceState3D) -> void:
	for i: int in at.size():
		var r: float = RADIUS[i]
		_touch[i] = 0
		var way: Vector3 = at[i] - _was[i]
		var level: Vector3 = Vector3(way.x, 0, way.z)
		if level.length_squared() > 0.000004:
			var hit: Dictionary = space.intersect_ray(Ray.inside(_was[i], at[i] + level.normalized() * r))
			if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.7:
				var n: Vector3 = hit["normal"]
				at[i] += n * maxf(0.0, r - (at[i] - (hit["position"] as Vector3)).dot(n))
				_was[i] = _was[i].lerp(at[i], 0.5)
		var down: Dictionary = space.intersect_ray(Ray.make(at[i] + Vector3.UP * 0.35, at[i] + Vector3.DOWN * (r + 0.02)))
		if not down.is_empty():
			var ground: float = (down["position"] as Vector3).y
			if i == PELVIS:
				_floor = ground
			if at[i].y < ground + r:
				at[i].y = ground + r
				_was[i].y = at[i].y   # a dull stop, nothing bounces
				_touch[i] = 1
