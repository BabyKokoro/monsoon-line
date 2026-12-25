class_name Ballistics
extends RefCounted
## Same rules as data/ballistics.py. tests/run_tests.gd compares the two. Angles are in degrees.

const SETTLE_DELAY: float = 0.2
const STANCE: Dictionary = {"crouch": 0.75, "stand": 1.0, "walk": 1.0, "run": 1.0, "air": 1.0}
const MOVE: Dictionary = {"crouch": 0.0, "stand": 0.0, "walk": 0.45, "run": 1.0, "air": 2.6}

static func seed_of(id: String) -> int:
	var total: int = 0
	for i: int in id.length():
		total += (i + 1) * id.unicode_at(i)
	return total

## Fixed recoil step after shot n, counted from 0: x to the right, y up.
static func recoil_step(w: Dictionary, n: int) -> Vector2:
	var s: float = w["settle_shots"]
	var k: float = minf(n / s, 1.0)
	var up: float = w["recoil_up"] * ((1.0 - 0.2 * k) if n < s else 0.24)
	var phase: float = (seed_of(w["id"]) % 7) * 0.9
	return Vector2(w["recoil_side"] * (0.25 + 0.95 * k) * sin(phase + n * TAU / (s * 1.55)), up)

## Radius of the cone a bullet can leave the crosshair by.
static func spread(w: Dictionary, stance: String, aiming: bool, heat: float) -> float:
	var base: float = w["spread_ads"] if aiming else w["spread_hip"]
	return (base + heat * (1.0 if aiming else 1.35)) * STANCE[stance] + w["spread_move"] * MOVE[stance] * (1.0 if aiming else 0.8)

static func damage(w: Dictionary, distance: float, head: bool) -> float:
	var a: float = w["range_near"]
	var b: float = w["range_far"]
	var m: float = w["damage_far"]
	var f: float = 1.0 if distance <= a else (m if distance >= b else 1.0 - (1.0 - m) * (distance - a) / (b - a))
	return w["damage"] * f * (w["head"] if head else 1.0)

## Direction for a heading (degrees right of north) and an elevation (degrees up).
static func direction(heading: float, elevation: float) -> Vector3:
	return Basis(Vector3.UP, -deg_to_rad(heading)) * Basis(Vector3.RIGHT, deg_to_rad(elevation)) * Vector3.FORWARD
