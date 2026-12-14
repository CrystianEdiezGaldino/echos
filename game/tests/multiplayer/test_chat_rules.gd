extends TestCase
## Chat e pings do grupo: validação, repetição, cooldown de ping, silêncio do líder, bloqueio por destinatário
## e entrega por canal (sem rede e sem UI).


func _session_of_three() -> NetSession:
	var s := NetSession.new(9)
	s.hello(GameConst.PROTOCOL_VERSION, "Ari")
	s.hello(GameConst.PROTOCOL_VERSION, "Bia")
	s.hello(GameConst.PROTOCOL_VERSION, "Caio")
	s.start_party()
	return s


func _chat_events(s: NetSession, kind: String) -> Array:
	var out: Array = []
	for e in s.drain_outbox():
		if e["kind"] == kind:
			out.append(e)
	return out


func _recipients(events: Array) -> Array:
	var ids: Array = []
	for e in events:
		ids.append(e["to"])
	ids.sort()
	return ids


func test_chat_refuses_empty_and_too_long_text() -> void:
	var rules := ChatRules.new()
	check_eq(rules.check_chat("p1", ChatRules.CHANNEL_GROUP, "   "), ChatRules.VERDICT_EMPTY, "vazio recusado")
	var long := "x".repeat(GameConst.CHAT_MAX_LENGTH + 1)
	check_eq(rules.check_chat("p1", ChatRules.CHANNEL_GROUP, long), ChatRules.VERDICT_TOO_LONG, "longo recusado")
	check_eq(rules.check_chat("p1", "fora", "oi"), ChatRules.VERDICT_BAD_CHANNEL, "canal inválido recusado")


func test_chat_refuses_repeated_message_within_window() -> void:
	var rules := ChatRules.new()
	check_eq(rules.check_chat("p1", ChatRules.CHANNEL_GROUP, "indo"), ChatRules.VERDICT_OK, "primeira vez")
	check_eq(rules.check_chat("p1", ChatRules.CHANNEL_GROUP, "Indo "), ChatRules.VERDICT_OK, "segunda vez (sem maiúscula)")
	check_eq(rules.check_chat("p1", ChatRules.CHANNEL_GROUP, "indo"), ChatRules.VERDICT_REPEAT, "terceira vez: limite de repetição")
	rules.step(GameConst.CHAT_REPEAT_WINDOW)
	check_eq(rules.check_chat("p1", ChatRules.CHANNEL_GROUP, "indo"), ChatRules.VERDICT_OK, "fora da janela, libera de novo")


func test_ping_cooldown_is_per_type_and_player() -> void:
	var rules := ChatRules.new()
	check_eq(rules.check_ping("p1", ChatRules.PING_DANGER), ChatRules.VERDICT_OK, "perigo aceito")
	check_eq(rules.check_ping("p1", ChatRules.PING_DANGER), ChatRules.VERDICT_COOLDOWN, "mesmo tipo: aguarda")
	check_eq(rules.check_ping("p1", ChatRules.PING_HELP), ChatRules.VERDICT_OK, "outro tipo: livre")
	check_eq(rules.check_ping("p2", ChatRules.PING_DANGER), ChatRules.VERDICT_OK, "outro jogador: livre")
	check_eq(rules.check_ping("p1", "festa"), ChatRules.VERDICT_BAD_TYPE, "tipo desconhecido recusado")
	rules.step(GameConst.PING_COOLDOWN)
	check_eq(rules.check_ping("p1", ChatRules.PING_DANGER), ChatRules.VERDICT_OK, "passado o cooldown, aceita")


func test_silence_blocks_chat_and_pings_until_it_expires() -> void:
	var rules := ChatRules.new()
	rules.silence("p2")
	check_eq(rules.check_chat("p2", ChatRules.CHANNEL_GROUP, "oi"), ChatRules.VERDICT_SILENCED, "silenciado não fala")
	check_eq(rules.check_ping("p2", ChatRules.PING_HELP), ChatRules.VERDICT_SILENCED, "silenciado não pinga")
	rules.step(GameConst.SILENCE_SECONDS)
	check_eq(rules.check_chat("p2", ChatRules.CHANNEL_GROUP, "oi"), ChatRules.VERDICT_OK, "silêncio acabou")


func test_block_filters_only_the_blocker() -> void:
	var rules := ChatRules.new()
	rules.block("p1", "p2")
	check(not rules.can_receive("p1", "p2"), "quem bloqueou não recebe do alvo")
	check(rules.can_receive("p2", "p1"), "o bloqueio não é mútuo")
	check(rules.can_receive("p3", "p2"), "terceiros continuam recebendo")
	rules.unblock("p1", "p2")
	check(rules.can_receive("p1", "p2"), "desbloqueado volta a receber")


func test_group_chat_reaches_members_and_respects_blocks() -> void:
	var s := _session_of_three()
	s.chat_action("p1", "chat", {"channel": "group", "text": "vamos"})
	var sent := _chat_events(s, "chat_message")
	check_eq(_recipients(sent), ["p1", "p2", "p3"] as Array, "canal do grupo chega a todos conectados")
	s.party_action("p3", "block", {"target": "p1"})
	s.chat_action("p1", "chat", {"channel": "group", "text": "de novo"})
	check_eq(_recipients(_chat_events(s, "chat_message")), ["p1", "p2"] as Array, "Caio bloqueou Ari e não recebe")


func test_local_chat_reaches_only_the_same_room() -> void:
	var s := _session_of_three()
	s.chat_action("p1", "chat", {"channel": "local", "text": "aqui"})
	check_eq(_recipients(_chat_events(s, "chat_message")), ["p1", "p2", "p3"] as Array, "mesma sala: todos ali")
	s.leave("p3")
	s.chat_action("p1", "chat", {"channel": "local", "text": "outra"})
	check_eq(_recipients(_chat_events(s, "chat_message")), ["p1", "p2"] as Array, "quem saiu não recebe")


func test_ping_reaches_group_and_carries_position() -> void:
	var s := _session_of_three()
	var result := s.chat_action("p2", "ping", {"type": "danger"})
	check(result["ok"], "ping de perigo aceito")
	var pings := _chat_events(s, "ping")
	check_eq(_recipients(pings), ["p1", "p2", "p3"] as Array, "ping chega ao grupo")
	check(pings[0]["data"].has("position"), "ping carrega a posição do jogador")


func test_silenced_player_cannot_chat_and_leader_only_silences() -> void:
	var s := _session_of_three()
	check_eq(s.party_action("p2", "silence", {"target": "p3"})["ok"], false, "não líder não silencia")
	check(s.party_action("p1", "silence", {"target": "p3"})["ok"], "líder silencia")
	check_eq(s.chat_action("p3", "chat", {"channel": "group", "text": "oi"})["reason"], ChatRules.VERDICT_SILENCED, "silenciado não envia")


func test_chat_from_absent_player_is_refused() -> void:
	var s := _session_of_three()
	s.on_peer_lost("p2")
	check_eq(s.chat_action("p2", "chat", {"channel": "group", "text": "oi"})["reason"], "not_present", "ausente não fala")
