class_name Hold
extends RefCounted
## Puts any weapon into the hands of a whole body. The grips are the ones of the player's own hands (assets/grips.json):
## there the weapon is seen from the eyes, here that whole picture is moved in front of the chest of the body.

const NOTHING: String = ""
## Where the middle of the thing is, seen from the body (left, up, forward), where it points (turned to the left, lifted, rolled),
## and how far the right and the left elbow stand out from the body, in degrees. Chosen together so that every wrist goes on in the line
## of its forearm: more than 30 degrees looks broken, and the play test does not allow it. Measure with: sh tools/dev/shoot.sh wrists
const PLACE: Dictionary = {
	"ironhorn": [Vector3(-0.100, 1.204, 0.259), Vector3(26, -7, -1), Vector2(43, 32)], "swiftlet": [Vector3(-0.088, 1.195, 0.304), Vector3(21, -4, -2), Vector2(41, 32)],
	"bulkhead": [Vector3(-0.096, 1.171, 0.297), Vector3(24, -3, -4), Vector2(61, 30)], "heron": [Vector3(-0.100, 1.185, 0.302), Vector3(26, -1, -3), Vector2(63, 36)],
	"tern": [Vector3(-0.090, 1.300, 0.560), Vector3(14, -4, -5), Vector2(15, 29)],
	"kelp_knife": [Vector3(-0.197, 1.123, 0.360), Vector3(36, 6, 0), Vector2(36, 32)],
	"squall": [Vector3(-0.178, 1.216, 0.332), Vector3(15, 6, 1), Vector2(39, 32)], "fogbank": [Vector3(-0.178, 1.216, 0.332), Vector3(15, 6, 1), Vector2(39, 32)],
	"whiteout": [Vector3(-0.178, 1.216, 0.332), Vector3(15, 6, 1), Vector2(39, 32)], "parrot": [Vector3(-0.178, 1.216, 0.332), Vector3(15, 6, 1), Vector2(39, 32)],
	"c4": [Vector3(0.0, 1.14, 0.44), Vector3(0, -36, 0), Vector2(8, 8)],
}
## Empty hands: the way of the upper arm and of the forearm. Nearly one line, with the elbow a little loose.
const HANG: Dictionary = {"r": [Vector3(-0.29, -1.0, 0.0), Vector3(-0.25, -1.0, 0.08)], "l": [Vector3(0.29, -1.0, 0.0), Vector3(0.25, -1.0, 0.08)]}
const STRAIGHT: float = deg_to_rad(12.0)   # a wrist at the side of the case may bend this far along it
## Degrees that the three joints of a finger bend in a hand that does nothing: most at the ring finger.
const LOOSE: Dictionary = {"index": [14.0, 22.0, 12.0], "middle": [18.0, 27.0, 15.0], "ring": [20.0, 28.0, 15.0], "pinky": [18.0, 22.0, 12.0], "thumb": [4.0, 8.0, 12.0]}

const EASY: float = 16.0         # degrees that a wrist bends without anybody noticing

static var in_hand: Transform3D  # how the thing lay in the right hand after the last take()
static var _grips: Dictionary = {}
static var _arms: Dictionary = {}
static var _open: Dictionary = {}
static var _meta: Dictionary = {}
static var _meshes: Dictionary = {}
static var _looks: Dictionary = {}

static func _load() -> void:
	if not _grips.is_empty():
		return
	_grips = JSON.parse_string(FileAccess.get_file_as_string("res://assets/grips.json"))
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/viewmodels.json"))
	var model: Node = (load("res://assets/hands.glb") as PackedScene).instantiate()
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for side: String in ["l", "r"]:
		var a: Dictionary = _grips["arms"][side]
		var shoulder: Vector3 = ViewHands._point(a["shoulder"])
		var elbow: Vector3 = ViewHands._point(a["elbow"])
		var lower: Basis = ViewHands.HALF * Basis(ViewHands._turn(a["lower"]))
		_arms[side] = {"up_dir": (elbow - shoulder).normalized(), "low_dir": (ViewHands._point(a["wrist"]) - elbow).normalized(),
			"upper": ViewHands.HALF * Basis(ViewHands._turn(a["upper"])), "lower": lower, "twist": lower.inverse() * (ViewHands.HALF * Basis(ViewHands._turn(a["hand"])))}
		_open[side] = []
		for f: String in ViewHands.FINGERS:
			_open[side].append(bones.get_bone_rest(bones.find_bone("%s_%s" % [f, side])).basis.get_rotation_quaternion())
	model.free()

## Where the sights, the muzzle and the stock of a weapon are, seen from the eyes.
static func meta(id: String) -> Dictionary:
	_load()
	return _meta[_name_of(id)]

static func has_grip(id: String, key: String) -> bool:
	_load()
	return _grips[_name_of(id)].has(key)

static func _name_of(id: String) -> String:
	return Weapons.HANDS_OF.get(id, id)

## The picture seen by the eyes, moved in front of this body.
## place: another place than the usual one, see between().
static func frame(id: String, place: Array = []) -> Transform3D:
	_load()
	if place.is_empty():
		place = PLACE[id]
	var at: Vector3 = place[0]
	var way: Vector3 = place[1]
	var m: Dictionary = _meta[_name_of(id)]
	var turn: Basis = Basis(Vector3.UP, PI + deg_to_rad(way.x)) * Basis(Vector3.RIGHT, deg_to_rad(way.y)) * Basis(Vector3.BACK, deg_to_rad(way.z))
	return Transform3D(turn, at - turn * Vector3(m["middle"][0], m["middle"][1], m["middle"][2]))

## A skeleton that was made in this very frame does not take the pose over yet, so call it again in the next frames.
## Bends both arms around the thing and returns how far the hands are from where they should be, in metres.
## other: side -> another grip than the usual one and how far it is moved, as {"l": ["mag", Vector3.ZERO]} for the hand at the magazine.
static func take(skeleton: Skeleton3D, id: String, place: Array = [], other: Dictionary = {}) -> float:
	_load()
	if place.is_empty() and id != NOTHING:
		place = PLACE[id]
	var worst: float = 0.0
	var by: Transform3D = frame(id, place) if id != NOTHING else Transform3D(ViewHands.HALF, Vector3.ZERO)
	var grips: Dictionary = _grips[_name_of(id)] if id != NOTHING else {}
	for side: String in ["r", "l"]:
		var key: String = "hold" if side == "r" else "fore"
		var moved: Vector3 = Vector3.ZERO
		if other.has(side):
			key = other[side][0]
			moved = other[side][1]
		if grips.has(key):
			var g: Dictionary = grips[key]
			var hand: Transform3D = by * Transform3D(ViewHands.HALF * Basis(ViewHands._turn(g["turn"])), ViewHands._point(g["at"]) + moved)
			var out: float = deg_to_rad((place[2] as Vector2).x if side == "r" else (place[2] as Vector2).y)
			var pole: Vector3 = Vector3(-sin(out), -cos(out), -0.25) if side == "r" else Vector3(sin(out), -cos(out), -0.05)
			worst = maxf(worst, _reach(skeleton, side, hand, by.basis, pole))
			if place.size() > 3:
				hand = _settle(skeleton, side, hand, by.basis, pole, (place[3] as Vector2).x if side == "r" else (place[3] as Vector2).y)
			if side == "r":
				in_hand = hand.affine_inverse() * by
			for f: String in ViewHands.FINGERS:
				skeleton.set_bone_pose_rotation(skeleton.find_bone("%s_%s" % [f, side]), ViewHands._turn(g["fingers"][f]))
		else:
			_hang(skeleton, side)
	return worst

## A hand turns a little on the grip, towards where its forearm comes from, as every hand does with a stock at the cheek. most: degrees.
static func _settle(skeleton: Skeleton3D, side: String, hand: Transform3D, seen: Basis, pole: Vector3, most: float) -> Transform3D:
	var knuckle: Vector3 = skeleton.get_bone_rest(skeleton.find_bone("middle_01_" + side)).origin
	var was: Transform3D = hand
	for n: int in 3:
		var low: Vector3 = hand.origin - skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + side)).origin
		var palm: Vector3 = was.basis * knuckle
		var by: float = clampf(palm.angle_to(low) - deg_to_rad(EASY), 0.0, deg_to_rad(most))
		if by < 0.001:
			return hand
		var turn: Basis = Basis(palm.cross(low).normalized(), by)
		var pivot: Vector3 = was * (knuckle * 0.75)
		hand = Transform3D(turn * was.basis, pivot + turn * (was.origin - pivot))
		_reach(skeleton, side, hand, seen, pole)
	return hand

## The C4 in both hands while it is set. by: the picture seen by the eyes, in the space of the skeleton. typing: 0 both hands at the sides of the case,
## 1 the right one over the keys. key: where its finger is, seen from the 8. open: 0 to 1, the hands let go and move away by off (left, right).
## Returns how far the hands are from where they should be.
static func set_charge(skeleton: Skeleton3D, by: Transform3D, typing: float, key: Vector3, out: Vector2, open: float = 0.0, off: Vector3 = Vector3.ZERO) -> float:
	_load()
	var g: Dictionary = _grips["charge"]
	var worst: float = 0.0
	for side: String in ["r", "l"]:
		var k: float = typing if side == "r" else 0.0
		var a: Dictionary = g["hold" if side == "r" else "fore"]
		var b: Dictionary = g["press"]
		var at: Vector3 = ViewHands._point(a["at"]).lerp(ViewHands._point(b["at"]) + key, k)
		var turn: Quaternion = ViewHands._turn(a["turn"]).slerp(ViewHands._turn(b["turn"]), k)
		var hand: Transform3D = by * Transform3D(ViewHands.HALF * Basis(turn), at)
		var away: float = -1.0 if side == "r" else 1.0
		hand.origin += Vector3(off.x * away, off.y, off.z)
		var wide: float = deg_to_rad(out.x if side == "r" else out.y)
		var pole: Vector3 = Vector3(away * sin(wide), -cos(wide), -0.25)
		var far: float = _reach(skeleton, side, hand, by.basis, pole)
		# A hand at the side of the case turns along that side until it goes on from the forearm. So no wrist breaks when the arms come from above.
		var axis: Vector3 = by.basis.x.normalized()
		var knuckle: Vector3 = skeleton.get_bone_rest(skeleton.find_bone("middle_01_" + side)).origin
		for n: int in 3:
			var low: Vector3 = hand.origin - skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + side)).origin
			var palm: Vector3 = hand.basis * knuckle
			var turned: float = (palm - axis * palm.dot(axis)).signed_angle_to(low - axis * low.dot(axis), axis) * (1.0 - k)
			var over: float = signf(turned) * maxf(0.0, absf(turned) - STRAIGHT)
			var pivot: Vector3 = hand * knuckle
			hand = Transform3D(Basis(axis, over) * hand.basis, pivot + Basis(axis, over) * (hand.origin - pivot))
			far = _reach(skeleton, side, hand, by.basis, pole)
		worst = maxf(worst, far)
		for i: int in ViewHands.FINGERS.size():
			var f: String = ViewHands.FINGERS[i]
			var bent: Quaternion = ViewHands._turn(a["fingers"][f]).slerp(ViewHands._turn(b["fingers"][f]), k)
			skeleton.set_bone_pose_rotation(skeleton.find_bone("%s_%s" % [f, side]), bent.slerp(_open[side][i], open * 0.7))
	return worst

## From the pose that the arms have now towards hanging down.
static func let_hang(skeleton: Skeleton3D, k: float) -> void:
	_load()
	for side: String in ["r", "l"]:
		var bones: Array[int] = []
		for n: String in ["upperarm_", "lowerarm_", "hand_"]:
			bones.append(skeleton.find_bone(n + side))
		for f: String in ViewHands.FINGERS:
			bones.append(skeleton.find_bone("%s_%s" % [f, side]))
		var was: Array[Quaternion] = []
		for b: int in bones:
			was.append(skeleton.get_bone_pose_rotation(b))
		_hang(skeleton, side)
		for i: int in bones.size():
			skeleton.set_bone_pose_rotation(bones[i], was[i].slerp(skeleton.get_bone_pose_rotation(bones[i]), k))

static func _reach(skeleton: Skeleton3D, side: String, hand: Transform3D, seen: Basis, pole: Vector3) -> float:
	var a: Dictionary = _arms[side]
	var upper_bone: int = skeleton.find_bone("upperarm_" + side)
	var lower_bone: int = skeleton.find_bone("lowerarm_" + side)
	var hand_bone: int = skeleton.find_bone("hand_" + side)
	var from: Vector3 = skeleton.get_bone_global_pose(upper_bone).origin
	var l1: float = skeleton.get_bone_rest(lower_bone).origin.length()
	var l2: float = skeleton.get_bone_rest(hand_bone).origin.length()
	var way: Vector3 = hand.origin - from
	var far: float = minf(way.length(), (l1 + l2) * 0.995)
	way = way.normalized()
	var along: float = (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	pole = (pole - way * pole.dot(way)).normalized()
	var elbow: Vector3 = from + way * along + pole * sqrt(maxf(0.0, l1 * l1 - along * along))
	var upper: Basis = _along(seen, a, "up_dir", "upper", (elbow - from).normalized())
	var low: Vector3 = (from + way * far - elbow).normalized()
	var lower: Basis = _along(seen, a, "low_dir", "lower", low)
	# The forearm turns with the hand, and the upper arm a little with the forearm.
	var off: Quaternion = (hand.basis * (lower * (a["twist"] as Basis)).inverse()).get_rotation_quaternion()
	var roll: float = wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(low), off.w), -PI, PI)
	lower = Basis(low, roll * 0.85) * lower
	_turn_bone(skeleton, upper_bone, _above(skeleton, side), upper)
	_turn_bone(skeleton, lower_bone, upper, lower)
	_turn_bone(skeleton, hand_bone, lower, hand.basis)
	return (from + way * far).distance_to(hand.origin)

static func _hang(skeleton: Skeleton3D, side: String) -> void:
	var a: Dictionary = _arms[side]
	var seen: Basis = ViewHands.HALF
	var lower: Basis = _along(seen, a, "low_dir", "lower", (HANG[side][1] as Vector3).normalized())
	var upper: Basis = _along(seen, a, "up_dir", "upper", (HANG[side][0] as Vector3).normalized())
	# The hand goes on where the forearm ends, the thumb to the front and the palm to the leg.
	var hand: int = skeleton.find_bone("hand_" + side)
	var fingers: Vector3 = skeleton.get_bone_rest(skeleton.find_bone("middle_01_" + side)).origin.normalized()
	var across: Vector3 = skeleton.get_bone_rest(skeleton.find_bone("index_01_" + side)).origin - skeleton.get_bone_rest(skeleton.find_bone("pinky_01_" + side)).origin
	across = (across - fingers * across.dot(fingers)).normalized()
	var down: Vector3 = ((HANG[side][1] as Vector3).normalized() + Vector3(0, -0.25, 0)).normalized()
	var ahead: Vector3 = Vector3(-0.25 if side == "l" else 0.25, 0, 1)
	ahead = (ahead - down * ahead.dot(down)).normalized()
	var now: Basis = Basis(down, ahead, down.cross(ahead)) * Basis(fingers, across, fingers.cross(across)).transposed()
	var low: Vector3 = (HANG[side][1] as Vector3).normalized()
	var off: Quaternion = (now * (lower * (a["twist"] as Basis)).inverse()).get_rotation_quaternion()
	lower = Basis(low, wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(low), off.w), -PI, PI) * 0.85) * lower
	_turn_bone(skeleton, skeleton.find_bone("upperarm_" + side), _above(skeleton, side), upper)
	_turn_bone(skeleton, skeleton.find_bone("lowerarm_" + side), upper, lower)
	_turn_bone(skeleton, hand, lower, now)
	# The hooked grips on the charging handles bend every joint straight, so they tell around which axis a finger closes.
	var hook: Dictionary = (_grips["ironhorn"]["handle"] if side == "r" else _grips["swiftlet"]["handle"])["fingers"]
	for i: int in ViewHands.FINGERS.size():
		var finger: String = ViewHands.FINGERS[i]
		var which: PackedStringArray = finger.split("_")
		var middle: int = ViewHands.FINGERS.find(which[0] + "_02")
		var bend: Quaternion = (_open[side][middle] as Quaternion).inverse() * ViewHands._turn(hook[which[0] + "_02"])
		var by: float = deg_to_rad(LOOSE[which[0]][which[1].to_int() - 1])
		skeleton.set_bone_pose_rotation(skeleton.find_bone("%s_%s" % [finger, side]), (_open[side][i] as Quaternion) * Quaternion(bend.get_axis().normalized(), by))

## How far a wrist is bent, in degrees: 0 when the hand goes on straight from the forearm.
static func wrist_bend(skeleton: Skeleton3D, side: String) -> float:
	var hand: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + side))
	var low: Vector3 = hand.origin - skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + side)).origin
	return rad_to_deg(low.angle_to(skeleton.get_bone_global_pose(skeleton.find_bone("middle_01_" + side)).origin - hand.origin))

## A bone turned from the way it lies in the file to the way it has to point.
static func _along(seen: Basis, a: Dictionary, was: String, basis: String, to: Vector3) -> Basis:
	return Basis(Quaternion((seen * (a[was] as Vector3)).normalized(), to)) * seen * (a[basis] as Basis)

## The shoulder blade, which the arm hangs on.
static func _above(skeleton: Skeleton3D, side: String) -> Basis:
	return skeleton.get_bone_global_pose(skeleton.get_bone_parent(skeleton.find_bone("upperarm_" + side))).basis.orthonormalized()

## The skeleton only knows its new bones in the next frame, so the parent is always given.
static func _turn_bone(skeleton: Skeleton3D, bone: int, parent: Basis, now: Basis) -> void:
	skeleton.set_bone_pose_rotation(bone, (parent.orthonormalized().inverse() * now.orthonormalized()).get_rotation_quaternion())

## One mesh of the whole weapon, seen from the eyes.
static func mesh_of(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		var model: Node = (load("res://assets/view_%s.glb" % Items.VIEW[id]) as PackedScene).instantiate()
		var tool: SurfaceTool = SurfaceTool.new()
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if not (String(m.name) == "mag" and Weapons.HANDLING[id]["kind"] == "shells"):
				tool.append_from(m.mesh, 0, Transform3D(ViewHands.HALF, Vector3.ZERO))
		_meshes[id] = tool.commit()
		model.free()
	return _meshes[id]

## The weapon itself, hanging on the right hand. Call it after take().
static func give(skeleton: Skeleton3D, id: String) -> MeshInstance3D:
	_load()
	var thing: MeshInstance3D = MeshInstance3D.new()
	thing.name = "held_" + id
	thing.mesh = mesh_of(id)
	if not _looks.has(id):
		_looks[id] = Weapons.look_of("view_" + str(Items.VIEW[id]), 0.12)
	thing.material_override = _looks[id]
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.bone_name = "hand_r"
	skeleton.add_child(holder)
	holder.add_child(thing)
	var g: Dictionary = _grips[_name_of(id)]["hold"]
	thing.transform = Transform3D(ViewHands.HALF * Basis(ViewHands._turn(g["turn"])), ViewHands._point(g["at"])).affine_inverse()
	return thing
