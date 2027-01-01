class_name Crosshair
extends RefCounted
## The mark in the middle of the screen, as the player wants it: shape, colour, size and thickness. The screen and the menu draw it from here.

const FILE: String = "user://crosshair.cfg"
const SHAPES: Array[String] = ["Cross", "Dot", "Circle", "Cross and dot", "Circle and dot", "T shape"]
const COLOURS: Array[Color] = [Color("ffffff"), Color("4dff6a"), Color("ffe14a"), Color("45e6ff"), Color("ff6ad5"), Color("ff4a3d"), Color("ff9d2e")]

static var shape: int = 0
static var colour: int = 0
static var length: float = 1.0      # 1 as it always was
static var thick: float = 1.0
static var outline: bool = true
static var opens: bool = true       # it opens with the spread of the weapon
static var _ready: bool = false

static func fetch() -> void:
	if _ready:
		return
	_ready = true
	var file: ConfigFile = ConfigFile.new()
	if file.load(FILE) != OK:
		return
	shape = clampi(int(file.get_value("crosshair", "shape", 0)), 0, SHAPES.size() - 1)
	colour = clampi(int(file.get_value("crosshair", "colour", 0)), 0, COLOURS.size() - 1)
	length = clampf(float(file.get_value("crosshair", "length", 1.0)), 0.4, 2.0)
	thick = clampf(float(file.get_value("crosshair", "thick", 1.0)), 0.5, 2.5)
	outline = bool(file.get_value("crosshair", "outline", true))
	opens = bool(file.get_value("crosshair", "opens", true))

static func keep() -> void:
	var file: ConfigFile = ConfigFile.new()
	for item: Array in [["shape", shape], ["colour", colour], ["length", length], ["thick", thick], ["outline", outline], ["opens", opens]]:
		file.set_value("crosshair", item[0], item[1])
	file.save(FILE)

static func reset() -> void:
	shape = 0
	colour = 0
	length = 1.0
	thick = 1.0
	outline = true
	opens = true
	keep()

static func ink() -> Color:
	return COLOURS[colour]

## gap: pixels between the middle and where a round can go. u: the scale of the screen.
static func draw(on: CanvasItem, c: Vector2, u: float, gap: float, alpha: float = 1.0) -> void:
	if alpha <= 0.0:
		return
	var open: float = gap if opens else 5.0 * u
	var wide: float = 2.0 * thick * u
	var line: Color = Color(ink(), alpha)
	var rim: Color = Color(0, 0, 0, 0.6 * alpha)
	if shape in [0, 3, 5]:
		var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]
		if shape != 5:
			ways.append(Vector2.UP)
		for pass_: int in 2:
			if pass_ == 0 and not outline:
				continue
			var more: float = 1.0 * u if pass_ == 0 else 0.0
			for d: Vector2 in ways:
				on.draw_line(c + d * (open - more), c + d * (open + 9.0 * length * u + more), rim if pass_ == 0 else line, wide + more * 2.0)
	if shape in [2, 4]:
		var r: float = maxf(open, 5.0 * u) * length if opens else 7.0 * length * u
		if outline:
			on.draw_arc(c, r, 0.0, TAU, 40, rim, wide + 2.0 * u, true)
		on.draw_arc(c, r, 0.0, TAU, 40, line, wide, true)
	if shape in [1, 3, 4]:
		var d: float = (2.1 if shape == 1 else 1.4) * u * (0.4 + 0.6 * thick) * (length if shape == 1 else 1.0)
		if outline:
			on.draw_circle(c, d + 1.0 * u, rim, true, -1.0, true)
		on.draw_circle(c, d, line, true, -1.0, true)
