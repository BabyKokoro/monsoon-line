class_name PracticeTarget
extends PerfWalker
## A walking character that can be hit. It does not shoot back yet; that is stage 4.

signal went_down(target: PracticeTarget, head: bool)

const BACK_AFTER: float = 3.0

var nickname: String = ""
var team: String = ""
var health: float = 100.0
var down: float = -1.0
var frozen: bool = false
var _fall: float = 0.0

func tick(delta: float) -> void:
	if down >= 0.0:
		down += delta
		_fall = minf(1.0, _fall + delta * 3.4)
		rotation.x = -_fall * _fall * PI * 0.5
		if down > BACK_AFTER:
			down = -1.0
			_fall = 0.0
			health = 100.0
			rotation.x = 0.0
			progress = fposmod(progress + route.size() * 0.45, route.size() - 2.0) + 0.5
			position = point_at(progress)
	elif not frozen:
		step(delta)

## Distance along the ray and the part that was hit. Same body proportions as the reference model.
func trace(from: Vector3, dir: Vector3) -> Dictionary:
	if down >= 0.0:
		return {}
	var p: Vector3 = global_position
	var best: Dictionary = {}
	for part: Array in [["head", 1.66, 1.66, 0.13], ["body", 1.10, 1.32, 0.23], ["legs", 0.18, 0.86, 0.20]]:
		var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, p + Vector3.UP * part[1], p + Vector3.UP * (part[2] + 0.001))
		if points[0].distance_to(points[1]) <= part[3]:
			var d: float = from.distance_to(points[0])
			if best.is_empty() or part[0] == "head":
				best = {"distance": d, "part": part[0], "point": points[0]}
				if part[0] == "head":
					break
	return best

func hurt(amount: float, head: bool) -> void:
	if down >= 0.0:
		return
	health -= amount
	if health <= 0.0:
		down = 0.0
		went_down.emit(self, head)
