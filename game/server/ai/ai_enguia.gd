class_name AiEnguia
extends AiEnemyBase
## Enguia: aproxima-se e ataca em linha reta. O aviso é um retângulo na direção do jogador
## no instante do aviso. Sair de lado da faixa evita o golpe.

const DEF_ID := "enguia"


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("investida", position, facing))
	return events
