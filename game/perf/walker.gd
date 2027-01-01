class_name PerfWalker
extends Node3D
## A test character: follows a route, animates its skeleton, and checks sight lines like a bot will.

var route: PackedVector3Array
var progress: float = 0.0
var speed: float = 3.2
var going: float = 1.0
var skeleton: Skeleton3D
var sees: int = 0
var body: Node3D
var shadow: MeshInstance3D
var hold_back: float = 1.0
var drift: Vector3 = Vector3.ZERO    # metres per second to the side, while going round someone
var sink: float = 0.0            # metres the knees give way
var aside: Vector3 = Vector3.ZERO
var nav: BotNav = null           # given: this one walks where it wants, not along the route
var slope: Vector3 = Vector3.ZERO   # how steep the floor is, seen from the body: metres up for each metre
var lunge: float = 0.0           # metres that the weight is over the front foot, or behind it
var kneel: float = 0.0           # 1: the right knee is on the ground, and that foot stands on its toes
var split: float = 0.0           # metres that the left foot stands further ahead than the middle, and the right one further back
var map: SpiceDepot             # given: this one has a solid body and never enters a thing
const FULL: float = 34.0         # metres up to which the legs move in every frame
static var easy_from: float = FULL
var easy: bool = false          # far from the eye
var _owed: bool = false
var _saved_way: Vector3 = Vector3.ZERO
var _saved_time: float = 0.0
var _girth: PhysicsShapeQueryParameters3D
var _blocked: float = 0.0
var gun: MeshInstance3D
var helmet: MeshInstance3D
var eyes: MeshInstance3D
var _behind_glass: bool = false
var gaze: Gaze
var _phase: float = 0.0
var _v: float = 0.0
var _rest: Dictionary = {}
var _bone_length: Dictionary = {}
var _soles: Array[MeshInstance3D] = []
var _bones: Dictionary = {}     # name -> index, axis to the right, rest turn, way from the body into the bone, place in the parent
var _hips: Basis                 # how the pelvis bone lies at rest

var folder: String = "res://assets/"   # where the pictures of this character are
func setup(model: PackedScene, path: PackedVector3Array, start: float, direction: float, pictures: String = "res://assets/") -> void:
	folder = pictures
	route = path
	progress = start
	going = direction
	body = Node3D.new()
	add_child(body)
	body.add_child(model.instantiate())
	_dress()
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for bone_name: String in ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "spine_02", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "spine_01", "foot_l", "foot_r", "ball_l", "ball_r", "neck_01", "clavicle_r"]:
		var index: int = skeleton.find_bone(bone_name)
		if index < 0:
			push_error("Missing bone " + bone_name)
			continue
		var axis: Vector3 = skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse() * Vector3.RIGHT
		_bones[bone_name] = [index, axis.normalized(), skeleton.get_bone_rest(index).basis.get_rotation_quaternion(), skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse(), skeleton.get_bone_rest(index).origin]
	_hips = skeleton.get_bone_global_rest(skeleton.get_bone_parent(skeleton.find_bone("thigh_l"))).basis.orthonormalized()
	for n: String in ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"]:
		_rest[n] = skeleton.get_bone_global_rest(skeleton.find_bone(n)).origin
	for s: String in ["_l", "_r"]:
		_bone_length["thigh" + s] = (_rest["calf" + s] as Vector3).distance_to(_rest["thigh" + s])
		_bone_length["calf" + s] = (_rest["foot" + s] as Vector3).distance_to(_rest["calf" + s])
	_phase = fposmod(start * 0.37, 1.0)
	gun = attach("gun_", "hand_r")
	if gun:
		var key: String = "lit_" + String(gun.name)
		if not _cloth.has(key):
			_cloth[key] = Wounds.look(gun.material_override, false, true)
		gun.material_override = _cloth[key]
	helmet = attach("helmet_", "head")
	gaze = Gaze.new(skeleton)
	_behind_glass = eyes != null and People.of(folder, String(eyes.name).trim_prefix("eyes_")).get("goggles", false)
	if _behind_glass:
		eyes.visible = false   # behind black goggles nobody sees them
	shadow = MeshInstance3D.new()
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(1.1, 1.1)
	shadow.mesh = quad
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _blob()
	shadow.material_override = mat
	shadow.position.y = 0.02
	add_child(shadow)
	for i: int in 2:
		var sole: MeshInstance3D = MeshInstance3D.new()
		var small: PlaneMesh = PlaneMesh.new()
		small.size = Vector2(0.22, 0.42)
		sole.mesh = small
		var dark: StandardMaterial3D = mat.duplicate()
		sole.material_override = dark
		add_child(sole)
		_soles.append(sole)

## The light copy for the distance hangs on the same bones.
var _close: MeshInstance3D
var _distant: MeshInstance3D
func add_distant(model: PackedScene) -> void:
	for m: MeshInstance3D in skeleton.find_children("char_*", "MeshInstance3D", true, false):
		_close = m
	var copy: Node = model.instantiate()
	for m: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
		_distant = m
	_distant.owner = null
	_distant.get_parent().remove_child(_distant)
	copy.free()
	_close.get_parent().add_child(_distant)
	_distant.transform = _close.transform
	_distant.skin = _close.skin   # the same bones in the same order: they are sent to the graphics card once for both
	_distant.skeleton = _close.skeleton
	_distant.material_override = _close.material_override
	_distant.visible = false

## far: metres to the eye, already divided by the zoom of a scope.
func show_for(far: float) -> void:
	easy = far > easy_from
	if _distant == null:
		return
	var light: bool = far > (9.5 if _distant.visible else 11.0)
	if light != _distant.visible:
		if eyes and not _behind_glass:
			eyes.visible = not light
		_distant.visible = light
		_close.visible = not light

static var _blob_texture: GradientTexture2D
static func _blob() -> GradientTexture2D:
	if _blob_texture == null:
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.6))
		g.set_color(1, Color(0, 0, 0, 0))
		_blob_texture = GradientTexture2D.new()
		_blob_texture.gradient = g
		_blob_texture.fill = GradientTexture2D.FILL_RADIAL
		_blob_texture.fill_from = Vector2(0.5, 0.5)
		_blob_texture.fill_to = Vector2(0.5, 0.0)
	return _blob_texture

func point_at(metres: float) -> Vector3:
	var i: int = clampi(int(metres), 0, route.size() - 2)
	return route[i].lerp(route[i + 1], clampf(metres - i, 0.0, 1.0))

## One full cycle, left and right, covers this distance at the given speed.
func cycle_length(v: float) -> float:
	return lerpf(0.70 + 0.45 * v, 0.75 + 0.5 * v, smoothstep(1.4, 2.4, v)) - 0.25 * maxf(0.0, v - 4.0)

## Share of the cycle that a foot spends on the ground: over half while walking, so that one foot always carries, less while running.
static func planted(v: float) -> float:
	return 0.62 - 0.26 * smoothstep(1.4, 2.4, v) - 0.10 * smoothstep(2.9, 5.4, v)

## The route has a point for about each metre. Corners are rounded, so that nobody lurches from point to point.
func _smooth_point(at: float) -> Vector3:
	var last: float = route.size() - 1.0
	return point_at(at) * 0.5 + (point_at(clampf(at - 0.8, 0.0, last)) + point_at(clampf(at + 0.8, 0.0, last))) * 0.25

func step(delta: float) -> void:
	# Whoever fell behind is waited for, and catches up at a brisk pace instead of a leap.
	var behind: Vector3 = (point_at(progress) + aside - position) * Vector3(1, 0, 1)
	var pace: float = speed * hold_back * (1.0 - smoothstep(0.45, 1.0, behind.length()))
	# Slanted pieces of the route are longer than a metre: the pace is the same on all of them.
	var piece: int = clampi(int(progress), 0, route.size() - 2)
	progress += pace * delta * going / maxf(0.5, route[piece].distance_to(route[piece + 1]))
	if progress > route.size() - 1.5 or progress < 0.5:
		going = -going
		progress = clampf(progress, 0.5, route.size() - 1.5)
	var here: Vector3 = _smooth_point(progress)
	var ahead: Vector3 = _smooth_point(clampf(progress + going, 0.0, route.size() - 1.0))
	aside *= exp(-delta * 0.9)
	var before: Vector3 = position
	var by: Vector3 = (here + aside - position) * minf(1.0, delta * maxf(9.0, speed * 3.6))   # who runs may not trail further behind
	var height: float = by.y
	by.y = 0.0
	by = by.limit_length(speed * 1.2 * delta) + Vector3.UP * height
	if map:
		glide(by)
		_wait_if_blocked(here, delta)
	else:
		position += by
	var dir: Vector3 = ahead - here + drift / maxf(speed, 0.1)
	if dir.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z) - gun_turn(), minf(1.0, delta * 7.0))
	stride((position - before).limit_length(speed * delta * 1.6), delta)

## Radians that a gun at the shoulder points to the left of the body. Whoever has one walks turned to the right of it.
func gun_turn() -> float:
	return 0.0

const GIRTH: float = 0.29
## Moves like a solid body: up to the first thing in the way, then along it. Where the route is wide nothing has to be asked.
func glide(by: Vector3) -> float:
	if by.length_squared() < 0.0000001:
		return 0.0
	var after: Vector3 = position + by
	if nav and nav.room(after) >= 1.0:
		position += by
		return by.length()
	# The body trails a little behind the place on the route it follows.
	var lead: Vector3 = point_at(progress)
	var half: float = roundf((progress - going * minf(1.0, Vector2(lead.x - after.x, lead.z - after.z).length())) * 2.0) * 0.5
	var near: Vector3 = point_at(clampf(half, 0.0, route.size() - 1.0))
	if nav == null and Vector2(after.x - near.x, after.z - near.z).length() + GIRTH < map.room_at(near):
		position += by
		return by.length()
	if _girth == null:
		var shape: CapsuleShape3D = CapsuleShape3D.new()
		shape.radius = GIRTH
		shape.height = 1.35
		_girth = PhysicsShapeQueryParameters3D.new()
		_girth.shape = shape
		_girth.collision_mask = Ray.MAP | Ray.EDGE
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var before: Vector3 = position
	for turn: int in 3:
		# From the knee up, so that steps and sills do not stop anyone.
		_girth.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * 1.1)
		_girth.margin = 0.0
		_girth.motion = Vector3.ZERO
		var touching: Dictionary = space.get_rest_info(_girth)
		if not touching.is_empty():
			# Already in something: out of it first.
			var out: Vector3 = Vector3(touching["normal"].x, 0.0, touching["normal"].z)
			var away: Vector3 = _girth.transform.origin - (touching["point"] as Vector3)
			away.y = 0.0
			if out.length() > 0.2:
				position += out.normalized() * maxf(0.01, GIRTH - away.length() + 0.004)
				continue
		_girth.motion = by
		var free: float = space.cast_motion(_girth)[0]
		position += by * free
		by *= 1.0 - free
		if free > 0.999 or by.length() < 0.0005:
			break
		_girth.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * 1.1)
		_girth.motion = Vector3.ZERO
		_girth.margin = 0.03
		var wall: Dictionary = space.get_rest_info(_girth)
		if wall.is_empty():
			break
		var n: Vector3 = Vector3(wall["normal"].x, 0.0, wall["normal"].z).normalized()
		by -= n * minf(0.0, by.dot(n))
	return position.distance_to(before)

## The route does not run on without its walker.
func _wait_if_blocked(here: Vector3, delta: float) -> void:
	var off: float = Vector2(position.x - here.x, position.z - here.z).length()
	if off > 1.3:
		hold_back = 0.0
		_blocked += delta
		aside *= 0.9
		if _blocked > 2.5:
			# Shut in: turn round and go back the way that is known to be free.
			going = -going
			_blocked = 0.0
	else:
		_blocked = 0.0

## Legs follow the ground that was really covered, so a planted foot stays where it is. by: the way of the body in the world.
var _hip_turn: float = 0.0
var _backwards: bool = false
var _heading: Vector3 = Vector3.BACK   # where the steps go, seen from the body: forward, but also back or to the side
func stride(by: Vector3, delta: float) -> void:
	# Far away the legs are worked out in every second frame. The body itself still glides in every frame.
	if easy and may_skip():
		_owed = not _owed
		if _owed:
			_saved_way = by
			_saved_time = delta
			return
	by += _saved_way
	delta += _saved_time
	_owed = false
	_saved_way = Vector3.ZERO
	_saved_time = 0.0
	by.y = 0.0
	var moved: float = by.length()
	_v = lerpf(_v, moved / maxf(delta, 0.0001), 1.0 - exp(-delta * 8.0))
	var turned: Basis = Basis(Vector3.UP, rotation.y)
	if moved > 0.0005:
		_heading = _heading.lerp(turned.inverse() * by / moved, 1.0 - exp(-delta * 12.0))
	var go: float = smoothstep(0.15, 1.1, _v)
	var run: float = smoothstep(1.6, 2.6, _v)
	var sprint: float = smoothstep(3.0, 5.4, _v)
	var brisk: float = smoothstep(2.7, 3.8, _v)   # from here on a step aside is short and quick, with the hips turned towards it
	# The hips turn part of the way towards a step to the side, and the chest does not. Backwards they turn the other way. Who has a gun at his
	# shoulder stands turned to the right of it, but runs with his hips towards where he points it: otherwise every step would be one to the side.
	var ahead: float = gun_turn()
	var seen: Vector3 = Basis(Vector3.UP, -ahead) * _heading
	_backwards = seen.z < (-0.1 if _backwards else -0.4)
	var to_side: float = atan2(-seen.x, -seen.z) if _backwards else atan2(seen.x, seen.z)
	_hip_turn = lerpf(_hip_turn, clampf(ahead + lerpf(HIP_TURN, HIP_RUN, brisk) * to_side, -FEET, FEET) * minf(1.0, _heading.length()), 1.0 - exp(-delta * 9.0))
	var frame: Basis = Basis(Vector3.UP, _hip_turn * go)   # where the feet and the knees point
	# The pelvis goes only half of that way with them. The joint of the hip gives the rest, and the back does not wring.
	var pelvis: Basis = Basis(Vector3.UP, clampf(_hip_turn - ahead * PELVIS, -WRING, WRING) * go)
	var way: Vector3 = frame.inverse() * _heading
	# Steps back and to the side are shorter, and as far to one side of the hips as to the other.
	var other: float = clampf(1.0 - seen.z, 0.0, 1.0)
	var length: float = cycle_length(_v) * lerpf(1.0, lerpf(0.73, 0.54, brisk * absf(seen.x)), other)
	var last: float = _phase
	_phase = fposmod(_phase + moved / length, 1.0)
	var stay: float = planted(_v)
	var travel: float = stay * length
	var front: float = travel * lerpf(lerpf(0.40, 0.32, run), 0.5, minf(1.0, other * 2.5))
	var leave: float = lerpf(0.65, 0.85, run)
	var land: float = -lerpf(0.28, 0.12, run)
	var air: float = length * (1.0 - stay)
	# The hips swing with the legs: forward with the leading leg, down on the side of the free leg, and over the foot that carries.
	var carries: float = cos((_phase - stay * 0.5) * TAU) * go
	var twist: float = -0.11 * cos(_phase * TAU) * go * way.z
	var hips: Basis = pelvis * Basis(Vector3.UP, twist) * Basis(Vector3.BACK, 0.040 * carries)
	var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var tips: Array[float] = [0.0, 0.0]
	var lifts: Array[float] = [0.0, 0.0]
	var joints: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	# Running, the body is lowest over the foot that carries. Walking, it is highest there.
	var beat: float = cos((_phase - stay * 0.5) * TAU * 2.0)
	# Stepping aside it is highest there too, since both legs reach far out in between.
	var side_step: float = smoothstep(0.35, 0.7, absf(seen.x))
	var dip: float = go * (lerpf(0.042, 0.055, run) + 0.015 * sprint + 0.018 * absf(seen.x) + 0.030 * side_step + lerpf(-0.024, 0.024, run * (1.0 - side_step)) * (1.0 + 0.5 * side_step) * beat) + sink
	# With the pelvis turned away from the feet the legs reach out further. Lower by that much, or they would pull at the hips in every step.
	dip += 0.022 * go * absf(sin(frame.get_euler().y - pelvis.get_euler().y))
	# Wide enough that the foot that trails never comes under the other one.
	var wide: float = maxf(STANCE + ASIDE * absf(way.x), CLOSEST + 0.035 + absf(way.x) * maxf(travel - front, front))
	for side: int in 2:
		var s: String = "_l" if side == 0 else "_r"
		var out: float = 1.0 if side == 0 else -1.0
		var u: float = fposmod(_phase + 0.5 * side, 1.0)
		if u < fposmod(last + 0.5 * side, 1.0) and moved > 0.0 and go > 0.3:
			_touch(side)
		var z: float
		var lift: float = 0.0
		var tip: float
		if u < stay:
			var k: float = u / stay
			z = front - travel * k
			# Heel first, flat, then up on the toes.
			tip = land * (1.0 - smoothstep(0.0, 0.22, k)) + leave * smoothstep(0.55, 1.0, k)
		else:
			# Through the air: it leaves and lands with the speed of the ground, so nothing jerks.
			var k: float = (u - stay) / (1.0 - stay)
			var kk: float = k * k
			var kkk: float = kk * k
			z = (2.0 * kkk - 3.0 * kk + 1.0) * (front - travel) + (kkk - 2.0 * kk + k) * -0.70 * air + (3.0 * kk - 2.0 * kkk) * front + (kkk - kk) * -0.55 * air
			lift = (lerpf(0.07, 0.22, run) + 0.12 * sprint) * pow(sin(PI * pow(k, 0.85)), 1.25) * (1.0 - 0.25 * k) * (1.0 - 0.4 * brisk * absf(seen.x))   # a short step stays low
			tip = lerpf(leave, land, smoothstep(0.1, 0.9, k)) + 0.45 * run * sin(PI * minf(k / 0.65, 1.0))
		tip *= go * (way.z if way.z > 0.0 else way.z * 0.35) * (1.0 - 0.55 * sprint * minf(1.0, other * 3.0))   # a fast step back or aside lands flatter
		if side == 1:
			tip += maxf(1.05 * kneel, HEEL * smoothstep(0.10, 0.42, sink) * (1.0 - go))   # the foot under a kneeling body stands on its toes
		var ankle: Vector3 = _rest["foot" + s]
		var ground: Vector3 = frame * Vector3(lerpf(ankle.x, out * wide, go) + way.x * z * go, 0.0, ankle.z + way.z * z * go + (out * split - (BEHIND * smoothstep(0.10, 0.42, sink) if side == 1 else 0.0)) * (1.0 - go))
		ground = frame.inverse() * (ground + _hold_foot(side, u, stay, ground, turned, go))
		ground.x = out * maxf(ground.x * out, CLOSEST)   # the legs never cross and never touch
		feet[side] = frame * (ground + Vector3.UP * (ankle.y + lift * go) + _roll(side, tip))
		feet[side].y += feet[side].x * slope.x + feet[side].z * slope.z   # on a ramp one foot stands higher than the other
		tips[side] = tip
		lifts[side] = lift * go
		joints[side] = (_rest["pelvis"] as Vector3) + hips * ((_rest["thigh" + s] as Vector3) - (_rest["pelvis"] as Vector3))
		# No leg is longer than it is: where a foot is far away the hips come down to it.
		var reach: float = (_bone_length["thigh" + s] + _bone_length["calf" + s]) * STRETCH
		var off: Vector3 = feet[side] - joints[side] - Vector3(SWING * carries, 0.0, 0.0)
		var need: float = -off.y - sqrt(maxf(0.04, reach * reach - off.x * off.x - off.z * off.z))
		var near: float = maxf(0.0, 0.03 - absf(dip - need)) / 0.03 * go
		dip = maxf(dip, need * go) + near * near * 0.0075
	body.position = Vector3(SWING * carries, -dip, -0.22 * sink + lunge)
	# The chest stays towards the front, leans into the run, and turns a little against the hips.
	var lean: float = go * (0.05 + 0.03 * _v) * lerpf(0.2, 1.0, clampf(way.z, 0.0, 1.0))
	var chest_turn: float = 0.055 * cos(_phase * TAU) * go
	var chest: Basis = Basis(Vector3.UP, chest_turn) * Basis(Vector3.RIGHT, lean)
	var middle: Basis = Basis(hips.get_rotation_quaternion().slerp(chest.get_rotation_quaternion(), 0.5))
	pose_by("pelvis", hips)
	pose_by("spine_01", hips.transposed() * middle)
	pose_by("spine_02", middle.transposed() * chest)
	chest_now = chest
	_hips_now = hips
	pose_by("head", Basis(Vector3.RIGHT, -lean * 0.8) * Basis(Vector3.UP, -chest_turn))
	for side: int in 2:
		_leg(side, feet[side] - body.position, joints[side], hips, frame, tips[side], go)
		var shade: MeshInstance3D = _soles[side]
		shade.position = Vector3(feet[side].x, 0.012, feet[side].z + 0.06)
		shade.transparency = clampf((lifts[side] - 0.03) * 5.0, 0.0, 1.0)

## Another way for the chest than the walk gave it. Both and the head are given in the axes of the body and of the chest.
var chest_now: Basis = Basis.IDENTITY
var _hips_now: Basis = Basis.IDENTITY
func pose_chest(chest: Basis, head: Basis) -> void:
	var middle: Basis = Basis(_hips_now.get_rotation_quaternion().slerp(chest.get_rotation_quaternion(), 0.5))
	pose_by("spine_01", _hips_now.transposed() * middle)
	pose_by("spine_02", middle.transposed() * chest)
	pose_by("head", head)

const HEEL: float = 1.0         # radians the heel behind comes up when the body is down on one knee
const BEHIND: float = 0.13      # and how far that foot goes back, so that the knee comes near the ground
const HIP_TURN: float = 0.32     # share of the way to the side that the hips turn along: 29 degrees for a step straight to the side
const HIP_RUN: float = 0.70      # and while running: nobody runs astride
const FEET: float = 1.35        # radians that the feet may be turned from the chest
const WRING: float = 0.66       # radians that the pelvis may be turned from the chest: 38 degrees
const PELVIS: float = 0.5        # share of the turn towards the gun that the feet make without the pelvis
const ASIDE: float = 0.12        # metres that the feet are further apart while stepping to the side
const STANCE: float = 0.135      # metres from the middle of the body to each foot while moving
const CLOSEST: float = 0.03     # and never less than this
const STRETCH: float = 0.993     # a leg is never quite straight
const SWING: float = 0.018       # metres the hips move over the foot that carries

## A foot on the ground stays on its spot in the world, also while the body turns or steps aside. In the air it finds its way back.
## wanted: where the walk wants the foot, seen from the body. Returns how far it is kept from there.
const LEASH: float = 0.15       # metres a foot may be away from where the walk wants it
var _spot: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _pull: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
func _hold_foot(side: int, u: float, stay: float, wanted: Vector3, turned: Basis, go: float) -> Vector3:
	if easy or go < 0.3:
		_spot[side] = Vector3.INF
		_pull[side] = _pull[side] * 0.8
		return turned.inverse() * _pull[side]
	if u < stay:
		var at: Vector3 = position + turned * wanted
		if not _spot[side].is_finite():
			_spot[side] = at + _pull[side]
		var off: Vector3 = (_spot[side] - at) * Vector3(1, 0, 1)
		var leash: float = LEASH + 0.09 * smoothstep(3.0, 4.8, _v)   # a runner in a bend leans further away from the foot
		if off.length() > leash:
			off = off.limit_length(leash)
			_spot[side] = at + off
		_pull[side] = off
		return turned.inverse() * off
	if _spot[side].is_finite():
		_left[side] = _pull[side]
		_spot[side] = Vector3.INF
	_pull[side] = _left[side] * (1.0 - smoothstep(0.0, 0.8, (u - stay) / (1.0 - stay)))
	return turned.inverse() * _pull[side]
var _left: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # how far the foot was away when it left the ground

## A foot rolls over its heel when it lands and over its toes when it leaves: how far the ankle moves then.
func _roll(side: int, tip: float) -> Vector3:
	var s: String = "_l" if side == 0 else "_r"
	var ankle: Vector3 = _rest["foot" + s]
	var pivot: Vector3 = (_rest["ball" + s] as Vector3) - ankle if tip > 0.0 else Vector3(0, -ankle.y, -0.07)
	return pivot - Basis(Vector3.RIGHT, tip) * pivot

## Nothing else moves this body right now, so a frame may be left out.
func may_skip() -> bool:
	return true

## Places one ankle, bends the knee forward and a little outward to suit, and tips the foot. hips: how the pelvis is turned, frame: where the feet point.
func _leg(side: int, ankle: Vector3, hip: Vector3, hips: Basis, frame: Basis, tip: float, go: float) -> void:
	var s: String = "_l" if side == 0 else "_r"
	var out: float = 1.0 if side == 0 else -1.0
	var a: float = _bone_length["thigh" + s]
	var b: float = _bone_length["calf" + s]
	var line: Vector3 = ankle - hip
	var far: float = minf(line.length(), (a + b) * 0.999)
	var along: Vector3 = line.normalized()
	var bend: float = acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var front: Vector3 = frame * Vector3(out * 0.12 * go, 0.0, 1.0)
	var knee_side: Vector3 = (front - along * along.dot(front)).normalized()
	var knee: Vector3 = hip + (along * cos(bend) + knee_side * sin(bend)) * a
	var thigh: Basis = _swing("thigh" + s, "calf" + s, knee - hip, hips * _hips)
	var calf: Basis = _swing("calf" + s, "foot" + s, hip + along * far - knee, thigh)
	# Up on the toes the toes stay flat.
	pose_by("ball" + s, Basis(Vector3.RIGHT, -clampf(tip, 0.0, 1.05)))
	_swing("foot" + s, "ball" + s, frame * Basis(Vector3.UP, out * 0.07 * go) * Basis(Vector3.RIGHT, tip) * ((_rest["ball" + s] as Vector3) - (_rest["foot" + s] as Vector3)), calf)

## A foot has just met the ground.
func _touch(_side: int) -> void:
	pass

## Hangs a loose object of the model, such as the gun or the helmet, on a bone.
func attach(prefix: String, bone_name: String) -> MeshInstance3D:
	var thing: MeshInstance3D = null
	for n: Node in find_children(prefix + "*", "MeshInstance3D", true, false):
		thing = n
	if thing == null:
		return null
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.bone_name = bone_name
	skeleton.add_child(holder)
	var place: Transform3D = (skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(bone_name))).affine_inverse() * thing.global_transform
	thing.reparent(holder, false)
	thing.transform = place
	return thing

func look(space: PhysicsDirectSpaceState3D, others: Array[PerfWalker]) -> void:
	sees = 0
	for other: PerfWalker in others:
		if other == self:
			continue
		var q: PhysicsRayQueryParameters3D = Ray.make(global_position + Vector3.UP * 1.65, other.global_position + Vector3.UP * 1.3)
		if space.intersect_ray(q).is_empty():
			sees += 1

## Textures baked in Blender, named after the mesh.
static var _cloth: Dictionary = {}
func _dress() -> void:
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var from: String = folder if not String(m.name).begins_with("gun_") else "res://assets/"
		var key: String = String(m.name)
		if key.begins_with("eyes_"):
			eyes = m
			var iris: Array = People.of(folder, key.trim_prefix("eyes_")).get("iris", ["35200f", "5a3516"])
			key = folder + key
			if not _cloth.has(key):
				var look: ShaderMaterial = ShaderMaterial.new()
				look.shader = load("res://shaders/eye.gdshader")
				look.set_shader_parameter("iris", Color(iris[0]))
				look.set_shader_parameter("inner", Color(iris[1]))
				_cloth[key] = look
			m.material_override = _cloth[key]
			continue
		key = from + key
		if not _cloth.has(key):
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			mat.albedo_texture = load("%s_colour.png" % key)
			var surface: Texture2D = load("%s_surface.png" % key)
			mat.roughness_texture = surface
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			mat.metallic_specular = 0.4
			mat.normal_enabled = true
			mat.normal_texture = load("%s_normal.png" % key)
			mat.ao_enabled = true
			mat.ao_texture = surface
			mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			mat.ao_light_affect = 0.7
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_cloth[key] = mat
		m.material_override = _cloth[key]

## Turns a bone around an axis of the whole body.
func pose(bone_name: String, around: Vector3, angle: float) -> void:
	var b: Array = _bones.get(bone_name, [])
	if b.size() == 5:
		var axis: Vector3 = ((b[3] as Basis) * around).normalized()
		skeleton.set_bone_pose_rotation(b[0], (b[2] as Quaternion) * Quaternion(axis, angle))

## Turns a bone by a rotation given in the axes of the body, on top of what its parent does.
func pose_by(bone_name: String, by: Basis) -> void:
	var b: Array = _bones[bone_name]
	var into: Basis = b[3]
	skeleton.set_bone_pose_rotation(b[0], (b[2] as Quaternion) * (into * by * into.transposed()).orthonormalized().get_rotation_quaternion())

## Turns a bone a little further than it already is.
func bend(bone_name: String, around: Vector3, angle: float) -> void:
	var b: Array = _bones[bone_name]
	var axis: Vector3 = ((b[3] as Basis) * around).normalized()
	skeleton.set_bone_pose_rotation(b[0], skeleton.get_bone_pose_rotation(b[0]) * Quaternion(axis, angle))

## Swings a bone until it points along a direction of the body: x left, y up, z forward.
func aim_bone(bone_name: String, child: String, along: Vector3, amount: float) -> void:
	var b: Array = _bones[bone_name]
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(b[0])).basis.orthonormalized()
	var rest: Basis = parent * Basis(b[2] as Quaternion)
	var now: Vector3 = (rest * skeleton.get_bone_rest(_bones[child][0]).origin).normalized()
	var swing: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(now, along.normalized()), amount)
	skeleton.set_bone_pose_rotation(b[0], (parent.inverse() * Basis(swing) * rest).orthonormalized().get_rotation_quaternion())

## The same for a chain that starts at the hips. Asking the skeleton where the parent is would work out every bone again.
func _swing(bone_name: String, child: String, along: Vector3, parent: Basis) -> Basis:
	var b: Array = _bones[bone_name]
	var rest: Basis = parent * Basis(b[2] as Quaternion)
	var now: Vector3 = (rest * (_bones[child][4] as Vector3)).normalized()
	var turned: Basis = Basis(Quaternion(now, along.normalized())) * rest
	skeleton.set_bone_pose_rotation(b[0], (parent.transposed() * turned).orthonormalized().get_rotation_quaternion())
	return turned

## Turns a bone, and all that hangs on it, by a rotation given in the space of the body.
func turn_bone(bone_name: String, by: Basis) -> void:
	var b: Array = _bones[bone_name]
	var parent: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(b[0])).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(b[0], (parent.inverse() * by * parent * Basis(b[2] as Quaternion)).orthonormalized().get_rotation_quaternion())

func relax() -> void:
	for n: String in _bones:
		skeleton.set_bone_pose_rotation(_bones[n][0], _bones[n][2])
