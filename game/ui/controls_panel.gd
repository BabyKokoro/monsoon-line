class_name ControlsPanel
extends Control
## Lets the player give every action their own key or mouse button.

signal closed

var _waiting: String = ""
var _buttons: Dictionary = {}
var _hint: Label
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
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
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	column.add_child(head)
	head.add_child(KeyboardIcon.new())
	head.add_child(_label("CONTROLS", _title, 44))
	_hint = _label("Choose an action, then press the key or mouse button you want.", _text, 16)
	column.add_child(_hint)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 7)
	column.add_child(grid)
	# Two columns of actions, read downwards.
	var half: int = ceili(Controls.ACTIONS.size() / 2.0)
	for row: int in half:
		for i: int in [row, row + half]:
			if i >= Controls.ACTIONS.size():
				continue
			var a: Array = Controls.ACTIONS[i]
			var name_label: Label = _label(a[1], _text, 17)
			name_label.custom_minimum_size = Vector2(150, 0)
			grid.add_child(name_label)
			var b: Button = Button.new()
			b.custom_minimum_size = Vector2(170, 38)
			b.add_theme_font_override("font", _text)
			_plain(b)
			b.pressed.connect(_wait_for.bind(a[0]))
			grid.add_child(b)
			_buttons[a[0]] = b
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	for item: Array in [["Done", func() -> void: _close()], ["Reset to default", func() -> void:
		Controls.reset()
		_waiting = ""
		_show()]]:
		var f: Button = Button.new()
		f.text = item[0]
		f.custom_minimum_size = Vector2(170, 44)
		f.add_theme_font_override("font", _text)
		_plain(f, item[0] == "Done")
		f.pressed.connect(item[1])
		foot.add_child(f)
	_show()

func _plain(b: Button, strong: bool = false) -> void:
	for state: Array in [["normal", "f2a81d" if strong else "1b3037"], ["hover", "ffc14a" if strong else "294650"], ["pressed", "d9921a" if strong else "14252b"], ["focus", "ffc14a" if strong else "294650"]]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		b.add_theme_stylebox_override(state[0], box)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color("14100a") if strong else Color("ece7da"))

func _label(text: String, font: Font, font_size: int) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("ece7da"))
	return l

func _show() -> void:
	for a: String in _buttons:
		(_buttons[a] as Button).text = "Press a key" if a == _waiting else Controls.label(a)

func _wait_for(action: String) -> void:
	_waiting = action
	_show()

func _input(event: InputEvent) -> void:
	if not visible or _waiting.is_empty():
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		if not (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE):
			Controls.bind(_waiting, Controls.code_of(event))
		_waiting = ""
		_show()

func _close() -> void:
	visible = false
	closed.emit()
