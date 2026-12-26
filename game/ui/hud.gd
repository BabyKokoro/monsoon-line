class_name Hud
extends Control
## Crosshair, scope, ammunition and practice numbers. Reads state only.

var weapons: Weapons
var player: Player
var targets: Array[PracticeTarget] = []
var effects: Effects
var health: float = 100.0
var white: float = 0.0
var red: float = 0.0
var away: float = 0.0
var _word: String = ""
var _word_left: float = 0.0
var _seen: Dictionary = {}
var _count: int = 0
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

var offer: String = ""          # the gun on the ground that can be taken now

func show_word(line: String) -> void:
	_word = line
	_word_left = 1.4

func add_feed(line: String) -> void:
	feed.push_front([line, 4.0])
	if feed.size() > 4:
		feed.pop_back()

func _process(delta: float) -> void:
	_hit = maxf(0.0, _hit - delta * 4.5)
	_word_left = maxf(0.0, _word_left - delta)
	white = maxf(0.0, white - delta)
	red = maxf(0.0, red - delta * 1.6)
	_count += 1
	for f: Array in feed:
		f[1] -= delta
	feed = feed.filter(func(f: Array) -> bool: return f[1] > 0.0)
	queue_redraw()

func _draw() -> void:
	if weapons == null:
		return
	var c: Vector2 = size * 0.5
	var u: float = clampf(size.y / 720.0, 0.75, 1.6)
	_names(u)
	var here: Vector3 = weapons.camera.global_position
	var fog: float = effects.smoke_between(here, here - weapons.camera.global_basis.z * 0.3)
	if fog > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.52, 0.51, 0.93 * fog))
	if weapons.scoped():
		_scope(c)
	elif not weapons.is_gun():
		draw_circle(c, 2.6 * u, Color(0, 0, 0, 0.5))
		draw_circle(c, 1.7 * u, Color.WHITE)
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
	_health(u)
	if _word_left > 0.0:
		var wide: float = _text.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u)).x
		draw_string(_text, c + Vector2(-wide * 0.5, 62 * u), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u), Color(INK, minf(1.0, _word_left * 2.5)))
	if not offer.is_empty():
		var fs: int = int(17 * u)
		var w2: float = _text.get_string_size(offer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_rect(Rect2(c + Vector2(-w2 * 0.5 - 12 * u, 84 * u), Vector2(w2 + 24 * u, 30 * u)), Color(0.03, 0.06, 0.07, 0.72))
		draw_string(_text, c + Vector2(-w2 * 0.5, 105 * u), offer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
	if red > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.02, 0.01, 0.30 * red))
	if away > 0.0 and health <= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.04, 0.72))
		var line: String = "BACK IN %d" % ceili(away)
		var w: float = _title.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u)).x
		draw_string(_title, c - Vector2(w * 0.5, 0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), INK)
	if white > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.99, 0.96, clampf(white * 1.1, 0.0, 1.0)))
	for i: int in feed.size():
		var a: float = minf(1.0, feed[i][1])
		_right(_text, Vector2(size.x - 28 * u, (44 + i * 26) * u), feed[i][0], int(17 * u), Color(INK, a))

func _ammo(u: float) -> void:
	var id: String = weapons.current
	var y: float = size.y - 30 * u
	draw_rect(Rect2(size.x - 322 * u, size.y - 100 * u, 298 * u, 76 * u), Color(0.03, 0.06, 0.07, 0.72))
	if weapons.is_gun():
		var left: int = weapons.ammo[id]
		var full: int = int(weapons.data["magazine"])
		var shown: String = str(left)
		var spare: int = weapons.reserve[id]
		draw_string(_title, Vector2(size.x - 306 * u, y - 6 * u), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * u), YELLOW if left <= full * 0.25 else INK)
		var wide: float = _title.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * u)).x
		draw_string(_title, Vector2(size.x - 306 * u + wide + 8 * u, y - 6 * u), "/ %d" % spare, HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * u), YELLOW if spare == 0 else Color(INK, 0.75))
	elif weapons.HANDLING[id]["kind"] == "throw":
		draw_string(_title, Vector2(size.x - 306 * u, y - 6 * u), str(int(weapons.ammo[id])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * u), INK)
	_right(_title, Vector2(size.x - 40 * u, y - 24 * u), (weapons.data["name"] as String).to_upper(), int(32 * u), INK)
	var state: String = weapons.data["class"]
	if weapons.reloading > 0.0:
		state = "Reloading"
	elif weapons.is_gun() and weapons.ammo[id] <= 0 and weapons.reserve[id] <= 0:
		state = "No rounds left"
	_right(_text, Vector2(size.x - 40 * u, y - 2 * u), state, int(14 * u), Color(INK, 0.7))
	if weapons.reloading > 0.0:
		var k: float = weapons.reload_progress()
		draw_rect(Rect2(size.x - 322 * u, size.y - 28 * u, 298 * u * k, 4 * u), YELLOW)
	for i: int in weapons.carried.size():
		var item: String = weapons.carried[i]
		var on: bool = item == id
		var label: String = "%s  %s" % [Controls.label("slot%d" % (i + 1)), Items.weapon(item)["name"] if not item.is_empty() else "Empty"]
		_right(_text, Vector2(size.x - 28 * u, size.y - (122 + (weapons.carried.size() - 1 - i) * 22) * u), label, int(14 * u), YELLOW if on else Color(INK, 0.65 if weapons.has(item) else 0.25))

func _health(u: float) -> void:
	draw_rect(Rect2(24 * u, size.y - 74 * u, 214 * u, 50 * u), Color(0.03, 0.06, 0.07, 0.62))
	draw_string(_title, Vector2(38 * u, size.y - 36 * u), str(ceili(health)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(38 * u), INK if health > 30.0 else YELLOW)
	draw_rect(Rect2(98 * u, size.y - 53 * u, 126 * u, 8 * u), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(98 * u, size.y - 53 * u, 126 * u * health / 100.0, 8 * u), Color("2fb5a8") if health > 30.0 else YELLOW)

## Friends carry their name above the head, as long as nothing is in between.
func _names(u: float) -> void:
	var cam: Camera3D = weapons.camera
	for i: int in targets.size():
		var t: PracticeTarget = targets[i]
		if t.team != weapons.team or t.down >= 0.0:
			continue
		var top: Vector3 = t.global_position + Vector3.UP * 2.02
		var far: float = top.distance_to(cam.global_position)
		if far > 45.0 or cam.is_position_behind(top):
			continue
		if (_count + i) % 8 == 0 or not _seen.has(t):
			_seen[t] = t.get_world_3d().direct_space_state.intersect_ray(Ray.make(cam.global_position, top - Vector3.UP * 0.4)).is_empty() and effects.smoke_between(cam.global_position, top) < 0.5
		if not _seen[t]:
			continue
		var at: Vector2 = cam.unproject_position(top)
		if not Rect2(Vector2.ZERO, size).grow(20).has_point(at):
			continue
		var fs: int = int(13 * u)
		var wide: float = _text.get_string_size(t.nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_text, at + Vector2(-wide * 0.5, 1), t.nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7))
		draw_string(_text, at + Vector2(-wide * 0.5, 0), t.nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("5fe0d3"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 5) * u, at + Vector2(5, 5) * u, at + Vector2(0, 11) * u]), Color("5fe0d3"))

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
