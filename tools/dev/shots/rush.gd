extends SceneTree
## A shotgun goes in behind a flash, an M67 and smoke, seen from above, and what one team believes about the other in the first seconds.
## Usage: sh tools/dev/shoot.sh rush ["whiteout,squall,fogbank,belief"]
## The belief is printed as a line "BELIEF second [[x, z, how many]...] [[x, z, team]...]".
var out: String = OS.get_environment("OUT")
var s: Practice
var cam: Camera3D
func _initialize() -> void: go()
func snap(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "rush_" + name + ".png")
	RenderingServer.render_loop_enabled = false
func put(t: PracticeTarget, at: Vector3, to: Vector3) -> void:
	t._stand_up(); t.health = 100.0; t.fights = true; t.frozen = false; t.position = at; t.velocity = Vector3.ZERO
	t.face(atan2(to.x - at.x, to.z - at.z)); t.brain.reborn(); t.brain.yaw = t.brain.heading(); t.safe = 0.0; Fading.take_off(t)
func clear(a: Vector3, b: Vector3) -> bool:
	return s.get_world_3d().direct_space_state.intersect_ray(Ray.make(a, b)).is_empty()
func go() -> void:
	seed(4)
	RenderingServer.render_loop_enabled = false
	s = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 20: await process_frame
	s.player.remote = true
	s.menu.enemies_shoot = true; s.menu.friends_shoot = true; s.menu.enemies_walk = true; s.menu.friends_walk = true; s._apply_settings()
	s.start(); s.respawn(); s.squad.level = "legend"; s.squad.rng.seed = 11
	var only: String = OS.get_environment("ONLY") if OS.get_environment("ONLY") != "" else "whiteout,squall,fogbank,belief"
	if only.contains("belief"):
		s.rules.line_up()
		for f: int in 60 * 14 + 1:
			if f in [0, 240, 540, 840]:
				var g: BotGuess = s.squad.guess["ember"]; g._add_up()
				print("SHOT BELIEF %d %s %s" % [f / 60, g.hot.map(func(h: Array) -> Array: return [snappedf(s.squad.ground.at[h[0]].x, 0.1), snappedf(s.squad.ground.at[h[0]].z, 0.1), snappedf(h[1], 0.01)]), s.targets.filter(func(t: PracticeTarget) -> bool: return t.down < 0.0).map(func(t: PracticeTarget) -> Array: return [snappedf(t.position.x, 0.1), snappedf(t.position.z, 0.1), 1 if t.team == "ember" else 0])])
			await physics_frame
	s.hud.visible = false; s.weapons.visible = false
	for t: PracticeTarget in s.targets: t.frozen = true; t.fights = false; t.position = Vector3(0, -30, 0)
	s.away = 99.0; s.player.global_position = Vector3(0, -60, 0)
	cam = Camera3D.new(); s.add_child(cam); cam.fov = 55.0; cam.make_current()
	var b: PracticeTarget = s.targets[3]
	var foe: PracticeTarget = null
	for t: PracticeTarget in s.targets:
		if t.team != b.team: foe = t
	b.brain.fixed = "bulkhead"
	var g: BotMap = s.squad.ground
	for what: String in ["whiteout", "squall", "fogbank"]:
		if not only.contains(what): continue
		for k: int in 6000:
			var here: int = s.squad.rng.randi() % g.size()
			var there: int = s.squad.rng.randi() % g.size()
			var mid: Vector3 = (g.at[here] + g.at[there]) * 0.5
			if g.seen(here, there) > 0.0 or g.walk(here, there) > 19.0 or g.at[here].distance_to(g.at[there]) < 11.0 or g.at[here].y > 1.0 or g.at[there].y > 1.0: continue
			var eye: Vector3 = Vector3.INF
			for a: int in 12:
				var at: Vector3 = mid + Vector3(cos(TAU * a / 12.0) * 9.0, 10.5, sin(TAU * a / 12.0) * 9.0)
				if clear(at, g.at[here] + Vector3.UP) and clear(at, g.at[there] + Vector3.UP) and clear(at, mid + Vector3.UP * 3.0): eye = at
			if not eye.is_finite(): continue
			put(foe, g.at[there], g.at[here]); foe.fights = false; foe.frozen = true
			put(b, g.at[here], g.at[there]); b.brain.grenades = [what] as Array[String]
			s.squad.plays.forget()
			await physics_frame
			b.brain._suspect(g.at[there], 0.95); b.brain._hurry = 3.0
			var was: int = b.brain.openers.get(what, 0)
			for i: int in 15: b.brain._storm_asked = -9.0; await physics_frame
			if int(b.brain.openers.get(what, 0)) == was: continue
			cam.global_position = eye; cam.look_at(mid + Vector3.UP * 0.6)
			foe.fights = true; foe.brain.blind = 99.0
			var times: Array = [20, 70, 130, 165, 200, 240] if what != "fogbank" else [30, 150, 210, 270, 330, 420]
			for f: int in times[-1] + 1:
				if f % 30 == 0 and not b.brain.sees(foe.number): b.brain._suspect(g.at[there], 0.95)
				if f in times: await snap("%s_%d" % [what, times.find(f)])
				await physics_frame
			print("SHOT ", what, " from ", g.at[here], " to ", g.at[there])
			break
	quit()
