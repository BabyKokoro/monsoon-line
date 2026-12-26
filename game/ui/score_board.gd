class_name ScoreBoard
extends Control
## Kills, deaths and assists of everybody, shown while Tab is held.

const INK: Color = Color("ece7da")
const YELLOW: Color = Color("f2a81d")
const TEAMS: Array[Array] = [["ember", "TERRORIST", "ff7a5c"], ["reef", "COUNTER TERRORIST", "5fe0d3"]]

var score: Score
var weapons: Weapons
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if score == null:
		return
	var u: float = clampf(size.y / 720.0, 0.75, 1.6)
	var wide: float = 396.0 * u
	var high: float = (64.0 + 31.0 * 5.0 + 10.0) * u
	var top: float = size.y * 0.5 - high * 0.5 - 20.0 * u
	for i: int in 2:
		var x: float = size.x * 0.5 + (-wide - 8.0 * u if i == 0 else 8.0 * u)
		var colour: Color = Color(TEAMS[i][2])
		draw_rect(Rect2(x, top, wide, high), Color(0.03, 0.06, 0.07, 0.86))
		draw_rect(Rect2(x, top, wide, 3.0 * u), colour)
		draw_string(_title, Vector2(x + 16 * u, top + 37 * u), TEAMS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * u), colour)
		_right(_title, Vector2(x + wide - 16 * u, top + 39 * u), str(score.totals[TEAMS[i][0]]), int(34 * u), INK)
		for c: int in 3:
			_right(_text, Vector2(x + wide - (124 - c * 54) * u, top + 58 * u), ["Kill", "Death", "Assist"][c], int(12 * u), Color(INK, 0.6))
		var y: float = top + 64.0 * u
		for p: Dictionary in score.side(TEAMS[i][0]):
			if p["me"]:
				draw_rect(Rect2(x + 4 * u, y + 1.0 * u, wide - 8 * u, 29 * u), Color(YELLOW, 0.16))
			var ink: Color = YELLOW if p["me"] else INK
			draw_string(_text, Vector2(x + 16 * u, y + 21 * u), p["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u), ink)
			for c: int in 3:
				_right(_text, Vector2(x + wide - (124 - c * 54) * u, y + 21 * u), str(p[["kills", "deaths", "assists"][c]]), int(15 * u), ink)
			y += 31.0 * u
	var line: String = "Accuracy %d%%     Headshots %d     Time %s" % [roundi(100.0 * weapons.hits / weapons.shots) if weapons.shots > 0 else 0, weapons.headshots, score.clock()]
	var w: float = _text.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u)).x
	draw_rect(Rect2(size.x * 0.5 - wide - 8 * u, top + high + 6 * u, wide * 2.0 + 16 * u, 34 * u), Color(0.03, 0.06, 0.07, 0.86))
	draw_string(_text, Vector2(size.x * 0.5 - w * 0.5, top + high + 28 * u), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u), INK)

func _right(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	draw_string(font, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
