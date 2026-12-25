extends SceneTree
## Headless checks. Run: godot --headless --path game -s res://tests/run_tests.gd

var failed: int = 0

func check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failed += 1

func _init() -> void:
	for team: String in ["ember", "reef"]:
		var body: Node = (load("res://assets/char_%s.glb" % team) as PackedScene).instantiate()
		var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
		check("%s has one skeleton" % team, skeletons.size() == 1)
		var missing: Array[String] = []
		for b: String in ["thigh_l", "thigh_r", "calf_l", "calf_r", "spine_02", "head", "hand_r", "hand_l"]:
			if (skeletons[0] as Skeleton3D).find_bone(b) < 0:
				missing.append(b)
		check("%s has the bones the game needs" % team, missing.is_empty())
		check("%s stays under 12,000 triangles" % team, _triangles(body) <= 12000)
		body.free()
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
	for id: String in Weapons.SLOTS:
		var view: Node = (load("res://assets/view_%s.glb" % id) as PackedScene).instantiate()
		check("%s view stays under 18,000 triangles" % id, _triangles(view) <= 18000)
		view.free()
	quit(1 if failed > 0 else 0)

func _triangles(root: Node) -> int:
	var total: int = 0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i: int in m.mesh.get_surface_count():
			total += (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return total
