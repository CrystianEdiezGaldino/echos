extends TestCase
## Sessão com grupo congelado, sem rede: ausente fora dos sistemas, retomada dentro e após 90 s,
## líder substituído e relógio que segue com todos fora. Tempo de simulação (SIM_DT por passo).


class Probe extends RefCounted:
	var last_ids: Array = []
	var calls := 0

	func step(_dt: float, ctx: Dictionary) -> void:
		calls += 1
		last_ids = (ctx["players"] as Dictionary).keys()
		last_ids.sort()


func _session_with_two() -> NetSession:
	var s := NetSession.new(7)
	s.hello(GameConst.PROTOCOL_VERSION, "Ari")
	s.hello(GameConst.PROTOCOL_VERSION, "Bia")
	s.start_party()
	return s


func _steps(s: NetSession, seconds: float) -> void:
	for i in int(round(seconds / GameConst.SIM_DT)):
		s.step(GameConst.SIM_DT)


func _token_of(s: NetSession, player_id: String) -> String:
	return s.resume_token_of(player_id)


func test_session_drop_before_start_frees_the_seat() -> void:
	var s := NetSession.new(7)
	s.hello(GameConst.PROTOCOL_VERSION, "Ari")
	s.on_peer_lost("p1")
	check(not s.players.has("p1"), "antes do início, a queda libera a vaga")
	check_eq(s.party.describe()["members"].size(), 0, "grupo vazio")


func test_session_absent_player_is_left_out_of_system_context() -> void:
	var s := _session_with_two()
	var probe := Probe.new()
	s.register_system(probe)
	s.on_peer_lost("p1")
	s.step(GameConst.SIM_DT)
	check_eq(probe.last_ids, ["p2"] as Array, "o ausente não aparece para os sistemas")
	check(s.players.has("p1"), "mas continua na partida (reservado)")


func test_session_absent_player_commands_are_discarded() -> void:
	var s := _session_with_two()
	s.on_peer_lost("p1")
	check_eq(s.submit_commands("p1", [{"seq": 1, "dir": Vector2.RIGHT}]), 0, "comandos de ausente são descartados")


func test_session_resume_within_window_keeps_identity() -> void:
	var s := _session_with_two()
	var hits: Array = []
	s.player_resumed.connect(func(id: String) -> void: hits.append(id))
	s.on_peer_lost("p1")
	_steps(s, 60.0)
	var result := s.hello(GameConst.PROTOCOL_VERSION, "", {"player_id": "p1", "token": _token_of(s, "p1")})
	check(result["ok"], "retorno aos 60 s é aceito")
	check_eq(result["player_id"], "p1", "mesma identidade")
	check_eq(result["welcome"]["resumed"], true, "welcome marca retomada")
	check_eq(hits, ["p1"] as Array, "sistemas são avisados para reenviar o estado")
	check_eq(s.party.leader_id(), "p2", "líder não volta para quem retornou")


func test_session_wrong_token_is_refused() -> void:
	var s := _session_with_two()
	s.on_peer_lost("p1")
	var result := s.hello(GameConst.PROTOCOL_VERSION, "", {"player_id": "p1", "token": "falso"})
	check_eq(result["reason"], "unknown_session", "token errado não retoma a vaga")


func test_session_return_after_ninety_seconds_is_refused_without_substitute() -> void:
	var s := _session_with_two()
	s.on_peer_lost("p1")
	_steps(s, 90.0)
	check(not s.players.has("p1"), "reserva acabou: o jogador sai da partida")
	var result := s.hello(GameConst.PROTOCOL_VERSION, "", {"player_id": "p1", "token": _token_of(s, "p1")})
	check_eq(result["reason"], "reserve_ended", "retorno após 90 s é recusado")
	var newcomer := s.hello(GameConst.PROTOCOL_VERSION, "Substituto")
	check_eq(newcomer["reason"], "party_frozen", "nenhum substituto entra")
	check_eq(s.players.size(), 1, "só Bia continua")


func test_session_leader_drop_promotes_bia_and_survives_return() -> void:
	var s := _session_with_two()
	check_eq(s.party.leader_id(), "p1", "líder inicial: Ari")
	s.on_peer_lost("p1")
	check_eq(s.party.leader_id(), "p2", "saída do líder promove Bia")
	_steps(s, 60.0)
	s.hello(GameConst.PROTOCOL_VERSION, "", {"player_id": "p1", "token": _token_of(s, "p1")})
	check_eq(s.party.leader_id(), "p2", "Ari volta na mesma etapa sem reaver a liderança")


func test_session_clock_keeps_running_with_everyone_away() -> void:
	var s := _session_with_two()
	s.on_peer_lost("p1")
	s.on_peer_lost("p2")
	_steps(s, 10.0)
	check_near(s.clock, 10.0, 0.001, "o relógio da partida continua com todos fora")
	check_eq(s.players.size(), 2, "ambos continuam reservados, nenhum saiu")


func test_session_party_action_majority_restart_and_expel() -> void:
	var s := NetSession.new(7)
	s.hello(GameConst.PROTOCOL_VERSION, "Ari")
	s.hello(GameConst.PROTOCOL_VERSION, "Bia")
	s.hello(GameConst.PROTOCOL_VERSION, "Caio")
	s.start_party()
	check_eq(s.party_action("p1", "vote_restart")["reason"], "recorded", "primeiro voto registrado")
	check_eq(s.party_action("p2", "vote_restart")["reason"], "majority", "dois de três: maioria absoluta")
	check_eq(s.party_action("p3", "expel", {"target": "p2"})["ok"], false, "só o líder expulsa")
	var expelled := s.party_action("p1", "expel", {"target": "p2"})
	check(expelled["ok"], "líder expulsa fora do chefe")
	check(not s.players.has("p2"), "expulso sai da partida")


func test_session_pre_start_drop_has_no_reserve() -> void:
	var s := NetSession.new(3)
	s.hello(GameConst.PROTOCOL_VERSION, "Ari")
	s.hello(GameConst.PROTOCOL_VERSION, "Bia")
	s.on_peer_lost("p1")
	check(not s.players.has("p1"), "antes de congelar, quem cai sai na hora")
	check(not s.party.is_reserved("p1"), "sem reserva na preparação")
