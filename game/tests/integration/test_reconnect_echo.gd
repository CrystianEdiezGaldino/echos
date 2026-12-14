extends TestCase
## Reentrada com eco ativo: o cliente cai logo depois de usar o V e volta com o mesmo jogador.
## O servidor deve reenviar o estado da sala, o do eco e o trecho restante do eco (echo_spawned).

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 25.0
const WALK_STEPS := 40          # ~1,3 s andando: há histórico para o V
const WAIT_AFTER_DROP := 10     # passos sem rede antes de tentar voltar


func test_reconnect_restores_active_echo_for_owner() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 41), OK, "servidor de teste abre em porta livre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	rig.server.session.start_party()
	var s := {"step": 0, "walked": false, "spawned_before": 0}
	# 1) anda, ativa o V e espera o eco nascer.
	var drive_echo := func(step: int) -> bool:
		if step < WALK_STEPS:
			ari.dir = Vector2(1.0, 0.0)
			return false
		ari.dir = Vector2.ZERO
		if not s["walked"]:
			ari.queue_intent("echo")
			s["walked"] = true
		return ari.count("echo_spawned") >= 1
	await rig.run(TIMEOUT_SECONDS, drive_echo)
	check(ari.count("echo_spawned") >= 1, "eco nasce antes da queda")
	s["spawned_before"] = ari.count("echo_spawned")
	# 2) cai e fica fora um tempo. A simulação do servidor congela: o eco de 4 s não expira no relógio de
	# parede, então a volta é determinística (não depende da carga da máquina).
	rig.sim_frozen = true
	ari.net.drop_connection()
	await rig.pump_for(WAIT_AFTER_DROP * GameConst.SIM_DT)
	check(rig.server.session.party.is_absent(ari.player_id()), "servidor percebe a queda e reserva a vaga")
	check(not ari.net.connected, "cliente está fora da partida durante a queda")
	# 3) volta com o mesmo jogador e espera o eco ser reenviado.
	check_eq(ari.net.reconnect(), OK, "reconnect aceito com o token da entrada")
	var back := func() -> bool:
		return bool(ari.net.welcome.get("resumed", false)) and ari.count("echo_spawned") > int(s["spawned_before"])
	check(await rig.pump_until(TIMEOUT_SECONDS, back), "volta da reentrada recebe o eco reenviado")
	rig.sim_frozen = false
	check(ari.count("echo_spawned") > int(s["spawned_before"]), "eco ativo é reenviado ao dono depois da reentrada")
	var first := ari.first_data("echo_spawned")
	var again := ari.last("echo_spawned")
	check_eq(str(again.get("echo_id", "")), str(first.get("echo_id", "")), "é o mesmo eco, não um novo")
	check_eq(str(again.get("owner_id", "")), ari.player_id(), "eco reenviado pertence a quem voltou")
	check(ari.count("echo_state") >= 1, "estado de cargas e histórico chegou depois da volta")
	rig.close()
