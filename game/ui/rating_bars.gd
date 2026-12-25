class_name RatingBars
extends Control
## Up to six numbers out of 100, each with a bar, in two columns.

var font: Font
var _values: Dictionary = {}

func show_rating(values: Dictionary) -> void:
	_values = values
	queue_redraw()

func _draw() -> void:
	var keys: Array = _values.keys()
	var wide: float = (size.x - 22.0) * 0.5
	for i: int in keys.size():
		var at: Vector2 = Vector2((wide + 22.0) * (i / 3), 4.0 + (i % 3) * 29.0)
		var v: int = int(_values[keys[i]])
		draw_string(font, at + Vector2(0, 12), Inventory.RATING.get(keys[i], keys[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Inventory.INK, 0.8))
		var number: String = "%d/100" % v
		draw_string(font, at + Vector2(wide - font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, 12), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Inventory.INK)
		draw_rect(Rect2(at + Vector2(0, 17), Vector2(wide, 5)), Color(1, 1, 1, 0.13))
		draw_rect(Rect2(at + Vector2(0, 17), Vector2(wide * v / 100.0, 5)), Inventory.TEAL)
