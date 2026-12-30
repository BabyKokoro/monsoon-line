class_name FxGlass
extends FxBase
## Glass that breaks: windows, lamps, and the splinters on their way down.

const SHARDS: int = 96

var map: SpiceDepot
var sounds: SoundBank
var _shards: MultiMesh
var _shard: Array[Dictionary] = []
var _next_shard: int = 0
var _shards_busy: float = 0.0

## The bulb bursts, and its light leaves the walls and the floor with it.
func break_lamp(i: int, loud: bool = true) -> void:
	if not map.break_lamp(i):
		return
	var at: Vector3 = map.bulbs[i]
	for k: int in 12:
		_emit(at, _random() * 1.6 + Vector3.DOWN * 0.4, randf_range(0.18, 0.5), randf_range(0.006, 0.012), 0.0, Color(1.0, randf_range(0.7, 0.95), 0.45), 8.0, true, 1.2)
	_burst(at, Vector3.DOWN, 9, "glass", Color.WHITE)
	_puff(at, Vector3.DOWN, Color(0.75, 0.72, 0.66, 0.30), 0.08, 0.4)
	for k: int in 9:
		var s: Dictionary = _shard[_next_shard]
		_next_shard = (_next_shard + 1) % SHARDS
		s["at"] = at + _random() * 0.03 + Vector3.DOWN * 0.05
		s["v"] = _random() * 0.9 + Vector3.DOWN * 0.3
		s["life"] = randf_range(9.0, 13.0)
		s["size"] = randf_range(0.014, 0.034)
		s["thin"] = randf_range(0.6, 1.0)
		s["basis"] = Basis(_random(), randf() * TAU)
		s["axis"] = _random()
		s["turn"] = randf_range(4.0, 15.0)
		s["lift"] = 0.006 + 0.0005 * k
		s["down"] = 0
		s["first"] = k == 0
	_shards_busy = 13.0
	if loud:
		sounds.at("hit_glass", at, -4.0, 5.0, 40.0)

## Something heavy goes through a pane: most of it falls out.
func smash(hit: Dictionary, dir: Vector3, loud: bool = true) -> void:
	_shatter(hit, dir, loud, randf_range(0.40, 0.55))

## A pane breaks: a hole, pieces that fall, and the sound of them on the ground.
func _shatter(hit: Dictionary, dir: Vector3, loud: bool, wide: float = 0.0) -> void:
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var pane: bool = map.surface_of(hit) == "window" and absf(normal.y) < 0.5
	var size: float = map.break_glass(point, wide) if pane else 0.09
	var side: Vector3 = normal.cross(Vector3.UP).normalized() if pane else Vector3.RIGHT
	for i: int in (int(clampf(16.0 + size * 40.0, 18.0, 34.0) * (1.0 if loud else 0.3)) if pane else 7):
		var turn: float = randf() * TAU
		var from: Vector3 = point + (side * cos(turn) + Vector3.UP * sin(turn)) * size * sqrt(randf()) + normal * 0.02
		var s: Dictionary = _shard[_next_shard]
		_next_shard = (_next_shard + 1) % SHARDS
		s["at"] = from
		# Some pieces jump out towards the shooter, most of them simply drop.
		s["v"] = (normal if i % 3 > 0 else dir) * randf_range(0.2, 2.0) + _random() * 0.7 + Vector3.UP * randf_range(-0.3, 0.8)
		s["life"] = randf_range(9.0, 13.0)
		# Many crumbs, a few long blades.
		s["size"] = randf_range(0.10, 0.19) if pane and i % 6 == 0 else randf_range(0.018, 0.070)
		s["thin"] = randf_range(0.28, 0.6) if i % 3 == 0 else randf_range(0.6, 1.0)
		s["basis"] = Basis(_random(), randf() * TAU)
		s["axis"] = _random()
		s["turn"] = randf_range(4.0, 15.0)
		s["lift"] = 0.006 + 0.0005 * i
		s["down"] = 0
		s["first"] = i == 0
	_shards_busy = 13.0
	_burst(point, normal, 9, "glass", Color.WHITE)
	_puff(point, normal, Color(0.8, 0.8, 0.78, 0.22), 0.07, 0.3)
	if loud:
		sounds.at("glass_break", point, 3.0, 7.0, 60.0)

## Moves a small thing and stops it at the first surface. Returns the normal of that surface, or nothing.
func _land(s: Dictionary, by: Vector3, lift: float) -> Vector3:
	var at: Vector3 = s["at"]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(at, at + by + by.normalized() * lift))
	if hit.is_empty():
		s["at"] = at + by
		return Vector3.ZERO
	s["at"] = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * lift
	return hit["normal"]

func _run_shards(delta: float) -> void:
	_shards_busy -= delta
	for i: int in SHARDS:
		var s: Dictionary = _shard[i]
		if s["life"] <= 0.0:
			continue
		s["life"] -= delta
		if s["life"] <= 0.0:
			_shards.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
			continue
		if s["down"] < 2:
			var v: Vector3 = s["v"]
			v.y -= 9.8 * delta
			# Each piece feels its own way down: the floor, a crate, a shelf. What it meets sideways turns it back.
			var on: Vector3 = _land(s, v * delta, s["lift"])
			if on.y < 0.6 and on != Vector3.ZERO:
				v = v.bounce(on) * 0.35
			s["basis"] = Basis(s["axis"], s["turn"] * delta) * (s["basis"] as Basis)
			if s["at"].y < -20.0:
				s["life"] = 0.01
			if on.y >= 0.6 and v.y < 0.0:
				s["down"] += 1
				if s["down"] == 1 and s["first"]:
					sounds.at("glass_floor", s["at"], -5.0, 4.0, 30.0)
				v = Vector3(v.x * 0.45, -v.y * 0.22, v.z * 0.45)
				if s["down"] == 2:
					# It lies flat now.
					var flat: Vector3 = (s["basis"] as Basis).x
					flat.y = 0.0
					flat = flat.normalized() if flat.length() > 0.05 else Vector3.RIGHT
					s["basis"] = Basis(flat, Vector3.UP, flat.cross(Vector3.UP))
			s["v"] = v
		elif s["life"] > 1.0:
			if s["down"] == 3:
				continue
			s["down"] = 3
		_shards.set_instance_transform(i, Transform3D((s["basis"] as Basis).scaled_local(Vector3(s["size"], s["size"], s["size"] * s["thin"])), s["at"]))
		_shards.set_instance_color(i, Color(1, 1, 1, minf(1.0, s["life"])))
