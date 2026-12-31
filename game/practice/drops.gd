class_name Drops
extends RefCounted
## What lies on the ground: guns that anyone can pick up, and the C4, dropped or set.

const ON_GROUND: int = 10       # guns lying around at most

var scene: Practice
var guns: Array[Pickup] = []
var charge: Charge = null        # the C4 on the floor
var charge_near: bool = false    # and close enough to take it back
var loose: Pickup = null         # the C4 that somebody dropped. It is not one of the guns, so no bot goes for it, and it waits for ever.
var _holds: bool = false        # the key for the C4 is down
var _by_key: bool = false       # and it has brought the C4 out
var aimed: Pickup = null        # the gun in front of the crosshair

func _init(practice: Practice) -> void:
	scene = practice

## A gun on the ground that anyone can pick up.
func put_down(id: String, rounds: int, spare: int, place: Transform3D, speed: Vector3) -> Pickup:
	var p: Pickup = Pickup.new()
	p.map = scene.map
	p.smashed.connect(scene.effects.smash)
	scene.add_child(p)
	var parts: Dictionary = scene.weapons.parts_of(id)
	p.setup(id, scene.weapons.lying_shape(id), Fading.solid(parts["body"]), place, speed)
	p.ammo = rounds
	p.reserve = spare
	p.sank.connect(func(where: Vector3) -> void: scene.effects.splash(where, 1.3))
	p.landed.connect(func(where: Vector3) -> void: scene.sounds.at("c4_down" if id == "c4" else "gun_drop", where, -8.0, 4.0, 30.0))
	if id == "c4":
		p.wear(scene.weapons.lying_code("----"))
		p.sank.connect(func(_where: Vector3) -> void: charge_back())
		loose = p
		return p
	guns.append(p)
	if guns.size() > ON_GROUND:
		(guns.pop_front() as Pickup).queue_free()
	return p

## The sea does not keep it: it is in the bag again, now or in the next life.
func charge_back() -> void:
	loose.queue_free()
	loose = null
	if scene.away < 0.0:
		scene.weapons.ammo["c4"] = 1
		scene.hud.show_word("The C4 is back in your bag")

## Where the case stands when it is put down now: an arm's length ahead, but never in a wall.
func charge_place() -> Transform3D:
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(scene.player.heading)) * Vector3.FORWARD
	var from: Vector3 = scene.player.global_position + Vector3.UP * 0.35
	var at: Vector3 = from + ahead * 0.72
	var wall: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(from, at + ahead * 0.2))
	if not wall.is_empty():
		at = (wall["position"] as Vector3) - ahead * 0.2
	var floor: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(at, at + Vector3.DOWN * 0.8))
	return Transform3D(Basis.looking_at(-ahead, Vector3.UP), floor.get("position", at + Vector3.DOWN * 0.35))

func set_charge(site: String) -> void:
	charge = Charge.new()
	charge.site = site
	charge.sounds = scene.sounds
	scene.add_child(charge)
	var parts: Dictionary = scene.weapons.parts_of("c4")
	charge.setup(scene.weapons.lying_shape("c4"), Fading.solid(parts["body"]), scene.weapons._floor_at if scene.weapons._floor_known else charge_place(), scene.weapons.lying_code())
	scene.hud.show_word("C4 set on site " + site)

## The gun on the ground the player looks at, close enough to reach.
func _aimed_at() -> Pickup:
	var best: Pickup = null
	var close: float = 0.34 if not can_plant() else 0.20   # where the same key sets the C4, the crosshair has to be on the gun
	var eye: Vector3 = scene.camera.global_position
	var ahead: Vector3 = -scene.camera.global_basis.z
	for p: Pickup in guns + ([loose] as Array[Pickup] if loose else [] as Array[Pickup]):
		var to: Vector3 = p.global_position + Vector3.UP * 0.05 - eye
		var along: float = to.dot(ahead)
		if along < 0.2 or to.length() > Pickup.REACH or p.age < 0.25:
			continue
		var off: float = (to - ahead * along).length()
		if off < close and scene.blasts.clear(eye, eye + to):
			close = off
			best = p
	return best

func tick(_delta: float) -> void:
	for p: Pickup in guns.duplicate():
		if p.age > Pickup.KEEP:
			guns.erase(p)
			p.queue_free()
	aimed = _aimed_at() if scene.playing or scene.player.remote else null
	if scene.away >= 0.0:
		aimed = null
	scene.hud.minimap.charge = loose if loose else charge
	charge_near = false
	if charge and scene.away < 0.0 and aimed == null and (scene.playing or scene.player.remote):
		var to: Vector3 = charge.global_position + Vector3.UP * 0.05 - scene.camera.global_position
		charge_near = to.length() < Charge.REACH and to.normalized().dot(-scene.camera.global_basis.z) > 0.94
	if charge_near:
		scene.hud.offer = "[%s]   Take back the C4" % Controls.label("take")
		return
	if aimed and aimed == loose:
		scene.hud.offer = "[%s]   Pick up the C4" % Controls.label("take")
		return
	if aimed == null:
		scene.hud.offer = "[%s]   Plant Bomb" % Controls.label("take") if can_plant() and scene.weapons.plant_progress() <= 0.0 else ""
		return
	scene.hud.offer = "[%s]   %s %s" % [Controls.label("take"), "Pick up" if scene.weapons.carried[Weapons.slot_of(aimed.id)].is_empty() else "Swap for", Items.weapon(aimed.id)["name"]]

## On one of the two places, with the C4 in the bag.
func can_plant() -> bool:
	return charge == null and scene.away < 0.0 and scene.ghost.state == Ghost.OFF and scene.weapons.has("c4") and not (scene.weapons.site_here.call() as String).is_empty()

## The key held down brings the C4 out and sets it. Letting go gives it up, and the weapon from before is back.
func start_planting() -> void:
	if not can_plant() or scene.weapons.locked:
		return
	if scene.weapons.current != "c4":
		scene.weapons.select("c4")
		scene.sounds.own(scene.weapons.draw_sound(), -7.0)
		_by_key = true
	scene.weapons.trigger = true
	_holds = true

func stop_planting() -> void:
	if not _holds:
		return
	_holds = false
	scene.weapons.trigger = false
	if _by_key and scene.weapons.current == "c4" and scene.away < 0.0:
		scene.weapons.previous()
		scene.sounds.own(scene.weapons.draw_sound(), -9.0)
	_by_key = false

func _hold_charge() -> void:
	scene.weapons.ammo["c4"] = 1
	scene.weapons.select("c4", true)
	scene.sounds.own(scene.weapons.draw_sound(), -6.0)

## Takes the gun in front of the crosshair.
func take_aimed() -> bool:
	if charge_near and charge:
		charge.queue_free()
		charge = null
		charge_near = false
		_hold_charge()
		return true
	if aimed and aimed == loose and scene.away < 0.0:
		loose.queue_free()
		loose = null
		aimed = null
		_hold_charge()
		return true
	if aimed == null or scene.away >= 0.0 or not scene.weapons.can_take(aimed.id):
		return false
	var p: Pickup = aimed
	aimed = null
	guns.erase(p)
	scene.weapons.take(p.id, p.ammo, p.reserve)
	scene.sounds.own(Weapons.HANDLING[p.id]["draw"], -6.0)
	p.queue_free()
	return true

## A bot leaves its gun and takes the one on the ground.
func bot_takes(who: PracticeTarget, p: Pickup, old: String, rounds: int, spare_rounds: int) -> void:
	guns.erase(p)
	if not old.is_empty() and rounds + spare_rounds > 0:
		put_down(old, rounds, spare_rounds, Transform3D(who.global_basis, who.global_position + Vector3.UP * 0.9), who.global_basis.z * 1.2)
	p.queue_free()
	scene.ears.bot_draws(who)

func guns_on_ground() -> Array[Pickup]:
	return guns
