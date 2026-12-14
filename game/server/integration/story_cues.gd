class_name StoryCues
extends RefCounted
## Gatilhos de história do Ato I (Integração). Traduz marcos de missão em pedidos de apresentação
## que o cliente recebe pela rede e repassa ao EventBus:
##   - entrar com M00 pendente: prologue_requested e chapter_started(1) (o cliente toca o prólogo e
##     depois a abertura do capítulo 1);
##   - M03, M04, M05 e M06 disponíveis: chapter_started(2..5), com título (cartão e abertura no cliente).
##     A fala de Anil de M06 é a própria conversa no farol (tópico cap5_conversa), não narração extra.
## Só envia pedidos de apresentação; nenhuma regra de missão mora aqui.
## O farol e Anil são pontos da sala de prova (MissionSystem), até o farol ter sala própria.
## prologue_on_join é desligado por padrão (testes e cenas de demonstração não abrem o prólogo);
## a produção (main.tscn) e o cenário ato1_sequencia ligam.

const EV_CHAPTER := "chapter_started"
const EV_PROLOGUE := "prologue_requested"
const EV_DIALOGUE_TOPIC := "dialogue_topic_requested"
const SALVIA_ID := "salvia"
const SALVIA_TOPIC_AFTER_TOLL := "primeiro_toque"   # tópico de Sálvia depois do primeiro toque (M05 concluída)
const CHAPTER_ONE_NUMBER := 1
const CHAPTER_ONE_TITLE := "O cais que mudou de lugar"

## Missão que abre um capítulo -> [número, título]. Abre quando a missão fica disponível.
const CHAPTER_BY_MISSION := {
	MissionIds.M03: [2, "Templo das Marés"],
	MissionIds.M04: [3, "A ponte e o Cervo"],
	MissionIds.M05: [4, "O primeiro toque"],
	MissionIds.M06: [5, "A luz do farol"],
}

## Liga o prólogo ao primeiro sinal de entrada. Padrão desligado (ver o cabeçalho).
static var prologue_on_join: bool = false
## Fluxo do Ato I ligado (só main.tscn e o cenário ato1_sequencia). Fora dele, nenhum gatilho de história dispara:
## nada de cartão, narração, céu ou tópico em cenário de teste. Ver também TempleSystem e CervoSystem.
static var linked: bool = false

var _session: NetSession
var _missions: MissionSystem


func _init(session: NetSession, missions: MissionSystem) -> void:
	_session = session
	_missions = missions
	session.player_joined.connect(_on_player_joined)
	missions.mission_moved.connect(_on_mission_moved)


func _on_player_joined(player_id: String) -> void:
	if not linked or not prologue_on_join:
		return
	if _missions.state_of(player_id, MissionIds.M00) == MissionIds.STATE_COMPLETED:
		return
	_session.send_event(player_id, EV_PROLOGUE, {})
	_session.send_event(player_id, EV_CHAPTER, {"number": CHAPTER_ONE_NUMBER, "title": CHAPTER_ONE_TITLE})


func _on_mission_moved(player_id: String, mission_id: String, state: String) -> void:
	if not linked:
		return
	if state == MissionIds.STATE_AVAILABLE and CHAPTER_BY_MISSION.has(mission_id):
		var chapter: Array = CHAPTER_BY_MISSION[mission_id]
		_session.send_event(player_id, EV_CHAPTER, {"number": chapter[0], "title": chapter[1]})
	if mission_id == MissionIds.M05 and state == MissionIds.STATE_COMPLETED:
		_session.send_event(player_id, EV_DIALOGUE_TOPIC, {"npc_id": SALVIA_ID, "topic_id": SALVIA_TOPIC_AFTER_TOLL})
