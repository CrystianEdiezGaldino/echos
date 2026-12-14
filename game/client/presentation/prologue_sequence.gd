class_name PrologueSequence
extends Node
## Prólogo só como apresentação: tela preta com som de mar, narração de Anil (E avança), a tela
## se desfaz em aguada das bordas para dentro até papel branco e entra o cartão do Capítulo 1.
## Não decide nada de jogo: a cena do prólogo (M00) é de outra frente, que dispara prologue_requested.

signal finished

var running: bool = false


## Roda a sequência sobre a camada de narração. Corrotina: quem chama pode dar await em finished.
func run(layer: NarrationLayer) -> void:
	running = true
	layer.show_black(true)
	layer.sea.start(NarrationTiming.SEA_FADE_IN_SECONDS)
	await get_tree().create_timer(NarrationTiming.PROLOGUE_BLACK_HOLD_SECONDS).timeout
	layer.player.play(NarrationTiming.PROLOGUE_TOPIC)
	await layer.player.finished
	var dissolve := layer.veil.dissolve(NarrationTiming.DISSOLVE_SECONDS)
	await dissolve.finished
	layer.show_black(false)
	await get_tree().create_timer(NarrationTiming.AFTER_DISSOLVE_SECONDS).timeout
	layer.sea.stop(NarrationTiming.SEA_FADE_OUT_SECONDS)
	EventBus.chapter_card_requested.emit(NarrationTiming.PROLOGUE_CHAPTER, NarrationPlayer.chapter_title(NarrationTiming.PROLOGUE_CHAPTER))
	await layer.card.finished
	layer.veil.reset()
	running = false
	finished.emit()
