class_name MarcoHorizonte
extends Node3D
## Silhueta de blocagem do marco de uma ilha (dados em MarcosIlhas). Formas simples e altas, em pedra lilás
## de aquarela, para ler recortadas contra o céu de longe. Quando é o próximo destino, uma luzinha dourada
## da família do Tempo (#FFC85C) acende no topo: "por onde eu vou" (07-Arte, papéis de cor).
##   var marco := MarcoHorizonte.new()
##   marco.ilha = GameConst.ISLAND_TEMPLO
##   marco.destino = true
##   add_child(marco)     # posiciona-se sozinho na base do marco da ilha

const COR_PEDRA := Color("#A79BB3")      # pedra lilás de aquarela (tom médio, não sinal)
const COR_MADEIRA := Color("#8E7A66")
const COR_TELHADO := Color("#6E6A86")
const LUZ_RAIO := 0.45                    # m: a luz do destino é pequena
const LUZ_ALCANCE := 9.0
const PASTA_MODELO := "res://art/world/cenario_v2/marco_%s.glb"   # modelo do Blender; sem ele, primitivas

@export var ilha := GameConst.ISLAND_PORTO
## Este marco é o próximo destino: acende a luz dourada no topo.
@export var destino := false:
	set(valor):
		destino = valor
		if _luz != null:
			_luz.visible = valor

var _luz: Node3D


func _ready() -> void:
	if not MarcosIlhas.MARCOS.has(ilha):
		push_error("MarcoHorizonte: ilha sem marco %s" % ilha)
		return
	name = "Marco_%s" % ilha
	add_to_group("marco_horizonte")
	position = MarcosIlhas.base_marco(ilha)
	var dados: Dictionary = MarcosIlhas.MARCOS[ilha]
	var altura := float(dados["altura"])
	var largura := float(dados["largura"])
	if not _usar_modelo():
		_primitivas(String(dados["forma"]), altura, largura)
	_luz = _luz_destino(altura)
	_luz.visible = destino


## Usa o GLB remodelado no Blender, quando existe (art/world/cenario_v2/marco_<ilha>.glb).
func _usar_modelo() -> bool:
	var caminho := PASTA_MODELO % ilha
	if not ResourceLoader.exists(caminho):
		return false
	var cena := load(caminho) as PackedScene
	if cena == null:
		push_error("MarcoHorizonte: não carregou %s" % caminho)
		return false
	var modelo := cena.instantiate()
	modelo.name = "Modelo"
	add_child(modelo)
	return true


func _primitivas(forma: String, altura: float, largura: float) -> void:
	match forma:
		"torre":
			_torre(altura, largura)
		"mastro":
			_mastro(altura, largura)
		"arco":
			_arco(altura, largura)
		"pedra":
			_pedra(altura, largura)
		"farol":
			_farol(altura, largura)



func _peca(mesh: Mesh, cor: Color, pos: Vector3) -> MeshInstance3D:
	var no := ObjectiveVisuals.mesh_node(mesh, cor, pos)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(no)
	return no


func _torre(altura: float, largura: float) -> void:
	var corpo := altura * 0.8
	_peca(ObjectiveVisuals.box(Vector3(largura, corpo, largura)), COR_PEDRA, Vector3.UP * corpo * 0.5)
	var telhado := CylinderMesh.new()
	telhado.top_radius = 0.0
	telhado.bottom_radius = largura * 0.78
	telhado.height = altura - corpo
	telhado.radial_segments = 4
	var t := _peca(telhado, COR_TELHADO, Vector3.UP * (corpo + telhado.height * 0.5))
	t.rotation.y = PI * 0.25


func _mastro(altura: float, largura: float) -> void:
	_peca(ObjectiveVisuals.cylinder(largura * 0.5, altura), COR_MADEIRA, Vector3.UP * altura * 0.5)
	_peca(ObjectiveVisuals.box(Vector3(altura * 0.4, largura * 0.6, largura * 0.6)), COR_MADEIRA,
		Vector3.UP * altura * 0.78)
	# vela enrolada: um volume claro preso à verga
	_peca(ObjectiveVisuals.box(Vector3(altura * 0.34, altura * 0.22, 0.12)), Color("#E9DFCB"),
		Vector3.UP * altura * 0.64)


func _arco(altura: float, largura: float) -> void:
	var coluna := largura * 0.18
	for lado in [-1.0, 1.0]:
		_peca(ObjectiveVisuals.box(Vector3(coluna, altura * 0.85, coluna)), COR_PEDRA,
			Vector3(lado * (largura - coluna) * 0.5, altura * 0.425, 0.0))
	_peca(ObjectiveVisuals.box(Vector3(largura, altura * 0.15, coluna * 1.2)), COR_PEDRA, Vector3.UP * altura * 0.925)
	# o sino pendurado no vão: bronze escuro, sem brilho (o dourado fica para a luz do destino)
	var sino := CylinderMesh.new()
	sino.top_radius = largura * 0.1
	sino.bottom_radius = largura * 0.2
	sino.height = altura * 0.18
	_peca(sino, Color("#7D6A4E"), Vector3.UP * altura * 0.72)


func _pedra(altura: float, largura: float) -> void:
	var base := _peca(ObjectiveVisuals.box(Vector3(largura, altura * 0.7, largura * 0.8)), COR_PEDRA,
		Vector3.UP * altura * 0.35)
	base.rotation.y = 0.3
	var ponta := _peca(ObjectiveVisuals.box(Vector3(largura * 0.6, altura * 0.35, largura * 0.5)), COR_PEDRA,
		Vector3(0.2, altura * 0.82, 0.0))
	ponta.rotation = Vector3(0.0, 0.7, 0.12)


func _farol(altura: float, largura: float) -> void:
	var torre := CylinderMesh.new()
	torre.top_radius = largura * 0.36
	torre.bottom_radius = largura * 0.5
	torre.height = altura * 0.82
	_peca(torre, Color("#E6DCCB"), Vector3.UP * torre.height * 0.5)
	for i in 3:   # faixas de aguada lilás
		_peca(ObjectiveVisuals.cylinder(largura * (0.49 - 0.04 * i), altura * 0.05), COR_PEDRA,
			Vector3.UP * altura * (0.2 + 0.22 * i))
	_peca(ObjectiveVisuals.cylinder(largura * 0.3, altura * 0.1), COR_TELHADO, Vector3.UP * altura * 0.87)
	var cupula := CylinderMesh.new()
	cupula.top_radius = 0.0
	cupula.bottom_radius = largura * 0.34
	cupula.height = altura * 0.08
	_peca(cupula, COR_TELHADO, Vector3.UP * altura * 0.96)


func _luz_destino(altura: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "LuzDestino"
	raiz.position = Vector3.UP * (altura + LUZ_RAIO * 1.5)
	var esfera := SphereMesh.new()
	esfera.radius = LUZ_RAIO
	esfera.height = LUZ_RAIO * 2.0
	raiz.add_child(ObjectiveVisuals.mesh_node(esfera, GameConst.COLOR_TIME, Vector3.ZERO, true))
	var luz := OmniLight3D.new()
	luz.light_color = GameConst.COLOR_TIME
	luz.omni_range = LUZ_ALCANCE
	luz.light_energy = 1.2
	raiz.add_child(luz)
	add_child(raiz)
	return raiz
