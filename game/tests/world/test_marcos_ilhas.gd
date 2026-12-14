extends TestCase
## MarcosIlhas e MarcoHorizonte (07-Arte, "O destino aparece antes do caminho" e "Quadro de antes e de depois"):
## cada ilha tem um marco alto; o quadro de cada ilha mostra o próximo destino no terço de cima, longe das bordas;
## a luz dourada só acende no destino.

var _nos: Array[Node] = []


func after_each() -> void:
	for n in _nos:
		if is_instance_valid(n):
			n.free()
	_nos.clear()


func test_toda_ilha_do_ato_tem_marco_e_quadro() -> void:
	for ilha in GameConst.ISLAND_IDS:
		check(MarcosIlhas.MARCOS.has(ilha), "%s tem marco" % ilha)
		check(MarcosIlhas.QUADROS.has(ilha), "%s tem quadro" % ilha)
	check_eq(MarcosIlhas.ORDEM.size(), GameConst.ISLAND_IDS.size(), "mesma ordem do Ato I")


func test_ilhas_seguem_o_arquipelago() -> void:
	check_eq(MarcosIlhas.origem_ilha(GameConst.ISLAND_PORTO), Vector3.ZERO, "porto na origem")
	check_eq(MarcosIlhas.origem_ilha(GameConst.ISLAND_FAROL), Vector3(288.0, 0.0, 0.0), "farol a 4 passos")


func test_marcos_sao_altos_para_ler_de_longe() -> void:
	for ilha in MarcosIlhas.MARCOS:
		check(float(MarcosIlhas.MARCOS[ilha]["altura"]) >= 10.0, "%s com 10 m ou mais" % ilha)


func test_destino_aparece_no_terco_de_cima_de_cada_quadro() -> void:
	for ilha in MarcosIlhas.QUADROS:
		var destino := String(MarcosIlhas.QUADROS[ilha]["destino"])
		var tela := MarcosIlhas.na_tela(MarcosIlhas.camera_quadro(ilha), MarcosIlhas.topo_marco(destino))
		check(MarcosIlhas.destino_no_terco_de_cima(ilha),
			"%s: topo de %s em x=%.2f y=%.2f (precisa de y entre 1/3 e %.2f)" % [ilha, destino, tela.x, tela.y,
			MarcosIlhas.MARGEM_TOPO])


func test_cada_quadro_olha_para_a_proxima_ilha() -> void:
	for i in MarcosIlhas.ORDEM.size() - 1:
		var ilha := MarcosIlhas.ORDEM[i]
		check_eq(String(MarcosIlhas.QUADROS[ilha]["destino"]), MarcosIlhas.ORDEM[i + 1], "%s aponta a seguinte" % ilha)


func test_na_tela_centro_e_atras() -> void:
	var cam := Transform3D(Basis.IDENTITY, Vector3.ZERO)   # olha para -Z
	var centro := MarcosIlhas.na_tela(cam, Vector3(0.0, 0.0, -10.0))
	check_near(centro.x, 0.0, 0.0001, "centro x")
	check_near(centro.y, 0.0, 0.0001, "centro y")
	check(MarcosIlhas.na_tela(cam, Vector3(0.0, 0.0, 10.0)).z < 0.0, "atrás da câmera")


func test_silhueta_monta_e_luz_so_no_destino() -> void:
	for ilha in MarcosIlhas.MARCOS:
		var marco := MarcoHorizonte.new()
		marco.ilha = ilha
		tree.root.add_child(marco)
		_nos.append(marco)
		check(marco.get_child_count() >= 2, "%s tem peças" % ilha)
		check_eq(marco.position, MarcosIlhas.base_marco(ilha), "%s na base" % ilha)
		var luz := marco.get_node_or_null("LuzDestino") as Node3D
		check(luz != null and not luz.visible, "%s sem luz quando não é destino" % ilha)
		marco.destino = true
		check(luz.visible, "%s acende a luz como destino" % ilha)
