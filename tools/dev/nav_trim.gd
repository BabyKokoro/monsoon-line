extends SceneTree
## Second half of making game/assets/nav.json, after tools/blender/export_nav.py: takes out every cell where a body does not fit between the solid
## things of the real game, such as thin posts, and writes the file again.
## Run: cp tools/dev/nav_trim.gd game/_trim.gd; $GODOT --headless --path game -s res://_trim.gd; rm game/_trim.gd*
const GIRTH: float = 0.27

func _initialize() -> void:
	_run()

func _run() -> void:
	var map: SpiceDepot = SpiceDepot.new()
	root.add_child(map)
	for i: int in 5:
		await physics_frame
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nav.json"))
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = GIRTH
	shape.height = 1.35
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Ray.MAP | Ray.EDGE
	var gone: int = 0
	var left: int = 0
	for r: int in int(data["depth"]):
		var row: String = data["walk"][r]
		for c: int in int(data["width"]):
			if row[c] != "1":
				continue
			q.transform = Transform3D(Basis.IDENTITY, Vector3(data["x0"] + c * data["step"], 1.1, data["z0"] + r * data["step"]))
			if map.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				left += 1
			else:
				row[c] = "0"
				gone += 1
		data["walk"][r] = row
	var f: FileAccess = FileAccess.open("res://assets/nav.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "", false))
	f.close()
	print("TRIM %d cells taken out, %d left" % [gone, left])
	quit()
