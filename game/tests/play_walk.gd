extends "res://tests/test_base.gd"
## Tests of the map and of getting about on it. Run by play_test.gd.

## Crouching after the jump keeps the speed of the run. Only a jump out of a crouch is slow.
func _crouch_in_air() -> void:
	var p: Player = scene.player
	var line: PackedVector3Array = scene.map.paths["pier"]
	var speeds: Array[float] = []
	for low_first: bool in [false, true]:
		p.global_position = line[0] + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		var way: Vector3 = (line[1] - line[0]) * Vector3(1, 0, 1)
		p.heading = rad_to_deg(atan2(way.x, -way.z))
		p.want_crouch = low_first
		p.move = Vector2(0, -1)
		await frames(45)
		p.want_jump = true
		await frames(3)
		p.want_jump = false
		p.want_crouch = true
		await frames(18)
		speeds.append(Vector2(p.velocity.x, p.velocity.z).length())
		p.want_crouch = false
		p.move = Vector2.ZERO
		await frames(60)
	check("run, jump, crouch keeps %.1f m/s; crouch, then jump stays at %.1f m/s" % speeds, speeds[0] > Player.RUN * 0.85 and speeds[1] < Player.RUN * 0.6)

## Everybody has the same three speeds, and the weapon in the hands slows them all alike.
func _speeds() -> void:
	var p: Player = scene.player
	var got: Dictionary = {}
	for id: String in ["swiftlet", "ironhorn"]:
		scene.weapons.carried[0] = id
		scene.weapons.refill([id])
		scene.weapons.select(id, true)
		for way: Array in [["ahead", Vector2(0, -1), false, false], ["aside", Vector2(1, 0), false, false], ["back", Vector2(0, 1), false, false], ["quiet", Vector2(0, -1), true, false], ["crouched", Vector2(0, -1), false, true]]:
			p.global_position = Vector3(-26.0, 0.1, -4.0) if way[0] == "aside" else Vector3(-27.0, 0.1, -10.0 if way[0] == "back" else 6.0)
			p.velocity = Vector3.ZERO
			p.heading = 0.0
			p.want_walk = way[2]
			p.want_crouch = way[3]
			await frames(20)
			p.move = way[1]
			await frames(28)
			got[id + " " + way[0]] = Vector2(p.velocity.x, p.velocity.z).length()
			p.move = Vector2.ZERO
			p.want_walk = false
			p.want_crouch = false
			await frames(20)
	var rifle: float = Items.weapon("ironhorn")["move_speed"]
	var right: bool = true
	for id: String in ["swiftlet", "ironhorn"]:
		var by: float = 1.0 if id == "swiftlet" else rifle
		for what: Array in [["ahead", 4.8], ["aside", 4.8 * 0.9], ["back", 4.8], ["quiet", 2.4], ["crouched", 2.0]]:
			right = right and absf(got[id + " " + what[0]] - what[1] * by) < 0.05
	check("the player moves at 4.8, 2.4 and 2.0 m/s, 90 percent to the side, less with a rifle %s" % got, right)
	var same: bool = true
	for t: PracticeTarget in scene.targets:
		var by: float = Items.weapon(t.weapon_id)["move_speed"]
		same = same and (is_equal_approx(t.speed, Player.RUN * by) or is_equal_approx(t.speed, Player.WALK * by))
	check("bots have the speeds of the player", same)

## The layout that was agreed on: no crates in the east of the yard, and the row of barrels beside the winch house, not in front of its door.
func _layout() -> void:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var top: Callable = func(x: float, z: float) -> float:
		var hit: Dictionary = space.intersect_ray(Ray.make(Vector3(x, 2.4, z), Vector3(x, -0.5, z)))
		return hit["position"].y if not hit.is_empty() else -9.0
	var yard: Array = [Vector2(10.4, 3.8), Vector2(11.5, 3.8), Vector2(10.4, 2.7), Vector2(11.5, 2.7)].map(func(p: Vector2) -> float: return top.call(p.x, p.y))
	var row: Array = range(6).map(func(i: int) -> float: return top.call(-1.74, 21.55 - i * 0.595))
	var old: Array = range(6).map(func(i: int) -> float: return top.call(-16.0 + i * 0.62, 21.25))
	var door: Array = [-0.5, 0.0, 0.5].map(func(x: float) -> float: return top.call(x, 17.6))
	var low: Callable = func(y: float) -> bool: return absf(y) < 0.08
	check("the crates in the east of the yard are gone, and the barrels stand beside the winch house with its door free", yard.all(low) and old.all(low) and door.all(low) and row.all(func(y: float) -> bool: return absf(y - 0.88) < 0.06))

## What others see of a shot: the same fire, at the end of the barrel, gone at once.
func _others_fire() -> void:
	for who: PracticeTarget in [scene.targets[0], scene.targets[6]]:
		var end: Array[Vector3] = who.muzzle()
		var hand: Vector3 = who.skeleton.to_global(who.skeleton.get_bone_global_pose(who.skeleton.find_bone("hand_r")).origin)
		var straight: float = end[1].dot((end[0] - hand).normalized())
		who.show_shot(scene.effects)
		await process_frame
		await process_frame
		var burning: Array[MuzzleFire] = scene.effects.fires.filter(func(f: MuzzleFire) -> bool: return f.visible)
		var near: bool = burning.size() == 1 and (burning[0].get_child(0) as Node3D).global_position.distance_to(end[0]) < 0.12
		await frames(8)
		check("the flash of %s is at the end of the barrel, %.2f m from the hand, and gone after 8 pictures" % [who.nickname, end[0].distance_to(hand)], near and straight > 0.85 and end[0].distance_to(hand) > 0.25 and scene.effects.fires.all(func(f: MuzzleFire) -> bool: return not f.visible))

func _follow(line: PackedVector3Array, limit: float) -> bool:
	var p: Player = scene.player
	p.global_position = line[0] + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var i: int = 1
	var ticks: int = 0
	while i < line.size():
		var to: Vector3 = line[i] - p.global_position
		to.y = 0
		if to.length() < 0.5:
			i += 1
			continue
		p.heading = rad_to_deg(atan2(to.x, -to.z))
		p.move = Vector2(0, -1)
		await physics_frame
		ticks += 1
		if ticks > limit * 60.0:
			print("  stopped at ", p.global_position, " before point ", i, " ", line[i])
			p.move = Vector2.ZERO
			return false
	p.move = Vector2.ZERO
	return p.global_position.y > -0.5

## Footsteps: the player's own, quiet ones, and those of others.
func _steps(p: Player, t: PracticeTarget) -> void:
	var loud: Array[float] = []
	p.stride = 0.0   # a rest of an earlier walk would end in a quiet step while the player still speeds up
	p.stepped.connect(func(l: float) -> void: loud.append(l))
	var line: PackedVector3Array = scene.map.paths["pier"]
	await _follow(line.slice(0, 14), 20.0)
	var run_steps: int = loud.size()
	check("running makes %d loud steps in 13 m (the softest %.2f)" % [run_steps, loud.min()], run_steps >= 5 and run_steps <= 8 and loud.min() == 1.0)
	loud.clear()
	p.want_walk = true
	await _follow(line.slice(0, 8), 20.0)
	p.want_walk = false
	check("walking quietly is much softer", loud.size() >= 2 and loud.max() < 0.4)
	var others: Array[Vector3] = []
	t.footstep.connect(func(where: Vector3, _loudness: float) -> void: others.append(where))
	t.frozen = false
	t.progress = 6.0
	t.position = t.point_at(6.0)
	await frames(180)
	t.frozen = true
	check("others make steps where they walk (%d in 3 s)" % others.size(), others.size() >= 4 and others.all(func(o: Vector3) -> bool: return o.distance_to(t.global_position) < t.speed * 3.0 + 3.0))

func _look_at(at: Vector3) -> void:
	var to: Vector3 = at - scene.camera.global_position
	scene.player.heading = rad_to_deg(atan2(to.x, -to.z))
	scene.player.elevation = rad_to_deg(asin(to.normalized().y))

## Windows break where they are hit.
func _glass() -> void:
	var hit: Dictionary = {}
	var is_glass: bool = false
	# The windows moved into real openings, so the pane is taken from the list of the map and hit from the pier.
	for p: Array in scene.map.panes:
		if not is_glass and p[2] > 8.0:
			var from: Vector3 = Vector3(p[0], p[1], 12.0)
			hit = scene.get_world_3d().direct_space_state.intersect_ray(Ray.touch(from, from + Vector3(0, 0, -6)))
			is_glass = not hit.is_empty() and scene.map.surface_of(hit) == "window"
	if is_glass:
		scene.effects.bullet(hit, Vector3(0, 0, -1), true)
		await frames(2)
		var one: float = scene.map._holes[0].w
		hit["position"] += Vector3(0.13, 0.05, 0.0)   # beside the first hole; through the hole there is nothing to hit
		scene.effects.bullet(hit, Vector3(0, 0, -1), true)
		check("a shot breaks the pane (%.2f m), a second one opens it wide (%.2f m)" % [one, scene.map._holes[0].w], scene.map._holes.size() == 1 and scene.map._holes[0].w > one + 0.1)
		await frames(120)
		var low: int = 0
		var flying: int = 0
		for s: Dictionary in scene.effects._shard:
			if s["life"] > 0.0:
				flying += 1
				# Since the eighth play test a piece may also lie on a crate or a shelf, but something has to carry it.
				var under: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(s["at"] + Vector3.UP * 0.01, s["at"] + Vector3.DOWN * 0.04))
				low += 1 if s["down"] >= 2 and not under.is_empty() else 0
		check("every piece lies on something (%d of %d)" % [low, flying], flying > 10 and low == flying)
	else:
		check("found a window to shoot", false)
	await _windows()
	await _lamps()

## Windows are openings: eyes pass the glass, a round breaks it and flies on, grenades and blasts break it too.
func _windows() -> void:
	var w: Weapons = scene.weapons
	var p: Player = scene.player
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	scene.effects.clear()
	var foe: PracticeTarget = scene.targets[0]
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.position = Vector3(0, 400.0 + t.number * 4.0, 0)
	if foe.down >= 0.0:
		foe._stand_up()
	# From the loft through a window of the warehouse to someone in the yard.
	var line: Array[Vector3] = []
	for pane: Array in scene.map.panes:
		if pane[2] < 0.0 and line.is_empty():
			for back: float in [14.45, 14.9]:   # near the rail; further back the sill is in the way
				for x: float in [-4.4, -3.4, -2.6, -1.0, 1.0, 2.6, 3.4, 4.4]:
					var eye: Vector3 = Vector3(x, 3.2 + 1.69, -back)
					var middle: Vector3 = Vector3(pane[0], pane[1] - 0.17, pane[2])
					var way: Vector3 = (middle - eye).normalized()
					var end: Vector3 = eye + way * ((eye.y - 1.35) / -way.y) if way.y < -0.05 else eye
					if line.is_empty() and end.z > -6.5 and end.z < 5.0 and space.intersect_ray(Ray.make(eye, end + way * 0.4)).is_empty() and space.intersect_ray(Ray.make(end, end + Vector3.DOWN * 1.05)).is_empty():
						line = [eye, end, middle]
	check("the loft looks into the yard through a window", not line.is_empty())
	if line.is_empty():
		return
	foe.position = Vector3(line[1].x, 0.0, line[1].z)
	foe.has_helmet = false
	foe.health = 100.0
	p.global_position = line[0] - Vector3(0, 1.69, 0)
	p.velocity = Vector3.ZERO
	w.equip(["heron", "tern", "kelp_knife", "squall", "fogbank"] as Array[String])
	await frames(90)
	p.global_position = Vector3(line[0].x, p.global_position.y, line[0].z)
	await frames(2)
	var to: Vector3 = (foe.global_position + Vector3.UP * 1.35 - scene.camera.global_position).normalized()
	p.heading = rad_to_deg(atan2(to.x, -to.z))
	p.elevation = rad_to_deg(asin(to.y))
	w.want_aim = true
	await frames(50)
	w.trigger = true
	await frames(3)
	w.trigger = false
	w.want_aim = false
	check("a round breaks the window and hits the person behind it (%d holes, health %.0f)" % [scene.map._holes.size(), foe.health], scene.map._holes.size() == 1 and foe.health < 100.0)
	check("the broken place is open, the pane next to it is whole", scene.map.is_open(Vector3(scene.map._holes[0].x, scene.map._holes[0].y, scene.map._holes[0].z)) and not space.intersect_ray(Ray.glass(line[0], line[0] + (line[2] - line[0]) * 1.2)).is_empty())
	# A grenade through a shed window, then one that goes off in front of the others.
	scene.effects.clear()
	var target: Array = scene.map.panes.filter(func(q: Array) -> bool: return q[2] > 8.0)[0]
	var g: Thrown = Thrown.new()
	g.map = scene.map
	g.smashed.connect(scene.effects.smash)
	scene.add_child(g)
	g.setup("squall", w.item_look("squall"), Vector3(target[0], target[1] + 0.05, 10.0), Vector3(0, 1.0, -13.0))
	for i: int in 24:
		await physics_frame
	check("a grenade flies through a window into the shed (z %.2f)" % g.global_position.z, scene.map._holes.size() >= 1 and g.global_position.z < 8.3)
	g.queue_free()
	scene.effects.clear()
	scene.effects.explosion(Vector3(target[0], 0.3, 10.4))
	check("a blast breaks the windows around it (%d)" % scene.map._holes.size(), scene.map._holes.size() >= 4)
	scene.effects.clear()
	check("glass comes back whole", scene.map._holes.is_empty())
	foe._stand_up()
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd

## A lamp goes out when its bulb or shade is hit, takes its light along, and burns again later.
func _lamps() -> void:
	var map: SpiceDepot = scene.map
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	scene.effects.clear()
	var hits: int = 0
	for b: Vector3 in map.bulbs:
		for way: Vector3 in [Vector3(1.2, -1.6, 0.4), Vector3(-1.2, -1.6, 0.4), Vector3(0.4, -1.6, 1.2), Vector3(0.4, -1.6, -1.2)]:
			var hit: Dictionary = space.intersect_ray(Ray.make(b + way, b - way * 0.3))
			if not hit.is_empty() and map.bulb_at(hit["position"]) >= 0:
				hits += 1
				break
	check("every lamp can be hit from below (%d of %d)" % [hits, map.bulbs.size()], hits == map.bulbs.size())
	var at: Vector3 = map.bulbs[1]
	var shot: Dictionary = space.intersect_ray(Ray.make(at + Vector3(0.4, -1.6, 1.2), at - Vector3(0.1, -0.4, 0.3)))
	scene.effects.bullet(shot, Vector3.UP, true)
	var shine: PackedVector3Array = map.world_materials[0].get_shader_parameter("lamps")
	check("a shot puts out one lamp, its glow, its mirror in the floor and its baked light", map.dark.size() == 1 and map.dark.has(1) and shine[1].y < -100.0 and shine[0] == map.bulbs[0] and map.world_materials[0].get_shader_parameter("light_map") != map._light_map)
	map.dark[1] = 0.2
	await frames(30)
	check("after a while it burns again", map.dark.is_empty() and map.world_materials[0].get_shader_parameter("light_map") == map._light_map)
	scene.effects.explosion(map.bulbs[3] + Vector3.DOWN * 2.2)
	check("a blast puts out the lamp above it", map.dark.has(3))
	scene.effects.clear()
	check("a new round lights all lamps", map.dark.is_empty())

## Nothing holds the player for good, and nobody else walks into things.
func _solid_world() -> void:
	var p: Player = scene.player
	seed(4)
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	scene.away = -1.0
	for t: PracticeTarget in scene.targets:
		t.frozen = true
		t.position = Vector3(0, 400.0 + t.number * 4.0, 0)
	# A place on a seam of the pier where the floor itself held the feet, found on 30 December 2026.
	p.want_crouch = true
	p.global_position = Vector3(5.2, 0.05, 20.8)
	p.move = Vector2.ZERO
	await frames(60)
	p.global_position = Vector3(5.2643, 0.000941, 20.164)
	p.velocity = Vector3.ZERO
	p.move = Vector2(0, -1)
	var got: Array[float] = []
	for d: int in 8:   # first into the barrel, then round once
		var at: Vector3 = p.global_position
		p.heading = d * 45.0
		await frames(28)
		got.append(snappedf(p.global_position.distance_to(at), 0.01))
	check("a seam in the floor does not hold the player: metres in 8 directions %s" % [got], got.filter(func(m: float) -> bool: return m > 0.4).size() >= 4)
	p.want_crouch = false
	var shut_in: Array[String] = []
	var tried: int = 0
	for c: Vector3 in [Vector3(-13, 0, 18.5), Vector3(13, 0, 14.5), Vector3(-6.5, 0, 13.2), Vector3(6.5, 0, 18.4), Vector3(-3.4, 0, 18.9)]:
		for n: int in 14:
			var turn: float = TAU * n / 14.0
			p.global_position = c + Vector3(cos(turn) * 2.6, 0.1, 0.9 + sin(turn) * 1.9)
			p.velocity = Vector3.ZERO
			await physics_frame
			if p.test_move(p.global_transform, Vector3(0.1, 0, 0)) and p.test_move(p.global_transform, Vector3(-0.1, 0, 0)):
				continue   # started inside something
			tried += 1
			for leg: int in 3:
				var to: Vector3 = c + Vector3(randf_range(-1.7, 1.7), 0, randf_range(0.6, 1.6)) - p.global_position
				p.heading = rad_to_deg(atan2(to.x, -to.z))
				p.move = Vector2(0, -1)
				p.want_jump = randf() < 0.5
				p.want_crouch = randf() < 0.3
				await frames(30)
			p.want_jump = false
			p.want_crouch = false
			var most: float = 0.0
			for d: int in 8:
				var at: Vector3 = p.global_position
				p.heading = d * 45.0
				await frames(28)
				most = maxf(most, p.global_position.distance_to(at))
			if most < 0.4:
				shut_in.append(str(p.global_position))
	p.move = Vector2.ZERO
	check("the player always gets away from the barrels (%d tries, set free %d times) %s" % [tried, p.freed, ", ".join(shut_in)], tried > 25 and shut_in.is_empty())
	# Walkers, with pushing in between: a body never enters the map.
	var girth: CapsuleShape3D = CapsuleShape3D.new()
	girth.radius = 0.22
	girth.height = 1.2
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = girth
	q.collision_mask = Ray.MAP
	p.global_position = Vector3(-17, 0.1, -4.6)
	for t: PracticeTarget in scene.targets:
		t.frozen = false
		t.position = t.point_at(t.progress)
	await frames(30)
	var inside: Dictionary = {}
	var walked: float = 0.0
	for i: int in 1500:
		await physics_frame
		if i % 90 == 0:
			for t: PracticeTarget in scene.targets:
				t.shove(Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))
		for t: PracticeTarget in scene.targets:
			walked += t._v / 60.0
			q.transform = Transform3D(Basis.IDENTITY, t.global_position + Vector3.UP * 1.05)
			if t.down < 0.0 and not scene.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				inside["%.0f,%.0f" % [t.global_position.x, t.global_position.z]] = int(inside.get("%.0f,%.0f" % [t.global_position.x, t.global_position.z], 0)) + 1
	check("nobody walks through a thing (%s), and they keep walking (%.0f m each)" % [str(inside), walked / 9.0], inside.is_empty() and walked / 9.0 > 40.0)

## The edge of the map stops people. Bullets, grenades and dropped guns go through it, into the sea.
func _over_the_edge() -> void:
	var p: Player = scene.player
	var w: Weapons = scene.weapons
	scene.respawn()
	scene.safe = 0.0   # the first second, in which nothing hurts, is tested in bot_test.gd
	p.global_position = Vector3(0.0, 0.1, 19.5)
	for step: int in 40:   # a place on the pier with nothing in the way
		p.global_position.x = -20.0 + step
		if scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(p.global_position + Vector3.UP * 1.3, p.global_position + Vector3(0, 2.4, 30.0))).is_empty():
			break
	p.heading = 180.0
	p.elevation = 10.0
	p.move = Vector2(0, -1)
	await frames(90)
	p.want_jump = true
	await frames(60)
	p.want_jump = false
	p.move = Vector2.ZERO
	check("the edge stops people (%.1f m)" % p.global_position.z, p.global_position.z < 22.2 and p.global_position.y > -0.5)
	var fell: Array[int] = [0, 0]
	w.select("squall")
	await frames(40)
	var g: Thrown = null
	scene.blasts.thrown("squall", scene.camera.global_position, Vector3(0, 3.0, 13.0))
	g = scene.blasts.air[-1]
	g.fuse = 9.0
	g.sank.connect(func(what: Thrown) -> void: fell[0] = int(what.global_position.z))
	w.select(w.carried[0])
	await frames(40)
	w.drop()
	var gun: Pickup = scene.drops.guns[-1]
	gun.speed = Vector3(0, 3.0, 7.0)
	gun.sank.connect(func(where: Vector3) -> void: fell[1] = int(where.z))
	p.elevation = -4.0
	w.select("tern")
	await frames(50)
	var wet: Array[int] = [0, 0]
	w.into_sea.connect(func(_a: Vector3, _b: Vector3) -> void: wet[0] += 1)
	w.impact.connect(func(_a: Dictionary, _b: Vector3, _c: bool) -> void: wet[1] += 1)
	p.elevation = -1.0
	w.trigger = true
	await frames(2)
	w.trigger = false
	await frames(120)
	check("a grenade (%d m) and a gun (%d m) fly over the edge and sink" % fell, fell[0] > 23 and fell[1] > 22 and not is_instance_valid(g))
	check("a bullet goes on into the sea", wet[0] == 1 and wet[1] == 0)
	p.elevation = 0.0

## Every sprayed arrow points to the side where the shortest way to its letter goes, and lies on a wall from corner to corner.
func _signs() -> void:
	var nav: BotNav = scene.squad.nav
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var wrong: Array[String] = []
	var letters: Dictionary = {"A": 0, "B": 0}
	for s: Array in SpiceDepot.SIGNS:
		var out: Vector3 = s[1]
		var right: Vector3 = Vector3.UP.cross(out)
		letters[s[2]] += 1
		for x: float in [-0.5, 0.0, 0.5]:
			for y: float in [-0.5, 0.5]:
				var at: Vector3 = (s[0] as Vector3) + right * x * SpiceDepot.SIGN_SIZE.x * 0.96 + Vector3.UP * y * SpiceDepot.SIGN_SIZE.y * 0.96
				var hit: Dictionary = space.intersect_ray(Ray.make(at + out * 0.6, at - out * 0.3))
				if hit.is_empty() or absf(((hit["position"] as Vector3) - (s[0] as Vector3)).dot(out)) > 0.12:
					wrong.append("%s at %s hangs over" % [s[2], s[0]])
		var from: Vector3 = nav.place(nav.nearest((s[0] as Vector3) * Vector3(1, 0, 1) + out * 1.6))
		var c: Vector2 = (SpiceDepot.SITES[s[2]] as Rect2).get_center()
		var gone: float = 0.0
		var last: Vector3 = from
		var side: float = 0.0
		for p: Vector3 in nav.way(from, Vector3(c.x, 0, c.y)):
			var step: Vector3 = p - last
			var part: float = minf(step.length(), 5.0 - gone)
			if step.length() > 0.001:
				last += step.normalized() * part
			gone += part
			side = (last - from).dot(right)
			if gone >= 4.99:
				break
		if side * float(s[3]) < 1.0:
			wrong.append("%s at %s: the way goes %.1f m to the right" % [s[2], s[0], side])
	check("all %d sprayed signs lie on a wall and point the right way %s" % [SpiceDepot.SIGNS.size(), wrong], wrong.is_empty() and letters["A"] >= 5 and letters["B"] >= 3)

## Puts the player and the target on the first open line of this length along the map.
func _open_line(t: PracticeTarget, length: float) -> void:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var room: CapsuleShape3D = CapsuleShape3D.new()
	room.radius = 0.5
	room.height = 1.7
	for zi: int in 80:
		for xi: int in 60:
			var from: Vector3 = Vector3(-29.0 + xi * 0.5, 0, 21.0 - zi * 0.5)
			var to: Vector3 = from + Vector3(length, 0, 0)
			if to.x > 29.0:
				break
			var open: bool = true
			for spot: Vector3 in [from, to]:
				var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
				q.shape = room
				q.transform.origin = spot + Vector3.UP * 0.95
				open = open and space.intersect_shape(q, 1).is_empty()
			for offset: float in [-0.35, 0.0, 0.35]:
				for height: float in [0.6, 1.25, 1.8]:
					if open:
						open = space.intersect_ray(Ray.make(from + Vector3(0, 1.69, 0), to + Vector3(0, height, offset))).is_empty()
			if open:
				scene.player.global_position = from + Vector3.UP * 0.05
				t.position = to
				return
	check("an open line of %d m exists" % length, false)
