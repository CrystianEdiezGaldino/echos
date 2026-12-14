extends TestCase
## Escolhas no roteiro: seleção, sinal, `next` para fala ou tópico, fim e condições.

const Fx = preload("res://tests/dialogue/dialogue_fixture.gd")

var _metas: Array = []
var _lines: Array = []


func before_each() -> void:
	Fx.register()
	_metas.clear()
	_lines.clear()
	EventBus.dialogue_line_meta.connect(_on_meta)
	EventBus.dialogue_line.connect(_on_line)


func after_each() -> void:
	EventBus.dialogue_line_meta.disconnect(_on_meta)
	EventBus.dialogue_line.disconnect(_on_line)
	Fx.unregister()


func _on_meta(meta: Dictionary) -> void:
	_metas.append(meta)


func _on_line(_speaker: String, text: String) -> void:
	_lines.append(text)


func _at_question(flags: Dictionary = {}) -> DialogueRunner:
	var r := DialogueRunner.new()
	check(r.start(Fx.KEY, Fx.ctx(flags)), "inicia")
	r.advance()
	return r


func test_question_waits_for_choice() -> void:
	var r := _at_question()
	check(r.awaiting_choice, "escolha pendente")
	check_eq(r.current_choices().size(), 3, "condição esconde a escolha da bússola")
	var meta: Dictionary = _metas[_metas.size() - 1]
	check_eq((meta["choices"] as Array).size(), 3, "escolhas saem no meta")
	check_eq(meta["choices"][1]["check"]["skill"], "Furtividade", "teste vai junto para a etiqueta")
	check(r.advance(), "advance não encerra")
	check_eq(_lines[_lines.size() - 1], "Por onde?", "advance não pula a pergunta")
	check(not r.choose(7), "índice inválido recusado")
	check(r.awaiting_choice, "segue pendente após índice inválido")
	r.cancel()


func test_choice_emits_signal_and_jumps_to_line() -> void:
	var r := _at_question()
	var made: Array = []
	r.choice_made.connect(func(npc, index, choice): made.append([npc, index, choice]))
	check(r.choose(0), "escolhe")
	check_eq(made.size(), 1, "choice_made uma vez")
	check_eq(made[0][1], 0, "índice")
	check_eq(made[0][2]["text"], "Pelo cais.", "escolha completa no sinal")
	check_eq(_lines[_lines.size() - 1], "O cais, então.", "next pula para a fala 'cais'")
	check(not r.awaiting_choice, "sem escolha pendente")
	check(not r.advance(), "termina depois da última fala")


func test_choice_next_topic_switches_speaker_and_adds_intents() -> void:
	var r := _at_question()
	var done: Array = []
	r.finished.connect(func(_npc, completed, intents): done.append([completed, intents]))
	r.choose(1)
	var meta: Dictionary = _metas[_metas.size() - 1]
	check_eq(r.topic_id, "telhados", "entrou no tópico do next")
	check_eq(meta["speaker_kind"], "mob", "falante inimigo")
	check_eq(meta["speaker_id"], "vigia_ordem", "id do falante")
	check_eq(meta["expression"], "bravo", "expressão")
	r.advance()
	check(done[0][0], "concluída")
	var types: Array = (done[0][1] as Array).map(func(i): return i["type"])
	check(types.has("talk_npc") and types.has("teste_extra"), "intents dos dois tópicos")


func test_end_choice_closes_and_empty_next_continues() -> void:
	var r := _at_question()
	var done: Array = []
	r.finished.connect(func(_npc, completed, _intents): done.append(completed))
	r.choose(2)
	check(not r.active, "_fim encerra")
	check_eq(done, [true], "encerra como concluída")
	var r2 := _at_question({"tem_bussola": true})
	check_eq(r2.current_choices().size(), 4, "flag mostra a escolha da bússola")
	r2.choose(2)
	check_eq(_lines[_lines.size() - 1], "Depois da pergunta.", "next vazio segue para a fala seguinte")
	r2.cancel()


func test_choice_from_event_bus_and_disconnect_on_end() -> void:
	var r := _at_question()
	var made: Array = []
	r.choice_made.connect(func(_npc, index, _choice): made.append(index))
	EventBus.dialogue_choice_picked.emit(0)
	check_eq(made, [0], "escolha via EventBus")
	r.advance()
	check(not r.active, "terminou")
	check(not EventBus.dialogue_choice_picked.is_connected(r._on_choice_picked), "desligado do EventBus ao terminar")


func test_meta_defaults_for_real_npc() -> void:
	var r := DialogueRunner.new()
	var ctx := {"missions": {"M01": "available"}, "flags": {}, "run": {}, "level": 1}
	check(r.start("iara", ctx), "Iara inicia")
	var meta: Dictionary = _metas[0]
	check_eq(meta["speaker_id"], "iara", "id vem de npc_id")
	check_eq(meta["speaker_kind"], "npc", "padrão npc")
	check_eq((meta["choices"] as Array)[0]["text"], "Eu já vi este dia.", "a Iara oferece a escolha que grava a marca")
	check(r.awaiting_choice, "a escolha fica pendente até o jogador responder")
	r.cancel()


func test_portrait_paths_follow_convention() -> void:
	var paths := DialoguePortraits.candidates("npc", "iara", "bravo")
	check_eq(paths[0], "res://client/dialogue/portraits/npc/iara_bravo.png", "expressão primeiro")
	check_eq(paths[1], "res://client/dialogue/portraits/npc/iara.png", "depois o neutro")
	check_eq(DialoguePortraits.candidates("mob", "vigia", "")[0], "res://client/dialogue/portraits/mob/vigia.png", "inimigo")
	check_eq(DialoguePortraits.resolve("npc", "iara", "bravo"), "res://client/dialogue/portraits/npc/iara.png",
		"sem a expressão cai no neutro")
	check_eq(DialoguePortraits.resolve("mob", "nao_existe", ""), "", "ausente devolve vazio")
	check_eq(DialoguePortraits.candidates("mob", "../x", "").size(), 0, "id inválido não vira caminho")
