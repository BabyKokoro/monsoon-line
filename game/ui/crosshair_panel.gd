class_name CrosshairPanel
extends Control
## Where the player makes the crosshair his own. What it will look like is shown at once, over something dark and something light.

signal closed

var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _preview: Control = Control.new()
var _rows: VBoxContainer = VBoxContainer.new()
var _swatches: Array[Button] = []
var _age: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Crosshair.fetch()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.07, 0.94)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle: CenterContainer = CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	middle.add_child(column)
	column.add_child(_label("CROSSHAIR", _title, 44))
	var both: HBoxContainer = HBoxContainer.new()
	both.add_theme_constant_override("separation", 36)
	column.add_child(both)
	_preview.custom_minimum_size = Vector2(360, 300)
	_preview.clip_contents = true
	_preview.draw.connect(_draw_preview)
	both.add_child(_preview)
	_rows.add_theme_constant_override("separation", 10)
	both.add_child(_rows)
	_fill()
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	for item: Array in [["Done", _close], ["Reset to default", func() -> void:
		Crosshair.reset()
		_fill()]]:
		var b: Button = Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(170, 44)
		b.add_theme_font_override("font", _text)
		b.pressed.connect(item[1])
		foot.add_child(b)

func _process(delta: float) -> void:
	if visible:
		_age += delta
		_preview.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	visible = false
	closed.emit()

func _fill() -> void:
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var pick: OptionButton = OptionButton.new()
	pick.custom_minimum_size = Vector2(230, 36)
	pick.add_theme_font_override("font", _text)
	for s: String in Crosshair.SHAPES:
		pick.add_item(s)
	pick.selected = Crosshair.shape
	pick.item_selected.connect(func(i: int) -> void:
		Crosshair.shape = i
		Crosshair.keep())
	_rows.add_child(_row("Shape", pick))
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	_swatches.clear()
	for i: int in Crosshair.COLOURS.size():
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(28, 28)
		b.pressed.connect(func() -> void:
			Crosshair.colour = i
			Crosshair.keep()
			_mark())
		line.add_child(b)
		_swatches.append(b)
	_mark()
	_rows.add_child(_row("Colour", line))
	_rows.add_child(_row("Size", _slider(0.4, 2.0, Crosshair.length, func(v: float) -> void: Crosshair.length = v)))
	_rows.add_child(_row("Thickness", _slider(0.5, 2.5, Crosshair.thick, func(v: float) -> void: Crosshair.thick = v)))
	_rows.add_child(_row("Dark edge", _tick(Crosshair.outline, func(v: bool) -> void: Crosshair.outline = v)))
	_rows.add_child(_row("Opens with the spread", _tick(Crosshair.opens, func(v: bool) -> void: Crosshair.opens = v)))

func _mark() -> void:
	for i: int in _swatches.size():
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box: StyleBoxFlat = StyleBoxFlat.new()
			box.bg_color = Crosshair.COLOURS[i]
			box.set_border_width_all(3)
			box.border_color = Color("f2a81d") if i == Crosshair.colour else Color(0.03, 0.06, 0.07)
			box.set_expand_margin_all(3.0 if i == Crosshair.colour else 0.0)
			_swatches[i].add_theme_stylebox_override(state, box)

func _draw_preview() -> void:
	var s: Vector2 = _preview.size
	_preview.draw_rect(Rect2(Vector2.ZERO, s), Color("39464b"))
	_preview.draw_rect(Rect2(s.x * 0.5, 0, s.x * 0.5, s.y), Color("d9c79a"))
	_preview.draw_rect(Rect2(0, s.y * 0.62, s.x * 0.5, s.y * 0.38), Color("1b2529"))
	_preview.draw_rect(Rect2(s.x * 0.5, s.y * 0.62, s.x * 0.5, s.y * 0.38), Color("a5502f"))
	# It opens and closes as it does while shooting.
	var gap: float = (5.0 + 7.0 * pow(maxf(0.0, sin(_age * 2.2)), 2.0)) * 1.2
	for at: Vector2 in [Vector2(0.5, 0.5), Vector2(0.25, 0.3), Vector2(0.75, 0.3), Vector2(0.25, 0.8), Vector2(0.75, 0.8)]:
		Crosshair.draw(_preview, (s * at).round(), 1.2, gap)

func _label(words: String, font: Font, high: int) -> Label:
	var l: Label = Label.new()
	l.text = words
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", high)
	l.add_theme_color_override("font_color", Color("ece7da"))
	return l

func _row(words: String, control: Control) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = _label(words, _text, 17)
	l.custom_minimum_size = Vector2(200, 36)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	row.add_child(control)
	return row

func _slider(low: float, high: float, value: float, apply: Callable) -> HSlider:
	var s: HSlider = HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(230, 36)
	s.value_changed.connect(func(v: float) -> void:
		apply.call(v)
		Crosshair.keep())
	return s

func _tick(on: bool, apply: Callable) -> CheckButton:
	var box: CheckButton = CheckButton.new()
	box.button_pressed = on
	box.toggled.connect(func(v: bool) -> void:
		apply.call(v)
		Crosshair.keep())
	return box
