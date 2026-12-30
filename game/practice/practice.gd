class_name Practice
extends Node3D
## Practice on Spice Depot: movement, weapons, grenades, helmets, friends and enemies.

## Sounds that tell everybody near that somebody is loading, and how far they carry.
const LOADING: Array[String] = ["mag_out", "mag_in", "smg_mag_out", "smg_mag_in", "sniper_mag_out", "sniper_mag_in", "pistol_mag_out", "pistol_mag_in", "shell"]
const RELOAD_REACH: float = 11.0
const BODY: float = 0.68   # closest distance between the middles of two people
## What kind of person each of them is. What they carry they choose themselves (Bot._choose_main).
const KINDS: Array[String] = ["flanker", "marksman", "support", "rusher", "anchor", "support", "marksman", "flanker", "rusher"]
const NAMES: Array[String] = ["Marlow", "Pike_22", "Old Bram", "Juniper", "Dax", "Sable_Jo", "Wren", "Halyard", "Tamsin", "Corrie"]

var map: SpiceDepot
var player: Player
var weapons: Weapons
var camera: Camera3D
var hud: Hud
var score: Score = Score.new()
var me: int = -1                # the player's line in the score book
## When a choice from the inventory reaches the hands: "now" in training, "life" in Deathmatch and Team Deathmatch, "round" in Bomb.
var swap_when: String = "now"
var _easy: int = 0              # 1: Ultra draws its edges with half the samples, because the laptop was too slow
var _tries: int = 0             # how often the full samples were tried again
var _gazer: int = 0
var _look: int = 0              # which friend looks for which enemy in this frame
var menu: Menu
var targets: Array[PracticeTarget] = []
var playing: bool = false
var _capture_wait: float = 0.0
var sounds: SoundBank
var effects: Effects
var inventory: Inventory
var health: float = 100.0
var safe: float = 0.0           # seconds in which the player cannot be hurt, after coming back
var away: float = -1.0          # seconds since the player went down
var squad: BotSquad
var voices: Voices
var radio: Radio
var praise: Praise = Praise.new()
var _my_kills: Array[Dictionary] = []   # of this very moment
var _air: Array[Thrown] = []
var _decoys: Array[Dictionary] = []
var _shake: float = 0.0
var _shake_time: float = 0.0
var _shake_way: Vector3 = Vector3.ZERO
var _groan: float = 0.0
const FLASH_TIME: float = 0.065
var _flash_left: float = 0.0
var _flash_at: Vector3 = Vector3.ZERO
var _flash_power: float = 0.0
var _flash_shown: bool = false
var _scale_top: float = 1.0
var _slow: float = 0.0
var _quick: float = 0.0
var _pickups: Array[Pickup] = []
var charge: Charge = null        # the C4 on the floor
var charge_near: bool = false    # and close enough to take it back
var loose: Pickup = null         # the C4 that somebody dropped. It is not one of the guns, so no bot goes for it, and it waits for ever.
var _tested: int = -1           # 1 when the browser test is watching
var _turn: int = 0
var _waited: Dictionary = {}    # time not yet given to someone out of sight
var aimed: Pickup = null        # the gun in front of the crosshair
var every_frame: bool = false   # tests measure feet in each frame
const OWN_STEP: float = -19.0
const OTHER_STEP: float = -4.0
static var RESPAWN: float = Items.rule("respawn")
var death: DeathView = DeathView.new()
var ghost: Ghost = Ghost.new()
var check: GraphicsCheck
var taken: Array[Dictionary] = []   # who hurt the player in this life: by, with, amount, hits
const ON_GROUND: int = 10       # guns lying around at most

func _ready() -> void:
	Controls.ready()
	Loadout.ready()
	People.ready()
	map = SpiceDepot.new()
	add_child(map)
	camera = Camera3D.new()
	camera.near = 0.02
	camera.far = 260.0
	camera.fov = 60.0
	add_child(camera)
	camera.make_current()
	player = Player.new()
	add_child(player)
	sounds = SoundBank.new()
	add_child(sounds)
	effects = Effects.new()
	effects.map = map
	effects.sounds = sounds
	add_child(effects)
	squad = BotSquad.new(self)
	voices = Voices.new()
	add_child(voices)
	radio = Radio.new(self)
	_add_targets()
	weapons = Weapons.new()
	weapons.effects = effects
	weapons.player = player
	weapons.camera = camera
	weapons.targets = targets
	camera.add_child(weapons)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	me = score.add("You", weapons.team, true)
	weapons.number = me
	squad.ready()
	hud = Hud.new()
	hud.score = score
	hud.weapons = weapons
	hud.player = player
	hud.targets = targets
	hud.effects = effects
	layer.add_child(hud)
	inventory = Inventory.new()
	inventory.visible = false
	layer.add_child(inventory)
	inventory.closed.connect(close_inventory)
	inventory.clicked.connect(func() -> void: sounds.own("ui", -10.0))
	inventory.accepted.connect(accept_inventory)
	menu = Menu.new()
	layer.add_child(menu)
	menu.play.connect(start)
	menu.changed.connect(_apply_settings)
	menu.people_changed.connect(func() -> void: get_tree().reload_current_scene())
	menu.number_changed.connect(func() -> void: get_tree().reload_current_scene())
	check = GraphicsCheck.new()
	check.scene = self
	add_child(check)
	menu.performance_test.connect(check.run)
	weapons.fired.connect(_on_fired)
	weapons.hit.connect(func(part: String, down: bool) -> void:
		hud.show_hit(part, down)
		if part == "helmet":
			hud.show_word("HELMET")
		if weapons.is_gun():
			get_tree().create_timer(SoundBank.LANDED_AFTER, false, true).timeout.connect(_landed_shot.bind(part))
		if down:
			sounds.own("confirm", -7.0))
	weapons.impact.connect(func(hit: Dictionary, dir: Vector3, loud: bool) -> void:
		effects.bullet(hit, dir, loud)
		if loud and randf() < 0.5:
			effects.tracer(weapons.muzzle_place(), hit["position"]))
	weapons.glass_hit.connect(effects.bullet)
	weapons.wounded.connect(effects.wound)
	weapons.helmet_hit.connect(effects.glance)
	weapons.friend_in_front.connect(func(who: PracticeTarget) -> void: hud.show_word(who.nickname + " is on your side"))
	weapons.thrown.connect(_on_thrown)
	weapons.dropped.connect(func(id: String, rounds: int, spare: int) -> void:
		var b: Basis = camera.global_basis
		var from: Vector3 = camera.global_position - b.z * 0.35 - Vector3.UP * 0.30
		if not get_world_3d().direct_space_state.intersect_ray(Ray.make(camera.global_position, from)).is_empty():
			from = camera.global_position - Vector3.UP * 0.30
		put_down(id, rounds, spare, Transform3D(b, from), -b.z * 3.2 + Vector3.UP * 1.0 + player.velocity * 0.7)
		sounds.own("throw", -12.0)
		sounds.own(weapons.draw_sound(), -9.0))
	weapons.site_here = func() -> String: return SpiceDepot.site_at(player.global_position) if player.is_on_floor() else ""
	weapons.charge_place = charge_place
	weapons.charge_free = func() -> bool: return charge == null and loose == null
	weapons.no_site.connect(func() -> void: hud.show_word("The C4 goes on site A or B"))
	weapons.keyed.connect(func(step: int) -> void:
		sounds.own("c4_key" if step < 5 else "c4_armed", -13.0, 0.0)
		if away < 0.0 and ghost.state == Ghost.OFF:
			squad.noise(player.global_position, 12.0, me, weapons.team, "step"))
	weapons.planted.connect(_on_planted)
	weapons.slashed.connect(effects.blade)
	weapons.cut.connect(effects.gash)
	weapons.scraped.connect(effects.scrape)
	weapons.tapped.connect(effects.tap)
	weapons.into_sea.connect(func(from: Vector3, dir: Vector3) -> void:
		var far: float = (SpiceDepot.SEA - from.y) / dir.y
		if far < 120.0:
			effects.splash(from + dir * far, 0.5))
	weapons.sound.connect(func(id: String, db: float) -> void:
		sounds.own(id, db)
		if id in LOADING and away < 0.0 and ghost.state == Ghost.OFF:
			squad.noise(camera.global_position, RELOAD_REACH, me, weapons.team, "reload")
			if not id.ends_with("mag_in"):
				radio.say(me, "reload", "", 0.4))
	weapons.dry.connect(func() -> void: sounds.own("dry", -8.0))
	player.stepped.connect(func(loudness: float) -> void:
		sounds.own("step_" + _ground(player.global_position), OWN_STEP + linear_to_db(loudness), 0.06)
		if away < 0.0 and ghost.state == Ghost.OFF:
			squad.noise(player.global_position, _step_reach(loudness), me, weapons.team, "step"))
	player.landed.connect(func() -> void: sounds.own("land", -8.0))
	add_child(death)
	death.setup(People.model(People.mine), weapons.team, camera, People.ALL[People.mine]["folder"])
	add_child(ghost)
	ghost.setup(player, camera)
	_hear(death.body)
	death.body.gun_dropped.connect(func(place: Transform3D, speed: Vector3) -> void:
		var id: String = weapons.current if weapons.is_gun() else _best_gun()
		put_down(id, weapons.ammo[id], weapons.reserve[id], Transform3D(Basis.looking_at(death.body.global_basis.z, Vector3.UP), place * death.body.gun.get_aabb().get_center()), speed))
	respawn()
	hud.visible = false
	_apply_settings()
	await _warm_up()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.ready()")
	if OS.get_cmdline_user_args().has("--play"):
		start()

## Draws everything once behind the loading screen, so the first shot does not stutter.
func _warm_up() -> void:
	weapons.show_all(true)
	var before: Transform3D = camera.global_transform
	inventory.visible = true
	for id: String in Weapons.ALL.slice(0, 5):
		weapons.lying_shape(id)
	for i: int in 3:
		var ahead: Vector3 = camera.global_position - camera.global_basis.z * 1.5
		effects.warm(ahead, camera.global_basis.z)
		map.set_flash(ahead, 0.01)
		await get_tree().process_frame
	map.set_flash(Vector3.ZERO, 0.0)
	weapons.show_all(false)
	inventory.visible = false
	effects.clear()
	camera.global_transform = before

func _on_fired(id: String) -> void:
	sounds.own("shot_" + id, SoundBank.SHOT[id], 0.02)
	_flash_at = weapons.muzzle_place()
	_flash_power = 9.0 if id in ["bulkhead", "heron"] else 6.0
	squad.noise(camera.global_position, 45.0, me, weapons.team, "shot")
	squad.fire_seen(_flash_at, me, weapons.team)
	map.set_flash(_flash_at, _flash_power)
	_flash_left = FLASH_TIME
	_flash_shown = true

## Wood or stone under the feet.
func _ground(at: Vector3) -> String:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.8))
	return "wood" if not hit.is_empty() and map.kind_of(hit) == "wood" else "stone"

func _swap(id: String) -> void:
	if id.is_empty() or id == weapons.current or not weapons.has(id) or away >= 0.0:
		return
	weapons.select(id)
	sounds.own(weapons.draw_sound(), -7.0)

## A new life at the home side, with what was chosen in the inventory.
func respawn() -> void:
	if inventory.visible:
		inventory.cancel()   # only what was confirmed counts
	if death.on:
		death.finish()
	weapons.apart = false
	weapons.visible = true
	taken.clear()
	hud.fallen = {}
	if ghost.state != Ghost.OFF:
		ghost.set_state(Ghost.OFF)
		hud.ghost = ""
	health = 100.0
	away = -1.0
	hud.away = 0.0
	hud.health = health
	hud.helmet = true
	hud.hits_from.clear()
	hud.white = 0.0
	squad.forget_player()
	player.velocity = Vector3.ZERO
	player.position = Vector3(-17.0, 0.1, -4.6)
	player.heading = 88.0
	player.elevation = 0.0
	player.enabled = playing
	weapons.locked = false
	weapons.equip(_kit())
	spare()

## Heard by the shooter alone, as loud from far away as from close by. The place where it lands has its own sound for everybody.
func _landed_shot(part: String) -> void:
	match part:
		"head": sounds.own("own_head", SoundBank.LANDED_HEAD, 0.04)
		"helmet": sounds.own("helmet_hit", SoundBank.LANDED, 0.04)
		_: sounds.own("own_hit", SoundBank.LANDED, 0.05)

## The first second of a life: nothing hurts, and the weapon in the hands blinks. Shooting does not end it.
func spare() -> void:
	safe = Items.rule("safe")
	Fading.put_on(weapons)

## A gun on the ground that anyone can pick up.
func put_down(id: String, rounds: int, spare: int, place: Transform3D, speed: Vector3) -> Pickup:
	var p: Pickup = Pickup.new()
	p.map = map
	p.smashed.connect(effects.smash)
	add_child(p)
	var parts: Dictionary = weapons.parts_of(id)
	p.setup(id, weapons.lying_shape(id), Fading.solid(parts["body"]), place, speed)
	p.ammo = rounds
	p.reserve = spare
	p.sank.connect(func(where: Vector3) -> void: effects.splash(where, 1.3))
	p.landed.connect(func(where: Vector3) -> void: sounds.at("c4_down" if id == "c4" else "gun_drop", where, -8.0, 4.0, 30.0))
	if id == "c4":
		p.wear(weapons.lying_code("----"))
		p.sank.connect(func(_where: Vector3) -> void: _charge_back())
		loose = p
		return p
	_pickups.append(p)
	if _pickups.size() > ON_GROUND:
		(_pickups.pop_front() as Pickup).queue_free()
	return p

## The sea does not keep it: it is in the bag again, now or in the next life.
func _charge_back() -> void:
	loose.queue_free()
	loose = null
	if away < 0.0:
		weapons.ammo["c4"] = 1
		hud.show_word("The C4 is back in your bag")

## What was chosen, and the C4 as the sixth thing. There is only one: while it lies somewhere the bag has none.
func _kit() -> Array[String]:
	var list: Array[String] = Loadout.carried()
	list.append("c4")
	return list

## Where the case stands when it is put down now: an arm's length ahead, but never in a wall.
func charge_place() -> Transform3D:
	var ahead: Vector3 = Basis(Vector3.UP, -deg_to_rad(player.heading)) * Vector3.FORWARD
	var from: Vector3 = player.global_position + Vector3.UP * 0.35
	var at: Vector3 = from + ahead * 0.72
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(from, at + ahead * 0.2))
	if not wall.is_empty():
		at = (wall["position"] as Vector3) - ahead * 0.2
	var floor: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(at, at + Vector3.DOWN * 0.8))
	return Transform3D(Basis.looking_at(-ahead, Vector3.UP), floor.get("position", at + Vector3.DOWN * 0.35))

func _on_planted(site: String) -> void:
	charge = Charge.new()
	charge.site = site
	charge.sounds = sounds
	add_child(charge)
	var parts: Dictionary = weapons.parts_of("c4")
	charge.setup(weapons.lying_shape("c4"), Fading.solid(parts["body"]), weapons._floor_at if weapons._floor_known else charge_place(), weapons.lying_code())
	hud.show_word("C4 set on site " + site)

## The gun on the ground the player looks at, close enough to reach.
func _aimed_gun() -> Pickup:
	var best: Pickup = null
	var close: float = 0.34
	var eye: Vector3 = camera.global_position
	var ahead: Vector3 = -camera.global_basis.z
	for p: Pickup in _pickups + ([loose] as Array[Pickup] if loose else [] as Array[Pickup]):
		var to: Vector3 = p.global_position + Vector3.UP * 0.05 - eye
		var along: float = to.dot(ahead)
		if along < 0.2 or to.length() > Pickup.REACH or p.age < 0.25:
			continue
		var off: float = (to - ahead * along).length()
		if off < close and _clear(eye, eye + to):
			close = off
			best = p
	return best

func _pick_up(_delta: float) -> void:
	for p: Pickup in _pickups.duplicate():
		if p.age > Pickup.KEEP:
			_pickups.erase(p)
			p.queue_free()
	aimed = _aimed_gun() if playing or player.remote else null
	if away >= 0.0:
		aimed = null
	hud.minimap.charge = loose if loose else charge
	charge_near = false
	if charge and away < 0.0 and aimed == null and (playing or player.remote):
		var to: Vector3 = charge.global_position + Vector3.UP * 0.05 - camera.global_position
		charge_near = to.length() < Charge.REACH and to.normalized().dot(-camera.global_basis.z) > 0.94
	if charge_near:
		hud.offer = "%s   Take back the C4" % Controls.label("take")
		return
	if aimed and aimed == loose:
		hud.offer = "%s   Take the C4" % Controls.label("take")
		return
	hud.offer = "" if aimed == null else "%s   %s %s" % [Controls.label("take"), "Take" if weapons.carried[Weapons.slot_of(aimed.id)].is_empty() else "Swap for", Items.weapon(aimed.id)["name"]]

func _hold_charge() -> void:
	weapons.ammo["c4"] = 1
	weapons.select("c4", true)
	sounds.own(weapons.draw_sound(), -6.0)

## Takes the gun in front of the crosshair.
func take_aimed() -> bool:
	if charge_near and charge:
		charge.queue_free()
		charge = null
		charge_near = false
		_hold_charge()
		return true
	if aimed and aimed == loose and away < 0.0:
		loose.queue_free()
		loose = null
		aimed = null
		_hold_charge()
		return true
	if aimed == null or away >= 0.0 or not weapons.can_take(aimed.id):
		return false
	var p: Pickup = aimed
	aimed = null
	_pickups.erase(p)
	weapons.take(p.id, p.ammo, p.reserve)
	sounds.own(Weapons.HANDLING[p.id]["draw"], -6.0)
	p.queue_free()
	return true

## on_helmet: a round was stopped by the player's own helmet. Only the wearer hears it ring.
## from: where it came from, for the mark on the screen. by and with: for the score and the list of kills.
func hurt_player(amount: float, on_helmet: bool = false, from: Vector3 = Vector3.INF, by: int = -1, with: String = "squall", head: bool = false) -> void:
	if safe > 0.0:
		return
	if on_helmet and away < 0.0 and ghost.state == Ghost.OFF:
		sounds.own("helmet", SoundBank.OWN_HELMET)
		sounds.own("ears", SoundBank.EARS, 0.0)
		if amount < health:   # it has just saved a life
			voices.announce("helmet_protection")
			hud.praise([voices.book["announcer"]["helmet_protection"]["text"]], 1)
		hud.helmet = false   # it saved a life and is gone
	if away < 0.0 and from.is_finite() and (amount > 0.0 or on_helmet):
		hud.struck(from)
	if away >= 0.0 or amount <= 0.0 or ghost.state != Ghost.OFF:
		return
	score.harm(by, me, minf(amount, health))
	_remember(by, with, minf(amount, health))
	health -= amount
	hud.health = maxf(0.0, health)
	hud.red = 1.0
	sounds.own("hurt", SoundBank.OWN_HIT)
	radio.hurt(me, health, by if by != me else -1)
	if health > 0.0 and _groan <= 0.0:
		_groan = 0.65
		sounds.own("grunt_hurt", SoundBank.OWN_CRY)
	if health <= 0.0:
		away = 0.0
		player.enabled = false
		weapons.locked = true
		weapons.trigger = false
		weapons.want_aim = false
		weapons.aim = 0.0
		weapons.apart = true
		weapons.visible = false
		aimed = null
		hud.offer = ""
		hud.away = RESPAWN
		hud.hits_from.clear()
		score.down(by, me, head)
		praise.over(by if by != me else -1)
		if by >= 0 and by != me:
			radio.say(by, "kill", "", 0.55)
		squad.gone(me, by, with)
		hud.add_feed(by if by != me else -1, with, head, me)
		hud.fallen = {"by": by, "with": with, "head": head, "taken": taken}
		if weapons.has("c4"):   # it stays where its carrier went down
			weapons.ammo["c4"] = 0
			put_down("c4", 1, 0, Transform3D(player.global_basis, player.global_position + Vector3.UP * 0.75), player.velocity * 0.4 + Vector3.UP * 0.6)
		death.begin(player, hud.helmet, from, with, head, amount)

## One line for each person and weapon, the last one first.
func _remember(by: int, with: String, amount: float) -> void:
	for i: int in taken.size():
		if taken[i]["by"] == by and taken[i]["with"] == with:
			var line: Dictionary = taken.pop_at(i)
			line["amount"] += amount
			line["hits"] += 1
			taken.push_front(line)
			return
	taken.push_front({"by": by, "with": with, "amount": amount, "hits": 1})

func open_inventory() -> void:
	inventory.open(swap_when)
	inventory.visible = true
	weapons.locked = true
	weapons.trigger = false
	weapons.want_aim = false
	if not player.remote:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_inventory() -> void:
	inventory.visible = false
	weapons.locked = away >= 0.0
	_capture_wait = 1.2
	if playing and not player.remote:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Enter in the inventory keeps the choice. In training it is in the hands at once; in a match it waits.
func accept_inventory() -> void:
	close_inventory()
	if away >= 0.0 and swap_when != "round":
		hud.show_word("Used when you are back")
	elif swap_when != "now":
		hud.show_word("Used from the next round" if swap_when == "round" else "Used from your next life")
	elif away < 0.0:
		weapons.equip(_kit())
		sounds.own(weapons.draw_sound(), -7.0)

# ---------- grenades ----------
func _on_thrown(id: String, from: Vector3, speed: Vector3) -> void:
	_let_fly(id, from, speed, camera.global_position, me, weapons.team)
	radio.threw(me, id)

## by and team: who threw it. Friends of the thrower take no harm from it.
func _let_fly(id: String, from: Vector3, speed: Vector3, eye: Vector3, by: int, team: String) -> Thrown:
	var g: Thrown = Thrown.new()
	g.map = map
	g.by = by
	g.team = team
	g.smashed.connect(effects.smash)
	add_child(g)
	# Never start inside a wall.
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(Ray.make(eye, from))
	g.setup(id, weapons.item_look(id), eye if not wall.is_empty() else from, speed)
	g.bounced.connect(func(where: Vector3, hard: float) -> void: sounds.at("bounce", where, linear_to_db(hard) + 1.0, 4.0, 30.0))
	g.met.connect(func(who: PracticeTarget, dir: Vector3, hard: float) -> void:
		sounds.at("body_bounce", g.global_position, linear_to_db(hard) + 2.0, 4.0, 30.0)
		who.flinch(dir, 0.35 * hard))
	g.sank.connect(func(what: Thrown) -> void:
		_air.erase(what)
		effects.splash(what.global_position, 1.0)
		what.queue_free())
	g.went_off.connect(_go_off)
	_air.append(g)
	return g

# ---------- what bots do, as others see and hear it ----------
func in_the_air() -> Array[Thrown]:
	return _air

func _step_reach(loudness: float) -> float:
	return 15.0 if loudness > 0.5 else 3.5

func _walled(at: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(Ray.make(camera.global_position, at)).is_empty()

func bot_fired(who: PracticeTarget, muzzle: Vector3) -> void:
	who.show_shot(effects)
	var far: float = muzzle.distance_to(camera.global_position)
	sounds.at(("shot_" if far < 14.0 else "far_") + who.weapon_id, muzzle, (SoundBank.SHOT_NEAR if far < 14.0 else SoundBank.SHOT_FAR) - (6.0 if _walled(muzzle) else 0.0), 9.0 if far < 14.0 else 13.0, 120.0)
	if far < 12.0:
		var b: Basis = who.global_basis
		effects.casing(muzzle - b.z * 0.45, -b.x * randf_range(1.5, 2.4) + b.y * randf_range(1.0, 1.9), who.weapon_id == "bulkhead")

func bot_loads(who: PracticeTarget) -> void:
	radio.say(who.number, "reload", "", 0.35)
	var at: Vector3 = who.global_position + Vector3.UP * 1.2
	var parts: Array = {"ironhorn": ["mag_out", "mag_in"], "swiftlet": ["smg_mag_out", "smg_mag_in"], "bulkhead": ["shell", "pump"], "heron": ["sniper_mag_out", "sniper_mag_in"], "tern": ["pistol_mag_out", "pistol_mag_in"]}.get(who.weapon_id, ["mag_out", "mag_in"])
	sounds.at(parts[0], at, -7.0, 3.5, 20.0)
	var time: float = float(Items.weapon(who.weapon_id)["reload"]) * 0.62
	get_tree().create_timer(time).timeout.connect(func() -> void:
		if who.down < 0.0 and who.arms.loading > 0.0:
			sounds.at(parts[1], who.global_position + Vector3.UP * 1.2, -7.0, 3.5, 20.0))

func bot_draws(who: PracticeTarget) -> void:
	var how: String = {"Rifle": "draw_rifle", "SMG": "draw_smg", "Shotgun": "draw_shotgun", "Sniper": "draw_sniper", "Pistol": "draw_pistol"}.get(Items.weapon(who.weapon_id)["class"], "knife_draw")
	sounds.at(how, who.global_position + Vector3.UP * 1.2, -8.0, 3.5, 18.0)

func bot_slashes(who: PracticeTarget, struck: bool, stab: bool) -> void:
	var at: Vector3 = who.global_position + Vector3.UP * 1.3
	sounds.at(("knife_flesh_stab" if stab else "knife_flesh") if struck else ("knife_stab" if stab else "knife_swing"), at, -4.0 if struck else -8.0, 4.0, 22.0)

## A bot leaves its gun and takes the one on the ground.
func bot_takes(who: PracticeTarget, p: Pickup, old: String, rounds: int, spare_rounds: int) -> void:
	_pickups.erase(p)
	if not old.is_empty() and rounds + spare_rounds > 0:
		put_down(old, rounds, spare_rounds, Transform3D(who.global_basis, who.global_position + Vector3.UP * 0.9), who.global_basis.z * 1.2)
	p.queue_free()
	bot_draws(who)

func guns_on_ground() -> Array[Pickup]:
	return _pickups

func bot_pulls(who: PracticeTarget) -> void:
	sounds.at("pin", who.global_position + Vector3.UP * 1.3, -8.0, 3.5, 18.0)

func bot_throws(who: PracticeTarget, id: String, from: Vector3, speed: Vector3) -> void:
	_let_fly(id, from, speed, who.global_position + Vector3.UP * 1.62, who.number, who.team)
	sounds.at("throw", from, -7.0, 4.0, 20.0)
	radio.threw(who.number, id)

func _go_off(g: Thrown) -> void:
	_air.erase(g)
	var at: Vector3 = g.global_position + Vector3.UP * 0.05
	if g.team.is_empty():   # nobody else threw it, so it is the player's
		g.by = me
		g.team = weapons.team
	var w: Dictionary = g.data
	if w["class"] in ["Grenade", "Flashbang"]:
		for side: String in ["ember", "reef"]:
			squad.noise(at, 30.0, -1, side, "blast")
	match w["class"]:
		"Grenade":
			effects.explosion(at)
			var near: float = at.distance_to(camera.global_position)
			_shake = maxf(_shake, 1.0 - smoothstep(2.5, 22.0, near))
			_shake_time = 0.0
			_shake_way = (camera.global_basis.inverse() * (at - camera.global_position)).normalized()
			if near < 7.0:
				sounds.own("ringing", lerpf(-15.0, -34.0, near / 7.0), 0.0)
			for t: PracticeTarget in targets:
				# Friends of the thrower take no harm, but it shakes everybody.
				t.shake(at, 1.0 - smoothstep(1.5, 14.0, at.distance_to(t.global_position)))
				t.blow(at, clampf(1.2 - at.distance_to(t.global_position) / (float(w["radius"]) + 1.0), 0.0, 1.0))
				var amount: float = _blast(at, t.global_position, w)
				if amount > 0.0 and t.down < 0.0 and (t.team != g.team or t.number == g.by):
					var push: Vector3 = (t.global_position + Vector3.UP * 1.3 - at).normalized()
					t.blame(g.by, g.id)
					t.hurt(amount, false, push, t.global_position + Vector3.UP * 0.8, 1.2 + 1.6 * amount / float(w["damage"]))
					if g.by == me:
						hud.show_hit("body", t.down >= 0.0)
						if t.down >= 0.0:
							sounds.own("confirm", -7.0)
					if t.down >= 0.0:
						t.lose_helmet(push)
			if g.by == me or g.team != weapons.team:
				hurt_player(_blast(at, player.global_position, w), false, at, g.by, g.id)
		"Smoke":
			effects.smoke_cloud(at, w["radius"], w["seconds"])
		"Flashbang":
			effects.flash(at)
			for t: PracticeTarget in targets:
				if t.down < 0.0 and at.distance_to(t.global_position) < w["radius"] and _clear(at, t.global_position + Vector3.UP * 1.6):
					t.stun(float(w["seconds"]) * 1.6 * _dazzled(t, at, float(w["radius"])))
			var to: Vector3 = at - camera.global_position
			if safe <= 0.0 and _clear(at, camera.global_position) and to.length() < float(w["radius"]) * 2.2:
				var facing: float = smoothstep(-0.35, 0.6, to.normalized().dot(-camera.global_basis.z))
				var power: float = (1.0 - smoothstep(float(w["radius"]) * 0.7, float(w["radius"]) * 2.2, to.length())) * lerpf(0.30, 1.0, facing)
				hud.white = maxf(hud.white, power * float(w["seconds"]))
				sounds.own("ringing", linear_to_db(clampf(power, 0.05, 1.0)) - 9.0, 0.0)
		"Decoy":
			_decoys.append({"at": at, "left": float(w["seconds"]), "next": 0.0, "burst": 0, "node": g, "team": g.team, "as": _best_gun() if g.by == me or squad.body_of(g.by) == null else squad.body_of(g.by).brain.main})
			return
	g.queue_free()

## How much of a flash reaches the eyes, 0 to 1. Whoever fights looks somewhere, and who looks away is spared most of it.
func _dazzled(t: PracticeTarget, at: Vector3, radius: float) -> float:
	if not t.fights:
		return 1.0
	var to: Vector3 = at - t.brain.eyes()
	var way: Vector3 = Vector3(sin(t.rotation.y), 0, cos(t.rotation.y)) if t.brain._look_off > 0.0 else t.brain.gaze_way()
	return lerpf(0.18, 1.0, smoothstep(-0.2, 0.6, Vector3(to.x, 0, to.z).normalized().dot(way))) * (1.0 - 0.5 * smoothstep(radius * 0.5, radius, to.length()))

func _clear(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(Ray.make(a, b)).is_empty()

## Full damage close by, fading to nothing at the edge. Walls protect.
func _blast(at: Vector3, feet: Vector3, w: Dictionary) -> float:
	var middle: Vector3 = feet + Vector3.UP
	var far: float = at.distance_to(middle)
	if far > float(w["radius"]) + 0.6 or not (_clear(at + Vector3.UP * 0.1, middle) or _clear(at + Vector3.UP * 0.1, feet + Vector3.UP * 1.6)):
		return 0.0
	return float(w["damage"]) * clampf(1.0 - (far - 0.8) / float(w["radius"]), 0.0, 1.0)

func _best_gun() -> String:
	for id: String in [weapons.carried[0], weapons.carried[1]]:
		if not id.is_empty():
			return id
	return "ironhorn"

## A decoy fires the sound of the carried weapon in short bursts.
func _run_decoys(delta: float) -> void:
	for d: Dictionary in _decoys:
		d["left"] -= delta
		d["next"] -= delta
		if d["next"] <= 0.0:
			if d["burst"] <= 0:
				d["burst"] = randi_range(2, 5) if Items.is_automatic(Items.weapon(d["as"])) else 1
			d["burst"] -= 1
			sounds.at("far_" + d["as"], d["at"], 1.0, 12.0, 90.0)
			squad.noise(d["at"], 45.0, -1, d["team"], "shot")
			effects.smoke(d["at"], Vector3.UP, false)
			d["next"] = 60.0 / float(Items.weapon(d["as"])["rpm"]) if d["burst"] > 0 else randf_range(0.7, 1.9)
		if d["left"] <= 0.0:
			effects.smoke(d["at"], Vector3.UP, true)
			(d["node"] as Node).queue_free()
	_decoys = _decoys.filter(func(d: Dictionary) -> bool: return d["left"] > 0.0)

## Nobody walks through anybody. Those who meet step aside; whoever comes from behind slows down.
func _keep_apart(delta: float) -> void:
	for t: PracticeTarget in targets:
		t.hold_back = move_toward(t.hold_back, 1.0, delta * 2.0)
	for i: int in targets.size():
		var a: PracticeTarget = targets[i]
		if a.down >= 0.0:
			continue
		for j: int in range(i + 1, targets.size()):
			var b: PracticeTarget = targets[j]
			if b.down >= 0.0:
				continue
			var gap: Vector3 = b.position - a.position
			gap.y = 0.0
			var far: float = gap.length()
			if far > 2.4 or absf(a.position.y - b.position.y) > 1.5:
				continue
			var way: Vector3 = gap / far if far > 0.01 else Vector3.RIGHT
			var fa: Vector3 = a.global_basis.z
			var fb: Vector3 = b.global_basis.z
			if a.fights and b.fights:
				pass   # they go round each other by themselves
			elif fa.dot(fb) > 0.3:
				# Same direction: the one behind waits a little.
				var behind: PracticeTarget = a if fa.dot(way) > 0.0 else b
				behind.hold_back = minf(behind.hold_back, smoothstep(0.75, 1.9, far))
			elif far < 2.2 and fa.dot(way) > 0.2:
				# Face to face: both keep to their right.
				a.sidestep(fa.cross(Vector3.UP).normalized(), delta * 1.6)
				b.sidestep(fb.cross(Vector3.UP).normalized(), delta * 1.6)
			if far < BODY:
				var push: Vector3 = way * (BODY - far) * 0.5
				var moved: float = a.shove(-push)
				b.shove(way * (BODY - far - moved))
	for t: PracticeTarget in targets:
		if t.down >= 0.0 or away >= 0.0 or absf(t.position.y - player.position.y) > 1.6:
			continue
		var gap: Vector3 = t.position - player.position
		gap.y = 0.0
		if not t.frozen and t.stunned <= 0.0 and not t.fights:
			t.go_round(player.position, delta)
		if gap.length() < BODY and gap.length() > 0.01:
			t.shove(gap.normalized() * (BODY - gap.length()))

func _in_picture(at: Vector3) -> bool:
	return at.distance_to(camera.global_position) < 4.0 or camera.is_position_in_frustum(at + Vector3.UP * 1.7) or camera.is_position_in_frustum(at + Vector3.UP * 0.3)

func start() -> void:
	playing = true
	if score.seconds <= 0.0 and not player.remote:
		line_up()
	if inventory.visible:
		close_inventory()
	_capture_wait = 1.2
	if menu.full_screen and not player.remote and OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.play(true)")
	player.enabled = away < 0.0 and ghost.state != Ghost.FREE
	menu.visible = false
	hud.visible = true
	menu.paused()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Both sides begin at their own end of the map.
func line_up() -> void:
	squad.forget_player()
	spare()
	for t: PracticeTarget in targets:
		if t.fights and not t.frozen and t.down < 0.0:
			t.position = squad.birthplace(t.team)
			t.rotation.y = PI * 0.5 if t.team == "reef" else -PI * 0.5
			t.brain.reborn()
			t.spare()

func pause() -> void:
	playing = false
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.pause()")
	player.enabled = false
	weapons.trigger = false
	weapons.want_aim = false
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Lets the browser test read the numbers. Used only when the address ends in ?test.
func _report() -> void:
	if _tested < 0:
		_tested = 1 if OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")) == "?test" else 0
	if _tested == 1:
		JavaScriptBridge.eval("window.game=" + JSON.stringify({"x": player.position.x, "z": player.position.z, "heading": player.heading, "shots": weapons.shots, "weapon": weapons.current, "playing": playing, "crouched": player.want_crouch, "eye": player.eye, "ammo": weapons.ammo[weapons.current], "reserve": weapons.reserve[weapons.current], "inventory": inventory.visible, "health": health, "carried": weapons.carried, "guns": _pickups.size(), "y": player.position.y, "stab": weapons._stab, "offer": hud.offer, "board": hud.board.visible, "zoom": hud.minimap.zoom, "main": Loadout.chosen["main"], "seconds": score.seconds, "kills": score.people[me]["kills"], "away": away, "fps": hud.fps, "cam": [camera.global_position.x, camera.global_position.y, camera.global_position.z]}))
		# The browser test asks for a step at a place seen from the camera, and listens to which ear gets it.
		var ask: String = str(JavaScriptBridge.eval("var p=window.probe||'';window.probe='';p"))
		if ask.contains(","):
			var at: PackedStringArray = ask.split(",")
			sounds.at("step_stone", camera.global_transform * Vector3(at[0].to_float(), 0.0, at[1].to_float()), 2.0, 5.5, 36.0)

func _apply_settings() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.wants(%s)" % ("true" if menu.full_screen else "false"))
		JavaScriptBridge.eval("window.monsoon&&window.monsoon.limit&&window.monsoon.limit(%d)" % menu.limit)
	else:
		Engine.max_fps = menu.limit
	for t: PracticeTarget in targets:
		t.frozen = not (menu.friends_walk if t.team == weapons.team else menu.enemies_walk)
		_let_fight(t, menu.friends_shoot if t.team == weapons.team else menu.enemies_shoot)
	squad.level = Menu.SKILLS[menu.skill]
	player.sensitivity = menu.sensitivity
	effects.blood = menu.blood
	voices.volume = menu.voices
	voices.commentator = menu.commentator
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, menu.volume)))
	var view: Viewport = get_viewport()
	view.scaling_3d_scale = [0.75, 1.0, 1.0, 1.0][menu.quality]
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][menu.quality]
	_scale_top = view.scaling_3d_scale
	_easy = 0
	map.set_shine(0.0 if menu.quality == 0 else 1.0)

## All kills of one moment together, so that one round through two people is one thing.
func _comment() -> void:
	if _my_kills.is_empty():
		return
	var kills: Array[Dictionary] = _my_kills.duplicate()
	_my_kills.clear()
	var lines: Array[String] = praise.judge(kills, score.first == me and score.people[me]["kills"] == kills.size())
	if lines.is_empty():
		radio.say(me, "kill", "", 0.8)
		return
	voices.announce(lines[0])
	hud.praise(lines.map(func(l: String) -> String: return voices.book["announcer"][l]["text"]), int(voices.book["announcer"][lines[0]]["firm"]))
	radio.say(me, "kill", "", 0.15)

## Switched off, a bot goes back to its route and walks on.
func _let_fight(t: PracticeTarget, on: bool) -> void:
	if on == t.fights or t.brain == null:
		return
	t.fights = on
	if on:
		t.brain.reborn()
	else:
		t.brain.dismiss()

func _process(delta: float) -> void:
	squad.awake = (playing or player.remote) and not check.running
	squad.tick(delta)
	radio.tick(delta)
	_comment()
	if Engine.get_process_frames() % 10 == 0:
		_report()
	# Whoever is outside the picture is moved every third frame, in turn. It cannot be seen and saves time.
	_turn += 1
	for i: int in targets.size():
		var t: PracticeTarget = targets[i]
		var passed: float = float(_waited.get(t, 0.0)) + delta
		if not every_frame and (_turn + i) % 3 != 0 and not _in_picture(t.global_position):
			_waited[t] = passed
			continue
		_waited[t] = 0.0
		t.tick(passed)
		t.show_for(t.global_position.distance_to(camera.global_position) * minf(1.0, camera.fov / 60.0))
	_keep_apart(delta)
	_pick_up(delta)
	_run_decoys(delta)
	_watch()
	death.tick(delta)
	ghost.tick(delta)
	_groan = maxf(0.0, _groan - delta)
	if safe > 0.0:
		safe -= delta
		if safe <= 0.0:
			Fading.take_off(weapons)
	_run_shake(delta)
	if away >= 0.0:
		away += delta
		hud.away = maxf(0.01, RESPAWN - away)
		inventory.countdown = hud.away
		if away > RESPAWN:
			respawn()
	if _flash_shown:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash_shown = false
			map.set_flash(Vector3.ZERO, 0.0)
		else:
			map.set_flash(_flash_at, _flash_power * _flash_left / FLASH_TIME)   # the light dies with the fire
	if not playing:
		return
	_keep_smooth(delta)
	score.seconds += delta
	# The browser releases the mouse on Esc without telling the game, so watch for it.
	_capture_wait -= delta
	if _capture_wait <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not inventory.visible and not player.remote and not OS.get_cmdline_user_args().has("--play"):
		pause()

## The blast first throws the view away from it, then the ground trembles for about a second.
func _run_shake(delta: float) -> void:
	if _shake <= 0.0:
		weapons.shake = Vector3.ZERO
		return
	_shake_time += delta
	_shake = maxf(0.0, _shake - delta * 0.95)
	var power: float = _shake * _shake
	var t: float = _shake_time
	var tremble: Vector3 = Vector3(sin(t * 71.0) + 0.6 * sin(t * 43.0 + 1.3), sin(t * 59.0 + 0.7) + 0.6 * sin(t * 37.0 + 2.1), sin(t * 47.0 + 1.9) + 0.6 * sin(t * 29.0))
	var kick: float = exp(-t * 7.0) * sin(minf(t * 16.0, PI)) * _shake
	weapons.shake = tremble * Vector3(0.017, 0.013, 0.021) * power + Vector3(0.10, _shake_way.x * 0.06, -_shake_way.x * 0.08) * kick

## What the eyes of one person after the other are drawn to: an enemy in front of them, else the player when he is close, else nothing special.
func _choose_looks() -> void:
	_gazer = (_gazer + 1) % targets.size()
	var who: PracticeTarget = targets[_gazer]
	if who.down >= 0.0 or not who.eyes:
		return
	var here: Vector3 = who.global_position + Vector3.UP * 1.65
	var best: float = 16.0
	var point: Vector3 = Vector3.INF
	for other: PracticeTarget in targets:
		var far: float = other.global_position.distance_to(who.global_position) * (1.0 if other.team != who.team else 2.4)
		if other != who and other.down < 0.0 and far < best and _ahead_of(who, other.global_position):
			best = far
			point = other.global_position + Vector3.UP * 1.6
	if away < 0.0 and camera.global_position.distance_to(here) * (1.0 if who.team != weapons.team else 1.6) < best and _ahead_of(who, camera.global_position):
		point = camera.global_position
	if point.is_finite() and not get_world_3d().direct_space_state.intersect_ray(Ray.make(here, point)).is_empty():
		point = Vector3.INF
	who.look_at_point = point

func _ahead_of(who: PracticeTarget, at: Vector3) -> bool:
	var to: Vector3 = at - who.global_position
	return Vector3(to.x, 0.0, to.z).normalized().dot(who.global_basis.z) > 0.25

## Friends look around. One pair is checked in each frame, so each friend knows after a third of a second at most.
func _watch() -> void:
	_choose_looks()
	_look = (_look + 1) % (targets.size() * targets.size())
	var who: PracticeTarget = targets[_look / targets.size()]
	var foe: PracticeTarget = targets[_look % targets.size()]
	if who.team == weapons.team and foe.team != weapons.team and who.sees_person(foe) and effects.smoke_between(who.global_position + Vector3.UP * 1.6, foe.global_position + Vector3.UP * 1.3) < 0.5:
		foe.seen = maxf(foe.seen, 1.6)

## Milliseconds of work for one picture, as the page measures them: x the processor, y the graphics card (below zero: not known).
var work: Vector2 = Vector2(0.0, -1.0)
var _work_wait: float = 0.0
func _ask_work(delta: float) -> void:
	_work_wait -= delta
	if _work_wait > 0.0 or not OS.has_feature("web"):
		return
	_work_wait = 0.5
	var two: PackedStringArray = str(JavaScriptBridge.eval("window.monsoon&&window.monsoon.work?window.monsoon.work():'0,-1'")).split(",")
	if two.size() == 2:
		work = Vector2(two[0].to_float(), two[1].to_float())
		hud.work = work

## A smaller picture only helps when the graphics card is the slow one.
static func card_is_slow(w: Vector2, frame: float = 1.0 / 60.0) -> bool:
	return w.y > frame * 780.0 if w.y >= 0.0 else w.x < frame * 780.0

## Lowers the drawing resolution a little when the laptop cannot keep up, and raises it again later.
func _keep_smooth(delta: float) -> void:
	if player.remote or delta > 0.25:
		return
	_ask_work(delta)
	# With a frame limit there is more time for each picture, and a slower rate is what the player asked for.
	var frame: float = 1.0 / float(menu.limit if menu.limit > 0 and menu.limit < 60 else 60)
	_slow = maxf(0.0, _slow + (delta if delta > frame * 1.2 else -delta * 0.5))
	_quick = _quick + delta if delta < frame * 1.05 or not card_is_slow(work, frame) else maxf(0.0, _quick - delta * 4.0)
	var view: Viewport = get_viewport()
	if _slow > 1.2:
		_slow = 0.0
		if not card_is_slow(work, frame):
			PerfWalker.easy_from = 20.0   # the processor is the slow one: fewer leg movements far away
			return
		_quick = 0.0
		# Smoother edges go first. They cost a lot, and nobody misses them as much as a sharp picture.
		if menu.quality == 3 and _easy == 0:
			_easy = 1
			view.msaa_3d = Viewport.MSAA_2X
		else:
			view.scaling_3d_scale = maxf(0.6, view.scaling_3d_scale - 0.1)
	elif _quick > 8.0 and (work.y < 0.0 or work.y < frame * 660.0):
		_quick = 0.0
		if view.scaling_3d_scale < _scale_top - 0.001:
			view.scaling_3d_scale = minf(_scale_top, view.scaling_3d_scale + 0.05)
		elif _easy == 1 and _tries < 2:
			_tries += 1
			_easy = 0
			view.msaa_3d = Viewport.MSAA_4X

func _unhandled_input(event: InputEvent) -> void:
	if not playing or player.remote or inventory.visible:
		return
	if event is InputEventMouseMotion:
		player.look((event as InputEventMouseMotion).relative, weapons.look_zoom())
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var by: int = 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		var i: int = weapons.carried.find(weapons.current)
		for k: int in weapons.carried.size():
			i = posmod(i + by, weapons.carried.size())
			if weapons.has(weapons.carried[i]):
				break
		_swap(weapons.carried[i])
		return
	if not (event is InputEventKey or event is InputEventMouseButton) or event.is_echo():
		return
	if Controls.matches(event, "ghost") and Trial.on():
		if event.pressed:
			haunt(ghost.state + 1)
		return
	if ghost.state != Ghost.OFF and not (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE):
		return   # a ghost only looks
	if Controls.matches(event, "fire"):
		weapons.trigger = event.pressed
	elif Controls.matches(event, "aim"):
		weapons.want_aim = event.pressed
		if event.pressed and weapons.is_gun():
			sounds.own("aim", -12.0)
	elif event.pressed:
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			pause()
		elif Controls.matches(event, "inventory"):
			open_inventory()
		elif Controls.matches(event, "reload"):
			weapons.reload()
		elif Controls.matches(event, "inspect"):
			weapons.inspect()
		elif Controls.matches(event, "last"):
			weapons.previous()
			sounds.own(weapons.draw_sound(), -7.0)
		elif Controls.matches(event, "zoom_in") or Controls.matches(event, "zoom_out"):
			hud.minimap.turn_zoom(-1 if Controls.matches(event, "zoom_in") else 1)
		elif Controls.matches(event, "take"):
			take_aimed()
		elif Controls.matches(event, "drop"):
			if not weapons.drop() and not weapons.is_gun():
				hud.show_word("Only guns and the C4 can be dropped")
		else:
			for i: int in weapons.carried.size():
				if Controls.matches(event, "slot%d" % (i + 1)):
					_swap(weapons.carried[i])

## Off, behind the body, free flight. Only in the trial version, and only while alive.
func haunt(to: int) -> void:
	if not Trial.on() or away >= 0.0 or inventory.visible:
		return
	to %= 3
	weapons.trigger = false
	weapons.want_aim = false
	weapons.aim = 0.0
	weapons.apart = to != Ghost.OFF
	weapons.visible = to == Ghost.OFF
	weapons.locked = to != Ghost.OFF
	player.enabled = playing
	ghost.set_state(to)
	hud.ghost = ghost.says()

func _add_targets() -> void:
	var lanes: Array = map.paths.keys()
	# Up to five Terrorists against the player and up to four friends.
	var foes: int = clampi(Menu.stored("enemies", 5), 1, 5)
	var friends: int = clampi(Menu.stored("friends", 4), 0, 4)
	for i: int in 9:
		if (i < 5 and i >= foes) or (i >= 5 and i - 5 >= friends):
			continue
		var t: PracticeTarget = PracticeTarget.new()
		t.map = map
		add_child(t)
		var line: PackedVector3Array = map.paths[lanes[i % 3]]
		t.nickname = NAMES[i]
		# As fast as the player with the same gun. Every fourth one goes quietly, as with Shift.
		var side: String = "ember" if i < 5 else "reef"
		t.pace = Player.WALK if i % 4 == 3 else Player.RUN
		var who: String = People.cast(side)[i % People.cast(side).size()]
		t.character = who
		t.setup(People.model(who), line, (0.14 + 0.085 * i) * line.size(), 1.0 if i % 2 == 0 else -1.0, People.ALL[who]["folder"])
		t.position = t.point_at(t.progress)
		t.prepare(side)
		t.add_distant(People.model(who, true))
		t.voice = 0.92 + 0.035 * (i % 5)
		t.number = score.add(t.nickname, t.team)
		squad.add(t, KINDS[i])
		_hear(t)
		t.gun_dropped.connect(func(place: Transform3D, speed: Vector3) -> void:
			# Whatever is in the hands, the big gun is what stays behind.
			var id: String = t.brain.main if t.fights else t.weapon_id
			var left: Array = t.brain.left_in(id)
			var full: int = int(Items.weapon(id)["magazine"])
			# The model of the character points its gun along the arm; on the ground only the place matters.
			put_down(id, left[0] if t.fights else randi_range(full / 3, full), left[1] if t.fights else full, Transform3D(Basis.looking_at(t.global_basis.z, Vector3.UP), place * t.gun.get_aabb().get_center()), speed))
		t.harmed.connect(func(who: PracticeTarget, amount: float) -> void:
			score.harm(who.last_by, who.number, amount)
			if who.fights:
				radio.hurt(who.number, who.health - amount, who.last_by))
		t.went_down.connect(func(who: PracticeTarget, head: bool) -> void:
			if who.last_by == me:
				var gun: Dictionary = Items.weapon(who.last_with)
				_my_kills.append({"victim": who.number, "head": head, "with": who.last_with, "far": who.global_position.distance_to(player.global_position), "row": score.people[who.number]["row"],
					"last": gun.has("rpm") and weapons.current == who.last_with and int(weapons.ammo[who.last_with]) == 0})
			elif who.last_by >= 0:
				radio.say(who.last_by, "kill", "", 0.55)
			score.down(who.last_by, who.number, head)
			squad.gone(who.number, who.last_by, who.last_with)
			hud.add_feed(who.last_by, who.last_with, head, who.number))
		targets.append(t)

## The sounds and the blood of one body.
func _hear(t: PracticeTarget) -> void:
	t.footstep.connect(_heard_step)
	if t.brain:
		t.footstep.connect(func(where: Vector3, loudness: float) -> void: squad.noise(where, _step_reach(loudness), t.number, t.team, "step"))
	t.groaned.connect(func(who: PracticeTarget, fell: bool) -> void: sounds.at("grunt_fall" if fell else "grunt_hurt", who.global_position + Vector3.UP * 1.6, SoundBank.CRY_FALL if fell else SoundBank.CRY, 5.0, 38.0, who.voice))
	t.hit_ground.connect(func(where: Vector3) -> void:
		sounds.at("fall", where, -3.0, 5.0, 36.0)
		effects.pool(t.skeleton.to_global(t.skeleton.get_bone_global_pose(t.skeleton.find_bone("spine_02")).origin)))
	t.helmet_landed.connect(func(where: Vector3) -> void: sounds.at("helmet_drop", where, -3.0, 5.0, 34.0))

## Other people's footsteps come from where they are. Walls between make them quieter.
func _heard_step(where: Vector3, loudness: float = 1.0) -> void:
	var far: float = where.distance_to(camera.global_position)
	if far > 36.0:
		return
	var walled: bool = not get_world_3d().direct_space_state.intersect_ray(Ray.make(camera.global_position, where + Vector3.UP * 0.9)).is_empty()
	sounds.at("step_" + _ground(where), where, OTHER_STEP + linear_to_db(loudness) - (6.0 if walled else 0.0), 5.5, 36.0)
