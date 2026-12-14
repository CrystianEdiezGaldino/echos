extends TestCase
## Pulo contra os chefes: golpes rasteiros (anel do Cervo, pouso da Garça, espelho e anel do Guardião)
## passam por cima de quem está no ar; golpes altos ou corporais (investida, chifrada, leque, chifre,
## avanço) acertam mesmo com o pulo. A altura do pulo entra no combate a cada passo, e o reinício da
## luta zera a previsão do jogador (reset_combat).

const SEED := 301
const FRONT_OF_BOSS := Vector3(0.0, 0.0, 2.5)
const FACING_BOSS := PI
const JUMP_HEIGHT := 0.6          # acima dos 0,3 m do pulo que passa por cima
const HIT_BASE := 80.0
const CERVO_RING := "cervo_anel"
const GARCA_POUSO := "garca_de_cinza_pouso"
const GARCA_LEQUE := "garca_de_cinza_leque"
const GUARDIAO_ESPELHO := "guardiao_eclipse_espelho"
const GUARDIAO_ANEL := "guardiao_eclipse_anel"
const GUARDIAO_CHIFRE := "guardiao_eclipse_chifre"
const GUARDIAO_AVANCO := "guardiao_eclipse_avanco"
const CERVO_INVESTIDA := "cervo_investida"
const CERVO_CHIFRADA := "cervo_chifrada"
const SINEIRO_TOQUE := "sineiro_vazio_toque"


func _open() -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, SEED, null), OK, "servidor de teste abre")
	return rig


func _fights(rig: RoomRig) -> ArenaFightSystem:
	return MatchAssembler.install_arena_fights(rig.server.session, rig.chapter["proof"])


func _hit(kind: String, target: String) -> Dictionary:
	return {"type": "hit", "golpe": "teste", "alvo": target, "dano": 0, "base": int(HIT_BASE),
		"kind": kind, "source": "chefe_teste", "time": 0.0}


# --- Tabela de golpes rasteiros ---

func test_ground_strikes_are_the_low_ones_only() -> void:
	check(GroundStrikes.is_ground(CERVO_RING), "anel do Cervo é rasteiro")
	check(GroundStrikes.is_ground(GARCA_POUSO), "pouso da Garça é rasteiro")
	check(GroundStrikes.is_ground(GUARDIAO_ESPELHO), "espelho do Guardião é rasteiro")
	check(GroundStrikes.is_ground(GUARDIAO_ANEL), "anel do Guardião é rasteiro")
	check(not GroundStrikes.is_ground(CERVO_INVESTIDA), "investida do Cervo acerta o corpo")
	check(not GroundStrikes.is_ground(CERVO_CHIFRADA), "chifrada do Cervo é alta")
	check(not GroundStrikes.is_ground(GARCA_LEQUE), "leque da Garça é alto")
	check(not GroundStrikes.is_ground(GUARDIAO_CHIFRE), "chifre de sombra é alto")
	check(not GroundStrikes.is_ground(GUARDIAO_AVANCO), "avanço do Guardião acerta o corpo")
	check(not GroundStrikes.is_ground(SINEIRO_TOQUE), "toque do sineiro não é rasteiro")


func test_every_ground_strike_names_a_real_move_of_its_boss() -> void:
	var garca := AiEnemyData.load_def("garca_de_cinza")
	check((garca["golpes"] as Dictionary).has("pouso"), "a ficha da Garça tem o pouso")
	var guardiao := AiEnemyData.load_def("guardiao_eclipse")
	check((guardiao["golpes"] as Dictionary).has("espelho"), "a ficha do Guardião tem o espelho")
	check(guardiao.has("anel"), "a ficha do Guardião tem o anel")


# --- Aplicação do golpe ---

func test_a_jumping_player_is_passed_over_by_a_ground_strike() -> void:
	var world := CombatWorld.new()
	var ari := CombatantState.make_player("ari", Vector3(0.0, 0.0, 1.0))
	ari.air_height = JUMP_HEIGHT
	world.add_combatant(ari)
	GroundStrikes.apply_hit(world, _hit(GARCA_POUSO, "ari"), Vector3(0.0, 0.0, -1.0))
	check_eq(ari.hp, ari.hp_max, "o pouso não tira PV de quem pula")
	var events := world.drain_events()
	var dodged := events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "dodged")
	check_eq(dodged.size(), 1, "pulo aparece como esquiva")
	check_eq(str((dodged[0] as Dictionary).get("by", "")), "jump", "esquiva por pulo")


func test_a_grounded_player_takes_the_ground_strike() -> void:
	var world := CombatWorld.new()
	var ari := CombatantState.make_player("ari", Vector3(0.0, 0.0, 1.0))
	world.add_combatant(ari)
	GroundStrikes.apply_hit(world, _hit(GARCA_POUSO, "ari"), Vector3(0.0, 0.0, -1.0))
	check(ari.hp < ari.hp_max, "no chão, o pouso acerta")


func test_a_jumping_player_still_takes_a_high_strike() -> void:
	var world := CombatWorld.new()
	var ari := CombatantState.make_player("ari", Vector3(0.0, 0.0, 1.0))
	ari.air_height = JUMP_HEIGHT
	world.add_combatant(ari)
	GroundStrikes.apply_hit(world, _hit(GARCA_LEQUE, "ari"), Vector3(0.0, 0.0, -1.0))
	check(ari.hp < ari.hp_max, "o leque alto acerta quem pula")


# --- Combate da luta: altura copiada a cada passo, reinício zera a previsão ---

func test_fight_copies_the_jump_height_into_the_combat_state() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(5.0), "entrada na partida")
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GARCA, SEED)
	var pid := ari.player_id()
	var sim := rig.server.session.players[pid].sim as CharacterSim
	sim.height = JUMP_HEIGHT
	fights.step(GameConst.SIM_DT, {"players": rig.server.session.players, "intents": []})
	check_near(fights.world.get_combatant(pid).air_height, JUMP_HEIGHT, 0.0001, "altura do pulo no combate")


func test_restart_resets_the_predicted_combat_state_of_the_players() -> void:
	var rig := _open()
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(5.0), "entrada na partida")
	var fights := _fights(rig)
	fights.start(ArenaFightSystem.GARCA, SEED)
	var pid := ari.player_id()
	var sim := rig.server.session.players[pid].sim as CharacterSim
	fights.step(GameConst.SIM_DT, {"players": rig.server.session.players, "intents": []})   # o jogador entra na luta
	sim.basic_lock = 0.5
	sim.dash_charges = 0
	fights.restart()
	check_near(sim.basic_lock, 0.0, 0.0001, "recuperação do básico zerada no reinício")
	check_eq(sim.dash_charges, GameConst.DASH_CHARGES, "cargas do dash de volta no reinício")
