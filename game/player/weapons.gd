class_name Weapons
extends WeaponView
## Holds the owned weapons, fires them, and moves the first-person view.

signal dry

const ALL: Array[String] = ["ironhorn", "swiftlet", "bulkhead", "heron", "tern", "kelp_knife", "squall", "fogbank", "whiteout", "parrot", "c4"]

func _ready() -> void:
	rng.seed = randi()
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/viewmodels.json"))
	for id: String in ALL:
		var file: String = Items.VIEW[id]
		var holder: Node3D = Node3D.new()
		var model: Node3D = (load("res://assets/view_%s.glb" % file) as PackedScene).instantiate()
		model.rotation.y = PI
		var mat: ShaderMaterial = look_of("view_" + file, 0.12)
		_lit.append(mat)
		_parts[id] = {}
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
			_parts[id][String(m.name)] = m
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(model)
		holder.visible = false
		add_child(holder)
		_views[id] = holder
		_meta[id] = _meta[file]
		if _meta[id].has("screen"):
			_display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(_display)
			_show_code("----")
		if _meta[id].has("lens"):
			holder.add_child(_lens(_meta[id]))
	add_child(hands)
	var arms: ShaderMaterial = look_of("hands", 0.0)
	arms.set_shader_parameter("colour_map", load(People.sleeves(People.mine)))
	hands.setup(arms)
	_lit.append(arms)
	scale = Vector3.ONE * VIEW_SCALE
	add_child(_fire)
	refill(ALL.slice(0, 5))
	carried = Loadout.carried() if not Loadout.chosen.is_empty() else ALL.slice(0, 5)
	select(current)

func _process(delta: float) -> void:
	_clock += delta
	_since_shot += delta
	_swap = maxf(0.0, _swap - delta)
	_chambering += delta
	_look_over(delta)
	if not is_gun():
		_hand_item(delta)
		_place_camera(delta)
		_place_view(delta)
		return
	if reloading > 0.0:
		_reload_step(delta)
	elif ammo[current] <= 0 and reserve[current] > 0 and _swap <= 0.0 and _since_shot > 0.32:
		reload()   # an empty weapon reloads itself
	_work_the_action()
	aim = move_toward(aim, 1.0 if want_aim and reloading <= 0.0 and _swap <= 0.0 and not _at_the_bolt() else 0.0, delta * (4.2 if data["class"] == "Sniper" else 6.5))
	player.aiming = aim > 0.4
	var gap: float = 60.0 / data["rpm"]
	if trigger and not locked and _swap <= 0.0 and _may_fire() and _since_shot >= gap and (Items.is_automatic(data) or not _pulled):
		if ammo[current] > 0:
			_shoot()
		elif not _pulled:
			dry.emit()
		_pulled = true
	if not trigger:
		_pulled = false
	# A slow action settles while the next round is loaded, so its next shot is true again.
	if _since_shot > minf(gap, Ballistics.SETTLE_DELAY):
		var settle: float = exp(-float(data["recovery"]) * delta)
		recoil *= settle
		heat *= exp(-float(data["recovery"]) * delta * 1.4)
	if _since_shot > gap + 0.24:
		burst = 0
	shown_recoil = shown_recoil.lerp(recoil, 1.0 - exp(-delta * 34.0))
	_place_camera(delta)
	_place_view(delta)
