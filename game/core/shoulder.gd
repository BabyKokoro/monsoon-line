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
	"ironhorn": {"way": Vector3(36.0, 11.8, 0.9), "out": Vector2(65, 34), "ease": Vector2(24, 16), "neck": Vector2(38.0, 13.1), "head": Vector2(10.0, 17.1), "blade": Vector2(11.8, -10.5), "eye": 0.238, "butt": Vector2(0.388, 0.118)},
	"swiftlet": {"way": Vector3(35.0, 13.6, 1.2), "out": Vector2(65, 37), "ease": Vector2(24, 16), "neck": Vector2(38.0, 14.3), "head": Vector2(14.2, 20.3), "blade": Vector2(16.0, -12.0), "eye": 0.181, "butt": Vector2(0.331, 0.085)},
	"bulkhead": {"way": Vector3(33.0, 16.1, 0.9), "out": Vector2(65, 33), "ease": Vector2(24, 16), "neck": Vector2(38.0, 13.0), "head": Vector2(10.4, 17.2), "blade": Vector2(13.1, -8.6), "eye": 0.250, "butt": Vector2(0.400, 0.105)},
	"heron": {"way": Vector3(38.5, 14.8, 0.6), "out": Vector2(65, 45), "ease": Vector2(24, 16), "neck": Vector2(38.0, 12.4), "head": Vector2(8.0, 15.8), "blade": Vector2(4.9, -17.0), "eye": 0.219, "butt": Vector2(0.409, 0.145)},
	"tern": {"way": Vector3(10.3, 6.9, 0.9), "out": Vector2(26, 34), "ease": Vector2(24, 15), "neck": Vector2(15.8, 2.1), "head": Vector2(5.9, 5.2), "blade": Vector2(4.2, -1.7), "eye": 0.420, "butt": Vector2(-0.12, 0.20)},
}
## The ready position. way, out, ease: as above. down: from where the stock is while aiming, in metres (left, up, ahead).
const WAIT: Dictionary = {
	"ironhorn": {"way": Vector3(34.6, -14.7, -2.6), "out": Vector2(66, 29), "ease": Vector2(26, 6), "down": Vector3(-0.015, -0.121, 0.010)},
	"swiftlet": {"way": Vector3(35.9, -11.4, -1.4), "out": Vector2(70, 30), "ease": Vector2(26, 9), "down": Vector3(-0.016, -0.109, 0.014)},
	"bulkhead": {"way": Vector3(31.5, -9.0, -2.7), "out": Vector2(70, 31), "ease": Vector2(26, 10), "down": Vector3(-0.011, -0.100, 0.017)},
	"heron": {"way": Vector3(33.7, -4.2, -6.1), "out": Vector2(70, 35), "ease": Vector2(26, 14), "down": Vector3(-0.017, -0.130, 0.025)},
	"tern": {"way": Vector3(15.7, -14.7, 1.4), "out": Vector2(21, 38), "ease": Vector2(17, 16), "down": Vector3(-0.001, -0.214, 0.040)},
}
## From carried to the sights per second: a small gun is there sooner than a long one.
const PACE: Dictionary = {"tern": 7.0, "swiftlet": 6.5, "ironhorn": 5.6, "bulkhead": 5.2, "heron": 3.6}
const LEAN: float = 0.09         # radians that the chest leans ahead at the ready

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
	var up: Array = [Vector3.ZERO, a["way"], a["out"], a["ease"]]
	up[0] = eye - Hold.frame(id, up) * (sight - ahead * float(a["eye"]))
	# At the ready the stock stays at the shoulder, a hand's width lower, and the gun hangs down from there.
	var stock: Vector3 = sight - ahead * butt.x - Weapons._vec(m["up"]) * butt.y
	var r: Dictionary = WAIT[id]
	var ready: Array = [Vector3.ZERO, r["way"], r["out"], r["ease"]]
	ready[0] = Hold.frame(id, up) * stock + (r["down"] as Vector3) - Hold.frame(id, ready) * stock
	var carried: Array = Hold.PLACE[id].duplicate()
	carried.append(Vector2.ZERO)
	_places[key] = [carried, ready, up]
	return _places[key]

## One smooth curve through the three places.
static func place(who: PerfWalker, id: String, p: float) -> Array:
	var all: Array = places(who, id)
	var a: float = (p - 1.0) * (p - 2.0) * 0.5
	var b: float = p * (2.0 - p)
	var c: float = p * (p - 1.0) * 0.5
	var now: Array = []
	for i: int in 4:
		now.append(all[0][i] * a + all[1][i] * b + all[2][i] * c)
	now[3] = (now[3] as Vector2).max(Vector2.ZERO)
	return now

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
