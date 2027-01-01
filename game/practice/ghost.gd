class_name Ghost
extends Node3D
## Looking around without taking part, in training only. First a camera behind the player's own body, then a free flight, then through the
## eyes of one fighter after the other, with what he means to do and what he knows. A ghost cannot shoot, throw or be hurt.

enum {OFF, REAR, FREE, EYES}
const BACK: float = 2.7
const FLY: float = 6.5
const GLASS: float = 13.0        # degrees through a scope

var state: int = OFF
var body: PracticeTarget
var player: Player
var camera: Camera3D
var _at: Vector3 = Vector3.ZERO
var _spun: float = 0.0
var _heading: float = 0.0
var _speed: Vector3 = Vector3.ZERO

func setup(who: Player, view: Camera3D) -> void:
	player = who
	camera = view

func _dress() -> void:
	body = PracticeTarget.new()
	add_child(body)
	body.nickname = "You"
	body.frozen = true
	body.setup(People.model(People.mine), PackedVector3Array([Vector3(0, -40, 0), Vector3(1, -40, 0), Vector3(2, -40, 0), Vector3(3, -40, 0)]), 0.5, 1.0, People.ALL[People.mine]["folder"])
	body.prepare(People.side)
	(body._solid.get_child(0) as CollisionShape3D).disabled = true

var fighters: Array[Bot] = []    # everybody whose eyes can be borrowed
var who: int = 0
var _hides: PracticeTarget = null   # his rifle is out of the way while he looks through its scope
var _seen_way: Basis = Basis.IDENTITY

## Whose eyes these are, or null.
func host() -> Bot:
	return fighters[who] if state == EYES and who < fighters.size() else null

func other(by: int) -> void:
	_give_back()
	if not fighters.is_empty():
		who = posmod(who + by, fighters.size())
		_seen_way = _way_of(fighters[who])

func _give_back() -> void:
	if _hides:
		if _hides.gun:
			_hides.gun.visible = true
		if _hides.helmet and _hides.has_helmet:
			_hides.helmet.visible = true
	_hides = null

func _way_of(b: Bot) -> Basis:
	var aims: bool = b.body.arms.aim > 0.05 or b.doing == Bot.Doing.THROW
	var turn: float = b.yaw if aims else atan2(b.gaze_way().x, b.gaze_way().z)
	return Basis(Vector3.UP, turn + PI) * Basis(Vector3.RIGHT, b.pitch if aims else 0.0)

## Is he at the scope of a long rifle now?
func scoped() -> bool:
	var b: Bot = host()
	return b != null and b.has_scope() and b.body.arms.scope > 0.9 and b.body.arms.aim > 0.9 and b.body.down < 0.0

func _through_his_eyes(delta: float) -> void:
	var b: Bot = host()
	if b == null:
		return
	var t: PracticeTarget = b.body
	if t.down >= 0.0:
		_give_back()
		var above: Vector3 = t.skeleton.to_global(t.skeleton.get_bone_global_pose(t.skeleton.find_bone("spine_02")).origin) + Vector3.UP * 1.7
		camera.global_transform = Transform3D(Basis(Vector3.UP, t.rotation.y + t.gun_turn() + PI) * Basis(Vector3.RIGHT, -1.2), above)
		camera.fov = 60.0
		return
	_seen_way = _seen_way.orthonormalized().slerp(_way_of(b).orthonormalized(), 1.0 - exp(-delta * 22.0))
	var eye: Vector3 = (t.skeleton.global_transform * t.skeleton.get_bone_global_pose(t.skeleton.find_bone("eye_r"))).origin
	var glass: bool = scoped()
	# A little before the eye, out of the head and the helmet. At the scope in front of the rifle.
	camera.global_transform = Transform3D(_seen_way, eye - _seen_way.z * (0.45 if glass else 0.05 + 0.07 * (1.0 - t.arms.scope)))
	camera.fov = 60.0 if not glass else GLASS
	_hides = t
	t.gun.visible = not glass
	if t.helmet and t.has_helmet:
		t.helmet.visible = false   # from inside it would only be a dark edge

func set_state(to: int) -> void:
	state = to
	_give_back()
	if state == EYES:
		other(0)
	if state != OFF and body == null:
		_dress()
	if body:
		body.visible = state != OFF
	if state == REAR:
		_heading = player.heading
		body.global_position = player.global_position
	elif state == FREE:
		_at = camera.global_position
		_speed = Vector3.ZERO
	player.enabled = state in [OFF, REAR] and player.enabled   # the two states in which the keys move the player's own body

## The body has in its hands what the player had.
func carry(id: String) -> void:
	if body.weapon_id != id:
		body.hold(id)

func tick(delta: float) -> void:
	if state == OFF:
		return
	_carry_body(delta)
	var way: Basis = Basis(Vector3.UP, -deg_to_rad(player.heading)) * Basis(Vector3.RIGHT, deg_to_rad(player.elevation))
	camera.fov = 60.0
	if state == EYES:
		_through_his_eyes(delta)
		return
	if state == REAR:
		var from: Vector3 = player.global_position + Vector3.UP * (player.eye - 0.02)
		var to: Vector3 = from + way * Vector3(0.42, 0.12, BACK)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(from, to))
		if not hit.is_empty():
			to = from + (to - from) * maxf(0.12, (from.distance_to(hit["position"]) - 0.18) / from.distance_to(to))
		camera.global_transform = Transform3D(way, to)
		return
	var wish: Vector3 = Vector3.ZERO
	if not player.remote:
		wish = Vector3(_held("right") - _held("left"), 0.0, _held("back") - _held("forward"))
		wish = way * wish + Vector3.UP * (_held("jump") - _held("crouch"))
		wish = wish.limit_length(1.0) * FLY * (2.8 if Controls.held("walk") else 1.0)
	_speed = _speed.lerp(wish, 1.0 - exp(-delta * 9.0))
	_at += _speed * delta
	_at = _at.clamp(Vector3(-60, 0.3, -50), Vector3(60, 40, 70))
	camera.global_transform = Transform3D(way, _at)

func _held(action: String) -> float:
	return 1.0 if Controls.held(action) else 0.0

## The body does what the player does: it turns, walks and crouches.
func _carry_body(delta: float) -> void:
	var before: Vector3 = body.global_position
	body.global_position = player.global_position
	if state == REAR:
		_heading = player.heading
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(_heading)) * Vector3.FORWARD
	body.rotation.y = lerp_angle(body.rotation.y, atan2(ahead.x, ahead.z) - body.gun_turn(), 1.0 - exp(-delta * 14.0))
	body.sink = clampf((1.69 - player.eye) * 0.62, 0.0, 0.36)
	body.stride((body.global_position - before).limit_length(delta * 7.0), delta)
	body.look_at_point = Vector3.INF
	body.gaze.tick(delta, Vector3.INF)

func says() -> String:
	return ["", "GHOST: BEHIND YOU", "GHOST: FREE FLIGHT", "GHOST: THROUGH THEIR EYES"][state]
