class_name RefazerEco
extends RefCounted
## Refazer com o eco (14-Roteiro, mudança 23): uma sala já resolvida pode ser refeita com meta de menos passos,
## nunca de tempo. Só começa depois dos créditos e só para sala resolvida. Meta por sala vem de
## shared/data/refazer/salas.json.
##
## PASSO (definição): cada eco gravado com V (conta quando o servidor confirma a gravação) e cada interação
## com E. Movimento, esquiva, golpe e pausa não contam. A meta é um número máximo: dentro dela, o resultado é
## "dentro da meta"; acima, "fora da meta" (sem punição; só não vira melhor marca).

const DATA_PATH := "res://shared/data/refazer/salas.json"
const KIND_ECHO := "eco"
const KIND_INTERACT := "interact"
const GOAL_MISSING := -1
const KEY_SALAS := "salas"
const KEY_META := "meta_passos"

var room_id: String
var goal: int
var _steps := 0
var _running := false


func _init(p_room_id: String, p_goal: int) -> void:
	room_id = p_room_id
	goal = p_goal


## Meta da sala no arquivo de dados. Sala ausente ou meta inválida: GOAL_MISSING.
static func load_goal(p_room_id: String, path: String = DATA_PATH) -> int:
	if not FileAccess.file_exists(path):
		push_error("RefazerEco: arquivo ausente '%s'" % path)
		return GOAL_MISSING
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get(KEY_SALAS)) != TYPE_DICTIONARY:
		push_error("RefazerEco: JSON inválido em '%s'" % path)
		return GOAL_MISSING
	var salas: Dictionary = parsed[KEY_SALAS]
	if not salas.has(p_room_id) or typeof(salas[p_room_id]) != TYPE_DICTIONARY:
		return GOAL_MISSING
	var meta := int(salas[p_room_id].get(KEY_META, GOAL_MISSING))
	return meta if meta >= 1 else GOAL_MISSING


## Começa uma tentativa. Recusa se a sala não estiver resolvida, se os créditos não passaram ou se já há uma.
func start(room_solved: bool, creditos_vistos: bool) -> bool:
	if _running or not room_solved or not creditos_vistos or goal < 1:
		return false
	_steps = 0
	_running = true
	return true


## Conta um passo (KIND_ECHO ou KIND_INTERACT). Fora de uma tentativa, nada conta. Devolve o total.
func register(kind: String) -> int:
	if _running and (kind == KIND_ECHO or kind == KIND_INTERACT):
		_steps += 1
	return _steps


func steps() -> int:
	return _steps


func is_running() -> bool:
	return _running


func within_goal() -> bool:
	return _steps <= goal


## Encerra a tentativa e devolve o resultado: {room_id, steps, goal, within_goal}.
func finish() -> Dictionary:
	_running = false
	return {"room_id": room_id, "steps": _steps, "goal": goal, "within_goal": within_goal()}
