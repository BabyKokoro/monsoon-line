class_name Player
extends CharacterBody3D
## Movement and look. Input arrives as a command, so tests (and later bots) can drive the same body.

## The same for the player and for bots. The numbers are in data/build_items.py.
static var RUN: float = Items.pace("run")
static var WALK: float = Items.pace("walk")
static var CROUCH: float = Items.pace("crouch")
static var SIDEWAYS: float = Items.pace("sideways")
static var AIMING: float = Items.pace("aiming")
static var LOUD: float = Items.pace("loud_from")
const TALL: float = 1.8          # metres, standing and crouched
const LOW: float = 1.25
const DUCKS: float = 5.0         # metres per second that the body goes down and up
const JUMP: float = 5.1
const GRAVITY: float = 15.5

signal stepped(loudness: float)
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
var kneeling: bool = false       # busy on the floor: no step, no jump
var eye: float = 1.69
var stride: float = 0.0
var stride_phase: float = 0.0
var turn_rate: Vector2 = Vector2.ZERO
var stance: String = "stand"
var _capsule: CapsuleShape3D = CapsuleShape3D.new()
var _shape: CollisionShape3D = CollisionShape3D.new()
var _was_on_floor: bool = true
var _tuck: float = 0.0
var _slow: float = 0.0
var _pace: float = RUN
const TUCK: float = 0.35      # crouching in the air pulls the feet up this far

## How feet answer to what somebody wants, for the player and for bots alike. move: to the right and back, 1 at most. turn: radians around the
## up axis of the way he looks. pace: RUN, WALK or CROUCH. by: what the weapon in the hands leaves of it.
static func wanted(move: Vector2, turn: Basis, pace: float, by: float, by_sights: bool) -> Vector3:
	return turn * Vector3(move.x * SIDEWAYS, 0.0, move.y) * pace * by * (AIMING if by_sights and pace > CROUCH else 1.0)

const GRIP: float = 52.0        # metres per second gained or lost in a second on the ground
const GRIP_AIR: float = 9.0
static func driven(now: Vector3, wish: Vector3, on_ground: bool, delta: float) -> Vector3:
	var by: float = (GRIP if on_ground else GRIP_AIR) * delta
	return Vector3(move_toward(now.x, wish.x, by), now.y, move_toward(now.z, wish.z, by))

func _ready() -> void:
	collision_layer = 4
	collision_mask = 3 | Ray.EDGE   # the map, other people, and the edge of the map
	_capsule.radius = 0.32
	_capsule.height = 1.8
	_shape.shape = _capsule
	_shape.position.y = 0.9
	add_child(_shape)
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35

func look(pixels: Vector2, zoom: float) -> void:
	turn_rate = turn_rate.lerp(pixels * 0.035, 0.4)
	heading += pixels.x * 0.11 * sensitivity * zoom
	elevation = clampf(elevation - pixels.y * 0.11 * sensitivity * zoom, -86.0, 86.0)

func _physics_process(delta: float) -> void:
	turn_rate *= exp(-delta * 11.0)
	if not remote:
		_read_keys()
	if kneeling:
		move = Vector2.ZERO
		want_jump = false
	var crouched: bool = want_crouch or kneeling or (_capsule.height < 1.7 and _roof_above())
	# Down on the knee and up again takes longer than a quick crouch.
	_slow = 0.6 if kneeling else maxf(0.0, _slow - delta)
	_capsule.height = move_toward(_capsule.height, LOW if crouched else TALL, delta * (DUCKS if _slow <= 0.0 else 1.5))
	_shape.position.y = _capsule.height * 0.5
	eye = _capsule.height - 0.11
	# The pace is set on the ground: pulling the knees up in the air does not slow a running jump.
	if is_on_floor():
		_pace = CROUCH if crouched else (WALK if want_walk else RUN)
	var wish: Vector3 = wanted(move, Basis(Vector3.UP, -deg_to_rad(heading)), _pace, speed_factor, aiming)
	velocity = driven(velocity, wish, is_on_floor(), delta)
	velocity.y -= GRAVITY * delta
	if is_on_floor() and want_jump:
		velocity.y = JUMP
	_pull_up(crouched, delta)
	var from: Vector3 = global_position
	move_and_slide()
	_free_myself(wish, from, delta)
	var flat: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		if not _was_on_floor:
			landed.emit()
		var length: float = 2.05 if flat > LOUD else 1.55
		stride += flat * delta
		stride_phase = fmod(stride_phase + flat * delta / length, 2.0)
		if stride > length:
			stride = 0.0
			# Walking quietly and crouching can hardly be heard.
			stepped.emit(1.0 if flat > LOUD else 0.22)
		stance = "crouch" if crouched and flat < 0.6 else ("stand" if flat < 0.6 else ("walk" if flat < LOUD else "run"))
	else:
		stance = "air"
	_was_on_floor = is_on_floor()

## A body that wants to go somewhere and cannot move in any direction is wedged between things. Then it is set down
## on the nearest free spot, at most a step away.
var _wedged: float = 0.0
var freed: int = 0
func _free_myself(wish: Vector3, from: Vector3, delta: float) -> void:
	if wish.length() < 0.5 or global_position.distance_to(from) > 0.15 * wish.length() * delta:
		_wedged = 0.0
		return
	var before: float = _wedged
	_wedged += delta
	if before < 0.1 and _wedged >= 0.1 or _wedged >= 0.35:
		# On a seam of the floor the feet can catch on the floor itself. A little higher the way is free.
		var over: Vector3 = Vector3.UP * 0.03
		var on: Vector3 = wish.normalized() * 0.06
		if _is_free(global_position + over + on):   # asked of the shapes themselves, since moving is what fails here
			global_position += over + on
			_wedged = 0.0
			return
	if _wedged < 0.35:
		return
	_wedged = 0.0
	# Pressed a little into something, the body may not move at all, although one way looks free.
	var pressed: bool = not _is_free(global_position + Vector3.UP * 0.03, 0.005)
	for i: int in 8:
		var way: Vector3 = Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0)) * 0.12
		if not pressed and not test_move(global_transform, way):
			return   # only a wall in front, or a corner with a way out
	for r: float in [0.08, 0.16, 0.26, 0.38, 0.52, 0.7, 0.9]:
		for up: float in [0.03, 0.2, 0.45]:
			for i: int in 12:
				var at: Vector3 = global_position + Vector3(cos(TAU * i / 12.0) * r, up, sin(TAU * i / 12.0) * r)
				var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
				# Free, and on this side of any wall.
				if _is_free(at) and space.intersect_ray(Ray.inside(global_position + Vector3.UP * 1.2, at + Vector3.UP * 1.2)).is_empty():
					global_position = at
					velocity = Vector3.ZERO
					freed += 1
					return

## Is there room for the body with its feet here? less: how much thinner the body may be, in metres.
var _slim: CapsuleShape3D = CapsuleShape3D.new()
func _is_free(at: Vector3, less: float = 0.0) -> bool:
	_slim.radius = _capsule.radius - less
	_slim.height = _capsule.height
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = _slim
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * _capsule.height * 0.5)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

## In the air the feet come up to the body, so a crouched jump gets over higher things.
func _pull_up(crouched: bool, delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		_tuck = 0.0   # the feet are on something now, wherever that is
		return
	var by: float = move_toward(_tuck, TUCK if crouched else 0.0, delta * 3.2) - _tuck
	if by != 0.0 and not test_move(global_transform, Vector3.UP * by):
		position.y += by
		_tuck += by

func _roof_above() -> bool:
	return test_move(global_transform, Vector3.UP * 0.5)

func _read_keys() -> void:
	if not enabled:
		move = Vector2.ZERO
		want_jump = false
		return
	move = Vector2(_held("right") - _held("left"), _held("back") - _held("forward")).limit_length(1.0)
	want_jump = Controls.held("jump")
	want_crouch = Controls.held("crouch")
	want_walk = Controls.held("walk")

func _held(action: String) -> float:
	return 1.0 if Controls.held(action) else 0.0
