extends TestCase
## M02 (Treino do cais) completa com a sala de treino de verdade: esquiva da onda conta o passo
## "esquiva", golpe no alvo conta "alvo" e gravar a placa conclui. Servidor real e cliente ENet.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 30.0
const NEAR_IARA := Vector3(-3.0, 0.0, -3.0)
const NEAR_DUMMY := Vector3(27.6, 0.0, 0.0)
const FACING_MINUS_X := -PI * 0.5
const DUMMY_ID := "dummy_1"
const DODGE_DIR := Vector2(0.0, 1.0)
const ATTACK_EVERY := 15          # passos entre golpes básicos
const PLATE_HOLD_STEPS := 60      # 2 s, mais que os 1,5 s de E segurado
const DODGE_SETTLE_STEPS := 20    # passos (0,67 s) até a esquiva acabar
const PLATE_STAND_OFFSET := Vector3(0.0, 0.0, 1.0)


func test_dodge_in_wave_hit_target_and_plate_complete_m02() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 81, ProgTestUtil.make_service(ProgTestUtil.new_dir())), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	var training: TrainingSystem = rig.chapter["training"]
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	await rig.pump_for(0.3)
	check_eq(missions.state_of(pid, MissionIds.M01), MissionIds.STATE_COMPLETED, "M01 concluída pela Iara")
	rig.server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	await _wait_warning(rig, ari)
	check(ari.count("danger_warning") >= 1, "a onda do treino avisa antes de bater")
	ari.dir = DODGE_DIR
	ari.queue_intent("dodge")
	var dodged := func(_step: int) -> bool:
		return missions.state_of(pid, MissionIds.M02) == MissionIds.STATE_ACTIVE
	await rig.run(TIMEOUT_SECONDS, dodged)
	check_eq(missions.state_of(pid, MissionIds.M02), MissionIds.STATE_ACTIVE, "esquiva da onda conta o passo de M02")
	ari.dir = Vector2.ZERO
	await _settle(rig)
	await _hit_dummy(rig, ari, training)
	check(training.dummy_hp() < 600.0, "golpe básico acerta o alvo de treino")
	check_eq(missions.state_of(pid, MissionIds.M02), MissionIds.STATE_ACTIVE, "alvo sozinho não completa M02")
	await _plate(rig, ari, missions, pid)
	check_eq(missions.state_of(pid, MissionIds.M02), MissionIds.STATE_COMPLETED, "esquiva, alvo e placa completam M02")
	rig.close()


## Espera a primeira mensagem de aviso da onda; o jogador fica parado.
func _wait_warning(rig: RoomRig, ari: RoomClient) -> void:
	var drive := func(_step: int) -> bool:
		return ari.count("danger_warning") >= 1
	await rig.run(TIMEOUT_SECONDS, drive)


## Deixa a esquiva terminar (0,3 s) antes de reposicionar: ela ainda desloca o personagem no combate.
func _settle(rig: RoomRig) -> void:
	var drive := func(step: int) -> bool:
		return step > DODGE_SETTLE_STEPS
	await rig.run(TIMEOUT_SECONDS, drive)


func _hit_dummy(rig: RoomRig, ari: RoomClient, training: TrainingSystem) -> void:
	var s := {"placed": false}
	var drive := func(step: int) -> bool:
		if not s["placed"]:
			rig.server.session.reposition_player(ari.player_id(), NEAR_DUMMY, FACING_MINUS_X)
			s["placed"] = true
		if step > 10 and step % ATTACK_EVERY == 0:
			ari.queue_intent("attack")
		return training.dummy_hp() < 600.0
	await rig.run(TIMEOUT_SECONDS, drive)


func _plate(rig: RoomRig, ari: RoomClient, missions: MissionSystem, pid: String) -> void:
	var plate := ProofRoomSystem.load_layout()["plate"] as Vector3
	var s := {"placed": false, "held": 0}
	rig.server.session.move_player_to_room(pid, GameConst.PROOF_ROOM_ID, GameConst.PROOF_SPAWN_BACK)
	var drive := func(step: int) -> bool:
		if not s["placed"]:
			rig.server.session.reposition_player(pid, plate + PLATE_STAND_OFFSET, 0.0)
			s["placed"] = true
		if step == 5:
			ari.queue_intent("interact")
		return step > 5 and missions.state_of(pid, MissionIds.M02) == MissionIds.STATE_COMPLETED \
			or step > PLATE_HOLD_STEPS + 5
	await rig.run(TIMEOUT_SECONDS, drive)
