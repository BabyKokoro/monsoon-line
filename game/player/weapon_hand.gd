class_name WeaponHand
extends WeaponFire
## The things that do not shoot: the knife, the grenades and the C4.

signal thrown(id: String, from: Vector3, speed: Vector3)
signal slashed(hit: Dictionary, dir: Vector3, across: Vector3, stab: bool)
signal cut(point: Vector3, dir: Vector3, across: Vector3, stab: bool, head: bool)
signal scraped(point: Vector3, dir: Vector3, across: Vector3, stab: bool)
signal planted(site: String)
signal keyed(step: int)          # a key on the C4 was pressed; 5: it is armed
signal no_site

const SLASH: float = 0.52       # seconds for one cut
const STAB: float = 0.62        # seconds for a stab, before the arm rests
const PIN: float = 0.62         # seconds to pull the pin
const THROW: float = 0.50       # seconds for the arm to follow through

var _slash_done: bool = false
var _slash_turn: int = 0
var _rest: float = 0.0          # seconds until the knife can be used again
var site_here: Callable = func() -> String: return ""   # the place for the C4 where the player stands, if any
var charge_place: Callable = func() -> Transform3D: return Transform3D.IDENTITY   # where the case will stand in the world
var _floor_at: Transform3D = Transform3D.IDENTITY
var _floor_known: bool = false
var _asked: bool = false
var _lob: bool = false

func _hand_item(delta: float) -> void:
	aim = move_toward(aim, 0.0, delta * 6.0)
	player.aiming = false
	_since_shot += 0.0
	recoil *= exp(-8.0 * delta)
	shown_recoil = shown_recoil.lerp(recoil, 1.0 - exp(-delta * 34.0))
	_rest = maxf(0.0, _rest - delta)
	if HANDLING[current]["kind"] == "knife":
		if _slash < 0.0:
			if (trigger or want_aim) and not locked and _swap <= 0.0 and _rest <= 0.0:
				_slash = 0.0
				_slash_done = false
				# Left button cuts from side to side, right button stabs straight ahead.
				_stab = want_aim and not trigger
				if _stab:
					_rest = float(data.get("stab_delay", 1.0))
				else:
					_slash_turn = 1 - _slash_turn
				sound.emit("knife_stab" if _stab else "knife_swing", -9.0)
		else:
			_slash += delta
			if _slash > (0.20 if _stab else 0.17) and not _slash_done:
				_slash_done = true
				_cut()
			if _slash > (STAB if _stab else SLASH):
				_slash = -1.0
		return
	if HANDLING[current]["kind"] == "plant":
		_work_on_charge(delta)
		return
	if _throwing >= 0.0:
		_throwing += delta
		if _throwing > 0.11 and not _let_go:
			_let_go = true
			ammo[current] = int(ammo[current]) - 1
			var b: Basis = Basis(Vector3.UP, -deg_to_rad(player.heading)) * Basis(Vector3.RIGHT, deg_to_rad(player.elevation + (9.0 if not _lob else 14.0)))
			sound.emit("throw", -10.0)
			thrown.emit(current, camera.global_position - camera.global_basis.z * 0.25 + camera.global_basis.x * 0.12, -b.z * Items.rule("throw" if not _lob else "lob") + player.velocity * 0.6)
		if _throwing > THROW:
			previous()
			sound.emit(draw_sound(), -9.0)
		return
	if locked or _swap > 0.0 or int(ammo[current]) <= 0:
		return
	if _pin < 0.0:
		if trigger or want_aim:
			_pin = 0.0
			_lob = want_aim and not trigger
			_said.erase("pin")
	else:
		_pin += delta
		if _pin > PIN * 0.48:
			_say("pin", "pin", -9.0)
		if _pin > PIN and not trigger and not want_aim:
			_throwing = 0.0

## The fire button held down on one of the two places: kneel, four keys, and the case goes to the floor. Letting go gives it up.
func _work_on_charge(delta: float) -> void:
	var needs: float = data["plant"]
	_give_up = maxf(0.0, _give_up - delta / Planting.GIVE_UP)
	if not trigger:
		_asked = false
	if trigger and not locked and _swap <= 0.0 and _give_up <= 0.0 and int(ammo[current]) > 0 and not (site_here.call() as String).is_empty():
		if not _planting:
			code = "%04d" % rng.randi_range(0, 9999)
			_plant = 0.0
			_floor_known = false
		_planting = true
		player.kneeling = true
		_plant += delta
		var step: int = 0
		for at: float in Planting.KEYS:
			step += 1 if _plant > at * needs else 0
		if step > _keys_down:
			keyed.emit(step)
		_keys_down = maxi(_keys_down, step)
		if _plant > Planting.PUT * needs and _plant - delta <= Planting.PUT * needs:
			sound.emit("c4_down", -9.0)
		_show_code(code.left(mini(_keys_down, 4)).rpad(4, "-"))
		if _plant >= needs:
			var site: String = site_here.call()
			ammo[current] = 0
			_stop_planting()
			_plant = 0.0
			planted.emit(site)
			_show_code("----")
			previous()
		return
	if trigger and not _asked and not locked and _swap <= 0.0 and _give_up <= 0.0:
		_asked = true
		no_site.emit()
	_stop_planting()

## Where the case will stand, seen from the eyes. It is asked once, when the case leaves the knee.
func _floor_seen() -> Transform3D:
	if not _floor_known:
		_floor_known = true
		_floor_at = charge_place.call()
	var mesh: ArrayMesh = lying_shape("c4")
	var half: Basis = Basis(Vector3.UP, PI)
	var turn: Basis = Basis.looking_at(half * _vec(_meta["c4"]["forward"]), half * _vec(_meta["c4"]["up"])).inverse()
	var middle: Vector3 = (_parts["c4"]["body"] as MeshInstance3D).get_aabb().get_center()
	var lies: Transform3D = Transform3D(turn * half, Vector3(0.0, Charge.LIFT - mesh.get_aabb().position.y, 0.0) - turn * middle)
	return camera.global_transform.affine_inverse() * _floor_at * lies

## 0 to 1 while the C4 is being set.
func plant_progress() -> float:
	return _plant / float(data["plant"]) if _planting else 0.0

## The way the edge moves, seen from the camera: a stab leaves an upright slit.
func _edge_way() -> Vector3:
	var b: Basis = camera.global_basis
	if _stab:
		return (b.y * 0.95 + b.x * 0.30).normalized()
	return (b.x * (-1.0 if _slash_turn == 0 else 1.0) - b.y * (0.16 if _slash_turn == 0 else 0.38)).normalized()

## A cut reaches the nearest person in front, or marks the wall.
func _cut() -> void:
	var from: Vector3 = camera.global_position
	var dir: Vector3 = dir_now()
	var across: Vector3 = _edge_way()
	var reach: float = data["reach"]
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.touch(from, from + dir * reach))
	var best: PracticeTarget = null
	var close: float = reach + 0.25
	for t: PracticeTarget in targets:
		if t.down >= 0.0 or t.safe > 0.0:
			continue
		var to: Vector3 = t.global_position + Vector3.UP * 1.2 - from
		var level: Vector3 = Vector3(to.x, 0, to.z)
		var gap: float = level.length() - 0.25
		if gap < close and absf(to.y) < 1.4 and level.normalized().dot(Vector3(dir.x, 0, dir.z).normalized()) > 0.80 and get_world_3d().direct_space_state.intersect_ray(Ray.make(from, t.global_position + Vector3.UP * 1.2)).is_empty():
			close = gap
			best = t
	shots += 1
	if best:
		var aimed: Dictionary = best.trace(from, dir)
		var at: Vector3 = aimed["point"] if not aimed.is_empty() else from + dir * from.distance_to(best.global_position + Vector3.UP * 1.25)
		if best.team == team:
			tapped.emit(at, dir)
			best.flinch(dir, 0.5)
			friend_in_front.emit(best)
			return
		hits += 1
		var head: bool = not aimed.is_empty() and aimed["part"] == "head" and float(aimed["distance"]) < reach + 0.35
		if head and best.has_helmet:
			# Steel takes all of it. A first cut scratches the helmet; a second one, or a stab, takes it off the head.
			scraped.emit(at, dir, across, _stab)
			best.flinch(dir, 0.9 if _stab else 0.6)
			if not _stab:
				best.scratch_helmet(from, dir, at, across)
			if _stab or best.dents >= 2:
				best.lose_helmet(dir)
			hit.emit("helmet", false)
			return
		var behind: bool = best.global_basis.z.dot(Vector3(dir.x, 0, dir.z).normalized()) > 0.45
		var amount: float = data["stab_behind" if behind else "stab"] if _stab else data["from_behind" if behind else "damage"]
		if head:
			amount = maxf(amount, best.health)   # a bare head never survives
			headshots += 1
		best.mark(from, dir, at, across * (0.5 if _stab else 1.0), true)
		cut.emit(at - dir * 0.05, dir, across, _stab, head)
		best.blame(number, current)
		best.hurt(amount, head, dir, at, 0.8 if _stab else 0.55)
		hit.emit("head" if head else "body", best.down >= 0.0)
		return
	# Bodies on the ground and loose helmets can be hit as well.
	var far: float = reach + 0.35 if wall.is_empty() else from.distance_to(wall["position"])
	for t: PracticeTarget in targets:
		var lying: Dictionary = t.trace_down(from, dir) if t.down >= 0.0 else t.trace_loose(from, dir)
		if not lying.is_empty() and float(lying["distance"]) < far:
			if lying["part"] == "helmet_off":
				scraped.emit(lying["point"], dir, across, _stab)
			else:
				t.mark(from, dir, lying["point"], across * (0.5 if _stab else 1.0), true)
				cut.emit(lying["point"], dir, across, _stab, lying.get("head", false))
			t.strike(lying, dir * 0.6)
			return
	if not wall.is_empty():
		slashed.emit(wall, dir, across, _stab)
