extends SceneTree
## Plays the same fight with the same dice and writes down everything that happens. Two versions of the code that print the same lines behave the same.
## Use it before and after a change that must not change anything: SEEDS="1 2 3" sh tools/dev/same.sh
func _initialize() -> void:
	go()
## Every source of chance in the scene starts from the same number, wherever the code keeps it.
func _throw_again(from: Object, dice: int, seen: Dictionary) -> void:
	if from == null or seen.has(from):
		return
	seen[from] = true
	if from is RandomNumberGenerator:
		(from as RandomNumberGenerator).seed = dice
		return
	if from is Node:
		for c: Node in (from as Node).get_children():
			_throw_again(c, dice, seen)
	if from.get_script() == null:
		return
	for p: Dictionary in from.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p["type"]) in [TYPE_OBJECT, TYPE_NIL]:
			var v: Variant = from.get(p["name"])
			if v is Object and is_instance_valid(v):
				_throw_again(v, dice, seen)

## Millimetres are enough: the physics differs by a millionth from run to run.
func _plain(v: Variant) -> Variant:
	if v is float:
		return snappedf(v, 0.01)
	if v is Vector3:
		return (v as Vector3).snappedf(0.001)
	if v is Transform3D:
		var t: Transform3D = v
		return [t.origin.snappedf(0.001), t.basis.x.snappedf(0.001), t.basis.y.snappedf(0.001)]
	return v

func go() -> void:
	var dice: int = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 1
	seed(dice)
	var s: Practice = (load("res://practice/practice.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i: int in 30:
		if i < 3 or i == 29:
			_throw_again(s, dice, {})
		await process_frame
	seed(dice)
	s.player.remote = true
	s.start()
	s.respawn()
	s.menu.enemies_shoot = true
	s.menu.friends_shoot = true
	s._apply_settings()
	(s.rules if "rules" in s else s).line_up()   # an older version keeps it somewhere else
	var kit: Array[String] = s.weapons.carried.duplicate()
	var sum: int = 0
	for f: int in 60 * int(OS.get_environment("SECONDS_") if OS.get_environment("SECONDS_") != "" else "60"):
		await physics_frame
		# The player does a little of everything, always at the same time.
		var beat: int = f % 720
		s.player.move = Vector2(0, -1) if beat < 90 else (Vector2(1, 0) if beat < 130 else Vector2.ZERO)
		s.player.heading += 1.3 if beat < 200 else 0.0
		s.weapons.want_aim = beat > 180 and beat < 260
		s.weapons.trigger = (beat > 200 and beat < 235) or (beat > 330 and beat < 336) or beat == 420 or beat == 560
		if beat == 300: s._swap(kit[1])
		if beat == 400: s._swap(kit[3])
		if beat == 540: s._swap(kit[2])
		if beat == 620: s._swap(kit[0])
		if beat == 650: s.weapons.reload()
		var line: Array = [s.player.position, s.health, s.weapons.current, s.weapons.ammo.values(), s.away]
		for t: PracticeTarget in s.targets:
			line.append_array([t.position, t.rotation.y, t.health, t.down, t.weapon_id])
			if t.brain:
				line.append_array([t.brain.doing, t.brain.yaw, t.brain.pitch, t.brain.rounds, t.brain.crouched])
			if t.arms and t.down < 0.0:   # a body that falls is moved by the physics, which never does it twice in the same way
				line.append_array([t.arms.aim, t.skeleton.get_bone_global_pose(t.skeleton.find_bone("hand_r"))])
		if s.away < 0.0:   # the view of somebody who is down follows the falling body
			line.append(s.camera.global_transform)
			line.append(s.weapons.transform)
		sum = hash([sum, var_to_str(line.map(_plain))])
		if f % 300 == 299:
			var kills: Array = []
			for p: Dictionary in s.score.people:
				kills.append("%d/%d" % [p["kills"], p["downs"] if p.has("downs") else p.get("deaths", 0)])
			print("SHOT %d  %3d s  %d  %s" % [dice, f / 60 + 1, sum, " ".join(kills)])
	quit()
