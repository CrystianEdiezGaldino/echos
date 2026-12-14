extends TestCase
## Dica do V no mundo (UiEchoHint): aparece perto de um alvo do eco, some ao se afastar, não aparece
## na câmera de cena e não aparece em alvo escondido. Marca o alvo no grupo "eco_alvo".

var _nos: Array[Node] = []


func before_each() -> void:
	_nos.clear()


func after_each() -> void:
	EventBus.local_player_ready.emit("p1", null)
	EventBus.camera_mode_changed.emit("top")
	for no in _nos:
		if is_instance_valid(no):
			no.queue_free()
	await tree.process_frame


func _no(node: Node3D, at: Vector3 = Vector3.ZERO) -> Node3D:
	node.position = at
	tree.root.add_child(node)
	_nos.append(node)
	return node


func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func test_alpha_cai_linear_entre_os_dois_alcances() -> void:
	check_near(UiEchoHint.alpha_para_distancia(0.0), 1.0, 0.001, "colado")
	check_near(UiEchoHint.alpha_para_distancia(UiEchoHint.ALCANCE_CHEIO), 1.0, 0.001, "no alcance cheio")
	check_near(UiEchoHint.alpha_para_distancia(4.0), 0.5, 0.001, "no meio")
	check_near(UiEchoHint.alpha_para_distancia(UiEchoHint.ALCANCE_SUMIDO), 0.0, 0.001, "no alcance que some")
	check_near(UiEchoHint.alpha_para_distancia(9.0), 0.0, 0.001, "longe")


func test_anexar_marca_o_alvo_e_cria_a_dica() -> void:
	var alvo := _no(Node3D.new())
	var dica := UiEchoHint.anexar(alvo)
	check(alvo.is_in_group(UiEchoHint.GRUPO_ALVO), "alvo entra no grupo eco_alvo")
	check(dica != null and dica.get_parent() == alvo, "a dica é filha do alvo")
	check(UiEchoHint.de(alvo) == dica, "de() devolve a dica do alvo")
	var sem_dica := Node3D.new()
	check(UiEchoHint.de(sem_dica) == null, "alvo sem dica devolve null")
	sem_dica.free()


func test_dica_aparece_perto_e_some_ao_afastar() -> void:
	var alvo := _no(Node3D.new())
	var dica := UiEchoHint.anexar(alvo)
	var jogador := _no(Node3D.new(), Vector3(20.0, 0.0, 0.0))
	EventBus.local_player_ready.emit("p1", jogador)
	await _frames(60)
	check_near(dica.alpha(), 0.0, 0.001, "longe: some")
	jogador.position = Vector3(1.0, 0.0, 0.0)
	await _frames(60)
	check_near(dica.alpha(), 1.0, 0.001, "perto: aparece inteira")
	jogador.position = Vector3(-4.0, 0.0, 0.0)
	await _frames(60)
	check_near(dica.alpha(), 0.5, 0.01, "a 4 m: meia dica")
	jogador.position = Vector3(20.0, 0.0, 0.0)
	await _frames(60)
	check_near(dica.alpha(), 0.0, 0.001, "afastou: some de novo")


func test_camera_de_cena_esconde_a_dica() -> void:
	var alvo := _no(Node3D.new())
	var dica := UiEchoHint.anexar(alvo)
	var jogador := _no(Node3D.new(), Vector3(0.5, 0.0, 0.0))
	EventBus.local_player_ready.emit("p1", jogador)
	await _frames(60)
	check_near(dica.alpha(), 1.0, 0.001, "antes da cena: aparece")
	EventBus.camera_mode_changed.emit("scene")
	await _frames(60)
	check_near(dica.alpha(), 0.0, 0.001, "modo cena: some")
	EventBus.camera_mode_changed.emit("top")
	await _frames(60)
	check_near(dica.alpha(), 1.0, 0.001, "voltou à vista de cima: aparece")


func test_alvo_escondido_nao_mostra_dica() -> void:
	var alvo := _no(Node3D.new())
	var dica := UiEchoHint.anexar(alvo)
	alvo.visible = false
	var jogador := _no(Node3D.new(), Vector3(0.5, 0.0, 0.0))
	EventBus.local_player_ready.emit("p1", jogador)
	await _frames(60)
	check_near(dica.alpha(), 0.0, 0.001, "plataforma recolhida não pede o V")
