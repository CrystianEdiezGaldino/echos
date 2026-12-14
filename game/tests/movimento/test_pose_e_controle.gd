extends TestCase

func test_ataque_continuo_respeita_recuperacao_e_soltar() -> void:
	var local := LocalPlayer.new()
	var evento := InputEventAction.new()
	evento.action = "attack"
	evento.pressed = true
	Input.action_press("attack")
	local._unhandled_input(evento)
	var indices := []
	for i in 25:
		local.simulate(Vector2.ZERO,Vector3.BACK,local._next_intent())
		if local.prediction.sim.started == "attack":
			indices.append(local.prediction.sim.swing_index)
	Input.action_release("attack")
	evento.pressed = false
	local._unhandled_input(evento)
	check_eq(indices,[0,1,2],"uma corrente em 25 passos")
	local.prediction.sim.basic_lock = 0
	check_eq(local._next_intent(),"","soltar encerra")
	local.free()

func test_guardar_e_rolar_interrompem_clique() -> void:
	var local := LocalPlayer.new()
	local._attack_buffer = 5
	local._dodge_buffer = 2
	check_eq(local._next_intent(),"dodge","prioridade de evasão")
	check_eq(local._next_intent(),"","sem golpe atrasado")
	local._attack_buffer = 4
	local.prediction.sim.dash_time_left = 0.08
	check_eq(local._next_intent(),"","espera arrancada")
	local.prediction.sim.dash_time_left = 0
	check_eq(local._next_intent(),"attack","sai na recuperação")
	local.free()

func test_pose_move_maos_sem_deslocar_raiz_e_sem_acumular() -> void:
	var view := PlayerView.new()
	tree.root.add_child(view)
	view._process(0)
	var pose := view.pose
	var rig := pose.rig
	var mao := rig.find_bone("mixamorig_RightHand")
	var base := rig.get_bone_global_pose(mao).origin
	var raiz := rig.get_bone_global_pose(rig.find_bone("mixamorig_Hips")).origin
	pose.aplicar(0.01,0,0.42,-1,false,0)
	var fim := rig.get_bone_global_pose(mao).origin
	check(fim.z > base.z + 0.12,"mão avança no primeiro golpe")
	for i in 24:
		pose.restaurar()
		pose.aplicar(0.01,0,0.42,-1,false,0)
	check(fim.distance_to(rig.get_bone_global_pose(mao).origin)<0.001,"sem deriva")
	check(raiz.is_equal_approx(rig.get_bone_global_pose(rig.find_bone("mixamorig_Hips")).origin),"raiz fixa")
	pose.restaurar()
	check(base.distance_to(rig.get_bone_global_pose(mao).origin)<0.001,"retorna ao clipe")
	view.free()

func test_arco_da_guarda_e_habilidade() -> void:
	var view := PlayerView.new()
	tree.root.add_child(view)
	var sim := CharacterSim.new()
	sim.apply_command({"intent":"guard"})
	view.apply_sim(sim)
	view._process(0.12)
	check(view._frente.visible,"arco da guarda")
	sim.apply_command({"intent":"dodge","dir":Vector2.RIGHT})
	view.apply_sim(sim)
	view.iniciar_conjurar()
	view._process(0.03)
	check(not view._frente.visible and view.current_clip == "rolamento","rolamento cancela postura e gesto")
	view.free()

func test_acoes_blender_cobrem_sinais_e_restauram_os_ossos() -> void:
	var view := PlayerView.new()
	tree.root.add_child(view)
	view._process(0)
	var p := view.pose
	check_eq(p.repouso.size(),40,"todos os ossos mapeados")
	for nome in ["Direto","Gancho","Giro","Guarda","Bloqueio","Impacto","Conjurar","Avanco"]:
		var mao := p.rig.find_bone("mixamorig_RightHand")
		var inicio := p.rig.get_bone_global_pose(mao)
		for i in 21:
			p._tocar(nome,i/20.0,1.0)
			var atual := p.rig.get_bone_global_pose(mao)
			check(atual.is_finite(),nome)
			if i == 10:
				check(atual.origin.distance_to(inicio.origin)>0.02,nome+" move a mão")
			p.restaurar()
		check(inicio.is_equal_approx(p.rig.get_bone_global_pose(mao)),nome+" restaura a pose")
	view.free()
