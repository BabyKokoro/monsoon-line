class_name Radio
extends RefCounted
## Who says what over the radio, and when. Only the own team is heard; the other side calls for help as well, and is helped.

const REST: Dictionary = {"kill": 2.6, "reload": 8.0, "help": 11.0, "grenade": 0.4, "flash": 0.4, "smoke": 0.4, "decoy": 0.4, "coming": 6.0, "go": 1.0}   # seconds until a team says the same kind of thing again
const THROWN: Dictionary = {"squall": "grenade", "whiteout": "flash", "fogbank": "smoke", "parrot": "decoy"}
const PRESSED: float = 42.0      # health below which somebody calls for help
const ALONE: float = 6.0         # with a mate closer than this nobody calls

var scene: Practice
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var calls: int = 0               # for help, of both sides
var _last: Dictionary = {}       # team and kind -> when
var _answers: Array[Dictionary] = []
var _clock: float = 0.0

func _init(practice: Practice) -> void:
	scene = practice
	rng.seed = randi()

func tick(delta: float) -> void:
	_clock += delta
	while not _answers.is_empty() and _answers[0]["when"] <= _clock:
		var a: Dictionary = _answers.pop_front()
		if scene.squad.alive(a["who"]):
			say(a["who"], "coming")

func _voice(who: int) -> String:
	var body: PracticeTarget = scene.squad.body_of(who)
	return People.ALL[body.character if body else People.mine]["voice"]

## kind: what is said. place: a zone of the map, for calls. Returns whether it was said at all (by the other side: nobody hears it).
func say(who: int, kind: String, place: String = "", chance: float = 1.0) -> bool:
	var team: String = scene.squad.team_of(who)
	var key: String = team + kind
	if _clock - float(_last.get(key, -99.0)) < float(REST[kind]) or rng.randf() > chance:
		return false
	_last[key] = _clock
	if team != scene.weapons.team:
		return true
	var line: String = kind if place.is_empty() else "%s_%s" % [kind, place.to_lower().replace(" ", "_")]
	var texts: Array = scene.voices.book["radio"][line]
	var which: int = rng.randi() % texts.size()
	if scene.voices.over_radio(_voice(who), line, which, kind not in ["kill", "reload"]):
		scene.hud.add_radio(scene.score.people[who]["name"], texts[which])
	return true

func threw(who: int, id: String) -> void:
	say(who, THROWN[id])

## Somebody was hit and has little left. by: who did it.
func hurt(who: int, left: float, by: int) -> void:
	if left <= 0.0 or left > PRESSED or by < 0 or not scene.squad.awake:
		return
	var at: Vector3 = scene.squad.feet(who)
	var team: String = scene.squad.team_of(who)
	for t: PracticeTarget in scene.targets:
		if t.team == team and t.number != who and t.down < 0.0 and t.global_position.distance_to(at) < ALONE:
			return
	if not say(who, "help", SpiceDepot.zone_at(at)):
		return
	calls += 1
	var helper: int = scene.squad.help(who, team, at, by)
	if helper >= 0:
		_answers.append({"when": _clock + rng.randf_range(1.3, 1.9), "who": helper})
