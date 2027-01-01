class_name MindPlate
extends RefCounted
## For whoever looks through the eyes of a fighter in training: who he is, what he means to do, what he knows of the others, and where
## on the picture he believes they are. Red: he sees him. Yellow: he only remembers, was told, or has heard something.

const SEES: Color = Color("ff5a4a")
const BELIEVES: Color = Color("f2c14a")
const GOES: Color = Color("7fe0ff")

static func draw(hud: Hud, b: Bot, u: float) -> void:
	var t: PracticeTarget = b.body
	var camera: Camera3D = hud.weapons.camera
	var facts: Array[Array] = b.knowledge()
	if t.down < 0.0:
		_marks(hud, camera, b, facts, u)
	var wide: float = 318.0 * u
	var x: float = hud.size.x - wide - 20.0 * u
	var y: float = 190.0 * u
	var rows: int = mini(facts.size(), 5)
	hud.draw_rect(Rect2(x, y, wide, (102 + maxi(rows, 1) * 20) * u), Color(0.03, 0.06, 0.07, 0.78))
	hud.draw_rect(Rect2(x, y, wide, 3 * u), Hud.TEAM[t.team])
	var at: float = y + 30 * u
	hud.draw_string(hud._title, Vector2(x + 14 * u, at), t.nickname.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * u), Hud.INK)
	var line: String = "%s   %s%s   %.0f HP" % [b.squad.level.capitalize(), Items.weapon(t.weapon_id)["name"], "  %d / %d" % [b.rounds, b.spare] if b.has_gun() else "", maxf(0.0, t.health)]
	hud.draw_string(hud._text, Vector2(x + 14 * u, at + 19 * u), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.5 * u), Color(Hud.INK, 0.75))
	hud.draw_string(hud._text, Vector2(x + 14 * u, at + 42 * u), b.plan_words(), HORIZONTAL_ALIGNMENT_LEFT, wide - 20 * u, int(14.5 * u), Hud.YELLOW)
	at += 65 * u
	if rows == 0:
		hud.draw_string(hud._text, Vector2(x + 14 * u, at), "Knows of nobody", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * u), Color(Hud.INK, 0.7))
	for i: int in rows:
		var ink: Color = SEES if facts[i][3] else BELIEVES
		hud.draw_rect(Rect2(x + 14 * u, at - 9 * u, 34 * u * float(facts[i][1]), 8 * u), ink)
		hud.draw_rect(Rect2(x + 14 * u, at - 9 * u, 34 * u, 8 * u), Color(ink, 0.5), false, 1.0)
		hud.draw_string(hud._text, Vector2(x + 56 * u, at), facts[i][0], HORIZONTAL_ALIGNMENT_LEFT, wide - 62 * u, int(13 * u), Hud.INK)
		at += 20 * u

## In a real mode only his name and what he has, no plans and no marks.
static func draw_name(hud: Hud, b: Bot, u: float) -> void:
	var t: PracticeTarget = b.body
	var line: String = "%s   %s   %.0f HP" % [t.nickname, Items.weapon(t.weapon_id)["name"], maxf(0.0, t.health)]
	hud._outlined(line, Vector2(hud.size.x * 0.5, hud.size.y - 54.0 * u), int(17 * u), Color.WHITE)

static func _marks(hud: Hud, camera: Camera3D, b: Bot, facts: Array[Array], u: float) -> void:
	var last: Vector3 = b.body.global_position
	for p: Vector3 in b.way_ahead():
		for k: int in ceili(last.distance_to(p)):
			_dot(hud, camera, last.move_toward(p, k) + Vector3.UP * 0.05, 2.2 * u, Color(GOES, 0.75))
		last = p
	for f: Array in facts:
		var at: Vector3 = (f[2] as Vector3) + Vector3.UP * 1.1
		if camera.is_position_behind(at):
			continue
		var on: Vector2 = camera.unproject_position(at)
		var r: float = 11.0 * u
		var ink: Color = Color(SEES if f[3] else BELIEVES, 0.35 + 0.6 * float(f[1]))
		var corners: PackedVector2Array = [on + Vector2(0, -r), on + Vector2(r, 0), on + Vector2(0, r), on + Vector2(-r, 0), on + Vector2(0, -r)]
		hud.draw_polyline(corners, Color(0, 0, 0, 0.6 * ink.a), 4.5 * u)
		hud.draw_polyline(corners, ink, 2.2 * u)

static func _dot(hud: Hud, camera: Camera3D, at: Vector3, r: float, ink: Color) -> void:
	if not camera.is_position_behind(at):
		hud.draw_circle(camera.unproject_position(at), r, ink)
