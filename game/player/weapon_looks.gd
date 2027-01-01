class_name WeaponLooks
extends Node3D
## What the player holds is built in layers, one file for each task: WeaponLooks, WeaponBag, WeaponFire, WeaponHand, WeaponView, Weapons.
## Each layer uses the ones below it and never one above. This one has the models, their materials and the display of the C4.

var current: String = "ironhorn"
var code: String = "0000"        # what is typed this time
var _display: MeshInstance3D = MeshInstance3D.new()
var _displayed: String = ""
var _views: Dictionary = {}
var _meta: Dictionary = {}
var _parts: Dictionary = {}
var _place: Transform3D = Transform3D.IDENTITY

static func look_of(file: String, metal: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/view.gdshader")
	for key: String in ["colour", "surface", "normal"]:
		m.set_shader_parameter(key + "_map", load("res://assets/%s_%s.png" % [file, key]))
	m.set_shader_parameter("metal", metal)
	return m

## Glass in the rear end of a scope.
func _lens(meta: Dictionary) -> MeshInstance3D:
	var disc: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * float(meta["lens_radius"]) * 2.0
	disc.mesh = quad
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = load("res://shaders/lens.gdshader")
	glass.set_shader_parameter("sky_map", load("res://assets/sky.jpg"))
	disc.material_override = glass
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back: Vector3 = -_vec(meta["forward"]).normalized()
	var side: Vector3 = _vec(meta["up"]).cross(back).normalized()
	disc.transform = Transform3D(Basis(side, back.cross(side), back), _vec(meta["lens"]))
	return disc

func _show_code(text: String) -> void:
	if text == _displayed:
		return
	_displayed = text
	var m: Dictionary = _meta["c4"]
	_display.mesh = Charge.display(text, _vec(m["screen"]), _vec(m["screen_right"]), _vec(m["screen_up"]))

## The same display on the case that lies on the floor.
func lying_code(text: String = code) -> ArrayMesh:
	var m: Dictionary = _meta["c4"]
	var half: Basis = Basis(Vector3.UP, PI)
	var turn: Basis = Basis.looking_at(half * _vec(m["forward"]), half * _vec(m["up"])).inverse()
	var middle: Vector3 = (_parts["c4"]["body"] as MeshInstance3D).get_aabb().get_center()
	return Charge.display(text, turn * (half * _vec(m["screen"]) - middle), turn * half * _vec(m["screen_right"]), turn * half * _vec(m["screen_up"]))

func muzzle_place() -> Vector3:
	return _views[current].global_transform * _vec(_meta[current]["muzzle"])

## Where a bolt is, seen from the eyes. lift: 0 to 1, how far its handle is turned up. back: metres that it is drawn out.
static func bolt_place(m: Dictionary, lift: float, back: float) -> Transform3D:
	var behind: Vector3 = -_vec(m["forward"]).normalized()
	var axis: Vector3 = _vec(m["axis"])
	var swing: Basis = Basis(behind, 0.96 * lift)
	return Transform3D(swing, axis - swing * axis + behind * back)

static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func show_all(on: bool) -> void:
	for id: String in _views:
		(_views[id] as Node3D).visible = on or id == current

func parts_of(id: String) -> Dictionary:
	return _parts[id]

func lying_shape(id: String) -> ArrayMesh:
	return Pickup.shape_of(id, _parts[id], _vec(_meta[id]["forward"]), _vec(_meta[id]["up"]))

## The model of an item in the hand, for the copy that flies away.
func item_look(id: String) -> MeshInstance3D:
	return _parts[id]["body"]
