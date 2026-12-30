class_name FxMarks
extends FxGlass
## What a round, a blade or a body leaves behind: holes, scratches, dust, sparks and blood.

const CELLS: Dictionary = {"stone": [0, 1], "brick": [2, 2], "wood": [4, 5], "metal": [6, 7], "glass": [8, 8], "soft": [9, 9]}
const SIZES: Dictionary = {"stone": 0.29, "brick": 0.28, "wood": 0.27, "metal": 0.21, "glass": 0.62, "soft": 0.13}

var blood: bool = true
var _recent: Array = []
var _bits: MultiMesh = MultiMesh.new()
var _pools: Array = []
var _drips: Array = []

func bullet(hit: Dictionary, dir: Vector3, loud: bool = true) -> void:
	if _is_air(hit):
		return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var kind: String = map.kind_of(hit)
	var light: Color = map.light_at(hit)
	var cells: Array = CELLS[kind]
	var turn: float = randf_range(-0.12, 0.12) if kind == "wood" else randf() * TAU
	if kind == "wood" and absf(normal.y) < 0.9:
		turn += PI * 0.5
	var tint: Color = Color(0.9, 0.95, 1.0) if kind == "glass" else light
	# A round in the shade goes through the thin steel and finds the bulb.
	var bulb: int = map.bulb_at(point)
	if bulb >= 0:
		break_lamp(bulb, loud)
	if kind == "glass":
		if map.surface_of(hit) == "lamp":
			return
		if map.surface_of(hit) != "window" or not map.is_open(point):
			_shatter(hit, dir, loud)
		return
	_stamp(cells[randi() % 2], point, normal, _fit(point, normal, SIZES[kind] * randf_range(0.85, 1.2)), turn, tint)
	# A third hit close together breaks the surface open.
	if kind in ["stone", "brick"]:
		var close: int = 0
		for r: Array in _recent:
			if (r[0] as Vector3).distance_to(point) < 0.32:
				close += 1
		_recent.push_front([point])
		if _recent.size() > 24:
			_recent.pop_back()
		if close == 2 or close == 6:
			_stamp(3, point, normal, _fit(point, normal, randf_range(0.55, 0.75)), randf() * TAU, light * (Color(0.95, 0.62, 0.5) if kind == "brick" else Color.WHITE))
			_burst(point, normal, 9, "chip", light)
	match kind:
		"metal":
			_burst(point, normal, 8, "spark", Color.WHITE)
			_puff(point, normal, Color(0.42, 0.42, 0.42, 0.28), 0.10, 0.35)
		"wood":
			_burst(point, normal, 6, "splinter", light)
			_puff(point, normal, Color(0.46 * light.r, 0.33 * light.g, 0.22 * light.b, 0.45), 0.14, 0.5)
		"soft":
			_puff(point, normal, Color(0.55 * light.r, 0.42 * light.g, 0.24 * light.b, 0.5), 0.16, 0.5)
		_:
			var dust: Color = Color(0.50, 0.30, 0.22) if kind == "brick" else Color(0.56, 0.53, 0.48)
			dust = Color(dust.r * light.r, dust.g * light.g, dust.b * light.b, 0.62)
			_burst(point, normal, 6, "chip", light * Color(dust.r, dust.g, dust.b) * 2.0)
			for i: int in 3:
				_puff(point, (normal + _random() * 0.5).normalized(), dust, 0.12 + i * 0.05, 0.55 + i * 0.2)
	if loud:
		sounds.at("hit_" + ("stone" if kind == "brick" else kind), point, -7.0, 4.0, 34.0)

## A blade leaves a scratch along its way, or a short cut where the point went in. It never leaves a bullet hole.
func blade(hit: Dictionary, dir: Vector3, across: Vector3, stab: bool) -> void:
	if _is_air(hit):
		return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var kind: String = map.kind_of(hit)
	var light: Color = map.light_at(hit)
	if kind == "glass" and stab:
		_shatter(hit, dir, true)
		return
	var row: int = {"stone": 0, "brick": 0, "wood": 1, "metal": 2, "glass": 2, "soft": 3}[kind]
	var up: Vector3 = Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
	var b: Basis = Basis.looking_at(-normal, up)
	var along: Vector3 = across - normal * across.dot(normal)
	var turn: float = atan2(along.dot(b.y), along.dot(b.x)) if along.length() > 0.05 else 0.0
	var size: float = randf_range(0.30, 0.36) if stab else randf_range(0.42, 0.56)
	var tint: Color = light
	if kind == "brick":
		tint = light * Color(1.0, 0.70, 0.58)
	elif kind == "glass":
		tint = Color(0.95, 0.98, 1.0)
	_stamp(16 + row + (4 if stab else 0), point, normal, size * 0.8 if kind == "glass" else _fit(point, normal, size), turn, tint, 0.6 if kind == "glass" else 1.0)
	var away: Vector3 = (normal + along.normalized() * (0.0 if stab else 0.9)).normalized()
	match kind:
		"metal":
			_burst(point, away, 7 if stab else 10, "spark", Color.WHITE)
		"wood":
			_burst(point, away, 5, "splinter", light)
		"soft":
			_puff(point, normal, Color(0.55 * light.r, 0.42 * light.g, 0.24 * light.b, 0.4), 0.08, 0.4)
		"glass":
			pass
		_:
			var dust: Color = Color(0.50, 0.30, 0.22) if kind == "brick" else Color(0.56, 0.53, 0.48)
			_burst(point, away, 4, "chip", light * Color(dust.r, dust.g, dust.b) * 2.0)
			_burst(point, away, 3, "spark", Color.WHITE)
			_puff(point, away, Color(dust.r * light.r, dust.g * light.g, dust.b * light.b, 0.40), 0.07, 0.4)
	var sort: String = "stone" if kind == "brick" else kind
	sounds.at("knife_" + sort + ("_stab" if stab and sort in ["stone", "wood", "metal"] else ""), point, -2.0, 4.0, 28.0)

## A blade in a body. A cut throws a thin line of drops along its way; a stab bleeds straight down when the blade comes out.
func gash(point: Vector3, dir: Vector3, across: Vector3, stab: bool, head: bool) -> void:
	sounds.at("knife_head" if head else ("knife_flesh_stab" if stab else "knife_flesh"), point, 1.0 if head else 0.0, 6.0, 34.0)
	if not blood:
		_puff(point, -dir, Color(0.5, 0.48, 0.45, 0.4), 0.10, 0.35)
		return
	var red: Color = Color(0.20, 0.006, 0.006)
	if stab:
		for i: int in 14:
			_emit(point - dir * 0.03, (-dir * randf_range(0.2, 1.3) + _random() * 0.35 + Vector3.DOWN * randf_range(0.0, 0.8)), randf_range(0.35, 0.8), randf_range(0.010, 0.024), 0.0, red, 9.8, true, 0.4)
		_puff(point, -dir, Color(0.26, 0.012, 0.012, 0.30), 0.03, 0.22)
	else:
		for i: int in 16:
			var k: float = i / 15.0
			_emit(point + across * lerpf(-0.09, 0.09, k), across * lerpf(1.2, 4.2, k) + _random() * 0.45 + Vector3.UP * randf_range(0.0, 0.7), randf_range(0.3, 0.7), randf_range(0.007, 0.018), 0.0, red, 9.8, true, 0.5)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in (4 if stab or head else 3):
		var way: Vector3 = (Vector3.DOWN + (_random() * 0.35 if stab else across * randf_range(0.2, 0.9) + _random() * 0.12)).normalized()
		var hit: Dictionary = space.intersect_ray(Ray.make(point, point + way * 2.6))
		if not hit.is_empty():
			_stain(hit, way, randf_range(0.14, 0.24) * (1.4 if i == 0 else 1.0), false)

## A blade over a steel helmet: sparks along the way and a scraping ring.
func scrape(point: Vector3, dir: Vector3, across: Vector3, stab: bool) -> void:
	sounds.at("knife_metal_stab" if stab else "knife_metal", point, 1.0, 7.0, 40.0)
	for i: int in 14:
		_emit(point, (across * randf_range(0.5, 5.5) if not stab else _random() * 3.0) - dir * randf_range(0.5, 2.0) + _random() * 0.9 + Vector3.UP * 0.6, randf_range(0.10, 0.30), randf_range(0.006, 0.013), 0.0, Color(1.0, randf_range(0.65, 0.9), 0.35), 9.0, true, 1.4)

## Something falls into the sea: a column of drops, and a ring of foam that spreads.
func splash(at: Vector3, size: float) -> void:
	sounds.at("splash" if size > 0.8 else "splash_small", at, 2.0 if size > 0.8 else -2.0, 7.0, 60.0)
	var foam: Color = Color(0.86, 0.80, 0.76, 0.75)
	for i: int in int(10 + 10 * size):
		_emit(at, (Vector3.UP * randf_range(1.6, 4.4) + _random() * 0.9) * sqrt(size), randf_range(0.45, 0.95), randf_range(0.02, 0.045) * size, 0.0, foam, 9.8, true, 0.4)
	for i: int in 5:
		_emit(at + Vector3.UP * 0.05, Vector3.UP * randf_range(0.6, 2.0) * size + _random() * 0.3, randf_range(0.35, 0.7), 0.10 * size, 0.45 * size, Color(foam, 0.5), 3.0, false, 2.0)
	for i: int in 9:
		var turn: float = TAU * i / 9.0
		_emit(at + Vector3.UP * 0.03, Vector3(cos(turn), 0.0, sin(turn)) * 0.9 * size, 1.1, 0.10 * size, 0.30 * size, Color(foam, 0.32), 0.0, false, 1.6)

## Someone on the same side was hit: dust from the cloth and a small spark, no blood.
func tap(point: Vector3, dir: Vector3) -> void:
	sounds.at("hit_soft", point, -5.0, 5.0, 34.0)
	for i: int in 3:
		_puff(point, (-dir + _random() * 0.6).normalized(), Color(0.55, 0.50, 0.43, 0.42), randf_range(0.05, 0.09), randf_range(0.25, 0.5))
	_burst(point, -dir, 5, "chip", Color(1.0, 0.9, 0.75))
	_burst(point, -dir, 3, "spark", Color.WHITE)

func wound(point: Vector3, dir: Vector3, head: bool) -> void:
	sounds.at("head" if head else "hit_body", point, -1.0 if head else -4.0, 6.0, 45.0)
	if not blood:
		_puff(point, -dir, Color(0.5, 0.48, 0.45, 0.4), 0.12, 0.35)
		return
	# A fine mist that is gone at once, and drops that fly on with the bullet.
	var out: Vector3 = point + dir * 0.16   # it leaves on the far side of the body
	for i: int in (9 if head else 6):
		var way: Vector3 = (dir + _random() * 0.26).normalized()
		_emit(out + way * 0.05 * i, way * randf_range(2.2, 6.5), randf_range(0.16, 0.36), randf_range(0.04, 0.08), 0.20, Color(0.27, 0.010, 0.010, 0.55), 1.2, false, 5.0)
	for i: int in (22 if head else 13):
		var way: Vector3 = (dir + _random() * 0.30 + Vector3.UP * 0.08).normalized()
		_emit(out, way * randf_range(2.8, 8.5), randf_range(0.35, 0.70), randf_range(0.010, 0.028), 0.0, Color(0.20, 0.006, 0.006), 9.8, true, 1.1)
	# A little comes back out where the shot went in.
	_puff(point, -dir, Color(0.28, 0.012, 0.012, 0.36), 0.04, 0.2)
	_burst(point, -dir, 3, "drop", Color(0.20, 0.006, 0.006))
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# One larger stain where the shot comes out, small ones around it.
	for i: int in (6 if head else 4):
		var way: Vector3 = (dir + _random() * (0.05 if i == 0 else 0.34) + Vector3.DOWN * (0.10 if i == 0 else 0.28)).normalized()
		var hit: Dictionary = space.intersect_ray(Ray.make(point, point + way * (4.6 if i == 0 else 3.6)))
		if hit.is_empty() or (i == 0 and not head and randf() > 0.75):
			continue
		var far: float = point.distance_to(hit["position"])
		_stain(hit, way, (randf_range(0.42, 0.68) * (1.25 if head else 1.0) if i == 0 else randf_range(0.12, 0.26)) * clampf(1.15 - far * 0.10, 0.7, 1.1), i == 0)
	# And a trail on the floor behind the body, longer the further it flew.
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z).normalized()
	for i: int in (3 if head else 2):
		var over: Vector3 = flat * randf_range(0.7 + i * 0.8, 1.4 + i * 0.8) + flat.cross(Vector3.UP) * randf_range(-0.25, 0.25)
		if not space.intersect_ray(Ray.make(point, point + over)).is_empty():
			break   # a wall stopped it
		var floor_hit: Dictionary = space.intersect_ray(Ray.make(point + over, point + over + Vector3.DOWN * 2.6))
		if not floor_hit.is_empty():
			_stain(floor_hit, (flat + Vector3.DOWN * 0.55).normalized(), randf_range(0.24, 0.44) * (1.2 if head else 1.0), false)

## Head-on the drops make a round pattern; at a slant they stretch along their way.
func _stain(hit: Dictionary, way: Vector3, size: float, may_run: bool) -> void:
	if _is_air(hit):
		return
	var at: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var along: Vector3 = way - normal * way.dot(normal)
	var light: Color = _blood_light(hit)
	if along.length() > 0.62:
		var up: Vector3 = Vector3.FORWARD if absf(normal.y) > 0.9 else Vector3.UP
		var b: Basis = Basis.looking_at(-normal, up)
		size = _fit(at, normal, size * 1.35)
		_stamp(10, at + along.normalized() * size * 0.34, normal, size, atan2(along.dot(b.y), along.dot(b.x)), light, 0.95, 0.6)
	else:
		_stamp(12 + randi() % 2, at, normal, _fit(at, normal, size), randf() * TAU, light, 0.95, 0.6)
	if may_run and absf(normal.y) < 0.4 and size > 0.3:
		# On a wall some of it runs down.
		var long: float = _fit(at + Vector3.DOWN * 0.2, normal, randf_range(0.45, 0.7))
		if long > 0.25:
			var i: int = _stamp(11, at, normal, long, 0.0, light, 0.95, 0.6)
			var base: Transform3D = _marks.get_instance_transform(i)
			_drips.append([i, 0.0, base])
			_marks.set_instance_transform(i, Transform3D(base.basis.scaled_local(Vector3(0.4, 0.02, 1)), base.origin))

func pool(where: Vector3) -> void:
	if not blood:
		return
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(where + Vector3.UP * 0.6, where + Vector3.DOWN * 1.5))
	if ground.is_empty():
		return
	var i: int = _stamp(14 + randi() % 2, ground["position"], ground["normal"], 0.05, randf() * TAU, _blood_light(ground), 0.97, 1.0)
	_pools.append([i, 0.0, _marks.get_instance_transform(i), _fit(ground["position"], ground["normal"], randf_range(1.0, 1.3)) / 0.05])

func _blood_light(hit: Dictionary) -> Color:
	var c: Color = map.light_at(hit)
	return Color(clampf(c.r, 0.6, 1.5), clampf(c.g, 0.6, 1.3), clampf(c.b, 0.6, 1.3))

func _run_bits(delta: float) -> void:
	_busy -= delta
	for i: int in BITS:
		var b: Dictionary = _bit[i]
		if b["life"] <= 0.0:
			continue
		b["life"] -= delta
		if b["life"] <= 0.0:
			_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
			continue
		var v: Vector3 = b["v"]
		v.y -= b["g"] * delta
		v *= maxf(0.0, 1.0 - b["drag"] * delta)
		b["v"] = v
		b["at"] += v * delta
		var age: float = 1.0 - b["life"] / b["full"]
		var c: Color = b["colour"]
		c.a *= 1.0 - age * age if b["hard"] else (1.0 - age) * minf(1.0, age * 14.0 + 0.35)
		_bits.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (b["size"] + b["grow"] * (1.0 - pow(1.0 - age, 2.0)))), b["at"]))
		_bits.set_instance_color(i, c)
		_bits.set_instance_custom_data(i, Color(1.0 if b["hard"] else 0.0, b["turn"], 0, 0))

## Pools spread and drips run, slower and slower.
func _run_marks(delta: float) -> void:
	for d: Array in _drips:
		d[1] += delta
		var down: float = 1.0 - exp(-d[1] * 0.75)
		var place: Transform3D = d[2]
		var top: Vector3 = place.basis.y * 0.42
		_marks.set_instance_transform(d[0], Transform3D(place.basis.scaled_local(Vector3(minf(1.0, 0.45 + down), maxf(0.02, down), 1.0)), place.origin - top * down))
	if not _drips.is_empty():
		_drips = _drips.filter(func(d: Array) -> bool: return d[1] < 7.0)
	if _pools.is_empty():
		return
	for p: Array in _pools:
		p[1] += delta
		var k: float = 1.0 - exp(-p[1] * 0.55)
		var base: Transform3D = p[2]
		_marks.set_instance_transform(p[0], Transform3D(base.basis.scaled_local(Vector3(1.0 + p[3] * k, 1.0 + p[3] * k, 1.0)), base.origin))
	_pools = _pools.filter(func(p: Array) -> bool: return p[1] < 8.0)

## A helmet stops a round. From outside it is a dull knock; only the one who wears it hears it ring.
func glance(at: Vector3, dir: Vector3) -> void:
	sounds.at("helmet_hit", at, 0.0, 8.0, 50.0)
	_burst(at, (-dir + Vector3.UP * 0.6).normalized(), 12, "spark", Color.WHITE)
	_puff(at, -dir, Color(0.5, 0.5, 0.5, 0.35), 0.08, 0.3)
