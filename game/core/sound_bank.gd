class_name SoundBank
extends Node3D
## Plays recordings by name. "step_stone" picks one of step_stone_0, step_stone_1 and so on.

var _streams: Dictionary = {}
var _flat: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []
var _next_flat: int = 0
var _next_placed: int = 0
var _last: Dictionary = {}
static var muted: bool = false   # tests that run faster than real time play nothing in the world: the audio thread of the engine cannot keep up and stops

## How loud things are against each other, in dB. Shots stand out, cries stay below them, and voices are heard through both.
## tests/sound_test.gd listens to the result. The recordings themselves: tools/audio/master_shots.py.
const SHOT: Dictionary = {"ironhorn": -3.0, "swiftlet": -3.0, "bulkhead": -2.5, "heron": -2.0, "tern": -3.5}
const SHOT_NEAR: float = 1.0     # of others
const SHOT_FAR: float = 1.5
const CRY: float = -12.0         # others who are hit
const CRY_FALL: float = -10.5     # others who go down
const OWN_HIT: float = -13.0
const OWN_CRY: float = -14.0
const OWN_HELMET: float = -5.0
const EARS: float = -13.0        # and the ears that ring afterwards
const LANDED: float = -6.5        # the shooter hears that his round went into a body
const LANDED_HEAD: float = -4.5
const LANDED_AFTER: float = 0.045   # seconds: past the crack of his own shot
const FLAT: int = 14
const PLACED: int = 26
const NAMES: Array[String] = ["shot_ironhorn:0:2", "shot_swiftlet:0:2", "shot_bulkhead:0:1", "shot_heron:0:1", "shot_tern:0:2", "far_ironhorn", "far_swiftlet", "far_bulkhead", "far_heron", "far_tern", "mag_out", "mag_in", "bolt", "smg_mag_out", "smg_mag_in", "smg_bolt", "sniper_mag_out", "sniper_mag_in", "sniper_bolt_open", "sniper_bolt_close", "shell:1:3", "pump", "pistol_mag_out", "pistol_mag_in", "pistol_slide", "draw_rifle", "draw_smg", "draw_shotgun", "draw_sniper", "draw_pistol", "aim", "dry", "step_stone:0:4", "step_wood:0:4", "land", "hit_stone:0:2", "hit_wood:0:2", "hit_metal:0:2", "hit_glass:0:2", "hit_soft:0:2", "hit_body:0:2", "fall:0:2", "casing:0:2", "gun_drop", "head", "confirm", "ui", "knife_draw", "knife_swing:0:1", "knife_flesh:0:1", "knife_head:0:1", "knife_flesh_stab:0:1", "knife_stone:0:1", "knife_stone_stab:0:1", "knife_wood:0:1", "knife_wood_stab:0:1", "knife_metal:0:1", "knife_metal_stab:0:1", "knife_glass:0:1", "knife_soft:0:1", "body_bounce:0:1", "splash", "splash_small", "grunt_hurt:0:3", "grunt_fall:0:2", "pin", "throw", "bounce:0:2", "explosion", "flash_bang", "ringing", "ears", "smoke_hiss", "helmet:0:1", "helmet_hit:0:1", "helmet_drop", "glass_break:0:2", "glass_floor", "knife_stab", "hurt", "c4_key", "c4_armed", "c4_beep", "c4_down", "own_hit:0:2", "own_head:0:1"]

func _ready() -> void:
	for entry: String in NAMES:
		var p: PackedStringArray = entry.split(":")
		var list: Array[AudioStream] = []
		if p.size() == 1:
			list.append(load("res://assets/sounds/%s.wav" % p[0]))
		else:
			for i: int in range(p[1].to_int(), p[2].to_int() + 1):
				list.append(load("res://assets/sounds/%s_%d.wav" % [p[0], i]))
		_streams[p[0]] = list
	for i: int in FLAT:
		var f: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(f)
		_flat.append(f)
	for i: int in PLACED:
		var s: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		s.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		s.panning_strength = 1.6
		s.attenuation_filter_cutoff_hz = 20500
		add_child(s)
		_placed.append(s)
	var sea: AudioStreamPlayer = AudioStreamPlayer.new()
	var wave: AudioStreamWAV = load("res://assets/sounds/harbour.wav")
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = int(wave.get_length() * wave.mix_rate)
	sea.stream = wave
	sea.volume_db = -24.0
	add_child(sea)
	sea.play()

func _pick(id: String) -> AudioStream:
	var list: Array = _streams[id]
	if list.size() == 1:
		return list[0]
	var i: int = randi() % list.size()
	if i == _last.get(id, -1):
		i = (i + 1) % list.size()
	_last[id] = i
	return list[i]

## In the player's own ears: their weapon, their hands, their feet.
func own(id: String, db: float = 0.0, wobble: float = 0.03) -> void:
	var p: AudioStreamPlayer = _flat[_next_flat]
	_next_flat = (_next_flat + 1) % FLAT
	p.stream = _pick(id)
	p.volume_db = db
	p.pitch_scale = randf_range(1.0 - wobble, 1.0 + wobble)
	p.play()

## Somewhere in the world. Direction and distance can be heard.
func at(id: String, where: Vector3, db: float = 0.0, size: float = 5.0, reach: float = 40.0, voice: float = 1.0) -> void:
	var p: AudioStreamPlayer3D = _placed[_next_placed]
	_next_placed = (_next_placed + 1) % PLACED
	p.stream = _pick(id)
	p.global_position = where
	p.volume_db = db
	p.unit_size = size
	p.max_distance = reach
	p.pitch_scale = voice * randf_range(0.95, 1.05)
	if not muted:
		p.play()
