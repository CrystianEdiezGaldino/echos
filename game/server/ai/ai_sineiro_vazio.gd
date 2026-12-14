class_name AiSineiroVazio
extends AiEnemyBase
## Sineiro Vazio: mantém distância e canaliza reforços (aviso sem área de dano).
## Dano no Sineiro cancela a canalização (evento channel_cleared). Ao concluir, emite
## summon. Quem instancia os reforços é o encontro. Perto demais, dá o toque em círculo.

const DEF_ID := "sineiro_vazio"
const CHANNEL_KIND := "sineiro_reforco"

var _summon_cooldown := 0.0


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_summon_cooldown -= dt
	_face(player["pos"])
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	var canal: Dictionary = _def["canalizacao"]
	if _summon_cooldown <= 0.0 and dist <= float(canal["alcance"]):
		_summon_cooldown = float(canal["espera"])
		events.append(_start_channel(CHANNEL_KIND, float(canal["aviso"])))
		return events
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("toque", position))
	return events


func _channel_completed(kind: String, _data: Dictionary, _targets: Array) -> Array[Dictionary]:
	var canal: Dictionary = _def["canalizacao"]
	var events: Array[Dictionary] = []
	events.append({"type": "summon", "source": id, "kind": kind,
		"reforco": str(canal["tipo_reforco"]), "count": int(canal["quantidade"]),
		"origin": position, "time": _clock})
	return events
