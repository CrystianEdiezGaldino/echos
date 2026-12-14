extends TestCase
## Ato I da campanha na sessão real (servidor e clientes ENet em localhost, porta livre):
##   - o relógio do eclipse começa ao sair do templo, não ao iniciar a expedição;
##   - avisos de tempo chegam ao cliente;
##   - zerado o relógio, todos voltam ao começo da ponte, com o que já fizeram;
##   - relógio calmo não começa e não acaba;
##   - cair na arena reinicia a sala sem limite (a sala de prova não é mais o destino);
##   - marca de escolha chega pelo pedido "story_choice:<marca>" e volta no contexto de diálogo.

const CONNECT_SECONDS := 5.0
const SETTLE_SECONDS := 0.4
const EXPIRE_SECONDS := 0.8
const RESTART_GUARD := 3                  # quedas seguidas na arena: a sala volta sempre


func after_each() -> void:
	TempleSystem.calm_clock = GameConst.CALM_CLOCK_DEFAULT


func _open(seed_value: int) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value, null), OK, "servidor de teste abre")
	return rig


## M01 a M03 pelos eventos diretos, a mesma via dos outros testes de integração.
func _complete_m03(missions: MissionSystem, pid: String) -> void:
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	for altar in GameConst.TEMPLE_ALTAR_IDS:
		missions.push_event({"type": MissionIds.EV_ALTAR_LIT, "altar_id": str(altar)})


## Expedição iniciada na sala de prova e o solo dentro do templo, como na sessão real.
func _start_expedition_in_temple(rig: RoomRig, pid: String) -> void:
	var session := rig.server.session
	_complete_m03(rig.chapter["missions"], pid)
	session.interactions.complete("start_expedition", pid)
	session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	await rig.pump_for(SETTLE_SECONDS)


## Sai do templo pela porta de volta: é o momento em que o relógio começa.
func _leave_temple(rig: RoomRig, pid: String) -> void:
	rig.server.session.interactions.complete(GameConst.TEMPLE_DOOR_OUT_ID, pid)
	await rig.pump_for(SETTLE_SECONDS)


## Um pedido de intenção: o cliente de teste só envia dentro do laço de passos da simulação.
func _send_intent(rig: RoomRig, ari: RoomClient, intent: String) -> void:
	var drive := func(step: int) -> bool:
		if step == 2:
			ari.queue_intent(intent)
		return step > 20
	await rig.run(SETTLE_SECONDS * 5.0, drive)


func _clock(rig: RoomRig) -> ObjectiveClock:
	var temple: TempleSystem = rig.chapter["temple"]
	return temple._objectives.clock


func test_clock_is_stopped_until_the_solo_leaves_the_temple() -> void:
	var rig := _open(91)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	await _start_expedition_in_temple(rig, pid)
	check(not _clock(rig).running, "dentro do templo o relógio ainda não corre")
	await _leave_temple(rig, pid)
	check(_clock(rig).running, "ao sair do templo o relógio começa")
	check_eq(_clock(rig).duration, GameConst.CAMPAIGN_CLOCK_SECONDS, "dez minutos de eclipse")
	check(ari.count("expedition_timer_changed") >= 1, "cliente recebe o relógio ao começar")
	rig.close()


func test_timer_warning_reaches_the_client_at_five_minutes() -> void:
	var rig := _open(92)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	await _start_expedition_in_temple(rig, pid)
	await _leave_temple(rig, pid)
	_clock(rig).elapsed = _clock(rig).duration - 299.9
	await rig.pump_for(SETTLE_SECONDS)
	check(ari.count("expedition_timer_warning") >= 1, "aviso dos cinco minutos chega ao cliente")
	check(float(ari.last("expedition_timer_warning").get("seconds_left", 0.0)) == 300.0,
		"aviso diz cinco minutos")
	rig.close()


func test_expiry_sends_everyone_back_to_the_bridge_and_keeps_progress() -> void:
	var rig := _open(93)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var session := rig.server.session
	var missions: MissionSystem = rig.chapter["missions"]
	await _start_expedition_in_temple(rig, pid)
	await _leave_temple(rig, pid)
	missions.push_event({"type": MissionIds.EV_BRIDGE_CROSSED, "method": "echo"})
	missions.push_event({"type": MissionIds.EV_DEER_FREED})
	session.move_player_to_room(pid, GameConst.PROOF_ROOM_ID, GameConst.TEMPLE_PROOF_RETURN)
	await rig.pump_for(SETTLE_SECONDS)
	_clock(rig).elapsed = _clock(rig).duration - 0.05
	await rig.pump_for(EXPIRE_SECONDS)
	check(ari.count("expedition_expired") >= 1, "cliente é avisado do fim do eclipse")
	check_eq(session.players[pid].room_id, GameConst.CERVO_ROOM_ID, "volta para a ponte")
	check(session.players[pid].sim.position.distance_to(GameConst.CERVO_SPAWN) < 0.5,
		"volta ao começo da ponte")
	check_eq(missions.state_of(pid, MissionIds.M04), MissionIds.STATE_COMPLETED, "M04 continua valendo")
	check(missions.run_flag("bell_unlocked"), "o sino continua liberado")
	check(_clock(rig).running and _clock(rig).elapsed < 1.0, "o eclipse recomeça com dez minutos")
	rig.close()


func test_nilo_cell_stays_closed_after_the_return() -> void:
	var rig := _open(94)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	await _start_expedition_in_temple(rig, pid)
	await _leave_temple(rig, pid)
	_clock(rig).elapsed = _clock(rig).duration - 0.05
	await rig.pump_for(EXPIRE_SECONDS)
	missions.push_event({"type": MissionIds.EV_NILO_FREED})
	await rig.pump_for(SETTLE_SECONDS)
	check(missions.state_of(pid, MissionIds.S01) != MissionIds.STATE_COMPLETED,
		"a cela não abre depois da volta")
	rig.close()


func test_calm_clock_never_starts_and_never_expires() -> void:
	TempleSystem.calm_clock = true
	var rig := _open(95)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	await _start_expedition_in_temple(rig, pid)
	await _leave_temple(rig, pid)
	check(not _clock(rig).running, "relógio calmo não começa")
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count("expedition_expired"), 0, "relógio calmo nunca acaba")
	rig.close()


func test_fall_in_the_arena_restarts_the_room_without_a_limit() -> void:
	var rig := _open(96)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var session := rig.server.session
	var cervo: CervoSystem = rig.chapter["cervo"]
	_complete_m03(rig.chapter["missions"], pid)
	session.move_player_to_room(pid, GameConst.CERVO_ROOM_ID, Vector3(0.0, 0.0, 22.0))
	await rig.pump_for(SETTLE_SECONDS)
	for i in RESTART_GUARD:
		cervo.world.emit("defeat", {"reason": "queda", "retries_used": i})
		await rig.pump_for(SETTLE_SECONDS)
		check_eq(session.players[pid].room_id, GameConst.CERVO_ROOM_ID, "queda %d: fica na sala da arena" % (i + 1))
		check_eq(cervo.world.state, CombatWorld.STATE_PLAYING, "queda %d: a sala volta a valer" % (i + 1))
	check_eq(ari.count("arena_defeat"), 0, "a campanha não manda para a tela de derrota")
	check(session.players[pid].sim.position.distance_to(GameConst.CERVO_SPAWN) < 1.0,
		"a sala recomeça na entrada da ponte")
	rig.close()


func test_story_choice_from_the_client_is_recorded_and_read_by_dialogue() -> void:
	var rig := _open(97)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	await _send_intent(rig, ari, "story_choice:contou_iara")
	var flags := (ari.last("mission_context").get("context", {}) as Dictionary).get("flags", {}) as Dictionary
	check(bool(flags.get("contou_iara", false)), "marca chega no contexto de diálogo")
	check(not rig.chapter["missions"].run_flag("bell_unlocked"), "a escolha não mexe no sino")
	check(rig.chapter["missions"].has_story_flag(pid, "contou_iara"), "a conta guarda a marca")
	rig.close()


func test_story_choice_with_an_unknown_mark_changes_nothing() -> void:
	var rig := _open(98)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	await _send_intent(rig, ari, "story_choice:marca_falsa")
	var flags := (ari.last("mission_context").get("context", {}) as Dictionary).get("flags", {}) as Dictionary
	check(not flags.has("marca_falsa"), "marca fora da lista não entra no contexto")
	rig.close()


func test_character_mark_is_in_the_dialogue_context() -> void:
	var rig := _open(99)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var flags := (ari.last("mission_context").get("context", {}) as Dictionary).get("flags", {}) as Dictionary
	check(bool(flags.get("personagem_aria", false)), "solo padrão é Aria: marca personagem_aria")
	rig.close()
