extends SceneTree
## Measures, without a picture, where bots look: full turns, sights with nobody there, ways out, grenades on mates, one against several.
## The player is the same as in tools/dev/shots/match.gd: everybody fights, and the player is played by a simple hand that always plays the same way.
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


var spins: Array = []; var tot: Dictionary = {}
func add(k: String, v: float = 1.0) -> void: tot[k] = tot.get(k, 0.0) + v
func go() -> void:
	var seed_by: int = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	seed(seed_by); rng.seed = seed_by
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.squad.rng.seed = seed_by
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings()
	s.squad.level = OS.get_environment("LEVEL"); s.respawn()
	var g: BotMap = s.squad.ground
	var was: Dictionary = {}; var hist: Dictionary = {}; var spun: Dictionary = {}; var air: Dictionary = {}; var lost: Dictionary = {}; var duel: Dictionary = {}; var threw: Dictionary = {}
	var ex: Array = []
	for f: int in int(float(OS.get_environment("MUCH")) * 3600.0):
		play(1.0 / 60.0)
		await physics_frame
		for g9: Thrown in s.blasts.in_the_air():
			if g9.has_meta("x") or g9.by == s.me: continue
			g9.set_meta("x", true); add("flew")
			g9.met.connect(func(who: PracticeTarget, _d: Vector3, _h: float) -> void:
				if g9.has_meta("m") or who.team != g9.team or who.number == g9.by: return
				g9.set_meta("m", true); add("hit_mate"); add("hit_mate_early", 1.0 if g9.life < 0.35 else 0.0); add("hit_mate_" + g9.id)
				if ex.size() < 60: ex.append("MATE %s after %.2f s, mate %.1f m from the thrower, %s" % [g9.id, g9.life, who.position.distance_to(s.squad.feet(g9.by)), s.squad.bots.filter(func(q: Bot) -> bool: return q.body.number == g9.by)[0].plan_words()]))
		for t: PracticeTarget in s.targets:
			var b: Bot = t.brain
			if t.down >= 0.0 or b.blind > 0.0:
				hist[t] = []; spun[t] = -9.0; lost.erase(t)
				if t.down >= 0.0 and duel.has(t): add("duel%d_died" % duel[t][0]); duel.erase(t)
				continue
			var cls: String = Items.weapon(b.main)["class"]
			var sees_: bool = b.sees(b._target)
			# spins
			var h: Array = hist.get_or_add(t, [])
			h.append(angle_difference(was.get(t, b.yaw), b.yaw)); was[t] = b.yaw
			if h.size() > 150: h.pop_front()
			if sees_: h.clear()
			elif f % 6 == 0:
				var net: float = 0.0; var ab: float = 0.0
				for x: float in h: net += x; ab += absf(x)
				if absf(net) > deg_to_rad(300.0) and f - float(spun.get(t, -999)) > 180:
					spun[t] = f; add("spin"); add("spin_" + Bot.Doing.keys()[b.doing])
					if false: ex.append("%s %.0f deg, %s, spot %s, news %.1f, pricked %.1f ago" % [cls, rad_to_deg(net), b.plan_words(), b._spot.is_finite(), b._clock - b._news_at, b._clock - b._pricked])
			add("life", 1.0 / 60.0)
			# sights
			add("t_" + cls); add("scope_" + cls, 1.0 if t.arms.scope > 0.6 else 0.0)
			if not sees_: add("tn_" + cls); add("scopen_" + cls, 1.0 if t.arms.scope > 0.6 else 0.0)
			if cls == "Shotgun":
				add("sg_" + Bot.Doing.keys()[b.doing]); add("sg_pistol", 1.0 if t.weapon_id == "viper" or t.weapon_id == BotHands.SECOND else 0.0); add("sg_storm", 1.0 if b._clock < b._storms_until else 0.0)
				add("sg_n")
			# throws
			if t.arms.throwing >= 0.0 and not threw.has(t):
				threw[t] = true; add("throws")
				var d: Vector3 = (b._throw_speed * Vector3(1, 0, 1)).normalized()
				var eye: Vector3 = b.eyes()
				var goal: Vector3 = s.squad.plays._thrown[-1]["at"]; var what: String = s.squad.plays._thrown[-1]["what"]
				add("throw_" + what)
				var away: float = goal.distance_to(t.position)
				for m: PracticeTarget in s.targets:
					if m != t and m.team == t.team and m.down < 0.0:
						var r: Vector3 = (m.position - t.position) * Vector3(1, 0, 1)
						if r.dot(d) > 0.4 and r.dot(d) < 7.0 and (r - d * r.dot(d)).length() < 0.6: add("mate_in_path"); break
				for m: PracticeTarget in s.targets:
					if m != t and m.team == t.team and m.down < 0.0 and m.position.distance_to(goal) < (6.0 if what == "squall" else 9.0) and what in ["squall", "whiteout"]: add("mate_at_goal_" + what); break
			elif t.arms.throwing < 0.0: threw.erase(t)
			# looks at where nobody can come from
			if not sees_ and f % 10 == 0 and t.arms.aim > 0.5:
				var here: int = g.of(t.position); var way_: Vector3 = b.gaze_way(); var opens: int = 0; var vis: int = 0
				for v: int in g.size():
					var r: Vector3 = (g.at[v] - b.eyes()) * Vector3(1, 0, 1)
					if r.length() < 1.0 or r.normalized().dot(way_) < 0.94 or g.seen(here, v) < 0.5: continue
					vis += 1
					for k: int in g.links[v]:
						if g.seen(here, k) < 0.5: opens += 1; break
				add("gaze"); add("gaze_dead", 1.0 if opens == 0 else 0.0)
			# who went out of sight: are all his ways out looked at?
			if sees_: lost[t] = [f, b._target, s.squad.feet(b._target), {}, []]
			elif lost.has(t):
				var l: Array = lost[t]
				if f - l[0] == 20:
					var from: int = g.of(s.squad.feet(l[1])); var here: int = g.of(t.position); var exits: Array = []
					if g.seen(here, from) < 0.5 and s.squad.alive(l[1]):
						for v: int in g.size():
							if g.seen(here, v) >= 0.5 and g.walk(from, v) < 9.0 and Array(g.links[v]).any(func(k: int) -> bool: return g.seen(here, k) < 0.5 and g.walk(from, k) < 9.0):
								var to: Vector3 = ((g.at[v] - t.position) * Vector3(1, 0, 1)).normalized()
								if exits.all(func(e: Vector3) -> bool: return e.angle_to(to) > 0.30): exits.append(to)
					l[4] = exits
				if f - l[0] > 20 and not (l[4] as Array).is_empty():
					for e: int in l[4].size():
						if (l[4][e] as Vector3).angle_to(b.gaze_way()) < 0.17: l[3][e] = true
				if f - l[0] == 260:
					if l[4].size() >= 2: add("two_exits"); add("exits", l[4].size()); add("looked", l[3].size()); add("all_looked", 1.0 if l[3].size() == l[4].size() else 0.0)
					lost.erase(t)
			# one against how many
			if f % 6 == 0:
				var n: int = 0
				for k: int in b.known: n += 1 if b.known[k]["visible"] and s.squad.alive(k) else 0
				if n > 0:
					var q: Array = duel.get(t, [0, f]); q[0] = mini(3, maxi(q[0], n)); q[1] = f; duel[t] = q
				elif duel.has(t) and f - duel[t][1] > 120: add("duel%d_lived" % duel[t][0]); duel.erase(t)
	print("SHOT ", OS.get_environment("LEVEL"), " ", tot)
	for e: String in ex: print("SHOT EX ", e)
	quit()
