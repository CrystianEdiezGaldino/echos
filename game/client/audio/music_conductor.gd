class_name MusicConductor
extends Node
## Toca as três camadas (explorar, alerta, combate) do ambiente atual, sempre em sincronia, e só
## muda de camada na virada de compasso. Troca de ambiente é um crossfade imediato.

const AREA_FADE_SECONDS := 1.5
const DUCK_DB := -7.0
const DUCK_FADE_SECONDS := 0.15

var state := MusicState.new()
var _mixer := LayerMixer.new()
var _players: Dictionary = {}      # camada -> AudioStreamPlayer do ambiente atual
var _fading: Array[Dictionary] = []  # {players: Array, gain: float}
var _area_gain := 1.0
var _area_db := 0.0                # ajuste de volume da área atual (dB)
var _bpm := 0.0
var _duck_left := 0.0
var _duck_gain := 1.0


func request(area: String, intensity: String) -> void:
	var result := state.request(area, intensity)
	if result == "area_changed":
		_start_area(area)


## Sino final: silencia a percussão (camada sem percussão) na hora.
func set_bell(active: bool) -> void:
	state.set_bell(active)
	_mixer.set_active(state.effective_intensity())


## Abaixa a música por `seconds` para o aviso de perigo ficar legível.
func duck(seconds: float) -> void:
	_duck_left = maxf(_duck_left, seconds)


func _start_area(area: String) -> void:
	var had_previous := not _players.is_empty()
	_retire_current()
	_bpm = AudioLibrary.area_bpm(area)
	_area_db = AudioLibrary.area_gain_db(area)
	_mixer.snap_to(state.effective_intensity())
	_area_gain = 0.0 if had_previous else 1.0
	for layer in AudioLibrary.LAYERS:
		var stream := AudioLibrary.load_music(area, layer)
		if stream == null:
			continue
		var p := AudioStreamPlayer.new()
		p.bus = AudioBuses.MUSIC
		p.stream = stream
		p.volume_db = AudioMath.SILENCE_DB
		add_child(p)
		_players[layer] = p
	# Todas começam no mesmo quadro para ficarem alinhadas.
	for p in _players.values():
		(p as AudioStreamPlayer).play()


func _retire_current() -> void:
	if _players.is_empty():
		return
	var voices: Array[Dictionary] = []
	for layer in _players.keys():
		voices.append({"player": _players[layer], "base": _mixer.gain(layer) * _area_gain, "db": _area_db})
	_fading.append({"voices": voices, "gain": 1.0})
	_players = {}


func _process(delta: float) -> void:
	_update_duck(delta)
	_update_fading(delta)
	if _players.is_empty():
		return
	_area_gain = move_toward(_area_gain, 1.0, delta / AREA_FADE_SECONDS)
	var position := _loop_position()
	if position >= 0.0 and state.update(position, _bpm):
		_mixer.set_active(state.effective_intensity())
	_mixer.step(delta)
	for layer in _players.keys():
		var p: AudioStreamPlayer = _players[layer]
		p.volume_db = _db_of(_mixer.gain(layer) * _area_gain * _duck_gain, _area_db)


func _loop_position() -> float:
	var base: AudioStreamPlayer = _players.get("explore")
	if base == null or not base.playing:
		return -1.0
	return base.get_playback_position() + AudioServer.get_time_since_last_mix()


## dB de uma voz: ganho linear (0..1) mais o ajuste da área. Silêncio continua silêncio exato,
## e o ajuste pode passar de 0 dB sem ser cortado.
static func _db_of(linear_gain: float, area_db: float) -> float:
	if linear_gain < AudioMath.MIN_AUDIBLE:
		return AudioMath.SILENCE_DB
	return linear_to_db(linear_gain) + area_db


func _update_duck(delta: float) -> void:
	_duck_left = maxf(0.0, _duck_left - delta)
	var target := db_to_linear(DUCK_DB) if _duck_left > 0.0 else 1.0
	_duck_gain = move_toward(_duck_gain, target, delta / DUCK_FADE_SECONDS)


func _update_fading(delta: float) -> void:
	for entry in _fading:
		entry["gain"] = move_toward(float(entry["gain"]), 0.0, delta / AREA_FADE_SECONDS)
		for voice in entry["voices"]:
			var player: AudioStreamPlayer = voice["player"]
			if is_instance_valid(player):
				player.volume_db = _db_of(float(voice["base"]) * float(entry["gain"]), float(voice["db"]))
	for i in range(_fading.size() - 1, -1, -1):
		if float(_fading[i]["gain"]) <= 0.0:
			for voice in _fading[i]["voices"]:
				if is_instance_valid(voice["player"]):
					(voice["player"] as AudioStreamPlayer).queue_free()
			_fading.remove_at(i)
