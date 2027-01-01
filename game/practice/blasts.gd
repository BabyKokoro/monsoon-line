class_name Blasts
extends RefCounted
## Grenades on their way, what they do when they go off, and decoys that keep on firing.

var scene: Practice
var air: Array[Thrown] = []
var decoys: Array[Dictionary] = []

func _init(practice: Practice) -> void:
	scene = practice

func thrown(id: String, from: Vector3, speed: Vector3) -> void:
	let_fly(id, from, speed, scene.camera.global_position, scene.me, scene.weapons.team)
	scene.radio.threw(scene.me, id)

## by and team: who threw it. Friends of the thrower take no harm from it.
func let_fly(id: String, from: Vector3, speed: Vector3, eye: Vector3, by: int, team: String) -> Thrown:
	var g: Thrown = Thrown.new()
	g.map = scene.map
	g.by = by
	g.team = team
	g.smashed.connect(scene.effects.smash)
	scene.add_child(g)
	# Never start inside a wall.
	var wall: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, from))
	g.setup(id, scene.weapons.item_look(id), eye if not wall.is_empty() else from, speed)
	g.bounced.connect(func(where: Vector3, hard: float) -> void: scene.sounds.at("bounce", where, linear_to_db(hard) + 1.0, 4.0, 30.0))
	g.met.connect(func(who: PracticeTarget, dir: Vector3, hard: float) -> void:
		scene.sounds.at("body_bounce", g.global_position, linear_to_db(hard) + 2.0, 4.0, 30.0)
		who.flinch(dir, 0.35 * hard))
	g.sank.connect(func(what: Thrown) -> void:
		air.erase(what)
		scene.effects.splash(what.global_position, 1.0)
		what.queue_free())
	g.went_off.connect(go_off)
	air.append(g)
	return g

func in_the_air() -> Array[Thrown]:
	return air

func go_off(g: Thrown) -> void:
	air.erase(g)
	var at: Vector3 = g.global_position + Vector3.UP * 0.05
	if g.team.is_empty():   # nobody else threw it, so it is the player's
		g.by = scene.me
		g.team = scene.weapons.team
	var w: Dictionary = g.data
	if w["class"] in ["Grenade", "Flashbang"]:
		for side: String in ["ember", "reef"]:
			scene.squad.noise(at, 30.0, -1, side, "blast")
	match w["class"]:
		"Grenade":
			scene.effects.explosion(at)
			var near: float = at.distance_to(scene.camera.global_position)
			scene.jolt.shake = maxf(scene.jolt.shake, 1.0 - smoothstep(2.5, 22.0, near))
			scene.jolt.shake_time = 0.0
			scene.jolt.shake_way = (scene.camera.global_basis.inverse() * (at - scene.camera.global_position)).normalized()
			if near < 7.0:
				scene.sounds.own("ringing", lerpf(-15.0, -34.0, near / 7.0), 0.0)
			for t: PracticeTarget in scene.targets:
				# Friends of the thrower take no harm, but it shakes everybody.
				t.shake(at, 1.0 - smoothstep(1.5, 14.0, at.distance_to(t.global_position)))
				t.blow(at, clampf(1.2 - at.distance_to(t.global_position) / (float(w["radius"]) + 1.0), 0.0, 1.0))
				var amount: float = _harm(at, t.global_position, w)
				if amount > 0.0 and t.down < 0.0 and (t.team != g.team or t.number == g.by):
					var push: Vector3 = (t.global_position + Vector3.UP * 1.3 - at).normalized()
					t.blame(g.by, g.id)
					t.hurt(amount, false, push, t.global_position + Vector3.UP * 0.8, 1.2 + 1.6 * amount / float(w["damage"]))
					if g.by == scene.me:
						scene.hud.show_hit("body", t.down >= 0.0)
						if t.down >= 0.0:
							scene.sounds.own("confirm", -7.0)
					if t.down >= 0.0:
						t.lose_helmet(push)
			if g.by == scene.me or g.team != scene.weapons.team:
				scene.hurt_player(_harm(at, scene.player.global_position, w), false, at, g.by, g.id)
		"Smoke":
			scene.effects.smoke_cloud(at, w["radius"], w["seconds"])
		"Flashbang":
			scene.effects.flash(at)
			for t: PracticeTarget in scene.targets:
				if t.down < 0.0 and at.distance_to(t.global_position) < float(w["radius"]) * 2.2 and clear(at, t.global_position + Vector3.UP * 1.6):
					t.stun(float(w["seconds"]) * _dazzled(t, at, float(w["radius"])))
			var to: Vector3 = at - scene.camera.global_position
			if scene.safe <= 0.0 and clear(at, scene.camera.global_position) and to.length() < float(w["radius"]) * 2.2:
				var power: float = dazzle(to, -scene.camera.global_basis.z, float(w["radius"]))
				scene.hud.white = maxf(scene.hud.white, power * float(w["seconds"]))
				scene.sounds.own("ringing", linear_to_db(clampf(power, 0.05, 1.0)) - 9.0, 0.0)
		"Decoy":
			decoys.append({"at": at, "left": float(w["seconds"]), "next": 0.0, "burst": 0, "node": g, "team": g.team, "as": scene._best_gun() if g.by == scene.me or scene.squad.body_of(g.by) == null else scene.squad.body_of(g.by).brain.main})
			return
	g.queue_free()

## How much of a flash reaches the eyes, 0 to 1. Whoever fights looks somewhere, and who looks away is spared most of it.
## What a flash does to somebody's eyes, 0 to 1, for the player and for bots: full when it is near and he looks at it. to: from his eyes to the flash.
static func dazzle(to: Vector3, looks: Vector3, radius: float) -> float:
	return (1.0 - smoothstep(radius * 0.7, radius * 2.2, to.length())) * lerpf(0.30, 1.0, smoothstep(-0.35, 0.6, to.normalized().dot(looks)))

func _dazzled(t: PracticeTarget, at: Vector3, radius: float) -> float:
	var to: Vector3 = at - t.brain.eyes()
	if not t.fights:
		return dazzle(to, to.normalized(), radius)
	var way: Vector3 = Vector3(sin(t.brain.heading()), 0, cos(t.brain.heading())) if t.brain._look_off > 0.0 else t.brain.gaze_way()
	return dazzle(to, way, radius)

func clear(a: Vector3, b: Vector3) -> bool:
	return scene.get_world_3d().direct_space_state.intersect_ray(Ray.make(a, b)).is_empty()

## Full damage close by, fading to nothing at the edge. Walls protect.
func _harm(at: Vector3, feet: Vector3, w: Dictionary) -> float:
	var middle: Vector3 = feet + Vector3.UP
	var far: float = at.distance_to(middle)
	if far > float(w["radius"]) + 0.6 or not (clear(at + Vector3.UP * 0.1, middle) or clear(at + Vector3.UP * 0.1, feet + Vector3.UP * 1.6)):
		return 0.0
	return float(w["damage"]) * clampf(1.0 - (far - 0.8) / float(w["radius"]), 0.0, 1.0)

## A decoy fires the sound of the carried weapon in short bursts.
func run_decoys(delta: float) -> void:
	for d: Dictionary in decoys:
		d["left"] -= delta
		d["next"] -= delta
		if d["next"] <= 0.0:
			if d["burst"] <= 0:
				d["burst"] = randi_range(2, 5) if Items.is_automatic(Items.weapon(d["as"])) else 1
			d["burst"] -= 1
			scene.sounds.at("far_" + d["as"], d["at"], 1.0, 12.0, 90.0)
			scene.squad.noise(d["at"], 45.0, -1, d["team"], "shot")
			scene.effects.smoke(d["at"], Vector3.UP, false)
			d["next"] = 60.0 / float(Items.weapon(d["as"])["rpm"]) if d["burst"] > 0 else randf_range(0.7, 1.9)
		if d["left"] <= 0.0:
			scene.effects.smoke(d["at"], Vector3.UP, true)
			(d["node"] as Node).queue_free()
	decoys = decoys.filter(func(d: Dictionary) -> bool: return d["left"] > 0.0)
