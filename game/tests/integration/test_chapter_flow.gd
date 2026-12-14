extends TestCase
## Capítulo 1 de ponta a ponta: treino (entrada, alvo, combate) e missões (Iara perto e longe).
## Servidor real e cliente ENet em localhost, porta livre.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 20.0
const FACING_MINUS_X := -PI * 0.5          # yaw da mira padrão do cliente: olha para -x (facing = (sin yaw, 0, cos yaw))
const NEAR_DUMMY := Vector3(27.6, 0.0, 0.0)   # do lado leste do alvo (x=26), olhando para -x
const FAR_FROM_IARA := Vector3(9.0, 0.0, 0.0)
const NEAR_IARA := Vector3(-3.0, 0.0, -3.0)


func _open(seed_value: int) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value), OK, "servidor de teste abre em porta livre")
	return rig


func _place(rig: RoomRig, pid: String, pos: Vector3, yaw: float) -> void:
	rig.server.session.reposition_player(pid, pos, yaw)


func test_training_entry_sends_dummy_state_to_client() -> void:
	var rig := _open(31)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	rig.server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	var drive := func(step: int) -> bool:
		return step > 5 and ari.count("training_dummy") >= 1
	await rig.run(TIMEOUT_SECONDS, drive)
	var training: TrainingSystem = rig.chapter["training"]
	check(training.is_member(pid), "jogador entra no combate do treino")
	check_eq(training.dummy_hp(), 600.0, "alvo de treino começa cheio")
	check(ari.count("training_dummy") >= 1, "cliente recebe o estado do alvo")
	rig.close()


func test_basic_attack_in_training_hits_dummy() -> void:
	var rig := _open(32)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	rig.server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	var training: TrainingSystem = rig.chapter["training"]
	var s := {"placed": false}
	var drive := func(step: int) -> bool:
		if not s["placed"] and training.is_member(pid):
			_place(rig, pid, NEAR_DUMMY, FACING_MINUS_X)
			s["placed"] = true
		if step > 10 and s["placed"] and step % 15 == 0:
			ari.queue_intent("attack")
		return training.dummy_hp() < 600.0
	await rig.run(TIMEOUT_SECONDS, drive)
	check(training.dummy_hp() < 600.0, "golpe básico no alvo de treino reduz a vida do alvo")
	check(ari.count("training_dummy") >= 2, "cliente recebe a nova vida do alvo")
	rig.close()


func test_talk_to_iara_counts_only_in_range() -> void:
	var rig := _open(33)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	_place(rig, pid, FAR_FROM_IARA, 0.0)
	var far := {"sent": false}
	var drive_far := func(step: int) -> bool:
		if step == 5 and not far["sent"]:
			ari.queue_intent("talk_npc")
			far["sent"] = true
		return step > 20
	await rig.run(TIMEOUT_SECONDS, drive_far)
	check(missions.state_of(pid, MissionIds.M01) != MissionIds.STATE_COMPLETED,
		"conversa longe da Iara não conclui a M01")
	_place(rig, pid, NEAR_IARA, 0.0)
	var near := {"sent": false}
	var drive_near := func(step: int) -> bool:
		if step == 5 and not near["sent"]:
			ari.queue_intent("talk_npc")
			near["sent"] = true
		return missions.state_of(pid, MissionIds.M01) == MissionIds.STATE_COMPLETED
	await rig.run(TIMEOUT_SECONDS, drive_near)
	check_eq(missions.state_of(pid, MissionIds.M01), MissionIds.STATE_COMPLETED,
		"conversa perto da Iara conclui a M01")
	check(ari.count("mission_state_changed") >= 1, "cliente recebe a mudança de estado da missão")
	rig.close()
