extends TestCase
## Previsão do cliente: correção de divergência, janela de reenvio e concordância com o servidor.


func _cmd(seq: int, dir: Vector2) -> Dictionary:
	return {"seq": seq, "dir": dir, "aim": Vector3.ZERO, "intent": ""}


func test_reconcile_corrects_divergence_by_replaying_pending() -> void:
	var prediction := PlayerPrediction.new()
	var commands: Array[Dictionary] = []
	for i in 10:
		commands.append(prediction.make_command(Vector2(0.0, 1.0), Vector3.ZERO, ""))
	var server := CharacterSim.new()
	server.position = Vector3(1.0, 0.0, 0.0)  # divergência de 1 m em x
	for i in 5:
		server.apply_command(commands[i])
	prediction.reconcile({"seq": 5, "sim": server.to_dict()})
	var expected := CharacterSim.new()
	expected.position = Vector3(1.0, 0.0, 0.0)
	for i in 5:
		expected.apply_command(commands[i])
	for i in range(5, 10):
		expected.apply_command(commands[i])
	check_near(prediction.sim.position.x, expected.position.x, 0.0001, "x reconciliado")
	check_near(prediction.sim.position.z, expected.position.z, 0.0001, "z reconciliado")
	check_eq(prediction.pending_count(), 5, "só os não confirmados ficam")


func test_matching_server_keeps_prediction_stable() -> void:
	var prediction := PlayerPrediction.new()
	var server := CharacterSim.new()
	for i in 12:
		var cmd := prediction.make_command(Vector2(0.6, 0.8), Vector3.ZERO, "")
		server.apply_command(cmd)
	var before := prediction.sim.position
	prediction.reconcile({"seq": 12, "sim": server.to_dict()})
	check_near(prediction.sim.position.distance_to(before), 0.0, 0.0001, "sem divergência, sem salto")


func test_window_sends_oldest_unacknowledged_first() -> void:
	var prediction := PlayerPrediction.new()
	for i in GameConst.COMMAND_BATCH_MAX + 10:
		prediction.make_command(Vector2.ZERO, Vector3.ZERO, "")
	var window := prediction.window()
	check_eq(window.size(), GameConst.COMMAND_BATCH_MAX, "janela limitada")
	check_eq(window[0]["seq"], 1, "começa pelo mais antigo")


func test_sequence_numbers_are_consecutive() -> void:
	var prediction := PlayerPrediction.new()
	for i in 3:
		prediction.make_command(Vector2.ZERO, Vector3.ZERO, "")
	check_eq(prediction.last_seq(), 3, "sequência contínua")
