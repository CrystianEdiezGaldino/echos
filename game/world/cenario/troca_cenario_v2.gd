class_name TrocaCenarioV2
extends RefCounted
## Troca, em tempo de execução, as peças de blocagem das ilhas (art/world/blocagem/<peça>.glb) pelas versões
## remodeladas no Blender (art/world/cenario_v2/<peça>.glb, com variantes _b e _c). Não edita nenhuma cena:
## esconde a malha antiga de cada instância e põe a nova como filha, na mesma origem. A colisão de cada peça
## (caixa filha no arquipelago.tscn) fica como está.
## Usado só na cena de teste (cenário "cenarios_v2") até o criador aprovar a troca na cena de produção.

const PASTA_ANTIGA := "res://art/world/blocagem/"
const PASTA_NOVA := "res://art/world/cenario_v2/"
const SUFIXOS_VARIANTE: Array[String] = ["", "_b", "_c"]
const NOME_NOVA := "CenarioV2"
const META_MALHA := "malha_blocagem"   # malha antiga guardada quando a raiz do GLB é a própria malha


## Variantes disponíveis de uma peça (caminhos que existem), na ordem A, B, C.
static func variantes(peca: String) -> Array[String]:
	var lista: Array[String] = []
	for sufixo in SUFIXOS_VARIANTE:
		var caminho := "%s%s%s.glb" % [PASTA_NOVA, peca, sufixo]
		if ResourceLoader.exists(caminho):
			lista.append(caminho)
	return lista


## Escolhe a variante de forma estável pelo nome do nó (Casa1, Casa2... não ficam todas iguais).
static func escolher(lista: Array[String], nome_no: String) -> String:
	if lista.is_empty():
		return ""
	return lista[absi(nome_no.hash()) % lista.size()]


## Troca todas as peças sob a raiz. Devolve quantas instâncias foram trocadas.
static func aplicar(raiz: Node) -> int:
	var trocadas := 0
	for no in _instancias_de_blocagem(raiz):
		if _trocar(no):
			trocadas += 1
	return trocadas


## Desfaz a troca (mostra a malha antiga de novo).
static func desfazer(raiz: Node) -> void:
	for no in _instancias_de_blocagem(raiz):
		var nova := no.get_node_or_null(NOME_NOVA)
		if nova != null:
			no.remove_child(nova)
			nova.queue_free()
		_mostrar_antiga(no, true)


static func _instancias_de_blocagem(raiz: Node) -> Array[Node3D]:
	var achados: Array[Node3D] = []
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is Node3D and no.scene_file_path.begins_with(PASTA_ANTIGA):
			achados.append(no)
			continue   # não desce dentro da peça
		pilha.append_array(no.get_children())
	return achados


static func _trocar(no: Node3D) -> bool:
	if no.get_node_or_null(NOME_NOVA) != null:
		return false
	var peca := no.scene_file_path.get_file().get_basename()
	var caminho := escolher(variantes(peca), String(no.name))
	if caminho == "":
		return false
	var cena := load(caminho) as PackedScene
	if cena == null:
		push_error("TrocaCenarioV2: não carregou %s" % caminho)
		return false
	_mostrar_antiga(no, false)
	var nova := cena.instantiate() as Node3D
	nova.name = NOME_NOVA
	no.add_child(nova)
	return true


## Só os nós que vieram do GLB antigo (dono = a própria instância). O que o .tscn pendurou na peça (colisão,
## luz, rótulo) tem outro dono e fica como está. GLB de malha única (a raiz é a própria malha): a malha sai da raiz
## e volta no desfazer, guardada em meta.
static func _mostrar_antiga(no: Node3D, mostrar: bool) -> void:
	if no is MeshInstance3D:
		_malha_da_raiz(no as MeshInstance3D, mostrar)
	for filho in no.get_children():
		if filho.name == NOME_NOVA or filho.owner != no:
			continue
		if filho is Node3D:
			(filho as Node3D).visible = mostrar


static func _malha_da_raiz(raiz: MeshInstance3D, mostrar: bool) -> void:
	if not mostrar and raiz.mesh != null:
		raiz.set_meta(META_MALHA, raiz.mesh)
		raiz.mesh = null
	elif mostrar and raiz.has_meta(META_MALHA):
		raiz.mesh = raiz.get_meta(META_MALHA)
		raiz.remove_meta(META_MALHA)
