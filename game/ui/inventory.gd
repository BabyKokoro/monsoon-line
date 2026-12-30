class_name Inventory
extends Control
## Choose what to carry, slot by slot, with arrows. Only Enter keeps the choice; closing the window drops it.

signal closed
signal accepted
signal clicked

const RATING: Dictionary = {"damage": "Damage", "accuracy": "Accuracy", "fire_rate": "Fire rate", "range": "Range", "control": "Control", "mobility": "Mobility", "stab": "Stab", "stab_behind": "Stab from behind", "from_behind": "From behind", "reach": "Reach", "area": "Area", "duration": "Duration"}
const INK: Color = Color("ece7da")
const YELLOW: Color = Color("f2a81d")
const TEAL: Color = Color("2fb5a8")

var row: int = 0
var _before: Dictionary = {}    # the choice as it was when the window opened
var _note: Label
## Seconds until the next life while the player is down; 0 when nobody is waiting.
var countdown: float = 0.0:
	set(v):
		countdown = v
		if visible and v > 0.0:
			_note.text = "Back in %d. Enter takes these with you." % ceili(v)
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _rows: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.07, 0.80)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle: CenterContainer = CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	middle.add_child(column)
	var head: HBoxContainer = HBoxContainer.new()
	column.add_child(head)
	head.add_child(_label("INVENTORY", _title, 38))
	_note = _label("", _text, 15)
	var note: Label = _note
	note.size_flags_horizontal = SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.size_flags_vertical = SIZE_SHRINK_END
	head.add_child(note)
	for i: int in Loadout.SLOTS.size():
		column.add_child(_make_row(i))
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	foot.add_child(_button("Enter   Confirm", true, func() -> void: accept()))
	refresh()

## when: "now", "life" or "round", see MatchRules.swap_when.
func open(when: String) -> void:
	_before = Loadout.chosen.duplicate()
	_note.text = {"now": "Enter puts these into your hands at once.", "life": "Enter keeps these for your next life.", "round": "Enter keeps these for the next round."}[when]
	refresh()
	visible = true

func accept() -> void:
	Loadout.store()
	accepted.emit()

## Closed without Enter: nothing has changed.
func cancel() -> void:
	Loadout.chosen = _before.duplicate()
	closed.emit()

func _make_row(i: int) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1060, 104)
	panel.mouse_entered.connect(func() -> void:
		row = i
		refresh())
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_child(line)
	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.custom_minimum_size = Vector2(150, 0)
	name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	name_box.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(name_box)
	name_box.add_child(_label(Loadout.SLOTS[i][1], _text, 15))
	var key: Label = _label("", _text, 13)
	key.modulate.a = 0.6
	name_box.add_child(key)
	line.add_child(_arrow(i, -1))
	var picture: TextureRect = TextureRect.new()
	picture.custom_minimum_size = Vector2(230, 92)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(picture)
	line.add_child(_arrow(i, 1))
	var words: VBoxContainer = VBoxContainer.new()
	words.custom_minimum_size = Vector2(196, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(words)
	var title: Label = _label("", _title, 30)
	words.add_child(title)
	var about: Label = _label("", _text, 13)
	about.modulate.a = 0.75
	words.add_child(about)
	var bars: RatingBars = RatingBars.new()
	bars.font = _text
	bars.custom_minimum_size = Vector2(340, 88)
	bars.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(bars)
	_rows.append({"panel": panel, "picture": picture, "title": title, "about": about, "bars": bars, "key": key, "slot": i})
	return panel

func refresh() -> void:
	for r: Dictionary in _rows:
		var i: int = r["slot"]
		var s: Array = Loadout.SLOTS[i]
		var id: String = Loadout.chosen[s[0]]
		var w: Dictionary = Items.weapon(id)
		(r["picture"] as TextureRect).texture = Items.picture(id)
		(r["title"] as Label).text = (w["name"] as String).to_upper()
		var spare: String = "%d / %d rounds. " % [int(w["magazine"]), int(w["reserve"])] if Items.is_gun(w) else ""
		(r["about"] as Label).text = "%s\n%s%s" % [w["note"], spare, "%d of %d" % [(s[2] as Array).find(id) + 1, s[2].size()]]
		(r["key"] as Label).text = "Key " + Controls.label("slot%d" % (i + 1))
		(r["bars"] as RatingBars).show_rating(w.get("rating", {}))
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.10, 0.19, 0.22, 0.96) if i == row else Color(0.06, 0.11, 0.13, 0.92)
		box.border_width_left = 4
		box.border_color = YELLOW if i == row else Color(1, 1, 1, 0.06)
		box.set_content_margin_all(6)
		box.content_margin_left = 16
		(r["panel"] as PanelContainer).add_theme_stylebox_override("panel", box)

func change(slot: int, by: int) -> void:
	row = slot
	Loadout.step(slot, by)
	clicked.emit()
	refresh()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	var code: Key = (event as InputEventKey).physical_keycode
	if code in [KEY_UP, KEY_DOWN]:
		row = posmod(row + (1 if code == KEY_DOWN else -1), _rows.size())
		refresh()
	elif code in [KEY_LEFT, KEY_RIGHT]:
		change(row, 1 if code == KEY_RIGHT else -1)
	elif not event.is_echo() and code in [KEY_ENTER, KEY_KP_ENTER]:
		accept()
	elif not event.is_echo() and (code == KEY_ESCAPE or Controls.matches(event, "inventory")):
		cancel()
	else:
		return
	get_viewport().set_input_as_handled()

func _arrow(slot: int, by: int) -> Button:
	var b: Button = _button("", false, func() -> void: change(slot, by))
	b.custom_minimum_size = Vector2(46, 88)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.disabled = Loadout.SLOTS[slot][2].size() < 2
	b.tooltip_text = "Next" if by > 0 else "Previous"
	b.draw.connect(func() -> void:
		var c: Vector2 = b.size * 0.5
		var w: float = 8.0 * by
		b.draw_colored_polygon(PackedVector2Array([c + Vector2(-w, -15), c + Vector2(w, 0), c + Vector2(-w, 15)]), Color(INK, 0.22) if b.disabled else (YELLOW if b.is_hovered() else INK)))
	return b

func _button(text: String, strong: bool, act: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 42)
	b.add_theme_font_override("font", _text)
	for state: Array in [["normal", "f2a81d" if strong else "1b3037"], ["hover", "ffc14a" if strong else "294650"], ["pressed", "d9921a" if strong else "14252b"], ["disabled", "14252b"]]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		b.add_theme_stylebox_override(state[0], box)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("14100a") if strong else INK)
	b.pressed.connect(act)
	return b

func _label(text: String, font: Font, font_size: int) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	return l
