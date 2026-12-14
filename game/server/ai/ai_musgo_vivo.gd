class_name AiMusgoVivo
extends AiEnemyBase
## Musgo Vivo: se há aliado ferido perto, liga a cura a ele (canalização visível com o alvo).
## Interromper a canalização (qualquer dano no Musgo) corta a cura. Sem aliado ferido,
## solta esporos em cone.

const DEF_ID := "musgo_vivo"
const CHANNEL_KIND := "musgo_cura"


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func _decide(dt: float, player: Dictionary, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	var wounded := _wounded_ally(targets)
	if not wounded.is_empty() and _cooldown <= 0.0:
		var canal: Dictionary = _def["canalizacao"]
		events.append(_start_channel(CHANNEL_KIND, float(canal["aviso"]), {"alvo": str(wounded["id"])}))
		return events
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("esporos", position, facing))
	return events


func _channel_still_valid(targets: Array) -> bool:
	for ally in _allies(targets):
		if str(ally["id"]) == str(_channel.get("alvo", "")):
			return true
	return false


func _channel_completed(kind: String, data: Dictionary, _targets: Array) -> Array[Dictionary]:
	var canal: Dictionary = _def["canalizacao"]
	var events: Array[Dictionary] = []
	events.append({"type": "heal", "source": id, "alvo": str(data["alvo"]), "kind": kind,
		"amount": int(canal["cura"]), "time": _clock})
	return events


func _wounded_ally(targets: Array) -> Dictionary:
	var range_m := float(_def["canalizacao"]["alcance_aliado"])
	var candidates := _allies(targets).filter(func(t: Dictionary) -> bool:
		return bool(t.get("ferido", false)) and AiGeometry.flat(t["pos"] - position).length() <= range_m)
	return AiGeometry.nearest_alive(candidates, position)
