extends TestCase
## Combos de ponta a ponta na sessão de treino (servidor sem rede, como o teste de movimento): a afinidade
## da sessão liga o combo na simulação do servidor, e a corrente que o jogador manda acerta o boneco com
## o coeficiente e a recuperação do arquivo da afinidade.

const DT := GameConst.SIM_DT
const START := Vector3(24.0, 0.0, 0.0)   # de frente para o boneco (26, 0, 0), dentro do alcance do cone


func _session() -> Dictionary:
	var session := NetSession.new(7)
	var proof := MatchAssembler.install_proof_room(session)
	var chapter := MatchAssembler.install_chapter(session, null, proof)
	var hello := session.hello(GameConst.PROTOCOL_VERSION, "Ari")
	var pid := str(hello["player_id"])
	session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, START)
	var prediction := PlayerPrediction.new()
	prediction.sim.set_affinity("vendaval")   # o cliente recebe a afinidade da sessão (LocalPlayer)
	return {"session": session, "training": chapter["training"], "pid": pid, "prediction": prediction}


## Um passo: o comando do jogador (com mira no boneco) e um passo da sessão.
func _tick(s: Dictionary, intent: String = "") -> void:
	var prediction: PlayerPrediction = s["prediction"]
	var cmd := prediction.make_command(Vector2.ZERO, GameConst.TRAINING_DUMMY_POS, intent)
	(s["session"] as NetSession).submit_commands(str(s["pid"]), [cmd])
	(s["session"] as NetSession).step()


func _dummy_hp(s: Dictionary) -> float:
	var training: TrainingSystem = s["training"]
	return training.world.get_combatant(TrainingSystem.DUMMY_ID).hp


## Espera a recuperação prevista e pede um golpe.
func _strike(s: Dictionary) -> void:
	var prediction: PlayerPrediction = s["prediction"]
	var guard := 0
	while prediction.sim.basic_lock > CombatantState.TIME_EPS and guard < 200:
		_tick(s)
		guard += 1
	_tick(s, "attack")


func test_session_binds_the_affinity_combo_to_the_server_sim() -> void:
	var s := _session()
	var session: NetSession = s["session"]
	var sim: CharacterSim = session.players[str(s["pid"])].sim
	check(sim.combo != null, "sessão liga o combo ao jogador")
	check_eq(sim.combo.affinity if sim.combo != null else "", "vendaval", "afinidade da Aria na sessão")


func test_chain_through_the_session_hits_the_dummy_with_each_coefficient() -> void:
	var s := _session()
	_tick(s)
	var before := _dummy_hp(s)
	var expected := 0.0
	var coefs := [0.65, 0.70, 0.75, 0.90]
	for i in coefs.size():
		var hp := _dummy_hp(s)
		_strike(s)
		for j in 2:
			_tick(s)
		var lost := hp - _dummy_hp(s)
		check(lost > 0.0, "golpe %d acertou o boneco" % (i + 1))
		check_near(lost, float(GameConst.damage(GameConst.BASE_POWER, coefs[i], 25.0)), 1.0, "golpe %d com o coeficiente do arquivo" % (i + 1))
		expected += lost
	check_near(before - _dummy_hp(s), expected, 0.5, "quatro golpes somam")
