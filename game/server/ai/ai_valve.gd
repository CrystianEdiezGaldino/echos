class_name AiValve
extends RefCounted
## Válvula da Garça de Cinza. Abre quando alguém (jogador ou eco) fica a até `press_range`
## metros dela por `hold_time` segundos seguidos. Solo: o eco segura a válvula a 6 m por 2 s.
## Depois de aberta, a válvula fica aberta. Sair da faixa zera a contagem.

const EPSILON := 0.0001

var id: String
var position: Vector3
var press_range: float
var hold_time: float
var open := false
var _held := 0.0


func _init(p_id: String, p_position: Vector3, p_press_range: float, p_hold_time: float) -> void:
	id = p_id
	position = p_position
	press_range = p_press_range
	hold_time = p_hold_time


## `pressers`: posições de quem pode pressionar. Devolve valve_opened no instante da abertura.
func step(dt: float, pressers: Array, clock: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if open:
		return events
	if _anyone_in_range(pressers):
		_held += dt
	else:
		_held = 0.0
	if _held >= hold_time - EPSILON:
		open = true
		events.append({"type": "valve_opened", "id": id, "time": clock})
	return events


func _anyone_in_range(pressers: Array) -> bool:
	for p in pressers:
		if AiGeometry.flat(p - position).length() <= press_range + EPSILON:
			return true
	return false
