extends SceneTree
## Every kill of the stand-in player of tools/dev/shots/match.gd, one line each: how far, with what, what the bot did, whether he saw the player and for
## how long, whom he was busy with, and how much others had taken from him before.
## Usage: sh tools/dev/measure/run.sh falls . /tmp/falls.txt 10 unreal       python3 tools/dev/measure/fallsum.py /tmp/falls.txt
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
	s.squad.level = OS.get_environment("LEVEL")
	for t: PracticeTarget in s.targets: t.brain.rng.seed = seed_by * 100 + t.number
	s.rules.line_up(); s.respawn()
	var saw: Dictionary = {}; var mine: Dictionary = {}; var others: Dictionary = {}; var first: Dictionary = {}; var last: Dictionary = {}; var clock: Array = [0]
	for t: PracticeTarget in s.targets:
		t.harmed.connect(func(who: PracticeTarget, amount: float) -> void:
			if who.last_by == s.me:
				mine[who] = float(mine.get(who, 0.0)) + amount
				if not first.has(who): first[who] = [clock[0], who.brain.sees(s.me), saw.get(who, 0)]
			else: others[who] = float(others.get(who, 0.0)) + amount)
	for f: int in int(float(OS.get_environment("MUCH")) * 3600.0):
		clock[0] = f
		play(1.0 / 60.0)
		await physics_frame
		for t: PracticeTarget in s.targets:
			if t.team == s.weapons.team: continue
			if t.down >= 0.0:
				if last.has(t):
					var l: Dictionary = last[t]
					if t.last_by == s.me:
						l["mine"] = roundi(mine.get(t, 0.0)); l["others"] = roundi(others.get(t, 0.0)); l["took"] = snappedf((f - int(first.get(t, [f])[0])) / 60.0, 0.01); l["saw_first"] = first.get(t, [0, false, 0])[1]; l["seen_for"] = snappedf(float(first.get(t, [0, false, 0])[2]) / 60.0, 0.01)
						l["alive"] = s.away < 0.0
						print("SHOT FALL ", JSON.stringify(l))
					last.erase(t); mine.erase(t); others.erase(t); first.erase(t); saw.erase(t)
				continue
			var b: Bot = t.brain
			saw[t] = int(saw.get(t, 0)) + 1 if b.sees(s.me) else 0
			last[t] = {"far": snappedf(t.position.distance_to(s.player.global_position), 0.1), "gun": t.weapon_id, "main": b.main, "doing": Bot.Doing.keys()[b.doing], "sees": b.sees(s.me), "target": "me" if b._target == s.me else ("other" if b.sees(b._target) else "none"), "loading": b._loading > 0.0, "aim": snappedf(t.arms.aim, 0.1), "waits": b.waits_for, "fast": snappedf(t.velocity.length(), 0.1), "y": snappedf(t.position.y, 0.1), "where": SpiceDepot.zone_at(t.position), "rounds": b.rounds, "words": b.plan_words().left(30)}
	print("SHOT kills %d deaths %d" % [s.score.people[s.me]["kills"], s.score.people[s.me]["deaths"]])
	quit()
