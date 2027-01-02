extends SceneTree
## One bot against the stand-in player of tools/dev/shots/match.gd, again and again, at three distances and with each gun: who wins, and how soon.
## Usage: sh tools/dev/measure/run.sh duel . /tmp/duel.txt 1 unreal legend      (the minutes do not count here) TURNS=30 GUNS=bulkhead,heron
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
	s.squad.level = OS.get_environment("LEVEL")
	var g: BotMap = s.squad.ground
	var b: PracticeTarget = null
	for t: PracticeTarget in s.targets:
		if t.team != s.weapons.team and b == null: b = t
		else: t.fights = false; t.frozen = true; t.position = Vector3(0, -30, 0)
	var turns: int = int(OS.get_environment("TURNS")) if OS.has_environment("TURNS") else 30
	var say: String = ""
	var all: Array[int] = [0, 0]
	for id: String in (OS.get_environment("GUNS").split(",") if OS.has_environment("GUNS") else ["ironhorn", "swiftlet", "bulkhead", "heron"]):
		for band: Vector2 in [Vector2(5, 9), Vector2(11, 16), Vector2(20, 28)]:
			var won: int = 0; var lost: int = 0; var times: Array[float] = []
			var tried: int = 0           # nobody has won after 15 seconds: that one does not count
			while won + lost < turns and tried < turns * 2:
				var here: int = rng.randi() % g.size(); var there: int = rng.randi() % g.size()
				var far: float = g.at[here].distance_to(g.at[there])
				if far < band.x or far > band.y or g.at[here].y > 1.0 or g.at[there].y > 1.0 or g.seen(here, there) < 1.0: continue
				if b.down >= 0.0: b._stand_up()
				b.fights = true; b.frozen = false; b.health = 100.0; b.safe = 0.0; b.has_helmet = true
				b.brain.fixed = id; b.brain.reborn(); b.brain.grenades.clear()
				s.squad.begin()
				b.position = g.at[here]; b.velocity = Vector3.ZERO
				var to: Vector3 = g.at[there] - g.at[here]
				b.face(atan2(to.x, to.z)); b.brain.yaw = b.brain.heading()
				s.respawn(); s.safe = 0.0; Fading.take_off(s.weapons); Fading.take_off(b)
				s.player.global_position = g.at[there] + Vector3.UP * 0.05
				s.player.heading = rad_to_deg(atan2(-to.x, to.z))
				way = []; foe = -1; since = 0.0; still = 0.0
				tried += 1
				var f: int = 0
				while f < 900 and s.away < 0.0 and b.down < 0.0:
					f += 1
					play(1.0 / 60.0)
					await physics_frame
				if s.away >= 0.0: won += 1; times.append(f / 60.0)
				elif b.down >= 0.0: lost += 1
				else: continue
			times.sort(); all[0] += won; all[1] += lost
			say += " %s %d m: %d%% (%.1f s)" % [id.left(4), band.x, 100 * won / maxi(1, won + lost), times[times.size() / 2] if not times.is_empty() else 0.0]
	print("SHOT %s: the bot wins %d%% |%s" % [s.squad.level, 100 * all[0] / (all[0] + all[1]), say])
	quit()
