class_name PartyRoster
extends RefCounted
## Grupo da partida no servidor: lista inicial congelada, vaga reservada na queda da conexão,
## líder, bloqueio de reposição e expulsão durante o chefe, e reinício por maioria absoluta.
## Determinístico: o tempo entra só por step(dt) (tempo de simulação), nunca pelo relógio de parede.
## Antes de congelar (preparação), quem sai libera a vaga na hora; depois, a vaga fica reservada.

const SLOT_STATE_CONNECTED := "connected"
const SLOT_STATE_RESERVED := "reserved"
const SLOT_STATE_ENDED := "ended"

var _frozen := false
var _initial: Array[String] = []        # lista inicial congelada (ordem de entrada), nunca muda depois
var _join_order: Dictionary = {}        # id -> int, menor = mais antigo no grupo
var _names: Dictionary = {}             # id -> nome de exibição
var _members: Array[String] = []        # ocupantes atuais (antes do congelamento, quem entrou)
var _reserve_left: Dictionary = {}      # id -> segundos restantes de reserva
var _ended: Dictionary = {}             # id -> true, reserva encerrada (sem substituto)
var _leader := ""
var _boss_active := false
var _restart_votes: Dictionary = {}     # id -> true
var _joined := 0


## Entrada de um participante na preparação. Depois de congelar, nenhuma entrada nova é aceita.
func admit(player_id: String, display_name: String) -> bool:
	if _frozen or _members.has(player_id):
		return false
	_join_order[player_id] = _joined
	_joined += 1
	_names[player_id] = display_name
	_members.append(player_id)
	if _leader == "":
		_leader = player_id
	return true


## Congela a lista inicial: a partir daqui a vaga é reservada em vez de liberada.
func freeze() -> void:
	if _frozen:
		return
	_frozen = true
	_initial = _members.duplicate()


func is_frozen() -> bool:
	return _frozen


func initial_members() -> Array[String]:
	return _initial.duplicate()


## Número de participantes da lista inicial (escala fixa do Cervo: não muda com saídas).
func initial_count() -> int:
	return _initial.size() if _frozen else _members.size()


func has_member(player_id: String) -> bool:
	return _members.has(player_id)


func display_name(player_id: String) -> String:
	return str(_names.get(player_id, ""))


func leader_id() -> String:
	return _leader


## Queda da conexão. Antes de congelar devolve "leave" (quem chamou remove a vaga).
## Depois, reserva a vaga por RESERVE_SECONDS e, se o líder caiu, promove o conectado mais antigo.
func on_disconnect(player_id: String) -> String:
	if not _members.has(player_id) or _ended.has(player_id):
		return "ignored"
	if not _frozen:
		return "leave"
	_reserve_left[player_id] = GameConst.RESERVE_SECONDS
	_restart_votes.erase(player_id)
	if _leader == player_id:
		promote_leader()
	return "reserved"


## Retorno dentro da reserva: a vaga volta sem substituto. Devolve false se a reserva já acabou.
func on_reconnect(player_id: String) -> bool:
	if _ended.has(player_id) or not _members.has(player_id):
		return false
	_reserve_left.erase(player_id)
	return true


## Passa o tempo. Devolve os ids cujas reservas acabaram neste passo (a sessão os remove, sem substituto).
func step(dt: float) -> Array[String]:
	var expired: Array[String] = []
	for player_id in _reserve_left.keys():
		_reserve_left[player_id] = float(_reserve_left[player_id]) - dt
		if float(_reserve_left[player_id]) <= GameConst.OBJECTIVE_EPSILON:
			expired.append(player_id)
	expired.sort()
	for player_id in expired:
		_reserve_left.erase(player_id)
		_ended[player_id] = true
		if _leader == player_id:
			promote_leader()
	return expired


func reserve_left(player_id: String) -> float:
	return float(_reserve_left.get(player_id, 0.0))


func is_reserved(player_id: String) -> bool:
	return _reserve_left.has(player_id)


func is_ended(player_id: String) -> bool:
	return _ended.has(player_id)


func is_online(player_id: String) -> bool:
	return _members.has(player_id) and not _reserve_left.has(player_id) and not _ended.has(player_id)


## Ausente = reservado ou com reserva encerrada. Ausente não age e não conta como sobrevivente.
func is_absent(player_id: String) -> bool:
	return _members.has(player_id) and not is_online(player_id)


func connected_members() -> Array[String]:
	var out: Array[String] = []
	for player_id in _members:
		if is_online(player_id):
			out.append(player_id)
	return out


## Líder = conectado mais antigo. Só troca se houver alguém conectado; sem ninguém, mantém o último.
func promote_leader() -> void:
	var best := ""
	for player_id in _members:
		if not is_online(player_id):
			continue
		if best == "" or int(_join_order[player_id]) < int(_join_order[best]):
			best = player_id
	if best != "":
		_leader = best


func set_boss_active(active: bool) -> void:
	_boss_active = active


func boss_active() -> bool:
	return _boss_active


## Reposição e expulsão são recusadas durante o chefe; fora dele, só a expulsão do líder.
func can_replace() -> bool:
	return not _boss_active and not _frozen


func expel(requester_id: String, target_id: String) -> bool:
	if _boss_active or requester_id != _leader or not _members.has(target_id) or target_id == requester_id:
		return false
	forget(target_id)
	return true


## Tira o participante do grupo (saída antes do congelamento ou expulsão). Líder passa ao conectado mais antigo.
func forget(player_id: String) -> void:
	_members.erase(player_id)
	_reserve_left.erase(player_id)
	_ended.erase(player_id)
	_restart_votes.erase(player_id)
	if _leader == player_id:
		_leader = ""
		promote_leader()


## Voto para reiniciar. Só participantes da lista inicial conectados votam.
## Devolve true quando há maioria absoluta da lista inicial (votos × 2 > total); zera os votos ao aprovar.
func vote_restart(player_id: String) -> bool:
	if not _initial.has(player_id) or not is_online(player_id):
		return false
	_restart_votes[player_id] = true
	if _restart_votes.size() * 2 > _initial.size():
		_restart_votes.clear()
		return true
	return false


func restart_votes() -> int:
	return _restart_votes.size()


## Visão para os clientes (evento party_state). Só dados de grupo; nada de estado de partida.
func describe() -> Dictionary:
	var rows: Array[Dictionary] = []
	for player_id in _members:
		rows.append({
			"id": player_id,
			"name": display_name(player_id),
			"state": _slot_state(player_id),
			"reserve_left": snappedf(reserve_left(player_id), 0.1),
		})
	return {
		"leader": _leader,
		"frozen": _frozen,
		"initial_count": initial_count(),
		"boss_active": _boss_active,
		"restart_votes": restart_votes(),
		"members": rows,
	}


func _slot_state(player_id: String) -> String:
	if _ended.has(player_id):
		return SLOT_STATE_ENDED
	if _reserve_left.has(player_id):
		return SLOT_STATE_RESERVED
	return SLOT_STATE_CONNECTED
