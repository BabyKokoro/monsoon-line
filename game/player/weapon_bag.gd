class_name WeaponBag
extends WeaponLooks
## What the player carries and what is in the hands: taking, dropping, changing and loading.

signal sound(id: String, db: float)
signal reload_ended
signal dropped(id: String, rounds: int, spare: int)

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
const DRAW: float = 0.46
## Seconds after a shot with a bolt: the eye leaves the scope for the hand to work it, and goes back by itself in time for the next shot.
const OFF_SCOPE: float = 0.10
const ON_SCOPE: float = 1.06
const INSPECT: float = 3.6      # seconds to look at both sides of what is in the hands

var player: Player
var apart: bool = false          # the camera is not in the head now: the player is down
var data: Dictionary = {}
var ammo: Dictionary = {}       # rounds in the weapon, or grenades in hand
var reserve: Dictionary = {}    # rounds carried besides
var carried: Array[String] = []
var locked: bool = false        # no shooting while the inventory is open
var _slash: float = -1.0
var _stab: bool = false
var charge_free: Callable = func() -> bool: return true   # false while the C4 lies on the floor
var _plant: float = 0.0         # seconds of work on the C4 so far; it runs back when the player lets go
var _planting: bool = false
var _give_up: float = 0.0        # 1: just given up, 0: both hands are back
var _from_place: Transform3D = Transform3D.IDENTITY
var _from_left: ViewHands.Pose
var _from_right: ViewHands.Pose
var _keys_down: int = 0
var _pin: float = -1.0
var _throwing: float = -1.0
var _let_go: bool = false
var trigger: bool = false
var want_aim: bool = false
var reloading: float = 0.0
var aim: float = 0.0
var recoil: Vector2 = Vector2.ZERO
var shown_recoil: Vector2 = Vector2.ZERO
var heat: float = 0.0
var burst: int = 0
var _since_shot: float = 9.0
var _swap: float = 0.0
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
	want_aim = false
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

func _at_the_bolt() -> bool:
	return HANDLING[current]["kind"] == "bolt" and int(ammo[current]) > 0 and _chambering >= OFF_SCOPE and _chambering < ON_SCOPE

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
	want_aim = false   # after loading the sights stay down until the button is pressed again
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

func aim_heading() -> float:
	return player.heading + shown_recoil.x

func aim_elevation() -> float:
	return clampf(player.elevation + shown_recoil.y, -89.0, 89.0)

func dir_now() -> Vector3:
	return Ballistics.direction(aim_heading(), aim_elevation())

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
