extends "res://tests/bot_test.gd"
## What bots see and where they look: docs/Bot_Plan.md, PR 35. These checks run with brain_test.gd, which is built on this file.

func _look_checks() -> void:
	squad.level = "hard"
	_width()
	await _glass()
	await _through_smoke()
	await _into_smoke()
	await _dazzle()
	await _ways_out()
	await _round_and_round()
	squad.level = "hard"

## Bot b stands there and looks east. Is somebody seen who stands so many degrees beside that?
func _at_angle(b: PracticeTarget, at: Vector3, sights: float, degrees: float) -> bool:
	_put(b, at, at + Vector3(5, 0, 0))
	b.arms.scope = sights
	var a: float = b.brain.yaw + deg_to_rad(degrees)
	var n: int = scene.targets[6].number
	var foe: PracticeTarget = scene.targets[6]
	foe.position = b.brain.eyes() * Vector3(1, 0, 1) + Vector3(sin(a), 0, cos(a)) * 4.0
	foe.position += ((b.brain.eyes() + Vector3(sin(a), 0, cos(a)) * 4.0) - squad.head_of(n)) * Vector3(1, 0, 1)   # his head is there, and not his feet
	b.brain.known.clear()
	squad._look(b.brain, n)
	return b.brain.known.has(n)

func _width() -> void:
	var b: PracticeTarget = scene.targets[0]
	var wrong: Array[String] = []
	var wide: Array[int] = []
	var free: Vector3 = spot      # nothing near in front of him, and beside that
	for p: Vector3 in squad.ground.at:
		if p.y < 0.5 and range(-52, 53, 4).all(func(a: int) -> bool: return _clear(p, p + Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * 5.0, 1.6)):
			free = p
			break
	for id: String in ["ironhorn", "swiftlet", "bulkhead", "tern", "heron"]:
		_alone([b])
		scene.away = 0.1
		b.hold(id)
		b.brain.data = Items.weapon(id)
		b.arms.aim = 1.0
		scene.targets[6].safe = 0.0
		for sights: float in [0.0, 1.0]:
			# As wide as the picture of the player with the same gun on a screen of 16:9.
			scene.weapons.select(id, true)
			scene.weapons.aim = sights
			scene.weapons._place_camera(0.0)
			var half: float = rad_to_deg(atan(tan(deg_to_rad(scene.camera.fov) * 0.5) * 16.0 / 9.0))
			wide.append(roundi(half * 2.0))
			for side: float in [-1.0, 1.0]:
				if not _at_angle(b, free, sights, side * (half - 2.0)) or _at_angle(b, free, sights, side * (half + 2.0)):
					wrong.append("%s %.0f" % [id, sights])
	check("a bot sees as wide as the player with the same gun, with and without the sights %s %s" % [wide, wrong], wrong.is_empty())

## The sights come down when he walks or hears something beside him, and nobody stands behind them all the time with nobody there.
func _glass() -> void:
	var b: PracticeTarget = scene.targets[0]
	var share: Dictionary = {}
	var drops: int = 0
	var down: int = 0
	for id: String in ["ironhorn", "bulkhead", "heron"]:
		b.brain.fixed = id
		_alone([b])
		scene.away = 0.1
		b.hold(id)
		_put(b, spot, spot + Vector3(5, 0, 0))
		var up: int = 0
		for f: int in 1500:
			scene.away = 0.1
			if f % 60 == 0:
				b.brain._do(Bot.Doing.HOLD, 5.0)
				b.brain._suspect(spot + Vector3(15, 0, 0), 0.8)
				_looks_at(b, spot + Vector3(14.5, 0, 0), 1.2)
				b.brain._limit = 10.0   # where the sights begin for him, without the luck in it
			if id != "bulkhead" and f % 500 == 499 and b.arms.scope > 0.9:
				drops += 1
				b.brain._prick_up(spot + Vector3(0.0, 0, 6.0))
				for i: int in 30:
					scene.away = 0.1
					await physics_frame
				down += 1 if b.arms.scope < 0.3 else 0
			up += 1 if b.arms.scope > 0.6 else 0
			await physics_frame
		share[id] = snappedf(up / 1500.0, 0.01)
	b.brain.fixed = GUNS[0]
	check("waiting for somebody far away the sights are up for a while and down for a while, with a shotgun never %s" % share, share["ironhorn"] > 0.3 and share["ironhorn"] < 0.9 and share["heron"] > 0.4 and share["heron"] < 0.9 and share["bulkhead"] < 0.03)
	check("a noise beside him brings the sights down (%d of %d)" % [down, drops], drops >= 1 and down == drops)

## Smoke hides as much as it covers in the picture, for a bot and for the name at the crosshair of the player alike.
func _through_smoke() -> void:
	var b: PracticeTarget = scene.targets[0]
	var foe: PracticeTarget = scene.targets[6]
	_alone([b])
	scene.away = 0.1
	# The cloud stands more and more to the side, then a smaller one, and he shows more and more of himself. How long until he is known?
	var at: Vector3 = spot + Vector3(12, 0, 0)
	var times: Dictionary = {"hidden": [], "half": [], "plain": []}
	for z: int in range(0, 240):
		if times["plain"].size() >= 6:
			break
		scene.effects.clear()
		if z < 220 and (times["half"].size() < 6 or times["hidden"].size() < 6):
			scene.effects.smoke_cloud(spot + Vector3(7, 0, (z % 30) * 0.12), [4.0, 2.5, 1.5][z / 30 % 3], 30.0)
			scene.away = 0.1
			await frames(160)
		var c: float = scene.effects.clear_of(spot + Vector3.UP * 1.62, at, at + Vector3.UP * 1.66)
		var kind: String = "hidden" if c < 0.12 else ("half" if c > 0.25 and c < 0.65 else ("plain" if c > 0.97 else ""))
		if kind == "" or times[kind].size() >= 6 or (kind == "plain" and z < 90 and times["half"].size() < 6):
			continue
		squad.begin()
		b.brain.known.clear()
		b.brain.rumours.clear()
		_put(b, spot, at)
		foe.position = at
		foe.safe = 0.0
		_looks_at(b, at)
		var t: float = 0.0
		while not b.brain.sees(foe.number) and t < 1.5:
			t += 1.0 / 60.0
			scene.away = 0.1
			await physics_frame
		times[kind].append(t)
		foe.position = Vector3(0, -30, 0)
	var took: Dictionary = {}
	for kind: String in times:
		took[kind] = snappedf(times[kind].reduce(func(a: float, x: float) -> float: return a + x, 0.0) / maxi(1, times[kind].size()), 0.01)
	check("half covered by smoke he is seen, only later; fully covered he is not %s, of %s tries" % [took, times.values().map(func(l: Array) -> int: return l.size())], times["half"].size() >= 3 and times["hidden"].size() >= 3 and took["half"] > took["plain"] * 1.3 and took["half"] < 1.2 and took["hidden"] >= 1.5)

## Into the smoke only at the place of a sign, never at where somebody really is, and never with a mate in between.
func _into_smoke() -> void:
	var b: PracticeTarget = scene.targets[0]
	var foe: PracticeTarget = scene.targets[6]
	var mate: PracticeTarget = scene.targets[1]
	squad.level = "legend"
	b.brain.fixed = "ironhorn"
	var shots: Dictionary = {}
	var off: float = 0.0
	for how: String in ["no sign", "a sign", "a mate between"]:
		_alone([b])
		b.hold("ironhorn")
		scene.effects.smoke_cloud(spot + Vector3(7, 0, 0), 4.5, 30.0)
		await frames(200)
		var sign: Vector3 = spot + Vector3(12, 0, 2.5)
		b.brain.fired = 0
		for f: int in (2000 if how == "a sign" else 900):
			scene.away = 0.1
			_put_still(b, spot, sign, f)
			foe.position = spot + Vector3(12, 0, -2.5)
			mate.position = spot + Vector3(5, 0, 1.0) if how == "a mate between" else Vector3(0, -30, 0)
			if how != "no sign" and f % 90 == 0:
				b.brain._suspect(sign, 0.9)
			var was: int = b.brain.fired
			await physics_frame
			if b.brain.fired > was:
				var to: Vector3 = sign - b.brain.eyes()
				off = maxf(off, absf(rad_to_deg(angle_difference(b.brain.yaw, atan2(to.x, to.z)))))
		shots[how] = b.brain.fired
	check("into the smoke only after a sign %s, at the sign (%.0f degrees beside it at most) and not at the man" % [shots, off], shots["no sign"] == 0 and shots["a mate between"] == 0 and shots["a sign"] >= 6 and shots["a sign"] <= 140 and off < 12.0)
	b.brain.fixed = GUNS[0]
	scene.effects.clear()
	squad.level = "hard"

func _put_still(b: PracticeTarget, at: Vector3, towards: Vector3, f: int) -> void:
	if f == 0:
		_put(b, at, towards)
	b.position = at

## The same flash at the same place does the same to both.
func _dazzle() -> void:
	var b: PracticeTarget = scene.targets[1]
	var worst: float = 0.0
	var out: Array[String] = []
	for far: float in [3.0, 8.0, 12.0, 15.0]:
		for looks: float in [1.0, -1.0]:
			_alone([b])
			_player(spot)
			scene.player.heading = 90.0 * looks
			await frames(2)
			scene.player.global_position = spot + Vector3.UP * 0.02
			_put(b, spot, spot + Vector3(5.0 * looks, 0, 0))
			scene.hud.white = 0.0
			b.brain.blind = 0.0
			var g: Thrown = scene.blasts.let_fly("whiteout", spot + Vector3(far, 1.6, 0), Vector3.ZERO, spot + Vector3(far, 1.6, 0), scene.me, "reef")
			scene.camera.force_update_transform()
			scene.blasts.in_the_air().erase(g)
			scene.blasts.go_off(g)
			worst = maxf(worst, absf(scene.hud.white - b.brain.blind))
			out.append("%.0f m %s: %.2f/%.2f" % [far, "front" if looks > 0.0 else "back", scene.hud.white, b.brain.blind])
			scene.hud.white = 0.0
	check("a flash blinds a bot as long as the player %s" % [out], worst < 0.12)

## Somebody has gone behind something with more than one way out: all of them get a look.
func _ways_out() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	squad.level = "expert"
	var places: int = 0
	var all: int = 0
	var looked: int = 0
	var tries: int = 0
	while places < 60 and tries < 30000:
		tries += 1
		var here: int = squad.rng.randi() % g.size()
		var there: int = squad.rng.randi() % g.size()
		if g.at[here].y > 1.0 or g.at[there].y > 1.0 or g.walk(here, there) > 18.0 or g.walk(here, there) < 6.0:
			continue
		var outs: Array[Array] = g.exits(there, here, 9.0).filter(func(e: Array) -> bool: return _clear(g.at[here], g.at[e[1]], 1.5) and g.at[e[1]].distance_to(g.at[here]) > 3.0)
		if outs.size() < 2:
			continue
		places += 1
		_alone([b])
		scene.away = 0.1
		squad.guess[b.team].start([])
		_put(b, g.at[here], g.at[there])
		var done_: Dictionary = {}
		for f: int in 330:
			scene.away = 0.1
			if f % 120 == 0:
				b.brain._suspect(g.at[there], 0.9)
			b.brain._do(Bot.Doing.HOLD, 5.0)
			await physics_frame
			for k: int in outs.size():
				var to: Vector3 = (g.at[outs[k][1]] - b.brain.eyes()) * Vector3(1, 0, 1)
				if to.angle_to(b.brain.gaze_way()) < 0.25:
					done_[k] = true
		all += outs.size()
		looked += done_.size()
	check("who hides has several ways out: in five seconds he looks at %d of %d, at %d places" % [looked, all, places], places == 60 and looked >= all * 0.8)

## Noises on all sides, one after the other: he looks, and does not turn like a top.
func _round_and_round() -> void:
	var b: PracticeTarget = scene.targets[0]
	_alone([b])
	_put(b, spot + Vector3(6, 0, 0), spot + Vector3(12, 0, 0))
	var turns: PackedFloat32Array = []
	var was: float = b.brain.yaw
	var spins: int = 0
	var last: int = -999
	var heard: int = 0
	for f: int in 3600 * 6:
		scene.away = 0.1
		if f % 50 == 0:
			var a: float = squad.rng.randf() * TAU
			b.brain.rumours.clear()
			b.brain.heard(spot + Vector3(6, 0, 0) + Vector3(sin(a), 0, cos(a)) * 9.0, 9.0, scene.targets[6].number, "step")
			heard += 1
		b.brain._do(Bot.Doing.HOLD, 5.0)
		await physics_frame
		turns.append(angle_difference(was, b.brain.yaw))
		was = b.brain.yaw
		if turns.size() > 150:
			turns.remove_at(0)
		var sum: float = 0.0
		for t: float in turns:
			sum += t
		if absf(sum) > deg_to_rad(300.0) and f - last > 180:
			spins += 1
			last = f
	check("%d noises all round him in six minutes: %d full turns (before PR 35 about twenty-four)" % [heard, spins], spins <= 16)
