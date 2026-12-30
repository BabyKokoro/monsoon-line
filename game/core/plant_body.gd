class_name PlantBody
extends RefCounted
## How the others see somebody set the C4: down on the right knee, the head bent over the case, four keys, the case put on the floor with both hands,
## the hands let go, and up again. It runs on the clock of Planting, the same as the hands that the player sees.

const TYPE_AT: Vector3 = Vector3(0.02, 1.06, 0.47)       # the case over the front knee, seen from the body when it stands upright
const TYPE_TILT: float = -18.0                           # degrees: a little towards the face
const FLOOR_AT: Vector3 = Vector3(-0.03, 0.0, 0.54)        # where it stands, seen from between the feet
const DOWN: float = 0.50         # metres that the hips sink while typing
const DEEPER: float = 0.10       # and once more when the case goes to the floor
const APART: float = 0.36        # metres that one foot stands ahead, and the other one behind
const BOW: float = 0.40          # radians
const BOW_LOW: float = 1.20

var who: PerfWalker
var case: MeshInstance3D = MeshInstance3D.new()
var code: String = "0000"
var time: float = 0.0
var needs: float = 3.2
var worst: float = 0.0           # metres that a hand was away from where it belongs, for the tests
var _screen: MeshInstance3D = MeshInstance3D.new()
var _shown: String = ""

func begin(body: PerfWalker, look: Material) -> void:
	who = body
	needs = Items.weapon("c4")["plant"]
	code = "%04d" % (randi() % 10000)
	case.mesh = Hold.mesh_of("c4")
	case.material_override = look
	who.add_child(case)
	case.add_child(_screen)
	_show("----")

## True when the body stands again.
func tick(delta: float) -> bool:
	time += delta
	pose(minf(1.0, time / needs), clampf((time - needs) / Planting.RISE, 0.0, 1.0), delta)
	return time >= needs + Planting.RISE

func end() -> void:
	who.sink = 0.0
	who.split = 0.0
	who.kneel = 0.0
	if is_instance_valid(case):
		case.queue_free()

## s: how far the C4 is set. up: how far the body has risen again.
func pose(s: float, up: float, delta: float) -> void:
	var stay: float = 1.0 - Planting.soft(0.0, 1.0, up)
	var knee: float = Planting.soft(0.0, 0.20, s) * stay
	var low: float = Planting.soft(Planting.PUT_FROM - 0.06, Planting.PUT, s) * (1.0 - Planting.soft(0.0, 0.75, up))
	who.sink = DOWN * knee + DEEPER * low
	who.split = APART * knee
	who.kneel = knee
	who.stride(Vector3.ZERO, delta)
	var bow: float = lerpf(BOW * knee, BOW_LOW, low)
	who.pose_chest(Basis(Vector3.RIGHT, bow), Basis(Vector3.RIGHT, lerpf(0.42 * knee, 0.10, low)))
	# The case goes from the chest to the knee, and from there to the floor.
	var into: Transform3D = who.global_transform.affine_inverse() * who.skeleton.global_transform
	var held: Transform3D = Hold.frame("c4")
	var typed: Transform3D = Hold.frame("c4", [TYPE_AT, Vector3(0.0, TYPE_TILT, 0.0)])
	var by: Transform3D = into * held.interpolate_with(typed, Planting.soft(0.0, 0.20, s))
	by = by.interpolate_with(lies(), Planting.put(s))
	case.transform = by
	var k: float = Planting.let_go(s)
	var typing: float = Planting.typing(s)
	var m: Dictionary = Hold._meta["charge"]
	var f: Vector3 = Planting.finger(s, code)
	var key: Vector3 = Weapons._vec(m["screen_right"]) * f.x * Planting.STEP.x + Weapons._vec(m["screen_up"]) * f.y * Planting.STEP.y + Weapons._vec(m["up"]) * f.z
	var off: float = Hold.set_charge(who.skeleton, into.affine_inverse() * by, typing, key, Vector2(lerpf(8.0, 38.0, typing), 14.0), minf(1.0, k * 2.0), Vector3(0.05, 0.05, -0.04) * k)
	if s < Planting.PUT:
		worst = maxf(worst, off)
	if up > 0.0:
		Hold.let_hang(who.skeleton, Planting.soft(0.0, 0.85, up))
	var typed_now: int = 0
	for at: float in Planting.KEYS:
		if s >= at and typed_now < 4:
			typed_now += 1
	_show(code.left(typed_now) + "----".left(4 - typed_now))

## Flat on the floor in front of the feet, the side with the keys towards the one who set it.
func lies() -> Transform3D:
	var m: Dictionary = Hold._meta["charge"]
	var up: Vector3 = Weapons._vec(m["up"])
	var flat: Transform3D = Hold.frame("c4", [Vector3.ZERO, Vector3(0.0, -rad_to_deg(up.angle_to(Vector3.UP)), 0.0)])
	return Transform3D(flat.basis, flat.origin + FLOOR_AT - Vector3.UP * (flat * case.mesh.get_aabb()).position.y)

func _show(text: String) -> void:
	if text == _shown:
		return
	_shown = text
	var m: Dictionary = Hold._meta["charge"] if not Hold._meta.is_empty() else {}
	if not m.is_empty():
		_screen.mesh = Charge.display(text, Weapons._vec(m["screen"]), Weapons._vec(m["screen_right"]), Weapons._vec(m["screen_up"]))
