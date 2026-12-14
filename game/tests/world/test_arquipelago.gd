extends TestCase
## Teste leve da cena de produção (regra 10: só arte, sem mecânica). Confere que a cena carrega, que os seis
## marcadores existem, que cada um tem chão sob ele e que a malha das ilhas aponta para cima.

const CENA := "res://world/ilhas/arquipelago.tscn"
const MARCADORES := ["marcador_templo", "marcador_ponte", "marcador_arena_cervo", "marcador_sino", "marcador_farol", "marcador_cais"]
const ALTURA_SONDA := 6.0
const PROFUNDIDADE_SONDA := 30.0
const FRAMES_DE_FISICA := 2


func test_cena_carrega_com_seis_marcadores() -> void:
	var cena := load(CENA) as PackedScene
	check(cena != null, "arquipelago.tscn não carregou")
	if cena == null:
		return
	var raiz := await _montar(cena)
	for nome in MARCADORES:
		check(raiz.find_child(nome, true, false) is Marker3D, "falta o Marker3D %s" % nome)
	raiz.queue_free()


func test_chao_sob_cada_marcador() -> void:
	var raiz := await _montar(load(CENA))
	var espaco := raiz.get_world_3d().direct_space_state
	for nome in MARCADORES:
		var marcador := raiz.find_child(nome, true, false) as Node3D
		if marcador == null:
			failures.append("sem marcador %s para testar o chão" % nome)
			continue
		var origem := marcador.global_position + Vector3.UP * ALTURA_SONDA
		var consulta := PhysicsRayQueryParameters3D.create(origem, origem + Vector3.DOWN * PROFUNDIDADE_SONDA)
		var acerto := espaco.intersect_ray(consulta)
		check(not acerto.is_empty(), "sem colisão sob %s" % nome)
	raiz.queue_free()


func test_malha_das_ilhas_aponta_para_cima() -> void:
	var raiz := await _montar(load(CENA))
	var ilhas := ["Porto", "Templo", "Arena", "Sino", "Farol"]
	for nome in ilhas:
		var chao := raiz.get_node_or_null("%s/Chao" % nome) as MeshInstance3D
		check(chao != null and chao.mesh != null, "ilha %s sem malha de chão" % nome)
		if chao == null or chao.mesh == null:
			continue
		var normais: PackedVector3Array = chao.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var soma_y := 0.0
		for normal in normais:
			soma_y += normal.y
		check(soma_y > 0.0, "normais de %s apontam para baixo (ordem dos triângulos invertida)" % nome)
	raiz.queue_free()


func _montar(cena: PackedScene) -> Node3D:
	var raiz := cena.instantiate() as Node3D
	tree.root.add_child(raiz)
	for i in FRAMES_DE_FISICA:
		await tree.physics_frame
	return raiz


## O passeio liga o pós de aquarela com grão de papel e contorno sépia ativos (Settings padrão).
func test_passeio_liga_grao_e_contorno_sepia() -> void:
	var passeio := (load("res://world/ilhas/passeio_camera.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(passeio)
	for i in FRAMES_DE_FISICA:
		await tree.physics_frame
	var post: Node = null
	for filho in passeio.get_children():
		if filho is RenderWatercolorPost:
			post = filho
	check(post != null, "passeio sem RenderWatercolorPost")
	if post != null:
		check_near(float(post.call("parameter", "paper_grain")), 1.0, 0.001, "grão de papel desligado")
		check_near(float(post.call("parameter", "sepia_outline")), 1.0, 0.001, "contorno sépia desligado")
	passeio.queue_free()
