class_name SoundFX
extends Node

# Generador procedural de efectos de sonido en memoria (sin dependencias externas)
# Los sonidos se generan una sola vez y se guardan en caché.

const SAMPLE_RATE := 22050
static var _cache := {}


static func create_sound_player(parent: Node) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	parent.add_child(player)
	return player


# Reproduce un sonido en un reproductor temporal para que varios sonidos puedan sonar a la vez.
static func play_oneshot(parent: Node, kind: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = _get_stream(kind)
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func play_pew(player: AudioStreamPlayer) -> void:
	_play_on(player, "pew")


static func play_rocket_jump(player: AudioStreamPlayer) -> void:
	_play_on(player, "rocket")


static func play_hit(player: AudioStreamPlayer) -> void:
	_play_on(player, "hurt")


static func _play_on(player: AudioStreamPlayer, kind: String) -> void:
	if player == null:
		return
	player.stream = _get_stream(kind)
	player.play()


static func _get_stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var wav: AudioStreamWAV
	match kind:
		"pew": wav = _gen_pew()
		"rocket": wav = _gen_rocket()
		"hurt": wav = _gen_noise_burst(0.08, 0.4)
		"hitmarker": wav = _gen_tick(1900.0, 0.045)
		"kill": wav = _gen_kill()
		"wave": wav = _gen_sweep(220.0, 660.0, 0.55)
		"ui": wav = _gen_tick(1200.0, 0.06)
		"gameover": wav = _gen_sweep(440.0, 90.0, 1.1)
		_: wav = _gen_tick(1000.0, 0.05)
	_cache[kind] = wav
	return wav


static func _to_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


static func _sample(val: float) -> int:
	# Muestras de 8 bits con signo para AudioStreamWAV.
	var s := int(clamp(val, -1.0, 1.0) * 127.0)
	return s & 0xFF


static func _gen_pew() -> AudioStreamWAV:
	var frames = int(SAMPLE_RATE * 0.12)
	var data = PackedByteArray()
	data.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var k = float(i) / frames
		phase += lerpf(880.0, 220.0, k) / SAMPLE_RATE
		data[i] = _sample(sin(phase * TAU) * (1.0 - k) * 0.5)
	return _to_wav(data)


static func _gen_rocket() -> AudioStreamWAV:
	var frames = int(SAMPLE_RATE * 0.35)
	var data = PackedByteArray()
	data.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var k = float(i) / frames
		phase += lerpf(120.0, 600.0, k) / SAMPLE_RATE
		var val = sin(phase * TAU) + (randf() * 2.0 - 1.0) * 0.3
		data[i] = _sample(val * sin(k * PI) * 0.45)
	return _to_wav(data)


static func _gen_noise_burst(duration: float, amp: float) -> AudioStreamWAV:
	var frames = int(SAMPLE_RATE * duration)
	var data = PackedByteArray()
	data.resize(frames)
	for i in range(frames):
		var k = float(i) / frames
		data[i] = _sample((randf() * 2.0 - 1.0) * (1.0 - k) * amp)
	return _to_wav(data)


static func _gen_tick(freq: float, duration: float) -> AudioStreamWAV:
	var frames = int(SAMPLE_RATE * duration)
	var data = PackedByteArray()
	data.resize(frames)
	for i in range(frames):
		var k = float(i) / frames
		var t = float(i) / SAMPLE_RATE
		data[i] = _sample(sin(t * freq * TAU) * pow(1.0 - k, 2.0) * 0.55)
	return _to_wav(data)


static func _gen_kill() -> AudioStreamWAV:
	var frames = int(SAMPLE_RATE * 0.22)
	var data = PackedByteArray()
	data.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var k = float(i) / frames
		phase += lerpf(180.0, 55.0, k) / SAMPLE_RATE
		var thump = sin(phase * TAU) * 0.7
		var crunch = (randf() * 2.0 - 1.0) * 0.35 * (1.0 - k)
		data[i] = _sample((thump + crunch) * pow(1.0 - k, 1.5))
	return _to_wav(data)


static func _gen_sweep(f0: float, f1: float, duration: float) -> AudioStreamWAV:
	var frames = int(SAMPLE_RATE * duration)
	var data = PackedByteArray()
	data.resize(frames)
	var phase := 0.0
	for i in range(frames):
		var k = float(i) / frames
		phase += lerpf(f0, f1, k) / SAMPLE_RATE
		var sq = 1.0 if sin(phase * TAU) > 0.0 else -1.0
		data[i] = _sample(sq * sin(k * PI) * 0.22)
	return _to_wav(data)
