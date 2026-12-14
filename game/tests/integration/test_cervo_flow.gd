extends TestCase
## Ponte, arena e sino na sessão real (servidor e clientes ENet em localhost, porta livre):
##   - dois personagens do outro lado da ponte iniciam a arena; a fase do Cervo chega ao cliente;
##   - zero PV libera o Cervo: M04 completa e o sino habilita;
##   - sino com 2 s de E dentro do limite completa M05; no limite exato perde;
##   - segunda chance solo no treino: a sala recomeça e, na segunda queda, a campanha recomeça a sala de novo.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 8.0
const FAR_SPOT := Vector3(0.0, 0.0, 22.0)     # além da linha de chegada da ponte
const BELL_STAND := Vector3(0.0, 0.0, -10.5)  # ao sul do sino, dentro do alcance do E
const HOLD_STEPS := 90                        # passos de E segurado (2 s de sim = 60 passos, com folga)
const LIBERATE_SECONDS := 4.0


func _open(seed_value: int) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value, null), OK, "servidor de teste abre")
	return rig


## Missões M01 a M03 sem caminhar: eventos empurrados direto (a mesma via do teste do templo).
func _complete_m03(missions: MissionSystem, pid: String) -> void:
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	for altar in GameConst.TEMPLE_ALTAR_IDS:
		missions.push_event({"type": MissionIds.EV_ALTAR_LIT, "altar_id": str(altar)})


## E segurado perto do sino: o cliente aperta E uma vez e a interação de 2 s corre sozinha.
func _hold_bell(rig: RoomRig, ari: RoomClient) -> void:
	var s := {"placed": false}
	var drive := func(step: int) -> bool:
		if not s["placed"]:
			rig.server.session.reposition_player(ari.player_id(), BELL_STAND, 0.0)
			s["placed"] = true
		if step == 5:
			ari.queue_intent("interact")
		return step > HOLD_STEPS
	await rig.run(TIMEOUT_SECONDS, drive)


func test_two_across_the_bridge_start_the_arena_and_phase_reaches_client() -> void:
	var rig := _open(81)
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var session := rig.server.session
	var cervo: CervoSystem = rig.chapter["cervo"]
	var missions: MissionSystem = rig.chapter["missions"]
	_complete_m03(missions, ari.player_id())
	for c in [ari, bram]:
		session.move_player_to_room(c.player_id(), GameConst.CERVO_ROOM_ID, FAR_SPOT)
	await rig.pump_for(0.4)
	check(cervo.crossed(), "dois do outro lado atravessam a ponte")
	check(cervo.engaged(), "a arena começa depois da travessia")
	check_eq(missions.state_of(ari.player_id(), MissionIds.M04), MissionIds.STATE_ACTIVE,
		"M04 espera o Cervo ser libertado")
	var boss := cervo.boss()
	cervo.world.get_combatant(CervoSystem.BOSS_ID).hp = boss.hp_max * 0.6
	await rig.pump_for(0.3)
	check_eq(boss.phase, 2, "PV abaixo de 65% passa à fase 2 no servidor")
	check_eq(int(ari.last("boss_state_changed").get("phase", 0)), 2, "cliente recebe a fase 2")
	check(ari.count("boss_moved") >= 1, "cliente recebe a posição do Cervo")
	rig.close()


func test_zero_hp_then_release_mask_completes_m04_and_enables_bell() -> void:
	var rig := _open(82)
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var session := rig.server.session
	var cervo: CervoSystem = rig.chapter["cervo"]
	var missions: MissionSystem = rig.chapter["missions"]
	var temple: TempleSystem = rig.chapter["temple"]
	_complete_m03(missions, ari.player_id())
	for c in [ari, bram]:
		session.move_player_to_room(c.player_id(), GameConst.CERVO_ROOM_ID, FAR_SPOT)
	await rig.pump_for(0.4)
	cervo.world.get_combatant(CervoSystem.BOSS_ID).hp = 0.0
	var calmo := await rig.pump_until(LIBERATE_SECONDS, func() -> bool: return ari.count("boss_calmed") > 0)
	check(calmo,"zero PV acalma o Cervo")
	check(not missions.run_flag("bell_unlocked"),"a máscara ainda precisa ser solta")
	var alvo := session.interactions.get_target(CervoSystem.RELEASE_ID)
	if alvo.is_empty():
		check(false,"interação de soltar a máscara disponível")
		rig.close()
		return
	check_eq(alvo["duration"],GameConst.CHEFE_RELEASE_HOLD_TIME)
	session.reposition_player(ari.player_id(),alvo["position"],0.0)
	var liberar := func(step: int) -> bool:
		if step == 5:
			ari.queue_intent("interact")
		return step > HOLD_STEPS
	await rig.run(TIMEOUT_SECONDS,liberar)
	var liberated := await rig.pump_until(LIBERATE_SECONDS, func() -> bool: return missions.run_flag("bell_unlocked"))
	check(liberated, "soltar a máscara libera o Cervo e destrava o sino")
	check_eq(missions.state_of(ari.player_id(), MissionIds.M04), MissionIds.STATE_COMPLETED, "M04 completa")
	check(temple.bell_enabled(), "sino habilitado no templo")
	check_eq(ari.last("boss_state_changed").get("phase", -1), MissionSystem.BOSS_PHASE_OFF, "chefe desligado")
	check(ari.count("cervo_liberated") >= 1, "cliente recebe o Cervo libertado com galhadas azuis")
	check_eq(str(ari.last("cervo_liberated").get("antlers", "")), "blue", "galhadas voltam azuis")
	check_eq(ari.last("bell_state_changed").get("enabled", false), true, "cliente vê o sino habilitado")
	rig.close()


func test_bell_held_two_seconds_inside_the_limit_completes_m05() -> void:
	var rig := _open(83)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var missions: MissionSystem = rig.chapter["missions"]
	await _ready_bell(rig, ari)
	await _hold_bell(rig, ari)
	check_eq(missions.state_of(ari.player_id(), MissionIds.M05), MissionIds.STATE_COMPLETED,
		"E de 2 s dentro do limite completa M05")
	check(missions.run_flag("bell_rung"), "sino tocou")
	rig.close()


func test_bell_held_exactly_at_the_limit_is_defeat() -> void:
	var rig := _open(84)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var missions: MissionSystem = rig.chapter["missions"]
	await _ready_bell(rig, ari)
	var temple: TempleSystem = rig.chapter["temple"]
	temple._objectives.clock.elapsed = temple._objectives.clock.duration
	await _hold_bell(rig, ari)
	check(not missions.run_flag("bell_rung"), "no limite exato o sino não toca")
	check(missions.state_of(ari.player_id(), MissionIds.M05) != MissionIds.STATE_COMPLETED,
		"no limite exato M05 não completa")
	check(str(ari.last("subtitle").get("text", "")).contains("tempo acabou"), "cliente avisa que o tempo acabou")
	rig.close()


func test_solo_fall_in_training_uses_second_chance_then_restarts_the_room() -> void:
	var rig := _open(85)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var session := rig.server.session
	var training: TrainingSystem = rig.chapter["training"]
	var pid := ari.player_id()
	session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	await rig.pump_for(0.3)
	training.world.apply_damage(pid, 9999.0, 1.0, Vector3.ZERO, "", {})
	await rig.pump_for(0.3)
	check_eq(ari.count("room_retry"), 1, "queda solo usa a segunda chance")
	check_eq(training.world.second_chances_left, 0, "a segunda chance é consumida")
	check_eq(session.players[pid].room_id, GameConst.TRAINING_ROOM_ID, "solo segue na sala de treino")
	training.world.apply_damage(pid, 9999.0, 1.0, Vector3.ZERO, "", {})
	await rig.pump_for(0.3)
	check_eq(session.players[pid].room_id, GameConst.TRAINING_ROOM_ID, "campanha: sem chance de volta, a sala recomeça")
	check_eq(training.world.second_chances_left, CombatWorld.SECOND_CHANCES, "a nova tentativa tem a chance de volta")
	check_eq(ari.count("arena_defeat"), 0, "sem tela de derrota na campanha")
	rig.close()


## Leva o solo ao sino: M03 feito, Cervo libertado (M04), expedição iniciada e o solo no templo.
func _ready_bell(rig: RoomRig, ari: RoomClient) -> void:
	var pid := ari.player_id()
	var session := rig.server.session
	var missions: MissionSystem = rig.chapter["missions"]
	_complete_m03(missions, pid)
	missions.push_event({"type": MissionIds.EV_BRIDGE_CROSSED, "method": "echo"})
	missions.push_event({"type": MissionIds.EV_DEER_FREED})
	(rig.chapter["temple"] as TempleSystem).free_guardian()
	session.interactions.complete("start_expedition", pid)
	session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	await rig.pump_for(0.2)
