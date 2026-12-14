extends TestCase
## Gesto final do Cervo da Maré no servidor real (ENet em localhost):
##   - zero PV acalma: o Cervo sai da luta (dano nenhum chega a ele) e o objetivo vira "Soltar a máscara";
##   - segurar E perto dele libera uma vez (EV_DEER_FREED, sino habilitado, cervo_liberated);
##   - sair do alcance no meio do E cancela, e voltar e segurar de novo libera.

const CONNECT_SECONDS := 5.0
const CALM_SECONDS := 5.0
const TIMEOUT_SECONDS := 12.0
const FAR_SPOT := Vector3(0.0, 0.0, 22.0)         # na arena, do lado do Cervo
const WALK_BACK := Vector3(0.0, 0.0, 10.5)        # entrada da ponte: longe do Cervo calmo (mais de 3,5 m)
const HOLD_STEPS := 150                           # passos de E segurado (o gesto dura 2,5 s)
const NEAR_OFFSET := Vector3(0.0, 0.0, -2.0)     # a 2 m do Cervo, dentro do alcance do gesto


func _open(seed_value: int) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value, null), OK, "servidor de teste abre")
	return rig


## M01 a M03 sem caminhar: a mesma sequência dos testes de integração da ponte.
func _complete_m03(missions: MissionSystem, pid: String) -> void:
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	for altar in GameConst.TEMPLE_ALTAR_IDS:
		missions.push_event({"type": MissionIds.EV_ALTAR_LIT, "altar_id": str(altar)})


## Solo do outro lado da ponte, com a arena em andamento; zera os PV do Cervo e espera ele acalmar.
func _calm_the_deer(rig: RoomRig, ari: RoomClient, bram: RoomClient) -> CervoSystem:
	var session := rig.server.session
	var cervo: CervoSystem = rig.chapter["cervo"]
	_complete_m03(rig.chapter["missions"], ari.player_id())
	# A arena só começa com dois atravessando a ponte: os dois entram na arena.
	for c in [ari, bram]:
		session.move_player_to_room(c.player_id(), GameConst.CERVO_ROOM_ID, FAR_SPOT)
	await rig.pump_for(0.4)
	cervo.world.get_combatant(CervoSystem.BOSS_ID).hp = 0.0
	await rig.pump_until(CALM_SECONDS, func() -> bool: return cervo.boss().is_calming())
	return cervo


## Põe o solo perto do Cervo e segura E até o gesto acabar ou o tempo passar.
func _hold_near_deer(rig: RoomRig, ari: RoomClient, cervo: CervoSystem) -> void:
	rig.server.session.reposition_player(ari.player_id(), cervo.boss().position + NEAR_OFFSET, 0.0)
	var drive := func(step: int) -> bool:
		if step == 5:
			ari.queue_intent("interact")
		return step > HOLD_STEPS
	await rig.run(TIMEOUT_SECONDS, drive)


func test_zero_hp_calms_the_deer_without_freeing_it() -> void:
	var rig := _open(91)
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var cervo: CervoSystem = await _calm_the_deer(rig, ari, bram)
	var missions: MissionSystem = rig.chapter["missions"]
	check(cervo.boss().is_calming(), "zero PV acalma o Cervo")
	check(not cervo.released(), "zero PV não libera")
	check(not missions.run_flag("bell_unlocked"), "sem o E segurado, o sino continua trancado")
	check_eq(missions.state_of(ari.player_id(), MissionIds.M04), MissionIds.STATE_ACTIVE, "M04 espera o gesto final")
	check(cervo.world.get_combatant(CervoSystem.BOSS_ID) == null, "o Cervo sai da luta: nada mais recebe dano")
	check_eq(str(ari.last("objective_changed").get("text", "")), GameConst.CERVO_RELEASE_TEXT, "objetivo: soltar a máscara")
	check(ari.count("boss_calmed") >= 1, "cliente recebe o chefe acalmado")
	check(rig.server.session.interactions.has_target(CervoSystem.RELEASE_ID), "o E de soltar a máscara existe")
	rig.close()


func test_holding_e_next_to_the_calm_deer_frees_it_once() -> void:
	var rig := _open(92)
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var cervo: CervoSystem = await _calm_the_deer(rig, ari, bram)
	var missions: MissionSystem = rig.chapter["missions"]
	await _hold_near_deer(rig, ari, cervo)
	await rig.pump_until(CALM_SECONDS, func() -> bool: return missions.run_flag("bell_unlocked"))
	check(cervo.released(), "segurar E libera o Cervo")
	check(missions.run_flag("bell_unlocked"), "o sino destrava")
	check_eq(ari.count("cervo_liberated"), 1, "libertado uma vez")
	check(not rig.server.session.interactions.has_target(CervoSystem.RELEASE_ID), "o E some depois de soltar")
	check_eq(str(ari.last("objective_changed").get("text", "x")), "", "objetivo some")
	await _hold_near_deer(rig, ari, cervo)
	check_eq(ari.count("cervo_liberated"), 1, "segurar de novo não libera outra vez")
	rig.close()


func test_leaving_the_range_mid_hold_cancels_and_holding_again_frees() -> void:
	var rig := _open(93)
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var cervo: CervoSystem = await _calm_the_deer(rig, ari, bram)
	var session := rig.server.session
	session.reposition_player(ari.player_id(), cervo.boss().position + NEAR_OFFSET, 0.0)
	ari.queue_intent("interact")
	await rig.pump_for(0.8)
	session.reposition_player(ari.player_id(), WALK_BACK, 0.0)
	await rig.pump_for(3.0)
	check(not cervo.released(), "sair do alcance no meio do E cancela")
	check(session.interactions.has_target(CervoSystem.RELEASE_ID), "o E continua disponível")
	await _hold_near_deer(rig, ari, cervo)
	check(cervo.released(), "voltar e segurar de novo libera")
	rig.close()
