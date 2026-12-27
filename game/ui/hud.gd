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
var _frames: int = 0
var _since: int = 0
var _word: String = ""
var _word_left: float = 0.0
var _seen: Dictionary = {}
var _count: int = 0
var score: Score
var helmet: bool = true         # the player still wears it
var feed: Array[Dictionary] = []
var minimap: Minimap = Minimap.new()
var board: ScoreBoard = ScoreBoard.new()
var show_board: bool = false
var hits_from: Array[Dictionary] = []   # where shots came from: place, time left
var _veil: Control = Control.new()      # white of a flash, red of a hit: over everything
var _icons: Dictionary = {}
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _hit: float = 0.0
var _hit_down: bool = false
const INK: Color = Color("ece7da")
const YELLOW: Color = Color("f2a81d")
const PLATE: Color = Color(0.03, 0.06, 0.07, 0.72)
const TEAM: Dictionary = {"ember": Color("ff7a5c"), "reef": Color("5fe0d3")}
const FEED_STAYS: float = 5.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for id: String in Items.VIEW.keys() + ["head", "helmet_on", "helmet_off", "arrow", "dot"]:
		_icons[id] = load("res://assets/icons/%s.png" % id)
	minimap.weapons = weapons
	minimap.player = player
	minimap.targets = targets
	add_child(minimap)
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
	for f: Dictionary in feed:
		f["left"] -= delta
	feed = feed.filter(func(f: Dictionary) -> bool: return f["left"] > 0.0)
	for h: Dictionary in hits_from:
		h["left"] -= delta
	hits_from = hits_from.filter(func(h: Dictionary) -> bool: return h["left"] > 0.0)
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
	queue_redraw()
	_veil.queue_redraw()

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
	if not fallen.is_empty():
		pass   # no crosshair without hands
	elif weapons.scoped():
		_scope(c)
	elif not weapons.is_gun():
		_dot(c, 2.6 * u, Color(0, 0, 0, 0.5))
		_dot(c, 1.7 * u, Color.WHITE)
	elif weapons.aim > 0.6:
		_dot(c, 2.4 * u, Color("ff5a2a"))
	else:
		var pixels: float = size.y * 0.5 / tan(deg_to_rad(weapons.camera.fov * 0.5))
		var gap: float = maxf(4.0, tan(deg_to_rad(weapons.spread_now())) * pixels)
		var alpha: float = 1.0 - weapons.aim * 1.4
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * gap, c + d * (gap + 9.0 * u), Color(0, 0, 0, 0.55 * alpha), 4.0 * u)
			draw_line(c + d * gap, c + d * (gap + 9.0 * u), Color(1, 1, 1, alpha), 2.0 * u)
	if _hit > 0.0 and fallen.is_empty():
		var hc: Color = Color("ff6a3a") if _hit_down else Color.WHITE
		hc.a = _hit
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * 7.0 * u, c + d * 15.0 * u, hc, 2.6 * u)
	if fallen.is_empty():
		_state(u)
	else:
		_farewell(u)
	draw_string(_text, Vector2(20 * u, size.y - 20 * u), _speed(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.5 * u), Color(INK, 0.8))
	_scores(u)
	_kills(u)
	_directions(c, u)
	if _word_left > 0.0:
		var wide: float = _text.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u)).x
		draw_string(_text, c + Vector2(-wide * 0.5, 62 * u), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * u), Color(INK, minf(1.0, _word_left * 2.5)))
	if not offer.is_empty():
		var fs: int = int(17 * u)
		var w2: float = _text.get_string_size(offer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_rect(Rect2(c + Vector2(-w2 * 0.5 - 12 * u, 84 * u), Vector2(w2 + 24 * u, 30 * u)), Color(0.03, 0.06, 0.07, 0.72))
		draw_string(_text, c + Vector2(-w2 * 0.5, 105 * u), offer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)

func _dot(at: Vector2, r: float, colour: Color) -> void:
	draw_texture_rect(_icons["dot"], Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, colour)

## When the laptop is too slow the picture gets smaller by itself. The number says so.
func _speed() -> String:
	var part: int = roundi(get_viewport().scaling_3d_scale * 100.0)
	return "%d FPS" % fps if part >= 100 else "%d FPS   picture %d%%" % [fps, part]

func _draw_veil() -> void:
	if red > 0.0:
		_veil.draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.02, 0.01, 0.30 * red))
	if white > 0.0:
		_veil.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.99, 0.96, clampf(white * 1.1, 0.0, 1.0)))

## After going down: who did it and with what, all damage of this life, and the wait.
func _farewell(u: float) -> void:
	var lines: Array = (fallen["taken"] as Array).slice(0, 4)
	var wide: float = 430.0 * u
	var tall: float = (64.0 + 30.0 + lines.size() * 21.0 + 54.0) * u
	var x: float = (size.x - wide) * 0.5
	var y: float = size.y - tall - 34.0 * u
	var by: int = fallen["by"]
	var own: bool = by < 0 or score.people[by]["me"]
	var gun: String = fallen["with"]
	draw_rect(Rect2(x, y, wide, tall), Color(0.03, 0.06, 0.07, 0.80))
	draw_rect(Rect2(x, y, wide, 3 * u), TEAM["reef" if own else score.people[by]["team"]])
	# The killer on the left, the weapon as a black silhouette on a light plate on the right.
	draw_string(_text, Vector2(x + 16 * u, y + 22 * u), "Brought down by", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * u), Color(INK, 0.7))
	draw_string(_title, Vector2(x + 16 * u, y + 52 * u), "YOUR OWN " + (Items.weapon(gun)["name"] as String).to_upper() if own else (score.people[by]["name"] as String).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(32 * u), INK if own else TEAM[score.people[by]["team"]])
	var t: Texture2D = _icons[gun]
	var high: float = minf(26.0 * u, 92.0 * u * t.get_height() / t.get_width())
	var long: float = high * t.get_width() / t.get_height()
	var chip: float = long + 20 * u + (32 * u if fallen["head"] else 0.0)
	var left: float = x + wide - 16 * u - chip
	draw_rect(Rect2(left, y + 13 * u, chip, 34 * u), Color(0.90, 0.87, 0.79, 0.95))
	var black: Color = Color(0.03, 0.035, 0.04)
	draw_texture_rect(t, Rect2(left + 10 * u, y + 30 * u - high * 0.5, long, high), false, black)
	if fallen["head"]:
		_icon("head", Vector2(left + long + 14 * u, y + 17 * u), 26 * u, black)
	_right(_text, Vector2(x + wide - 16 * u, y + 60 * u), Items.weapon(gun)["name"] + (", headshot" if fallen["head"] else ""), int(11.5 * u), Color(INK, 0.75))
	# Everything that hurt in this life.
	y += 70 * u
	var fs: int = int(13 * u)
	draw_string(_text, Vector2(x + 16 * u, y + 14 * u), "Damage taken", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * u), Color(INK, 0.7))
	var all: float = 0.0
	for l: Dictionary in fallen["taken"]:
		all += l["amount"]
	_right(_text, Vector2(x + wide - 16 * u, y + 14 * u), str(roundi(all)), int(12 * u), Color(INK, 0.7))
	for l: Dictionary in lines:
		y += 21 * u
		var mine: bool = l["by"] < 0 or score.people[l["by"]]["me"]
		draw_string(_text, Vector2(x + 16 * u, y + 15 * u), "You" if mine else score.people[l["by"]]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEAM["reef" if mine else score.people[l["by"]]["team"]])
		draw_string(_text, Vector2(x + 160 * u, y + 15 * u), Items.weapon(l["with"])["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		_right(_text, Vector2(x + wide - 78 * u, y + 15 * u), "%d hit%s" % [l["hits"], "" if l["hits"] == 1 else "s"], fs, Color(INK, 0.75))
		_right(_text, Vector2(x + wide - 16 * u, y + 15 * u), str(roundi(l["amount"])), fs, YELLOW)
	# The wait, and the way to other weapons.
	y += 30 * u
	draw_rect(Rect2(x + 16 * u, y, wide - 32 * u, 1.5 * u), Color(INK, 0.16))
	draw_rect(Rect2(x + 16 * u, y, (wide - 32 * u) * clampf(1.0 - away / 5.0, 0.0, 1.0), 1.5 * u), YELLOW)
	draw_string(_title, Vector2(x + 16 * u, y + 34 * u), "BACK IN %d" % ceili(away), HORIZONTAL_ALIGNMENT_LEFT, -1, int(27 * u), YELLOW)
	var tip: String = "Change weapons"
	var w: float = _text.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var key: String = Controls.label("inventory")
	var kw: float = maxf(24 * u, _text.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14 * u)
	_right(_text, Vector2(x + wide - 16 * u, y + 30 * u), tip, fs, INK)
	draw_rect(Rect2(x + wide - 24 * u - w - kw, y + 13 * u, kw, 24 * u), Color(0.90, 0.87, 0.79, 0.95))
	_middle(_text, Vector2(x + wide - 24 * u - w - kw * 0.5, y + 30 * u), key, fs, black)

## A silhouette of this height, tinted. Returns how wide it is.
func _icon(id: String, at: Vector2, high: float, colour: Color) -> float:
	var t: Texture2D = _icons[id]
	var wide: float = high * t.get_width() / t.get_height()
	draw_texture_rect(t, Rect2(at, Vector2(wide, high)), false, colour)
	return wide

## Terrorists on the left, Counter Terrorists on the right, the target between them and the time below.
func _scores(u: float) -> void:
	var c: float = size.x * 0.5
	var top: float = 14.0 * u
	for i: int in 2:
		var team: String = ["ember", "reef"][i]
		var x: float = c + (-118.0 if i == 0 else 44.0) * u
		draw_rect(Rect2(x, top, 74 * u, 36 * u), PLATE)
		draw_rect(Rect2(x, top + 33 * u, 74 * u, 3 * u), TEAM[team])
		_middle(_title, Vector2(x + 37 * u, top + 28 * u), "%03d" % score.totals[team], int(29 * u), TEAM[team])
	draw_rect(Rect2(c - 42 * u, top, 84 * u, 36 * u), Color(0.03, 0.06, 0.07, 0.86))
	if score.target > 0:
		_middle(_title, Vector2(c, top + 28 * u), str(score.target), int(29 * u), YELLOW)
	else:
		_middle(_title, Vector2(c, top + 25 * u), "TRAINING", int(21 * u), YELLOW)
	draw_rect(Rect2(c - 42 * u, top + 38 * u, 84 * u, 23 * u), PLATE)
	_middle(_text, Vector2(c, top + 55 * u), score.clock(), int(16 * u), INK)

## Who, with what, whom. The silhouettes are black on a light plate; the player's own lines have a frame.
func _kills(u: float) -> void:
	var fs: int = int(12.5 * u)
	for i: int in feed.size():
		var f: Dictionary = feed[i]
		var a: float = minf(1.0, f["left"] * 1.6)
		var y: float = (18.0 + i * 25.0) * u
		var victim: Dictionary = score.people[f["victim"]]
		var killer: Dictionary = score.people[f["by"]] if f["by"] >= 0 else {}
		var icon_high: float = 13.0 * u
		var t: Texture2D = _icons[f["with"]]
		var plate: float = minf(icon_high * t.get_width() / t.get_height(), 46.0 * u)
		var gun_high: float = plate * t.get_height() / t.get_width()
		var chip: float = plate + 14.0 * u + (19.0 * u if f["head"] else 0.0)
		var right: float = size.x - 20.0 * u
		var last: float = _text.get_string_size(victim["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var first: float = _text.get_string_size(killer["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0 * u if not killer.is_empty() else 0.0
		var whole: Rect2 = Rect2(right - last - chip - first - 24.0 * u, y, last + chip + first + 24.0 * u, 21.0 * u)
		draw_rect(whole, Color(0.03, 0.06, 0.07, 0.66 * a))
		if (not killer.is_empty() and killer["me"]) or victim["me"]:
			draw_rect(whole, Color(YELLOW, 0.9 * a), false, 1.4 * u)
		var x: float = whole.position.x + 8.0 * u
		if not killer.is_empty():
			draw_string(_text, Vector2(x, y + 15 * u), killer["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(TEAM[killer["team"]], a))
			x += first
		draw_rect(Rect2(x, y + 2 * u, chip, 17 * u), Color(0.90, 0.87, 0.79, 0.94 * a))
		var black: Color = Color(0.03, 0.035, 0.04, a)
		draw_texture_rect(t, Rect2(x + 7 * u, y + 10.5 * u - gun_high * 0.5, plate, gun_high), false, black)
		if f["head"]:
			_icon("head", Vector2(x + plate + 10 * u, y + 3 * u), 15.0 * u, black)
		x += chip + 8.0 * u
		draw_string(_text, Vector2(x, y + 15 * u), victim["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(TEAM[victim["team"]], a))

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

## Health, helmet, ammunition and the name of the weapon in one plate.
func _state(u: float) -> void:
	var id: String = weapons.current
	var box: Rect2 = Rect2(size.x - 372 * u, size.y - 98 * u, 352 * u, 78 * u)
	draw_rect(box, PLATE)
	var hurt: Color = INK if health > 30.0 else Color("ff6a3a")
	var x: float = box.position.x
	var y: float = box.position.y
	_icon("helmet_on" if helmet else "helmet_off", Vector2(x + 14 * u, y + 16 * u), 31 * u, Color(INK, 0.95) if helmet else Color(INK, 0.45))
	_right(_title, Vector2(x + 116 * u, y + 51 * u), str(ceili(health)), int(46 * u), hurt)
	draw_rect(Rect2(x + 14 * u, y + 61 * u, 102 * u, 5 * u), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(x + 14 * u, y + 61 * u, 102 * u * health / 100.0, 5 * u), Color("2fb5a8") if health > 30.0 else Color("ff6a3a"))
	draw_rect(Rect2(x + 130 * u, y + 12 * u, 1.5 * u, 54 * u), Color(INK, 0.18))
	x += 144 * u
	if weapons.is_gun():
		var left: int = weapons.ammo[id]
		var spare: int = weapons.reserve[id]
		var shown: String = str(left)
		draw_string(_title, Vector2(x, y + 53 * u), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), YELLOW if left <= int(weapons.data["magazine"]) * 0.25 else INK)
		var wide: float = _title.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u)).x
		draw_string(_title, Vector2(x + wide + 6 * u, y + 53 * u), "/ %d" % spare, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * u), YELLOW if spare == 0 else Color(INK, 0.75))
	elif weapons.HANDLING[id]["kind"] == "throw":
		draw_string(_title, Vector2(x, y + 53 * u), str(int(weapons.ammo[id])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), INK)
	var end: float = box.end.x - 14 * u
	var t: Texture2D = _icons[id]
	var high: float = minf(24.0 * u, 74.0 * u * t.get_height() / t.get_width())
	draw_texture_rect(t, Rect2(end - high * t.get_width() / t.get_height(), y + 22 * u - high * 0.5, high * t.get_width() / t.get_height(), high), false, Color(INK, 0.9))
	var name_size: int = int(23 * u)
	_right(_title, Vector2(end, y + 55 * u), (weapons.data["name"] as String).to_upper(), name_size, INK)
	var state: String = weapons.data["class"]
	if weapons.reloading > 0.0:
		state = "Reloading"
	elif weapons.is_gun() and weapons.ammo[id] <= 0 and weapons.reserve[id] <= 0:
		state = "No rounds left"
	_right(_text, Vector2(end, y + 70 * u), state, int(12 * u), Color(INK, 0.7))
	if weapons.reloading > 0.0:
		draw_rect(Rect2(box.position.x, box.end.y - 3 * u, box.size.x * weapons.reload_progress(), 3 * u), YELLOW)
	# A dark strip keeps the list readable in front of a bright sky.
	var rows: float = weapons.carried.size() * 21.0
	draw_rect(Rect2(size.x - 160 * u, size.y - (108.0 + rows) * u, 140 * u, (rows + 4.0) * u), Color(0.03, 0.06, 0.07, 0.45))
	for i: int in weapons.carried.size():
		var item: String = weapons.carried[i]
		var label: String = "%s  %s" % [Controls.label("slot%d" % (i + 1)), Items.weapon(item)["name"] if not item.is_empty() else "Empty"]
		_right(_text, Vector2(size.x - 24 * u, size.y - (112 + (weapons.carried.size() - 1 - i) * 21) * u), label, int(13 * u), YELLOW if item == id else Color(INK, 0.7 if weapons.has(item) else 0.28))

## Friends carry their name above the head, as long as nothing is in between.
func _names(u: float) -> void:
	var cam: Camera3D = weapons.camera
	for i: int in targets.size():
		var t: PracticeTarget = targets[i]
		if t.team != weapons.team or t.down >= 0.0:
			continue
		var top: Vector3 = t.global_position + Vector3.UP * 2.02
		var far: float = top.distance_to(cam.global_position)
		if far > 45.0 or cam.is_position_behind(top):
			continue
		if (_count + i) % 8 == 0 or not _seen.has(t):
			_seen[t] = t.get_world_3d().direct_space_state.intersect_ray(Ray.make(cam.global_position, top - Vector3.UP * 0.4)).is_empty() and effects.smoke_between(cam.global_position, top) < 0.5
		if not _seen[t]:
			continue
		var at: Vector2 = cam.unproject_position(top)
		if not Rect2(Vector2.ZERO, size).grow(20).has_point(at):
			continue
		var fs: int = int(13 * u)
		var wide: float = _text.get_string_size(t.nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_text, at + Vector2(-wide * 0.5, 1), t.nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7))
		draw_string(_text, at + Vector2(-wide * 0.5, 0), t.nickname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("5fe0d3"))
		draw_set_transform(at + Vector2(0, 8) * u, PI * 0.5)
		draw_texture_rect(_icons["arrow"], Rect2(-5 * u, -5 * u, 10 * u, 10 * u), false, Color("5fe0d3"))
		draw_set_transform(Vector2.ZERO)

func _scope(c: Vector2) -> void:
	var r: float = minf(size.x, size.y) * 0.45
	var points: PackedVector2Array = []
	var inner: int = 72
	for i: int in inner + 1:
		points.append(c + Vector2.from_angle(TAU * i / inner) * r)
	for i: int in inner:
		var a: Vector2 = (points[i] - c).normalized() * size.length()
		var b: Vector2 = (points[i + 1] - c).normalized() * size.length()
		draw_colored_polygon(PackedVector2Array([points[i], c + a, c + b, points[i + 1]]), Color(0.01, 0.015, 0.02))
	draw_arc(c, r, 0, TAU, 96, Color(0, 0, 0), 5.0, true)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0, 0, 0, 0.9), 1.5)
	draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0, 0, 0, 0.9), 1.5)
	draw_circle(c, 2.0, Color("ff5a2a"))

func _right(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(w, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)

func _middle(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	draw_string(font, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
