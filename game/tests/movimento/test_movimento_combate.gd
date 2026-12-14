extends TestCase
## Movimento de combate no servidor: o pulo passa por cima de perigos rasteiros (onda do treino,
## anéis no chão), o rolamento atravessa um golpe pelos quadros de invulnerabilidade, e a sala de
## treino liga a altura do pulo da simulação ao combate.

const DT := GameConst.SIM_DT
const STAND := Vector3(22.0, 0.0, 1.0)   # dentro do anel do treino (centro 22,0,0, raio 3)


func _world_with(height: float) -> CombatWorld:
	var w := CombatWorld.new()
	var p := CombatantState.make_player("p1", Vector3(1.0, 0.0, 0.0))
	p.air_height = height
	w.add_combatant(p)
	w.wave.load_default(Vector3.ZERO)
	w.wave.start()
	return w


func test_clearance_rule() -> void:
	var c := CombatantState.make_player("p1")
	check(not c.clears_ground_hazard(), "no piso, o perigo rasteiro acerta")
	c.air_height = GameConst.GROUND_HAZARD_CLEARANCE
	check(c.clears_ground_hazard(), "na altura de folga, passa por cima")


func test_airborne_player_jumps_over_the_ring() -> void:
	var w := _world_with(0.8)
	CombatFixture.run(w, 1.3)
	var ev := w.drain_events()
	check_eq(w.get_combatant("p1").hp, 300.0, "sem dano no ar")
	var jumped := ev.filter(func(e: Dictionary) -> bool: return e["type"] == "dodged" and str(e.get("by", "")) == "jump")
	check_eq(jumped.size(), 1, "evento de esquiva por pulo")


func test_low_hop_still_gets_hit() -> void:
	var w := _world_with(GameConst.GROUND_HAZARD_CLEARANCE * 0.5)
	CombatFixture.run(w, 1.3)
	check_eq(w.get_combatant("p1").hp, 300.0 - 40.0, "pulo baixo demais leva o golpe")


func test_non_ground_attack_hits_airborne_player() -> void:
	var w := CombatWorld.new()
	var p := CombatantState.make_player("p1", Vector3(1.0, 0.0, 0.0))
	p.air_height = 0.9
	w.add_combatant(p)
	var entries: Array[Dictionary] = [{"at": 0.0, "warn": 0.5, "shape": "circle", "origin": Vector3.ZERO,
		"radius": 3.0, "power": 40.0, "coefficient": 1.0, "ground": false}]
	w.wave.load_entries(entries)
	w.wave.start()
	CombatFixture.run(w, 0.7)
	check_eq(w.get_combatant("p1").hp, 300.0 - 40.0, "golpe que não é rasteiro acerta no ar")


func test_roll_through_wave_uses_iframes() -> void:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1", Vector3(1.0, 0.0, 0.0)))
	w.wave.load_default(Vector3.ZERO)
	w.wave.start()
	CombatFixture.run(w, 1.2 - 2.0 * DT)
	w.try_dodge("p1", Vector3.RIGHT)
	CombatFixture.run(w, 0.2)
	check_eq(w.get_combatant("p1").hp, 300.0, "rolamento no último instante atravessa o anel")


# --- Sala de treino de ponta a ponta (sessão sem rede) ---

func _session() -> Dictionary:
	var session := NetSession.new(7)
	var proof := MatchAssembler.install_proof_room(session)
	var chapter := MatchAssembler.install_chapter(session, null, proof)
	var hello := session.hello(GameConst.PROTOCOL_VERSION, "Ari")
	var pid := str(hello["player_id"])
	session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, STAND)
	return {"session": session, "training": chapter["training"], "pid": pid, "prediction": PlayerPrediction.new()}


## Um passo: um comando do jogador e um passo do servidor (o jogador só anda com comando).
func _tick(s: Dictionary, intent: String = "") -> void:
	var prediction: PlayerPrediction = s["prediction"]
	var cmd := prediction.make_command(Vector2.ZERO, STAND + Vector3(0.0, 0.0, -1.0), intent)
	(s["session"] as NetSession).submit_commands(str(s["pid"]), [cmd])
	(s["session"] as NetSession).step()


func _ring_left(training: TrainingSystem) -> float:
	for p in training.world.wave._pending:
		if str((p["entry"] as Dictionary)["shape"]) == "circle":
			return float(p["left"])
	return -1.0


func _run_until_ring(s: Dictionary, lead: float) -> bool:
	var training: TrainingSystem = s["training"]
	for i in 200:
		var left := _ring_left(training)
		if left > 0.0 and left <= lead:
			return true
		_tick(s)
	return false


func _player_hp(s: Dictionary) -> float:
	var training: TrainingSystem = s["training"]
	return training.world.get_combatant(str(s["pid"])).hp


func _outbox_has_dodge(s: Dictionary) -> bool:
	for e in (s["session"] as NetSession).drain_outbox():
		if str(e["kind"]) == "combat_result" and str((e["data"] as Dictionary).get("result", "")) == "dodged":
			return true
	return false


func test_training_jump_over_the_ring_avoids_damage() -> void:
	var s := _session()
	check(_run_until_ring(s, 0.2), "anel do treino chega ao fim do aviso")
	_tick(s, "jump")
	for i in 10:
		_tick(s)
	check_eq(_player_hp(s), GameConst.BASE_HP, "o pulo passa por cima do anel")
	check(_outbox_has_dodge(s), "o cliente recebe a esquiva")


func test_training_standing_in_the_ring_takes_damage() -> void:
	var s := _session()
	check(_run_until_ring(s, 0.2), "anel do treino chega ao fim do aviso")
	for i in 11:
		_tick(s)
	check(_player_hp(s) < GameConst.BASE_HP, "parado no anel, leva o golpe")
