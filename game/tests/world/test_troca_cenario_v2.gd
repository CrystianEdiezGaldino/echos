extends TestCase
## TrocaCenarioV2: acha só as instâncias de blocagem, esconde a malha antiga, põe a nova na mesma origem, mantém a
## colisão do .tscn e escolhe variantes de forma estável. Sem GLB novo, nada muda.

var _nos: Array[Node] = []


func after_each() -> void:
	for n in _nos:
		if is_instance_valid(n):
			n.free()
	_nos.clear()


func test_escolha_de_variante_e_estavel_e_vazia_sem_lista() -> void:
	var lista: Array[String] = ["a.glb", "b.glb", "c.glb"]
	check_eq(TrocaCenarioV2.escolher(lista, "Casa1"), TrocaCenarioV2.escolher(lista, "Casa1"), "mesmo nó, mesma variante")
	check_eq(TrocaCenarioV2.escolher([] as Array[String], "Casa1"), "", "sem variantes, nada")


func test_sem_peca_nova_nada_muda() -> void:
	var raiz := Node3D.new()
	var falsa := Node3D.new()
	falsa.name = "Peca"
	falsa.scene_file_path = TrocaCenarioV2.PASTA_ANTIGA + "peca_que_nao_existe.glb"
	raiz.add_child(falsa)
	tree.root.add_child(raiz)
	_nos.append(raiz)
	check_eq(TrocaCenarioV2.aplicar(raiz), 0, "nada trocado")
	check(falsa.get_node_or_null(TrocaCenarioV2.NOME_NOVA) == null, "sem filha nova")


func test_troca_as_pecas_do_arquipelago_que_tem_versao_nova() -> void:
	var pacote := load("res://world/ilhas/arquipelago.tscn") as PackedScene
	check(pacote != null, "arquipélago carrega")
	if pacote == null:
		return
	var raiz := pacote.instantiate()
	tree.root.add_child(raiz)
	_nos.append(raiz)
	var esperadas := 0
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no.scene_file_path.begins_with(TrocaCenarioV2.PASTA_ANTIGA):
			var peca := no.scene_file_path.get_file().get_basename()
			if not TrocaCenarioV2.variantes(peca).is_empty():
				esperadas += 1
			continue
		pilha.append_array(no.get_children())
	check_eq(TrocaCenarioV2.aplicar(raiz), esperadas, "troca cada instância com peça nova")
	check_eq(TrocaCenarioV2.aplicar(raiz), 0, "aplicar de novo não duplica")
	var casa := raiz.get_node_or_null("Porto/Casa1")
	if casa != null and not TrocaCenarioV2.variantes("casa_porto").is_empty():
		check(casa.get_node_or_null(TrocaCenarioV2.NOME_NOVA) != null, "casa com a peça nova")
		check(casa.get_node_or_null("Colisao") != null, "colisão do .tscn mantida")
