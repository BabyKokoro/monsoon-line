class_name MimicView
extends Weapons
## The hands and the gun of a bot as he sees them himself: the same models, grips and movements that the player has. It decides nothing and hurts
## nobody. In every picture it is told what the bot does, and draws that the way Weapons does for the player.

var _stand_in: Player = Player.new()   # where the eye is and how the body moves; it stands in no one's way
var _whose: Bot = null
var _shots_seen: int = 0
var _eye: Vector3 = Vector3.ZERO
var _from_arms: bool = false            # the knife was already on its way in the picture before
var _look: Vector2 = Vector2.ZERO

func setup(view: Camera3D, smoke: Effects, home: Node) -> void:
	camera = view
	effects = smoke
	_stand_in.process_mode = Node.PROCESS_MODE_DISABLED
	_stand_in.remote = true
	home.add_child(_stand_in)
	_stand_in.collision_layer = 0
	_stand_in.collision_mask = 0
	_stand_in.top_level = true
	player = _stand_in
	view.add_child(self)
	set_process(false)   # the ghost calls follow() after the bot has moved

## From now on these are his hands.
func belong_to(b: Bot) -> void:
	_whose = b
	_shots_seen = b.fired
	_eye = b.body.eye_now() - b.body.global_position
	_from_arms = false
	(_lit.back() as ShaderMaterial).set_shader_parameter("colour_map", load(People.sleeves(b.body.character)))
	_take(_held())
	_swap = 0.0
	aim = 1.0 if b.body.arms._to_sights() else 0.0
	recoil = b.recoil
	shown_recoil = recoil

func _held() -> String:
	var a: BotArms = _whose.body.arms
	return a.item if a.throwing >= 0.0 else a.id

func _take(id: String) -> void:
	ammo[id] = maxi(1, _whose.rounds)
	reserve[id] = _whose.spare
	select(id, true)

## way: where he looks, without the kick of the gun.
func follow(delta: float, way: Basis) -> void:
	var b: Bot = _whose
	var t: PracticeTarget = b.body
	var a: BotArms = t.arms
	_clock += delta
	_since_shot += delta
	_swap = maxf(0.0, _swap - delta)
	if _held() != current:
		_take(_held())
	# The eye goes with the body and not with every nod of the head: as calm as the eye of the player.
	_eye = _eye.lerp(t.eye_now() - t.global_position, 1.0 - exp(-delta * 14.0))
	_stand_in.global_position = t.global_position + _eye - Vector3.UP * _stand_in.eye
	_stand_in.velocity = t.velocity
	_stand_in.stance = b._stance()
	var flat: float = Vector2(t.velocity.x, t.velocity.z).length()
	_stand_in.stride_phase = fmod(_stand_in.stride_phase + flat * delta / (2.05 if flat > Player.LOUD else 1.55), 2.0)
	var ahead: Vector3 = -way.z
	var look: Vector2 = Vector2(rad_to_deg(atan2(ahead.x, -ahead.z)), rad_to_deg(asin(clampf(ahead.y, -1.0, 1.0))))
	var turned: Vector2 = Vector2(rad_to_deg(angle_difference(deg_to_rad(_look.x), deg_to_rad(look.x))), _look.y - look.y)
	_stand_in.turn_rate = (_stand_in.turn_rate * exp(-delta * 11.0)).lerp(turned / 0.11 * 0.035, 0.4)   # as the mouse would have done it
	_look = look
	_stand_in.heading = look.x
	_stand_in.elevation = look.y
	if is_gun():
		_mirror_gun(delta)
	else:
		_mirror_item()
	shown_recoil = shown_recoil.lerp(recoil, 1.0 - exp(-delta * 34.0))
	_place_camera(delta)
	_place_view(delta)

func _mirror_gun(delta: float) -> void:
	var b: Bot = _whose
	var a: BotArms = b.body.arms
	ammo[current] = b.rounds
	reserve[current] = b.spare
	recoil = b.recoil
	heat = b._heat
	if b.fired != _shots_seen:
		_shots_seen = b.fired
		_since_shot = 0.0
		_kick = 1.0
		_roll = rng.randf_range(-1.0, 1.0)
		_fire.light(data["class"], lerpf(1.0, 0.75, aim))
		_bolt_kick = 1.0
		_said.clear()
		_after_shot()
	_chambering = a.bolting if a.bolting >= 0.0 else 9.0
	aim = move_toward(aim, 1.0 if a._to_sights() and _swap <= 0.0 else 0.0, delta * (4.2 if data["class"] == "Sniper" else 6.5))
	if reloading <= 0.0 and b._loading > 0.0:
		_from_empty = b.rounds <= 0
	reloading = b._loading
	_shell_left = 0
	_finish = 0.0
	if reloading > 0.0:
		_reload_time = b._load_time - b._loading
		if HANDLING[current]["kind"] == "shells":
			var gone: int = int(_reload_time / shell_step())
			_first_shell = gone == 0
			if gone < a.shells:
				_shell_left = a.shells - gone
				_shell_time = _reload_time - gone * shell_step()
			else:
				_finish = _reload_time - a.shells * shell_step()
	else:
		_work_the_action()

func _mirror_item() -> void:
	var a: BotArms = _whose.body.arms
	recoil = Vector2.ZERO
	aim = 0.0
	if HANDLING[current]["kind"] == "knife":
		if a.slashing >= 0.0 and not _from_arms:
			_slash_turn = 1 - _slash_turn
			_stab = a.stabs
		_from_arms = a.slashing >= 0.0
		_slash = a.slashing if a.slashing < (STAB if _stab else SLASH) else -1.0
	elif a.throwing >= 0.0:
		_pin = a.throwing
		_throwing = a.throwing - PIN if a.throwing > PIN else -1.0
		_let_go = a.throwing >= BotArms.RELEASE
		_lob = a.low
