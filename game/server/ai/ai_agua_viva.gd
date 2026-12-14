class_name AiAguaViva
extends AiEnemyBase
## Água-viva: deriva até o alcance e infla a campânula. O pulso é um círculo centrado nela,
## fixado no aviso. Sair do círculo antes da execução evita o golpe.

const DEF_ID := "agua_viva"


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("pulso", position))
	return events
