extends SceneTree
## Makes game/assets/ground.json from the real map and nav.json: the places that bots think in, see BotMap. Run it after nav_trim.gd.
## Run: cp tools/dev/ground.gd game/_ground.gd; $GODOT --headless --path game -s res://_ground.gd; rm game/_ground.gd*
const APART: float = 2.75
var nav: BotNav
var at: PackedVector3Array = []
var up: Array[bool] = []
func _initialize() -> void: go()

## Every cell of a floor that somebody can reach: a few lie shut in between crates.
var _all: Dictionary = {}
func cells(high: bool) -> Array[Vector2i]:
	if not _all.has(high):
		var first: Vector2i = nav.nearest(Vector3(0, BotNav.LOFT if high else 0.0, -18.0 if high else 2.0))
		var got: Dictionary = {first: true}; var open: Array[Vector2i] = [first]
		while not open.is_empty():
			var c: Vector2i = open.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if nav._ok(c.x + d.x, c.y + d.y, high) and not got.has(c + d): got[c + d] = true; open.append(c + d)
		var out: Array[Vector2i] = []
		for r: int in nav._deep:
			for c: int in nav._wide:
				if got.has(Vector2i(c, r)): out.append(Vector2i(c, r))
		_all[high] = out
	return _all[high]

## Which place is nearest on foot, for every cell of a floor.
func owners(high: bool) -> PackedByteArray:
	var own: PackedByteArray = []; own.resize(nav._wide * nav._deep); own.fill(0)
	var far: PackedFloat32Array = []; far.resize(own.size()); far.fill(1e9)
	var open: Array[Vector2i] = []
	for i: int in at.size():
		if up[i] != high: continue
		var c: Vector2i = nav.cell(at[i])
		own[c.y * nav._wide + c.x] = i; far[c.y * nav._wide + c.x] = 0.0; open.append(c)
	while not open.is_empty():
		var then: Array[Vector2i] = []
		for c: Vector2i in open:
			var i: int = c.y * nav._wide + c.x
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var k: Vector2i = c + d; var j: int = k.y * nav._wide + k.x
				if not nav._ok(k.x, k.y, high) or (d.x != 0 and d.y != 0 and not (nav._ok(c.x + d.x, c.y, high) and nav._ok(c.x, c.y + d.y, high))): continue
				var f: float = far[i] + Vector2(d).length()
				if f < far[j] - 0.001: far[j] = f; own[j] = own[i]; then.append(k)
		open = then
	return own

func go() -> void:
	var map: SpiceDepot = SpiceDepot.new()
	root.add_child(map)
	for i: int in 5: await physics_frame
	nav = BotNav.new()
	for high: bool in [false, true]:
		var all: Array[Vector2i] = cells(high)
		var room: PackedByteArray = nav._room_up if high else nav._room
		for least: int in [3, 2, 1, 0]:   # in the middle of the ways first
			for c: Vector2i in all:
				if room[c.y * nav._wide + c.x] < least: continue
				var p: Vector3 = nav.place(c, high)
				var free: bool = true
				for i: int in at.size():
					if up[i] == high and (at[i] * Vector3(1, 0, 1)).distance_to(p * Vector3(1, 0, 1)) < APART: free = false; break
				if free and not (high and nav.height_up(p) < 0.6): at.append(p); up.append(high)
	var n: int = at.size()
	print("PLACES ", n)
	assert(n < 255)
	var own: PackedByteArray = owners(false); var own_up: PackedByteArray = owners(true)
	# Next to each other: where their ground touches. And the two ramps.
	var links: Array = []; for i: int in n: links.append({})
	for high: bool in [false, true]:
		var o: PackedByteArray = own_up if high else own
		for c: Vector2i in cells(high):
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if nav._ok(c.x + d.x, c.y + d.y, high):
					var a: int = o[c.y * nav._wide + c.x]; var b: int = o[(c.y + d.y) * nav._wide + c.x + d.x]
					if a != b: links[a][b] = true; links[b][a] = true
	for s: float in [1.0, -1.0]:
		var low: Vector2i = nav.nearest(Vector3(BotNav.GATE_DOWN.x * s, 0.0, BotNav.GATE_DOWN.z)); var top: Vector3 = Vector3(BotNav.GATE_UP.x * s, 0.0, BotNav.GATE_UP.z)
		var a: int = own[low.y * nav._wide + low.x]; var b: int = -1
		for i: int in n:
			if up[i] and (b < 0 or Vector2(at[i].x - top.x, at[i].z - top.z).length() < Vector2(at[b].x - top.x, at[b].z - top.z).length()): b = i
		links[a][b] = true; links[b][a] = true
	var far: PackedFloat32Array = []; far.resize(n * n); far.fill(1e9)
	var next: PackedByteArray = []; next.resize(n * n)
	for i: int in n:
		far[i * n + i] = 0.0; next[i * n + i] = i
		for k: int in links[i]:
			far[i * n + k] = maxf(at[i].distance_to(at[k]), BotNav.length_of(nav.way(at[i], at[k]), at[i])); next[i * n + k] = k
	for k: int in n:
		for i: int in n:
			var ik: float = far[i * n + k]
			if ik > 1e8: continue
			for j: int in n:
				if ik + far[k * n + j] < far[i * n + j]: far[i * n + j] = ik + far[k * n + j]; next[i * n + j] = next[i * n + k]
	var lost: int = 0; var longest: float = 0.0
	var metres: PackedByteArray = []; metres.resize(n * n)
	for i: int in n * n:
		lost += 1 if far[i] > 1e8 else 0; longest = maxf(longest, far[i] if far[i] < 1e8 else 0.0); metres[i] = mini(255, roundi(far[i]))
	# What can be seen from where: five points of the other place, at the height of a head.
	var points: Array = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new(); rng.seed = 3
	for i: int in n:
		var mine: Array[Vector3] = [at[i]]
		var of: Array[Vector2i] = []
		for c: Vector2i in cells(up[i]):
			if (own_up if up[i] else own)[c.y * nav._wide + c.x] == i: of.append(c)
		for k: int in 3: mine.append(nav.place(of[rng.randi() % of.size()], up[i]))
		points.append(mine)
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var sees: PackedByteArray = []; sees.resize(n * n)
	for i: int in n:
		for j: int in n:
			var much: int = 0
			for p: Vector3 in points[j]:
				if space.intersect_ray(Ray.make(at[i] + Vector3.UP * 1.62, p + Vector3.UP * 1.5)).is_empty(): much += 1
			sees[i * n + j] = 4 if i == j else much
	var f: FileAccess = FileAccess.open("res://assets/ground.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"at": Array(at).map(func(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]), "links": links.map(func(l: Dictionary) -> Array: return l.keys()), "sees": Marshalls.raw_to_base64(sees), "next": Marshalls.raw_to_base64(next), "far": Marshalls.raw_to_base64(metres), "owner": Marshalls.raw_to_base64(own), "owner_up": Marshalls.raw_to_base64(own_up)}))
	f.close()
	var views: int = 0
	for v: int in sees: views += 1 if v >= 2 else 0
	print("GROUND %d places, %d without a way, %.0f m the longest, %.0f others in view of each" % [n, lost, longest, float(views) / n])
	quit()
