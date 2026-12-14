extends TestCase
## Queda e reanimação no treino: um jogador caído fica no lugar e um parceiro o reanima com E pelo
## interagível "revive:<id>" (já existente), segurando perto dele por REVIVE_TIME. Rede real.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 20.0
const ACT_STEP := 5
const REVIVE_STEPS := 150         # 5 s: os 3 s de reanimação mais folga
const SPOT_ARI := Vector3(20.0, 0.0, -3.0)
const SPOT_BIA := Vector3(20.0, 0.0, 3.0)


func test_partner_revives_downed_player_with_e() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 91, ProgTestUtil.make_service(ProgTestUtil.new_dir())), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	var bia := rig.add_client("Bia")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "duas pessoas entram na partida")
	var ari_id := ari.player_id()
	var bia_id := bia.player_id()
	var training: TrainingSystem = rig.chapter["training"]
	rig.server.session.move_player_to_room(ari_id, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	rig.server.session.move_player_to_room(bia_id, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	rig.server.session.reposition_player(ari_id, SPOT_ARI, 0.0)
	rig.server.session.reposition_player(bia_id, SPOT_BIA, 0.0)
	await rig.pump_for(0.5)
	training.world.apply_damage(ari_id, 99999.0, 1.0, Vector3.ZERO, "teste")
	await rig.pump_for(0.5)
	check(ari.count("player_downed") + bia.count("player_downed") >= 1, "queda chega aos dois clientes")
	check(training.world.get_combatant(ari_id).downed, "Ari está caída no servidor")
	var downed_at := training.world.get_combatant(ari_id).position
	await _revive_with_e(rig, bia, bia_id, downed_at)
	check(not training.world.get_combatant(ari_id).downed, "parceiro reanima com E")
	check(bia.count("player_revived") + ari.count("player_revived") >= 1, "reanimação chega aos clientes")
	rig.close()


func _revive_with_e(rig: RoomRig, bia: RoomClient, bia_id: String, downed_at: Vector3) -> void:
	var s := {"placed": false}
	var drive := func(step: int) -> bool:
		if not s["placed"]:
			rig.server.session.reposition_player(bia_id, downed_at + Vector3(1.0, 0.0, 0.0), 0.0)
			s["placed"] = true
		if step == ACT_STEP:
			bia.queue_intent("interact")
		return step > REVIVE_STEPS
	await rig.run(TIMEOUT_SECONDS, drive)
