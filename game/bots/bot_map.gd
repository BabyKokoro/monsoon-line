class_name BotMap
extends RefCounted
## The map as somebody knows it who has played on it: some two hundred places about three metres apart, which of them lie next to each other, how
## far it is from one to the other, and from where which can be seen. Made from the real map by tools/dev/ground.gd. The fine steps are in BotNav.

const FILE: String = "res://assets/ground.json"
var at: PackedVector3Array = []          # the places
var links: Array[PackedInt32Array] = []  # and those next to each
var lofts: PackedInt32Array = []         # the places upstairs
var _n: int = 0
var _sees: PackedByteArray = []          # 0 to 4: how much of one place can be seen from another
var _next: PackedByteArray = []          # the next place on the shortest way
var _far: PackedByteArray = []           # metres to walk, 255 at most
var _owner: PackedByteArray = []         # the place to which each cell of the grid belongs, on the ground
var _owner_up: PackedByteArray = []      # and on the upper floor
var _star: AStar3D = AStar3D.new()
var nav: BotNav

func _init(ways: BotNav) -> void:
	nav = ways
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for p: Array in data["at"]:
		at.append(Vector3(p[0], p[1], p[2]))
	_n = at.size()
	for i: int in _n:
		if at[i].y > 2.4:
			lofts.append(i)
	for l: Array in data["links"]:
		links.append(PackedInt32Array(l))
	_sees = Marshalls.base64_to_raw(data["sees"])
	_next = Marshalls.base64_to_raw(data["next"])
	_far = Marshalls.base64_to_raw(data["far"])
	_owner = Marshalls.base64_to_raw(data["owner"])
	_owner_up = Marshalls.base64_to_raw(data["owner_up"])
	for i: int in _n:
		_star.add_point(i, at[i])
	for i: int in _n:
		for k: int in links[i]:
			_star.connect_points(i, k)

func size() -> int:
	return _n

## The place where somebody is.
func of(where: Vector3) -> int:
	var c: Vector2i = nav.nearest(where)
	if c.x < 0:
		return 0
	return (_owner_up if nav.is_up(where) else _owner)[c.y * nav._wide + c.x]

## How much of one place somebody sees who stands on another: 0 nothing to 1 all of it.
func seen(from: int, to: int) -> float:
	return _sees[from * _n + to] * 0.25

## Metres to walk from one place to another.
func walk(from: int, to: int) -> float:
	return _far[from * _n + to]

func step(from: int, to: int) -> int:
	return _next[from * _n + to]

## Places on a way between two, the first and the last among them. weigh: what each place costs, 1 for nothing special.
func route(from: int, to: int, weigh: PackedFloat32Array) -> PackedInt32Array:
	for i: int in _n:
		_star.set_point_weight_scale(i, maxf(1.0, weigh[i]))
	var out: PackedInt32Array = []
	for i: int in _star.get_id_path(from, to):
		out.append(i)
	return out

## Somebody comes from a hidden place to this one: the last place on his way that cannot be seen from here, and the first that can. That is where
## his head shows first. [-1, -1]: he would be in view all along.
func edge(from: int, here: int) -> Array[int]:
	var now: int = from
	for i: int in 60:
		if now == here:
			return [-1, -1]
		var then: int = step(now, here)
		if seen(here, then) >= 0.5 or then == here:
			if seen(here, now) < 0.5:
				return [now, then]
			return [-1, now]
		now = then
	return [-1, -1]
