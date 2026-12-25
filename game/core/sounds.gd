class_name Sounds
extends RefCounted
## Every sound is synthesised here when the game starts, so no recordings are needed.

const RATE: int = 22050

static func shot(length: float, body: float, snap: float, tail: float, seed_value: int) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var n: int = int(length * RATE)
	var out: PackedFloat32Array = []
	out.resize(n)
	var low: float = 0.0
	var lower: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var noise: float = rng.randf_range(-1.0, 1.0)
		var cut: float = lerpf(0.75, 0.10, minf(1.0, t * 14.0))
		low += (noise - low) * cut
		lower += (noise - lower) * 0.045
		var boom: float = sin(TAU * (body * t - body * 1.6 * t * t)) * exp(-t * 16.0)
		out[i] = low * exp(-t * snap) * 1.1 + boom * 0.75 + lower * exp(-t * tail) * 1.6
	return _wav(out)

static func click(pitch: float, length: float, seed_value: int) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var n: int = int(length * RATE)
	var out: PackedFloat32Array = []
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / RATE
		out[i] = (sin(TAU * pitch * t) * 0.5 + sin(TAU * pitch * 2.71 * t) * 0.3 + rng.randf_range(-0.4, 0.4)) * exp(-t * 60.0)
	return _wav(out)

static func thud(seed_value: int) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: PackedFloat32Array = []
	out.resize(int(0.13 * RATE))
	var low: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.16
		out[i] = (low * 1.8 + sin(TAU * 74.0 * t) * 0.5) * exp(-t * 34.0)
	return _wav(out)

static func tone(from: float, to: float, length: float) -> AudioStreamWAV:
	var out: PackedFloat32Array = []
	out.resize(int(length * RATE))
	var phase: float = 0.0
	for i: int in out.size():
		var k: float = float(i) / out.size()
		phase += TAU * lerpf(from, to, k) / RATE
		out[i] = sin(phase) * (1.0 - k) * 0.6
	return _wav(out)

static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak: float = 0.01
	for s: float in samples:
		peak = maxf(peak, absf(s))
	var bytes: PackedByteArray = []
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i] / peak, -1.0, 1.0) * 30000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
