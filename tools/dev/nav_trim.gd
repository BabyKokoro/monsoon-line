extends SceneTree
## Second half of making game/assets/nav.json, after tools/blender/export_nav.py: takes out every cell where a body does not fit between the solid
## things of the real game, such as thin posts, adds the loft with its two ramps, chooses the places from where a marksman can watch,
## and writes the file again.
## Run: cp tools/dev/nav_trim.gd game/_trim.gd; $GODOT --headless --path game -s res://_trim.gd; rm game/_trim.gd*
const GIRTH: float = 0.29   # the body is 0.2 wide each way and may drift up to 0.09 off the middle of a cell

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
			if map.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() and not _inside(map, q.transform.origin):
				left += 1
			else:
				row[c] = "0"
				gone += 1
		data["walk"][r] = row
	_loft(map, data, q)
	_posts(map, data)
	_nooks(map, data)
	_corners_up(map, data)
	_open(map, data)
	var f: FileAccess = FileAccess.open("res://assets/nav.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "", false))
	f.close()
	print("LOFT %d cells, %d places to watch from, %d of them up there, %d corners to wait in" % [("".join(data["up"]) as String).count("1"), data["posts"].size(), data["posts"].filter(func(p: Array) -> bool: return p[1] > 1.0).size(), data["nooks"].size()])
	print("TRIM %d cells taken out, %d left" % [gone, left])
	quit()

## In the middle of a wall or a crate? Their faces only stop what comes from outside, so a body in there touches nothing. But a look from there gets
## out, while a look from the same place outside does not get in.
func _inside(map: SpiceDepot, at: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var odd: int = 0
	for i: int in 8:
		var out: Vector3 = at + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.2
		var there: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, out, Ray.MAP)
		there.hit_back_faces = false
		var back: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(out, at, Ray.MAP)
		back.hit_back_faces = false
		odd += 1 if space.intersect_ray(there).is_empty() and not space.intersect_ray(back).is_empty() else 0
	return odd >= 2

## The upper floor has rows of its own on the same grid: the loft, and the ramps that lead to it.
func _loft(map: SpiceDepot, data: Dictionary, q: PhysicsShapeQueryParameters3D) -> void:
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	data["up"] = []
	for r: int in int(data["depth"]):
		var row: String = ""
		for c: int in int(data["width"]):
			var at: Vector3 = Vector3(data["x0"] + c * data["step"], 0.0, data["z0"] + r * data["step"])
			at.y = BotNav.height_up(at)
			var free: bool = false
			if absf(at.x) < 10.3 and at.z < -14.2:
				var floor: Dictionary = space.intersect_ray(Ray.make(at + Vector3.UP * 0.9, at + Vector3.DOWN * 0.35))
				if not floor.is_empty() and absf(floor["position"].y - at.y) < 0.14:
					q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.12)
					free = space.intersect_shape(q, 1).is_empty()
			row += "1" if free else "0"
		data["up"].append(row)

## Good places to wait with a rifle: near something solid, far from what is watched, and with a view of spots where people step out from behind
## something. Each is [x, y, z, [spot, spot, ...]].
func _posts(map: SpiceDepot, data: Dictionary) -> void:
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var all: Array = []
	for r: int in range(0, int(data["depth"]), 2):
		for c: int in range(0, int(data["width"]), 2):
			for up: bool in [false, true]:
				if (data["up"] if up else data["walk"])[r][c] != "1":
					continue
				var at: Vector3 = Vector3(data["x0"] + c * data["step"], 0.0, data["z0"] + r * data["step"])
				if up:
					at.y = BotNav.height_up(at)
					if at.y < 3.0:
						continue   # nobody waits on a ramp
				var walls: int = 0
				for i: int in 8:
					var way: Vector3 = Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
					walls += 0 if space.intersect_ray(Ray.make(at + Vector3.UP, at + Vector3.UP + way * 1.4)).is_empty() else 1
				var steps: Array = []   # [quality, spot]
				var open: int = 0
				for lane: String in map.paths:
					var line: PackedVector3Array = map.paths[lane]
					var sees: Array[bool] = []
					for p: Vector3 in line:
						sees.append(space.intersect_ray(Ray.make(at + Vector3.UP * 1.62, p + Vector3.UP * 1.25)).is_empty())
					for i: int in range(1, line.size() - 1):
						open += 1 if sees[i] else 0
						var far: float = at.distance_to(line[i])
						if sees[i] and (not sees[i - 1] or not sees[i + 1]) and far > 13.0 and far < 46.0:
							steps.append([minf(far, 32.0), line[i]])
				if steps.size() < 2 or walls == 0:
					continue
				steps.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
				var spots: Array = []
				for s: Array in steps:
					if spots.size() < 4 and spots.all(func(o: Array) -> bool: return Vector3(o[0], 0, o[2]).distance_to(s[1]) > 4.0):
						spots.append([snappedf(s[1].x, 0.01), 0.0, snappedf(s[1].z, 0.01)])
				all.append([spots.size() * 6.0 + steps[0][0] * 0.4 + walls * 1.2 - open * 0.10 + (6.0 if up else 0.0), at, spots])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	data["posts"] = []
	var taken: Array[Vector3] = []
	for p: Array in all:
		var at: Vector3 = p[1]
		var many_up: int = taken.filter(func(t: Vector3) -> bool: return t.y > 1.0).size()
		if taken.size() < 30 and taken.all(func(t: Vector3) -> bool: return t.distance_to(at) > (4.5 if at.y < 1.0 else 2.6)) and (at.y < 1.0 or many_up < 8):
			taken.append(at)
			data["posts"].append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), p[2]])

## Up in the loft the best corners are beside the top of the ramps: who comes up is only seen when he is a few steps away.
func _corners_up(map: SpiceDepot, data: Dictionary) -> void:
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	for side: float in [-1.0, 1.0]:
		var top: Vector3 = Vector3(side * 5.6, 3.1, -20.7)
		var all: Array = []
		for r: int in int(data["depth"]):
			for c: int in int(data["width"]):
				var at: Vector3 = Vector3(data["x0"] + c * data["step"], BotNav.LOFT, data["z0"] + r * data["step"])
				var far: float = at.distance_to(top)
				if data["up"][r][c] != "1" or BotNav.height_up(at) < 3.1 or far < 2.6 or far > 6.5:
					continue
				var eye: Vector3 = at + Vector3.UP * 1.62
				if not space.intersect_ray(Ray.make(eye, top + Vector3.UP * 1.25)).is_empty():
					continue
				var early: int = 0   # places on the ramp from where he could already be seen
				for x: float in [6.5, 7.5, 8.5, 9.5]:
					var foe: Vector3 = Vector3(side * x, 0.0, -20.7)
					foe.y = BotNav.height_up(foe) + 1.62
					early += 1 if space.intersect_ray(Ray.make(foe, at + Vector3.UP * 1.25)).is_empty() else 0
				all.append([early * 2.0 + absf(far - 4.0) * 0.5, at, top])
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var taken: Array[Vector3] = []
		for p: Array in all:
			if taken.size() < 3 and taken.all(func(t: Vector3) -> bool: return t.distance_to(p[1]) > 2.0):
				taken.append(p[1])
				data["nooks"].append([snappedf(p[1].x, 0.01), BotNav.LOFT, snappedf(p[1].z, 0.01), [[snappedf(top.x, 0.01), 3.0, snappedf(top.z, 0.01)]]])

## How far one can be seen from every cell, 0 to 9: whoever has a short gun keeps to the low numbers.
func _open(map: SpiceDepot, data: Dictionary) -> void:
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	data["open"] = []
	for r: int in int(data["depth"]):
		var row: String = ""
		for c: int in int(data["width"]):
			if data["walk"][r][c] != "1":
				row += "0"
				continue
			var at: Vector3 = Vector3(data["x0"] + c * data["step"], 1.4, data["z0"] + r * data["step"])
			var sum: float = 0.0
			for i: int in 24:
				var hit: Dictionary = space.intersect_ray(Ray.make(at, at + Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 36.0))
				sum += maxf(0.0, (36.0 if hit.is_empty() else at.distance_to(hit["position"])) - 8.0)   # up to eight metres is his own reach
			row += str(mini(9, int(sum / 24.0)))
		data["open"].append(row)

## Good places to wait with a short gun: whoever comes along is only seen when he is a few steps away, and hardly anybody can see one from afar.
func _nooks(map: SpiceDepot, data: Dictionary) -> void:
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var all: Array = []
	for r: int in range(0, int(data["depth"]), 2):
		for c: int in range(0, int(data["width"]), 2):
			if data["walk"][r][c] != "1":
				continue
			var at: Vector3 = Vector3(data["x0"] + c * data["step"], 0.0, data["z0"] + r * data["step"])
			var close: Array = []
			var open: int = 0
			for lane: String in map.paths:
				for p: Vector3 in map.paths[lane]:
					var far: float = at.distance_to(p)
					if far < 2.2 or not space.intersect_ray(Ray.make(at + Vector3.UP * 1.62, p + Vector3.UP * 1.25)).is_empty():
						continue
					if far < 7.5:
						close.append(p)
					elif far > 10.0:
						open += 1
			if close.size() < 3 or absf(at.x) > 24.0:
				continue
			var walls: int = 0
			for i: int in 8:
				var way: Vector3 = Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
				walls += 0 if space.intersect_ray(Ray.make(at + Vector3.UP, at + Vector3.UP + way * 1.4)).is_empty() else 1
			if walls == 0:
				continue
			var spots: Array = []
			for p: Vector3 in close:
				if spots.size() < 3 and spots.all(func(o: Array) -> bool: return Vector3(o[0], 0, o[2]).distance_to(p) > 3.0):
					spots.append([snappedf(p.x, 0.01), 0.0, snappedf(p.z, 0.01)])
			all.append([minf(close.size(), 9.0) * 1.2 - open * 1.1 + walls * 1.4, at, spots])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	data["nooks"] = []
	var taken: Array[Vector3] = []
	for p: Array in all:
		if taken.size() < 26 and taken.all(func(t: Vector3) -> bool: return t.distance_to(p[1]) > 4.0):
			taken.append(p[1])
			data["nooks"].append([snappedf(p[1].x, 0.01), 0.0, snappedf(p[1].z, 0.01), p[2]])
