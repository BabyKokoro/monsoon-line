extends SceneTree
## Measures, without a picture: how long the player lives in front of one bot, and how long bots have an enemy in their sights without a shot.
## Usage: sh tools/dev/measure.sh trigger [survive|hold|eye] [turns or seconds]
var s: Practice
func _initialize() -> void: go()
func clear_all(who: Array) -> void:
	for t: PracticeTarget in s.targets:
		if t.down >= 0.0: t._stand_up()
		t.health = 100.0; t.frozen = not who.has(t); t.fights = who.has(t)
		if not who.has(t): t.position = Vector3(0, -30, 0)
		t.brain.reborn(); t.brain.grenades.clear()
	s.squad._tales.clear()
func open_line(far: float) -> Vector3:
	for x: int in range(-26, 12):
		for z: int in range(-18, 17):
			var at: Vector3 = Vector3(x, 0, z); var free: bool = true
			for i: int in int(far) * 2: free = free and s.squad.nav.room(at + Vector3(i * 0.5, 0, 0)) >= 1.0
			if free and s.get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.6, at + Vector3(far, 0.6, 0))).is_empty(): return at
	return Vector3.ZERO
func face(t: PracticeTarget, a: float) -> void:
	if t.has_method("face"): t.call("face", a)
	else: t.rotation.y = a
	t.brain.yaw = a
func survive(turns: int) -> void:
	var spot: Vector3 = open_line(15.0)
	for level: String in ["normal", "expert"]:
		s.squad.level = level
		for gun: String in ["ironhorn", "swiftlet", "bulkhead", "heron"]:
			var b: PracticeTarget = s.targets[0]
			b.brain.fixed = gun
			var line: String = ""
			for free: bool in [false, true]:
				var times: Array[float] = []
				var first: Array[float] = []
				for i: int in turns:
					clear_all([b]); b.frozen = not free
					s.respawn(); s.safe = 0.0; Fading.take_off(s.weapons)
					s.player.global_position = spot + Vector3(14.0, 0.05, 0); s.player.velocity = Vector3.ZERO; s.player.heading = 0.0
					b.position = spot; b.velocity = Vector3.ZERO; face(b, PI * 0.5); b.brain.fired = 0
					var t: float = 0.0; var turn: float = 0.0; var way: float = 1.0; var shot: float = -1.0
					while s.away < 0.0 and t < 20.0:
						t += 1.0 / 60.0; turn -= 1.0 / 60.0
						if turn <= 0.0: turn = s.squad.rng.randf_range(0.4, 1.1); way = -way
						s.player.move = Vector2(0, way)
						await physics_frame
						if shot < 0.0 and b.brain.fired > 0: shot = t
					times.append(t); first.append(shot if shot >= 0.0 else 20.0)
				times.sort(); first.sort()
				line += "   %s: lives %.1f s (first shot %.2f s)" % ["walks" if free else "stands", times[turns / 2], first[turns / 2]]
			print("SHOT ", level, " ", gun, line)
			b.brain.fixed = ""
	s.player.move = Vector2.ZERO
func hold(seconds: int) -> void:
	s.squad.level = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "expert"
	var fights: int = 0; var rests: Dictionary = {}
	var plain: Dictionary = {}; var missed: float = 0.0; var open: float = 0.0; var wrong: float = 0.0; var cases: Array[String] = []
	clear_all(s.targets.duplicate())
	s.rules.line_up()
	var idle: Dictionary = {}; var seen: Dictionary = {}; var quiet: Dictionary = {}
	var wait: Dictionary = {}; var fired: Dictionary = {}; var sum: Dictionary = {}; var why: Dictionary = {}; var long: Dictionary = {}
	for f: int in seconds * 60:
		s.away = 0.1; s.player.global_position = Vector3(0, -40, 0)
		await physics_frame
		for t: PracticeTarget in s.targets:
			var b: Bot = t.brain
			if t.down < 0.0 and b.doing == Bot.Doing.FIGHT and not b.has_scope():
				fights += 1
				if t.velocity.length() < 0.3:
					var k2: String = "behind the corner" if b._inside and b._nook.is_finite() else ("at the corner" if b._nook.is_finite() else ("thinks" if b._clock < b._still_until else ("steady" if b._steady() else ("loads" if b._loading > 0.0 else ("arrived" if b._arrived() else "on the way")))))
					rests[k2] = int(rests.get(k2, 0)) + 1
			if t.down < 0.0 and b.has_gun() and b._swapped_at < 0.0 and t.arms.id != t.weapon_id: wrong += 1.0 / 60.0
			if (f + t.number) % 6 == 0:   # somebody stands in plain view, and he does not know it
				for o: PracticeTarget in s.targets:
					if o.team == t.team: continue
					var key: int = t.number * 100 + o.number
					var to: Vector3 = o.global_position + Vector3.UP * 1.3 - b.eyes()
					var free: bool = t.down < 0.0 and o.down < 0.0 and o.safe <= 0.0 and b.blind <= 0.0 and b._look_off <= 0.0 and (to * Vector3(1, 0, 1)).normalized().dot(b.gaze_way()) > 0.72 and s.effects.smoke_between(b.eyes(), b.eyes() + to) < 0.3 and s.get_world_3d().direct_space_state.intersect_ray(Ray.make(b.eyes(), b.eyes() + to)).is_empty()
					plain[key] = float(plain.get(key, 0.0)) + 0.1 if free else 0.0
					if free: open += 0.1
					if plain[key] > 0.8 and not b.sees(o.number):
						missed += 0.1
						if cases.size() < 12: cases.append("%s %.0fm %.1fs since %.2f needs %.2f" % [Bot.Doing.keys()[b.doing], to.length(), plain[key], b._clock - float(b.known.get(o.number, {}).get("since", 0.0)), float(b.known.get(o.number, {}).get("needs", -1.0))])
			# In sight, and he neither shoots nor does anything else about it.
			if t.down < 0.0 and b.sees(b._target) and b.blind <= 0.0 and not s.squad.is_safe(b._target):
				var k: String = b.data["class"]
				seen[k] = float(seen.get(k, 0.0)) + 1.0 / 60.0
				quiet[t] = 0.0 if b.fired != int(fired.get(t, 0)) or b._loading > 0.0 or b._drawing > 0.0 or b._look_off > 0.0 or t.velocity.length() > 0.6 or t.arms.throwing >= 0.0 or t.arms.slashing >= 0.0 else float(quiet.get(t, 0.0)) + 1.0 / 60.0
				if quiet[t] > maxf(0.8, 60.0 / float(b.data.get("rpm", 60)) + 0.5): idle[k] = float(idle.get(k, 0.0)) + 1.0 / 60.0
			else: quiet[t] = 0.0
			var on: bool = t.down < 0.0 and b.has_gun() and b.sees(b._target) and t.arms.aim > 0.95 and b._loading <= 0.0 and b._drawing <= 0.0 and b.rounds > 0 and b._look_off <= 0.0 and b.blind <= 0.0 and not s.squad.is_safe(b._target)
			if not on or b.fired != int(fired.get(t, 0)):
				if float(wait.get(t, 0.0)) > 0.0: long.get_or_add(b.data["class"], []).append(wait[t])
				wait[t] = 0.0
			if on:
				var c: String = b.data["class"]
				if not sum.has(c): sum[c] = [0, 0]
				wait[t] = float(wait[t]) + 1.0 / 60.0
				sum[c][0] += 1
				if wait[t] > maxf(1.0, 60.0 / float(b.data["rpm"]) + 0.5):
					sum[c][1] += 1
					var far: float = b.eyes().distance_to(b._aim_point())
					var key: String = "%s %s %s%s%s%s" % [c, str(b.get("waits_for")) + ("" if b.get("waits_for") != "aim" else " %d" % clampi(int(b._off_target() / 0.01), 0, 9)), "far " if far > 15.5 else "", "moving " if t.velocity.length() > 0.6 else "", "off target " if b._off_target() > 0.06 else "", "mate " if s.squad.mate_in_line(b, Bot.way_of(b.yaw, b.pitch), far if b._is("Sniper") else 1.4) else ""]
					why[key] = int(why.get(key, 0)) + 1
			fired[t] = b.fired
	for c: String in sum:
		var w: Array = long.get(c, [0.0]); w.sort()
		print("SHOT %-8s an enemy in the sights for %.0f s, of that %.0f%% longer without a shot than the gun needs; wait %.2f s in the middle, %.2f at 95%%" % [c, sum[c][0] / 60.0, 100.0 * sum[c][1] / sum[c][0], w[w.size() / 2], w[int(w.size() * 0.95)]])
	for k: String in seen: print("SHOT %-8s saw somebody for %.0f s and stood there doing nothing for %.1f s" % [k, seen[k], float(idle.get(k, 0.0))])
	print("SHOT stands still in a fight, of %.0f s, in percent: " % (fights / 60.0), rests.keys().map(func(k: String) -> String: return "%s %.1f" % [k, 100.0 * rests[k] / fights]))
	print("SHOT enemies in plain view for %.0f s; of that %.1f s after 0.8 s still unnoticed %s; another gun in the hands than the one he fires: %.1f s" % [open, missed, cases, wrong])
	print("SHOT seconds by reason: ", why.keys().map(func(k: String) -> String: return "%s%.1f" % [k, why[k] / 60.0]))
	var kills: int = 0
	for p: Dictionary in s.score.people: kills += p["kills"]
	print("SHOT kills ", kills, " ", s.score.people.map(func(p: Dictionary) -> String: return "%s %d/%d" % [p["name"], p["kills"], p["deaths"]]))
func eye() -> void:
	var spot: Vector3 = open_line(15.0)
	for gun: String in ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]:
		for state: String in ["still", "hip", "sights", "low", "runs"]:
			var t: PracticeTarget = s.targets[0]
			clear_all([]); t.fights = true; t.frozen = state != "runs"
			s.squad.awake = false
			t.position = spot; t.hold(gun); t.brain.data = Items.weapon(gun); t.velocity = Vector3.ZERO; face(t, PI * 0.5)
			s.crowd.every_frame = true
			var off: Vector3 = Vector3.ZERO; var high: float = 0.0
			for i: int in 90:
				t.brain._think = 9.0; t.brain.crouched = state == "low"; t.arms.want_aim = state in ["hip", "sights", "low"]; t.arms.scoped = state in ["sights", "low"]
				if state == "runs": t.brain._way = PackedVector3Array([spot + Vector3(14, 0, 0)]); t.brain._step = 0; t.brain._pace = Player.RUN
				await physics_frame
				if state in ["sights", "low"]: t.arms.scope = 1.0
			var at: Vector3 = (t.skeleton.global_transform * t.skeleton.get_bone_global_pose(t.skeleton.find_bone("eye_r"))).origin
			var a: float = t.brain.heading()
			var d: Vector3 = Basis(Vector3.UP, a).inverse() * (at - t.global_position)
			var e: Vector3 = Basis(Vector3.UP, a).inverse() * (at - t.brain.eyes())
			print("SHOT %-9s %-7s eye %.2f m high, %.1f cm left, %.1f cm ahead of the middle; rounds start %.1f cm left, %.1f up, %.1f ahead of it" % [gun, state, d.y, d.x * 100, d.z * 100, -e.x * 100, -e.y * 100, -e.z * 100])
func go() -> void:
	seed(7); SoundBank.muted = true
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 8: await physics_frame
	s.player.remote = true
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings()
	s.start(); s.squad.rng.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7
	var what: String = OS.get_environment("ONLY"); var n: int = int(OS.get_environment("MUCH"))
	if what in ["", "eye"]: await eye()
	s.squad.awake = true
	if what in ["", "survive"]: await survive(n if n > 0 else 30)
	if what in ["", "hold"]: await hold(n if n > 0 else 240)
	quit()
