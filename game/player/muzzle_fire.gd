class_name MuzzleFire
extends Node3D
## The flash of one shot: a small burst that faces the eye and a short jet along the barrel. Everybody's weapon uses this one.
## Pictures: tools/textures/build_flash.py. Colour: shaders/flash.gdshader.

## How large it is for each kind of weapon.
const SIZE: Dictionary = {"Rifle": 1.0, "SMG": 0.8, "Shotgun": 1.35, "Sniper": 1.4, "Pistol": 0.8, "Revolver": 1.0, "LMG": 1.15, "Marksman rifle": 1.15}
const FADES: float = 24.0       # it is gone after 1 / 24 of a second

var life: float = 0.0           # 1 at the shot, 0 when it is gone
var size: float = 1.0
var _burst: MeshInstance3D = MeshInstance3D.new()
var _jet: MeshInstance3D = MeshInstance3D.new()
var _turn: float = 0.0

func _init() -> void:
	for part: Array in [[_burst, 0.84], [_jet, 1.0]]:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2.ONE * float(part[1])
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = load("res://shaders/flash.gdshader")
		look.set_shader_parameter("heat_map", load("res://assets/flash.png"))
		var m: MeshInstance3D = part[0]
		m.mesh = quad
		m.material_override = look
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	visible = false

## A new shot. Never the same twice.
func light(kind: String, less: float = 1.0) -> void:
	life = 1.0
	size = float(SIZE.get(kind, 0.9)) * randf_range(0.85, 1.15) * less
	_turn = randf() * TAU
	(_burst.material_override as ShaderMaterial).set_shader_parameter("cell", Vector2(randi_range(0, 3), 0))
	(_jet.material_override as ShaderMaterial).set_shader_parameter("cell", Vector2(randi_range(0, 3), 1))

func fade(delta: float) -> void:
	life = maxf(0.0, life - delta * FADES)

## Puts it at the muzzle. All three are in the space of the parent: the muzzle, the way of the barrel, and the eye that looks.
func place(at: Vector3, ahead: Vector3, eye: Vector3) -> void:
	visible = life > 0.0
	if not visible:
		return
	var back: Vector3 = (eye - at).normalized()
	var up: Vector3 = Vector3.UP if absf(back.y) < 0.95 else Vector3.RIGHT
	var long: float = 0.48 * size * lerpf(1.25, 1.0, life)
	var across: Vector3 = back.cross(ahead)
	_burst.transform = Transform3D(Basis.looking_at(-back, up) * Basis(Vector3.BACK, _turn) * Basis.from_scale(Vector3.ONE * size * lerpf(1.15, 0.9, life)), at + ahead * 0.05)
	_jet.visible = across.length() > 0.05   # seen along the barrel there is no side
	if _jet.visible:
		_jet.transform = Transform3D(Basis(ahead * long, across.normalized() * long * 0.62, back), at + ahead * long * 0.48)
	for m: MeshInstance3D in [_burst, _jet]:
		(m.material_override as ShaderMaterial).set_shader_parameter("life", life)
