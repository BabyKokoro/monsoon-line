class_name Player
extends CharacterBody3D
## Movement and look. Input arrives as a command, so tests (and later bots) can drive the same body.

const RUN: float = 5.4
const WALK: float = 2.7
const CROUCH: float = 2.3
const JUMP: float = 5.1
const GRAVITY: float = 15.5

signal stepped
signal landed

var move: Vector2 = Vector2.ZERO
var want_jump: bool = false
var want_crouch: bool = false
var want_walk: bool = false
var remote: bool = false
var enabled: bool = false
var heading: float = 90.0
var elevation: float = 0.0
var sensitivity: float = 1.0
var speed_factor: float = 1.0
var aiming: bool = false
var eye: float = 1.69
var stride: float = 0.0
var stance: String = "stand"
var _capsule: CapsuleShape3D = CapsuleShape3D.new()
var _shape: CollisionShape3D = CollisionShape3D.new()
var _was_on_floor: bool = true

func _ready() -> void:
	_capsule.radius = 0.32
	_capsule.height = 1.8
	_shape.shape = _capsule
	_shape.position.y = 0.9
	add_child(_shape)
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35

func look(pixels: Vector2, zoom: float) -> void:
	heading += pixels.x * 0.11 * sensitivity * zoom
	elevation = clampf(elevation - pixels.y * 0.11 * sensitivity * zoom, -86.0, 86.0)

func _physics_process(delta: float) -> void:
	if not remote:
		_read_keys()
	var crouched: bool = want_crouch or (_capsule.height < 1.7 and _roof_above())
	_capsule.height = move_toward(_capsule.height, 1.25 if crouched else 1.8, delta * 5.0)
	_shape.position.y = _capsule.height * 0.5
	eye = _capsule.height - 0.11
	var top: float = CROUCH if crouched else (WALK if want_walk else RUN)
	top *= speed_factor * (0.62 if aiming and not crouched else 1.0)
	var wish: Vector3 = Basis(Vector3.UP, -deg_to_rad(heading)) * Vector3(move.x, 0, move.y) * top
	var grip: float = 52.0 if is_on_floor() else 9.0
	velocity.x = move_toward(velocity.x, wish.x, grip * delta)
	velocity.z = move_toward(velocity.z, wish.z, grip * delta)
	velocity.y -= GRAVITY * delta
	if is_on_floor() and want_jump and not crouched:
		velocity.y = JUMP
	move_and_slide()
	var flat: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		if not _was_on_floor:
			landed.emit()
		stride += flat * delta
		if stride > 2.05:
			stride = 0.0
			if flat > 3.4:
				stepped.emit()
		stance = "crouch" if crouched and flat < 0.6 else ("stand" if flat < 0.6 else ("walk" if flat < 3.4 else "run"))
	else:
		stance = "air"
	_was_on_floor = is_on_floor()

func _roof_above() -> bool:
	return test_move(global_transform, Vector3.UP * 0.5)

func _read_keys() -> void:
	if not enabled:
		move = Vector2.ZERO
		want_jump = false
		return
	move = Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_S) - _key(KEY_W)).limit_length(1.0)
	want_jump = Input.is_physical_key_pressed(KEY_SPACE)
	want_crouch = Input.is_physical_key_pressed(KEY_C)
	want_walk = Input.is_physical_key_pressed(KEY_SHIFT)

func _key(code: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(code) else 0.0
