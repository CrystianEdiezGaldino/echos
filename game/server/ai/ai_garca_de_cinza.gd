class_name AiGarcaDeCinza
extends AiEnemyBase
## Garça de Cinza: chefe em desvio opcional. Alterna leque de cinzas (cone) e pouso
## (círculo de 3 m no jogador). Abaixo de metade da vida, há fumaça: dano é bloqueado
## até as duas válvulas serem abertas (cada uma segurada por 2 s, a 6 m, com eco ou jogador).
## Pressionadores: todo alvo vivo que não é aliado (jogador e ecos).

const DEF_ID := "garca_de_cinza"
const SMOKE_KIND_ON := "smoke_started"
const SMOKE_KIND_OFF := "smoke_cleared"

var valves: AiValveSet
var _pattern_index := 0
var _smoke_on := false


func _init(start_position: Vector3, seed_value: int, valve_positions: Array = []) -> void:
	super._init(DEF_ID, start_position, seed_value)
	var fumaca: Dictionary = _def["fumaca"]
	var positions := valve_positions
	if positions.is_empty():
		positions = [start_position + Vector3(-8.0, 0.0, 0.0), start_position + Vector3(8.0, 0.0, 0.0)]
	valves = AiValveSet.new(positions, float(fumaca["alcance_valvula"]), float(fumaca["segurar_valvula"]))


func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state == State.DEAD:
		return events
	events.append_array(super.step(dt, targets))
	events.append_array(valves.step(dt, _pressers(targets), _clock))
	events.append_array(_smoke_events())
	return events


func take_damage(amount: int) -> Array[Dictionary]:
	if state != State.DEAD and smoke_active():
		var blocked: Array[Dictionary] = []
		blocked.append({"type": "smoke_blocked", "id": id, "amount": amount, "time": _clock})
		return blocked
	return super.take_damage(amount)


## Fumaça ativa: abaixo do limiar de vida e com alguma válvula ainda fechada.
func smoke_active() -> bool:
	var limiar := float(_def["fumaca"]["limiar_pv"])
	return float(hp) < float(hp_max) * limiar and not valves.all_open()


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist > float(_def["alcance_gatilho"]) or _cooldown > 0.0:
		return events
	var key := "leque" if _pattern_index == 0 else "pouso"
	_pattern_index = 1 - _pattern_index
	if key == "leque":
		events.append(_start_strike("leque", position, facing))
	else:
		events.append(_start_strike("pouso", player["pos"]))
	return events


func _pressers(targets: Array) -> Array:
	var out: Array = []
	for t in _players(targets):
		if bool(t.get("alive", true)):
			out.append(t["pos"])
	return out


func _smoke_events() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var on := smoke_active()
	if on == _smoke_on:
		return events
	_smoke_on = on
	events.append({"type": SMOKE_KIND_ON if on else SMOKE_KIND_OFF, "id": id, "time": _clock})
	return events
