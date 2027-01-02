class_name Bot
extends BotDuel
## The mind of one fighter. It keeps what it has seen and heard, decides ten times a second what to do, and moves the aim like a hand does.
## The rules are in docs/AI_Behavior.md. The layers below hold how it is done, this one decides what is done.

const FADE: float = 11.0         # seconds until a sure memory is gone
const TURN_AWAY: float = 0.55    # seconds before a flash goes off in which the face turns away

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
	yaw = heading()
	pitch = 0.0
	_turning = Vector2.ZERO
	_target = -1
	_way = []
	plan = {}
	line = PackedInt32Array()
	order = {}
	goes_in = -9.0
	_cloud = {}
	_pump = {}
	_opened_at = -9.0
	_opens_until = -9.0
	_face = Vector3.INF
	_awaits_until = -9.0
	_awaits_asked = -9.0
	_face_until = -9.0
	_faced.clear()
	_wound = 0.0
	_swung_at = -9.0
	_spray_until = -9.0
	_hurt_at = -99.0
	_news_at = -99.0
	astray = false
	_post = {}
	_watch_at = Vector3.INF
	_calm()
	_swapped_at = -1.0
	_fast = false
	_roams = 0.0
	_guards = false
	_felt.clear()
	_after = {}
	_edges.clear()
	_peek_until = -9.0
	_leap_asked = -9.0
	_caught_until = -9.0
	_guard_until = -9.0
	_ran_at = -9.0
	_look_way = 0.0
	_glance = 0.0
	_glance_left = 0.7
	_hidden = false
	_storms_until = -9.0
	_storm_asked = -9.0
	_corner = Vector3.INF
	_kept.clear()
	_killed_at = -99.0
	_fresh_start()
	_dodged = -99.0
	_beside_at = -9.0
	waking = -1
	_quiet = 0.0
	_asked_at = Vector3.INF
	_arm()
	_do(Doing.MOVE, 0.0)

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
	_do(Doing.MOVE, 0.0)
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
	_look_about(delta)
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
	if _think <= 0.0 and squad.may_think():
		_think = THINK * rng.randf_range(0.85, 1.15)
		_decide()
	_walk(delta)
	_take_off()
	_throwing()
	if has_gun() and body.fights and squad.awake and blind <= 0.0 and _look_off <= 0.0 and doing not in [Doing.FLEE, Doing.THROW, Doing.TAKE]:
		body.arms.want_aim = true   # the gun is up and goes where the eyes go, whatever the feet do
	var left: float = delta
	while left > 0.0:
		_point(minf(left, 1.0 / 60.0))
		left -= 1.0 / 60.0
	if has_gun():
		_shoot(delta)
	else:
		_cut(delta)
	_flick()
	body.arms.scoped = _use_sights()
	body.arms.pitch = pitch
	body.look_at_point = _track + Vector3.UP * 0.2 if sees(_target) else Vector3.INF
	if not body.look_at_point.is_finite() and body.fights and squad.awake and body.arms.aim < 0.3 and blind <= 0.0 and _look_off <= 0.0:
		body.look_at_point = eyes() + gaze_way() * 7.0   # the head shows where he looks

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
				if bright.global_position.distance_to(eyes()) < 10.0 and not (_opened_at > _clock and not _eye_line(bright.global_position)):   # behind a corner from his own one he only waits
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
	_think_back()
	_keep_sides()
	if _jumping():
		return
	if seen and _is("Shotgun") and _loading > 0.0 and _far_to(_spot) < SHOT_REACH:
		_cut_short()
	if not seen:
		_look_for_them()
		_think_of_smoke()
	if _obey():
		return
	if _lurk():
		return
	if _work_the_pump():
		return
	var in_reach: bool = seen and _is("Shotgun") and rounds > 0 and _loading <= 0.0 and _far_to(_spot) < 9.5   # nobody turns his back on somebody he can hit now
	if seen and doing == Doing.COVER and not in_reach and not _arrived() and rounds > 0 and _loading <= 0.0 and has_gun() and rng.randf() < craft() and BotNav.length_of(_way.slice(_step), body.global_position) > 2.5:
		in_reach = true       # too far to run with somebody in front of him: he turns and fights
	if doing == Doing.COVER and _arrived() and not seen and body.health < 45.0 and _spot.is_finite() and rng.randf() < 0.25 * wits() and _smoke_out(_spot):
		return
	if not seen and doing in [Doing.COVER, Doing.HOLD] and not _nook.is_finite() and _wonders():
		return
	if doing == Doing.COVER and _since < _for and not (seen and _arrived() and _loading <= 0.0) and not in_reach:
		_in_cover(seen)
		return
	if _work_the_corner():
		return
	if seen:
		_fight()
		return
	if _out_of_the_line():
		return
	if _move_on():
		return
	if _wants_gun():
		return
	# Whoever goes somewhere drops it for an enemy who may be near. What is far away has to wait: somebody else is there, and the map is to be held.
	var here: bool = doing == Doing.WATCH and not _post.is_empty() and _far_to(_post["at"]) < 1.0
	var short: bool = Items.weapon(main)["class"] == "Shotgun"
	if short and _is("Shotgun") and not body.frozen and _urgent() and _storm():
		return
	if (Items.weapon(main)["class"] in ["Sniper", "Shotgun"] or _guards) and not body.frozen and (here or not _urgent() or short) and _watch_over():
		return
	if not _spot.is_finite() or (not _urgent() and not body.frozen):
		if doing == Doing.HOLD and _since < _for:
			_stand_watch()
			return
		_carry_on()
		return
	# Something is there, but not to be seen.
	_back_to_main()
	if _needs_load(0.45) and _load_safely(_spot):
		return
	if _clock < _open_until and body.global_position.distance_to(_spot) < 14.0:
		# Now, before the magazine is in.
		_hunt()
		_pace = Player.RUN
		return
	if _load_moving():
		return
	if _may_throw():
		return
	if _let_them_come():
		return
	if doing == Doing.HOLD and _since < _for:
		_stand_watch()
		return
	if _is("Shotgun") and doing == Doing.COVER and _far_to(_spot) < 22.0 and _clock - _near_from > 9.0:
		_do(Doing.HOLD, rng.randf_range(2.5, 5.0))   # behind the corner, until they come
		_stand_watch()
		return
	if _is("Sniper") and doing != Doing.HOLD and doing != Doing.HUNT and rng.randf() < 0.75:
		_do(Doing.HOLD, rng.randf_range(1.5, 3.0))   # the long gun up, and let them come
		_stand_watch()
		return
	if _is_weak() and _hurry <= 0.0 and _clock > _storms_until and not _is("Shotgun") and _far_to(_spot) > 5.0 and doing != Doing.HUNT and rng.randf() < craft():
		_do(Doing.HOLD, rng.randf_range(2.5, 5.0))   # with so little left he lets them come, see _better_corner()
		_stand_watch()
		return
	# After them, unless he is the one who would only lose by it.
	var waits: float = 1.15 - _bold()
	if doing == Doing.FIGHT and rng.randf() < float(temper["patience"]) * waits or doing == Doing.COVER and rng.randf() < 0.6 * waits:
		_do(Doing.HOLD, rng.randf_range(0.6, 1.3) + 2.0 * float(temper["patience"]) * waits)
		_stand_watch()
		return
	_hunt()

## Steps close by, and they come nearer: whoever stands still with his gun on the edge shoots first. Returns true while he does that.
var _awaits_until: float = -9.0
var _awaits_asked: float = -9.0
var waited: int = 0              # how often, for the tests
func _let_them_come() -> bool:
	if _clock < _awaits_until:
		if _far_to(_spot) < 3.0:
			_awaits_until = -9.0
			return false
		_stand_watch()
		return true
	if _clock - _news_at > 0.6 or _clock < _awaits_asked or _hurry > 0.0 or _clock < _storms_until or body.frozen or not has_gun() or _loading > 0.0 or not _face.is_finite():
		return false
	_awaits_asked = _clock + rng.randf_range(2.0, 4.0)
	var far: float = squad.ground.walk(squad.ground.of(_spot), squad.ground.of(body.global_position))
	if far > 15.0 or _eye_line(_spot) or eyes().distance_to(_face) < 3.0 or rng.randf() > 0.20 + 0.70 * wits():
		return false
	_awaits_until = _clock + rng.randf_range(1.0, 2.2)
	waited += 1
	_do(Doing.HOLD, _awaits_until - _clock)
	_stand_watch()
	return true

var _corner: Vector3 = Vector3.INF   # the better place to which he goes first
var _asked_corner: float = -9.0
func _stand_watch() -> void:
	if _since < 0.15 and _clock - _asked_corner > 1.5:
		_asked_corner = _clock
		_corner = _better_corner()
		if _corner.is_finite():
			_walk_to(_corner)
			_for += 2.0
	if _corner.is_finite():
		if not _way.is_empty() and _far_to(_corner) > 0.6 and _clock - _asked_corner < 3.5:
			crouched = false
			_pace = Player.RUN if _clock - _hurt_at < 3.0 or rng.randf() > wits() else Player.WALK
			body.arms.want_aim = _loading <= 0.0 and has_gun()
			return
		_corner = Vector3.INF
	_way = []
	crouched = crouched or (_since < 0.2 and rng.randf() < 0.25)
	body.arms.want_aim = _loading <= 0.0 and has_gun()

func _in_cover(seen: bool) -> void:
	if _arrived() and seen and _loading > 0.0 and not body.frozen:
		body.arms.want_aim = true   # he can be seen here after all: nobody loads standing in front of an enemy
		_pace = Player.RUN
		if _clock - _covers_asked < 1.0 or not _go_behind(_spot, 0.0):
			_dance(_spot, _far_to(_spot))
	elif _arrived():
		crouched = _low_cover
		_back_to_main()
		if has_gun() and _loading <= 0.0 and rounds < int(data["magazine"]) * 0.7 and spare > 0:
			_reload()
		body.arms.want_aim = _loading <= 0.0 and has_gun()
	else:
		crouched = false
		body.arms.want_aim = seen and _loading <= 0.0 and has_gun()
		if not seen and _needs_load(0.35):
			_reload()   # out of their sight already: the hands do not have to wait for the feet

## Loading, with nothing to stand behind: he keeps moving, his face to where they may be, and does not run into them with an empty gun.
func _load_moving() -> bool:
	if _loading <= 0.0 or body.frozen or not _exposed():
		return false
	if _clock - _covers_asked > 1.0 and (_go_to_den(9.0) or _go_behind(_spot, 0.0)):
		return true
	body.arms.want_aim = true   # the gun stays down until it is loaded, only the body turns
	_pace = Player.RUN
	_dance(_spot, _far_to(_spot))
	return true

## The way to them begins in another direction, round a wall: then he looks where he walks and not at the wall.
func _way_leads_off() -> bool:
	if _way.is_empty() or _step >= _way.size():
		return false
	var there: Vector3 = (_way[_step] - body.global_position) * Vector3(1, 0, 1)
	return there.length() > 0.5 and there.normalized().dot(((_spot - body.global_position) * Vector3(1, 0, 1)).normalized()) < -0.1 and not _eye_line(_spot)

func _hunt() -> void:
	var far: float = _far_to(_spot)
	crouched = false
	body.arms.want_aim = far < (17.0 if not _is("Shotgun") else 9.0) and _loading <= 0.0 and has_gun() and not _way_leads_off()
	_pace = Player.RUN if far > (15.0 if _hurry <= 0.0 else 8.0) or (_is("Shotgun") and far > 6.0) else Player.WALK
	if doing != Doing.HUNT:
		_sneaks = rng.randf() < 0.1 + 0.7 * wits()
	if _sneaks and far < 24.0 and _hurry <= 0.0 and _clock > _storms_until and _clock > _open_until and _clock - _hurt_at > 3.0:
		_pace = Player.WALK   # running is heard over 25 metres: whoever knows that comes quietly
	if body.frozen:
		return
	if doing != Doing.HUNT:
		_do(Doing.HUNT, 0.0)
		_way = []
	# The place can be seen, and nobody is there: that was wrong, or they have left.
	if far < 3.0 or (far < 13.0 and _off_target() < 0.12 and _eye_line(_spot)):
		_doubt(0.45 if far < 3.0 else 0.10)
		if far < 3.0:
			_way = []
			return
	if _way.is_empty() or _way[_way.size() - 1].distance_to(_spot) > 3.0:
		if not (_is("Shotgun") and far > 7.0 and rng.randf() < craft() and _creep_to(_spot)):
			_walk_to(_spot)
		# One in front is enough. The others wait a moment and cover, or come from another side.
		var mate: Vector3 = _nearest_mate()
		var follows: bool = mate.is_finite() and mate.distance_to(body.global_position) < 5.0 and mate.distance_to(_spot) < far
		var busy: bool = _mate_on(_spot).is_finite()   # a mate holds him there: from the other side then
		if far > 8.0 and (_hurry <= 0.0 or busy) and rng.randf() < (0.35 + 0.55 * wits() if follows or busy else 0.5 * wits()):
			_go_round()
		elif follows and _clock > _storms_until and squad.clock > goes_in and rng.randf() < 0.4:
			_do(Doing.HOLD, rng.randf_range(0.6, 1.3))

## What he is up to, in a few words, for whoever looks through his eyes in the trial version.
func plan_words() -> String:
	var who: String = squad.name_of(_target) if _target >= 0 else "a sound"
	if body.down >= 0.0:
		return "Down"
	if not body.fights:
		return "Walks his round and fights nobody"
	if blind > 0.0:
		return "Blinded: gets away from memory"
	if _look_off > 0.0:
		return "Turns his face away from a flash"
	if body.air > 0.0:
		return {"cover": "Jumps across and shoots, into cover", "look": "Jumps for a look"}.get(_jump.get("kind", ""), "Jumps and shoots")
	var loads: String = " and loads" if _loading > 0.0 else ""
	if not order.is_empty():
		return "Together: %s" % order["kind"]
	if not _cloud.is_empty() and _clock > float(_cloud["from"]):
		return "Waits in his smoke for one who comes near"
	if not _pump.is_empty():
		return "Pumps behind cover, comes out on the other side"
	if _clock < _peek_until:
		return "Looks both ways before he steps into the open"
	match doing:
		Doing.FIGHT:
			return ("Works from a corner against %s" if _nook.is_finite() else "Fights %s") % who + loads
		Doing.COVER:
			return ("In a safe corner" if _arrived() else "Runs for a safe corner") + loads
		Doing.HUNT:
			if _clock < _storms_until:
				return "Rushes in on %s" % who
			if _clock < _open_until:
				return "Goes now: %s is loading" % who
			if _hurry > 0.0:
				return "Runs to help, after %s" % who
			return ("Goes after %s without a sound" if _pace <= Player.WALK else "Goes after %s") % who + loads
		Doing.HOLD:
			return ("Waits for %s to come out" if _spot.is_finite() else "Stops and listens%.0s") % who + loads
		Doing.WATCH:
			return ("Watches from his place" if _way.is_empty() else "On the way to a place to watch from") + loads
		Doing.THROW:
			return "Throws: %s" % Items.weapon(body.arms.item)["name"]
		Doing.FLEE:
			return "Runs from a grenade"
		Doing.TAKE:
			return "Fetches a gun from the ground"
	if plan.is_empty():
		return "Thinks where to go" + loads
	var where: String = SpiceDepot.zone_at(plan["after"] if plan["after"] is Vector3 else squad.ground.at[plan["after"]])
	return {"attack": "Goes for them: %s", "round": "Goes round to them: %s", "wait": "To a corner, waits for them: %s", "place": "To a place that counts: %s"}[plan["what"]] % where + loads

## What he knows of the others: [words, how sure, place, whether he sees him now]. Best known first.
func knowledge() -> Array[Array]:
	var all: Array[Array] = []
	for n: int in known:
		var m: Dictionary = known[n]
		if not squad.alive(n) or not (m["at"] as Vector3).is_finite() or (float(m["sure"]) < 0.05 and not m["visible"]):
			continue
		var far: float = body.global_position.distance_to(m["at"])
		var ago: float = _clock - float(m["last"])
		all.append(["%s: %s, %.0f m" % [squad.name_of(n), "sees him" if m["visible"] else ("seen %.0f s ago" % ago if ago < 60.0 else "told by a mate"), far], 1.0 if m["visible"] else float(m["sure"]), m["at"], m["visible"]])
	for r: Dictionary in rumours:
		all.append(["Somebody heard, about %.0f m" % body.global_position.distance_to(r["at"]), float(r["sure"]), r["at"], false])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return all

func way_ahead() -> PackedVector3Array:
	return _way.slice(_step) if _step < _way.size() else PackedVector3Array()
