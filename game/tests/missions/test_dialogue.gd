extends TestCase
## Diálogo: falas por conta, cancelamento por alcance, legenda direcional.

const F = preload("res://tests/missions/mission_fixtures.gd")

var _bus_log: Array = []
var _subs: Array = []


func before_each() -> void:
	_bus_log.clear()
	_subs.clear()
	EventBus.dialogue_started.connect(_on_started)
	EventBus.dialogue_line.connect(_on_line)
	EventBus.dialogue_ended.connect(_on_ended)
	EventBus.subtitle.connect(_on_subtitle)


func after_each() -> void:
	EventBus.dialogue_started.disconnect(_on_started)
	EventBus.dialogue_line.disconnect(_on_line)
	EventBus.dialogue_ended.disconnect(_on_ended)
	EventBus.subtitle.disconnect(_on_subtitle)


func _on_started(npc: String) -> void:
	_bus_log.append("started:" + npc)


func _on_line(speaker: String, text: String) -> void:
	_bus_log.append("line:" + speaker + ":" + text)


func _on_ended(npc: String) -> void:
	_bus_log.append("ended:" + npc)


func _on_subtitle(text: String, direction: Vector3, duration: float) -> void:
	_subs.append({"text": text, "direction": direction, "duration": duration})


func _ctx(profile: MissionProfile, run_flags: Dictionary = {}, level: int = 1) -> Dictionary:
	var run := F.run_with({"c": profile})
	return run.tracker("c").dialogue_context(run_flags, level)


func _topic_for(npc: String, ctx: Dictionary) -> String:
	return String(DialogueRunner.select_topic(DialogueLibrary.load_npc(npc), ctx).get("id", ""))


func test_two_accounts_with_different_history_get_different_iara_lines() -> void:
	var novo := _ctx(MissionProfile.new())
	var veterano := _ctx(F.profile_with(["M01", "M02", "M03"]))
	var resgatou := _ctx(F.profile_with(["M01", "M02", "M03", "S01"]))
	check_eq(_topic_for("iara", novo), "recepcao_bussola", "novo recebe bússola")
	check_eq(_topic_for("iara", _ctx(F.profile_with(["M01"]))), "aponta_treino", "aponta o treino")
	check_eq(_topic_for("iara", veterano), "pos_treino", "veterano")
	check_eq(_topic_for("iara", resgatou), "reencontro", "reencontro após S01")
	check(_topic_for("iara", novo) != _topic_for("iara", resgatou), "contas distintas, falas distintas")


func test_runner_plays_lines_emits_bus_and_returns_intents() -> void:
	var r := DialogueRunner.new()
	var done: Array = []
	r.finished.connect(func(npc, completed, intents): done.append([npc, completed, intents]))
	check(r.start("iara", _ctx(MissionProfile.new())), "inicia")
	check(r.active, "ativo")
	check_eq(_bus_log[0], "started:iara", "dialogue_started")
	check(String(_bus_log[1]).begins_with("line:Iara:") and String(_bus_log[1]).contains("Desenhei essa ponte"),
		"primeira fala de referência (o gesto vem antes, em itálico)")
	# A primeira fala de Iara oferece escolhas: "Que casa?" (índice 1) segue sem marca.
	while r.active:
		if r.awaiting_choice:
			r.choose(1)
		elif not r.advance():
			break
	check(not r.active, "encerrou")
	check_eq(_bus_log[_bus_log.size() - 1], "ended:iara", "dialogue_ended")
	check_eq(done.size(), 1, "finished uma vez")
	check(done[0][1], "completo")
	check_eq(done[0][2][0]["type"], "talk_npc", "intent para o servidor")


func test_cancel_returns_control_without_intents() -> void:
	var r := DialogueRunner.new()
	var done: Array = []
	var returned: Array = []
	r.finished.connect(func(npc, completed, intents): done.append([completed, intents]))
	r.control_returned.connect(func(npc): returned.append(npc))
	r.start("iara", _ctx(MissionProfile.new()))
	r.cancel()
	check(not r.active, "inativo")
	check_eq(returned, ["iara"], "controle devolvido")
	check(not done[0][0] and done[0][1].is_empty(), "cancelado sem intents")
	check_eq(_bus_log[_bus_log.size() - 1], "ended:iara", "dialogue_ended no cancelamento")
	r.cancel()
	check_eq(returned.size(), 1, "cancelar de novo é inofensivo")


func test_range_check_cancels_when_player_walks_away() -> void:
	var r := DialogueRunner.new()
	r.start("iara", _ctx(MissionProfile.new()))
	var npc_pos := Vector3(10, 0, 0)
	check(r.check_range(Vector3(10, 0, 2), npc_pos), "dentro do alcance")
	check(r.active, "segue ativa")
	check(not r.check_range(Vector3(10, 0, DialogueRunner.MAX_RANGE + 0.5), npc_pos), "fora do alcance")
	check(not r.active, "cancelada ao sair")


func test_whistle_has_directional_subtitle() -> void:
	var ctx := _ctx(F.profile_with(["M01", "M02"]))
	var r := DialogueRunner.new()
	check(r.start("nilo", ctx, "assobio"), "assobio inicia")
	check_eq(_subs.size(), 1, "uma legenda")
	check(_subs[0]["direction"] != Vector3.ZERO, "legenda com direção")
	check(String(_subs[0]["text"]).contains("assobio"), "texto descreve o som")
	check(_subs[0]["duration"] > 0.0, "duração")


func test_nilo_bussola_memory_works_before_rescue_only() -> void:
	var antes := _ctx(F.profile_with(["M01"]))
	var r := DialogueRunner.new()
	check(r.start("nilo", antes, "memoria_bussola"), "memória antes do resgate")
	r.cancel()
	var depois := _ctx(F.profile_with(["M01", "M02", "M03", "S01"]))
	check(not r.start("nilo", depois, "memoria_bussola"), "não depois do resgate")
	var sem_bussola := _ctx(MissionProfile.new())
	check(not r.start("nilo", sem_bussola, "memoria_bussola"), "sem M01 não há memória")


func test_manual_topics_not_picked_automatically() -> void:
	var ctx := _ctx(F.profile_with(["M01"]))
	check_eq(_topic_for("nilo", ctx), "", "sem tópico automático antes da libertação")
	var livre := _ctx(F.profile_with(["M01"]), {"nilo_freed": true})
	check_eq(_topic_for("nilo", livre), "libertacao", "libertação só com confirmação do servidor")


func test_tain_bench_requires_level_5_and_uses_gestures() -> void:
	check_eq(_topic_for("tain", _ctx(MissionProfile.new(), {}, 4)), "ainda_nao", "nível 4")
	check_eq(_topic_for("tain", _ctx(MissionProfile.new(), {}, 5)), "bancada", "nível 5")
	var data := DialogueLibrary.load_npc("tain")
	for t in data["topics"]:
		for line in t["lines"]:
			check(String(line.get("gesture", "")) != "" and String(line.get("text", "")) != "",
				"gesto e texto em toda fala de Tain")


func test_salvia_is_future_sketch_and_does_not_start() -> void:
	var ctx := _ctx(F.profile_with(["M01", "M02", "M03", "M04", "M05"]))
	var r := DialogueRunner.new()
	check(not r.start("salvia", ctx), "desativada")
	check(not r.active, "sem conversa ativa")


func test_start_unknown_npc_fails_cleanly() -> void:
	var r := DialogueRunner.new()
	check(not r.start("fantasma", {}), "NPC sem dados")
	check(not r.active, "inativo")


func test_conditions_combinators() -> void:
	var ctx := {"missions": {"M01": "completed"}, "flags": {"x": true}, "run": {}, "level": 3}
	check(DialogueConditions.met({"flag": "x"}, ctx), "flag")
	check(not DialogueConditions.met({"not": {"flag": "x"}}, ctx), "not")
	check(DialogueConditions.met({"any": [{"flag": "y"}, {"level_min": 3}]}, ctx), "any")
	check(not DialogueConditions.met({"all": [{"flag": "x"}, {"level_min": 4}]}, ctx), "all")
	check(DialogueConditions.met({"mission": "M09", "is": "locked"}, ctx), "missão ausente = locked")


func test_dialogue_box_follows_event_bus() -> void:
	var box := DialogueBox.new()
	tree.root.add_child(box)
	check(not box.visible, "começa oculta")
	var r := DialogueRunner.new()
	r.start("iara", _ctx(MissionProfile.new()))
	check(box.visible, "visível durante a fala")
	r.cancel()
	box.finish_animations()  # a tela fecha com fusão curta
	check(not box.visible, "oculta ao terminar")
	box.queue_free()
