class_name Weapons
extends Node3D
## Holds the owned weapons, fires them, and moves the first-person view.

signal fired(id: String)
signal hit(part: String, down: bool)
signal impact(hit: Dictionary, dir: Vector3, loud: bool)
signal glass_hit(pane: Dictionary, dir: Vector3, loud: bool)
signal wounded(point: Vector3, dir: Vector3, head: bool)
signal sound(id: String, db: float)
signal reload_ended
signal dry
signal helmet_hit(point: Vector3, dir: Vector3)
signal friend_in_front(who: PracticeTarget)
signal thrown(id: String, from: Vector3, speed: Vector3)
signal slashed(hit: Dictionary, dir: Vector3, across: Vector3, stab: bool)
signal cut(point: Vector3, dir: Vector3, across: Vector3, stab: bool, head: bool)
signal scraped(point: Vector3, dir: Vector3, across: Vector3, stab: bool)
signal into_sea(from: Vector3, dir: Vector3)
signal tapped(point: Vector3, dir: Vector3)
signal planted(site: String)
signal keyed(step: int)          # a key on the C4 was pressed; 5: it is armed
signal no_site
signal dropped(id: String, rounds: int, spare: int)

const ALL: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron", "tern", "kelp_knife", "squall", "fogbank", "whiteout", "parrot", "c4"]
## How each weapon is handled: sounds, and what the left hand has to do.
const HANDLING: Dictionary = {
	"ironhorn": {"kind": "mag", "draw": "draw_rifle", "out": "mag_out", "in": "mag_in", "bolt": "bolt", "right": true, "bolt_travel": 0.060, "kick_travel": 0.045, "eject": 0.0},
	"swiftlet": {"kind": "mag", "draw": "draw_smg", "out": "smg_mag_out", "in": "smg_mag_in", "bolt": "smg_bolt", "bolt_travel": 0.050, "kick_travel": 0.0, "eject": 0.0},
	"bulkhead": {"kind": "shells", "draw": "draw_shotgun", "bolt": "pump", "bolt_travel": 0.085, "kick_travel": 0.0, "eject": 0.30},
	"heron": {"kind": "bolt", "draw": "draw_sniper", "out": "sniper_mag_out", "in": "sniper_mag_in", "bolt_travel": 0.075, "kick_travel": 0.0, "eject": 0.52},
	"tern": {"kind": "mag", "draw": "draw_pistol", "out": "pistol_mag_out", "in": "pistol_mag_in", "bolt": "pistol_slide", "bolt_travel": 0.032, "kick_travel": 0.032, "eject": 0.0},
	"kelp_knife": {"kind": "knife", "draw": "knife_draw"},
	"squall": {"kind": "throw", "draw": "draw_pistol"},
	"fogbank": {"kind": "throw", "draw": "draw_pistol"},
	"whiteout": {"kind": "throw", "draw": "draw_pistol"},
	"parrot": {"kind": "throw", "draw": "draw_pistol"},
	"c4": {"kind": "plant", "draw": "draw_shotgun"},
}
const SLASH: float = 0.52       # seconds for one cut
const STAB: float = 0.62        # seconds for a stab, before the arm rests
const PIN: float = 0.62         # seconds to pull the pin
const THROW: float = 0.50       # seconds for the arm to follow through
const DRAW: float = 0.46
const INSPECT: float = 3.6      # seconds to look at both sides of what is in the hands
const GRIP: Vector3 = Vector3(0.10, -0.19, -0.37)
const PISTOL_AT: Vector3 = Vector3(0.100, -0.012, -0.055)   # the pistol from the hip: to the right, up, back
const PISTOL_TURN: Vector2 = Vector2(0.10, 0.15)           # and how far it is lifted and turned to the left
## How far the weapon turns while the magazine is changed: up, sideways, around its barrel.
const RELOAD_TILT: Dictionary = {"ironhorn": Vector3(0.24, -0.26, 0.34), "swiftlet": Vector3(0.26, -0.30, 0.36), "heron": Vector3(0.24, -0.26, 0.38), "tern": Vector3(0.34, -0.16, 0.30)}
const RELOAD_SHIFT: Dictionary = {"ironhorn": Vector3(-0.03, 0.075, -0.05), "swiftlet": Vector3(-0.03, 0.085, -0.05), "heron": Vector3(-0.03, 0.07, -0.05), "tern": Vector3(-0.03, 0.075, -0.02)}
const HANDS_OF: Dictionary = {"kelp_knife": "knife", "squall": "grenade", "fogbank": "smoke", "whiteout": "flash", "parrot": "decoy", "c4": "charge"}
const BELT: Vector3 = Vector3(-0.14, -0.34, 0.16)    # where the left hand fetches magazines and shells, seen from the gun
const POUCH: Vector3 = Vector3(-0.15, -0.20, 0.09)   # shells come from higher up, so they can be seen
const AWAY: Vector3 = Vector3(-0.22, -0.40, 0.20)    # the left hand when it has nothing to do
## How hard a round pushes the one it brings down. Each shotgun pellet counts, but only the last one shows.
const PUSH: Dictionary = {"Rifle": 1.0, "SMG": 0.75, "Pistol": 0.75, "Shotgun": 1.7, "Sniper": 1.6}
const VIEW_SCALE: float = 0.4   # drawn small and close, so it does not poke through walls

var player: Player
var apart: bool = false          # the camera is not in the head now: the player is down
var camera: Camera3D
var targets: Array[PracticeTarget] = []
var current: String = "ironhorn"
var data: Dictionary = {}
var ammo: Dictionary = {}       # rounds in the weapon, or grenades in hand
var reserve: Dictionary = {}    # rounds carried besides
var carried: Array[String] = []
var team: String = "reef"
var number: int = -1            # the line of the holder in the score book
var locked: bool = false        # no shooting while the inventory is open
var _slash: float = -1.0
var _slash_done: bool = false
var _slash_turn: int = 0
var _stab: bool = false
var _rest: float = 0.0          # seconds until the knife can be used again
var shake: Vector3 = Vector3.ZERO   # an explosion near by: pitch, turn and roll of the view
var site_here: Callable = func() -> String: return ""   # the place for the C4 where the player stands, if any
var charge_free: Callable = func() -> bool: return true   # false while the C4 lies on the floor
var _plant: float = 0.0         # seconds of work on the C4 so far; it runs back when the player lets go
var _planting: bool = false
var _give_up: float = 0.0        # 1: just given up, 0: both hands are back
var _from_place: Transform3D = Transform3D.IDENTITY
var _from_left: ViewHands.Pose
var _from_right: ViewHands.Pose
var charge_place: Callable = func() -> Transform3D: return Transform3D.IDENTITY   # where the case will stand in the world
var _floor_at: Transform3D = Transform3D.IDENTITY
var _floor_known: bool = false
var stoop: float = 0.0           # how far the player bends over the case
var _keys_down: int = 0
var code: String = "0000"        # what is typed this time
var _display: MeshInstance3D = MeshInstance3D.new()
var _displayed: String = ""
var _asked: bool = false
var _press: float = 0.0         # how far the trigger finger is pulled
var _calm_shift: Vector3 = Vector3.ZERO
var _calm_tilt: Vector3 = Vector3.ZERO
var _pin: float = -1.0
var _throwing: float = -1.0
var _let_go: bool = false
var _lob: bool = false
var trigger: bool = false
var want_aim: bool = false
var shots: int = 0
var hits: int = 0
var headshots: int = 0
var reloading: float = 0.0
var aim: float = 0.0
var recoil: Vector2 = Vector2.ZERO
var shown_recoil: Vector2 = Vector2.ZERO
var heat: float = 0.0
var burst: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _since_shot: float = 9.0
var _pulled: bool = false
var _swap: float = 0.0
var _kick: float = 0.0
var _roll: float = 0.0
var _sway: Vector2 = Vector2.ZERO
var _views: Dictionary = {}
var _meta: Dictionary = {}
var _fire: MuzzleFire = MuzzleFire.new()
var _lit: Array[ShaderMaterial] = []                      # what the fire shines on: the weapons and the hands
var _clock: float = 0.0
var effects: Effects
var _parts: Dictionary = {}
var hands: ViewHands = ViewHands.new()
var _place: Transform3D = Transform3D.IDENTITY
var _left_now: ViewHands.Pose
var _right_now: ViewHands.Pose
var _said: Dictionary = {}
var _bolt_kick: float = 0.0
var inspecting: float = -1.0    # seconds since the look began, or below zero
var _shell_time: float = 0.0
var _shell_left: int = 0
var _finish: float = 0.0
var _chambering: float = 9.0
var _last_slot: String = "swiftlet"
var _reload_time: float = 0.0
var _first_shell: bool = true
var _from_empty: bool = false

func _ready() -> void:
	rng.randomize()
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/viewmodels.json"))
	for id: String in ALL:
		var file: String = Items.VIEW[id]
		var holder: Node3D = Node3D.new()
		var model: Node3D = (load("res://assets/view_%s.glb" % file) as PackedScene).instantiate()
		model.rotation.y = PI
		var mat: ShaderMaterial = look_of("view_" + file, 0.12)
		_lit.append(mat)
		_parts[id] = {}
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
			_parts[id][String(m.name)] = m
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(model)
		holder.visible = false
		add_child(holder)
		_views[id] = holder
		_meta[id] = _meta[file]
		if _meta[id].has("screen"):
			_display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(_display)
			_show_code("----")
		if _meta[id].has("lens"):
			holder.add_child(_lens(_meta[id]))
	add_child(hands)
	var arms: ShaderMaterial = look_of("hands", 0.0)
	arms.set_shader_parameter("colour_map", load(People.sleeves(People.mine)))
	hands.setup(arms)
	_lit.append(arms)
	scale = Vector3.ONE * VIEW_SCALE
	add_child(_fire)
	refill(ALL.slice(0, 5))
	carried = Loadout.carried() if not Loadout.chosen.is_empty() else ALL.slice(0, 5)
	select(current)

static func look_of(file: String, metal: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/view.gdshader")
	for key: String in ["colour", "surface", "normal"]:
		m.set_shader_parameter(key + "_map", load("res://assets/%s_%s.png" % [file, key]))
	m.set_shader_parameter("metal", metal)
	return m

## For the graphics check: the arms or the weapon can be left out of the picture.
var arms_drawn: bool = true
var gun_drawn: bool = true

## Glass in the rear end of a scope.
func _lens(meta: Dictionary) -> MeshInstance3D:
	var disc: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * float(meta["lens_radius"]) * 2.0
	disc.mesh = quad
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = load("res://shaders/lens.gdshader")
	glass.set_shader_parameter("sky_map", load("res://assets/sky.jpg"))
	disc.material_override = glass
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back: Vector3 = -_vec(meta["forward"]).normalized()
	var side: Vector3 = _vec(meta["up"]).cross(back).normalized()
	disc.transform = Transform3D(Basis(side, back.cross(side), back), _vec(meta["lens"]))
	return disc

## A new life: full magazines, all spare rounds, one grenade and one utility item.
func equip(ids: Array[String]) -> void:
	carried = ids.duplicate()
	refill(ids)
	_let_everything_go()
	select(ids[0], true)
	_last_slot = ids[1]

func refill(ids: Array) -> void:
	for id: String in ids:
		var w: Dictionary = Items.weapon(id)
		ammo[id] = int(w["magazine"]) if Items.is_gun(w) else (1 if id != "c4" or charge_free.call() else 0)
		reserve[id] = int(w["reserve"]) if Items.is_gun(w) else 0

func is_gun() -> bool:
	return Items.is_gun(data)

func _let_everything_go() -> void:
	_slash = -1.0
	_stab = false
	_pin = -1.0
	_throwing = -1.0
	_let_go = false
	_stop_planting()
	_plant = 0.0

## Main weapon 0, secondary weapon 1. Only these two and the C4 can be dropped.
static func slot_of(id: String) -> int:
	return {"Main": 0, "Second": 1}.get(Items.weapon(id).get("slot", ""), -1)

## Lets go of the gun in the hands. The slot stays empty until another gun is picked up.
func drop() -> bool:
	var bomb: bool = current == "c4" and has("c4")
	if not (is_gun() or bomb) or locked or not carried.has(current):
		return false
	var id: String = current
	if not bomb:   # its place in the bag stays, for when it is taken again
		carried[slot_of(id)] = ""
	dropped.emit(id, int(ammo[id]), int(reserve[id]))
	ammo[id] = 0
	reserve[id] = 0
	reloading = 0.0
	# The next best thing in the bag: the other gun, else the knife.
	for other: String in carried:
		if other != id and has(other):
			select(other)
			break
	return true

func can_take(id: String) -> bool:
	return slot_of(id) >= 0 and slot_of(id) < carried.size()

## Picks a gun up. A gun that is already in that slot is put down in exchange.
func take(id: String, rounds: int, spare: int) -> void:
	var slot: int = slot_of(id)
	var old: String = carried[slot]
	if not old.is_empty():
		dropped.emit(old, int(ammo[old]), int(reserve[old]))
		ammo[old] = 0
		reserve[old] = 0
	carried[slot] = id
	ammo[id] = rounds
	reserve[id] = spare
	if _pin < 0.0 and _throwing < 0.0:   # taken into the hands, unless a grenade is being thrown
		select(id, true)

func has(id: String) -> bool:
	if id.is_empty():
		return false
	return HANDLING[id]["kind"] not in ["throw", "plant"] or int(ammo.get(id, 0)) > 0

func select(id: String, again: bool = false) -> void:
	if (id == current and not data.is_empty() and not again) or not has(id):
		return
	_let_everything_go()
	(_views[current] as Node3D).visible = false
	if current != id:
		_last_slot = current
	current = id
	_said.clear()
	_shell_left = 0
	_finish = 0.0
	_chambering = 9.0
	_bolt_kick = 0.0
	data = Items.weapon(id)
	(_views[id] as Node3D).visible = true
	reloading = 0.0
	_swap = DRAW
	recoil = Vector2.ZERO
	heat = 0.0
	burst = 0
	_since_shot = 9.0
	if player:
		player.speed_factor = data["move_speed"]

## Turns what is in the hands to one side and to the other. Anything else that the hands have to do ends it at once.
func inspect() -> void:
	if inspecting < 0.0 and not _busy():
		inspecting = 0.0
		sound.emit(draw_sound(), -17.0)

func _busy() -> bool:
	return trigger or want_aim or locked or apart or reloading > 0.0 or _swap > 0.0 or aim > 0.05 or _slash >= 0.0 or _pin >= 0.0 or _throwing >= 0.0 or _since_shot < 0.25 or (_chambering < 1.4 and current in ["heron", "bulkhead"])

func _look_over(delta: float) -> void:
	if inspecting < 0.0:
		return
	var before: float = inspecting
	inspecting += delta
	if _busy() or inspecting >= INSPECT:
		inspecting = -1.0
	elif before < 1.55 and inspecting >= 1.55:
		sound.emit(draw_sound(), -19.0)   # the grip changes

func draw_sound() -> String:
	return HANDLING[current]["draw"]

func previous() -> void:
	var order: Array[String] = [_last_slot]
	order.append_array(carried)
	for id: String in order:
		if id != current and carried.has(id) and has(id):
			select(id)
			return

func reload() -> void:
	if not is_gun() or reloading > 0.0 or ammo[current] >= int(data["magazine"]) or _swap > 0.0 or _since_shot < 0.12 or reserve[current] <= 0:
		return
	_said.clear()
	_reload_time = 0.0
	_first_shell = true
	_from_empty = ammo[current] <= 0
	reloading = data["reload"]
	if HANDLING[current]["kind"] == "shells":
		_shell_left = mini(int(data["magazine"]) - int(ammo[current]), int(reserve[current]))
		_finish = 0.0
		_shell_time = 0.0
		reloading = shell_step() * _shell_left + 0.95

## Loading shells takes the time in the data for a full tube.
func shell_step() -> float:
	return (float(data["reload"]) + 0.6) / float(data["magazine"]) * 0.86

## Progress from 0 to 1, for the bar on screen.
func reload_progress() -> float:
	if reloading <= 0.0:
		return 0.0
	if HANDLING[current]["kind"] == "shells":
		return float(ammo[current]) / float(data["magazine"])
	return 1.0 - reloading / float(data["reload"])

func scoped() -> bool:
	return data["class"] in ["Sniper", "Marksman rifle"] and aim > 0.92

func spread_now() -> float:
	if not is_gun():
		return 0.35
	return Ballistics.spread(data, player.stance, aim > 0.6, heat)

func look_zoom() -> float:
	return camera.fov / 60.0

func _process(delta: float) -> void:
	_clock += delta
	_since_shot += delta
	_swap = maxf(0.0, _swap - delta)
	_chambering += delta
	_look_over(delta)
	if not is_gun():
		_hand_item(delta)
		_place_camera(delta)
		_place_view(delta)
		return
	if reloading > 0.0:
		_reload_step(delta)
	elif ammo[current] <= 0 and reserve[current] > 0 and _swap <= 0.0 and _since_shot > 0.32:
		reload()   # an empty weapon reloads itself
	_work_the_action()
	aim = move_toward(aim, 1.0 if want_aim and reloading <= 0.0 and _swap <= 0.0 else 0.0, delta * (4.2 if data["class"] == "Sniper" else 6.5))
	player.aiming = aim > 0.4
	var gap: float = 60.0 / data["rpm"]
	if trigger and not locked and _swap <= 0.0 and _may_fire() and _since_shot >= gap and (Items.is_automatic(data) or not _pulled):
		if ammo[current] > 0:
			_shoot()
		elif not _pulled:
			dry.emit()
		_pulled = true
	if not trigger:
		_pulled = false
	# A slow action settles while the next round is loaded, so its next shot is true again.
	if _since_shot > minf(gap, Ballistics.SETTLE_DELAY):
		var settle: float = exp(-float(data["recovery"]) * delta)
		recoil *= settle
		heat *= exp(-float(data["recovery"]) * delta * 1.4)
	if _since_shot > gap + 0.24:
		burst = 0
	shown_recoil = shown_recoil.lerp(recoil, 1.0 - exp(-delta * 34.0))
	_place_camera(delta)
	_place_view(delta)

func aim_heading() -> float:
	return player.heading + shown_recoil.x

func aim_elevation() -> float:
	return clampf(player.elevation + shown_recoil.y, -89.0, 89.0)

func _place_camera(delta: float) -> void:
	if apart:
		return
	# Whoever sets the C4 bends over it, and straightens up again without haste.
	var bow: float = Planting.stoop(_plant / float(data["plant"])) if _planting else 0.0
	stoop = lerpf(stoop, bow, 1.0 - exp(-delta * (16.0 if _planting else 6.5)))
	if stoop < 0.001:
		stoop = 0.0
	var about: Basis = Basis(Vector3.UP, -deg_to_rad(aim_heading()))
	var look: float = lerpf(aim_elevation(), lerpf(-8.0, -41.0, sqrt(stoop)), 0.92 * smoothstep(0.0, 0.55, stoop))
	camera.global_position = player.global_position + Vector3.UP * (player.eye - 0.20 * stoop) - about.z * 0.12 * stoop
	camera.global_basis = about * Basis(Vector3.RIGHT, deg_to_rad(look)) * Basis.from_euler(shake)
	var closest: float = 13.0 if data["class"] == "Sniper" else 44.0
	camera.fov = lerpf(60.0, closest, smoothstep(0.0, 1.0, aim))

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
			people += 1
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

func dir_now() -> Vector3:
	return Ballistics.direction(aim_heading(), aim_elevation())

# ---------- knife and grenades ----------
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
			thrown.emit(current, camera.global_position - camera.global_basis.z * 0.25 + camera.global_basis.x * 0.12, -b.z * (14.0 if not _lob else 7.0) + player.velocity * 0.6)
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

func _stop_planting() -> void:
	if _planting and int(ammo.get("c4", 0)) > 0:
		# Given up: from wherever the hands are now, straight back to the sides of the case.
		_show_code("----")
		_give_up = 1.0
		_plant = 0.0
		_from_place = (_views["c4"] as Node3D).transform
		_from_left = _left_now
		_from_right = _right_now
	_planting = false
	_keys_down = 0
	if player:
		player.kneeling = false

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

func _show_code(text: String) -> void:
	if text == _displayed:
		return
	_displayed = text
	var m: Dictionary = _meta["c4"]
	_display.mesh = Charge.display(text, _vec(m["screen"]), _vec(m["screen_right"]), _vec(m["screen_up"]))

## The same display on the case that lies on the floor.
func lying_code(text: String = code) -> ArrayMesh:
	var m: Dictionary = _meta["c4"]
	var half: Basis = Basis(Vector3.UP, PI)
	var turn: Basis = Basis.looking_at(half * _vec(m["forward"]), half * _vec(m["up"])).inverse()
	var middle: Vector3 = (_parts["c4"]["body"] as MeshInstance3D).get_aabb().get_center()
	return Charge.display(text, turn * (half * _vec(m["screen"]) - middle), turn * half * _vec(m["screen_right"]), turn * half * _vec(m["screen_up"]))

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

func _say(key: String, id: String, db: float = -6.0) -> void:
	if not _said.has(key):
		_said[key] = true
		sound.emit(id, db)

func _reload_step(delta: float) -> void:
	var h: Dictionary = HANDLING[current]
	_reload_time += delta
	if h["kind"] == "shells":
		if _shell_left > 0:
			_shell_time += delta
			var step: float = shell_step()
			if _shell_time > step * 0.62 and not _said.has("in"):
				_say("in", "shell", -7.0)
				ammo[current] = int(ammo[current]) + 1
				reserve[current] = int(reserve[current]) - 1
			if _shell_time >= step:
				_shell_time -= step
				_shell_left -= 1
				_first_shell = false
				_said.erase("in")
		else:
			_finish += delta
			if _finish > 0.30:
				_say("pump", "pump", -5.0)
		reloading = shell_step() * _shell_left - _shell_time + 0.95 - _finish
		if _shell_left <= 0 and _finish >= 0.95:
			reloading = 0.0
			reload_ended.emit()
		return
	reloading -= delta
	var t: float = 1.0 - reloading / float(data["reload"])
	if t > 0.13:
		_say("out", h["out"])
	if t > 0.53:
		_say("in", h["in"], -5.0)
	if t > 0.60 and not _said.has("filled"):
		_said["filled"] = true
		var take: int = mini(int(data["magazine"]) - int(ammo[current]), int(reserve[current]))
		ammo[current] = int(ammo[current]) + take
		reserve[current] = int(reserve[current]) - take
	if h["kind"] == "bolt":
		if t > 0.77:
			_say("open", "sniper_bolt_open")
		if t > 0.89:
			_say("close", "sniper_bolt_close")
	elif t > 0.755:
		_say("bolt", h["bolt"], -5.0)
	if reloading <= 0.0:
		reload_ended.emit()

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

func muzzle_place() -> Vector3:
	return _views[current].global_transform * _vec(_meta[current]["muzzle"])

func _eject() -> void:
	if effects == null or scoped():
		return
	var b: Basis = camera.global_basis
	var port: Vector3 = _views[current].global_transform * _vec(_meta[current]["port"])
	effects.casing(port + b.x * 0.02, player.velocity + b.x * rng.randf_range(1.5, 2.4) + b.y * rng.randf_range(1.0, 1.9) + b.z * rng.randf_range(-0.1, 0.6), current == "bulkhead")

# ---------- first-person movement ----------
func _place_view(delta: float) -> void:
	var heavy: bool = data["class"] in ["Sniper", "Shotgun"]
	_kick *= exp(-delta * (6.5 if heavy else 14.0))
	_bolt_kick = maxf(0.0, _bolt_kick - delta * 13.0)
	_fire.fade(delta)
	var view: Node3D = _views[current]
	view.visible = not scoped() and gun_drawn
	var turn: Quaternion = Quaternion(_vec(_meta[current]["forward"]).normalized(), Vector3.FORWARD)
	var sight: Vector3 = turn * _vec(_meta[current]["sight"])
	var k: float = smoothstep(0.0, 1.0, aim)
	var hip: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.012, 0.0))
	var ads: Transform3D = Transform3D(Basis(turn), Vector3(-sight.x, -sight.y, -0.11 if current == "tern" else 0.05))   # a pistol is held out
	var place: Transform3D = hip.interpolate_with(ads, k)
	var flat: float = Vector2(player.velocity.x, player.velocity.z).length()
	var bob: float = (0.0 if player.stance == "air" else flat / Player.RUN) * lerpf(1.0, 0.12, k)
	# The weapon dips once for each footstep that is heard.
	var phase: float = player.stride_phase * PI
	place.origin += Vector3(cos(phase) * 0.007, -absf(cos(phase)) * 0.010, 0.0) * bob
	place.origin += Vector3(sin(_clock * 1.1) * 0.0012, sin(_clock * 1.7) * 0.0015, 0.0) * (1.0 - k)
	_sway = _sway.lerp(Vector2(player.turn_rate.x, player.turn_rate.y).limit_length(1.0), 1.0 - exp(-delta * 9.0))
	place.origin += Vector3(-_sway.x * 0.010, _sway.y * 0.008, 0.0) * (1.0 - k * 0.8)
	if current == "tern":
		# Low on the right and turned towards the crosshair, so that the hands leave the middle of the picture open.
		var aside: Basis = Basis(Vector3.UP, PISTOL_TURN.y * (1.0 - k)) * Basis(Vector3.RIGHT, PISTOL_TURN.x * (1.0 - k))
		place.origin += PISTOL_AT * (1.0 - k) + place.basis * (GRIP - aside * GRIP)
		place.basis = place.basis * aside
	hands.visible = not scoped() and arms_drawn
	hands.tuck = 1.0 if HANDLING[current]["kind"] == "knife" else (k * 3.0 if heavy else k)
	hands.aim = k
	hands.under = 1.0 if current == "tern" else 0.0
	var line: float = hands.under * (1.0 - k)   # while aiming the arms drop away under the hands, or they would fill the picture
	hands.straight["r"] = line
	hands.straight["l"] = lerpf(hands.straight["l"], line if reloading <= 0.0 else 0.0, 1.0 - exp(-delta * 12.0))   # it has work to do while reloading
	var bolt: float = _bolt_kick * float(HANDLING[current].get("kick_travel", 0.0))
	var lift: float = 0.0
	var tilt: Vector3 = Vector3.ZERO
	var shift: Vector3 = Vector3.ZERO
	var travel: float = HANDLING[current].get("bolt_travel", 0.0)
	var grips: Dictionary = hands.grips[HANDS_OF.get(current, current)]
	var mag: Transform3D = Transform3D.IDENTITY
	var mag_seen: bool = current != "bulkhead"
	var left: Array = [[0.0, "fore"]]      # keys: time, grip, offset, part it follows, way around
	var right: Array = [[0.0, "hold"]]
	var t: float = 0.0
	var loose: float = 0.0                  # how far the right hand has let go
	var setting: float = -1.0               # how far the C4 is set
	var down: Vector3 = -_vec(_meta[current]["up"]).normalized()
	var ahead: Vector3 = -_back()
	if not is_gun():
		left = [[0.0, "ring" if grips.has("ring") else "", AWAY]]
		var act: Array = _item_pose()
		shift = act[0]
		tilt = act[1]
		if HANDLING[current]["kind"] == "plant":
			# The left hand keeps the case; one finger of the right hand types, and only that finger goes down.
			left = [[0.0, "fore"]]
			setting = _plant / float(data["plant"])
			hands.straight["r"] = lerpf(0.6, 1.0, Planting.typing(setting))   # forearm, wrist and back of the hand in one line
			hands.straight["l"] = 0.6
		if HANDLING[current]["kind"] == "throw":
			_parts[current]["body"].visible = not _let_go
			mag_seen = _pin < PIN * 0.56 and not _let_go
			loose = smoothstep(0.09, 0.16, _throwing) if _throwing >= 0.0 else 0.0
			if _pin >= 0.0 and _throwing < 0.0 and _pin < PIN * 1.25:
				t = _pin / PIN
				var pulled: Vector3 = Vector3(-0.075, 0.012, 0.018)
				left = [[0.0, "ring", AWAY], [0.40, "ring", Vector3.ZERO, "", Vector3(-0.03, -0.03, 0.05)], [0.52, "ring"], [0.70, "ring", pulled], [1.25, "ring", AWAY]]
				if t > 0.52:
					mag = Transform3D(Basis.IDENTITY, _path(t, [[0.52, Vector3.ZERO], [0.70, pulled], [1.25, AWAY]]))
					mag_seen = true
	elif reloading > 0.0 and HANDLING[current]["kind"] == "shells":
		# The gun lifts its muzzle and turns its belly to the left; the hand brings shells from below, one by one, and the thumb pushes each
		# into the tube. It lies straight again before the hand is back on the pump, or the arm would have to come from above.
		var up: float = smoothstep(0.0, 0.30, _reload_time) if _finish <= 0.0 else 1.0 - smoothstep(0.0, 0.26, _finish)
		tilt = Vector3(0.46, -0.10, 0.62) * up
		shift = Vector3(-0.050, 0.085, -0.075) * up
		var low: Vector3 = down * 0.030 - ahead * 0.030
		var pushed: Vector3 = -down * 0.030 + ahead * 0.030
		if _shell_left > 0:
			t = _shell_time / shell_step()
			left = [[0.0, "fore"] if _first_shell else [0.0, "shell", pushed], [0.30, "shell", POUCH, "", Vector3(-0.03, -0.03, 0.02)], [0.36, "shell", POUCH], [0.52, "shell", low, "", Vector3(-0.02, -0.02, 0.0)], [0.60, "shell"], [0.72, "shell", pushed], [0.80, "shell", pushed], [1.0, "shell", pushed]]
			mag = Transform3D(Basis.IDENTITY, _path(t, [[0.0, POUCH], [0.36, POUCH], [0.52, low], [0.60, Vector3.ZERO], [0.72, pushed], [0.80, pushed + ahead * 0.055]]))
			mag_seen = t > 0.30 and t < 0.80
			shift += -down * 0.006 * _there_and_back(t, 0.58, 0.70, 0.74, 0.88)
		else:
			t = _finish
			left = [[0.0, "shell", pushed], [0.26, "fore", Vector3.ZERO, "bolt", Vector3(-0.04, -0.03, 0.0)], [1.0, "fore", Vector3.ZERO, "bolt"]]
			bolt = travel * _there_and_back(_finish, 0.30, 0.44, 0.50, 0.64)
			tilt += Vector3(0.05, 0.0, 0.04) * _there_and_back(_finish, 0.28, 0.42, 0.50, 0.72)
	elif reloading > 0.0:
		t = 1.0 - reloading / float(data["reload"])
		var held: float = smoothstep(0.0, 0.11, t) * (1.0 - smoothstep(0.86, 1.0, t))
		var well: float = held * (1.0 - smoothstep(0.62, 0.74, t))
		var rest: float = held - well
		tilt = RELOAD_TILT[current] * well + Vector3(0.09, -0.06, -0.16) * rest
		shift = RELOAD_SHIFT[current] * well + Vector3(-0.03, 0.035, -0.02) * rest
		mag = _magazine(t, down, ahead)
		mag_seen = t < 0.33 or t > 0.36
		var around: Vector3 = Vector3(-0.055, -0.045, 0.02)
		var pull: float = _there_and_back(t, 0.76, 0.82, 0.835, 0.85)
		var home: Vector3 = _back() * travel
		match HANDLING[current]["kind"]:
			"bolt":
				left = [[0.0, "fore"], [0.11, "mag", Vector3.ZERO, "mag", around], [0.60, "mag", Vector3.ZERO, "mag"], [0.73, "fore", Vector3.ZERO, "", around]]
				lift = _there_and_back(t, 0.755, 0.79, 0.91, 0.94)
				bolt = travel * _there_and_back(t, 0.79, 0.84, 0.86, 0.91)
				right = [[0.0, "hold"], [0.655, "hold"], [0.75, "bolt", Vector3.ZERO, "bolt", Vector3(0.05, 0.03, 0.03)], [0.94, "bolt", Vector3.ZERO, "bolt"], [1.0, "hold", Vector3.ZERO, "", Vector3(0.05, 0.01, 0.03)]]
			_:
				if current == "ironhorn":
					# The left hand goes back to the wood while the right hand pulls the handle and lets it fly.
					left = [[0.0, "fore"], [0.11, "mag", Vector3.ZERO, "mag", around], [0.60, "mag", Vector3.ZERO, "mag"], [0.72, "fore", Vector3.ZERO, "", around]]
					bolt = travel * pull
					right = [[0.0, "hold"], [0.655, "hold"], [0.75, "handle", Vector3.ZERO, "bolt", Vector3(0.05, 0.02, 0.0)], [0.83, "handle", Vector3.ZERO, "bolt"], [0.831, "handle", home], [0.98, "hold", Vector3.ZERO, "", Vector3(0.05, 0.0, 0.02)]]
				elif current == "swiftlet":
					left = [[0.0, "fore"], [0.11, "mag", Vector3.ZERO, "mag", around], [0.60, "mag", Vector3.ZERO, "mag"], [0.735, "handle", Vector3.ZERO, "bolt", Vector3(-0.07, 0.0, 0.02)], [0.83, "handle", Vector3.ZERO, "bolt"], [0.831, "handle", home], [0.97, "fore", Vector3.ZERO, "", around]]
					bolt = travel * pull
				else:
					# The left hand leaves the bottom of the grip, the empty magazine drops out by itself, and a full one comes from the belt.
					var reach: Vector3 = AWAY * 0.9
					left = [[0.0, "fore"], [0.10, "fore", down * 0.075 - ahead * 0.02], [0.24, "mag", reach], [0.36, "mag", Vector3.ZERO, "mag"], [0.60, "mag", Vector3.ZERO, "mag"], [0.735, "slide", Vector3.ZERO, "bolt", Vector3(-0.07, 0.03, 0.02)], [0.83, "slide", Vector3.ZERO, "bolt"], [0.831, "slide", home], [0.98, "fore", Vector3.ZERO, "", Vector3(-0.06, -0.05, 0.02)]]
					bolt = travel * (pull if not _from_empty else (1.0 if t < 0.835 else 1.0 - smoothstep(0.835, 0.85, t)))
		if t > 0.545 and t < 0.62:
			shift += -down * 0.010 * sin((t - 0.545) / 0.075 * PI)
		shift += _back() * 0.010 * pull
	else:
		if current == "bulkhead":
			left = [[0.0, "fore", Vector3.ZERO, "bolt"]]
		if ammo[current] > 0 and _chambering < 1.4:
			t = _chambering
			if current == "bulkhead":
				bolt = travel * _there_and_back(_chambering, 0.20, 0.33, 0.38, 0.54)
				tilt = Vector3(0.05, 0, 0.05) * _there_and_back(_chambering, 0.16, 0.30, 0.42, 0.62) * (1.0 - k * 0.6)
			elif current == "heron":
				lift = _there_and_back(_chambering, 0.36, 0.46, 0.92, 1.02)
				bolt = travel * _there_and_back(_chambering, 0.46, 0.60, 0.76, 0.92)
				right = [[0.0, "hold"], [0.12, "hold"], [0.35, "bolt", Vector3.ZERO, "bolt", Vector3(0.05, 0.03, 0.03)], [1.03, "bolt", Vector3.ZERO, "bolt"], [1.30, "hold", Vector3.ZERO, "", Vector3(0.05, 0.01, 0.03)]]
				tilt = Vector3(0.02, 0.0, -0.08) * _there_and_back(_chambering, 0.20, 0.42, 0.95, 1.20)
		if current == "tern" and ammo[current] <= 0:
			bolt = travel
	# The bolt turns in its bed, so its handle swings up. Every part gets its whole place anew, so nothing is ever left behind in the air.
	var axis: Vector3 = _vec(_meta[current]["axis"])
	var swing: Basis = Basis(_back(), 0.96 * lift)
	var bolt_at: Transform3D = Transform3D(swing, axis - swing * axis + _back() * bolt)
	if _parts[current].has("mag"):
		_put_part("mag", mag)
		(_parts[current]["mag"] as MeshInstance3D).visible = mag_seen
	if _parts[current].has("bolt"):
		_put_part("bolt", bolt_at)
	if inspecting >= 0.0:
		var seen: Array = _inspect_pose()
		shift += seen[0]
		tilt += seen[1]
	var calm: float = 1.0 - exp(-delta * 26.0)
	_calm_shift = _calm_shift.lerp(shift, calm)
	_calm_tilt = _calm_tilt.lerp(tilt, calm)
	shift = _calm_shift
	tilt = _calm_tilt
	# Drawing: up from below, with a turn of the wrist.
	var draw: float = smoothstep(0.0, DRAW, _swap)
	place.origin += Vector3(0.05, -0.36, 0.06) * draw
	tilt += Vector3(-0.55, 0.0, -0.45) * draw
	var power: float = (2.1 if heavy else 1.0) * lerpf(1.0, 0.45, k)
	place.origin += Vector3(0.0, 0.004, 0.026) * _kick * power + shift
	# Turns around the grip, so the right hand stays where it is.
	var twist: Basis = Basis(Vector3.RIGHT, 0.030 * _kick * power + tilt.x) * Basis(Vector3.UP, tilt.y) * Basis(Vector3.BACK, 0.022 * _kick * _roll * power - tilt.z)
	var pivot: Vector3 = GRIP if is_gun() else _vec(_meta[current]["middle"])
	place.origin += place.basis * (pivot - twist * pivot)
	place.basis = place.basis * twist
	if setting > Planting.PUT_FROM:
		var down_to: float = Planting.put(setting)
		place = place.interpolate_with(_floor_seen(), down_to)
	elif _give_up > 0.0 and current == "c4":
		place = _from_place.interpolate_with(place, Planting.soft(1.0, 0.0, _give_up))
	view.transform = place
	_burn()
	# The turned bolt takes the hand along by its knob; the wrist only follows a little.
	var hold_at: Transform3D = bolt_at
	if lift > 0.0:
		var knob: Vector3 = _vec(_meta[current]["bolt"])
		var some: Basis = Basis(_back(), 0.34 * lift)
		hold_at = Transform3D(some, bolt_at * knob - some * knob)
	var followed: Dictionary = {"": Transform3D.IDENTITY, "mag": mag, "bolt": hold_at}
	# The finger pulls the trigger, and lies still while the hand is busy elsewhere.
	var pulling: float = 1.0 if is_gun() and ((trigger and reloading <= 0.0 and _swap <= 0.0 and not locked and Items.is_automatic(data)) or _since_shot < 0.07) else 0.0
	_press = lerpf(_press, pulling, 1.0 - exp(-delta * (60.0 if pulling > 0.0 else 22.0)))
	_right_now = hands.squeezed(_hand_at(right, t, grips, followed), _press)
	if loose > 0.0:
		_right_now = hands.opened(_right_now, loose * 0.8)
	if setting >= 0.0:
		_right_now = _typing_hand(setting, grips)
	hands.put("r", _off_case(_right_now, setting, Vector3(0.10, -0.16, 0.30)).moved(place))
	if left[0][1] == "":
		left = [[0.0, "ring", AWAY]]
		grips = hands.grips["grenade"]
	_left_now = _hand_at(left, t, grips, followed)
	if setting >= 0.0 and _give_up > 0.0:
		var back: float = Planting.soft(1.0, 0.0, _give_up)
		_right_now = hands.blend(_from_right, _right_now, back, Vector3.ZERO, 0.0)
		_left_now = hands.blend(_from_left, _left_now, back, Vector3.ZERO, 0.0)
		hands.put("r", _right_now.moved(place))
	# A free left hand hangs beside the view and does not move with the other one.
	var free: bool = left.size() == 1 and left[0].size() > 2 and left[0][2] == AWAY
	hands.put("l", _off_case(_left_now, setting, Vector3(-0.10, -0.16, 0.30)).moved(hip if free else place))

## The case stands on the floor: the fingers open, and the hands come back to the body.
func _off_case(hand: ViewHands.Pose, s: float, to: Vector3) -> ViewHands.Pose:
	if s <= Planting.PUT:
		return hand
	var k: float = Planting.let_go(s)
	var p: ViewHands.Pose = hands.opened(hand, minf(1.0, k * 2.0) * 0.7)
	p.at.origin += to * k * k + Vector3(signf(to.x) * 0.03, 0.0, 0.0) * minf(1.0, k * 2.5)
	return p

## The right hand while the C4 is set: from the side of the case over to the keys, along them, back, and off.
func _typing_hand(s: float, grips: Dictionary) -> ViewHands.Pose:
	var m: Dictionary = _meta["c4"]
	var at: Vector3 = Planting.finger(s, code)
	var key: Vector3 = _vec(m["screen_right"]) * at.x * Planting.STEP.x + _vec(m["screen_up"]) * at.y * Planting.STEP.y + _vec(m["up"]) * at.z
	var typed: ViewHands.Pose = (grips["press"] as ViewHands.Pose).moved(Transform3D(Basis.IDENTITY, key))
	return hands.blend(grips["hold"], typed, Planting.typing(s), Vector3(0.022, 0.030, 0.012), 0.35)

## Which grip a hand has at this moment, on its way from one key to the next.
func _hand_at(keys: Array, t: float, grips: Dictionary, followed: Dictionary) -> ViewHands.Pose:
	var last: int = keys.size() - 1
	for i: int in last:
		if t < float(keys[i + 1][0]):
			var a: ViewHands.Pose = _key(keys[i], grips, followed)
			if t <= float(keys[i][0]):
				return a
			var b: ViewHands.Pose = _key(keys[i + 1], grips, followed)
			var s: float = smoothstep(float(keys[i][0]), float(keys[i + 1][0]), t)
			return hands.blend(a, b, s, keys[i + 1][4] if keys[i + 1].size() > 4 else Vector3.ZERO, 0.0 if keys[i][1] == keys[i + 1][1] else 1.0)
	return _key(keys[last], grips, followed)

func _key(key: Array, grips: Dictionary, followed: Dictionary) -> ViewHands.Pose:
	var by: Transform3D = followed[key[3]] if key.size() > 3 else Transform3D.IDENTITY
	if key.size() > 2:
		by.origin += key[2]
	return (grips[key[1]] as ViewHands.Pose).moved(by)

## The magazine while it is changed: out, down to the belt, and a full one back in.
func _magazine(t: float, down: Vector3, ahead: Vector3) -> Transform3D:
	var pivot: Vector3 = _vec(_meta[current]["mag"])
	var out: Vector3 = down * 0.13
	var turn: float = 0.0
	var at: Vector3
	var side: float = 0.0
	if current == "ironhorn":
		# This one rocks: its front edge is the hinge.
		pivot += ahead * 0.045 - down * 0.02
		out = down * 0.12 + ahead * 0.05
		turn = 0.42 * _there_and_back(t, 0.15, 0.20, 0.50, 0.565)
	if current == "tern":
		at = _path(t, [[0.0, Vector3.ZERO], [0.11, Vector3.ZERO], [0.17, down * 0.16], [0.26, down * 0.75], [0.33, down * 0.9]]) if t < 0.345 else _path(t, [[0.345, BELT * 0.9], [0.36, BELT * 0.9], [0.48, down * 0.125], [0.565, Vector3.ZERO]])
		if t >= 0.345:
			side = 0.5 * (1.0 - smoothstep(0.36, 0.47, t))
	else:
		at = _path(t, [[0.0, Vector3.ZERO], [0.15 if current != "ironhorn" else 0.18, Vector3.ZERO], [0.22, out], [0.31, BELT], [0.38, BELT], [0.49, out], [0.565, Vector3.ZERO]])
		side = 0.45 * _there_and_back(t, 0.21, 0.31, 0.38, 0.48)
	var b: Basis = Basis(ahead.cross(-down).normalized(), turn) * Basis(ahead, side)
	return Transform3D(b, pivot - b * pivot + at)

## Where a knife or a grenade is held at this moment: shift and tilt.
func _item_pose() -> Array:
	var breath: Vector3 = Vector3(sin(_clock * 1.3) * 0.0015, sin(_clock * 1.9) * 0.0022, 0.0)
	if HANDLING[current]["kind"] == "knife":
		var at: Vector3 = Vector3(-0.020, 0.030, 0.0)      # a fist low on the right, the blade up and across
		var turn: Vector3 = Vector3(0.85, 0.40, -0.10)
		if _slash < 0.0:
			return [at + breath, turn + Vector3(sin(_clock * 1.9 + 0.6) * 0.008, sin(_clock * 1.3) * 0.010, 0.0)]
		var s: float = _slash / (STAB if _stab else SLASH)
		if _stab:
			# Back to the hip with the point forward, straight out, held for a moment, and home.
			return [_path(s, [[0.0, at], [0.20, Vector3(0.030, 0.015, 0.075)], [0.36, Vector3(-0.115, 0.075, -0.225)], [0.46, Vector3(-0.118, 0.077, -0.235)], [0.74, Vector3(-0.030, 0.015, -0.03)], [1.0, at]]),
				_path(s, [[0.0, turn], [0.20, Vector3(0.30, 0.22, -0.10)], [0.36, Vector3(0.12, 0.45, 0.30)], [0.46, Vector3(0.10, 0.45, 0.31)], [0.74, Vector3(0.45, 0.34, 0.0)], [1.0, turn]])]
		if _slash_turn == 0:
			# From right to left.
			return [_path(s, [[0.0, at], [0.22, Vector3(0.065, 0.055, 0.010)], [0.42, Vector3(-0.115, 0.050, -0.150)], [0.56, Vector3(-0.250, 0.0, -0.080)], [0.80, Vector3(-0.10, -0.03, 0.0)], [1.0, at]]),
				_path(s, [[0.0, turn], [0.22, Vector3(0.75, -0.35, -0.35)], [0.42, Vector3(0.10, 0.50, 0.30)], [0.56, Vector3(0.10, 1.10, 0.55)], [0.80, Vector3(0.45, 0.80, 0.20)], [1.0, turn]])]
		# And back from left to right, higher to lower.
		return [_path(s, [[0.0, at], [0.22, Vector3(-0.200, 0.080, -0.030)], [0.42, Vector3(-0.060, 0.060, -0.150)], [0.56, Vector3(0.080, 0.005, -0.070)], [0.80, Vector3(0.020, 0.0, 0.0)], [1.0, at]]),
			_path(s, [[0.0, turn], [0.22, Vector3(0.55, 1.15, 0.30)], [0.42, Vector3(0.10, 0.40, -0.10)], [0.56, Vector3(0.20, -0.40, -0.40)], [0.80, Vector3(0.60, 0.05, -0.20)], [1.0, turn]])]
	if HANDLING[current]["kind"] == "plant":
		var held: Vector3 = Vector3(0.010, 0.030, -0.045)
		var s: float = _plant / float(data["plant"])
		var near: float = Planting.soft(0.0, 0.20, s)
		return [breath + held.lerp(Vector3(-0.005, 0.066, -0.020), near), Vector3(lerpf(-0.10, 0.06, near), 0.0, 0.0)]
	var low: float = -0.75 if _lob else 1.0
	var cocked: Vector3 = Vector3(0.045, 0.085 * low, 0.095)
	var turned: Vector3 = Vector3(0.55 * low, -0.15, -0.10)
	if _throwing >= 0.0:
		var s: float = _throwing / THROW
		return [_path(s, [[0.0, cocked], [0.08, cocked + Vector3(0.0, 0.008 * low, 0.018)], [0.28, Vector3(-0.070, 0.090, -0.200)], [0.50, Vector3(-0.140, -0.120, -0.140)], [1.0, Vector3(-0.06, -0.42, 0.02)]]),
			_path(s, [[0.0, turned], [0.08, turned * 1.12], [0.28, Vector3(-0.70, 0.15, 0.05)], [0.50, Vector3(-1.10, 0.30, 0.10)], [1.0, Vector3(-0.90, 0.20, 0.0)]])]
	if _pin >= 0.0:
		var s: float = minf(1.6, _pin / PIN)
		# Both hands meet in the middle, pull apart, and the throwing arm goes back.
		return [breath * 0.5 + _path(s, [[0.0, Vector3.ZERO], [0.40, Vector3(-0.055, 0.035, 0.010)], [0.52, Vector3(-0.055, 0.035, 0.010)], [0.72, Vector3(-0.020, 0.030, 0.020)], [1.45, cocked]]),
			_path(s, [[0.0, Vector3.ZERO], [0.40, Vector3(0.05, 0.16, 0.10)], [0.52, Vector3(0.05, 0.16, 0.10)], [0.72, Vector3(0.08, 0.02, -0.06)], [1.45, turned]])]
	return [breath, Vector3.ZERO]

## First the left side with the muzzle to the right, then over to the other side.
func _inspect_pose() -> Array:
	var s: float = inspecting
	var near: Vector3 = Vector3(-0.055, 0.070, -0.070)
	var left_side: Vector3 = Vector3(0.10, -0.88, 0.30)
	var right_side: Vector3 = Vector3(0.22, 0.78, -0.62)
	match HANDLING[current]["kind"]:
		"knife":
			near = Vector3(-0.060, 0.045, -0.040)
			left_side = Vector3(0.10, -0.95, 0.25)
			right_side = Vector3(0.05, 0.75, -1.30)
		"plant":
			near = Vector3(0.010, 0.050, -0.080)
			left_side = Vector3(0.10, -0.70, 0.12)
			right_side = Vector3(0.45, 0.70, -0.12)
		"throw":
			near = Vector3(-0.050, 0.055, 0.010)
			left_side = Vector3(0.15, -0.80, 0.20)
			right_side = Vector3(0.10, 0.85, -0.45)
	var slow: Vector3 = Vector3(0.03, 0.10, 0.05)   # it never stands quite still
	return [_path(s, [[0.0, Vector3.ZERO], [0.50, near], [1.45, near * 1.06], [2.00, near + Vector3(0.015, 0.010, 0.0)], [3.00, near * 1.04], [INSPECT, Vector3.ZERO]]),
		_path(s, [[0.0, Vector3.ZERO], [0.50, left_side], [1.45, left_side + slow], [2.05, right_side], [3.00, right_side - slow], [INSPECT, Vector3.ZERO]])]

## Models face backwards in the file, so a camera-space place is turned around first.
func _put_part(part: String, at: Transform3D) -> void:
	var half: Basis = ViewHands.HALF
	(_parts[current][part] as Node3D).transform = Transform3D(half * at.basis * half, half * at.origin)

func _back() -> Vector3:
	return -_vec(_meta[current]["forward"]).normalized()

func _there_and_back(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))

## A smooth line through the keys. The speed never jumps, and between two keys it never goes past either of them.
func _path(t: float, keys: Array) -> Vector3:
	var last: int = keys.size() - 1
	if t <= keys[0][0]:
		return keys[0][1]
	for i: int in last:
		if t > keys[i + 1][0]:
			continue
		var a: Vector3 = keys[i][1]
		var b: Vector3 = keys[i + 1][1]
		var wide: float = keys[i + 1][0] - keys[i][0]
		var now: Vector3 = (b - a) / wide
		var before: Vector3 = (a - (keys[i - 1][1] as Vector3)) / (keys[i][0] - keys[i - 1][0]) if i > 0 else Vector3.ZERO
		var after: Vector3 = ((keys[i + 2][1] as Vector3) - b) / (keys[i + 2][0] - keys[i + 1][0]) if i + 2 <= last else Vector3.ZERO
		var m0: Vector3 = Vector3(_even(before.x, now.x), _even(before.y, now.y), _even(before.z, now.z)) * wide
		var m1: Vector3 = Vector3(_even(now.x, after.x), _even(now.y, after.y), _even(now.z, after.z)) * wide
		var s: float = (t - keys[i][0]) / wide
		var s2: float = s * s
		var s3: float = s2 * s
		return a * (2.0 * s3 - 3.0 * s2 + 1.0) + m0 * (s3 - 2.0 * s2 + s) + b * (3.0 * s2 - 2.0 * s3) + m1 * (s3 - s2)
	return keys[last][1]

func _even(a: float, b: float) -> float:
	return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0

static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func show_all(on: bool) -> void:
	for id: String in _views:
		(_views[id] as Node3D).visible = on or id == current

func parts_of(id: String) -> Dictionary:
	return _parts[id]

func lying_shape(id: String) -> ArrayMesh:
	return Pickup.shape_of(id, _parts[id], _vec(_meta[id]["forward"]), _vec(_meta[id]["up"]))

## The model of an item in the hand, for the copy that flies away.
func item_look(id: String) -> MeshInstance3D:
	return _parts[id]["body"]
