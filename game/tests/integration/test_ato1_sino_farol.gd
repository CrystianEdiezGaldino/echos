extends TestCase
## Sino mudo (M00) e farol (M06) na sala de prova, na sessão real (RoomRig com ENet em localhost):
##   - o toque no sino mudo conclui M00 e o prólogo não volta depois (entrada de novo na partida);
##   - sala de prova tem os três pontos do Ato I (sino, lente, Anil), na sala certa;
##   - o intent de conversa leva o NPC: "talk_npc" é a Iara, "talk_npc:anil" é Anil.

const CONNECT_SECONDS := 5.0
const SETTLE_SECONDS := 0.4


func after_each() -> void:
	StoryCues.prologue_on_join = false
	StoryCues.linked = false


func test_mute_bell_completes_m00_and_prologue_does_not_come_back() -> void:
	StoryCues.linked = true
	StoryCues.prologue_on_join = true
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 221, null), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count("prologue_requested"), 1, "prólogo na primeira entrada")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	check_eq(missions.state_of(pid, MissionIds.M00), MissionIds.STATE_AVAILABLE, "M00 disponível antes do sino")
	rig.server.session.interactions.complete(GameConst.PROOF_MUTE_BELL_ID, pid)
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(missions.state_of(pid, MissionIds.M00), MissionIds.STATE_COMPLETED, "o sino mudo conclui M00")
	var story: StoryCues = rig.chapter["story"]
	story._on_player_joined(pid)   # a mesma entrada de novo: só o gatilho de história, sem os outros sistemas
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count("prologue_requested"), 1, "prólogo não volta depois de M00")
	rig.close()


func test_story_points_are_registered_in_the_proof_room() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 222, null), OK, "servidor de teste abre")
	var interactions := rig.server.session.interactions
	check(interactions.has_target(GameConst.PROOF_MUTE_BELL_ID), "sino mudo registrado")
	check(interactions.has_target(GameConst.PROOF_LIGHT_ID), "lente do farol registrada")
	check(interactions.has_target(GameConst.ANIL_ID), "Anil registrado")
	check_eq(str(interactions.get_target(GameConst.ANIL_ID)["room"]), GameConst.PROOF_ROOM_ID, "Anil na sala de prova")
	check_eq(str(interactions.get_target(GameConst.PROOF_LIGHT_ID)["room"]), GameConst.PROOF_ROOM_ID,
		"lente na sala de prova")
	rig.close()


func test_talk_intent_carries_the_npc_and_defaults_to_iara() -> void:
	check_eq(MissionSystem._talk_npc_of("talk_npc"), "iara", "talk_npc é a Iara, como sempre")
	check_eq(MissionSystem._talk_npc_of("talk_npc:anil"), "anil", "talk_npc:anil é a Anil")
	check_eq(MissionSystem._talk_npc_of("talk_npc:desconhecido"), "desconhecido",
		"NPC desconhecido passa o nome e não encontra posição")
	check_eq(MissionSystem._talk_npc_of("dodge"), "", "outro intent não é conversa")
	check_eq(DialogueController.talk_intent("anil"), "talk_npc:anil", "cliente pede a conversa com Anil")
	check_eq(DialogueController.talk_intent(""), "talk_npc", "sem NPC, pede a Iara")
	check_eq(DialogueController.talk_intent("iara"), "talk_npc", "Iara mantém o intent antigo")
