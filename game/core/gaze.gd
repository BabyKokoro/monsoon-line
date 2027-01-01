class_name Gaze
extends RefCounted
## Living eyes: they jump from point to point, settle on what matters, blink, and the head follows a moment later.

const REACH: float = 0.50        # radians an eye can turn before the head has to help
const NECK: float = 0.95         # radians the head can turn
const SHUT: float = 0.80         # radians the upper lid travels until the eye is closed

var closed: float = 0.0          # 0 open, 1 shut
var turn: Vector2 = Vector2.ZERO # what the eyes do now: right and up, in radians
var head_turn: Vector2 = Vector2.ZERO
var free_head: bool = true
var _skeleton: Skeleton3D
var _bones: Dictionary = {}
var _forward: Vector3            # where the face points, in the space of the head bone
var _side: Vector3
var _above: Vector3
var _blink: float = 0.0
var _base: Quaternion = Quaternion.IDENTITY
var _put: Quaternion = Quaternion(1, 0, 0, 0)
var _next: float = 1.5
var _idle: Vector2 = Vector2.ZERO
var _idle_left: float = 0.0
var _wish: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	_rng.seed = randi()
	_next = _rng.randf_range(0.5, 4.0)
	for n: String in ["head", "eye_l", "eye_r", "lid_l", "lid_r"]:
		var i: int = skeleton.find_bone(n)
		if i >= 0:
			_bones[n] = [i, skeleton.get_bone_rest(i).basis.get_rotation_quaternion(), skeleton.get_bone_global_rest(i).basis.orthonormalized()]
	if ready():
		# The models look along +z; the gun side of the resting pose turns the head a little, so ask the eye bone itself.
		var head: Basis = _bones["head"][2]
		_forward = head.inverse() * (_bones["eye_l"][2] as Basis).y
		_above = head.inverse() * Vector3.UP
		_above = (_above - _forward * _above.dot(_forward)).normalized()
		_side = _forward.cross(_above).normalized()

func ready() -> bool:
	return _bones.size() == 5

func blink() -> void:
	_blink = 0.0001

## point: a place in the world worth looking at, or Vector3.INF for a look around. squeeze: how far the eyes are pressed shut.
func tick(delta: float, point: Vector3, squeeze: float = 0.0) -> void:
	if not ready():
		return
	_idle_left -= delta
	if _idle_left <= 0.0:
		_idle_left = _rng.randf_range(0.5, 2.6)
		var before: Vector2 = _idle
		_idle = Vector2(_rng.randfn(0.0, 0.26), _rng.randfn(-0.03, 0.07)).clamp(Vector2(-0.55, -0.22), Vector2(0.55, 0.18))
		if before.distance_to(_idle) > 0.42 and _rng.randf() < 0.6:
			blink()   # people blink when their eyes jump far
	# The walk sets the head anew in most frames. Where it did not, what was added last time has to go first.
	var index: int = _bones["head"][0]
	var now: Quaternion = _skeleton.get_bone_pose_rotation(index)
	if not now.is_equal_approx(_put):
		_base = now
	_skeleton.set_bone_pose_rotation(index, _base)
	var wish: Vector2 = _idle
	if point.is_finite():
		var head: Transform3D = _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones["head"][0])
		var to: Vector3 = (head.basis.orthonormalized().inverse() * (point - head * _skeleton.get_bone_rest(_bones["eye_l"][0]).origin.lerp(_skeleton.get_bone_rest(_bones["eye_r"][0]).origin, 0.5))).normalized()
		wish = Vector2(atan2(to.dot(_side), to.dot(_forward)), asin(clampf(to.dot(_above), -1.0, 1.0)))
		if to.dot(_forward) < -0.2:
			wish = _idle
		else:
			wish += _idle * 0.05   # never quite still
	_wish = wish
	if free_head:
		var far: Vector2 = Vector2(_past(wish.x, 0.16), _past(wish.y, 0.10)).clamp(Vector2(-NECK, -0.42), Vector2(NECK, 0.42))
		head_turn = head_turn.lerp(far, 1.0 - exp(-delta * 4.2))
	else:
		head_turn = head_turn.lerp(Vector2.ZERO, 1.0 - exp(-delta * 6.0))
	turn = turn.lerp((wish - head_turn).limit_length(REACH), 1.0 - exp(-delta * 34.0))
	# Blinking: down in a twentieth of a second, up a little slower.
	_next -= delta
	if _next <= 0.0:
		blink()
		_next = _rng.randf_range(1.8, 5.2) if _rng.randf() > 0.14 else 0.24
	var lid: float = 0.0
	if _blink > 0.0:
		_blink += delta
		lid = smoothstep(0.0, 0.055, _blink) * (1.0 - smoothstep(0.085, 0.21, _blink))
		if _blink > 0.21:
			_blink = 0.0
	closed = maxf(lid, clampf(squeeze, 0.0, 1.0))
	_apply()

func _past(v: float, dead: float) -> float:
	return signf(v) * maxf(0.0, absf(v) - dead) * 1.06

func _apply() -> void:
	# The head keeps what the walk gave it and turns from there.
	_put = (_base * Quaternion(_above, -head_turn.x) * Quaternion(_side, head_turn.y)).normalized()
	_skeleton.set_bone_pose_rotation(_bones["head"][0], _put)
	var dir: Vector3 = (_forward + _side * tan(turn.x) + _above * tan(turn.y)).normalized()
	var ball: Quaternion = Quaternion(_forward, dir)
	for s: String in ["l", "r"]:
		var e: Array = _bones["eye_" + s]
		_skeleton.set_bone_pose_rotation(e[0], ball * (e[1] as Quaternion))
		# The lid goes with the eye when it looks up or down.
		var l: Array = _bones["lid_" + s]
		_skeleton.set_bone_pose_rotation(l[0], Quaternion(_side, turn.y * 0.45 * (1.0 - closed) - SHUT * closed) * (l[1] as Quaternion))
