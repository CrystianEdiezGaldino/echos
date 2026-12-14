extends TestCase
## Ligações de missão no servidor: recompensa gravada no PersistStore (sem duplicar e sobrevivendo
## a reinício), falha de missão por relógio, hook de chefe e início da expedição. Usa a rede real.

const CONNECT_SECONDS := 5.0
const SETTLE_SECONDS := 0.4


func _store_dir() -> String:
	return ProgTestUtil.new_dir()


func test_grant_item_twice_does_not_duplicate_and_survives_restart() -> void:
	var dir := _store_dir()
	var svc := ProgTestUtil.make_service(dir)
	var first := svc.grant_item("c1", "bussola", "run_a")
	var second := svc.grant_item("c1", "bussola", "run_a")
	check(bool(first["created"]), "primeira concessão grava o item")
	check(bool(second["duplicate"]) and not bool(second["created"]), "segunda concessão não duplica")
	check_eq(svc.items_of("c1"), ["bussola"], "um item só depois de duas concessões")
	var reopened := ProgressionService.new(PersistStore.new(dir))
	check_eq(reopened.items_of("c1"), ["bussola"], "reiniciar o serviço mantém o item")
	check(bool(reopened.grant_item("c1", "bussola", "run_b")["duplicate"]), "depois do reinício continua sem duplicar")


func test_mission_reward_reaches_store_and_client_once() -> void:
	var dir := _store_dir()
	var svc := ProgTestUtil.make_service(dir)
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 61, svc), OK, "servidor de teste abre com progressão")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	rig.chapter["missions"].push_event({"type": "talk_npc", "actor": pid, "npc": "iara"})
	await rig.pump_for(SETTLE_SECONDS)
	check(ari.count("item_collected") == 1, "cliente recebe item_collected da bússola")
	check_eq(ari.first_data("item_collected").get("item_id", ""), "bussola", "item_collected traz a bússola")
	var summary := ari.first_data("reward_summary")
	check((summary.get("rewards", []) as Array).size() == 1, "reward_summary traz a recompensa de missão")
	check_eq(svc.items_of(pid), ["bussola"], "bússola gravada no PersistStore")
	rig.chapter["missions"].push_event({"type": "talk_npc", "actor": pid, "npc": "iara"})
	await rig.pump_for(SETTLE_SECONDS)
	check(ari.count("item_collected") == 1, "repetir a conversa não concede a bússola de novo")
	rig.close()
	var reopened := ProgressionService.new(PersistStore.new(dir))
	check_eq(reopened.items_of(pid), ["bussola"], "reinício do servidor mantém a bússola")


func test_time_expiry_marks_active_mission_as_failed() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 62), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	missions.push_event({"type": "talk_npc", "actor": pid, "npc": "iara"})
	missions.push_event({"type": "dodge", "actor": pid})
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(missions.state_of(pid, "M02"), "active", "M02 começa com a primeira etapa")
	missions.push_event({"type": "time_expired"})
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(missions.state_of(pid, "M02"), "failed", "relógio zerado falha a missão ativa")
	var failed := false
	for ev in ari.events:
		if ev["kind"] == "mission_state_changed" and ev["data"].get("state", "") == "failed":
			failed = true
	check(failed, "cliente recebe mission_state_changed com 'failed'")
	rig.close()


func test_boss_state_is_sent_to_client() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 63), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var missions: MissionSystem = rig.chapter["missions"]
	missions.set_boss_active(true)
	await rig.pump_for(SETTLE_SECONDS)
	var data := ari.first_data("boss_state_changed")
	check_eq(data.get("boss_id", ""), MissionSystem.BOSS_ID, "boss_state_changed identifica o Cervo")
	check_eq(int(data.get("phase", -1)), MissionSystem.BOSS_PHASE_COMBAT, "chefe ativo vai com fase de combate")
	missions.set_boss_active(false)
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(int(ari.last("boss_state_changed").get("phase", -1)), MissionSystem.BOSS_PHASE_OFF, "chefe desligado volta à fase zero")
	rig.close()


func test_start_expedition_opens_party_once() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 64), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var missions: MissionSystem = rig.chapter["missions"]
	var before := ari.count("party_state")
	check(not missions.expedition_started(), "expedição ainda não começou")
	missions._on_start_expedition(ari.player_id(), "start_expedition")
	missions._on_start_expedition(ari.player_id(), "start_expedition")
	await rig.pump_for(SETTLE_SECONDS)
	check(missions.expedition_started(), "iniciar a expedição marca o início")
	check(ari.count("party_state") > before, "o grupo recebe o estado de grupo ao iniciar")
	rig.close()


func test_temple_completion_delivers_stage_once() -> void:
	var dir := _store_dir()
	var svc := ProgTestUtil.make_service(dir)
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 65, svc), OK, "servidor de teste abre com progressão")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	missions.push_event({"type": "talk_npc", "actor": pid, "npc": "iara"})
	missions.push_event({"type": "dodge", "actor": pid})
	missions.push_event({"type": "target_hit", "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": "plate_engraved", "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	for altar in ["altar_1", "altar_2", "altar_3"]:
		missions.push_event({"type": "altar_lit", "altar_id": altar})
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(missions.state_of(pid, "M03"), "completed", "três altares distintos completam M03")
	var stage_summary: Dictionary = ari.last("reward_summary")
	var stages: Array = stage_summary.get("stages", [])
	check(stages.size() == 1 and stages[0].get("stage", "") == "templo", "reward_summary traz a etapa templo")
	var char_after := svc.repo.get_record(PersistRepository.CHARACTER, pid)
	check_eq(int(char_after.get("level", -1)), 2, "templo (120 XP) leva o personagem ao nível 2")
	check_eq(int(char_after.get("xp", -1)), 20, "sobram 20 XP no nível 2 depois de 120 do templo")
	# Repetir a mesma entrega não paga de novo.
	svc.deliver_stage({"run_id": "cais", "stage": "templo", "character_id": pid, "contribution": 1.0, "connected": true})
	check_eq(int(svc.repo.get_record(PersistRepository.CHARACTER, pid).get("xp", -1)), 20, "reenviar o templo não altera o saldo")
	rig.close()
