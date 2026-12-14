class_name RewardSummaryBridge
extends Node
## Liga o resumo de recompensa do servidor (EventBus.reward_summary) à tela de resumo do UiFlow,
## pelo lado da apresentação. A tela recebe um barramento próprio; este adaptador traduz etapas
## concluídas e itens do capítulo para o texto do diário. Nada aqui concede recompensa.
## Só abre a tela quando há etapa concluída ou item com nome: o servidor também manda resumos vazios
## (concessões de entrada), que não podem cobrir a cena. A tela de resumo do UiFlow foi escrita para
## conchas, fragmentos, passe e conta; esses campos ficam sem valor até a tela aceitar o resumo do capítulo.

const JOURNAL_KEY := "journal"
const STAGE_LINE := "Etapa concluída: %s"
const ITEM_LINE := "Item recebido: %s"
const EMPTY_LINE := "Nada novo nesta etapa."

## Barramento que a tela escuta: só carrega o sinal reward_summary.
class LocalBus extends Node:
	signal reward_summary(summary: Dictionary)

var _bus := LocalBus.new()
var _flow: UiFlow


func _ready() -> void:
	add_child(_bus)
	var layer := CanvasLayer.new()
	add_child(layer)
	_flow = UiFlow.new(_bus)
	layer.add_child(_flow)
	_flow.go("playing")
	_flow.return_to_port_requested.connect(_hide_screen, CONNECT_DEFERRED)
	EventBus.reward_summary.connect(_on_reward_summary)


func _on_reward_summary(data: Dictionary) -> void:
	if not has_news(data):
		return
	_bus.reward_summary.emit({JOURNAL_KEY: journal_text(data)})


func _hide_screen() -> void:
	_flow.go("playing")


## Há algo a mostrar: uma etapa ou um item com nome. Resumos vazios são ignorados.
static func has_news(data: Dictionary) -> bool:
	for stage in data.get("stages", []):
		if str((stage as Dictionary).get("stage", "")) != "":
			return true
	for item in data.get("rewards", []):
		if str((item as Dictionary).get("id", "")) != "":
			return true
	return false


## Texto do diário a partir do resumo do servidor (etapas e itens; sem valores de moeda).
static func journal_text(data: Dictionary) -> String:
	var lines := PackedStringArray()
	for stage in data.get("stages", []):
		var name := str((stage as Dictionary).get("stage", ""))
		if name != "":
			lines.append(STAGE_LINE % name)
	for item in data.get("rewards", []):
		var item_id := str((item as Dictionary).get("id", ""))
		if item_id != "":
			lines.append(ITEM_LINE % item_id)
	if lines.is_empty():
		lines.append(EMPTY_LINE)
	return "\n".join(lines)
