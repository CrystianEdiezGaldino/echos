class_name NarrationLayer
extends Control
## Camada da narração: legenda de papel, véu de aguada, cartão de capítulo, som de mar e prólogo.
## Montada pelo DialogueBox numa CanvasLayer própria (NarrationTiming.LAYER), acima do HUD, e
## independente da visibilidade da caixa de diálogo. Escuta o EventBus:
##   narration_requested(topic_id)            toca um tópico de anil.json
##   chapter_card_requested(number, title)    mostra o cartão "Capítulo N · Título"
##   prologue_requested()                     sequência do prólogo

const LAYER := NarrationTiming.LAYER
const GROUP := "narracao"

var legend: NarrationLegend
var player: NarrationPlayer
var card: ChapterCard
var veil: DissolveVeil
var sea: SeaAmbience
var prologue: PrologueSequence
var _black: ColorRect
var _prologue_busy: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_to_group(GROUP)
	_black = ColorRect.new()
	_black.color = NarrationTiming.BLACK_COLOR
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.visible = false
	add_child(_black)
	veil = DissolveVeil.new()
	add_child(veil)
	legend = NarrationLegend.new()
	add_child(legend)
	player = NarrationPlayer.new()
	add_child(player)
	player.setup(legend)
	card = ChapterCard.new()
	add_child(card)
	sea = SeaAmbience.new()
	add_child(sea)
	prologue = PrologueSequence.new()
	add_child(prologue)
	EventBus.narration_requested.connect(_on_narration_requested)
	EventBus.chapter_card_requested.connect(_on_card_requested)
	EventBus.prologue_requested.connect(_on_prologue_requested)


func show_black(on: bool) -> void:
	_black.visible = on


func prologue_running() -> bool:
	return _prologue_busy


func _on_narration_requested(topic_id: String) -> void:
	player.play(topic_id)


func _on_card_requested(number: int, title: String) -> void:
	# Papel inteiro só quando a sequência do prólogo já está sobre papel; no jogo, faixa atrás do título.
	card.show_chapter(number, title, _prologue_busy or veil.visible)


func _on_prologue_requested() -> void:
	if _prologue_busy:
		return
	_prologue_busy = true
	await prologue.run(self)
	_prologue_busy = false
