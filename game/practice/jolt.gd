class_name Jolt
extends RefCounted
## What a shot and a blast do to the world for a moment: the light of the muzzle, and a view that trembles.

const FLASH_TIME: float = 0.065

var scene: Practice
var shake: float = 0.0
var shake_time: float = 0.0
var shake_way: Vector3 = Vector3.ZERO
var flash_left: float = 0.0
var flash_at: Vector3 = Vector3.ZERO
var flash_power: float = 0.0
var flash_shown: bool = false

func _init(practice: Practice) -> void:
	scene = practice

## The player has fired: everybody near hears and sees it, and the wall in front lights up.
func shot(id: String) -> void:
	scene.sounds.own("shot_" + id, SoundBank.SHOT[id], 0.02)
	flash_at = scene.weapons.muzzle_place()
	flash_power = 9.0 if id in ["bulkhead", "heron"] else 6.0
	scene.squad.noise(scene.camera.global_position, Items.rule("hear_shot"), scene.me, scene.weapons.team, "shot")
	scene.squad.fire_seen(flash_at, scene.me, scene.weapons.team)
	scene.map.set_flash(flash_at, flash_power)
	flash_left = FLASH_TIME
	flash_shown = true

func fade(delta: float) -> void:
	if not flash_shown:
		return
	flash_left -= delta
	if flash_left <= 0.0:
		flash_shown = false
		scene.map.set_flash(Vector3.ZERO, 0.0)
	else:
		scene.map.set_flash(flash_at, flash_power * flash_left / FLASH_TIME)   # the light dies with the fire

## The blast first throws the view away from it, then the ground trembles for about a second.
func run_shake(delta: float) -> void:
	if shake <= 0.0:
		scene.weapons.shake = Vector3.ZERO
		return
	shake_time += delta
	shake = maxf(0.0, shake - delta * 0.95)
	var power: float = shake * shake
	var t: float = shake_time
	var tremble: Vector3 = Vector3(sin(t * 71.0) + 0.6 * sin(t * 43.0 + 1.3), sin(t * 59.0 + 0.7) + 0.6 * sin(t * 37.0 + 2.1), sin(t * 47.0 + 1.9) + 0.6 * sin(t * 29.0))
	var kick: float = exp(-t * 7.0) * sin(minf(t * 16.0, PI)) * shake
	scene.weapons.shake = tremble * Vector3(0.017, 0.013, 0.021) * power + Vector3(0.10, shake_way.x * 0.06, -shake_way.x * 0.08) * kick
