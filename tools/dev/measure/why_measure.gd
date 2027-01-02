extends SceneTree
## Measures, without a picture, what a bot knew and did at the moment in which the player began to aim at him, and when he fell.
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


var tot: Dictionary = {}
func add(k: String, v: float = 1.0) -> void: tot[k] = snappedf(tot.get(k, 0.0) + v, 0.01)
func go() -> void:
	var seed_by: int = int(OS.get_environment("SEED"))
	seed(seed_by); rng.seed = seed_by
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true; s.start(); s.squad.rng.seed = seed_by
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings()
	s.squad.level = OS.get_environment("LEVEL"); s.respawn()
	var h: Dictionary = {}; var hurt: Dictionary = {}
	for f: int in int(float(OS.get_environment("MUCH")) * 3600.0):
		play(1.0 / 60.0)
		await physics_frame
		add("t")
		for t: PracticeTarget in s.targets:
			if t.team == s.weapons.team: continue
			var b: Bot = t.brain
			var me: int = s.me
			var far: float = t.position.distance_to(s.player.global_position)
			var clear: bool = s.away < 0.0 and t.down < 0.0 and far < 45.0 and s.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.eyes(), s.squad.head_of(me))).is_empty() if f % 3 == 0 else h.get(t, [false])[0]
			if t.down < 0.0 and f % 60 == 0: add("life_" + Items.weapon(b.main)["class"])
			if t.down < 0.0:
				# first harm by the player in this meeting
				if foe == t.number and since > 0.28 and not hurt.has(t):
					hurt[t] = true
					var to: Vector3 = ((s.player.global_position - t.position) * Vector3(1, 0, 1)).normalized()
					var off: float = rad_to_deg(to.angle_to(b.gaze_way()))
					add("met"); add("met_sees", 1.0 if b.sees(me) else 0.0); add("met_scope", 1.0 if t.arms.scope > 0.5 else 0.0)
					add("met_off<36", 1.0 if off < 36 else 0.0); add("met_off36-46", 1.0 if off >= 36 and off < 46 else 0.0); add("met_off>46", 1.0 if off >= 46 else 0.0); add("met_off>100", 1.0 if off >= 100 else 0.0)
					add("met_knows", 1.0 if b._spot.is_finite() and b._spot.distance_to(s.player.global_position) < 8.0 else 0.0)
					add("met_heard", 1.0 if b._spot.is_finite() and b._clock - b._news_at < 3.0 else 0.0); add("met_far", far); add("met_blind", 1.0 if b.blind > 0.0 or b._look_off > 0.0 else 0.0)
					add("met_" + Bot.Doing.keys()[b.doing])
				elif foe != t.number and not clear: hurt.erase(t)
			elif h.has(t) and h[t][1]:
				if t.last_by == me if "last_by" in t else hurt.has(t): add("died"); add("died_sees", 1.0 if h[t][2] else 0.0); add("died_" + h[t][3]); add("died_cls_" + Items.weapon(b.main)["class"]); add("dfar_" + Items.weapon(b.main)["class"], far); add("dstorm_" + Items.weapon(b.main)["class"], 1.0 if b._clock < b._storms_until else 0.0)
				hurt.erase(t)
			h[t] = [clear, t.down < 0.0, b.sees(me), Bot.Doing.keys()[b.doing]]
	print("SHOT ", tot)
	quit()
