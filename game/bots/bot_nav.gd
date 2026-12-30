class_name BotNav
extends RefCounted
## Where bots can walk and where they are covered. The grid is traced from the map by tools/blender/export_nav.py: half a metre for each cell.

const HEAD: float = 1.62        # height of the eyes of someone who stands
const LOW: float = 1.18         # and who crouches

var _x0: float
var _z0: float
var _step: float
var _wide: int
var _deep: int
var _walk: PackedByteArray = []
var _high: PackedByteArray = []   # eight ways around a cell in which something as high as the eyes is near
var _low: PackedByteArray = []    # and where it only hides someone who crouches
var _room: PackedByteArray = []   # cells to the nearest thing, up to 3
var _star: AStarGrid2D = AStarGrid2D.new()

func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nav.json"))
	_x0 = data["x0"]
	_z0 = data["z0"]
	_step = data["step"]
	_wide = int(data["width"])
	_deep = int(data["depth"])
	for r: int in _deep:
		var row: String = data["walk"][r]
		for c: int in _wide:
			_walk.append(1 if row.unicode_at(c) == 49 else 0)
		_high.append_array((data["high"][r] as String).hex_decode())
		_low.append_array((data["low"][r] as String).hex_decode())
	_star.region = Rect2i(0, 0, _wide, _deep)
	_star.cell_size = Vector2.ONE
	_star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_star.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_star.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_star.update()
	_room.resize(_walk.size())
	for r: int in _deep:
		for c: int in _wide:
			var i: int = r * _wide + c
			if _walk[i] == 0:
				_star.set_point_solid(Vector2i(c, r))
				continue
			var free: int = 3
			for dr: int in range(-3, 4):
				for dc: int in range(-3, 4):
					var ring: int = maxi(absi(dr), absi(dc))
					if ring - 1 < free and not _ok(c + dc, r + dr):
						free = ring - 1
			_room[i] = free
			# Nobody likes to scrape along a wall.
			_star.set_point_weight_scale(Vector2i(c, r), [2.2, 1.35, 1.0, 1.0][free])

func _ok(c: int, r: int) -> bool:
	return c >= 0 and r >= 0 and c < _wide and r < _deep and _walk[r * _wide + c] == 1

func cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi((at.x - _x0) / _step), roundi((at.z - _z0) / _step))

func place(c: Vector2i) -> Vector3:
	return Vector3(_x0 + c.x * _step, 0.0, _z0 + c.y * _step)

## Metres of free floor around a place, at least.
func room(at: Vector3) -> float:
	var c: Vector2i = cell(at)
	return _room[c.y * _wide + c.x] * _step if _ok(c.x, c.y) else 0.0

func can_stand(at: Vector3) -> bool:
	var c: Vector2i = cell(at)
	return _ok(c.x, c.y)

## The nearest cell where someone can stand.
func nearest(at: Vector3) -> Vector2i:
	var c: Vector2i = cell(at)
	if _ok(c.x, c.y):
		return c
	for ring: int in range(1, 9):
		var best: Vector2i = Vector2i(-1, -1)
		var close: float = 1e9
		for dr: int in range(-ring, ring + 1):
			for dc: int in range(-ring, ring + 1):
				if maxi(absi(dr), absi(dc)) == ring and _ok(c.x + dc, c.y + dr):
					var far: float = place(Vector2i(c.x + dc, c.y + dr)).distance_squared_to(Vector3(at.x, 0, at.z))
					if far < close:
						close = far
						best = Vector2i(c.x + dc, c.y + dr)
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

## Places to walk to, one after the other, with straight pieces as long as the floor allows. Empty: no way there.
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a: Vector2i = nearest(from)
	var b: Vector2i = nearest(to)
	var out: PackedVector3Array = []
	if a.x < 0 or b.x < 0:
		return out
	var cells: Array[Vector2i] = _star.get_id_path(a, b)
	if cells.is_empty():
		return out
	var here: Vector2i = cells[0]
	for i: int in range(2, cells.size()):
		if not straight(here, cells[i]):
			here = cells[i - 1]
			out.append(place(here))
	out.append(place(cells[cells.size() - 1]))
	return out

## Can someone walk straight from one cell to another, without brushing along a wall?
func straight(a: Vector2i, b: Vector2i) -> bool:
	var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for i: int in range(1, n):
		var p: Vector2 = Vector2(a).lerp(Vector2(b), float(i) / n)
		var c: Vector2i = Vector2i(p.round())
		if not _ok(c.x, c.y) or (_room[c.y * _wide + c.x] < 1 and i < n - 2 and i > 2):
			return false
	return true

static func length_of(line: PackedVector3Array, from: Vector3) -> float:
	var sum: float = 0.0
	for p: Vector3 in line:
		sum += Vector2(p.x - from.x, p.z - from.z).length()
		from = p
	return sum

## Places near by where something stands between a person and the danger, the nearest first: [place, crouched].
## Only the map's outline is asked here. Whoever goes there still has to check with a ray.
func covers(at: Vector3, danger: Vector3, within: float) -> Array:
	var c: Vector2i = nearest(at)
	var found: Array = []
	var n: int = int(within / _step)
	for dr: int in range(-n, n + 1):
		for dc: int in range(-n, n + 1):
			if dr * dr + dc * dc > n * n or not _ok(c.x + dc, c.y + dr):
				continue
			var i: int = (c.y + dr) * _wide + c.x + dc
			if _high[i] == 0 and _low[i] == 0:
				continue
			var here: Vector3 = place(Vector2i(c.x + dc, c.y + dr))
			var to: Vector3 = danger - here
			var k: int = posmod(roundi(atan2(to.z, to.x) / (PI * 0.25)), 8)
			var high: bool = _high[i] & (1 << k) != 0
			if not high and _low[i] & (1 << k) == 0:
				continue
			var far: float = here.distance_to(Vector3(at.x, 0, at.z))
			# Not towards the danger, and rather a thing that hides the whole body.
			var score: float = far + (0.0 if high else 1.5) + maxf(0.0, 5.0 - to.length()) * 3.0
			if (here - at).dot(danger - at) > 0.0:
				score += far * 0.8
			found.append([score, here, not high])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.slice(0, 8).map(func(f: Array) -> Array: return [f[1], f[2]])
