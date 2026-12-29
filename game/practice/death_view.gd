class_name DeathView
extends Node3D
## What the player sees after going down: their own body falls like everybody else's, seen from behind and above.
## The camera stays with the body. It never turns to the killer, because that would give their place away.

const PULL: Dictionary = {"Rifle": 1.0, "SMG": 0.75, "Pistol": 0.75, "Shotgun": 1.7, "Sniper": 1.6, "Knife": 0.6}
const FAR: float = 3.1
const HIGH: float = 1.55

var body: PracticeTarget
var camera: Camera3D
var on: bool = false
var _age: float = 0.0
var _yaw: float = 0.0
var _focus: Vector3 = Vector3.ZERO

func setup(model: PackedScene, team: String, view: Camera3D, pictures: String = "res://assets/") -> void:
	camera = view
	body = PracticeTarget.new()
	add_child(body)
	body.nickname = "You"
	body.frozen = true
	body.stays = true
	body.setup(model, PackedVector3Array([Vector3(0, -40, 0), Vector3(1, -40, 0), Vector3(2, -40, 0), Vector3(3, -40, 0)]), 0.5, 1.0, pictures)
	body.prepare(team)
	finish()

## from: where the harm came from. with: the weapon. amount: the last bit of damage, for the push of a blast.
func begin(player: Player, helmet: bool, from: Vector3, with: String, head: bool, amount: float) -> void:
	on = true
	_age = 0.0
	visible = true
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body._stand_up()
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(player.heading)) * Vector3.FORWARD
	body.global_position = player.global_position
	body.rotation = Vector3(0.0, atan2(ahead.x, ahead.z), 0.0)
	body.stride(Vector3.ZERO, 0.016)
	body._speed = player.velocity
	body.has_helmet = helmet
	if body.helmet:
		body.helmet.visible = helmet
	var chest: Vector3 = body.global_position + Vector3.UP * 1.25
	var dir: Vector3 = (chest - from).normalized() if from.is_finite() and from.distance_to(chest) > 0.05 else -ahead
	var kind: String = Items.weapon(with)["class"]
	var where: Vector3 = chest + dir.cross(Vector3.UP).normalized() * randf_range(-0.12, 0.12) - dir * 0.15
	var power: float = PULL.get(kind, 1.0)
	if head:
		where = body.global_position + Vector3.UP * 1.66 - dir * 0.1
	elif kind == "Grenade":
		where = body.global_position + Vector3.UP * 0.8
		dir = (dir + Vector3.UP * 0.6).normalized()
		power = 1.2 + 1.6 * clampf(amount / float(Items.weapon(with)["damage"]), 0.0, 1.0)
	if kind != "Grenade":
		body.mark(where - dir * 2.0, dir, where, dir.cross(Vector3.UP).normalized() if kind == "Knife" else Vector3.ZERO, kind == "Knife")
	body.hurt(1000.0, head, dir, where, power)
	if kind == "Grenade" or (head and helmet):
		body.lose_helmet(dir)
	_focus = chest
	_yaw = _best_side(chest, -ahead)
	_place(1.0)

func finish() -> void:
	on = false
	visible = false
	body._stand_up()
	if body.helmet:
		body.helmet.visible = true
	body.position = Vector3(0, -40, 0)
	(body._solid.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
	body.process_mode = Node.PROCESS_MODE_DISABLED

func tick(delta: float) -> void:
	if not on:
		return
	body.tick(delta)
	_age += delta
	if body._doll:
		_focus = _focus.lerp(body._doll.at[Ragdoll.CHEST], 1.0 - exp(-delta * 7.0))
	_place(1.0 - exp(-delta * 9.0))

## Behind the body if there is room, otherwise the side with the most room.
func _best_side(from: Vector3, back: Vector3) -> float:
	var straight: float = atan2(back.x, back.z)
	var best: float = straight
	var most: float = -1.0
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]:
		var way: Vector3 = Vector3(sin(straight + turn) * FAR, HIGH, cos(straight + turn) * FAR)
		var room: float = _room(from, from + way) / way.length() - absf(turn) * 0.12
		if room > most + 0.01:
			most = room
			best = straight + turn
	return best

func _room(from: Vector3, to: Vector3) -> float:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(from, to))
	return from.distance_to(to) if hit.is_empty() else from.distance_to(hit["position"])

func _place(k: float) -> void:
	var out: float = smoothstep(0.0, 1.0, _age)
	var yaw: float = _yaw + _age * 0.05
	var from: Vector3 = _focus + Vector3.UP * 0.35
	var way: Vector3 = Vector3(sin(yaw), 0.0, cos(yaw)) * lerpf(1.9, FAR, out) + Vector3.UP * lerpf(0.35, HIGH, out)
	var far: float = way.length()
	# A quarter of a metre stays free in front of a wall.
	far = clampf(_room(from, from + way * (1.0 + 0.3 / far)) - 0.3, 0.45, far)
	var to: Vector3 = from + way.normalized() * far
	camera.global_position = camera.global_position.lerp(to, k)
	# While it glides, it must not cut a corner through a wall.
	if _room(from, camera.global_position) < from.distance_to(camera.global_position) - 0.01:
		camera.global_position = to
	camera.look_at(_focus + Vector3.UP * 0.15, Vector3.UP)
	camera.rotate_object_local(Vector3.RIGHT, deg_to_rad(-9.0) * out)   # the body stays above the panel
	camera.fov = 60.0
