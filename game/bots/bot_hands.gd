class_name BotHands
extends BotAim
## What a fighter has in his hands: which gun he takes, when he loads it, when he changes to the pistol or the knife.

const DRAW: float = 0.46         # seconds to change what is in the hands, as for the player
const SECOND: String = "tern"
const KNIFE: String = "kelp_knife"
const SLASH: float = 0.52
const STAB: float = 0.62

var grenades: Array[String] = []
var _slash: float = -1.0         # seconds since the knife began to move
var _slash_done: bool = false
var _stab: bool = false
var _rest: float = 0.0
var _gun: Pickup = null          # the gun on the ground it is on its way to
var _took: bool = false          # one better gun in a life is enough
var _load_time: float = 1.0
var _shells_in: int = 0          # of those that he is putting in one by one
var _asked_at: Vector3 = Vector3.INF
var _in_open: bool = false

func _arm() -> void:
	main = _choose_main()
	bag = {KNIFE: [0, 0]}
	for id: String in [main, SECOND]:
		bag[id] = [int(Items.weapon(id)["magazine"]), int(Items.weapon(id)["reserve"])]
	if body.weapon_id != main or body.arms.id != main:   # whoever fell in the middle of a quick shot still has the pistol in his hands
		body.hold(main)
	data = Items.weapon(main)
	rounds = bag[main][0]
	spare = bag[main][1]
	_loading = 0.0
	_drawing = 0.0
	_slash = -1.0
	_gun = null
	_took = false
	_open_until = -1.0
	grenades = []
	# The same as the player has: one M67 and one other thing. The bold ones like to dazzle, the careful ones to hide. Whoever has a shotgun takes
	# what gets him near.
	grenades.append("squall")
	var dice: float = rng.randf() + 0.35 * (0.5 - float(temper["care"]))
	if Items.weapon(main)["class"] == "Shotgun":
		grenades.append("whiteout" if dice < 0.52 else "fogbank")
	else:
		grenades.append("fogbank" if dice < 0.38 else ("parrot" if dice < 0.52 else "whiteout"))

## Can he be seen from many sides here? Asked anew only after a step or two.
func _exposed() -> bool:
	if _asked_at.distance_to(body.global_position) > 1.2:
		_asked_at = body.global_position
		var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
		var free: int = 0
		for i: int in 8:
			free += 1 if space.intersect_ray(Ray.make(eyes(), eyes() + Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 12.0)).is_empty() else 0
		_in_open = free >= 3
	return _in_open

func _needs_load(share: float) -> bool:
	return has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * share and spare > 0

## Nobody loads standing in the open: first into a corner that few ways lead to, out of sight of everybody he knows of, or at least behind
## something. Returns true when he is on his way to such a place. Otherwise he loads now, and his feet go on.
func _load_safely(danger: Vector3) -> bool:
	if _exposed() and _clock - _covers_asked > 1.0:
		var near_by: bool = danger.is_finite() and _far_to(danger) < 32.0
		if _go_to_den(13.0 if near_by else 8.0) or (near_by and _go_behind(danger, 0.0)):
			return true
	_reload()
	return false

func _reload() -> void:
	if not has_gun() or _loading > 0.0 or _drawing > 0.0 or rounds >= int(data["magazine"]) or spare <= 0:
		return
	_burst = 0
	_load_time = float(data["reload"])
	body.arms.shells = 0
	if Weapons.HANDLING[body.weapon_id]["kind"] == "shells":
		body.arms.shells = mini(int(data["magazine"]) - rounds, spare)
		_shells_in = 0
		_load_time = _shell_step() * body.arms.shells + 0.95
	_loading = _load_time
	squad.scene.ears.bot_loads(body)
	squad.noise(body.global_position, Items.rule("hear_reload"), body.number, body.team, "reload")

## Seconds for one shell, as for the player.
func _shell_step() -> float:
	return (float(data["reload"]) + 0.6) / float(data["magazine"]) * 0.86

## A tube can be fired before it is full: whoever needs the gun now lets go of the next shell.
var cuts: int = 0                # how often, for the tests
func _cut_short() -> void:
	if _loading > 0.0 and body.arms.shells > 0 and rounds > 0:
		_loading = 0.0
		body.arms.loading = -1.0
		cuts += 1

func _load(delta: float) -> void:
	if _loading <= 0.0:
		body.arms.loading = -1.0
		return
	_loading -= delta
	if body.arms.shells > 0:
		while _shells_in < body.arms.shells and _load_time - _loading >= _shell_step() * (_shells_in + 1):
			_shells_in += 1
			rounds += 1
			spare -= 1
	body.arms.loading = clampf(1.0 - _loading / _load_time, 0.0, 1.0)
	if _loading <= 0.0:
		var more: int = mini(int(data["magazine"]) - rounds, spare)
		rounds += more
		spare -= more
		body.arms.loading = -1.0

## Q Q: the pistol comes up for a blink and the big gun is back, ready to fire. Only the hands do it, the gun stays the same.
func _flick() -> void:
	if _swapped_at < 0.0:
		if body.arms.id != body.weapon_id:
			body.arms.take(body.weapon_id)   # what he fires is always what he holds
		return
	var t: float = _clock - _swapped_at
	if not has_gun() or body.weapon_id != main or _loading > 0.0:
		t = 9.0
	if t > 0.24:
		_swapped_at = -1.0
		if body.arms.id != body.weapon_id:
			body.arms.take(body.weapon_id)
	elif t > 0.05 and body.arms.id == main:
		body.arms.take(SECOND)
		body.arms.aim = 0.0
		squad.scene.ears.bot_draws(body)

func _switch(id: String) -> void:
	if id == body.weapon_id or _drawing > 0.0:
		return
	bag[body.weapon_id] = [rounds, spare]
	_loading = 0.0
	_burst = 0
	_slash = -1.0
	recoil = Vector2.ZERO
	_heat = 0.0
	_swapped_at = -1.0
	_fast = false
	body.arms.loading = -1.0
	body.hold(id)
	data = Items.weapon(id)
	rounds = bag[id][0]
	spare = bag[id][1]
	_drawing = DRAW
	body.arms.aim = 0.0
	squad.scene.ears.bot_draws(body)

func _back_to_main() -> void:
	var second: Array = left_in(SECOND)
	if left_in(main)[0] + left_in(main)[1] > 0:
		_switch(main)
	else:
		_switch(SECOND if second[0] + second[1] > 0 else KNIFE)   # nobody walks about with an empty rifle

## With an enemy in sight: is this the right thing to hold? Returns true when the knife decides about the feet.
func _choose_weapon(m: Dictionary, far: float) -> bool:
	if _drawing > 0.0:
		return false
	var second: Array = left_in(SECOND)
	if body.weapon_id == main:
		# An empty magazine and somebody near: the pistol is quicker than a new one.
		if rounds <= 0 and far < 24.0 and second[0] > 0 and (_loading <= 0.0 or _loading > _load_time * 0.35):
			_switch(SECOND)
		elif _is("Sniper") and far < 9.0 and second[0] > 0 and _loading <= 0.0 and (_since_shot < 1.3 or _on_target > 0.7):
			_switch(SECOND)      # the bolt is too slow for this, and so is the scope with somebody who runs
		elif _is("Sniper") and far < 5.0 and second[0] > 0 and _loading <= 0.0:
			_switch(SECOND)
		elif _is("Shotgun") and far > 14.5 and far < 34.0 and second[0] > 0 and _loading <= 0.0 and _pressed() and rng.randf() < 0.25 + 0.65 * wits():
			_switch(SECOND)      # too far for shot, not too far for a pistol
		elif rounds + spare <= 0:
			_switch(SECOND if second[0] + second[1] > 0 else KNIFE)
		elif _behind(far) and not body.frozen and _since < 0.3 and rng.randf() < 0.85 - near() * 0.02:
			_switch(KNIFE)   # they have not noticed anything
	elif body.weapon_id == SECOND:
		if rounds <= 0:
			if far < 2.6 and not body.frozen:
				_switch(KNIFE)
			elif left_in(main)[0] > 0:
				_switch(main)
			elif second[1] <= 0 and left_in(main)[1] <= 0:
				_switch(KNIFE)
		elif Items.weapon(main)["class"] == "Sniper" and far > 13.0 and left_in(main)[0] > 0:
			_switch(main)
		elif Items.weapon(main)["class"] == "Shotgun" and far < 7.0 and left_in(main)[0] > 0 and _since_shot > 0.35:
			_switch(main)
	if body.weapon_id != KNIFE:
		return false
	# With the knife there is only one way: to them. Unless they are too far and there is something to shoot with.
	if (far > 8.5 or (far > 3.0 and not _behind(far))) and left_in(main)[0] + left_in(main)[1] + second[0] > 0:
		_switch(main if left_in(main)[0] > 0 or second[0] <= 0 else SECOND)
		return false
	crouched = false
	_pace = Player.RUN
	_way = PackedVector3Array([m["at"]]) if squad.nav.free_way(body.global_position, m["at"]) else squad.nav.way(body.global_position, m["at"])
	_step = 0
	if far < 1.15:
		_way = []   # near enough: not past them
	return true

## Under fire, and nowhere to go from here: only then is the pistol of a shotgun better than his feet.
func _pressed() -> bool:
	return body.frozen or craft() <= 0.0 or (_clock - _hurt_at < 2.0 and _clock - _covered_at > 2.0 and _clock - _covers_asked < 1.5)

func _behind(far: float) -> bool:
	var to: Vector3 = ((known[_target]["at"] as Vector3) - body.global_position) * Vector3(1, 0, 1)
	return far < 8.0 and squad.faces(_target).dot(to.normalized()) > 0.6

func _cut(delta: float) -> void:
	if _slash >= 0.0:
		_slash += delta
		body.arms.slashing = _slash
		if _slash > (0.20 if _stab else 0.17) and not _slash_done:
			_slash_done = true
			squad.cut(self, _stab)
		if _slash > (STAB if _stab else SLASH):
			_slash = -1.0
			body.arms.slashing = -1.0
		return
	if not body.fights or not squad.awake or _drawing > 0.0 or _rest > 0.0 or blind > 0.0 or not sees(_target) or squad.is_safe(_target):
		return
	var far: float = Vector2(squad.feet(_target).x - body.global_position.x, squad.feet(_target).z - body.global_position.z).length()
	if far < float(data["reach"]) + 0.15 and _off_target() < 0.6:
		_slash = 0.0
		_slash_done = false
		_stab = _behind(far) or rng.randf() < 0.3
		_rest = float(data["stab_delay"]) if _stab else 0.0
		body.arms.stabs = _stab

## A gun on the ground, seen on the way: worth it when nothing is left to shoot, or when it is the kind this one likes.
func _wants_gun() -> bool:
	if body.frozen:
		return false
	if doing == Doing.TAKE:
		if not is_instance_valid(_gun) or not squad.scene.drops.guns_on_ground().has(_gun) or _since > 6.0:
			_gun = null
			_do(Doing.MOVE, 0.0)
			return false
		if Vector2(_gun.global_position.x - body.global_position.x, _gun.global_position.z - body.global_position.z).length() < 0.9:
			_take_gun()
		elif _way.is_empty():
			_walk_to(_gun.global_position)
		return doing == Doing.TAKE
	var empty: bool = left_in(main)[0] + left_in(main)[1] <= 0
	if not empty and (_took or _spot.is_finite() or not fixed.is_empty()):
		return false
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for p: Pickup in squad.scene.drops.guns_on_ground():
		var far: float = p.global_position.distance_to(body.global_position)
		if not p.resting or far > 12.0 or absf(p.global_position.y - body.global_position.y) > 0.6 or p.ammo + p.reserve <= 0 or p.id == SECOND or p.id == main or not (empty or worth(p.id) > worth(main) + 0.30):
			continue
		if not space.intersect_ray(Ray.make(eyes(), p.global_position + Vector3.UP * 0.25)).is_empty():
			continue
		_gun = p
		_do(Doing.TAKE, 6.0)
		_pace = Player.RUN
		crouched = false
		body.arms.want_aim = false
		_walk_to(p.global_position)
		return true
	return false

func _take_gun() -> void:
	var old: String = main
	var left: Array = left_in(old)
	bag.erase(old)
	squad.scene.drops.bot_takes(body, _gun, old, left[0], left[1])
	main = _gun.id
	bag[main] = [_gun.ammo, _gun.reserve]
	_gun = null
	_took = true
	if body.weapon_id == old:
		bag[old] = [0, 0]
	if body.weapon_id == main:
		rounds = bag[main][0]
		spare = bag[main][1]
	else:
		_drawing = 0.0
		_loading = 0.0
		var kept: Dictionary = {main: bag[main], SECOND: left_in(SECOND)}
		_switch(main)
		bag = {KNIFE: [0, 0], SECOND: kept[SECOND], main: kept[main]}
	_do(Doing.MOVE, 0.0)
