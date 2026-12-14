extends CenaCenario
## Cenário "narrador": prólogo (tela preta, som de mar, narração de Anil, aguada das bordas, cartão do
## Capítulo 1), depois a abertura do capítulo 1 e o cartão do capítulo 2 com a abertura dele. Tudo pelo
## EventBus, como as outras frentes vão disparar. O avanço é um E sintético a cada 1 s livre de digitação.


func build(cena: CenaTeste) -> void:
	cena.add_child(NarradorDirector.new())


## Dirige a sequência com o EventBus e aperta E quando a legenda termina de escrever.
class NarradorDirector extends Node:
	const FIRST_CUE_SECONDS := 1.5
	const PRESS_GAP_SECONDS := 1.0
	const BETWEEN_SECONDS := 1.5
	const CHAPTER_TWO := 2
	const CHAPTER_TWO_TITLE := "Templo das Marés"

	var _layer: NarrationLayer
	var _phase := 0
	var _clock := 0.0
	var _since_press := 0.0
	var _wait := 0.0
	var _seen := false

	func _process(delta: float) -> void:
		_clock += delta
		_since_press += delta
		if _layer == null:
			_layer = get_tree().get_first_node_in_group(NarrationLayer.GROUP) as NarrationLayer
			return
		if _layer.player.is_playing() and not _layer.legend.is_typing() and _since_press >= PRESS_GAP_SECONDS:
			_since_press = 0.0
			_press_interact()
		_step(delta)

	func _step(delta: float) -> void:
		match _phase:
			0:
				if _clock >= FIRST_CUE_SECONDS:
					print("[narrador] prólogo")
					EventBus.prologue_requested.emit()
					_next_phase()
			1:
				if _layer.prologue_running():
					_seen = true
				elif _seen:
					print("[narrador] prólogo terminou; cartão do capítulo 1 lido")
					_next_phase()
			2:
				if _pause(delta, BETWEEN_SECONDS):
					print("[narrador] abertura do capítulo 1")
					EventBus.narration_requested.emit("cap1_abertura")
					_next_phase()
			3:
				_wait_for_narration_end()
			4:
				if _pause(delta, BETWEEN_SECONDS):
					print("[narrador] cartão do capítulo %d" % CHAPTER_TWO)
					EventBus.chapter_card_requested.emit(CHAPTER_TWO, CHAPTER_TWO_TITLE)
					_next_phase()
			5:
				if _layer.card.is_showing():
					_seen = true
				elif _seen:
					print("[narrador] cartão do capítulo 2 saiu")
					_next_phase()
			6:
				if _pause(delta, BETWEEN_SECONDS):
					print("[narrador] abertura do capítulo 2")
					EventBus.narration_requested.emit("cap2_abertura")
					_next_phase()
			7:
				_wait_for_narration_end()
			_:
				pass

	func _wait_for_narration_end() -> void:
		if _layer.player.is_playing():
			_seen = true
		elif _seen:
			print("[narrador] fim da demonstração")
			_next_phase()

	func _pause(delta: float, seconds: float) -> bool:
		_wait += delta
		if _wait < seconds:
			return false
		_wait = 0.0
		return true

	func _next_phase() -> void:
		_phase += 1
		_seen = false
		_wait = 0.0

	func _press_interact() -> void:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		get_tree().root.push_input(ev)
