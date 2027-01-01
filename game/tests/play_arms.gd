extends "res://tests/play_people.gd"
## Tests of everything the player can hold: guns, knife, grenades and the C4. Run by play_test.gd.

func _shooting() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var line: PackedVector3Array = scene.map.paths["pier"]
	for t: PracticeTarget in scene.targets:
		t.position = Vector3(0, -30, 0)
	var t: PracticeTarget = scene.targets[0]
	for d: Array in [[25.0, "ironhorn"], [38.0, "ironhorn"], [25.0, "swiftlet"], [10.0, "tern"], [38.0, "heron"]]:
		_open_line(t, d[0])
		p.velocity = Vector3.ZERO
		w.select(d[1])
		w.want_aim = d[1] == "heron"
		await frames(80)
		w.hits = 0
		w.shots = 0
		for i: int in 12:
			t.health = 100000.0
			w.ammo[w.current] = 5
			p.heading = rad_to_deg(atan2(t.position.x - p.global_position.x, -(t.position.z - p.global_position.z)))
			p.elevation = rad_to_deg(atan2(1.25 - p.eye, d[0]))
			w.trigger = true
			await frames(2)
			w.trigger = false
			await frames(100)
		var need: int = 11 if d[1] in ["swiftlet"] else 12
		check("%s, standing at %d m, crosshair on target: %d of %d hit" % [d[1], d[0], w.hits, w.shots], w.shots == 12 and w.hits >= need)
	w.want_aim = false
	w.select("ironhorn")
	_open_line(t, 25.0)
	await frames(60)
	t.health = 100.0
	# A full magazine and the crosshair on the chest: this checks a kill, not the end of the last test.
	w.ammo["ironhorn"] = int(w.data["magazine"])
	p.heading = rad_to_deg(atan2(t.position.x - p.global_position.x, -(t.position.z - p.global_position.z)))
	p.elevation = rad_to_deg(atan2(1.15 - p.eye, 25.0))
	w.trigger = true
	var ticks: int = 0
	scene.sounds._last.erase("own_hit")
	while t.down < 0.0 and ticks < 120:
		await physics_frame
		ticks += 1
	w.trigger = false
	await frames(8)
	check("the shooter hears his rounds go into the body", scene.sounds._last.has("own_hit"))
	check("a standing burst takes the target down (%.2f s)" % (ticks / 60.0), t.down >= 0.0)
	check("recoil lifted the aim while firing", w.recoil.y > 0.2)
	await frames(90)
	check("the aim settles after firing", w.recoil.length() < 0.05)
	var before: int = w.ammo["ironhorn"]
	w.reload()
	await frames(int(float(w.data["reload"]) * 60.0) + 10)
	check("reload fills the magazine", before < int(w.data["magazine"]) and w.ammo["ironhorn"] == int(w.data["magazine"]))
	await _bodies(t)
	await _handling(w)
	await _steps(p, t)
	w.select("ironhorn")
	await frames(40)
	t.health = 100.0
	t.position = Vector3(-3.0, 0, -9.6)
	p.global_position = Vector3(-3.0, 0.05, -5.5)
	p.heading = 0.0
	p.elevation = -4.0
	w.hits = 0
	await frames(20)
	w.trigger = true
	await frames(40)
	w.trigger = false
	check("walls stop bullets", w.hits == 0)

## Where a wrist is, as the player sees it.
func _hand(w: Weapons, side: String) -> Vector3:
	var s: Skeleton3D = w.hands.skeleton
	return ViewHands.HALF * s.get_bone_global_pose(s.find_bone("hand_" + side)).origin

## No part of a weapon may stay behind, whatever it is interrupted by.
func _parts_stay(w: Weapons) -> void:
	w.refill(Weapons.ALL)
	var worst: float = 0.0
	for id: String in Weapons.ALL.slice(0, 5):
		for wait: int in [4, 14, 26, 40]:
			w.select(id)
			await frames(45)
			var home: Dictionary = {}
			for part: String in w._parts[id]:
				home[part] = (w._parts[id][part] as Node3D).transform.origin - (w._parts[id]["body"] as Node3D).transform.origin
			w.trigger = true
			await frames(3)
			w.trigger = false
			await frames(wait)
			w.reload()
			await frames(wait)
			w.select("kelp_knife")
			await frames(30)
			w.select(id)
			await frames(45)
			for part: String in home:
				var now: Vector3 = (w._parts[id][part] as Node3D).transform.origin - (w._parts[id]["body"] as Node3D).transform.origin
				worst = maxf(worst, now.distance_to(home[part]))
			w.refill(Weapons.ALL)
	check("after a shot, a broken-off reload and a change of weapon every part is back in place (%.1f mm off)" % (worst * 1000.0), worst < 0.004)

func _handling(w: Weapons) -> void:
	var heard: Array[String] = []
	w.sound.connect(func(id: String, _db: float) -> void: heard.append(id))
	for id: String in Weapons.ALL.slice(0, 5):
		w.refill([id])
		w.select(id)
		await frames(40)
		w.ammo[id] = 1
		heard.clear()
		w.reload()
		var early: int = -1
		var moved: float = 0.0
		var rest: Vector3 = _hand(w, "l")
		var full: float = w.reloading
		var most: float = maxf(w.hands.bent["l"], w.hands.bent["r"])
		for i: int in 900:
			await physics_frame
			most = maxf(most, maxf(w.hands.bent["l"], w.hands.bent["r"]))
			moved = maxf(moved, _hand(w, "l").distance_to(rest))
			if i == 6:
				early = w.ammo[id]
			if w.reloading <= 0.0:
				break
		check("%s: no wrist of the player bends further than a wrist can, at rest and while reloading (%.0f degrees)" % [id, most], most < 40.0)
		var h: Dictionary = Weapons.HANDLING[id]
		var wanted: Array = ["shell", "pump"] if h["kind"] == "shells" else [h["out"], h["in"]]
		check("%s reload: the hand moves, the sounds follow, the magazine fills late (%.2f s)" % [id, full], moved > 0.05 and early == 1 and w.ammo[id] == int(w.data["magazine"]) and w.reserve[id] == int(w.data["reserve"]) - int(w.data["magazine"]) + 1 and wanted.all(func(s: String) -> bool: return heard.has(s)))
	w.select("bulkhead")
	await frames(40)
	w.ammo["bulkhead"] = 1
	w.reload()
	await frames(90)
	var had: int = w.ammo["bulkhead"]
	w.shots = 0
	w.trigger = true
	await frames(3)
	w.trigger = false
	check("the shotgun can fire before the tube is full", w.shots == 1 and had > 1)
	w.select("ironhorn")
	await frames(40)
	w.ammo["ironhorn"] = 1
	w.reserve["ironhorn"] = 20
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(int(float(w.data["reload"]) * 60.0) + 40)
	check("an empty weapon reloads by itself, and only with the rounds that are left", w.ammo["ironhorn"] == 20 and w.reserve["ironhorn"] == 0)
	w.ammo["ironhorn"] = 0
	await frames(60)
	check("with no rounds left nothing is reloaded", w.reloading <= 0.0 and w.ammo["ironhorn"] == 0)
	w.refill(["ironhorn"])
	await _parts_stay(w)
	w.refill(["ironhorn"])
	w.select("ironhorn")

func _fists_and_grenades() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var foe: PracticeTarget = scene.targets[0]
	var friend: PracticeTarget = scene.targets[6]
	for t: PracticeTarget in scene.targets:
		t.position = Vector3(0, -30, 0)
	_open_line(foe, 25.0)
	# Friends stop bullets but are never hurt.
	friend.position = foe.position
	foe.position = Vector3(0, -30, 0)
	friend.health = 100.0
	w.refill(Weapons.ALL)
	w.select("ironhorn")
	await frames(60)
	p.heading = 90.0
	p.elevation = rad_to_deg(atan2(1.25 - p.eye, 25.0))
	w.hits = 0
	w.trigger = true
	await frames(30)
	w.trigger = false
	check("shooting a friend does no harm", friend.health == 100.0 and w.hits == 0)
	friend.position = Vector3(0, -30, 0)
	# Helmets: some stop the first round and come off; a bare head never survives.
	var saved: int = 0
	var fell: int = 0
	var gone: bool = true
	var bare: bool = true
	w.select("tern")
	await frames(40)
	for i: int in 60:
		while foe.down >= 0.0:
			foe.down = 99.0
			await physics_frame
		_open_line(foe, 25.0)
		p.global_position = foe.position - Vector3(8.0, -0.05, 0)
		foe.health = 100.0
		foe.has_helmet = i % 3 != 0
		await frames(2)
		var helmeted: bool = foe.has_helmet
		var head: Vector3 = foe.skeleton.global_transform * (foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")) * Vector3(0, 0.085, 0))
		var to: Vector3 = head - p.global_position - Vector3.UP * p.eye
		w.recoil = Vector2.ZERO
		w.shown_recoil = Vector2.ZERO
		w.heat = 0.0
		w.ammo["tern"] = 12
		p.heading = rad_to_deg(atan2(to.x, -to.z))
		p.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		await frames(40)
		w.trigger = true
		await frames(2)
		w.trigger = false
		if helmeted:
			gone = gone and not foe.has_helmet
			if foe.down < 0.0:
				saved += 1
			else:
				fell += 1
		else:
			bare = bare and foe.down >= 0.0
		await frames(3)
	check("a pistol round to the head: helmets saved %d of %d, and always came off" % [saved, saved + fell], saved >= 10 and saved <= 30 and gone)
	check("a bare head hit is always the end", bare)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	# Knife
	_open_line(foe, 25.0)
	foe.has_helmet = false
	foe.health = 100.0
	foe.face(-PI / 2.0)
	p.global_position = foe.position - Vector3(1.3, -0.05, 0)
	p.heading = 90.0
	p.elevation = -8.0
	w.select("kelp_knife")
	await frames(40)
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(30)
	check("a cut from the front takes 25 (%d left)" % int(foe.health), foe.health == 75.0)
	foe.health = 100.0
	foe.face(PI / 2.0)
	w.trigger = true
	await frames(3)
	w.trigger = false
	await frames(30)
	check("a cut from behind takes 40 (%d left)" % int(foe.health), foe.health == 60.0)
	# Right button: a stab straight ahead, then a second of rest.
	foe.health = 100.0
	w.want_aim = true
	await frames(3)
	w.want_aim = false
	await frames(30)
	check("a stab from behind takes 100", foe.down >= 0.0)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	_open_line(foe, 25.0)
	foe.has_helmet = false
	foe.face(-PI / 2.0)
	foe.health = 100000.0
	p.global_position = foe.position - Vector3(1.3, -0.05, 0)
	await frames(60)
	var left: Array[float] = []
	var when: Array[int] = []
	w.want_aim = true
	for i: int in 140:
		await physics_frame
		if left.is_empty() or foe.health < left[-1]:
			left.append(foe.health)
			when.append(i)
	w.want_aim = false
	check("a stab from the front does %d damage, and the next one comes %.2f s later" % [int(left[0] - left[1]), (when[2] - when[1]) / 60.0], left[0] - left[1] == 75.0 and absi(when[2] - when[1] - 60) <= 2)
	w.trigger = true
	await frames(30)
	var early: float = foe.health
	w.trigger = false
	check("no cut either while the arm rests", early == left[-1])
	await frames(70)
	# At the head: the steel takes everything, a bare head never survives. A cut leaves a scratch, a stab knocks the helmet off.
	var shells: Array[int] = [0, 0]
	var kills: Array[int] = [0, 0]
	var dents: Array[float] = []
	for open: int in 2:
		for n: int in 6:
			_open_line(foe, 25.0)
			foe.face(-PI / 2.0)
			foe.health = 100.0
			foe.has_helmet = open == 0
			p.global_position = foe.position - Vector3(1.1, -0.05, 0)
			p.heading = 90.0
			await frames(70)
			var skull: Vector3 = foe.skeleton.global_transform * (foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")) * Vector3(0, 0.085, 0))
			var to: Vector3 = skull - scene.camera.global_position
			p.elevation = rad_to_deg(asin(to.normalized().y))
			p.heading = rad_to_deg(atan2(to.x, -to.z))
			w.want_aim = n % 2 == 1
			w.trigger = n % 2 == 0
			await frames(3)
			w.want_aim = false
			w.trigger = false
			await frames(30)
			if foe.down >= 0.0:
				kills[open] += 1
			elif open == 0:
				dents.append(100.0 - foe.health)
				if n % 2 == 0 and foe.has_helmet and foe._shell.count() > 0:
					shells[0] += 1
				elif n % 2 == 1 and not foe.has_helmet:
					shells[1] += 1
				foe._stand_up()
			while foe.down >= 0.0:
				foe.down = 99.0
				await physics_frame
	check("a blade to the head: %d of 6 die with a helmet on, %d of 6 without" % kills, kills[0] == 0 and kills[1] == 6)
	check("a helmet takes all the harm of a blade: %d of 3 cuts scratch it, %d of 3 stabs knock it off" % shells, dents.size() == 6 and dents.max() == 0.0 and shells[0] == 3 and shells[1] == 3)
	foe.has_helmet = false
	p.heading = 90.0
	# Two cuts on the same helmet: the first scratches it, the second takes it off, and health stays.
	_open_line(foe, 25.0)
	foe.face(-PI / 2.0)
	foe.health = 100.0
	foe.has_helmet = true
	foe.dents = 0
	p.global_position = foe.position - Vector3(1.1, -0.05, 0)
	p.heading = 90.0
	await frames(70)
	var state: Array[bool] = []
	for n: int in 2:
		var skull: Vector3 = foe.skeleton.global_transform * (foe.skeleton.get_bone_global_pose(foe.skeleton.find_bone("head")) * Vector3(0, 0.085, 0))
		var to: Vector3 = skull - scene.camera.global_position
		p.elevation = rad_to_deg(asin(to.normalized().y))
		p.heading = rad_to_deg(atan2(to.x, -to.z))
		w.trigger = true
		await frames(3)
		w.trigger = false
		await frames(70)
		state.append(foe.has_helmet)
	check("the first cut leaves the helmet on, the second takes it off, health stays %.0f" % foe.health, state == [true, false] and foe.health == 100.0)
	foe._stand_up()
	foe.has_helmet = false
	p.heading = 90.0
	await _lying(foe)
	await _in_a_row()
	await _blades_on_walls()
	await _off_a_body()
	# Grenade
	_open_line(foe, 25.0)
	foe.health = 100.0
	friend.position = foe.position + Vector3(0.5, 0, 0.9)
	friend.health = 100.0
	p.global_position = foe.position - Vector3(12.5, -0.05, 0)
	p.elevation = 2.0
	w.select("squall")
	await frames(40)
	w.trigger = true
	await frames(40)
	w.trigger = false
	await frames(10)
	check("the grenade has left the hand", scene.blasts.air.size() == 1 and int(w.ammo["squall"]) == 0)
	await frames(60)
	check("after the throw the last weapon comes back", w.current != "squall")
	var landed: float = 99.0
	for i: int in 200:
		if scene.blasts.air.is_empty():
			break
		landed = scene.blasts.air[0].global_position.distance_to(foe.position)
		await physics_frame
	check("the grenade flew %.1f m, landed %.1f m from the enemy, and hurt only the enemy" % [12.5, landed], landed < 5.0 and (foe.health < 100.0 or foe.down >= 0.0) and friend.health == 100.0)
	friend.position = Vector3(0, -30, 0)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	scene.effects.smoke_cloud(foe.position, 5.0, 14.0)
	await frames(180)
	check("smoke hides what is behind it", scene.effects.smoke_between(foe.position + Vector3(-9, 1.6, 0), foe.position + Vector3(9, 1.6, 0)) > 0.9 and scene.effects.smoke_between(foe.position + Vector3(-9, 1.6, 12), foe.position + Vector3(9, 1.6, 12)) < 0.1)

## A sniper round goes through the first one. The second takes 70 percent, the third nothing. Strong rifles go through all.
func _in_a_row() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	var row: Array[PracticeTarget] = [scene.targets[0], scene.targets[1], scene.targets[2]]
	_open_line(row[0], 26.0)
	var start: Vector3 = row[0].position
	for i: int in 3:
		row[i].position = start - Vector3(4.0 - 1.6 * i, 0, 0)
		row[i].face(0.0)
	p.global_position = start - Vector3(20.0, -0.05, 0)
	p.velocity = Vector3.ZERO
	w.select("heron")
	w.want_aim = true
	await frames(90)
	var lost: Array = []
	for strong: bool in [false, true]:
		for t: PracticeTarget in row:
			t.health = 100000.0
		var was: Dictionary = w.data
		if strong:
			w.data = w.data.duplicate()
			w.data["pierce"] = 1.0
			w.data["pierce_most"] = 9
		_look_at(row[0].position + Vector3.UP * 1.2)
		await frames(3)
		w.trigger = true
		await frames(2)
		w.trigger = false
		await frames(110)
		w.data = was
		lost.append(row.map(func(t: PracticeTarget) -> float: return snappedf(100000.0 - t.health, 0.1)))
	check("three in a row, basic sniper: %s; strong sniper: %s" % lost, lost[0][0] > 80.0 and absf(lost[0][1] / lost[0][0] - 0.7) < 0.02 and lost[0][2] == 0.0 and lost[1][2] > 80.0)
	check("a wound stays on the body", row[0]._skin.count() >= 1)
	# A friend jerks when hit, bleeds never.
	var friend: PracticeTarget = scene.targets[6]
	for t: PracticeTarget in row:
		t.position = Vector3(0, -30, 0)
	friend.position = start - Vector3(4.0, 0, 0)
	friend.health = 100.0
	var seen: Array[int] = [0, 0]
	var tap: Callable = func(_a: Vector3, _b: Vector3) -> void: seen[0] += 1
	var wound: Callable = func(_a: Vector3, _b: Vector3, _c: bool) -> void: seen[1] += 1
	w.tapped.connect(tap)
	w.wounded.connect(wound)
	_look_at(friend.position + Vector3.UP * 1.2)
	await frames(3)
	w.trigger = true
	await frames(2)
	w.trigger = false
	await frames(2)
	var jolt: float = friend._jolt
	w.tapped.disconnect(tap)
	w.wounded.disconnect(wound)
	check("a friend who is hit jerks (%.2f), without blood or harm" % jolt, jolt > 0.2 and seen[0] == 1 and seen[1] == 0 and friend.health == 100.0 and friend._skin.count() == 0)
	w.want_aim = false
	friend.position = Vector3(0, -30, 0)
	p.heading = 90.0
	p.elevation = 0.0
	await frames(30)

## A knife leaves scratches, never bullet holes, and sounds like what it hits.
func _blades_on_walls() -> void:
	var fx: Effects = scene.effects
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var found: Dictionary = {}
	for n: int in 4000:
		var from: Vector3 = Vector3(randf_range(-27, 27), 1.5, randf_range(-20, 22))
		var hit: Dictionary = space.intersect_ray(Ray.touch(from, from + Ballistics.direction(randf_range(0, 360), 0.0) * 5.0))
		if not hit.is_empty() and (hit["collider"] as Object).has_meta("kind"):
			found[scene.map.kind_of(hit)] = hit
	var wrong: Array[String] = []
	for kind: String in found:
		for stab: bool in [false, true]:
			if kind == "glass" and stab:
				continue
			fx.blade(found[kind], -(found[kind]["normal"] as Vector3), Vector3.RIGHT, stab)
			var cell: int = fx.last_cell
			if cell < 16 or (cell >= 20) != stab:
				wrong.append(kind)
	check("a blade scratches %s and never leaves a bullet hole" % ", ".join(found.keys()), wrong.is_empty() and found.size() >= 4)

## Grenades bounce off people and do not come to rest on top of them.
func _off_a_body() -> void:
	var friend: PracticeTarget = scene.targets[6]
	_open_line(friend, 12.0)
	await frames(3)
	var back: float = 0.0
	for drop: bool in [false, true]:
		var g: Thrown = Thrown.new()
		scene.add_child(g)
		var met: Array[int] = [0]
		g.met.connect(func(_who: PracticeTarget, _d: Vector3, _h: float) -> void: met[0] += 1)
		g.setup("fogbank", scene.weapons.item_look("fogbank"), friend.position + (Vector3(0, 3.5, 0.02) if drop else Vector3(-4.0, 1.4, 0)), Vector3(0, -1, 0) if drop else Vector3(13.0, 1.5, 0))
		g.fuse = 9.0
		for i: int in 200:
			await physics_frame
		var off: Vector3 = g.global_position - friend.position
		if not drop:
			back = off.x
		check("a grenade %s bounces off (%.1f m away, %.2f m high)" % ["dropped on a head" if drop else "thrown at a friend", Vector2(off.x, off.z).length(), off.y], met[0] >= 1 and off.y < 0.25 and (drop or back < 0.0))
		g.queue_free()
	friend.position = Vector3(0, -30, 0)

## Bullets and blades also reach what lies on the ground.
func _lying(foe: PracticeTarget) -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	_open_line(foe, 25.0)
	foe.health = 1.0
	p.global_position = foe.position - Vector3(5.0, -0.05, 0)
	foe.hurt(50.0, false, Vector3.RIGHT)
	await frames(170)
	var counted: int = w.hits
	var before: PackedVector3Array = foe._doll.at.duplicate()
	w.select("ironhorn")
	await frames(45)
	_look_at(foe._doll.at[Ragdoll.CHEST])
	await frames(2)
	var blood: Array[int] = [0]
	var count: Callable = func(_a: Vector3, _b: Vector3, _c: bool) -> void: blood[0] += 1
	w.wounded.connect(count)
	w.trigger = true
	await frames(2)
	w.trigger = false
	await frames(12)
	var jerk: float = 0.0
	for i: int in before.size():
		jerk = maxf(jerk, before[i].distance_to(foe._doll.at[i]))
	w.wounded.disconnect(count)
	check("a shot at a fallen body bleeds, moves it %.2f m and does not count as a hit" % jerk, blood[0] == 1 and jerk > 0.02 and jerk < 0.6 and w.hits == counted)
	while foe.down >= 0.0:
		foe.down = 99.0
		await physics_frame
	# The helmet that came off jumps away.
	_open_line(foe, 25.0)
	foe.has_helmet = true
	foe.lose_helmet(Vector3.RIGHT)
	p.global_position = foe.position - Vector3(5.0, -0.05, 0)
	await frames(150)
	var shell: MeshInstance3D = foe._loose[0]["node"]
	foe.position = Vector3(0, -30, 0)
	# A shot may just as well press it onto the floor. Of 42 shots each, the old and the new version of the bodies threw it 0 to 1.7 m far.
	var flew: Array[float] = []
	for i: int in 5:
		var lay: Vector3 = shell.global_transform * shell.get_aabb().get_center()
		_look_at(lay)
		await frames(20)
		w.trigger = true
		await frames(2)
		w.trigger = false
		await frames(70)
		flew.append((shell.global_transform * shell.get_aabb().get_center()).distance_to(lay))
	flew.sort()
	check("shots at a loose helmet kick it away, the best of five %.2f m" % flew[4], flew[4] > 0.25)

## G drops the gun. It lies there with its rounds until someone looks at it and presses E.
func _drop_and_take() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	for q: Pickup in scene.drops.guns.duplicate():
		q.age = 99.0
	for t: PracticeTarget in scene.targets:
		t.position = Vector3(0, -30, 0)
	w.equip(["ironhorn", "tern", "kelp_knife", "squall", "fogbank"] as Array[String])
	_open_line(scene.targets[0], 12.0)
	scene.targets[0].position = Vector3(0, -30, 0)
	p.velocity = Vector3.ZERO
	p.heading = 90.0
	p.elevation = 0.0
	await frames(40)
	w.ammo["ironhorn"] = 17
	w.reserve["ironhorn"] = 44
	check("the gun can be dropped", w.drop())
	check("the slot is empty and the next gun is in the hands", w.carried[0] == "" and w.current == "tern" and not w.has(""))
	await frames(110)
	check("it lies on the ground", scene.drops.guns.size() == 1 and scene.drops.guns[0].resting and w.carried[0] == "")
	var there: Vector3 = scene.drops.guns[0].global_position
	var look: Basis = scene.drops.guns[0]._model.global_basis
	check("it lies flat (%.2f m in front)" % there.distance_to(p.global_position), absf(look.x.y) > 0.99)
	p.global_position = there + Vector3(0, 0.05, 0)
	p.elevation = 0.0
	await frames(20)
	check("walking over it does not take it", w.carried[0] == "" and scene.drops.aimed == null and scene.hud.offer == "" and not scene.drops.take_aimed())
	p.global_position = there + Vector3(-1.2, 0.05, 0)
	await frames(3)
	_look_at(there)
	await frames(3)
	check("looking at it offers it (%s)" % scene.hud.offer, scene.drops.aimed != null and scene.hud.offer.begins_with("[E] ") and scene.hud.offer.contains("Pick up AKM"))
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_E
	key.keycode = KEY_E
	key.pressed = true
	var was: bool = scene.playing
	scene.playing = true
	p.remote = false
	scene._unhandled_input(key)
	p.remote = true
	scene.playing = was
	await frames(3)
	check("E takes it, with the same rounds", w.carried[0] == "ironhorn" and w.current == "ironhorn" and w.ammo["ironhorn"] == 17 and w.reserve["ironhorn"] == 44 and scene.drops.guns.is_empty())
	# From too far away there is no offer.
	scene.drops.put_down("swiftlet", 9, 30, Transform3D(Basis.IDENTITY, p.global_position + Vector3(1.2, 0.4, 0)), Vector3.ZERO)
	await frames(60)
	var place: Vector3 = p.global_position
	p.global_position = place - Vector3(3.0, 0, 0)
	await frames(3)
	_look_at(scene.drops.guns[0].global_position)
	await frames(3)
	check("from 4 m away nothing is offered", scene.drops.aimed == null)
	# With a gun in that slot the two change places.
	p.global_position = place
	await frames(3)
	_look_at(scene.drops.guns[0].global_position)
	await frames(3)
	check("with a gun in that slot the offer is a swap (%s)" % scene.hud.offer, scene.hud.offer.contains("Swap for MP5"))
	scene.drops.take_aimed()
	await frames(5)
	check("the swap puts the old gun down with its rounds", w.carried[0] == "swiftlet" and w.current == "swiftlet" and w.ammo["swiftlet"] == 9 and scene.drops.guns.size() == 1 and scene.drops.guns[0].id == "ironhorn" and scene.drops.guns[0].ammo == 17)
	p.elevation = 0.0
	p.heading = 90.0
	for id: String in ["kelp_knife", "squall", "fogbank"]:
		w.select(id)
		await frames(35)
		check("%s cannot be dropped" % id, not w.drop() and w.carried.has(id))
	w.select("tern")
	await frames(35)
	w.drop()
	w.select("swiftlet")
	await frames(35)
	w.drop()
	check("without guns the knife is in the hands", w.current == "kelp_knife")
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	check("a new life brings the chosen weapons back", w.carried[0] == Loadout.chosen["main"] and w.carried[1] == Loadout.chosen["second"])

## The C4: only on the two sites, only while the button is held, and only one of it.
func _charge() -> void:
	var w: Weapons = scene.weapons
	for t: PracticeTarget in scene.targets:
		scene._let_fight(t, false)
	if scene.drops.loose:   # it still lies where the player went down in an earlier test
		scene.drops.charge_back()
	scene.respawn()
	await frames(10)
	check("the C4 is the sixth thing in training", w.carried.size() == 6 and w.carried[5] == "c4" and w.has("c4"))
	scene._swap("c4")
	await frames(45)
	w.trigger = true
	await frames(30)
	check("away from the sites nothing happens, and a word says where to go", w._plant == 0.0 and scene.drops.charge == null and scene.hud._word.contains("site A or B"))
	w.trigger = false
	for site: String in SpiceDepot.SITES:
		var c: Vector2 = (SpiceDepot.SITES[site] as Rect2).get_center()
		scene.player.position = Vector3(c.x, 0.1, c.y)
		scene.player.velocity = Vector3.ZERO
		scene.player.elevation = -30.0
		scene.player.move = Vector2.ZERO
		await frames(20)
		w.trigger = true
		await frames(90)
		var half: float = w.plant_progress()
		scene.player.move = Vector2(0, -1)
		var here: Vector3 = scene.player.position
		await frames(20)
		var kneels: bool = scene.player.eye < 1.3 and scene.player.position.distance_to(here) < 0.05
		w.trigger = false
		scene.player.move = Vector2.ZERO
		# The hands go back in one calm move: no turning round on the way, and nothing that jumps.
		var was: Vector3 = Vector3.ZERO
		var last: Vector3 = w._right_now.at.origin
		var turns: int = 0
		var most: float = 0.0
		for i: int in 60:
			await process_frame
			var step: Vector3 = w._right_now.at.origin - last
			last = w._right_now.at.origin
			most = maxf(most, step.length())
			if step.length() > 0.0006 and was.length() > 0.0006 and step.dot(was) < 0.0:
				turns += 1
			was = step
		check("the hand goes back without a tremor: it turns round %d times, and %.1f cm in one picture at most" % [turns, most * 100.0], turns == 0 and most < 0.03)
		check("site %s: half set (%.0f%%), kneeling on the spot, and letting go gives it up" % [site, half * 100.0], half > 0.3 and half < 0.7 and kneels and scene.drops.charge == null and w._plant == 0.0 and w.has("c4") and not scene.player.kneeling)
		w.trigger = true
		var time: float = 0.0
		var bent: float = 0.0
		var shown: Array[String] = []
		while scene.drops.charge == null and time < 6.0:
			time += 1.0 / 60.0
			await physics_frame
			await process_frame
			if w.current == "c4":   # not the rifle that comes up afterwards
				bent = maxf(bent, w.hands.bent["r"])
				if shown.is_empty() or shown[-1] != w._displayed:
					shown.append(w._displayed)
		w.trigger = false
		await frames(5)
		check("then it lies on the floor of site %s after %.1f s, and the bag is empty" % [site, time], scene.drops.charge != null and scene.drops.charge.site == site and absf(scene.drops.charge.global_position.y) < 0.12 and absf(time - float(Items.weapon("c4")["plant"])) < 0.2 and not w.has("c4") and w.current != "c4")
		var digits: RegEx = RegEx.create_from_string("^[0-9]{4}$")
		check("the display showed one more digit with every key %s, those of the code %s" % [shown, w.code], shown == ["----", w.code.left(1) + "---", w.code.left(2) + "--", w.code.left(3) + "-", w.code] and digits.search(w.code) != null)
		check("the wrist that types bends %.0f degrees at most" % bent, bent > 1.0 and bent < 25.0)
		await frames(200)
		check("nothing else happens: no countdown and no harm", scene.drops.charge != null and scene.health == 100.0)
		scene.respawn()
		check("a new life does not bring a second one", not w.has("c4"))
		# Walk up to it, look at it, take it back.
		scene.player.position = scene.drops.charge.global_position + Vector3(1.0, 0.1, 0.0)
		scene.player.heading = -90.0
		await frames(3)
		var to: Vector3 = scene.drops.charge.global_position - scene.camera.global_position
		scene.player.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
		scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
		await frames(5)
		var offered: bool = scene.hud.offer.contains("C4")
		check("E takes it back", offered and scene.drops.take_aimed() and scene.drops.charge == null and w.has("c4") and w.current == "c4")
		await frames(45)
	await _charge_dropped()
	scene.respawn()

## G drops the C4, it waits for ever, no bot wants it, E takes it, and it stays where its carrier goes down.
func _charge_dropped() -> void:
	var w: Weapons = scene.weapons
	scene.respawn()
	scene.player.position = Vector3(-17.0, 0.1, -4.6)
	scene.player.elevation = -20.0
	scene._swap("c4")
	await frames(45)
	var guns: int = scene.drops.guns.size()
	check("G drops the C4, and the gun comes up", w.drop() and not w.has("c4") and w.is_gun() and scene.drops.loose != null)
	await frames(120)
	var box: Pickup = scene.drops.loose
	check("it lies flat on the ground %.3f m high, and the small map shows where" % box.global_position.y, box.resting and box._model.global_basis.y.y > 0.999 and box.global_position.y > 0.02 and box.global_position.y < 0.12 and scene.hud.minimap.charge == box)
	check("it is not one of the guns that bots look for", scene.drops.guns_on_ground().size() == guns and not scene.drops.guns_on_ground().has(box))
	box.age = Pickup.KEEP * 3.0
	for i: int in Drops.ON_GROUND + 2:
		scene.drops.put_down("tern", 1, 1, Transform3D(Basis.IDENTITY, Vector3(-14.0, 0.5, -4.0)), Vector3.ZERO)
	await frames(30)
	check("it does not disappear with time, and not under many guns", is_instance_valid(box) and scene.drops.loose == box)
	for q: Pickup in scene.drops.guns.duplicate():
		scene.drops.guns.erase(q)
		q.queue_free()
	await _look_at_floor(box.global_position)
	var offered: bool = scene.hud.offer.contains("C4")
	check("E takes it, and it is in the hands", offered and scene.drops.take_aimed() and scene.drops.loose == null and w.current == "c4" and w.has("c4"))
	await frames(45)
	# Down with it in the bag.
	scene.player.position = Vector3(-17.0, 0.1, -4.6)
	scene._swap("ironhorn")
	await frames(30)
	scene.safe = 0.0
	scene.hurt_player(500.0)
	await frames(90)
	check("whoever goes down leaves it there", scene.drops.loose != null and scene.drops.loose.resting and scene.drops.loose.global_position.distance_to(Vector3(-17.0, 0.0, -4.6)) < 1.6)
	scene.respawn()
	await frames(5)
	check("and has none in the next life", not w.has("c4") and scene.drops.loose != null)
	# The sea gives it back.
	scene.drops.loose.global_position = Vector3(0.0, SpiceDepot.SEA + 0.2, 60.0)
	scene.drops.loose.resting = false
	scene.drops.loose.speed = Vector3(0, -3, 0)
	await frames(30)
	check("the sea gives it back", scene.drops.loose == null and w.has("c4") and scene.drops.charge == null)

func _look_at_floor(what: Vector3) -> void:
	scene.player.position = what * Vector3(1, 0, 1) + Vector3(1.0, 0.1, 0.0)
	await frames(3)
	var to: Vector3 = what - scene.camera.global_position
	scene.player.elevation = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
	await frames(5)

## Alt turns the weapon to both sides; anything else ends it.
func _looking_over() -> void:
	var w: Weapons = scene.weapons
	scene.menu.visible = false
	w.refill(Weapons.ALL)
	var bad: Array[String] = []
	for id: String in Weapons.ALL:
		w.carried[0] = id
		w.select(id, true)
		await frames(45)
		var home: Vector3 = w._views[id].transform.basis * Vector3.FORWARD
		w.inspect()
		var least: float = 0.0
		var most: float = 0.0
		for i: int in int(Weapons.INSPECT * 60.0) + 30:
			await physics_frame
			var now: Vector3 = w._views[id].transform.basis * Vector3.FORWARD
			var side: float = rad_to_deg(atan2(now.x, -now.z) - atan2(home.x, -home.z))
			least = minf(least, side)
			most = maxf(most, side)
		if least > -30.0 or most < 30.0 or w.inspecting >= 0.0 or (w._views[id].transform.basis * Vector3.FORWARD).distance_to(home) > 0.05:
			bad.append("%s %.0f %.0f" % [id, least, most])
	check("Alt shows both sides of all %d weapons, and they come back %s" % [Weapons.ALL.size(), bad], bad.is_empty())
	w.carried[0] = "ironhorn"
	w.select("ironhorn", true)
	await frames(45)
	var ended: Array[bool] = []
	for way: int in 3:
		w.inspect()
		await frames(40)
		var began: bool = w.inspecting > 0.4
		var before: int = w.shots
		if way == 0:
			w.trigger = true
		elif way == 1:
			w.want_aim = true
		else:
			w.reload()
		await frames(3)
		ended.append(began and w.inspecting < 0.0 and (way != 0 or w.shots > before))
		w.trigger = false
		w.want_aim = false
		await frames(60)
	check("shooting, aiming and reloading end the look at once %s" % [ended], ended == [true, true, true])
	w.inspect()
	check("no look while the magazine is out", w.inspecting < 0.0)
	await frames(200)
