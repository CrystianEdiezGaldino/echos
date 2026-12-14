extends TestCase
## Narração: dados de anil.json, legenda de papel (sem caixa), avanço com E, cartão de capítulo pelo
## EventBus, véu de aguada (progresso), som de mar em laço e a sequência do prólogo de ponta a ponta.

const TOPICS_ATO_I := ["cap1_abertura", "cap2_abertura", "cap3_abertura", "cap4_abertura", "cap5_abertura"]

var box: DialogueBox
var layer: NarrationLayer


func before_each() -> void:
	box = DialogueBox.new()
	tree.root.add_child(box)
	layer = box.narration()


func after_each() -> void:
	box.queue_free()


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	tree.root.push_input(ev)


func _release_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = false
	tree.root.push_input(ev)


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func test_anil_json_tem_prologo_e_aberturas_do_ato_i() -> void:
	var data := DialogueLibrary.load_npc("anil")
	check_eq(String(data.get("speaker_kind", "")), "narrador", "anil.json é narrador")
	var ids: Array = []
	for t in data.get("topics", []):
		ids.append(String((t as Dictionary).get("id", "")))
		check((t as Dictionary).get("lines", []).size() > 0, "tópico com falas: %s" % str(t.get("id")))
	check(ids.has("prologo"), "tem prólogo")
	for id in TOPICS_ATO_I:
		check(ids.has(id), "tem abertura %s" % id)
	check(ids.has("cap3_cervo") and ids.has("cap5_conversa"), "tem falas de narração do cap. 3 e do cap. 5")


func test_prologo_tem_as_tres_falas_do_doc() -> void:
	var data := DialogueLibrary.load_npc("anil")
	var lines := _lines_of(data, "prologo")
	check_eq(lines.size(), 3, "três falas no prólogo")
	check_eq(String(lines[0].get("text", "")), "Todo sino de Orla tem duas vozes.", "primeira fala do prólogo")


func test_titulos_dos_cartoes_batem_com_o_roteiro() -> void:
	check_eq(NarrationPlayer.chapter_title(1), "O cais que mudou de lugar", "cap. 1")
	check_eq(NarrationPlayer.chapter_title(3), "A ponte e o Cervo", "cap. 3")
	check_eq(NarrationPlayer.chapter_title(9), "", "capítulo sem cartão em anil.json é vazio")


func test_narracao_nao_abre_a_caixa_de_dialogo() -> void:
	check(layer.player.play("cap2_abertura"), "toca o tópico")
	check(not box.is_open(), "a caixa de diálogo continua fechada")
	check(not box.visible, "caixa invisível")
	check(layer.legend.is_showing(), "a legenda de papel aparece")
	check_eq(layer.legend.current_text(), "O templo guarda água. A água guarda o resto.", "texto da legenda")
	layer.player.runner.cancel()


func test_e_completa_a_letra_e_depois_avanca() -> void:
	var done: Array = []
	layer.player.finished.connect(func(id: String) -> void: done.append(id))
	check(layer.player.play("prologo"), "toca o prólogo")
	check(layer.legend.is_typing(), "escrevendo a primeira fala")
	_press_interact()
	check(not layer.legend.is_typing(), "E completa a letra")
	check(layer.player.runner.current_line().get("text", "") == "Todo sino de Orla tem duas vozes.", "E não avançou ainda")
	_release_interact()
	await _wait(0.05)
	_press_interact()
	check(layer.player.runner.current_line().get("text", "") == "Naquele dia, este não teve nenhuma.", "E seguinte avança")
	_release_interact()
	var guard := 0
	while layer.player.is_playing() and guard < 10:
		layer.player.advance()
		guard += 1
	check(done == ["prologo"], "fim do tópico emite finished com o id")
	check(not layer.legend.is_showing(), "legenda sai ao fim")
	check(not layer.player.is_playing(), "narração terminou")


func test_cartao_do_capitulo_pelo_eventbus() -> void:
	EventBus.chapter_card_requested.emit(1, "O cais que mudou de lugar")
	check(layer.card.is_showing(), "cartão entrou")
	check_eq(layer.card.label_text(), "Capítulo 1 · O cais que mudou de lugar", "texto do cartão")


func test_veu_de_aguada_aceita_progresso() -> void:
	var veil := DissolveVeil.new()
	tree.root.add_child(veil)
	veil.progress = 0.4
	check_near(float((veil.material as ShaderMaterial).get_shader_parameter("progress")), 0.4, 0.0001, "progresso 0,4")
	veil.progress = 3.0
	check_eq(veil.progress, 1.0, "progresso limitado a 1")
	veil.reset()
	check(not veil.visible and veil.progress == 0.0, "reset esconde o véu")
	veil.queue_free()


func test_som_do_mar_fecha_o_laco() -> void:
	var stream := SeaAmbience.build_stream()
	check_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "laço para frente")
	var data := stream.data
	var samples := data.size() / 2
	check_eq(stream.loop_end, samples, "laço cobre o áudio inteiro")
	check_eq(samples, int(SeaAmbience.MIX_RATE * SeaAmbience.LOOP_SECONDS), "duração do laço")
	var peak := 0
	var max_step := 0
	var prev := 0
	for i in samples:
		var v := data.decode_s16(i * 2)
		peak = maxi(peak, absi(v))
		if i > 0:
			max_step = maxi(max_step, absi(v - prev))
		prev = v
	check(peak > 3000 and peak <= 32767, "volume audível e sem estouro (pico %d)" % peak)
	var wrap_step := absi(data.decode_s16(0) - prev)
	check(wrap_step <= max_step, "emenda do laço sem salto maior que o resto")


func test_prologo_sequencia_completa() -> void:
	var finished_flag := {"done": false}
	layer.prologue.finished.connect(func() -> void: finished_flag["done"] = true)
	EventBus.prologue_requested.emit()
	check(layer.prologue_running(), "prólogo começou")
	await _wait(NarrationTiming.PROLOGUE_BLACK_HOLD_SECONDS + 0.2)
	check(layer.player.is_playing(), "narração do prólogo tocando")
	check(layer.sea.is_playing(), "som de mar tocando")
	var guard := 0
	while layer.player.is_playing() and guard < 40:
		layer.player.advance()
		await _wait(0.05)
		guard += 1
	await _wait(NarrationTiming.DISSOLVE_SECONDS + NarrationTiming.AFTER_DISSOLVE_SECONDS + 0.3)
	check(layer.card.is_showing(), "cartão do capítulo 1 entrou depois do papel")
	check_eq(layer.card.label_text(), "Capítulo 1 · O cais que mudou de lugar", "cartão do prólogo")
	await _wait(NarrationTiming.CARD_FADE_SECONDS * 2.0 + NarrationTiming.CARD_HOLD_SECONDS + 0.5)
	check(finished_flag["done"], "sequência termina com o sinal finished")
	check(not layer.prologue_running(), "não está mais rodando")
	check(not layer.veil.visible, "véu removido no fim")


func _lines_of(data: Dictionary, id: String) -> Array:
	for t in data.get("topics", []):
		if String((t as Dictionary).get("id", "")) == id:
			return (t as Dictionary).get("lines", []) as Array
	return []


func test_corpo_da_legenda_escala_com_a_tela() -> void:
	check(NarrationLegend.font_size_for(1080.0) >= 30, "corpo ≥ 30 px a 1080p")
	check(NarrationLegend.font_size_for(720.0) >= 20, "corpo legível a 720p")
	check(NarrationLegend.font_size_for(2160.0) > NarrationLegend.font_size_for(1080.0), "cresce com a tela")


func test_cartao_sobre_o_jogo_usa_faixa_e_nao_papel_inteiro() -> void:
	EventBus.chapter_card_requested.emit(2, "Templo das Marés")
	check(layer.card.is_showing(), "cartão entrou")
	check(not layer.card.is_full_paper(), "sobre o jogo: só faixa de papel atrás do título")
	check_eq(layer.card.label_text(), "Capítulo 2 · Templo das Marés", "texto do cartão de capítulo 2")
