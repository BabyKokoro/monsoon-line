class_name Menu
extends Control
## Start and pause screen.

signal play
signal performance_test
signal changed
signal people_changed
signal number_changed

var sensitivity: float = 1.0
var volume: float = 0.7
var voices: float = 0.9          # commentator and radio, against everything else
var commentator: bool = true
var quality: int = 2
var blood: bool = true
var full_screen: bool = true
var limit: int = 0             # pictures per second at most, 0: as many as the screen shows
var enemies_walk: bool = true   # training: who is moving
var friends_walk: bool = true
var enemies_shoot: bool = true   # and who fights
var friends_shoot: bool = true
var skill: int = 1
const SKILLS: Array[String] = ["easy", "normal", "hard", "expert", "legend", "unreal"]
var enemies: int = 5            # how many take part
var team: int = 0               # 0: the player is a Counter Terrorist, 1: a Terrorist
var friends: int = 4
var controls: ControlsPanel
var viewer: ModelViewer
var cross: CrosshairPanel
var play_button: Button
var _heading: Label
const QUALITY: Array[String] = ["Low", "Medium", "High", "Ultra"]
const LIMITS: Array[int] = [30, 60, 120, 0]
var _leave: Control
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
	column.offset_top = -336
	column.custom_minimum_size = Vector2(380, 0)
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	var logo: TextureRect = TextureRect.new()
	logo.texture = load("res://ui/logo.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.custom_minimum_size = Vector2(380, 118)
	column.add_child(logo)
	_heading = _label("Practice on Spice Depot. Friends fight at your side, and enemies shoot back.", text_font, 16)
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.custom_minimum_size = Vector2(380, 0)
	column.add_child(_heading)
	if OS.has_feature("web"):   # which version this is, so nobody has to guess
		var which: Label = _label("Version " + str(JavaScriptBridge.eval("window.monsoon&&window.monsoon.version?window.monsoon.version():''")), text_font, 13)
		which.modulate.a = 0.7
		add_child(which)
		which.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 24)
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
	column.add_child(_slider("Voices", 0.0, 1.0, voices, text_font, func(v: float) -> void: voices = v))
	var pick: OptionButton = OptionButton.new()
	pick.add_theme_font_override("font", text_font)
	pick.custom_minimum_size = Vector2(170, 34)
	for q: String in QUALITY:
		pick.add_item(q)
	pick.selected = quality
	pick.item_selected.connect(func(i: int) -> void:
		quality = i
		_store())
	column.add_child(_row("Graphics", pick, text_font))
	var most: OptionButton = OptionButton.new()
	most.add_theme_font_override("font", text_font)
	most.custom_minimum_size = Vector2(170, 34)
	for n: int in LIMITS:
		most.add_item("%d FPS" % n if n > 0 else "Off")
	most.selected = maxi(0, LIMITS.find(limit))
	most.item_selected.connect(func(i: int) -> void:
		limit = LIMITS[i]
		_store())
	most.tooltip_text = "Off: as fast as the screen. A browser never draws faster than the screen."
	column.add_child(_row("FPS limit", most, text_font))
	column.add_child(_tick("Full screen", full_screen, text_font, func(v: bool) -> void: full_screen = v))
	column.add_child(_tick("Commentator", commentator, text_font, func(v: bool) -> void: commentator = v))
	column.add_child(_tick("Blood", blood, text_font, func(v: bool) -> void: blood = v))
	var test: Button = Button.new()
	test.text = "Graphics check (40 seconds)"
	test.flat = true
	test.add_theme_font_override("font", text_font)
	test.size_flags_horizontal = SIZE_SHRINK_BEGIN
	test.pressed.connect(func() -> void: performance_test.emit())
	if Trial.on():
		column.add_child(test)
	else:
		test.free()
	var out: Button = Button.new()
	out.text = "EXIT GAME"
	out.custom_minimum_size = Vector2(170, 44)
	out.size_flags_horizontal = SIZE_SHRINK_BEGIN
	out.add_theme_font_override("font", title_font)
	out.add_theme_font_size_override("font_size", 23)
	out.pressed.connect(ask_to_leave)
	column.add_child(out)
	# What the others do in training.
	var side: PanelContainer = PanelContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.5
	side.anchor_bottom = 0.5
	side.offset_left = -372
	side.offset_right = -72
	side.offset_top = -226
	side.offset_bottom = 244
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Color(0.07, 0.13, 0.15, 0.85)
	plate.border_width_top = 3
	plate.border_color = Color("f2a81d")
	plate.set_content_margin_all(18)
	side.add_theme_stylebox_override("panel", plate)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	side.add_child(lines)
	lines.add_child(_label("TRAINING", title_font, 28))
	lines.add_child(_number("Enemies", 1, 5, enemies, text_font, func(n: int) -> void: enemies = n))
	lines.add_child(_number("Friends", 0, 4, friends, text_font, func(n: int) -> void: friends = n))
	var end: OptionButton = OptionButton.new()
	end.add_theme_font_override("font", text_font)
	end.custom_minimum_size = Vector2(184, 34)
	end.add_item("Counter Terrorist")
	end.add_item("Terrorist")
	end.selected = team
	end.tooltip_text = "The team you play in. Changing it starts the training anew."
	end.item_selected.connect(func(i: int) -> void:
		team = i
		_store()
		number_changed.emit())
	var row: HBoxContainer = _row("Your side", end, text_font)
	(row.get_child(0) as Control).custom_minimum_size.x = 96   # the names of the teams are long
	lines.add_child(row)
	lines.add_child(_tick("Enemies walk", enemies_walk, text_font, func(v: bool) -> void: enemies_walk = v))
	lines.add_child(_tick("Friends walk", friends_walk, text_font, func(v: bool) -> void: friends_walk = v))
	lines.add_child(_tick("Enemies shoot", enemies_shoot, text_font, func(v: bool) -> void: enemies_shoot = v))
	lines.add_child(_tick("Friends shoot", friends_shoot, text_font, func(v: bool) -> void: friends_shoot = v))
	var good: OptionButton = OptionButton.new()
	good.add_theme_font_override("font", text_font)
	good.custom_minimum_size = Vector2(110, 38)
	for s: String in SKILLS:
		good.add_item(s.capitalize())
	good.selected = skill
	good.item_selected.connect(func(i: int) -> void:
		skill = i
		_store())
	lines.add_child(_row("Bot skill", good, text_font))
	var look: Button = Button.new()
	look.text = "FIGHTERS"
	look.add_theme_font_override("font", title_font)
	look.add_theme_font_size_override("font_size", 24)
	look.custom_minimum_size = Vector2(0, 46)
	look.pressed.connect(open_viewer)
	if Trial.on():
		lines.add_child(look)
		var note: Label = _label("Trial version: everything is unlocked. Press %s in the game for ghost mode." % Controls.label("ghost"), text_font, 13)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(260, 0)
		lines.add_child(note)
	else:
		look.free()
		var tip: Label = _label("Press %s in the game for ghost mode: fly round, or look through the eyes of a fighter." % Controls.label("ghost"), text_font, 13)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(260, 0)
		lines.add_child(tip)
	add_child(side)
	var keys: Button = _corner_button("Controls", -102)
	var icon: KeyboardIcon = KeyboardIcon.new()
	icon.position = Vector2(14, 11)
	keys.add_child(icon)
	var mark: Button = _corner_button("Crosshair", -186)
	mark.draw.connect(func() -> void: Crosshair.draw(mark, mark.size * 0.5, 1.15, 5.0))
	mark.pressed.connect(func() -> void:
		if cross == null:
			cross = CrosshairPanel.new()
			add_child(cross)
			cross.closed.connect(mark.queue_redraw)
		cross.visible = true)
	controls = ControlsPanel.new()
	controls.visible = false
	add_child(controls)
	keys.pressed.connect(func() -> void: controls.visible = true)

func _corner_button(hint: String, left: float) -> Button:
	var b: Button = Button.new()
	b.tooltip_text = hint
	b.custom_minimum_size = Vector2(74, 52)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.offset_left = left
	b.offset_right = left + 74
	b.offset_top = 26
	b.offset_bottom = 78
	for state: Array in [["normal", Color(0.07, 0.13, 0.15, 0.85)], ["hover", Color("294650")], ["pressed", Color("14252b")], ["focus", Color("294650")]]:
		var face: StyleBoxFlat = StyleBoxFlat.new()
		face.bg_color = state[1]
		b.add_theme_stylebox_override(state[0], face)
	add_child(b)
	return b

## Leaving needs a second click, so nobody drops out of a match by accident.
func ask_to_leave() -> void:
	if _leave:
		_leave.visible = true
		return
	_leave = ColorRect.new()
	(_leave as ColorRect).color = Color(0.02, 0.04, 0.05, 0.78)
	add_child(_leave)
	_leave.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var plate: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.13, 0.15)
	box.border_width_top = 3
	box.border_color = Color("f2a81d")
	box.set_content_margin_all(26)
	plate.add_theme_stylebox_override("panel", box)
	_leave.add_child(plate)
	plate.set_anchors_and_offsets_preset(PRESET_CENTER)
	plate.grow_horizontal = GROW_DIRECTION_BOTH
	plate.grow_vertical = GROW_DIRECTION_BOTH
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 16)
	plate.add_child(rows)
	rows.add_child(_label("LEAVE THE GAME?", load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2"), 34))
	var pair: HBoxContainer = HBoxContainer.new()
	pair.add_theme_constant_override("separation", 14)
	rows.add_child(pair)
	for b: Array in [["Stay", func() -> void: _leave.visible = false], ["Exit game", leave]]:
		var one: Button = Button.new()
		one.text = b[0]
		one.custom_minimum_size = Vector2(150, 46)
		one.add_theme_font_override("font", load("res://ui/fonts/saira-latin-600-normal.woff2"))
		one.pressed.connect(b[1])
		pair.add_child(one)

func leave() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.leave&&window.monsoon.leave()")
	else:
		get_tree().quit()

## Built when it is asked for, so nobody waits for it at the start.
func open_viewer() -> void:
	if viewer == null:
		viewer = ModelViewer.new()
		add_child(viewer)
		viewer.closed.connect(func() -> void:
			viewer.visible = false
			get_viewport().disable_3d = false
			if viewer.people_changed:
				people_changed.emit())
	viewer.visible = true
	get_viewport().disable_3d = true   # the map behind it would only cost time

## How many: a small list. The scene starts anew, since everybody has to take a place.
func _number(text: String, least: int, most: int, now: int, font: Font, apply: Callable) -> HBoxContainer:
	var pick: OptionButton = OptionButton.new()
	pick.add_theme_font_override("font", font)
	pick.custom_minimum_size = Vector2(110, 34)
	for n: int in range(least, most + 1):
		pick.add_item(str(n))
	pick.selected = now - least
	pick.item_selected.connect(func(i: int) -> void:
		apply.call(least + i)
		_store()
		number_changed.emit())
	return _row(text, pick, font)

## What was chosen before, for those who need it before there is a menu.
static func stored(what: String, otherwise: int) -> int:
	var file: ConfigFile = ConfigFile.new()
	return int(file.get_value("training", what, otherwise)) if file.load(FILE) == OK else otherwise

func _tick(text: String, on: bool, font: Font, apply: Callable) -> HBoxContainer:
	var box: CheckButton = CheckButton.new()
	box.button_pressed = on
	box.toggled.connect(func(v: bool) -> void:
		apply.call(v)
		_store())
	return _row(text, box, font)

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
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(0.93, 0.91, 0.85, 0.22)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", track)
	var filled: StyleBoxFlat = track.duplicate()
	filled.bg_color = Color("2fb5a8")
	s.add_theme_stylebox_override("grabber_area", filled)
	s.add_theme_stylebox_override("grabber_area_highlight", filled)
	s.value_changed.connect(func(v: float) -> void:
		apply.call(v)
		_store())
	return _row(text, s, font)

func _load() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(FILE) == OK:
		sensitivity = clampf(file.get_value("play", "sensitivity", 1.0), 0.2, 3.0)
		volume = clampf(file.get_value("play", "volume", 0.7), 0.0, 1.0)
		voices = clampf(file.get_value("play", "voices", 0.9), 0.0, 1.0)
		commentator = file.get_value("play", "commentator", true)
		blood = file.get_value("play", "blood", true)
		full_screen = file.get_value("play", "full_screen", true)
		enemies_walk = file.get_value("training", "enemies_walk", true)
		friends_walk = file.get_value("training", "friends_walk", true)
		enemies_shoot = file.get_value("training", "enemies_shoot", true)
		friends_shoot = file.get_value("training", "friends_shoot", true)
		skill = clampi(int(file.get_value("training", "skill", 1)), 0, SKILLS.size() - 1)
		enemies = clampi(int(file.get_value("training", "enemies", 5)), 1, 5)
		friends = clampi(int(file.get_value("training", "friends", 4)), 0, 4)
		team = clampi(int(file.get_value("training", "side", 0)), 0, 1)
		quality = clampi(file.get_value("play", "quality", 2), 0, 3)
		limit = int(file.get_value("play", "limit", 0))
		if not LIMITS.has(limit):
			limit = 0
	# The start page has to know it before the game is there, so the page keeps it.
	if OS.has_feature("web"):
		full_screen = str(JavaScriptBridge.eval("window.monsoon?window.monsoon.full():'yes'")) != "no"

func _store() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("play", "sensitivity", sensitivity)
	file.set_value("play", "volume", volume)
	file.set_value("play", "voices", voices)
	file.set_value("play", "commentator", commentator)
	file.set_value("play", "quality", quality)
	file.set_value("play", "limit", limit)
	file.set_value("play", "blood", blood)
	file.set_value("play", "full_screen", full_screen)
	file.set_value("training", "enemies_walk", enemies_walk)
	file.set_value("training", "friends_walk", friends_walk)
	file.set_value("training", "enemies_shoot", enemies_shoot)
	file.set_value("training", "friends_shoot", friends_shoot)
	file.set_value("training", "skill", skill)
	file.set_value("training", "enemies", enemies)
	file.set_value("training", "friends", friends)
	file.set_value("training", "side", team)
	file.save(FILE)
	changed.emit()
