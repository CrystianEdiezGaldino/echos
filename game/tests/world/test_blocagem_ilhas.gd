extends TestCase
## Blocagem das ilhas e portões (frente Ilhas). Dois grupos de testes:
##   1) cena de produção (arquipelago.tscn): cada ilha tem Blocagem com os marcadores do roteiro, marcadores com
##      chão sob eles, e um portão fechado na ponte de saída de cada ilha (só geometria, sem mecânica);
##   2) mecânica do portão (PortaoIlha): começa fechado, só abre com o id da própria ilha, tira a colisão e
##      desce a folha. Essa mecânica é ligada só na cena de teste; aqui ela é ligada à mão.

const CENA := "res://world/ilhas/arquipelago.tscn"
const CENA_PORTAO := "res://world/ilhas/blocagem/portao_ilha.tscn"
const FRAMES_DE_FISICA := 2
const ALTURA_SONDA := 6.0
const PROFUNDIDADE_SONDA := 30.0
const TEMPO_ABERTURA := 2.2                 # s: a animação dura 1,8 s
const TOLERANCIA_QUEDA := 0.05
const PASSOS_DE_TESTE := 120            # 4 s de comandos na simulação do servidor

## Marcadores obrigatórios por ilha (a frente de puzzles e encontros usa estes nomes).
const MARCADORES_POR_ILHA := {
	"Porto": ["ponto_bussola", "chegada_cais", "puzzle_1", "encontro_1", "encontro_2", "reserva_puzzle_2", "saida_ponte"],
	"Templo": ["entrada_ponte", "puzzle_1", "puzzle_2", "encontro_1", "encontro_2", "sino_templo", "reserva_puzzle_3", "saida_ponte"],
	"Arena": ["entrada_ponte", "chefe_arena", "puzzle_1", "reserva_puzzle_2", "saida_ponte"],
	"Sino": ["entrada_ponte", "escadaria", "puzzle_1", "npc_salvia", "reserva_puzzle_2", "saida_ponte"],
	"Farol": ["entrada_ponte", "puzzle_1", "bancada_tain", "diario_anil", "mapa_farol", "reserva_puzzle_2", "saida_barco"],
}
const PORTOES := {
	"Portao_porto": Vector3(36.0, 1.75, 0.0),
	"Portao_templo": Vector3(108.0, 1.75, 0.0),
	"Portao_arena": Vector3(180.0, 1.75, 0.0),
	"Portao_sino": Vector3(252.0, 1.75, 0.0),
}
const MARCADORES_DE_PONTE := ["placa_ponte_2", "encontro_ponte_2_gaivota", "encontro_ponte_2_enguia_1", "encontro_ponte_2_enguia_2"]


func test_cada_ilha_tem_blocagem_com_marcadores_do_roteiro() -> void:
	var raiz := await _montar(load(CENA))
	for ilha in MARCADORES_POR_ILHA:
		var bloco := raiz.get_node_or_null("%s/Blocagem" % ilha)
		check(bloco != null, "%s sem Blocagem" % ilha)
		if bloco == null:
			continue
		var pontos := bloco.get_node_or_null("Pontos")
		check(pontos != null, "%s sem Pontos" % ilha)
		if pontos == null:
			continue
		for nome in MARCADORES_POR_ILHA[ilha]:
			check(pontos.get_node_or_null(nome) is Marker3D, "%s sem o marcador %s dentro de Pontos" % [ilha, nome])
	raiz.queue_free()


func test_marcadores_da_blocagem_tem_chao() -> void:
	var raiz := await _montar(load(CENA))
	var espaco := raiz.get_world_3d().direct_space_state
	for ilha in MARCADORES_POR_ILHA:
		for nome in MARCADORES_POR_ILHA[ilha]:
			var marcador := raiz.find_child(nome, true, false) as Node3D
			if marcador == null:
				continue
			var origem := marcador.global_position + Vector3.UP * ALTURA_SONDA
			var consulta := PhysicsRayQueryParameters3D.create(origem, origem + Vector3.DOWN * PROFUNDIDADE_SONDA)
			check(not espaco.intersect_ray(consulta).is_empty(), "sem chão sob %s em %s" % [nome, ilha])
	raiz.queue_free()


func test_marcadores_das_pontes_existem() -> void:
	var raiz := await _montar(load(CENA))
	for nome in MARCADORES_DE_PONTE:
		check(raiz.find_child(nome, true, false) is Marker3D, "falta o marcador de ponte %s" % nome)
	raiz.queue_free()


func test_um_portao_fechado_em_cada_ponte_de_saida() -> void:
	var raiz := await _montar(load(CENA))
	for nome in PORTOES:
		var portao := raiz.get_node_or_null(nome) as Node3D
		check(portao != null, "falta %s" % nome)
		if portao == null:
			continue
		check(portao.position.is_equal_approx(PORTOES[nome]), "%s fora da ponte: %s" % [nome, str(portao.position)])
		var forma := portao.get_node_or_null("Colisao/Forma") as CollisionShape3D
		check(forma != null and not forma.disabled, "%s sem colisão ativa" % nome)
	raiz.queue_free()


func test_ids_das_ilhas_batem_com_os_nos_da_cena() -> void:
	check_eq(GameConst.ISLAND_IDS.size(), 5, "ISLAND_IDS deve ter as cinco ilhas")
	var esperados := ["porto", "templo", "arena", "sino", "farol"]
	for i in esperados.size():
		check_eq(GameConst.ISLAND_IDS[i], esperados[i], "ISLAND_IDS fora de ordem")


func test_portao_comeca_fechado() -> void:
	var portao := await _portao("porto")
	check(not portao.esta_aberto(), "portão começou aberto")
	check(not _forma(portao).disabled, "portão fechado sem colisão")
	portao.get_parent().remove_child(portao)
	portao.free()


func test_sinal_de_outra_ilha_nao_abre() -> void:
	var portao := await _portao("porto")
	EventBus.island_completed.emit("templo")
	await tree.process_frame
	check(not portao.esta_aberto(), "portão do porto abriu com o sinal do templo")
	check(not _forma(portao).disabled, "colisão sumiu com o sinal de outra ilha")
	portao.get_parent().remove_child(portao)
	portao.free()


func test_sinal_da_propria_ilha_abre_e_tira_a_colisao() -> void:
	var portao := await _portao("porto")
	var folha := portao.get_node("Folha") as Node3D
	var altura_inicial := folha.position.y
	EventBus.island_completed.emit("porto")
	await tree.create_timer(TEMPO_ABERTURA).timeout
	check(portao.esta_aberto(), "portão não abriu com o sinal da própria ilha")
	check(_forma(portao).disabled, "colisão do portão continua ativa depois de aberto")
	check_near(folha.position.y, altura_inicial - PortaoIlha.CURSO_FOLHA, TOLERANCIA_QUEDA, "folha não desceu o curso")
	portao.get_parent().remove_child(portao)
	portao.free()


func test_abrir_duas_vezes_nao_repete_a_animacao() -> void:
	var portao := await _portao("arena")
	var folha := portao.get_node("Folha") as Node3D
	var altura_inicial := folha.position.y
	portao.abrir()
	portao.abrir()
	await tree.create_timer(TEMPO_ABERTURA).timeout
	check_near(folha.position.y, altura_inicial - PortaoIlha.CURSO_FOLHA, TOLERANCIA_QUEDA, "segunda abertura mexeu na folha")
	portao.get_parent().remove_child(portao)
	portao.free()


## Movimento real do servidor (CharacterSim) contra a barreira da folha: fechada, segura o personagem; sem folha, deixa passar.
func test_folha_fechada_segura_o_personagem_no_servidor() -> void:
	var fechada: Array[Rect2] = [PortaoIlha.barreira_folha(Vector3(-3.0, 0.0, 0.0))]
	var x_preso := _andar_para_oeste(fechada)
	check(x_preso > -3.0, "folha fechada não segurou o personagem (x=%.2f)" % x_preso)
	check(x_preso < -2.0, "personagem não chegou até a folha (x=%.2f)" % x_preso)
	var aberta: Array[Rect2] = []
	var x_passou := _andar_para_oeste(aberta)
	check(x_passou < -6.5, "sem a folha o personagem não atravessou (x=%.2f)" % x_passou)


## Portão da cena de produção não tem script: aqui cria-se a instância com o script da mecânica.
func _portao(island_id: String) -> PortaoIlha:
	var cena := load(CENA_PORTAO) as PackedScene
	var portao := cena.instantiate() as Node3D
	portao.set_script(load("res://world/ilhas/blocagem/portao_ilha.gd"))
	portao.set("island_id", island_id)
	tree.root.add_child(portao)
	for i in FRAMES_DE_FISICA:
		await tree.physics_frame
	return portao as PortaoIlha


## Anda 4 s para oeste (a partir da origem) com a barreira dada; devolve o x final.
func _andar_para_oeste(obstaculos: Array[Rect2]) -> float:
	var sim := CharacterSim.new()
	sim.bounds = Rect2(-GameConst.PROOF_ROOM_SIZE * 0.5, GameConst.PROOF_ROOM_SIZE)
	sim.obstacles = obstaculos
	for i in PASSOS_DE_TESTE:
		sim.apply_command({"dir": Vector2(-1.0, 0.0)})
	return sim.position.x


func _forma(portao: Node3D) -> CollisionShape3D:
	return portao.get_node("Colisao/Forma") as CollisionShape3D


func _montar(cena: PackedScene) -> Node3D:
	var raiz := cena.instantiate() as Node3D
	tree.root.add_child(raiz)
	for i in FRAMES_DE_FISICA:
		await tree.physics_frame
	return raiz
