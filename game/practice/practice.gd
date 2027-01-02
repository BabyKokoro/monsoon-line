class_name Practice
extends Node3D
## Practice on Spice Depot: movement, weapons, grenades, helmets, friends and enemies.

## Sounds that tell everybody near that somebody is loading, and how far they carry.
const LOADING: Array[String] = ["mag_out", "mag_in", "smg_mag_out", "smg_mag_in", "sniper_mag_out", "sniper_mag_in", "pistol_mag_out", "pistol_mag_in", "shell"]
const OWN_STEP: float = -5.5      # running: the enemy hears it too, and the player has to know
const OWN_WALK: float = -21.0     # with the key for walking quietly

var map: SpiceDepot
var player: Player
var weapons: Weapons
var camera: Camera3D
var hud: Hud
var score: Score = Score.new()
var me: int = -1                # the player's line in the score book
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
var _groan: float = 0.0
var death: DeathView = DeathView.new()
var ghost: Ghost = Ghost.new()
var check: GraphicsCheck
var taken: Array[Dictionary] = []   # who hurt the player in this life: by, with, amount, hits

## The parts of a practice, each with a task of its own.
var rules: MatchRules = MatchRules.new(self)
var drops: Drops = Drops.new(self)
var blasts: Blasts = Blasts.new(self)
var ears: Ears = Ears.new(self)
var crowd: Crowd = Crowd.new(self)
var smooth: Smooth = Smooth.new(self)
var jolt: Jolt = Jolt.new(self)
var page: WebPage = WebPage.new(self)

func _ready() -> void:
	Controls.ready()
	Loadout.ready()
	People.ready("ember" if Menu.stored("side", 0) == 1 else "reef")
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
	crowd.gather()
	weapons = Weapons.new()
	weapons.team = People.side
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
	hud.mode = rules.title()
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
	weapons.fired.connect(jolt.shot)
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
	weapons.thrown.connect(blasts.thrown)
	weapons.dropped.connect(func(id: String, rounds: int, spare: int) -> void:
		var b: Basis = camera.global_basis
		var from: Vector3 = camera.global_position - b.z * 0.35 - Vector3.UP * 0.30
		if not get_world_3d().direct_space_state.intersect_ray(Ray.make(camera.global_position, from)).is_empty():
			from = camera.global_position - Vector3.UP * 0.30
		drops.put_down(id, rounds, spare, Transform3D(b, from), -b.z * 3.2 + Vector3.UP * 1.0 + player.velocity * 0.7)
		sounds.own("throw", -12.0)
		sounds.own(weapons.draw_sound(), -9.0))
	weapons.site_here = func() -> String: return SpiceDepot.site_at(player.global_position) if player.is_on_floor() else ""
	weapons.charge_place = drops.charge_place
	weapons.charge_free = func() -> bool: return drops.charge == null and drops.loose == null
	weapons.no_site.connect(func() -> void: hud.show_word("The C4 goes on site A or B"))
	weapons.keyed.connect(func(step: int) -> void:
		sounds.own("c4_key" if step < 5 else "c4_armed", -13.0, 0.0)
		if away < 0.0 and ghost.state == Ghost.OFF:
			squad.noise(player.global_position, 12.0, me, weapons.team, "step"))
	weapons.planted.connect(drops.set_charge)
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
		if id == "pin" or id.contains("draw"):
			hands_heard()
		if id in LOADING and away < 0.0 and ghost.state == Ghost.OFF:
			squad.noise(camera.global_position, Items.rule("hear_reload"), me, weapons.team, "reload")
			if not id.ends_with("mag_in"):
				radio.say(me, "reload", "", 0.4))
	weapons.dry.connect(func() -> void: sounds.own("dry", -8.0))
	player.stepped.connect(func(loudness: float) -> void:
		sounds.own("step_" + ears.ground(player.global_position), (OWN_STEP if loudness > 0.5 else OWN_WALK) + linear_to_db(loudness), 0.06)
		if away < 0.0 and ghost.state == Ghost.OFF:
			squad.noise(player.global_position, ears.step_reach(loudness), me, weapons.team, "step"))
	player.landed.connect(func() -> void: sounds.own("land", -8.0))
	add_child(death)
	death.setup(People.model(People.mine), weapons.team, camera, People.ALL[People.mine]["folder"])
	add_child(ghost)
	ghost.setup(player, camera)
	ghost.effects = effects
	ears.listen_to(death.body)
	death.body.gun_dropped.connect(func(place: Transform3D, speed: Vector3) -> void:
		var id: String = weapons.current if weapons.is_gun() else _best_gun()
		drops.put_down(id, weapons.ammo[id], weapons.reserve[id], Transform3D(Basis.looking_at(death.body.global_basis.z, Vector3.UP), place * death.body.gun.get_aabb().get_center()), speed))
	respawn()
	rules.place_for_menu(player)
	hud.visible = false
	_apply_settings()
	await _warm_up()
	page.ready()
	if OS.get_cmdline_user_args().has("--play"):
		start()

## Draws everything once behind the loading screen, so the first shot does not stutter. Twice, in fact: a picture at full size and a smaller one
## need programs of their own on the graphics card, and the first time the picture got smaller all of them were made in the middle of the game.
func _warm_up() -> void:
	weapons.show_all(true)
	var before: Transform3D = camera.global_transform
	inventory.visible = true
	for id: String in Weapons.ALL.slice(0, 5):
		weapons.lying_shape(id)
	var sharp: float = get_viewport().scaling_3d_scale
	for i: int in 5:
		get_viewport().scaling_3d_scale = 1.0 if i < 3 else 0.9
		var ahead: Vector3 = camera.global_position - camera.global_basis.z * 1.5
		effects.warm(ahead, camera.global_basis.z)
		map.set_flash(ahead, 0.01)
		await get_tree().process_frame
	get_viewport().scaling_3d_scale = sharp
	map.set_flash(Vector3.ZERO, 0.0)
	weapons.show_all(false)
	inventory.visible = false
	effects.clear()
	camera.global_transform = before

func _swap(id: String) -> void:
	if id.is_empty() or id == weapons.current or not weapons.has(id) or away >= 0.0:
		return
	weapons.select(id)
	sounds.own(weapons.draw_sound(), -7.0)
	hands_heard()

## Changing the weapon and pulling a pin can be heard by whoever is near.
func hands_heard() -> void:
	if away < 0.0 and ghost.state == Ghost.OFF:
		squad.noise(camera.global_position, Items.rule("hear_hands"), me, weapons.team, "hands")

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
	rules.place_player(player)
	player.enabled = playing
	weapons.locked = false
	weapons.equip(rules.kit())
	spare()
	for t: PracticeTarget in targets:
		t.fresh = Hud.BADGE_STAYS   # who carries what, for whoever has just come back himself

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
		drops.aimed = null
		hud.offer = ""
		hud.away = rules.respawn_after()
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
			drops.put_down("c4", 1, 0, Transform3D(player.global_basis, player.global_position + Vector3.UP * 0.75), player.velocity * 0.4 + Vector3.UP * 0.6)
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
	inventory.open(rules.swap_when)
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
	if away >= 0.0 and rules.swap_when != "round":
		hud.show_word("Used when you are back")
	elif rules.swap_when != "now":
		hud.show_word("Used from the next round" if rules.swap_when == "round" else "Used from your next life")
	elif away < 0.0:
		weapons.equip(rules.kit())
		sounds.own(weapons.draw_sound(), -7.0)

func _best_gun() -> String:
	for id: String in [weapons.carried[0], weapons.carried[1]]:
		if not id.is_empty():
			return id
	return "ironhorn"

func start() -> void:
	playing = true
	if score.seconds <= 0.0 and not player.remote:
		rules.line_up()
		rules.place_player(player)
	if inventory.visible:
		close_inventory()
	_capture_wait = 1.2
	if not player.remote:
		page.play(menu.full_screen)
	player.enabled = away < 0.0 and ghost.state in [Ghost.OFF, Ghost.REAR]
	menu.visible = false
	hud.visible = true
	menu.paused()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func pause() -> void:
	playing = false
	page.pause()
	player.enabled = false
	weapons.trigger = false
	weapons.want_aim = false
	menu.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _apply_settings() -> void:
	page.wants(menu.full_screen, menu.limit)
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
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][menu.quality]
	smooth.begin(menu.quality, [0.75, 1.0, 1.0, 1.0][menu.quality])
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
		page.report()
	# Whoever is outside the picture is moved every third frame, in turn. It cannot be seen and saves time.
	crowd._turn += 1
	for i: int in targets.size():
		var t: PracticeTarget = targets[i]
		var passed: float = float(crowd._waited.get(t, 0.0)) + delta
		if not crowd.every_frame and (crowd._turn + i) % 3 != 0 and not ghost.is_in(t) and not crowd.in_picture(t.global_position):
			crowd._waited[t] = passed
			continue
		crowd._waited[t] = 0.0
		t.tick(passed)
		t.show_for(t.global_position.distance_to(camera.global_position) * minf(1.0, camera.fov / 60.0))
	crowd.keep_apart(delta)
	drops.tick(delta)
	blasts.run_decoys(delta)
	crowd.watch()
	death.tick(delta)
	ghost.tick(delta)
	hud.host = ghost.host()
	hud.minimap.eyes_of = hud.host
	hud.minds = rules.training
	hud.through_glass = ghost.scoped()
	hud.his = ghost.hands if hud.host and ghost.is_in(hud.host.body) else null
	_groan = maxf(0.0, _groan - delta)
	if safe > 0.0:
		safe -= delta
		if safe <= 0.0:
			Fading.take_off(weapons)
	jolt.run_shake(delta)
	if away >= 0.0:
		away += delta
		hud.away = maxf(0.01, rules.respawn_after() - away)
		inventory.countdown = hud.away
		if away > rules.respawn_after():
			respawn()
	jolt.fade(delta)
	if not playing:
		return
	smooth.tick(delta)
	rules.tick(delta)
	# The browser releases the mouse on Esc without telling the game, so watch for it.
	_capture_wait -= delta
	if _capture_wait <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not inventory.visible and not player.remote and not OS.get_cmdline_user_args().has("--play"):
		pause()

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
	if Controls.matches(event, "ghost"):
		if event.pressed:
			haunt(ghost.state + 1)
		return
	if ghost.state == Ghost.EYES and event.pressed and (Controls.matches(event, "fire") or Controls.matches(event, "aim")):
		ghost.other(1 if Controls.matches(event, "fire") else -1)
		return
	if ghost.state != Ghost.OFF and not (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE):
		return   # a ghost only looks
	if Controls.matches(event, "fire"):
		weapons.trigger = event.pressed
	elif Controls.matches(event, "aim"):
		if weapons.aim_key(event.pressed):
			sounds.own("aim", -12.0)
	elif Controls.matches(event, "take"):
		if not event.pressed:
			drops.stop_planting()
		elif not drops.take_aimed():
			drops.start_planting()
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
			hands_heard()
		elif Controls.matches(event, "zoom_in") or Controls.matches(event, "zoom_out"):
			hud.minimap.turn_zoom(-1 if Controls.matches(event, "zoom_in") else 1)
		elif Controls.matches(event, "drop"):
			if not weapons.drop() and not weapons.is_gun():
				hud.show_word("Only guns and the C4 can be dropped")
		else:
			for i: int in weapons.carried.size():
				if Controls.matches(event, "slot%d" % (i + 1)):
					_swap(weapons.carried[i])

## Off, behind the body, free flight, through the eyes of the others. All of it in training only; in a real mode the eyes of mates are all there is.
func haunt(to: int) -> void:
	if not rules.may_haunt() or inventory.visible:
		return
	to %= 4
	if not rules.training and to != Ghost.OFF:
		to = Ghost.EYES
	ghost.fighters = rules.hosts()
	if to == Ghost.EYES and ghost.fighters.is_empty():
		to = Ghost.OFF
	weapons.trigger = false
	weapons.want_aim = false
	weapons.aim = 0.0
	weapons.apart = to != Ghost.OFF
	weapons.visible = to == Ghost.OFF
	weapons.locked = to != Ghost.OFF
	player.enabled = playing
	ghost.set_state(to)
	if to != Ghost.OFF:
		ghost.carry(weapons.current)
	hud.ghost = ghost.says()
