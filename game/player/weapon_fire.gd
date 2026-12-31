class_name WeaponFire
extends WeaponBag
## A shot: where the rounds go, whom they hit, and what the weapon does after it.

signal fired(id: String)
signal hit(part: String, down: bool)
signal impact(hit: Dictionary, dir: Vector3, loud: bool)
signal glass_hit(pane: Dictionary, dir: Vector3, loud: bool)
signal wounded(point: Vector3, dir: Vector3, head: bool)
signal helmet_hit(point: Vector3, dir: Vector3)
signal friend_in_front(who: PracticeTarget)
signal into_sea(from: Vector3, dir: Vector3)
signal tapped(point: Vector3, dir: Vector3)

## How hard a round pushes the one it brings down. Each shotgun pellet counts, but only the last one shows.
const PUSH: Dictionary = {"Rifle": 1.0, "SMG": 0.75, "Pistol": 0.75, "Shotgun": 1.7, "Sniper": 1.6}
const VIEW_SCALE: float = 0.4   # drawn small and close, so it does not poke through walls

var camera: Camera3D
var targets: Array[PracticeTarget] = []
var team: String = "reef"
var number: int = -1            # the line of the holder in the score book
var shots: int = 0
var hits: int = 0
var headshots: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pulled: bool = false
var _kick: float = 0.0
var _roll: float = 0.0
var _fire: MuzzleFire = MuzzleFire.new()
var _lit: Array[ShaderMaterial] = []                      # what the fire shines on: the weapons and the hands
var effects: Effects

## With a gun one press brings the sights up and the next one takes them down. The knife and the grenades want the button held.
## Returns true when the sights come up.
func aim_key(down: bool) -> bool:
	if not is_gun():
		want_aim = down
		return false
	if down:
		want_aim = not want_aim
	return down and want_aim

func scoped() -> bool:
	return data["class"] in ["Sniper", "Marksman rifle"] and aim > 0.92

func spread_now() -> float:
	if not is_gun():
		return 0.35
	return Ballistics.spread(data, player.stance, aim > 0.6, heat)

func look_zoom() -> float:
	return camera.fov / 60.0

## A round breaks every pane on its way and flies on.
func _through_glass(from: Vector3, dir: Vector3, far: float, loud: bool) -> void:
	var at: Vector3 = from
	for n: int in 3:
		var pane: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.glass(at, from + dir * far))
		if pane.is_empty():
			return
		glass_hit.emit(pane, dir, loud)
		at = (pane["position"] as Vector3) + dir * 0.06

func _shoot() -> void:
	var cone: float = spread_now()
	var from: Vector3 = camera.global_position
	shots += 1
	ammo[current] = int(ammo[current]) - 1
	var landed: bool = false
	var solid: int = 0
	var best_part: String = ""
	var downed: bool = false
	var helmets: Dictionary = {}   # one roll for each person and shot, not for each pellet
	var friend: PracticeTarget = null
	for i: int in int(data["pellets"]):
		var angle: float = rng.randf() * TAU
		var away: float = cone * sqrt(rng.randf())
		var dir: Vector3 = Ballistics.direction(aim_heading() + away * cos(angle), aim_elevation() + away * sin(angle))
		var q: PhysicsRayQueryParameters3D = Ray.make(from, from + dir * 120.0)
		q.exclude = [player.get_rid()]
		var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		var limit: float = from.distance_to(wall["position"]) if not wall.is_empty() else 120.0
		var struck: Array[Array] = []   # everything on the way, nearest first
		for t: PracticeTarget in targets:
			var r: Dictionary = t.trace(from, dir) if t.down < 0.0 else t.trace_down(from, dir)
			if t.down < 0.0 and not t.has_helmet and r.is_empty():
				r = t.trace_loose(from, dir)
			if not r.is_empty() and r["distance"] < limit:
				struck.append([r["distance"], t, r])
		struck.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var most: int = int(data.get("pierce_most", 1))   # how many people one round can go through
		var people: int = 0
		var stopped: bool = false
		var end: float = limit
		for s: Array in struck:
			var who: PracticeTarget = s[1]
			var found: Dictionary = s[2]
			if found["part"] in ["corpse", "helmet_off"]:
				# Lying bodies jerk, loose helmets jump away. It does not count as a hit.
				who.strike(found, dir * PUSH.get(data["class"], 1.0))
				if found["part"] == "helmet_off":
					helmet_hit.emit(found["point"], dir)
				elif solid < 3:
					who.mark(from, dir, found["point"], Vector3.ZERO, false)
					wounded.emit(found["point"], dir, false)
					solid += 1
				if most > 1:
					continue
				stopped = true
				end = s[0]
				break
			var share: float = pow(float(data.get("pierce", 1.0)), people)
			if who.team != team or data["class"] == "Sniper":
				people += 1   # of the other weapons a round goes on through a friend and keeps its power
			if who.team == team:
				# Friends jerk but are never hurt.
				friend = who
				if solid < 2:
					tapped.emit(found["point"], dir)
					who.flinch(dir, 0.55)
					solid += 1
			else:
				landed = true
				var head: bool = found["part"] == "head"
				var amount: float = Ballistics.damage(data, s[0], head) * share
				if head and who.has_helmet:
					if not helmets.has(who):
						helmets[who] = rng.randf() < float(data["helmet_stops"])
						if helmets[who]:
							helmet_hit.emit(found["point"], dir)
					if helmets[who]:
						head = false
						amount = Ballistics.damage(data, s[0], false) * share * Items.helmet_share
				if head and int(data["pellets"]) == 1:
					amount = maxf(amount, who.health)   # nothing stops a clean hit to the head
				if best_part != "head":
					best_part = "head" if head else ("helmet" if helmets.get(who, false) else found["part"])
				if solid < 3 * people and not helmets.get(who, false):
					who.mark(from, dir, found["point"], Vector3.ZERO, false)
					wounded.emit(found["point"], dir, head)
				who.blame(number, current)
				who.hurt(amount, head, dir, found["point"], PUSH.get(data["class"], 1.0) * share)
				solid += 1
				downed = downed or who.down >= 0.0
			if people >= most:
				stopped = true
				end = s[0]
				break
		_through_glass(from, dir, end, i < 2)
		if stopped:
			continue
		if not wall.is_empty():
			impact.emit(wall, dir, i < 2)
		elif dir.y < -0.004:
			into_sea.emit(from, dir)
	for who: PracticeTarget in helmets:
		who.lose_helmet(dir_now())
	if friend and not landed:
		friend_in_front.emit(friend)
	if landed:
		hits += 1
		if best_part == "head":
			headshots += 1
		hit.emit(best_part, downed)
	var step: Vector2 = Ballistics.recoil_step(data, burst)
	recoil += Vector2(step.x * rng.randf_range(0.82, 1.18), step.y * rng.randf_range(0.82, 1.18))
	heat = minf(heat + data["bloom"], data["bloom"] * 12.0)
	burst += 1
	_since_shot = 0.0
	_kick = 1.0
	_roll = rng.randf_range(-1.0, 1.0)
	_fire.light(data["class"], lerpf(1.0, 0.75, aim))   # smaller while aiming, so that the target stays in sight
	_bolt_kick = 1.0
	_chambering = 0.0
	_said.clear()
	_after_shot()
	fired.emit(current)

func _may_fire() -> bool:
	if reloading <= 0.0:
		return true
	# A tube can be fired before it is full.
	if HANDLING[current]["kind"] == "shells" and int(ammo[current]) > 0 and not _pulled:
		reloading = 0.0
		_shell_left = 0
		_finish = 0.0
		return true
	return false

## Pump and bolt after a shot, with the casing leaving at the right moment.
func _work_the_action() -> void:
	if reloading > 0.0 or _chambering > 1.4 or ammo[current] <= 0:
		return
	if current == "bulkhead" and _chambering > 0.20:
		_say("cycle", "pump", -6.0)
	elif current == "heron":
		if _chambering > 0.38:
			_say("cycle_open", "sniper_bolt_open", -7.0)
		if _chambering > 0.80:
			_say("cycle_close", "sniper_bolt_close", -7.0)
	var when: float = HANDLING[current]["eject"]
	if when > 0.0 and _chambering > when and not _said.has("case"):
		_said["case"] = true
		_eject()

func _after_shot() -> void:
	if effects == null:
		return
	var at: Vector3 = _views[current].global_transform * _vec(_meta[current]["muzzle"]) if not scoped() else camera.global_position - camera.global_basis.z * 0.9 - camera.global_basis.y * 0.08
	effects.smoke(at, -camera.global_basis.z, data["class"] in ["Sniper", "Shotgun"])
	if HANDLING[current]["eject"] == 0.0:
		_eject()

## The flash of the last shot, and its light on the weapon and the hands.
func _burn() -> void:
	var on: bool = _fire.life > 0.0 and is_gun() and not scoped()
	if not on and not _fire.visible:
		return
	var view: Node3D = _views[current]
	var at: Vector3 = view.transform * _vec(_meta[current]["muzzle"])
	_fire.place(at, (view.transform.basis * _vec(_meta[current]["forward"])).normalized(), Vector3.ZERO)   # this node sits in the eye
	_fire.visible = on
	var seen: Vector3 = at * VIEW_SCALE
	for m: ShaderMaterial in _lit:
		m.set_shader_parameter("flash", Vector4(seen.x, seen.y, seen.z, _fire.life * _fire.size * 7.0 if on else 0.0))

func _eject() -> void:
	if effects == null or scoped():
		return
	var b: Basis = camera.global_basis
	var port: Vector3 = _views[current].global_transform * _vec(_meta[current]["port"])
	effects.casing(port + b.x * 0.02, player.velocity + b.x * rng.randf_range(1.5, 2.4) + b.y * rng.randf_range(1.0, 1.9) + b.z * rng.randf_range(-0.1, 0.6), current == "bulkhead")
