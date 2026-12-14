class_name LayerMixer
extends RefCounted
## Ganhos das três camadas de um ambiente. Só a ativa fica audível; a troca é um fade curto.

const FADE_SECONDS := 0.35

var _gains: Dictionary = {}
var _targets: Dictionary = {}


func _init() -> void:
	for layer in MusicState.INTENSITIES:
		_gains[layer] = 0.0
		_targets[layer] = 0.0


## Define a camada ativa sem fade (início de ambiente).
func snap_to(layer: String) -> void:
	if not _gains.has(layer):
		return
	for name in _gains.keys():
		var value := 1.0 if name == layer else 0.0
		_gains[name] = value
		_targets[name] = value


func set_active(layer: String) -> void:
	if not _targets.has(layer):
		return
	for name in _targets.keys():
		_targets[name] = 1.0 if name == layer else 0.0


func step(delta: float) -> void:
	var amount := delta / FADE_SECONDS
	for name in _gains.keys():
		_gains[name] = move_toward(float(_gains[name]), float(_targets[name]), amount)


func gain(layer: String) -> float:
	return float(_gains.get(layer, 0.0))


func gain_db(layer: String) -> float:
	return AudioMath.volume_to_db(gain(layer))
