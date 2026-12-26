class_name Weapons
extends Node3D
## Holds the owned weapons, fires them, and moves the first-person view.

signal fired(id: String)
signal hit(part: String, down: bool)
signal impact(hit: Dictionary, dir: Vector3, loud: bool)
signal wounded(point: Vector3, dir: Vector3, head: bool)
signal sound(id: String, db: float)
signal reload_ended
signal dry
signal helmet_hit(point: Vector3, dir: Vector3)
signal friend_in_front(who: PracticeTarget)
signal thrown(id: String, from: Vector3, speed: Vector3)
signal slashed(hit: Dictionary, dir: Vector3)
signal dropped(id: String, rounds: int, spare: int)

const ALL: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron", "tern", "kelp_knife", "squall", "fogbank", "whiteout", "parrot"]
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
}
const SLASH: float = 0.52       # seconds for one cut
const STAB: float = 0.62        # seconds for a stab, before the arm rests
const PIN: float = 0.62         # seconds to pull the pin
const THROW: float = 0.50       # seconds for the arm to follow through
const DRAW: float = 0.46
const GRIP: Vector3 = Vector3(0.10, -0.19, -0.37)
const ELBOW: Vector3 = Vector3(0.33, -0.42, -0.08)   # a knife or a grenade swings from here, so the sleeve never leaves the frame
## How far the weapon turns while the magazine is changed: up, sideways, around its barrel.
const RELOAD_TILT: Dictionary = {"ironhorn": Vector3(0.30, -0.38, 0.42), "swiftlet": Vector3(0.30, -0.38, 0.42), "heron": Vector3(0.28, -0.34, 0.45), "tern": Vector3(0.45, -0.30, 0.35)}
const RELOAD_SHIFT: Dictionary = {"ironhorn": Vector3(-0.03, 0.09, -0.06), "swiftlet": Vector3(-0.03, 0.09, -0.06), "heron": Vector3(-0.03, 0.08, -0.06), "tern": Vector3(-0.02, 0.09, 0.0)}
## The right hand leaves the grip to the side first, then takes the bolt or the charging handle.
const BESIDE: Vector3 = Vector3(0.080, 0.022, 0.030)
const KNOB: Vector3 = Vector3(0.072, 0.078, 0.036)
const KNOB_UP: Vector3 = Vector3(0.006, 0.066, 0.0)
const HANDLE: Vector3 = Vector3(0.050, 0.078, -0.115)
const GRAB: Dictionary = {"ironhorn": 0.085, "swiftlet": 0.10, "heron": 0.03, "tern": 0.03}
## How hard a round pushes the one it brings down. Each shotgun pellet counts, but only the last one shows.
const PUSH: Dictionary = {"Rifle": 1.0, "SMG": 0.75, "Pistol": 0.75, "Shotgun": 1.7, "Sniper": 1.6}
const VIEW_SCALE: float = 0.4   # drawn small and close, so it does not poke through walls

var player: Player
var camera: Camera3D
var targets: Array[PracticeTarget] = []
var current: String = "ironhorn"
var data: Dictionary = {}
var ammo: Dictionary = {}       # rounds in the weapon, or grenades in hand
var reserve: Dictionary = {}    # rounds carried besides
var carried: Array[String] = []
var team: String = "reef"
var locked: bool = false        # no shooting while the inventory is open
var _slash: float = -1.0
var _slash_done: bool = false
var _slash_turn: int = 0
var _stab: bool = false
var _rest: float = 0.0          # seconds until the knife can be used again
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
var _flash: float = 0.0
var _sway: Vector2 = Vector2.ZERO
var _views: Dictionary = {}
var _meta: Dictionary = {}
var _flash_mesh: MeshInstance3D = MeshInstance3D.new()
var _flash_material: StandardMaterial3D = StandardMaterial3D.new()
var _clock: float = 0.0
var effects: Effects
var _parts: Dictionary = {}
var _said: Dictionary = {}
var _bolt_kick: float = 0.0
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
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.albedo_texture = load("res://assets/view_%s_colour.png" % file)
		_parts[id] = {}
		var surface: Texture2D = load("res://assets/view_%s_surface.png" % file)
		mat.roughness_texture = surface
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic_texture = surface
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.metallic = 0.12
		mat.metallic_specular = 0.45
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/view_%s_normal.png" % file)
		mat.ao_enabled = Items.is_gun(Items.weapon(id))
		mat.ao_texture = surface
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.ao_light_affect = 0.35
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
			_parts[id][String(m.name)] = m
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(model)
		holder.visible = false
		add_child(holder)
		_views[id] = holder
		_meta[id] = _meta[file]
	scale = Vector3.ONE * VIEW_SCALE
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	_flash_mesh.mesh = quad
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.78, 1.0))
	g.set_color(1, Color(1.0, 0.42, 0.10, 0.0))
	g.add_point(0.28, Color(1.0, 0.70, 0.30, 0.75))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	_flash_material.albedo_texture = tex
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mesh.material_override = _flash_material
	add_child(_flash_mesh)
	refill(ALL.slice(0, 5))
	carried = Loadout.carried() if not Loadout.chosen.is_empty() else ALL.slice(0, 5)
	select(current)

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
		ammo[id] = int(w["magazine"]) if Items.is_gun(w) else 1
		reserve[id] = int(w["reserve"]) if Items.is_gun(w) else 0

func is_gun() -> bool:
	return Items.is_gun(data)

func _let_everything_go() -> void:
	_slash = -1.0
	_stab = false
	_pin = -1.0
	_throwing = -1.0
	_let_go = false

## Main weapon 0, secondary weapon 1. Only these two can be dropped.
static func slot_of(id: String) -> int:
	return {"Main": 0, "Second": 1}.get(Items.weapon(id).get("slot", ""), -1)

## Lets go of the gun in the hands. The slot stays empty until another gun is picked up.
func drop() -> bool:
	if not is_gun() or locked or not carried.has(current):
		return false
	var id: String = current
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
	var slot: int = slot_of(id)
	return slot >= 0 and carried.size() > slot and carried[slot].is_empty()

## Picks a gun up into its empty slot. It comes into the hands unless another gun is there.
func take(id: String, rounds: int, spare: int) -> void:
	carried[slot_of(id)] = id
	ammo[id] = rounds
	reserve[id] = spare
	if not is_gun() and _pin < 0.0 and _throwing < 0.0:
		select(id, true)

func has(id: String) -> bool:
	if id.is_empty():
		return false
	return HANDLING[id]["kind"] != "throw" or int(ammo.get(id, 0)) > 0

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
	_flash_mesh.reparent(_views[id], false)
	_flash_mesh.position = _vec(_meta[id]["muzzle"])
	reloading = 0.0
	_swap = DRAW
	recoil = Vector2.ZERO
	heat = 0.0
	burst = 0
	_since_shot = 9.0
	if player:
		player.speed_factor = data.get("move_speed", 1.06 if HANDLING[id]["kind"] == "knife" else 1.02)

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
	camera.global_position = player.global_position + Vector3.UP * player.eye
	camera.global_basis = Basis(Vector3.UP, -deg_to_rad(aim_heading())) * Basis(Vector3.RIGHT, deg_to_rad(aim_elevation()))
	var closest: float = 13.0 if data["class"] == "Sniper" else 44.0
	camera.fov = lerpf(60.0, closest, smoothstep(0.0, 1.0, aim))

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
		var who: PracticeTarget = null
		var found: Dictionary = {}
		for t: PracticeTarget in targets:
			var r: Dictionary = t.trace(from, dir)
			if not r.is_empty() and r["distance"] < limit:
				limit = r["distance"]
				who = t
				found = r
		if who:
			if who.team == team:
				# Friends stop the bullet but are never hurt.
				friend = who
				continue
			landed = true
			var head: bool = found["part"] == "head"
			var amount: float = Ballistics.damage(data, limit, head)
			if head and who.has_helmet:
				if not helmets.has(who):
					helmets[who] = rng.randf() < float(data["helmet_stops"])
					if helmets[who]:
						helmet_hit.emit(found["point"], dir)
				if helmets[who]:
					head = false
					amount = Ballistics.damage(data, limit, false) * Items.helmet_share
			if head and int(data["pellets"]) == 1:
				amount = maxf(amount, who.health)   # nothing stops a clean hit to the head
			if best_part != "head":
				best_part = "head" if head else ("helmet" if helmets.get(who, false) else found["part"])
			who.hurt(amount, head, dir, found["point"], PUSH.get(data["class"], 1.0))
			if solid < 3 and not helmets.get(who, false):
				wounded.emit(found["point"], dir, head)
			solid += 1
			downed = downed or who.down >= 0.0
		elif not wall.is_empty():
			impact.emit(wall, dir, i < 2)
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
	_flash = 1.0
	_roll = rng.randf_range(-1.0, 1.0)
	_flash_mesh.rotation.z = rng.randf() * TAU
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
				sound.emit("knife_swing", -9.0)
		else:
			_slash += delta
			if _slash > (0.20 if _stab else 0.17) and not _slash_done:
				_slash_done = true
				_cut()
			if _slash > (STAB if _stab else SLASH):
				_slash = -1.0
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

## A cut reaches the nearest enemy in front, or marks the wall.
func _cut() -> void:
	var from: Vector3 = camera.global_position
	var dir: Vector3 = dir_now()
	var reach: float = data["reach"]
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(from, from + dir * reach))
	var best: PracticeTarget = null
	var close: float = reach + 0.25
	for t: PracticeTarget in targets:
		if t.down >= 0.0 or t.team == team:
			continue
		var to: Vector3 = t.global_position + Vector3.UP * 1.2 - from
		var level: Vector3 = Vector3(to.x, 0, to.z)
		var gap: float = level.length() - 0.25
		if gap < close and absf(to.y) < 1.4 and level.normalized().dot(Vector3(dir.x, 0, dir.z).normalized()) > 0.80 and get_world_3d().direct_space_state.intersect_ray(Ray.make(from, t.global_position + Vector3.UP * 1.2)).is_empty():
			close = gap
			best = t
	shots += 1
	if best:
		var behind: bool = best.global_basis.z.dot(Vector3(dir.x, 0, dir.z).normalized()) > 0.45
		hits += 1
		var amount: float = data["stab"] if _stab else data["damage"]
		best.hurt(maxf(amount, data["from_behind"]) if behind else amount, false, dir, from + dir * from.distance_to(best.global_position + Vector3.UP * 1.25), 0.8 if _stab else 0.55)
		wounded.emit(best.global_position + Vector3.UP * 1.25 - dir * 0.2, dir, behind)
		sound.emit("knife_stab" if _stab else "knife_hit", -5.0)
		hit.emit("body", best.down >= 0.0)
	elif not wall.is_empty():
		slashed.emit(wall, dir)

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
	_flash = maxf(0.0, _flash - delta * 20.0)
	_flash_mesh.visible = _flash > 0.0
	_flash_material.albedo_color = Color(1, 1, 1, _flash)
	var view: Node3D = _views[current]
	view.visible = not scoped()
	var turn: Quaternion = Quaternion(_vec(_meta[current]["forward"]).normalized(), Vector3.FORWARD)
	var sight: Vector3 = turn * _vec(_meta[current]["sight"])
	var k: float = smoothstep(0.0, 1.0, aim)
	var hip: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.012, 0.0))
	var ads: Transform3D = Transform3D(Basis(turn), Vector3(-sight.x, -sight.y, 0.05))
	var place: Transform3D = hip.interpolate_with(ads, k)
	var flat: float = Vector2(player.velocity.x, player.velocity.z).length()
	var bob: float = (0.0 if player.stance == "air" else flat / Player.RUN) * lerpf(1.0, 0.12, k)
	# The weapon dips once for each footstep that is heard.
	var phase: float = player.stride_phase * PI
	place.origin += Vector3(cos(phase) * 0.007, -absf(cos(phase)) * 0.010, 0.0) * bob
	place.origin += Vector3(sin(_clock * 1.1) * 0.0012, sin(_clock * 1.7) * 0.0015, 0.0) * (1.0 - k)
	_sway = _sway.lerp(Vector2(player.turn_rate.x, player.turn_rate.y).limit_length(1.0), 1.0 - exp(-delta * 9.0))
	place.origin += Vector3(-_sway.x * 0.010, _sway.y * 0.008, 0.0) * (1.0 - k * 0.8)
	var hand: Transform3D = Transform3D.IDENTITY
	var right: Vector3 = Vector3.ZERO
	var mag: Vector3 = Vector3.ZERO
	var mag_seen: bool = current != "bulkhead"
	var left_seen: bool = current != "tern"
	var bolt: float = _bolt_kick * float(HANDLING[current].get("kick_travel", 0.0))
	var lift: float = 0.0
	var tilt: Vector3 = Vector3.ZERO
	var shift: Vector3 = Vector3.ZERO
	var travel: float = HANDLING[current].get("bolt_travel", 0.0)
	var palm: Vector3 = _vec(_meta[current]["palm_l"])
	if not is_gun():
		left_seen = false
		var act: Array = _item_pose()
		shift = (act[0] as Vector3) + (Vector3(-0.055, 0.030, 0.0) if HANDLING[current]["kind"] == "throw" else Vector3(-0.03, 0.0, 0.0))
		tilt = act[1]
		if HANDLING[current]["kind"] == "throw":
			_parts[current]["body"].visible = not _let_go
			mag_seen = _pin < PIN * 0.56 and not _let_go
			if _pin >= 0.0 and _throwing < 0.0 and _pin < PIN:
				left_seen = true
				var k_pin: float = _pin / PIN
				hand.origin = _path(k_pin, [[0.0, Vector3(-0.20, -0.30, 0.14)], [0.22, Vector3(-0.07, -0.085, 0.045)], [0.42, Vector3.ZERO], [0.55, Vector3.ZERO], [0.70, Vector3(-0.075, 0.006, 0.020)], [1.0, Vector3(-0.30, -0.28, 0.14)]])
				hand.basis = Basis(Vector3.BACK, 0.30 * _there_and_back(k_pin, 0.52, 0.66, 0.80, 1.0))
				if k_pin > 0.55:
					mag = hand.origin
					mag_seen = true
	elif reloading > 0.0 and HANDLING[current]["kind"] == "shells":
		# The gun turns its belly to the left; the hand brings shells from below, one by one.
		var up: float = smoothstep(0.0, 0.30, _reload_time) if _finish <= 0.0 else 1.0 - smoothstep(0.55, 0.95, _finish)
		tilt = Vector3(0.24, -0.30, 0.62) * up
		shift = Vector3(-0.045, 0.075, -0.02) * up
		var port: Vector3 = _vec(_meta[current]["mag"]) - palm + Vector3(-0.018, -0.065, -0.02)
		hand.basis = Basis(Vector3.RIGHT, 0.55 * up) * Basis(Vector3.UP, 0.25 * up)
		if _shell_left > 0:
			var s: float = _shell_time / shell_step()
			var away: Vector3 = port + Vector3(-0.10, -0.26, 0.10)
			var from: Vector3 = Vector3.ZERO if _first_shell else port
			hand.origin = _path(s, [[0.0, from], [0.30, away], [0.50, port + Vector3(-0.01, -0.03, 0.03)], [0.64, port + Vector3(0, 0.010, -0.025)], [1.0, port]])
			mag = hand.origin
			mag_seen = s > 0.28 and s < 0.62
		else:
			hand.origin = port.lerp(Vector3.ZERO, smoothstep(0.0, 0.24, _finish))
			bolt = travel * _there_and_back(_finish, 0.30, 0.44, 0.50, 0.64)
	elif reloading > 0.0:
		left_seen = true
		var t: float = 1.0 - reloading / float(data["reload"])
		var held: float = smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.88, 1.0, t))
		var well: float = held * (1.0 - smoothstep(0.62, 0.74, t))
		var rest: float = held - well
		tilt = RELOAD_TILT[current] * well + Vector3(0.10, -0.10, -0.22) * rest
		shift = RELOAD_SHIFT[current] * well + Vector3(-0.03, 0.03, -0.02) * rest
		var down: Vector3 = -_vec(_meta[current]["up"]).normalized()
		var grab: Vector3 = _vec(_meta[current]["mag"]) - palm + down * float(GRAB[current]) + Vector3(-0.022, 0.0, 0.0)
		var gone: Vector3 = grab + down * 0.30 + Vector3(-0.16, 0.0, 0.10)
		var out: Vector3 = down * 0.12
		var under: Vector3 = grab * 0.5 + down * 0.075 + Vector3(-0.045, 0.0, 0.0)   # around the gun, never through it
		var chamber: Vector3 = _vec(_meta[current]["bolt"]) - palm + Vector3(-0.030, 0.0, -0.010)
		hand.basis = Basis(Vector3.RIGHT, 0.32 * well)
		var rack: float = _there_and_back(t, 0.755, 0.815, 0.825, 0.865)
		if HANDLING[current]["kind"] == "bolt":
			hand.origin = _path(t, [[0.0, Vector3.ZERO], [0.055, under], [0.11, grab], [0.15, grab], [0.21, grab + out], [0.30, gone], [0.38, gone], [0.48, grab + out], [0.565, grab], [0.61, grab], [0.67, under], [0.74, Vector3.ZERO], [1.0, Vector3.ZERO]])
			bolt = travel * _there_and_back(t, 0.79, 0.84, 0.86, 0.91)
			lift = _there_and_back(t, 0.75, 0.79, 0.91, 0.94)
			right = _path(t, [[0.0, Vector3.ZERO], [0.65, Vector3.ZERO], [0.70, BESIDE], [0.75, KNOB], [0.94, KNOB], [0.97, BESIDE], [1.0, Vector3.ZERO]]) + KNOB_UP * lift + _back() * bolt
		elif HANDLING[current].has("right"):
			# The left hand goes back to the handguard while the right hand pulls the handle on the right side.
			hand.origin = _path(t, [[0.0, Vector3.ZERO], [0.055, under], [0.11, grab], [0.15, grab], [0.21, grab + out], [0.30, gone], [0.38, gone], [0.48, grab + out], [0.565, grab], [0.60, grab], [0.655, under], [0.72, Vector3.ZERO], [1.0, Vector3.ZERO]])
			bolt = travel * rack
			right = _path(t, [[0.0, Vector3.ZERO], [0.655, Vector3.ZERO], [0.70, BESIDE], [0.755, HANDLE], [0.875, HANDLE], [0.93, BESIDE], [0.98, Vector3.ZERO], [1.0, Vector3.ZERO]]) + _back() * bolt
		else:
			hand.origin = _path(t, [[0.0, Vector3.ZERO], [0.055, under], [0.11, grab], [0.15, grab], [0.21, grab + out], [0.30, gone], [0.38, gone], [0.48, grab + out], [0.565, grab], [0.60, grab], [0.71, chamber], [0.755, chamber], [0.815, chamber + _back() * (travel + 0.010)], [0.84, chamber + _back() * (travel + 0.020) + Vector3(-0.03, 0.0, 0.0)], [0.96, Vector3.ZERO], [1.0, Vector3.ZERO]])
			bolt = travel * rack
			if current == "tern":
				if _from_empty and t < 0.80:
					bolt = travel
				# One hand holds the pistol; the other only comes up for the magazine and the slide.
				hand.origin += Vector3(-0.20, -0.28, 0.12) * (1.0 - _there_and_back(t, 0.0, 0.10, 0.88, 0.99))
		mag = _path(t, [[0.0, Vector3.ZERO], [0.15, Vector3.ZERO], [0.21, out], [0.30, gone - grab], [0.38, gone - grab], [0.48, out], [0.565, Vector3.ZERO], [1.0, Vector3.ZERO]])
		mag_seen = t < 0.31 or t > 0.37
		if t > 0.545 and t < 0.62:
			shift += Vector3(0, 0.010, 0) * sin((t - 0.545) / 0.075 * PI)
	elif ammo[current] > 0 and _chambering < 1.4:
		if current == "bulkhead":
			bolt = travel * _there_and_back(_chambering, 0.20, 0.33, 0.38, 0.54)
			tilt = Vector3(0.04, 0, 0.05) * _there_and_back(_chambering, 0.16, 0.30, 0.42, 0.62) * (1.0 - k * 0.6)
		elif current == "heron":
			lift = _there_and_back(_chambering, 0.36, 0.46, 0.92, 1.02)
			bolt = travel * _there_and_back(_chambering, 0.46, 0.60, 0.76, 0.92)
			right = _path(_chambering, [[0.0, Vector3.ZERO], [0.14, Vector3.ZERO], [0.25, BESIDE], [0.36, KNOB], [1.02, KNOB], [1.14, BESIDE], [1.28, Vector3.ZERO]]) + KNOB_UP * lift + _back() * bolt
			tilt = Vector3(0.02, 0.0, -0.10) * _there_and_back(_chambering, 0.20, 0.42, 0.95, 1.20)
	if current == "bulkhead" and not (reloading > 0.0 and _shell_left > 0):
		hand.origin += _back() * bolt
	if current == "tern" and ammo[current] <= 0 and reloading <= 0.0:
		bolt = travel
	if _parts[current].has("mag"):
		_move("mag", mag)
		(_parts[current]["mag"] as MeshInstance3D).visible = mag_seen
	(_parts[current]["arm_l"] as MeshInstance3D).visible = left_seen
	if _parts[current].has("bolt"):
		_move("bolt", _back() * bolt)
		if lift > 0.0:
			# The bolt turns in its bed, so the handle swings up.
			var axis: Vector3 = _vec(_meta[current]["bolt"]) + Vector3(-0.056, 0.037, 0.0)
			var swing: Basis = Basis(_back(), 0.96 * lift)
			var around: Basis = Basis(Vector3.UP, PI)
			(_parts[current]["bolt"] as Node3D).transform = Transform3D(around * swing * around, around * (axis - swing * axis + _back() * bolt))
	_move("arm_r", right)
	if _parts[current].has("finger"):
		# The finger pulls the trigger, and stays off it while the hand is busy elsewhere.
		var pulled: float = 1.0 if (trigger and reloading <= 0.0 and _swap <= 0.0 and Items.is_automatic(data)) or _since_shot < 0.07 else 0.0
		_press = lerpf(_press, pulled, 1.0 - exp(-delta * (60.0 if pulled > 0.0 else 22.0)))
		var knuckle: Vector3 = _vec(_meta[current]["finger"])
		var bend: Basis = Basis(_vec(_meta[current]["up"]).normalized(), 0.15 * _press)
		var half: Basis = Basis(Vector3.UP, PI)
		(_parts[current]["finger"] as Node3D).transform = Transform3D(half * bend * half, half * (knuckle - bend * knuckle + right))
	_turn_hand(hand)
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
	var pivot: Vector3 = GRIP if is_gun() else ELBOW
	place.origin += place.basis * (pivot - twist * pivot)
	place.basis = place.basis * twist
	view.transform = place

## Where a knife or a grenade is held at this moment: shift and tilt.
func _item_pose() -> Array:
	var breath: Vector3 = Vector3(sin(_clock * 1.3) * 0.0015, sin(_clock * 1.9) * 0.0022, 0.0)
	if HANDLING[current]["kind"] == "knife":
		if _slash < 0.0:
			return [breath, Vector3(sin(_clock * 1.9 + 0.6) * 0.008, sin(_clock * 1.3) * 0.010, 0.0)]
		var s: float = _slash / (STAB if _stab else SLASH)
		var zero: Array = [1.0, Vector3.ZERO]
		if _stab:
			# Back to the shoulder, straight out, held for a moment, and home.
			return [_path(s, [[0.0, Vector3.ZERO], [0.20, Vector3(0.015, 0.010, 0.085)], [0.36, Vector3(-0.075, 0.030, -0.150)], [0.46, Vector3(-0.075, 0.030, -0.158)], [0.72, Vector3(-0.02, 0.0, -0.03)], zero]),
				_path(s, [[0.0, Vector3.ZERO], [0.20, Vector3(-0.10, -0.10, 0.10)], [0.36, Vector3(0.10, 0.12, -0.32)], [0.46, Vector3(0.11, 0.13, -0.34)], [0.72, Vector3(0.0, 0.02, -0.05)], zero])]
		if _slash_turn == 0:
			# From right to left.
			return [_path(s, [[0.0, Vector3.ZERO], [0.22, Vector3(0.035, 0.040, 0.010)], [0.44, Vector3(-0.055, 0.055, -0.095)], [0.58, Vector3(-0.105, 0.015, -0.070)], [0.80, Vector3(-0.03, -0.025, 0.0)], zero]),
				_path(s, [[0.0, Vector3.ZERO], [0.22, Vector3(0.18, -0.34, 0.16)], [0.44, Vector3(0.06, 0.42, 0.02)], [0.58, Vector3(-0.08, 0.68, -0.08)], [0.80, Vector3(-0.08, 0.20, -0.04)], zero])]
		# And back from left to right, higher to lower.
		return [_path(s, [[0.0, Vector3.ZERO], [0.22, Vector3(-0.045, 0.085, -0.030)], [0.44, Vector3(-0.015, 0.050, -0.110)], [0.58, Vector3(0.040, -0.010, -0.070)], [0.80, Vector3(0.02, -0.025, 0.0)], zero]),
			_path(s, [[0.0, Vector3.ZERO], [0.22, Vector3(0.12, 0.38, -0.14)], [0.44, Vector3(0.02, 0.02, 0.10)], [0.58, Vector3(-0.12, -0.26, 0.20)], [0.80, Vector3(-0.06, -0.08, 0.06)], zero])]
	var low: float = -0.75 if _lob else 1.0
	var cocked: Vector3 = Vector3(0.02, 0.035 * low, 0.015)
	var turned: Vector3 = Vector3(0.34 * low, -0.10, 0.0)
	if _throwing >= 0.0:
		var s: float = _throwing / THROW
		return [_path(s, [[0.0, cocked], [0.10, cocked + Vector3(0.0, 0.008 * low, 0.018)], [0.32, Vector3(-0.06, 0.05, -0.10)], [0.55, Vector3(-0.05, -0.16, -0.08)], [1.0, Vector3(0.0, -0.50, -0.02)]]),
			_path(s, [[0.0, turned], [0.10, turned * 1.12], [0.32, Vector3(-0.12, 0.34, 0.0)], [0.55, Vector3(-0.42, 0.40, 0.0)], [1.0, Vector3(-0.60, 0.30, 0.0)]])]
	if _pin >= 0.0:
		var s: float = minf(1.6, _pin / PIN)
		# Both hands meet in the middle, pull apart, and the throwing arm goes back.
		return [breath * 0.5 + _path(s, [[0.0, Vector3.ZERO], [0.40, Vector3(-0.030, 0.026, 0.0)], [0.56, Vector3(-0.026, 0.026, 0.004)], [0.72, Vector3(0.004, 0.022, 0.012)], [1.45, cocked]]),
			_path(s, [[0.0, Vector3.ZERO], [0.40, Vector3(0.0, 0.13, 0.0)], [0.56, Vector3(0.02, 0.12, 0.0)], [0.72, Vector3(0.05, 0.02, -0.04)], [1.45, turned]])]
	return [breath, Vector3.ZERO]

## Models face backwards in the file, so a camera-space offset is turned around first.
func _move(part: String, offset: Vector3) -> void:
	(_parts[current][part] as Node3D).position = Vector3(-offset.x, offset.y, -offset.z)

func _turn_hand(pose: Transform3D) -> void:
	var half: Basis = Basis(Vector3.UP, PI)
	var wrist: Vector3 = half * _vec(_meta[current]["wrist_l"])
	var b: Basis = half * pose.basis * half
	(_parts[current]["arm_l"] as Node3D).transform = Transform3D(b, half * pose.origin + wrist - b * wrist)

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

func _vec(a: Array) -> Vector3:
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
