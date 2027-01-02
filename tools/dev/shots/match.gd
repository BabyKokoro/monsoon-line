extends SceneTree
## Measures, without a picture, how hard a match is: everybody fights, and the player is played by a simple hand that always plays the same way.
## It walks the three lanes, looks ahead and to the sides, needs 0.28 s to see somebody, steps from side to side and shoots an AKM.
## Usage: LEVEL=normal SEED=1 sh tools/dev/measure.sh match "" [minutes]
## Prints how long he lives, what he gets done, and what the bots do with their eyes, feet and grenades.
var s: Practice
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var way: PackedVector3Array = []
var step: int = 0
var foe: int = -1
var since: float = 0.0
var off: Vector2 = Vector2.ZERO
var off_left: float = 0.0
var side: float = 1.0
var side_left: float = 0.0
var glance: float = 0.0
var glance_left: float = 0.0
var still: float = 0.0
var was_at: Vector3 = Vector3.ZERO
var stuck: int = 0
func _initialize() -> void: go()

func play(delta: float) -> void:
	var p: Player = s.player
	var w: Weapons = s.weapons
	w.trigger = false
	p.move = Vector2.ZERO
	if s.away >= 0.0:
		way = []; foe = -1; still = 0.0
		return
	# Pushed onto something from which his simple feet find no way, he would stand there for the rest of the match and spoil the count.
	still = still + delta if p.global_position.distance_to(was_at) < 1.0 else 0.0
	if still <= 0.0: was_at = p.global_position
	if still > 8.0:
		still = 0.0; way = []; stuck += 1
		s.respawn()
		return
	var eye: Vector3 = p.global_position + Vector3.UP * p.eye
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(p.heading)) * Vector3.FORWARD
	var best: int = -1; var near: float = 1e9
	for t: PracticeTarget in s.targets:
		if s.hud.white > 0.5: break        # dazzled: he sees nobody
		if t.team == w.team or t.down >= 0.0 or t.safe > 0.0: continue
		var to: Vector3 = t.head_now() - eye
		if (to * Vector3(1, 0, 1)).normalized().dot(ahead) < 0.69 or s.effects.smoke_between(eye, t.head_now()) > 0.5: continue
		if s.get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, t.head_now())).is_empty() and to.length() < near: near = to.length(); best = t.number
	since = since + delta if best >= 0 and (foe == best or foe < 0) else 0.0
	foe = best
	off_left -= delta
	if off_left <= 0.0: off_left = 0.35; off = Vector2(rng.randfn(0.0, 1.3), rng.randfn(0.0, 0.8))
	if foe >= 0 and since > 0.28:
		var at: Vector3 = s.squad.chest_of(foe) - eye
		var goal: float = rad_to_deg(atan2(at.x, -at.z)) + off.x
		var left: float = rad_to_deg(angle_difference(deg_to_rad(p.heading), deg_to_rad(goal)))
		p.heading += clampf(left, -420.0 * delta, 420.0 * delta)
		p.elevation = move_toward(p.elevation, rad_to_deg(asin(at.normalized().y)) + off.y - w.recoil.y * 0.6, 200.0 * delta)
		w.trigger = absf(left) < 2.2 and (w._since_shot < 0.25 or fmod(since, 0.75) < 0.5)
		side_left -= delta
		if side_left <= 0.0: side_left = rng.randf_range(0.4, 1.0); side = -side
		p.move = Vector2(side, 0.0)
		way = []
		return
	if step >= way.size():
		var lanes: Dictionary = s.map.paths
		var lane: PackedVector3Array = lanes[lanes.keys()[rng.randi() % 3]]
		way = s.squad.nav.way(p.global_position, lane[rng.randi_range(4, lane.size() - 5)]); step = 0
		if way.is_empty(): return
	var to: Vector3 = (way[step] - p.global_position) * Vector3(1, 0, 1)
	if to.length() < 0.5: step += 1; return
	glance_left -= delta
	if glance_left <= 0.0: glance_left = rng.randf_range(0.5, 1.2); glance = 0.0 if glance != 0.0 else rng.randf_range(25.0, 60.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	var want: float = rad_to_deg(atan2(to.x, -to.z)) + glance
	p.heading += clampf(rad_to_deg(angle_difference(deg_to_rad(p.heading), deg_to_rad(want))), -260.0 * delta, 260.0 * delta)
	p.elevation = move_toward(p.elevation, 0.0, 90.0 * delta)
	var local: Vector3 = Basis(Vector3.UP, deg_to_rad(p.heading)) * to.normalized()
	p.move = Vector2(local.x, local.z)

func go() -> void:
	var seed_by: int = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	seed(seed_by); rng.seed = seed_by
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.squad.rng.seed = seed_by
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings()
	s.squad.level = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "normal"
	for t: PracticeTarget in s.targets: t.brain.rng.seed = seed_by * 100 + t.number
	s.rules.line_up(); s.respawn()
	var minutes: float = float(OS.get_environment("MUCH")) if OS.get_environment("MUCH") != "" else 10.0
	var lives: Array[float] = []; var life: float = 0.0; var was: bool = true
	var blocked: int = 0; var aims: int = 0; var back: int = 0; var home: int = 0
	var doing: Dictionary = {}; var thrown: Dictionary = {}; var seen: Dictionary = {}; var when: Array = []; var far: Array[float] = []; var idle: Dictionary = {}; var gaps: Array[float] = []
	var by_doing: Dictionary = {}; var close: int = 0; var back_by: Dictionary = {}; var hurt: float = 0.0; var had: float = 100.0; var alive: float = 0.0
	var harm_by: Dictionary = {}; var several: int = 0; var fell_while: Dictionary = {}; var before: Array = []; var kills: int = 0; var stood: int = 0; var unseen: int = 0; var fights: int = 0; var seen_for: float = 0.0
	for f: int in int(minutes * 3600.0):
		if int(s.score.people[s.me]["kills"]) > kills:
			kills += 1
			for t: PracticeTarget in s.targets:
				if t.down >= 0.0 and t.down < 0.05 and t.team != s.weapons.team and t.number < before.size():
					var q: Array = before[t.number]
					fell_while[q[0]] = int(fell_while.get(q[0], 0)) + 1
					if not q[1]: unseen += 1
					if q[2] < 1.0: stood += 1
					break
		before = []
		for t: PracticeTarget in s.targets:
			before.resize(maxi(before.size(), t.number + 1))
			before[t.number] = [Bot.Doing.keys()[t.brain.doing], t.brain.sees(s.me), t.velocity.length()]
		play(1.0 / 60.0)
		await physics_frame
		if s.away < 0.0: life += 1.0 / 60.0; alive += 1.0 / 60.0
		hurt += maxf(0.0, had - maxf(0.0, s.health)); had = s.health
		pass
		if s.away >= 0.0 and was:
			lives.append(life); life = 0.0
			var who: Dictionary = {}
			for line: Dictionary in s.taken: who[line["by"]] = true; harm_by[line["with"]] = harm_by.get(line["with"], 0.0) + float(line["amount"])
			several += 1 if who.size() > 1 else 0
		was = s.away < 0.0
		for g: Thrown in s.blasts.in_the_air():
			if seen.has(g.get_instance_id()): continue
			seen[g.get_instance_id()] = true
			thrown[g.data["class"]] = int(thrown.get(g.data["class"], 0)) + 1
			when.append([f / 60.0, g.team, g.data["class"]])
		if f % 6 != 0: continue
		for t: PracticeTarget in s.targets:
			if t.down >= 0.0: idle[t] = 0.0; continue
			var b: Bot = t.brain
			var k: String = Bot.Doing.keys()[b.doing]
			doing[k] = int(doing.get(k, 0)) + 1
			if b.sees(b._target):
				if float(idle.get(t, 0.0)) > 1.0: gaps.append(float(idle[t]))
				idle[t] = 0.0
			else: idle[t] = float(idle.get(t, 0.0)) + 0.1
			if t.arms.aim > 0.9 and not b.sees(b._target) and b.has_gun():
				# The gun is up: how far is the first thing that his aim meets?
				aims += 1
				var dir: Vector3 = Bot.way_of(b.yaw, b.pitch)
				var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.eyes(), b.eyes() + dir * 40.0))
				var c: Array = by_doing.get_or_add(k, [0, 0]); c[1] += 1
				if not hit.is_empty() and b.eyes().distance_to(hit["position"]) < 5.0 and absf((hit["normal"] as Vector3).y) < 0.5:
					blocked += 1; c[0] += 1
					if b.eyes().distance_to(hit["position"]) < 2.5: close += 1
			if absf(t.position.x) > 23.4 and signf(t.position.x) == -BotSquad.end_of(t.team) and b._clock - b._hurt_at > 5.0:
				home += 1
				if b.gaze_way().x * signf(t.position.x) > 0.5: back += 1; back_by[k] = int(back_by.get(k, 0)) + 1
	var p: Dictionary = s.score.people[s.me]
	var teams: Dictionary = {}
	for q: Dictionary in s.score.people: teams[q["team"]] = int(teams.get(q["team"], 0)) + int(q["kills"])
	lives.sort(); gaps.sort()
	var near_by: int = 0
	for i: int in when.size():
		for j: int in when.size():
			if i != j and when[i][1] == when[j][1] and absf(when[i][0] - when[j][0]) < 3.0: near_by += 1; break
	var sum: int = 0
	for k: String in doing: sum += doing[k]
	for k: String in doing: doing[k] = "%d%%" % roundi(100.0 * doing[k] / sum)
	print("SHOT %s seed %d, %.0f min: player %d kills %d deaths (%.2f), lives %.0f s in the middle | sides %s | %.1f grenades a minute %s, %d%% within 3 s of a mate's | %.0f s between fights | gun up against something near %d%%, looks back at home %d%% | %s" % [s.squad.level, seed_by, minutes, p["kills"], p["deaths"], float(p["kills"]) / maxi(1, p["deaths"]), lives[lives.size() / 2] if not lives.is_empty() else life, teams, when.size() / minutes, thrown, roundi(100.0 * near_by / maxi(1, when.size())), gaps[gaps.size() / 2] if not gaps.is_empty() else 0.0, roundi(100.0 * blocked / maxi(1, aims)), roundi(100.0 * back / maxi(1, home)), doing])
	print("SHOT    harm to the player %.0f a minute alive | against something nearer than 2.5 m %d%% | against something near by what he does %s | looks back while %s" % [hurt / maxf(alive / 60.0, 0.1), roundi(100.0 * close / maxi(1, aims)), by_doing.keys().map(func(k: String) -> String: return "%s %d%% of %d" % [k, roundi(100.0 * by_doing[k][0] / by_doing[k][1]), by_doing[k][1]]), back_by])
	print("SHOT    he fell by %s, %d times with more than one at him" % [harm_by.keys().map(func(k: String) -> String: return "%s %d" % [k, harm_by[k]]), several])
	if s.squad.get("plays"):
		var openers: Dictionary = {}; var storms: int = 0; var out: int = 0; var hid: int = 0
		for b: Bot in s.squad.bots:
			storms += b.storms; out += b.get("steps_out"); hid += b.get("hides")
			for k: String in b.get("openers"): openers[k] = int(openers.get(k, 0)) + int(b.get("openers")[k])
		print("SHOT    thrown together %s | rushes with a shotgun %d, behind %s | pumped out of sight %d, and out on another side %d" % [s.squad.get("plays").made, storms, openers, hid, out])
	if s.squad.bots[0].get("looks_out") != null:
		var n: Dictionary = {}
		for b: Bot in s.squad.bots:
			for k: String in ["looks_out", "same_corner", "baits", "drew", "moves_on", "singled", "backed", "landed_safe", "leaps", "moved_in", "side_looks", "cuts"]: n[k] = int(n.get(k, 0)) + int(b.get(k))
			for k: String in b.jumps: n["jump " + k] = int(n.get("jump " + k, 0)) + int(b.jumps[k])
		print("SHOT    with craft ", n)
	print("SHOT    stuck and put back %d times" % stuck)
	print("SHOT    shot by the player while %s, %d of them without seeing him, %d standing" % [fell_while, unseen, stood])
	quit()
