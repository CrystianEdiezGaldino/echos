extends TestCase
## Gesto final da Garça de Cinza no servidor real (ENet em localhost), igual ao do Cervo:
##   - zero PV acalma: a Garça para, sai da luta e o objetivo vira "Limpar a cinza do peito". O chefe ainda
##     não cai (boss_defeated só vem depois do E);
##   - segurar E perto dela derrota o chefe uma vez;
##   - sair do alcance no meio do E cancela.

const CONNECT_SECONDS := 5.0
const CALM_SECONDS := 5.0
const TIMEOUT_SECONDS := 12.0
const SEED := 302
const FIGHT_SPOT := Vector3(0.0, 0.0, 1.2)        # a 2,2 m da Garça (0, 0, -1): dentro do gesto
const FAR_SPOT := Vector3(0.0, 0.0, 5.0)          # entrada da sala: 6 m da Garça, fora do alcance do gesto
const NEAR_OFFSET := Vector3(0.0, 0.0, 2.0)       # a 2 m da Garça calma, dentro do alcance do gesto
const HOLD_STEPS := 150                           # passos de E segurado (o gesto dura 2,5 s)


func _open() -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, SEED, null), OK, "servidor de teste abre")
	return rig


## Garça com a fumaça já desfeita (as duas válvulas abertas) e zerada: o golpe final vale de verdade.
func _calm_the_garca(rig: RoomRig, ari: RoomClient) -> ArenaFightSystem:
	var fights := MatchAssembler.install_arena_fights(rig.server.session, rig.chapter["proof"])
	fights.start(ArenaFightSystem.GARCA, SEED)
	rig.server.session.reposition_player(ari.player_id(), FIGHT_SPOT, PI)
	var boss := fights.boss() as AiGarcaDeCinza
	for valve in boss.valves.valves:
		valve.open = true
	fights.world.get_combatant(boss.id).hp = 0.0
	await rig.pump_until(CALM_SECONDS, func() -> bool: return fights.is_calming())
	return fights


## Põe o solo perto da Garça e segura E até o gesto acabar ou o tempo passar.
func _hold_near_garca(rig: RoomRig, ari: RoomClient, fights: ArenaFightSystem) -> void:
	rig.server.session.reposition_player(ari.player_id(), fights.boss().position + NEAR_OFFSET, PI)
	var drive := func(step: int) -> bool:
		if step == 5:
			ari.queue_intent("interact")
		return step > HOLD_STEPS
	await rig.run(TIMEOUT_SECONDS, drive)


func test_zero_hp_calms_the_garca_and_the_fight_is_not_over_yet() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var fights: ArenaFightSystem = await _calm_the_garca(rig, ari)
	check(fights.is_calming(), "zero PV acalma a Garça")
	check(not fights.is_defeated(), "boss_defeated só depois do E")
	check_eq(ari.count("boss_defeated"), 0, "nenhum boss_defeated ainda")
	check(fights.world.get_combatant(fights.boss().id) == null, "a Garça sai da luta: nada mais recebe dano")
	check_eq(str(ari.last("objective_changed").get("text", "")), GameConst.GARCA_RELEASE_TEXT, "objetivo: limpar a cinza")
	check(ari.count("boss_calmed") >= 1, "cliente recebe o chefe acalmado")
	check(rig.server.session.interactions.has_target(ArenaFightSystem.RELEASE_ID), "o E de limpar a cinza existe")
	rig.close()


func test_holding_e_next_to_the_calm_garca_defeats_it_once() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var fights: ArenaFightSystem = await _calm_the_garca(rig, ari)
	await _hold_near_garca(rig, ari, fights)
	await rig.pump_until(CALM_SECONDS, func() -> bool: return fights.is_defeated())
	check(fights.is_defeated(), "segurar E derrota a Garça")
	check_eq(ari.count("boss_defeated"), 1, "boss_defeated uma vez")
	check(not rig.server.session.interactions.has_target(ArenaFightSystem.RELEASE_ID), "o E some depois do gesto")
	await _hold_near_garca(rig, ari, fights)
	check_eq(ari.count("boss_defeated"), 1, "segurar de novo não derrota outra vez")
	rig.close()


func test_leaving_the_range_mid_hold_cancels_the_garca_gesture() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var fights: ArenaFightSystem = await _calm_the_garca(rig, ari)
	rig.server.session.reposition_player(ari.player_id(), fights.boss().position + NEAR_OFFSET, PI)
	ari.queue_intent("interact")
	await rig.pump_for(0.8)
	rig.server.session.reposition_player(ari.player_id(), FAR_SPOT, PI)
	await rig.pump_for(3.0)
	check(not fights.is_defeated(), "sair do alcance no meio do E cancela")
	check(rig.server.session.interactions.has_target(ArenaFightSystem.RELEASE_ID), "o E continua disponível")
	await _hold_near_garca(rig, ari, fights)
	check(fights.is_defeated(), "voltar e segurar de novo derrota")
	rig.close()
