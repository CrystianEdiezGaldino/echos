extends TestCase
## Clipes de gesto da Ari (Higgsfield): Ari_gestos.glb carrega, tem os 12 clipes com duração maior
## que zero e cada trilha aponta para um osso que existe na Ari.glb (mesmos nós e mesmo esqueleto,
## para a biblioteca servir ao AnimationPlayer da Ari).

const ARI := "res://art/models/ari/Ari.glb"
const GESTOS := "res://art/models/ari/Ari_gestos.glb"
const CLIPES_ESPERADOS := [
	"gesto_soltar_mascara", "gesto_limpar_cinza", "gesto_tocar_sino", "gesto_pegar_concha",
	"gesto_entregar_concha", "gesto_gravar_eco", "gesto_olhar_horizonte", "gesto_segurar_alavanca",
	"gesto_aceno", "mov_subir_rede", "mov_pulo_curto", "mov_balanco_corda",
]


func test_gestos_glb_carrega_com_os_doze_clipes() -> void:
	var raiz := _instanciar(GESTOS)
	check(raiz != null, "Ari_gestos.glb não carregou")
	if raiz == null:
		return
	var player := _player(raiz)
	check(player != null, "Ari_gestos.glb sem AnimationPlayer")
	if player != null:
		var lista := player.get_animation_list()
		check_eq(lista.size(), CLIPES_ESPERADOS.size(), "número de clipes de Ari_gestos.glb")
		for nome in CLIPES_ESPERADOS:
			check(player.has_animation(nome), "clipe ausente: %s" % nome)
			if player.has_animation(nome):
				check(player.get_animation(nome).length > 0.0, "duração zero: %s" % nome)
	raiz.free()


func test_trilhas_de_gestos_existem_na_ari() -> void:
	var ari := _instanciar(ARI)
	var gestos := _instanciar(GESTOS)
	check(ari != null and gestos != null, "GLB não carregou")
	if ari == null or gestos == null:
		return
	var player_ari := _player(ari)
	var player_gestos := _player(gestos)
	check(player_ari != null and player_gestos != null, "AnimationPlayer ausente")
	if player_ari != null and player_gestos != null:
		_conferir_trilhas(player_ari, player_gestos)
	ari.free()
	gestos.free()


func test_ossos_dos_gestos_batem_com_o_esqueleto_da_ari() -> void:
	var ari := _instanciar(ARI)
	var gestos := _instanciar(GESTOS)
	if ari == null or gestos == null:
		check(false, "GLB não carregou")
		return
	var esq_ari := _esqueleto(ari)
	var esq_gestos := _esqueleto(gestos)
	check(esq_ari != null and esq_gestos != null, "Skeleton3D ausente")
	if esq_ari != null and esq_gestos != null:
		check_eq(esq_gestos.get_bone_count(), esq_ari.get_bone_count(), "contagem de ossos")
		for i in esq_ari.get_bone_count():
			if esq_gestos.find_bone(esq_ari.get_bone_name(i)) < 0:
				failures.append("osso da Ari ausente nos gestos: %s" % esq_ari.get_bone_name(i))
				break
	ari.free()
	gestos.free()


func _conferir_trilhas(player_ari: AnimationPlayer, player_gestos: AnimationPlayer) -> void:
	var raiz_ari := player_ari.get_node_or_null(player_ari.root_node)
	check(raiz_ari != null, "raiz do AnimationPlayer da Ari não resolve")
	if raiz_ari == null:
		return
	for nome in CLIPES_ESPERADOS:
		var anim: Animation = player_gestos.get_animation(nome)
		if anim == null:
			continue
		for i in anim.get_track_count():
			var caminho := anim.track_get_path(i)
			var no := raiz_ari.get_node_or_null(NodePath(caminho.get_concatenated_names()))
			check(no != null, "trilha sem nó na Ari: %s (%s)" % [caminho, nome])
			if no is Skeleton3D and caminho.get_concatenated_subnames() != "":
				var osso := caminho.get_concatenated_subnames()
				check((no as Skeleton3D).find_bone(osso) >= 0, "osso sem par na Ari: %s (%s)" % [osso, nome])


func _instanciar(caminho: String) -> Node3D:
	var cena := load(caminho) as PackedScene
	return cena.instantiate() as Node3D if cena != null else null


func _player(raiz: Node) -> AnimationPlayer:
	return raiz.find_child("AnimationPlayer", true, false) as AnimationPlayer


func _esqueleto(raiz: Node) -> Skeleton3D:
	return raiz.find_child("Skeleton3D", true, false) as Skeleton3D
