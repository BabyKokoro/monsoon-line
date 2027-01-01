class_name Hud
extends Control
## Everything on the screen while playing. Reads state only.
## Top left the small map, top middle the score, top right who brought down whom, bottom right health, helmet and ammunition.

var weapons: Weapons
var player: Player
var targets: Array[PracticeTarget] = []
var effects: Effects
var health: float = 100.0
var white: float = 0.0
var red: float = 0.0
var away: float = 0.0           # seconds until the next life, 0 while alive
var fallen: Dictionary = {}     # after going down: by, with, head, and the list of all damage taken
var fps: int = 0
var through_glass: bool = false
var host: Bot = null           # whose eyes the ghost borrows
var his: Weapons = null        # and what he has in his hands
var minds: bool = true         # his plans, and the marks of what he knows, are shown as well: in training only
var ghost: String = ""          # what the ghost camera does; empty while the player takes part
var work: Vector2 = Vector2(0.0, -1.0)   # milliseconds of the processor and of the graphics card for one picture
var _frames: int = 0
var _since: int = 0
var _word: String = ""
var _word_left: float = 0.0
var _named: PracticeTarget = null   # who is in the crosshair
var _named_left: float = 0.0
var _count: int = 0
var score: Score
var mode: String = ""            # what is played, over the clock
var helmet: bool = true         # the player still wears it
var feed: Array[Dictionary] = []
var minimap: Minimap = Minimap.new()
var board: ScoreBoard = ScoreBoard.new()
var show_board: bool = false
var hits_from: Array[Dictionary] = []   # where shots came from: place, time left
var _ring: Control = Control.new()      # the view through a scope
var plates: HudPlates = HudPlates.new()
var _veil: Control = Control.new()      # white of a flash, red of a hit: over everything
var _icons: Dictionary = {}
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _hit: float = 0.0
var _veiled: bool = false
var _hit_down: bool = false
const INK: Color = Color("ece7da")
const YELLOW: Color = Color("f2a81d")
const PLATE: Color = Color(0.03, 0.06, 0.07, 0.72)
const TEAM: Dictionary = {"ember": Color("ff7a5c"), "reef": Color("5fe0d3")}
const FOE_NAME: Color = Color("ff4a3d")      # the name of whoever is in the crosshair
const FRIEND_NAME: Color = Color("5aa9ff")
const BADGE_SIZE: float = 38.0             # its width near by, at a screen of 720 lines; 27 far away
const BADGE_STAYS: float = 3.0            # seconds the sign of the weapon stays over a friend who has just come back
const FEED_STAYS: float = 5.0
const PRAISE_STAYS: float = 1.9
const RADIO_STAYS: float = 3.4
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var praises: Array = []         # the words of the commentator, the rarest first
var _praise_left: float = 0.0
var _praise_firm: int = 0
var radio: Array[Dictionary] = []   # what the own team said last

func _ready() -> void:
	Crosshair.fetch()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for id: String in Items.VIEW.keys() + ["head", "helmet_on", "helmet_off", "arrow", "dot", "class_rifle", "class_smg", "class_shotgun", "class_sniper"]:
		_icons[id] = load("res://assets/icons/%s.png" % id)
	_ring.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ring.mouse_filter = MOUSE_FILTER_IGNORE
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	minimap.weapons = weapons
	minimap.player = player
	minimap.targets = targets
	add_child(minimap)
	plates.hud = self
	add_child(plates)
	board.score = score
	board.weapons = weapons
	board.visible = false
	add_child(board)
	_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_veil.mouse_filter = MOUSE_FILTER_IGNORE
	_veil.draw.connect(_draw_veil)
	add_child(_veil)

func show_hit(_part: String, down: bool) -> void:
	_hit = 1.0
	_hit_down = down

var offer: String = ""          # the gun on the ground that can be taken now

func show_word(line: String) -> void:
	_word = line
	_word_left = 1.4

## firm: 0 is said often, 3 hardly ever.
func praise(lines: Array, firm: int) -> void:
	praises = lines
	_praise_firm = firm
	_praise_left = PRAISE_STAYS + 0.35 * firm

func add_radio(who: String, line: String) -> void:
	radio.push_front({"who": who, "line": line, "left": RADIO_STAYS})
	if radio.size() > 3:
		radio.pop_back()

func _draw_praise(u: float) -> void:
	var age: float = PRAISE_STAYS + 0.35 * _praise_firm - _praise_left
	var a: float = minf(1.0, _praise_left * 3.0)
	var fs: int = int([40, 50, 62, 82][_praise_firm] * u)
	var pop: float = 1.0 + [0.10, 0.22, 0.45, 0.9][_praise_firm] * exp(-age * 16.0)
	var word: String = praises[0]
	var wide: float = _title.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if _praise_firm == 3:
		# A beam of light behind the words that hardly anybody ever sees.
		var beam: float = minf(1.0, age * 7.0) * a
		for k: int in 4:
			var long: float = size.x * (0.46 - 0.07 * k) * minf(1.0, 0.25 + age * 4.0)
			var thick: float = (64.0 - 15.0 * k) * u
			draw_rect(Rect2(size.x * 0.5 - long * 0.5, 150 * u - thick * 0.5, long, thick), Color(1.0, 0.42, 0.10, 0.10 * beam))
	draw_set_transform(Vector2(size.x * 0.5, (176 if _praise_firm < 3 else 180) * u), 0.0, Vector2(pop, pop))
	draw_string_outline(_title, Vector2(-wide * 0.5, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(7 * u), Color(0.03, 0.02, 0.01, 0.75 * a))
	draw_string(_title, Vector2(-wide * 0.5, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color([INK, YELLOW, Color("ff7a2e"), Color("ff4a26")][_praise_firm], a))
	draw_set_transform(Vector2.ZERO)
	if praises.size() > 1:
		var rest: String = "     ".join(praises.slice(1, 4))
		wide = _title.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * u)).x
		draw_string_outline(_title, Vector2(size.x * 0.5 - wide * 0.5, (202 if _praise_firm < 3 else 214) * u), rest, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * u), int(4 * u), Color(0.03, 0.02, 0.01, 0.7 * a))
		draw_string(_title, Vector2(size.x * 0.5 - wide * 0.5, (202 if _praise_firm < 3 else 214) * u), rest, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * u), Color(INK, 0.92 * a))

## Below the small map: who said what.
func _draw_radio(u: float) -> void:
	var fs: int = int(13 * u)
	for i: int in radio.size():
		var a: float = minf(1.0, float(radio[i]["left"]) * 2.5)
		var at: Vector2 = Vector2(20, 230 + i * 19) * u
		var who: String = str(radio[i]["who"]) + ":"
		var wide: float = _text.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var all: float = wide + 6 * u + _text.get_string_size(radio[i]["line"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_rect(Rect2(at + Vector2(0, -14) * u, Vector2(all + 14 * u, 18 * u)), Color(0.03, 0.06, 0.07, 0.55 * a))
		draw_string(_text, at + Vector2(7, 0) * u, who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(TEAM[weapons.team], a))
		draw_string(_text, at + Vector2(7 * u + wide + 6 * u, 0), radio[i]["line"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, a))

## by is -1 when nobody else is to blame.
func add_feed(by: int, with: String, head: bool, victim: int) -> void:
	feed.push_front({"by": by, "with": with, "head": head, "victim": victim, "left": FEED_STAYS})
	if feed.size() > 5:
		feed.pop_back()

## A mark at the side the shot came from.
func struck(from: Vector3) -> void:
	for h: Dictionary in hits_from:
		if (h["from"] as Vector3).distance_to(from) < 2.0:
			h["left"] = 1.5
			return
	hits_from.append({"from": from, "left": 1.5})

func _process(delta: float) -> void:
	_hit = maxf(0.0, _hit - delta * 4.5)
	_word_left = maxf(0.0, _word_left - delta)
	white = maxf(0.0, white - delta)
	red = maxf(0.0, red - delta * 1.6)
	_count += 1
	_named_left = maxf(0.0, _named_left - delta)
	if weapons and _count % 2 == 0 and visible:
		var there: PracticeTarget = aimed_person()
		if there:
			_named = there
			_named_left = 0.2
	for f: Dictionary in feed:
		f["left"] -= delta
	feed = feed.filter(func(f: Dictionary) -> bool: return f["left"] > 0.0)
	for h: Dictionary in hits_from:
		h["left"] -= delta
	hits_from = hits_from.filter(func(h: Dictionary) -> bool: return h["left"] > 0.0)
	_praise_left = maxf(0.0, _praise_left - delta)
	for r: Dictionary in radio:
		r["left"] -= delta
	radio = radio.filter(func(r: Dictionary) -> bool: return r["left"] > 0.0)
	var u: float = _unit()
	minimap.position = Vector2(20, 18) * u
	minimap.size = Vector2(168, 190) * u
	board.visible = show_board or (not player.remote and Controls.held("scores"))
	# Counted twice a second from real time, so it says what the laptop really draws.
	_frames += 1
	var now: int = Time.get_ticks_usec()
	if now - _since > 500000:
		fps = roundi(_frames * 1000000.0 / (now - _since))
		_since = now
		_frames = 0
	_ring.visible = weapons != null and fallen.is_empty() and (weapons.scoped() or through_glass)
	queue_redraw()
	var covered: bool = red > 0.0 or white > 0.0
	if covered or _veiled:
		_veil.queue_redraw()
	_veiled = covered

func _unit() -> float:
	return clampf(size.y / 720.0, 0.75, 1.6)

func _draw() -> void:
	if weapons == null:
		return
	var c: Vector2 = size * 0.5
	var u: float = _unit()
	_names(u)
	var here: Vector3 = weapons.camera.global_position
	var fog: float = effects.smoke_between(here, here - weapons.camera.global_basis.z * 0.3)
	if fog > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.52, 0.51, 0.93 * fog))
	if not ghost.is_empty():
		var word: String = "%s     %s: next     %s" % [ghost, Controls.label("ghost"), "look only, no shooting" if host == null else "%s / %s: another fighter" % [Controls.label("fire"), Controls.label("aim")]]
		if host and minds:
			MindPlate.draw(self, host, u)
		elif host:
			MindPlate.draw_name(self, host, u)
		var wide: float = _text.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u)).x
		draw_rect(Rect2(c.x - wide * 0.5 - 14 * u, 92 * u, wide + 28 * u, 30 * u), PLATE)
		draw_string(_text, Vector2(c.x - wide * 0.5, 112 * u), word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u), YELLOW)
		if his:
			_cross(his, c, u)
	elif not fallen.is_empty():
		pass   # no crosshair without hands
	else:
		_cross(weapons, c, u)
	if ghost.is_empty() and fallen.is_empty():
		_who_is_there(c, u)
	if _hit > 0.0 and fallen.is_empty():
		var hc: Color = Color("ff6a3a") if _hit_down else Color.WHITE
		hc.a = _hit
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * 7.0 * u, c + d * 15.0 * u, hc, 2.6 * u)
	_directions(c, u)
	if _praise_left > 0.0:
		_draw_praise(u)
	if not radio.is_empty():
		_draw_radio(u)
	if _word_left > 0.0:
		var wide: float = _text.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u)).x
		draw_string(_text, c + Vector2(-wide * 0.5, 62 * u), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u), Color(INK, minf(1.0, _word_left * 2.5)))

## What marks the middle for whoever has these weapons in his hands.
func _cross(w: Weapons, c: Vector2, u: float) -> void:
	if w.scoped():
		pass   # the ring of the scope is a picture of its own
	elif w.data.get("class", "") == "Sniper":
		pass   # without the scope this rifle only guesses, so there is nothing to show
	elif not w.is_gun():
		_dot(c, 2.6 * u, Color(0, 0, 0, 0.5))
		_dot(c, 1.7 * u, Crosshair.ink())
	elif w.aim > 0.6:
		_dot(c, 2.4 * u, Color("ff5a2a"))
	else:
		var pixels: float = size.y * 0.5 / tan(deg_to_rad(w.camera.fov * 0.5))
		var gap: float = maxf(4.0, tan(deg_to_rad(w.spread_now())) * pixels)
		Crosshair.draw(self, c, u, gap, 1.0 - w.aim * 1.4)

func _dot(at: Vector2, r: float, colour: Color) -> void:
	draw_texture_rect(_icons["dot"], Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, colour)

func _draw_veil() -> void:
	if red > 0.0:
		_veil.draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.02, 0.01, 0.30 * red))
	if white > 0.0:
		_veil.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.99, 0.96, clampf(white * 1.1, 0.0, 1.0)))

## Red arcs around the crosshair, at the side a shot came from.
func _directions(c: Vector2, u: float) -> void:
	for h: Dictionary in hits_from:
		var to: Vector3 = h["from"] - player.global_position
		var turn: float = atan2(to.x, -to.z) - deg_to_rad(player.heading) - PI * 0.5
		var a: float = minf(1.0, float(h["left"]) * 1.6)
		# One crescent: thick in the middle, a point at both ends.
		var rim: PackedVector2Array = []
		var back: PackedVector2Array = []
		for k: int in 21:
			var way: Vector2 = Vector2.from_angle(turn + (k - 10) * 0.040)
			rim.append(c + way * (120.0 + 19.0 * cos((k - 10) * PI / 21.0)) * u)
			back.append(c + way * 119.0 * u)
		back.reverse()
		draw_colored_polygon(rim + back, Color(1.0, 0.13, 0.05, 0.92 * a))
		draw_polyline(rim, Color(0.12, 0.0, 0.0, 0.55 * a), 1.2 * u, true)

## Friends carry their name above the head, also behind walls and at any distance. Who has just come back shows for three seconds what kind of
## weapon he has. Through the eyes of somebody else it is his mates who have a name, and nobody else.
func _names(u: float) -> void:
	var cam: Camera3D = weapons.camera
	for t: PracticeTarget in targets:
		if not is_named(t) or t.down >= 0.0 or t.global_position.y < -5.0:
			continue
		var top: Vector3 = t.global_position + Vector3.UP * 2.02
		if cam.is_position_behind(top):
			continue
		var at: Vector2 = cam.unproject_position(top)
		if not Rect2(Vector2.ZERO, size).grow(20).has_point(at):
			continue
		var fs: int = int(lerpf(14.0, 10.0, smoothstep(8.0, 45.0, top.distance_to(cam.global_position))) * u)
		_outlined(t.nickname, at, fs, Color.WHITE)
		draw_set_transform(at + Vector2(0, 8) * u, PI * 0.5)
		draw_texture_rect(_icons["arrow"], Rect2(-5 * u, -5 * u, 10 * u, 10 * u), false, TEAM[t.team])
		draw_set_transform(Vector2.ZERO)
		var badge: String = badge_of(t.brain.main) if t.fresh > 0.0 and t.brain else ""
		if not badge.is_empty():
			var side: float = BADGE_SIZE * fs / 14.0
			draw_texture_rect(_icons[badge], Rect2(at + Vector2(-side * 0.5, -fs - side - 2.0 * u), Vector2(side, side)), false, Color(1, 1, 1, minf(1.0, t.fresh * 2.5)))

func is_named(t: PracticeTarget) -> bool:
	return t.team == weapons.team if host == null else t.team == host.body.team and t != host.body

## The sign for a kind of main weapon, not for one weapon. Pistols and the rest have none.
static func badge_of(id: String) -> String:
	return {"Rifle": "class_rifle", "LMG": "class_rifle", "SMG": "class_smg", "Shotgun": "class_shotgun", "Sniper": "class_sniper", "Marksman rifle": "class_sniper"}.get(Items.weapon(id)["class"], "") if not id.is_empty() else ""

func _outlined(words: String, at: Vector2, fs: int, ink: Color) -> void:
	var from: Vector2 = at - Vector2(_text.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, 0.0)
	draw_string_outline(_text, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, int(fs * 0.32)), Color(0, 0, 0, 0.92 * ink.a))
	draw_string(_text, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)

## Whom the crosshair is on: never through a wall or through smoke.
func aimed_person() -> PracticeTarget:
	var from: Vector3 = weapons.camera.global_position
	var dir: Vector3 = -weapons.camera.global_basis.z
	var best: PracticeTarget = null
	var close: float = 1e9
	for t: PracticeTarget in targets:
		var r: Dictionary = t.trace(from, dir) if t.down < 0.0 else {}
		if not r.is_empty() and float(r["distance"]) < close:
			close = r["distance"]
			best = t
	if best == null:
		return null
	var there: Vector3 = from + dir * close
	if not best.get_world_3d().direct_space_state.intersect_ray(Ray.make(from, there)).is_empty() or effects.smoke_between(from, there) > 0.5:
		return null
	return best

func _who_is_there(c: Vector2, u: float) -> void:
	if _named_left > 0.0 and is_instance_valid(_named) and _named.down < 0.0:
		_outlined(_named.nickname, c + Vector2(0, 44 * u), int(15 * u), Color(FRIEND_NAME if _named.team == weapons.team else FOE_NAME, minf(1.0, _named_left * 8.0)))

## Built once for a size of the screen, not in every frame.
func _draw_ring() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.45
	var points: PackedVector2Array = []
	var inner: int = 72
	for i: int in inner + 1:
		points.append(c + Vector2.from_angle(TAU * i / inner) * r)
	for i: int in inner:
		var a: Vector2 = (points[i] - c).normalized() * size.length()
		var b: Vector2 = (points[i + 1] - c).normalized() * size.length()
		_ring.draw_colored_polygon(PackedVector2Array([points[i], c + a, c + b, points[i + 1]]), Color(0.01, 0.015, 0.02))
	_ring.draw_arc(c, r, 0, TAU, 96, Color(0, 0, 0), 5.0, true)
	_ring.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0, 0, 0, 0.9), 1.5)
	_ring.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0, 0, 0, 0.9), 1.5)
	_ring.draw_circle(c, 2.0, Color("ff5a2a"))
