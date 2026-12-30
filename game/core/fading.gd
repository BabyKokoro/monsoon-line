class_name Fading
extends RefCounted
## Makes everything under a node see-through and blinking, and solid again. Its own material is only used for that second,
## so nothing gets heavier the rest of the time.

static var _looks: Dictionary = {}   # picture -> material

static func put_on(root: Node) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("solid"):
			continue
		var was: ShaderMaterial = m.material_override as ShaderMaterial
		var picture: Texture2D = was.get_shader_parameter("colour_map") if was else null
		if picture == null and not String(m.name).begins_with("eyes_"):
			continue
		if not _looks.has(picture):
			var look: ShaderMaterial = ShaderMaterial.new()
			look.shader = load("res://shaders/fading.gdshader")
			look.set_shader_parameter("colour_map", picture)
			_looks[picture] = look
		m.set_meta("solid", was)
		m.material_override = _looks[picture]

## The real material, also while it is not shown.
static func solid(m: MeshInstance3D) -> Material:
	return m.get_meta("solid", m.material_override)

static func take_off(root: Node) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("solid"):
			m.material_override = m.get_meta("solid")
			m.remove_meta("solid")
