class_name Shoulder
extends RefCounted
## A gun on its way from the carrying hands (0) over the ready position (1: stock in the shoulder, muzzle down, head up) to the sights
## (2: cheek on the stock, the eye exactly on the line of the sights).
## The numbers were searched for with the eye on the line, the stock in the shoulder and straight wrists as the goal; see docs/Tools.md.

const CARRIED: float = 0.0
const READY: float = 1.0
const SIGHTS: float = 2.0
## way: how far the gun points to the left of the chest, lifted from it, and rolled. out: how far the elbows stand out. ease: how far a hand may
## turn on its grip. neck, head: forward and to the right. blade: how far the right shoulder rises and comes forward. All in degrees.
## eye: metres from the eye to the rear sight. butt: from the rear sight back to the stock, and down to its middle.
const AIM: Dictionary = {
	"ironhorn": {"way": Vector3(40.7, 11.5, 2.8), "out": Vector2(65, 45), "neck": Vector2(38.0, 13.7), "head": Vector2(13.1, 19.7), "blade": Vector2(13.9, -14.3), "eye": 0.243, "butt": Vector2(0.388, 0.118)},
	"swiftlet": {"way": Vector3(36.8, 17.5, 3.2), "out": Vector2(58, 45), "neck": Vector2(38.0, 14.9), "head": Vector2(20.0, 22.0), "blade": Vector2(16.0, -16.5), "eye": 0.189, "butt": Vector2(0.331, 0.085)},
	"bulkhead": {"way": Vector3(40.9, 17.4, 3.3), "out": Vector2(65, 45), "neck": Vector2(38.0, 14.7), "head": Vector2(13.2, 20.5), "blade": Vector2(13.5, -17.4), "eye": 0.248, "butt": Vector2(0.400, 0.105)},
	"heron": {"way": Vector3(42.0, 8.7, 2.1), "out": Vector2(65, 45), "neck": Vector2(38.0, 11.0), "head": Vector2(10.7, 17.1), "blade": Vector2(9.0, -16.7), "eye": 0.239, "butt": Vector2(0.409, 0.145)},
	"tern": {"way": Vector3(13.2, 10.7, 2.7), "out": Vector2(24, 37), "neck": Vector2(20.9, 2.2), "head": Vector2(7.1, 5.5), "blade": Vector2(3.8, -3.5), "eye": 0.428, "butt": Vector2(-0.120, 0.200)},
}
## The ready position. way, out, ease: as above. down: from where the stock is while aiming, in metres (left, up, ahead).
const WAIT: Dictionary = {
	"ironhorn": {"way": Vector3(42.5, -12.5, -1.4), "out": Vector2(64, 25), "down": Vector3(-0.001, -0.094, 0.018)},
	"swiftlet": {"way": Vector3(40.6, -5.4, -0.7), "out": Vector2(60, 28), "down": Vector3(-0.005, -0.102, 0.021)},
	"bulkhead": {"way": Vector3(43.6, -5.6, -1.2), "out": Vector2(70, 30), "down": Vector3(-0.003, -0.094, 0.029)},
	"heron": {"way": Vector3(43.7, -15.3, -1.3), "out": Vector2(66, 25), "down": Vector3(-0.002, -0.086, 0.017)},
	"tern": {"way": Vector3(12.3, -14.0, 2.0), "out": Vector2(26, 44), "down": Vector3(0.001, -0.211, 0.040)},
}
## From carried to the sights per second: a small gun is there sooner than a long one.
const PACE: Dictionary = {"tern": 7.0, "swiftlet": 6.5, "ironhorn": 5.6, "bulkhead": 5.2, "heron": 3.6}
const LEAN: float = 0.09         # radians that the chest leans ahead at the ready

## Where the gun is raised to when it is fired without the sights, on its way from the ready to them: nearly all the way, just under the eye.
## Any lower, and the chest had to lean back to level the gun.
static func half_up(id: String) -> float:
	return 0.82 if id == "tern" else 0.84

static var _places: Dictionary = {}

static func can_aim(id: String) -> bool:
	return AIM.has(id)

## How much of the way to the sights is done, for all that belongs to aiming alone.
static func on_sights(p: float) -> float:
	return smoothstep(0.0, 1.0, p - READY)

## Radians that the gun points to the left of the body: a shooter stands turned to the right of it.
static func turned(id: String, p: float) -> float:
	return deg_to_rad((AIM[id]["way"] as Vector3).x) * smoothstep(0.0, 1.0, minf(p, 1.0)) if AIM.has(id) else 0.0

static func _neck(a: Dictionary) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad((a["neck"] as Vector2).x)) * Basis(Vector3.BACK, deg_to_rad((a["neck"] as Vector2).y))

## The head on the stock, seen from the chest.
static func _head(a: Dictionary) -> Basis:
	var way: Vector3 = a["way"]
	return Basis(Vector3.UP, deg_to_rad(way.x)) * Basis(Vector3.RIGHT, deg_to_rad((a["head"] as Vector2).x - way.y)) * Basis(Vector3.BACK, deg_to_rad((a["head"] as Vector2).y))

static func _blade(who: PerfWalker, a: Dictionary, k: float) -> void:
	who.pose_by("clavicle_r", Basis(Vector3.UP, deg_to_rad((a["blade"] as Vector2).y) * k) * Basis(Vector3.BACK, -deg_to_rad((a["blade"] as Vector2).x) * k))

## The three places of a gun for this body, whose back must be straight now. Every face is a little different, so the eye is asked.
static func places(who: PerfWalker, id: String) -> Array:
	var s: Skeleton3D = who.skeleton
	var key: String = "%s %s" % [s.get_bone_rest(s.find_bone("eye_r")).origin + s.get_bone_rest(s.find_bone("head")).origin, id]
	if _places.has(key):
		return _places[key]
	var a: Dictionary = AIM[id]
	var neck: Basis = _neck(a)
	var bones: Array[int] = [s.find_bone("neck_01"), s.find_bone("head")]
	var kept: Array[Quaternion] = [s.get_bone_pose_rotation(bones[0]), s.get_bone_pose_rotation(bones[1])]
	who.pose_by("neck_01", neck)
	who.pose_by("head", neck.inverse() * _head(a))
	var eye: Vector3 = s.get_bone_global_pose(s.find_bone("eye_r")).origin
	for i: int in 2:
		s.set_bone_pose_rotation(bones[i], kept[i])
	var m: Dictionary = Hold.meta(id)
	var ahead: Vector3 = Weapons._vec(m["forward"])
	var sight: Vector3 = Weapons._vec(m["sight"])
	var butt: Vector2 = a["butt"]
	var up: Array = [Vector3.ZERO, a["way"], a["out"]]
	up[0] = eye - Hold.frame(id, up) * (sight - ahead * float(a["eye"]))
	# At the ready the stock stays at the shoulder, a hand's width lower, and the gun hangs down from there.
	var stock: Vector3 = sight - ahead * butt.x - Weapons._vec(m["up"]) * butt.y
	var r: Dictionary = WAIT[id]
	var ready: Array = [Vector3.ZERO, r["way"], r["out"]]
	ready[0] = Hold.frame(id, up) * stock + (r["down"] as Vector3) - Hold.frame(id, ready) * stock
	var carried: Array = Hold.PLACE[id].duplicate()
	_places[key] = [carried, ready, up]
	return _places[key]

## One smooth curve through the three places.
static func place(who: PerfWalker, id: String, p: float) -> Array:
	var all: Array = places(who, id)
	var a: float = (p - 1.0) * (p - 2.0) * 0.5
	var b: float = p * (2.0 - p)
	var c: float = p * (p - 1.0) * 0.5
	var now: Array = []
	for i: int in 3:
		now.append(all[0][i] * a + all[1][i] * b + all[2][i] * c)
	return now

## The chest turned a little further, so that a gun that is not at the eye points where it has to all the same. by: 0 to 1, how much of it.
static func levelled(who: PerfWalker, id: String, p: float, chest: Basis, pitch: float, by: float) -> Basis:
	if by <= 0.0:
		return chest
	var way: Vector3 = place(who, id, p)[1]
	var points: Vector3 = chest * (Basis(Vector3.UP, deg_to_rad(way.x)) * Basis(Vector3.RIGHT, -deg_to_rad(way.y))).z
	var side: Vector3 = Vector3.UP.cross(points).normalized()
	var aside: float = angle_difference(atan2(points.x, points.z), turned(id, p))
	return Basis(Vector3.UP, aside * by) * Basis(side, (asin(clampf(points.y, -1.0, 1.0)) - pitch) * by) * chest

## Both arms around the gun, and the right shoulder behind it. The back has to be straight. Returns how far the hands are off, in metres.
static func hold(who: PerfWalker, id: String, p: float, other: Dictionary = {}) -> float:
	if not AIM.has(id):
		return Hold.take(who.skeleton, id, [], other)
	_blade(who, AIM[id], clampf(p * 0.5, 0.0, 1.0))
	return Hold.take(who.skeleton, id, place(who, id, p), other)

## The chest brings the gun to where it has to point, and the head goes down to the stock. pitch: radians that the gun is lifted.
## cheek: 0 to 1, how much of the way to the stock the head may go. breath: radians. chest: what the legs have made of it.
static func brace(who: PerfWalker, id: String, p: float, pitch: float, chest: Basis, cheek: float = 1.0, breath: Vector2 = Vector2.ZERO) -> Array[Basis]:
	var a: Dictionary = AIM[id]
	var way: Vector3 = a["way"]
	var near: float = smoothstep(0.0, 1.0, minf(p, 1.0))
	var k: float = on_sights(p)
	var left: float = deg_to_rad(way.x)
	var side: Vector3 = Basis(Vector3.UP, left) * Vector3.RIGHT
	var q: Quaternion = chest.get_rotation_quaternion().slerp(Basis(Vector3.RIGHT, LEAN - pitch * 0.5).get_rotation_quaternion(), 0.55 * near)
	q = q.slerp((Basis(Vector3.UP, breath.x) * Basis(side, deg_to_rad(way.y) - pitch - breath.y)).get_rotation_quaternion(), k)
	chest = Basis(q)
	var level: Basis = Basis(Vector3.UP, left * 0.9 * near) * Basis(Vector3.RIGHT, -pitch * 0.8 * near)
	k = smoothstep(0.25, 1.0, p - READY) * cheek      # the gun comes first, the head follows
	var head: Basis = Basis(level.get_rotation_quaternion().slerp((chest * _head(a)).get_rotation_quaternion(), k))
	var neck: Basis = Basis(Quaternion.IDENTITY.slerp(_neck(a).get_rotation_quaternion(), k))
	who.pose_by("neck_01", neck)
	return [chest, (chest * neck).transposed() * head]
