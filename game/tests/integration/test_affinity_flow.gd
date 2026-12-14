extends TestCase
## Afinidade por personagem na sessão real: o cliente recebe a afinidade junto com o nome do personagem
## (Aria = Vendaval, Bram = Maré), e a sala de treino entrega as quatro técnicas dessa afinidade.
## Sem rede: tabela pura. Com rede: servidor real e clientes ENet em localhost.

const CONNECT_SECONDS := 5.0


func after_each() -> void:
	CharacterAffinity.solo_character = ""


func test_table_maps_approved_characters_to_their_affinity() -> void:
	check_eq(CharacterAffinity.affinity_of("aria"), "vendaval", "Aria é Vendaval")
	check_eq(CharacterAffinity.affinity_of("bram"), "mare", "Bram é Maré")
	check_eq(CharacterAffinity.affinity_of("iris"), "brasa", "Íris é Brasa")


func test_slots_follow_q_r_f_c_order_of_the_affinity() -> void:
	var slots := CharacterAffinity.slots_for("vendaval")
	check_eq(slots["Q"], "vendaval_lamina", "Q da Vendaval é a lâmina")
	check_eq(slots["R"], "vendaval_salto", "R da Vendaval é o salto")
	check_eq(slots["F"], "vendaval_vortice", "F da Vendaval é o vórtice")
	check_eq(slots["C"], "vendaval_moncao", "C da Vendaval é o moncão")


func test_solo_override_only_replaces_first_portrait() -> void:
	CharacterAffinity.solo_character = "bram"
	check_eq(CharacterAffinity.character_for_portrait("aria"), "bram", "primeiro retrato vira o escolhido")
	check_eq(CharacterAffinity.character_for_portrait("iris"), "iris", "outros retratos seguem o seu")


func test_client_receives_affinity_and_training_gives_its_techniques() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 91, null), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	var bram := rig.add_client("Bram")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var session := rig.server.session
	var training: TrainingSystem = rig.chapter["training"]
	check_eq(str(ari.last("character_affinity").get("affinity", "")), "vendaval", "Aria chega como Vendaval")
	check_eq(str(bram.last("character_affinity").get("affinity", "")), "mare", "Bram chega como Maré")
	check_eq(str(bram.last("character_affinity").get("name", "")), "Bram", "nome vai junto com a afinidade")
	for c in [ari, bram]:
		session.move_player_to_room(c.player_id(), GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	await rig.pump_for(0.4)
	var aria_slots := training.world.get_combatant(ari.player_id()).slots
	check_eq(aria_slots.get("Q", ""), "vendaval_lamina", "treino da Aria dá a lâmina no Q")
	check_eq(aria_slots.get("C", ""), "vendaval_moncao", "treino da Aria dá o moncão no C")
	var bram_slots := training.world.get_combatant(bram.player_id()).slots
	check_eq(bram_slots.get("Q", ""), "mare_arco", "treino do Bram dá o arco no Q")
	rig.close()
