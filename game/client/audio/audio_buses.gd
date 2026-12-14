class_name AudioBuses
extends RefCounted
## Barramentos Música, Voz e Efeitos criados em tempo de execução e ligados aos volumes de Settings.

const MUSIC := "Musica"
const VOICE := "Voz"
const SFX := "Efeitos"
const ALL: Array[String] = [MUSIC, VOICE, SFX]
const KEYS := {"volume_music": MUSIC, "volume_voice": VOICE, "volume_sfx": SFX}


static func ensure_buses() -> void:
	for bus_name in ALL:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


## `values`: dicionário de Settings (volume_music, volume_voice, volume_sfx, 0..1).
static func apply_volumes(values: Dictionary) -> void:
	for key in KEYS.keys():
		if values.has(key):
			set_bus_volume(KEYS[key], float(values[key]))


static func set_bus_volume(bus_name: String, volume: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		push_error("AudioBuses: barramento %s não existe" % bus_name)
		return
	AudioServer.set_bus_volume_db(idx, AudioMath.volume_to_db(volume))
	AudioServer.set_bus_mute(idx, volume <= AudioMath.MIN_AUDIBLE)


static func bus_volume_db(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return AudioMath.SILENCE_DB
	if AudioServer.is_bus_mute(idx):
		return AudioMath.SILENCE_DB
	return AudioServer.get_bus_volume_db(idx)


## Barramento ligado à chave de Settings, ou "" se a chave não é de volume.
static func bus_for_key(key: String) -> String:
	return String(KEYS.get(key, ""))
