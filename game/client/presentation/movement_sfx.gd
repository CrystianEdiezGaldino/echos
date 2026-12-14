class_name MovementSfx
extends Node
## Sons macios do movimento que não têm efeito na forja (o rolamento usa "esquiva" do catálogo):
## dash (sopro de ar curto), pulo (sopro leve que sobe) e pouso (baque abafado de pano no chão).
## Gerados por código uma vez (ruído filtrado com envelope suave, semente fixa), tocados no bus de
## efeitos com volume baixo. Sem som no modo sem janela; `played` registra o pedido (testes).

const DASH := "dash"
const JUMP := "pulo"
const LAND := "pouso"
const MIX_RATE := 22050
const VOLUME_DB := {"dash": -15.0, "pulo": -18.0, "pouso": -14.0}
const SPECS := {
	# segundos, ataque (s), corte do filtro de/para (0..1), tom (Hz, 0 = sem tom), mistura do tom
	"dash": [0.2, 0.03, 0.08, 0.3, 0.0, 0.0],
	"pulo": [0.14, 0.02, 0.05, 0.22, 330.0, 0.15],
	"pouso": [0.16, 0.005, 0.12, 0.03, 95.0, 0.55],
}
const SEED := 4207

var played: Array[String] = []
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _enabled := false


func _ready() -> void:
	_enabled = DisplayServer.get_name() != "headless"
	if not _enabled:
		return
	for key in SPECS.keys():
		_streams[key] = build_stream(key)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = AudioBuses.SFX if AudioServer.get_bus_index(AudioBuses.SFX) >= 0 else "Master"
		add_child(p)
		_players.append(p)


func play(cue: String) -> void:
	played.append(cue)
	if not _enabled or not _streams.has(cue) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[cue]
	p.volume_db = float(VOLUME_DB.get(cue, -16.0))
	p.play()


## Ruído com filtro passa-baixa que varre de/para, envelope de ataque curto e cauda suave.
static func build_stream(cue: String) -> AudioStreamWAV:
	var spec: Array = SPECS[cue]
	var seconds := float(spec[0])
	var count := int(seconds * MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + cue.hash()
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var cutoff := lerpf(float(spec[2]), float(spec[3]), t)
		low += (rng.randf_range(-1.0, 1.0) - low) * cutoff
		var tone := sin(phase) if float(spec[4]) > 0.0 else 0.0
		phase += TAU * float(spec[4]) * (1.0 + 0.3 * t) / MIX_RATE
		var env := minf(1.0, float(i) / maxf(1.0, float(spec[1]) * MIX_RATE)) * pow(1.0 - t, 2.0)
		var sample := lerpf(low * 2.5, tone, float(spec[5])) * env * 0.8
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
