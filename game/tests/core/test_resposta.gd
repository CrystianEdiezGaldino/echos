extends TestCase

func test_dodge_analogico_percorre_quatro_metros_e_para() -> void:
	var sim := CharacterSim.new()
	sim.apply_command({"intent":"dodge","dir":Vector2(0.2,0)})
	for i in 8:
		sim.apply_command({"intent":"guard"})
	check_near(sim.position.x,4,0.001,"distância da esquiva analógica")
	check(not sim.guarding,"sem custo de guarda sobreposto à esquiva")
	check_near(sim.stamina,GameConst.BASE_STAMINA-GameConst.DODGE_COST,0.01,"custo único")
	sim.apply_command({})
	check_near(sim.position.x,4,0.001,"sem passo extra")

func test_defesa_permite_recuar_sem_virar_as_costas() -> void:
	var sim := CharacterSim.new()
	sim.apply_command({"intent":"guard","dir":Vector2.DOWN,"aim":Vector3(0,0,-3)})
	check(sim.position.z > 0 and sim.guarding,"recua em guarda")
	check_near(cos(sim.yaw),-1,0.001,"protege a frente")

func test_guarda_nao_acumula_ataques_e_permite_esquivar() -> void:
	InputSetup.ensure_actions()
	var local := LocalPlayer.new()
	Input.action_press("guard")
	local._intents.append("attack")
	check(local._next_intent()=="guard","mantém guarda")
	var evento := InputEventAction.new()
	evento.action = "dodge"
	evento.pressed = true
	local._unhandled_input(evento)
	check(local._next_intent()=="dodge","esquiva prioritária")
	Input.action_release("guard")
	check(local._next_intent()=="","não solta ataque antigo")
	local.free()

func test_dialogo_limpa_comandos_mas_entrega_evento_da_missao() -> void:
	var local := LocalPlayer.new()
	local._intents.append("attack")
	local._dodge_buffer = 4
	local.frozen = true
	check(local._next_intent()=="","nenhum comando na fala")
	local.frozen = false
	local.queue_external_intent("talk_npc")
	check(local._next_intent()=="talk_npc","entrega conversa")
	check(local._next_intent()=="","sem ações represadas")
	local.free()

func test_buffer_curto_expira_e_nao_repete_esquiva() -> void:
	var local := LocalPlayer.new()
	local.prediction.sim.dodge_time_left = 0.25
	local._dodge_buffer = 4
	for i in 4:
		check(local._next_intent()=="","aguarda recuperação")
	local.prediction.sim.dodge_time_left = 0
	check(local._next_intent()=="","expirou")
	local._dodge_buffer = 2
	check(local._next_intent()=="dodge" and local._next_intent()=="","um disparo")
	local.free()
