class_name AiGaivotaDeVidro
extends AiEnemyBase
## Gaivota de Vidro: voa em volta do jogador. O mergulho avisa com uma sombra (círculo)
## no ponto onde o jogador está no instante do aviso. Sair da zona de pouso evita o golpe.

const DEF_ID := "gaivota_de_vidro"


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("mergulho", player["pos"]))
	return events
