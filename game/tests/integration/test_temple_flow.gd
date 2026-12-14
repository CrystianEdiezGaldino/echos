extends TestCase
## Templo das Marés na sessão real: altar só acende com a expedição iniciada; três altares distintos
## completam M03 e a recompensa do templo sai uma vez; repetir o mesmo altar não conta; o sino trancado
## não toca e avisa. Servidor real e cliente ENet em localhost, porta livre.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 20.0
const ACT_STEP := 5               # passo em que o E é enviado (depois de a posição ser aplicada)
const ACT_STEPS := 20             # passos da ação: o E chega e o servidor processa
const STAND_OFFSET := Vector3(0.0, 0.0, 1.5)
const STAGE_TEMPLE := "templo"


func _open(seed_value: int, svc: ProgressionService) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value, svc), OK, "servidor de teste abre com progressão")
	return rig


## Um E na posição dada: aplica a posição e espera o servidor processar o pedido.
func _act(rig: RoomRig, ari: RoomClient, pos: Vector3, intent: String = "interact") -> void:
	var s := {"placed": false}
	var drive := func(step: int) -> bool:
		if not s["placed"]:
			rig.server.session.reposition_player(ari.player_id(), pos, 0.0)
			s["placed"] = true
		if step == ACT_STEP:
			ari.queue_intent(intent)
		return step > ACT_STEPS
	await rig.run(TIMEOUT_SECONDS, drive)


func _altar_stand(index: int) -> Vector3:
	return (GameConst.TEMPLE_ALTAR_POS[index] as Vector3) + STAND_OFFSET


## Quantas vezes um altar acendeu (o servidor manda o estado de todos ao entrar, apagados inclusive).
func _lit_count(ari: RoomClient) -> int:
	var n := 0
	for e in ari.events:
		if e["kind"] == "altar_state_changed" and bool(e["data"].get("lit", false)):
			n += 1
	return n


func test_altar_waits_for_expedition_then_three_distinct_complete_m03() -> void:
	var dir := ProgTestUtil.new_dir()
	var rig := _open(71, ProgTestUtil.make_service(dir))
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	var temple: TempleSystem = rig.chapter["temple"]
	rig.server.session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	await _act(rig, ari, _altar_stand(0))
	check_eq(_lit_count(ari), 0, "altar não acende antes da expedição")
	check(ari.count("subtitle") >= 1, "altar sem expedição avisa o jogador")
	rig.server.session.move_player_to_room(pid, GameConst.PROOF_ROOM_ID, GameConst.TEMPLE_PROOF_RETURN)
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	rig.server.session.interactions.complete("start_expedition", pid)
	await rig.pump_for(0.4)
	rig.server.session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	await _act(rig, ari, _altar_stand(0))
	check_eq(_lit_count(ari), 1, "primeiro altar acende depois da expedição")
	await _act(rig, ari, _altar_stand(0))
	check_eq(_lit_count(ari), 1, "repetir o mesmo altar não acende de novo")
	check_eq(missions.state_of(pid, MissionIds.M03), MissionIds.STATE_ACTIVE, "um altar distinto não completa M03")
	var rewards_before := ari.count("reward_summary")
	await _act(rig, ari, _altar_stand(1))
	await _act(rig, ari, _altar_stand(2))
	check_eq(missions.state_of(pid, MissionIds.M03), MissionIds.STATE_COMPLETED, "três altares distintos completam M03")
	check(temple.altar_lit(GameConst.TEMPLE_ALTAR_IDS[2]), "terceiro altar aceso no servidor")
	check_eq(ari.count("reward_summary") - rewards_before, 1, "recompensa do templo chega ao cliente")
	var stages := ari.last("reward_summary").get("stages", []) as Array
	check(not stages.is_empty() and str((stages[0] as Dictionary).get("stage", "")) == STAGE_TEMPLE,
		"resumo traz a etapa do templo")
	await _act(rig, ari, _altar_stand(0))
	check_eq(ari.count("reward_summary") - rewards_before, 1, "recompensa do templo é entregue uma vez")
	rig.close()


func test_locked_bell_does_not_ring_and_warns() -> void:
	var rig := _open(72, ProgTestUtil.make_service(ProgTestUtil.new_dir()))
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	rig.server.session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	rig.server.session.interactions.complete("start_expedition", pid)
	await rig.pump_for(0.4)
	check(not missions.run_flag("bell_unlocked"), "sino começa trancado (sem M04)")
	check_eq(ari.last("bell_state_changed").get("enabled", true), false, "cliente vê o sino trancado")
	await _act(rig, ari, GameConst.TEMPLE_BELL_POS + STAND_OFFSET)
	check(ari.count("subtitle") >= 1, "tocar trancado mostra aviso")
	check(str(ari.last("subtitle").get("text", "")).contains("trancado"), "aviso diz que está trancado")
	check(not missions.run_flag("bell_rung"), "sino trancado não toca")
	check(missions.state_of(pid, MissionIds.M05) != MissionIds.STATE_COMPLETED, "M05 não conclui com sino trancado")
	rig.close()
