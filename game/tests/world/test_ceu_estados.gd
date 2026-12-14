extends TestCase
## Relógio do eclipse (frente Céu): os cinco estados estão completos, o eclipse é violeta e índigo (nunca preto
## puro nem vermelho agressivo), a mistura interpola, e o CeuCiclo aplica o estado e troca pelo EventBus.

const TRANSICAO_TESTE := 0.4
const ESPERA_TRANSICAO := 0.6
const ESTADOS_DO_ECLIPSE := [1, 2, 3]
const CHAVES_DE_CEU_ECLIPSE := ["ceu_topo", "ceu_chao"]
const VALOR_MINIMO := 0.2          # HSV value: nada mais escuro que um índigo
const SATURACAO_MAXIMA := 0.7      # nada de cor agressiva no céu


func test_cinco_estados_com_todas_as_chaves() -> void:
	var lista := CeuEstados.estados()
	check_eq(lista.size(), CeuEstados.TOTAL, "número de estados")
	for i in lista.size():
		for chave in CeuEstados.CHAVES:
			check(lista[i].has(chave), "estado %d sem a chave %s" % [i, chave])


func test_eclipse_violeta_e_indigo_sem_preto_nem_vermelho() -> void:
	for indice in ESTADOS_DO_ECLIPSE:
		var dados := CeuEstados.estado(indice)
		for chave in CHAVES_DE_CEU_ECLIPSE + ["lua_cor"]:
			var cor: Color = dados[chave]
			check(cor.v >= VALOR_MINIMO, "estado %d: %s quase preto (v=%.2f)" % [indice, chave, cor.v])
			check(cor.s <= SATURACAO_MAXIMA, "estado %d: %s saturada demais (s=%.2f)" % [indice, chave, cor.s])
			check(cor.b >= cor.r - 0.02, "estado %d: %s avermelhada (%s)" % [indice, chave, cor.to_html()])


func test_sol_some_do_estado_manha_ao_eclipse() -> void:
	var manha := CeuEstados.estado(CeuEstados.ESTADO_MANHA)
	var eclipse := CeuEstados.estado(CeuEstados.ESTADO_ECLIPSE)
	check(float(eclipse["lua_desloc"]) < float(manha["lua_desloc"]), "lua no estado 1 deve cobrir mais o sol")
	check(float(manha["lua_desloc"]) >= 2.0, "manhã clara sem eclipse (lua fora do sol)")
	check(float(CeuEstados.estado(CeuEstados.ESTADO_AMANHECER)["lua_desloc"]) >= 2.0, "amanhecer sem eclipse (lua fora do sol)")


func test_mistura_interpola_cor_real_e_angulo() -> void:
	var de := CeuEstados.estado(CeuEstados.ESTADO_MANHA)
	var para := CeuEstados.estado(CeuEstados.ESTADO_ECLIPSE)
	var meio := CeuEstados.mistura(de, para, 0.5)
	check_near(float(meio["lua_desloc"]), (float(de["lua_desloc"]) + float(para["lua_desloc"])) * 0.5, 0.0001, "real")
	check((meio["ceu_topo"] as Color).is_equal_approx((de["ceu_topo"] as Color).lerp(para["ceu_topo"], 0.5)), "cor")
	check((meio["sol_rot"] as Vector3).is_equal_approx((de["sol_rot"] as Vector3).lerp(para["sol_rot"], 0.5)), "ângulo")
	var fim := CeuEstados.mistura(de, para, 1.0)
	check((fim["ceu_topo"] as Color).is_equal_approx(para["ceu_topo"]), "t=1 deve dar o alvo")
	var inicio := CeuEstados.mistura(de, para, -3.0)
	check((inicio["ceu_topo"] as Color).is_equal_approx(de["ceu_topo"]), "t fora de 0..1 é limitado")


func test_estado_fora_da_faixa_nao_quebra() -> void:
	var fora := CeuEstados.estado(99)
	check(fora.has("ceu_topo"), "estado fora da faixa deve devolver um estado válido")


func test_nó_aplica_estado_e_troca_pelo_barramento() -> void:
	var raiz := Node3D.new()
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	raiz.add_child(mundo)
	var luz := DirectionalLight3D.new()
	raiz.add_child(luz)
	tree.root.add_child(raiz)
	var ciclo := CeuCiclo.new()
	raiz.add_child(ciclo)
	ciclo.configurar(mundo, luz)
	check(ciclo.esta_ligado(), "CeuCiclo não ligou")
	check_near(luz.rotation_degrees.x, float(CeuEstados.estado(0)["sol_rot"].x), 0.01, "sol do estado inicial")
	check(ciclo.ceu_material != null, "sem material do céu")

	EventBus.sky_state_requested.emit(CeuEstados.ESTADO_AMANHECER, 0.0)
	check_eq(ciclo.estado_atual, CeuEstados.ESTADO_AMANHECER, "troca na hora pelo barramento")
	check_near(luz.rotation_degrees.x, float(CeuEstados.estado(CeuEstados.ESTADO_AMANHECER)["sol_rot"].x), 0.01, "sol do amanhecer")

	EventBus.sky_state_requested.emit(CeuEstados.ESTADO_ECLIPSE, TRANSICAO_TESTE)
	await tree.create_timer(ESPERA_TRANSICAO).timeout
	check_near(ciclo.ceu_material.get_shader_parameter("lua_desloc"), float(CeuEstados.estado(1)["lua_desloc"]), 0.01, "lua depois da transição")
	check_near(ciclo.ambiente.fog_density, float(CeuEstados.estado(1)["nevoa_densidade"]), 0.0005, "névoa depois da transição")
	raiz.queue_free()


func test_estado_invalido_no_barramento_nao_muda_nada() -> void:
	var raiz := Node3D.new()
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	raiz.add_child(mundo)
	var luz := DirectionalLight3D.new()
	raiz.add_child(luz)
	tree.root.add_child(raiz)
	var ciclo := CeuCiclo.new()
	raiz.add_child(ciclo)
	ciclo.configurar(mundo, luz)
	EventBus.sky_state_requested.emit(CeuEstados.ESTADO_UM_TERCO, 0.0)
	EventBus.sky_state_requested.emit(CeuEstados.TOTAL + 3, 0.0)
	check_eq(ciclo.estado_atual, CeuEstados.ESTADO_UM_TERCO, "estado inválido não pode mudar o atual")
	raiz.queue_free()


func test_arquipelago_liga_o_relogio_ao_carregar() -> void:
	var cena := (load("res://world/ilhas/arquipelago.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(cena)
	await tree.process_frame
	await tree.process_frame
	var ciclo := cena.find_child("CeuCiclo", true, false) as CeuCiclo
	check(ciclo != null, "arquipélago sem CeuCiclo")
	if ciclo != null:
		check(ciclo.esta_ligado(), "CeuCiclo do arquipélago não ligou")
		check(ciclo.ambiente != null and ciclo.ambiente.background_mode == Environment.BG_SKY, "céu do arquipélago não é o shader próprio")
	cena.queue_free()
