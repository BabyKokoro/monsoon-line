class_name ModelViewer
extends Control
## Shows a fighter from all sides: assembled, taken apart, or one piece alone. The light is the light of the game.

signal closed

## Where a piece goes when everything is taken apart: metres to the left of the body, up, and forward.
const APART: Dictionary = {"Head": Vector3(0, 0.16, 0), "Helmet": Vector3(0, 0.50, 0), "Headset": Vector3(0.42, 0.26, 0), "Goggles": Vector3(-0.40, 0.22, 0.15), "Mask": Vector3(-0.42, 0.14, 0.10), "Scarf": Vector3(0.52, 0.16, 0.05), "Uniform": Vector3(0, 0, 0), "Vest": Vector3(0.86, 0.02, 0), "Badges": Vector3(-0.62, 0.22, 0), "Rank band": Vector3(-0.34, -0.10, 0), "Gloves": Vector3(-0.10, -0.12, 0.42), "Belt": Vector3(0.62, -0.10, 0), "Holster": Vector3(-0.34, -0.04, 0), "Trousers": Vector3(0, -0.12, 0), "Knee pads": Vector3(0, -0.10, 0.36), "Boots": Vector3(0, -0.24, 0), "gun": Vector3(0.60, -0.52, 0.10)}
const INK: Color = Color("ece7da")
const YELLOW: Color = Color("f2a81d")
const PLATE: Color = Color(0.05, 0.09, 0.105, 0.86)

var id: String = "reid_hollis"
var people_changed: bool = false   # the training field has to be set up again
var _walks: CheckButton = CheckButton.new()
var _mine: Button
var _names: Dictionary = {}
var spread: float = 0.0         # 0 assembled, 1 taken apart
var alone: String = ""          # the one piece that is shown, or nothing
var taken_off: Dictionary = {}     # pieces taken off
var turn: float = 0.35
var tilt: float = 0.06
var far: float = 3.6
var pieces: Dictionary = {}     # name -> node
var who: PerfWalker
var holds: String = ""          # the weapon in the hands; "-" for the one the character came with
var held: MeshInstance3D
var planting: PlantBody = null  # the C4 is being set
var aims: bool = false          # the gun goes to the shoulder and stays there
var seat: float = 0.0           # where it is on its way: 0 carried, 1 ready, 2 on the sights
var _alert: float = 0.0
var _raised: float = 0.0
var _breath: float = 0.0
var _aim_button: Button
var _again: int = 0             # frames in which the arms are set once more
var _choice: OptionButton = OptionButton.new()
var _offers: Array[String] = []
var _views: SubViewportContainer = SubViewportContainer.new()
var _view: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
var _table: Node3D = Node3D.new()
var _homes: Dictionary = {}
var _middles: Dictionary = {}
var _reach: Dictionary = {}
var _under: Dictionary = {}     # what is seen of the body when the piece of this name is taken off
var _shown_spread: float = 0.0
var _aim: Vector3 = Vector3(0, 0.95, 0)
var _shown_far: float = 3.6
var _dragging: bool = false
var _pointer: Vector2 = Vector2.ZERO
var _list: VBoxContainer = VBoxContainer.new()
var _badge: TextureRect = TextureRect.new()
var _lines: Dictionary = {}
var _slider: HSlider = HSlider.new()
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_views.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_views.stretch = true
	_views.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_views)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_views.add_child(_view)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b3438")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.75   # a little brighter than the map, to see every piece
	env.tonemap_white = 2.6
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	_view.add_child(world)
	_camera.fov = 32.0
	_view.add_child(_camera)
	_view.add_child(_table)
	_build_panels()
	show_person(People.mine)
	visibility_changed.connect(func() -> void: _view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED)

func _build_panels() -> void:
	var left: PanelContainer = _panel()
	left.position = Vector2(28, 28)
	left.custom_minimum_size = Vector2(300, 0)
	add_child(left)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	left.add_child(column)
	_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_badge.custom_minimum_size = Vector2(264, 158)
	column.add_child(_badge)
	for line: Array in [["name", _title, 40, YELLOW], ["unit", _title, 25, INK], ["born", _text, 14, Color(INK, 0.75)], ["story", _text, 14, INK]]:
		var l: Label = Label.new()
		l.add_theme_font_override("font", line[1])
		l.add_theme_font_size_override("font_size", line[2])
		l.add_theme_color_override("font_color", line[3])
		l.custom_minimum_size = Vector2(264, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(l)
		_lines[line[0]] = l
	_walks.text = "Walks around in training"
	_walks.focus_mode = Control.FOCUS_NONE
	_walks.add_theme_font_override("font", _text)
	_walks.toggled.connect(_let_walk)
	column.add_child(_walks)
	_mine = _button("Play as this character", func() -> void:
		People.chosen[People.ALL[id]["team"]] = id
		People.keep()
		people_changed = true
		_tell())
	column.add_child(_mine)
	var right: PanelContainer = _panel()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -238
	right.offset_right = -28
	right.offset_top = 28
	add_child(right)
	_list.add_theme_constant_override("separation", 1)
	right.add_child(_list)
	# Everybody, along the top.
	var top: PanelContainer = _panel()
	top.anchor_left = 0.5
	top.anchor_right = 0.5
	top.grow_horizontal = GROW_DIRECTION_BOTH
	top.offset_top = 28
	add_child(top)
	var names: HBoxContainer = HBoxContainer.new()
	names.add_theme_constant_override("separation", 10)
	top.add_child(names)
	for who_id: String in People.open():
		var b: Button = _button(People.ALL[who_id]["name"], func() -> void: show_person(who_id))
		names.add_child(b)
		_names[who_id] = b
	var foot: PanelContainer = _panel()
	foot.anchor_left = 0.5
	foot.anchor_right = 0.5
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.grow_horizontal = GROW_DIRECTION_BOTH
	foot.grow_vertical = GROW_DIRECTION_BEGIN
	foot.offset_bottom = -22
	foot.offset_top = -22
	add_child(foot)
	var rows: VBoxContainer = VBoxContainer.new()
	foot.add_child(rows)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	rows.add_child(row)
	var word: Label = Label.new()
	word.text = "Take apart"
	word.add_theme_font_override("font", _text)
	word.add_theme_color_override("font_color", INK)
	row.add_child(word)
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.01
	_slider.custom_minimum_size = Vector2(170, 34)
	_slider.value_changed.connect(func(v: float) -> void:
		spread = v
		if v > 0.0 and not alone.is_empty():
			show_piece(""))
	row.add_child(_slider)
	var arms: Label = word.duplicate()
	arms.text = "   Holds"
	row.add_child(arms)
	_choice.focus_mode = Control.FOCUS_NONE
	_choice.add_theme_font_override("font", _text)
	_choice.get_popup().add_theme_font_override("font", _text)
	_choice.custom_minimum_size = Vector2(150, 36)
	for item: String in Weapons.ALL:
		_offers.append(item)
		_choice.add_item(str(Items.weapon(item)["name"]))
	_offers.append(Hold.NOTHING)
	_choice.add_item("Empty hands")
	_choice.item_selected.connect(func(i: int) -> void: hold(_offers[i]))
	row.add_child(_choice)
	_aim_button = _button("Aim", func() -> void: take_aim(not aims))
	_aim_button.custom_minimum_size.x = 76
	row.add_child(_aim_button)
	row.add_child(_button("Plant C4", plant))
	row.add_child(_button("Whole body", func() -> void: whole()))
	row.add_child(_button("Face", func() -> void: face()))
	row.add_child(_button("Back", func() -> void: closed.emit()))
	var tip: Label = Label.new()
	tip.text = "Drag to turn, wheel to come closer. The eyes follow the pointer. Click a name to see one piece, click its box to take it off."
	tip.add_theme_font_override("font", _text)
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", Color(INK, 0.7))
	rows.add_child(tip)

func _panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PLATE
	box.border_width_top = 3
	box.border_color = YELLOW
	box.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", box)
	return p

func _button(text: String, press: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _text)
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(press)
	return b

## One of each side has to stay.
func _let_walk(on: bool) -> void:
	if on == People.walking.has(id):
		return
	if on:
		People.walking.append(id)
	elif People.cast(People.ALL[id]["team"]).size() > 1:
		People.walking.erase(id)
	People.keep()
	people_changed = true
	_tell()

func _tell() -> void:
	_walks.set_pressed_no_signal(People.walking.has(id))
	for n: String in _names:
		(_names[n] as Button).add_theme_color_override("font_color", YELLOW if n == id else Color(INK, 0.75))
	var plays: bool = People.chosen[People.ALL[id]["team"]] == id
	_mine.disabled = plays
	_mine.text = "You play as this character" if plays else "Play as this character"

func show_person(which: String) -> void:
	id = which
	alone = ""
	taken_off.clear()
	if planting:
		_planted()
	if who:
		who.queue_free()
	who = PerfWalker.new()
	_table.add_child(who)
	who.setup(People.model(id), PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, 0, 2)]), 0.0, 1.0, People.ALL[id]["folder"])
	who.position = Vector3.ZERO
	who.stride(Vector3.ZERO, 0.1)
	who.gun.visible = false   # replaced by the detailed one
	held = null
	holds = "ironhorn" if People.ALL[id]["team"] == "ember" else "swiftlet"
	_choice.select(_offers.find(holds))
	_split()
	hold(holds)
	_tell()
	var facts: Dictionary = People.ALL[id]
	_badge.visible = not (facts["badge"] as String).is_empty()
	if _badge.visible:
		_badge.texture = load(facts["badge"])
	_lines["name"].text = (facts["name"] as String).to_upper()
	_lines["unit"].text = facts["unit"]
	_lines["born"].text = People.SIDES[facts["team"]] + ("" if (facts["born"] as String).is_empty() else "\nBorn in " + facts["born"])
	_lines["story"].text = facts["story"]
	for c: Node in _list.get_children():
		c.queue_free()
	for n: String in pieces:
		var line: HBoxContainer = HBoxContainer.new()
		var tick: CheckBox = CheckBox.new()
		tick.button_pressed = true
		tick.focus_mode = Control.FOCUS_NONE
		tick.add_theme_color_override("checkbox_unchecked_color", Color(INK, 0.9))
		tick.toggled.connect(func(on: bool) -> void:
			taken_off[n] = not on
			_refresh())
		line.add_child(tick)
		var b: Button = _button({"gun": "Weapon", "Vest": facts["vest"], "Mask": facts.get("mask", "Mask")}.get(n, n), func() -> void: show_piece("" if alone == n else n))
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(140, 28)
		line.add_child(b)
		_list.add_child(line)
	whole()

## The body is one model in the game. Here it is cut into its pieces again; the second texture coordinate says which piece a face belongs to.
func _split() -> void:
	pieces.clear()
	_under.clear()
	_homes.clear()
	_middles.clear()
	var close: MeshInstance3D = who.skeleton.find_children("char_*", "MeshInstance3D", true, false)[0]
	var plain: StandardMaterial3D = close.material_override
	var look: ShaderMaterial = Wounds.look(plain, true)
	var a: Array = close.mesh.surface_get_arrays(0)
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if a[Mesh.ARRAY_TEX_UV2] == null:
		# The first characters were made in one piece.
		close.material_override = look
		_register("Body", close, a[Mesh.ARRAY_VERTEX])
		_loose_things()
		return
	var cut: Dictionary = _cut(close, close, look)
	for n: String in cut:
		_register(n, cut[n], (cut[n] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	close.visible = false
	_add_body(close)
	_loose_things()

## Cuts a model into its pieces and hangs them on the bones of this body.
func _cut(from: MeshInstance3D, beside: MeshInstance3D, look: Material) -> Dictionary:
	var out: Dictionary = {}
	var a: Array = from.mesh.surface_get_arrays(0)
	var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var part: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var lists: Dictionary = {}
	for i: int in range(0, ids.size(), 3):
		var p: int = int(part[ids[i]].x * 32.0)
		if not lists.has(p):
			lists[p] = PackedInt32Array()
		lists[p].append_array(ids.slice(i, i + 3))
	var keys: Array = lists.keys()
	keys.sort()
	for p: int in keys:
		var used: Dictionary = {}
		var order: PackedInt32Array = []
		var faces: PackedInt32Array = []
		for i: int in lists[p]:
			if not used.has(i):
				used[i] = order.size()
				order.append(i)
			faces.append(used[i])
		var b: Array = a.duplicate()
		for k: int in a.size():
			if a[k] == null or k == Mesh.ARRAY_INDEX:
				continue
			var each: int = a[k].size() / at.size()
			var some: Variant = a[k].duplicate()
			some.resize(order.size() * each)
			for i: int in order.size():
				for e: int in each:
					some[i * each + e] = a[k][order[i] * each + e]
			b[k] = some
		b[Mesh.ARRAY_INDEX] = faces
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, from.mesh.surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = mesh
		node.skin = from.skin
		beside.get_parent().add_child(node)
		node.transform = beside.transform
		node.skeleton = beside.skeleton
		node.material_override = look
		out[People.PARTS[p]] = node
	return out

## The body in a T-shirt and shorts, the same for everybody but for the skin.
const BASE: String = "res://trial/people/base_body"
static var _base_look: ShaderMaterial
func _add_body(close: MeshInstance3D) -> void:
	var model: Node = (load(BASE + ".glb") as PackedScene).instantiate()
	if _base_look == null:
		_base_look = ShaderMaterial.new()
		_base_look.shader = load(BASE + ".gdshader")
		for key: String in ["colour", "surface", "normal"]:
			_base_look.set_shader_parameter(key + "_map", load("%s_%s.png" % [BASE, key]))
	_base_look.set_shader_parameter("tone", Color(People.ALL[id]["skin"]))
	_under = _cut(model.find_children("*", "MeshInstance3D", true, false)[0], close, _base_look)
	model.free()
	pieces["Body"] = null
	_middles["Body"] = Vector3(0, 0.93, 0)
	_reach["Body"] = 1.6

func _loose_things() -> void:
	_register("Helmet", who.helmet, [])
	who.helmet.material_override = Wounds.look(who.helmet.material_override, false)
	pieces["gun"] = null
	# The order of dressing, from the head down.
	var sorted: Dictionary = {}
	for n: String in ["Helmet", "Headset", "Goggles", "Mask", "Head", "Scarf", "Uniform", "Rank band", "Badges", "Vest", "Gloves", "Belt", "Holster", "Trousers", "Knee pads", "Boots", "Body", "gun"]:
		if pieces.has(n):
			sorted[n] = pieces[n]
	pieces = sorted

## Down on one knee and up again, as the others see it in the game.
func plant() -> void:
	hold("c4")
	whole()
	held.visible = false
	planting = PlantBody.new()
	planting.begin(who, held.material_override)

## The gun goes to the shoulder as the others see it in the game, or down again.
func take_aim(on: bool) -> void:
	if on and not Shoulder.can_aim(holds):
		return
	if on and planting:
		_planted()
	if on and not alone.is_empty():
		whole()
	aims = on
	_aim_button.text = "Lower" if aims else "Aim"

func _shoulder(delta: float) -> void:
	var before: float = seat
	var pace: float = Shoulder.PACE.get(holds, 5.0)
	_alert = move_toward(_alert, 1.0 if aims else 0.0, delta * (3.4 if aims else 1.5))
	# Here he waits at the ready for a moment, so that it can be seen.
	_raised = move_toward(_raised, 1.0 if aims and _alert >= 1.0 else 0.0, delta * pace * (1.0 if aims else 0.55))
	seat = lerpf(smoothstep(0.0, 1.0, _alert), Shoulder.SIGHTS, smoothstep(0.0, 1.0, _raised))
	who.split = 0.17 * _raised
	if seat <= 0.0 and before <= 0.0:
		return
	_breath += delta
	who.pose_chest(Basis.IDENTITY, Basis.IDENTITY)
	who.pose_by("neck_01", Basis.IDENTITY)
	var s: Skeleton3D = who.skeleton
	var back: Array[int] = [s.find_bone("pelvis"), s.find_bone("spine_01"), s.find_bone("spine_02")]
	var kept: Quaternion = s.get_bone_pose_rotation(back[0])
	for b: int in back:
		s.set_bone_pose_rotation(b, s.get_bone_rest(b).basis.get_rotation_quaternion())
	Shoulder.hold(who, holds, seat)
	held.transform = Hold.in_hand
	_homes["gun"] = held.position
	s.set_bone_pose_rotation(back[0], kept)
	if seat <= 0.0:
		return
	var both: Array[Basis] = Shoulder.brace(who, holds, seat, 0.0, who.chest_now, 1.0, Vector2(sin(_breath * 1.1), sin(_breath * 1.9)) * 0.005)
	who.pose_chest(both[0], both[1])

func _planted() -> void:
	planting.end()
	planting = null

## Another weapon for the hands. The arms and the fingers close around it.
func hold(item: String) -> void:
	if planting:
		_planted()
	holds = item
	_aim_button.disabled = not Shoulder.can_aim(item)
	if _aim_button.disabled:
		take_aim(false)
		_alert = 0.0
		_raised = 0.0
	_choice.select(_offers.find(item))
	if held:
		held.get_parent().queue_free()
		held = null
	who.pose_by("neck_01", Basis.IDENTITY)
	who.pose_by("clavicle_r", Basis.IDENTITY)
	Hold.take(who.skeleton, item)
	_again = 3
	if item == Hold.NOTHING:
		pieces["gun"] = null
		if alone == "gun":
			whole()
		return
	held = Hold.give(who.skeleton, item)
	_register("gun", held, [])
	_middles["gun"] = Hold.PLACE[item][0]
	_refresh()
	if alone == "gun":
		show_piece("gun")

func _register(n: String, node: MeshInstance3D, points: PackedVector3Array) -> void:
	pieces[n] = node
	_homes[n] = node.position
	var box: AABB
	if points.is_empty():
		box = node.global_transform * node.get_aabb()
	else:
		box = AABB(points[0], Vector3.ZERO)
		for q: Vector3 in points:
			box = box.expand(q)
		box = node.global_transform * box
	_middles[n] = who.global_transform.affine_inverse() * box.get_center()
	_reach[n] = box.size.length()

func _refresh() -> void:
	for n: String in pieces:
		if pieces[n] == null:
			continue
		(pieces[n] as Node3D).visible = (alone.is_empty() or alone == n or (alone == "Body" and n == "Head")) and not taken_off.get(n, false)
	for n: String in _under:
		var bare: bool = taken_off.get(n, false) or (n in ["Gloves", "Boots"] and spread > 0.02)
		(_under[n] as Node3D).visible = alone == "Body" or (alone.is_empty() and bare and not taken_off.get("Body", false))
	if who.eyes:
		who.eyes.visible = (alone.is_empty() or alone in ["Head", "Body"]) and not taken_off.get("Head", false) and (taken_off.get("Goggles", false) or not People.ALL[id].get("goggles", false) or alone in ["Head", "Body"] or spread > 0.02)
	for m: MeshInstance3D in who._soles + [who.shadow]:
		m.visible = false

func whole() -> void:
	alone = ""
	_slider.value = 0.0
	spread = 0.0
	turn = 0.35
	tilt = 0.06
	far = 4.75
	_aim = Vector3(0, 0.885, 0)
	_refresh()

func face() -> void:
	alone = ""
	_slider.value = 0.0
	turn = 0.25
	tilt = 0.02
	far = 1.02
	_aim = _middles["Head"] + Vector3(0, 0.035, 0.04) if _middles.has("Head") else Vector3(0, 1.66, 0.06)
	_refresh()

func show_piece(n: String) -> void:
	if n.is_empty() or (pieces.get(n) == null and n != "Body"):
		whole()
		return
	alone = n
	taken_off[n] = false
	spread = 0.0
	_slider.set_value_no_signal(0.0)
	_aim = _middles[n]
	far = clampf(float(_reach[n]) * 2.25, 0.55, 3.4)
	if n == "Body":
		far = 4.75
		_aim = Vector3(0, 0.885, 0)
	_refresh()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var b: InputEventMouseButton = event
		if b.button_index == MOUSE_BUTTON_LEFT:
			_dragging = b.pressed
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			far = clampf(far * (0.90 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11), 0.42, 5.5)
	elif event is InputEventMouseMotion:
		_pointer = event.position
		if _dragging:
			turn += event.relative.x * 0.009
			tilt = clampf(tilt + event.relative.y * 0.005, -0.75, 1.1)

func _process(delta: float) -> void:
	if not visible or who == null:
		return
	var quick: float = 1.0 - exp(-delta * 9.0)
	_shown_spread = lerpf(_shown_spread, spread, quick)
	_shown_far = lerpf(_shown_far, far + 1.5 * spread * (1.0 if alone.is_empty() else 0.0), quick)
	who.rotation.y = lerp_angle(who.rotation.y, turn - Shoulder.turned(holds, seat), quick)
	if planting:
		held.visible = false
		if planting.time > planting.needs + Planting.RISE + 0.9:   # a moment with empty hands, and then it is there again
			hold("c4")
		else:
			planting.tick(delta)
	else:
		who.stride(Vector3.ZERO, delta)
	if _again > 0 and planting == null:
		_again -= 1
		Hold.take(who.skeleton, holds)
	if planting == null:
		_shoulder(delta)
	who.gaze.free_head = seat < 1.2
	for n: String in pieces:
		if pieces[n] == null:
			continue
		var node: Node3D = pieces[n]
		var off: Vector3 = APART.get(n, Vector3.ZERO) * _shown_spread
		var frame: Basis = (node.get_parent() as Node3D).global_basis.inverse() * who.global_basis
		node.position = _homes[n] + frame * off
	if who.eyes:
		who.eyes.position = who.eyes.get_parent().global_basis.inverse() * who.global_basis * (APART["Head"] * _shown_spread)
		if (spread > 0.02) != (_shown_spread > 0.02) or Engine.get_process_frames() % 20 == 0:
			_refresh()
	var target: Vector3 = Basis(Vector3.UP, who.rotation.y) * Vector3(_aim.x, 0, _aim.z) + Vector3(0, _aim.y, 0)
	var place: Vector3 = target + Vector3(0, sin(tilt), cos(tilt)) * _shown_far
	_camera.global_position = _camera.global_position.lerp(place, quick) if _camera.global_position.distance_to(place) < 8.0 else place
	_camera.look_at(target, Vector3.UP)
	# The eyes follow the pointer, a point some way in front of the glass.
	var ahead: Vector3 = _camera.project_position(_pointer if _pointer != Vector2.ZERO else size * 0.5, maxf(0.25, _shown_far * 0.45))
	who.gaze.tick(delta, ahead)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and (event as InputEventKey).keycode == KEY_ESCAPE:
		closed.emit()
		get_viewport().set_input_as_handled()
