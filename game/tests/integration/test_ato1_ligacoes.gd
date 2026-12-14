extends TestCase
## Ligações do Ato I no servidor, na sessão real (RoomRig com ENet em localhost):
##   - entrar com M00 pendente manda o prólogo e o capítulo 1 (só com StoryCues.prologue_on_join);
##   - M02 concluída abre o capítulo 2 (chapter_started com número e título);
##   - sair do templo pede o estado 1 do céu, uma vez;
##   - "story_choice:<marca>" enviado pelo cliente vira marca na conta;
##   - o primeiro toque pede o estado 2 do céu e o tópico "primeiro_toque" da Sálvia;
##   - a queda da máscara do Cervo pede a narração "cap3_cervo".

const CONNECT_SECONDS := 5.0
const SETTLE_SECONDS := 0.4
const INTENT_STEPS := 20
const CHAPTER_TWO := 2
const CHAPTER_TWO_TITLE := "Templo das Marés"
const FAR_SPOT := Vector3(0.0, 0.0, 22.0)
const SKY_ECLIPSE := 1
const SKY_FIRST_TOLL := 2


func after_each() -> void:
	StoryCues.prologue_on_join = false
	StoryCues.linked = false
	CervoSystem.island_gate = false
	TempleSystem.calm_clock = GameConst.CALM_CLOCK_DEFAULT


func test_bridge_gate_stays_closed_until_porto_is_done() -> void:
	CervoSystem.island_gate = true
	var rig := _open(211)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	check(_has_gate(rig.server.session.room_obstacles(GameConst.CERVO_ROOM_ID)), "portão fechado na ponte antes do porto")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	await rig.pump_for(SETTLE_SECONDS)
	check(not _has_gate(rig.server.session.room_obstacles(GameConst.CERVO_ROOM_ID)), "M02 concluída (porto) abre o portão da ponte")
	rig.close()


## Fora do fluxo do Ato I (StoryCues.linked falso, como nos cenários de teste): M02 conclui, mas nada de história
## é enviado (sem cartão do capítulo 2) e a ponte não ganha portão.
func test_no_story_or_gate_outside_the_act_flow() -> void:
	StoryCues.linked = false
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 212, null), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count("chapter_started"), 0, "sem cartão do capítulo fora do Ato I")
	check_eq(ari.count("narration_requested"), 0, "sem narração fora do Ato I")
	check_eq(ari.count("sky_state_requested"), 0, "sem céu fora do Ato I")
	check(not _has_gate(rig.server.session.room_obstacles(GameConst.CERVO_ROOM_ID)), "sem portão fora do Ato I")
	rig.close()


func _has_gate(obstacles: Array[Rect2]) -> bool:
	for rect in obstacles:
		if rect.is_equal_approx(CervoSystem.GATE_RECT):
			return true
	return false


func _open(seed_value: int) -> RoomRig:
	StoryCues.linked = true
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value, null), OK, "servidor de teste abre")
	return rig


func _complete_m03(missions: MissionSystem, pid: String) -> void:
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	for altar in GameConst.TEMPLE_ALTAR_IDS:
		missions.push_event({"type": MissionIds.EV_ALTAR_LIT, "altar_id": str(altar)})


func _start_expedition_in_temple(rig: RoomRig, pid: String) -> void:
	var session := rig.server.session
	_complete_m03(rig.chapter["missions"], pid)
	session.interactions.complete("start_expedition", pid)
	session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	await rig.pump_for(SETTLE_SECONDS)


func _leave_temple(rig: RoomRig, pid: String) -> void:
	rig.server.session.interactions.complete(GameConst.TEMPLE_DOOR_OUT_ID, pid)
	await rig.pump_for(SETTLE_SECONDS)


## Um pedido de intenção: o cliente de teste só envia dentro do laço de passos da simulação.
func _send_intent(rig: RoomRig, ari: RoomClient, intent: String) -> void:
	var drive := func(step: int) -> bool:
		if step == 2:
			ari.queue_intent(intent)
		return step > INTENT_STEPS
	await rig.run(SETTLE_SECONDS * 5.0, drive)


func test_join_sends_prologue_and_chapter_one_when_enabled() -> void:
	StoryCues.prologue_on_join = true
	var rig := _open(101)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count("prologue_requested"), 1, "prólogo pedido uma vez, na entrada")
	check_eq(int(ari.first_data("chapter_started").get("number", 0)), 1, "capítulo 1 anunciado com o prólogo")
	check_eq(str(ari.first_data("chapter_started").get("title", "")), "O cais que mudou de lugar", "título do capítulo 1")
	rig.close()


func test_prologue_stays_off_by_default() -> void:
	var rig := _open(102)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count("prologue_requested"), 0, "sem prólogo quando desligado (testes e demonstrações)")
	rig.close()


func test_m02_done_starts_chapter_two_on_the_client() -> void:
	var rig := _open(103)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	missions.push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": "iara"})
	missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": "dummy_1"})
	missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": pid, "plate_id": GameConst.PROOF_PLATE_ID})
	await rig.pump_for(SETTLE_SECONDS)
	var data := ari.last("chapter_started")
	check_eq(int(data.get("number", 0)), CHAPTER_TWO, "M02 concluída abre o capítulo 2")
	check_eq(str(data.get("title", "")), CHAPTER_TWO_TITLE, "título do capítulo 2")
	rig.close()


func test_leaving_the_temple_sends_eclipse_sky_once() -> void:
	var rig := _open(104)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	await _start_expedition_in_temple(rig, pid)
	check_eq(ari.count("sky_state_requested"), 0, "dentro do templo o céu não muda")
	await _leave_temple(rig, pid)
	check_eq(int(ari.first_data("sky_state_requested").get("state", -1)), SKY_ECLIPSE, "sair do templo pede o estado 1")
	check_eq(ari.count("sky_state_requested"), 1, "o pedido sai uma vez por partida")
	rig.close()


func test_story_choice_from_client_is_recorded_on_the_server() -> void:
	var rig := _open(105)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var missions: MissionSystem = rig.chapter["missions"]
	check(not missions.has_story_flag(pid, "contou_iara"), "marca ainda não existe")
	await _send_intent(rig, ari, MissionIds.STORY_CHOICE_PREFIX + "contou_iara")
	check(missions.has_story_flag(pid, "contou_iara"), "marca gravada na conta pelo pedido do cliente")
	var flags: Dictionary = ari.last("mission_context").get("context", {}).get("flags", {})
	check(bool(flags.get("contou_iara", false)), "contexto de diálogo vê a marca")
	rig.close()


func test_first_toll_sends_sky_two_and_salvia_topic() -> void:
	var rig := _open(106)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var session := rig.server.session
	var missions: MissionSystem = rig.chapter["missions"]
	var temple: TempleSystem = rig.chapter["temple"]
	await _start_expedition_in_temple(rig, pid)
	await _leave_temple(rig, pid)
	missions.push_event({"type": MissionIds.EV_BRIDGE_CROSSED, "method": "echo"})
	missions.push_event({"type": MissionIds.EV_DEER_FREED})
	session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
	await rig.pump_for(SETTLE_SECONDS)
	check(temple.bell_enabled(), "sino liberado pela M04")
	temple._on_bell_held(pid, GameConst.TEMPLE_BELL_ID)
	await rig.pump_for(SETTLE_SECONDS)
	check(missions.state_of(pid, MissionIds.M05) == MissionIds.STATE_COMPLETED, "primeiro toque conclui M05")
	check(ari.count("sky_state_requested") >= 2, "céu foi pedido nos dois estados")
	check_eq(int(ari.last("sky_state_requested").get("state", -1)), SKY_FIRST_TOLL, "primeiro toque pede o estado 2")
	var topic := ari.first_data("dialogue_topic_requested")
	check_eq(str(topic.get("npc_id", "")), StoryCues.SALVIA_ID, "tópico é da Sálvia")
	check_eq(str(topic.get("topic_id", "")), StoryCues.SALVIA_TOPIC_AFTER_TOLL, "tópico primeiro_toque")
	rig.close()


func test_cervo_mask_fall_asks_for_narration_cap3() -> void:
	var rig := _open(107)
	rig.fixed_dt = 1.0 / 60.0   # tempo fixo por quadro: o gesto recebe sempre os mesmos passos
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var session := rig.server.session
	var cervo: CervoSystem = rig.chapter["cervo"]
	var missions: MissionSystem = rig.chapter["missions"]
	_complete_m03(missions, pid)
	for c in [ari, bram]:
		session.move_player_to_room(c.player_id(), GameConst.CERVO_ROOM_ID, FAR_SPOT)
	await rig.pump_for(SETTLE_SECONDS)
	cervo.world.get_combatant(CervoSystem.BOSS_ID).hp = 0.0
	await rig.pump_until(CONNECT_SECONDS, func() -> bool: return ari.count("boss_calmed")>0)
	check_eq(ari.count("cervo_liberated"),0,"a máscara continua presa até o gesto")
	var alvo := session.interactions.get_target(CervoSystem.RELEASE_ID)
	if alvo.is_empty():
		check(false,"a máscara deve aceitar interação")
		rig.close()
		return
	session.reposition_player(pid,alvo["position"],0.0)
	var gesto := func(step: int) -> bool:
		if step == 5:
			ari.queue_intent("interact")
		return step > 5+ceili(GameConst.CHEFE_RELEASE_HOLD_TIME/GameConst.SIM_DT)+10
	await rig.run(CONNECT_SECONDS,gesto)
	await rig.pump_until(CONNECT_SECONDS, func() -> bool: return missions.run_flag("bell_unlocked"))
	await rig.pump_for(SETTLE_SECONDS)
	check(ari.count("narration_requested") >= 1 and str(ari.last("narration_requested").get("topic_id", "")) == "cap3_cervo", "a máscara caída pede a narração cap3_cervo")
	rig.close()


func test_calm_clock_setting_comes_from_settings() -> void:
	var settings := Settings
	var before: Variant = settings.get_value(GameConst.SETTING_CALM_CLOCK)
	settings.values[GameConst.SETTING_CALM_CLOCK] = true
	check(load("res://main.gd").calm_clock_from_settings(), "chave ligada vira relógio calmo")
	settings.values[GameConst.SETTING_CALM_CLOCK] = false
	check(not load("res://main.gd").calm_clock_from_settings(), "chave desligada mantém o relógio")
	settings.values[GameConst.SETTING_CALM_CLOCK] = before
