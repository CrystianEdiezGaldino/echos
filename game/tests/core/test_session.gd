extends TestCase
## Sessão do servidor: versão, descarte de sequência repetida, interação, canal e sistemas.


class RecordingSystem:
	extends RefCounted
	var calls := 0
	var last_tick := -1
	var last_positions: Dictionary = {}

	func step(_dt: float, ctx: Dictionary) -> void:
		calls += 1
		last_tick = ctx["tick"]
		last_positions = ctx["positions"]


class CountingSystem:
	extends RefCounted
	var completions := 0

	func on_complete(_player_id: String, _target_id: String) -> void:
		completions += 1


func _cmd(seq: int, dir: Vector2 = Vector2.ZERO, intent: String = "") -> Dictionary:
	return {"seq": seq, "dir": dir, "aim": Vector3.ZERO, "intent": intent}


func _join(session: NetSession) -> String:
	var result := session.hello(GameConst.PROTOCOL_VERSION, "Teste")
	return result["player_id"]


func test_version_mismatch_is_rejected_before_entry() -> void:
	var session := NetSession.new(7)
	var result := session.hello("0.0.1", "Antigo")
	check_eq(result["ok"], false, "versão diferente recusada")
	check_eq(result["reason"], "version_mismatch", "motivo")
	check_eq(session.players.size(), 0, "nenhum jogador criado")


func test_matching_version_gets_welcome_with_match_data() -> void:
	var session := NetSession.new(7)
	var result := session.hello(GameConst.PROTOCOL_VERSION, "Ana")
	check_eq(result["ok"], true, "versão igual aceita")
	var welcome: Dictionary = result["welcome"]
	check_eq(welcome["seed"], 7, "semente na confirmação")
	check_eq(welcome["map"], "proof_room", "mapa")
	check_eq(welcome["sim_rate"], GameConst.SIM_RATE, "taxa de simulação")
	check_eq(String(welcome["match_id"]).length(), 8, "identificador da partida")


func test_room_full_is_refused() -> void:
	var session := NetSession.new(1)
	for i in GameConst.MAX_PLAYERS:
		session.hello(GameConst.PROTOCOL_VERSION, "J%d" % i)
	check_eq(session.hello(GameConst.PROTOCOL_VERSION, "Extra")["reason"], "room_full", "quinto jogador recusado")


func test_repeated_sequence_is_discarded() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	check_eq(session.submit_commands(id, [_cmd(1), _cmd(2), _cmd(3)]), 3, "três novos")
	check_eq(session.submit_commands(id, [_cmd(2), _cmd(3), _cmd(4)]), 1, "só o quarto é novo")
	check_eq(session.submit_commands(id, [_cmd(4)]), 0, "repetido não entra")


func test_ack_reports_last_processed_sequence() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	session.submit_commands(id, [_cmd(1), _cmd(2), _cmd(3)])
	for i in 3:
		session.step()
	check_eq(session.ack_for(id)["seq"], 3, "última sequência simulada")


func test_idle_tick_does_not_move_player() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var before: Vector3 = session.players[id].sim.position
	session.step()
	session.step()
	check_eq(session.players[id].sim.position, before, "sem comando, sem passo")


func test_systems_receive_documented_context() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var system := RecordingSystem.new()
	session.register_system(system)
	session.step()
	check_eq(system.calls, 1, "sistema chamado uma vez por passo")
	check_eq(system.last_tick, 1, "tick no contexto")
	check_eq((system.last_positions as Dictionary).has(id), true, "posições no contexto")


func test_interact_runs_instant_callback_in_reach() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var counter := CountingSystem.new()
	var spawn: Vector3 = session.players[id].sim.position
	session.register_interactable({"id": "bell", "type": "collect", "room": "proof_room",
		"position": spawn, "name": "Coleta", "label": "Pegar", "duration": 0.0,
		"on_complete": Callable(counter, "on_complete")})
	session.submit_commands(id, [_cmd(1, Vector2.ZERO, "interact")])
	session.step()
	check_eq(counter.completions, 1, "E conclui alvo instantâneo")


func test_interact_prefers_revive_over_collect() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var at: Vector3 = session.players[id].sim.position
	session.register_interactable({"id": "loot", "type": "collect", "position": at, "name": "Saque", "label": "Pegar"})
	session.register_interactable({"id": "ally", "type": "revive", "position": at, "name": "Aliado", "label": "Erguer"})
	check_eq(session.current_target(id)["id"], "ally", "reanimação tem prioridade")


func test_disabled_target_is_not_offered() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var at: Vector3 = session.players[id].sim.position
	session.register_interactable({"id": "door", "type": "objective", "position": at,
		"enabled": Callable(self, "_never")})
	check_eq(session.current_target(id)["id"], "", "alvo indisponível não aparece")


func _never() -> bool:
	return false


func test_channel_completes_when_held_in_reach() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var counter := CountingSystem.new()
	var at: Vector3 = session.players[id].sim.position
	session.register_interactable({"id": "altar", "type": "objective", "position": at, "duration": 0.5,
		"on_complete": Callable(counter, "on_complete")})
	session.submit_commands(id, [_cmd(1, Vector2.ZERO, "interact")])
	session.step()
	for i in 20:
		session.step()
	check_eq(counter.completions, 1, "segurar E por 0,5 s conclui uma vez")


func test_channel_cancels_when_leaving_reach() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	var counter := CountingSystem.new()
	var at: Vector3 = session.players[id].sim.position
	session.register_interactable({"id": "altar", "type": "objective", "position": at, "duration": 1.0,
		"on_complete": Callable(counter, "on_complete")})
	session.submit_commands(id, [_cmd(1, Vector2.ZERO, "interact")])
	session.step()
	var walk: Array = []
	for i in 40:
		walk.append(_cmd(2 + i, Vector2(1.0, 0.0)))
	session.submit_commands(id, walk)
	for i in 40:
		session.step()
	check_eq(session.players[id].channel.is_empty(), true, "canal cancelado ao sair do alcance")
	check_eq(counter.completions, 0, "não conclui após cancelar")


func test_room_change_sends_reliable_event() -> void:
	var session := NetSession.new(1)
	var id := _join(session)
	session.move_player_to_room(id, "proof_room", Vector3(1.0, 0.0, 1.0))
	var events := session.drain_outbox()
	check_eq(events.size(), 1, "um evento de sala")
	check_eq(events[0]["kind"], "room_changed", "tipo do evento")
	check_eq(events[0]["to"], id, "destinatário é o jogador")
