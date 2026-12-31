class_name Bot
extends BotRounds
## The mind of one fighter. It keeps what it has seen and heard, decides ten times a second what to do, and moves the aim like a hand does.
## The rules are in docs/AI_Behavior.md. The layers below hold how it is done, this one decides what is done.

const FADE: float = 11.0         # seconds until a sure memory is gone
const TURN_AWAY: float = 0.55    # seconds before a flash goes off in which the face turns away

var _wary_until: float = -9.0
var _rush: float = 0.0
var _back: Vector3 = Vector3.INF
var _side: float = 1.0
var _side_left: float = 0.0
var _fled: int = 0               # the flash it is already running from

func _init(who: PracticeTarget, group: BotSquad, kind: String) -> void:
	body = who
	squad = group
	temper = Items.temper(kind)
	rng.seed = hash(who.nickname)
	_think = rng.randf() * THINK
	_arm()

## Back in the game after a fall, or switched on: a clean head.
func reborn() -> void:
	known.clear()
	rumours.clear()
	blind = 0.0
	_look_off = 0.0
	_own_flash = -1.0
	_covered_at = -99.0
	_covers_asked = -99.0
	recoil = Vector2.ZERO
	_heat = 0.0
	_burst = 0
	_pause = 0.0
	_since_shot = 9.0
	_rest = 0.0
	crouched = false
	wish = Vector3.ZERO
	yaw = body.rotation.y
	pitch = 0.0
	_turning = Vector2.ZERO
	_target = -1
	_way = []
	_lane = ""
	_hurt_at = -99.0
	_wary_until = -9.0
	astray = false
	_post = {}
	_watch_at = Vector3.INF
	_rush = 0.0
	_roams = 0.0
	_guards = false
	_ground_until = 0.0
	_glimpsed = -9.0
	_look_way = 0.0
	_hidden = false
	_arm()
	_do(Doing.PATROL, 0.0)

## The brain has been switched off away from the route.
func dismiss() -> void:
	_drawing = 0.0
	main = _choose_main()
	bag[main] = left_in(main) if bag.has(main) or body.weapon_id == main else [int(Items.weapon(main)["magazine"]), int(Items.weapon(main)["reserve"])]
	_switch(main)
	_drawing = 0.0
	_slash = -1.0
	body.arms.slashing = -1.0
	known.clear()
	rumours.clear()
	blind = 0.0
	_look_off = 0.0
	crouched = false
	body.arms.want_aim = false
	body.arms.loading = -1.0
	_loading = 0.0
	_burst = 0
	_do(Doing.PATROL, 0.0)
	_way = []
	astray = Vector2(body.position.x - body.point_at(body.progress).x, body.position.z - body.point_at(body.progress).z).length() > 0.6 or body.sink > 0.0

func tick(delta: float) -> void:
	_clock += delta
	_since += delta
	blind = maxf(0.0, blind - delta)
	_look_off = maxf(0.0, _look_off - delta)
	_rush = maxf(0.0, _rush - delta)
	if _own_flash >= 0.0:
		_own_flash -= delta
		if _own_flash < 0.0 and blind <= 0.0:
			_way = []            # it has gone off: in, while they see nothing
			_do(Doing.HUNT, 0.0)
			_hurry = 3.0
	# Who walks about looks to both sides, and keeps an eye on where somebody might be.
	var sweep: float = (0.95 if body.velocity.length() > 0.5 else 0.55) * sin(_clock * 1.7 + body.number)
	if _spot.is_finite() and _far_to(_spot) < 26.0:
		var to: Vector3 = _spot - body.global_position
		sweep = clampf(angle_difference(heading(), atan2(to.x, to.z)), -1.3, 1.3) + sweep * 0.35
	_look_way = lerpf(_look_way, sweep, 1.0 - exp(-delta * 7.0))
	_since_shot += delta
	if not squad.awake or not body.fights:
		if not known.is_empty() or not rumours.is_empty():
			known.clear()
			rumours.clear()
	for n: int in known:
		if not known[n]["visible"]:
			known[n]["sure"] = maxf(0.0, float(known[n]["sure"]) - delta / FADE)
	for r: Dictionary in rumours:
		r["sure"] = float(r["sure"]) - delta / FADE
	rumours = rumours.filter(func(r: Dictionary) -> bool: return r["sure"] > 0.05)
	_drawing = maxf(0.0, _drawing - delta)
	_rest = maxf(0.0, _rest - delta)
	_hurry = maxf(0.0, _hurry - delta)
	_load(delta)
	_think -= delta
	if _think <= 0.0:
		_think = THINK * rng.randf_range(0.85, 1.15)
		_decide()
	_walk(delta)
	_throwing()
	var left: float = delta
	while left > 0.0:
		_point(minf(left, 1.0 / 60.0))
		left -= 1.0 / 60.0
	if has_gun():
		_shoot(delta)
	else:
		_cut(delta)
	body.arms.pitch = pitch
	_be_ready()
	body.look_at_point = _track + Vector3.UP * 0.2 if sees(_target) else Vector3.INF
	if not body.look_at_point.is_finite() and body.fights and squad.awake and body.arms.aim < 0.3 and blind <= 0.0 and _look_off <= 0.0:
		body.look_at_point = eyes() + gaze_way() * 7.0   # the head shows where he looks

## With somebody near in mind the stock is in the shoulder and the muzzle down, unless he runs. It only looks different: the sights come up as fast as before.
func _be_ready() -> void:
	if doing in [Doing.FIGHT, Doing.HUNT, Doing.HOLD, Doing.COVER, Doing.WATCH] or _clock - _hurt_at < 4.0:
		_wary_until = _clock + 3.0
	body.arms.wary = _clock < _wary_until and body.velocity.length() < 3.8 and has_gun()

func _decide() -> void:
	if not body.fights:
		_go_home()
		return
	_choose()
	var seen: bool = sees(_target)
	if doing == Doing.THROW:
		if body.arms.throwing >= 0.0:
			return
		_do(Doing.HUNT, 3.0)
	var bomb: Thrown = squad.danger(self) if squad.awake else null
	if bomb and doing != Doing.FLEE and _clock - _covered_at > 0.1 and bomb.life > 0.35 + float(skill()["reaction"]):
		if _run_from(bomb.global_position):
			return
	if doing == Doing.FLEE and _since < _for:
		body.arms.want_aim = false
		return
	if blind <= 0.0 and squad.awake:
		var bright: Thrown = squad.flash_near(self)
		if bright and bright.life > 0.20 + float(skill()["reaction"]):
			# The feet go at once, behind something. The face turns away only for the moment of the flash itself.
			if _fled != bright.get_instance_id():
				_fled = bright.get_instance_id()
				_away_from(bright.global_position)
			var rest: float = bright.fuse - bright.life
			if _look_off <= 0.0 and rest < TURN_AWAY and rng.randf() < 0.80 + 0.20 * wits():
				_look_off = maxf(0.05, rest + 0.06)
				_look_off_from = bright.global_position
				_burst = 0
	if _look_off > 0.0:
		body.arms.want_aim = false
		return
	if blind > 0.0:
		body.arms.want_aim = false
		if _arrived():
			crouched = _low_cover or _duck
		return
	var in_reach: bool = seen and _is("Shotgun") and rounds > 0 and _loading <= 0.0 and _far_to(_spot) < 9.5   # nobody turns his back on somebody he can hit now
	if doing == Doing.COVER and _arrived() and not seen and body.health < 45.0 and _spot.is_finite() and rng.randf() < 0.25 * wits() and _smoke_out(_spot):
		return
	if doing == Doing.COVER and _since < _for and not (seen and _arrived() and _loading <= 0.0) and not in_reach:
		_in_cover(seen)
		return
	if seen:
		_fight()
		return
	if _wants_gun():
		return
	# Whoever goes somewhere drops it for an enemy who may be near. What is far away has to wait: somebody else is there, and the map is to be held.
	var here: bool = doing == Doing.WATCH and not _post.is_empty() and _far_to(_post["at"]) < 1.0
	if (Items.weapon(main)["class"] in ["Sniper", "Shotgun"] or _guards) and not body.frozen and (here or not _urgent()) and _watch_over():
		return
	if not _spot.is_finite() or (not _urgent() and not body.frozen):
		if doing == Doing.HOLD and _since < _for:
			_stand_watch()
			return
		_patrol()
		return
	# Something is there, but not to be seen.
	_back_to_main()
	if has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * 0.45 and spare > 0:
		_reload()
	if _clock < _open_until and body.global_position.distance_to(_spot) < 14.0:
		# Now, before the magazine is in.
		_hunt()
		_pace = Player.RUN
		return
	if _may_throw():
		return
	if doing == Doing.HOLD and _since < _for:
		_stand_watch()
		return
	if _is("Shotgun") and doing == Doing.COVER and _far_to(_spot) < 22.0:
		_do(Doing.HOLD, rng.randf_range(2.5, 5.0))   # behind the corner, until they come
		_stand_watch()
		return
	if _is("Sniper") and doing != Doing.HOLD and doing != Doing.HUNT and rng.randf() < 0.75:
		_do(Doing.HOLD, rng.randf_range(1.5, 3.0))   # the long gun up, and let them come
		_stand_watch()
		return
	if doing == Doing.FIGHT and rng.randf() < float(temper["patience"]) or doing == Doing.COVER and rng.randf() < 0.5:
		_do(Doing.HOLD, rng.randf_range(0.8, 1.6) + 2.4 * float(temper["patience"]))
		_stand_watch()
		return
	_hunt()

func _stand_watch() -> void:
	_way = []
	crouched = crouched or (_since < 0.2 and rng.randf() < 0.25)
	body.arms.want_aim = _loading <= 0.0 and has_gun()

func _fight() -> void:
	var m: Dictionary = known[_target]
	var far: float = body.global_position.distance_to(m["at"])
	if doing != Doing.FIGHT:
		_do(Doing.FIGHT, 0.0)
		_way = []
		_side_left = 0.0
		if rng.randf() < 0.5:
			_side = -_side
	body.arms.want_aim = _loading <= 0.0 and has_gun()
	if _choose_weapon(m, far):
		return
	var hurt: bool = _clock - _hurt_at < 1.2 and body.health < 30.0 + 45.0 * float(temper["care"])
	if (_loading > 0.0 or (has_gun() and rounds <= 0) or hurt) and _clock - _covers_asked > 1.0 and not body.frozen:
		if _go_behind(m["at"], 0.0):
			return
	if has_gun() and rounds <= 0 and _loading <= 0.0:
		_reload()
	if body.frozen:
		return
	if _is("Shotgun") and _close_in(m["at"], far):
		return
	if _is("Sniper") and far > 9.0 and _duck_away(m["at"]):
		return
	# They shoot while they step aside, come closer or give way. Few stand still, and nobody for long.
	_side_left -= THINK
	if _side_left > 0.0:
		return
	_side_left = rng.randf_range(0.40, 1.05)
	if _is("Sniper") and far > 9.0:
		_side_left += 1.2   # one good shot, then another place
	var to: Vector3 = ((m["at"] as Vector3) - body.global_position) * Vector3(1, 0, 1)
	to = to.normalized()
	var across: Vector3 = Vector3.UP.cross(to)
	var dice: float = rng.randf()
	crouched = dice > 0.80 and far > 7.0 and _free_line(1.62 - CROUCH, m["at"])
	if crouched or dice > (0.70 if _is("Sniper") else 0.78 + 0.14 * wits()):
		_way = []
		return
	_side = -_side if rng.randf() < 0.65 else _side
	var mate: Vector3 = _nearest_mate()
	if mate.is_finite() and mate.distance_to(body.global_position) < 4.0:
		_side = -1.0 if (mate - body.global_position).dot(across) > 0.0 else 1.0   # away from each other: two in one place are one target
	var near: float = near()
	var go: Vector3 = across * _side * rng.randf_range(1.0, 2.4)
	if far > near * 1.5:
		go += to * rng.randf_range(0.6, 2.4)
	elif far < near * 0.5:
		go -= to * rng.randf_range(0.4, 1.6)
	for way: Vector3 in [go, go - across * 2.0 * go.dot(across)]:
		var at: Vector3 = body.global_position + way
		if squad.nav.free_way(body.global_position, at):
			_way = PackedVector3Array([at])
			_step = 0
			return
	_way = []

## A shotgun is worth nothing from afar. Across open ground they do not stand and shoot: they run at the enemy from side to side,
## or get out of sight and let him come. Returns true when that decides about the feet.
func _close_in(at: Vector3, far: float) -> bool:
	if far < 8.0:
		_rush = 0.0
		return false
	body.arms.want_aim = far < 10.0 and _loading <= 0.0
	if _rush <= 0.0:
		# Only when it is a few steps, or when they look elsewhere or cannot shoot.
		var to_me: Vector3 = ((body.global_position - at) * Vector3(1, 0, 1)).normalized()
		var bold: bool = far < 10.5 + 2.5 * (1.0 - float(temper["care"])) or _clock < _open_until or (far < 17.0 and squad.faces(_target).dot(to_me) < 0.3)
		if not bold and _clock - _covers_asked > 0.8 and _go_behind(at, 0.0):
			return true
		_rush = rng.randf_range(0.45, 0.75)
		_side = -_side
		var to: Vector3 = ((at - body.global_position) * Vector3(1, 0, 1)).normalized()
		var step: Vector3 = body.global_position + to * 2.6 + Vector3.UP.cross(to) * _side * 1.5
		_way = PackedVector3Array([step]) if squad.nav.free_way(body.global_position, step) else squad.nav.way(body.global_position, at, true)
		_step = 0
	_pace = Player.RUN
	crouched = false
	return true

## While the bolt is worked nobody has to stand in the open: a step out of the line, and back when the next round is in.
func _duck_away(at: Vector3) -> bool:
	if _since_shot > 0.95:
		if _hidden:
			_hidden = false
			if _back.is_finite():
				_way = PackedVector3Array([_back])
				_step = 0
		return not _way.is_empty()
	if _hidden:
		return true
	_hidden = true
	_back = body.global_position
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	for i: int in 8:
		var to: Vector3 = body.global_position + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.5
		if squad.nav.free_way(body.global_position, to) and not space.intersect_ray(Ray.make(at + Vector3.UP * 1.62, to + Vector3.UP * 1.55)).is_empty():
			_way = PackedVector3Array([to])
			_step = 0
			crouched = false
			return true
	crouched = _free_line(1.62 - CROUCH, at) or rng.randf() < 0.5
	return true

func _in_cover(seen: bool) -> void:
	if _arrived():
		crouched = _low_cover
		_back_to_main()
		if has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * 0.7 and spare > 0:
			_reload()
		body.arms.want_aim = _loading <= 0.0 and has_gun()
	else:
		crouched = false
		body.arms.want_aim = seen and _loading <= 0.0 and has_gun()

func _hunt() -> void:
	var far: float = _far_to(_spot)
	crouched = false
	body.arms.want_aim = far < (17.0 if not _is("Shotgun") else 9.0) and _loading <= 0.0 and has_gun()
	_pace = Player.RUN if far > (15.0 if _hurry <= 0.0 else 8.0) or (_is("Shotgun") and far > 6.0) else Player.WALK
	if body.frozen:
		return
	if doing != Doing.HUNT:
		_do(Doing.HUNT, 0.0)
		_way = []
	# The place can be seen, and nobody is there: that was wrong, or they have left.
	if far < 3.0 or (far < 13.0 and _off_target() < 0.12 and _free_line(1.62, _spot)):
		_doubt(0.45 if far < 3.0 else 0.10)
		if far < 3.0:
			_way = []
			return
	if _way.is_empty() or _way[_way.size() - 1].distance_to(_spot) > 3.0:
		_walk_to(_spot)
		# One in front is enough. The others wait a moment and cover, or come from another side.
		var mate: Vector3 = _nearest_mate()
		var follows: bool = mate.is_finite() and mate.distance_to(body.global_position) < 5.0 and mate.distance_to(_spot) < far
		if far > 10.0 and _hurry <= 0.0 and rng.randf() < (0.35 + 0.5 * wits() if follows else 0.5 * wits()):
			_go_round()
		elif follows and rng.randf() < 0.4:
			_do(Doing.HOLD, rng.randf_range(0.6, 1.3))
