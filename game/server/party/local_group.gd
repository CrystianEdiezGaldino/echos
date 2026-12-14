class_name LocalGroup
extends RefCounted
## Formação do grupo local (P1): seleção de 1 a 4 participantes sem exigência de classe.
## Estados: PREPARING -> CONFIRMING (20 s) -> STARTED. Cancelar ou estourar a confirmação devolve
## a PREPARING sem consumir entrada; só confirm() marca STARTED (quem chama consome a entrada).
## Aos 45 s de espera, offer_started() vira true e a tela pode oferecer iniciar com os presentes.
## Tempo entra só por step(dt).

const STATE_PREPARING := "preparing"
const STATE_CONFIRMING := "confirming"
const STATE_STARTED := "started"
const REQUIREMENT_M02 := "M02"
const REQUIREMENT_M03 := "M03"

var state := STATE_PREPARING
var _members: Array[Dictionary] = []   # {id, name, m02, m03}
var _wait := 0.0
var _offer_shown := false
var _confirm_left := 0.0


## Adiciona um participante (só na preparação). m02/m03: já possui a missão de entrada.
func add_member(player_id: String, display_name: String, has_m02: bool, has_m03: bool) -> bool:
	if state != STATE_PREPARING or _index_of(player_id) >= 0:
		return false
	if _members.size() >= GameConst.LOCAL_GROUP_MAX:
		return false
	_members.append({"id": player_id, "name": display_name, "m02": has_m02, "m03": has_m03})
	return true


func remove_member(player_id: String) -> bool:
	if state != STATE_PREPARING:
		return false
	var index := _index_of(player_id)
	if index < 0:
		return false
	_members.remove_at(index)
	return true


func member_ids() -> Array[String]:
	var out: Array[String] = []
	for member in _members:
		out.append(str(member["id"]))
	return out


func size() -> int:
	return _members.size()


## Quem ainda precisa de M02 ou M03 (informativo; não bloqueia a entrada).
func missing_requirements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for member in _members:
		var missing: Array[String] = []
		if not bool(member["m02"]):
			missing.append(REQUIREMENT_M02)
		if not bool(member["m03"]):
			missing.append(REQUIREMENT_M03)
		if not missing.is_empty():
			out.append({"id": member["id"], "missing": missing})
	return out


func offer_started() -> bool:
	return _offer_shown


## Pede para iniciar: abre a confirmação de 20 s. Exige de 1 a LOCAL_GROUP_MAX participantes.
func request_start() -> bool:
	if state != STATE_PREPARING or _members.is_empty():
		return false
	state = STATE_CONFIRMING
	_confirm_left = GameConst.LOCAL_GROUP_CONFIRM_SECONDS
	return true


## Confirmação dentro do prazo: o grupo começa. Quem chama consome a entrada e congela o grupo.
func confirm() -> bool:
	if state != STATE_CONFIRMING:
		return false
	state = STATE_STARTED
	return true


## Cancelamento: volta à preparação, sem consumo de entrada. Mantém os participantes.
func cancel() -> bool:
	if state != STATE_CONFIRMING:
		return false
	_back_to_preparing()
	return true


## Ao escolher "aguardar mais" depois da oferta: a espera recomeça do zero.
func wait_more() -> void:
	if state == STATE_PREPARING:
		_wait = 0.0
		_offer_shown = false


## Passa o tempo. Devolve eventos: "offer_start" (uma vez, aos 45 s) e "confirm_timeout".
func step(dt: float) -> Array[String]:
	var events: Array[String] = []
	if state == STATE_PREPARING:
		_wait += dt
		if not _offer_shown and _wait >= GameConst.LOCAL_GROUP_OFFER_SECONDS:
			_offer_shown = true
			events.append("offer_start")
	elif state == STATE_CONFIRMING:
		_confirm_left -= dt
		if _confirm_left <= 0.0:
			_back_to_preparing()
			events.append("confirm_timeout")
	return events


func confirm_left() -> float:
	return _confirm_left if state == STATE_CONFIRMING else 0.0


func _back_to_preparing() -> void:
	state = STATE_PREPARING
	_confirm_left = 0.0
	_wait = 0.0
	_offer_shown = false


func _index_of(player_id: String) -> int:
	for i in _members.size():
		if str(_members[i]["id"]) == player_id:
			return i
	return -1
