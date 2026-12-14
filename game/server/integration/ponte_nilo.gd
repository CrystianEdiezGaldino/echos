class_name PonteNilo
extends RefCounted
## Fala de Nilo pela bússola na entrada da ponte quebrada (14-Roteiro, capítulo 3; 15-Dialogos, capítulo 3).
## Diz só o problema, nunca a solução, e sai como legenda curta, sem tirar o controle (regra de ritmo).
## O texto mora em shared/data/dialogue/nilo.json, tópico "ponte_quebrada". Só no fluxo do Ato I (StoryCues.linked),
## uma vez por jogador.

const DATA_PATH := "res://shared/data/dialogue/nilo.json"
const TOPIC_ID := "ponte_quebrada"
const EVENT := "subtitle"

var _sent: Dictionary = {}   # player_id -> true


## Legenda do tópico, pronta para a rede ({text, direction, duration}). {} se o dado faltar.
static func payload() -> Dictionary:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("PonteNilo: não abriu %s" % DATA_PATH)
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		push_error("PonteNilo: JSON inválido em %s" % DATA_PATH)
		return {}
	for topic in (data as Dictionary).get("topics", []):
		if String((topic as Dictionary).get("id", "")) != TOPIC_ID:
			continue
		var line: Dictionary = (topic["lines"] as Array)[0]
		var sub: Dictionary = line.get("subtitle", {})
		var dir: Array = sub.get("direction", [0.0, 0.0, 0.0])
		return {"text": String(sub.get("text", line.get("text", ""))),
			"direction": Vector3(float(dir[0]), float(dir[1]), float(dir[2])),
			"duration": float(sub.get("duration", 0.0))}
	push_error("PonteNilo: tópico %s ausente" % TOPIC_ID)
	return {}


## Devolve a legenda se este jogador ainda não ouviu a fala nesta partida; senão {}.
func take_for(player_id: String) -> Dictionary:
	if _sent.has(player_id):
		return {}
	_sent[player_id] = true
	return payload()
