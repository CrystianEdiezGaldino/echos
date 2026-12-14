extends Node
## AudioDirector (autoload) — dono: Áudio.
## Escuta EventBus e toca SFX e música em camadas; emite legendas por EventBus.subtitle.
## No servidor / modo headless não cria nós de som (as decisões e legendas continuam
## acontecendo, só não sai áudio). O cliente nunca decide regra: apenas apresenta.

const ECHO_READY_WINDOW := 1.0      # s, mesmo (jogador, carga) não toca de novo
const ECHO_USE_WINDOW := 0.6        # s, resultado + spawn do mesmo uso valem um som só
const ECHO_SUBTITLE_SECONDS := 1.5
const WARNING_MIN_SUBTITLE := 1.0
const WARNING_DUCK_SECONDS := 1.2
const WHISTLE_SUBTITLE_SECONDS := 2.5
const BELL_SUBTITLE_SECONDS := 3.0
const ALLY_ECHO_DB := -6.0
const MAX_CUE_LOG := 64
## Afinação (pitch_scale) da nota de cada altar: dó, mi, sol. O sino sustenta o sol.
const ALTAR_PITCHES: Array[float] = [1.0, 1.25, 1.5]
## kind do aviso -> {cue, legenda}. O que não está aqui usa o aviso genérico.
const WARNING_KINDS := {
	"cervo_investida": {"cue": "cervo_casco", "text": "Investida"},
	"cervo_chifrada": {"cue": "cervo_casco", "text": "Chifrada"},
	"cervo_anel": {"cue": "perigo_aviso", "text": "Anel de maré"},
}
const GENERIC_WARNING := {"cue": "perigo_aviso", "text": "Perigo"}
const HOOF_VARIANTS := 3

var audio_enabled := true
var clock_override := -1.0              # testes fixam o relógio aqui
var cue_log: Array[Dictionary] = []     # {cue, pitch, volume_db, time}
var last_music_request: Dictionary = {}
var last_duck_seconds := 0.0
var bell_mode := false

var _bus: Node
var _settings: Node
var _conductor: MusicConductor
var _sfx: SfxPlayer
var _dedupe := EventDedupe.new()
var _echo_charges: Dictionary = {}
var _lit_altars: Dictionary = {}
var _local_player := ""
var _hoof_next := 0


func _ready() -> void:
	audio_enabled = _can_play_audio()
	setup(EventBus, Settings)


## Liga a um barramento de eventos e a Settings. Chamado por _ready; testes injetam os seus.
func setup(bus: Node, settings: Node) -> void:
	shutdown()
	_bus = bus
	_settings = settings
	AudioBuses.ensure_buses()
	AudioBuses.apply_volumes(settings.values)
	if audio_enabled:
		_create_players()
	_connect_signals()


func shutdown() -> void:
	_disconnect_signals()
	if is_instance_valid(_conductor):
		_conductor.queue_free()
	if is_instance_valid(_sfx):
		_sfx.queue_free()
	_conductor = null
	_sfx = null


func _can_play_audio() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return not (OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args())


func _create_players() -> void:
	_conductor = MusicConductor.new()
	_sfx = SfxPlayer.new()
	add_child(_conductor)
	add_child(_sfx)


func _now() -> float:
	if clock_override >= 0.0:
		return clock_override
	return Time.get_ticks_msec() / 1000.0


# --- Ligações ---

func _bindings() -> Array[Array]:
	return [
		[_bus, "local_player_ready", _on_local_player_ready],
		[_bus, "echo_state_changed", _on_echo_state_changed],
		[_bus, "echo_spawned", _on_echo_spawned],
		[_bus, "echo_result", _on_echo_result],
		[_bus, "danger_warning", _on_danger_warning],
		[_bus, "altar_state_changed", _on_altar_state_changed],
		[_bus, "bell_state_changed", _on_bell_state_changed],
		[_bus, "memory_whistle", _on_memory_whistle],
		[_bus, "music_state_requested", _on_music_state_requested],
		[_settings, "changed", _on_setting_changed],
	]


func _connect_signals() -> void:
	for b in _bindings():
		var source: Object = b[0]
		if source == null or not source.has_signal(b[1]):
			push_error("AudioDirector: sinal ausente %s" % b[1])
			continue
		if not source.is_connected(b[1], b[2]):
			source.connect(b[1], b[2])


func _disconnect_signals() -> void:
	if _bus == null or _settings == null:
		return
	for b in _bindings():
		var source: Object = b[0]
		if is_instance_valid(source) and source.has_signal(b[1]) and source.is_connected(b[1], b[2]):
			source.disconnect(b[1], b[2])


# --- Saída ---

func _cue(cue: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	cue_log.append({"cue": cue, "pitch": pitch, "volume_db": volume_db, "time": _now()})
	if cue_log.size() > MAX_CUE_LOG:
		cue_log.pop_front()
	if audio_enabled and is_instance_valid(_sfx):
		_sfx.play(cue, pitch, volume_db)


func _say(text: String, direction: Vector3, seconds: float) -> void:
	_bus.subtitle.emit(text, direction, seconds)


func _duck_music(seconds: float) -> void:
	last_duck_seconds = seconds
	if is_instance_valid(_conductor):
		_conductor.duck(seconds)


# --- Eco ---

func _on_local_player_ready(player_id: String, _node: Node3D) -> void:
	_local_player = player_id


func _on_echo_state_changed(player_id: String, charges: int, _history: float, _safe: bool) -> void:
	var previous: int = _echo_charges.get(player_id, -1)
	_echo_charges[player_id] = charges
	if previous < 0 or charges <= previous or not _is_local_or_unknown(player_id):
		return
	if _dedupe.accept("echo_ready:%s:%d" % [player_id, charges], _now(), ECHO_READY_WINDOW):
		_cue("eco_pronto")


func _on_echo_spawned(echo_id: String, owner_id: String, _path: PackedVector3Array, _start: float) -> void:
	if not _dedupe.accept_id("echo:%s" % echo_id):
		return
	_play_echo_used(owner_id)


func _on_echo_result(player_id: String, result: String) -> void:
	if result == "confirmed":
		_play_echo_used(player_id)


func _play_echo_used(owner_id: String) -> void:
	if not _dedupe.accept("echo_used:%s" % owner_id, _now(), ECHO_USE_WINDOW):
		return
	if _is_local_or_unknown(owner_id):
		_cue("eco_usado")
		_say("Eco ativo", Vector3.ZERO, ECHO_SUBTITLE_SECONDS)
	else:
		_cue("eco_usado", 1.0, ALLY_ECHO_DB)


func _is_local_or_unknown(player_id: String) -> bool:
	return _local_player == "" or player_id == _local_player


# --- Perigo ---

func _on_danger_warning(warning_id: String, kind: String, area: Dictionary, duration: float) -> void:
	if not _dedupe.accept_id("warn:%s" % warning_id):
		return
	var info: Dictionary = WARNING_KINDS.get(kind, GENERIC_WARNING)
	var cue: String = info["cue"]
	if cue == "cervo_casco":
		cue = "cervo_casco_%d" % (_hoof_next + 1)
		_hoof_next = (_hoof_next + 1) % HOOF_VARIANTS
	_cue(cue)
	_duck_music(WARNING_DUCK_SECONDS)
	var direction := Vector3.ZERO
	var dir_value: Variant = area.get("dir", Vector3.ZERO)
	if dir_value is Vector3:
		direction = dir_value
	_say(info["text"], direction, maxf(duration, WARNING_MIN_SUBTITLE))


# --- Altar, memória e sino ---

func _on_altar_state_changed(altar_id: String, lit: bool) -> void:
	if not lit:
		_lit_altars.erase(altar_id)
		return
	if _lit_altars.has(altar_id):
		return
	_lit_altars[altar_id] = true
	var index := mini(_lit_altars.size(), ALTAR_PITCHES.size()) - 1
	_cue("altar_nota", ALTAR_PITCHES[index])


func _on_memory_whistle(whistle_id: String, direction: Vector3) -> void:
	if not _dedupe.accept_id("whistle:%s" % whistle_id):
		return
	_cue("memoria_assobio")
	_say("Assobio da memória", direction, WHISTLE_SUBTITLE_SECONDS)


func _on_bell_state_changed(bell_id: String, _enabled: bool, rung: bool) -> void:
	if not rung:
		_dedupe.forget_id("bell:%s" % bell_id)
		bell_mode = false
		if is_instance_valid(_conductor):
			_conductor.set_bell(false)
		return
	if not _dedupe.accept_id("bell:%s" % bell_id):
		return
	bell_mode = true
	if is_instance_valid(_conductor):
		_conductor.set_bell(true)
	_cue("sino_sustentada")
	_say("O sino soa", Vector3.ZERO, BELL_SUBTITLE_SECONDS)


# --- Música e volumes ---

func _on_music_state_requested(area: String, intensity: String) -> void:
	last_music_request = {"area": area, "intensity": intensity}
	if is_instance_valid(_conductor):
		_conductor.request(area, intensity)


func _on_setting_changed(key: String, value: Variant) -> void:
	var bus_name := AudioBuses.bus_for_key(key)
	if bus_name != "":
		AudioBuses.set_bus_volume(bus_name, float(value))
