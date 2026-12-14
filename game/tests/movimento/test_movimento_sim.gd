extends TestCase
## Movimento de combate na simulação (servidor e previsão usam o mesmo CharacterSim):
## pulo com altura e gravidade, dash com cargas, rolamento com invulnerabilidade e a corrente do básico.

const DT := GameConst.SIM_DT


func _cmd(sim: CharacterSim, dir: Vector2 = Vector2.ZERO, intent: String = "", aim: Vector3 = Vector3.ZERO) -> void:
	sim.apply_command({"dir": dir, "aim": aim, "intent": intent})


func _idle(sim: CharacterSim, steps: int, dir: Vector2 = Vector2.ZERO) -> void:
	for i in steps:
		_cmd(sim, dir)


func _ticks(seconds: float) -> int:
	return int(round(seconds / DT))


# --- Pulo ---

func test_jump_reaches_height_and_lands_in_airtime() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "jump")
	check_eq(sim.started, "jump", "pulo começa")
	var peak := sim.height
	var air_ticks := 1
	while sim.height > 0.0 and air_ticks < 120:
		_cmd(sim)
		peak = maxf(peak, sim.height)
		air_ticks += 1
	check_near(peak, GameConst.JUMP_HEIGHT, 0.05, "altura máxima do pulo")
	check_near(float(air_ticks) * DT, CharacterSim.jump_airtime(), 2.0 * DT, "tempo no ar")
	check_eq(sim.height, 0.0, "volta ao piso")
	check_eq(sim.vertical_speed, 0.0, "sem velocidade vertical no piso")
	check_eq(sim.position.y, 0.0, "a posição lógica continua no piso")


func test_jump_only_from_the_ground() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "jump")
	_idle(sim, 3)
	var speed_before := sim.vertical_speed
	_cmd(sim, Vector2.ZERO, "jump")
	check_eq(sim.started, "", "segundo pulo no ar não começa")
	check_eq(sim.denied, "jump:ar", "motivo: está no ar")
	check(sim.vertical_speed < speed_before, "a gravidade segue")


func test_jump_keeps_full_air_control() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(1.0, 0.0), "jump")
	_idle(sim, 14, Vector2(1.0, 0.0))
	check_near(sim.position.x, GameConst.MOVE_SPEED * 15.0 * DT, 0.01, "anda no ar na velocidade normal")


func test_jump_time_above_ground_hazards_is_generous() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "jump")
	var above := 0
	for i in 30:
		if sim.height >= GameConst.GROUND_HAZARD_CLEARANCE:
			above += 1
		_cmd(sim)
	check(float(above) * DT >= 0.4, "pelo menos 0,4 s acima dos perigos rasteiros (%.2f s)" % (float(above) * DT))


func test_no_guard_in_the_air() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "jump")
	_cmd(sim, Vector2.ZERO, "guard")
	check(not sim.guarding, "sem guarda no ar")


# --- Dash ---

func test_dash_covers_distance_fast_without_iframes_or_vigor() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(0.0, 1.0), "dash")
	check_eq(sim.started, "dash", "dash começa")
	check_eq(sim.iframes_left, 0.0, "dash não dá invulnerabilidade")
	_idle(sim, _ticks(GameConst.DASH_TIME) - 1)
	check_near(sim.position.z, GameConst.DASH_DISTANCE, 0.01, "distância do dash")
	check_eq(sim.dash_time_left, 0.0, "dash termina no tempo")
	check_near(sim.stamina, GameConst.BASE_STAMINA, 0.001, "dash não gasta vigor")
	_idle(sim, 3)
	check_near(sim.position.z, GameConst.DASH_DISTANCE, 0.01, "para depois do dash")


func test_dash_is_faster_and_shorter_than_the_roll() -> void:
	var dash_speed := GameConst.DASH_DISTANCE / GameConst.DASH_TIME
	var roll_speed := GameConst.DODGE_DISTANCE / GameConst.DODGE_TIME
	check(dash_speed > roll_speed, "dash mais rápido que o rolamento")
	check(GameConst.DASH_DISTANCE < GameConst.DODGE_DISTANCE, "dash mais curto que o rolamento")


func test_dash_without_direction_goes_forward() -> void:
	var sim := CharacterSim.new()
	sim.yaw = PI * 0.5   # frente = +x
	_cmd(sim, Vector2.ZERO, "dash", sim.position + Vector3(10.0, 0.0, 0.0))
	_idle(sim, _ticks(GameConst.DASH_TIME))
	check_near(sim.position.x, GameConst.DASH_DISTANCE, 0.01, "segue a frente do personagem")


func test_dash_charges_run_out_and_recharge_one_at_a_time() -> void:
	var sim := CharacterSim.new()
	check_eq(sim.dash_charges, GameConst.DASH_CHARGES, "começa com as cargas cheias")
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	_idle(sim, _ticks(GameConst.DASH_TIME))
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	_idle(sim, _ticks(GameConst.DASH_TIME))
	check_eq(sim.dash_charges, 0, "duas cargas gastas")
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	check_eq(sim.started, "", "sem carga, sem dash")
	check_eq(sim.denied, "dash:cargas", "motivo: cargas")
	_idle(sim, _ticks(GameConst.DASH_RECHARGE))
	check_eq(sim.dash_charges, 1, "uma carga volta depois de DASH_RECHARGE")
	_idle(sim, _ticks(GameConst.DASH_RECHARGE))
	check_eq(sim.dash_charges, GameConst.DASH_CHARGES, "a segunda volta depois de mais DASH_RECHARGE")
	check_eq(sim.dash_recharge, 0.0, "recarga parada com as cargas cheias")


func test_air_dash_holds_height_then_falls() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "jump")
	_idle(sim, 6)
	var h := sim.height
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	check_near(sim.height, h, 0.0001, "o dash no ar segura a altura")
	_idle(sim, _ticks(GameConst.DASH_TIME) + 30)
	check_eq(sim.height, 0.0, "depois cai até o piso")


# --- Rolamento ---

func test_roll_keeps_iframes_cost_and_distance() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(1.0, 0.0), "dodge")
	check_eq(sim.started, "dodge", "rolamento começa")
	check(sim.iframes_left > 0.0, "invulnerável")
	_idle(sim, _ticks(GameConst.DODGE_TIME))
	check_near(sim.position.x, GameConst.DODGE_DISTANCE, 0.01, "4 m de rolamento")
	check_near(sim.stamina, GameConst.BASE_STAMINA - GameConst.DODGE_COST, 0.001, "30 de vigor")


func test_roll_without_vigor_is_denied_with_reason() -> void:
	var sim := CharacterSim.new()
	sim.stamina = GameConst.DODGE_COST - 1.0
	_cmd(sim, Vector2(1.0, 0.0), "dodge")
	check_eq(sim.started, "", "sem vigor não rola")
	check_eq(sim.denied, "dodge:vigor", "motivo: vigor")
	check_eq(sim.iframes_left, 0.0, "sem invulnerabilidade")


func test_roll_cancels_dash_and_swing() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	_cmd(sim, Vector2(0.0, 1.0), "dodge")
	check_eq(sim.dash_time_left, 0.0, "rolamento corta o dash")
	_idle(sim, _ticks(GameConst.DODGE_TIME) + 1)
	_cmd(sim, Vector2.ZERO, "attack", Vector3(0.0, 0.0, -10.0))
	check(sim.swing_left > 0.0, "golpe")
	_cmd(sim, Vector2(1.0, 0.0), "dodge")
	check_eq(sim.swing_left, 0.0, "rolamento corta o golpe")
	check_eq(sim.basic_lock, 0.0, "e a recuperação do básico")


func test_roll_works_in_the_air() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "jump")
	_idle(sim, 3)
	_cmd(sim, Vector2(1.0, 0.0), "dodge")
	check_eq(sim.started, "dodge", "rolamento no ar (servidor do combate não sabe de pulo: não pode divergir)")


func test_jump_is_blocked_while_rolling_or_dashing() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(1.0, 0.0), "dodge")
	_cmd(sim, Vector2.ZERO, "jump")
	check_eq(sim.denied, "jump:ocupado", "sem pulo no meio do rolamento")
	var dasher := CharacterSim.new()
	_cmd(dasher, Vector2(1.0, 0.0), "dash")
	_cmd(dasher, Vector2.ZERO, "jump")
	check_eq(dasher.denied, "jump:ocupado", "sem pulo no meio do dash")


# --- Básico em corrente ---

func test_attack_faces_aim_and_steps_forward() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "attack", Vector3(10.0, 0.0, 0.0))
	check_eq(sim.started, "attack", "golpe começa")
	check_eq(sim.swing_index, 0, "primeiro golpe")
	check_near(sin(sim.yaw), 1.0, 0.001, "vira para a mira")
	_idle(sim, 6)
	check_near(sim.position.x, float(GameConst.BASIC_LUNGE[0]), 0.01, "passo curto à frente")


func test_attack_slows_walking_during_swing() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(0.0, 1.0), "attack", Vector3(0.0, 0.0, -10.0))
	var z_after_first := sim.position.z
	check(z_after_first < GameConst.MOVE_SPEED * DT, "anda mais devagar no golpe")


func test_attack_chain_mirrors_combatant_state() -> void:
	var sim := CharacterSim.new()
	var c := CombatantState.make_player("p1")
	var mismatches := 0
	var accepted := 0
	for i in 150:
		var press := i % 3 == 0
		var intent := "attack" if press else ""
		if i == 70:
			intent = "dodge"
		_cmd(sim, Vector2.ZERO, intent, Vector3(0.0, 0.0, -5.0))
		var server_ok := false
		var server_index := -1
		if intent == "attack":
			var res := c.try_basic()
			server_ok = bool(res["ok"])
			server_index = int(res.get("index", -1))
		elif intent == "dodge":
			c.try_dodge(Vector3.RIGHT)
		c.step(DT)
		var sim_ok := sim.started == "attack"
		if sim_ok != server_ok or (sim_ok and sim.swing_index != server_index):
			mismatches += 1
		if sim_ok:
			accepted += 1
	check_eq(mismatches, 0, "previsão do golpe igual à regra do combate")
	check(accepted >= 8, "vários golpes aceitos (%d)" % accepted)


func test_chain_cycles_three_hits_and_resets_after_pause() -> void:
	var sim := CharacterSim.new()
	var indices: Array[int] = []
	for i in 3:
		_cmd(sim, Vector2.ZERO, "attack", Vector3(0.0, 0.0, -5.0))
		indices.append(sim.swing_index)
		_idle(sim, _ticks(GameConst.BASIC_INTERVAL))
	check_eq(indices, [0, 1, 2] as Array[int], "três golpes em sequência")
	_idle(sim, 60)
	_cmd(sim, Vector2.ZERO, "attack", Vector3(0.0, 0.0, -5.0))
	check_eq(sim.swing_index, 0, "pausa longa volta ao primeiro")


# --- Estado e reconciliação ---

func test_round_trip_keeps_new_movement_state() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2(1.0, 0.0), "jump")
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	_cmd(sim, Vector2.ZERO, "attack", Vector3(5.0, 0.0, 0.0))
	var other := CharacterSim.new()
	other.load_dict(sim.to_dict())
	check_near(other.height, sim.height, 0.0001, "altura")
	check_near(other.vertical_speed, sim.vertical_speed, 0.0001, "velocidade vertical")
	check_near(other.dash_time_left, sim.dash_time_left, 0.0001, "dash")
	check_eq(other.dash_charges, sim.dash_charges, "cargas")
	check_near(other.dash_recharge, sim.dash_recharge, 0.0001, "recarga")
	check_eq(other.basic_index, sim.basic_index, "corrente")
	check_near(other.basic_lock, sim.basic_lock, 0.0001, "recuperação")
	check_near(other.swing_left, sim.swing_left, 0.0001, "golpe")
	check_near(other.lunge_left, sim.lunge_left, 0.0001, "passo à frente")


func test_prediction_with_latency_converges_after_jump_dash_roll_and_combo() -> void:
	var prediction := PlayerPrediction.new()
	var server := CharacterSim.new()
	var sent: Array[Dictionary] = []
	var script := {5: "jump", 12: "dash", 30: "dodge", 45: "attack", 58: "attack", 71: "attack", 80: "dash"}
	var worst := 0.0
	const LAG := 6
	for i in 120:
		var dir := Vector2(cos(float(i) * 0.05), sin(float(i) * 0.05))
		sent.append(prediction.make_command(dir, Vector3(3.0, 0.0, -2.0), str(script.get(i, ""))))
		if i >= LAG:
			server.apply_command(sent[i - LAG])
			var ack := {"seq": int(sent[i - LAG]["seq"]), "sim": server.to_dict()}
			worst = maxf(worst, prediction.reconcile(ack))
	check_near(worst, 0.0, 0.0001, "sem correção: previsão e servidor iguais com 200 ms de atraso")
	for i in range(120 - LAG, 120):
		server.apply_command(sent[i])
	check_near(prediction.sim.position.distance_to(server.position), 0.0, 0.0001, "mesma posição no fim")
	check_near(prediction.sim.height, server.height, 0.0001, "mesma altura no fim")


func test_reconcile_corrects_a_server_side_denied_roll() -> void:
	var prediction := PlayerPrediction.new()
	var server := CharacterSim.new()
	server.stamina = 0.0   # o servidor sabe que o vigor acabou (golpe recebido, por exemplo)
	var cmd := prediction.make_command(Vector2(1.0, 0.0), Vector3.ZERO, "dodge")
	for i in 4:
		prediction.make_command(Vector2.ZERO, Vector3.ZERO, "")
	server.apply_command(cmd)
	prediction.reconcile({"seq": 1, "sim": server.to_dict()})
	check(prediction.sim.position.x < 1.0, "a previsão volta para onde o servidor deixou (%.2f)" % prediction.sim.position.x)
	check_eq(prediction.sim.iframes_left, 0.0, "sem invulnerabilidade prevista")


func test_room_restart_resets_the_predicted_combat_state() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, Vector2.ZERO, "attack", Vector3(0.0, 0.0, -5.0))
	_idle(sim, _ticks(GameConst.BASIC_INTERVAL))
	_cmd(sim, Vector2(1.0, 0.0), "dash")
	sim.reset_combat()
	var c := CombatantState.make_player("p1")
	c.restore_full()
	check_eq(sim.basic_index, c.basic_index, "corrente volta ao primeiro golpe, como no combate")
	check_eq(sim.basic_lock, c.basic_lock, "sem recuperação")
	check_eq(sim.dash_charges, GameConst.DASH_CHARGES, "cargas cheias")
	check_eq(sim.dash_time_left, 0.0, "sem dash em andamento")
