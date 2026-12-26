class_name ViewHands
extends Node3D
## The player's own arms. Each hand gets a place and a grip; the elbow and the shoulder follow.
## Grips are solved in tools/blender/hands.py: every finger is closed until it touches the part it holds.

const FINGERS: Array[String] = ["index_01", "index_02", "index_03", "middle_01", "middle_02", "middle_03", "ring_01", "ring_02", "ring_03", "pinky_01", "pinky_02", "pinky_03", "thumb_01", "thumb_02", "thumb_03"]
const POLE: Dictionary = {"r": Vector3(0.55, -0.80, 0.30), "l": Vector3(-0.50, -0.85, 0.10)}

## One hand at one moment: where the wrist is, and how each finger joint is turned.
class Pose:
	var at: Transform3D
	var fingers: Array[Quaternion] = []
	func moved(by: Transform3D) -> Pose:
		var p: Pose = Pose.new()
		p.at = by * at
		p.fingers = fingers
		return p

var skeleton: Skeleton3D
var mesh: MeshInstance3D
var grips: Dictionary = {}      # weapon -> name -> Pose, in the space of the camera
var tuck: float = 0.0           # 1: the right elbow is tucked in, for a knife and while aiming
var _open: Array[Quaternion] = []
var _press: Array[Quaternion] = []
var _bone: Dictionary = {}
var _arm: Dictionary = {}
static var HALF: Basis = Basis(Vector3.UP, PI)

func setup(look: Material) -> void:
	var model: Node3D = (load("res://assets/hands.glb") as PackedScene).instantiate()
	add_child(model)
	model.rotation.y = PI   # files look backwards
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	mesh = model.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.material_override = look
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/grips.json"))
	for side: String in ["l", "r"]:
		_bone[side] = {"upper": skeleton.find_bone("upperarm_" + side), "lower": skeleton.find_bone("lowerarm_" + side), "hand": skeleton.find_bone("hand_" + side), "fingers": []}
		for f: String in FINGERS:
			_bone[side]["fingers"].append(skeleton.find_bone("%s_%s" % [f, side]))
		var a: Dictionary = data["arms"][side]
		var shoulder: Vector3 = _point(a["shoulder"])
		var elbow: Vector3 = _point(a["elbow"])
		var wrist: Vector3 = _point(a["wrist"])
		var lower: Basis = HALF * Basis(_turn(a["lower"]))
		_arm[side] = {"shoulder": shoulder, "upper": HALF * Basis(_turn(a["upper"])), "lower": lower,
			"up_dir": (elbow - shoulder).normalized(), "low_dir": (wrist - elbow).normalized(), "l1": shoulder.distance_to(elbow), "l2": elbow.distance_to(wrist),
			"twist": lower.inverse() * (HALF * Basis(_turn(a["hand"])))}
	data.erase("arms")
	for id: String in data:
		grips[id] = {}
		for k: String in data[id]:
			var g: Dictionary = data[id][k]
			var p: Pose = Pose.new()
			p.at = Transform3D(HALF * Basis(_turn(g["turn"])), _point(g["at"]))
			for f: String in FINGERS:
				p.fingers.append(_turn(g["fingers"][f]))
			grips[id][k] = p
	# The rest pose is a relaxed open hand. A finger bends around the axis between open and closed.
	var closed: Pose = grips["ironhorn"]["handle"]
	for i: int in FINGERS.size():
		var rest: Quaternion = skeleton.get_bone_rest(_bone["r"]["fingers"][i]).basis.get_rotation_quaternion()
		_open.append(rest)
		var bend: Quaternion = rest.inverse() * closed.fingers[i]
		_press.append(Quaternion(bend.get_axis().normalized(), {1: 0.10, 2: 0.17}.get(i, 0.0)))

static func _turn(a: Array) -> Quaternion:
	return Quaternion(a[0], a[1], a[2], a[3]).normalized()

static func _point(a: Array) -> Vector3:
	return HALF * Vector3(a[0], a[1], a[2])

## Between two poses. The hand opens on the way when it has far to go.
func blend(a: Pose, b: Pose, k: float, arc: Vector3 = Vector3.ZERO, open: float = 1.0) -> Pose:
	if k <= 0.0:
		return a
	if k >= 1.0:
		return b
	var p: Pose = Pose.new()
	var hump: float = sin(k * PI)
	p.at = Transform3D(Basis(a.at.basis.get_rotation_quaternion().slerp(b.at.basis.get_rotation_quaternion(), k)), a.at.origin.lerp(b.at.origin, k) + arc * hump)
	var wide: float = hump * open * 0.75 * smoothstep(0.02, 0.12, a.at.origin.distance_to(b.at.origin))
	for i: int in FINGERS.size():
		p.fingers.append(a.fingers[i].slerp(b.fingers[i], k).slerp(_open_of(i), wide))
	return p

func _open_of(i: int) -> Quaternion:
	return _open[i]

func opened(a: Pose, k: float) -> Pose:
	var p: Pose = Pose.new()
	p.at = a.at
	for i: int in FINGERS.size():
		p.fingers.append(a.fingers[i].slerp(_open[i], k))
	return p

## The left forearm held across the face, palm outwards.
func before_eyes(drift: Vector3) -> Pose:
	var known: Pose = grips["swiftlet"]["mag"]
	var p: Pose = Pose.new()
	var now: Basis = _hand_frame(Vector3(0.90, 0.30, -0.12), Vector3(0.10, -0.25, -1.0)) * _hand_frame(Vector3(0.22, -0.12, -0.95), Vector3(1.0, 0.05, 0.20)).inverse()
	p.at = Transform3D(now * known.at.basis, Vector3(0.045, 0.005, -0.265) + drift)
	for i: int in FINGERS.size():
		p.fingers.append(known.fingers[i].slerp(_open[i], 0.72))
	return p

func _hand_frame(fingers: Vector3, palm: Vector3) -> Basis:
	var f: Vector3 = fingers.normalized()
	var n: Vector3 = (palm - f * palm.dot(f)).normalized()
	return Basis(f, n, f.cross(n))

## The index finger squeezes the trigger.
func squeezed(a: Pose, k: float) -> Pose:
	if k < 0.01:
		return a
	var p: Pose = Pose.new()
	p.at = a.at
	p.fingers = a.fingers.duplicate()
	for i: int in [1, 2]:
		p.fingers[i] = a.fingers[i] * Quaternion.IDENTITY.slerp(_press[i], k)
	return p

## Bends one arm so that its hand is where the pose says. Everything is in the space of the camera.
func put(side: String, pose: Pose) -> void:
	var a: Dictionary = _arm[side]
	var b: Dictionary = _bone[side]
	var wrist: Vector3 = pose.at.origin
	var from: Vector3 = a["shoulder"]
	var l1: float = a["l1"]
	var l2: float = a["l2"]
	var way: Vector3 = wrist - from
	var far: float = way.length()
	var reach: float = (l1 + l2) * 0.985
	if far > reach:
		from += way * ((far - reach) / far)   # the shoulder comes along
		way = wrist - from
		far = reach
	way /= far
	var along: float = (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var out: float = sqrt(maxf(0.0, l1 * l1 - along * along))
	var pole: Vector3 = (POLE[side] as Vector3).lerp(Vector3(0.36, -1.0, 0.10), tuck if side == "r" else 0.0)
	pole = (pole - way * pole.dot(way)).normalized()
	var elbow: Vector3 = from + way * along + pole * out
	var upper: Basis = Basis(Quaternion(a["up_dir"], (elbow - from).normalized())) * (a["upper"] as Basis)
	var low: Vector3 = (wrist - elbow).normalized()
	var lower: Basis = Basis(Quaternion(a["low_dir"], low)) * (a["lower"] as Basis)
	# The forearm turns with the hand, as the two bones in it do.
	var off: Quaternion = (pose.at.basis * (lower * (a["twist"] as Basis)).inverse()).get_rotation_quaternion()
	var roll: float = 2.0 * atan2(Vector3(off.x, off.y, off.z).dot(low), off.w)
	lower = Basis(low, wrapf(roll, -PI, PI) * 0.9) * lower
	var into: Basis = HALF
	var root: Transform3D = skeleton.get_bone_global_rest(0)
	skeleton.set_bone_pose_position(b["upper"], root.affine_inverse() * (into * from))
	_turn_to(b["upper"], root.basis, into * upper)
	_turn_to(b["lower"], into * upper, into * lower)
	skeleton.set_bone_pose_position(b["lower"], (into * upper).inverse() * (into * (elbow - from)))
	_turn_to(b["hand"], into * lower, into * pose.at.basis)
	skeleton.set_bone_pose_position(b["hand"], (into * lower).inverse() * (into * (wrist - elbow)))
	for i: int in FINGERS.size():
		skeleton.set_bone_pose_rotation(b["fingers"][i], pose.fingers[i])

func _turn_to(bone: int, parent: Basis, now: Basis) -> void:
	skeleton.set_bone_pose_rotation(bone, (parent.inverse() * now).orthonormalized().get_rotation_quaternion())
