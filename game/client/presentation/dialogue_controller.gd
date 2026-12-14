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
	runner.finished.connect(_on_finished)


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
		runner.check_range(local.prediction.sim.position, GameConst.IARA_POS)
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
