class_name KeyboardIcon
extends Control
## A small drawn keyboard.

var colour: Color = Color("ece7da")

func _ready() -> void:
	custom_minimum_size = Vector2(46, 30)
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = colour
	box.set_border_width_all(2)
	box.set_corner_radius_all(5)
	draw_style_box(box, Rect2(1, 2, 44, 26))
	for row: int in 2:
		for i: int in 6:
			draw_rect(Rect2(6.0 + i * 6.0 + row * 1.5, 7.0 + row * 6.0, 3.6, 3.6), colour)
	draw_rect(Rect2(13, 20, 20, 3.6), colour)
