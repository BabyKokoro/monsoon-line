class_name Voices
extends Node
## Speaks the lines of game/data/voices.json: the commentator in one player, the radio of the own team in another. One line at a time each.

const PATIENCE: float = 2.2      # seconds a line may wait for the one before
var volume: float = 0.9
var commentator: bool = true
var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voices.json"))
var said: Array[String] = []     # the last lines, for the tests
var _host: AudioStreamPlayer = AudioStreamPlayer.new()
var _radio: AudioStreamPlayer = AudioStreamPlayer.new()
var _next: Dictionary = {}       # what the radio says next: file, left
var _host_rank: int = 99
var _host_left: float = 0.0
var _radio_left: float = 0.0
var _files: Dictionary = {}
const HOST_DB: float = -3.0
const RADIO_DB: float = -3.0

func _ready() -> void:
	add_child(_host)
	add_child(_radio)

func _load(file: String) -> AudioStream:
	if not _files.has(file):
		_files[file] = load("res://assets/voices/%s.wav" % file)
	return _files[file]

func _play(player: AudioStreamPlayer, file: String, db: float) -> float:
	var stream: AudioStream = _load(file)
	player.stream = stream
	player.volume_db = db + linear_to_db(maxf(0.0001, volume))
	if volume > 0.0:
		player.play()
	said.append(file)
	if said.size() > 40:
		said.pop_front()
	return stream.get_length()

## Something rarer may cut in. Something smaller is only written.
func announce(line: String) -> bool:
	if not commentator:
		return false
	var rank: int = Praise.RANK.find(line)
	if _host_left > 0.15 and rank > _host_rank:
		return false
	_host_rank = rank
	_play(_host, "announcer_" + line, HOST_DB)
	_host_left = float(book["announcer"][line]["word"]) + 0.2   # the echo may go on under what comes next
	return true

func speaking() -> bool:
	return _host_left > 0.0

func radio_busy() -> bool:
	return _radio_left > 0.0 or not _next.is_empty()

## urgent: waits for its turn instead of being dropped, and takes the place of what was waiting.
func over_radio(voice: String, line: String, which: int, urgent: bool) -> bool:
	var file: String = "%s_%s_%d" % [voice, line, which]
	if radio_busy() and not urgent:
		return false
	_next = {"file": file, "left": PATIENCE}
	_radio_on(0.0)
	return true

func _radio_on(delta: float) -> void:
	_radio_left = maxf(0.0, _radio_left - delta)
	if _next.is_empty():
		return
	_next["left"] -= delta
	if _next["left"] < 0.0:
		_next = {}
	elif _radio_left <= 0.0 and _host_left <= 0.25:
		_radio_left = _play(_radio, _next["file"], RADIO_DB) + 0.12
		_next = {}

func _process(delta: float) -> void:
	_host_left = maxf(0.0, _host_left - delta)
	_radio_on(delta)
