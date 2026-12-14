class_name AiVigiaOco
extends AiEnemyBase
## Vigia Oco: escudo refletor na frente. Gira devagar, então é preciso chegar às costas.
## Dano vindo da frente do escudo passa só em fração (fator_dano_de_frente).
## O giro (cone) usa a direção do escudo no instante do aviso.

const DEF_ID := "vigia_oco"

var _shield_front_cos: float


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)
	var comportamento: Dictionary = _def["comportamento"]
	_shield_front_cos = cos(deg_to_rad(float(comportamento["abertura_escudo_graus"]) * 0.5))


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_turn_toward(dt, player["pos"], float(_def["comportamento"]["giro_rad_s"]))
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("giro", position, facing))
	return events


## Dano de um atacante em `from_pos`. Pela frente do escudo, passa só a fração de frente.
func take_damage_from(amount: int, from_pos: Vector3) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var final_amount := amount
	if _is_from_front(from_pos):
		final_amount = int(round(amount * float(_def["comportamento"]["fator_dano_de_frente"])))
		events.append({"type": "shield_block", "id": id, "amount": amount, "reduced": final_amount, "time": _clock})
	events.append_array(take_damage(final_amount))
	return events


func _is_from_front(from_pos: Vector3) -> bool:
	var to_attacker := AiGeometry.direction_to(position, from_pos, facing)
	return to_attacker.dot(facing) >= _shield_front_cos - AiGeometry.EPSILON
