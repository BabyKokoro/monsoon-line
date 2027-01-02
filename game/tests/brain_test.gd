extends "res://tests/craft_test.gd"
## How bots choose where to go, where they look and how they use their grenades together: docs/Bot_Plan.md, PR 34.
## Run: godot --headless --fixed-fps 60 --path game -s res://tests/brain_test.gd

func _run() -> void:
	await open_scene()
	squad = scene.squad
	seed(luck)
	squad.rng.seed = luck
	scene.menu.enemies_walk = true
	scene.menu.friends_walk = true
	scene.menu.enemies_shoot = true
	scene.menu.friends_shoot = true
	scene._apply_settings()
	_hand_out(GUNS)
	spot = _open_line(15.0)
	squad.level = "hard"
	_ground()
	await _craft_checks()
	await _look_checks()
	await _belief()
	await _gaze()
	await _home()
	await _revenge()
	await _together()
	await _rush()
	await _pumping()
	await _orders()
	await _roads()
	done()

func _team(side: String) -> Array[PracticeTarget]:
	var all: Array[PracticeTarget] = []
	for t: PracticeTarget in scene.targets:
		if t.team == side:
			all.append(t)
	return all

func _share(guess: BotGuess, fits: Callable) -> float:
	var sum: float = 0.0
	var all: float = 0.0
	for h: Array in guess.hot:
		all += h[1]
		sum += h[1] if fits.call(h[0]) else 0.0
	return sum / maxf(all, 0.001)

## The list of places belongs to this map: one can stand on each, get from each to the next, and everywhere.
func _ground() -> void:
	var g: BotMap = squad.ground
	var bad: int = 0
	var far: int = 0
	for i: int in g.size():
		bad += 0 if squad.nav.can_stand(g.at[i]) else 1
		for k: int in g.links[i]:
			far += 1 if squad.nav.way(g.at[i], g.at[k]).is_empty() else 0
		far += 1 if g.walk(i, 0) > 400.0 else 0
	check("the places of the map can be stood on and reached (%d, %d bad, %d cut off)" % [g.size(), bad, far], g.size() > 150 and bad == 0 and far == 0)
	var one: bool = true
	for k: int in 60:
		var a: int = squad.rng.randi() % g.size()
		var b: int = squad.rng.randi() % g.size()
		var now: int = a
		for i: int in 80:
			if now == b:
				break
			now = g.step(now, b)
		one = one and now == b
	check("and from each of them the next one on the way is known", one)

## Nobody knows where the others are. They begin at their base, they walk, and what was looked at and is empty is empty.
func _belief() -> void:
	_alone([])
	scene.safe = 0.0
	scene.player.global_position = Vector3(0, -40, 0)
	var g: BotGuess = squad.guess["ember"]
	var foes: Array = _team("reef").map(func(t: PracticeTarget) -> int: return t.number)
	g.start(foes)
	var end: float = -BotSquad.end_of("reef")
	check("at the beginning all of them are believed to be at their base", _share(g, func(i: int) -> bool: return squad.ground.at[i].x * end > 20.0) > 0.95)
	var from: int = squad.ground.of(squad.places_at_home("reef")[0])
	for i: int in 180:
		g.tick(1.0 / 60.0)
	var reach: float = 0.0
	for h: Array in g.hot:
		reach = maxf(reach, squad.ground.walk(from, h[0]))
	var soon: float = _share(g, func(i: int) -> bool: return squad.ground.at[i].x * end > 20.0)
	for i: int in 900:
		g.tick(1.0 / 60.0)
	var late: float = _share(g, func(i: int) -> bool: return squad.ground.at[i].x * end < 12.0)
	check("after 3 s nobody is believed further than he can have run (%.0f m), after 18 s they may be out on the map (%d%% still at home, then %d%% out)" % [reach, soon * 100, late * 100], reach < 3.0 * BotGuess.QUICK + 12.0 and late > 0.35)
	# Two worlds with the same luck, and in one of them the enemies stand somewhere else, without a sound: the belief is the same.
	var heats: Array = []
	for world: int in 2:
		squad.rng.seed = 77
		var fresh: BotGuess = BotGuess.new(squad, "ember")
		fresh.start(foes)
		for t: PracticeTarget in _team("reef"):
			t.position = Vector3(0, -30, 0) if world == 0 else squad.ground.at[(t.number * 31) % squad.ground.size()]
		for i: int in 600:
			fresh.tick(1.0 / 60.0)
		heats.append(fresh.heat.duplicate())
	check("where an enemy really is never comes into it", heats[0] == heats[1])
	_alone([])
	# Somebody looks at an open place.
	var b: PracticeTarget = _team("ember")[0]
	var there: int = squad.ground.of(spot + Vector3(9, 0, 0))
	_alone([b])
	b.frozen = true
	g.start(foes)
	g.saw(foes[0], squad.ground.at[there])
	g._last.erase(foes[0])
	_put(b, spot, spot + Vector3(9, 0, 0))
	b.brain._face = spot + Vector3(9, 1.5, 0)
	g._add_up()
	var before: float = g.heat[there]
	for i: int in 45:
		_put(b, spot, spot + Vector3(9, 0, 0))
		b.brain._face = spot + Vector3(9, 1.5, 0)
		b.brain._face_until = b.brain._clock + 1.0
		await physics_frame
	g._add_up()
	check("a place that a mate looks at and that is empty is crossed out (%.2f, then %.2f)" % [before, g.heat[there]], before > 0.9 and g.heat[there] < 0.1)
	_alone([])
	g.start(foes)
	var mid: Vector3 = squad.ground.at[squad.ground.of(Vector3(0, 0, 0))]
	g.heard(mid, 0.75)
	g._add_up()
	check("a shot draws the belief to where it came from (%.2f)" % g.near(squad.ground.of(mid), 7.0), g.near(squad.ground.of(mid), 7.0) > 0.5)
	g.gone(foes[0])
	check("nobody looks for one who is down, until he is back", not g.knows(foes[0]))
	squad.clock += scene.rules.respawn_after() + 0.1
	g.tick(0.016)
	check("and then he is at his base again", g.knows(foes[0]))

## Nobody in sight, but somebody is known to be behind that corner: the gun points at the edge where he will come out, and not at the wall.
func _gaze() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	squad.level = "expert"
	var near_wall: int = 0
	var good: int = 0
	var all: int = 0
	var tries: int = 0
	while all < 30 and tries < 4000:
		tries += 1
		var here: int = squad.rng.randi() % g.size()
		var there: int = squad.rng.randi() % g.size()
		if g.seen(here, there) > 0.0 or g.walk(here, there) > 22.0 or g.walk(here, there) < 8.0 or g.at[here].y > 1.0 or g.at[there].y > 1.0:
			continue
		var e: Array[int] = g.edge(there, here)
		if e[1] < 0 or g.at[e[1]].distance_to(g.at[here]) < 4.0 or not _clear(g.at[here], g.at[e[1]], 1.5):
			continue
		_alone([b])
		b.frozen = true
		squad.guess[b.team].start([])
		_put(b, g.at[here], g.at[there])
		await frames(2)
		b.brain._suspect(g.at[there], 0.9)
		for i: int in 40:
			if i % 10 == 0:
				b.brain._suspect(g.at[there], 0.9)
			await physics_frame
		all += 1
		var dir: Vector3 = Bot.way_of(b.brain.yaw, b.brain.pitch)
		var eye: Vector3 = b.brain.eyes()
		var hit: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, eye + dir * 40.0))
		near_wall += 1 if not hit.is_empty() and eye.distance_to(hit["position"]) < 2.5 else 0
		var to: Vector3 = (g.at[e[1]] - eye) * Vector3(1, 0, 1)
		good += 1 if to.angle_to(dir * Vector3(1, 0, 1)) < 0.35 else 0
	check("he aims at the edge where one will come out (%d of %d), hardly ever into something in front of him (%d)" % [good, all, near_wall], all == 30 and good >= 21 and near_wall <= 2)
	squad.level = "hard"

## Out of the base: nobody turns round to look at his own wall.
func _home() -> void:
	var back: int = 0
	var all: int = 0
	for round_: int in 6:
		_alone(scene.targets.duplicate())
		for t: PracticeTarget in scene.targets:
			t.frozen = false
		scene.rules.line_up()
		scene.respawn()
		for i: int in 300:
			await physics_frame
			for t: PracticeTarget in scene.targets:
				var end: float = -BotSquad.end_of(t.team)
				if i > 30 and t.down < 0.0 and t.position.x * end > 23.4 and t.brain._clock - t.brain._hurt_at > 5.0 and t.brain._spot == Vector3.INF:
					all += 1
					if t.brain.gaze_way().x * end > 0.5:
						back += 1
	check("in their own base nobody looks back without a sign (%.1f%% of %d)" % [100.0 * back / maxi(1, all), all], all > 200 and back < all * 0.02)

func _revenge() -> void:
	var b: PracticeTarget = scene.targets[0]
	var foe: PracticeTarget = _team("reef" if b.team == "ember" else "ember")[0]
	_alone([b])
	b.brain.grudge = {}
	foe.position = spot + Vector3(12, 0, 0)
	b.brain.remember(foe.number, squad.feet(foe.number))
	var place: int = b.brain.grudge["place"]
	b.brain.reborn()
	foe.position = Vector3(0, -30, 0)
	check("he comes back and remembers from where he was shot, and not where that one is now", b.brain.grudge.get("who", -1) == foe.number and squad.ground.at[place].distance_to(spot + Vector3(12, 0, 0)) < 5.0)
	var with_it: PackedFloat32Array = b.brain._costs()
	var old: Dictionary = b.brain.grudge
	b.brain.grudge = {}
	var without: PackedFloat32Array = b.brain._costs()
	var dearer: bool = true
	for i: int in squad.ground.size():
		dearer = dearer and (squad.ground.seen(place, i) < 0.5 or with_it[i] > without[i] + 1.0)
	check("the ways that can be seen from there cost him more", dearer)
	b.brain.grudge = old
	squad.gone(foe.number, scene.me)
	check("when that one is down it is over", b.brain.grudge.is_empty())
	b.brain.grudge = old
	b.frozen = true
	_put(b, spot, spot + Vector3(12, 0, 0))
	for i: int in 60:
		b.brain._turn_to(Vector3(1, 0, 0))
		await physics_frame
	check("or when he has looked and nobody is there", b.brain.grudge.is_empty())

## Grenades belong together: one plan, each his part, and all go in when the last one has gone off.
func _together() -> void:
	var all: Array[PracticeTarget] = _team("reef")
	var g: BotMap = squad.ground
	var kinds: Dictionary = {}
	var tries: int = 0
	var called: int = 0
	var threw: int = 0
	var meant: int = 0
	var in_: int = 0
	var went: int = 0
	var gaps: Array[float] = []
	while (called < 40 or gaps.size() < 3 or kinds.size() < 4) and tries < 6000:
		tries += 1
		var place: int = squad.rng.randi() % g.size()
		var near: Array[int] = []
		for i: int in g.size():
			if g.at[i].y < 1.0 and g.walk(i, place) < 22.0 and g.walk(i, place) > 10.0 and g.at[i].distance_to(g.at[place]) > 9.0 and near.all(func(n: int) -> bool: return g.at[n].distance_to(g.at[i]) > 4.0):
				near.append(i)
		if near.size() < 3 or g.at[place].y > 1.0:
			continue
		_alone(all.slice(0, 3))
		squad.plays.forget()
		for k: int in 3:
			all[k].frozen = false
			_put(all[k], g.at[near[k * (near.size() - 1) / 2]], g.at[place])
			all[k].brain.grenades = ["squall", ["fogbank", "whiteout", "whiteout"][k]] as Array[String]
			if called >= 28:   # and the last ones with nothing but an M67
				all[k].brain.grenades = ["squall"] as Array[String]
			all[k].brain._suspect(g.at[place], 0.9)
		await frames(3)
		for k: int in 3:
			all[k].brain.order = {}
			all[k].brain._do(Bot.Doing.HOLD, 1.0)
		if not squad.plays.call_out(all[0].brain, g.at[place]):
			continue
		called += 1
		var kind: String = all[0].brain.order["kind"]
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var parts: int = 0
		for k: int in 3:
			parts += 1 if all[k].brain.order.get("what", "") != "" else 0
		meant += parts
		var go: float = all[0].brain.order["go"]
		var out: Array[float] = []
		var seen: Dictionary = {}
		while squad.clock < go + 0.3:
			await physics_frame
			for t: Thrown in scene.blasts.in_the_air():
				if not seen.has(t.get_instance_id()):
					seen[t.get_instance_id()] = true
					out.append(squad.clock)
		threw += mini(out.size(), parts)
		if kind == "from two sides" and out.size() >= 2:
			gaps.append(absf(out[1] - out[0]))
		for k: int in 3:
			if all[k].brain.main == "heron":
				continue   # the marksman stays back and covers them
			went += 1
			in_ += 1 if all[k].brain.order.is_empty() and all[k].brain.doing in [Bot.Doing.HUNT, Bot.Doing.FIGHT, Bot.Doing.COVER, Bot.Doing.THROW] else 0
	check("they throw together in several ways %s" % kinds, called >= 36 and kinds.size() >= 4)
	check("who has a part throws it (%d of %d), and then they go in together (%d of %d)" % [threw, meant, in_, went], threw >= meant * 0.7 and in_ >= went * 0.75)
	gaps.sort()
	check("from two sides they throw at the same moment %s" % [gaps.map(func(x: float) -> float: return snappedf(x, 0.01))], gaps.size() >= 2 and gaps[-1] < 0.25)
	squad.plays.forget()
	var at: Vector3 = spot
	squad.plays.note("reef", "fogbank", at)
	squad.plays.note("reef", "squall", at)
	check("a second smoke or a second M67 on the same place is not thrown without a plan", not squad.plays.is_free("reef", "fogbank", at + Vector3(4, 0, 0)) and not squad.plays.is_free("reef", "squall", at + Vector3(2, 0, 0)))
	check("but another place, another grenade and the other team are free at the same moment", squad.plays.is_free("reef", "squall", at + Vector3(12, 0, 0)) and squad.plays.is_free("reef", "whiteout", at) and squad.plays.is_free("ember", "fogbank", at))
	squad.plays.forget()

## With a shotgun: something goes ahead, and he goes in right behind it.
func _rush() -> void:
	var b: PracticeTarget = scene.targets[3]
	var foe: PracticeTarget = null
	for t: PracticeTarget in scene.targets:
		if t.team != b.team:
			foe = t
	var g: BotMap = squad.ground
	scene.player.global_position = Vector3(0, -60, 0)
	for what: String in ["whiteout", "squall", "fogbank"]:
		var tried: int = 0
		var done_: int = 0
		var came: int = 0
		var smoked: int = 0
		var waited: float = 0.0
		for k: int in 3000:
			if done_ >= 8 or tried > 150:
				break
			var here: int = squad.rng.randi() % g.size()
			var there: int = squad.rng.randi() % g.size()
			if g.seen(here, there) > 0.0 or g.walk(here, there) > 20.0 or g.at[here].distance_to(g.at[there]) < 11.0 or g.at[here].y > 1.0 or g.at[there].y > 1.0:
				continue
			_alone([b, foe])
			_put(foe, g.at[there], g.at[here])
			foe.brain.blind = 99.0        # he only stands there
			_put(b, g.at[here], g.at[there])
			b.frozen = false
			b.brain.grenades = [what] as Array[String]
			squad.plays.forget()
			await frames(2)
			foe.fights = false
			b.brain._suspect(g.at[there], 0.9)
			b.brain._storm_asked = -9.0
			var was: int = b.brain.openers.get(what, 0)
			b.brain._hurry = 3.0
			for i: int in 20:
				b.brain._storm_asked = minf(b.brain._storm_asked, b.brain._clock + 0.1)
				scene.away = 0.1   # the player has no part in it
				await physics_frame
			tried += 1
			if int(b.brain.openers.get(what, 0)) == was:
				continue
			done_ += 1
			var near: float = 99.0
			var hid: float = 0.0
			for i: int in 480:
				if i % 30 == 0 and not b.brain.sees(foe.number):
					b.brain._suspect(g.at[there], 0.9)
				scene.away = 0.1   # the player has no part in it
				await physics_frame
				near = minf(near, b.position.distance_to(foe.position))
				if not b.brain._cloud.is_empty() and b.position.distance_to(b.brain._cloud["at"]) < 5.2:
					hid += 1.0 / 60.0
				if near < 6.0 and what != "fogbank" or foe.down >= 0.0:
					break
			came += 1 if near < 9.0 or foe.down >= 0.0 else 0
			smoked += 1 if hid > 0.5 else 0
			waited += hid / 8.0
		if what != "fogbank":
			check("behind %s he goes in at once (%d of %d)" % [{"whiteout": "a flash", "squall": "an M67"}[what], came, done_], done_ >= 8 and came >= 6)
		else:
			check("into his own smoke he goes, and waits in it for one who comes near (%d of %d, %.1f s)" % [smoked, done_, waited], done_ >= 8 and smoked >= 6)
	foe.fights = true
	scene.respawn()

## While the pump works he is a step away behind something, and comes out on another side.
func _pumping() -> void:
	var b: PracticeTarget = scene.targets[3]
	var hid: int = b.brain.hides
	var out: int = b.brain.steps_out
	var wide: int = b.brain.strides
	var shots: int = 0
	var g: BotMap = squad.ground
	var fights: int = 0
	for k: int in 30000:
		if shots >= 30 or fights >= 120:
			break
		var here: int = squad.rng.randi() % g.size()
		var there: int = squad.rng.randi() % g.size()
		if g.seen(here, there) < 1.0 or g.at[here].distance_to(g.at[there]) > 10.0 or g.at[here].distance_to(g.at[there]) < 6.0 or squad.nav.openness(g.at[here]) > 4 or g.at[here].y > 1.0 or g.at[there].y > 1.0:
			continue
		_alone([b])
		_player(g.at[there])
		_put(b, g.at[here], g.at[there])
		if not b.brain._step_behind(g.at[there], 1.6).is_finite():
			continue   # where there is something one step away
		fights += 1
		b.frozen = false
		b.brain.fired = 0
		b.brain._pumped = -1
		for i: int in 150:
			scene.health = 100.0
			await physics_frame
		shots += b.brain.fired
	hid = b.brain.hides - hid
	out = b.brain.steps_out - out
	wide = b.brain.strides - wide
	check("after a shell he is not where he was: of %d shots %d times a step out of sight, %d times out again on another side, %d long steps aside" % [shots, hid, out, wide], shots >= 12 and hid >= shots * 0.2 and out >= 3)
	squad.level = "hard"

## Rules that name a place, as a bomb mode will do.
class Mission:
	extends MatchRules
	var at: Vector3
	func orders(team: String) -> Dictionary:
		var all: Dictionary = super(team)
		all["places"] = [{"at": at, "worth": 3.0, "why": "here"}]
		return all

func _orders() -> void:
	check("who is behind dares more, who leads near the end waits", MatchRules.boldness(-8, INF) > MatchRules.boldness(0, INF) and MatchRules.boldness(0, INF) > MatchRules.boldness(8, INF) and MatchRules.boldness(5, 20.0) < MatchRules.boldness(5, INF) and MatchRules.boldness(-5, 20.0) > MatchRules.boldness(-5, INF))
	var old: MatchRules = scene.rules
	var mission: Mission = Mission.new(scene)
	mission.at = squad.ground.at[squad.ground.of(Vector3(0, 0, 12))]
	scene.rules = mission
	var there: int = 0
	var all: int = 0
	for t: PracticeTarget in scene.targets:
		_alone([t])
		t.frozen = false
		_put(t, squad.ground.at[(t.number * 17) % squad.ground.size()], Vector3.ZERO)
		t.brain.plan = {}
		t.brain._make_plan()
		all += 1
		there += 1 if t.brain.plan.get("what", "") == "place" and t.brain.plan["at"].distance_to(mission.at) < 4.0 else 0
	scene.rules = old
	check("a mode that names a place sends them there (%d of %d)" % [there, all], there >= all - 2)

## No rounds to walk: from the same base they go to different places, by different ways.
func _roads() -> void:
	var ends: Dictionary = {}
	var ways: Dictionary = {}
	var kinds: Dictionary = {}
	for round_: int in 6:
		_alone(scene.targets.duplicate())
		for t: PracticeTarget in scene.targets:
			t.frozen = false
		scene.rules.line_up()
		scene.respawn()
		for i: int in 40:
			await physics_frame
		for t: PracticeTarget in scene.targets:
			if t.brain.plan.is_empty():
				continue
			ends[t.brain.plan["node"]] = true
			kinds[t.brain.plan["what"]] = int(kinds.get(t.brain.plan["what"], 0)) + 1
			ways[SpiceDepot.zone_at(squad.ground.at[t.brain.line[t.brain.line.size() / 2]])] = true
	check("from the same base they go to %d different places, through %s, %s" % [ends.size(), ways.keys(), kinds], ends.size() >= 20 and ways.size() >= 3)
