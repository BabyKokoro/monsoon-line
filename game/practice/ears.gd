class_name Ears
extends RefCounted
## What the player hears of others: steps, shots, hands at work and voices, each from its own place and softer behind a wall.

const OTHER_STEP: float = -5.0

var scene: Practice

func _init(practice: Practice) -> void:
	scene = practice

## Wood or stone under the feet.
func ground(at: Vector3) -> String:
	var hit: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.8))
	return "wood" if not hit.is_empty() and scene.map.kind_of(hit) == "wood" else "stone"

func step_reach(loudness: float) -> float:
	return Items.rule("hear_run" if loudness > 0.5 else "hear_quiet")

## The same rule as for bots: so far, and less through a wall.
func _hears(at: Vector3, reach: float) -> bool:
	var far: float = at.distance_to(scene.camera.global_position)
	return far < reach * Items.rule("hear_walled") or (far < reach and not _walled(at))

func _walled(at: Vector3) -> bool:
	return not scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(scene.camera.global_position, at)).is_empty()

func bot_fired(who: PracticeTarget, muzzle: Vector3) -> void:
	if who.team != scene.weapons.team:
		who.seen = maxf(who.seen, Crowd.SPOTTED)   # a shot gives him away on the small map
	var own: bool = scene.ghost.is_in(who)   # his own hands show the flash and the casing
	if not own:
		who.show_shot(scene.effects)
	var far: float = muzzle.distance_to(scene.camera.global_position)
	scene.sounds.at(("shot_" if far < 14.0 else "far_") + who.weapon_id, muzzle, (SoundBank.SHOT_NEAR if far < 14.0 else SoundBank.SHOT_FAR) - (6.0 if _walled(muzzle) else 0.0), 9.0 if far < 14.0 else 13.0, 120.0)
	if far < 12.0 and not own:
		var b: Basis = who.global_basis
		scene.effects.casing(muzzle - b.z * 0.45, -b.x * randf_range(1.5, 2.4) + b.y * randf_range(1.0, 1.9), who.weapon_id == "bulkhead")

func bot_loads(who: PracticeTarget) -> void:
	scene.radio.say(who.number, "reload", "", 0.35)
	var at: Vector3 = who.global_position + Vector3.UP * 1.2
	var parts: Array = {"ironhorn": ["mag_out", "mag_in"], "swiftlet": ["smg_mag_out", "smg_mag_in"], "bulkhead": ["shell", "pump"], "heron": ["sniper_mag_out", "sniper_mag_in"], "tern": ["pistol_mag_out", "pistol_mag_in"]}.get(who.weapon_id, ["mag_out", "mag_in"])
	if _hears(at, Items.rule("hear_reload")):
		scene.sounds.at(parts[0], at, -7.0, 3.5, 20.0)
	var time: float = float(Items.weapon(who.weapon_id)["reload"]) * 0.62
	scene.get_tree().create_timer(time).timeout.connect(_loaded.bind(who.get_instance_id(), parts[1]))

## The second half of loading. By then the map may have been left, and everybody on it is gone.
func _loaded(who_id: int, what: String) -> void:
	var who: PracticeTarget = instance_from_id(who_id) as PracticeTarget if is_instance_id_valid(who_id) else null
	if who and who.down < 0.0 and who.arms.loading > 0.0 and _hears(who.global_position + Vector3.UP * 1.2, Items.rule("hear_reload")):
		scene.sounds.at(what, who.global_position + Vector3.UP * 1.2, -7.0, 3.5, 20.0)

func bot_draws(who: PracticeTarget) -> void:
	scene.squad.noise(who.global_position, Items.rule("hear_hands"), who.number, who.team, "hands")
	if not _hears(who.global_position + Vector3.UP * 1.2, Items.rule("hear_hands")):
		return
	var how: String = {"Rifle": "draw_rifle", "SMG": "draw_smg", "Shotgun": "draw_shotgun", "Sniper": "draw_sniper", "Pistol": "draw_pistol"}.get(Items.weapon(who.weapon_id)["class"], "knife_draw")
	scene.sounds.at(how, who.global_position + Vector3.UP * 1.2, -8.0, 3.5, 18.0)

func bot_slashes(who: PracticeTarget, struck: bool, stab: bool) -> void:
	var at: Vector3 = who.global_position + Vector3.UP * 1.3
	scene.sounds.at(("knife_flesh_stab" if stab else "knife_flesh") if struck else ("knife_stab" if stab else "knife_swing"), at, -4.0 if struck else -8.0, 4.0, 22.0)

func bot_pulls(who: PracticeTarget) -> void:
	scene.squad.noise(who.global_position, Items.rule("hear_hands"), who.number, who.team, "hands")
	if not _hears(who.global_position + Vector3.UP * 1.3, Items.rule("hear_hands")):
		return
	scene.sounds.at("pin", who.global_position + Vector3.UP * 1.3, -8.0, 3.5, 18.0)

func bot_throws(who: PracticeTarget, id: String, from: Vector3, speed: Vector3) -> void:
	scene.blasts.let_fly(id, from, speed, who.global_position + Vector3.UP * 1.62, who.number, who.team)
	scene.sounds.at("throw", from, -7.0, 4.0, 20.0)
	scene.radio.threw(who.number, id)

## The sounds and the blood of one body.
func listen_to(t: PracticeTarget) -> void:
	t.footstep.connect(_step)
	if t.brain:
		t.footstep.connect(func(where: Vector3, loudness: float) -> void: scene.squad.noise(where, step_reach(loudness), t.number, t.team, "step"))
	t.groaned.connect(func(who: PracticeTarget, fell: bool) -> void: scene.sounds.at("grunt_fall" if fell else "grunt_hurt", who.global_position + Vector3.UP * 1.6, SoundBank.CRY_FALL if fell else SoundBank.CRY, 5.0, 38.0, who.voice))
	t.hit_ground.connect(func(where: Vector3) -> void:
		scene.sounds.at("fall", where, -3.0, 5.0, 36.0)
		scene.effects.pool(t.skeleton.to_global(t.skeleton.get_bone_global_pose(t.skeleton.find_bone("spine_02")).origin)))
	t.helmet_landed.connect(func(where: Vector3) -> void: scene.sounds.at("helmet_drop", where, -3.0, 5.0, 34.0))

## Other people's footsteps come from where they are. Walls between make them quieter, and nobody hears further than a bot does.
func _step(where: Vector3, loudness: float = 1.0) -> void:
	if not _hears(where + Vector3.UP * 0.9, step_reach(loudness)):
		return
	scene.sounds.at("step_" + ground(where), where, OTHER_STEP + linear_to_db(loudness) - (6.0 if _walled(where + Vector3.UP * 0.9) else 0.0), 5.5, 36.0)
