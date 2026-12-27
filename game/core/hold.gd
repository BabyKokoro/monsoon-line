class_name Hold
extends RefCounted
## Puts any weapon into the hands of a whole body. The grips are the ones of the player's own hands (assets/grips.json):
## there the weapon is seen from the eyes, here that whole picture is moved in front of the chest of the body.

const NOTHING: String = ""
## Where the middle of the thing is, seen from the body (left, up, forward), and where it points: turned to the left, lifted, rolled.
const PLACE: Dictionary = {
	"ironhorn": [Vector3(-0.095, 1.225, 0.265), Vector3(25, -10, 0)], "swiftlet": [Vector3(-0.080, 1.235, 0.310), Vector3(17, -9, 0)],
	"bulkhead": [Vector3(-0.085, 1.215, 0.310), Vector3(20, -10, 0)], "heron": [Vector3(-0.090, 1.215, 0.315), Vector3(22, -8, 0)],
	"tern": [Vector3(-0.030, 1.275, 0.405), Vector3(4, -20, 0)],
	"kelp_knife": [Vector3(-0.190, 1.150, 0.360), Vector3(16, -28, 0)],
	"squall": [Vector3(-0.185, 1.180, 0.330), Vector3(20, 10, 0)], "fogbank": [Vector3(-0.185, 1.180, 0.330), Vector3(20, 10, 0)],
	"whiteout": [Vector3(-0.185, 1.180, 0.330), Vector3(20, 10, 0)], "parrot": [Vector3(-0.185, 1.180, 0.330), Vector3(20, 10, 0)],
}
const POLE: Dictionary = {"r": Vector3(-0.62, -0.80, -0.25), "l": Vector3(0.55, -0.85, -0.05)}   # where the elbows go
const HANG: Dictionary = {"r": [Vector3(-0.17, -1.0, 0.02), Vector3(-0.06, -1.0, 0.26)], "l": [Vector3(0.17, -1.0, 0.02), Vector3(0.06, -1.0, 0.26)]}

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

static func _name_of(id: String) -> String:
	return Weapons.HANDS_OF.get(id, id)

## The picture seen by the eyes, moved in front of this body.
static func frame(id: String) -> Transform3D:
	_load()
	var at: Vector3 = PLACE[id][0]
	var way: Vector3 = PLACE[id][1]
	var m: Dictionary = _meta[_name_of(id)]
	var turn: Basis = Basis(Vector3.UP, PI + deg_to_rad(way.x)) * Basis(Vector3.RIGHT, deg_to_rad(way.y)) * Basis(Vector3.BACK, deg_to_rad(way.z))
	return Transform3D(turn, at - turn * Vector3(m["middle"][0], m["middle"][1], m["middle"][2]))

## A skeleton that was made in this very frame does not take the pose over yet, so call it again in the next frames.
## Bends both arms around the thing and returns how far the hands are from where they should be, in metres.
static func take(skeleton: Skeleton3D, id: String) -> float:
	_load()
	var worst: float = 0.0
	var by: Transform3D = frame(id) if id != NOTHING else Transform3D(ViewHands.HALF, Vector3.ZERO)
	var grips: Dictionary = _grips[_name_of(id)] if id != NOTHING else {}
	for side: String in ["r", "l"]:
		var key: String = "hold" if side == "r" else "fore"
		if grips.has(key):
			var g: Dictionary = grips[key]
			var hand: Transform3D = by * Transform3D(ViewHands.HALF * Basis(ViewHands._turn(g["turn"])), ViewHands._point(g["at"]))
			worst = maxf(worst, _reach(skeleton, side, hand, by.basis))
			for f: String in ViewHands.FINGERS:
				skeleton.set_bone_pose_rotation(skeleton.find_bone("%s_%s" % [f, side]), ViewHands._turn(g["fingers"][f]))
		else:
			_hang(skeleton, side)
	return worst

static func _reach(skeleton: Skeleton3D, side: String, hand: Transform3D, seen: Basis) -> float:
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
	var pole: Vector3 = POLE[side]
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
	var closed: Dictionary = _grips["grenade"]["hold"] if side == "r" else _grips["ironhorn"]["fore"]
	for i: int in ViewHands.FINGERS.size():
		skeleton.set_bone_pose_rotation(skeleton.find_bone("%s_%s" % [ViewHands.FINGERS[i], side]), (_open[side][i] as Quaternion).slerp(ViewHands._turn(closed["fingers"][ViewHands.FINGERS[i]]), 0.38))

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
