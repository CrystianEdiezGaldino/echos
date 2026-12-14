extends Node
## AudioDirector (autoload) — dono: Áudio.
## Escuta EventBus e toca efeitos e música em camadas; emite legendas por EventBus.subtitle.
## No servidor / modo headless não cria nós de som (as decisões e legendas continuam
## acontecendo, só não sai áudio). O cliente nunca decide regra: apenas apresenta.

const ECHO_READY_CUE := "eco-pronto"
const ECHO_USE_CUE := "eco-ativar"
const ECHO_DENIED_CUE := "eco-negado"
const ECHO_READY_WINDOW := 1.0      # s, mesmo (jogador, carga) não toca de novo
const ECHO_USE_WINDOW := 0.6        # s, resultado + spawn do mesmo uso valem um som só
const ECHO_DENIED_WINDOW := 0.4     # s, recusas seguidas valem um som só
const ECHO_SUBTITLE_SECONDS := 1.5
const DAMAGE_WINDOW := 0.2          # s, golpes seguidos no mesmo jogador viram um som
const WARNING_MIN_SUBTITLE := 1.0
const WARNING_DUCK_SECONDS := 1.2
const WHISTLE_CUE := "memoria-assobio"
const WHISTLE_SUBTITLE_SECONDS := 2.5
const BELL_SUBTITLE_SECONDS := 3.0
const ALLY_ECHO_DB := -6.0
const MAX_CUE_LOG := 64

var audio_enabled := true
var clock_override := -1.0              # testes fixam o relógio aqui
var cue_log: Array[Dictionary] = []     # {cue, variant, volume_db, time, posicao}
var last_music_request: Dictionary = {}
var last_duck_seconds := 0.0
var bell_mode := false

## Instância viva do autoload, para os sons de interface chamados de fora do EventBus.
static var _active: Node = null

var _bus: Node
var _settings: Node
var _conductor: MusicConductor
var _sfx: SfxPlayer
var _dedupe := EventDedupe.new()
var _picker := SfxVariantPicker.new()
var _echo_charges: Dictionary = {}
var _lit_altars: Dictionary = {}
var _open_gates: Dictionary = {}
var _local_player := ""
var _last_pulse_second := -1
var _timer_ended := false


func _ready() -> void:
	audio_enabled = _can_play_audio()
	setup(EventBus, Settings)


## Liga a um barramento de eventos e a Settings. Chamado por _ready; testes injetam os seus.
func setup(bus: Node, settings: Node) -> void:
	shutdown()
	_bus = bus
	_settings = settings
	_active = self
	AudioBuses.ensure_buses()
	AudioBuses.apply_volumes(settings.values)
	if audio_enabled:
		_create_players()
	_connect_signals()


func shutdown() -> void:
	_disconnect_signals()
	if _active == self:
		_active = null
	if is_instance_valid(_conductor):
		_conductor.queue_free()
	if is_instance_valid(_sfx):
		_sfx.queue_free()
	_conductor = null
	_sfx = null


## Som de interface pedido pela UI (clique, foco, aba, painel...). Não passa pelo EventBus.
static func ui_sound(cue: String) -> void:
	if _active != null and _active.has_method("play_ui"):
		_active.play_ui(cue)


## Som de lançamento ou impacto de uma técnica. `phase` é "lancar" ou "impacto".
func play_ability(ability_id: String, phase: String) -> void:
	if not AudioLibrary.ABILITY_PHASES.has(phase):
		push_error("AudioDirector: fase de técnica desconhecida %s" % phase)
		return
	var cue := AudioLibrary.ability_cue(ability_id, phase)
	if cue == "":
		return
	_cue(cue)


func play_ui(cue: String) -> void:
	if not AudioCues.UI_CUES.has(cue):
		push_error("AudioDirector: som de interface desconhecido %s" % cue)
		return
	_cue(cue)


## Toca um efeito do catálogo pelo nome (ex.: "eco-ativar"), com variação sorteada.
## Para sons sem evento próprio no EventBus. `posicao` vai para o registro (cue_log) para a
## espacialização; hoje a saída é 2D e não usa a posição. Vector3.INF = sem posição.
## Nome fora do catálogo gera aviso e não toca nada.
func play_sfx(nome: String, posicao: Vector3 = Vector3.INF) -> void:
	if not AudioSfxCatalog.VARIANTS.has(nome):
		push_warning("AudioDirector: efeito desconhecido '%s'" % nome)
		return
	_emit(nome, _picker.pick(nome, AudioLibrary.sfx_count(nome)), 0.0, posicao)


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
		[_bus, "player_damaged", _on_player_damaged],
		[_bus, "player_downed", _on_player_downed],
		[_bus, "player_revived", _on_player_revived],
		[_bus, "echo_state_changed", _on_echo_state_changed],
		[_bus, "echo_spawned", _on_echo_spawned],
		[_bus, "echo_result", _on_echo_result],
		[_bus, "plate_contact_changed", _on_plate_contact_changed],
		[_bus, "gate_state_changed", _on_gate_state_changed],
		[_bus, "channel_state_changed", _on_channel_state_changed],
		[_bus, "danger_warning", _on_danger_warning],
		[_bus, "boss_state_changed", _on_boss_state_changed],
		[_bus, "altar_state_changed", _on_altar_state_changed],
		[_bus, "bell_state_changed", _on_bell_state_changed],
		[_bus, "memory_whistle", _on_memory_whistle],
		[_bus, "expedition_timer_warning", _on_expedition_timer_warning],
		[_bus, "expedition_timer_changed", _on_expedition_timer_changed],
		[_bus, "objective_changed", _on_objective_changed],
		[_bus, "reward_summary", _on_reward_summary],
		[_bus, "mission_state_changed", _on_mission_state_changed],
		[_bus, "purchase_state_changed", _on_purchase_state_changed],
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

## Toca um efeito com variação sorteada (semeada, sem repetir a anterior).
func _cue(cue: String, volume_db: float = 0.0) -> void:
	_emit(cue, _picker.pick(cue, AudioLibrary.sfx_count(cue)), volume_db)


## Toca uma variação fixa (ex.: o aviso de tempo de 5 min é sempre a 01).
func _cue_variant(cue: String, variant: int) -> void:
	_emit(cue, variant, 0.0)


func _emit(cue: String, variant: int, volume_db: float, posicao: Vector3 = Vector3.INF) -> void:
	cue_log.append({"cue": cue, "variant": variant, "volume_db": volume_db, "time": _now(), "posicao": posicao})
	if cue_log.size() > MAX_CUE_LOG:
		cue_log.pop_front()
	if audio_enabled and is_instance_valid(_sfx):
		_sfx.play(cue, variant, 1.0, volume_db)


func _say(text: String, direction: Vector3, seconds: float) -> void:
	_bus.subtitle.emit(text, direction, seconds)


func _duck_music(seconds: float) -> void:
	last_duck_seconds = seconds
	if is_instance_valid(_conductor):
		_conductor.duck(seconds)


func _is_local_or_unknown(player_id: String) -> bool:
	return _local_player == "" or player_id == _local_player


# --- Jogador ---

func _on_local_player_ready(player_id: String, _node: Node3D) -> void:
	_local_player = player_id


func _on_player_damaged(player_id: String, _amount: int, _source_id: String) -> void:
	if not _is_local_or_unknown(player_id):
		return
	if _dedupe.accept("dano:%s" % player_id, _now(), DAMAGE_WINDOW):
		_cue(AudioCues.DAMAGE_CUE)


func _on_player_downed(player_id: String, _seconds_left: float) -> void:
	if _is_local_or_unknown(player_id):
		_cue(AudioCues.DOWN_CUE)


func _on_player_revived(_player_id: String) -> void:
	_cue(AudioCues.REVIVE_CUE)


# --- Eco ---

func _on_echo_state_changed(player_id: String, charges: int, _history: float, _safe: bool) -> void:
	var previous: int = _echo_charges.get(player_id, -1)
	_echo_charges[player_id] = charges
	if previous < 0 or charges <= previous or not _is_local_or_unknown(player_id):
		return
	if _dedupe.accept("echo_ready:%s:%d" % [player_id, charges], _now(), ECHO_READY_WINDOW):
		_cue(ECHO_READY_CUE)


func _on_echo_spawned(echo_id: String, owner_id: String, _path: PackedVector3Array, _start: float) -> void:
	if not _dedupe.accept_id("echo:%s" % echo_id):
		return
	_play_echo_used(owner_id)


func _on_echo_result(player_id: String, result: String) -> void:
	if result == "confirmed":
		_play_echo_used(player_id)
		return
	if _is_local_or_unknown(player_id) and _dedupe.accept("echo_denied:%s" % player_id, _now(), ECHO_DENIED_WINDOW):
		_cue(ECHO_DENIED_CUE)


func _play_echo_used(owner_id: String) -> void:
	if not _dedupe.accept("echo_used:%s" % owner_id, _now(), ECHO_USE_WINDOW):
		return
	if _is_local_or_unknown(owner_id):
		_cue(ECHO_USE_CUE)
		_say("Eco ativo", Vector3.ZERO, ECHO_SUBTITLE_SECONDS)
	else:
		_cue(ECHO_USE_CUE, ALLY_ECHO_DB)


# --- Mundo: placas, grades e canais ---

func _on_plate_contact_changed(_plate_id: String, active: bool) -> void:
	if active:
		_cue(AudioCues.PLATE_CUE)


func _on_gate_state_changed(gate_id: String, open: bool, _locked: bool) -> void:
	var was_open: bool = _open_gates.get(gate_id, false)
	_open_gates[gate_id] = open
	if open and not was_open:
		_cue(AudioCues.GATE_OPEN_CUE)


func _on_channel_state_changed(_channel_id: String, _rotated: bool) -> void:
	_cue(AudioCues.CHANNEL_CUE)


# --- Perigo ---

func _on_danger_warning(warning_id: String, kind: String, area: Dictionary, duration: float) -> void:
	if not _dedupe.accept_id("warn:%s" % warning_id):
		return
	var info := AudioCues.warning_info(kind)
	_cue(info["cue"])
	_duck_music(WARNING_DUCK_SECONDS)
	var direction := Vector3.ZERO
	var dir_value: Variant = area.get("dir", Vector3.ZERO)
	if dir_value is Vector3:
		direction = dir_value
	_say(info["text"], direction, maxf(duration, WARNING_MIN_SUBTITLE))


# --- Chefe ---

func _on_boss_state_changed(boss_id: String, _display_name: String, hp: int, _hp_max: int, phase: int) -> void:
	if hp <= 0:
		return
	_on_music_state_requested(AudioCues.boss_area(boss_id), AudioCues.boss_intensity(phase))


# --- Altares, memória e sino ---

func _on_altar_state_changed(altar_id: String, lit: bool) -> void:
	if not lit:
		_lit_altars.erase(altar_id)
		return
	if _lit_altars.has(altar_id):
		return
	_lit_altars[altar_id] = true
	var index := mini(_lit_altars.size(), AudioCues.ALTAR_CUES.size()) - 1
	_cue(AudioCues.ALTAR_CUES[index])


func _on_memory_whistle(whistle_id: String, direction: Vector3) -> void:
	if not _dedupe.accept_id("whistle:%s" % whistle_id):
		return
	_cue(WHISTLE_CUE)
	_say("Assobio da memória", direction, WHISTLE_SUBTITLE_SECONDS)


func _on_bell_state_changed(bell_id: String, enabled: bool, rung: bool) -> void:
	if not rung:
		_on_bell_released(bell_id, enabled)
		return
	if not _dedupe.accept_id("bell:%s" % bell_id):
		return
	bell_mode = true
	if is_instance_valid(_conductor):
		_conductor.set_bell(true)
	_cue(AudioCues.BELL_TOLL_CUE)
	_say("O sino soa", Vector3.ZERO, BELL_SUBTITLE_SECONDS)


## Sino sem toque: volta a música sem o modo sino e, na primeira vez que o Cervo é liberado,
## soa o motivo do sino.
func _on_bell_released(bell_id: String, enabled: bool) -> void:
	_dedupe.forget_id("bell:%s" % bell_id)
	bell_mode = false
	if is_instance_valid(_conductor):
		_conductor.set_bell(false)
	if enabled and _dedupe.accept_id("motif:%s" % bell_id):
		_cue(AudioCues.BELL_MOTIF_CUE)


# --- Tempo da expedição ---

func _on_expedition_timer_warning(seconds_left: float) -> void:
	_cue_variant(AudioCues.TIMER_WARNING_CUE, AudioCues.timer_warning_variant(seconds_left))


func _on_expedition_timer_changed(seconds_left: float) -> void:
	if seconds_left <= 0.0:
		if not _timer_ended:
			_timer_ended = true
			_cue(AudioCues.TIMER_ENDED_CUE)
		return
	_timer_ended = false
	if seconds_left >= AudioCues.TIMER_PULSE_SECONDS:
		_last_pulse_second = -1
		return
	var second := floori(seconds_left)
	if second == _last_pulse_second:
		return
	_last_pulse_second = second
	_cue(AudioCues.TIMER_PULSE_CUE)


# --- Objetivo, recompensa, loja e missão ---

func _on_objective_changed(_text: String) -> void:
	_cue(AudioCues.OBJECTIVE_CUE)


func _on_reward_summary(summary: Dictionary) -> void:
	var cue := AudioCues.reward_cue(summary)
	if cue != "":
		_cue(cue)


func _on_purchase_state_changed(purchase_key: String, state: String) -> void:
	if state == "delivered" and _dedupe.accept_id("purchase:%s" % purchase_key):
		_cue(AudioCues.PURCHASE_CUE)


func _on_mission_state_changed(mission_id: String, state: String) -> void:
	if not _dedupe.accept_id("mission:%s:%s" % [mission_id, state]):
		return
	if state == "completed":
		_cue(AudioCues.VICTORY_CUE)
	elif state == "failed":
		_cue(AudioCues.DEFEAT_CUE)


# --- Música e volumes ---

func _on_music_state_requested(area: String, intensity: String) -> void:
	last_music_request = {"area": area, "intensity": intensity}
	if is_instance_valid(_conductor):
		_conductor.request(area, intensity)


func _on_setting_changed(key: String, value: Variant) -> void:
	var bus_name := AudioBuses.bus_for_key(key)
	if bus_name != "":
		AudioBuses.set_bus_volume(bus_name, float(value))
