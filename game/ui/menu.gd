class_name Menu
extends Control
## Start and pause screen.

signal play
signal performance_test
signal changed

var sensitivity: float = 1.0
var volume: float = 0.7
var quality: int = 2
var play_button: Button
var _heading: Label
const QUALITY: Array[String] = ["Low", "Medium", "High"]
const FILE: String = "user://settings.cfg"

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_load()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.07, 0.72)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var title_font: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
	var text_font: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
	var column: VBoxContainer = VBoxContainer.new()
	column.anchor_top = 0.5
	column.anchor_bottom = 0.5
	column.offset_left = 72
	column.offset_top = -262
	column.custom_minimum_size = Vector2(380, 0)
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var logo: TextureRect = TextureRect.new()
	logo.texture = load("res://ui/logo.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.custom_minimum_size = Vector2(380, 118)
	column.add_child(logo)
	_heading = _label("Practice on Spice Depot. The other fighters walk around, but do not shoot back yet.", text_font, 16)
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.custom_minimum_size = Vector2(380, 0)
	column.add_child(_heading)
	play_button = Button.new()
	play_button.text = "START PRACTICE"
	play_button.custom_minimum_size = Vector2(300, 64)
	play_button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	play_button.add_theme_font_override("font", title_font)
	play_button.add_theme_font_size_override("font_size", 36)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		play_button.add_theme_color_override(state, Color("14100a"))
	for state: Array in [["normal", "f2a81d"], ["hover", "ffc14a"], ["pressed", "d9921a"], ["focus", "ffc14a"]]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		box.skew = Vector2(0.2, 0)
		play_button.add_theme_stylebox_override(state[0], box)
	play_button.pressed.connect(func() -> void: play.emit())
	column.add_child(play_button)
	column.add_child(_slider("Mouse sensitivity", 0.2, 3.0, sensitivity, text_font, func(v: float) -> void: sensitivity = v))
	column.add_child(_slider("Volume", 0.0, 1.0, volume, text_font, func(v: float) -> void: volume = v))
	var pick: OptionButton = OptionButton.new()
	pick.add_theme_font_override("font", text_font)
	pick.custom_minimum_size = Vector2(170, 40)
	for q: String in QUALITY:
		pick.add_item(q)
	pick.selected = quality
	pick.item_selected.connect(func(i: int) -> void:
		quality = i
		_store())
	column.add_child(_row("Graphics", pick, text_font))
	var test: Button = Button.new()
	test.text = "Performance test"
	test.flat = true
	test.add_theme_font_override("font", text_font)
	test.size_flags_horizontal = SIZE_SHRINK_BEGIN
	test.pressed.connect(func() -> void: performance_test.emit())
	column.add_child(test)
	var keys: Label = _label("WASD   move\nMouse   look and fire\nRight mouse   aim\nR   reload\n1 to 5, wheel   change weapon\nSpace   jump\nC   crouch\nShift   walk quietly\nEsc   pause", text_font, 16)
	keys.anchor_left = 1.0
	keys.anchor_right = 1.0
	keys.anchor_top = 0.5
	keys.anchor_bottom = 0.5
	keys.offset_left = -330
	keys.offset_top = -128
	add_child(keys)

func paused() -> void:
	play_button.text = "RESUME"

func _label(text: String, font: Font, font_size: int) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("ece7da"))
	return l

func _row(text: String, control: Control, font: Font) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = _label(text, font, 16)
	l.custom_minimum_size = Vector2(170, 0)
	row.add_child(l)
	row.add_child(control)
	return row

func _slider(text: String, low: float, high: float, value: float, font: Font, apply: Callable) -> HBoxContainer:
	var s: HSlider = HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(200, 34)
	s.value_changed.connect(func(v: float) -> void:
		apply.call(v)
		_store())
	return _row(text, s, font)

func _load() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(FILE) == OK:
		sensitivity = clampf(file.get_value("play", "sensitivity", 1.0), 0.2, 3.0)
		volume = clampf(file.get_value("play", "volume", 0.7), 0.0, 1.0)
		quality = clampi(file.get_value("play", "quality", 2), 0, 2)

func _store() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("play", "sensitivity", sensitivity)
	file.set_value("play", "volume", volume)
	file.set_value("play", "quality", quality)
	file.save(FILE)
	changed.emit()
