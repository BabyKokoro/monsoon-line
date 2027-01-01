class_name HudPlates
extends Control
## The parts of the screen that stand still: score, clock, feed, health and ammunition, and the words after going down.
## Building all this text costs time, so it is drawn again only when something in it changes, and six times a second for the slow fades.

var hud: Hud
var _title: Font = load("res://ui/fonts/saira-extra-condensed-latin-800-normal.woff2")
var _text: Font = load("res://ui/fonts/saira-latin-600-normal.woff2")
var _was: Array = []
var _wait: int = 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	var w: Weapons = hud.weapons
	if w == null or not is_visible_in_tree():
		return
	_wait -= 1
	var now: Array = [w.current, w.ammo[w.current], w.reserve[w.current], w.carried.size(), ceili(hud.health), hud.helmet, hud.feed.size(), hud.offer, hud.fps, hud.fallen.is_empty(), hud.host == null, ceili(hud.away), w.reloading > 0.0, w.plant_progress() > 0.0, int(hud.score.seconds), size]
	var moving: bool = w.reloading > 0.0 or w.plant_progress() > 0.0 or not hud.fallen.is_empty() or (not hud.feed.is_empty() and float(hud.feed[-1]["left"]) < 0.7)
	if now != _was or _wait <= 0 or (moving and _wait < 8):
		_was = now
		_wait = 10
		queue_redraw()

func _draw() -> void:
	if hud.weapons == null:
		return
	var c: Vector2 = size * 0.5
	var u: float = hud._unit()
	if hud.host:
		pass   # the plate beside the picture says how he is
	elif hud.fallen.is_empty():
		_state(u)
	else:
		_farewell(u)
	draw_string(_text, Vector2(20 * u, size.y - 20 * u), _speed(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.5 * u), Color(Hud.INK, 0.8))
	_scores(u)
	_kills(u)
	if not hud.offer.is_empty():
		var fs: int = int(17 * u)
		var w2: float = _text.get_string_size(hud.offer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_rect(Rect2(c + Vector2(-w2 * 0.5 - 12 * u, 84 * u), Vector2(w2 + 24 * u, 30 * u)), Color(0.03, 0.06, 0.07, 0.72))
		draw_string(_text, c + Vector2(-w2 * 0.5, 105 * u), hud.offer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Hud.INK)

## After going down: who did it and with what, all damage of this life, and the wait.
func _farewell(u: float) -> void:
	var lines: Array = (hud.fallen["taken"] as Array).slice(0, 4)
	var wide: float = 430.0 * u
	var tall: float = (64.0 + 30.0 + lines.size() * 21.0 + 54.0) * u
	var x: float = (size.x - wide) * 0.5
	var y: float = size.y - tall - 34.0 * u
	var by: int = hud.fallen["by"]
	var own: bool = by < 0 or hud.score.people[by]["me"]
	var gun: String = hud.fallen["with"]
	draw_rect(Rect2(x, y, wide, tall), Color(0.03, 0.06, 0.07, 0.80))
	draw_rect(Rect2(x, y, wide, 3 * u), Hud.TEAM[hud.weapons.team if own else hud.score.people[by]["team"]])
	# The killer on the left, the weapon as a black silhouette on a light plate on the right.
	draw_string(_text, Vector2(x + 16 * u, y + 22 * u), "Brought down by", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * u), Color(Hud.INK, 0.7))
	draw_string(_title, Vector2(x + 16 * u, y + 52 * u), "YOUR OWN " + (Items.weapon(gun)["name"] as String).to_upper() if own else (hud.score.people[by]["name"] as String).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(32 * u), Hud.INK if own else Hud.TEAM[hud.score.people[by]["team"]])
	var t: Texture2D = hud._icons[gun]
	var high: float = minf(26.0 * u, 92.0 * u * t.get_height() / t.get_width())
	var long: float = high * t.get_width() / t.get_height()
	var chip: float = long + 20 * u + (32 * u if hud.fallen["head"] else 0.0)
	var left: float = x + wide - 16 * u - chip
	draw_rect(Rect2(left, y + 13 * u, chip, 34 * u), Color(0.90, 0.87, 0.79, 0.95))
	var black: Color = Color(0.03, 0.035, 0.04)
	draw_texture_rect(t, Rect2(left + 10 * u, y + 30 * u - high * 0.5, long, high), false, black)
	if hud.fallen["head"]:
		_icon("head", Vector2(left + long + 14 * u, y + 17 * u), 26 * u, black)
	_right(_text, Vector2(x + wide - 16 * u, y + 60 * u), Items.weapon(gun)["name"] + (", headshot" if hud.fallen["head"] else ""), int(11.5 * u), Color(Hud.INK, 0.75))
	# Everything that hurt in this life.
	y += 70 * u
	var fs: int = int(13 * u)
	draw_string(_text, Vector2(x + 16 * u, y + 14 * u), "Damage taken", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * u), Color(Hud.INK, 0.7))
	var all: float = 0.0
	for l: Dictionary in hud.fallen["taken"]:
		all += l["amount"]
	_right(_text, Vector2(x + wide - 16 * u, y + 14 * u), str(roundi(all)), int(12 * u), Color(Hud.INK, 0.7))
	for l: Dictionary in lines:
		y += 21 * u
		var mine: bool = l["by"] < 0 or hud.score.people[l["by"]]["me"]
		draw_string(_text, Vector2(x + 16 * u, y + 15 * u), "You" if mine else hud.score.people[l["by"]]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Hud.TEAM[hud.weapons.team if mine else hud.score.people[l["by"]]["team"]])
		draw_string(_text, Vector2(x + 160 * u, y + 15 * u), Items.weapon(l["with"])["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Hud.INK)
		_right(_text, Vector2(x + wide - 78 * u, y + 15 * u), "%d hit%s" % [l["hits"], "" if l["hits"] == 1 else "s"], fs, Color(Hud.INK, 0.75))
		_right(_text, Vector2(x + wide - 16 * u, y + 15 * u), str(roundi(l["amount"])), fs, Hud.YELLOW)
	# The wait, and the way to other hud.weapons.
	y += 30 * u
	draw_rect(Rect2(x + 16 * u, y, wide - 32 * u, 1.5 * u), Color(Hud.INK, 0.16))
	draw_rect(Rect2(x + 16 * u, y, (wide - 32 * u) * clampf(1.0 - hud.away / 5.0, 0.0, 1.0), 1.5 * u), Hud.YELLOW)
	draw_string(_title, Vector2(x + 16 * u, y + 34 * u), "BACK IN %d" % ceili(hud.away), HORIZONTAL_ALIGNMENT_LEFT, -1, int(27 * u), Hud.YELLOW)
	var tip: String = "Change weapons"
	var w: float = _text.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var key: String = Controls.label("inventory")
	var kw: float = maxf(24 * u, _text.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14 * u)
	_right(_text, Vector2(x + wide - 16 * u, y + 30 * u), tip, fs, Hud.INK)
	draw_rect(Rect2(x + wide - 24 * u - w - kw, y + 13 * u, kw, 24 * u), Color(0.90, 0.87, 0.79, 0.95))
	_middle(_text, Vector2(x + wide - 24 * u - w - kw * 0.5, y + 30 * u), key, fs, black)

## A silhouette of this height, tinted. Returns how wide it is.
func _icon(id: String, at: Vector2, high: float, colour: Color) -> float:
	var t: Texture2D = hud._icons[id]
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
		draw_rect(Rect2(x, top, 74 * u, 36 * u), Hud.PLATE)
		draw_rect(Rect2(x, top + 33 * u, 74 * u, 3 * u), Hud.TEAM[team])
		_middle(_title, Vector2(x + 37 * u, top + 28 * u), "%03d" % hud.score.totals[team], int(29 * u), Hud.TEAM[team])
	draw_rect(Rect2(c - 42 * u, top, 84 * u, 36 * u), Color(0.03, 0.06, 0.07, 0.86))
	if hud.score.target > 0:
		_middle(_title, Vector2(c, top + 28 * u), str(hud.score.target), int(29 * u), Hud.YELLOW)
	else:
		_middle(_title, Vector2(c, top + 25 * u), hud.mode, int(21 * u), Hud.YELLOW)
	draw_rect(Rect2(c - 42 * u, top + 38 * u, 84 * u, 23 * u), Hud.PLATE)
	_middle(_text, Vector2(c, top + 55 * u), hud.score.clock(), int(16 * u), Hud.INK)

## Who, with what, whom. The silhouettes are black on a light plate; the player's own lines have a frame.
func _kills(u: float) -> void:
	var fs: int = int(12.5 * u)
	for i: int in hud.feed.size():
		var f: Dictionary = hud.feed[i]
		var a: float = minf(1.0, f["left"] * 1.6)
		var y: float = (18.0 + i * 25.0) * u
		var victim: Dictionary = hud.score.people[f["victim"]]
		var killer: Dictionary = hud.score.people[f["by"]] if f["by"] >= 0 else {}
		var icon_high: float = 13.0 * u
		var t: Texture2D = hud._icons[f["with"]]
		var plate: float = minf(icon_high * t.get_width() / t.get_height(), 46.0 * u)
		var gun_high: float = plate * t.get_height() / t.get_width()
		var chip: float = plate + 14.0 * u + (19.0 * u if f["head"] else 0.0)
		var right: float = size.x - 20.0 * u
		var last: float = _text.get_string_size(victim["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var first: float = _text.get_string_size(killer["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0 * u if not killer.is_empty() else 0.0
		var whole: Rect2 = Rect2(right - last - chip - first - 24.0 * u, y, last + chip + first + 24.0 * u, 21.0 * u)
		draw_rect(whole, Color(0.03, 0.06, 0.07, 0.66 * a))
		if (not killer.is_empty() and killer["me"]) or victim["me"]:
			draw_rect(whole, Color(Hud.YELLOW, 0.9 * a), false, 1.4 * u)
		var x: float = whole.position.x + 8.0 * u
		if not killer.is_empty():
			draw_string(_text, Vector2(x, y + 15 * u), killer["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Hud.TEAM[killer["team"]], a))
			x += first
		draw_rect(Rect2(x, y + 2 * u, chip, 17 * u), Color(0.90, 0.87, 0.79, 0.94 * a))
		var black: Color = Color(0.03, 0.035, 0.04, a)
		draw_texture_rect(t, Rect2(x + 7 * u, y + 10.5 * u - gun_high * 0.5, plate, gun_high), false, black)
		if f["head"]:
			_icon("head", Vector2(x + plate + 10 * u, y + 3 * u), 15.0 * u, black)
		x += chip + 8.0 * u
		draw_string(_text, Vector2(x, y + 15 * u), victim["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Hud.TEAM[victim["team"]], a))

## Health, hud.helmet, ammunition and the name of the weapon in one plate.
func _state(u: float) -> void:
	var id: String = hud.weapons.current
	var box: Rect2 = Rect2(size.x - 372 * u, size.y - 98 * u, 352 * u, 78 * u)
	draw_rect(box, Hud.PLATE)
	var hurt: Color = Hud.INK if hud.health > 30.0 else Color("ff6a3a")
	var x: float = box.position.x
	var y: float = box.position.y
	_icon("helmet_on" if hud.helmet else "helmet_off", Vector2(x + 14 * u, y + 16 * u), 31 * u, Color(Hud.INK, 0.95) if hud.helmet else Color(Hud.INK, 0.45))
	_right(_title, Vector2(x + 116 * u, y + 51 * u), str(ceili(hud.health)), int(46 * u), hurt)
	draw_rect(Rect2(x + 14 * u, y + 61 * u, 102 * u, 5 * u), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(x + 14 * u, y + 61 * u, 102 * u * hud.health / 100.0, 5 * u), Color("2fb5a8") if hud.health > 30.0 else Color("ff6a3a"))
	draw_rect(Rect2(x + 130 * u, y + 12 * u, 1.5 * u, 54 * u), Color(Hud.INK, 0.18))
	x += 144 * u
	if hud.weapons.is_gun():
		var left: int = hud.weapons.ammo[id]
		var spare: int = hud.weapons.reserve[id]
		var shown: String = str(left)
		draw_string(_title, Vector2(x, y + 53 * u), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), Hud.YELLOW if left <= int(hud.weapons.data["magazine"]) * 0.25 else Hud.INK)
		var wide: float = _title.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u)).x
		draw_string(_title, Vector2(x + wide + 6 * u, y + 53 * u), "/ %d" % spare, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * u), Hud.YELLOW if spare == 0 else Color(Hud.INK, 0.75))
	elif hud.weapons.HANDLING[id]["kind"] == "throw":
		draw_string(_title, Vector2(x, y + 53 * u), str(int(hud.weapons.ammo[id])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), Hud.INK)
	var end: float = box.end.x - 14 * u
	var t: Texture2D = hud._icons[id]
	var high: float = minf(24.0 * u, 74.0 * u * t.get_height() / t.get_width())
	draw_texture_rect(t, Rect2(end - high * t.get_width() / t.get_height(), y + 22 * u - high * 0.5, high * t.get_width() / t.get_height(), high), false, Color(Hud.INK, 0.9))
	var name_size: int = int(23 * u)
	_right(_title, Vector2(end, y + 55 * u), (hud.weapons.data["name"] as String).to_upper(), name_size, Hud.INK)
	var state: String = hud.weapons.data["class"]
	if hud.weapons.reloading > 0.0:
		state = "Reloading"
	elif hud.weapons.plant_progress() > 0.0:
		state = "Setting the charge"
	elif hud.weapons.is_gun() and hud.weapons.ammo[id] <= 0 and hud.weapons.reserve[id] <= 0:
		state = "No rounds left"
	_right(_text, Vector2(end, y + 70 * u), state, int(12 * u), Color(Hud.INK, 0.7))
	if hud.weapons.reloading > 0.0:
		draw_rect(Rect2(box.position.x, box.end.y - 3 * u, box.size.x * hud.weapons.reload_progress(), 3 * u), Hud.YELLOW)
	elif hud.weapons.plant_progress() > 0.0:
		draw_rect(Rect2(box.position.x, box.end.y - 3 * u, box.size.x * hud.weapons.plant_progress(), 3 * u), Hud.YELLOW)
	# A dark strip keeps the list readable in front of a bright sky.
	var rows: float = hud.weapons.carried.size() * 21.0
	draw_rect(Rect2(size.x - 160 * u, size.y - (108.0 + rows) * u, 140 * u, (rows + 4.0) * u), Color(0.03, 0.06, 0.07, 0.45))
	for i: int in hud.weapons.carried.size():
		var item: String = hud.weapons.carried[i]
		var label: String = "%s  %s" % [Controls.label("slot%d" % (i + 1)), Items.weapon(item)["name"] if not item.is_empty() else "Empty"]
		_right(_text, Vector2(size.x - 24 * u, size.y - (112 + (hud.weapons.carried.size() - 1 - i) * 21) * u), label, int(13 * u), Hud.YELLOW if item == id else Color(Hud.INK, 0.7 if hud.weapons.has(item) else 0.28))

func _right(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(w, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)

func _middle(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	draw_string(font, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
## When the laptop is too slow the picture gets smaller by itself. The number says so.
func _speed() -> String:
	var part: int = roundi(get_viewport().scaling_3d_scale * 100.0)
	var line: String = "%d FPS" % hud.fps
	if not Trial.on():
		return line
	if hud.work.x > 0.0:
		line += "   CPU %d" % roundi(hud.work.x) + ("  GPU %d ms" % roundi(hud.work.y) if hud.work.y >= 0.0 else " ms")
	return line if part >= 100 else line + "   picture %d%%" % part
