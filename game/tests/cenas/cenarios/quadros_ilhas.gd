extends CenaCenario
## Cenário "quadros_ilhas": os marcos de horizonte das cinco ilhas do Ato I e os quadros de antes e depois
## (07-Arte, "O destino aparece antes do caminho" e "Quadro de antes e de depois"; 14-Roteiro, mudança 18).
## Para cada ilha, a câmera vai ao quadro fixo da ilha, mostra o "antes" (mundo sem cor, véu da lavagem),
## toca a lavagem do sino e mostra o "depois" no mesmo enquadramento. A luz dourada fica no próximo destino.
## Com janela, grava cada par em Producao/Arte/Cenarios/quadros/<ilha>_antes.png e _depois.png.
## Sem janela, o log mostra onde o topo do destino cai na tela ("[quadros] ... y=0.56", terço de cima é y >= 0,33).

const SEGUNDOS_ANTES := 1.5
const SEGUNDOS_LAVAGEM := 11.0      # o anel cruza 60 m e o céu volta
const PASTA_CAPTURA := "res://../Producao/Arte/Cenarios/quadros/"
const RAIO_CHAO := 30.0             # m: disco de areia de cada ilha (só blocagem)
const ALTURA_CHAO := -0.15          # centro do disco de 0,6 m: topo a 0,15 m, acima do nível de água do véu
const COR_CHAO := Color("#D9CBB0")
const COR_MAR := Color("#5E9C8F")   # turquesa diluído da água do mar (07-Arte)

var _camera: Camera3D
var _lavagem: RenderBellWash
var _marcos: Dictionary = {}        # ilha -> MarcoHorizonte


func build(cena: CenaTeste) -> void:
	var raiz := Node3D.new()
	raiz.name = "QuadrosIlhas"
	cena.add_child(raiz)
	_montar_mar(raiz)
	for ilha in MarcosIlhas.ORDEM:
		_montar_ilha(raiz, ilha)
	_camera = Camera3D.new()
	_camera.fov = MarcosIlhas.QUADRO_FOV
	_camera.far = 600.0
	raiz.add_child(_camera)
	var passos: Array = [{"log": "quadros_ilhas: cinco ilhas, antes e depois no mesmo quadro"}]
	for ilha in MarcosIlhas.ORDEM:
		passos.append_array(_passos_da_ilha(cena, raiz, ilha))
	passos.append({"log": "quadros_ilhas: fim"})
	cena.run_script(passos)


func _passos_da_ilha(cena: CenaTeste, raiz: Node3D, ilha: String) -> Array:
	return [
		{"do": func() -> void: _ir_ao_quadro(raiz, ilha)},
		{"wait": SEGUNDOS_ANTES},
		{"do": func() -> void: _capturar(cena, ilha, "antes")},
		{"do": func() -> void: _lavagem.begin()},
		{"wait": SEGUNDOS_LAVAGEM},
		{"do": func() -> void: _capturar(cena, ilha, "depois")},
	]


func _montar_mar(raiz: Node3D) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(900.0, 400.0)
	var mar := ObjectiveVisuals.mesh_node(plano, COR_MAR, Vector3(144.0, -0.3, 0.0))
	mar.name = "Mar"
	raiz.add_child(mar)


func _montar_ilha(raiz: Node3D, ilha: String) -> void:
	var disco := ObjectiveVisuals.cylinder(RAIO_CHAO, 0.6)
	var chao := ObjectiveVisuals.mesh_node(disco, COR_CHAO, MarcosIlhas.origem_ilha(ilha) + Vector3.UP * ALTURA_CHAO)
	chao.name = "Chao_%s" % ilha
	raiz.add_child(chao)
	var marco := MarcoHorizonte.new()
	marco.ilha = ilha
	raiz.add_child(marco)
	_marcos[ilha] = marco


## Leva a câmera ao quadro da ilha, acende só o destino e põe o véu de "antes" de novo.
func _ir_ao_quadro(raiz: Node3D, ilha: String) -> void:
	var destino := String(MarcosIlhas.QUADROS[ilha]["destino"])
	for outra in _marcos:
		(_marcos[outra] as MarcoHorizonte).destino = outra == destino
	_camera.global_transform = MarcosIlhas.camera_quadro(ilha)
	_camera.make_current()
	if _lavagem != null:
		raiz.remove_child(_lavagem)
		_lavagem.queue_free()
	_lavagem = RenderBellWash.new()
	_lavagem.bell_id = "quadro_%s" % ilha    # só começa pelo roteiro, nunca por um sino de verdade
	_lavagem.origin = MarcosIlhas.origem_ilha(ilha)
	raiz.add_child(_lavagem)
	var tela := MarcosIlhas.na_tela(_camera.global_transform, MarcosIlhas.topo_marco(destino))
	print("[quadros] %s: destino %s no quadro x=%.2f y=%.2f terço_de_cima=%s" % [ilha, destino, tela.x, tela.y,
		MarcosIlhas.destino_no_terco_de_cima(ilha)])


func _capturar(cena: CenaTeste, ilha: String, estado: String) -> void:
	print("[quadros] %s: %s" % [ilha, estado])
	if DisplayServer.get_name() == "headless":
		return
	var pasta := ProjectSettings.globalize_path(PASTA_CAPTURA)
	DirAccess.make_dir_recursive_absolute(pasta)
	var imagem := cena.get_viewport().get_texture().get_image()
	var arquivo := pasta.path_join("%s_%s.png" % [ilha, estado])
	var erro := imagem.save_png(arquivo)
	if erro != OK:
		push_error("quadros_ilhas: não gravou %s (%s)" % [arquivo, error_string(erro)])
