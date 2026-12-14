class_name AudioLibrary
extends RefCounted
## Catálogo de sons e música. Arquivos vêm de res://art/audio (forja Noct). Se faltar um
## efeito, devolve um bipe curto gerado em código para o jogo seguir tocando.

const SFX_DIR := "res://art/audio/sfx/"
const MUSIC_DIR := "res://art/audio/music/"
const PLACEHOLDER_RATE := 22050
const PLACEHOLDER_SECONDS := 0.2
const PLACEHOLDER_FREQ := 330.0

const LAYERS: Array[String] = ["explore", "alert", "combat"]
## Áreas de música: id -> arquivo da forja, andamento, ajuste de volume (dB, para igualar
## a -16 LUFS) e se faz loop. "port", "temple" e "boss" são os nomes que o EventBus já usa.
const AREAS := {
	"port": {"file": "porto", "bpm": 92.0, "gain_db": 0.1, "loop": true},
	"temple": {"file": "templo", "bpm": 84.0, "gain_db": 0.2, "loop": true},
	"boss": {"file": "chefe", "bpm": 112.0, "gain_db": -0.7, "loop": true},
	"entrada": {"file": "entrada", "bpm": 76.0, "gain_db": 0.4, "loop": true},
	"mapa": {"file": "mapa", "bpm": 80.0, "gain_db": 1.7, "loop": true},
	"costa": {"file": "costa", "bpm": 96.0, "gain_db": 0.0, "loop": true},
	"falesias": {"file": "falesias", "bpm": 88.0, "gain_db": 0.2, "loop": true},
	"farol": {"file": "farol", "bpm": 90.0, "gain_db": 0.9, "loop": true},
	"chefe-garca": {"file": "chefe-garca", "bpm": 104.0, "gain_db": 0.4, "loop": true},
	"eclipse": {"file": "eclipse", "bpm": 100.0, "gain_db": 0.0, "loop": true},
	"vitoria": {"file": "vitoria", "bpm": 72.0, "gain_db": -0.7, "loop": false},
	"resumo": {"file": "resumo", "bpm": 84.0, "gain_db": -0.1, "loop": true},
	"derrota": {"file": "derrota", "bpm": 66.0, "gain_db": 1.8, "loop": true},
}
## Técnicas (id do servidor) -> efeito de lançamento e de impacto. Quem chama é a
## apresentação de combate, quando houver evento de uso/impacto no EventBus.
const ABILITY_CUES := {
	"brasa_estopim": {"lancar": "brasa-estopim-marca", "impacto": "brasa-estopim-explosao"},
	"brasa_faisca": {"lancar": "brasa-faisca-lancar", "impacto": "brasa-faisca-impacto"},
	"brasa_fornalha": {"lancar": "brasa-fornalha-lancar", "impacto": "brasa-fornalha-impacto"},
	"brasa_rastro": {"lancar": "brasa-rastro-lancar", "impacto": "brasa-rastro-queima"},
	"mare_arco": {"lancar": "mare-arco-lancar", "impacto": "mare-arco-impacto"},
	"mare_corrente": {"lancar": "mare-corrente-lancar", "impacto": "mare-corrente-impacto"},
	"mare_cupula": {"lancar": "mare-cupula-lancar", "impacto": "mare-cupula-absorve"},
	"mare_lago": {"lancar": "mare-lago-lancar", "impacto": "mare-lago-pulso"},
	"vendaval_lamina": {"lancar": "vendaval-lamina-lancar", "impacto": "vendaval-lamina-impacto"},
	"vendaval_moncao": {"lancar": "vendaval-moncao-lancar", "impacto": "vendaval-moncao-impacto"},
	"vendaval_salto": {"lancar": "vendaval-salto-lancar", "impacto": "vendaval-salto-pouso"},
	"vendaval_vortice": {"lancar": "vendaval-vortice-lancar", "impacto": "vendaval-vortice-impacto"},
}
const ABILITY_PHASES: Array[String] = ["lancar", "impacto"]

static var _sfx_cache: Dictionary = {}
static var _music_cache: Dictionary = {}


static func has_area(area: String) -> bool:
	return AREAS.has(area)


static func area_bpm(area: String) -> float:
	return float(AREAS.get(area, {}).get("bpm", 0.0))


## Ajuste de volume da área em dB (somado ao volume da camada).
static func area_gain_db(area: String) -> float:
	return float(AREAS.get(area, {}).get("gain_db", 0.0))


static func area_loops(area: String) -> bool:
	return bool(AREAS.get(area, {}).get("loop", true))


static func music_path(area: String, layer: String) -> String:
	return "%s%s_%s.ogg" % [MUSIC_DIR, AREAS[area]["file"], layer]


## Caminho de uma variação do efeito (variant 0 = _01). Cue fora do catálogo devolve "".
static func sfx_path(cue: String, variant: int = 0) -> String:
	var entry: Dictionary = AudioSfxCatalog.VARIANTS.get(cue, {})
	if entry.is_empty():
		return ""
	return "%s%s/%s_%02d.wav" % [SFX_DIR, entry["group"], cue, variant + 1]


## Quantas variações um efeito tem (0 se o cue não existe).
static func sfx_count(cue: String) -> int:
	return int(AudioSfxCatalog.VARIANTS.get(cue, {}).get("count", 0))


## Efeito de técnica ("lancar" ou "impacto"), ou "" se a técnica não tem som.
static func ability_cue(ability_id: String, phase: String) -> String:
	var cues: Dictionary = ABILITY_CUES.get(ability_id, {})
	return String(cues.get(phase, ""))


static func load_sfx(cue: String, variant: int = 0) -> AudioStream:
	var path := sfx_path(cue, variant)
	if _sfx_cache.has(path):
		return _sfx_cache[path]
	var stream: AudioStream = null
	if path != "" and ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null:
		push_warning("AudioLibrary: sem arquivo para %s (%s), usando placeholder" % [cue, path])
		stream = make_placeholder(PLACEHOLDER_FREQ, PLACEHOLDER_SECONDS)
	_sfx_cache[path] = stream
	return stream


## Música em loop (ou sem loop, para vitória e derrota), ou null se o arquivo não existe.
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
		(stream as AudioStreamOggVorbis).loop = area_loops(area)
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
