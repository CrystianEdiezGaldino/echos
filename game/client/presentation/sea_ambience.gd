class_name SeaAmbience
extends Node
## Som de mar do prólogo: ruído marrom suavizado com uma ondulação lenta, gerado em código
## (sem arquivo de áudio). O laço fecha no mesmo ponto: a média móvel é circular e a
## ondulação tem período igual ao laço.

const MIX_RATE := 22050
const LOOP_SECONDS := 8.0
const WINDOW := 48          # meia largura da média móvel circular (suaviza o chiado)
const PEAK := 0.6           # pico do sinal antes do volume
const SEED := 4217

var _player: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.stream = build_stream()
	_player.volume_db = NarrationTiming.SEA_SILENT_DB
	add_child(_player)


func is_playing() -> bool:
	return _player != null and _player.playing


## Entra com o mar em fade lento.
func start(seconds: float = NarrationTiming.SEA_FADE_IN_SECONDS) -> void:
	_player.volume_db = NarrationTiming.SEA_SILENT_DB
	_player.play()
	_fade(NarrationTiming.SEA_VOLUME_DB, seconds, false)


## Sai em fade lento e para.
func stop(seconds: float = NarrationTiming.SEA_FADE_OUT_SECONDS) -> void:
	_fade(NarrationTiming.SEA_SILENT_DB, seconds, true)


func _fade(target_db: float, seconds: float, stop_at_end: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", target_db, seconds)
	if stop_at_end:
		_tween.tween_callback(_player.stop)


## Laço de 8 s, 16 bits, mono, 22,05 kHz.
static func build_stream() -> AudioStreamWAV:
	var count := int(MIX_RATE * LOOP_SECONDS)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var white := PackedFloat32Array()
	white.resize(count)
	for i in count:
		white[i] = rng.randf() * 2.0 - 1.0
	var smooth := _circular_average(white, WINDOW)
	var peak := 0.0
	for v in smooth:
		peak = maxf(peak, absf(v))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var swell := 0.6 + 0.4 * sin(TAU * float(i) / float(count) - PI * 0.5)
		var sample := clampf(smooth[i] / maxf(peak, 0.0001) * PEAK * swell, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = data
	return wav


## Média móvel circular de janela 2·window+1 (o início e o fim se emendam).
static func _circular_average(src: PackedFloat32Array, window: int) -> PackedFloat32Array:
	var n := src.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var span := float(2 * window + 1)
	var acc := 0.0
	for k in range(-window, window + 1):
		acc += src[posmod(k, n)]
	for i in n:
		out[i] = acc / span
		acc += src[posmod(i + window + 1, n)] - src[posmod(i - window, n)]
	return out
