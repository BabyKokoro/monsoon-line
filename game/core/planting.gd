class_name Planting
extends RefCounted
## How the C4 is set, on one clock for everybody: the hands that the player sees and the body that the others see.
## s runs from 0 to 1 while the button is held: down on one knee, four keys, armed, and the case goes to the floor and is let go.

const KEYS: Array[float] = [0.27, 0.37, 0.47, 0.57, 0.66]   # four keys, and then it is armed
const PUT_FROM: float = 0.70     # the case leaves the knee
const PUT: float = 0.92          # it stands on the floor, and the hands let go
const HOVER: float = 0.024       # metres that the finger stays above the keys on its way
const STEP: Vector2 = Vector2(0.0185, 0.0170)     # metres from key to key
const EIGHT: Vector2 = Vector2(0.0935, -0.0490)   # the middle of the 8, seen from the middle of the display
const RISE: float = 0.9          # seconds to stand up afterwards
const GIVE_UP: float = 0.32      # seconds until both hands hold the case again after the button was let go

## Slow at both ends, and without a jerk where it begins and stops.
static func soft(from: float, to: float, s: float) -> float:
	var k: float = clampf((s - from) / (to - from), 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)

## How far the right hand has gone over from the side of the case to the keys.
static func typing(s: float) -> float:
	return soft(0.07, 0.23, s) * (1.0 - soft(0.67, 0.80, s))

## Column and row of a key, seen from the 8: 1 2 3 in the row that is furthest away, then 4 5 6, 7 8 9, and * 0 # nearest.
static func key(digit: int) -> Vector2:
	return Vector2(1 if digit == 0 else (digit - 1) % 3, 3 if digit == 0 else (digit - 1) / 3) - Vector2(1, 2)

## Where the finger is: to the right and up along the panel in keys, and metres above it. One flowing line from key to key, and only a dip on each.
static func finger(s: float, code: String) -> Vector3:
	var at: Vector2 = key(int(code[0]))
	for i: int in range(1, 4):
		at = at.lerp(key(int(code[i])), soft(KEYS[i - 1] + 0.012, KEYS[i] - 0.012, s))
	var high: float = HOVER + 0.030 * (1.0 - typing(s))
	for i: int in 4:
		var near: float = 1.0 - clampf(absf(s - KEYS[i]) / 0.046, 0.0, 1.0)
		high = minf(high, HOVER * (1.0 - near * near * (3.0 - 2.0 * near)) + 0.030 * (1.0 - typing(s)))
	return Vector3(at.x, -at.y, high)

## 0: upright, about 0.4: over the keys, 1: bent down to the floor.
static func stoop(s: float) -> float:
	return 0.40 * soft(0.0, 0.20, s) + 0.60 * soft(PUT_FROM - 0.04, PUT, s)

static func put(s: float) -> float:
	return soft(PUT_FROM, PUT, s)

static func let_go(s: float) -> float:
	return soft(PUT, 1.0, s)
