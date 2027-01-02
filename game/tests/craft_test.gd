extends "res://tests/eyes_test.gd"
## What the best of them do: no side left open, a new corner for every look, jumps that end behind something, one enemy at a time.
## docs/Bot_Plan.md, PR 36. These checks run with brain_test.gd, which is built on this file.

func _craft_checks() -> void:
	squad.level = "unreal"
	_sides_known()
	await _by_the_box()
	_waiting_places()
	await _new_corners()
	await _jumps()
	await _air_shots()
	await _shells()
	await _several()
	await _gives_ground()
	squad.level = "hard"
	scene.player.move = Vector2.ZERO
	scene.health = 100.0

## Somebody runs from his base to a place by the shortest way. Where he comes into view is one of the sides that the map in the head knows, and not
## sooner than it says.
func _sides_known() -> void:
	var g: BotMap = squad.ground
	var right: int = 0
	var all: int = 0
	var early: float = 0.0
	for team: String in ["reef", "ember"]:
		var from: Vector3 = squad.places_at_home(team)[3]
		for here: int in range(0, g.size(), 3):
			if g.at[here].y > 1.0 or absf(g.at[here].x) > 23.0 or _clear(g.at[here], from, 1.55):
				continue
			var line: PackedVector3Array = squad.nav.way(from, g.at[here])
			var at: Vector3 = from
			var gone: float = 0.0
			for p: Vector3 in line:
				while at.distance_to(p) > 0.3 and not _clear(g.at[here], at, 1.55):
					at = at.move_toward(p, 0.25)
					gone += 0.25
				if _clear(g.at[here], at, 1.55):
					break
			if at.distance_to(g.at[here]) < 3.0:
				continue
			all += 1
			var way: Vector3 = (at - g.at[here]) * Vector3(1, 0, 1)
			var near: Array = g.sides(here, team).filter(func(s: Dictionary) -> bool: return Vector3(sin(s["way"]), 0, cos(s["way"])).angle_to(way) < 0.75)
			right += 1 if not near.is_empty() else 0
			if not near.is_empty():
				early = maxf(early, float(near[0]["far"]) - gone)
	check("the sides on which somebody from the other base can show are known: %d of %d runners, never more than %.0f m before he is expected" % [right, all, early], all > 60 and right >= all * 0.93 and early < 9.0)
	# And when. At the beginning nobody can be anywhere but at home.
	var b: BotGuess = squad.guess["reef"]
	squad.begin()
	var mid: int = g.of(Vector3(0, 0, 0))
	var first: float = b.soonest(mid)
	squad.clock += 2.0
	check("and how soon: the middle of the map can be reached after %.1f s, two seconds later after %.1f s" % [first, b.soonest(mid)], first > 3.0 and first < 8.0 and absf(first - 2.0 - b.soonest(mid)) < 0.01 and b.due(mid) == 0)

## The Counter Terrorist by the box, with his sights on the warehouse, and somebody runs out of the base of the Terrorists on his right. The owner of
## the project saw him shot from there. Ten places in the yard like that one.
func _by_the_box() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = null
	var foe: PracticeTarget = null
	for t: PracticeTarget in scene.targets:
		if t.team == "reef" and b == null:
			b = t
		if t.team == "ember" and foe == null:
			foe = t
	var base: Vector3 = squad.places_at_home("ember")[3]
	var saw: int = 0
	var all: int = 0
	var late: Array[float] = []
	for i: int in g.size():
		var at: Vector3 = g.at[i]
		if all >= 10 or at.y > 1.0 or at.x < -18.0 or at.x > 6.0 or at.z < -7.8 or at.z > 4.5:
			continue
		var door: int = -1           # a place in the warehouse that he can see from here
		for v: int in g.size():
			if g.at[v].z < -9.0 and g.at[v].y < 1.0 and g.at[v].x < at.x + 3.0 and g.seen(i, v) >= 0.5 and g.at[v].distance_to(at) > 4.0:
				door = v
		if door < 0 or not _clear(at, Vector3(minf(at.x + 9.0, 20.0), 0, at.z), 1.5):
			continue
		all += 1
		_alone([b])
		b.brain.fixed = "ironhorn"
		b.brain.reborn()
		b.brain.grenades.clear()
		_player(Vector3(0, -40, 0))
		_put(b, at, g.at[door])
		var line: PackedVector3Array = squad.nav.way(base, Vector3(at.x + 9.0, 0, at.z))
		foe.position = base
		foe.safe = 0.0
		var step: int = 0
		var shown: float = 0.0       # seconds for which he has been in plain view
		var said: Array[String] = []
		for f: int in 60 * 14:
			scene.away = 0.1
			b.health = 100.0
			if f % 90 == 0:
				b.brain._suspect(g.at[door], 0.8)      # somebody may be in the warehouse
			b.brain._do(Bot.Doing.HOLD, 9.0)
			b.brain._asked_corner = b.brain._clock     # he stays where he is: this is about his eyes
			if step < line.size():
				foe.position = foe.position.move_toward(line[step], 4.5 / 60.0)
				step += 1 if foe.position.distance_to(line[step]) < 0.1 else 0
			foe.face(-PI * 0.5)
			await physics_frame
			b.position = at
			if f % 30 == 0:
				said.append("%d/%d" % [rad_to_deg(b.brain.yaw), rad_to_deg(atan2(foe.position.x - at.x, foe.position.z - at.z))])
			shown += 1.0 / 60.0 if _clear(at, foe.position, 1.55) else 0.0
			if b.brain.sees(foe.number):
				break
		late.append(snappedf(shown, 0.1))
		if OS.has_environment("SAY"):
			print("  box %s door %s sides %s looked %s" % [at, g.at[door], g.sides(i, "ember").map(func(s: Dictionary) -> String: return "%d deg %.0f m" % [rad_to_deg(s["way"]), s["far"]]), said])
		saw += 1 if shown < 1.5 else 0
	b.brain.fixed = ""
	var sorted: Array[float] = late.duplicate()
	sorted.sort()
	check("with his sights on the warehouse he still sees who comes from the other base beside him: %d of %d, after %s s in view (before PR 36 1.4 s in the middle, 13 s at most)" % [saw, all, late], all == 10 and saw >= 8 and sorted[5] <= 0.6)

## Where they wait there are two open sides at most, if there is such a place near by.
func _waiting_places() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	var tried: int = 0
	var good: int = 0
	var none: int = 0
	_alone([b])
	b.frozen = false
	squad.clock += 20.0         # they can be everywhere by now
	squad.guess[b.team].tick(1.0 / 60.0)
	for i: int in g.size():
		if g.at[i].y > 1.0 or absf(g.at[i].x) > 20.0:
			continue
		_put(b, g.at[i], Vector3.ZERO)
		b.brain._spot = Vector3.INF
		if b.brain.bare_sides(i) <= BotPlan.WATCHES:
			continue
		tried += 1
		var to: Vector3 = b.brain._better_corner()
		if not to.is_finite():
			none += 1
		elif b.brain.bare_sides(g.of(to)) <= BotPlan.WATCHES:
			good += 1
	check("before he waits he leaves a place that is open on many sides for one with two at most (%d of %d, %d have nothing better near)" % [good, tried, none], tried > 20 and good >= tried * 0.7)

## Behind a corner, with somebody in front who shoots back: no two looks from the same place, now and then only a shoulder.
func _new_corners() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	var n: Dictionary = {"looks_out": 0, "same_corner": 0, "baits": 0, "drew": 0}
	for k: String in n:
		n[k] = -int(b.brain.get(k))
	var places: int = 0
	var hops: int = int(b.brain.jumps.get("look", 0)) + int(b.brain.jumps.get("cover", 0))
	for k: int in 30000:
		# Until enough has been seen of it, fifty fights at most.
		if places >= 50 or (places >= 12 and int(b.brain.looks_out) + n["looks_out"] >= 20 and int(b.brain.baits) + n["baits"] >= 5 and int(b.brain.drew) + n["drew"] >= 2):
			break
		var here: int = squad.rng.randi() % g.size()
		var there: int = squad.rng.randi() % g.size()
		if g.at[here].y > 1.0 or g.at[there].y > 1.0 or g.seen(here, there) < 1.0 or g.at[here].distance_to(g.at[there]) < 9.0 or g.at[here].distance_to(g.at[there]) > 20.0 or squad.nav.openness(g.at[here]) > 5:
			continue
		_alone([b])
		b.brain.fixed = ["ironhorn", "swiftlet", "heron", "ironhorn"][places % 4]
		b.brain.reborn()
		b.brain.grenades.clear()
		_player(g.at[there])
		_put(b, g.at[here], g.at[there])
		b.frozen = false
		await frames(20)
		if not b.brain.sees(scene.me) or not b.brain._find_nook(g.at[there], 12.0):
			continue
		places += 1
		for f: int in 720:
			scene.health = 9000.0
			b.health = 100.0
			b.brain._head = false        # one round to the head would end it
			b.brain.spare = 60
			b.brain.rounds = maxi(b.brain.rounds, 4)
			if b.brain._baited_at > b.brain._clock - 0.25 and b.brain._baited_at < b.brain._clock - 0.1 and b.brain._drew_at < b.brain._baited_at:   # the other one falls for a shoulder
				squad.noise(g.at[there] + Vector3.UP * 1.5, 200.0, scene.me, scene.weapons.team, "shot")
			await physics_frame
	for k: String in n:
		n[k] += int(b.brain.get(k))
	hops = int(b.brain.jumps.get("look", 0)) + int(b.brain.jumps.get("cover", 0)) - hops
	b.brain.fixed = ""
	check("no two looks from the same corner: %s in %d fights, %d jumps" % [n, places, hops], places >= 12 and n["looks_out"] >= 16 and n["same_corner"] <= n["looks_out"] * 0.25 and n["baits"] > 2 and n["drew"] > 0)

## Forward, up, a shot, and down behind something. Where he lands was worked out before, and there the other one cannot see him.
func _jumps() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	scene.crowd.every_frame = true
	var tried: int = 0
	var flew: int = 0
	var hid: int = 0
	var saw: int = 0
	var off: float = 0.0
	for k: int in 6000:
		if tried >= 40:
			break
		var here: int = squad.rng.randi() % g.size()
		var there: int = squad.rng.randi() % g.size()
		if g.at[here].y > 1.0 or g.at[there].y > 1.0 or g.seen(here, there) < 0.5 or g.at[here].distance_to(g.at[there]) < 5.0 or g.at[here].distance_to(g.at[there]) > 12.0:
			continue
		_alone([b])
		b.brain.fixed = "swiftlet"
		b.brain.reborn()
		b.brain.grenades.clear()
		_player(g.at[there])
		_put(b, g.at[here], g.at[there])
		b.frozen = false
		b.frozen = true
		for f: int in 50:
			scene.health = 9000.0
			b.brain._head = false
			await physics_frame
			if b.brain.sees(scene.me):
				break
		if not b.brain.sees(scene.me):
			continue
		b.frozen = false
		b.air = 0.0
		b._rise = 0.0
		if not b.brain._leap_into_cover(g.at[there]):
			continue
		tried += 1
		var land: Vector3 = b.brain._jump["land"]
		var up: bool = false
		var watched: bool = false
		for f: int in 90:
			scene.health = 9000.0
			b.brain._head = false
			await physics_frame
			up = up or b.air > 0.2
			if b.air > 0.3 and _clear(b.position, g.at[there], 1.6):
				watched = true
			if up and b.air <= 0.0:
				break
		if not up:
			continue
		flew += 1
		saw += 1 if watched else 0
		hid += 1 if not _clear(g.at[there], b.position, 1.5) else 0
		off += b.position.distance_to(land)
	scene.crowd.every_frame = false
	check("of %d jumps into cover %d leave the floor, %d land out of sight, %.1f m from where he meant to, and in %d he sees him on the way" % [tried, flew, hid, off / maxi(1, flew), saw], tried >= 25 and flew >= tried * 0.85 and hid >= flew * 0.8 and saw >= flew * 0.6)
	# From behind something, for a look: out, and back where he was.
	var looked: int = 0
	var home: float = 0.0
	tried = 0
	for k: int in 9000:
		if tried >= 20:
			break
		var here: int = squad.rng.randi() % g.size()
		var there: int = squad.rng.randi() % g.size()
		if g.at[here].y > 1.0 or g.at[there].y > 1.0 or _clear(g.at[here], g.at[there], 1.5) or g.at[here].distance_to(g.at[there]) < 8.0 or g.at[here].distance_to(g.at[there]) > 24.0:
			continue
		_alone([b])
		b.brain.fixed = "heron"
		b.brain.reborn()
		b.brain.grenades.clear()
		_player(g.at[there])
		_put(b, g.at[here], g.at[there])
		b.frozen = false
		b.brain._target = scene.me
		b.brain.known[scene.me] = {"at": g.at[there], "sure": 1.0, "since": -1.0, "needs": 0.0, "pure": 0.0, "visible": false, "chest": true, "clear": 1.0, "last": b.brain._clock, "told": -99.0}
		b.air = 0.0
		b._rise = 0.0
		if not b.brain._jump_for_a_look(g.at[there]):
			continue
		tried += 1
		var from: Vector3 = b.position
		var free: bool = false
		var up: bool = false
		for f: int in 80:
			scene.health = 9000.0
			await physics_frame
			up = up or b.air > 0.2
			free = free or (b.air > 0.1 and scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.brain.eyes(), squad.head_of(scene.me))).is_empty())
			if up and b.air <= 0.0:
				break
		looked += 1 if free else 0
		home += b.position.distance_to(from)
	b.brain.fixed = ""
	check("a jump for a look shows him who stands there (%d of %d), and ends where it began (%.2f m off)" % [looked, tried, home / maxi(1, tried)], tried >= 12 and looked >= tried * 0.6 and home / maxi(1, tried) < 0.6)

## Shots from up there, with the cone that the player has up there as well. The long guns only look.
func _air_shots() -> void:
	var b: PracticeTarget = scene.targets[0]
	var shots: Dictionary = {}
	var cones: bool = true
	for id: String in ["swiftlet", "tern", "bulkhead", "heron"]:
		shots[id] = 0
		for i: int in 8:
			b.brain.fixed = id if id != "tern" else "ironhorn"
			_alone([b])
			_player(spot + Vector3(4.5 if id != "heron" else 14.0, 0, 0))
			_put(b, spot, spot + Vector3(5, 0, 0))
			if id == "tern":
				b.brain._switch("tern")
			for f: int in 40:
				scene.health = 9000.0
				await physics_frame
			b.brain._since_shot = 9.0
			b.brain._pause = 0.12        # the next shot is due when he is off the floor
			b.brain._burst = 0
			b.leap()
			for f: int in 45:
				scene.health = 9000.0
				var was: int = b.brain.fired
				var up: bool = b.air > 0.05
				await physics_frame
				if up and b.air > 0.05:
					shots[id] += b.brain.fired - was
					cones = cones and b.brain._stance() == "air"
	b.brain.fixed = ""
	check("in the air they shoot with the short guns from near %s, scattered like the player, and with the long rifle they only look" % shots, shots["swiftlet"] > 4 and shots["tern"] > 2 and shots["bulkhead"] > 2 and shots["heron"] == 0 and cones)

## One shell after the other, and the next one waits when somebody stands there.
func _shells() -> void:
	var b: PracticeTarget = scene.targets[3]
	b.brain.fixed = "bulkhead"
	_alone([b])
	scene.away = 0.1
	_put(b, spot, spot + Vector3(5, 0, 0))
	b.brain.rounds = 1
	b.brain._reload()
	var steps: Array[float] = []
	var had: int = b.brain.rounds
	for f: int in 360:
		scene.away = 0.1
		await physics_frame
		if b.brain.rounds > had:
			steps.append(f / 60.0)
			had = b.brain.rounds
	var each: float = (steps[-1] - steps[0]) / maxi(1, steps.size() - 1) if steps.size() > 1 else 0.0
	scene.weapons.select("bulkhead", true)
	check("shells go in one by one (%d, every %.2f s, the player's every %.2f s)" % [steps.size(), each, scene.weapons.shell_step()], steps.size() == 5 and absf(each - scene.weapons.shell_step()) < 0.03)
	var shot: int = 0
	var most: int = 0
	for i: int in 10:
		_alone([b])
		scene.away = 0.1
		_put(b, spot, spot + Vector3(5, 0, 0))
		b.brain.rounds = 1
		b.brain._reload()
		for f: int in 80:
			scene.away = 0.1
			await physics_frame
		_player(spot + Vector3(6, 0, 0))
		_put(b, spot, spot + Vector3(5, 0, 0))
		b.brain.fired = 0
		for f: int in 70:
			scene.health = 9000.0
			await physics_frame
			if b.brain.fired > 0:
				shot += 1
				most = maxi(most, b.brain.rounds + 1)
				break
	b.brain.fixed = ""
	check("with somebody in front of him he shoots before the tube is full (%d of 10, %d shells in it at most)" % [shot, most], shot >= 8 and most < 6)

## Two in front of him: a step to where only one of them sees him. Three: away from there.
func _several() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	var foes: Array[PracticeTarget] = []
	for t: PracticeTarget in scene.targets:
		if t.team != b.team:
			foes.append(t)
	var out: Dictionary = {}
	for many: int in [2, 3]:
		var tried: int = 0
		var good: int = 0
		for k: int in 20000:
			if tried >= 24 or foes.size() < many:
				break
			var here: int = squad.rng.randi() % g.size()
			if g.at[here].y > 1.0 or squad.nav.openness(g.at[here]) > 7:
				continue
			var at: Array[int] = []
			for v: int in g.size():
				if at.size() < many and g.at[v].y < 1.0 and g.seen(here, v) >= 1.0 and g.at[v].distance_to(g.at[here]) > 7.0 and g.at[v].distance_to(g.at[here]) < 18.0 and at.all(func(o: int) -> bool: return ((g.at[o] - g.at[here]) * Vector3(1, 0, 1)).angle_to((g.at[v] - g.at[here]) * Vector3(1, 0, 1)) > 0.45 and g.at[o].distance_to(g.at[v]) > 4.0):
					at.append(v)
			if at.size() < many:
				continue
			_alone([b])
			_player(Vector3(0, -40, 0))
			scene.away = 0.1
			b.brain.fixed = "ironhorn"
			b.brain.reborn()
			b.brain.grenades.clear()
			_put(b, g.at[here], g.at[at[0]])
			for i: int in many:
				foes[i].position = g.at[at[i]]
				foes[i].safe = 0.0
				b.brain.known[foes[i].number] = {"at": g.at[at[i]], "sure": 1.0, "since": 0.0, "needs": 0.0, "pure": 0.0, "visible": true, "chest": true, "clear": 1.0, "last": b.brain._clock, "told": -99.0}
			b.brain._target = foes[0].number
			b.brain._spot = g.at[at[0]]
			b.frozen = false
			if not b.brain._one_at_a_time(10.0) and not range(3).any(func(_i: int) -> bool:
				b.brain._alone_asked = -9.0
				return b.brain._one_at_a_time(10.0)):
				continue     # nothing here to do it with
			tried += 1
			var goal: Vector3 = b.brain._way[-1]
			var sees: int = 0
			for i: int in many:
				sees += 0 if b.brain._out_of_sight(goal, g.at[at[i]]) or (b.brain.doing == Bot.Doing.COVER and b.brain._low_cover and not _clear(goal, g.at[at[i]], 1.1)) else 1
			good += 1 if sees <= 1 else 0
		out[many] = [good, tried]
	b.brain.fixed = ""
	check("with two in front of him he goes to where one of them sees him at most, with three as well, or away %s" % out, out[2][1] >= 15 and out[2][0] >= out[2][1] * 0.8 and out[3][1] >= 10 and out[3][0] >= out[3][1] * 0.8)

## Somebody is down, and the shot has told everybody from where: he goes.
func _gives_ground() -> void:
	var g: BotMap = squad.ground
	var b: PracticeTarget = scene.targets[0]
	var tried: int = 0
	var went: int = 0
	for k: int in 4000:
		if tried >= 20:
			break
		var here: int = squad.rng.randi() % g.size()
		if g.at[here].y > 1.0 or absf(g.at[here].x) > 20.0:
			continue
		_alone([b])
		scene.away = 0.1
		b.brain.fixed = "ironhorn"
		b.brain.reborn()
		b.brain.grenades.clear()
		_put(b, g.at[here], Vector3.ZERO)
		b.frozen = false
		await frames(3)
		tried += 1
		b.brain.scored("ironhorn")
		for f: int in 75:
			scene.away = 0.1
			await physics_frame
		went += 1 if b.position.distance_to(g.at[here]) > 1.5 else 0
	b.brain.fixed = ""
	check("after a kill he is somewhere else a second later (%d of %d)" % [went, tried], tried >= 20 and went >= 14)
