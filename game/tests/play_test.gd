extends "res://tests/play_arms.gd"
## Drives the real player through the map and fires the real weapons. The tests themselves are in play_walk.gd, play_arms.gd and play_people.gd.
## Run: godot --headless --fixed-fps 60 --path game -s res://tests/play_test.gd

func _initialize() -> void:
	_run()

## What used to cost pictures in the first seconds after START: the map in the heads of the bots is known already, and the picture begins as sharp as
## this laptop managed last time, not at the top each time.
func _quick_start() -> void:
	check("the places of the map and their open sides are worked out while loading", scene.squad.ground._opens.size() == scene.squad.ground.size() and scene.squad.ground.sides(0, "reef").size() >= 0 and scene.squad.ground._sides["ember"].size() == scene.squad.ground.size())
	var old: String = FileAccess.get_file_as_string(Smooth.FILE) if FileAccess.file_exists(Smooth.FILE) else ""
	var view: Viewport = scene.get_viewport()
	var was: float = view.scaling_3d_scale
	var first: Smooth = Smooth.new(scene)
	first.begin(2, 1.0)
	first._now(0.7)
	first._keep(9.0)
	view.scaling_3d_scale = 1.0
	Smooth.new(scene).begin(2, 1.0)
	var again: float = view.scaling_3d_scale
	Smooth.new(scene).begin(1, 1.0)
	check("a new game begins with the sharpness of the last one (%.2f), each choice of graphics with its own (%.2f)" % [again, view.scaling_3d_scale], absf(again - 0.7) < 0.01 and (view.scaling_3d_scale > 0.99 or not old.is_empty()))
	view.scaling_3d_scale = was
	if old.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Smooth.FILE))
	else:
		FileAccess.open(Smooth.FILE, FileAccess.WRITE).store_string(old)

func _run() -> void:
	await open_scene()
	# These tests are about the player, the map and the bodies: the others stand or follow their route. How bots fight is in bot_test.gd.
	scene.menu.enemies_shoot = false
	scene.menu.friends_shoot = false
	scene._apply_settings()
	scene.weapons.refill(Weapons.ALL)
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.has_helmet = false   # helmets have their own test
	_quick_start()
	await frames(30)
	check("player stands on the ground", scene.player.is_on_floor())
	scene.player.want_crouch = true
	await frames(30)
	var low: float = scene.player.eye
	scene.player.want_crouch = false
	await frames(30)
	check("crouching lowers the eyes, and the player stands up again", low < 1.3 and scene.player.eye > 1.6)
	# Jumping and crouching together, in both orders.
	var p: Player = scene.player
	var peaks: Array[float] = []
	for way: int in 3:
		p.want_crouch = way == 2
		await frames(40)
		var start: float = p.global_position.y
		p.want_jump = true
		await frames(4)
		p.want_jump = false
		p.want_crouch = way > 0
		var top: float = 0.0
		for i: int in 50:
			await physics_frame
			top = maxf(top, p.global_position.y - start)
		peaks.append(top)
		p.want_crouch = false
		await frames(40)
		check("feet are back on the ground after the jump (%.2f m)" % absf(p.global_position.y - start), p.is_on_floor() and absf(p.global_position.y - start) < 0.03)
	check("a jump lifts the feet %.2f m; with crouching %.2f m, or %.2f m when already low" % peaks, peaks[0] > 0.7 and peaks[1] > peaks[0] + 0.25 and peaks[2] > peaks[0] + 0.25)
	await _crouch_in_air()
	await _speeds()
	await _others_fire()
	_layout()
	for lane: String in scene.map.paths:
		var line: PackedVector3Array = scene.map.paths[lane]
		check("player can run the whole %s lane" % lane, await _follow(line, 40.0))
	check("player can climb to the loft and come down the other side", await _follow(PackedVector3Array([Vector3(-24, 0, -9.5), Vector3(-21, 0, -9.6), Vector3(-21, 0, -14.5), Vector3(-9.2, 0, -14.8), Vector3(-9.2, 0, -19.1), Vector3(-11.4, 0, -19.3), Vector3(-11.4, 0, -20.7), Vector3(-6, 0, -20.7), Vector3(-3.6, 3.2, -20.4), Vector3(-3.4, 3.2, -17.0), Vector3(3.4, 3.2, -17.0), Vector3(3.6, 3.2, -20.4), Vector3(6, 0, -20.7), Vector3(11.6, 0, -20.7)]), 40.0))
	await _shooting()
	await _fists_and_grenades()
	await _drop_and_take()
	await _glass()
	await _people()
	await _gait()
	await _next_life()
	await _screen()
	await _going_down()
	await _solid_world()
	await _friends_and_blasts()
	await _living_people()
	_signs()
	await _charge()
	await _trial()
	await _agreed()
	await _readable()
	done()

## What the screen tells: score, list of kills, small map, helmet and where a shot came from.
func _screen() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var hud: Hud = scene.hud
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	await frames(5)
	var named: Dictionary = {Vector3(-26, 0, 0): "CT Base", Vector3(26, 0, 0): "T Base", Vector3(0, 0, -14): "Warehouse", Vector3(0, 0, 0): "Yard", Vector3(-24, 0, 12): "Pier", Vector3(0, 3.2, -17): "Loft"}
	check("every place has its name", named.keys().all(func(v: Vector3) -> bool: return SpiceDepot.zone_at(v) == named[v]))
	# A headshot by the player.
	var foe: PracticeTarget = scene.targets[0]
	var mine: Dictionary = scene.score.people[scene.me]
	var before: Array = [mine["kills"], mine["heads"], scene.score.totals["reef"], scene.score.people[foe.number]["deaths"]]
	if foe.down >= 0.0:
		foe._stand_up()
	foe.has_helmet = false
	hud.feed.clear()
	foe.blame(scene.me, "tern")
	foe.hurt(500.0, true, Vector3.RIGHT, foe.global_position + Vector3.UP * 1.6)
	check("a kill reaches the score, the team and the list", [mine["kills"], mine["heads"], scene.score.totals["reef"], scene.score.people[foe.number]["deaths"]] == [before[0] + 1, before[1] + 1, before[2] + 1, before[3] + 1] and hud.feed.size() == 1 and hud.feed[0]["by"] == scene.me and hud.feed[0]["with"] == "tern" and hud.feed[0]["head"] and hud.feed[0]["victim"] == foe.number)
	await frames(330)
	check("the line leaves the list after a while", hud.feed.is_empty())
	# A friend who sees an enemy shows them on the small map. Behind a back or a wall they stay hidden.
	var friend: PracticeTarget = scene.targets[5]
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		if t != friend and t != foe:
			t.position = Vector3(0, 400.0 + t.number * 4.0, 0)
	foe._stand_up()
	var found: Array[bool] = []
	for way: int in 3:
		_open_line(foe, 25.0)
		friend.position = foe.position - Vector3(8, 0, 0)
		friend.stunned = 0.0
		friend.face(PI / 2.0 if way != 1 else -PI / 2.0)
		p.heading = -90.0   # the player looks the other way: what he sees himself counts too
		if way == 2:
			foe.position = Vector3(foe.position.x, 0, foe.position.z - 60.0)
		foe.seen = 0.0
		await frames(200)
		found.append(foe.seen > 0.0)
	check("an enemy is on the small map while a friend looks at them, not behind the back or out of reach (%s)" % str(found), found == [true, false, false])
	hud.minimap.zoom = 1
	for i: int in 4:
		hud.minimap.turn_zoom(-1)
	var near: int = hud.minimap.zoom
	for i: int in 5:
		hud.minimap.turn_zoom(1)
	check("the small map has three steps of zoom", near == 0 and hud.minimap.zoom == 2)
	hud.minimap.zoom = 1
	# The helmet stops one round: the plate shows it is gone, and a mark shows where the round came from.
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	check("a new life wears a helmet", hud.helmet and hud.hits_from.is_empty())
	var origin: Vector3 = p.global_position + Vector3(5, 1, 0)
	scene.hurt_player(0.0, true, origin, foe.number, "ironhorn")
	check("a round on the helmet costs the helmet, not health", not hud.helmet and scene.health == 100.0 and hud.hits_from.size() == 1 and hud.hits_from[0]["from"] == origin)
	scene.hurt_player(500.0, false, origin, foe.number, "ironhorn")
	check("whoever brings the player down gets the point", hud.feed.size() == 1 and hud.feed[0]["by"] == foe.number and hud.feed[0]["victim"] == scene.me and scene.score.people[foe.number]["kills"] == 1)
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	# Who walks in training is chosen in the menu.
	scene.menu.enemies_walk = false
	scene.menu.friends_walk = true
	scene._apply_settings()
	check("enemies can stand still while friends walk", scene.targets.all(func(t: PracticeTarget) -> bool: return t.frozen == (t.team != w.team)))

## The button for the sights, how far a grenade flies, what the ghost holds, and the two ends of the map.
func _agreed() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.position = Vector3(0, -30, 0)
	scene.respawn()
	w.refill(Weapons.ALL)
	w.select("ironhorn")
	await frames(60)
	w.want_aim = false
	var states: Array[bool] = []
	for press: int in 2:
		w.aim_key(true)
		w.aim_key(false)
		await frames(40)
		states.append(w.aim > 0.95)
	check("the right button brings the sights up, and the next press takes them down %s" % str(states), states == [true, false])
	w.aim_key(true)
	w.aim_key(false)
	await frames(40)
	w.ammo["ironhorn"] = 5
	w.reload()
	await frames(200)
	check("after loading the sights stay down until the button is pressed again (%d rounds)" % w.ammo["ironhorn"], w.reloading <= 0.0 and w.ammo["ironhorn"] == 30 and w.aim < 0.05 and not w.want_aim)
	w.aim_key(true)
	w.aim_key(false)
	await frames(40)
	w.select("tern")
	await frames(60)
	check("the sights go down with a change of the weapon", w.aim < 0.05 and not w.want_aim)
	w.select("kelp_knife")
	w.aim_key(true)
	var held: bool = w.want_aim
	w.aim_key(false)
	check("the knife still wants the button held", held and not w.want_aim)
	# How far from the feet a grenade goes off, thrown level and with the right button.
	var flights: Array[float] = []
	for low: bool in [false, true]:
		w.refill(Weapons.ALL)
		w.select("squall")
		_open_line(scene.targets[0], 25.0)
		p.global_position = scene.targets[0].position - Vector3(24.0, -0.05, 0)
		scene.targets[0].position = Vector3(0, -30, 0)
		p.velocity = Vector3.ZERO
		p.heading = 90.0
		p.elevation = 0.0
		await frames(60)
		if low:
			w.want_aim = true
		else:
			w.trigger = true
		await frames(4)
		w.trigger = false
		w.want_aim = false
		var from: Vector3 = p.global_position
		var far: float = 0.0
		for i: int in 240:
			await physics_frame
			for g: Thrown in scene.blasts.in_the_air():
				if g.life < g.fuse:
					far = Vector2(g.global_position.x - from.x, g.global_position.z - from.z).length()
		flights.append(far)
	check("a grenade thrown level goes off %.1f m away, with the right button %.1f m" % flights, flights[0] > 16.0 and flights[0] < 18.5 and flights[1] > 3.0 and flights[1] < 7.5)
	# The body in ghost mode has in its hands what the player had.
	var hands: Array[String] = []
	var wanted: Array[String] = ["heron", "bulkhead", "tern", "kelp_knife"]
	w.refill(Weapons.ALL)
	for id: String in wanted:
		w.select(id)
		await frames(40)
		scene.haunt(Ghost.REAR)
		await frames(5)
		hands.append(scene.ghost.body.weapon_id if scene.ghost.body.gun.visible else "nothing")
		scene.haunt(Ghost.OFF)
		await frames(3)
	check("in ghost mode the body holds what the player held: %s" % ", ".join(hands), hands == wanted)
	await _bolt_and_scope()
	await _down_on_one_knee()
	await _arms_hang()
	await _as_terrorist()

## After a shot with the long rifle the eye leaves the scope, the hand works the bolt, and the scope comes back by itself for the next shot.
func _bolt_and_scope() -> void:
	var w: Weapons = scene.weapons
	scene.respawn()
	w.refill(Weapons.ALL)
	var gap: float = 60.0 / float(Items.weapon("heron")["rpm"])
	var seen: Dictionary = {}
	for what: String in ["waits", "takes the scope down", "changes the weapon"]:
		w.select("heron", true)
		w.ammo["heron"] = 5
		await frames(40)
		w.aim_key(true)
		await frames(40)
		var up: bool = w.scoped()
		w.trigger = true
		await frames(2)
		w.trigger = false
		var low: float = 1.0
		var bolt: float = 0.0
		var hidden: bool = false
		for i: int in 100:
			if i == 30 and what == "takes the scope down":
				w.aim_key(true)
			elif i == 30 and what == "changes the weapon":
				w.select("tern")
			await physics_frame
			if w.current == "heron":
				low = minf(low, w.aim)
				bolt = maxf(bolt, (w.parts_of("heron")["bolt"] as Node3D).position.length())
				hidden = hidden or (w._chambering > 0.45 and w._chambering < 0.95 and w.scoped())
			if w._since_shot < gap:
				seen[what + " in time"] = w.scoped()
		seen[what] = [up, low < 0.05, bolt > 0.05, not hidden, w.scoped()]
	check("after a shot the sniper leaves the scope, works the bolt in view, and is back before the next shot %s" % [seen["waits"]], seen["waits"] == [true, true, true, true, true] and seen["waits in time"])
	check("the scope stays down when it was taken down meanwhile, or the weapon changed", not seen["takes the scope down"][4] and not seen["changes the weapon"][4] and not w.want_aim)
	# No quicker and no slower than before.
	w.select("heron", true)
	w.ammo["heron"] = 5
	await frames(40)
	w.aim_key(true)
	await frames(40)
	var shots: Array[int] = []
	for i: int in 200:
		var before: int = w.shots
		w.trigger = i % 2 == 0
		await physics_frame
		if w.shots > before:
			shots.append(i)
	w.trigger = false
	check("from shot to shot it still takes %.2f s" % ((shots[1] - shots[0]) / 60.0), absf((shots[1] - shots[0]) / 60.0 - gap) < 0.06)
	w.ammo["heron"] = 5
	w.select("ironhorn")

## The boots and the knee pads go along with a bent leg, and the foot behind stands on its toes.
func _down_on_one_knee() -> void:
	var apart: int = 0
	var bare: Array[String] = []
	for id: String in People.ALL:
		for distant: bool in [false, true]:
			var model: Node = People.model(id, distant).instantiate()
			for m: Node in model.find_children("*char_*", "MeshInstance3D", true, false):
				var skin: Skin = (m as MeshInstance3D).skin
				var a: Array = (m as MeshInstance3D).mesh.surface_get_arrays(0)
				var toes: int = 0
				for i: int in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
					for k: int in 4:
						var bone: String = skin.get_bind_name(a[Mesh.ARRAY_BONES][i * 4 + k])
						var share: float = a[Mesh.ARRAY_WEIGHTS][i * 4 + k]
						apart += 1 if bone.begins_with("foot_") and share > 0.3 and a[Mesh.ARRAY_VERTEX][i].y > 0.17 else 0
						toes += 1 if bone.begins_with("ball_") and share > 0.5 else 0
				if toes < 20:
					bare.append(id)
			model.free()
	check("the shaft of every boot belongs to the leg, and its toes can bend (%d places wrong, %s)" % [apart, bare], apart == 0 and bare.is_empty())
	var t: PracticeTarget = scene.targets[0]
	_open_line(t, 10.0)
	t.fights = true
	scene.safe = 30.0   # he may shoot, and that is not what is asked here
	t.brain.reborn()
	var most: float = 0.0
	for i: int in 60:
		t.brain.crouched = true
		await physics_frame
	for s: String in ["_l", "_r"]:
		var line: Array[Vector3] = []
		for n: String in ["calf", "foot", "ball"]:
			line.append(t.skeleton.get_bone_global_pose(t.skeleton.find_bone(n + s)).origin)
		most = maxf(most, 90.0 - rad_to_deg((line[0] - line[1]).angle_to(line[2] - line[1])))
	check("down on one knee (%.2f m lower) no ankle bends more than %.0f degrees" % [t.sink, most], t.sink > 0.40 and most < 45.0)
	t.brain.crouched = false
	t.fights = false
	t.position = Vector3(0, -30, 0)

## With empty hands both shoulders are level and both sleeves alike, on every character.
func _arms_hang() -> void:
	var worst: Array[float] = [0.0, 0.0]
	for id: String in People.ALL:
		var w: PerfWalker = PerfWalker.new()
		root.add_child(w)
		w.setup(People.model(id), PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, 0, 2)]), 0.0, 1.0, People.ALL[id]["folder"])
		w.stride(Vector3.ZERO, 0.1)
		for i: int in 4:
			await process_frame
			Hold.take(w.skeleton, Hold.NOTHING)
		var m: MeshInstance3D = w.skeleton.find_children("char_*", "MeshInstance3D", true, false)[0]
		var a: Array = m.mesh.surface_get_arrays(0)
		var moved: Array[Transform3D] = []
		for b: int in m.skin.get_bind_count():
			moved.append(w.skeleton.get_bone_global_pose(w.skeleton.find_bone(m.skin.get_bind_name(b))) * m.skin.get_bind_pose(b))
		var edge: Dictionary = {}
		var top: Array[float] = [0.0, 0.0]
		for i: int in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			if roundi(a[Mesh.ARRAY_TEX_UV2][i].x * 32.0 - 0.5) != 1:
				continue   # only the uniform
			var at: Vector3 = Vector3.ZERO
			for k: int in 4:
				at += moved[a[Mesh.ARRAY_BONES][i * 4 + k]] * (a[Mesh.ARRAY_VERTEX][i] as Vector3) * float(a[Mesh.ARRAY_WEIGHTS][i * 4 + k])
			var side: int = 0 if at.x > 0.0 else 1
			if absf(absf(at.x) - 0.19) < 0.03:
				top[side] = maxf(top[side], at.y)
			for row: int in 12:
				if absf(at.y - 1.34 + 0.03 * row) < 0.022:
					edge[[side, row]] = maxf(edge.get([side, row], 0.0), absf(at.x))
		for row: int in 12:
			worst[0] = maxf(worst[0], absf(edge[[0, row]] - edge[[1, row]]) * 1000.0)
		worst[1] = maxf(worst[1], absf(top[0] - top[1]) * 1000.0)
		w.queue_free()
	check("with the arms down both sleeves are alike (%.0f mm apart at most) and the shoulders level (%.0f mm)" % worst, worst[0] < 22.0 and worst[1] < 10.0)

## The same training from the other side: team, friends, enemies, character, sleeves and the end of the map.
func _as_terrorist() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(Menu.FILE)
	var before: Variant = file.get_value("training", "side", 0)
	var seen: Array = []
	for plays: int in 2:
		file.set_value("training", "side", plays)
		file.save(Menu.FILE)
		var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
		root.add_child(s)
		await frames(5)
		s.player.remote = true
		s.start()
		await frames(30)
		var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(s.player.heading)) * Vector3.FORWARD
		var others: Array = [s.targets.filter(func(t: PracticeTarget) -> bool: return t.team == s.weapons.team).size(), s.targets.filter(func(t: PracticeTarget) -> bool: return t.team != s.weapons.team).size()]
		seen.append([s.weapons.team, People.ALL[People.mine]["team"], People.sleeves(People.mine).contains("ember"), others, signf(s.player.global_position.x), signf(ahead.x), s.player.is_on_floor(), s.score.people[s.me]["team"]])
		s.queue_free()
		await frames(5)
	file.set_value("training", "side", before)
	file.save(Menu.FILE)
	People.ready("reef")
	check("the menu puts the player among the Counter Terrorists or the Terrorists: %s" % str(seen), seen == [["reef", "reef", false, [4, 5], -1.0, 1.0, true, "reef"], ["ember", "ember", true, [4, 5], 1.0, -1.0, true, "ember"]])

## The reloads are liked as they are. Where both hands are in them is kept in reload_poses.json, and nothing may move them by accident. Whoever
## changes a reload on purpose runs the test once with KEEP_RELOADS=1 in the environment, and says so in the pull request.
func _loads_as_before() -> void:
	const FILE: String = "res://tests/reload_poses.json"
	var w: Weapons = scene.weapons
	var was: String = w.current
	var now: Dictionary = {}
	for id: String in ["ironhorn", "swiftlet", "bulkhead", "heron", "tern"]:
		w.ammo[id] = 2
		w.reserve[id] = 30
		w.select(id, true)
		w._swap = 0.0
		for n: int in 24:
			var t: float = (n + 0.5) / 24.0
			w.reloading = float(w.data["reload"]) * (1.0 - t)
			w._from_empty = false
			w._reload_time = 1.0
			w._first_shell = n < 8
			w._shell_left = 1 if n < 16 else 0
			w._shell_time = w.shell_step() * fmod(t * 3.0, 1.0)
			w._finish = 0.95 * (t * 3.0 - 2.0) if n >= 16 else 0.0
			w._place_view(1.0 / 60.0)
			var at: Array = []
			for hand: ViewHands.Pose in [w._left_now, w._right_now]:
				var palm: Vector3 = hand.at * Vector3(0.0, 0.0, 0.1)
				for v: float in [hand.at.origin.x, hand.at.origin.y, hand.at.origin.z, palm.x, palm.y, palm.z]:
					at.append(snappedf(v, 0.0001))
				for f: Quaternion in hand.fingers:
					at.append(snappedf(absf(f.w), 0.001))
			now["%s %d" % [id, n]] = at
	w.reloading = 0.0
	w._shell_left = 0
	w._finish = 0.0
	w.select(was, true)
	if OS.get_environment("KEEP_RELOADS") == "1":
		FileAccess.open(FILE, FileAccess.WRITE).store_string(JSON.stringify(now))
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var worst: float = 0.0
	var where: String = ""
	for key: String in now:
		for i: int in (now[key] as Array).size():
			var off: float = absf(float(now[key][i]) - float(kept[key][i]))
			if off > worst:
				worst = off
				where = key
	check("the hands load all five guns as they did before (%d moments, %.1f mm off at most %s)" % [now.size(), worst * 1000.0, where], kept.size() == now.size() and worst < 0.003)

## Through the eyes of a bot one sees what the player sees of his own hands: the same gun in the same place, also at the bolt and while it is loaded.
func _his_hands() -> void:
	var p: Player = scene.player
	var g: Ghost = scene.ghost
	scene.haunt(Ghost.EYES)
	var t: PracticeTarget = g.host().body
	var b: Bot = g.host()
	var fought: bool = t.fights
	t.frozen = true
	t.fights = false
	b.recoil = Vector2.ZERO
	var w: Weapons = scene.weapons
	var was: String = w.current
	var worst: float = 0.0
	var turned: float = 0.0
	var wrong: Array[String] = []
	for id: String in ["ironhorn", "swiftlet", "bulkhead", "heron", "tern", "kelp_knife"]:
		for doing: String in ["holds", "aims", "loads", "bolt"]:
			if id == "kelp_knife" and doing != "holds" or doing == "bolt" and id not in ["heron", "bulkhead"]:
				continue
			t.weapon_id = id
			t.arms.take(id)
			b.data = Items.weapon(id)
			b.rounds = 2
			b._load_time = float(b.data.get("reload", 1.0)) if id != "bulkhead" else 0.0
			w.ammo[id] = 2
			w.reserve[id] = 30
			w.select(id, true)
			if id == "bulkhead":
				t.arms.shells = 3
				b._load_time = w.shell_step() * 3 + 0.95
			g.hands.belong_to(b)
			for i: int in 70:
				b._loading = b._load_time * 0.45 if doing == "loads" else 0.0
				t.arms.loading = 0.55 if doing == "loads" else -1.0
				t.arms.bolting = 0.50 if doing == "bolt" else -1.0
				t.arms.want_aim = doing == "aims"
				t.arms.scoped = true
				g.hands.follow(1.0 / 60.0, Basis.IDENTITY)
				# The player's own, held at the same moment.
				w._swap = 0.0
				w.reloading = b._loading
				w._reload_time = b._load_time - b._loading
				w._shell_left = g.hands._shell_left
				w._shell_time = g.hands._shell_time
				w._finish = g.hands._finish
				w._first_shell = g.hands._first_shell
				w._from_empty = false
				w._chambering = 0.50 if doing == "bolt" else 9.0
				w._since_shot = 9.0
				w.aim = 1.0 if doing == "aims" else 0.0
				w._clock = g.hands._clock
				p.velocity = Vector3.ZERO
				p.stride_phase = g.hands.player.stride_phase
				p.turn_rate = Vector2.ZERO
				g.hands.player.turn_rate = Vector2.ZERO
				w._place_view(1.0 / 60.0)
			var his: Transform3D = (g.hands._views[id] as Node3D).transform
			var mine: Transform3D = (w._views[id] as Node3D).transform
			var apart: float = his.origin.distance_to(mine.origin)
			for side: Array in [[g.hands._right_now, w._right_now], [g.hands._left_now, w._left_now]]:
				apart = maxf(apart, (side[0] as ViewHands.Pose).at.origin.distance_to((side[1] as ViewHands.Pose).at.origin))
			if apart > 0.004 or g.hands.current != id:
				wrong.append("%s %s %.1f cm" % [id, doing, apart * 100.0])
			worst = maxf(worst, apart)
			turned = maxf(turned, his.basis.get_rotation_quaternion().angle_to(mine.basis.get_rotation_quaternion()))
	t.arms.loading = -1.0
	t.arms.bolting = -1.0
	b._loading = 0.0
	check("a bot sees his gun and his hands where the player sees them: %.1f mm and %.1f degrees apart at most %s" % [worst * 1000.0, rad_to_deg(turned), wrong], wrong.is_empty() and rad_to_deg(turned) < 0.6)
	await frames(2)
	check("his own body is out of the way, and his hands are not", not t.body.visible and g.hands.visible and g.is_in(t) and scene.hud.his == g.hands)
	g.hands.belong_to(b)
	b.recoil = Vector2.ZERO
	b.fired += 1
	g.hands.follow(1.0 / 60.0, Basis.IDENTITY)
	check("his shot kicks in his own hands", g.hands._kick > 0.5 or not g.hands.is_gun())
	g.other(1)
	await frames(2)
	check("somebody else's eyes: the first one is whole again", t.body.visible and not g.host().body.body.visible)
	var last: PracticeTarget = g.host().body
	scene.haunt(Ghost.OFF)
	await frames(2)
	check("back in his own eyes the player sees everybody, and only his own hands", last.body.visible and not g.hands.visible and w.visible and scene.hud.his == null)
	t.fights = fought
	t.frozen = false
	t.hold(b.main)
	b.reborn()
	w.select(was, true)

## The trial version: ghost mode, all characters, and people who walk round the player.
func _trial() -> void:
	var p: Player = scene.player
	var g: Ghost = scene.ghost
	p.global_position = Vector3(-17.0, 0.1, -4.6)
	p.heading = 88.0
	p.elevation = -5.0
	scene.haunt(Ghost.REAR)
	await frames(30)
	var back: Vector3 = scene.camera.global_position - p.global_position
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(p.heading)) * Vector3.FORWARD
	check("the ghost camera stands %.1f m behind the player, who can be seen" % -back.dot(ahead), back.dot(ahead) < -0.6 and g.body.visible and not scene.weapons.visible)
	var before: float = scene.health
	scene.hurt_player(60.0)
	check("a ghost cannot be hurt", scene.health == before)
	scene.haunt(Ghost.FREE)
	g._speed = Vector3(0, 6, 0)
	await frames(20)
	check("the free camera leaves the body behind", scene.camera.global_position.distance_to(p.global_position) > 2.0 and g.body.global_position.distance_to(p.global_position) < 0.05)
	scene.haunt(Ghost.EYES)
	g.other(1)
	await frames(30)
	var host: PracticeTarget = g.host().body
	var eye: Vector3 = host.skeleton.to_global(host.skeleton.get_bone_global_pose(host.skeleton.find_bone("eye_r")).origin)
	check("the ghost looks through the eyes of %s (%.2f m from them), who says: %s" % [host.nickname, eye.distance_to(scene.camera.global_position), g.host().plan_words()], eye.distance_to(scene.camera.global_position) < 0.2 and (-scene.camera.global_basis.z).dot(host.brain.gaze_way()) > 0.9 and scene.hud.host == g.host() and not g.host().plan_words().is_empty())
	scene.haunt(Ghost.EYES + 1)
	await frames(3)
	check("after that the player looks through their own eyes again", g.state == Ghost.OFF and scene.weapons.visible and not g.body.visible and scene.camera.global_position.distance_to(p.global_position + Vector3.UP * p.eye) < 0.1)
	var seen: Dictionary = {}
	for t: PracticeTarget in scene.targets:
		seen[t.character] = true
	check("training shows all %d characters" % seen.size(), seen.size() == People.open().size() and seen.size() >= 4)
	await _his_hands()
	_loads_as_before()
	await _ghost_rules()
	# Somebody walks towards the player, who does not move.
	var walker: PracticeTarget = scene.targets[2]
	for t: PracticeTarget in scene.targets:
		t.frozen = t != walker
		if t != walker:
			t.position = Vector3(0, -30, 0)
	walker._stand_up()
	var passed: int = 0
	var turned: int = 0
	var closest: float = 9.0
	var places: int = 0
	for lane: String in scene.map.paths:
		var line: PackedVector3Array = scene.map.paths[lane]
		walker.route = line
		for part: float in [0.25, 0.45, 0.65]:
			var at: float = floorf(line.size() * part)
			walker.going = 1.0
			walker.progress = at - 5.0
			walker.position = walker.point_at(walker.progress)
			walker.aside = Vector3.ZERO
			walker._stuck = 0.0
			p.global_position = walker.point_at(at) + Vector3.UP * 0.05
			p.velocity = Vector3.ZERO
			places += 1
			for i: int in 420:
				await process_frame
				closest = minf(closest, Vector2(walker.position.x - p.position.x, walker.position.z - p.position.z).length())
				if walker.progress > at + 1.5:
					passed += 1
					break
				if walker.going < 0.0 and walker.progress < at - 2.5:
					turned += 1
					break
				if i == 419:
					print("  stuck in ", lane, " at ", at, " walker ", walker.position, " player ", p.position, " going ", walker.going, " round ", walker._round, " stuck ", walker._stuck, " aside ", walker.aside, " progress ", walker.progress)
	check("a walker finds a way round the player: %d passed, %d turned back, of %d; never closer than %.2f m" % [passed, turned, places, closest], passed + turned == places and passed >= places / 2 and closest > 0.6)
	walker.frozen = true
	walker.position = Vector3(0, -30, 0)
	await scene.check.run(0.1)
	check("the graphics check measures %d things and puts everything back" % scene.check.results.size(), scene.check.results.size() == GraphicsCheck.STEPS.size() and scene.map.visible and is_equal_approx(scene.weapons.scale.x, Weapons.VIEW_SCALE) and scene.weapons.arms_drawn and scene.weapons.gun_drawn and p.remote)
	scene.menu.visible = false
	await _looking_over()
	# The menu.
	scene.menu.ask_to_leave()
	check("leaving asks first", scene.menu._leave.visible)
	scene.menu._leave.visible = false
	scene.menu.limit = 30
	scene.menu._store()
	check("the frame limit is kept and used", Engine.max_fps == 30)
	scene.menu.limit = 0
	scene.menu._store()

## In training ghost mode is open in the real game too. In a real mode one only looks through the eyes of mates, without plans and marks.
func _ghost_rules() -> void:
	var p: Player = scene.player
	var g: Ghost = scene.ghost
	Trial.forced = 0
	var states: Array[int] = []
	for to: int in [Ghost.REAR, Ghost.FREE, Ghost.EYES]:
		scene.haunt(to)
		await frames(3)
		states.append(g.state)
	check("training in the real game has ghost mode too, with the plans of both sides %s" % [states], People.open().size() == 4 and states == [Ghost.REAR, Ghost.FREE, Ghost.EYES] and g.fighters.size() == scene.targets.size() and scene.hud.minds)
	# Whoever looks through the eyes of an enemy reads the names of that enemy's mates, and of nobody else.
	for side: bool in [true, false]:
		while (g.host().body.team == scene.weapons.team) != side:
			g.other(1)
		await frames(3)
		var named: Array = scene.targets.filter(func(t: PracticeTarget) -> bool: return scene.hud.is_named(t))
		check("through the eyes of %s only his %d mates have a name" % [g.host().body.nickname, named.size()], named.size() > 2 and named.all(func(t: PracticeTarget) -> bool: return t.team == g.host().body.team and t != g.host().body))
	# And when he comes back to himself, his feet obey. With the real key, not with a command of the test.
	for way: Array in [[Ghost.REAR], [Ghost.FREE], [Ghost.EYES], [Ghost.REAR, Ghost.FREE, Ghost.EYES]]:
		for to: int in way:
			scene.haunt(to)
			await frames(5)
		scene.haunt(Ghost.OFF)
		_open_line(scene.targets[0], 20.0)
		scene.targets[0].position = Vector3(0, -30, 0)
		p.velocity = Vector3.ZERO
		p.heading = 90.0
		await frames(5)
		var from: Vector3 = p.global_position
		p.remote = false
		scene._capture_wait = 99.0
		_press(KEY_W, true)
		await frames(30)
		_press(KEY_W, false)
		await frames(8)
		p.remote = true
		check("after ghost mode %s the player walks again (%.1f m in half a second)" % [way, p.global_position.distance_to(from)], g.state == Ghost.OFF and p.enabled and p.global_position.distance_to(from) > 1.5)
	var real: RealMode = RealMode.new(scene)
	var training: MatchRules = scene.rules
	scene.rules = real
	scene.haunt(Ghost.REAR)
	check("in a real mode nobody leaves his body while he lives", g.state == Ghost.OFF)
	real.down = true
	scene.haunt(Ghost.REAR)
	await frames(5)
	check("and who is down only looks through the eyes of mates, without plans and marks", g.state == Ghost.EYES and not scene.hud.minds and g.fighters.size() > 2 and g.fighters.all(func(b: Bot) -> bool: return b.body.team == scene.weapons.team))
	scene.haunt(Ghost.OFF)
	scene.rules = training
	await frames(3)
	check("back in training everything shows again", scene.hud.minds)
	Trial.forced = -1

class RealMode extends MatchRules:
	var down: bool = false
	func _init(practice: Practice) -> void:
		super(practice)
		training = false
	func may_haunt() -> bool:
		return down

func _press(key: Key, down: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

## Names of friends, the sign of their weapon, the name in the crosshair, the small map, where a life begins, the key for the C4, and rounds
## that go on through a mate.
func _readable() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var hud: Hud = scene.hud
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.fights = false
		t.position = Vector3(0, 400.0 + t.number * 4.0, 0)
		t.fresh = 0.0
	scene.respawn()
	w.refill(Weapons.ALL)
	var foe: PracticeTarget = null
	var friend: PracticeTarget = null
	for t: PracticeTarget in scene.targets:
		if t.team == w.team:
			friend = t
		else:
			foe = t
	for t: PracticeTarget in [foe, friend]:
		if t.down >= 0.0:
			t._stand_up()
		t.safe = 0.0
	# The sign of the weapon: main weapons only, three seconds.
	var signs: Array[String] = []
	for id: String in ["ironhorn", "swiftlet", "bulkhead", "heron", "tern", "kelp_knife", ""]:
		signs.append(Hud.badge_of(id))
	check("each kind of main weapon has its sign, a pistol and a knife have none %s" % str(signs), signs == ["class_rifle", "class_smg", "class_shotgun", "class_sniper", "", "", ""])
	friend.spare()
	var shown: float = friend.fresh
	await frames(200)
	check("the sign stays %.0f seconds after a friend has come back" % shown, shown == 3.0 and friend.fresh == 0.0)
	friend.safe = 0.0
	scene.respawn()
	check("when the player comes back the signs of all friends show", scene.targets.all(func(t: PracticeTarget) -> bool: return t.fresh > 2.9))
	# Whom the crosshair is on.
	var names: Array[String] = []
	hud.visible = true
	for who: PracticeTarget in [foe, friend]:
		_open_line(who, 14.0)
		await _aim_at(who)
		names.append(hud._named.nickname if hud._named_left > 0.0 else "")
		if who == foe:
			check("an enemy the player sees himself is on the small map", foe.seen > 0.0)
		who.position = Vector3(0, 400.0 + who.number * 4.0, 0)
	check("the name of whoever is in the crosshair shows: %s" % str(names), names == [foe.nickname, friend.nickname])
	_open_line(foe, 14.0)
	await _aim_at(foe)
	scene.effects.smoke_cloud(foe.position.lerp(p.global_position, 0.5) + Vector3.UP * 0.2, 5.0, 14.0)
	await frames(150)
	foe.seen = 0.0
	await frames(40)
	var thick: float = scene.effects.smoke_between(scene.camera.global_position, foe.global_position + Vector3.UP * 1.4)
	check("not through smoke, and the small map does not show him either (smoke %.2f, seen %.1f)" % [thick, foe.seen], hud.aimed_person() == null and foe.seen == 0.0)
	for c: Dictionary in scene.effects._clouds:
		c["age"] = -1.0
	foe.position = Vector3(26.0, 0.0, 0.0)
	p.global_position = Vector3(-26.0, 0.1, 0.0)
	await _aim_at(foe)
	check("and not through a wall", hud.aimed_person() == null)
	foe.seen = 0.0
	scene.ears.bot_fired(foe, foe.position + Vector3.UP * 1.4)
	check("a shot puts an enemy on the small map", foe.seen >= 1.5)
	foe.position = Vector3(0, 64.0, 0)
	# The crosshair of the player's own choice is kept.
	Crosshair.shape = 4
	Crosshair.colour = 2
	Crosshair.length = 1.4
	Crosshair.keep()
	Crosshair.shape = 0
	Crosshair._ready = false
	Crosshair.fetch()
	check("the crosshair is kept for the next time", Crosshair.shape == 4 and Crosshair.colour == 2 and is_equal_approx(Crosshair.length, 1.4))
	Crosshair.reset()
	# A round goes on through a mate, with its power, and does not hurt him.
	for id: String in ["ironhorn", "tern"]:
		_open_line(foe, 14.0)
		friend.position = foe.position - Vector3(6.0, 0, 0)
		foe.health = 100.0
		friend.health = 100.0
		foe.has_helmet = false
		w.select(id)
		await frames(60)
		await _aim_at(foe)
		w.trigger = true
		await frames(2)
		w.trigger = false
		await frames(6)
		check("a round of the %s goes on through a friend: enemy at %.0f, friend at %.0f" % [Items.weapon(id)["name"], foe.health, friend.health], foe.health < 100.0 and friend.health == 100.0)
		if foe.down >= 0.0:
			foe._stand_up()
			foe.safe = 0.0
	foe.position = Vector3(0, 64.0, 0)
	friend.position = Vector3(0, 70.0, 0)
	# Where a life begins.
	var began: Array[Vector3] = []
	for i: int in 24:
		scene.respawn()
		began.append(p.global_position)
	var inside: bool = began.all(func(v: Vector3) -> bool: return absf(v.x) > 23.4 and signf(v.x) == -BotSquad.end_of(w.team) and v.z > -5.4 and v.z < 3.8)
	var apart: float = 0.0
	for v: Vector3 in began:
		apart = maxf(apart, v.distance_to(began[0]))
	check("24 lives of the player all begin in the own base, up to %.1f m from each other" % apart, inside and apart > 4.0)
	for team: String in ["reef", "ember"]:
		check("the base of %s has %d places to begin" % [team, scene.squad.places_at_home(team).size()], scene.squad.places_at_home(team).size() >= 20)
	await _plant_with_key()

func _aim_at(who: PracticeTarget) -> void:
	await frames(3)
	var to: Vector3 = who.global_position + Vector3.UP * 1.25 - scene.camera.global_position
	scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
	scene.player.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	await frames(20)

## The key for taking things also sets the C4: whichever the crosshair is on.
func _plant_with_key() -> void:
	var w: Weapons = scene.weapons
	scene.respawn()
	if scene.drops.charge:
		scene.drops.charge.queue_free()
		scene.drops.charge = null
	if scene.drops.loose:
		scene.drops.loose.queue_free()
		scene.drops.loose = null
	w.refill(Weapons.ALL)
	w.select("ironhorn")
	await frames(50)
	check("away from the sites nothing is offered", not scene.drops.can_plant() and not scene.hud.offer.contains("Plant"))
	scene.player.global_position = scene.squad.nav.place(scene.squad.nav.nearest(_site("A"))) + Vector3.UP * 0.1
	scene.player.elevation = -10.0
	await frames(20)
	check("on a site the screen says %s" % scene.hud.offer, scene.hud.offer == "[E]   Plant Bomb")
	_key(true)
	await frames(70)
	var working: bool = w.current == "c4" and w.plant_progress() > 0.0
	_key(false)
	await frames(50)
	check("holding E brings the C4 out and sets it; letting go brings the gun back", working and w.current == "ironhorn" and scene.drops.charge == null)
	# A gun on the ground, with the crosshair on it.
	var away: Vector3 = -scene.camera.global_basis.z * Vector3(1, 0, 1)
	scene.drops.put_down("swiftlet", 20, 60, Transform3D(Basis.IDENTITY, scene.player.global_position + away.normalized() * 1.1 + Vector3.UP * 0.3), Vector3.ZERO)
	await frames(60)
	await _look_at_floor(scene.drops.guns[-1].global_position)
	check("with the crosshair on a gun it says %s" % scene.hud.offer, scene.hud.offer.begins_with("[E]") and scene.hud.offer.contains("MP5"))
	scene.player.elevation = 10.0
	await frames(10)
	check("and looking away from it, the C4 again", scene.hud.offer == "[E]   Plant Bomb")
	_key(true)
	await frames(int(float(Items.weapon("c4")["plant"]) * 60.0) + 60)
	_key(false)
	await frames(30)
	check("held to the end, the C4 is set", scene.drops.charge != null)
	scene.respawn()

func _site(name: String) -> Vector3:
	var c: Vector2 = (SpiceDepot.SITES[name] as Rect2).get_center()
	return Vector3(c.x, 0.0, c.y)

func _key(down: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = down
	var was: bool = scene.playing
	scene.playing = true
	scene.player.remote = false
	scene._unhandled_input(e)
	scene.player.remote = true
	scene.playing = was
