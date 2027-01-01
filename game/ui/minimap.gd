class_name Minimap
extends Control
## The map from above with the player in the middle. North stays up; the arrow shows where the player looks.
## Friends are always there. An enemy while the player or a friend sees them, and for a moment after they fire.

const REACH: Array[float] = [13.0, 20.0, 30.0]   # metres from the middle to the edge, for each zoom step
const PIXELS: float = 16.0      # of the picture, for one metre
const CORNER: Vector2 = Vector2(-31.0, -23.5)   # of the picture, in metres
const INK: Color = Color("ece7da")
const FRIEND: Color = Color("5fe0d3")
const FOE: Color = Color("ff5638")
const LOST: Color = Color("ff2a1f")   # a cross where a friend went down, until he is back

var weapons: Weapons
var player: Player
var targets: Array[PracticeTarget] = []
var charge: Node3D = null       # the C4, while it lies somewhere
var zoom: int = 1
var _shown: float = 20.0
var _turn: bool = false
var _tip: Texture2D = load("res://assets/icons/arrow.png")
var _spot: Texture2D = load("res://assets/icons/dot.png")
var _picture: Texture2D = load("res://assets/minimap.png")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func turn_zoom(by: int) -> void:
	zoom = clampi(zoom + by, 0, REACH.size() - 1)

func _process(delta: float) -> void:
	_shown = lerpf(_shown, REACH[zoom], 1.0 - exp(-delta * 12.0))
	_turn = not _turn
	if _turn:
		queue_redraw()   # every second frame: it is small, and nobody aims at it

## Of the player, or of the fighter whose eyes the ghost borrows.
var eyes_of: Bot = null
func _here() -> Vector3:
	return eyes_of.body.global_position if eyes_of else player.global_position

func _looks() -> float:
	return 180.0 - rad_to_deg(atan2(eyes_of.gaze_way().x, eyes_of.gaze_way().z)) if eyes_of else player.heading

func _draw() -> void:
	if player == null:
		return
	var u: float = size.x / 168.0
	var box: Rect2 = Rect2(Vector2.ZERO, Vector2(size.x, size.x))
	draw_rect(box, Color(0.03, 0.06, 0.07, 0.62))
	var here: Vector2 = Vector2(_here().x, _here().z)
	var per: float = box.size.x * 0.5 / _shown   # screen pixels for one metre
	# Only the part of the picture that exists is drawn.
	var want: Rect2 = Rect2((here - Vector2.ONE * _shown - CORNER) * PIXELS, Vector2.ONE * _shown * 2.0 * PIXELS)
	var have: Rect2 = want.intersection(Rect2(Vector2.ZERO, _picture.get_size()))
	if have.has_area():
		var k: float = per / PIXELS
		draw_texture_rect_region(_picture, Rect2((have.position - want.position) * k, have.size * k), have, Color(1, 1, 1, 0.92))
	var middle: Vector2 = box.size * 0.5
	for name: String in SpiceDepot.SITES:
		var site: Vector2 = ((SpiceDepot.SITES[name] as Rect2).get_center() - here) * per + middle
		if box.grow(-9.0 * u).has_point(site):
			var fs: int = int(17 * u)
			draw_string(_text, site + Vector2(-_text.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, 6 * u), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f2a81d"))
	var ahead: float = deg_to_rad(_looks()) - PI * 0.5
	var fan: PackedVector2Array = [middle]
	var half: float = deg_to_rad(weapons.camera.fov * 0.5 * size_ratio())
	for i: int in 9:
		fan.append(middle + Vector2.from_angle(ahead + lerpf(-half, half, i / 8.0)) * 46.0 * u)
	draw_colored_polygon(fan, Color(1.0, 0.95, 0.8, 0.16))
	for t: PracticeTarget in targets:
		if eyes_of and t == eyes_of.body:
			continue
		var mine: bool = t.team == (eyes_of.body.team if eyes_of else weapons.team)
		if mine and t.down >= 0.0 and t.global_position.y > -5.0:
			var fell: Vector2 = (Vector2(t.global_position.x, t.global_position.z) - here) * per
			if maxf(absf(fell.x), absf(fell.y)) < middle.x - 5.0 * u:
				_cross(fell + middle, 4.6 * u, u)
			continue
		if t.down >= 0.0 or t.global_position.y < -5.0 or (not mine and not _is_shown(t)):
			continue
		var at: Vector2 = (Vector2(t.global_position.x, t.global_position.z) - here) * per
		var inside: bool = maxf(absf(at.x), absf(at.y)) < middle.x - 6.0 * u
		if not inside:
			if not mine:
				continue
			at *= (middle.x - 6.0 * u) / maxf(absf(at.x), absf(at.y))   # friends wait at the rim
		at += middle
		if mine:
			var way: Vector2 = Vector2(t.front().x, t.front().z)
			if inside:
				_arrow(at, way, 5.6 * u, FRIEND)
			else:
				_dot(at, 2.4 * u, Color(FRIEND, 0.75))
		else:
			var a: float = minf(1.0, t.seen * 2.5) if t.seen > 0.0 else 1.0
			_dot(at, 5.2 * u, Color(0.1, 0.0, 0.0, 0.55 * a))
			_dot(at, 3.7 * u, Color(FOE, a))
	if is_instance_valid(charge):
		var lies: Vector2 = (Vector2(charge.global_position.x, charge.global_position.z) - here) * per
		lies *= minf(1.0, (middle.x - 7.0 * u) / maxf(0.001, maxf(absf(lies.x), absf(lies.y))))   # it waits at the rim
		lies += middle
		draw_rect(Rect2(lies - Vector2(5.4, 4.2) * u, Vector2(10.8, 8.4) * u), Color(0.05, 0.04, 0.02, 0.9))
		draw_rect(Rect2(lies - Vector2(4.2, 3.0) * u, Vector2(8.4, 6.0) * u), Color("ff7a1f"))
		draw_rect(Rect2(lies - Vector2(2.6, 1.5) * u, Vector2(3.0, 1.6) * u), Color(0.05, 0.04, 0.02))
	_arrow(middle, Vector2.from_angle(ahead), 7.6 * u, Color("f2a81d"))
	draw_rect(box, Color(INK, 0.35), false, 1.5 * u)
	# Where this is, and the keys that zoom.
	var strip: Rect2 = Rect2(0, box.size.y, size.x, 22.0 * u)
	draw_rect(strip, Color(0.03, 0.06, 0.07, 0.78))
	draw_string(_text, strip.position + Vector2(8, 16) * u, SpiceDepot.zone_at(_here()), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * u), INK)
	for i: int in 2:
		var on: bool = zoom > 0 if i == 1 else zoom < REACH.size() - 1
		var c: Vector2 = strip.position + Vector2(size.x - (34 - i * 20) * u, 11 * u)
		draw_line(c - Vector2(4, 0) * u, c + Vector2(4, 0) * u, Color(INK, 0.95 if on else 0.3), 1.8 * u)
		if i == 1:
			draw_line(c - Vector2(0, 4) * u, c + Vector2(0, 4) * u, Color(INK, 0.95 if on else 0.3), 1.8 * u)

## An enemy whom this side sees now, or has just seen.
func _is_shown(t: PracticeTarget) -> bool:
	if eyes_of == null or eyes_of.body.team == weapons.team:
		return t.seen > 0.0
	return eyes_of.squad.bots.any(func(b: Bot) -> bool: return b.body.team == eyes_of.body.team and b.body.down < 0.0 and b.sees(t.number))

func _cross(at: Vector2, r: float, u: float) -> void:
	for pen: Array in [[Color(0.06, 0.0, 0.0, 0.85), 4.6, 1.25], [LOST, 2.4, 1.0]]:
		for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			draw_line(at - way * r * pen[2], at + way * r * pen[2], pen[0], pen[1] * u, true)

func size_ratio() -> float:
	var v: Vector2 = get_viewport_rect().size
	return clampf(v.x / maxf(1.0, v.y), 1.0, 2.2)

func _arrow(at: Vector2, way: Vector2, s: float, colour: Color) -> void:
	draw_set_transform(at, way.angle())
	var r: float = s * 1.55
	draw_texture_rect(_tip, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(0.02, 0.04, 0.05, 0.85))
	r = s * 1.08
	draw_texture_rect(_tip, Rect2(-r, -r, r * 2.0, r * 2.0), false, colour)
	draw_set_transform(Vector2.ZERO)

## Pictures instead of circles: a shape would be built and sent to the graphics card in every frame.
func _dot(at: Vector2, r: float, colour: Color) -> void:
	draw_texture_rect(_spot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, colour)
