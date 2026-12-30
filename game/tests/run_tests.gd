extends SceneTree
## Headless checks. Run: godot --headless --path game -s res://tests/run_tests.gd

var failed: int = 0

func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func _init() -> void:
	for id: String in People.ALL:
		var side: String = People.ALL[id]["team"]
		var team: String = People.ALL[id]["name"]
		var body: Node = People.model(id).instantiate()
		var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
		check("%s has one skeleton" % team, skeletons.size() == 1)
		var missing: Array[String] = []
		for b: String in ["thigh_l", "thigh_r", "calf_l", "calf_r", "spine_02", "head", "hand_r", "hand_l"]:
			if (skeletons[0] as Skeleton3D).find_bone(b) < 0:
				missing.append(b)
		check("%s has the bones the game needs" % team, missing.is_empty())
		var gun: MeshInstance3D = body.find_children("gun_*", "MeshInstance3D", true, false)[0]
		var gun_size: int = _triangles_of(gun)
		check("%s has a loose helmet" % team, body.find_children("helmet_*", "MeshInstance3D", true, false).size() == 1)
		var helm: MeshInstance3D = body.find_children("helmet_*", "MeshInstance3D", true, false)[0]
		check("%s body stays under 16,000 triangles, its gun under 4,000, its helmet under 1,800" % team, _triangles_of(body.find_children("char_*", "MeshInstance3D", true, false)[0]) <= 16000 and gun_size <= 4000 and _triangles_of(helm) <= 1800)
		check("%s has eyes and lids that bones can turn" % team, body.find_children("eyes_*", "MeshInstance3D", true, false).size() == 1 and Gaze.new(skeletons[0]).ready())
		var close: MeshInstance3D = body.find_children("char_*", "MeshInstance3D", true, false)[0]
		var far: Node = People.model(id, true).instantiate()
		check("%s: nothing on one arm hangs on a bone of the other, near and far" % team, _crossed(close) == 0 and _crossed(far.find_children("*", "MeshInstance3D", true, false)[0]) == 0)
		far.free()
		var found: Dictionary = {}
		for q: Vector2 in close.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2] as PackedVector2Array:
			found[People.PARTS[int(q.x * 32.0)]] = true
		var wanted: Array[String] = ["Head", "Uniform", "Trousers", "Boots", "Gloves", "Belt", "Holster", "Knee pads", "Vest", "Badges", "Rank band"]
		wanted.append_array(["Goggles", "Headset"] if side == "reef" else ["Mask", "Scarf"])
		check("%s is made of %d separate parts" % [team, found.size() + 1], wanted.all(func(n: String) -> bool: return found.has(n)))
		var band: Vector3 = Vector3.ZERO
		var n: int = 0
		var a: Array = close.mesh.surface_get_arrays(0)
		for i: int in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			if int(a[Mesh.ARRAY_TEX_UV2][i].x * 32.0) == People.PARTS.find("Rank band"):
				band += a[Mesh.ARRAY_VERTEX][i]
				n += 1
		var skeleton: Skeleton3D = skeletons[0]
		check("%s wears the rank on the right arm" % team, n > 0 and (band / n).distance_to(skeleton.get_bone_global_rest(skeleton.find_bone("upperarm_r")).origin) < 0.25)
		body.free()
	for side: String in People.SIDES:
		var first: Array = People.ALL.keys().filter(func(id: String) -> bool: return People.ALL[id]["team"] == side and People.ALL[id].get("starter", false))
		check("a new %s begins as %s" % [People.SIDES[side], People.starter(side)], first.size() == 1 and People.starter(side) == first[0] and not (People.ALL[first[0]]["folder"] as String).contains("trial"))
	var map: Node = (load("res://assets/map_spice_depot.glb") as PackedScene).instantiate()
	check("map stays under 60,000 triangles", _triangles(map) <= 60000)
	map.free()
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/paths.json"))
	check("three lanes have routes", routes.size() == 3)
	var gaps: int = 0
	for key: String in routes:
		var line: Array = routes[key]
		for i: int in line.size() - 1:
			if Vector3(line[i][0], 0, line[i][2]).distance_to(Vector3(line[i + 1][0], 0, line[i + 1][2])) > 1.6:
				gaps += 1
	check("routes have no gaps", gaps == 0)
	var wrong: int = 0
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/ballistics_cases.json"))
	for c: Dictionary in cases:
		var w: Dictionary = Items.weapon(c["w"])
		var r: Vector2 = Ballistics.recoil_step(w, int(c["n"]))
		var same: bool = absf(r.x - c["path"][0]) < 0.0001 and absf(r.y - c["path"][1]) < 0.0001
		same = same and absf(Ballistics.spread(w, c["st"], c["ads"], c["heat"]) - c["spread"]) < 0.0001
		same = same and absf(Ballistics.damage(w, c["d"], c["head"]) - c["damage"]) < 0.001
		wrong += 0 if same else 1
	check("shooting model matches the reference in %d of %d cases" % [cases.size() - wrong, cases.size()], wrong == 0 and cases.size() > 100)
	for id: String in Weapons.ALL:
		var file: String = Items.VIEW[id]
		var view: Node = (load("res://assets/view_%s.glb" % file) as PackedScene).instantiate()
		check("%s view stays under 6,000 triangles" % id, _triangles(view) <= 6000)
		var parts: Array[String] = ["body"]
		if id not in ["kelp_knife", "c4"]:   # these are of one piece
			parts.append("mag")
		if Items.is_gun(Items.weapon(id)):
			parts.append("bolt")
		var found: Array = view.find_children("*", "MeshInstance3D", true, false).map(func(n: Node) -> String: return String(n.name))
		check("%s has every part that moves" % id, parts.all(func(q: String) -> bool: return found.has(q)))
		view.free()
	_hands()
	_sounds()
	_score()
	_controls()
	_loadout()
	_praise()
	_voices()
	quit(1 if failed > 0 else 0)

## The arms are one model for all weapons. Every grip has a place and a turn for each finger joint.
func _hands() -> void:
	var arms: Node = (load("res://assets/hands.glb") as PackedScene).instantiate()
	check("the arms stay under 6,500 triangles", _triangles(arms) <= 6500)
	arms.free()
	var h: ViewHands = ViewHands.new()
	h.setup(null)
	var needed: Dictionary = {"ironhorn": ["hold", "fore", "mag", "handle"], "swiftlet": ["hold", "fore", "mag", "handle"], "bulkhead": ["hold", "fore", "shell"], "heron": ["hold", "fore", "mag", "bolt"],
		"tern": ["hold", "mag", "slide"], "knife": ["hold"], "grenade": ["hold", "ring"], "smoke": ["hold", "ring"], "flash": ["hold", "ring"], "decoy": ["hold", "ring"]}
	var whole: bool = true
	var longest: float = 0.0
	for id: String in needed:
		for k: String in needed[id]:
			var g: ViewHands.Pose = h.grips.get(id, {}).get(k)
			whole = whole and g != null and g.fingers.size() == ViewHands.FINGERS.size()
			if whole:
				longest = maxf(longest, g.at.origin.length())
	check("every weapon has its solved grips, and all are within reach (%.2f m)" % longest, whole and longest < 0.95)
	h.free()

## Points that follow the left and the right arm at once. They are drawn out into splinters when the arms part.
func _crossed(m: MeshInstance3D) -> int:
	var a: Array = m.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var count: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var each: int = bones.size() / count
	var side: Array[int] = []
	for i: int in m.skin.get_bind_count():
		var n: String = m.skin.get_bind_name(i)
		var arm: bool = n.split("_")[0] in ["hand", "lowerarm", "upperarm", "index", "middle", "ring", "pinky", "thumb"]
		side.append((1 if n.ends_with("_l") else 2) if arm else 0)
	assert(side.has(1) and side.has(2))
	var crossed: int = 0
	for v: int in count:
		var on: int = 0
		for k: int in each:
			if weights[v * each + k] > 0.004:
				on |= side[bones[v * each + k]]
		crossed += 1 if on == 3 else 0
	return crossed

func _triangles(root: Node) -> int:
	var total: int = 0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		total += _triangles_of(m)
	return total

func _triangles_of(m: MeshInstance3D) -> int:
	var total: int = 0
	for i: int in m.mesh.get_surface_count():
		total += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return total

func _loadout() -> void:
	var complete: bool = true
	for s: Array in Loadout.SLOTS:
		for id: String in s[2]:
			complete = complete and Weapons.ALL.has(id) and ResourceLoader.exists("res://assets/items/%s.png" % id) and not (Items.weapon(id).get("rating", {}) as Dictionary).is_empty()
	check("everything in the inventory has a model, a picture and ratings", complete)
	var ammo: Dictionary = {"ironhorn": [30, 90], "swiftlet": [30, 90], "bulkhead": [6, 24], "heron": [5, 25], "tern": [12, 24]}
	check("starting ammunition is what the owner asked for", ammo.keys().all(func(id: String) -> bool: return [int(Items.weapon(id)["magazine"]), int(Items.weapon(id)["reserve"])] == ammo[id]))

## Every sound the game asks for by name must exist.
func _sounds() -> void:
	var missing: Array[String] = []
	var known: Array[String] = []
	for entry: String in SoundBank.NAMES:
		var p: PackedStringArray = entry.split(":")
		known.append(p[0])
		var files: Array = [p[0]] if p.size() == 1 else range(p[1].to_int(), p[2].to_int() + 1).map(func(i: int) -> String: return "%s_%d" % [p[0], i])
		for f: String in files:
			if not ResourceLoader.exists("res://assets/sounds/%s.wav" % f):
				missing.append(f)
	for id: String in Weapons.ALL:
		for key: String in ["draw", "out", "in", "bolt"]:
			if Weapons.HANDLING[id].has(key) and not known.has(Weapons.HANDLING[id][key]):
				missing.append(Weapons.HANDLING[id][key])
		if Items.is_gun(Items.weapon(id)) and not known.has("shot_" + id):
			missing.append("shot_" + id)
	check("every sound the game uses exists", missing.is_empty())

## The score book: kills, assists, headshots, time and the end of a match.
func _score() -> void:
	var s: Score = Score.new()
	var me: int = s.add("You", "reef", true)
	var friend: int = s.add("Friend", "reef")
	var foe: int = s.add("Foe", "ember")
	s.harm(friend, foe, 60.0)
	s.harm(me, foe, 40.0)
	s.down(me, foe, true)
	check("a kill counts for the person and the team, the helper gets an assist", s.people[me]["kills"] == 1 and s.people[me]["heads"] == 1 and s.totals["reef"] == 1 and s.people[friend]["assists"] == 1 and s.people[foe]["deaths"] == 1)
	s.harm(friend, foe, 20.0)
	s.down(me, foe, false)
	check("a scratch is no assist, and an old life is forgotten", s.people[friend]["assists"] == 1 and s.people[me]["heads"] == 1)
	s.harm(me, me, 100.0)
	s.down(me, me, false)
	check("going down by one's own grenade gives nobody a point", s.totals == {"ember": 0, "reef": 2} and s.people[me]["kills"] == 2 and s.people[me]["deaths"] == 1)
	s.seconds = 75.4
	var up: String = s.clock()
	s.limit = 480.0
	check("time counts up in training and down in a match (%s, %s)" % [up, s.clock()], up == "01:15" and s.clock() == "06:45")
	s.target = 3
	var before: bool = s.is_over()
	s.down(friend, foe, false)
	check("a match ends when a team reaches the target", not before and s.is_over())

func _controls() -> void:
	var kept: bool = FileAccess.file_exists(Controls.FILE)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(Controls.FILE) if kept else PackedByteArray()
	Controls.reset()
	check("crouch is on Ctrl at first", Controls.label("crouch") == "Ctrl")
	Controls.bind("crouch", "K%d" % KEY_C)
	Controls.ready()
	check("a changed key is remembered", Controls.label("crouch") == "C")
	Controls.bind("reload", "K%d" % KEY_C)
	check("two actions never share a key", Controls.label("reload") == "C" and Controls.label("crouch") == "R")
	Controls.reset()
	if kept:
		var file: FileAccess = FileAccess.open(Controls.FILE, FileAccess.WRITE)
		file.store_buffer(before)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Controls.FILE))

func _kill(with: String = "ironhorn", head: bool = false, victim: int = 1, far: float = 10.0, row: int = 0, last: bool = false) -> Dictionary:
	return {"victim": victim, "head": head, "with": with, "far": far, "row": row, "last": last}

func _judge(p: Praise, kills: Array, first: bool = false) -> Array[String]:
	var list: Array[Dictionary] = []
	list.assign(kills)
	return p.judge(list, first)

## The words of the commentator, as the owner asked for them.
func _praise() -> void:
	var p: Praise = Praise.new()
	check("a plain first kill needs no word, the second and third in a row do", _judge(p, [_kill()]).is_empty() and _judge(p, [_kill()]) == ["double_kill"] and _judge(p, [_kill()]) == ["triple_kill"])
	check("from the fourth on it is a chain killer", _judge(p, [_kill()]) == ["chain_killer"] and _judge(p, [_kill()]) == ["chain_killer"] and _judge(p, [_kill()]) == ["chain_killer"])
	check("seven and ten in a row have words of their own", _judge(p, [_kill()])[0] == "unstoppable" and _judge(p, [_kill()])[0] == "chain_killer" and _judge(p, [_kill()])[0] == "chain_killer" and _judge(p, [_kill()])[0] == "monsoon")
	p.over(5)
	check("going down ends the row", _judge(p, [_kill()]).is_empty() and p.row == 1)
	check("who brought one down is paid back once", _judge(p, [_kill("ironhorn", false, 5)])[0] == "revenge" and not _judge(p, [_kill("ironhorn", false, 5)]).has("revenge"))
	p = Praise.new()
	check("a head, and one more in a row", _judge(p, [_kill("ironhorn", true)]) == ["headshot"] and _judge(p, [_kill("ironhorn", true)]) == ["chain_headshot", "double_kill"])
	check("a kill to the body breaks the chain of heads, not the row", _judge(p, [_kill()]) == ["triple_kill"] and _judge(p, [_kill("ironhorn", true)]) == ["headshot", "chain_killer"])
	p = Praise.new()
	check("a head is worth more than two, three or more in a row, but less than seven", Praise.RANK.find("unstoppable") < Praise.RANK.find("chain_headshot") and Praise.RANK.find("chain_headshot") < Praise.RANK.find("headshot") and Praise.RANK.find("headshot") < Praise.RANK.find("chain_killer") and Praise.RANK.find("chain_killer") < Praise.RANK.find("triple_kill") and Praise.RANK.find("triple_kill") < Praise.RANK.find("double_kill"))
	check("two through one sniper round are a piercing shot", _judge(p, [_kill("heron"), _kill("heron", false, 2)]) == ["piercing_shot", "double_kill"])
	p = Praise.new()
	check("two with one grenade are a mass kill", _judge(p, [_kill("squall"), _kill("squall", false, 2), _kill("squall", false, 3)]) == ["mass_kill", "triple_kill"])
	p = Praise.new()
	check("the second in a row with the knife is a chain slugger", _judge(p, [_kill("kelp_knife")]).is_empty() and _judge(p, [_kill("kelp_knife")]) == ["chain_slugger", "double_kill"])
	p = Praise.new()
	check("whoever ends a row of more than three is a chain stopper", not _judge(p, [_kill("ironhorn", false, 1, 10.0, 3)]).has("chain_stopper") and _judge(p, [_kill("ironhorn", false, 1, 10.0, 4)])[0] == "chain_stopper")
	p = Praise.new()
	check("first blood, a long shot and the last round", _judge(p, [_kill("heron", false, 1, 40.0, 0, true)], true) == ["first_blood", "long_shot", "last_round"] and not _judge(p, [_kill()], true).has("first_blood"))
	var s: Score = Score.new()
	var a: int = s.add("a", "reef")
	var b: int = s.add("b", "ember")
	s.down(a, b, false)
	s.down(a, b, false)
	var rows: bool = s.people[a]["row"] == 2 and s.first == a
	s.down(b, a, false)
	check("the score book counts kills in a row and who was first", rows and s.people[a]["row"] == 0 and s.people[b]["row"] == 1 and s.first == a)

func _voices() -> void:
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voices.json"))
	var missing: Array[String] = []
	for line: String in Praise.RANK:
		if not book["announcer"].has(line) or not ResourceLoader.exists("res://assets/voices/announcer_%s.wav" % line):
			missing.append(line)
	for who: String in People.ALL:
		for line: String in book["radio"]:
			for i: int in (book["radio"][line] as Array).size():
				if not ResourceLoader.exists("res://assets/voices/%s_%s_%d.wav" % [People.ALL[who]["voice"], line, i]):
					missing.append(who + " " + line)
	for zone: Vector3 in [Vector3(0, 3, 0), Vector3(0, 0, 9), Vector3(-26, 0, 0), Vector3(26, 0, 0), Vector3(0, 0, -12), Vector3.ZERO]:
		if not book["radio"].has("help_" + SpiceDepot.zone_at(zone).to_lower().replace(" ", "_")):
			missing.append(SpiceDepot.zone_at(zone))
	check("every word of the commentator and every line of every fighter is there %s" % [missing], missing.is_empty())
	var voices: Array = People.ALL.values().map(func(p: Dictionary) -> String: return p["voice"])
	check("every fighter has a voice of his own", voices.all(func(v: String) -> bool: return voices.count(v) == 1))
