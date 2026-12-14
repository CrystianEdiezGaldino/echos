extends TestCase
## Chefes de arena na sala de prova (cena de teste): Garça de Cinza e Guardião do Eclipse, com combate real
## no servidor (ArenaFightSystem). Servidor e cliente ENet de verdade em localhost, porta livre.
##   - a Garça começa com a ficha inteira e as duas válvulas; o leque acerta quem está na frente;
##   - o golpe básico do personagem baixa a vida da Garça (a IA é a autoridade dos PV);
##   - o Guardião chama dois sineiros a cada 20 s na fase 3, e os sineiros caem quando o chefe cai;
##   - reinício: chefe com PV cheios e personagens no começo da sala.

const CONNECT_SECONDS := 5.0
const FIGHT_SECONDS := 25.0
const SEED := 301
const FRONT_OF_BOSS := Vector3(0.0, 0.0, 2.5)   # na frente da Garça (0, 0, -1), dentro do alcance
const ATTACK_SPOT := Vector3(0.0, 0.0, 1.2)     # a 2,2 m da Garça: dentro do alcance do golpe básico (2,5 m)
const FACING_BOSS := PI                         # yaw que olha para -z (para o chefe)


func _open() -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, SEED, null), OK, "servidor de teste abre")
	return rig


func _fights(rig: RoomRig) -> ArenaFightSystem:
	return MatchAssembler.install_arena_fights(rig.server.session, rig.chapter["proof"])


## Passos de sessão sem rede (determinísticos): roda o servidor `seconds` de simulação.
func _run_sim(rig: RoomRig, seconds: float) -> void:
	var steps := int(round(seconds / GameConst.SIM_DT))
	for i in steps:
		rig.server.session.step(GameConst.SIM_DT)


func test_garca_starts_with_full_pv_and_its_two_valves() -> void:
	var rig := _open()
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GARCA, SEED)
	check(fights.is_active(), "luta da Garça ativa")
	var boss := fights.boss()
	check(boss != null, "a Garça existe no servidor")
	check_eq(boss.id, "garca_de_cinza", "id da Garça")
	check_eq(int(boss.hp), int(AiEnemyData.load_def("garca_de_cinza")["pv"]), "PV cheios pela ficha")
	check(fights.world.get_combatant("garca_de_cinza") != null, "chefe no CombatWorld")
	check_eq((boss as AiGarcaDeCinza).valves.valves.size(), 2, "duas válvulas")


func test_guardiao_starts_with_scaled_pv_and_both_plates() -> void:
	var rig := _open()
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GUARDIAO, SEED)
	var boss := fights.boss()
	check_eq(boss.id, "guardiao_eclipse", "id do Guardião")
	check_eq(int(boss.hp_max), 4800, "PV de uma pessoa: 4800")
	check_eq((boss as AiGuardiaoDoEclipse).plates.size(), 2, "duas placas")


func test_garca_leque_hits_a_player_standing_in_front() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GARCA, SEED)
	var pid := ari.player_id()
	rig.server.session.reposition_player(pid, FRONT_OF_BOSS, FACING_BOSS)
	var hit := {"done": false}
	var drive := func(_step: int) -> bool:
		var c := fights.world.get_combatant(pid)
		hit["done"] = c != null and (c.hp < c.hp_max or c.downed)
		return bool(hit["done"])
	await rig.run(FIGHT_SECONDS, drive)
	check(bool(hit["done"]), "o leque ou o pouso da Garça acerta quem está na frente")


func test_player_basic_attack_lowers_the_garca_pv() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GARCA, SEED)
	var pid := ari.player_id()
	rig.server.session.reposition_player(pid, ATTACK_SPOT, FACING_BOSS)
	var boss := fights.boss()
	var start_hp := int(boss.hp)
	var drive := func(step: int) -> bool:
		if step % 20 == 0:
			ari.queue_intent("attack")
		return int(boss.hp) < start_hp
	await rig.run(FIGHT_SECONDS, drive)
	check(int(boss.hp) < start_hp, "golpe básico do personagem baixa os PV da Garça (%d -> %d)" % [start_hp, int(boss.hp)])


func test_guardiao_summons_two_sineiros_each_interval_in_phase_three() -> void:
	var rig := _open()
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GUARDIAO, SEED)
	var boss := fights.boss()
	fights.world.get_combatant(boss.id).hp = float(boss.hp_max) * 0.2
	_run_sim(rig, 0.5)
	check_eq((boss as AiGuardiaoDoEclipse).phase, 3, "fase 3 com 20% de PV")
	check_eq(fights.summon_count(), 0, "nenhum sineiro antes do primeiro intervalo")
	_run_sim(rig, 21.0)
	check_eq(fights.summon_count(), 2, "dois sineiros no primeiro intervalo")
	_run_sim(rig, 20.0)
	check_eq(fights.summon_count(), 4, "mais dois no intervalo seguinte")


func test_restart_brings_the_boss_back_to_full_pv_and_clears_summons() -> void:
	var rig := _open()
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GUARDIAO, SEED)
	var boss := fights.boss()
	fights.world.get_combatant(boss.id).hp = float(boss.hp_max) * 0.2
	_run_sim(rig, 21.5)
	check(fights.summon_count() > 0, "há sineiros antes do reinício")
	fights.restart()
	check_eq(int(fights.boss().hp), int(fights.boss().hp_max), "chefe volta com PV cheios")
	check_eq(fights.summon_count(), 0, "sineiros somem no reinício")


func test_boss_defeat_clears_summons_and_marks_the_fight_over() -> void:
	var rig := _open()
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GUARDIAO, SEED)
	var boss := fights.boss()
	fights.world.get_combatant(boss.id).hp = float(boss.hp_max) * 0.2
	_run_sim(rig, 21.5)
	check(fights.summon_count() > 0, "há sineiros antes da derrota")
	fights.world.get_combatant(boss.id).hp = 0.0
	_run_sim(rig, 0.1)
	check(fights.is_defeated(), "chefe derrotado")
	check_eq(fights.summon_count(), 0, "sineiros caem junto com o chefe")
