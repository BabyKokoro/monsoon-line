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
var _star_shy: AStarGrid2D = AStarGrid2D.new()   # the same floor, for those who would rather not be seen from afar
var _open: PackedByteArray = []   # how far one can be seen from a cell, 0 to 9
# The upper floor: the loft and its two ramps, on the same grid.
var _walk_up: PackedByteArray = []
var _room_up: PackedByteArray = []
var _star_up: AStarGrid2D = AStarGrid2D.new()
var posts: Array[Dictionary] = []   # places to wait with a rifle: {at, spots}
var nooks: Array[Dictionary] = []   # and with a short gun
const LOFT: float = 3.2
const RAMP: Vector3 = Vector3(5.42, 10.42, -19.6)   # from where to where to each side, and north of which line
const GATE_DOWN: Vector3 = Vector3(10.7, 0.0, -20.7)  # where the ramps meet the ground, on both sides
const GATE_UP: Vector3 = Vector3(10.0, 0.27, -20.7)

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
	for r: int in _deep:
		var row: String = data["up"][r]
		for c: int in _wide:
			_walk_up.append(1 if row.unicode_at(c) == 49 else 0)
	for p: Array in data.get("nooks", []):
		nooks.append({"at": Vector3(p[0], p[1], p[2]), "spots": (p[3] as Array).map(func(s: Array) -> Vector3: return Vector3(s[0], s[1], s[2]))})
	for p: Array in data["posts"]:
		posts.append({"at": Vector3(p[0], p[1], p[2]), "spots": (p[3] as Array).map(func(s: Array) -> Vector3: return Vector3(s[0], s[1], s[2]))})
	_room = _prepare(_star, false)
	_room_up = _prepare(_star_up, true)
	_prepare(_star_shy, false)
	for r: int in _deep:
		var row: String = data["open"][r]
		for c: int in _wide:
			_open.append(row.unicode_at(c) - 48)
			if _ok(c, r):
				_star_shy.set_point_weight_scale(Vector2i(c, r), _star.get_point_weight_scale(Vector2i(c, r)) * (1.0 + 0.45 * _open[r * _wide + c]))

func _prepare(star: AStarGrid2D, up: bool) -> PackedByteArray:
	star.region = Rect2i(0, 0, _wide, _deep)
	star.cell_size = Vector2.ONE
	star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	star.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	star.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	star.update()
	var room: PackedByteArray = []
	room.resize(_walk.size())
	for r: int in _deep:
		for c: int in _wide:
			if not _ok(c, r, up):
				star.set_point_solid(Vector2i(c, r))
				continue
			var free: int = 3
			for dr: int in range(-3, 4):
				for dc: int in range(-3, 4):
					var ring: int = maxi(absi(dr), absi(dc))
					if ring - 1 < free and not _ok(c + dc, r + dr, up):
						free = ring - 1
			room[r * _wide + c] = free
			# Nobody likes to scrape along a wall.
			star.set_point_weight_scale(Vector2i(c, r), [2.2, 1.35, 1.0, 1.0][free])
	return room

## How high the upper floor is at a place: the ramps rise from the ground to the loft.
static func height_up(at: Vector3) -> float:
	if at.z > RAMP.z or absf(at.x) <= RAMP.x:
		return LOFT
	return LOFT * clampf((RAMP.y - absf(at.x)) / (RAMP.y - RAMP.x), 0.0, 1.0)

## Is somebody at this place on the upper floor? On the foot of a ramp there is no other one.
func is_up(at: Vector3) -> bool:
	if absf(at.x) > 10.6 or at.z > -14.0:
		return false
	var c: Vector2i = cell(at)
	return at.y > 2.4 or (_ok(c.x, c.y, true) and (at.y > 0.6 or not _ok(c.x, c.y)))

## A place that was only heard or guessed, put onto the floor it belongs to.
func settle(at: Vector3) -> Vector3:
	at.y = LOFT if at.y > 2.9 and absf(at.x) < 5.6 and at.z < -14.0 and at.z > -22.0 else 0.0
	return at

func floor_at(at: Vector3) -> float:
	return height_up(at) if is_up(at) else 0.0

## How steep the floor is there: metres up for a metre along x.
func grade_at(at: Vector3) -> float:
	return -signf(at.x) * LOFT / (RAMP.y - RAMP.x) if at.z < RAMP.z and absf(at.x) > RAMP.x and absf(at.x) < RAMP.y and is_up(at) else 0.0

func _ok(c: int, r: int, up: bool = false) -> bool:
	return c >= 0 and r >= 0 and c < _wide and r < _deep and (_walk_up if up else _walk)[r * _wide + c] == 1

func cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi((at.x - _x0) / _step), roundi((at.z - _z0) / _step))

func place(c: Vector2i, up: bool = false) -> Vector3:
	var at: Vector3 = Vector3(_x0 + c.x * _step, 0.0, _z0 + c.y * _step)
	if up:
		at.y = height_up(at)
	return at

## From how far one can be seen there: 0 between walls, 9 out in the open.
func openness(at: Vector3) -> int:
	var c: Vector2i = cell(at)
	return _open[c.y * _wide + c.x] if _ok(c.x, c.y) else 0

## Metres of free floor around a place, at least.
func room(at: Vector3) -> float:
	var c: Vector2i = cell(at)
	var up: bool = is_up(at)
	return (_room_up if up else _room)[c.y * _wide + c.x] * _step if _ok(c.x, c.y, up) else 0.0

func can_stand(at: Vector3) -> bool:
	var c: Vector2i = cell(at)
	return _ok(c.x, c.y, is_up(at))

## The nearest cell where someone can stand.
func nearest(at: Vector3) -> Vector2i:
	var c: Vector2i = cell(at)
	var up: bool = is_up(at)
	if _ok(c.x, c.y, up):
		return c
	for ring: int in range(1, 9):
		var best: Vector2i = Vector2i(-1, -1)
		var close: float = 1e9
		for dr: int in range(-ring, ring + 1):
			for dc: int in range(-ring, ring + 1):
				if maxi(absi(dr), absi(dc)) == ring and _ok(c.x + dc, c.y + dr, up):
					var far: float = place(Vector2i(c.x + dc, c.y + dr)).distance_squared_to(Vector3(at.x, 0, at.z))
					if far < close:
						close = far
						best = Vector2i(c.x + dc, c.y + dr)
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)

## Places to walk to, one after the other, with straight pieces as long as the floor allows. Empty: no way there.
func way(from: Vector3, to: Vector3, shy: bool = false) -> PackedVector3Array:
	var up: bool = is_up(from)
	if up == is_up(to):
		return _line(from, to, up, shy)
	# Over one of the two ramps, whichever is shorter.
	var best: PackedVector3Array = []
	var least: float = 1e9
	for side: float in [-1.0, 1.0]:
		var low: Vector3 = GATE_DOWN * Vector3(side, 1, 1)
		var high: Vector3 = GATE_UP * Vector3(side, 1, 1)
		var first: PackedVector3Array = _line(from, high if up else low, up, shy)
		var then: PackedVector3Array = _line(low if up else high, to, not up, shy)
		if first.is_empty() or then.is_empty():
			continue
		first.append(low if up else high)
		first.append_array(then)
		var far: float = length_of(first, from)
		if far < least:
			least = far
			best = first
	return best

func _line(from: Vector3, to: Vector3, up: bool, shy: bool = false) -> PackedVector3Array:
	var a: Vector2i = nearest(from)
	var b: Vector2i = nearest(to)
	var out: PackedVector3Array = []
	if a.x < 0 or b.x < 0:
		return out
	var cells: Array[Vector2i] = (_star_up if up else _star_shy if shy else _star).get_id_path(a, b)
	if cells.is_empty():
		return out
	var here: Vector2i = cells[0]
	var most: int = 9   # a short cut must not lead over more open ground than the way itself
	for i: int in range(2, cells.size()):
		if shy and not up:
			most = _most_open(cells, i)
		if not straight(here, cells[i], up, most):
			here = cells[i - 1]
			out.append(place(here, up))
	out.append(place(cells[cells.size() - 1], up))
	return out

func _most_open(cells: Array[Vector2i], i: int) -> int:
	var most: int = 0
	for k: int in range(maxi(0, i - 5), i + 1):
		most = maxi(most, _open[cells[k].y * _wide + cells[k].x])
	return most + 1

## Can someone walk straight from one cell to another, without brushing along a wall?
func straight(a: Vector2i, b: Vector2i, up: bool = false, most: int = 9) -> bool:
	var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	var room: PackedByteArray = _room_up if up else _room
	for i: int in range(1, n):
		var p: Vector2 = Vector2(a).lerp(Vector2(b), float(i) / n)
		var c: Vector2i = Vector2i(p.round())
		if most < 9 and _open[c.y * _wide + c.x] > most:
			return false
		if not _ok(c.x, c.y, up) or (room[c.y * _wide + c.x] < 1 and i < n - 2 and i > 2):
			return false
	return true

## The same for two places on the same floor.
func free_way(from: Vector3, to: Vector3) -> bool:
	var up: bool = is_up(from)
	return up == is_up(to) and can_stand(to) and straight(nearest(from), cell(to), up)

static func length_of(line: PackedVector3Array, from: Vector3) -> float:
	var sum: float = 0.0
	for p: Vector3 in line:
		sum += Vector2(p.x - from.x, p.z - from.z).length()
		from = p
	return sum

## Places with as little open round them as possible: in a corner, against a wall. {at, open}, worked out once.
var _dens: Array[Dictionary] = []
func dens_near(at: Vector3, within: float) -> Array[Vector3]:
	if _dens.is_empty():
		_find_dens()
	var found: Array = []
	for d: Dictionary in _dens:
		var far: float = (d["at"] as Vector3).distance_to(Vector3(at.x, 0, at.z))
		if far < within:
			found.append([far * 0.6 + float(d["open"]), d["at"]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[Vector3] = []
	for f: Array in found.slice(0, 7):
		out.append(f[1])
	return out

func _find_dens() -> void:
	var all: Array = []
	for r: int in _deep:
		for c: int in _wide:
			var i: int = r * _wide + c
			if not _ok(c, r) or _room[i] > 1:
				continue
			var walls: int = 0
			for k: int in 8:
				walls += 1 if _high[i] & (1 << k) != 0 else 0
			if walls >= 3 and _open[i] <= 5:
				all.append([0.8 * _open[i] + 0.8 * (8 - walls), place(Vector2i(c, r))])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for a: Array in all:
		if _dens.all(func(d: Dictionary) -> bool: return (d["at"] as Vector3).distance_to(a[1]) > 1.6):
			_dens.append({"at": a[1], "open": a[0]})

## Places near by where something stands between a person and the danger, the nearest first: [place, crouched].
## Only the map's outline is asked here. Whoever goes there still has to check with a ray.
func covers(at: Vector3, danger: Vector3, within: float) -> Array:
	if is_up(at):
		return []   # the loft has its walls; nothing else was traced up there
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
