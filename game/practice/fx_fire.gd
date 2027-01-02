class_name FxFire
extends FxMarks
## Fire, casings, tracers, explosions and smoke.

const CASINGS: int = 18
const TRACERS: int = 6
const PUFFS: int = 30
## The flash of someone else's shot, at its real size in the world: the same fire, smoke and light as the player's own.
const FIRES: int = 6

var _cases: Array = []
var _next_case: int = 0
var _tracers: Array = []
var _next_tracer: int = 0
var _clouds: Array[Dictionary] = []
var _glow: float = 0.0
var _glow_at: Vector3 = Vector3.ZERO
var fires: Array[MuzzleFire] = []
var _fire_from: Array = []
var _next_fire: int = 0

func muzzle(at: Vector3, ahead: Vector3, kind: String) -> void:
	var f: MuzzleFire = fires[_next_fire]
	_fire_from[_next_fire] = [at, ahead.normalized()]
	_next_fire = (_next_fire + 1) % FIRES
	f.light(kind)
	smoke(at, ahead, kind in ["Sniper", "Shotgun"])

func _run_fires(delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	for i: int in FIRES:
		var f: MuzzleFire = fires[i]
		if f.life <= 0.0 and not f.visible:
			continue
		f.place(_fire_from[i][0], _fire_from[i][1], eye.global_position if eye else Vector3.ZERO)
		map.set_flash(_fire_from[i][0], f.life * f.size * 5.5)   # the map knows one flash at a time: the newest
		f.fade(delta)

func smoke(at: Vector3, dir: Vector3, heavy: bool) -> void:
	for i: int in (3 if heavy else 1):
		_emit(at + dir * 0.05 * i, dir * randf_range(0.8, 2.0) + _random() * 0.25, randf_range(0.35, 0.7), 0.035, 0.42, Color(0.62, 0.58, 0.55, 0.20), -0.5, false, 3.0)

func casing(at: Vector3, velocity: Vector3, shell: bool) -> void:
	var c: Dictionary = _cases[_next_case]
	_next_case = (_next_case + 1) % CASINGS
	var n: MeshInstance3D = c["node"]
	n.visible = true
	n.material_override = c["red"] if shell else c["brass"]
	n.global_position = at
	# The weapon is drawn at 0.4 of its size right before the eye, so what leaves it is small too.
	n.scale = Vector3(0.012, 0.036, 0.012) if shell else Vector3(0.0055, 0.021, 0.0055)
	c["size"] = n.scale
	c["v"] = velocity
	c["life"] = 2.6
	c["spin"] = _random() * randf_range(9.0, 22.0)
	c["bounced"] = 0
	c["at"] = at

func tracer(from: Vector3, to: Vector3) -> void:
	var length: float = from.distance_to(to)
	if length < 3.0:
		return
	var t: Array = _tracers[_next_tracer]
	_next_tracer = (_next_tracer + 1) % TRACERS
	var n: MeshInstance3D = t[0]
	var dir: Vector3 = (to - from) / length
	var part: float = minf(length * 0.5, 7.0)
	var middle: Vector3 = from + dir * randf_range(1.2 + part * 0.5, maxf(1.3 + part * 0.5, length - part * 0.5))
	n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)).scaled_local(Vector3(0.011, part, 0.011)), middle)
	n.visible = true
	t[1] = 0.045

func _run_cases(delta: float) -> void:
	for c: Dictionary in _cases:
		if c["life"] <= 0.0:
			continue
		c["life"] -= delta
		var n: MeshInstance3D = c["node"]
		if c["life"] <= 0.0:
			n.visible = false
			continue
		if c["bounced"] < 3:
			c["v"] += Vector3.DOWN * 9.8 * delta
			var on: Vector3 = _land(c, c["v"] * delta, 0.008)
			n.global_position = c["at"]
			if on.y < 0.6 and on != Vector3.ZERO:
				c["v"] = (c["v"] as Vector3).bounce(on) * 0.4
			n.basis = (Basis(c["spin"].normalized(), c["spin"].length() * delta) * n.basis.orthonormalized()).scaled_local(c["size"])
			if on.y >= 0.6 and c["v"].y < 0.0:
				if c["bounced"] == 0:
					sounds.at("casing", n.global_position, -13.0, 2.0, 14.0)
				c["bounced"] += 1
				c["v"] = Vector3(c["v"].x * 0.5, -c["v"].y * 0.34, c["v"].z * 0.5)
				c["spin"] *= 0.5
	for t: Array in _tracers:
		if t[1] > 0.0:
			t[1] -= delta
			if t[1] <= 0.0:
				(t[0] as MeshInstance3D).visible = false

## A fragmentation grenade: a short fire, a lot of dust, flying bits and a black mark.
func explosion(at: Vector3) -> void:
	sounds.at("explosion", at, 7.0, 16.0, 110.0)
	_light_up(at + Vector3.UP * 0.6, 42.0)
	# The blast takes the windows around it.
	var broken: int = 0
	for i: int in map.panes.size():
		var pane: Dictionary = map.pane_near(i, at + Vector3.UP * 0.3, 6.5)
		if not pane.is_empty() and broken < 14:
			smash(pane, ((pane["position"] as Vector3) - at).normalized(), broken == 0)
			broken += 1
	for i: int in map.bulbs.size():
		if map.bulbs[i].distance_to(at) < 5.0 and get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.3, map.bulbs[i] + Vector3.DOWN * 0.12)).is_empty():
			break_lamp(i, broken == 0)
	for i: int in 9:
		_emit(at + _random() * 0.25 + Vector3.UP * 0.25, _random() * randf_range(1.5, 4.5) + Vector3.UP * 1.5, randf_range(0.14, 0.32), 0.9, 3.2, Color(1.0, randf_range(0.50, 0.8), 0.22, 0.95), 0.0, false, 5.0)
	for i: int in 22:
		var way: Vector3 = _random()
		way.y = absf(way.y) * 0.8 + 0.15
		var shade: float = randf_range(0.10, 0.34)
		_emit(at + way * 0.3, way * randf_range(4.0, 12.0), randf_range(1.0, 2.8), 0.75, randf_range(2.2, 4.2), Color(shade * 1.15, shade, shade * 0.92, 0.62), -0.35, false, 3.4)
	for i: int in 34:
		var way: Vector3 = _random()
		way.y = absf(way.y) + 0.25
		_emit(at + Vector3.UP * 0.1, way.normalized() * randf_range(5.0, 15.0), randf_range(0.5, 1.3), randf_range(0.02, 0.06), 0.0, Color(0.16, 0.14, 0.12), 12.0, true, 0.7)
	for i: int in 16:
		_emit(at + Vector3.UP * 0.2, (_random() + Vector3.UP * 0.4).normalized() * randf_range(9.0, 20.0), randf_range(0.10, 0.34), randf_range(0.012, 0.024), 0.0, Color(1.0, 0.78, 0.4), 6.0, true, 1.0)
	var ground: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.4, at + Vector3.DOWN * 1.5))
	if not ground.is_empty():
		var light: Color = map.light_at(ground)
		_stamp(3, ground["position"], ground["normal"], _fit(ground["position"], ground["normal"], 1.5), randf() * TAU, light * Color(0.42, 0.40, 0.38))
		_stamp(12, ground["position"], ground["normal"], _fit(ground["position"], ground["normal"], 2.2), randf() * TAU, Color(0.0, 0.0, 0.0), 0.75)

func flash(at: Vector3) -> void:
	sounds.at("flash_bang", at, 5.0, 14.0, 90.0)
	_light_up(at + Vector3.UP * 0.4, 90.0)
	for i: int in 8:
		_emit(at, _random() * randf_range(0.5, 2.5), randf_range(0.08, 0.2), 0.6, 2.2, Color(1, 1, 0.95, 0.9), 0.0, false, 4.0)
	for i: int in 7:
		_puff(at, _random(), Color(0.7, 0.7, 0.68, 0.4), 0.35, randf_range(0.7, 1.4))

func smoke_cloud(at: Vector3, radius: float, seconds: float) -> void:
	sounds.at("smoke_hiss", at, 2.0, 8.0, 50.0)
	var c: Dictionary = _clouds[0]
	for other: Dictionary in _clouds:
		if other["age"] < 0.0 or other["age"] > c["age"]:
			c = other
			if other["age"] < 0.0:
				break
	c["age"] = 0.0
	c["at"] = at
	c["radius"] = radius
	c["seconds"] = seconds
	c["spots"] = []
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in PUFFS:
		# Spread evenly in a flat dome, and stop at walls.
		var turn: float = i * 2.39996
		var out: float = radius * 0.82 * sqrt((i + 0.5) / PUFFS)
		var way: Vector3 = Vector3(cos(turn) * out, 0.55 + 1.5 * fposmod(i * 0.618, 1.0) * (1.0 - 0.45 * out / radius), sin(turn) * out)
		var hit: Dictionary = space.intersect_ray(Ray.make(at + Vector3.UP * 0.4, at + way))
		if not hit.is_empty():
			way = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.35 - at
		(c["spots"] as Array).append([way, randf() * TAU, randf_range(-0.18, 0.18), randf_range(0.85, 1.2)])

## How much of what is at the second point the smoke hides from the first, 0 to 1. It counts the very puffs that are drawn, so that the rule
## is what the picture shows, for the player and for bots.
const VEIL: float = 0.93         # the grey before the eye of somebody in the middle of it, as the screen draws it
const HIDES: float = 0.85        # more than this, and nothing of a person can be made out
const DENSE: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.83, 0.35, 0.05, 0.0]   # of one puff, from its middle to its rim: shaders/smoke.gdshader
func _hangs(c: Dictionary) -> bool:
	return c["age"] >= 0.1 and c["age"] <= float(c["seconds"]) + 0.5 and c.has("puffs")

func smoke_between(from: Vector3, to: Vector3) -> float:
	var clear: float = 1.0
	var way: Vector3 = to - from
	var far: float = way.length()
	if far < 0.01:
		return 0.0
	way /= far
	for c: Dictionary in _clouds:
		if not _hangs(c):
			continue
		var middle: Vector3 = (c["at"] as Vector3) + Vector3.UP
		if Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) > float(c["radius"]) + 2.0:
			continue
		var strong: float = c["strong"]
		var puffs: PackedVector3Array = c["puffs"]
		var sizes: PackedFloat32Array = c["sizes"]
		for i: int in puffs.size():
			var puff: Vector3 = puffs[i] - from
			var along: float = puff.dot(way)
			if along < 0.0 or along > far + 0.3:
				continue       # behind the eye, or behind the one who is looked at
			var off: float = puff.length_squared() - along * along
			var size: float = sizes[i]
			if off >= size * size * 0.25:
				continue
			off = sqrt(maxf(off, 0.0)) / size * 20.0
			var k: int = int(off)
			clear *= 1.0 - lerpf(DENSE[k], DENSE[k + 1], off - k) * strong * smoothstep(0.35, 1.7, puff.length()) * (1.0 - smoothstep(far - 0.3, far + 0.3, along))
		if clear < 0.01:
			return 1.0
	return 1.0 - clear * (1.0 - VEIL * smoke_round(from))

## The same, asked for a whole person: how much of him can still be seen, 0 to 1. feet and head: where he is.
func clear_of(from: Vector3, feet: Vector3, head: Vector3) -> float:
	var any: bool = false
	for c: Dictionary in _clouds:
		if _hangs(c):
			var middle: Vector3 = (c["at"] as Vector3) + Vector3.UP
			any = any or Geometry3D.get_closest_point_to_segment(middle, from, head).distance_to(middle) < float(c["radius"]) + 2.0
	if not any:
		return 1.0
	var beside: Vector3 = Vector3.UP.cross((head - from) * Vector3(1, 0, 1)).normalized() * 0.20
	var chest: Vector3 = feet.lerp(head, 0.74)
	var sum: float = 0.0
	# A head that looks out is enough to be seen, so it counts more than its size.
	for part: Array in [[head, 0.30], [chest + beside, 0.20], [chest - beside, 0.20], [feet.lerp(head, 0.45), 0.15], [feet.lerp(head, 0.20), 0.15]]:
		var at: Vector3 = part[0]
		sum += (1.0 - smoke_between(from, at + (from - at).limit_length(0.2))) * float(part[1])   # a body is thick: chest, arms and gun are nearer than its middle
	return sum

## Smoke right before the eye of somebody who stands in it: a grey veil over everything.
func smoke_round(at: Vector3) -> float:
	var total: float = 0.0
	for c: Dictionary in _clouds:
		if c["age"] < 0.6 or c["age"] > c["seconds"]:
			continue
		var centre: Vector3 = (c["at"] as Vector3) + Vector3.UP * 0.9
		var full: float = smoothstep(0.6, 2.0, c["age"]) * (1.0 - smoothstep(c["seconds"] - 2.5, c["seconds"], c["age"]))
		total = maxf(total, full * (1.0 - smoothstep(c["radius"] * 0.55, c["radius"] * 0.95, at.distance_to(centre))))
	return total

func _light_up(at: Vector3, power: float) -> void:
	_glow_at = at
	_glow = power

func _grown(c: Dictionary) -> float:
	return 1.0 - exp(-c["age"] * 1.7)

func _fades(c: Dictionary) -> float:
	return 1.0 - smoothstep(c["seconds"] - 3.0, c["seconds"] + 0.5, c["age"])

func _puff_at(c: Dictionary, i: int, grow: float) -> Vector3:
	return (c["at"] as Vector3) + (c["spots"][i][0] as Vector3) * grow + Vector3(sin(c["age"] * 0.3 + i), 0.4 * sin(c["age"] * 0.23 + i * 2.0), cos(c["age"] * 0.27 + i)) * 0.18

func _puff_size(c: Dictionary, i: int, grow: float, fade: float) -> float:
	return lerpf(0.4, 3.3, grow) * c["spots"][i][3] * (1.0 + 0.25 * (1.0 - fade))

func _process_clouds(delta: float) -> void:
	if _glow > 0.0:
		_glow *= exp(-delta * 9.0)
		if _glow < 0.3:
			_glow = 0.0
		map.set_flash(_glow_at, _glow)
	for c: Dictionary in _clouds:
		if c["age"] < 0.0:
			continue
		c["age"] += delta
		var mm: MultiMesh = c["mesh"]
		var grow: float = _grown(c)
		var fade: float = _fades(c)
		c["strong"] = 0.92 * fade * minf(1.0, c["age"] * 3.0)
		var puffs: PackedVector3Array = []
		var sizes: PackedFloat32Array = []
		for i: int in PUFFS:
			var s: Array = c["spots"][i]
			var at: Vector3 = _puff_at(c, i, grow)
			puffs.append(at)
			sizes.append(_puff_size(c, i, grow, fade))
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sizes[i]), at))
			mm.set_instance_custom_data(i, Color(s[1] + s[2] * c["age"], c["strong"], fposmod(i * 0.37, 1.0), 0))
		c["puffs"] = puffs       # what is drawn now: the rule of who sees whom goes by it, see smoke_between()
		c["sizes"] = sizes
		if c["age"] > c["seconds"] + 0.5:
			c["age"] = -1.0
			for i: int in PUFFS:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
