class_name SfxVariantPicker
extends RefCounted
## Sorteia a variação de um efeito com RandomNumberGenerator semeado e nunca repete a
## mesma variação duas vezes seguidas no mesmo efeito.

const DEFAULT_SEED := 1213

var _rng := RandomNumberGenerator.new()
var _last: Dictionary = {}  # cue -> índice (0-based) da última variação tocada


func _init(seed_value: int = DEFAULT_SEED) -> void:
	_rng.seed = seed_value


## Índice (0-based) da variação a tocar. Com uma variação só devolve sempre 0.
func pick(cue: String, count: int) -> int:
	if count <= 1:
		_last[cue] = 0
		return 0
	var last := int(_last.get(cue, -1))
	var choice := _rng.randi_range(0, count - 2) if last >= 0 else _rng.randi_range(0, count - 1)
	# Sorteia entre as outras variações: acima da última, desloca uma casa.
	if last >= 0 and choice >= last:
		choice += 1
	_last[cue] = choice
	return choice
