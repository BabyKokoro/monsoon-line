class_name BotArms
extends RefCounted
## What the arms, the chest and the head of a fighter do with a weapon. The gun is always up, as the player's own: level at the shoulder, or
## at the eye. From there he takes the kick, loads, works the bolt, changes the weapon, and throws a grenade. The grips are the ones of Hold. They are worked out once and then only copied onto the bones.

const STEPS: int = 14            # poses to each of the two stretches of Shoulder
const SIDE: int = 18             # bones of one arm and its hand
const RAISE: float = 6.5         # as quick as the sights of the player
const PIN: float = Weapons.PIN   # the pin and the backswing
const RELEASE: float = PIN + 0.11
const THROW: float = PIN + Weapons.THROW
## Ways of the upper arm and of the forearm, seen from the body: x left, y up, z forward.
const POUCH: Array[Vector3] = [Vector3(0.35, -0.85, -0.35), Vector3(-0.45, -0.25, 0.85)]
const WELL: Array[Vector3] = [Vector3(0.25, -0.85, 0.45), Vector3(-0.75, -0.05, 0.65)]
const BACKSWING: Array[Vector3] = [Vector3(-0.80, 0.12, -0.50), Vector3(-0.20, 0.93, -0.30)]
const LET_GO: Array[Vector3] = [Vector3(-0.42, 0.34, 0.84), Vector3(-0.10, 0.50, 0.86)]
const FOLLOW: Array[Vector3] = [Vector3(-0.12, -0.42, 0.90), Vector3(0.34, -0.60, 0.72)]
const LOW_SWING: Array[Vector3] = [Vector3(-0.26, -0.84, -0.48), Vector3(-0.16, -0.80, -0.58)]
const LOW_GO: Array[Vector3] = [Vector3(-0.20, -0.40, 0.89), Vector3(-0.06, -0.08, 1.0)]
const LOW_FOLLOW: Array[Vector3] = [Vector3(-0.18, 0.02, 0.98), Vector3(-0.02, 0.38, 0.92)]
## The other arm points ahead, and is pulled in to the side when the throw goes.
const POINT: Array[Vector3] = [Vector3(0.30, -0.10, 0.95), Vector3(0.02, 0.10, 0.99)]
const TUCKED: Array[Vector3] = [Vector3(0.36, -0.80, -0.48), Vector3(-0.30, 0.10, 0.94)]
const CUT_FROM: Array[Vector3] = [Vector3(-0.78, -0.18, 0.20), Vector3(-0.20, 0.52, 0.83)]
const CUT_TO: Array[Vector3] = [Vector3(-0.12, -0.04, 0.99), Vector3(0.72, -0.08, 0.68)]
const STAB_FROM: Array[Vector3] = [Vector3(-0.50, -0.55, -0.62), Vector3(-0.12, 0.10, 0.98)]
const STAB_TO: Array[Vector3] = [Vector3(-0.26, -0.04, 0.96), Vector3(0.02, 0.02, 1.0)]
const BLADE: float = 0.85        # radians that the blade leans ahead in the fist while it cuts: held upright it would only be shown
const SWAP: float = 4.0          # a quarter of a second from one weapon to the grip of another
const TURN: float = 9.0
const HEAD_UP: float = 0.78     # how far the head comes up from the stock when the gun is level without the sights
const PULL: float = 0.075        # metres that the bolt of the sniper rifle travels
const ASIDE: Vector3 = Vector3(0.075, -0.035, -0.02)   # where the hand passes on its way to the knob and back: right, up, back
const PUMP: float = 0.085        # and the pump of the shotgun
const PALM: float = 1.45

static var _poses: Dictionary = {}   # character, weapon and step -> the turns of all bones of both arms and of the shoulder
static var _grips: Dictionary = {}   # the same -> how the gun lies in the right hand

var who: PracticeTarget
var id: String = ""
var want_aim: bool = false
var aim: float = 0.0             # 1: he has made up his mind and may shoot
var scoped: bool = true          # with the sights at the eye; otherwise the gun is up and level, and the head stays up
var scope: float = 0.0           # how far the sights are there, as aim
var level: float = 1.0           # how far the gun is level without them
var seat: float = 0.0            # where the gun is, see Shoulder: half_up() without the sights, 2 on them
var _raised: float = 0.0
var _stands: float = 1.0         # 1: he stands behind his gun, 0: free for the swing of a throw
var _breath: float = randf() * 9.0
var pitch: float = 0.0           # radians the weapon is lifted
var kick: float = 0.0
var loading: float = -1.0        # how far the reload is, 0 to 1
var shells: int = 0              # rounds that go in one by one
var throwing: float = -1.0       # seconds since the pin
var low: bool = false            # thrown from below
var item: String = ""
var slashing: float = -1.0       # seconds since the knife began to move
var stabs: bool = false
var _nodded: bool = false
var _before: Array[Quaternion] = []   # the arms as they were when another weapon was taken
var _swapped: float = 1.0        # how far they are on their way to the new one
var _turn: float = 0.0           # what the feet have done so far of the turn that belongs to the gun
var _lean_now: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]   # chest, head on it, neck
var _lean_before: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var bolting: float = -1.0        # seconds since the last shot of a gun whose next round is loaded by hand, with a bolt or a pump
var _guns: Dictionary = {}
var _items: Dictionary = {}
var _bones: PackedInt32Array = []
var _neck: int = -1
var _on: String = ""             # the pose that the bones have now
var _age: int = 0
var _lies: Transform3D           # how the gun lies in the right hand

func _init(body: PracticeTarget) -> void:
	who = body
	for side: String in ["l", "r"]:
		for n: String in ["upperarm_", "lowerarm_", "hand_"]:
			_bones.append(who.skeleton.find_bone(n + side))
		for f: String in ViewHands.FINGERS:
			_bones.append(who.skeleton.find_bone("%s_%s" % [f, side]))
	_bones.append(who.skeleton.find_bone("clavicle_r"))
	_neck = who.skeleton.find_bone("neck_01")

func take(what: String) -> void:
	if who.gun and bolting >= 0.0:
		_shut()
	if what != id:
		_leave()
	id = what
	_lift()
	slashing = -1.0
	bolting = -1.0
	_on = ""
	for other: String in _guns:
		(_guns[other] as MeshInstance3D).visible = false
	if not _guns.has(id):
		_guns[id] = Hold.give(who.skeleton, id)
	who.gun = _guns[id]
	if not who.gun.has_meta("lies"):
		who.gun.set_meta("lies", who.gun.transform)
	_lies = who.gun.get_meta("lies")
	who.gun.transform = _lies
	who.gun.visible = true

## The gun is up at once; what has no stock and no sights is only held.
func _lift() -> void:
	level = 1.0
	_raised = Shoulder.half_up(id) if Shoulder.can_aim(id) else 0.0
	seat = lerpf(Shoulder.READY, Shoulder.SIGHTS, smoothstep(0.0, 1.0, _raised)) if Shoulder.can_aim(id) else 0.0

## Remembers how he stands with this weapon, to go over from there to the next one.
func _leave() -> void:
	if _age < 3:
		return
	_before.clear()
	for b: int in _bones:
		_before.append(who.skeleton.get_bone_pose_rotation(b))
	_lean_before = _lean_now.duplicate()
	_swapped = 0.0

## Something else has moved the arms: lay them again.
func forget() -> void:
	_on = ""

func reset() -> void:
	want_aim = false
	scoped = true
	aim = 0.0
	scope = 0.0
	_lift()
	_stands = 1.0
	_turn = Shoulder.turned(id, seat)
	_swapped = 1.0
	who.pose_by("neck_01", Basis.IDENTITY)
	pitch = 0.0
	kick = 0.0
	loading = -1.0
	throwing = -1.0
	slashing = -1.0
	bolting = -1.0
	_on = ""
	for i: String in _items:
		(_items[i] as MeshInstance3D).visible = false

func start_throw(what: String, from_below: bool) -> void:
	_leave()
	item = what
	low = from_below
	throwing = 0.0
	if not _items.has(item):
		_items[item] = Hold.give(who.skeleton, item)

## Radians that the weapon points to the left of the body right now. The shoulders turn first, the feet follow a moment later.
func turned() -> float:
	return _turn

## Where the weight is during a throw, in metres ahead of the middle.
func weight() -> float:
	if slashing >= 0.0:
		return 0.16 * smoothstep(0.06, 0.24, slashing) * (1.0 - smoothstep(0.34, 0.52, slashing))
	if throwing < 0.0:
		return 0.0
	return -0.07 * smoothstep(0.1, PIN * 0.9, throwing) * (1.0 - smoothstep(PIN - 0.05, RELEASE, throwing)) + 0.13 * smoothstep(PIN - 0.05, RELEASE, throwing) * (1.0 - smoothstep(RELEASE + 0.18, THROW, throwing))

func tick(delta: float) -> void:
	_age += 1
	kick *= exp(-delta * 13.0)
	aim = move_toward(aim, 1.0 if want_aim and loading < 0.0 and throwing < 0.0 else 0.0, delta * RAISE)
	scope = move_toward(scope, 1.0 if _to_sights() else 0.0, delta * RAISE)
	_seat(delta)
	_turn = lerpf(_turn, Shoulder.turned(id, seat * _stands), 1.0 - exp(-delta * TURN))
	if bolting >= 0.0:
		bolting += delta
		if bolting > (1.36 if id == "heron" else 0.7) or loading >= 0.0:
			bolting = -1.0
			who.gun.transform = _lies
			_shut()
			_on = ""
	if throwing >= 0.0:
		throwing += delta
		if throwing > THROW:
			_leave()
			throwing = -1.0
	var hand: MeshInstance3D = _items.get(item)
	if hand:
		hand.visible = throwing >= 0.0 and throwing < RELEASE
	who.gun.visible = throwing < 0.0
	if _age < 3:
		return   # a new skeleton does not know its bones yet
	if throwing >= 0.0:
		_put(item, 0.0)
		_throw()
		_come_over(delta)
	else:
		_put(id, seat * STEPS)
		_come_over(delta)
		if slashing < 0.0 and bolting < 0.0 and who.gun.transform != _lies:
			who.gun.transform = _lies
		if loading >= 0.0:
			_load()
		elif slashing >= 0.0:
			_slash()
		elif bolting >= 0.0:
			if id == "heron":
				_work_bolt()
			else:
				_work_pump()

## Nobody's arms jump from one weapon to the next.
func _come_over(delta: float) -> void:
	if _swapped >= 1.0:
		return
	_swapped = minf(1.0, _swapped + delta * SWAP)
	var k: float = smoothstep(0.0, 1.0, _swapped)
	for i: int in _bones.size():
		who.skeleton.set_bone_pose_rotation(_bones[i], _before[i].slerp(who.skeleton.get_bone_pose_rotation(_bones[i]), k))
	_on = ""

func _step() -> int:
	return roundi(seat * STEPS)

## The gun follows what the aim wants, each gun at its own pace, softly at both ends.
func _seat(delta: float) -> void:
	_stands = move_toward(_stands, 0.0 if throwing >= 0.0 else 1.0, delta * 5.0)
	if not Shoulder.can_aim(id):
		_lift()
		return
	var sights: bool = _to_sights()
	var pace: float = Shoulder.PACE[id]
	level = move_toward(level, 0.0 if sights else 1.0, delta * pace)
	_raised = move_toward(_raised, 1.0 if sights else Shoulder.half_up(id), delta * pace)
	_breath += delta
	seat = lerpf(Shoulder.READY, Shoulder.SIGHTS, smoothstep(0.0, 1.0, _raised))

## The eye goes to the sights, or stays there. Whoever works a bolt takes it off the scope and comes back by himself, as the player does.
func _to_sights() -> bool:
	return want_aim and scoped and loading < 0.0 and throwing < 0.0 and not (id == "heron" and bolting >= Weapons.OFF_SCOPE and bolting < Weapons.ON_SCOPE)

## The turns of all bones of both arms. other: see Hold.take().
func _pose(what: String, step: int, other: Dictionary = {}) -> Array[Quaternion]:
	var key: String = "%s %s %d %s" % [who.character, what, step, other]
	if not _poses.has(key):
		_poses[key] = _work_out(what, step, other)
		_grips[key] = Hold.in_hand
	return _poses[key]

func _put(what: String, at: float) -> void:
	var step: int = int(at)
	var more: float = at - step
	var key: String = "%s %.3f" % [what, at]
	if key == _on:
		return
	var turns: Array[Quaternion] = _pose(what, step)
	var lies: Transform3D = _grips["%s %s %d %s" % [who.character, what, step, {}]]
	if more > 0.002:
		var next: Array[Quaternion] = _pose(what, step + 1)
		for i: int in _bones.size():
			who.skeleton.set_bone_pose_rotation(_bones[i], turns[i].slerp(next[i], more))
		lies = lies.interpolate_with(_grips["%s %s %d %s" % [who.character, what, step + 1, {}]], more)
	else:
		for i: int in _bones.size():
			who.skeleton.set_bone_pose_rotation(_bones[i], turns[i])
	if what == id:
		_lies = lies
	_on = key

## The grip is found with a straight back, and then goes wherever the chest goes.
func _work_out(what: String, step: int, other: Dictionary = {}) -> Array[Quaternion]:
	var s: Skeleton3D = who.skeleton
	var kept: Array[Quaternion] = []
	var back: Array[int] = [s.find_bone("pelvis"), s.find_bone("spine_01"), s.find_bone("spine_02")]
	for b: int in back:
		kept.append(s.get_bone_pose_rotation(b))
		s.set_bone_pose_rotation(b, s.get_bone_rest(b).basis.get_rotation_quaternion())
	var arms: Array[Quaternion] = []
	for b: int in _bones:
		arms.append(s.get_bone_pose_rotation(b))
	who.pose_by("clavicle_r", Basis.IDENTITY)
	if what == Hold.NOTHING:
		Hold.take(s, what)
	else:
		Shoulder.hold(who, what, float(step) / STEPS, other)
	var turns: Array[Quaternion] = []
	for b: int in _bones:
		turns.append(s.get_bone_pose_rotation(b))
	# Everything goes back to where it was, or the arms would flick for one frame when a pose is found for the first time.
	for i: int in 3:
		s.set_bone_pose_rotation(back[i], kept[i])
	for i: int in _bones.size():
		s.set_bone_pose_rotation(_bones[i], arms[i])
	return turns

## The chest follows the weapon. Call it whenever the legs have been laid anew.
func lean() -> void:
	var k: float = seat * _stands
	var chest: Basis = who.chest_now
	var head: Basis = Basis.IDENTITY
	if k > 0.0:
		var calm: float = 0.0035 if id == "heron" else 0.0060
		var both: Array[Basis] = Shoulder.brace(who, id, k, pitch + kick * 0.030, chest, 1.0 - level * HEAD_UP, Vector2(sin(_breath * 1.1), sin(_breath * 1.9)) * calm)
		chest = Basis(Vector3.UP, _turn - Shoulder.turned(id, k)) * Shoulder.levelled(who, id, k, both[0], pitch + kick * 0.030, level * _stands)
		head = chest * both[1]
	elif _nodded:
		who.pose_by("neck_01", Basis.IDENTITY)
	_nodded = k > 0.0
	if loading >= 0.0:
		var busy: float = smoothstep(0.0, 0.15, loading) * (1.0 - smoothstep(0.85, 1.0, loading))
		chest = chest * Basis(Vector3.RIGHT, 0.10 * busy)
		head = head * Basis(Vector3.RIGHT, 0.30 * busy)
	elif throwing >= 0.0:
		var back: float = smoothstep(0.15, PIN * 0.9, throwing) * (1.0 - smoothstep(PIN, RELEASE, throwing))
		var on: float = smoothstep(PIN, RELEASE, throwing) * (1.0 - smoothstep(RELEASE + 0.12, THROW, throwing))
		chest = chest * Basis(Vector3.UP, -0.62 * back + 0.42 * on) * Basis(Vector3.RIGHT, (-0.14 if not low else 0.16) * back + (0.30 if not low else 0.12) * on)
		head = Basis(Vector3.RIGHT, -0.10 * on) * head
	elif slashing >= 0.0:
		var go: float = smoothstep(0.05, 0.24, slashing) * (1.0 - smoothstep(0.34, 0.52, slashing))
		var pull: float = smoothstep(0.0, 0.08, slashing) * (1.0 - smoothstep(0.08, 0.2, slashing))
		chest = chest * Basis(Vector3.UP, -0.30 * pull + 0.42 * go) * Basis(Vector3.RIGHT, 0.16 * go)
	var all: Array[Quaternion] = [chest.get_rotation_quaternion(), (chest.transposed() * head).get_rotation_quaternion(), who.skeleton.get_bone_pose_rotation(_neck)]
	if _swapped < 1.0:
		var over: float = smoothstep(0.0, 1.0, _swapped)
		for i: int in 3:
			all[i] = _lean_before[i].slerp(all[i], over)
		who.skeleton.set_bone_pose_rotation(_neck, all[2])
	_nodded = _nodded or _swapped < 1.0
	_lean_now = all
	if _nodded or loading >= 0.0 or throwing >= 0.0 or slashing >= 0.0:
		who.pose_chest(Basis(all[0]), Basis(all[1]))

func _arm(side: String, a: Array[Vector3], b: Array[Vector3], k: float, amount: float) -> void:
	who.aim_bone("upperarm" + side, "lowerarm" + side, a[0].normalized().lerp(b[0].normalized(), k), amount)
	who.aim_bone("lowerarm" + side, "hand" + side, a[1].normalized().lerp(b[1].normalized(), k), amount)

## The left hand goes to the belt and back to the weapon: once for a magazine, once for each shell.
func _load() -> void:
	_on = ""
	var t: float = loading
	if shells > 0:
		t = clampf(0.12 + 0.63 * fposmod(loading * shells, 1.0), 0.0, 1.0) if loading < 0.97 else 0.97
	var there: float = smoothstep(0.12, 0.32, t) * (1.0 - smoothstep(0.45, 0.64, t))
	var held: float = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.80, 0.97, t))
	# First to the magazine, or to the port of a shotgun, with the grip of the player's own hands.
	_slide("l", _pose(id, _step(), {"l": ["shell" if shells > 0 else "mag", Vector3.ZERO]}), held)
	_blend("_l", POUCH, POUCH, 0.0, there * held)
	_loosen("l", there * held, 0.0)   # the hand goes to the belt in the line of the arm

## One arm and its hand go over to another pose.
func _slide(side: String, to: Array[Quaternion], by: float) -> void:
	var n: int = SIDE
	var first: int = 0 if side == "l" else n
	for i: int in range(first, first + n):
		who.skeleton.set_bone_pose_rotation(_bones[i], who.skeleton.get_bone_pose_rotation(_bones[i]).slerp(to[i], by))

func _slash() -> void:
	_on = ""
	var up: float = smoothstep(0.0, 0.09, slashing)
	var go: float = smoothstep(0.09, 0.24, slashing)
	var home: float = 1.0 - smoothstep(0.32, 0.50, slashing)
	_blend("_r", STAB_FROM if stabs else CUT_FROM, STAB_TO if stabs else CUT_TO, go, up * home)
	_loosen("r", up * home, 0.0)
	# The knife turns in the fist, not the wrist.
	var s: Skeleton3D = who.skeleton
	var hand: Transform3D = s.get_bone_global_pose(s.find_bone("hand_r"))
	var fist: Vector3 = s.get_bone_global_pose(s.find_bone("middle_02_r")).origin
	var turn: Basis = Basis(Vector3.RIGHT, BLADE * up * home)
	who.gun.transform = hand.affine_inverse() * Transform3D(turn, fist - turn * fist) * hand * _lies
	# The other arm comes up as a guard.
	_blend("_l", TUCKED, TUCKED, 0.0, up * home)
	_palm_in(up * home)

## The left hand draws the pump back and pushes it home, at the same moments as the player's own.
func _work_pump() -> void:
	_on = ""
	var back: float = smoothstep(0.20, 0.33, bolting) * (1.0 - smoothstep(0.38, 0.54, bolting))
	_slide("l", _pose(id, _step(), {"l": ["fore", Vector3(0, 0, PUMP)]}), back)
	_move_part(Transform3D(Basis.IDENTITY, -Weapons._vec(Hold.meta(id)["forward"]).normalized() * PUMP * back))

## The bolt or the pump, on its way out of the gun and back.
func _move_part(at: Transform3D) -> void:
	var part: Node3D = who.gun.get_node_or_null("moves")
	if part:
		part.transform = at

func _shut() -> void:
	_move_part(Transform3D.IDENTITY)

## The right hand leaves the grip and closes round the knob: up, back, home and down, at the same moments as the player's own. The rifle stays
## where it is, at the shoulder and in the left hand.
func _work_bolt() -> void:
	_on = ""
	var out: float = smoothstep(0.05, 0.24, bolting) * (1.0 - smoothstep(1.14, 1.34, bolting))
	var there: float = smoothstep(0.17, 0.36, bolting) * (1.0 - smoothstep(1.02, 1.21, bolting))
	var lift: float = smoothstep(0.36, 0.46, bolting) * (1.0 - smoothstep(0.92, 1.02, bolting))
	var back: float = smoothstep(0.46, 0.60, bolting) * (1.0 - smoothstep(0.76, 0.92, bolting))
	var hand: int = who.skeleton.find_bone("hand_r")
	var was: Transform3D = who.skeleton.get_bone_global_pose(hand)
	var m: Dictionary = Hold.meta(id)
	var knob: Vector3 = Weapons._vec(m["bolt"])
	var up: Vector3 = Weapons.bolt_place(m, 1.0, 0.0) * knob - knob
	_slide("r", _pose(id, _step(), {"r": ["knob", ASIDE]}), out)   # round the knob, not through it
	_slide("r", _pose(id, _step(), {"r": ["knob", Vector3.ZERO]}), there)
	if lift > 0.0:
		_slide("r", _pose(id, _step(), {"r": ["knob", up]}), there * lift)
	if back > 0.0:
		_slide("r", _pose(id, _step(), {"r": ["knob", up + Vector3(0, 0, PULL)]}), there * back)
	who.gun.transform = who.skeleton.get_bone_global_pose(hand).affine_inverse() * was * _lies
	_move_part(Weapons.bolt_place(m, lift, PULL * back))

func _throw() -> void:
	_on = ""
	var back: float = smoothstep(0.18, PIN * 0.92, throwing)
	if back <= 0.0:
		return
	var go: float = smoothstep(PIN, RELEASE, throwing)
	var on: float = smoothstep(RELEASE, RELEASE + 0.20, throwing)
	var home: float = 1.0 - smoothstep(RELEASE + 0.20, THROW, throwing)
	if on > 0.0:
		_blend("_r", LOW_GO if low else LET_GO, LOW_FOLLOW if low else FOLLOW, on, home)
	else:
		_blend("_r", LOW_SWING if low else BACKSWING, LOW_GO if low else LET_GO, go, back)
	_blend("_l", POINT, TUCKED, go, back * home)
	# The wrist goes on in the line of the forearm, and the fingers open when the grenade leaves them.
	_loosen("r", back * home, smoothstep(RELEASE - 0.03, RELEASE + 0.05, throwing) * home)
	_loosen("l", back * home, back * home)
	_palm_in(back * home)

## The palm of the left hand faces inwards.
func _palm_in(by: float) -> void:
	var fore: int = who.skeleton.find_bone("lowerarm_l")
	var along: Vector3 = who.skeleton.get_bone_rest(who.skeleton.find_bone("hand_l")).origin.normalized()
	who.skeleton.set_bone_pose_rotation(fore, who.skeleton.get_bone_pose_rotation(fore) * Quaternion(along, PALM * by))

## Turns a hand and its fingers towards those of a hand that holds nothing.
func _loosen(side: String, wrist: float, fingers: float) -> void:
	var empty: Array[Quaternion] = _pose(Hold.NOTHING, 0)
	var n: int = SIDE
	var first: int = 0 if side == "l" else n
	for i: int in range(2, n):
		var by: float = wrist if i == 2 else fingers
		var b: int = _bones[first + i]
		who.skeleton.set_bone_pose_rotation(b, who.skeleton.get_bone_pose_rotation(b).slerp(empty[first + i], by))
	# No drooping hand: its middle finger goes on where the forearm points.
	var hand: int = _bones[first + 2]
	var now: Quaternion = who.skeleton.get_bone_pose_rotation(hand)
	var ahead: Vector3 = who.skeleton.get_bone_rest(hand).origin.normalized()
	var finger: Vector3 = now * who.skeleton.get_bone_rest(who.skeleton.find_bone("middle_01_" + side)).origin.normalized()
	who.skeleton.set_bone_pose_rotation(hand, Quaternion.IDENTITY.slerp(Quaternion(finger, ahead), 0.85 * wrist) * now)

## From where the grip has the arm to somewhere between two ways.
func _blend(side: String, a: Array[Vector3], b: Array[Vector3], k: float, amount: float) -> void:
	if amount <= 0.0:
		return
	var s: Skeleton3D = who.skeleton
	var upper: int = s.find_bone("upperarm" + side)
	var lower: int = s.find_bone("lowerarm" + side)
	var was: Array[Quaternion] = [s.get_bone_pose_rotation(upper), s.get_bone_pose_rotation(lower)]
	_arm(side, a, b, k, 1.0)
	s.set_bone_pose_rotation(upper, was[0].slerp(s.get_bone_pose_rotation(upper), amount))
	s.set_bone_pose_rotation(lower, was[1].slerp(s.get_bone_pose_rotation(lower), amount))
