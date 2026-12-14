extends TestCase
## Ligações do Ato I no cliente: a ponte de rede repassa os pedidos do servidor ao EventBus; escolha de
## diálogo com marca vira pedido "story_choice"; tópico da Sálvia abre a conversa; o relógio mostra o
## tempo e os avisos; o diretor põe o cartão e a narração de cada capítulo em ordem.

const WAIT_SECONDS := 15.0


func test_completed_mission_opens_its_island_on_the_event_bus() -> void:
	var bridge := NetEventBridge.new()
	var opened: Array = []
	var on_island := func(island_id: String) -> void: opened.append(island_id)
	EventBus.island_completed.connect(on_island)
	bridge.on_event("mission_state_changed", {"mission_id": "M01", "state": "completed"})
	bridge.on_event("mission_state_changed", {"mission_id": "M03", "state": "available"})
	bridge.on_event("mission_state_changed", {"mission_id": "M02", "state": "completed"})
	bridge.on_event("mission_state_changed", {"mission_id": "M06", "state": "completed"})
	EventBus.island_completed.disconnect(on_island)
	bridge.free()
	check_eq(opened, [GameConst.ISLAND_PORTO, GameConst.ISLAND_FAROL],
		"só missões de ilha concluídas abrem a ilha (M01 e M03 ainda não)")


## Narração fora de conversa avança sozinha (sem E) e some quando um perigo aparece.
func test_narration_advances_alone_and_stops_at_danger() -> void:
	var legend := NarrationLegend.new()
	var player := NarrationPlayer.new()
	tree.root.add_child(legend)
	tree.root.add_child(player)
	player.setup(legend)
	check(player.play("cap3_cervo"), "tópico da máscara começa")
	var first := String((player.runner.current_line() as Dictionary).get("text", ""))
	var moved := await _wait_for(func() -> bool:
		return not player.is_playing() or String((player.runner.current_line() as Dictionary).get("text", "")) != first,
		WAIT_SECONDS)
	check(moved, "a fala avança sozinha pelo tempo de leitura, sem E")
	check(player.play("cap3_cervo"), "tópico recomeça")
	EventBus.danger_warning.emit("aviso_teste", "rect", {}, 1.0)
	check(not player.is_playing(), "aviso de perigo encerra a narração")
	player.queue_free()
	legend.queue_free()


func _wait_for(condition: Callable, seconds: float) -> bool:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < seconds * 1000.0:
		if condition.call():
			return true
		await tree.process_frame
	return condition.call()


func test_bridge_passes_each_story_event_to_the_event_bus() -> void:
	var bridge := NetEventBridge.new()
	var seen := {}
	var on_timer := func(v: float) -> void: seen["timer"] = v
	var on_warning := func(v: float) -> void: seen["warning"] = v
	var on_expired := func() -> void: seen["expired"] = true
	var on_sky := func(state: int, seconds: float) -> void: seen["sky"] = [state, seconds]
	var on_narration := func(topic: String) -> void: seen["narration"] = topic
	var on_prologue := func() -> void: seen["prologue"] = true
	var on_chapter := func(number: int, title: String) -> void: seen["chapter"] = [number, title]
	var on_topic := func(npc: String, topic: String) -> void: seen["topic"] = [npc, topic]
	EventBus.expedition_timer_changed.connect(on_timer)
	EventBus.expedition_timer_warning.connect(on_warning)
	EventBus.expedition_expired.connect(on_expired)
	EventBus.sky_state_requested.connect(on_sky)
	EventBus.narration_requested.connect(on_narration)
	EventBus.prologue_requested.connect(on_prologue)
	EventBus.chapter_started.connect(on_chapter)
	EventBus.dialogue_topic_requested.connect(on_topic)
	bridge.on_event("expedition_timer_changed", {"seconds_left": 90.0})
	bridge.on_event("expedition_timer_warning", {"seconds_left": 30.0})
	bridge.on_event("expedition_expired", {})
	bridge.on_event("sky_state_requested", {"state": 2, "seconds": 3.0})
	bridge.on_event("narration_requested", {"topic_id": "cap3_cervo"})
	bridge.on_event("prologue_requested", {})
	bridge.on_event("chapter_started", {"number": 4, "title": "O primeiro toque"})
	bridge.on_event("dialogue_topic_requested", {"npc_id": "salvia", "topic_id": "primeiro_toque"})
	EventBus.expedition_timer_changed.disconnect(on_timer)
	EventBus.expedition_timer_warning.disconnect(on_warning)
	EventBus.expedition_expired.disconnect(on_expired)
	EventBus.sky_state_requested.disconnect(on_sky)
	EventBus.narration_requested.disconnect(on_narration)
	EventBus.prologue_requested.disconnect(on_prologue)
	EventBus.chapter_started.disconnect(on_chapter)
	EventBus.dialogue_topic_requested.disconnect(on_topic)
	bridge.free()
	check_eq(seen.get("timer"), 90.0, "relógio chega ao EventBus")
	check_eq(seen.get("warning"), 30.0, "aviso de 30 s chega")
	check(seen.get("expired", false), "zerar o relógio chega")
	check_eq(seen.get("sky"), [2, 3.0], "troca de céu chega com estado e segundos")
	check_eq(seen.get("narration"), "cap3_cervo", "narração pedida pelo servidor")
	check(seen.get("prologue", false), "prólogo chega")
	check_eq(seen.get("chapter"), [4, "O primeiro toque"], "capítulo iniciado chega com título")
	check_eq(seen.get("topic"), ["salvia", "primeiro_toque"], "tópico da Sálvia chega")


func test_choice_with_flag_queues_the_story_request() -> void:
	var ctrl := DialogueController.new()
	ctrl._ready()
	var local := LocalPlayer.new()
	ctrl.local = local
	ctrl.runner.start("iara", {"missions": {"M01": "available"}})
	check(ctrl.runner.awaiting_choice, "a primeira fala da Iara tem escolhas")
	check(ctrl.runner.choose(0), "escolha 0 aceita")
	check_eq(local._next_intent(), MissionIds.STORY_CHOICE_PREFIX + "contou_iara", "pedido de marca enviado")
	ctrl.runner.cancel()
	ctrl.free()
	local.free()


func test_choice_with_unknown_flag_sends_nothing() -> void:
	var ctrl := DialogueController.new()
	var local := LocalPlayer.new()
	ctrl.local = local
	ctrl._on_choice_made("iara", 0, {"flag": "marca_inventada"})
	check(not local._next_intent().begins_with(MissionIds.STORY_CHOICE_PREFIX), "marca fora da lista não vai ao servidor")
	ctrl.free()
	local.free()


func test_salvia_topic_opens_after_m05_without_an_npc_in_range() -> void:
	var ctrl := DialogueController.new()
	ctrl._ready()
	ctrl.context = {"missions": {"M05": "completed"}}
	EventBus.dialogue_topic_requested.emit("salvia", "primeiro_toque")
	await tree.process_frame
	check(ctrl.runner.active, "conversa com a Sálvia começa pelo tópico")
	check_eq(ctrl.runner.npc_id, "salvia", "é a Sálvia")
	check_eq(ctrl.runner.topic_id, "primeiro_toque", "é o tópico do primeiro toque")
	ctrl.runner.cancel()
	ctrl.free()


func test_clock_text_and_warnings() -> void:
	check_eq(ExpeditionClock.format_time(90.0), "1:30", "m:ss")
	check_eq(ExpeditionClock.format_time(9.2), "0:10", "arredonda para cima")
	check_eq(ExpeditionClock.format_time(0.0), "0:00", "zero")
	var clock := ExpeditionClock.new()
	tree.root.add_child(clock)
	await tree.process_frame
	check(not clock.clock_visible(), "sem relógio antes do primeiro evento")
	clock.show_seconds_left(599.2)
	check_eq(clock.clock_text(), "Eclipse  10:00", "mostra os dez minutos")
	check(clock.clock_visible(), "aparece com o tempo")
	clock.show_warning(30.0)
	check_eq(clock.warning_text(), "Faltam trinta segundos", "aviso de 30 s")
	clock.show_warning(300.0)
	check_eq(clock.warning_text(), "Faltam cinco minutos", "aviso de 5 min")
	clock.on_expired()
	check(not clock.clock_visible(), "zerado, o relógio some")
	tree.root.remove_child(clock)
	clock.free()


func test_card_then_narration_for_a_chapter() -> void:
	var layer := NarrationLayer.new()
	tree.root.add_child(layer)
	var director := Ato1StoryDirector.new()
	tree.root.add_child(director)
	await tree.process_frame
	EventBus.chapter_started.emit(3, "A ponte e o Cervo")
	check_eq(director.pending_steps(), 2, "cartão e narração na fila")
	check(await _wait_for(func() -> bool: return layer.card.is_showing(), WAIT_SECONDS), "cartão do capítulo aparece")
	check(await _wait_for(func() -> bool: return layer.player.is_playing(), WAIT_SECONDS),
		"a abertura do capítulo começa depois do cartão")
	check(director.pending_steps() <= 1, "o cartão já saiu da fila")
	director.free()
	layer.free()


func test_chapter_one_waits_for_the_prologue_then_narrates() -> void:
	var layer := NarrationLayer.new()
	tree.root.add_child(layer)
	var director := Ato1StoryDirector.new()
	tree.root.add_child(director)
	await tree.process_frame
	EventBus.chapter_started.emit(1, "O cais que mudou de lugar")
	check_eq(director.pending_steps(), 2, "prólogo e abertura na fila")
	check(await _wait_for(func() -> bool: return layer.player.is_playing(), WAIT_SECONDS),
		"sem prólogo rodando, a abertura do capítulo 1 começa")
	director.free()
	layer.free()
