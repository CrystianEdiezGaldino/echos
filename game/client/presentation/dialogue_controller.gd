class_name DialogueController
extends Node
## Conversa com a Iara no cliente. E com o alvo "npc_iara" inicia; E de novo avança.
## O roteiro (DialogueRunner) escolhe a fala pelo contexto que o servidor enviou. Ao terminar,
## pede o que a conversa oferece (intent talk_npc); quem confirma é o servidor (distância e regra).

const NPC_TARGET := "npc_iara"
const NPC_ID := "iara"

var local: LocalPlayer
var runner := DialogueRunner.new()
var target_id := ""
var context: Dictionary = {}


func _ready() -> void:
	EventBus.interact_target_changed.connect(_on_target_changed)
	EventBus.mission_context_changed.connect(_on_context_changed)
	EventBus.dialogue_topic_requested.connect(_on_topic_requested)
	runner.finished.connect(_on_finished)
	runner.choice_made.connect(_on_choice_made)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or event.is_echo():
		return
	if runner.active:
		advance()
	elif target_id == NPC_TARGET:
		begin()


## Inicia a conversa com a Iara. Falso se não há contexto de missão ainda ou sem fala para ela.
func begin() -> bool:
	if runner.active or context.is_empty():
		return false
	var started := runner.start(NPC_ID, context)
	_freeze()
	return started


func advance() -> void:
	if runner.active:
		runner.advance()


func _physics_process(_delta: float) -> void:
	if runner.active and local != null:
		if runner.npc_id == NPC_ID:
			runner.check_range(local.prediction.sim.position, GameConst.IARA_POS)
		_freeze()


## Escolha com marca de história (campo "flag" da fala): o cliente só pede ao servidor, que grava.
## A marca precisa estar na lista fechada MissionIds.STORY_FLAGS; fora dela, nada é enviado.
func _on_choice_made(_npc: String, _index: int, choice: Dictionary) -> void:
	var flag := str(choice.get("flag", ""))
	if flag == "" or local == null:
		return
	if not MissionIds.STORY_FLAGS.has(flag):
		push_warning("DialogueController: marca fora da lista '%s'" % flag)
		return
	local.queue_external_intent(MissionIds.STORY_CHOICE_PREFIX + flag)


## Conversa com um tópico pedido pelo servidor (ex.: Sálvia depois do primeiro toque). Sem NPC na cena,
## não cancela por distância. Não começa se já há conversa ativa.
func _on_topic_requested(npc_id: String, topic_id: String) -> void:
	_start_topic.call_deferred(npc_id, topic_id)


## Abre o tópico no fim do quadro: o contexto que confirma a missão chega no mesmo lote de rede.
func _start_topic(npc_id: String, topic_id: String) -> void:
	if runner.active:
		return
	if runner.start(npc_id, context, topic_id):
		_freeze()


func _on_target_changed(id: String, _label: String, _name: String) -> void:
	target_id = id


func _on_context_changed(ctx: Dictionary) -> void:
	context = ctx


func _on_finished(_npc: String, _completed: bool, intents: Array) -> void:
	_freeze()
	if local == null:
		return
	for item in intents:
		if str((item as Dictionary).get("type", "")) == "talk_npc":
			local.queue_external_intent(MissionIds.EV_TALK_NPC)


func _freeze() -> void:
	if local != null:
		local.frozen = runner.active
