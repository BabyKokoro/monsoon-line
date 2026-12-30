class_name Charge
extends Node3D
## The C4 on the floor: it blinks and beeps. In training nothing else happens: no countdown, and nobody has to make it safe.

const REACH: float = 2.4        # metres from the eyes at which it can be taken back
const EVERY: float = 1.1        # seconds between two beeps

var site: String = ""
var sounds: SoundBank
var _next: float = 0.7
var _lit: float = 0.0
var _glow: MeshInstance3D = MeshInstance3D.new()

## mesh: the case, lying flat with its near edge to -Z. to: where the one who set it kneels.
func setup(mesh: ArrayMesh, look: Material, at: Vector3, to: Vector3) -> void:
	var model: MeshInstance3D = MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = look
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.position.y = -mesh.get_aabb().position.y + 0.004
	add_child(model)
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

func _process(delta: float) -> void:
	_next -= delta
	_lit -= delta
	if _next <= 0.0:
		_next = EVERY
		_lit = 0.14
		sounds.at("c4_beep", global_position + Vector3.UP * 0.1, -10.0, 3.5, 28.0)
	_glow.visible = _lit > 0.0
