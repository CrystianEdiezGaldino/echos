class_name AudioLibrary
extends RefCounted
## Catálogo de sons e música. Arquivos vêm de res://art/audio (forja Noct); se faltar um
## efeito, devolve um bipe curto gerado em código para o jogo seguir tocando.

const SFX_DIR := "res://art/audio/sfx/"
const MUSIC_DIR := "res://art/audio/music/"
const PLACEHOLDER_RATE := 22050
const PLACEHOLDER_SECONDS := 0.2
const PLACEHOLDER_FREQ := 330.0

const LAYERS: Array[String] = ["explore", "alert", "combat"]
const AREAS := {
	"port": {"file": "porto", "bpm": 92.0},
	"temple": {"file": "templo", "bpm": 84.0},
	"boss": {"file": "chefe", "bpm": 140.0},
}
const ALL_CUES: Array[String] = [
	"eco_pronto", "eco_usado", "cervo_casco_1", "cervo_casco_2", "cervo_casco_3",
	"altar_nota", "memoria_assobio", "sino_sustentada", "perigo_aviso",
]

static var _sfx_cache: Dictionary = {}
static var _music_cache: Dictionary = {}


static func area_bpm(area: String) -> float:
	return float(AREAS.get(area, {}).get("bpm", 0.0))


static func music_path(area: String, layer: String) -> String:
	return "%s%s_%s.ogg" % [MUSIC_DIR, AREAS[area]["file"], layer]


static func sfx_path(cue: String) -> String:
	return "%s%s.wav" % [SFX_DIR, cue]


static func load_sfx(cue: String) -> AudioStream:
	if _sfx_cache.has(cue):
		return _sfx_cache[cue]
	var path := sfx_path(cue)
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null:
		push_warning("AudioLibrary: sem arquivo para %s, usando placeholder" % cue)
		stream = make_placeholder(PLACEHOLDER_FREQ, PLACEHOLDER_SECONDS)
	_sfx_cache[cue] = stream
	return stream


## Música em loop, ou null se o arquivo não existe (a música simplesmente não toca).
static func load_music(area: String, layer: String) -> AudioStream:
	if not AREAS.has(area):
		return null
	var path := music_path(area, layer)
	if _music_cache.has(path):
		return _music_cache[path]
	if not ResourceLoader.exists(path):
		push_warning("AudioLibrary: música ausente %s" % path)
		return null
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_cache[path] = stream
	return stream


## Tom senoidal com decaimento, 16 bits mono. Placeholder gerado em código.
static func make_placeholder(freq: float, seconds: float) -> AudioStreamWAV:
	var count := int(PLACEHOLDER_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / PLACEHOLDER_RATE
		var envelope := 1.0 - float(i) / float(count)
		var sample := sin(TAU * freq * t) * envelope * 0.5
		data.encode_s16(i * 2, int(sample * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = PLACEHOLDER_RATE
	wav.stereo = false
	wav.data = data
	return wav
