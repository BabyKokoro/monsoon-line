class_name Hud
extends Control
## Crosshair, scope, ammunition and practice numbers. Reads state only.

var weapons: Weapons
var player: Player
var downs: int = 0
var seconds: float = 0.0
var feed: Array = []
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _hit: float = 0.0
var _hit_down: bool = false
const INK: Color = Color("ece7da")
const YELLOW: Color = Color("f2a81d")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func show_hit(_part: String, down: bool) -> void:
	_hit = 1.0
	_hit_down = down

func add_feed(line: String) -> void:
	feed.push_front([line, 4.0])
	if feed.size() > 4:
		feed.pop_back()

func _process(delta: float) -> void:
	_hit = maxf(0.0, _hit - delta * 4.5)
	for f: Array in feed:
		f[1] -= delta
	feed = feed.filter(func(f: Array) -> bool: return f[1] > 0.0)
	queue_redraw()

func _draw() -> void:
	if weapons == null:
		return
	var c: Vector2 = size * 0.5
	var u: float = clampf(size.y / 720.0, 0.75, 1.6)
	if weapons.scoped():
		_scope(c)
	elif weapons.aim > 0.6:
		draw_circle(c, 2.4 * u, Color("ff5a2a"))
	else:
		var pixels: float = size.y * 0.5 / tan(deg_to_rad(weapons.camera.fov * 0.5))
		var gap: float = maxf(4.0, tan(deg_to_rad(weapons.spread_now())) * pixels)
		var alpha: float = 1.0 - weapons.aim * 1.4
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * gap, c + d * (gap + 9.0 * u), Color(0, 0, 0, 0.55 * alpha), 4.0 * u)
			draw_line(c + d * gap, c + d * (gap + 9.0 * u), Color(1, 1, 1, alpha), 2.0 * u)
	if _hit > 0.0:
		var hc: Color = Color("ff6a3a") if _hit_down else Color.WHITE
		hc.a = _hit
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * 7.0 * u, c + d * 15.0 * u, hc, 2.6 * u)
	_ammo(u)
	_numbers(u)
	for i: int in feed.size():
		var a: float = minf(1.0, feed[i][1])
		_right(_text, Vector2(size.x - 28 * u, (44 + i * 26) * u), feed[i][0], int(17 * u), Color(INK, a))

func _ammo(u: float) -> void:
	var id: String = weapons.current
	var y: float = size.y - 30 * u
	draw_rect(Rect2(size.x - 322 * u, size.y - 100 * u, 298 * u, 76 * u), Color(0.03, 0.06, 0.07, 0.72))
	var left: int = weapons.ammo[id]
	var full: int = int(weapons.data["magazine"])
	var shown: String = "..." if weapons.reloading > 0.0 else str(left)
	draw_string(_title, Vector2(size.x - 306 * u, y - 6 * u), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * u), YELLOW if left <= full * 0.25 else INK)
	_right(_title, Vector2(size.x - 40 * u, y - 24 * u), (weapons.data["name"] as String).to_upper(), int(32 * u), INK)
	_right(_text, Vector2(size.x - 40 * u, y - 2 * u), "Reloading" if weapons.reloading > 0.0 else "%d per magazine" % full, int(14 * u), Color(INK, 0.7))
	if weapons.reloading > 0.0:
		var k: float = 1.0 - weapons.reloading / float(weapons.data["reload"])
		draw_rect(Rect2(size.x - 322 * u, size.y - 28 * u, 298 * u * k, 4 * u), YELLOW)
	for i: int in Weapons.SLOTS.size():
		var on: bool = Weapons.SLOTS[i] == id
		var label: String = "%d  %s" % [i + 1, Items.weapon(Weapons.SLOTS[i])["name"]]
		_right(_text, Vector2(size.x - 28 * u, size.y - (122 + (Weapons.SLOTS.size() - 1 - i) * 22) * u), label, int(14 * u), YELLOW if on else Color(INK, 0.6))

func _numbers(u: float) -> void:
	draw_rect(Rect2(24 * u, 22 * u, 176 * u, 92 * u), Color(0.03, 0.06, 0.07, 0.62))
	draw_string(_title, Vector2(40 * u, 72 * u), str(downs), HORIZONTAL_ALIGNMENT_LEFT, -1, int(50 * u), INK)
	draw_string(_text, Vector2(40 * u, 100 * u), "Eliminations", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u), Color(INK, 0.75))
	var share: int = roundi(100.0 * weapons.hits / weapons.shots) if weapons.shots > 0 else 0
	_right(_text, Vector2(186 * u, 58 * u), "%d%%" % share, int(18 * u), INK)
	_right(_text, Vector2(186 * u, 80 * u), "%d:%02d" % [int(seconds) / 60, int(seconds) % 60], int(16 * u), Color(INK, 0.75))

func _scope(c: Vector2) -> void:
	var r: float = minf(size.x, size.y) * 0.45
	var points: PackedVector2Array = []
	var inner: int = 72
	for i: int in inner + 1:
		points.append(c + Vector2.from_angle(TAU * i / inner) * r)
	for i: int in inner:
		var a: Vector2 = (points[i] - c).normalized() * size.length()
		var b: Vector2 = (points[i + 1] - c).normalized() * size.length()
		draw_colored_polygon(PackedVector2Array([points[i], c + a, c + b, points[i + 1]]), Color(0.01, 0.015, 0.02))
	draw_arc(c, r, 0, TAU, 96, Color(0, 0, 0), 5.0, true)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0, 0, 0, 0.9), 1.5)
	draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0, 0, 0, 0.9), 1.5)
	draw_circle(c, 2.0, Color("ff5a2a"))

func _right(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(w, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
