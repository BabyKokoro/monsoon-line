class_name Charge
extends Node3D
## The C4 on the floor: it blinks and beeps. In training nothing else happens: no countdown, and nobody has to make it safe.

const REACH: float = 2.4        # metres from the eyes at which it can be taken back
const EVERY: float = 1.1        # seconds between two beeps

## Which strokes of a digit are lit: top, upper right, lower right, bottom, lower left, upper left, middle.
const STROKES: Dictionary = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g"}

var site: String = ""
var sounds: SoundBank
var _next: float = 0.7
var _lit: float = 0.0
var _glow: MeshInstance3D = MeshInstance3D.new()

## mesh: the case, lying flat with its near edge to -Z. to: where the one who set it kneels.
func setup(mesh: ArrayMesh, look: Material, at: Vector3, to: Vector3, screen: ArrayMesh = null) -> void:
	var model: MeshInstance3D = MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = look
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.position.y = -mesh.get_aabb().position.y + 0.004
	add_child(model)
	if screen:
		var digits: MeshInstance3D = MeshInstance3D.new()
		digits.mesh = screen
		digits.material_override = display_look()
		digits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(digits)
	var shade: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(0.42, 0.34)
	shade.mesh = plane
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = PerfWalker._blob()
	dark.render_priority = 1
	shade.material_override = dark
	shade.position.y = 0.012
	add_child(shade)
	var spot: StandardMaterial3D = StandardMaterial3D.new()
	spot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spot.albedo_texture = load("res://assets/icons/dot.png")
	spot.albedo_color = Color(1.0, 0.16, 0.05)
	var fade: GradientTexture2D = GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(0.5, 0.0)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.16, 0.5, 1.0])
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color(0.55, 0.55, 0.55), Color(0.10, 0.10, 0.10), Color.BLACK])
	spot.albedo_texture = fade
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.30, 0.30)
	_glow.mesh = quad
	_glow.material_override = spot
	_glow.position = Vector3(0.0, 0.10, 0.0)
	_glow.visible = false
	add_child(_glow)
	global_position = at
	var way: Vector3 = (to - at) * Vector3(1, 0, 1)
	if way.length() > 0.05:
		global_basis = Basis.looking_at(way.normalized(), Vector3.UP)

## The four places of the display as a mesh of its own, over the painted one. at: its middle, right and up: along the panel.
static func display(text: String, at: Vector3, right: Vector3, up: Vector3) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out: Vector3 = right.cross(up)
	var bar: Callable = func(x: float, y: float, w: float, h: float, lift: float, colour: Color) -> void:
		var m: Vector3 = at + right * x + up * y + out * lift
		tool.set_color(colour)
		for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			tool.add_vertex(m + right * c.x * w * 0.5 + up * c.y * h * 0.5)
	bar.call(0.0, 0.0, 0.080, 0.032, 0.0, Color(0.012, 0.007, 0.006))
	var where: Dictionary = {"a": [0.0, 0.0095, true], "b": [0.0052, 0.005, false], "c": [0.0052, -0.005, false], "d": [0.0, -0.0095, true], "e": [-0.0052, -0.005, false], "f": [-0.0052, 0.005, false], "g": [0.0, 0.0, true]}
	for i: int in 4:
		for stroke: String in where:
			var on: bool = (STROKES[text[i]] as String).contains(stroke)
			var s: Array = where[stroke]
			bar.call(-0.028 + 0.0185 * i + float(s[0]), s[1], 0.0085 if s[2] else 0.0019, 0.0019 if s[2] else 0.0085, 0.0004, Color(1.0, 0.36, 0.09) if on else Color(0.055, 0.022, 0.014))
	return tool.commit()

static func display_look() -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _process(delta: float) -> void:
	_next -= delta
	_lit -= delta
	if _next <= 0.0:
		_next = EVERY
		_lit = 0.14
		sounds.at("c4_beep", global_position + Vector3.UP * 0.1, -10.0, 3.5, 28.0)
	_glow.visible = _lit > 0.0
