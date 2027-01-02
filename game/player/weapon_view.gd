class_name WeaponView
extends WeaponHand
## Moves the camera, the weapon and both hands in the first person.

const GRIP: Vector3 = Vector3(0.10, -0.19, -0.37)
const PISTOL_AT: Vector3 = Vector3(0.100, -0.012, -0.055)   # the pistol from the hip: to the right, up, back
const PISTOL_TURN: Vector2 = Vector2(0.10, 0.15)           # and how far it is lifted and turned to the left
## How far the weapon turns while the magazine is changed: up, sideways, around its barrel.
const RELOAD_TILT: Dictionary = {"ironhorn": Vector3(0.24, -0.26, 0.34), "swiftlet": Vector3(0.26, -0.30, 0.36), "heron": Vector3(0.24, -0.26, 0.38), "tern": Vector3(0.34, -0.16, 0.30)}
const RELOAD_SHIFT: Dictionary = {"ironhorn": Vector3(-0.03, 0.075, -0.05), "swiftlet": Vector3(-0.03, 0.085, -0.05), "heron": Vector3(-0.03, 0.07, -0.05), "tern": Vector3(-0.03, 0.075, -0.02)}
const BOLT_TILT: Vector3 = Vector3(0.02, 0.14, -0.14)      # the long rifle while its bolt is worked after a shot: muzzle to the left, its right side up
const BOLT_SHIFT: Vector3 = Vector3(-0.06, 0.02, -0.10)
const TO_KNOB: Vector3 = Vector3(0.060, -0.025, -0.025)     # the hand swings aside on its way there and back, round the bolt and not through it
const HANDS_OF: Dictionary = {"kelp_knife": "knife", "squall": "grenade", "fogbank": "smoke", "whiteout": "flash", "parrot": "decoy", "c4": "charge"}
const BELT: Vector3 = Vector3(-0.14, -0.34, 0.16)    # where the left hand fetches magazines and shells, seen from the gun
const POUCH: Vector3 = Vector3(-0.15, -0.20, 0.09)   # shells come from higher up, so they can be seen
const AWAY: Vector3 = Vector3(-0.22, -0.40, 0.20)    # the left hand when it has nothing to do

var shake: Vector3 = Vector3.ZERO   # an explosion near by: pitch, turn and roll of the view
var stoop: float = 0.0           # how far the player bends over the case
var _press: float = 0.0         # how far the trigger finger is pulled
var _calm_shift: Vector3 = Vector3.ZERO
var _calm_tilt: Vector3 = Vector3.ZERO
var _sway: Vector2 = Vector2.ZERO
var _clock: float = 0.0
var hands: ViewHands = ViewHands.new()
## For the graphics check: the arms or the weapon can be left out of the picture.
var arms_drawn: bool = true
var gun_drawn: bool = true

## How high the picture is, in degrees, with the sights so far up: 0 to 1. The same for the player and for bots.
static func height_of_view(kind: String, sights: float) -> float:
	return lerpf(60.0, 13.0 if kind == "Sniper" else 44.0, smoothstep(0.0, 1.0, sights))

## And how wide, on a screen of 16:9.
static func width_of_view(kind: String, sights: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(height_of_view(kind, sights)) * 0.5) * 16.0 / 9.0))

func _place_camera(delta: float) -> void:
	if apart:
		return
	# Whoever sets the C4 bends over it, and straightens up again without haste.
	var bow: float = Planting.stoop(_plant / float(data["plant"])) if _planting else 0.0
	stoop = lerpf(stoop, bow, 1.0 - exp(-delta * (16.0 if _planting else 6.5)))
	if stoop < 0.001:
		stoop = 0.0
	var about: Basis = Basis(Vector3.UP, -deg_to_rad(aim_heading()))
	var look: float = lerpf(aim_elevation(), lerpf(-8.0, -41.0, sqrt(stoop)), 0.92 * smoothstep(0.0, 0.55, stoop))
	camera.global_position = player.global_position + Vector3.UP * (player.eye - 0.20 * stoop) - about.z * 0.12 * stoop
	camera.global_basis = about * Basis(Vector3.RIGHT, deg_to_rad(look)) * Basis.from_euler(shake)
	camera.fov = height_of_view(data["class"], aim)

func _place_view(delta: float) -> void:
	var heavy: bool = data["class"] in ["Sniper", "Shotgun"]
	_kick *= exp(-delta * (6.5 if heavy else 14.0))
	_bolt_kick = maxf(0.0, _bolt_kick - delta * 13.0)
	_fire.fade(delta)
	var view: Node3D = _views[current]
	view.visible = not scoped() and gun_drawn
	var turn: Quaternion = Quaternion(_vec(_meta[current]["forward"]).normalized(), Vector3.FORWARD)
	var sight: Vector3 = turn * _vec(_meta[current]["sight"])
	var k: float = smoothstep(0.0, 1.0, aim)
	var hip: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.012, 0.0))
	var ads: Transform3D = Transform3D(Basis(turn), Vector3(-sight.x, -sight.y, -0.11 if current == "tern" else 0.05))   # a pistol is held out
	var place: Transform3D = hip.interpolate_with(ads, k)
	var flat: float = Vector2(player.velocity.x, player.velocity.z).length()
	var bob: float = (0.0 if player.stance == "air" else flat / Player.RUN) * lerpf(1.0, 0.12, k)
	# The weapon dips once for each footstep that is heard.
	var phase: float = player.stride_phase * PI
	place.origin += Vector3(cos(phase) * 0.007, -absf(cos(phase)) * 0.010, 0.0) * bob
	place.origin += Vector3(sin(_clock * 1.1) * 0.0012, sin(_clock * 1.7) * 0.0015, 0.0) * (1.0 - k)
	_sway = _sway.lerp(Vector2(player.turn_rate.x, player.turn_rate.y).limit_length(1.0), 1.0 - exp(-delta * 9.0))
	place.origin += Vector3(-_sway.x * 0.010, _sway.y * 0.008, 0.0) * (1.0 - k * 0.8)
	if current == "tern":
		# Low on the right and turned towards the crosshair, so that the hands leave the middle of the picture open.
		var aside: Basis = Basis(Vector3.UP, PISTOL_TURN.y * (1.0 - k)) * Basis(Vector3.RIGHT, PISTOL_TURN.x * (1.0 - k))
		place.origin += PISTOL_AT * (1.0 - k) + place.basis * (GRIP - aside * GRIP)
		place.basis = place.basis * aside
	hands.visible = not scoped() and arms_drawn
	hands.tuck = 1.0 if HANDLING[current]["kind"] == "knife" else (k * 3.0 if heavy else k)
	hands.aim = k
	hands.under = 1.0 if current == "tern" else 0.0
	var line: float = hands.under * (1.0 - k)   # while aiming the arms drop away under the hands, or they would fill the picture
	hands.straight["r"] = line
	hands.straight["l"] = lerpf(hands.straight["l"], line if reloading <= 0.0 else 0.0, 1.0 - exp(-delta * 12.0))   # it has work to do while reloading
	var bolt: float = _bolt_kick * float(HANDLING[current].get("kick_travel", 0.0))
	var lift: float = 0.0
	var tilt: Vector3 = Vector3.ZERO
	var shift: Vector3 = Vector3.ZERO
	var travel: float = HANDLING[current].get("bolt_travel", 0.0)
	var grips: Dictionary = hands.grips[HANDS_OF.get(current, current)]
	var mag: Transform3D = Transform3D.IDENTITY
	var mag_seen: bool = current != "bulkhead"
	var left: Array = [[0.0, "fore"]]      # keys: time, grip, offset, part it follows, way around
	var right: Array = [[0.0, "hold"]]
	var t: float = 0.0
	var loose: float = 0.0                  # how far the right hand has let go
	var setting: float = -1.0               # how far the C4 is set
	var down: Vector3 = -_vec(_meta[current]["up"]).normalized()
	var ahead: Vector3 = -_back()
	if not is_gun():
		left = [[0.0, "ring" if grips.has("ring") else "", AWAY]]
		var act: Array = _item_pose()
		shift = act[0]
		tilt = act[1]
		if HANDLING[current]["kind"] == "plant":
			# The left hand keeps the case; one finger of the right hand types, and only that finger goes down.
			left = [[0.0, "fore"]]
			setting = _plant / float(data["plant"])
			hands.straight["r"] = lerpf(0.6, 1.0, Planting.typing(setting))   # forearm, wrist and back of the hand in one line
			hands.straight["l"] = 0.6
		if HANDLING[current]["kind"] == "throw":
			_parts[current]["body"].visible = not _let_go
			mag_seen = _pin < PIN * 0.56 and not _let_go
			loose = smoothstep(0.09, 0.16, _throwing) if _throwing >= 0.0 else 0.0
			if _pin >= 0.0 and _throwing < 0.0 and _pin < PIN * 1.25:
				t = _pin / PIN
				var pulled: Vector3 = Vector3(-0.075, 0.012, 0.018)
				left = [[0.0, "ring", AWAY], [0.40, "ring", Vector3.ZERO, "", Vector3(-0.03, -0.03, 0.05)], [0.52, "ring"], [0.70, "ring", pulled], [1.25, "ring", AWAY]]
				if t > 0.52:
					mag = Transform3D(Basis.IDENTITY, _path(t, [[0.52, Vector3.ZERO], [0.70, pulled], [1.25, AWAY]]))
					mag_seen = true
	elif reloading > 0.0 and HANDLING[current]["kind"] == "shells":
		# The gun lifts its muzzle and turns its belly to the left; the hand brings shells from below, one by one, and the thumb pushes each
		# into the tube. It lies straight again before the hand is back on the pump, or the arm would have to come from above.
		var up: float = smoothstep(0.0, 0.30, _reload_time) if _finish <= 0.0 else 1.0 - smoothstep(0.0, 0.26, _finish)
		tilt = Vector3(0.46, -0.10, 0.62) * up
		shift = Vector3(-0.050, 0.085, -0.075) * up
		var low: Vector3 = down * 0.030 - ahead * 0.030
		var pushed: Vector3 = -down * 0.030 + ahead * 0.030
		if _shell_left > 0:
			t = _shell_time / shell_step()
			left = [[0.0, "fore"] if _first_shell else [0.0, "shell", pushed], [0.30, "shell", POUCH, "", Vector3(-0.03, -0.03, 0.02)], [0.36, "shell", POUCH], [0.52, "shell", low, "", Vector3(-0.02, -0.02, 0.0)], [0.60, "shell"], [0.72, "shell", pushed], [0.80, "shell", pushed], [1.0, "shell", pushed]]
			mag = Transform3D(Basis.IDENTITY, _path(t, [[0.0, POUCH], [0.36, POUCH], [0.52, low], [0.60, Vector3.ZERO], [0.72, pushed], [0.80, pushed + ahead * 0.055]]))
			mag_seen = t > 0.30 and t < 0.80
			shift += -down * 0.006 * _there_and_back(t, 0.58, 0.70, 0.74, 0.88)
		else:
			t = _finish
			left = [[0.0, "shell", pushed], [0.26, "fore", Vector3.ZERO, "bolt", Vector3(-0.04, -0.03, 0.0)], [1.0, "fore", Vector3.ZERO, "bolt"]]
			bolt = travel * _there_and_back(_finish, 0.30, 0.44, 0.50, 0.64)
			tilt += Vector3(0.05, 0.0, 0.04) * _there_and_back(_finish, 0.28, 0.42, 0.50, 0.72)
	elif reloading > 0.0:
		t = 1.0 - reloading / float(data["reload"])
		var held: float = smoothstep(0.0, 0.11, t) * (1.0 - smoothstep(0.86, 1.0, t))
		var well: float = held * (1.0 - smoothstep(0.62, 0.74, t))
		var rest: float = held - well
		tilt = RELOAD_TILT[current] * well + Vector3(0.09, -0.06, -0.16) * rest
		shift = RELOAD_SHIFT[current] * well + Vector3(-0.03, 0.035, -0.02) * rest
		mag = _magazine(t, down, ahead)
		mag_seen = t < 0.33 or t > 0.36
		var around: Vector3 = Vector3(-0.055, -0.045, 0.02)
		var pull: float = _there_and_back(t, 0.76, 0.82, 0.835, 0.85)
		var home: Vector3 = _back() * travel
		match HANDLING[current]["kind"]:
			"bolt":
				left = [[0.0, "fore"], [0.11, "mag", Vector3.ZERO, "mag", around], [0.60, "mag", Vector3.ZERO, "mag"], [0.73, "fore", Vector3.ZERO, "", around]]
				lift = _there_and_back(t, 0.755, 0.79, 0.91, 0.94)
				bolt = travel * _there_and_back(t, 0.79, 0.84, 0.86, 0.91)
				right = [[0.0, "hold"], [0.655, "hold"], [0.75, "bolt", Vector3.ZERO, "bolt", Vector3(0.05, 0.03, 0.03)], [0.94, "bolt", Vector3.ZERO, "bolt"], [1.0, "hold", Vector3.ZERO, "", Vector3(0.05, 0.01, 0.03)]]
			_:
				if current == "ironhorn":
					# The left hand goes back to the wood while the right hand pulls the handle and lets it fly.
					left = [[0.0, "fore"], [0.11, "mag", Vector3.ZERO, "mag", around], [0.60, "mag", Vector3.ZERO, "mag"], [0.72, "fore", Vector3.ZERO, "", around]]
					bolt = travel * pull
					right = [[0.0, "hold"], [0.655, "hold"], [0.75, "handle", Vector3.ZERO, "bolt", Vector3(0.05, 0.02, 0.0)], [0.83, "handle", Vector3.ZERO, "bolt"], [0.831, "handle", home], [0.98, "hold", Vector3.ZERO, "", Vector3(0.05, 0.0, 0.02)]]
				elif current == "swiftlet":
					left = [[0.0, "fore"], [0.11, "mag", Vector3.ZERO, "mag", around], [0.60, "mag", Vector3.ZERO, "mag"], [0.735, "handle", Vector3.ZERO, "bolt", Vector3(-0.07, 0.0, 0.02)], [0.83, "handle", Vector3.ZERO, "bolt"], [0.831, "handle", home], [0.97, "fore", Vector3.ZERO, "", around]]
					bolt = travel * pull
				else:
					# The left hand leaves the bottom of the grip, the empty magazine drops out by itself, and a full one comes from the belt.
					var reach: Vector3 = AWAY * 0.9
					left = [[0.0, "fore"], [0.10, "fore", down * 0.075 - ahead * 0.02], [0.24, "mag", reach], [0.36, "mag", Vector3.ZERO, "mag"], [0.60, "mag", Vector3.ZERO, "mag"], [0.735, "slide", Vector3.ZERO, "bolt", Vector3(-0.07, 0.03, 0.02)], [0.83, "slide", Vector3.ZERO, "bolt"], [0.831, "slide", home], [0.98, "fore", Vector3.ZERO, "", Vector3(-0.06, -0.05, 0.02)]]
					bolt = travel * (pull if not _from_empty else (1.0 if t < 0.835 else 1.0 - smoothstep(0.835, 0.85, t)))
		if t > 0.545 and t < 0.62:
			shift += -down * 0.010 * sin((t - 0.545) / 0.075 * PI)
		shift += _back() * 0.010 * pull
	else:
		if current == "bulkhead":
			left = [[0.0, "fore", Vector3.ZERO, "bolt"]]
		if ammo[current] > 0 and _chambering < 1.4:
			t = _chambering
			if current == "bulkhead":
				bolt = travel * _there_and_back(_chambering, 0.20, 0.33, 0.38, 0.54)
				tilt = Vector3(0.05, 0, 0.05) * _there_and_back(_chambering, 0.16, 0.30, 0.42, 0.62) * (1.0 - k * 0.6)
			elif current == "heron":
				lift = _there_and_back(_chambering, 0.36, 0.46, 0.92, 1.02)
				bolt = travel * _there_and_back(_chambering, 0.46, 0.60, 0.76, 0.92)
				right = [[0.0, "hold"], [0.05, "hold"], [0.35, "knob", Vector3.ZERO, "knob", TO_KNOB], [1.03, "knob", Vector3.ZERO, "knob"], [1.34, "hold", Vector3.ZERO, "", TO_KNOB]]
				# The rifle comes off the eye: an arm's length away, its right side turned up, so that hand and bolt are seen working.
				var off: float = _there_and_back(_chambering, 0.08, 0.36, 0.98, 1.28)
				tilt = BOLT_TILT * off + Vector3(0.05, -0.02, 0.0) * _there_and_back(_chambering, 0.46, 0.58, 0.74, 0.90)
				shift = BOLT_SHIFT * off
		if current == "tern" and ammo[current] <= 0:
			bolt = travel
	# The bolt turns in its bed, so its handle swings up. Every part gets its whole place anew, so nothing is ever left behind in the air.
	var bolt_at: Transform3D = bolt_place(_meta[current], lift, bolt)
	if _parts[current].has("mag"):
		_put_part("mag", mag)
		(_parts[current]["mag"] as MeshInstance3D).visible = mag_seen
	if _parts[current].has("bolt"):
		_put_part("bolt", bolt_at)
	if inspecting >= 0.0:
		var seen: Array = _inspect_pose()
		shift += seen[0]
		tilt += seen[1]
	var calm: float = 1.0 - exp(-delta * 26.0)
	_calm_shift = _calm_shift.lerp(shift, calm)
	_calm_tilt = _calm_tilt.lerp(tilt, calm)
	shift = _calm_shift
	tilt = _calm_tilt
	# Drawing: up from below, with a turn of the wrist.
	var draw: float = smoothstep(0.0, DRAW, _swap)
	place.origin += Vector3(0.05, -0.36, 0.06) * draw
	tilt += Vector3(-0.55, 0.0, -0.45) * draw
	var power: float = (2.1 if heavy else 1.0) * lerpf(1.0, 0.45, k)
	place.origin += Vector3(0.0, 0.004, 0.026) * _kick * power + shift
	# Turns around the grip, so the right hand stays where it is.
	var twist: Basis = Basis(Vector3.RIGHT, 0.030 * _kick * power + tilt.x) * Basis(Vector3.UP, tilt.y) * Basis(Vector3.BACK, 0.022 * _kick * _roll * power - tilt.z)
	var pivot: Vector3 = GRIP if is_gun() else _vec(_meta[current]["middle"])
	place.origin += place.basis * (pivot - twist * pivot)
	place.basis = place.basis * twist
	if setting > Planting.PUT_FROM:
		var down_to: float = Planting.put(setting)
		place = place.interpolate_with(_floor_seen(), down_to)
	elif _give_up > 0.0 and current == "c4":
		place = _from_place.interpolate_with(place, Planting.soft(1.0, 0.0, _give_up))
	view.transform = place
	_burn()
	# The turned bolt takes the hand along by its knob; the wrist only follows a little.
	var hold_at: Transform3D = bolt_at
	var pinch_at: Transform3D = bolt_at      # after a shot the hand stays upright, so the forearm keeps coming from below
	if lift > 0.0:
		var knob: Vector3 = _vec(_meta[current]["bolt"])
		var some: Basis = Basis(_back(), 0.34 * lift)
		hold_at = Transform3D(some, bolt_at * knob - some * knob)
		some = Basis(_back(), -0.25 * lift)
		pinch_at = Transform3D(some, bolt_at * knob - some * knob)
	var followed: Dictionary = {"": Transform3D.IDENTITY, "mag": mag, "bolt": hold_at, "knob": pinch_at}
	# The finger pulls the trigger, and lies still while the hand is busy elsewhere.
	var pulling: float = 1.0 if is_gun() and ((trigger and reloading <= 0.0 and _swap <= 0.0 and not locked and Items.is_automatic(data)) or _since_shot < 0.07) else 0.0
	_press = lerpf(_press, pulling, 1.0 - exp(-delta * (60.0 if pulling > 0.0 else 22.0)))
	_right_now = hands.squeezed(_hand_at(right, t, grips, followed), _press)
	if loose > 0.0:
		_right_now = hands.opened(_right_now, loose * 0.8)
	if setting >= 0.0:
		_right_now = _typing_hand(setting, grips)
	hands.put("r", _off_case(_right_now, setting, Vector3(0.10, -0.16, 0.30)).moved(place))
	if left[0][1] == "":
		left = [[0.0, "ring", AWAY]]
		grips = hands.grips["grenade"]
	_left_now = _hand_at(left, t, grips, followed)
	if setting >= 0.0 and _give_up > 0.0:
		var back: float = Planting.soft(1.0, 0.0, _give_up)
		_right_now = hands.blend(_from_right, _right_now, back, Vector3.ZERO, 0.0)
		_left_now = hands.blend(_from_left, _left_now, back, Vector3.ZERO, 0.0)
		hands.put("r", _right_now.moved(place))
	# A free left hand hangs beside the view and does not move with the other one.
	var free: bool = left.size() == 1 and left[0].size() > 2 and left[0][2] == AWAY
	hands.put("l", _off_case(_left_now, setting, Vector3(-0.10, -0.16, 0.30)).moved(hip if free else place))

## The case stands on the floor: the fingers open, and the hands come back to the body.
func _off_case(hand: ViewHands.Pose, s: float, to: Vector3) -> ViewHands.Pose:
	if s <= Planting.PUT:
		return hand
	var k: float = Planting.let_go(s)
	var p: ViewHands.Pose = hands.opened(hand, minf(1.0, k * 2.0) * 0.7)
	p.at.origin += to * k * k + Vector3(signf(to.x) * 0.03, 0.0, 0.0) * minf(1.0, k * 2.5)
	return p

## The right hand while the C4 is set: from the side of the case over to the keys, along them, back, and off.
func _typing_hand(s: float, grips: Dictionary) -> ViewHands.Pose:
	var m: Dictionary = _meta["c4"]
	var at: Vector3 = Planting.finger(s, code)
	var key: Vector3 = _vec(m["screen_right"]) * at.x * Planting.STEP.x + _vec(m["screen_up"]) * at.y * Planting.STEP.y + _vec(m["up"]) * at.z
	var typed: ViewHands.Pose = (grips["press"] as ViewHands.Pose).moved(Transform3D(Basis.IDENTITY, key))
	return hands.blend(grips["hold"], typed, Planting.typing(s), Vector3(0.022, 0.030, 0.012), 0.35)

## Which grip a hand has at this moment, on its way from one key to the next.
func _hand_at(keys: Array, t: float, grips: Dictionary, followed: Dictionary) -> ViewHands.Pose:
	var last: int = keys.size() - 1
	for i: int in last:
		if t < float(keys[i + 1][0]):
			var a: ViewHands.Pose = _key(keys[i], grips, followed)
			if t <= float(keys[i][0]):
				return a
			var b: ViewHands.Pose = _key(keys[i + 1], grips, followed)
			var s: float = smoothstep(float(keys[i][0]), float(keys[i + 1][0]), t)
			return hands.blend(a, b, s, keys[i + 1][4] if keys[i + 1].size() > 4 else Vector3.ZERO, 0.0 if keys[i][1] == keys[i + 1][1] else 1.0)
	return _key(keys[last], grips, followed)

func _key(key: Array, grips: Dictionary, followed: Dictionary) -> ViewHands.Pose:
	var by: Transform3D = followed[key[3]] if key.size() > 3 else Transform3D.IDENTITY
	if key.size() > 2:
		by.origin += key[2]
	return (grips[key[1]] as ViewHands.Pose).moved(by)

## The magazine while it is changed: out, down to the belt, and a full one back in.
func _magazine(t: float, down: Vector3, ahead: Vector3) -> Transform3D:
	var pivot: Vector3 = _vec(_meta[current]["mag"])
	var out: Vector3 = down * 0.13
	var turn: float = 0.0
	var at: Vector3
	var side: float = 0.0
	if current == "ironhorn":
		# This one rocks: its front edge is the hinge.
		pivot += ahead * 0.045 - down * 0.02
		out = down * 0.12 + ahead * 0.05
		turn = 0.42 * _there_and_back(t, 0.15, 0.20, 0.50, 0.565)
	if current == "tern":
		at = _path(t, [[0.0, Vector3.ZERO], [0.11, Vector3.ZERO], [0.17, down * 0.16], [0.26, down * 0.75], [0.33, down * 0.9]]) if t < 0.345 else _path(t, [[0.345, BELT * 0.9], [0.36, BELT * 0.9], [0.48, down * 0.125], [0.565, Vector3.ZERO]])
		if t >= 0.345:
			side = 0.5 * (1.0 - smoothstep(0.36, 0.47, t))
	else:
		at = _path(t, [[0.0, Vector3.ZERO], [0.15 if current != "ironhorn" else 0.18, Vector3.ZERO], [0.22, out], [0.31, BELT], [0.38, BELT], [0.49, out], [0.565, Vector3.ZERO]])
		side = 0.45 * _there_and_back(t, 0.21, 0.31, 0.38, 0.48)
	var b: Basis = Basis(ahead.cross(-down).normalized(), turn) * Basis(ahead, side)
	return Transform3D(b, pivot - b * pivot + at)

## Where a knife or a grenade is held at this moment: shift and tilt.
func _item_pose() -> Array:
	var breath: Vector3 = Vector3(sin(_clock * 1.3) * 0.0015, sin(_clock * 1.9) * 0.0022, 0.0)
	if HANDLING[current]["kind"] == "knife":
		var at: Vector3 = Vector3(-0.020, 0.030, 0.0)      # a fist low on the right, the blade up and across
		var turn: Vector3 = Vector3(0.85, 0.40, -0.10)
		if _slash < 0.0:
			return [at + breath, turn + Vector3(sin(_clock * 1.9 + 0.6) * 0.008, sin(_clock * 1.3) * 0.010, 0.0)]
		var s: float = _slash / (STAB if _stab else SLASH)
		if _stab:
			# Back to the hip with the point forward, straight out, held for a moment, and home.
			return [_path(s, [[0.0, at], [0.20, Vector3(0.030, 0.015, 0.075)], [0.36, Vector3(-0.115, 0.075, -0.225)], [0.46, Vector3(-0.118, 0.077, -0.235)], [0.74, Vector3(-0.030, 0.015, -0.03)], [1.0, at]]),
				_path(s, [[0.0, turn], [0.20, Vector3(0.30, 0.22, -0.10)], [0.36, Vector3(0.12, 0.45, 0.30)], [0.46, Vector3(0.10, 0.45, 0.31)], [0.74, Vector3(0.45, 0.34, 0.0)], [1.0, turn]])]
		if _slash_turn == 0:
			# From right to left.
			return [_path(s, [[0.0, at], [0.22, Vector3(0.065, 0.055, 0.010)], [0.42, Vector3(-0.115, 0.050, -0.150)], [0.56, Vector3(-0.250, 0.0, -0.080)], [0.80, Vector3(-0.10, -0.03, 0.0)], [1.0, at]]),
				_path(s, [[0.0, turn], [0.22, Vector3(0.75, -0.35, -0.35)], [0.42, Vector3(0.10, 0.50, 0.30)], [0.56, Vector3(0.10, 1.10, 0.55)], [0.80, Vector3(0.45, 0.80, 0.20)], [1.0, turn]])]
		# And back from left to right, higher to lower.
		return [_path(s, [[0.0, at], [0.22, Vector3(-0.200, 0.080, -0.030)], [0.42, Vector3(-0.060, 0.060, -0.150)], [0.56, Vector3(0.080, 0.005, -0.070)], [0.80, Vector3(0.020, 0.0, 0.0)], [1.0, at]]),
			_path(s, [[0.0, turn], [0.22, Vector3(0.55, 1.15, 0.30)], [0.42, Vector3(0.10, 0.40, -0.10)], [0.56, Vector3(0.20, -0.40, -0.40)], [0.80, Vector3(0.60, 0.05, -0.20)], [1.0, turn]])]
	if HANDLING[current]["kind"] == "plant":
		var held: Vector3 = Vector3(0.010, 0.030, -0.045)
		var s: float = _plant / float(data["plant"])
		var near: float = Planting.soft(0.0, 0.20, s)
		return [breath + held.lerp(Vector3(-0.005, 0.066, -0.020), near), Vector3(lerpf(-0.10, 0.06, near), 0.0, 0.0)]
	var low: float = -0.75 if _lob else 1.0
	var cocked: Vector3 = Vector3(0.045, 0.085 * low, 0.095)
	var turned: Vector3 = Vector3(0.55 * low, -0.15, -0.10)
	if _throwing >= 0.0:
		var s: float = _throwing / THROW
		return [_path(s, [[0.0, cocked], [0.08, cocked + Vector3(0.0, 0.008 * low, 0.018)], [0.28, Vector3(-0.070, 0.090, -0.200)], [0.50, Vector3(-0.140, -0.120, -0.140)], [1.0, Vector3(-0.06, -0.42, 0.02)]]),
			_path(s, [[0.0, turned], [0.08, turned * 1.12], [0.28, Vector3(-0.70, 0.15, 0.05)], [0.50, Vector3(-1.10, 0.30, 0.10)], [1.0, Vector3(-0.90, 0.20, 0.0)]])]
	if _pin >= 0.0:
		var s: float = minf(1.6, _pin / PIN)
		# Both hands meet in the middle, pull apart, and the throwing arm goes back.
		return [breath * 0.5 + _path(s, [[0.0, Vector3.ZERO], [0.40, Vector3(-0.055, 0.035, 0.010)], [0.52, Vector3(-0.055, 0.035, 0.010)], [0.72, Vector3(-0.020, 0.030, 0.020)], [1.45, cocked]]),
			_path(s, [[0.0, Vector3.ZERO], [0.40, Vector3(0.05, 0.16, 0.10)], [0.52, Vector3(0.05, 0.16, 0.10)], [0.72, Vector3(0.08, 0.02, -0.06)], [1.45, turned]])]
	return [breath, Vector3.ZERO]

## First the left side with the muzzle to the right, then over to the other side.
func _inspect_pose() -> Array:
	var s: float = inspecting
	var near: Vector3 = Vector3(-0.055, 0.070, -0.070)
	var left_side: Vector3 = Vector3(0.10, -0.88, 0.30)
	var right_side: Vector3 = Vector3(0.22, 0.78, -0.62)
	match HANDLING[current]["kind"]:
		"knife":
			near = Vector3(-0.060, 0.045, -0.040)
			left_side = Vector3(0.10, -0.95, 0.25)
			right_side = Vector3(0.05, 0.75, -1.30)
		"plant":
			near = Vector3(0.010, 0.050, -0.080)
			left_side = Vector3(0.10, -0.70, 0.12)
			right_side = Vector3(0.45, 0.70, -0.12)
		"throw":
			near = Vector3(-0.050, 0.055, 0.010)
			left_side = Vector3(0.15, -0.80, 0.20)
			right_side = Vector3(0.10, 0.85, -0.45)
	var slow: Vector3 = Vector3(0.03, 0.10, 0.05)   # it never stands quite still
	return [_path(s, [[0.0, Vector3.ZERO], [0.50, near], [1.45, near * 1.06], [2.00, near + Vector3(0.015, 0.010, 0.0)], [3.00, near * 1.04], [INSPECT, Vector3.ZERO]]),
		_path(s, [[0.0, Vector3.ZERO], [0.50, left_side], [1.45, left_side + slow], [2.05, right_side], [3.00, right_side - slow], [INSPECT, Vector3.ZERO]])]

## Models face backwards in the file, so a camera-space place is turned around first.
func _put_part(part: String, at: Transform3D) -> void:
	var half: Basis = ViewHands.HALF
	(_parts[current][part] as Node3D).transform = Transform3D(half * at.basis * half, half * at.origin)

func _back() -> Vector3:
	return -_vec(_meta[current]["forward"]).normalized()

func _there_and_back(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))

## A smooth line through the keys. The speed never jumps, and between two keys it never goes past either of them.
func _path(t: float, keys: Array) -> Vector3:
	var last: int = keys.size() - 1
	if t <= keys[0][0]:
		return keys[0][1]
	for i: int in last:
		if t > keys[i + 1][0]:
			continue
		var a: Vector3 = keys[i][1]
		var b: Vector3 = keys[i + 1][1]
		var wide: float = keys[i + 1][0] - keys[i][0]
		var now: Vector3 = (b - a) / wide
		var before: Vector3 = (a - (keys[i - 1][1] as Vector3)) / (keys[i][0] - keys[i - 1][0]) if i > 0 else Vector3.ZERO
		var after: Vector3 = ((keys[i + 2][1] as Vector3) - b) / (keys[i + 2][0] - keys[i + 1][0]) if i + 2 <= last else Vector3.ZERO
		var m0: Vector3 = Vector3(_even(before.x, now.x), _even(before.y, now.y), _even(before.z, now.z)) * wide
		var m1: Vector3 = Vector3(_even(now.x, after.x), _even(now.y, after.y), _even(now.z, after.z)) * wide
		var s: float = (t - keys[i][0]) / wide
		var s2: float = s * s
		var s3: float = s2 * s
		return a * (2.0 * s3 - 3.0 * s2 + 1.0) + m0 * (s3 - 2.0 * s2 + s) + b * (3.0 * s2 - 2.0 * s3) + m1 * (s3 - s2)
	return keys[last][1]

func _even(a: float, b: float) -> float:
	return 2.0 * a * b / (a + b) if a * b > 0.0 else 0.0
