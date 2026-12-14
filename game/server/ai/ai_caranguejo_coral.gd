class_name AiCaranguejoCoral
extends AiEnemyBase
## Caranguejo Coral: enquanto um menor vivo (aliado com "menor": true) está em `targets`,
## a casca reduz o dano que chega (fator_com_menor_vivo). Sem o menor, a casca cai.
## A pinça em cone avisa antes.

const DEF_ID := "caranguejo_coral"

var _shelled := false


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func step(dt: float, targets: Array) -> Array[Dictionary]:
	_shelled = not _minors_alive(targets).is_empty()
	return super.step(dt, targets)


func take_damage(amount: int) -> Array[Dictionary]:
	var final_amount := amount
	if _shelled and amount > 0:
		final_amount = int(round(amount * float(_def["protecao"]["fator_com_menor_vivo"])))
	return super.take_damage(final_amount)


func is_shelled() -> bool:
	return _shelled


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("pinca", position, facing))
	return events


func _minors_alive(targets: Array) -> Array:
	return _allies(targets).filter(func(t: Dictionary) -> bool: return bool(t.get("menor", false)))
