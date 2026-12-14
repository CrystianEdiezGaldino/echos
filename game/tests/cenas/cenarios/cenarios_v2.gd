extends CenaCenario
## Cenário "cenarios_v2": o arquipélago de produção (arquipelago.tscn, só lido) carregado longe da sala de prova,
## com as peças de blocagem trocadas pelas versões remodeladas no Blender (TrocaCenarioV2) e os marcos de
## horizonte (MarcoHorizonte). Para cada ilha, duas câmeras na mesma posição antes e depois da troca:
##   - "cima": vista de jogo, 55° de inclinação e campo de 40° (07-Arte, Composição);
##   - "quadro": o quadro fixo da ilha, com o próximo destino no terço de cima (MarcosIlhas).
## Com janela, grava Producao/Arte/Cenarios/v2/jogo/<ilha>_<câmera>__antes.png e __depois.png.
## Sem janela, só o log: quantas peças foram trocadas e quais câmeras passaram.

const CENA_ARQUIPELAGO := "res://world/ilhas/arquipelago.tscn"
const DESLOCAMENTO := Vector3(0.0, 0.0, 4000.0)   # longe da sala de prova, que fica na origem
const PASTA_CAPTURA := "res://../Producao/Arte/Cenarios/v2/jogo/"
const PAUSA := 1.2                                # s para a câmera e as sombras assentarem
const CIMA_INCLINACAO := 55.0
const CIMA_DISTANCIA := 34.0                      # m da câmera ao centro da ilha

var _raiz: Node3D
var _camera: Camera3D
var _trocadas := 0


func build(cena: CenaTeste) -> void:
	var pacote := load(CENA_ARQUIPELAGO) as PackedScene
	if pacote == null:
		push_error("cenarios_v2: não carregou %s" % CENA_ARQUIPELAGO)
		return
	_raiz = Node3D.new()
	_raiz.name = "CenariosV2"
	_raiz.position = DESLOCAMENTO
	cena.add_child(_raiz)
	_raiz.add_child(pacote.instantiate())
	for ilha in MarcosIlhas.ORDEM:
		var marco := MarcoHorizonte.new()
		marco.ilha = ilha
		_raiz.add_child(marco)
	_camera = Camera3D.new()
	_camera.fov = MarcosIlhas.QUADRO_FOV
	_camera.far = 800.0
	cena.add_child(_camera)
	cena.run_script(_roteiro(cena))


func _roteiro(cena: CenaTeste) -> Array:
	var passos: Array = [{"log": "cenarios_v2: antes (blocagem)"}]
	passos.append_array(_fotos(cena, "antes"))
	passos.append({"do": func() -> void: _trocar()})
	passos.append({"log": "cenarios_v2: depois (peças do Blender)"})
	passos.append_array(_fotos(cena, "depois"))
	passos.append({"log": "cenarios_v2: fim"})
	return passos


func _fotos(cena: CenaTeste, estado: String) -> Array:
	var passos: Array = []
	for ilha in MarcosIlhas.ORDEM:
		for vista in ["cima", "quadro"]:
			passos.append({"do": func() -> void: _posicionar(ilha, vista)})
			passos.append({"wait": PAUSA})
			passos.append({"do": func() -> void: _capturar(cena, "%s_%s__%s" % [ilha, vista, estado])})
	return passos


func _trocar() -> void:
	_trocadas = TrocaCenarioV2.aplicar(_raiz)
	print("[cenarios_v2] peças trocadas: %d" % _trocadas)


func _posicionar(ilha: String, vista: String) -> void:
	var destino := String(MarcosIlhas.QUADROS[ilha]["destino"])
	for marco in _raiz.get_children():
		if marco is MarcoHorizonte:
			(marco as MarcoHorizonte).destino = (marco as MarcoHorizonte).ilha == destino
	if vista == "quadro":
		var t := MarcosIlhas.camera_quadro(ilha)
		_camera.global_transform = Transform3D(t.basis, t.origin + DESLOCAMENTO)
	else:
		var centro := MarcosIlhas.origem_ilha(ilha) + DESLOCAMENTO
		var ang := deg_to_rad(CIMA_INCLINACAO)
		var pos := centro + Vector3(0.0, sin(ang) * CIMA_DISTANCIA, cos(ang) * CIMA_DISTANCIA)
		_camera.global_transform = Transform3D(Basis.IDENTITY, pos).looking_at(centro, Vector3.UP)
	_camera.make_current()


func _capturar(cena: CenaTeste, nome: String) -> void:
	print("[cenarios_v2] %s" % nome)
	if DisplayServer.get_name() == "headless":
		return
	var pasta := ProjectSettings.globalize_path(PASTA_CAPTURA)
	DirAccess.make_dir_recursive_absolute(pasta)
	var arquivo := pasta.path_join(nome + ".png")
	var erro := cena.get_viewport().get_texture().get_image().save_png(arquivo)
	if erro != OK:
		push_error("cenarios_v2: não gravou %s (%s)" % [arquivo, error_string(erro)])
