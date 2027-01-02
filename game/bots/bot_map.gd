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

const SHOWS: float = 0.5          # from here on somebody who stands there is seen
const NOOK: int = 12             # so few hidden places together are only a dead end: nobody comes out of there
const BESIDE: float = 0.30       # two ways out nearer together than this, in radians, are looked at as one
var _opens: Dictionary = {}      # place -> the places in its view behind which something begins

## All the ways out of a hiding place that show from here, the nearest to him first: [the last hidden place, the first that shows, metres he
## has to walk to it]. Nothing, when he would stand in view already. most: metres that he may have gone meanwhile.
func exits(from: int, here: int, most: float = 12.0) -> Array[Array]:
	var found: Array[Array] = []
	if seen(here, from) >= SHOWS or from == here:
		return found
	var gone: Dictionary = {from: 0.0}
	var next: PackedInt32Array = [from]
	while not next.is_empty():
		var u: int = next[0]
		next.remove_at(0)
		for v: int in links[u]:
			var way: float = float(gone[u]) + at[u].distance_to(at[v])
			if way > most or gone.has(v):
				continue
			gone[v] = way
			if seen(here, v) >= SHOWS or v == here:
				found.append([u, v, way])
			else:
				next.append(v)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var out: Array[Array] = []
	for e: Array in found:
		var to: Vector3 = (at[e[1]] - at[here]) * Vector3(1, 0, 1)
		if out.all(func(o: Array) -> bool: return to.angle_to((at[o[1]] - at[here]) * Vector3(1, 0, 1)) > BESIDE):
			out.append(e)
	return out

## The places in view from here at which somebody can appear. What ends at a wall is not among them, and no corner that leads nowhere.
func openings(here: int) -> PackedInt32Array:
	if _opens.has(here):
		return _opens[here]
	var out: PackedInt32Array = []
	var done: Dictionary = {}
	for i: int in _n:
		if done.has(i) or seen(here, i) >= SHOWS:
			continue
		var all: PackedInt32Array = [i]
		var rim: Dictionary = {}
		done[i] = true
		var k: int = 0
		while k < all.size():
			for v: int in links[all[k]]:
				if seen(here, v) >= SHOWS:
					rim[v] = true
				elif not done.has(v):
					done[v] = true
					all.append(v)
			k += 1
		if all.size() >= NOOK:
			for v: int in rim:
				if not out.has(v) and v != here:
					out.append(v)
	_opens[here] = out
	return out

## All of it behind the loading screen: nobody has to work it out in the middle of a fight.
func learn() -> void:
	for i: int in _n:
		openings(i)

## The open sides of a place: where somebody who comes from that base shows first, who has kept out of sight until then. Each is
## {way: radians, at: the first place in view, from: the last hidden one, far: metres he has to walk from his base to get there}, the nearest to
## the base first. What is open only towards the own side is not among them.
func sides(here: int, team: String) -> Array[Dictionary]:
	return _sides[team][here]

const ONE_SIDE: float = 0.55     # radians: what is nearer together than this can be watched with one look
var _sides: Dictionary = {}      # team that comes -> for each place its open sides
func learn_sides(team: String, base: PackedInt32Array) -> void:
	var all: Array[Array] = []
	for i: int in _n:
		all.append(_find_sides(i, base))
	_sides[team] = all

func _find_sides(here: int, base: PackedInt32Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gone: PackedFloat32Array = []
	gone.resize(_n)
	gone.fill(1e9)
	var next: PackedInt32Array = []
	var row: int = here * _n
	var edges: Array = []
	for b: int in base:
		if b != here and _sees[row + b] >= 2:
			edges.append([0.0, b, b])   # he can look into their base
		elif b != here:
			gone[b] = 0.0
			next.append(b)
	# Outwards from their base over the places that cannot be seen from here. Where the first one in view comes, there he shows.
	var k: int = 0
	while k < next.size():
		var u: int = next[k]
		k += 1
		for v: int in links[u]:
			var way: float = gone[u] + _far[u * _n + v]
			if v == here or _sees[row + v] >= 2:
				edges.append([way, v, u])
			elif way < gone[v] - 0.1:
				gone[v] = way
				next.append(v)
	edges.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in edges:
		var to: Vector3 = (at[e[1] if e[1] != here else e[2]] - at[here]) * Vector3(1, 0, 1)
		if to.length() < 0.5:
			continue
		var a: float = atan2(to.x, to.z)
		if out.all(func(s: Dictionary) -> bool: return absf(angle_difference(s["way"], a)) > ONE_SIDE):
			out.append({"way": a, "at": e[1], "from": e[2], "far": e[0]})
	return out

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
